# ADR-03 / ADR-20260813-mapping-tassonomia-off: Mapping della tassonomia Open Food Facts sulle categorie built-in

**Date**: 2026-08-13
**Status**: accepted

> Nota sull'identificatore: vedi la nota in ADR-01 riguardo alla coesistenza
> della numerazione `ADR-0N` richiesta dal piano e del formato
> `ADR-YYYYMMDD-slug` del template preesistente.

## Trigger

Task T6: `OffClient` restituisce, per barcode, `categories_tags` di Open Food
Facts; questi vanno tradotti in una delle 9 categorie built-in dell'app (più il
fallback "other") per poter precompilare la card di uno scan.

## Context

`categories_tags` è una lista **gerarchica e multilingua**, ad es.
`["en:dairies", "en:fermented-foods", "en:yogurts"]`. Per convenzione OFF la
lista va dal tag più generale al più specifico, ma questo non è garantito
dallo schema: un prodotto può avere tag solo in altre lingue (`fr:`, `de:`,
...) se nessuno ha ancora aggiunto la traduzione inglese, o un ordine non
perfettamente monotono. La tassonomia OFF conta migliaia di voci organizzate
come un grafo (un tag può avere più "parent"), mentre le categorie built-in di
questa app sono 9 bucket grossolani (`builtin_taxonomies.dart`), pensati per un
frigo domestico, non per un catalogo esaustivo. Serve quindi una funzione
deterministica e totale: dato un barcode qualsiasi, deve sempre produrre
esattamente una categoria dell'app, mai un errore né più risultati.

## Decision

`OffProductMapper.resolveCategoryId` (e la gemella `resolveOffTag`, che
restituisce il tag canonico invece dell'id) applicano questa strategia:

1. Si considerano solo i tag con prefisso `en:`: ogni `BuiltInCategory.offTag`
   built-in è esso stesso un tag `en:`, quindi confrontare altre lingue
   richiederebbe una tabella di traduzione che l'app non mantiene.
2. La lista viene scansionata **dall'ultimo elemento al primo**: sfruttando la
   convenzione (non garanzia) generale-verso-specifico di OFF, l'ultimo tag
   `en:` che risulta noto è la miglior approssimazione di "cos'è davvero
   questo prodotto" — e in caso un prodotto porti tag di due bucket diversi
   (es. sia `en:groceries` che `en:snacks`), vince quello elencato più avanti,
   cioè il più specifico secondo OFF.
3. Il primo tag `en:` (scansionando dalla fine) che combacia esattamente con
   un `BuiltInCategory.offTag` determina la categoria.
4. Se nessun tag combacia (lista vuota, solo tag non-`en:`, o solo tag `en:`
   sconosciuti alla mappa), si ricade sempre su `cat_other`.

La funzione è pura: dipende solo dalla lista `builtInCategories` già presente
in `builtin_taxonomies.dart` e dall'input, senza rete né database, quindi
testabile in isolamento.

## Consequences

- (+) Ogni barcode produce sempre una categoria: nessun caso limite fa
  eccezione o lancia, il fallback "other" è parte della stessa funzione totale.
- (+) Estendere la mappa (nuove categorie built-in, o più tag riconosciuti per
  la stessa categoria) è una modifica locale a `builtin_taxonomies.dart`: non
  serve alcuna migrazione dello schema né toccare `OffProductMapper`.
- (+) Nessuna dipendenza da rete o traduzioni OFF: la funzione resta corretta
  anche offline e anche se OFF cambia la propria gerarchia, perché confronta
  solo contro i tag che l'app conosce esplicitamente.
- (−) Un prodotto i cui unici tag riconoscibili sono nella posizione "sbagliata"
  (es. un tag generale più specifico nella lista di un tag noto più a monte)
  può finire nel bucket meno intuitivo; accettato perché con 9 bucket
  grossolani l'obiettivo è "abbastanza buono da precompilare", non una
  classificazione esatta — l'utente può sempre correggere la categoria a mano.
- (−) Prodotti con tag solo in lingue diverse da `en:` finiscono sempre in
  "other", anche quando un umano riconoscerebbe la categoria dal tag locale.
- (−) Se Open Food Facts rinomina o deprecare un tag che l'app usa come
  `offTag` di riferimento, i nuovi prodotti con quel tag non matchano più finché
  la mappa non viene aggiornata; nessun impatto sui dati già in cache (il
  `offCategoryTag` è già stato scritto).
- TODO: quando la lista della spesa (roadmap) userà `off_product_cache` anche
  per prodotti mai posseduti, rivalutare se un singolo bucket "other" sia
  ancora sufficiente o se serva un secondo livello di categorie.

## Alternatives rejected

### Confrontare il primo tag della lista invece dell'ultimo

- **Why rejected**: OFF non garantisce che il primo tag sia il più specifico
  informativo; in pratica il primo tag è spesso il più generico (es.
  `en:dairies` prima di `en:yogurts`), quindi partire dal primo massimizza la
  probabilità di fermarsi al bucket sbagliato quando un prodotto ha tag noti a
  più livelli della gerarchia.

### Mantenere una tabella di traduzione multilingua dei tag

- **Why rejected**: significherebbe importare (e mantenere aggiornata) una
  fetta della tassonomia OFF completa, che ha migliaia di voci in decine di
  lingue; sproporzionato per 9 bucket built-in, e comunque non elimina il caso
  di un tag mancante in una lingua.

### Chiamare l'endpoint delle tassonomie OFF a runtime per risolvere i tag

- **Why rejected**: renderebbe la classificazione dipendente dalla rete,
  contraddicendo il requisito che lo scan (e la sua card precompilata) debba
  restare utilizzabile offline; inoltre introduce un secondo round-trip HTTP
  per ogni scan.

### Punteggio/similarità testuale tra `categories_tags` e i nomi delle categorie built-in

- **Why rejected**: introduce non determinismo (soglie, euristiche di
  scoring) difficile da testare e da spiegare quando l'utente si chiede perché
  un prodotto è finito in una categoria piuttosto che un'altra; il matching
  esatto su tag canonici è invece prevedibile e riproducibile nei test.

## References

- `lib/data/off/off_product_mapper.dart`
- `lib/data/off/off_lookup_service.dart`
- `lib/data/db/seed/builtin_taxonomies.dart`
- `test/off/off_product_mapper_test.dart`
- ADR-01 (`0001-schema-dati-e-predisposizione-sync.md`)
