# Test di integrazione

Test che richiedono un dispositivo reale (o comunque non girano sotto `flutter test`, che usa un binding "headless" senza plugin platform-channel). Al momento contiene solo i banchi di prova OCR della data di scadenza.

## Banco di prova OCR (`expiry_ocr_corpus_test.dart`)

Misura la pipeline di riconoscimento della data di scadenza (`MlkitTextRecognitionService` + `ExpiryDateParser`) sul corpus di foto reali in [`test/ocr/`](../test/ocr/manifest.json), sia sulla foto intera (quello che l'app fa oggi) sia ritagliata sul ROI annotato nel manifest (per stimare in anticipo il beneficio del ritaglio). **Non è un gate di qualità**: non fallisce se il tasso di riconoscimento è basso, produce solo un report — vedi i commenti in testa al file per i dettagli.

> **ML Kit richiede un dispositivo fisico.** `google_mlkit_text_recognition` si appoggia a un servizio nativo Android che non è disponibile (o non è rappresentativo) sotto `flutter test` né in modo affidabile sull'emulatore: esegui questo test su un telefono vero, collegato come in [`docs/dev-environment.md` §5.2/5.3](../docs/dev-environment.md#52-dispositivo-fisico-via-usb).

### 1. Copia il corpus sul dispositivo

Il corpus (manifest + foto) non è incluso come asset dell'app: va copiato sul dispositivo con `adb push`, in una cartella accessibile in lettura dal processo di test.

> **Non usare `/sdcard/Download` (né `/sdcard/Android/data/...`).** L'app non dichiara permessi di storage in nessun `AndroidManifest`, e su Android 11+ il processo di test non riesce a leggere quei percorsi: il test muore subito con `PathAccessException`/`FileSystemException: Permission denied, errno = 13`, anche se il push stesso sembra riuscito. Usa `/data/local/tmp`, verificato funzionante su un build di debug perché è leggibile/attraversabile da chiunque.

```powershell
adb push test\ocr /data/local/tmp/ocr_corpus
adb shell chmod -R 777 /data/local/tmp/ocr_corpus
```

> **Git Bash / MSYS2.** Se lanci `adb` da Git Bash, il path POSIX viene "riscritto" (es. `/data/local/tmp/...` diventa `C:/Program Files/Git/data/local/tmp/...`) e `adb` stampa comunque "1 file pushed" prima di fallire più avanti. Anteponi `MSYS2_ARG_CONV_EXCL='*'` ai comandi `adb` (non serve in PowerShell), es. `MSYS2_ARG_CONV_EXCL='*' adb push test/ocr /data/local/tmp/ocr_corpus`.

Verifica che sia arrivato tutto:

```powershell
adb shell ls /data/local/tmp/ocr_corpus
```

Devono comparire `manifest.json` e tutti i file `PXL_*.jpg`.

> **Tieni il dispositivo sveglio per tutta la durata del run.** Con lo screen timeout di default (30s) il test muore senza un'eccezione chiara e con un tempo trascorso variabile (`did not complete`). Prima di lanciare il test:
> ```powershell
> adb shell settings put global stay_on_while_plugged_in 7
> adb shell settings put system screen_off_timeout 1800000
> adb shell dumpsys deviceidle disable
> ```
> (`7` = AC|USB|wireless; `2`, che copre solo l'AC, non basta per un telefono collegato via USB). È stato osservato che l'impostazione può tornare al valore precedente durante il run, quindi vale la pena riverificarla. Al termine, ripristina i valori originali (tipicamente `0` per `stay_on_while_plugged_in`, `30000` per `screen_off_timeout`, e `adb shell dumpsys deviceidle enable`).

### 2. Lancia il test

```powershell
flutter test integration_test\expiry_ocr_corpus_test.dart --dart-define=OCR_CORPUS_DIR=/data/local/tmp/ocr_corpus
```

Il percorso passato con `--dart-define=OCR_CORPUS_DIR=...` deve corrispondere esattamente a dove hai fatto il push al passo 1. Se lo ometti, o è vuoto, il test fallisce subito con un messaggio che rispiega questi passi.

### 3. Leggi il report

Il test stampa un report leggibile con `debugPrint` alla fine dell'esecuzione: tasso di successo (per condizione `full` e `roi`, in assoluto e percentuale), conteggio per classificazione (`ok`, `wrongDate`, `wrongGranularity`, `noDate`, `noText`), ripartizione per `difficulty` e per granularità attesa, l'elenco nominale dei casi `wrongDate` e `distractorMatch` (quest'ultimo è il più critico: la pipeline ha agganciato un lotto/una data di produzione invece della scadenza), e il testo grezzo riconosciuto per ogni foto.

Con `flutter test`, l'output di `debugPrint` compare direttamente nel terminale che ha lanciato il comando. Se lo lanci da IDE, cerca la console "Run"/"Debug console" del test.

### Nota sul "now" del parser

`ExpiryDateParser.parse` accetta un `now` opzionale per rendere deterministica la finestra di plausibilità delle date; questo test lo fissa al `2026-08-18` (la data di scatto del corpus) così il risultato non dipende dalla data in cui il test viene effettivamente eseguito.

## Banco di prova del pre-processing (`expiry_ocr_preprocess_test.dart`)

Misura le quattro varianti di pre-processing prodotte da `ExpiryImagePreprocessor` (`lib/data/ocr/expiry_image_preprocessor.dart`: V0 foto invariata, V1 scala di grigi + upscale 2x + stiramento del contrasto, V2 = V1 + blur + binarizzazione, V3 = V1 + inversione) sullo stesso tipo di corpus del banco di prova base, riusando il codice di produzione (non una copia nel test) e stampando un report **per variante** oltre a una vista per foto di quale variante l'ha risolta. **Non è un gate di qualità e non seleziona una variante "vincente"**: la scelta di quale testo OCR usare quando le varianti danno risultati diversi è una politica sulle date candidate che va decisa a parte, guardando questo report — vedi i commenti in testa al file.

Funziona con qualsiasi corpus organizzato come `test/ocr/` (manifest.json + foto nella stessa cartella), non solo con quello incluso nel repository: nessun percorso è scritto nel codice.

> **Attenzione al costo.** Generare le quattro varianti per ogni foto richiede circa 78 secondi a foto, dominati (~97%) dal `copyResize` con interpolazione cubica in V1 (l'upscale 2x su cui si basano tutte le varianti), non dal blur di V2; quindi il tempo totale scala con le dimensioni del corpus: un corpus di 23 foto richiede circa 30 minuti.

Vale lo stesso avvertimento sul percorso del passo 1: usa `/data/local/tmp`, non `/sdcard/Download`.

```powershell
adb push test\ocr /data/local/tmp/ocr_corpus
adb shell chmod -R 777 /data/local/tmp/ocr_corpus
flutter test integration_test\expiry_ocr_preprocess_test.dart --dart-define=OCR_CORPUS_DIR=/data/local/tmp/ocr_corpus
```

I parametri del blur e della soglia di binarizzazione (V2) sono costanti nominate in `ExpiryImagePreprocessParams` (stesso file di `ExpiryImagePreprocessor`): il report ne stampa i valori correnti in testa, e sono l'unico punto da cambiare per rimisurare con altri valori.
