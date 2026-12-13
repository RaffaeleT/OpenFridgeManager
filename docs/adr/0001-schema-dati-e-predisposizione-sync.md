# ADR-01 / ADR-20260813-schema-dati-e-predisposizione-sync: Schema dati locale e predisposizione al sync multi-dispositivo

**Date**: 2026-08-13
**Status**: accepted

> **Nota di stato (2026-12-13).** [ADR-11](0011-google-drive-backup-e-sync-condiviso.md)
> chiude i due TODO di questo ADR (algoritmo di merge e retention dei tombstone):
> `sync_version` esce dall'ordinamento del merge e diventa informativo; le righe
> built-in portano una revisione e un `source_device_id` sentinella invece di
> timestamp e device del seed; `device_id` è immutabile per incarnazione del
> database, non per sempre. Restano in vigore `SyncColumns`, soft delete, id
> deterministici delle built-in e `off_product_cache` separata.

> Nota sull'identificatore: il piano esecutivo richiede la numerazione `ADR-01`
> con file `0001-*.md`, mentre `docs/adr/template.md` (preesistente) usa il
> formato `ADR-YYYYMMDD-slug`. Il titolo riporta entrambi per non rompere né il
> riferimento del piano né la convenzione già in repo.

## Trigger

Task T2 del piano esecutivo v1: definire lo schema Drift della persistenza
locale, sapendo che una release successiva introdurrà il sync dei dati sul
Google Drive dell'utente.

## Context

L'app è offline-first: il database SQLite locale è la sorgente di verità. La
roadmap prevede il sync su Drive, quindi lo stesso inventario verrà modificato
su più dispositivi che possono restare offline a lungo e riconciliarsi in un
secondo momento, senza un backend che arbitri i conflitti.

Aggiungere i metadati di sincronizzazione dopo aver pubblicato la v1 significa
una migrazione su dati reali: le righe già esistenti non avrebbero né
`updated_at` né una versione attendibile, e le cancellazioni avvenute prima del
sync sarebbero già andate perse in modo irrecuperabile. Le tassonomie
(locations, categorie, status rules) sono editabili dall'utente da Settings, e
i prodotti vi fanno riferimento tramite foreign key.

## Decision

Lo schema (`schemaVersion = 1`) include dal giorno 1, su tutte le tabelle
sincronizzabili, i quattro campi `updated_at`, `deleted_at`, `sync_version`,
`source_device_id` (mixin `SyncColumns`); le cancellazioni sono **soft delete**;
le righe built-in delle tassonomie hanno **id deterministici** e costanti; il
catalogo Open Food Facts vive in `off_product_cache`, tabella separata da
`product_items`.

## Consequences

- (+) Introdurre il sync non richiede una migrazione distruttiva: i metadati
  necessari alla riconciliazione esistono già su ogni riga scritta dalla v1.
- (+) Il soft delete rende una cancellazione un fatto propagabile: un peer che
  non ha mai visto sparire la riga può comunque applicarla. Abilita inoltre
  l'undo lato UI senza meccanismi aggiuntivi.
- (+) Gli id built-in deterministici fanno convergere due device sugli stessi
  primary key *per costruzione*, senza tabelle di mapping né euristiche di
  merge; come effetto collaterale il seed diventa naturalmente idempotente.
- (+) `off_product_cache` separata permette di sfruttare il catalogo per la
  futura lista della spesa e di conservare i dati OFF anche dopo il consumo
  dell'ultimo item.
- (−) Ogni tabella sincronizzabile paga 4 colonne di overhead anche finché il
  sync non esiste.
- (−) Le righe soft deleted restano nel database: serve una politica di purge
  (`purgeDeletedBefore`), che è sicura solo dopo che le cancellazioni sono state
  propagate a tutti i peer.
- (−) Ogni lettura deve filtrare `deleted_at IS NULL`; mitigato confinando il
  filtro nei DAO, unica via di accesso pubblica.
- TODO: definire l'algoritmo di merge vero e proprio (last-writer-wins su
  `updated_at` con `source_device_id` come tiebreaker) quando si implementerà il
  sync; questo ADR predispone i dati, non decide la strategia di risoluzione.
- TODO: decidere la retention dei tombstone prima di attivare il purge.

## Alternatives rejected

### Aggiungere i campi di sync solo quando servirà

- **Why rejected**: le righe scritte dalla v1 arriverebbero al primo sync senza
  `updated_at` attendibile e con le cancellazioni pregresse già perse; nessuna
  migrazione può ricostruire quell'informazione a posteriori.

### Hard delete + tabella separata di tombstone

- **Why rejected**: sposta il problema senza risolverlo (la tombstone table va
  comunque sincronizzata) e introduce il rischio di disallineamento tra le due
  tabelle; inoltre rende l'undo molto più costoso.

### Id casuali (uuid) anche per le righe built-in

- **Why rejected**: è il punto più critico. Con uuid random "Fridge" avrebbe id
  diverso su ogni device; al primo merge l'utente si troverebbe 8 location
  invece di 4, e ogni prodotto punterebbe al duplicato creato dal proprio
  device. Non esiste un modo affidabile per riconoscere a posteriori che due
  righe rappresentano lo stesso concetto built-in.

### Catalogo OFF dentro `product_items` (con un flag)

- **Why rejected**: mescola stato utente (cosa possiedo) e cache di un catalogo
  esterno, che hanno lifecycle opposti — la cache è rigenerabile e scade, il
  prodotto è dato utente la cui perdita è irrecuperabile. Impedirebbe inoltre
  alla lista della spesa di riferire prodotti non presenti in frigo.

### Timestamp come TEXT ISO-8601

- **Why rejected**: gli INTEGER unix si confrontano e ordinano con i normali
  operatori e sfruttano meglio l'indice su `expiry_date`, che è il pattern di
  query dominante dell'app. Conseguenza accettata: i `DateTime` tornano come
  istanti in timezone locale e con precisione al secondo.

### `syncVersion` come hash del contenuto

- **Why rejected**: un contatore monotono per record è più semplice da
  confrontare e permette di distinguere "modificato N volte" da "tornato per
  caso a un contenuto identico".

## References

- `lib/data/db/tables/sync_columns.dart`
- `lib/data/db/seed/builtin_ids.dart`
- `lib/data/db/sync_write.dart`
- `lib/data/db/app_database.dart`
- `lib/data/db/tables/off_product_cache.dart`
- ADR-02 (`0002-stato-prodotto-calcolato.md`)
