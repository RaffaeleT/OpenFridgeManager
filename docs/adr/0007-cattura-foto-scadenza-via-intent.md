# ADR-07: Cattura della foto di scadenza via intent di sistema, con pausa esplicita dello scanner

**Date**: 2026-08-16
**Status**: accepted

## Trigger

L'OCR della data di scadenza va esteso al flusso "add" dello scan, ma nessun
flusso ha mai avuto una cattura foto reale: `ScanExpiryBody.defaultCapturePhoto`
era uno stub che ritornava sempre `null`, lasciato come "pending seam" con
escalation esplicita all'architetto proprio perché la scelta tocca il ciclo di
vita della fotocamera condivisa.

## Context

`mobile_scanner` tiene aperta una sessione CameraX per tutta la durata di
`ScanPage` e non espone alcuna API di scatto still-image (solo
`analyzeImage(path)`, che legge un file già esistente). Serve quindi una
seconda sorgente per la foto da passare a `TextRecognitionService`.

Su Android l'accesso alla fotocamera è di fatto esclusivo: due sessioni
contemporanee non convivono in modo affidabile. `ScanPage` mette già in pausa
lo scanner da `didChangeAppLifecycleState`, ma quel callback arriva sul
platform channel *dopo* che l'intent è stato dispatchato e l'activity è
effettivamente andata in background.

`MobileScannerController.start()` inoltre **solleva** un'eccezione
(`controllerInitializing`) se uno start è già in volo, e lo fa *prima* del
proprio try/catch interno: l'errore non finisce su `controller.value.error` ma
si propaga a `MobileBarcodeScanner.start()`, che ingoia le
`MobileScannerException` per design. Due restart sovrapposti si traducono
quindi in un restart perso in silenzio.

## Decision

La cattura usa `image_picker` (`ImageSource.camera`), che delega
all'app fotocamera di sistema tramite intent invece di aprire una seconda
sessione in-process. La funzione di cattura mette **esplicitamente in pausa**
il `BarcodeScanner` prima di invocare il picker, ma **non lo riprende**: il
resume resta di competenza esclusiva dell'observer del ciclo di vita in
`ScanPage`.

## Consequences

- (+) La finestra in cui entrambe le fotocamere sono vive viene chiusa in modo
  deterministico, senza dipendere dalla latenza di consegna dell'evento di
  lifecycle.
- (+) Un solo proprietario del "resume" elimina alla radice la race di doppio
  start, il cui fallimento sarebbe stato silenzioso (preview nera, status
  bloccato su `starting`, nulla nei log).
- (+) Nessuna modifica al manifest Android: `image_picker_android` porta con sé
  il proprio `FileProvider` via merge, e richiede a runtime il permesso
  `CAMERA` da solo (già concesso a `mobile_scanner`, quindi nessun secondo
  prompt per l'utente).
- (+) Nessuna gestione di encoding/orientamento/salvataggio file a nostro
  carico: la fornisce l'app fotocamera di sistema.
- (−) Asimmetria pause/resume non ovvia leggendo il solo call site: mitigata
  documentandola in modo esplicito nel doc comment di
  `createExpiryPhotoCapture`, che dichiara la precondizione (la pagina
  chiamante deve osservare il ciclo di vita e fare il resume).
- (−) La UX passa dall'app fotocamera di sistema, quindi non è brandizzata né
  uniforme tra dispositivi.
- (−) Su un dispositivo senza app fotocamera l'operazione fallisce; degrada a
  `null`, cioè a inserimento manuale della data, che è già un percorso
  supportato.
- TODO: il wiring effettivo in `ScanExpiryBody` e nella nuova
  `ScanExpiryCard` del flusso add è lasciato al task di wiring finale;
  `defaultCapturePhoto` resta lo stub usato dai widget test.

## Alternatives rejected

### Estendere `BarcodeScanner`/`MobileBarcodeScanner` con uno `takePicture()`
- **Why rejected**: `mobile_scanner` non espone lo scatto still-image, quindi
  andrebbe aggiunto il package `camera` come seconda sessione in-process sulla
  stessa hardware camera — esattamente la contesa che si vuole evitare, per di
  più su un'astrazione condivisa da tutti e tre i flussi di scan.

### Pausa e resume entrambi dentro la funzione di cattura (simmetrici)
- **Why rejected**: si sovrappone al resume dell'observer di lifecycle, e
  `start()` solleva `controllerInitializing` quando uno start è già in volo;
  l'eccezione viene ingoiata e il restart perdente sparisce senza traccia.

### Nessuna pausa esplicita, affidandosi solo a `didChangeAppLifecycleState`
- **Why rejected**: lascia aperta la finestra tra l'invocazione del picker e
  la consegna dell'evento di lifecycle, con entrambe le fotocamere attive. È
  una race dipendente dal timing dell'OS, quindi intermittente e difficile da
  diagnosticare sul campo.

### Ritagliare il frame dalla preview di `mobile_scanner` (`returnImage`)
- **Why rejected**: la risoluzione del frame di preview è tarata sul decoding
  del barcode ed è troppo bassa/rumorosa per l'OCR di una data stampata a
  caratteri piccoli su packaging riflettente.

## References

- `lib/features/scan/camera/expiry_photo_capture.dart`
- `lib/features/scan/camera/barcode_scanner.dart`
- `lib/features/scan/camera/mobile_barcode_scanner.dart`
- `lib/features/scan/scan_page.dart` (`didChangeAppLifecycleState`)
- `lib/features/scan/widgets/scan_expiry_body.dart`
- `lib/data/ocr/text_recognition_service.dart` (contratto "mai throw")
