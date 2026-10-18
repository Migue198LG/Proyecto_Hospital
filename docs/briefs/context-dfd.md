# Brief: context and data-flow diagrams (levels 0, 1, and 2)

Status: draft v0.1, 2026-10-17, written after the diagrams to record their specification. Producer: repository script (`scripts/export_diagrams.py` over the DOT blocks in `../diagrams/context-dfd.md`). Result: rendered 2026-10-17, see below.

## Purpose

First-assessment deliverable "three context diagrams, levels 0, 1, and 2" (S2, 30%). Readers: the instructor and the team. The Spanish rendering goes into the submission PDF; the English rendering accompanies the English documentation.

## Content

Level 0: one process (the whole system) and the external entities patient, doctor, receptionist, cashier, administrator, online payment service, and walk-in customer. Level 1: processes 1.0–7.0 and data stores D1–D11. Level 2: decomposition of 3.0 (scheduling and online prepayment) into 3.1–3.6. Every flow is labeled with the data it carries. The source document holds the balancing table between levels and the mapping from stores to the 38 dictionary tables. Under D-25 the consultation process writes the service order to the clinical store and the pending payment order to the sales store and to the patient, reads the service catalog, and the sales process reads the order with sale data only. Flows that depend on D-24 or on open questions say so in their label.

## Style and notation

Yourdon-DeMarco: circles for processes, rectangles for external entities, two parallel lines for data stores, labeled arrows for flows. Left-to-right layout at levels 1 and 2, external entities on the left and stores on the right. Helvetica, 11 pt node text, 9 pt flow labels. Label text follows the document language; process and store numbers are identical in both languages.

## Format

Sources: fenced `dot` blocks whose first line is `// export: <slug> xd`, with slugs `dfd-level-0`, `dfd-level-1`, and `dfd-level-2-scheduling`. Outputs: `exports/<lang>/diagrams/<slug>.svg` and `.png` at 144 dpi, with SHA-256 hashes in `exports/<lang>/MANIFEST.txt`. Regenerate with `python3 scripts/export_diagrams.py` and `--lang es`; never edit the exports by hand.

## Constraints

The cashier never touches the payment-reference or refund stores (D-04, RN-22). The online payment service is an external entity; a simulator is labeled only if P-01 selects one (IQ-03 in `../09-roadmap.md`). Whether the context diagram counts as level 0 is confirmed with the instructor (IQ-01). No external entity appears at level 2 that is absent at level 1. Nothing in the diagrams implies implemented behavior.

## Instructions for Claude Design

Not applicable: the diagrams are generated from the DOT sources so they stay consistent with the model and with each other. If a redrawn or hand-made version is ever requested, give the designer the three PNGs, the conventions table of `../diagrams/context-dfd.md`, and this brief, and require the same symbols, numbering, labels, and balancing.

## Acceptance checklist

- [x] Three levels rendered in both languages; every PNG opened and inspected for clipping and legibility.
- [x] Symbols follow the notation above and every flow is labeled.
- [x] Every level-1 flow that touches 3.0 reappears at level 2 (balancing table).
- [x] Every dictionary table maps to exactly one store.
- [ ] Readable at 100% inside the Spanish submission PDF (checked when the PDF exists).

## Result

2026-10-17, re-rendered the same day with the D-25 flows: rendered with Graphviz `dot` through `scripts/export_diagrams.py`; outputs in `exports/en/diagrams/` and `exports/es/diagrams/`; inspected by the author, team review pending. Claude Design was not used.
