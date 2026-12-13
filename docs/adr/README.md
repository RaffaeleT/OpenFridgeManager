# Architecture Decision Records

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| [ADR-01](0001-schema-dati-e-predisposizione-sync.md) | Schema dati locale e predisposizione al sync multi-dispositivo | accepted | 2026-08-13 |
| [ADR-02](0002-stato-prodotto-calcolato.md) | Stato prodotto calcolato e non persistito | accepted | 2026-08-13 |
| [ADR-03](0003-mapping-tassonomia-off.md) | Mapping della tassonomia Open Food Facts sulle categorie built-in | accepted | 2026-08-13 |
| [ADR-04](0004-backup-drive-snapshot.md) | Backup e restore su Google Drive come snapshot integrale | superseded da [ADR-05](0005-backup-saf-cartella-utente.md) | 2026-08-13 |
| [ADR-05](0005-backup-saf-cartella-utente.md) | Backup su una cartella scelta dall'utente via Storage Access Framework | accepted | 2026-08-14 |
| [ADR-06](0006-credenziali-off-ibride.md) | Credenziali Open Food Facts in modello ibrido (account utente con precedenza, fallback di build) | accepted | 2026-08-15 |
| [ADR-07](0007-cattura-foto-scadenza-via-intent.md) | Cattura della foto di scadenza via intent di sistema, con pausa esplicita dello scanner | accepted | 2026-08-16 |
| [ADR-08](0008-inserimento-manuale-data-a-cifre.md) | Inserimento manuale della data come sequenza di 8 cifre, con parser dedicato e dialog proprio | accepted | 2026-08-16 |
| [ADR-09](0009-consumo-parziale-lotto-singolo-e-undo-a-due-rami.md) | Consumo parziale su lotto singolo, risolto in transazione, con undo a due rami | accepted | 2026-08-16 |
| [ADR-10](0010-scansione-senza-modalita.md) | Scansione senza modalità, guidata dal riconoscimento | accepted | 2026-08-16 |
| [ADR-11](0011-google-drive-backup-e-sync-condiviso.md) | Google Drive come seconda destinazione di backup e trasporto della dispensa condivisa | proposed | 2026-12-13 |

ADR-05 sostituisce ADR-04 su **destinazione, modello di autorizzazione,
visibilità del file e retention**; l'**invariante del restore** di ADR-04 e le
sue mitigazioni restano in vigore invariate. ADR-04 non è stato riscritto: il
suo testo resta leggibile come ragione storica della scelta precedente.

ADR-11 (proposed) sostituirà parzialmente ADR-01, ADR-04 e ADR-05 sui punti
elencati nella sua intestazione; le note di stato incrociate in quegli ADR
verranno aggiunte solo all'accettazione.
