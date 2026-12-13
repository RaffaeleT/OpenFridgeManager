# ADR-04 / ADR-20260813-backup-drive-snapshot: Backup e restore su Google Drive come snapshot integrale

**Date**: 2026-08-13
**Status**: superseded
**Superseded by**: ADR-05 (`0005-backup-saf-cartella-utente.md`), 2026-08-14

> **Nota di stato (2026-12-13).** [ADR-11](0011-google-drive-backup-e-sync-condiviso.md)
> aggiunge un sync multi-dispositivo accanto al backup: "snapshot integrale, non
> sync" resta il modello del backup, ma non è più l'unico modello
> multi-dispositivo. Invariante del restore, mitigazioni, `VACUUM INTO` e
> debounce restano in vigore.

> **Nota di stato (2026-08-14).** ADR-05 sostituisce questo ADR su
> **destinazione** (una cartella scelta dall'utente via Storage Access
> Framework, non `appDataFolder` su Google Drive), **modello di
> autorizzazione** (un grant SAF persistito, non OAuth con scope
> `drive.appdata`), **visibilità del file** (gli snapshot sono visibili e
> manipolabili dall'utente) e **retention** (configurabile, con `0` =
> "conserva tutto"). In particolare, il rifiuto dello scope `drive.file`
> motivato più sotto è stato **deliberatamente invertito**: ADR-05 accetta
> quel costo come prezzo della proprietà dell'utente sui propri dati, e
> spiega con quali mitigazioni.
>
> Restano invece **in vigore, invariate**: lo snapshot integrale invece del
> sync, `VACUUM INTO`, la predisposizione al merge LWW, il debounce, e
> soprattutto l'**invariante del restore** ("in ogni istante esiste su disco
> almeno un database completo e apribile") con tutte le mitigazioni della
> tabella *Rischi del restore e mitigazioni* qui sotto, che ADR-05 conserva
> per riferimento invece di riscriverle.
>
> Il testo che segue è conservato **così com'era**: è la ragione storica della
> scelta di allora, e serve a leggere ADR-05. Alcuni percorsi di file citati
> nelle *References* non esistono più (rinominati o eliminati dal refactoring
> SAF) e sono annotati come tali in fondo; il resto del contenuto non è stato
> modificato.

> Nota sull'identificatore: vedi la nota in ADR-01 riguardo alla coesistenza
> della numerazione `ADR-0N` richiesta dal piano e del formato
> `ADR-YYYYMMDD-slug` del template preesistente.

## Trigger

Task T11 del piano esecutivo v1: dare all'utente un backup del proprio
inventario sul suo Google Drive, e la possibilità di ripristinarlo su un
dispositivo nuovo o dopo una disinstallazione.

## Context

Il database SQLite locale è la sorgente di verità (ADR-01) e oggi vive solo
sul dispositivo: una disinstallazione, un telefono perso o un factory reset
cancellano mesi di inventario senza alcuna via di recupero. Il backup è quindi
l'unica rete di sicurezza dell'app.

ADR-01 ha già predisposto lo schema al sync multi-dispositivo — ogni riga
sincronizzabile porta `updated_at`, `deleted_at`, `sync_version`,
`source_device_id` — ma ha esplicitamente lasciato aperto (TODO) l'algoritmo di
merge. Implementare quel merge significa progettare la riconciliazione di due
storie divergenti, i tombstone, l'ordinamento causale tra device con orologi
non sincronizzati, e testarne i casi patologici: è un progetto a sé, non un
task della v1.

Il vincolo dominante è però un altro: il **restore è l'unica operazione
dell'app che distrugge dati che l'utente non può recuperare**. Sostituire il
file del database mentre drift lo tiene aperto su un isolate separato, o
lasciarlo a metà perché il processo è stato ucciso, produce corruzione
silenziosa o la perdita totale dell'inventario — in cambio di un'operazione che
l'utente ha chiesto una volta sola.

## Decision

La v1 fa **backup a snapshot integrale, non sync**: `VACUUM INTO` produce una
copia consistente dell'intero database, che viene caricata come singolo file
nella cartella nascosta `appDataFolder` del Drive dell'utente, con scope OAuth
minimo `drive.appdata` richiesto in modo incrementale. Il restore **sostituisce
integralmente** il database locale, previa validazione, con una sequenza di
rename che garantisce che in ogni istante esista su disco almeno un database
completo e apribile. Vengono conservati gli ultimi **5** snapshot.

## Come si arriverà al merge senza migrazione distruttiva

Questa decisione **non chiude** la porta al sync: la lascia esattamente dove
ADR-01 l'ha messa. Gli snapshot della v1 contengono già, riga per riga, i
quattro campi necessari alla riconciliazione, perché sono nello schema dal
giorno 1 e `VACUUM INTO` copia il database così com'è. Di conseguenza un
domani il merge last-writer-wins potrà essere costruito sopra i dati già
prodotti dalla v1, senza migrazione distruttiva e senza righe "cieche":

- `updated_at` fornisce l'ordinamento LWW tra due versioni della stessa riga;
- `source_device_id` è il tiebreaker deterministico quando due device scrivono
  con lo stesso timestamp (orologi allineati al secondo);
- `deleted_at` (soft delete) rende una cancellazione un fatto propagabile
  invece che un'assenza, che è ciò che permette a un peer di applicarla;
- `sync_version` permette di riconoscere se una riga è già stata riconciliata.

Il passaggio a un modello merge sarà quindi un cambio di *algoritmo di
riconciliazione*, non di *forma dei dati*: gli snapshot già caricati restano
leggibili e utilizzabili come stato di partenza.

## Consequences

- (+) Il backup è concettualmente banale e quindi verificabile: un file, un
  upload, un download. Nessuna riconciliazione significa nessuna classe di bug
  di riconciliazione — e i bug di sync sono, per natura, quelli che si
  manifestano come perdita di dati mesi dopo, sul dispositivo di un utente,
  senza log.
- (+) `VACUUM INTO` produce una copia **transazionalmente consistente** mentre
  l'app continua a funzionare, prendendo solo un read lock: nessuna finestra in
  cui l'utente debba "stare fermo" durante il backup, e nessun rischio di
  catturare una pagina mezza scritta come farebbe una copia byte a byte.
- (+) Lo scope `drive.appdata` è il minimo che consenta un backup: anche una
  compromissione totale dell'app non dà accesso ai documenti o alle foto
  dell'utente. È inoltre uno scope non "restricted", quindi non richiede la
  verifica Google che `drive` farebbe scattare.
- (+) Il restore è protetto da validazione *prima* di toccare qualsiasi cosa e
  da rollback *dopo*: i due casi in cui l'utente perderebbe tutto (snapshot
  corrotto, riapertura fallita) sono entrambi coperti da test.
- (−) **L'ultimo restore vince**: il modello snapshot non fonde nulla. Se
  l'utente usa due dispositivi, ripristinare su A uno snapshot fatto da B
  sostituisce l'inventario di A, comprese le modifiche fatte su A dopo quello
  snapshot. Accettato per la v1 perché lo scenario dominante di questa app è
  **un utente, un frigo, un telefono**, e perché il caso multi-dispositivo
  senza merge è comunque meglio servito da "posso ripristinare tutto" che da
  "non ho backup"; la UI di restore lo dichiara esplicitamente prima di
  procedere, così la perdita è una scelta informata e non una sorpresa.
- (−) Le modifiche fatte dopo l'ultimo snapshot non sono recuperabili: il
  debounce di 2 minuti e il `flush()` al passaggio in background restringono la
  finestra, ma non la annullano. Inerente a qualunque backup periodico.
- (−) Lo snapshot è l'intero database: cresce con l'inventario e viene
  ricaricato per intero a ogni backup, il che consuma dati e quota. Mitigato
  dal debounce (una raffica di modifiche costa un solo upload) e dalla
  retention.
- (−) Gli snapshot in `appDataFolder` sono invisibili all'utente nella UI di
  Drive: non può ispezionarli né recuperarli a mano. Accettato — e anzi
  voluto — perché un file di database che l'utente può spostare o cancellare
  per sbaglio è esattamente il modo in cui un backup smette silenziosamente di
  esistere.
- TODO: quando si implementerà il merge (TODO aperto da ADR-01), rivalutare se
  lo snapshot integrale debba restare come meccanismo di *disaster recovery*
  accanto al sync incrementale; probabilmente sì, per lo scenario "telefono
  perso".

## Retention: 5 snapshot

Vengono conservati i **5** snapshot più recenti
(`DriveBackupService.defaultRetainedSnapshots`); i più vecchi vengono eliminati
dopo ogni upload riuscito.

La costante è un compromesso tra quota Drive e profondità di recupero.
Conservarne **uno solo** sarebbe la scelta peggiore possibile: un backup
automatico fatto *dopo* un errore dell'utente (una cancellazione in blocco
sbagliata) sovrascriverebbe l'unica copia buona prima che l'utente si accorga
del problema — è il modo più comune in cui un sistema di backup fallisce il
proprio scopo. Cinque coprono i casi realistici: un errore notato dopo qualche
sessione, o un dispositivo sostituito dopo un paio di giorni. Molti di più
moltiplicherebbero un file di svariati megabyte dentro i 15 GB che l'utente
condivide con Gmail e Foto.

La pulizia gira **dopo** un upload riuscito e mai prima: eliminare per primi
gli snapshot vecchi lascerebbe l'utente, in caso di upload fallito, con meno
backup di quanti ne avesse in cambio di nulla. I fallimenti della pulizia sono
ignorati: la retention è manutenzione, e un backup caricato correttamente non
deve risultare fallito perché non si è riusciti a *cancellare* un file vecchio.

## Rischi del restore e mitigazioni

Il restore è la parte pericolosa, ed è progettata attorno all'invariante:
**in ogni istante esiste su disco almeno un database completo e apribile**.

| Rischio | Mitigazione |
|---|---|
| Il file scaricato non è un database (pagina di errore, download troncato) | Validazione dei **byte** prima di qualsiasi swap: magic header `SQLite format 3`, `PRAGMA integrity_check`, presenza delle tabelle dell'app. Il nome del file su Drive non è mai considerato attendibile. |
| Lo snapshot viene da una versione **più recente** dell'app | `PRAGMA user_version` confrontato con `kSchemaVersion`: uno schema maggiore è **rifiutato**, perché le migrazioni girano solo in avanti e il ripristino lascerebbe l'utente con un database illeggibile *e* i dati precedenti già persi. |
| Il file viene sostituito mentre drift lo tiene aperto | `beforeSwap()` invalida `databaseProvider` e attende la chiusura: drift esegue SQLite su un isolate separato, e spostare il file sotto una connessione viva corromperebbe entrambi. |
| Il processo muore a metà swap | Sequenza di soli `rename` (atomici dentro la stessa directory) con copia di sicurezza `.pre-restore`; `recoverIfInterrupted()` all'avvio ripristina il caso "database assente, copia presente". |
| Lo swap fallisce (spazio esaurito, permessi) | `swapIn` rimette al suo posto l'originale e rilancia; il chiamante riapre e riporta un `Result.failure` tipizzato. |
| Il database ripristinato **passa la validazione ma non si apre** | `rollback()` rimette l'originale e l'app riapre quello. È l'ultima linea di difesa, ed è coperta dal test più importante di T11. |
| WAL/SHM disallineati | I sidecar (`-wal`, `-shm`, `-journal`) del database uscente viaggiano **insieme** ad esso nella copia di sicurezza, e quelli rimasti accanto al path vivo vengono eliminati dopo lo swap: un `-wal` vecchio replayato su un `.db` nuovo produce corruzione silenziosa che supererebbe ogni controllo già fatto. |
| La riapertura di *recupero* fallisce a sua volta | Il fallimento viene inghiottito e l'operazione riporta comunque un `Result.failure`: il rollback è già avvenuto sul filesystem, e trasformarlo in un'eccezione non gestita priverebbe l'utente proprio del messaggio che gli dice che i suoi dati sono salvi. |

## Autenticazione: scope minimo e incrementale

L'app richiede il solo scope `drive.appdata`, che dà accesso a una cartella
nascosta per-app e a **nient'altro** del Drive dell'utente. Con
`google_sign_in` 7.x autenticazione e autorizzazione sono separate: lo scope
viene richiesto su `GoogleSignInAccount.authorizationClient`
(`authorizeScopes`), non al sign-in. `scopeHint` viene passato ad
`authenticate()` solo perché la piattaforma possa *unire* i due prompt quando
ci riesce, ma l'autorizzazione viene comunque riletta dall'authorization
client, perché il plugin documenta che l'hint può essere ignorato.

Questo rende gli scope **incrementali**: una feature futura che avesse bisogno
di `drive.readonly` potrà chiederlo sull'account già autenticato senza
invalidare né ri-chiedere quello attuale, e senza che l'utente debba concedere
oggi un permesso che serve domani.

## Alternatives rejected

### Sync incrementale con merge LWW già in v1

- **Why rejected**: è il TODO che ADR-01 ha esplicitamente lasciato aperto.
  Richiede di progettare riconciliazione, tombstone retention e ordinamento
  causale tra orologi non sincronizzati, con una superficie di test molto più
  ampia di quella di T11. I suoi bug si manifestano come perdita silenziosa di
  dati mesi dopo il rilascio. Rimandarlo non costa nulla in termini di dati,
  perché i campi necessari sono già scritti su ogni riga dalla v1.

### Sincronizzare riga per riga su Drive (un file per entità)

- **Why rejected**: moltiplica le chiamate API per una quota che Drive misura
  per richiesta, perde l'atomicità (un backup a metà è uno stato che nessuno
  sa interpretare) e reintroduce il problema del merge senza risolverlo.

### Scope `drive.file` invece di `drive.appdata`

- **Why rejected**: renderebbe gli snapshot visibili e manipolabili
  dall'utente nella UI di Drive; un file di database che l'utente può spostare
  o cancellare per sbaglio trasforma il backup in un problema di supporto. La
  cartella nascosta è più adatta a un artefatto che l'app gestisce da sola.

### Scope `drive` (accesso completo)

- **Why rejected**: sproporzionato rispetto al bisogno (una cartella di
  backup), e fa scattare la verifica Google per gli scope "restricted", con
  tutto ciò che comporta per un progetto che vuole restare semplice da
  configurare.

### Copiare il file del database invece di `VACUUM INTO`

- **Why rejected**: una copia byte a byte cattura qualunque pagina mezza
  scritta si trovi su disco in quel momento, e per significare qualcosa
  dovrebbe portarsi dietro anche il journal. `VACUUM INTO` dà una copia
  consistente e deframmentata senza fermare l'app.

### Sostituire il database senza copia di sicurezza (rename diretto)

- **Why rejected**: lascia una finestra in cui non esiste alcun database sul
  disco. Se il processo muore lì — o se il file ripristinato non si apre —
  l'utente resta senza nulla, che è precisamente l'esito che questa feature
  esiste per evitare.

### Backup automatico a ogni modifica, senza debounce

- **Why rejected**: lo scenario dominante è una raffica (si scaricano quindici
  prodotti dalla spesa in un minuto). Quindici upload di un file da svariati
  megabyte consumerebbero il piano dati e la quota dell'utente per produrre
  quattordici snapshot che nessuno vuole.

## References

I percorsi seguenti sono quelli **validi quando questo ADR è stato scritto**.
Il refactoring SAF (ADR-05) ne ha rinominati alcuni ed eliminati altri; la
colonna a destra dice dove guardare oggi.

| Riferimento originale | Oggi |
|---|---|
| `lib/data/drive/drive_backup_service.dart` | `lib/data/drive/backup_service.dart` |
| `lib/data/drive/database_file_swapper.dart` | invariato |
| `lib/data/drive/snapshot_validator.dart` | invariato |
| `lib/data/drive/backup_scheduler.dart` | invariato |
| `lib/data/drive/drive_auth.dart` | **eliminato** (non c'è più autenticazione) |
| `lib/data/drive/drive_providers.dart` | `lib/data/drive/backup_providers.dart` |
| `lib/data/db/database_providers.dart` | invariato |
| `test/drive/` | invariato |
| `docs/drive-setup.md` (configurazione Google Cloud lato utente) | **eliminato**: nessuna configurazione esterna è più necessaria |

- ADR-05 (`0005-backup-saf-cartella-utente.md`) — sostituisce questo ADR
- ADR-01 (`0001-schema-dati-e-predisposizione-sync.md`)
