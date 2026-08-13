# ADR-02 / ADR-20260813-stato-prodotto-calcolato: Stato prodotto calcolato e non persistito

**Date**: 2026-08-13
**Status**: accepted

> Nota sull'identificatore: vedi la nota in ADR-01 riguardo alla coesistenza
> della numerazione `ADR-0N` richiesta dal piano e del formato
> `ADR-YYYYMMDD-slug` del template preesistente.

## Trigger

Task T2: definendo `product_items` occorre decidere se lo stato del prodotto
(fresh / expiring / expired) sia una colonna della tabella o un valore derivato.

## Context

Lo stato è la principale informazione visiva dell'app (il pallino colorato in
lista, i tile della overview, il filtro dell'inventario) ed è funzione di due
soli input: la data di scadenza del prodotto e la soglia "expiring" configurata
dall'utente in Settings.

Entrambi gli input sono mobili. La soglia è editabile in qualunque momento. La
data di riferimento è "oggi": un prodotto cambia stato al passare della
mezzanotte senza che nessuno lo modifichi. Un valore persistito sarebbe quindi
già potenzialmente stale nell'istante successivo alla scrittura.

## Decision

Lo stato **non** è una colonna di `product_items`: è calcolato a query time da
`expiryDate` più le `status_rules` attive. Il dominio espone il tipo
`ProductStatus` (`fresh` / `expiring` / `expired`); il servizio che lo calcola
(`ExpiryStatusService`) è competenza di T3. Regola: `expired` se la data è
passata, `expiring` se cade entro N giorni, altrimenti `fresh`; `expiryDate`
nullo significa `fresh`.

## Consequences

- (+) Lo stato non può mai essere incoerente con la data di scadenza: non
  esistono due sorgenti di verità da tenere allineate.
- (+) Cambiare la soglia in Settings ha effetto immediato su tutto
  l'inventario, senza migrazione, senza rewrite di massa e senza job.
- (+) Il passaggio di mezzanotte non richiede alcuna azione: nessun job
  notturno da schedulare, nessun problema con app chiusa o device spento.
- (+) Una colonna in meno da riconciliare nel sync: due device con soglie
  diverse non generano conflitti su un campo derivato.
- (−) Lo stato va ricalcolato a ogni lettura; costo trascurabile su un
  inventario domestico (ordine delle centinaia di righe), ma reale.
- (−) Filtrare e ordinare per stato non può appoggiarsi a un indice sulla
  colonna: si traduce in un predicato su `expiry_date`. Mitigato dall'indice
  parziale `idx_product_items_expiry`, che copre proprio quel pattern.
- (−) La logica di soglia va tenuta in un unico punto, altrimenti UI e query
  possono divergere; per questo il calcolo è centralizzato in un servizio.
- TODO (T3): decidere se `ExpiryStatusService` normalizza le date a mezzanotte
  locale, per evitare che due prodotti con la stessa data di scadenza risultino
  in stati diversi a seconda dell'ora di inserimento.

## Alternatives rejected

### Colonna `status` materializzata, aggiornata da un job notturno

- **Why rejected**: richiede uno scheduler in background affidabile su Android;
  con app chiusa, device spento o Doze mode il job può saltare e l'utente vede
  stati sbagliati proprio all'apertura. In più, cambiare la soglia imporrebbe un
  rewrite dell'intera tabella.

### Colonna `status` ricalcolata a ogni scrittura del prodotto

- **Why rejected**: non risolve il caso principale, cioè lo scadere del tempo
  senza alcuna modifica alla riga. Un prodotto non toccato per settimane
  resterebbe `fresh` fino al prossimo edit.

### Colonna generata (`GENERATED ALWAYS AS`) in SQLite

- **Why rejected**: le generated column non possono dipendere da `now()` né da
  una riga di un'altra tabella (la soglia), quindi non sono applicabili qui.

### Vista SQL che espone lo stato

- **Why rejected**: sposterebbe la regola di business nello schema, rendendola
  modificabile solo con una migrazione, proprio la rigidità che questa
  decisione vuole evitare. Resta però un'opzione se le query aggregate di T3
  dovessero mostrare problemi di performance.

## References

- `lib/domain/entities/product_status.dart`
- `lib/data/db/tables/status_rules.dart`
- `lib/data/db/tables/product_items.dart`
- ADR-01 (`0001-schema-dati-e-predisposizione-sync.md`)
