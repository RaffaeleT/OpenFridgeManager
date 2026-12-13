# ADR-05 / ADR-20260814-backup-saf-cartella-utente: Backup su una cartella scelta dall'utente via Storage Access Framework

**Date**: 2026-08-14
**Status**: accepted
**Supersedes**: ADR-04 (`0004-backup-drive-snapshot.md`), limitatamente a destinazione,
modello di autorizzazione, visibilità del file e retention. Tutto il resto di
ADR-04 — snapshot integrale, `VACUUM INTO`, invariante e mitigazioni del
restore, predisposizione al merge — **resta in vigore**: vedi
[Cosa di ADR-04 resta in vigore](#cosa-di-adr-04-resta-in-vigore).

> **Nota di stato (2026-12-13).** [ADR-11](0011-google-drive-backup-e-sync-condiviso.md)
> sostituisce parzialmente questo ADR: SAF non è più l'unica destinazione
> (Google Drive con scope `drive.file` diventa un'opzione), "nessun account,
> nessun OAuth" vale per la destinazione SAF e non più per l'app, e il restore
> smette di ripristinare `app_settings`. Restano in vigore destinazione SAF,
> retention configurabile con `0`, filtro sui nomi, `hasWritePermission` come
> precondizione e coreografia di `BackupService.restore`.

> Nota sull'identificatore: vedi la nota in ADR-01 riguardo alla coesistenza
> della numerazione `ADR-0N` richiesta dal piano e del formato
> `ADR-YYYYMMDD-slug` del template preesistente.

## Trigger

Piano di refactoring del backup da Google Drive allo Storage Access Framework
(task S1–S7): l'app non deve più richiedere un progetto Google Cloud, un OAuth
client e un account Google per avere una rete di sicurezza sui dati.

## Context

ADR-04 ha dato all'app un backup funzionante, ma al prezzo di tre dipendenze
che si sono rivelate strutturali e non incidentali: un progetto Google Cloud
con Drive API abilitata e un OAuth client per **ogni** fingerprint di firma
(debug, release, Play App Signing), un account Google dell'utente, e la
classificazione degli scope da parte di Google. Il costo non è pagato una volta:
in stato *Testing* i refresh token scadono dopo 7 giorni, un keystore nuovo
significa un client OAuth nuovo, e chi compila l'app da sorgente non ha backup
finché non ha configurato una console cloud. Il backup — l'unica rete di
sicurezza dei dati dell'utente — era la sola feature dell'app a richiedere una
configurazione esterna.

C'è poi un vincolo di piattaforma che decide da solo la forma della soluzione:
su Android 11+ `dart:io` **non può** scrivere in una cartella scelta
dall'utente. `File` non accetta URI `content://` (dart-lang/sdk#54878, chiusa
senza implementazione) e lo scoped storage nega l'accesso fuori dalle directory
private dell'app; anche `file_picker.getDirectoryPath()` senza
`AndroidSAFOptions` restituisce un percorso filesystem **cosmetico** che non
concede alcun accesso in scrittura. Un backup in una cartella dell'utente
passa per lo Storage Access Framework e per URI `content://`, o non esiste.

## Decision

Il backup scrive i propri snapshot in una **cartella scelta dall'utente**,
raggiunta esclusivamente tramite il grant persistito dello **Storage Access
Framework** (`ACTION_OPEN_DOCUMENT_TREE`), memorizzato in
`app_settings.backup_folder_uri`; nessun account, nessun OAuth, nessun servizio
remoto. Gli snapshot sono **file visibili e manipolabili dall'utente**, e la
retention diventa **configurabile** (`app_settings.retained_snapshots`, default
5, `0` = non cancellare nulla). Tutte le chiamate SAF stanno dietro
l'interfaccia `BackupStorageClient`.

## Il trade-off che ADR-04 aveva rifiutato, e perché oggi è accettato

ADR-04 ha scartato lo scope `drive.file` con questa motivazione, che vale la
pena citare per esteso perché è esattamente il punto che questo ADR inverte:

> **Why rejected**: renderebbe gli snapshot visibili e manipolabili
> dall'utente nella UI di Drive; un file di database che l'utente può spostare
> o cancellare per sbaglio trasforma il backup in un problema di supporto. La
> cartella nascosta è più adatta a un artefatto che l'app gestisce da sola.

E nelle sue conseguenze:

> Gli snapshot in `appDataFolder` sono invisibili all'utente nella UI di
> Drive: non può ispezionarli né recuperarli a mano. Accettato — e anzi
> voluto — perché un file di database che l'utente può spostare o cancellare
> per sbaglio è esattamente il modo in cui un backup smette silenziosamente di
> esistere.

Il ragionamento era corretto ma sbilanciato: contava solo il costo della
visibilità e nessuno dei suoi benefici. **Oggi la visibilità del file è
accettata, e non come effetto collaterale della migrazione a SAF: come sua
ragione.** Un backup che l'utente non può vedere è un backup di cui deve fidarsi
sulla parola. La proprietà dei propri dati significa poter rispondere da soli a
"il backup esiste davvero?" e "posso portarmelo via?" — copiando il file su un
PC, mettendolo in un cloud qualsiasi, o semplicemente vedendolo comparire in
una cartella. Con `appDataFolder` la risposta era "usa Drive API Explorer con
`spaces=appDataFolder`", che non è una risposta per l'utente di un'app di
gestione del frigo.

Il costo che ADR-04 temeva è reale e **non viene negato**: l'utente può
cancellare o spostare i propri backup. Ma la premessa nascosta di ADR-04 era che
l'app sia un custode più affidabile dell'utente, e questa premessa vale meno di
quanto sembri: `appDataFolder` proteggeva il file dall'utente, non dalla perdita.
Un utente che cancella la cartella prende una decisione visibile e reversibile
nel cestino del proprio file manager; un utente che perde l'accesso al proprio
account Google, o che vede scadere il refresh token, o che non ha mai potuto
configurare l'OAuth client, non ha mai avuto un backup e non lo sa.

Il trade-off è quindi accettato con due mitigazioni concrete, non con un atto
di fede:

1. **Retention configurabile, con `0` = "conserva tutto"**
   (`app_settings.retained_snapshots`). Con ADR-04 l'unico modo per mettere al
   sicuro uno snapshot da una rotazione era… nessuno: la retention era una
   costante e il file invisibile. Ora l'utente che vuole più profondità la
   imposta, e chi vuole che l'app non cancelli **mai** nulla mette `0`. È la
   risposta diretta al rischio "il backup buono viene ruotato via prima che io
   me ne accorga" nella nuova configurazione in cui i file sono suoi.
2. **`SnapshotValidator` valida i byte, non la provenienza.** Era già vero in
   ADR-04, ma lì era una difesa contro download troncati; qui diventa la
   difesa principale, e più importante di prima: un file scelto dall'utente ha
   molte più probabilità di essere *il file sbagliato* di uno preso da
   `appDataFolder`. Il validator legge il magic header `SQLite format 3`, esegue
   `PRAGMA integrity_check`, verifica la presenza delle tabelle dell'app e
   confronta `PRAGMA user_version` con `kSchemaVersion` — sui byte del file,
   mai sul nome. Il nome è metadata che l'utente può cambiare, e con una
   cartella dell'utente lo cambierà.

A queste si aggiunge la mitigazione simmetrica, quella che protegge l'utente
**dall'app** invece del contrario: la cartella è condivisa con qualunque altra
cosa l'utente vi tenga, quindi la retention non può cancellare un file che non
riconosce come proprio. `BackupSnapshotNaming.parse()` accetta un nome se e solo
se `buildFileName` avrebbe potuto scriverlo, e `listSnapshots` scarta tutto il
resto: un file estraneo non viene "saltato" dalla pulizia, non le è mai
visibile. Il caso che questo chiude non è teorico:
`ofm-20260801T000000Z-v2-deviceab (copy).sqlite` è il nome che un file manager
dà a un duplicato, cioè esattamente ciò che un utente crea per mettere al
sicuro uno snapshot dalla rotazione, ed è il file che una versione più
permissiva del parser avrebbe cancellato.

## Cosa di ADR-04 resta in vigore

Questo ADR **non riapre** le decisioni di ADR-04 che non riguardano la
destinazione. Non sono state riscritte perché non sono state toccate, e
riformularle qui creerebbe due versioni della stessa verità che possono
divergere:

| Decisione di ADR-04 | Stato | Perché non è cambiata |
|---|---|---|
| **Snapshot integrale, non sync** | in vigore | Il modello di destinazione non c'entra: la ragione era la superficie di bug della riconciliazione, non il trasporto. |
| `VACUUM INTO` invece della copia del file | in vigore | Produce una copia transazionalmente consistente mentre l'app funziona. Il file prodotto è locale in entrambi i design; solo il passo successivo è cambiato. |
| **Invariante del restore**: in ogni istante esiste su disco almeno un database completo e apribile | **in vigore, invariata** | È una proprietà del filesystem *locale* — sequenza di soli `rename`, copia di sicurezza `.pre-restore`, `recoverIfInterrupted()` all'avvio. Da dove arrivano i byte scaricati è irrilevante per la sua correttezza. |
| Tutte le mitigazioni della tabella *Rischi del restore* di ADR-04 | **in vigore, invariate** | Validazione dei byte prima dello swap, rifiuto di uno schema maggiore, `beforeSwap()`/`afterSwap()`, rollback, gestione dei sidecar WAL/SHM: la coreografia di `restore()` è stata mantenuta identica, verificata per diff sugli statement in S3. Non c'era ragione di ritoccarla e ogni ritocco sarebbe stato rischio gratuito sull'unica operazione che distrugge dati dell'utente. |
| **L'ultimo restore vince** (nessun merge) | in vigore | Conseguenza accettata del modello snapshot, dichiarata dalla UI di restore prima di procedere. |
| Predisposizione al merge LWW (`updatedAt`/`deletedAt`/`syncVersion`/`sourceDeviceId`) | in vigore | I campi sono nello schema dal giorno 1 e `VACUUM INTO` li copia. Uno snapshot SAF resta uno stato di partenza valido per un futuro merge, esattamente come uno snapshot Drive. |
| Debounce di 2 minuti + `flush()` in background | in vigore | La ragione era la raffica di modifiche, non la quota Drive; vale identica su una cartella locale, dove il costo è I/O e spazio invece di piano dati. |
| Retention **dopo** un upload riuscito, mai prima; fallimenti della pulizia ignorati | in vigore | Vedi ADR-04: cancellare prima lascerebbe l'utente con meno backup in cambio di nulla. Il default 5 e la sua motivazione restano; è diventato configurabile, non diverso. |

## Consequences

- (+) **Il backup non richiede più alcuna configurazione esterna.** Spariscono
  il progetto Google Cloud, la Drive API, gli OAuth client per fingerprint, i
  test user, la scadenza dei refresh token in stato *Testing* e il rischio che
  la build di release firmata con una chiave nuova perda silenziosamente il
  login. Chi compila l'app da sorgente ha un backup funzionante subito.
- (+) **Nessun account, nessuna rete, nessun terzo.** I dati dell'inventario
  non lasciano il dispositivo se l'utente non lo decide; l'app non ha più
  bisogno di un'identità presso Google né di un token da custodire. Il backup
  funziona in aereo.
- (+) **L'utente possiede i propri backup**: li vede, li copia, li archivia
  dove vuole, e può scegliere una cartella che un altro servizio di sync
  (Drive, Nextcloud, una SD) replica già per suo conto — ottenendo l'off-site
  che ADR-04 dava per scontato, ma per scelta esplicita.
- (+) La superficie di attacco si riduce a una singola cartella scelta
  dall'utente: l'app non ha alcun accesso ambientale allo storage, solo il
  grant che le è stato dato, e `forgetFolder()` lo rilascia.
- (+) **Meno codice e meno dipendenze**: via `google_sign_in`, `googleapis`,
  il flusso di autorizzazione incrementale e la gestione dei token. Le classi
  di bug che quel codice portava (token scaduto, scope non concesso, account
  disconnesso a caldo) non esistono più.
- (−) **L'utente può cancellare o spostare i propri backup**, e l'app non può
  impedirlo né accorgersene in anticipo. È il costo dichiarato di questa
  decisione — vedi la sezione sul trade-off — mitigato dalla retention
  configurabile (`0` = non cancellare nulla) e dal fatto che la perdita è ora
  un'azione visibile dell'utente su file suoi, non un silenzio.
- (−) **Il permesso persistito non è per sempre.** Cade se l'utente cancella i
  dati dell'app, la disinstalla, o elimina/sposta la cartella scelta; il
  document provider può ritirarlo. L'URI memorizzato non è quindi mai prova di
  accesso: `BackupService` sonda `hasWritePermission()` **prima** di ogni
  backup e riporta `permissionRevoked`, che la UI traduce in "scegli di nuovo
  la cartella". Un utente che ignora quel messaggio resta senza backup nuovi.
- (−) **Un backup locale non è off-site.** Il telefono perso o rubato porta con
  sé il database *e* i backup, se la cartella è sulla memoria interna. ADR-04
  lo risolveva per costruzione. Qui è l'utente a scegliere se risolverlo —
  cartella su SD, oppure una cartella che un client di sync già replica — e la
  UI non può verificarlo per lui. Accettato: un backup locale che esiste
  sempre batte un backup remoto che richiede una console cloud per esistere.
- (−) **SAF non è verificabile in emulatore in modo rappresentativo.** Il
  behaviour di `ACTION_OPEN_DOCUMENT_TREE`, della persistenza del grant e dei
  document provider varia per versione di Android, OEM e provider; l'emulatore
  ne copre una configurazione. La verifica di `SafStorageClient` resta manuale
  su device fisico. Mitigato architetturalmente: l'adapter è deliberatamente
  sottile (marshalling di parametri e traduzione di errori, nessuna decisione),
  e tutta la logica rischiosa sta in `BackupService`, testato end-to-end contro
  `FakeBackupStorageClient`.
- (−) **I plugin SAF collassano ogni fallimento su un unico codice
  `PluginError`**, con il solo testo di un'eccezione Java a distinguerli. Una
  classificazione basata su quel testo sarebbe locale- e OEM-dipendente, quindi
  non viene fatta: i `BackupFailureReason` vengono stabiliti dove sono fatti
  conoscibili (probe del permesso *prima* dell'operazione, ri-listing della
  cartella *dopo* un download fallito, `FileSystemException` sullo staging
  privato) e tutto il resto resta `unexpected`. Un messaggio generico è meglio
  di un messaggio sbagliato su un'operazione il cui fallimento è perdita di
  dati.
- (−) **Entrambi i plugin scelti sono di fatto a manutentore singolo, con API
  in movimento.** Rischio residuo accettato e mitigato architetturalmente:
  *tutte* le chiamate SAF stanno dietro `BackupStorageClient`, quindi
  sostituire il plugin è la modifica di un solo file (`saf_storage_client.dart`)
  e nessun test di `BackupService` cambia.
- (−) Il salto di schema DB v1→v2 è irreversibile in avanti: chi aveva un
  account Drive collegato perde il collegamento (la colonna
  `drive_account_email` non esiste più) e deve scegliere una cartella. Gli
  **snapshot Drive esistenti non sono migrati**: sono file `.sqlite` con lo
  stesso naming, quindi un utente può scaricarli a mano dal proprio
  `appDataFolder` e metterli nella cartella scelta, ma l'app non lo fa per lui.
  Accettato: la v1 non è stata pubblicata.
- TODO: quando si implementerà il merge (TODO aperto da ADR-01 e ripreso da
  ADR-04), rivalutare se una destinazione locale sia sufficiente o se il sync
  richieda comunque un trasporto remoto — la scelta di oggi non lo preclude,
  perché `BackupStorageClient` è il punto in cui una seconda destinazione si
  innesterebbe.

## Retention: default 5, configurabile, `0` = conserva tutto

Il default resta **5** (`BackupService.defaultRetainedSnapshots`, allineato al
default della colonna `app_settings.retained_snapshots`) con la motivazione di
ADR-04 invariata: conservarne **uno solo** è la scelta peggiore possibile,
perché un backup automatico fatto *dopo* un errore dell'utente sovrascriverebbe
l'unica copia buona.

Ciò che cambia è che il valore è **dell'utente**, coerentemente con il fatto che
ora lo è anche la cartella. Il vincolo del budget è diverso: non più i 15 GB
condivisi con Gmail e Foto, ma lo spazio che l'utente ha deciso di dedicarci e
che può vedere. Il sentinel `0` significa **"non cancellare nulla, mai"** e non
"conserva zero": la pulizia corto-circuita su `0` **prima** di calcolare
qualunque finestra, perché letto come conteggio letterale cancellerebbe ogni
backup dell'utente. È il vincolo più importante di tutta la feature di
retention, ed è documentato sia sulla colonna sia sul campo che la legge.

## Autorizzazione: un grant persistito, preso quando l'utente sceglie

Non c'è più alcun modello di scope. `SafUtil.pickDirectory(persistablePermission:
true, writePermission: true)` apre `ACTION_OPEN_DOCUMENT_TREE` e prende il
`takePersistableUriPermission` **nella chiamata stessa**: non esiste un secondo
passaggio da dimenticare, e l'unica autorizzazione che l'app possiede è quella
su quell'albero. Tre proprietà sono deliberate:

- **Annullare il selettore non tocca le impostazioni.** L'app conserva la
  destinazione che aveva (o la sua assenza): un ripensamento non deve
  disconnettere un backup funzionante.
- **URI e nome visualizzato si scrivono con un solo setter**
  (`AppSettingsRepository.setBackupFolder`). Scritture separate permetterebbero
  lo stato in cui l'app fa backup in una cartella mostrandone un'altra, che è
  il modo in cui un utente si convince di avere backup dove non li ha.
- **`forgetFolder()` rilascia il grant** invece di lasciarlo pendente: Android
  limita a 128 i permessi URI persistibili per app, e accumularne uno per ogni
  "cambia cartella" può un giorno impedire di prenderne uno nuovo.

## Alternatives rejected

### Restare su Google Drive con scope `drive.file` (file visibili nel Drive dell'utente)

- **Why rejected**: darebbe la visibilità senza toglierne il prezzo. Restano il
  progetto Cloud, gli OAuth client per fingerprint, i test user, la scadenza
  dei refresh token e la dipendenza da un account: cioè tutto ciò che rende il
  backup non disponibile per default. È la variante peggiore di entrambi i
  mondi.

### Restare su `drive.appdata` e considerare chiuso il problema

- **Why rejected**: funziona solo per chi ha configurato una console Google
  Cloud. Per tutti gli altri l'unica rete di sicurezza dell'app semplicemente
  non esiste, e il fatto che il codice sia corretto non cambia il risultato per
  l'utente.

### `dart:io` su una cartella scelta con `file_picker.getDirectoryPath()`

- **Why rejected**: non è una scelta ma un errore. Su Android 11+ il percorso
  restituito senza `AndroidSAFOptions` è **cosmetico**: non concede accesso in
  scrittura, e `File` non può comunque indirizzare un URI `content://`
  (dart-lang/sdk#54878, chiusa senza implementazione). Il codice compila,
  supera i test su desktop e fallisce sul dispositivo dell'utente.

### Directory privata dell'app (`getExternalFilesDir`) come destinazione

- **Why rejected**: `dart:io` funziona, ma la directory viene **cancellata con
  la disinstallazione dell'app**. Sarebbe un backup che non protegge dal caso
  per cui l'utente fa un backup.

### Plugin `shared_storage`

- **Why rejected**: **discontinuato** — ultima release due anni fa. Una
  dipendenza abbandonata su una feature di integrità dei dati è un debito che
  matura al primo cambio di comportamento di Android.

### Plugin `saf` 2.1.0

- **Why rejected**: API più gradevole, ma quattro release nello stesso giorno
  dopo tre anni di inattività e nessuna esposizione sul campo. Su questa
  feature vale più il codice provato del codice elegante.

### `file_picker` da solo (12.0.0 sa prendere il grant persistente)

- **Why rejected**: prende il grant ma **non ha API di lista, scrittura o
  cancellazione**: servirebbe comunque `saf_stream` accanto, e due librerie che
  gestiscono grant sulla stessa cartella sono una fonte di bug che nessuna
  delle due documenta.

### `flutter_file_dialog.saveFileToDirectory`

- **Why rejected**: richiede i byte come `Uint8List` **interamente in memoria**.
  Uno snapshot è un database da svariati megabyte: inaccettabile su un
  telefono, e per nulla — `saf_stream.pasteLocalFile` copia nativamente senza
  far transitare il file nell'heap Dart.

### Esporre lo snapshot con un "condividi/salva con…" per singolo file, senza cartella persistente

- **Why rejected**: nessun grant persistito significa nessun backup
  *automatico*, e la retention diventa impossibile (l'app non può elencare né
  cancellare ciò che non può raggiungere). Ridurrebbe il backup a un export
  manuale, che è precisamente la feature che non salva i dati di chi si
  dimentica di farlo.

### Classificare i fallimenti SAF leggendo il messaggio dell'eccezione Java

- **Why rejected**: `saf_util` 3.1.0 e `saf_stream` 4.0.1 riportano ogni
  fallimento come `PlatformException(code: 'PluginError')` con il testo grezzo
  di un'eccezione Java. Un match su quel testo dipende da versione di Android,
  OEM e document provider, e sbagliarlo dice all'utente di ri-autorizzare una
  cartella quando il disco è pieno, o che un backup che ha ancora non esiste
  più. Una classificazione inaffidabile è peggio di nessuna classificazione:
  vedi la conseguenza corrispondente sopra.

## References

- `lib/data/drive/backup_service.dart` (backup, retention, coreografia del restore)
- `lib/data/drive/backup_storage_client.dart` (il seam di storage e `hasWritePermission`)
- `lib/data/drive/saf_storage_client.dart` (adapter SAF, `saf_util` + `saf_stream`)
- `lib/data/drive/backup_snapshot.dart` (`BackupSnapshotNaming.parse`: cosa l'app può cancellare)
- `lib/data/drive/backup_failure_reason.dart`
- `lib/data/drive/snapshot_validator.dart` (validazione dei byte, non della provenienza)
- `lib/data/drive/database_file_swapper.dart` (invariante del restore, invariata da ADR-04)
- `lib/data/drive/backup_scheduler.dart`
- `lib/data/drive/backup_providers.dart`
- `lib/features/settings/backup_destination_controller.dart` e
  `backup_destination_controller_impl.dart` (scelta della cartella, rilascio del
  grant, hook `beforeSwap`/`afterSwap` del restore)
- `lib/features/settings/widgets/` (sezione destinazione di backup e dialog di
  restore)
- `lib/data/db/tables/app_settings.dart` (`backup_folder_uri`, `backup_folder_name`, `retained_snapshots`)
- `lib/data/db/migrations/` (migrazione v1→v2)
- `test/drive/`, `test/db/schema_migration_test.dart`
- ADR-04 (`0004-backup-drive-snapshot.md`) — superseded da questo ADR sui punti sopra
- ADR-01 (`0001-schema-dati-e-predisposizione-sync.md`) — TODO merge ancora aperto
</content>
</invoke>
