# Manuale di setup dell'ambiente di sviluppo

Guida completa per portare una macchina **Windows 11** da zero a "posso compilare ed eseguire OpenFridgeManager su un dispositivo Android", inclusa la configurazione dell'unico servizio esterno rimasto (Open Food Facts).

> **Stato del progetto**: OpenFridgeManager è in fase di design, il codice Flutter non è ancora stato generato. Le sezioni [6](#6-creazione-del-progetto-flutter) e successive descrivono quindi anche il *bootstrap* del progetto, non solo la sua compilazione.

> **Aggiornamento 2026-08-14 — niente più Google Cloud.** Questo manuale è stato scritto quando il backup usava il Google Drive dell'utente. Con [ADR-05](adr/0005-backup-saf-cartella-utente.md) il backup scrive in una cartella scelta dall'utente sul dispositivo (Storage Access Framework): **non servono più progetto Google Cloud, Drive API, OAuth client né account Google**, e non c'è alcun legame tra chiave di firma e funzionamento del backup. La ex sezione 8 è conservata solo come nota storica, e con essa gli accenni al login Google in [§5.1](#51-emulatore-android) e [§12](#12-troubleshooting), che riguardano un flusso non più presente nell'app.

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
8. [~~Google Cloud: progetto, Drive API e credenziali OAuth~~ — non più necessario](#8-google-cloud-progetto-drive-api-e-credenziali-oauth--non-più-necessario)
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
| **Open Food Facts** | contribuire nuovi prodotti al database (feature opt-in nelle Settings) | gratuito |
| **GitHub** | repository | gratuito |
| **Google Play Console** | pubblicare la prima release Android | 25 USD una volta |

> **Nessun account Google serve allo sviluppo.** L'app non ha backend e non usa servizi Google: il backup scrive in una cartella scelta dall'utente sul dispositivo (vedi [ADR-05](adr/0005-backup-saf-cartella-utente.md)). Un account Google resta necessario soltanto per la Play Console, se e quando si pubblica.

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
2. `Tools → Device Manager → Create Virtual Device`, scegli un telefono recente (es. Pixel 8), system image **API 36**, e in *Additional settings* abilita l'accelerazione grafica hardware.
3. Avvio da terminale:
   ```powershell
   flutter emulators
   flutter emulators --launch <emulator_id>
   ```

> **L'emulatore non basta per il backup.** Il selettore di cartella dello Storage Access Framework, la persistenza del grant e il comportamento dei document provider variano per versione di Android, OEM e provider: l'emulatore ne copre una configurazione sola e non è rappresentativo. La verifica end-to-end di backup e restore va fatta su un dispositivo fisico (vedi [ADR-05](adr/0005-backup-saf-cartella-utente.md)).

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

L'`applicationId` Android (es. `com.esempio.openfridgemanager`) è **difficile da cambiare dopo**: identifica l'app sul Play Store, e cambiarlo dopo la prima pubblicazione significa pubblicare un'app diversa. Scegli un dominio reverse-DNS che controlli (o `io.github.<utente>` se ti appoggi a GitHub) e **fissa la scelta ora**.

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

I plugin scelti (scanner di barcode, camera, storage locale, Storage Access Framework) possono imporre un `minSdk` superiore al default del template: verifica il requisito di ciascun plugin quando lo aggiungi e alza `minSdk` in `android/app/build.gradle.kts` di conseguenza. La scelta dei plugin è materia di ADR, non di questo manuale.

---

## 7. Firma dell'app: keystore di debug e di release

### 7.1 SHA-1 del keystore di debug

Il keystore di debug viene creato automaticamente al primo build in `%USERPROFILE%\.android\debug.keystore`.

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

Nessun servizio esterno va informato di questo fingerprint: da [ADR-05](adr/0005-backup-saf-cartella-utente.md) l'app non ha alcuna identità presso Google, e il backup funziona identicamente in debug e in release. L'SHA-1 serve solo a Play Console (Play App Signing) quando si pubblica.

---

## 8. Google Cloud: progetto, Drive API e credenziali OAuth — non più necessario

> **Sezione superata.** Fino al 2026-08-14 il backup dell'app usava il Google Drive dell'utente via OAuth, e questa sezione descriveva come creare il progetto Google Cloud, abilitare la Drive API, configurare gli scope (`drive.appdata`) e registrare un client OAuth Android per **ogni** fingerprint di firma, più un client Web per `serverClientId`.
>
> Con [ADR-05](adr/0005-backup-saf-cartella-utente.md) tutto questo è stato **rimosso dall'app**: il backup scrive in una cartella che l'utente sceglie sul dispositivo tramite Storage Access Framework, senza account, senza rete e senza alcuna identità presso Google. Non c'è nulla da configurare qui, e nessun passo di questo manuale dipende più da un progetto Cloud.
>
> Cosa resta vero e dove trovarlo:
>
> - la **firma dell'app** serve ancora, ma solo per la distribuzione: vedi [§7](#7-firma-dellapp-keystore-di-debug-e-di-release) e [`docs/release.md`](release.md);
> - l'unico servizio esterno rimasto è **Open Food Facts**, in [§9](#9-open-food-facts);
> - il vincolo di piattaforma che ha determinato la scelta (su Android 11+ `dart:io` non può scrivere in una cartella scelta dall'utente, perché `File` non indirizza URI `content://`) è documentato in ADR-05, non qui.
>
> La sezione è conservata come segnaposto per non rompere i riferimenti numerici alle sezioni successive.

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
2. **Non testare le scritture in produzione.** OFF mette a disposizione un ambiente di staging con una copia del database, su un **dominio diverso**: `openfoodfacts.net` (host `world.openfoodfacts.net`), non un sottodominio di `openfoodfacts.org`.

Su `openfoodfacts: 3.30.2` — la versione in `pubspec.lock` — l'ambiente si sceglie **per chiamata**, con il parametro `uriHelper` di `OpenFoodAPIClient`, usando una delle due costanti del package:

| Costante | Dominio | Note |
|---|---|---|
| `uriHelperFoodProd` | `openfoodfacts.org` | default di tutti i metodi del client |
| `uriHelperFoodTest` | `openfoodfacts.net` | `isTestMode: true`, include le credenziali HTTP di base dello staging |

```dart
await OpenFoodAPIClient.saveProduct(
  user,
  product,
  uriHelper: useTestEnvironment ? uriHelperFoodTest : uriHelperFoodProd,
);
```

> **Nota su una vecchia API.** Versioni precedenti del package selezionavano l'ambiente globalmente con `QueryType.TEST` / `OpenFoodAPIConfiguration.globalQueryType`. **In 3.30.2 non esistono più**: `QueryType` sopravvive solo in un commento del sorgente e non c'è alcun `globalQueryType`. Documentazione o esempi che li citano si riferiscono a versioni superate.

Nell'app la scelta è incapsulata in `RemoteOffWriteClient.useTestEnvironment`, che vale **`kDebugMode` per default**: le build di debug scrivono sullo staging, quelle di release in produzione. Il campo è sovrascrivibile dal costruttore, così i test fissano il comportamento indipendentemente dalla modalità in cui gira il test runner.

### 9.3 `--dart-define` dell'account di fallback OFF

Le contribuzioni usano il modello ibrido di [ADR-06](adr/0006-credenziali-off-ibride.md): se l'utente ha configurato il proprio account OFF in Impostazioni si usa quello, altrimenti si ripiega su un account **compilato nella build** tramite due `--dart-define`.

| Define | Contenuto |
|---|---|
| `OFF_FALLBACK_USERNAME` | username dell'account OFF di fallback |
| `OFF_FALLBACK_PASSWORD` | password dello stesso account |

```powershell
flutter run --dart-define=OFF_FALLBACK_USERNAME=<utente> --dart-define=OFF_FALLBACK_PASSWORD=<password>
flutter build apk --release --dart-define=OFF_FALLBACK_USERNAME=<utente> --dart-define=OFF_FALLBACK_PASSWORD=<password>
```

Il fallback è attivo **solo se entrambi i valori sono non vuoti** dopo il trim: mezza configurazione equivale a nessuna configurazione. Omettendoli entrambi — il caso normale di una build da sorgente — l'app degrada al comportamento solo-utente, senza errori né avvisi: chi non ha un account OFF configurato semplicemente non contribuisce.

> **Attenzione: questi sono segreti veri, a differenza degli identificatori di configurazione.** Un client ID OAuth è un identificatore pubblico; una password OFF no. E `--dart-define` **non è un meccanismo di segretezza**: il valore finisce nel binario ed è estraibile da un APK con strumenti banali (`strings`, decompilazione). Di conseguenza:
>
> - **non committare mai** questi valori, né in `dart_defines.json`, né in uno script, né in un file di configurazione dell'IDE;
> - in CI vanno passati come **secret della pipeline**, iniettati nel comando di build, mai stampati nei log;
> - usa un account OFF **dedicato all'app**, senza privilegi di moderazione e la cui compromissione non tocchi nient'altro; considera la sua password come pubblicata e ruotabile.
>
> Il rischio di estrazione del segreto e quello di ban dell'account condiviso sono **accettati e documentati** in ADR-06, che riporta anche la **questione aperta sulla conformità ai termini d'uso di OFF**: da risolvere **prima** di pubblicare una release che porti davvero questi define.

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
- Le decisioni prese durante il setup che vincolano il progetto (applicationId, destinazione del backup, uso di FVM, `minSdk`) vanno registrate come ADR, non lasciate in questo manuale.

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

- [ ] Scelta di una cartella di backup dal selettore SAF, backup e restore riusciti **su dispositivo fisico** (non in emulatore)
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
- Se aggiungi macchine o sviluppatori, ricorda che **ogni keystore di debug ha un SHA-1 diverso**: irrilevante per il funzionamento dell'app, ma va tenuto presente per Play App Signing.

---

## 14. Riferimenti

**Flutter / Android**
- [Install Flutter](https://docs.flutter.dev/install/manual) · [SDK archive](https://docs.flutter.dev/install/archive) · [Release notes](https://docs.flutter.dev/release/release-notes)
- [Set up Android development](https://docs.flutter.dev/platform-integration/android/setup)
- [Build and release an Android app](https://docs.flutter.dev/deployment/android)
- [Android Studio downloads](https://developer.android.com/studio) · [Release notes](https://androidstudio.googleblog.com/)
- [Target API level requirements for Google Play](https://support.google.com/googleplay/android-developer/answer/11926878)

**Storage Access Framework (backup)**
- [Open files using the Storage Access Framework](https://developer.android.com/guide/topics/providers/document-provider) · [Persistable URI permissions](https://developer.android.com/reference/android/content/ContentResolver#takePersistableUriPermission(android.net.Uri,%20int))
- [`saf_util`](https://pub.dev/packages/saf_util) · [`saf_stream`](https://pub.dev/packages/saf_stream)
- [ADR-05](adr/0005-backup-saf-cartella-utente.md) — perché SAF e non Google Drive, e cosa comporta

**Open Food Facts**
- [Open Food Facts](https://world.openfoodfacts.org/) · [package `openfoodfacts`](https://pub.dev/packages/openfoodfacts) · [openfoodfacts-dart su GitHub](https://github.com/openfoodfacts/openfoodfacts-dart)
