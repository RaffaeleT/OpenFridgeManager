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

> **Stato**: autenticazione (C1), backup su Drive (C2), motore di sync (C3),
> trasporto su Drive (C4) e interfaccia della dispensa condivisa (C5) di
> ADR-11 sono nel codice. La dispensa condivisa usa per default lo scope
> `drive` (ADR-11, emendamento E10): con esso un secondo account Google,
> invitato dall'app, entra nella dispensa e sincronizza nei due sensi
> (verificato su due telefoni). Resta da verificare quanto dura l'accesso
> silenzioso nei giorni (vedi §3 e §8).

## Cosa configurare, in sintesi

| Voce | Valore per questo progetto |
|---|---|
| Package name | `com.raffaeleturra.openfridgemanager` |
| API da abilitare | Google Drive API |
| Scope OAuth del backup | `https://www.googleapis.com/auth/drive.file` (non sensibile) |
| Scope OAuth della dispensa condivisa | `https://www.googleapis.com/auth/drive` (**restricted**), necessario per condividere fra account diversi |
| Schermata di consenso | External, pubblicata **In production** |
| OAuth client | **Android**, uno per ogni SHA-1 (debug, release, Play App Signing) |
| OAuth client | **Web**, il cui id va in `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` |

Il package name è l'`applicationId` definito in
`android/app/build.gradle.kts`, oggi uguale al `namespace` dello stesso file.
Google vuole l'`applicationId`: se un giorno i due divergessero, usare il
`namespace` produrrebbe un fallimento di sign-in con codice 10
(`DEVELOPER_ERROR`), che non spiega la causa.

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

Nella console attuale la schermata di consenso e i client OAuth stanno sotto
**Google Auth Platform** (menu di navigazione → *Google Auth Platform*, oppure
*APIs & Services* → *OAuth consent screen*, che porta lì). Il menu a sinistra ha
le voci *Overview*, *Branding*, *Audience*, *Clients*, *Data Access*,
*Verification Center*. I nomi esatti possono cambiare leggermente fra una
versione e l'altra della console.

1. **Prima configurazione.** Se il progetto non ha ancora una configurazione,
   *Overview* mostra *Get started*. La procedura guidata chiede, in ordine:
   - *App Information*: nome dell'app (quello che l'utente vede nel consenso,
     es. "Open Fridge Manager") ed email di supporto;
   - *Audience*: **External** (Internal è disponibile solo dentro
     un'organizzazione Google Workspace e limita l'app ai suoi utenti);
   - *Contact Information*: un'email per le comunicazioni di Google;
   - *Finish*: accettare la policy sui dati utente, poi *Create*.
2. **Scope** → *Data Access* → *Add or remove scopes*. Selezionare questi due,
   e nient'altro:

   ```
   https://www.googleapis.com/auth/drive.file
   https://www.googleapis.com/auth/drive
   ```

   poi *Update* e *Save*. Se gli scope non compaiono nella lista, la Drive API
   non è abilitata (§2).

   - `drive.file` serve al **backup**: dà accesso ai soli file creati o aperti
     dall'app, e a nient'altro del Drive dell'utente. È **non sensibile**
     (finisce fra i *non-sensitive scopes*) e non richiede la verifica di
     Google. I backup restano visibili all'utente nel proprio Drive (a
     differenza di `drive.appdata`, che li nasconderebbe).
   - `drive` serve alla **dispensa condivisa**: senza di esso un account
     invitato non riesce ad aprire il file del proprietario (ADR-11, E5 ed
     E10). È **restricted**: finisce fra i *restricted scopes* e la console
     segnala che richiederebbe la verifica di Google. Senza verifica l'app
     resta utilizzabile, ma con la schermata "app non verificata" e un tetto
     di **100 utenti**; e chi concede lo scope dà all'app accesso in lettura e
     cancellazione a **tutto** il proprio Drive (vedi §8).

   L'app chiede gli scope a runtime, in modo incrementale: `drive.file` quando
   si sceglie il backup su Drive, `drive` solo quando si crea, si raggiunge o
   si riconnette una dispensa condivisa. Chi usa solo il backup non vede mai la
   richiesta di `drive`. Registrarli qui serve a dichiararli nella schermata di
   consenso.
3. **Pubblicazione** → *Audience* → *Publishing status* mostra *Testing*:
   premere **Publish app** e confermare. Lo stato diventa *In production*. È la
   scelta approvata in ADR-11 (D2). Con l'app in *Testing* i token di refresh
   scadono dopo 7 giorni, anche per `drive.file`, e l'utente dovrebbe
   riconnettersi ogni settimana: inaccettabile per un backup automatico. Con
   soli scope non sensibili la pubblicazione non richiede la verifica di
   Google; la console può comunque mostrare un avviso sulla verifica, che per
   questo caso si può ignorare. Lo scope `drive` della dispensa è restricted:
   senza verifica l'app resta nel regime "non verificata" descritto sopra.
   Che il token resti ottenibile in silenzio dopo 8 giorni, per `drive.file`
   e per `drive`, **non è ancora verificato** (ADR-11, S0.1, S0.4 ed E10).

   Finché resta in *Testing*, solo gli account elencati in *Audience* → *Test
   users* possono accedere: se si vuole provare prima di pubblicare, aggiungere
   lì gli account dei telefoni di prova.

## 4. Creare gli OAuth client Android

1. *Google Auth Platform* → *Clients* → *Create client* (equivalente:
   *APIs & Services* → *Credentials* → *Create credentials* → *OAuth client ID*).
2. *Application type*: **Android**.
3. *Name*: libero, ma conviene che dica quale chiave rappresenta (es. "Android
   debug", "Android release").
4. *Package name*: `com.raffaeleturra.openfridgemanager`.
5. *SHA-1 certificate fingerprint*: l'impronta della chiave con cui l'APK viene
   firmato (vedi §5).
6. *Create*. Lasciare vuote le opzioni facoltative (custom URI scheme, App
   Check/verifica della proprietà dell'app).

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

1. *Google Auth Platform* → *Clients* → *Create client*.
2. *Application type*: **Web application**. Il nome è libero; lasciare vuoti
   *Authorized JavaScript origins* e *Authorized redirect URIs*.
3. *Create*, poi copiare il *Client ID* (`...apps.googleusercontent.com`). Il
   *client secret* che la console mostra non serve e non va messo nell'app.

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
   richiesta di consenso per `drive.file` **soltanto**: né la richiesta
   dell'intero Drive né la schermata "app non verificata", che appartengono
   alla dispensa condivisa. Al termine la destinazione diventa
   "Google Drive: <email>" e il pulsante diventa **Riconnetti Google Drive**.
3. Eseguire un backup manuale: il file compare in `Open Fridge Manager/Backup`
   nel Drive dell'utente (visibile, a differenza di `drive.appdata`).
4. Ripristinare: deve elencare lo snapshot appena caricato. Dopo il ripristino
   la destinazione resta Google Drive (ADR-11, D7: il restore non riporta le
   impostazioni del dispositivo).

La prova completa a due telefoni (stesso account, account diversi, assenza di
UI di Google non richiesta, backup e ripristino con la dispensa) è in
[`drive-checklist.md`](drive-checklist.md).

## 8. Usare la dispensa condivisa

Con la configurazione sopra, in Impostazioni compare la sezione
**Condivisione**.

- **Crea dispensa** (chi la possiede): autorizza Google Drive, con la
  richiesta di accesso all'intero Drive (scope `drive`) e, senza verifica di
  Google, la schermata "app non verificata"; poi scrive il file
  `Open Fridge Manager/Dispensa condivisa`. Se l'account ne ha già una, l'app
  propone di unirsi a quella.
- **Invito**: **l'accesso lo dà l'invito**. Il proprietario scrive in *Invita*
  l'email dell'account Google che l'altra persona usa **nell'app sul suo
  telefono** (Drive le manda una mail e le dà accesso in scrittura al solo file
  della dispensa), poi le manda *Copia codice* o *Copia link*. Codice e link
  servono solo a trovare il file: da soli non danno accesso, e l'app non crea
  mai un accesso aperto a "chiunque abbia il link". Il proprietario vede chi ha
  accesso e può rimuoverlo.
- **Unisciti**: con lo **stesso account** la dispensa viene trovata da sola;
  altrimenti si incolla il codice o il link. La finestra mostra l'account in
  uso nell'app: deve essere quello invitato. Senza invito, o con l'invito
  mandato a un altro indirizzo, Drive risponde 404 e l'app lo dice
  ("Dispensa non trovata o non accessibile con questo account"). Se il
  dispositivo ha già dei dati si sceglie fra **Unisci** e **Sostituisci**.
- **Esci** lascia i dati sul dispositivo; **Elimina dispensa** (solo il
  proprietario) sposta il file nel cestino di Drive.

La sincronizzazione avviene solo con l'app aperta (dopo una modifica, al
ritorno in primo piano, ogni 5 minuti) e quando va in background con modifiche
in attesa; non c'è alcun job in background.

### Lo scope `drive` e i suoi costi

Dall'emendamento E10 di ADR-11 la dispensa condivisa chiede `drive` per
default; **non serve più alcuna opzione di build**. Il backup resta su
`drive.file`. I costi, accettati dall'utente:

- `drive` è **restricted**: senza la verifica di Google (con valutazione di
  sicurezza) l'app mostra la schermata "app non verificata" a chi crea o
  raggiunge una dispensa, ed è limitata a **100 utenti**;
- chi concede lo scope dà all'app la possibilità di leggere e cancellare
  **tutto** il proprio Drive. Il codice non la usa: raggiunge i file solo per
  id, dentro le cartelle dell'app o tramite i suoi marcatori `appProperties`;
- quanto resta ottenibile in silenzio il token di `drive` nei giorni **non è
  ancora verificato**: se scadesse, la sezione Condivisione mostrerebbe
  *Riconnetti*, mai una finestra di Google non richiesta.

**Chi aggiorna l'app** essendo già in una dispensa, con il solo `drive.file`
concesso: il primo sync (o l'apertura della sezione Condivisione) trova il
token di `drive` mancante, i sync automatici si fermano e compare
**Riconnetti**; premendolo si concede `drive` e il sync riparte. I dati locali
e l'appartenenza alla dispensa restano.

**Tornare a `drive.file`** (nessuno scope restricted, ma niente condivisione
fra account diversi: solo fra dispositivi dello stesso account):

```powershell
flutter build apk --release `
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<client-id-web>.apps.googleusercontent.com `
  --dart-define=SYNC_DRIVE_SCOPE=file
```

In questa build il proprietario vede un avviso accanto a *Invita*. Ogni valore
diverso da `file` e `full` (quest'ultimo, il nome dell'opzione di prova
precedente, equivale al default) è trattato come `file`: un errore di battitura
non deve mai finire per chiedere lo scope più ampio. Il selettore di file di
Google (opzione P1 di ADR-11, che avrebbe evitato `drive`) non è implementato.

## Problemi frequenti

| Sintomo | Causa quasi sempre |
|---|---|
| Le opzioni Drive non compaiono | Build senza `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. |
| Errore `serverClientId must be provided on Android` | Come sopra, o id passato vuoto. |
| Sign-in fallisce subito, codice 10 / `DEVELOPER_ERROR` | SHA-1 o package name non corrispondono a un OAuth client Android. Verificare l'`applicationId` `com.raffaeleturra.openfridgemanager` e lo SHA-1 della variante effettivamente installata. |
| Sign-in riesce, le chiamate falliscono con 403 | Drive API non abilitata sul progetto (passo 2). |
| *Accesso negato* durante il consenso | App ancora in *Testing* e account non tra i *Test users*: pubblicarla *In production* (passo 3). |
| Funzionava, ha smesso dopo circa una settimana | App rimasta in *Testing*: i token di refresh scadono dopo 7 giorni. Pubblicarla *In production*. |
| Chi si unisce con il codice riceve "Dispensa non trovata o non accessibile con questo account" | Il proprietario non lo ha invitato, o ha invitato un indirizzo diverso dall'account Google usato nell'app su quel telefono (la finestra del codice lo mostra). Codice e link da soli non danno accesso. I dettagli tecnici riportano `HTTP 404`, l'account e lo scope. |
| Dopo l'aggiornamento la sezione Condivisione chiede *Riconnetti* | Atteso una volta per chi era in una dispensa con il solo `drive.file`: la dispensa ora chiede `drive`. |
| Il consenso della dispensa mostra "app non verificata" | Atteso con lo scope `drive` senza verifica di Google (§3). Non compare per il solo backup. |
| Funziona in debug ma non in release | Manca il client Android con lo SHA-1 della chiave di release, oppure un problema R8 visibile solo in release. |
| Smette di funzionare dopo la pubblicazione su Play | Play App Signing rifirma l'APK: registrare anche lo SHA-1 mostrato da Play Console. |
| Su un telefono con più account Google compare *Riconnetti* dopo ogni riavvio dell'app | Backup e sync automatici chiedono il token senza indicare l'account, per non mostrare mai UI di Google in background (ADR-11, E9); se il sistema non sa quale account usare risponde "non autorizzato". Annotarlo: è il passo 14 di [`drive-checklist.md`](drive-checklist.md). |

## Riferimenti

- [ADR-11](adr/0011-google-drive-backup-e-sync-condiviso.md) — D1 (Drive come
  destinazione di backup), D2 (scope), D8 (questi prerequisiti), spike S0,
  emendamento E10 (scope `drive` per la dispensa).
- [`docs/release.md`](release.md) — keystore di release e `key.properties`.
- [`docs/dev-environment.md`](dev-environment.md) — toolchain (JDK, Android SDK).
