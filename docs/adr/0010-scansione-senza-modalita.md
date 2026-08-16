# ADR-10: Scansione senza modalità, guidata dal riconoscimento

**Date**: 2026-08-16
**Status**: accepted

## Trigger

La revisione UX del flusso di scansione: l'utente deve scegliere una delle tre
modalità *prima* di inquadrare, e ognuna delle tre ha un vicolo cieco che
l'utente scopre solo dopo aver scansionato.

## Context

La scansione è l'atto centrale dell'app ed è modellata al contrario di come la
si usa. Esistono tre schermate, scelte da tre FAB prima di sapere cosa si sta
guardando (`ScanMode { add, expiry, remove }`, rotta `/scan?mode=…`): `+` crea
sempre una riga nuova e non si accorge dei duplicati; 📅 fallisce con 0 match
("aggiungilo prima") e con più di un match ("aprilo dal dettaglio"); `−` fa
soft-delete dell'intera riga, cioè di tutte le unità insieme.

Il costo della triplicazione è già visibile nel codice: `recognizeExpiryDate` è
duplicato byte per byte fra `ScanAddController` e `ScanExpiryController`; lo
stesso passo OCR è reso come `IconButton` da 24 dp disabilitata in add e come
`FilledButton.icon` a tutta larghezza in expiry; tre widget listener del barcode
applicano tre politiche di debounce diverse; `_lastHandledBarcode` in
`scan_page.dart` non viene mai resettato, quindi riscansionare lo stesso codice
è un no-op silenzioso, e il listener delle detections non conserva la
`StreamSubscription` né la cancella in `dispose`.

I requisiti raccolti: sia il *sistema* a riconoscere cosa sta leggendo; una data
letta dopo un barcode si attacchi da sola al prodotto appena inserito; un
barcode già in inventario porti a una scelta aggiungi/togli con quantità, molto
semplice; un barcode sconosciuto sia un'aggiunta senza ulteriori domande.

## Vincolo tecnico accertato

Il riconoscimento continuo della data sulla stessa sessione fotocamera **non è
ottenibile** con `mobile_scanner` 7.4.0, e il motivo registrato in ADR-07 (la
risoluzione) non è quello vero: `cameraResolution` di default su Android è già
1920×1080. Il motivo reale, verificato nel sorgente nativo, è che i frame
**senza** barcode vengono scartati prima del platform channel — Android
`if (barcodeMap.isEmpty()) { imageProxy.close(); return }`, Apple
`if results.isEmpty { return }`. Un'etichetta con la data non ha un barcode
sopra, quindi quei frame per costruzione non arrivano mai a Dart. Non è
aggirabile da Dart a nessun livello: `BarcodeCapture.image` è JPEG, e
`InputImage.fromBytes` di MLKit non ha un membro compresso in
`InputImageFormat`.

Di qui la scelta di procedere a fasi. Questa è la **Fase 1**: soddisfa
integralmente i requisiti 2, 3 e 4, più il requisito 1 nella parte che pesa di
più — nessuna modalità da scegliere. La data resta a un tap, con lo scatto via
intent di ADR-07. La **Fase 2** (sostituire `mobile_scanner` con il plugin
`camera` e pilotare MLKit barcode + MLKit text su un unico stream YUV) è un
piano separato, che entra dietro l'interfaccia `BarcodeScanner` esistente senza
toccare la UI decisa qui.

## Decision

Sostituiamo le tre modalità con **una sola schermata di scansione** in cui il
sistema instrada ciò che riconosce: un barcode valido stabilisce il **fuoco**
(il prodotto in mano adesso), una data plausibile si applica al fuoco corrente,
e i due verbi *aggiungi* e *togli* restano sempre entrambi disponibili sul
pannello, con la quantità in uno stepper e il verbo stesso come commit.

La rotta diventa `/scan?intent=add|remove`, dove `intent` è un **orientamento e
non una modalità**: decide soltanto quale dei due verbi è `FilledButton` e quale
`OutlinedButton`, senza mai impedire l'altro.

### Il modello concettuale

Tre concetti sostituiscono le tre modalità:

- **L'obiettivo** — la fotocamera, sempre accesa, mai in modalità.
- **Il fuoco** — il prodotto in mano adesso, stabilito da un barcode. Data e
  quantità si attaccano a lui.
- **Il registro** — cosa si è fatto in sessione, con undo.

### Instradamento del riconoscimento

| Riconosciuto | Effetto |
|---|---|
| EAN/UPC valido | diventa il nuovo **fuoco** (debounce: stesso codice entro 3 s ignorato, e il debounce **si resetta**) |
| Testo che `ExpiryDateParser` risolve in data plausibile | applicato al **fuoco** corrente |
| Data senza fuoco | tenuta in sospeso, applicata al primo fuoco successivo |

Il discriminatore **non va scritto**: `ExpiryDateParser` è già esattamente
questo — finestra di plausibilità −2/+15 anni, preferenza per i prefissi
`SCAD`/`EXP`/`TMC`, rifiuto dei numeri di lotto, folding OCR `O→0`/`I→1`. Il
barcode si autovalida col checksum. Nessuna euristica nuova da mantenere.

### Gli stati della schermata

`enum ScanStep { hunting, lookingUp, choosing, focused, needsInfo }`, con
`ScanCameraSection` riusata così com'è (metà superiore, rettangolo di focus,
collasso a 48 dp dopo la lettura).

- **`hunting` → `lookingUp`**: suggerimento, poi spinner **con il barcode
  letto** — oggi durante la lookup OFF non compare alcun indicatore.
- **`choosing`** (barcode già in inventario): nome del prodotto, "Ne hai N · il
  primo scade il …" dove N è il **totale fra i lotti**, stepper con default `1`,
  e la coppia di verbi TOGLI/AGGIUNGI. Il verbo **è** il commit: nessun pulsante
  Conferma, snackbar con ANNULLA, caso comune a **un tap**. Zero form, perché il
  prodotto esiste già: nome, categoria, location e unità si clonano dal lotto
  esistente. `AGGIUNGI` crea un **lotto nuovo** (un acquisto nuovo ha una
  scadenza sua); premuto di nuovo mentre il fuoco è lo stesso incrementa quel
  lotto invece di crearne un altro, e la snackbar si accorpa. `TOGLI` consuma
  **FEFO** — il lotto che scade prima, non datati per ultimi — riusando
  l'ordinamento già scritto in `scan_remove_controller.dart:127-143`, estratto e
  non riscritto.
- **`focused`** (dopo il commit, o subito per un barcode sconosciuto): un
  barcode non in inventario con lookup OFF completa porta a **auto-add a zero
  tap**. Lo slot Scadenza è il protagonista del pannello, non un'icona
  disabilitata dentro un `Wrap`: `Scatta` → `createExpiryPhotoCapture` (ADR-07),
  `Scrivi` → `showManualDateDialog` (ADR-08), `Calendario` → `showDatePicker`,
  tutti già esistenti.
- **`needsInfo`** (barcode sconosciuto, lookup OFF incompleta): `InventoryActions.add`
  pretende nome, categoria e location non vuoti, quindi l'auto-add non può
  completare. Si mostra **un solo campo inline** con autofocus (di norma il
  nome), barcode a vista; `Dettagli ›` espande il form completo riusando
  `ScanProductCard`.

**Location di default**: la categoria `other` — il fallback quando il tag OFF
non mappa — è l'unica built-in senza `defaultLocationId`. Si usa allora
l'**ultima location della sessione**, con `Frigo` come fallback iniziale:
nessuna impostazione nuova da introdurre.

### Scala di attrito

| Situazione | Costo |
|---|---|
| Barcode nuovo, OFF risolve tutto | **0 tap** |
| Barcode già in inventario | **1 tap** |
| Barcode nuovo, OFF non basta | **1 campo** |
| Data di scadenza | 1 tap (Fase 2: 0) |

### FAB

`FabStack` passa da tre a due: principale `Scansiona`, mini `−` che apre lo
stesso schermo con `intent=remove`. Il FAB calendario sparisce, perché il suo
caso d'uso — impostare la scadenza di un prodotto già presente — è ora coperto
dallo slot Scadenza senza passare da `+`/`−`.

## Consequences

- (+) Nessuna decisione richiesta prima di inquadrare: sparisce la classe di
  errori in cui l'utente sceglie la modalità sbagliata e se ne accorge dopo.
- (+) Spariscono i tre vicoli ciechi: il duplicato viene riconosciuto invece di
  creare una riga parallela, la data si può impostare anche su un prodotto con
  più lotti, e togliere una unità non cancella più le altre.
- (+) Un solo controller e un solo listener del barcode al posto di tre, con una
  sola politica di debounce — e questa volta resettabile, così riscansionare lo
  stesso codice non è più un no-op silenzioso. Il duplicato byte-per-byte di
  `recognizeExpiryDate` sparisce.
- (+) Il passo OCR ha una sola resa visiva, al centro del pannello anziché come
  icona disabilitata in un angolo.
- (−) Un unico controller concentra stato che prima era diviso in tre: il fuoco,
  la data in sospeso, il debounce e la selezione FEFO stanno insieme, e la
  macchina a stati va tenuta disciplinata perché è ora il punto singolo di
  fallimento del flusso centrale dell'app.
- (−) Il ritiro di `ScanMode` tocca 17 file, fra cui le quattro pagine host
  (`home`, `inventory`, `overview`, `detail`) e cinque file di test di routing e
  di flusso.
- (−) L'auto-add a zero tap scrive in inventario senza conferma esplicita:
  l'undo della snackbar diventa l'unica rete di sicurezza, e deve funzionare su
  entrambi i rami di `consume`.
- (−) `intent` come orientamento è più sottile di una modalità: va documentato,
  o il prossimo lettore lo scambierà per la modalità che abbiamo appena tolto.
- TODO: Fase 2 — sostituire `mobile_scanner` con il plugin `camera` e pilotare
  MLKit barcode + MLKit text su un unico stream YUV, dietro l'interfaccia
  `BarcodeScanner`, portando la data da un tap a zero senza toccare questa UI.
- TODO: rivedere ADR-07, la cui motivazione tecnica (la risoluzione) è stata
  smentita dall'ispezione del sorgente nativo; la decisione che prende resta
  valida, il perché no.

## Non in scope, deliberatamente

- **`TOGLI` che attraversa più lotti.** Lo stepper è clampato alla quantità del
  lotto FEFO corrente, così `consume` resta single-lot e l'undo resta atomico.
  Un undo composito su N lotti è dove nascono i bug; per passare al lotto
  successivo si tocca di nuovo il pulsante.
- **Sostituzione del layer fotocamera.** Fase 2, piano separato.
- **Registro di sessione navigabile.** La snackbar con ANNULLA copre il caso
  comune; il pannello "N articoli" con lista rivedibile è un incremento
  successivo.

## Alternatives rejected

### Mantenere le tre modalità, correggendone i bug

- **Why rejected**: sistemerebbe i sintomi (debounce, subscription non
  cancellate, duplicazione di `recognizeExpiryDate`) lasciando intatta la causa,
  cioè che l'utente deve dichiarare l'intenzione prima di sapere cosa sta
  guardando. I tre vicoli ciechi sono conseguenze del modello, non difetti
  dell'implementazione: nessuno dei tre si chiude senza fondere le modalità.

### Una schermata unica con un toggle esplicito add/remove

- **Why rejected**: reintroduce la modalità sotto altro nome, spostandola solo
  dopo l'inquadratura invece che prima. Con il barcode già letto l'app *sa* se
  il prodotto è in inventario: chiedere all'utente di dichiararlo comunque
  sposta su di lui una decisione che il sistema ha già preso, e costa un tap in
  più proprio nel caso comune.

### Rimandare tutto alla Fase 2, per avere subito la data continua

- **Why rejected**: legherebbe i requisiti 2, 3 e 4 — che non dipendono dalla
  fotocamera — alla sostituzione del layer di scansione, cioè al pezzo più
  rischioso e più lungo. La Fase 2 entra dietro l'interfaccia `BarcodeScanner`
  senza toccare questa UI, quindi non c'è nulla che si guadagni ad aspettarla e
  c'è un flusso rotto che resterebbe tale nel frattempo.

## References

- `lib/core/router/scan_mode.dart`, `lib/core/router/app_router.dart`
- `lib/features/scan/scan_page.dart`, `scan_add_controller.dart`,
  `scan_expiry_controller.dart`, `scan_remove_controller.dart`
- `lib/features/scan/widgets/scan_camera_section.dart`, `scan_product_card.dart`
- `lib/data/ocr/expiry_date_parser.dart`
- `lib/data/db/seed/builtin_taxonomies.dart` (categoria `other` senza
  `defaultLocationId`)
- `lib/shared/widgets/fab_stack.dart`
- ADR-07 — cattura della foto di scadenza via intent (motivazione tecnica da
  rivedere, decisione confermata)
- ADR-08 — inserimento manuale della data a cifre
- ADR-09 — consumo parziale di un lotto (`InventoryActions.consume`), da cui
  dipende il verbo TOGLI
- `docs/housekeeping.md` § scansione
