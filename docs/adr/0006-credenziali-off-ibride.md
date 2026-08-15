# ADR-06 / ADR-20260815-credenziali-off-ibride: Credenziali Open Food Facts in modello ibrido (account utente con precedenza, fallback di build)

**Date**: 2026-08-15
**Status**: accepted

> Nota sull'identificatore: vedi la nota in ADR-01 riguardo alla coesistenza
> della numerazione `ADR-0N` richiesta dai piani e del formato
> `ADR-YYYYMMDD-slug` del template preesistente.

## Trigger

La feature di contribuzione a Open Food Facts (T12) funzionava solo per chi
aveva registrato un proprio account OFF e lo aveva inserito in Impostazioni.
Sul campo questo significa che la funzione, per la stragrande maggioranza degli
utenti, non esiste: nessuno crea un account su un sito di terzi per arricchire
un database che non sa di usare.

## Context

Scrivere su OFF richiede credenziali: `OpenFoodAPIClient.saveProduct` prende un
`User(userId, password)` e senza di esso la scrittura viene rifiutata. Non
esiste una modalità anonima di scrittura, né un token applicativo distinto
dall'identità di un contributore: sul modello OFF l'app non può presentarsi
come sé stessa, deve presentarsi come *qualcuno*.

Le credenziali dell'utente sono già gestite (`SecureOffCredentialsStore` su
`flutter_secure_storage`, keystore Android) e consumate da un solo punto,
`OffContributionQueue`, attraverso l'interfaccia `OffCredentialsStore` che
restituisce una coppia eventualmente `null`. Quando è `null` la coda non ha
niente da fare e scarta il lavoro.

L'app è open source e distribuita come APK: qualunque cosa venga compilata nel
binario è, per costruzione, leggibile da chi lo possiede. Non esiste in questo
progetto un backend proprio che possa fare da proxy autenticato, e introdurne
uno per questa sola feature significherebbe darsi un'infrastruttura da
mantenere, dei costi e una superficie di privacy che oggi l'app non ha
(vedi ADR-05: nessun servizio remoto, nessun account, nessun terzo).

## Decision

La risoluzione delle credenziali OFF diventa **ibrida**: l'account dell'utente
ha sempre la precedenza; in sua assenza le contribuzioni vengono inviate con un
**account di fallback compilato nella build** via `--dart-define`; in assenza di
entrambi la contribuzione semplicemente non parte. La logica vive in un
decoratore, `OffCredentialsResolver`, che avvolge lo store utente senza
modificarlo: `read()` risolve, mentre `save()` e `clear()` delegano **sempre**
allo store dell'utente e non toccano mai il fallback.

## Come è risolto l'account, esattamente

`OffCredentialsResolver.read()`:

1. legge lo store utente; se la coppia esiste **e** username e password non
   sono vuoti né soli spazi → è l'account **utente**;
2. altrimenti, se la build porta un fallback → è l'account **fallback**;
3. altrimenti `null` → **nessun account**, la coda scarta la contribuzione.

Tre dettagli non sono cosmetici:

- **Il guardiano sul vuoto.** Il form di Impostazioni non valida i campi:
  salvare a campi vuoti persisterebbe `OffCredentials('', '')`, che è non-`null`
  e maschererebbe il fallback con credenziali che OFF può solo rifiutare. Una
  coppia con username o password vuoti o whitespace-only è quindi trattata come
  "nessun account utente". Il trim entra **solo nella decisione**: la password
  dell'utente viene restituita intatta, perché uno spazio iniziale o finale può
  farne parte legittimamente. Il fallback invece viene trimmato anche in
  valore, perché arriva da una riga di comando di build dove uno spazio è un
  incidente, mai un'intenzione.
- **Il fallback esiste solo se entrambi i define sono non vuoti.**
  `String.fromEnvironment` restituisce `''`, mai `null`, quando il define manca:
  "configurato" è quindi definito come "entrambi i valori non vuoti dopo trim",
  non come "entrambi non nulli". Una build con il solo username configurato non
  ha un fallback a metà, non ha alcun fallback.
- **Il fallback è iniettabile dal costruttore.** `String.fromEnvironment` è
  `const`, valutato a compile time: non è sovrascrivibile da un test. Il
  parametro esiste per la testabilità, e permette di coprire tutti e tre i rami
  della risoluzione senza ricompilare.

## Il vincolo di non-contaminazione

**Il fallback non deve mai finire nel keystore dell'utente.** È il vincolo
critico di questo design ed è anche il modo più facile di romperlo per
distrazione: basta cablare Impostazioni sul resolver invece che sullo store
grezzo. La sezione Impostazioni precarica i `TextField` con `store.read()`; se
quello store fosse il resolver, un utente senza account vedrebbe comparire
username e password del fallback nel form, e il primo "Salva" — anche senza
modificare nulla — li scriverebbe nel proprio keystore. Da quel momento l'utente
avrebbe un "proprio" account che è in realtà l'account condiviso, promosso a
credenziali personali in modo permanente e invisibile: `clear()` diventerebbe
l'unico modo di tornare indietro, e nessuno saprebbe di doverlo fare.

Per questo la separazione è esplicita e verificata:

- `OffContributionQueue` riceve `offCredentialsResolverProvider` (il resolver);
- la sezione Impostazioni riceve `offCredentialsStoreProvider` (lo store grezzo);
- `off_contribution_section.dart` contiene un
  `assert(store is! OffCredentialsResolver, ...)` che fa fallire rumorosamente
  in debug un refactor futuro che ricablasse il provider sbagliato.

L'assert è una difesa in debug, non una garanzia in release: la garanzia è che
scrittura e lettura passano da due provider distinti e che il fallback è
immutabile a runtime per costruzione (è una `const` del binario, non c'è codice
che possa scriverci).

## Degrado a solo-utente

Quando i due `--dart-define` mancano — cioè in **ogni** build da sorgente, in
ogni fork, e in ogni CI che non abbia i secret configurati —
`buildTimeFallback()` restituisce `null` e `read()` si comporta esattamente come
lo store che avvolge. Nessun errore, nessun crash, nessun messaggio: il
comportamento è identico a quello precedente a questo ADR. Chi compila l'app da
sorgente ottiene la versione solo-utente della feature, e non deve sapere che
esiste un fallback.

## Consequences

- (+) **La contribuzione funziona per default.** Un utente che non ha e non
  vuole un account OFF arricchisce comunque il database quando aggiunge un
  prodotto sconosciuto. È l'unica configurazione in cui la feature ha un
  effetto misurabile sul database pubblico, perché è quella in cui si trova
  quasi chiunque.
- (+) **Chi ha un account resta attribuito a sé stesso**, senza doverlo
  chiedere e senza che una scelta dell'app gli sottragga il merito delle
  proprie contribuzioni: l'account utente ha sempre la precedenza, e configurarne
  uno è l'unico gesto necessario per uscire dal fallback.
- (+) **Nessun backend, nessun costo, nessun dato in più.** L'app resta senza
  infrastruttura propria, coerentemente con ADR-05.
- (+) **Il design è additivo**: un decoratore, nessuna modifica a
  `SecureOffCredentialsStore` né ai consumatori, che continuano a dipendere
  dall'interfaccia `OffCredentialsStore` e da una coppia eventualmente `null`.
  Rimuovere il fallback in futuro è togliere un provider.
- (−) **Il segreto è estraibile dal binario. Rischio ACCETTATO.**
  `--dart-define` **non è un meccanismo di segretezza**: il valore finisce nel
  binario compilato in chiaro o quasi, e una password OFF così iniettata si
  ricava da un APK con strumenti banali — `strings` sull'estratto, o una
  decompilazione qualsiasi. Chiunque scarichi l'app **può** ottenere le
  credenziali del fallback e usarle fuori dall'app. Non esiste mitigazione
  tecnica dentro questo design: l'unica difesa reale è organizzativa (l'account
  di fallback è un account *dedicato*, senza privilegi speciali su OFF, la cui
  compromissione non tocca nient'altro e la cui password è ruotabile
  ripubblicando una build). Va trattato come "pubblicato", non come "protetto".
- (−) **Attribuzione unica e rischio di ban dell'account condiviso. Rischio
  ACCETTATO.** Tutte le contribuzioni che passano dal fallback risultano su OFF
  come opera di **un solo account**, indipendentemente da quanti utenti e quali
  dati le hanno originate: si perde la tracciabilità per contributore, e i
  moderatori OFF vedono un unico soggetto molto prolifico. Se qualcuno usa il
  fallback in modo improprio — direttamente o estraendolo dal binario — OFF può
  bannare l'account, e il ban **disabilita il fallback per tutti gli utenti di
  tutte le build che lo contengono**, non solo per chi ne ha abusato.
  *Mitigazione già implementata*: `unauthorized` è un fallimento
  **permanente** (`off_contribution_failure_reason.dart:34`), quindi un fallback
  bannato viene abbandonato dopo un solo tentativo invece di innescare retry con
  backoff che non potranno mai riuscire — differenza importante perché, a
  differenza di un account utente, un fallback bannato **nessuno può ripararlo
  da Impostazioni**. Il caso è coperto da un test dedicato
  (`test/off/off_contribution_queue_test.dart`, *"a banned fallback account is
  abandoned, not retried forever"*).
- (−) **Il fallback non è revocabile a distanza.** Non c'è un interruttore
  remoto: disattivarlo o ruotarne la password richiede una nuova build e la sua
  distribuzione. Le installazioni esistenti continuano a provare finché OFF non
  risponde `unauthorized`, dopodiché smettono (vedi sopra). Accettato: un
  interruttore remoto significherebbe un servizio da mantenere, cioè
  esattamente ciò che questo design evita.
- (−) **Due modalità da tenere a mente nel debugging.** Lo stesso codice si
  comporta diversamente a seconda di come è stata compilata la build, e un bug
  riprodotto su una build senza define può non riprodursi su una con define.
  Mitigato dall'indicatore in Impostazioni, che mostra con quale account
  (`utente` / `fallback` / `nessuno`) partirebbero le contribuzioni:
  `currentAccountKind()` rende lo stato osservabile invece che deducibile.
- (−) **Le build di debug non esercitano il percorso reale.**
  `RemoteOffWriteClient.useTestEnvironment` vale `kDebugMode` per default, così
  lo sviluppo non brucia scritture sul database pubblico né sull'account
  condiviso; il rovescio è che il comportamento di produzione del fallback (e
  quindi un suo eventuale ban) si osserva solo in release. Accettato: il
  contrario significherebbe che ogni sessione di debug scrive sul database
  pubblico a nome di tutti.
- TODO: risolvere la **questione aperta sulla conformità** qui sotto **prima**
  di pubblicare una release che porti davvero i define del fallback.

## Questione aperta: conformità ai termini d'uso di Open Food Facts

**Non è stata verificata**, e questo ADR non la dichiara risolta né la assume
in un senso o nell'altro. Due punti restano da chiarire con la documentazione o
la community OFF:

1. **Un account OFF condiviso, usato per contribuzioni originate da utenti
   diversi, è ammesso dai termini d'uso e dalle policy di Open Food Facts?**
   Il modello di contribuzione di OFF è basato sull'identità del contributore, e
   un account che agisce per conto di molti potrebbe ricadere in una categoria
   diversa (account applicativo, bot, importazione massiva) con regole proprie —
   oppure non essere previsto affatto.
2. **Le contribuzioni inviate tramite il fallback devono essere marcate come
   tali nel payload?** OFF ha convenzioni per distinguere i contributi
   automatici o provenienti da applicazioni; se ne esiste una applicabile qui,
   il payload attuale non la usa.

Finché la questione è aperta, la conseguenza pratica è che **il rischio della
conseguenza "attribuzione unica e ban" non è solo tecnico ma anche di policy**:
un uso non conforme può portare al blocco dell'account per violazione, non solo
per abuso di terzi. Il codice è comunque pronto per entrambi gli esiti — non
configurare i define lascia l'app nel comportamento solo-utente, senza alcuna
modifica al codice — quindi la questione **non blocca il merge di questa
implementazione**, ma **blocca l'attivazione del fallback in una release
pubblica**.

## Alternatives rejected

### Solo account utente (lo stato precedente a questo ADR)

- **Why rejected**: è corretto sotto ogni aspetto tranne quello che conta. Chi
  non crea un account OFF non contribuisce **mai**, e la feature resta codice
  che non produce effetti per la quasi totalità degli utenti. Il vantaggio
  reale di questa opzione — attribuzione pulita e nessun segreto nel binario —
  è preservato per chiunque configuri un account, perché l'account utente ha la
  precedenza: il modello ibrido non toglie nulla a questa alternativa, le
  aggiunge un ripiego.

### Solo account dello sviluppatore (nessuna configurazione utente)

- **Why rejected**: toglierebbe a chi *ha* un account OFF la possibilità di
  vedersi attribuite le proprie contribuzioni, che è la ragione per cui uno
  contribuisce a un database collaborativo. Concentrerebbe inoltre il 100% del
  traffico su un solo account, massimizzando esattamente il rischio di
  ban descritto sopra, e renderebbe il segreto nel binario non un ripiego ma
  l'unico meccanismo esistente.

### Backend proprio come proxy autenticato

- **Why rejected**: risolverebbe davvero il problema del segreto (la password
  non lascerebbe mai il server) e permetterebbe rate limiting e revoca remota,
  ma richiede un servizio da gestire, dei costi ricorrenti e — soprattutto — che
  i dati dei prodotti dell'utente transitino da un'infrastruttura nostra. È
  l'opposto della direzione presa in ADR-05, dove l'app ha eliminato ogni
  dipendenza da servizi esterni, e sarebbe sproporzionato per una feature
  accessoria.

### Chiedere all'utente di creare un account al primo avvio

- **Why rejected**: sposta il costo sull'onboarding di un'app di gestione del
  frigo, per una funzione che non serve all'utente ma alla comunità. La
  richiesta verrebbe respinta dalla maggioranza, riportando al caso solo-utente
  con in più l'attrito.

### Modificare `SecureOffCredentialsStore` perché conosca il fallback

- **Why rejected**: renderebbe ambigua la scrittura. Se lo stesso oggetto
  risolve *e* salva, `save()` e `clear()` acquisiscono un significato che
  dipende da quale account fosse attivo, e non c'è più un punto in cui sia ovvio
  che "il fallback non si scrive". Il decoratore mantiene la
  responsabilità unica dello store (persistere ciò che l'utente ha digitato) e
  rende la non-contaminazione una proprietà del cablaggio, verificabile con un
  assert.

## References

- `lib/data/secure/off_credentials_resolver.dart` (risoluzione, guardiano sul
  vuoto, `buildTimeFallback()`, `currentAccountKind()`)
- `lib/data/secure/off_credentials_store.dart` (lo store utente decorato)
- `lib/data/off/off_contribution_providers.dart`
  (`offCredentialsResolverProvider`: chi riceve il resolver e chi lo store grezzo)
- `lib/data/off/off_contribution_queue.dart` (unico consumatore delle credenziali)
- `lib/data/off/off_contribution_failure_reason.dart` (`unauthorized` permanente)
- `lib/data/off/off_write_client.dart` (`useTestEnvironment`, default `kDebugMode`)
- `lib/features/settings/widgets/off_contribution_section.dart`
  (store grezzo + assert di non-contaminazione, indicatore dell'account)
- `test/off/off_contribution_queue_test.dart` (fallback bannato abbandonato, non
  ritentato all'infinito)
- `docs/dev-environment.md` §9.2 (ambiente di staging) e §9.3 (i due
  `--dart-define` e la loro gestione come secret)
- ADR-05 (`0005-backup-saf-cartella-utente.md`) — la direzione "nessun servizio
  remoto, nessun account" che questa decisione non inverte
- ADR-03 (`0003-mapping-tassonomia-off.md`) — uso della tassonomia OFF in lettura
</content>
