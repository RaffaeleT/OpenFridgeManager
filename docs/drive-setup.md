# Abilitare Google Drive (backup e dispensa condivisa)

Google Drive è l'unica funzione dell'app che richiede una configurazione
esterna, ed è **opzionale**. Senza di essa l'app funziona normalmente: il
backup su una cartella scelta dall'utente (Storage Access Framework, SAF)
resta disponibile **senza alcuna configurazione**, e le opzioni Drive non
compaiono nell'app (vedi [ADR-11](adr/0011-google-drive-backup-e-sync-condiviso.md), D1 e D8).

Questa configurazione va fatta **una volta per progetto Google Cloud**, da chi
compila l'app. Non è qualcosa che l'utente finale debba fare.

> **Perché serve**: Google non consente a un'app di richiedere l'accesso al
> Drive di un utente in forma anonima. L'app deve identificarsi con un *OAuth
> client id*, che Google lega alla coppia (package name, firma dell'APK). È lo
> stesso meccanismo che impedisce a un'app malevola di spacciarsi per questa.

> **Stato**: autenticazione (C1) e backup su Drive (C2) di ADR-11 sono nel
> codice; la dispensa condivisa (C3–C5) non ancora.

## Cosa configurare, in sintesi

| Voce | Valore per questo progetto |
|---|---|
| Package name | `com.openfridgemanager.app` |
| API da abilitare | Google Drive API |
| Scope OAuth | `https://www.googleapis.com/auth/drive.file` (non sensibile) |
| Schermata di consenso | External, pubblicata **In production** |
| OAuth client | **Android**, uno per ogni SHA-1 (debug, release, Play App Signing) |
| OAuth client | **Web**, il cui id va in `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` |

Il package name è l'`applicationId` definito in
`android/app/build.gradle.kts`. **Attenzione**: non coincide con il `namespace`
(`com.openfridgemanager.open_fridge_manager`) che compare nello stesso file.
Google vuole l'`applicationId`, cioè `com.openfridgemanager.app`; usare l'altro
produce un fallimento di sign-in con codice 10 (`DEVELOPER_ERROR`), che non
spiega la causa.

## 1. Creare il progetto Google Cloud

1. Aprire la [Google Cloud Console](https://console.cloud.google.com/).
2. Creare un nuovo progetto (o selezionarne uno esistente). Il nome è libero e
   non è visibile all'utente.

## 2. Abilitare la Drive API

1. *APIs & Services* → *Library*.
2. Cercare **Google Drive API** e premere *Enable*.

Senza questo passaggio l'autenticazione riesce ma ogni chiamata a Drive
fallisce con un errore 403 di API disabilitata.

## 3. Configurare la schermata di consenso OAuth

1. *APIs & Services* → *OAuth consent screen*.
2. Tipo **External** (a meno che non si stia pubblicando dentro una
   organizzazione Google Workspace).
3. Compilare nome dell'app, email di supporto ed email di contatto.
4. Alla voce *Scopes*, aggiungere **solo**:

   ```
   https://www.googleapis.com/auth/drive.file
   ```

   Dà accesso ai soli file creati o aperti dall'app, e a nient'altro del Drive
   dell'utente. È uno scope **non sensibile**: non richiede la verifica di
   Google. I backup restano visibili all'utente nel proprio Drive (a
   differenza di `drive.appdata`, che li nasconderebbe).
5. **Pubblicare l'app: *Publishing status* → *In production*.** È la scelta
   approvata in ADR-11 (D2). Con l'app in stato *Testing* i token di refresh
   scadono dopo 7 giorni, anche per `drive.file`, e l'utente dovrebbe
   riconnettersi ogni settimana: inaccettabile per un backup automatico. Con
   soli scope non sensibili la pubblicazione non richiede la verifica di
   Google. Che il token resti ottenibile in silenzio dopo 8 giorni va
   confermato nello spike S0.1 di ADR-11.

## 4. Creare gli OAuth client Android

1. *APIs & Services* → *Credentials* → *Create Credentials* → *OAuth client ID*.
2. *Application type*: **Android**.
3. *Package name*: `com.openfridgemanager.app`.
4. *SHA-1 certificate fingerprint*: l'impronta della chiave con cui l'APK viene
   firmato (vedi §5).

Serve **un OAuth client per ogni SHA-1**: uno per la chiave di debug, uno per
quella di release (quella di `android/key.properties`, vedi
[`docs/release.md`](release.md)) e, se si pubblica su Google Play con *Play App
Signing*, un terzo con lo SHA-1 che Play mostra in *Release* → *Setup* → *App
signing*, perché in quel caso l'APK consegnato agli utenti è rifirmato da
Google con una chiave diversa dalla propria. Sono credenziali distinte nello
stesso progetto, ed è normale averne più di una.

Per un OAuth client Android **non viene scaricato alcun file**: non serve un
`google-services.json`. Google associa l'app alla credenziale tramite package
name + firma, verificati al momento del sign-in.

## 5. Ottenere le impronte SHA-1

### Debug

La chiave di debug è generata automaticamente da Android ed è la stessa per
tutti i progetti sulla stessa macchina.

```powershell
keytool -list -v -alias androiddebugkey `
  -keystore "$env:USERPROFILE\.android\debug.keystore" `
  -storepass android -keypass android
```

Su Linux/macOS:

```bash
keytool -list -v -alias androiddebugkey \
  -keystore ~/.android/debug.keystore \
  -storepass android -keypass android
```

In alternativa, dalla cartella `android/` del progetto:

```powershell
./gradlew signingReport
```

che stampa le impronte di tutte le varianti di build in un colpo solo. Nell'output
la riga da copiare è quella che inizia con `SHA1:`, nel formato `AB:CD:EF:...`
(20 byte separati da due punti).

> `keytool` fa parte del JDK. Se il comando non viene trovato, si trova in
> `$JAVA_HOME/bin` — vedi [`docs/dev-environment.md`](dev-environment.md) per
> la toolchain di questo progetto.

### Release

Con lo stesso comando, puntando al keystore di release (vedi
[`docs/release.md`](release.md), §1 e §3):

```powershell
keytool -list -v -alias <alias-della-chiave> -keystore <percorso-del-keystore.jks>
```

> Se `android/key.properties` non esiste, la build di release viene firmata
> **con la chiave di debug**: in quel caso l'unico client che serve per
> `flutter run --release` è quello con lo SHA-1 di debug. Prima di una
> distribuzione reale vanno registrati anche lo SHA-1 del keystore di release
> e, con Play App Signing, quello di Play.

## 6. Creare l'OAuth client Web

`google_sign_in` 7.x su Android richiede un `serverClientId` quando non c'è un
`google-services.json`; senza di esso `authenticate` fallisce con
`serverClientId must be provided on Android`. Va quindi creato un client di tipo
**Web**, anche se l'app non ha alcun backend:

1. *APIs & Services* → *Credentials* → *Create Credentials* → *OAuth client ID*.
2. *Application type*: **Web application**. Il nome è libero; non servono
   origini né redirect URI autorizzati.
3. Copiare il *Client ID* (`...apps.googleusercontent.com`).

L'id si passa **a build time**:

```powershell
flutter run --release --dart-define=GOOGLE_SERVER_CLIENT_ID=<client-id-web>.apps.googleusercontent.com
flutter build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=<client-id-web>.apps.googleusercontent.com
```

Un client id è pubblico, non un segreto (lo annota già
[`docs/dev-environment.md`](dev-environment.md)), ma non è committato nel
repository: ciascuno compila con il proprio. **Senza
`GOOGLE_SERVER_CLIENT_ID` le opzioni Drive non compaiono** nell'app; la
destinazione SAF e il resto dell'app restano identici.

## 7. Verificare

Fare la prova su una build **release** (R8 è attivo, `isMinifyEnabled = true`,
e alcuni problemi emergono solo lì), installata sul dispositivo: le credenziali
OAuth sono valutate sulla firma dell'APK installato.

1. Compilare con `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` e installare.
2. In Impostazioni → Backup deve comparire il pulsante **Usa Google Drive**;
   premerlo deve mostrare il selettore di account Google, seguito dalla
   richiesta di consenso per `drive.file`. Al termine la destinazione diventa
   "Google Drive: <email>" e il pulsante diventa **Riconnetti Google Drive**.
3. Eseguire un backup manuale: il file compare in `Open Fridge Manager/Backup`
   nel Drive dell'utente (visibile, a differenza di `drive.appdata`).
4. Ripristinare: deve elencare lo snapshot appena caricato. Dopo il ripristino
   la destinazione resta Google Drive (ADR-11, D7: il restore non riporta le
   impostazioni del dispositivo).

## Se lo spike S0 sceglie lo scope `drive` (possibilità, non un passo da fare ora)

Il backup usa sempre `drive.file`. Solo se lo spike S0 di ADR-11 porta a P2 (la
condivisione della dispensa fra account diversi richiede lo scope `drive`),
cambierà questo:

- `drive` è uno scope **restricted**: andrebbe aggiunto alla schermata di
  consenso, ma verrebbe richiesto in modo incrementale solo a chi attiva la
  condivisione;
- senza la verifica di Google (con valutazione di sicurezza) l'app mostrerebbe
  la schermata "app non verificata" e sarebbe limitata a **100 utenti**;
- l'app potrebbe leggere e cancellare tutto il Drive dei membri che concedono
  lo scope.

Se S0 conferma P1 (`drive.file` + Picker) o P3, nessuna di queste conseguenze
si applica. L'esito sarà registrato come emendamento di ADR-11.

## Problemi frequenti

| Sintomo | Causa quasi sempre |
|---|---|
| Le opzioni Drive non compaiono | Build senza `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. |
| Errore `serverClientId must be provided on Android` | Come sopra, o id passato vuoto. |
| Sign-in fallisce subito, codice 10 / `DEVELOPER_ERROR` | SHA-1 o package name non corrispondono a un OAuth client Android. Verificare l'`applicationId` `com.openfridgemanager.app` e lo SHA-1 della variante effettivamente installata. |
| Sign-in riesce, le chiamate falliscono con 403 | Drive API non abilitata sul progetto (passo 2). |
| *Accesso negato* durante il consenso | App ancora in *Testing* e account non tra i *Test users*: pubblicarla *In production* (passo 3). |
| Funzionava, ha smesso dopo circa una settimana | App rimasta in *Testing*: i token di refresh scadono dopo 7 giorni. Pubblicarla *In production*. |
| Funziona in debug ma non in release | Manca il client Android con lo SHA-1 della chiave di release, oppure un problema R8 visibile solo in release. |
| Smette di funzionare dopo la pubblicazione su Play | Play App Signing rifirma l'APK: registrare anche lo SHA-1 mostrato da Play Console. |

## Riferimenti

- [ADR-11](adr/0011-google-drive-backup-e-sync-condiviso.md) — D1 (Drive come
  destinazione di backup), D2 (scope), D8 (questi prerequisiti), spike S0.
- [`docs/release.md`](release.md) — keystore di release e `key.properties`.
- [`docs/dev-environment.md`](dev-environment.md) — toolchain (JDK, Android SDK).
