# OVERVIEW
Con questo progetto intendo realizzare un'altra app di fridge management, ma con delle caratteristiche che non ho trovato fra tutte quelle provate finora:
- interfaccia utente semplificata 
- AI-ready
- riconoscimento automatico dei prodotti usando i database di Open Food Fact

# Tech stack
Flutter, storage locale
UI: Material Design
> 20260812: prima release su Android
Sync dei dati su google drive dell'utente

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
  - su tutte le pagine
    - FAB principale: avvia scansione per aggiungere (icona +)
    - FAB secondario 1: avvia scansione per riconoscere data scadenza (icona: calendario o calendario con punto esclamativo, dimensione 70% del principale, posizione sopra al principale)
    - FAB secondario 2: avvia scansione per rimuovere prodotto (icona -;  dimensione 70% del principale, posizione sopra al secondario 1)  
  - scansione
    - durante l'attesa di un barcode: nella metà superiore dello schermo compare il rettangolo di focus della fotocamera
    - dopo la lettura di un barcode: la fotocamera si riduce a una striscia alta 48dp con un'icona di espansione a destra (la fotocamera rimane attiva, ma il rettangolo di focus e i messaggi di stato non vengono disegnati)
    - tap sull'icona o sulla striscia alterna lo stato tra espanso e compresso
    - una nuova scansione o reset all'attesa del barcode riporta la fotocamera al formato espanso e nasconde l'icona
    - nella metà inferiore vengono visualizzati i dati riconosciuti, editabili con il componente adeguato:
      - una card con text box per la descrizione prodotto + combo per il tagging
      - una card con datepicker per la data di scadenza
      - se il prodotto è riconosciuto, l'edit è disabilitato di default, facendo tap sulla card si attiva la modalità edit;
      - se il prodotto non è riconosciuto, la card compare automaticamente in modalità edit
  - landing page/home page: elenco prodotti in scadenza
  - altra pagina: overview con tiles di riepilogo per location e stato
  - altra pagina: elenco filtrabile per location, stato, categoria
  - menu: tramite navigation rail
  - settings: 
    - impostazioni account google drive, 
    - gestione liste stati/categorie/locations
    - autorizzazione a salvare di default i nuovi prodotti in open food facts
  
## Future development
- proporre ricette sulla base degli ingredienti in dispensa, con possibilità di prioritizzare quelli con scadenza a breve
  - le ricette possono derivare da fonti specifiche o anche da un RAG personale (es. nel proprio GDrive)
- lista della spesa
- possibilità di controllo vocale:
  - aggiunta/rimozione
- possibilità di aggiunta da scansione scontrino