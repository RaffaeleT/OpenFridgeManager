# Release Android: firma e checklist

Questa pagina copre **solo** ciò che serve per produrre un `flutter build apk --release` (o `appbundle`) firmato correttamente. Per il setup completo dell'ambiente di sviluppo (Flutter, Android SDK, JDK, emulatore) vedi [`docs/dev-environment.md`](dev-environment.md), in particolare [§7 Firma dell'app](dev-environment.md#7-firma-dellapp-keystore-di-debug-e-di-release).

> **Google Drive (opzionale).** Se vuoi abilitare il backup su Google Drive, la registrazione degli SHA-1 delle chiavi di firma e il `--dart-define=GOOGLE_SERVER_CLIENT_ID` da passare alla build sono descritti in [`docs/drive-setup.md`](drive-setup.md). Senza quella configurazione l'app compila e funziona normalmente con il solo backup SAF.

> **Nessun servizio esterno da configurare per il backup SAF.** Dal refactoring del backup ([ADR-05](adr/0005-backup-saf-cartella-utente.md)) l'app non usa più Google Drive né alcun account: il backup scrive in una cartella che l'utente sceglie sul dispositivo tramite Storage Access Framework. Non esistono più progetto Google Cloud, OAuth client per fingerprint di firma, né dipendenze tra keystore e funzionamento del backup — la firma di release serve ora **solo** alla distribuzione.

## Stato attuale della signing config

`android/app/build.gradle.kts` legge una signing config di release da `android/key.properties`, un file **non committato** (è in `.gitignore`, insieme a `*.jks`/`*.keystore`). Se il file non esiste:

- `flutter build apk --debug` e `flutter test` **funzionano normalmente** — non dipendono in alcun modo dal keystore di release.
- `flutter build apk --release` **completa comunque**, ma firma l'APK con la **chiave di debug** e stampa un warning inequivocabile in console:

  ```
  WARNING: android/key.properties not found; signing the release build with the DEBUG key.
  This build is NOT fit for distribution. See docs/release.md to generate a release keystore.
  ```

Questo comportamento è intenzionale: un contributor o una CI che compila solo debug non deve essere bloccato dall'assenza di un keystore di release, ma un build release firmato con la chiave sbagliata **non deve mai passare inosservato**.

## Perché la firma conta, ora che non c'è più Drive

Prima di [ADR-05](adr/0005-backup-saf-cartella-utente.md) il fingerprint SHA-1 della chiave di firma era registrato su Google Cloud come client OAuth Android, e una chiave non registrata faceva fallire il login Google — e con esso il backup — **solo nella build di release**. Era l'errore più comune di questo setup, e non esiste più: l'app non ha più alcuna identità presso Google, e il backup su una cartella scelta dall'utente funziona identicamente in debug e in release.

Resta ciò che la firma significa per Android e per il Play Store:

- Il keystore di release identifica l'app per gli aggiornamenti: **perderlo significa non poter più aggiornare l'app** con lo stesso `applicationId` (mitigabile con Play App Signing, dove la chiave che generi qui è la *upload key*).
- Reinstallare un APK firmato con una chiave diversa richiede la disinstallazione, che **cancella i dati dell'app** — inclusi il database e il grant SAF sulla cartella di backup. Passando da una build debug a una release su un dispositivo di test, i backup nella cartella scelta restano (sono file dell'utente), ma la cartella va ri-selezionata.

## 1. Generare il keystore di release

Da fare una volta sola, prima della prima pubblicazione. Il file risultante **non va mai committato** e va conservato in un posto sicuro: perderlo significa non poter più aggiornare l'app con lo stesso `applicationId` (mitigabile con Google Play App Signing — la chiave che generi qui diventa allora la *upload key*, non quella finale).

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\keys" | Out-Null
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore "$env:USERPROFILE\keys\ofm-upload.jks" `
  -keyalg RSA -keysize 2048 -validity 10000 -alias ofm-upload
```

(`keytool` viene anche con qualunque JDK 17, non solo quello di Android Studio, incluso quello richiesto da questo progetto — vedi il prerequisito JDK 17 nel README.)

## 2. Compilare `android/key.properties`

Crea il file (nella cartella `android/`, **non** `android/app/`):

```properties
storePassword=<password del keystore>
keyPassword=<password della chiave>
keyAlias=ofm-upload
storeFile=C:/Users/<utente>/keys/ofm-upload.jks
```

`storeFile` può essere un path assoluto (come sopra) o relativo alla cartella `android/`. Verifica che il file sia effettivamente ignorato da Git:

```powershell
git check-ignore -v android/key.properties   # deve stampare la regola che lo esclude
```

## 3. Ottenere l'SHA-1 della chiave di release

```powershell
cd android
.\gradlew signingReport
cd ..
```

Cerca la sezione `Variant: release` e annota la riga `SHA1:` (formato `AB:CD:EF:...`). In alternativa, direttamente dal keystore:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v `
  -alias ofm-upload -keystore "$env:USERPROFILE\keys\ofm-upload.jks"
```

## 4. Buildare e verificare

```powershell
flutter build apk --release
```

Se il warning sul debug key **non** compare, la signing config di release è stata applicata. Verifica che l'APK risultante sia firmato con la chiave attesa:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\apksigner.bat" verify --print-certs `
  build\app\outputs\flutter-apk\app-release.apk
```

Il fingerprint SHA-1 stampato deve coincidere con quello del keystore usato al punto 3.

## Checklist prima di ogni release firmata

- [ ] `android/key.properties` presente e corretto (non nel repository)
- [ ] Build release completata **senza** il warning sulla debug key
- [ ] Backup e restore provati su un dispositivo **fisico** con l'**APK di release** (non di debug) installato: scelta della cartella, backup manuale, verifica del file con un file manager, restore. Il selettore SAF e la persistenza del grant non sono verificabili in emulatore in modo rappresentativo (vedi [ADR-05](adr/0005-backup-saf-cartella-utente.md))
- [ ] Keystore di release e relative password salvati in un backup sicuro fuori dal repository
- [ ] `url`/`comment` di `RemoteOffClient.buildUserAgent()` (`lib/data/off/off_client.dart`) aggiornati con l'homepage/contatto reali di questa app, sostituendo i placeholder marcati `TODO(release)` — Open Food Facts può limitare o bloccare le richieste di client non identificati o con dati segnaposto

## Nota su minify/R8 e `google_mlkit_text_recognition`

`android/app/proguard-rules.pro` include regole `-dontwarn` per le classi opzionali di riconoscimento testo non latino (cinese, devanagari, giapponese, coreano) del plugin `google_mlkit_text_recognition`. L'app usa solo `TextRecognitionScript.latin` (vedi `lib/data/ocr/mlkit_text_recognition_service.dart`), ma il plugin referenzia comunque quelle classi nel suo codice Java: senza queste regole, `flutter build apk --release` fallisce con *"Missing classes detected while running R8"* — non è un problema di firma, ma di minify, e riguarda solo la build di release perché il debug non abilita R8. Le regole sono quelle generate automaticamente dall'Android Gradle Plugin stesso in caso di errore (`build/app/outputs/mapping/release/missing_rules.txt`); se in futuro l'app userà anche altri script di riconoscimento testo, va aggiunta la dipendenza Gradle corrispondente invece di rimuovere queste regole.
