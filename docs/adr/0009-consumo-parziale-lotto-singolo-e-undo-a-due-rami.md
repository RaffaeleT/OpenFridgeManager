# ADR-09: Consumo parziale su lotto singolo, risolto in transazione, con undo a due rami

**Date**: 2026-08-16
**Status**: accepted

## Trigger

L'app sapeva solo aggiungere e rimuovere un lotto per intero: chi beveva metà
bottiglia di latte doveva scegliere fra cancellare un prodotto che c'è ancora e
correggere la quantità a mano dalla pagina di dettaglio. Serviva un'azione
"consuma N unità" di primo livello.

## Context

`ProductItem.quantity` è un `double` e l'unità è testo libero (`pcs`, `g`, `l`,
...): non esiste un quanto minimo definito dall'app, e il consumo può essere
frazionario. Un consumo che porta la quantità a zero non deve lasciare la riga
in inventario, perché una riga a quantità nulla resta visibile, continua a
maturare lo stato di scadenza e può generare notifiche per un prodotto che non
c'è più.

La validazione esistente in `InventoryActions` rifiuta `quantity <= 0` sia in
`add` sia in `update`, quindi il percorso "porta la quantità a zero" non è
esprimibile come `update` e non deve diventarlo: sarebbe un buco nella
validazione riusabile da qualsiasi chiamante.

Ogni mutazione dell'inventario è già coperta da un undo via snackbar
(`detail_page.dart`, `scan_remove_body.dart`), che agisce **dopo**, quando la
riga può essere già cambiata. Un consumo però può finire in due stati diversi
(riga decrementata o tombstone), e i due stati si annullano in modi diversi.

Infine il decremento è una lettura seguita da una scrittura, cioè la forma
canonica del lost update, sullo stesso schema già documentato in
`sync_write.dart`.

## Decision

Introduciamo `InventoryActions.consume(id, amount, {now})`, che ritorna un
`ConsumeOutcome { before, after }` dove `after == null` significa lotto
rimosso; la lettura della quantità corrente, la decisione fra decremento e
soft delete e la scrittura avvengono **dentro un'unica transazione** nel DAO
(`ProductItemsDao.consume`), non nel servizio di dominio. L'azione opera su un
**singolo lotto** identificato per id, mai su un insieme di lotti dello stesso
prodotto, e la soglia di residuo `residualEpsilon = 1e-9` è dichiarata nel
dominio come costante di `InventoryActions`.

## Consequences

- (+) Due consumi concorrenti sullo stesso lotto non si perdono a vicenda: la
  serializzazione delle transazioni di scrittura di SQLite fa sì che il secondo
  legga il risultato del primo. Con lettura nel dominio e scrittura nel DAO,
  due consumi da 1 unità su un lotto da 3 leggerebbero entrambi 3 e
  scriverebbero entrambi 2, facendo riapparire silenziosamente un'unità.
- (+) Anche la scelta del ramo (decremento o cancellazione) è dentro la
  transazione, quindi non può essere presa su una quantità già obsoleta: è
  impossibile decidere "decrementa" e poi scrivere su una riga che nel
  frattempo un altro consumo ha svuotato.
- (+) `before` è sempre lo stato pre-mutazione restituito dalla transazione,
  quindi l'undo è ricostruibile dal solo risultato, senza rileggere il DB al
  momento del tap su "Annulla" — momento in cui la riga potrebbe già essere
  cambiata e una rilettura restituirebbe lo stato sbagliato.
- (+) La validazione `quantity <= 0` di `add`/`update` resta intatta:
  l'azzeramento è legittimo solo dentro `consume`, che lo traduce in soft
  delete anziché in una quantità nulla persistita.
- (+) `amount <= 0` (e `NaN`) è un `Result.failure` con messaggio presentabile,
  non una no-op silenziosa: un chiamante che passa 0 per un bug di parsing
  vede un errore invece di credere che il consumo sia riuscito.
- (−) L'undo del consumo parziale è un `update` della quantità, non un
  ripristino integrale dello snapshot: se fra il consumo e l'annullamento
  qualcun altro modifica **altri** campi della riga (nome, scadenza), quelle
  modifiche restano, e viene riportata indietro solo la quantità. È il
  comportamento voluto (l'undo annulla il consumo, non l'intera storia della
  riga), ma non è un rollback puntuale.
- (−) L'undo del ramo "svuotato" ripristina la quantità **precedente**, non
  zero: se nel frattempo la riga fosse stata ricreata o ripristinata da un
  altro percorso, `undoRemove` fallisce con "non è cancellato". Il fallimento
  è esplicito e presentabile, non silenzioso.
- (−) Il contratto di undo a due rami è a carico del chiamante: chi usa
  `consume` deve gestire entrambi i casi. Mitigato da `ConsumeOutcome.wasRemoved`,
  che rende la discriminazione esplicita invece di un `after == null` che si
  legge come un "non trovato".
- (−) La soglia `residualEpsilon` è un'unica costante per tutte le unità, che
  sono testo libero: non è tarabile per unità. Con 1e-9 il rischio è teorico
  (un microgrammo, un nanolitro), ma è un'assunzione da rivedere se un giorno
  le unità diventassero tipizzate e comparisse un'unità con quanti così fini.
- TODO: cablare `consume` nell'UI (pagina di dettaglio e/o modalità scan
  dedicata) con lo snackbar di undo a due rami; questo ADR copre il solo
  dominio.

## Alternatives rejected

### Leggere la quantità nel dominio e poi chiamare `update` o `softDelete`

- **Why rejected**: è esattamente il lost update descritto sopra. Il dominio
  non ha modo di aprire una transazione senza dipendere da Drift, e spostare
  la transazione nel servizio significherebbe far risalire l'infrastruttura
  del database dentro `domain/`. Tenendo lettura + decisione + scrittura nel
  DAO, l'atomicità è garantita dallo strato che possiede la connessione, e il
  dominio riceve indietro tutto ciò che gli serve (`before`, quale ramo è
  stato eseguito) senza una seconda lettura.

### Esprimere il consumo come `update(id, ProductItemChanges(quantity: nuova))`

- **Why rejected**: `update` rifiuta `quantity <= 0`, quindi il consumo totale
  non sarebbe esprimibile; rilassare quella validazione aprirebbe l'azzeramento
  a ogni chiamante di `update`, che è l'invariante che vogliamo mantenere. In
  più `update` prende la quantità **assoluta** calcolata dal chiamante: due
  chiamate concorrenti sovrascriverebbero l'una il risultato dell'altra anche
  se ciascuna fosse atomica, perché il valore è già stato deciso fuori.

### Consumo distribuito su più lotti dello stesso prodotto (FEFO automatico)

- **Why rejected**: richiederebbe una politica di selezione dei lotti (scadenza
  più vicina? inserito prima?), la gestione del consumo che attraversa più
  lotti e un undo multi-riga transazionale. Soprattutto, sceglierebbe **al
  posto dell'utente** quale confezione sta consumando, mentre l'utente ha in
  mano quella specifica: l'id del lotto è un'informazione che il chiamante ha
  già (l'ha aperto o scansionato) e che una politica automatica butterebbe via.
  L'azione su lotto singolo resta comunque il mattone su cui un eventuale FEFO
  futuro si costruirebbe.

### Rifiutare `amount > quantity` come errore di validazione

- **Why rejected**: la quantità registrata è una stima (spesso "1 pcs" per una
  confezione consumata a poco a poco). Chi dichiara di aver finito il prodotto
  non deve indovinare il numero esatto in archivio per farsi accettare
  l'azione; l'esito corretto in quel caso è comunque "il lotto è finito".
  L'errore rimane riservato al solo input privo di senso (`amount <= 0`).

### Confrontare il residuo con `<= 0` invece che con una soglia epsilon

- **Why rejected**: la quantità è un `double`. Consumare 0.1 tre volte da un
  lotto di 0.3 lascia ~5.6e-17: con `<= 0` la riga sopravvivrebbe come lotto
  fantasma, invisibile nella formattazione della quantità ma vivo per stato di
  scadenza e notifiche, e non eliminabile se non a mano. Il caso è coperto da
  un test dedicato.

### Arrotondare la quantità a un numero fisso di decimali dopo ogni consumo

- **Why rejected**: senza unità tipizzate non esiste un numero di decimali
  corretto per tutte (grammi e litri non hanno la stessa granularità), e
  l'arrotondamento modificherebbe un dato dell'utente a ogni operazione,
  accumulando deriva in direzione arbitraria. La soglia agisce solo al
  confine "finito / non finito" e non altera mai la quantità conservata.

## References

- `lib/domain/services/inventory_actions.dart` (`consume`, `ConsumeOutcome`,
  `residualEpsilon`)
- `lib/data/db/daos/product_items_dao.dart` (`consume`, transazione)
- `lib/data/repositories/product_items_repository_impl.dart` (`consume`)
- `lib/data/db/sync_write.dart` (stamp dei metadati di sync, stessa ragione di
  atomicità)
- `test/domain/inventory_actions_test.dart`
- ADR-01 (`0001-schema-dati-e-predisposizione-sync.md`): soft delete come
  tombstone e metadati di sync per riga, presupposti del ramo "svuotato"
