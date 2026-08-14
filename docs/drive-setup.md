# Abilitare il backup su Google Drive

Il backup su Google Drive è l'unica funzione dell'app che richiede una
configurazione esterna. Senza di essa l'app **funziona normalmente**: la
sezione *Google Drive* in Impostazioni resta semplicemente inutilizzabile e il
tentativo di connettersi fallisce con un errore di autenticazione.

Questa configurazione va fatta **una volta per progetto Google Cloud**, da chi
compila l'app. Non è qualcosa che l'utente finale debba fare.

> **Perché serve**: Google non consente a un'app di richiedere l'accesso al
> Drive di un utente in forma anonima. L'app deve identificarsi con un *OAuth
> client id*, che Google lega alla coppia (package name, firma dell'APK). È lo
> stesso meccanismo che impedisce a un'app malevola di spacciarsi per questa.

## Cosa configurare, in sintesi

| Voce | Valore per questo progetto |
|---|---|
| Package name | `com.openfridgemanager.app` |
| API da abilitare | Google Drive API |
| Scope OAuth | `https://www.googleapis.com/auth/drive.appdata` |
| Tipo di OAuth client | Android |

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

Senza questo passaggio l'autenticazione riesce ma ogni chiamata di
backup/restore fallisce con un errore 403 di API disabilitata.

## 3. Configurare la schermata di consenso OAuth

1. *APIs & Services* → *OAuth consent screen*.
2. Tipo **External** (a meno che non si stia pubblicando dentro una
   organizzazione Google Workspace).
3. Compilare nome dell'app, email di supporto ed email di contatto.
4. Alla voce *Scopes*, aggiungere **solo**:

   ```
   https://www.googleapis.com/auth/drive.appdata
   ```

   È lo scope più ristretto che permetta un backup: dà accesso a una cartella
   nascosta riservata a questa app, e a nient'altro del Drive dell'utente. Non
   è uno scope "restricted", quindi **non** richiede la verifica di Google.
5. Finché l'app è in stato *Testing*, aggiungere gli account che potranno
   accedere in *Test users*: un account non elencato riceve un errore di
   accesso negato. In *Testing* i token di refresh scadono dopo 7 giorni, per
   cui l'utente dovrà riconnettersi; passando l'app a *In production* la
   scadenza sparisce.

## 4. Creare l'OAuth client Android

1. *APIs & Services* → *Credentials* → *Create Credentials* → *OAuth client ID*.
2. *Application type*: **Android**.
3. *Package name*: `com.openfridgemanager.app`.
4. *SHA-1 certificate fingerprint*: l'impronta della chiave con cui l'APK viene
   firmato (vedi sotto).

Serve **un OAuth client per ogni SHA-1**: uno per la chiave di debug e uno per
quella di release. Sono credenziali distinte nello stesso progetto, ed è
normale averne più di una. Se si pubblica su Google Play con *Play App
Signing*, va aggiunto anche un terzo client con lo SHA-1 che Play mostra in
*Release* → *Setup* → *App signing*, perché in quel caso l'APK consegnato agli
utenti è rifirmato da Google con una chiave diversa dalla propria.

Per un OAuth client Android **non viene scaricato alcun file**: non serve un
`google-services.json`, e il codice non contiene alcun client id. Google associa
l'app alla credenziale tramite package name + firma, verificati al momento del
sign-in. Per questo `GoogleSignInDriveAuth` chiama `initialize()` senza
`clientId` (il parametro esiste solo per le piattaforme che lo richiedono).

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

che stampa le impronte di tutte le varianti di build in un colpo solo.

Nell'output, la riga da copiare è quella che inizia con `SHA1:`, nel formato
`AB:CD:EF:...` (20 byte separati da due punti).

> `keytool` fa parte del JDK. Se il comando non viene trovato, si trova in
> `$JAVA_HOME/bin` — vedi `docs/dev-environment.md` per la toolchain di questo
> progetto.

### Release

Con lo stesso comando, puntando al proprio keystore di release:

```powershell
keytool -list -v -alias <alias-della-chiave> -keystore <percorso-del-keystore.jks>
```

> **Stato attuale del progetto**: `android/app/build.gradle.kts` legge la
> signing config di release da `android/key.properties` (non committato) e, se
> quel file manca, **ricade sulla chiave di debug** stampando un warning
> esplicito in console — vedi [`docs/release.md`](release.md). Finché non è
> stato generato un keystore di release vero, il solo OAuth client con lo
> SHA-1 di debug è sufficiente anche per `flutter build apk --release`. Prima
> di una distribuzione reale vanno fatte entrambe le cose: generare il
> keystore di release (procedura in `docs/release.md`) e registrarne lo SHA-1
> come ulteriore OAuth client qui sopra.

## 6. Verificare

1. Reinstallare l'app sul dispositivo (le credenziali OAuth vengono valutate
   all'installazione della firma, non a caldo).
2. *Impostazioni* → *Google Drive* → **Connetti**: deve comparire il selettore
   di account Google, seguito dalla richiesta di consenso.
3. **Esegui backup adesso**: al termine, la data dell'ultimo backup viene
   aggiornata.
4. *Ripristina*: deve elencare lo snapshot appena caricato.

Gli snapshot vivono nella cartella nascosta `appDataFolder` e **non sono
visibili** nell'interfaccia di Drive: è voluto (vedi ADR-04). Per verificarne
l'esistenza si può usare
[Drive API Explorer](https://developers.google.com/drive/api/v3/reference/files/list)
con `spaces=appDataFolder`.

## Problemi frequenti

| Sintomo | Causa quasi sempre |
|---|---|
| Sign-in fallisce subito, codice 10 / `DEVELOPER_ERROR` | SHA-1 o package name non corrispondono all'OAuth client. Verificare di aver usato l'`applicationId` `com.openfridgemanager.app` e lo SHA-1 della variante effettivamente installata. |
| Sign-in riesce, il backup fallisce con 403 | Drive API non abilitata sul progetto (passo 2). |
| *Accesso negato* durante il consenso | L'account non è tra i *Test users* e l'app è in stato *Testing*. |
| Funzionava, ha smesso dopo circa una settimana | Token di refresh scaduto: normale in stato *Testing*. Riconnettersi, o pubblicare l'app. |
| Il backup smette di funzionare dopo la pubblicazione su Play | Play App Signing rifirma l'APK: registrare anche lo SHA-1 mostrato da Play Console. |

## Riferimenti

- ADR-04 (`docs/adr/0004-backup-drive-snapshot.md`) — perché snapshot e non
  sync, scope scelti, retention, rischi del restore.
- `lib/data/drive/drive_auth.dart` — flusso di autenticazione e autorizzazione
  incrementale.
- `docs/dev-environment.md` — toolchain (JDK, Android SDK) di questo progetto.
- [`docs/release.md`](release.md) — come generare il keystore di release e
  perché il suo SHA-1 va registrato qui sopra prima di distribuire una build
  firmata.
