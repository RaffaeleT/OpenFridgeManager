# Release Android: firma, checklist e collegamento con Google Drive

Questa pagina copre **solo** ciò che serve per produrre un `flutter build apk --release` (o `appbundle`) firmato correttamente e funzionante con il login Google/Drive. Per il setup completo dell'ambiente di sviluppo (Flutter, Android SDK, JDK, emulatore) vedi [`docs/dev-environment.md`](dev-environment.md) (in particolare [§7 Firma dell'app](dev-environment.md#7-firma-dellapp-keystore-di-debug-e-di-release)); per la configurazione del progetto Google Cloud e degli OAuth client necessari a Drive vedi [`docs/drive-setup.md`](drive-setup.md).

## Stato attuale della signing config

`android/app/build.gradle.kts` legge una signing config di release da `android/key.properties`, un file **non committato** (è in `.gitignore`, insieme a `*.jks`/`*.keystore`). Se il file non esiste:

- `flutter build apk --debug` e `flutter test` **funzionano normalmente** — non dipendono in alcun modo dal keystore di release.
- `flutter build apk --release` **completa comunque**, ma firma l'APK con la **chiave di debug** e stampa un warning inequivocabile in console:

  ```
  WARNING: android/key.properties not found; signing the release build with the DEBUG key.
  This build is NOT fit for distribution and Google Drive sign-in will fail on it.
  See docs/release.md to generate a release keystore.
  ```

Questo comportamento è intenzionale: un contributor o una CI che compila solo debug non deve essere bloccato dall'assenza di un keystore di release, ma un build release firmato con la chiave sbagliata **non deve mai passare inosservato**.

## Perché non basta "far compilare" la release: il collegamento con Drive

Google Sign-In verifica l'identità dell'app anche tramite il **fingerprint SHA-1 del certificato di firma**, registrato lato Google Cloud come client OAuth Android (vedi [`docs/drive-setup.md` §4](drive-setup.md#4-creare-loauth-client-android)). Il client OAuth Android per il fingerprint di **debug** non copre il fingerprint di **release**: sono certificati diversi, con SHA-1 diversi.

Conseguenza pratica, ed è l'errore più comune in questo tipo di setup: **l'app builda, si installa, ma il login Google (e quindi il backup/restore su Drive) fallisce silenziosamente o con `ApiException: 10` (DEVELOPER_ERROR) solo nella build di release**, mentre in debug ha sempre funzionato. Non è un bug del codice: è un client OAuth mancante per quel fingerprint.

**Ogni volta che generi o cambi il keystore di release, registra il suo SHA-1 come client OAuth Android aggiuntivo** (stesso `applicationId`, nuovo fingerprint) prima di distribuire quella build — vedi la checklist sotto.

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

## 4. Registrare l'SHA-1 su Google Cloud

Segui [`docs/drive-setup.md` §4](drive-setup.md#4-creare-loauth-client-android): crea un **nuovo** client OAuth Android (non modificare quello di debug) con lo stesso `applicationId` (`com.openfridgemanager.app` — **non** il `namespace` Kotlin, sono valori diversi, vedi la nota in `drive-setup.md`) e l'SHA-1 ottenuto al punto 3. Se in futuro abiliti **Google Play App Signing**, ripeti l'operazione anche per l'SHA-1 della chiave di firma generata da Google (visibile in Play Console → *App integrity*), perché è quella che firma davvero l'APK distribuito agli utenti.

## 5. Buildare e verificare

```powershell
flutter build apk --release
```

Se il warning sul debug key **non** compare, la signing config di release è stata applicata. Verifica che l'APK risultante sia firmato con la chiave attesa:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\apksigner.bat" verify --print-certs `
  build\app\outputs\flutter-apk\app-release.apk
```

Il fingerprint SHA-1 stampato deve coincidere con quello registrato al punto 4.

## Checklist prima di ogni release firmata

- [ ] `android/key.properties` presente e corretto (non nel repository)
- [ ] Build release completata **senza** il warning sulla debug key
- [ ] SHA-1 della chiave di release registrato come client OAuth Android su Google Cloud
- [ ] Login Google e backup/restore su Drive testati su un dispositivo con l'**APK di release** (non di debug) installato
- [ ] Keystore di release e relative password salvati in un backup sicuro fuori dal repository

## Nota su minify/R8 e `google_mlkit_text_recognition`

`android/app/proguard-rules.pro` include regole `-dontwarn` per le classi opzionali di riconoscimento testo non latino (cinese, devanagari, giapponese, coreano) del plugin `google_mlkit_text_recognition`. L'app usa solo `TextRecognitionScript.latin` (vedi `lib/data/ocr/mlkit_text_recognition_service.dart`), ma il plugin referenzia comunque quelle classi nel suo codice Java: senza queste regole, `flutter build apk --release` fallisce con *"Missing classes detected while running R8"* — non è un problema di firma, ma di minify, e riguarda solo la build di release perché il debug non abilita R8. Le regole sono quelle generate automaticamente dall'Android Gradle Plugin stesso in caso di errore (`build/app/outputs/mapping/release/missing_rules.txt`); se in futuro l'app userà anche altri script di riconoscimento testo, va aggiunta la dipendenza Gradle corrispondente invece di rimuovere queste regole.
