# Manuale di setup dell'ambiente di sviluppo

Guida completa per portare una macchina **Windows 11** da zero a "posso compilare ed eseguire OpenFridgeManager su un dispositivo Android", includendo la configurazione dei servizi esterni (Google Cloud / Google Drive, Open Food Facts).

> **Stato del progetto**: OpenFridgeManager è in fase di design, il codice Flutter non è ancora stato generato. Le sezioni [6](#6-creazione-del-progetto-flutter) e successive descrivono quindi anche il *bootstrap* del progetto, non solo la sua compilazione.

**Versioni di riferimento** (aggiornate al 2026-08-12 — verifica sempre le pagine ufficiali linkate):

| Componente | Versione di riferimento |
|---|---|
| Flutter SDK | 3.47.x stable (Dart ≥ 3.11) |
| Android Studio | ultima stable |
| Android SDK Platform | API 36 (Android 16) |
| JDK | 21, quello incluso in Android Studio (JBR) |
| Git for Windows | ≥ 2.40 |
| VS Code | ultima stable (opzionale, alternativa ad Android Studio) |

**Tempo stimato**: 2–3 ore, di cui gran parte download.

---

## Indice

1. [Prerequisiti: account e requisiti macchina](#1-prerequisiti-account-e-requisiti-macchina)
2. [Git e editor](#2-git-e-editor)
3. [Flutter SDK](#3-flutter-sdk)
4. [Android Studio e Android SDK](#4-android-studio-e-android-sdk)
5. [Dispositivo di test: emulatore o telefono](#5-dispositivo-di-test-emulatore-o-telefono)
6. [Creazione del progetto Flutter](#6-creazione-del-progetto-flutter)
7. [Firma dell'app: keystore di debug e di release](#7-firma-dellapp-keystore-di-debug-e-di-release)
8. [Google Cloud: progetto, Drive API e credenziali OAuth](#8-google-cloud-progetto-drive-api-e-credenziali-oauth)
9. [Open Food Facts](#9-open-food-facts)
10. [Configurazione del repository](#10-configurazione-del-repository)
11. [Checklist finale di verifica](#11-checklist-finale-di-verifica)
12. [Troubleshooting](#12-troubleshooting)
13. [Manutenzione dell'ambiente](#13-manutenzione-dellambiente)
14. [Riferimenti](#14-riferimenti)

---

## 1. Prerequisiti: account e requisiti macchina

### 1.1 Requisiti hardware/software

| Requisito | Valore |
|---|---|
| Sistema operativo | Windows 10 (64 bit) o successivo — testato su Windows 11 |
| Architettura | x86-64 (ARM64 supportato ma meno battuto) |
| RAM | 8 GB minimi, **16 GB consigliati** se usi l'emulatore |
| Spazio disco | ~3 GB per l'SDK Flutter; **calcola 25–30 GB complessivi** con Android Studio, Android SDK e immagini emulatore |
| PowerShell | 5.1 (preinstallato) è sufficiente |
| Virtualizzazione | necessaria solo per l'emulatore (vedi [§5.1](#51-emulatore-android)) |

### 1.2 Account necessari

| Account | Serve per | Costo |
|---|---|---|
| **Google account** | creare il progetto Google Cloud e testare il sync su Drive | gratuito |
| **Open Food Facts** | contribuire nuovi prodotti al database (feature opt-in nelle Settings) | gratuito |
| **GitHub** | repository | gratuito |
| **Google Play Console** | pubblicare la prima release Android | 25 USD una volta |

> ⚠️ **Account aziendale vs personale.** Se usi un account Google Workspace aziendale, la creazione di progetti Cloud e la configurazione di un OAuth consent screen di tipo *External* possono essere bloccate dalle policy dell'organizzazione. Dato che OpenFridgeManager sincronizza sul Drive *dell'utente finale* e non ha backend, **usa un account Google personale** per il progetto Cloud: è la scelta corretta anche a lungo termine, perché l'app sarà distribuita a utenti esterni all'organizzazione.

> ⚠️ **Google Play Console.** Gli account developer *personali* creati di recente devono completare un closed testing con un numero minimo di tester per un periodo continuativo prima di poter pubblicare in produzione. Verifica i requisiti aggiornati sulla Play Console prima di pianificare la data di release.

---

## 2. Git e editor

### 2.1 Git for Windows

```powershell
git --version
```

Se manca, installa da [git-scm.com](https://git-scm.com/downloads/win) oppure:

```powershell
winget install --id Git.Git --source winget
```

Configurazione minima consigliata:

```powershell
git config --global user.name  "Nome Cognome"
git config --global user.email "tua@email"
git config --global core.autocrlf true      # checkout CRLF, commit LF
git config --global core.longpaths true     # evita errori sui path lunghi di Gradle/Flutter
```

### 2.2 Editor

Due opzioni, entrambe valide. **Android Studio va comunque installato** (vedi [§4](#4-android-studio-e-android-sdk)) perché fornisce l'Android SDK, l'emulatore e il JDK, anche se poi scrivi codice altrove.

- **VS Code** (consigliato per il lavoro quotidiano su Flutter): installa le estensioni
  ```powershell
  code --install-extension Dart-Code.dart-code
  code --install-extension Dart-Code.flutter
  ```
- **Android Studio**: installa il plugin *Flutter* da `Settings → Plugins` (installa automaticamente anche il plugin Dart).

---

## 3. Flutter SDK

### 3.1 Download ed estrazione

1. Scarica l'archivio stable per Windows dalla pagina [Install Flutter](https://docs.flutter.dev/install/manual) o dall'[SDK archive](https://docs.flutter.dev/install/archive).
2. Estrai in una cartella **senza spazi né caratteri speciali** e **che non richieda privilegi di amministratore** (quindi *non* in `C:\Program Files`):

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\dev" | Out-Null
Expand-Archive -Path "$env:USERPROFILE\Downloads\flutter_windows_3.47.0-stable.zip" `
               -Destination "$env:USERPROFILE\dev\"
```

Risultato: `C:\Users\<utente>\dev\flutter`.

### 3.2 Aggiunta al PATH

Da PowerShell, in modo persistente sul PATH utente:

```powershell
$flutterBin = "$env:USERPROFILE\dev\flutter\bin"
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
if ($userPath -notlike "*$flutterBin*") {
  [Environment]::SetEnvironmentVariable('Path', ($userPath.TrimEnd(';') + ';' + $flutterBin), 'User')
  Write-Host "PATH aggiornato. Riapri il terminale."
}
```

**Chiudi e riapri tutti i terminali** (e VS Code), poi verifica:

```powershell
flutter --version
dart --version
```

### 3.3 Prima esecuzione di flutter doctor

```powershell
flutter doctor -v
```

A questo punto è normale che l'Android toolchain risulti mancante: la sistemi nella sezione successiva. Se `flutter.bat` risulta assente dopo l'estrazione, è quasi certamente l'antivirus: vedi [§12](#12-troubleshooting).

### 3.4 (Opzionale) Pinning della versione con FVM

Se in futuro il progetto avrà più sviluppatori o una CI, conviene fissare la versione dell'SDK invece di dipendere dal `flutter upgrade` di ciascuno:

```powershell
dart pub global activate fvm
fvm install 3.47.0
fvm use 3.47.0        # crea .fvmrc e .fvm/ nel progetto
```

Poi si usa `fvm flutter ...` al posto di `flutter ...`. **Decisione da formalizzare in un ADR** se adottata.

---

## 4. Android Studio e Android SDK

### 4.1 Installazione

Scarica l'ultima stable da [developer.android.com/studio](https://developer.android.com/studio) oppure:

```powershell
winget install --id Google.AndroidStudio --source winget
```

Al primo avvio completa il wizard (*Standard* va bene): scarica Android SDK, platform-tools ed emulatore.

### 4.2 Componenti SDK richiesti

`Tools → SDK Manager`:

**Tab SDK Platforms** — spunta `Show Package Details` e installa:
- **Android API 36** (Android 16) → `Android SDK Platform 36` + una *system image* (vedi [§5.1](#51-emulatore-android))

> API 36 non è una scelta arbitraria: dal **31 agosto 2026** Google Play richiede `targetSdk` 36 o superiore per le nuove app e per gli aggiornamenti. Essendo la prima release di OpenFridgeManager prevista in quella finestra, nasci direttamente su API 36.

**Tab SDK Tools** — verifica che siano installati:
- Android SDK Build-Tools (ultima versione)
- **Android SDK Command-line Tools (latest)** ← spesso non selezionato di default, e senza questo `flutter doctor` fallisce
- Android SDK Platform-Tools
- Android Emulator
- CMake e NDK (side by side) — necessari solo se in futuro si aggiunge codice nativo; puoi ometterli ora

### 4.3 Variabili d'ambiente

L'SDK finisce di norma in `%LOCALAPPDATA%\Android\Sdk`. Impostare `ANDROID_HOME` e mettere `platform-tools` nel PATH rende `adb` invocabile da qualunque terminale:

```powershell
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
[Environment]::SetEnvironmentVariable('ANDROID_HOME', $sdk, 'User')
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
foreach ($p in @("$sdk\platform-tools", "$sdk\cmdline-tools\latest\bin")) {
  if ($userPath -notlike "*$p*") { $userPath = $userPath.TrimEnd(';') + ';' + $p }
}
[Environment]::SetEnvironmentVariable('Path', $userPath, 'User')
```

Riapri il terminale e verifica: `adb version`.

### 4.4 JDK

**Non installare un JDK separato**: Android Studio include la JetBrains Runtime (JDK 21), ed è quella che Flutter deve usare. Se `flutter doctor` non la trova o trova un JDK diverso e incompatibile:

```powershell
flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"
```

Se hai un `JAVA_HOME` che punta a un JDK vecchio (installato da altri tool), è la causa più frequente di errori Gradle: vedi [§12](#12-troubleshooting).

### 4.5 Accettazione delle licenze

```powershell
flutter doctor --android-licenses
```

Rispondi `y` a tutte, fino a leggere `All SDK package licenses accepted.`

### 4.6 Verifica

```powershell
flutter doctor -v
```

L'Android toolchain deve essere ✓. Windows/Visual Studio (per il target desktop Windows) e Chrome possono restare ✗: il target di progetto è Android.

---

## 5. Dispositivo di test: emulatore o telefono

Lo scan di codici a barre è la funzione centrale dell'app: **serve un dispositivo fisico** per testarla seriamente. L'emulatore resta utile per lavorare su layout e navigazione.

### 5.1 Emulatore Android

1. Abilita l'accelerazione hardware. Su Windows 11 serve la feature *Windows Hypervisor Platform*:
   ```powershell
   # PowerShell come amministratore
   Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -All
   Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All
   ```
   Serve anche che la virtualizzazione sia attiva nel BIOS/UEFI. Poi riavvia.
2. `Tools → Device Manager → Create Virtual Device`, scegli un telefono recente (es. Pixel 8), system image **API 36** (variante *Google Play* se vuoi testare i servizi Google, necessaria per il login Google), e in *Additional settings* abilita l'accelerazione grafica hardware.
3. Avvio da terminale:
   ```powershell
   flutter emulators
   flutter emulators --launch <emulator_id>
   ```

> Per testare il login Google e il sync su Drive, l'emulatore **deve** avere i Google Play Services: scegli una system image con etichetta *Google Play* (non *Google APIs* o *AOSP*).

### 5.2 Dispositivo fisico via USB

1. Sul telefono: `Impostazioni → Info sul telefono` → tap 7 volte su *Numero build* per abilitare le **Opzioni sviluppatore**.
2. In *Opzioni sviluppatore*: abilita **Debug USB**.
3. Collega il cavo, autorizza l'impronta RSA sul telefono.
4. Verifica:
   ```powershell
   adb devices
   flutter devices
   ```
   Se compare `unauthorized`, scollega/ricollega e accetta il prompt; se non compare nulla, installa i driver USB OEM del produttore.

### 5.3 Dispositivo fisico via Wi-Fi (comodo per lo scan)

Con Android 11+, in *Opzioni sviluppatore → Debug wireless*:

```powershell
adb pair <ip>:<porta-pairing>      # inserisci il codice mostrato sul telefono
adb connect <ip>:<porta-debug>
flutter devices
```

---

## 6. Creazione del progetto Flutter

> Questa sezione si esegue **una sola volta**, quando si passa dalla fase di design all'implementazione. Se il progetto Flutter esiste già, salta a [§6.3](#63-run-di-verifica).

### 6.1 Decidere l'applicationId — prima di scrivere codice

L'`applicationId` Android (es. `com.esempio.openfridgemanager`) è **difficile da cambiare dopo**: identifica l'app sul Play Store, è parte della configurazione del client OAuth Android su Google Cloud, e cambiarlo dopo la prima pubblicazione significa pubblicare un'app diversa. Scegli un dominio reverse-DNS che controlli (o `io.github.<utente>` se ti appoggi a GitHub) e **fissa la scelta ora**: la userai identica in [§8.6](#86-client-oauth-android).

### 6.2 Generazione dello scaffold

⚠️ La repo contiene già `README.md`, `CLAUDE.md`, `docs/` e un `.gitignore`. `flutter create` sovrascrive il `.gitignore` con quello del template Flutter: **fai una copia prima e reintegra le tue regole dopo** (attualmente `.claude/`).

```powershell
cd C:\Repos\OpenFridgeManager
Copy-Item .gitignore .gitignore.bak

flutter create --org io.github.<utente> `
               --project-name open_fridge_manager `
               --platforms=android `
               --description "Another fridge management app - but intelligent." `
               .

# reintegra le regole preesistenti nel .gitignore generato da Flutter
Get-Content .gitignore.bak | Add-Content .gitignore
Remove-Item .gitignore.bak
```

Verifica che `android/app/build.gradle.kts` contenga l'`applicationId` atteso e allinea `compileSdk`/`targetSdk` a 36.

### 6.3 Run di verifica

```powershell
flutter pub get
flutter run          # con un device/emulatore attivo
flutter test         # gli smoke test del template devono passare
flutter analyze
```

### 6.4 Permessi Android per le feature previste

Lo scan richiede il permesso camera in `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera" android:required="false" />
```

I plugin scelti (scanner di barcode, camera, storage locale, Google Sign-In) possono imporre un `minSdk` superiore al default del template: verifica il requisito di ciascun plugin quando lo aggiungi e alza `minSdk` in `android/app/build.gradle.kts` di conseguenza. La scelta dei plugin è materia di ADR, non di questo manuale.

---

## 7. Firma dell'app: keystore di debug e di release

### 7.1 SHA-1 del keystore di debug

Serve per registrare il client OAuth Android ([§8.6](#86-client-oauth-android)) e far funzionare il login Google in sviluppo. Il keystore di debug viene creato automaticamente al primo build in `%USERPROFILE%\.android\debug.keystore`.

Metodo A — `keytool` (dal JDK di Android Studio):

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v `
  -alias androiddebugkey `
  -keystore "$env:USERPROFILE\.android\debug.keystore" `
  -storepass android -keypass android
```

Metodo B — Gradle (dalla root del progetto Flutter, mostra debug **e** release):

```powershell
cd android
.\gradlew signingReport
cd ..
```

Annota la riga `SHA1:` (formato `AB:CD:…`).

### 7.2 Keystore di release

Da creare prima della prima pubblicazione. **Non finisce nel repository e va salvato in un backup sicuro**: perderlo significa non poter più aggiornare l'app (mitigabile abilitando Play App Signing, dove la chiave che generi qui è la *upload key*).

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\keys" | Out-Null
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore "$env:USERPROFILE\keys\ofm-upload.jks" `
  -keyalg RSA -keysize 2048 -validity 10000 -alias ofm-upload
```

Crea `android/key.properties` (**mai committato**):

```properties
storePassword=<password>
keyPassword=<password>
keyAlias=ofm-upload
storeFile=C:/Users/<utente>/keys/ofm-upload.jks
```

E in `android/app/build.gradle.kts`, prima del blocco `android { }`:

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

dentro `android { }`:

```kotlin
signingConfigs {
    create("release") {
        keyAlias = keystoreProperties["keyAlias"] as String?
        keyPassword = keystoreProperties["keyPassword"] as String?
        storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
        storePassword = keystoreProperties["storePassword"] as String?
    }
}
buildTypes {
    getByName("release") {
        signingConfig = signingConfigs.getByName("release")
    }
}
```

Aggiungi al `.gitignore`:

```gitignore
android/key.properties
*.jks
*.keystore
```

L'SHA-1 della chiave di release (e, se usi Play App Signing, anche quello della chiave di firma generata da Google e visibile in Play Console) va aggiunto come **ulteriore client OAuth Android** su Google Cloud, altrimenti il login Google funziona in debug e fallisce in release.

---

## 8. Google Cloud: progetto, Drive API e credenziali OAuth

OpenFridgeManager non ha backend: il sync usa il **Google Drive dell'utente**, autorizzato via OAuth direttamente dall'app. Serve quindi un progetto Google Cloud che faccia da "identità" dell'app verso Google.

> ⚠️ **Non usare un service account.** I service account hanno un loro Drive, non quello dell'utente. Il flusso corretto è OAuth utente (Google Sign-In + scope Drive).

### 8.1 Creazione del progetto

1. Vai su [console.cloud.google.com](https://console.cloud.google.com/) con l'account scelto in [§1.2](#12-account-necessari).
2. Selettore progetti in alto → **New Project**.
3. Nome: `OpenFridgeManager`. Annota il **Project ID** generato (es. `openfridgemanager-471203`).

### 8.2 Abilitazione della Drive API

`APIs & Services → Library` → cerca **Google Drive API** → **Enable**.

(Da CLI, se hai gcloud: `gcloud services enable drive.googleapis.com --project <PROJECT_ID>`. La gcloud CLI non è necessaria per questo progetto; se la vuoi: `winget install --id Google.CloudSDK`.)

### 8.3 Google Auth Platform — configurazione iniziale

Nella console: **Google Auth platform → Get started** (è la sezione che nelle versioni precedenti si chiamava *OAuth consent screen*).

- **App name**: `OpenFridgeManager`
- **User support email**: la tua
- **Audience**: **External** (l'app è per utenti Google qualsiasi, non per un'organizzazione)
- **Contact information**: la tua email

### 8.4 Audience e test users

In **Google Auth platform → Audience**:

- Publishing status resta **Testing** durante lo sviluppo.
- Aggiungi come **Test users** tutti gli account Google che userai per provare il login (fino a 100).

> ⚠️ **Gotcha da conoscere subito.** Con app *External* in stato **Testing**, i refresh token rilasciati **scadono dopo 7 giorni**: durante lo sviluppo l'utente di test si troverà periodicamente disconnesso. Non è un bug dell'app. Il comportamento cessa quando l'app passa in *In production*.

### 8.5 Data Access — scope

In **Google Auth platform → Data access → Add or remove scopes**, aggiungi:

| Scope | A cosa serve | Classificazione |
|---|---|---|
| `openid`, `.../auth/userinfo.email`, `.../auth/userinfo.profile` | identificare l'account collegato | non sensibile |
| `.../auth/drive.appdata` | cartella applicativa nascosta sul Drive dell'utente: ideale per il backup/sync del database dell'app | **non sensibile** |
| `.../auth/drive.file` | accesso ai soli file creati o aperti dall'app: utile se l'utente deve poter vedere/gestire i file (es. il RAG di ricette) | **non sensibile** (raccomandato da Google) |

> ✅ Entrambi gli scope Drive sopra sono documentati da Google come **non sensibili**: non innescano il processo di verifica pesante. **Evita lo scope `.../auth/drive`** (accesso completo), classificato *restricted*: richiede verifica e un security assessment annuale a pagamento. Per il sync di OpenFridgeManager `drive.appdata` è sufficiente — scelta da formalizzare in un ADR.

### 8.6 Client OAuth Android

**Google Auth platform → Clients → Create client**:

- **Application type**: Android
- **Name**: `OpenFridgeManager Android (debug)`
- **Package name**: esattamente l'`applicationId` deciso in [§6.1](#61-decidere-lapplicationid--prima-di-scrivere-codice)
- **SHA-1 certificate fingerprint**: quello ottenuto in [§7.1](#71-sha-1-del-keystore-di-debug)

Ripeti la creazione per ogni fingerprint aggiuntivo (release, Play App Signing, macchina di un altro sviluppatore, CI).

### 8.7 Client OAuth Web (obbligatorio anche senza web app)

**Create client → Web application**, nome `OpenFridgeManager server client`.

Sembra controintuitivo, ma serve: il plugin `google_sign_in` 7.x su Android richiede il **client ID di tipo Web** come `serverClientId` in fase di inizializzazione (a meno che non si usi un `google-services.json` contenente un `oauth_client` con `client_type: 3`). Senza, il login fallisce con `serverClientId must be provided on Android`.

### 8.8 Dove tenere i client ID

I client ID **non sono segreti** (sono visibili in chiaro nell'APK), ma non conviene comunque incollarli hardcoded nel codice. Approccio consigliato:

```powershell
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<il-client-id-web>.apps.googleusercontent.com
```

letti nel codice con `String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID')`, e per comodità un file `.vscode/launch.json` (committabile) o `dart_defines.json` locale. Il **client secret** del client Web, invece, non serve e non va distribuito con l'app.

### 8.9 Riepilogo di ciò che devi aver annotato

- [ ] Project ID Google Cloud
- [ ] Drive API abilitata
- [ ] Audience External + test users aggiunti
- [ ] Scope: `drive.appdata` (+ eventuale `drive.file`) e i tre scope identità
- [ ] Client OAuth Android per SHA-1 di debug
- [ ] Client OAuth Web (→ `serverClientId`)

---

## 9. Open Food Facts

Il riconoscimento prodotti usa il database [Open Food Facts](https://world.openfoodfacts.org/) tramite il package Dart [`openfoodfacts`](https://pub.dev/packages/openfoodfacts).

### 9.1 Lettura: nessuna credenziale, ma User-Agent obbligatorio

Le query in lettura non richiedono autenticazione, però OFF richiede un User-Agent identificativo: senza, il traffico rischia di essere bloccato. Va impostato una volta all'avvio dell'app:

```dart
OpenFoodAPIConfiguration.userAgent = UserAgent(
  name: 'OpenFridgeManager',
  url: 'https://github.com/<utente>/OpenFridgeManager',
);
```

### 9.2 Scrittura: account OFF e ambiente di test

La feature "contribuisci automaticamente i nuovi prodotti a Open Food Facts" scrive sul database pubblico. Per svilupparla:

1. Registra un account su [world.openfoodfacts.org](https://world.openfoodfacts.org/) (necessario per le scritture autenticate).
2. **Non testare le scritture in produzione.** OFF mette a disposizione un ambiente di staging (`net.openfoodfacts.org`) con una copia del database; il package Dart permette di dirigere le query verso l'ambiente di test invece di quello di produzione (`QueryType.TEST` / configurazione globale — verifica l'API esatta nella versione del package che adotti). Configura lo staging come default nelle build di debug.

---

## 10. Configurazione del repository

### 10.1 Clone

```powershell
git clone https://github.com/<utente>/OpenFridgeManager.git C:\Repos\OpenFridgeManager
cd C:\Repos\OpenFridgeManager
```

### 10.2 File che non devono mai essere committati

Verifica che `.gitignore` copra:

```gitignore
# Flutter/Dart (dal template)
.dart_tool/
build/
.flutter-plugins-dependencies
# Android signing
android/key.properties
*.jks
*.keystore
# Config locale con eventuali id/segreti
dart_defines.json
android/app/google-services.json
# Tooling
.claude/
```

### 10.3 Documentazione di progetto

- [`docs/housekeeping.md`](housekeeping.md) — note di lavoro e requisiti UX/UI
- [`docs/adr/`](adr/) — architecture decision records ([template](adr/template.md))
- Le decisioni prese durante il setup che vincolano il progetto (applicationId, scope Drive, uso di FVM, `minSdk`) vanno registrate come ADR, non lasciate in questo manuale.

---

## 11. Checklist finale di verifica

Esegui in sequenza; tutto deve passare:

```powershell
flutter doctor -v          # Flutter ✓ e Android toolchain ✓ (licenze accettate)
adb devices                # almeno un device/emulatore in stato "device"
flutter devices            # almeno un target android
flutter pub get
flutter analyze            # nessun issue
flutter test               # verde
flutter run                # l'app parte sul device
flutter build apk --debug  # il build Android completa
```

Verifiche funzionali, una volta implementate le feature corrispondenti:

- [ ] Login Google riuscito sul device di test (account presente tra i test users)
- [ ] Scrittura e rilettura di un file nella cartella `appDataFolder` del Drive di test
- [ ] Lettura di un prodotto da Open Food Facts a partire da un barcode reale
- [ ] Scan di un barcode con la camera del dispositivo fisico

---

## 12. Troubleshooting

| Sintomo | Causa e rimedio |
|---|---|
| `flutter.bat` non esiste dopo l'estrazione | Antivirus che mette in quarantena i file dell'SDK. Aggiungi la cartella Flutter alle esclusioni e riestrai l'archivio. |
| `flutter doctor`: *cmdline-tools component is missing* | In SDK Manager → SDK Tools installa **Android SDK Command-line Tools (latest)**. |
| `flutter doctor`: *Android license status unknown* | `flutter doctor --android-licenses`. Se il comando stesso fallisce, è un problema di JDK: `flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"`. |
| Errori Gradle su versioni Java / *Unsupported class file major version* | `JAVA_HOME` punta a un JDK vecchio installato da altri tool. Rimuovilo o allinealo al JBR di Android Studio. |
| Emulatore lentissimo o non parte | Accelerazione hardware assente: abilita *Windows Hypervisor Platform* e la virtualizzazione nel BIOS ([§5.1](#51-emulatore-android)). |
| Il login Google fallisce solo sull'emulatore | System image senza Google Play Services: ricrea l'AVD scegliendo un'immagine *Google Play*. |
| `serverClientId must be provided on Android` | Manca il client OAuth **Web** ([§8.7](#87-client-oauth-web-obbligatorio-anche-senza-web-app)) o non è passato in inizializzazione. |
| Login Google: `ApiException: 10` (DEVELOPER_ERROR) | Mismatch tra applicationId/SHA-1 del build in esecuzione e quanto registrato nel client OAuth Android. Rileggi l'SHA-1 con `.\gradlew signingReport` e confronta: quasi sempre stai eseguendo un build firmato con una chiave non registrata (tipico passando da debug a release). |
| Utente di test disconnesso ogni settimana | Comportamento previsto delle app *External* in *Testing*: i refresh token scadono dopo 7 giorni ([§8.4](#84-audience-e-test-users)). |
| `access_denied` / *App has not been verified* al login | L'account usato non è tra i **test users** dell'Audience. |
| Errori di rete su `flutter pub get`, Gradle o `sdkmanager` in rete aziendale | Proxy/ispezione TLS. Imposta `HTTP_PROXY`/`HTTPS_PROXY`, `git config --global http.proxy`, in `android/gradle.properties` le `systemProp.http(s).proxyHost/proxyPort`, e per Dart la CA aziendale via `SSL_CERT_FILE`. |
| Build lentissime | Escludi dalle scansioni realtime di Windows Defender le cartelle dell'SDK Flutter, `%USERPROFILE%\.gradle` e la `build/` del progetto. |
| Errori su path lunghi | `git config --global core.longpaths true` e tieni il repo in un path corto (`C:\Repos\...`). |

---

## 13. Manutenzione dell'ambiente

```powershell
flutter upgrade            # aggiorna l'SDK sul canale stable
flutter --version          # verifica cosa hai installato
flutter pub outdated       # dipendenze da aggiornare
flutter clean              # quando il build cache dà problemi inspiegabili
```

- Aggiorna Android Studio e i componenti SDK dal SDK Manager quando esce una nuova API level: il vincolo `targetSdk` di Google Play si sposta ogni anno (agosto).
- Dopo ogni `flutter upgrade`, rilancia `flutter doctor -v` e `flutter test`.
- Se aggiungi macchine o sviluppatori, ricorda che **ogni keystore di debug ha un SHA-1 diverso**: va aggiunto un client OAuth Android per ciascuno.

---

## 14. Riferimenti

**Flutter / Android**
- [Install Flutter](https://docs.flutter.dev/install/manual) · [SDK archive](https://docs.flutter.dev/install/archive) · [Release notes](https://docs.flutter.dev/release/release-notes)
- [Set up Android development](https://docs.flutter.dev/platform-integration/android/setup)
- [Build and release an Android app](https://docs.flutter.dev/deployment/android)
- [Android Studio downloads](https://developer.android.com/studio) · [Release notes](https://androidstudio.googleblog.com/)
- [Target API level requirements for Google Play](https://support.google.com/googleplay/android-developer/answer/11926878)

**Google Cloud / Drive**
- [Create access credentials (Google Auth platform → Clients)](https://developers.google.com/workspace/guides/create-credentials)
- [Choose Google Drive API scopes](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)
- [Requesting minimum scopes](https://support.google.com/cloud/answer/13807380)
- [`google_sign_in`](https://pub.dev/packages/google_sign_in) · [`google_sign_in_android` (setup Android)](https://pub.dev/packages/google_sign_in_android)

**Open Food Facts**
- [Open Food Facts](https://world.openfoodfacts.org/) · [package `openfoodfacts`](https://pub.dev/packages/openfoodfacts) · [openfoodfacts-dart su GitHub](https://github.com/openfoodfacts/openfoodfacts-dart)
