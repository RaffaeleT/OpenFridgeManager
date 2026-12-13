# OVERVIEW
Con questo progetto intendo realizzare un'altra app di fridge management, ma con delle caratteristiche che non ho trovato fra tutte quelle provate finora:
- interfaccia utente semplificata 
- AI-ready
- riconoscimento automatico dei prodotti usando i database di Open Food Fact

# Tech stack
Flutter, storage locale
UI: Material Design
> 20260812: prima release su Android
Backup su una cartella del dispositivo (SAF) o su Google Drive, e dispensa condivisa fra dispositivi e account tramite un file nel Google Drive del proprietario (opzionali, solo con una build configurata: [ADR-11](adr/0011-google-drive-backup-e-sync-condiviso.md), [`drive-setup.md`](drive-setup.md))

# Caratteristiche UX/UI
- lista stati:
  - fresh/new - verde
  - expiring - giallo
  - expired - rosso
- lista locations:
  - fridge - light blue
  - refrigerator - dark blue
  - pantry - light brown
  - cellar - dark brown
- lista categorie (quelle previste da Open Food Facts):
  - dairy
  - meat&fish
  - produce
  - baked 
  - ...eccetera
- comportamento elenchi master/detail
  - l'elenco riporta il nome, un pallino con lo stato, un pallino con la location
  - il tap apre la schermata di detail
- struttura di navigazione
  - su tutte le pagine (`FabStack`, ADR-10: due FAB, non più tre)
    - FAB principale: avvia la scansione con `intent=add` (icona +)
    - FAB secondario (mini, dimensione 70% del principale, posizione sopra al principale): avvia la stessa schermata di scansione con `intent=remove` (icona -)
    - il FAB calendario non esiste più: impostare la scadenza di un prodotto già in inventario è coperto dallo slot Scadenza dentro la scansione stessa (vedi sotto), non da un terzo FAB
  - scansione (ADR-10: una sola schermata, rotta `/scan?intent=add|remove`; `intent` è un orientamento — decide solo quale dei due verbi è in evidenza — non una modalità: non esistono più schermate/flussi separati per aggiungere, rimuovere o solo riconoscere la data)
    - durante l'attesa di un barcode: nella metà superiore dello schermo compare il rettangolo di focus della fotocamera
    - dopo la lettura di un barcode: la fotocamera si riduce a una striscia alta 48dp con un'icona di espansione a destra (la fotocamera rimane attiva, ma il rettangolo di focus e i messaggi di stato non vengono disegnati)
    - tap sull'icona o sulla striscia alterna lo stato tra espanso e compresso
    - una nuova scansione o reset all'attesa del barcode riporta la fotocamera al formato espanso e nasconde l'icona
    - nella metà inferiore (`ScanFocusPanel`) il pannello segue il passo riconosciuto dal sistema (`ScanStep`), non una scelta dell'utente:
      - nessun barcode ancora letto: solo un suggerimento
      - barcode letto, in attesa della lookup: spinner con il barcode in chiaro
      - barcode già in inventario: conteggio totale, prima scadenza, stepper quantità e i due verbi TOGLI/AGGIUNGI, sempre entrambi disponibili — quello coerente con `intent` è in evidenza (`FilledButton`), l'altro resta premibile (`OutlinedButton`)
      - lotto a fuoco (dopo un commit, o barcode nuovo con dati OFF sufficienti): slot Scadenza in evidenza (scatta foto/scrivi a cifre/calendario) più lo stepper quantità
      - barcode nuovo con dati OFF insufficienti: un solo campo (di norma il nome) con autofocus, barcode a vista; "Dettagli" espande la card prodotto completa
  - landing page/home page: elenco prodotti in scadenza
  - altra pagina: overview con tiles di riepilogo per location e stato
  - altra pagina: elenco filtrabile per location, stato, categoria
  - menu: tramite navigation rail
  - settings: 
    - backup (cartella del dispositivo o Google Drive) e condivisione della dispensa, 
    - gestione liste stati/categorie/locations
    - autorizzazione a salvare di default i nuovi prodotti in open food facts
  
## Future development
- proporre ricette sulla base degli ingredienti in dispensa, con possibilità di prioritizzare quelli con scadenza a breve
  - le ricette possono derivare da fonti specifiche o anche da un RAG personale (es. nel proprio GDrive)
- lista della spesa
- possibilità di controllo vocale:
  - aggiunta/rimozione
- possibilità di aggiunta da scansione scontrino