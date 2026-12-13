# ADR-11: Google Drive come seconda destinazione di backup e trasporto della dispensa condivisa

**Date**: 2026-12-13
**Status**: accepted (2026-12-13); emendato dall'implementazione (C1–C6,
2026-12-13): vedi [Emendamenti dall'implementazione](#emendamenti-dallimplementazione-c1c6-2026-12-13).
Scelta dello scope della dispensa condivisa: **P2**, emendamento E10
(2026-12-13)
**Supersedes (parzialmente)**:

| ADR | Cosa cambia | Cosa resta in vigore |
|---|---|---|
| ADR-01 | Chiude i due TODO (algoritmo di merge, retention dei tombstone). `sync_version` esce dall'ordinamento del merge e diventa informativo. Le righe built-in non portano più timestamp e device del seed, ma una **revisione** e un `source_device_id` sentinella. `device_id` diventa immutabile *per incarnazione del database*, non per sempre (D7). | `SyncColumns`, soft delete, id deterministici delle built-in, `off_product_cache` separata. |
| ADR-04 | "Snapshot integrale, non sync" resta il modello del **backup**, ma non è più l'unico modello multi-dispositivo. | Invariante del restore e tutte le sue mitigazioni, `VACUUM INTO`, debounce. |
| ADR-05 | SAF non è più l'unica destinazione: "nessun account, nessun OAuth" vale per la destinazione SAF, non più per l'app. Il rifiuto di "restare su Drive con `drive.file`" è invertito **come opzione**. Il restore smette di ripristinare `app_settings` (D7). | Destinazione SAF, retention configurabile con `0`, filtro sui nomi, `hasWritePermission` come precondizione, coreografia di `BackupService.restore`. |

> Le note di stato incrociate in ADR-01/04/05 e nell'indice degli ADR sono state
> aggiunte all'accettazione (task A0, 2026-12-13).

## Trigger

Issue I5 e I6 della revisione del 2026-12-11
(`docs/storico/20261211 open issues.md`): il backup non può puntare a Google
Drive, e l'inventario deve poter essere condiviso con altri account Google (la
famiglia). Per entrambe l'utente ha già scelto il trasporto: Google Drive API
con OAuth.

## Context

- **I6.** Il selettore SAF mostra le cartelle di Drive ma rifiuta di
  restituirne una ("Can't use this folder"): il document provider di Drive non
  concede alberi via `ACTION_OPEN_DOCUMENT_TREE`, e ADR-05 non ha altre strade.
  Chi vuole i backup su Drive oggi non può averli.
- **I5.** ADR-01 ha predisposto i metadati ma ha lasciato aperti merge e
  retention dei tombstone. Leggendo il codice per chiuderli emergono cinque
  ostacoli concreti:
  1. gli insert (`insertItem`, `insertCategory`, `insertLocation`) e il seed
     impostano i metadati a mano in Dart, fuori da `sync_write.dart`;
  2. il seed scrive le built-in con `updated_at` = istante del seed e
     `source_device_id` = dispositivo: un'installazione *più recente* ha una
     "Frigo" intatta che vince sul rinomina fatto mesi prima su un altro
     dispositivo;
  3. `purgeDeletedBefore` esiste solo su `product_items`, non è mai chiamato e
     ignora le FK;
  4. il restore sostituisce l'intero file, **`app_settings` compreso**: dopo il
     ripristino di uno snapshot di B, il dispositivo A assume il `device_id` di
     B e la destinazione di backup che B aveva in quel momento;
  5. l'auto-backup si autoalimenta (vedi *F0*).
- **Google.** La classificazione degli scope e il Picker sono riassunti nella
  tabella sotto. **Non è documentato** se l'app dell'utente B veda un file
  creato dalla stessa app per l'utente A e condiviso con B: la domanda da cui
  dipende la condivisione oggi non ha risposta.
- Vincoli invariati: offline-first, database locale sorgente di verità, nessun
  server.

### Cosa è verificato e cosa no

| Affermazione | Stato | Fonte |
|---|---|---|
| Dopo il primo backup riuscito l'auto-backup gira ogni 2 minuti finché i backup riescono e il processo vive | **verificato** (lettura + test-sonda) | *F0* |
| drift memorizza i `DateTime` come secondi unix `INTEGER` | verificato | nessun `build.yaml`: default di drift 2.34.3 |
| `customStatement` (quindi `VACUUM INTO`) non notifica `tableUpdates` | verificato | doc di `customStatement`, drift 2.34.3 |
| `File.version` di Drive è monotono e riflette ogni modifica lato server | verificato (doc API) | `googleapis` 16.0.0, `drive/v3.dart` |
| Drive v3 non offre update condizionale (compare-and-swap) | parziale: il client `googleapis` 16 non espone `If-Match` né etag | idem |
| `google_sign_in_android` 7.2.16 senza `google-services.json` richiede `serverClientId` (client **Web**) | verificato | sorgente e README del plugin |
| `attemptLightweightAuthentication` può mostrare il foglio di scelta account (Android) | **verificato** (C6) | sorgente di `google_sign_in_android` 7.2.20 (versione nel lockfile): se l'auto-selezione non trova credenziali ripete la richiesta senza filtro e senza auto-selezione |
| `authorizationForScopes` non mostra mai UI | **verificato** (C6) | idem, `GoogleSignInPlugin.kt`: con `promptIfUnauthorized: false` una risoluzione necessaria diventa `null` |
| `authorizationForScopes` *senza account* restituisce il token su un telefono con più account Google | **non confermato** | prova manuale, `docs/drive-checklist.md` passo 14 |
| `drive.file`/`drive.appdata` non sensibili, `drive` restricted, *Testing* = scadenza a 7 giorni | documentato | ricerca sulla documentazione Google |
| Picker per app native: solo flusso browser (`trigger_onepick=true`), solo `drive.file` | documentato | idem |
| Un grant `drive.file` vale per tutti i dispositivi dello stesso account e progetto | **inferenza** | da verificare in S0.1 |
| Un'app con `drive.file` può chiamare `permissions.create` sui file che ha creato | **inferenza** | S0.2 |
| B può ottenere `drive.file` su un file di A via Picker da Android, e poi leggerlo *e* aggiornarlo | **non confermato** (mai provato: P1 scartata, E10) | S0.3 |
| Durata dei grant restricted in *Production* non verificata | **non confermato** | S0.4, E10 |
| Con `drive.file` un account invitato (non proprietario) non apre il file | **verificato** su dispositivo (E5, E10) | prova manuale, 2026-12-13 |
| Con `drive` un account invitato dall'app entra nella dispensa e la sincronizzazione funziona nei due sensi fra due account | **verificato** su dispositivo | prova manuale, 2026-12-13 (E10) |
| Con `drive`, senza invito, il codice o il link danno 404 | **verificato** su dispositivo | idem |

## Decision

Google Drive diventa la **seconda destinazione di backup** accanto alla
cartella SAF, con un `DriveBackupStorageClient` dietro il seam esistente e
scope `drive.file`. La **dispensa condivisa** è **un unico file di stato JSON su
Drive**: ogni dispositivo lo fonde nel proprio database con un ordine
last-writer-wins *totale* e lo riscrive solo quando possiede informazione che
il file non ha. Lo scope con cui un invitato accede al file **non è deciso qui
ma dallo spike S0**, secondo un ordine di preferenza vincolante (P1, P2, P3);
il motore di sync è progettato per funzionare identico in tutti e tre i casi.
*Emendato (E10): l'utente ha scelto **P2**; lo scope `drive` è il default
delle sole operazioni della dispensa.*

## D1 — Drive come seconda destinazione di backup

- **Modello.** In `app_settings` (migrazione `from: 3`, solo `addColumn`, come
  `_v2ToV3`): `backup_destination` (`'saf'` | `'drive'`, `NULL` = nessuna),
  `drive_backup_folder_id`, `google_account_email` (solo per la UI). Backfill:
  `'saf'` dove `backup_folder_uri IS NOT NULL`. Una destinazione alla volta;
  tutte le colonne di destinazione si scrivono con **un solo setter**, per la
  stessa ragione di `setBackupFolder` in ADR-05. Passare da SAF a Drive rilascia
  il grant SAF.
- **Seam invariato.** `DriveBackupStorageClient implements BackupStorageClient`;
  `BackupSnapshot.uri` contiene l'id del file Drive. `BackupService`, retention
  e coreografia del restore non cambiano. `backupStorageClientProvider` sceglie
  l'implementazione da `backup_destination`; il gate di `autoBackupScheduler`
  passa da `backupFolderUri == null` a `backup_destination == null`.
- **Cartella.** L'app crea (o ritrova, tramite `appProperties` privati
  dell'app e non tramite il nome) `Open Fridge Manager/Backup` nel My Drive
  dell'utente. Due dispositivi dello stesso account condividono cartella e
  retention (S0.1), come due dispositivi che in ADR-05 scelgono la stessa
  cartella.
- **`hasWritePermission()`** = token ottenibile in silenzio **e** cartella
  esistente, fuori dal cestino, con `capabilities.canAddChildren`. Un solo
  rimedio in UI: "Riconnetti Google Drive", che riautorizza e ricrea la cartella
  se manca.
- **Errori.** A differenza di SAF, Drive restituisce errori strutturati
  (`status` + `reason`). `BackupStorageException` acquisisce un `kind`
  opzionale, valorizzato dall'adapter Drive e lasciato nullo da quello SAF;
  `_failureFrom` resta l'unico punto di traduzione, come ADR-05 prevedeva. Nuovo
  `BackupFailureReason.authorizationRequired`: un backup automatico **non apre
  mai** un prompt (la documentazione di `google_sign_in` riserva
  `authorizeScopes` ai contesti con interazione utente); registra il
  fallimento, e la UI invita a riconnettersi.
- **Trasferimento**: upload resumable e download in streaming, riusando quasi
  alla lettera `7ff1369:lib/data/drive/googleapis_drive_client.dart`.
  *Emendato (E3): REST diretto con `http`, non `googleapis`.*
- **Scope**: `drive.file`, chiesto in modo incrementale quando l'utente sceglie
  Drive. Non `drive.appdata`: i backup restano **visibili** (il principio di
  ADR-05), e `drive.file` vede solo i file creati dall'app, quindi la retention
  non può raggiungere nient'altro del Drive per costruzione — lo stesso genere
  di garanzia del filtro sui nomi.

### Il trade-off che ADR-05 aveva rifiutato

ADR-05 ha scartato "restare su Google Drive con `drive.file`" come "la variante
peggiore di entrambi i mondi" (progetto Cloud, client OAuth per fingerprint,
account). Il costo è ancora quello; cambia la premessa: ADR-05 confrontava Drive
e SAF *per lo stesso utente*, mentre I6 mostra che per chi vuole Drive
l'alternativa SAF non esiste. Per questo Drive entra **come opzione**, non come
default: SAF resta senza configurazione, e senza progetto Cloud l'opzione Drive
non compare (D8).

## D2 — Strategia degli scope

| Opzione | Backup | Invitato (altro account) | Costi |
|---|---|---|---|
| **P1** `drive.file` + Picker | sì | concede una volta per account, via Picker nel browser, l'accesso al **solo** file della dispensa | fattibilità su Android non confermata (S0.3). Nessuna verifica Google, nessun tetto di utenti, accesso minimo |
| **P2** `drive` (restricted), solo per chi attiva la condivisione | `drive.file`, invariato | vede i file condivisi con lui senza Picker | regime di uso personale: nessuna verifica, ma schermata "app non verificata" e tetto di 100 utenti; in *Testing* riconsenso ogni 7 giorni, in *Production* da misurare (S0.4); l'app può leggere e cancellare **tutto** il Drive dei membri |
| **P3** un account Google unico per la famiglia | sì | non esiste: tutti i telefoni usano lo stesso account per la dispensa | basta `drive.file`; ma un account altrui compare fra gli account di ogni telefono |

**Decisione.** Il backup usa sempre `drive.file`, con la schermata di consenso
pubblicata **In production**: con soli scope non sensibili non serve verifica
e il consenso non scade ogni settimana (da confermare a D+8 in S0.1). Per la
condivisione l'ordine è **P1, poi P2, poi P3**, e lo decide S0. Con P2 lo scope
`drive` si chiede in modo incrementale solo quando l'utente crea o raggiunge
una dispensa: chi usa solo il backup non dovrebbe mai vedere la schermata di
app non verificata (atteso, da osservare in S0.4). Anche con P2 il codice non
elenca mai fuori dalle cartelle dell'app (query sempre per id o con
`'<id>' in parents`), e la retention continua a passare per
`BackupSnapshotNaming.parse`. *Emendato (E10): scelta P2, senza che S0.3
(P1) sia stato provato.*

**Perché il motore non deve dipendere dall'esito.** Il punto non confermato è
se un'app con `drive.file` veda i file creati da *altri* utenti. Un modello in
cui ogni dispositivo crea i propri file (log per dispositivo) funziona solo se
la risposta è sì, oppure con P2. Un **unico file con id stabile**, creato dal
proprietario e poi solo aggiornato, richiede al massimo **un grant per
account**, e funziona con P1, P2 e P3. È la ragione principale di D3.

## D3 — Modello di sync: un file di stato condiviso

### Il file

`Open Fridge Manager/Dispensa condivisa` (JSON UTF-8) nel Drive del
proprietario:

```json
{"format": "ofm-pantry", "payloadVersion": 1, "pantryId": "<uuid>",
 "writtenBy": "<device_id>", "writtenAt": 1765584000,
 "rows": {"locations": [], "categories": [], "status_rules": [],
          "product_items": [{"id": "…", "name": "…", "…": "…",
            "updated_at": 1765583990, "deleted_at": null,
            "sync_version": 3, "source_device_id": "…"}]}}
```

- Righe **complete**, con i metadati come sono nel database: timestamp in
  secondi unix, cioè la rappresentazione di drift, senza conversioni di fuso o
  di precisione. Circa 350 byte per riga: qualche centinaio di prodotti più lo
  storico dei tombstone sta sotto il MB.
- Solo le quattro tabelle `SyncColumns`. `off_product_cache` (cache
  rigenerabile) e `app_settings` (configurazione del dispositivo) non viaggiano.
- `payloadVersion` è distinto da `kSchemaVersion` e cresce solo quando cambiano
  le colonne sincronizzate. Un dispositivo **non applica e non scrive** un file
  con `payloadVersion` maggiore del proprio (sync in pausa, "aggiorna l'app");
  uno più recente porta il file alla propria versione scrivendolo. È il
  principio di `SnapshotValidator` sullo schema maggiore: chi non conosce una
  colonna la cancellerebbe riscrivendo.

### Ordine last-writer-wins

Due versioni della stessa riga si confrontano sulla chiave
**`(updated_at, source_device_id, contenuto canonico)`** in ordine
lessicografico; vince la maggiore. Il contenuto canonico è il JSON della riga a
chiavi ordinate (per un tombstone, solo `{id, deleted_at}`): non serve nei casi
normali, ma rende l'ordine **totale**, quindi si converge anche se un bug
producesse due contenuti diversi con la stessa coppia di metadati.

**Stamp monotono.** Ogni modifica locale imposta
`updated_at = MAX(:now, updated_at + 1)` in SQL (come già `sync_version` in
`sync_write.dart`); l'insert usa `:now`. Così **una modifica domina sempre la
versione su cui è stata fatta**, e la causalità non dipende dagli orologi: un
orologio avanti vince solo i conflitti davvero concorrenti. Senza questa regola,
chi modifica una riga ricevuta "dal futuro" vedrebbe la propria modifica
annullata al sync successivo.

**`sync_version`** resta copiato verbatim e incrementato dalle modifiche locali,
ma **non partecipa all'ordine** (un LWW sul contatore fa vincere chi ha
modificato *più volte*, non *per ultimo*): è diagnostica.

### Il ciclo di sync

Un solo ciclo per volta (lo stesso principio *single-flight* di
`BackupScheduler`):

1. Se il ciclo nasce da un cambio locale e `local_change_seq == last_synced_seq`:
   fine, nessuna rete.
2. `files.get(fields: version)`. Se `version == last_seen_version` e non ci
   sono cambi locali: fine, al costo di una chiamata.
3. Scarica il contenuto; se `version` è cambiata durante il download, ripeti
   una volta.
4. Valida formato, `payloadVersion`, `pantryId` atteso e forma delle righe. Se
   fallisce: fermati senza scrivere nulla, né in locale né su Drive.
5. In **una transazione** con `PRAGMA defer_foreign_keys = ON` (a differenza di
   `foreign_keys`, è valido dentro una transazione): leggi
   `seq0 = local_change_seq`; applica ogni riga del file che vince (D4);
   calcola `needsUpload` = esiste una riga locale che domina strettamente
   quella del file, o che il file non ha. Le FK si verificano al commit: una
   violazione annulla tutto e il sync si ferma con un errore.
6. Se `needsUpload`: carica `join(file, locale)` con `files.update`; salva la
   `version` restituita come `last_seen_version` e `last_synced_seq = seq0`;
   programma una verifica dopo 60 secondi. Altrimenti salva la `version`
   scaricata e `last_synced_seq = seq0`.

`join(file, locale)` = righe locali più le righe del file assenti in locale: il
file non perde mai una riga per colpa di un dispositivo che non la conosce.

**Terminazione.** Dopo il passo 5 il locale domina il file riga per riga, e si
carica solo se lo domina *strettamente*: ogni upload fa crescere strettamente il
file nell'ordine totale, quindi dispositivi senza modifiche nuove smettono di
scrivere. Niente ping-pong.

**Scritture concorrenti.** Il design non presuppone un update condizionale: se
A e B caricano insieme, l'ultimo sovrascrive l'altro. È accettato perché il
modello è *state-based*: ciò che esce dal file resta nel database di chi l'ha
scritto, che al ciclo successivo vede il file non dominarlo e lo ricarica. La
verifica a 60 secondi e il ciclo periodico restringono la finestra; la
cronologia delle revisioni di Drive resta come rete manuale. Non è coperto il
dispositivo che perde la corsa e non si sincronizza mai più.

### Tombstone, purge e FK (chiude il TODO di ADR-01)

- Il soft delete resta com'è. Un tombstone si **purga in locale** dopo
  **90 giorni** (su `updated_at`), e su un membro solo se il file lo riflette
  già.
- Nel file, i tombstone più vecchi di 90 giorni diventano **stub** (id,
  metadati, `deleted_at`, niente payload, circa 150 byte) e **restano per
  sempre**: un dispositivo rimasto offline un anno con la riga ancora viva la
  vede cancellata, perché lo stub c'è ancora. Niente orizzonte temporale di
  purge nel file: un orologio sbagliato potrebbe spostarlo avanti e far
  scartare righe legittime. Gli stub costano spazio, non correttezza.
- Un tombstone o uno stub per una riga che il dispositivo non ha **non viene
  materializzato**.
- **Ordine del purge locale**: `product_items`; poi le categorie non
  referenziate da alcun prodotto; poi le location non referenziate da prodotti
  **né** da `categories.default_location_id`. L'ultimo vincolo è essenziale: il
  `SET NULL` della FK modificherebbe una categoria senza ristamparne i
  metadati, cioè un cambio di contenuto invisibile al merge.
- **Riferimenti a righe cancellate.** "A cancella la categoria Snack" e "B
  aggiunge un prodotto in Snack" convergono in un prodotto vivo in una
  categoria cancellata (la FK regge: il soft delete non tocca la chiave). Il
  merge **non ripara**, perché la stessa riparazione verrebbe scritta da più
  dispositivi insieme: la UI mostra la categoria col suo ultimo nome, marcata
  come eliminata, e la modifica del prodotto impone di sceglierne una viva.
- Note di campo: `image_path` oggi non è valorizzato da nessun flusso
  (verificato) e viaggia così com'è; se un giorno conterrà un path locale andrà
  escluso dal payload. `status_rules` contiene solo built-in (il DAO non ha
  insert), quindi `UNIQUE(status_key)` non può confliggere; la soglia "in
  scadenza" effettiva vive però in `app_settings` e resta per dispositivo.
  *Emendato (E1): vive in `status_rules.threshold_days`, colonna locale al
  dispositivo.*

## D4 — Anti-loop

1. **L'apply è verbatim.** Un `SyncApplier` dedicato scrive le righe remote con
   un UPSERT grezzo e i metadati così come arrivano; non passa **mai** da
   `stampSyncMetadata`, `softDeleteRow` o `restoreRow`, che restano riservati
   alle modifiche locali. Una riga con chiave uguale non viene scritta.
2. **La cattura è nel database.** `sync_state.local_change_seq` (tabella
   singleton, non sincronizzata) è incrementato da trigger `AFTER INSERT` e
   `AFTER UPDATE` sulle quattro tabelle,
   `WHEN NEW.source_device_id = (SELECT device_id FROM app_settings WHERE id = 1)`.
   Una riga applicata dal sync porta il dispositivo di chi l'ha scritta (o la
   sentinella delle built-in, D5), quindi **non conta come cambio locale per
   costruzione**, non grazie a un flag che qualcuno deve ricordarsi di alzare. I
   trigger coprono anche i percorsi di scrittura futuri: è lo stesso argomento
   per cui `auto_backup_provider.dart` ascolta il database e non i repository.
3. **Il contatore è un'ottimizzazione, non un meccanismo di correttezza.** Serve
   a non usare la rete quando nulla è cambiato; *che cosa* caricare lo decide
   sempre il confronto del passo 5. Un cambio sfuggito al contatore viene
   ritardato, non perso: lo raccoglie il primo ciclo completo, forzato almeno
   una volta al giorno. Per questo non serve una outbox di righe.
4. **Insert centralizzati (R1)** in un unico helper di `sync_write.dart` (il
   seed segue D5): non per la cattura, che i trigger fanno comunque, ma perché
   `updated_at` e `source_device_id` abbiano una sola definizione.
5. **Backup e sync non si alimentano a vicenda.** Dopo F0 l'auto-backup ascolta
   solo le quattro tabelle utente, quindi né `sync_state` né le impostazioni
   programmano backup. Un apply remoto che cambia dati programma **un** backup
   con debounce (i dati sono cambiati davvero), e N cicli di sync nella stessa
   finestra restano un backup. Lo scheduler del sync ascolta le stesse tabelle;
   la notifica di un apply remoto si ferma al passo 1, senza rete.

### F0 — il loop dell'auto-backup è reale

`autoBackupTrigger` ascolta `database.tableUpdates()` **senza filtro** (la sua
documentazione dice `product_items`). Dopo ogni backup riuscito `onBackup`
chiama `setLastBackupAt`, un `UPDATE` su `app_settings` che drift notifica (il
`VACUUM INTO`, via `customStatement`, invece no). La notifica arriva durante
l'upload (`_changedWhileRunning`, nuovo timer nel `finally`) o subito dopo
(nuovo timer): in entrambi i casi un altro backup due minuti dopo, all'infinito.
Parte anche da un backup manuale (`backup_destination_controller_impl.dart`). Il
test `auto_backup_activation_test.dart` lo codifica: usa proprio
`setLastBackupAt` come scrittura che deve programmare un backup.

Un test-sonda temporaneo (poi rimosso), con `backupNow` simulato che non scrive
nel database e `fake_async`, ha contato **15 backup in 30 minuti di
inattività** dopo la sola configurazione. Con la retention di default, dopo 10
minuti di app aperta i cinque snapshot sono copie dello stesso stato: la
profondità di recupero su cui ADR-04 e ADR-05 fondano il default è annullata.
Con retention `0` la cartella cresce di 30 file l'ora; con Drive, ogni giro è
anche traffico dati e quota.

Correzione (F0, indipendente da questo ADR): filtrare `tableUpdates` sulle
quattro tabelle utente, riscrivere il test di attivazione con una scrittura di
prodotto e aggiungere il test di regressione "un backup riuscito non ne
programma un altro". Effetto accettato: cambiare un'impostazione non programma
più un backup.

## D5 — Convergenza delle righe built-in

Il seed scrive le built-in con `updated_at = 1970-01-01T00:00:00Z + R secondi`,
dove `R` è la **revisione delle definizioni built-in** (oggi 1), e
`source_device_id = 'builtin'` (non può collidere con un uuid). Una modifica
reale dell'utente ha un timestamp reale e domina; due seed intatti sono
identici byte per byte; se una release futura cambia una definizione,
incrementa `R` e aggiorna le righe ancora intatte, e la definizione nuova vince
su quella vecchia dei dispositivi non aggiornati.

La migrazione (in C3) normalizza le righe esistenti:
`UPDATE … SET updated_at = <R>, source_device_id = 'builtin' WHERE is_built_in = 1 AND sync_version = 1`.
Il criterio è "mai modificata": ogni modifica tramite DAO incrementa
`sync_version`. Il backfill di `default_location_id` in `_v2ToV3` ha scritto
senza incrementarlo, ma ha scritto proprio il valore della definizione, quindi
quelle righe sono ancora intatte. Le built-in modificate conservano i propri
metadati e vincono, come devono.

## D6 — Membership

- **Account**: uno per installazione, condiviso da backup Drive e dispensa.
  Cambiarlo richiede di uscire dalla dispensa.
- **Creare** (proprietario): l'app crea il file con lo stato locale corrente
  (metadati verbatim) e salva id del file e `pantryId` in `sync_state`.
- **Invitare**: `permissions.create(role: writer, type: user, emailAddress,
  sendNotificationEmail: true)`; Drive manda la mail. L'app apre anche il
  foglio di condivisione di Android con un codice d'invito (l'id del file).
  *Emendato (E7): foglio rinviato; "Copia codice" e "Copia link".*
- **Unirsi**: il file si individua dal codice o da un URL Drive incollato
  (l'app ne estrae l'id) o, con P1, dalla selezione nel Picker. Dopo download e
  validazione:
  - se il dispositivo ha solo built-in, si fonde e basta;
  - altrimenti l'utente sceglie, vedendo i conteggi, fra **Unisci** (i suoi
    prodotti diventano visibili a tutti) e **Sostituisci** (l'inventario locale
    è rimpiazzato da quello condiviso, dopo un backup riuscito o una conferma
    esplicita "senza backup"). Sostituisci cancella fisicamente le righe
    locali senza tombstone (non c'è nulla da propagare: lo stato risultante è
    quello del file) e inserisce quelle del file in una sola transazione a FK
    differite. Non c'è un default silenzioso: le due scelte sono irreversibili
    in direzioni opposte.
- **Uscire**: si cancella la membership locale; i dati restano come inventario
  autonomo con i propri metadati. Unirsi poi a un'*altra* dispensa con Unisci
  vi porta dentro anche le righe della prima: il dialog lo dice.
- **Rimuovere un membro** (proprietario): `permissions.delete`. Il membro riceve
  403/404, il sync va in pausa ("accesso revocato") e **conserva la propria
  copia**: dati già copiati non si revocano.
- **Eliminare la dispensa** (proprietario): il file va nel cestino; i membri
  ricevono 404, sync in pausa, dati locali intatti. Trasferire la proprietà è
  fuori scope.

## D7 — Restore e sync

Il restore ripristina **l'inventario, non l'identità né la configurazione del
dispositivo**:

1. Prima dello swap il controller ferma lo scheduler del sync, attende il ciclo
   in corso e legge `app_settings` e la membership.
2. Dopo la riapertura, dentro `afterSwap` — quindi un fallimento attiva il
   rollback già previsto da `BackupService.restore`, la cui coreografia non
   cambia — riscrive le impostazioni del dispositivo lette prima, genera un
   **nuovo `device_id`** e azzera i cursori (`last_seen_version = NULL`,
   `last_synced_seq = -1`).

La preservazione delle impostazioni serve già a C2, senza sync: oggi un restore
riporta la destinazione di backup a quella registrata nello snapshot, che il
dispositivo può non essere più in grado di usare (per esempio una cartella SAF
il cui grant è stato rilasciato passando a Drive).

**Perché un `device_id` nuovo.** Lo snapshot può venire da un altro dispositivo
ancora attivo, e due dispositivi con lo stesso id producono la stessa chiave LWW
con contenuti diversi e si contano a vicenda le modifiche come proprie. Il
contratto "`device_id` non cambia mai" di `app_settings.dart` diventa "non
cambia mai per la stessa incarnazione del database"; il costo è cosmetico (il
suffisso dei nomi degli snapshot).

Il primo sync dopo il restore è un ciclo completo: le righe ripristinate
perdono contro le versioni più recenti del file e vincono solo dove sono
davvero più nuove (modifiche mai pubblicate), che vengono caricate **con i loro
metadati originali**: nessuno stato vecchio è presentato come nuovo. Righe che
la dispensa non ha mai visto (per esempio dati di prima dell'ingresso) vengono
invece condivise, come con Unisci. Il dialog di restore, a membership attiva,
dichiara entrambe le cose: **il restore riporta indietro il dispositivo, non la
dispensa**. Un "ripristina e propaga" (ristampare le righe ripristinate come
modifiche nuove) è un'altra funzione, deliberatamente fuori scope.

## D8 — Prerequisiti per chi compila l'app

`docs/drive-setup.md` va ripristinato da `7ff1369` e corretto:

- scope `drive.file` (non più `drive.appdata`), più `drive` solo se S0 porta a
  P2 (*emendato, E10: `drive` è ora necessario per la dispensa condivisa*);
- schermata di consenso **External**, pubblicata **In production** (in
  *Testing* il consenso scade ogni 7 giorni anche per `drive.file`);
- un client OAuth **Android** per ogni SHA-1 (debug; release da `key.properties`;
  Play App Signing) con l'`applicationId` `com.raffaeleturra.openfridgemanager`;
- **nuovo**: un client OAuth **Web**, il cui id va passato a
  `GoogleSignIn.initialize(serverClientId: …)` con
  `--dart-define=GOOGLE_SERVER_CLIENT_ID=…` (un client id è pubblico, come
  annota già `docs/dev-environment.md`). Il vecchio documento lo dichiarava
  superfluo e il vecchio `GoogleSignInDriveAuth` non lo passava: con
  `google_sign_in_android` 7.2.16, senza `google-services.json`,
  `authenticate` fallisce con `serverClientId must be provided on Android`;
- verifica su build **release**, perché R8 è attivo (`isMinifyEnabled = true`);
- senza `GOOGLE_SERVER_CLIENT_ID` le opzioni Drive non compaiono, e la
  destinazione SAF e il resto dell'app restano identici.

## Spike S0

Lo esegue l'utente su **due telefoni Android fisici** con due account Google (A
e B), build release firmata e un progetto Cloud configurato come in D8. Il
codice dello spike vive in un branch usa-e-getta sopra C1.

| Passo | Cosa si prova | Passa se |
|---|---|---|
| S0.1 | Con A: autorizzazione `drive.file`; crea cartella e file, elenca, scarica, aggiorna, cancella. Un secondo dispositivo con A elenca i file del primo. Consenso in *Production* | tutto riesce; il secondo dispositivo vede i file; a **D+8** il token si ottiene ancora in silenzio |
| S0.2 | A invita B sul file con `permissions.create`, con il solo `drive.file` | risposta 200 e mail ricevuta da B |
| S0.3 (P1) | B concede l'accesso al file di A via Picker (flusso browser con `trigger_onepick=true`; tipo di client e redirect da individuare), poi con i token di `google_sign_in` (`drive.file`) legge metadati e contenuto **e** aggiorna il file; A aggiorna di nuovo e B rilegge | B completa la concessione in al più 2 minuti di interazione, **senza un backend applicativo** (una pagina statica di redirect va annotata come costo); lettura e scrittura riescono; il grant sopravvive a riavvio e a 24 ore; un secondo dispositivo di B non deve ripeterlo |
| S0.4 (P2, solo se S0.3 fallisce) | Con `drive` nella schermata di consenso, B autorizza `drive`, legge e aggiorna il file di A; un terzo account con il solo backup non vede la schermata "non verificata" | lettura e scrittura riescono; annotare la schermata e se a **D+8** il token si ottiene ancora in silenzio in *Production* |
| S0.5 | A e B aggiornano lo stesso file a pochi secondi di distanza | `version` cresce a ogni aggiornamento ed è usabile come "è cambiato da" (C4) |
| S0.6 (informativo) | B concede via Picker una **cartella**: vede i file creati *dopo* da A? | nessun criterio: si registra l'esito per un'eventuale evoluzione a log per dispositivo |

**Decisione di fallback**, registrata come emendamento di questo ADR prima di
C4:

- S0.3 passa: **P1**, e nessuno scope restricted viene mai richiesto.
- S0.3 fallisce e S0.4 passa con token silenzioso a D+8: **P2**, con avviso
  esplicito all'utente sulla schermata "non verificata".
- S0.4 richiede il riconsenso ogni 7 giorni: decide l'utente fra P2 con
  riconsenso settimanale, **P3**, o il rinvio della condivisione fra account (il
  sync fra dispositivi dello stesso account funziona comunque con `drive.file`).
- S0.1 fallisce: si ferma anche il backup su Drive, da capire prima di C2.

C3 non dipende da S0 e procede in parallelo; C4 e C5 sì.

*Emendato (E10): S0 non è stato eseguito come da protocollo; la prova di
S0.4 su due account è riuscita salvo la durata a D+8, e l'utente ha scelto
P2 senza provare S0.3.*

## Piano della fase C

Esecuzione **multi-agente** consigliata, con orchestratore Opus: i task HIGH
toccano invarianti di integrità dei dati, gli altri sono implementazione con
requisiti chiusi da questo ADR. Tutto tranne F0 parte dopo l'accettazione.

| ID | Task | Rischio | Agente / effort | Dipende da |
|---|---|---|---|---|
| A0 | Note di stato incrociate in ADR-01/04/05 e nel README | LOW | operator / low (testo fornito) | accettazione |
| F0 | Fix del loop dell'auto-backup (D4) | STANDARD | implementer / medium | nessuna: subito, indipendente dall'ADR |
| C0 | `docs/drive-setup.md` ripristinato e corretto (D8) | STANDARD | implementer / medium | accettazione |
| C1 | Autenticazione: `google_sign_in` 7.2 (`attemptLightweightAuthentication`, `authorizationForScopes` silenzioso, `authorizeScopes` solo da UI), client http con header chiesti **a ogni richiesta**, su 401 `clearAuthorizationToken` e un solo retry, `disconnect`; fake per i test. Nessuna dipendenza da `extension_google_sign_in_as_googleapis_auth` | STANDARD | implementer / medium | C0 (prova su dispositivo) |
| S0 | Spike | esplorativo | implementer prepara, utente esegue, architect valuta | C0, C1 |
| R1 | Stamp monotono in `sync_write.dart` e insert centralizzati, con test (riga "dal futuro", insert) | HIGH | architect / high | nessuna |
| C2 | `DriveBackupStorageClient`, scelta della destinazione, migrazione `from: 3`, gate dell'auto-backup, `kind` degli errori e `authorizationRequired`, restore che preserva le impostazioni del dispositivo, UI | HIGH | architect / high | C1, F0 |
| C3 | Motore di sync: migrazione `from: 4` (`sync_state`, trigger, normalizzazione e seed delle built-in), ordine LWW, apply verbatim, ciclo, stub e purge FK-aware, payload e validazione, Unisci/Sostituisci, restore con nuovo `device_id` e cursori azzerati, `SyncTransport` con fake a sovrascrittura, test di convergenza con 2–3 dispositivi simulati | HIGH | architect / xhigh | R1, F0; C2 solo per il numero di schema |
| C4 | `DriveSyncTransport` (file, `version`, download e upload, permessi) con lo scope deciso da S0 (*emendato, E4: fatto prima di S0*) | STANDARD | implementer / medium | C1, C3, S0 |
| C5 | UI di condivisione e `SyncScheduler` (debounce sui cambi locali, al resume, periodico in foreground, verifica a 60 secondi, flush al passaggio in background, pausa durante il restore; nessun job in background, come `BackupScheduler`) | STANDARD | implementer / medium | C2, C4 |
| C6 | Revisione end-to-end: audit degli invarianti, script di prova manuale a due dispositivi, anti-loop fra backup e sync | HIGH | architect / high | C5 |

Scenari minimi dei test di convergenza di C3: modifiche concorrenti sulla stessa
riga; un dispositivo con l'orologio avanti di un'ora; cancella contro modifica;
cancella categoria contro aggiungi prodotto; upload concorrenti con
sovrascrittura; dispositivo che torna dopo più di 90 giorni; restore su un
membro; join con Unisci e con Sostituisci; built-in rinominata su un dispositivo
e intatta su uno installato dopo. In ciascuno si verifica che lo stato finale sia
identico su tutti i dispositivi e che dopo la convergenza nessuno carichi più.

## Decisioni all'accettazione (2026-12-13)

L'utente ha approvato l'ADR nel suo insieme, con queste risposte alle domande
aperte:

1. Modello a file unico (D3), ordine P1, P2, P3 e protocollo dello spike S0:
   approvati. Lo spike S0 richiede due account e due telefoni fisici e va
   eseguito dall'utente; resta da fissare quando.
2. Schermata di consenso pubblicata *In production* (D2, D8): approvata.
3. Unisci/Sostituisci sempre chiesto quando ci sono dati locali, senza
   default (D6): approvato.
4. "Il restore riporta indietro il dispositivo, non la dispensa" (D7):
   approvato con l'ADR; "ripristina e propaga" resta un TODO.
5. La soglia "in scadenza" resta **per dispositivo**: non entra nel payload
   condiviso.
6. Un solo account Google per installazione: confermato. Una sola
   destinazione di backup alla volta e retention locale dei tombstone a 90
   giorni: approvate con l'ADR.

## Emendamenti dall'implementazione (C1–C6, 2026-12-13)

Deviazioni dal testo sopra emerse nei task C1–C5 e decisioni prese nella
revisione C6. Il testo delle sezioni precedenti resta com'era all'accettazione;
dove non vale più rimanda qui.

**E1 — Soglia "in scadenza" in `status_rules`, non in `app_settings`.** La
soglia letta dall'app è `status_rules.threshold_days`
(`app_settings.expiring_threshold_days` non è letta da nessuno). Resta per
dispositivo (decisione 5) come **colonna locale** (`deviceLocalColumns` in
`sync_schema.dart`): non è nel file, non entra nell'ordine LWW, l'applier non la
scrive mai su una riga esistente, cambiarla non timbra i metadati e il trigger
di cattura la ignora (`NEW.updated_at IS NOT OLD.updated_at`, raffinamento di
D4.2). Conseguenza decisa in C6: il restore la **preserva** come le
impostazioni (`PreservedDeviceState.statusThresholds`), perché D7 esclude dal
ripristino la configurazione del dispositivo; prima di C6 la prendeva dallo
snapshot.

**E2 — `+1` è un secondo; nomi degli helper.** drift salva i `DateTime` in
secondi unix, quindi lo stamp `MAX(:now, updated_at + 1)` avanza di un secondo,
e gli helper rifiutano la codifica testuale. Gli insert centralizzati si
chiamano `syncInsertable` (anche per il seed) e `insertSyncRow`. In C6
`stampSyncMetadata`, `softDeleteRow` e `restoreRow` ricavano il nome SQL dalla
tabella (`TableInfo` di una tabella `SyncColumns`) invece di riceverlo a parte,
e `userColumnsOf` rifiuta un `deleted_at` in un companion di update: il
tombstone cambia solo con soft delete e restore.

**E3 — REST con `http`, non `googleapis`.** Backup e dispensa chiamano Drive v3
direttamente: `AuthorizedHttpClient` ripete un 401 solo per richieste
riproducibili, che `googleapis` non usa; gli header restano raggiungibili;
nessuna dipendenza nuova. `DriveHttpException` e `isNetworkError` sono comuni ai
due adapter (C4); la classificazione degli errori del backup è invariata.

**E4 — C4 e C5 prima di S0; P2 come opzione di build.** S0 non è ancora stato
eseguito. Il trasporto e la UI usano `drive.file`; P2 è disponibile solo come
opzione di compilazione `--dart-define=SYNC_DRIVE_SCOPE=full`, **spenta per
default**, che chiede `drive` per le sole operazioni della dispensa (il backup
resta su `drive.file`). P1 (Picker) non è implementato. La scelta fra P1, P2
e P3, aperta a questo punto, è registrata in **E10** (P2, default `drive`;
l'opzione di build ora è `SYNC_DRIVE_SCOPE=file`). Con P2 la cartella
`Open Fridge Manager` può essere creata dalla dispensa con un token `drive`;
che `drive.file` la veda poi per il backup (stessa app, scope diverso) è
atteso ma non verificato: `docs/drive-checklist.md`, passo 16.

**E5 — Secondo account con `drive.file`: 404.** Un account invitato che non ha
creato il file non lo vede con `drive.file` finché non c'è il Picker: l'unione
fallisce con "dispensa non accessibile" (`notFound`). È il limite atteso di D2,
documentato in `docs/drive-setup.md`; oggi la condivisione affidabile è fra
dispositivi dello stesso account. *Emendato (E10): verificato su dispositivo;
vale ora solo per le build con `SYNC_DRIVE_SCOPE=file`.*

**E6 — File nel cestino = `notFound`.** Drive continua a servire un file
cestinato a chi vi aveva accesso; per la dispensa il cestino del proprietario
vale come eliminazione (D6), quindi `fetchVersion` lo tratta come assente e il
sync va in pausa con i dati locali intatti.

**E7 — Scheduler e UI (C5).** Debounce 15 s dopo un cambio locale; controllo
periodico ogni 5 min solo in primo piano; verifica 60 s dopo un upload; al
ritorno in primo piano un ciclo; al passaggio in background il debounce
pendente parte subito. Dopo `authorizationRequired` i cicli automatici si
fermano e il resume riprova al più ogni 15 min, finché l'utente non agisce.
Nessun job in background. Il foglio di condivisione di Android è rinviato:
l'invito passa dalla mail di Drive e da "Copia codice"/"Copia link".

**E8 — Race residua sul purge.** Un membro purga un tombstone solo se la
versione del file appena letta lo contiene con la stessa chiave, solo in un
ciclo senza upload e non se l'ha appena applicato (deve averlo visto in due
letture). Resta una finestra: un altro dispositivo che carica un file calcolato
su una lettura precedente in cui il tombstone non c'era (e che non ha la riga)
lo toglie dal file proprio mentre questo dispositivo lo purga; un terzo
dispositivo con la riga ancora viva la farebbe risorgere. Richiede un tombstone
di oltre 90 giorni entrato nel file da poco e due scritture concorrenti:
accettato, con la cronologia delle revisioni di Drive come rete.

**E9 — Decisioni della revisione C6.**

- *Nessuna UI di Google in background.* `attemptLightweightAuthentication`
  non è silenzioso su Android (vedi la tabella di *Cosa è verificato*). I
  token per backup e sync vengono ora solo da `authorizationForScopes`: legato
  all'account se c'è stata una connessione nello stesso processo, senza account
  altrimenti. Rischio accettato in cambio: su un telefono con più account Google
  la richiesta senza account potrebbe non sapere quale usare e rispondere
  `null`; si vede come "Riconnetti", non come una finestra inattesa. Da
  verificare a mano (passo 14 della checklist).
- *Righe cancellate referenziate (D3).* Home, Inventario, Panoramica e
  Dettaglio risolvono categorie e posizioni includendo quelle eliminate: un
  prodotto in una posizione cancellata da un altro membro restava fuori da Home
  e Inventario (pur contato) e il Dettaglio andava in assert sul dropdown. Ora
  il prodotto resta visibile con "nome (eliminata)", i filtri offrono la riga
  eliminata finché un prodotto la usa, e il salvataggio dal Dettaglio impone
  una categoria e una posizione vive. La scansione non archivia mai un nuovo
  lotto in una posizione o categoria eliminata (posizione predefinita della
  categoria, lotto clonato, ultima posizione della sessione).
- *Purge per chi non è membro: non agganciato.* `purgeLocalTombstones()`
  esiste ma nessuno lo chiama. Agganciarlo cancellerebbe fisicamente tombstone
  che possono ancora servire: chi esce da una dispensa, cancella righe e vi
  rientra con Unisci dopo 90 giorni le vedrebbe risorgere dal file. Il costo di
  non purgare è lo stato di prima di ADR-11 (ogni consumo lascia un tombstone,
  qualche centinaio di byte). Se un giorno servirà, va agganciato solo al
  database, al più una volta al giorno, e non dipendere dalla configurazione
  Google.

**E10 — Scope della dispensa condivisa: P2, `drive` per default (decisione
dell'utente, 2026-12-13).**

*Contesto.* Lo spike S0 non è stato eseguito come da protocollo. L'utente ha
provato su due telefoni reali una build `SYNC_DRIVE_SCOPE=full` (E4) e una
build di default (`drive.file`). Verificato su dispositivo:

- con `drive`, un secondo account Google è entrato nella dispensa dopo essere
  stato **invitato dall'app**, e la sincronizzazione fra i due telefoni
  funziona **nei due sensi**;
- senza invito il solo codice, o il solo link, danno 404: è voluto (l'invito
  è il solo modo di dare accesso), ma la schermata non lo faceva capire;
- con `drive.file` il secondo account non entra, nemmeno invitato (E5).

Non verificato: per quanti giorni il token di `drive` resta ottenibile in
silenzio con il consenso *In production* (il D+8 di S0.4); che un account con
il solo backup non veda mai la schermata "non verificata" (garantito dal codice
e dai test, non osservato su un terzo account); che `drive.file` veda per il
backup la cartella `Open Fridge Manager` creata dalla dispensa con `drive`
(E4, checklist passo 16), ora il caso comune per chi crea prima la dispensa.
Se non la vedesse, il backup creerebbe una seconda cartella: nessun dato perso.

*Decisione.* **P2.** Lo scope `drive` diventa il default delle **sole**
operazioni della dispensa condivisa (creare, cercare, unirsi, invitare,
sincronizzare, riconnettere). Il backup resta su `drive.file`
(`defaultGoogleScopes`), quindi chi usa solo il backup non si vede mai
chiedere `drive`. L'opzione di build `--dart-define=SYNC_DRIVE_SCOPE=file`
riporta la dispensa a `drive.file`; `full`, il nome dell'opzione di prova di
E4, equivale al default; ogni altro valore vale come `file`, perché un errore
di battitura non deve mai finire per chiedere lo scope più ampio. Il codice
continua a non elencare nulla fuori dalle cartelle dell'app (D2).

*Costi accettati.* L'app può leggere e cancellare **tutto** il Drive di ogni
membro che concede `drive`; senza verifica di Google, schermata "app non
verificata" a chi crea o raggiunge una dispensa e tetto di **100 utenti**; la
durata dell'accesso silenzioso è da misurare (se scade, compare *Riconnetti*,
mai una finestra non richiesta).

*Alternative scartate.* **P1** (`drive.file` + selettore di file di Google)
avrebbe evitato lo scope restricted, ma è scartata **senza essere stata
provata**: richiede il flusso nel browser e una pagina di redirect, con
fattibilità su Android non confermata (S0.3), mentre P2 è già verificata sul
caso reale. **P3** (un account unico per la famiglia) mette un account altrui
fra quelli di ogni telefono. Restare su `drive.file` per default lascia la
condivisione fra account diversi non funzionante (E5).

*Conseguenze.*

- **Chi aggiorna** essendo già in una dispensa con il solo `drive.file`: il
  token silenzioso per `drive` è `null` (`authorizationForScopes` non apre
  mai UI), il primo ciclo e la lettura del file falliscono con
  `authorizationRequired`, i cicli automatici si fermano (E7) e la sezione
  Condivisione mostra **Riconnetti**; premendolo si concede `drive` e il sync
  riparte. Appartenenza e dati locali restano. Nessuna UI di Google compare
  da sola (test `sharing_section_test.dart`).
- UI e testi (it/en): l'invito viene prima del codice e dice che **l'accesso
  lo dà l'invito**, all'email dell'account Google usato nell'app sul telefono
  dell'altra persona; codice e link servono solo a chi è già stato invitato;
  la finestra del codice lo ripete e mostra l'account in uso; l'errore di chi
  si unisce senza accesso chiede di farsi invitare. L'avviso sul limite di
  `drive.file` resta solo nelle build `file`. Nessun accesso "chiunque abbia
  il link": l'invito resta un permesso `type: user`.
- `docs/drive-setup.md` e `docs/drive-checklist.md`: `drive` va dichiarato in
  *Data Access*; nessuna opzione di build da passare.

## Consequences

- (+) Il backup su Drive esiste (I6), off-site per costruzione e visibile
  all'utente; la destinazione SAF resta, senza configurazione.
- (+) La condivisione non richiede un server: il Drive del proprietario *è* il
  punto d'incontro.
- (+) Il motore di sync non dipende dalla scelta dello scope: la scelta (P2,
  E10) ha toccato solo gli scope chiesti e i testi della UI.
- (+) L'anti-loop è strutturale: un apply remoto non può diventare un cambio
  locale, e un restore non può ripubblicare stato vecchio come nuovo.
- (+) Chiusi i TODO di ADR-01 e il difetto delle built-in, che avrebbe reso
  sbagliato il primo merge con un dispositivo installato dopo.
- (−) Torna la configurazione Google Cloud che ADR-05 aveva eliminato, con in
  più un client Web; ma solo per chi vuole Drive.
- (−) Un ciclo con modifiche trasferisce l'intero stato (centinaia di KB); senza
  modifiche costa una chiamata di metadati.
- (−) Upload concorrenti si sovrascrivono: perdita temporanea finché chi ha
  perso la corsa si risincronizza, definitiva per il file se non lo fa più.
- (−) Un orologio sbagliato vince i conflitti concorrenti (non la causalità).
- (−) Il restore non riporta indietro la dispensa; un membro rimosso conserva la
  propria copia; ogni restore cambia `device_id`.
- (−) Un aumento di `payloadVersion` obbliga tutti i membri ad aggiornare l'app.
- (−) Gli stub crescono senza limite (circa 150 byte per cancellazione).
- (−) `drive.file` non vede uno snapshot caricato a mano nella cartella di
  backup: si ripristina via SAF, dopo averlo scaricato.
- (−) Con P2, ora il default (E10): schermata di app non verificata, tetto di
  100 utenti, accesso dell'app all'intero Drive dei membri; durata
  dell'accesso silenzioso a `drive` nei giorni ancora da verificare.
- (−) Dopo F0 cambiare un'impostazione non programma più un backup.
- (−) Chi era già in una dispensa con il solo `drive.file` deve premere
  *Riconnetti* una volta dopo l'aggiornamento (E10).
- TODO: "ripristina e propaga" per riportare indietro la dispensa (HIGH);
  verificare a D+8 che il token di `drive` si ottenga ancora in silenzio
  (E10; ex S0.4);
  compattazione degli stub molto vecchi; opzione "solo Wi-Fi"; avviso per
  timestamp molto nel futuro; rivalutare i log per dispositivo se S0.6 è
  positivo e il volume lo giustifica.

## Alternatives rejected

### Log append-only per dispositivo in una cartella condivisa

- **Why rejected**: ogni dispositivo deve leggere file creati da *altri*
  account, cioè esattamente ciò che con `drive.file` non è confermato: il
  modello funzionerebbe solo con P2 o con un esito positivo di S0.6, legando il
  pezzo più rischioso alla domanda più incerta. Aggiunge cursori per peer,
  segmenti, compattazione, pulizia delle incarnazioni ritirate e gestione dei
  segmenti cancellati mentre un peer li legge. Il suo vantaggio — nessuna
  scrittura concorrente sullo stesso file — non vale quel prezzo per un nucleo
  familiare, e il file unico ripara le sovrascritture con il merge stesso.

### `drive.appdata` per il backup

- **Why rejected**: file invisibili all'utente (contro ADR-05) e non
  condivisibili; `drive.file` è altrettanto non sensibile e li lascia vedere.

### Scope `drive` come default

- **Why rejected**: restricted, e accesso dell'app all'intero Drive di ogni
  membro; resta solo come fallback P2, chiesto a chi attiva la condivisione.
  *Emendato (E10): resta scartato come default **dell'app** (il backup non lo
  chiede mai), ma è diventato il default delle operazioni della dispensa.*

### SAF `ACTION_OPEN_DOCUMENT` su un singolo file Drive come trasporto, senza OAuth

- **Why rejected**: il contenuto passa per la cache dell'app Drive, che carica
  quando vuole: niente `version`, nessun modo di sapere se un upload è avvenuto
  o se si legge una copia vecchia, scrittura del provider non verificata.

### Un backend (Firebase o un server proprio)

- **Why rejected**: un servizio da gestire e un terzo che vede i dati, contro
  l'impostazione offline-first e senza server; l'utente ha scelto Drive.

### Altre regole di ordinamento LWW

- **Why rejected**: `sync_version` prima di `updated_at` fa vincere chi ha
  modificato più volte, non chi ha modificato per ultimo; `updated_at` senza
  stamp monotono annulla al sync successivo la modifica fatta su una riga
  arrivata da un orologio avanti; un Hybrid Logical Clock chiede una colonna
  nuova su ogni tabella per un beneficio che, a questa scala, lo stamp monotono
  già dà.

### Backup su entrambe le destinazioni insieme

- **Why rejected**: raddoppia stati di errore e UI per un bisogno non espresso;
  una destinazione alla volta, cambiabile.

Le alternative di dettaglio — cattura dei cambi nei metodi Dart (D4), restore
che conserva il `device_id` (D7), orizzonte temporale di purge e riparazione
automatica dei riferimenti (D3) — sono scartate, con il motivo, nel punto in cui
la decisione è presa.

## References

- `lib/data/backup/` (`backup_storage_client.dart`, `backup_service.dart`,
  `backup_providers.dart`, `auto_backup_provider.dart`, `backup_scheduler.dart`)
- `lib/features/settings/backup_destination_controller_impl.dart`
- `lib/data/db/sync_write.dart`, `tables/sync_columns.dart`,
  `tables/app_settings.dart`, `daos/`, `seed/seed_data.dart`,
  `migrations/schema_migrations.dart`, `app_database.dart`
- `test/backup/auto_backup_activation_test.dart`
- `7ff1369:lib/data/drive/` e `7ff1369:docs/drive-setup.md`; rimozione in
  `399087f`
- `google_sign_in` 7.2.0, `google_sign_in_android` 7.2.16, `googleapis` 16.0.0
- ADR-01, ADR-04, ADR-05, ADR-06; `docs/storico/20261211 open issues.md`
