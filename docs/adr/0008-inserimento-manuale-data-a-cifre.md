# ADR-08: Inserimento manuale della data come sequenza di 8 cifre, con parser dedicato e dialog proprio

**Date**: 2026-08-16
**Status**: accepted

## Trigger

Richiesta esplicita dell'utente: ovunque l'app permetta di digitare a mano una
data di scadenza, deve funzionare anche una sequenza di 8 cifre senza
separatori, con `01172028` (MM GG AAAA), `17012028` (GG MM AAAA) e `20280117`
(AAAA MM GG) che risolvono tutte al 17 gennaio 2028.

## Context

I tre punti in cui l'app accetta oggi una data manuale
(`scan_expiry_body.dart`, `scan_expiry_card.dart`, `detail_page.dart`) usano
tutti `showDatePicker`. La sua modalità di digitazione
(`DatePickerEntryMode.input`) delega il parsing a
`MaterialLocalizations.parseCompactDate` tramite l'`_InputDatePickerFormField`
interno: accetta solo il pattern separato del locale e non è iniettabile né
sostituibile, quindi non può essere estesa a una sequenza di cifre grezze.

Esiste già `ExpiryDateParser`, che riconosce date in testo OCR libero. Ha però
il problema opposto: cerca sottostringhe date-simili dentro rumore arbitrario
ed è deliberatamente liberale, perché un'interpretazione sbagliata si limita a
precompilare un campo che l'utente poi rivede. Qui invece l'intero input è la
data, l'utente l'ha digitata di proposito, e accettare in silenzio la lettura
sbagliata di un refuso è peggio che rifiutarlo.

Le tre codifiche richieste non sono sempre distinguibili per sola validità:
`01022030` è valido sia come GGMMAAAA (1 feb 2030) sia come MMGGAAAA
(2 gen 2030).

## Decision

Introduciamo `ManualDateParser`, una classe pura e separata da
`ExpiryDateParser`, in `lib/shared/date/` (non in `lib/data/ocr/`: non ha
nulla a che vedere con l'OCR e serve anche alla pagina di dettaglio), e un
`ManualDateDialog` in `lib/shared/widgets/` con un solo campo di testo.
Il dialog viene aggiunto **accanto** al `showDatePicker` esistente in tutti e
tre i call site, tramite una nuova azione "Scrivi data"; il calendario resta
invariato.

## Consequences

- (+) Le tre codifiche richieste risolvono tutte alla stessa data, verificato
  da test dedicati per ciascuna e da un test che ne confronta gli esiti.
- (+) Un refuso strutturalmente impossibile (mese 13, giorno 32, 31 febbraio,
  29 febbraio in anno non bisestile) viene **rifiutato con un messaggio**, non
  interpretato a caso: nessuna delle letture ammesse produce una data
  inesistente, perché `DateTime` normalizza gli overflow e il parser confronta
  i campi risultanti con quelli richiesti.
- (+) La precedenza dei layout è fissa e documentata, quindi il caso
  genuinamente ambiguo (`01022030`) ha un esito deterministico e coerente con
  la convenzione day-first già dichiarata da `ExpiryDateParser`.
- (+) Il calendario resta il percorso per selezioni deliberatamente lontane
  nel tempo, non vincolate dalla finestra di plausibilità del parser.
- (+) La logica sta in una funzione pura testabile senza widget: 32 test unit
  sul parser coprono i casi limite, i widget test verificano solo il wiring.
- (−) Due affordance invece di una accanto al campo data ("Scrivi data" +
  "Scegli data"): più affollamento visivo. Nella `ScanExpiryCard` la riga è
  stata convertita in un `Wrap` proprio per non andare in overflow con le
  etichette italiane, più lunghe delle inglesi.
- (−) La finestra di plausibilità (-2 anni / +15 anni) è **più stretta** del
  range dei calendari chiamanti (la pagina di dettaglio arriva a +20 anni):
  una data scritta a mano oltre quel limite viene rifiutata anche se il
  calendario l'accetterebbe. Scelta deliberata (digitare `17012846` è quasi
  sempre uno scivolone, sceglierlo sul calendario è un atto voluto), ma è
  un'asimmetria da ricordare.
- (−) Le forme a 6 cifre non sono supportate: né `ggMMaa` né un `MMaaaa`
  mese/anno senza separatori. Esclusione voluta, non dimenticanza: l'anno a 2
  cifre richiederebbe la risoluzione del secolo **e** collide con `aaMMgg`,
  rendendo indecidibile il layout. È la richiesta di 4 cifre d'anno a rendere
  decidibile tutto il resto.

## Alternatives rejected

### Usare `DatePickerEntryMode.input` di `showDatePicker`
- **Why rejected**: il parsing passa da `parseCompactDate`, che accetta solo
  il formato separato del locale e non è sostituibile dall'esterno; l'unica
  via sarebbe forkare `_InputDatePickerFormField`, cioè molta più superficie
  mantenuta per lo stesso risultato di un campo di testo nostro.

### Sostituire del tutto `showDatePicker` con il dialog di digitazione
- **Why rejected**: toglie la selezione visuale su calendario, che resta il
  modo migliore per scegliere una data vicina o "il prossimo martedì", e
  imporrebbe la finestra di plausibilità del parser anche a chi vuole
  legittimamente una data oltre +15 anni.

### Estendere `ExpiryDateParser` con le regex per le 8 cifre
- **Why rejected**: le due esigenze hanno modalità di fallimento opposte. Il
  parser OCR deve essere liberale e "trovare qualcosa nel rumore"; questo deve
  essere severo e rifiutare l'input incerto. Fonderli significherebbe far
  ereditare al campo manuale la tolleranza dell'OCR (una sequenza di 8 cifre
  su un'etichetta è quasi sempre un numero di lotto, non una data) o
  irrigidire l'OCR, peggiorando entrambi.

### Dedurre il layout dalle impostazioni di locale del dispositivo
- **Why rejected**: renderebbe l'esito dipendente dalla configurazione del
  telefono, quindi non riproducibile in test né spiegabile all'utente, e
  comunque non risolverebbe `20280117`, che non è il formato di nessuno dei
  due locali supportati. La precedenza fissa ISO -> day-first -> month-first
  copre tutti e tre i casi richiesti senza input esterni.

### Disabilitare il pulsante di conferma finché l'input non è valido
- **Why rejected**: un pulsante disabilitato non dice *perché* l'input è
  rifiutato. Tenendolo attivo, premerlo mostra il messaggio d'errore
  specifico (lunghezza sbagliata / data inesistente / campo vuoto).

## References

- `lib/shared/date/manual_date_parser.dart`
- `lib/shared/widgets/manual_date_dialog.dart`
- `lib/data/ocr/expiry_date_parser.dart` (convenzione day-first e finestra di
  plausibilità qui rispecchiate)
- `lib/features/scan/widgets/scan_expiry_body.dart`
- `lib/features/scan/widgets/scan_expiry_card.dart`
- `lib/features/detail/detail_page.dart`
- ADR-07 (`0007-cattura-foto-scadenza-via-intent.md`): l'inserimento manuale è
  il percorso di degradazione previsto quando la cattura foto/OCR fallisce
