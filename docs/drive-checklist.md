# Prova manuale a due telefoni: backup su Drive e dispensa condivisa

Script per verificare a mano, su dispositivi fisici, ciò che i test automatici
non possono provare: la UI di Google, i token reali, Drive vero e la
convergenza fra due telefoni (ADR-11). Ogni passo ha l'esito atteso; un esito
diverso va annotato con ora, telefono e schermata.

**Prerequisiti.** Progetto Google Cloud configurato come in
[`drive-setup.md`](drive-setup.md) (consenso *In production*, client Android
per lo SHA-1 della build installata, client Web). Due telefoni **T1** e **T2**
con build **release** compilata con
`--dart-define=GOOGLE_SERVER_CLIENT_ID=…`; due account Google **A** e **B**.
Usare dati di prova, non l'inventario reale. Non serve alcuna opzione di
build per lo scope: la dispensa chiede `drive` per default (ADR-11, E10), e lo
scope `drive` deve essere fra quelli dichiarati in *Data Access*.

## A. Senza dispensa e senza Drive

1. Su T1 appena installato apri l'app, aggiungi un prodotto, vai in
   background e torna in primo piano due volte, attendi 2 minuti.
   **Atteso:** nessuna finestra di Google; in Impostazioni compaiono le
   sezioni *Backup* (con *Usa Google Drive*) e *Condivisione* (con *Crea* e
   *Unisciti*).

## B. Stesso account su due telefoni (A su T1 e T2)

2. T1: *Condivisione → Crea dispensa*, scegli A e concedi l'accesso.
   **Atteso:** schermata "app non verificata" e richiesta di accesso
   all'intero Drive (scope `drive`); poi stato "Proprietario"; nel Drive di A
   compare `Open Fridge Manager/Dispensa condivisa`.
3. T1: aggiungi "Latte" e attendi 20 secondi.
   **Atteso:** "Ultima sincronizzazione" aggiornata.
4. T2 con le sole categorie e posizioni di serie: *Unisciti*, account A.
   **Atteso:** la dispensa di A viene proposta senza codice; nessuna scelta
   Unisci/Sostituisci; "Latte" compare su T2.
5. Ripeti il passo 4 su un T2 che ha già un prodotto proprio (prima *Esci*).
   **Atteso:** dialog con i conteggi e le due scelte **Unisci** e
   **Sostituisci**, nessuna preselezionata.
6. Con entrambe le app aperte: T1 rinomina "Latte" in "Latte intero", T2
   cambia la quantità di "Latte"; poi *Sincronizza ora* su T1, su T2, ancora
   su T1.
   **Atteso:** stesso stato su entrambi (la modifica più recente vince per
   riga); un'ulteriore *Sincronizza ora* non cambia nulla.
7. T1: crea la posizione "Garage" e sincronizza. T2 in modalità aereo:
   aggiungi "Birra" in "Garage". T1: elimina "Garage" e sincronizza. T2:
   disattiva la modalità aereo e torna in primo piano.
   **Atteso:** su entrambi "Birra" resta visibile in Home e Inventario, con
   "Garage (eliminata)"; il filtro per posizione la elenca marcata; aprendo
   "Birra" in modifica il salvataggio chiede di scegliere una posizione
   attiva.
8. Soglia "in scadenza": 5 giorni su T1, 2 su T2, poi *Sincronizza ora* su
   entrambi.
   **Atteso:** ciascun telefono conserva la propria soglia.

## C. Account diversi (A proprietario su T1, B su T2)

9. Prima dell'invito, T2 con account B: *Unisciti*, incolla il codice di A.
   **Atteso:** la finestra dice che il codice funziona solo per un account
   invitato e mostra "Account in uso: <B>"; dopo *Continua*, "Dispensa non
   trovata o non accessibile con questo account. Chiedi al proprietario di
   invitare…", con `HTTP 404` nei dettagli tecnici. È voluto: il codice da
   solo non dà accesso.
10. T1: sopra il campo email la sezione dice che l'accesso lo dà l'invito;
    invita l'email di B (proprio l'account usato nell'app su T2). Poi T2:
    *Unisciti*, incolla il codice o il link.
    **Atteso:** su T1 "Invito inviato a <B>. Ora mandale il codice o il
    link."; B riceve la mail di Drive e compare fra le persone con accesso;
    in Drive il file **non** è condiviso con "chiunque abbia il link". Su T2
    schermata "app non verificata" e richiesta dell'intero Drive, poi
    l'ingresso riesce e i dati convergono nei due sensi come nei passi 3–7
    (verificato il 2026-12-13, ADR-11 E10).
    **Ancora da verificare:** lasciando T1 e T2 senza riconnettere per
    **8 giorni**, la sincronizzazione continua senza *Riconnetti*. Se compare
    *Riconnetti*, annotare dopo quanti giorni e su quale telefono: il token di
    `drive` non resta ottenibile in silenzio.
11. T1 rimuove B dai membri; T2 torna in primo piano.
    **Atteso:** su T2 sync in pausa con "accesso revocato"; i dati locali
    restano.
12. T1 *Elimina dispensa*; T2 torna in primo piano.
    **Atteso:** su T2 "dispensa non trovata"; dati locali intatti.

## D. Nessuna UI di Google non richiesta

13. T1 con backup su Drive **e** dispensa attivi: chiudi l'app dalla lista
    delle recenti, riaprila, lasciala 6 minuti su Home, poi passa tre volte
    in background e ritorno.
    **Atteso:** **nessun** foglio di scelta account, consenso o "Accesso
    in corso"; "Ultima sincronizzazione" e "Ultimo backup" si aggiornano.
14. Ripeti il passo 13 su un telefono con **due account Google** configurati
    in Android.
    **Atteso:** nessuna UI di Google. Se dopo il riavvio compare
    *Riconnetti* invece della sincronizzazione, annotarlo: è l'autorizzazione
    senza account esplicito che non riesce a scegliere da sola (ADR-11,
    emendamento C6).
15. In *Account Google → Sicurezza → App di terze parti* revoca l'accesso
    all'app, poi torna nell'app e attendi 1 minuto.
    **Atteso:** nessun prompt automatico; compaiono *Riconnetti Google Drive*
    (Backup) e *Riconnetti* (Condivisione); solo premendoli appare la UI di
    Google, e dopo il consenso tutto riprende.

## E. Backup e ripristino

16. T1: *Backup → Usa Google Drive*, poi *Esegui backup ora*.
    **Atteso:** uno snapshot in `Open Fridge Manager/Backup`, e nel Drive di
    A **una sola** cartella `Open Fridge Manager`, accanto al file della
    dispensa. La cartella può essere stata creata dalla dispensa con lo
    scope `drive`: una seconda cartella vuol dire che `drive.file` non la
    vede (ADR-11, E4 ed E10). Ripetuto con un account che non è mai entrato
    in una dispensa, il consenso chiede **solo** `drive.file`: niente
    schermata "app non verificata" né richiesta dell'intero Drive.
17. T1: aggiungi "Uova", attendi la sincronizzazione, poi ripristina lo
    snapshot del passo 16.
    **Atteso:** la conferma avvisa che il ripristino riporta indietro il
    dispositivo, non la dispensa; dopo il ripristino restano destinazione
    Drive, soglia "in scadenza" e appartenenza alla dispensa; al primo sync
    "Uova" ricompare (arriva dalla dispensa); il backup successivo ha un
    suffisso di dispositivo diverso.
18. Lascia T1 aperto 10 minuti senza toccarlo dopo il passo 17.
    **Atteso:** al più **uno** snapshot nuovo in `Backup` (dopo il sync che ha
    cambiato i dati), non uno ogni 2 minuti; la data del file della dispensa
    in Drive non cambia più.
19. T2: *Esci*, aggiungi un prodotto, *Unisciti* scegliendo **Sostituisci**
    e *Esegui prima un backup*.
    **Atteso:** prima compare il backup nella destinazione di T2, poi
    l'inventario di T2 coincide con la dispensa e il prodotto aggiunto non
    c'è più (resta nel backup).
