# Brief: context and data-flow diagrams (levels 0, 1, and 2)

Status: draft v0.2, 2026-10-18. Producer today: repository script (`scripts/export_diagrams.py` over the DOT blocks in `../diagrams/context-dfd.md`), whose PNG output is a temporary academic reference. Producer of the final visual deliverable: Claude Design, pending. Result: PNG references rendered 2026-10-18; SVG drafts deleted the same day; no Claude Design artifact exists.

## Purpose

First-assessment deliverable "three context diagrams, levels 0, 1, and 2" (S2, 30%). Readers: the instructor and the team. The Spanish rendering goes into the submission PDF; the English rendering accompanies the English documentation. The DOT sources in `../diagrams/context-dfd.md` are the authoritative definition of processes, stores, entities, and flows; a redesign changes the picture, never the facts.

## Required content

Level 0: one process (the whole system) and the external entities patient, doctor, receptionist, cashier, administrator, online payment service (provider or labeled simulator, P-01), walk-in customer, and the service performer (an employee whose role is open, P-21; not a sixth application role). Level 1: processes 1.0 to 8.0 (access, catalogs and schedules, scheduling and services with online prepayment, cancellations and refunds, consultations and prescriptions, cashier sales, audit logs, service fulfillment) and data stores D1 to D12. Level 2: decomposition of 3.0 into 3.1 to 3.7, including 3.7 service-only booking. Every flow is labeled with the data it carries, exactly as the DOT labels say. The source document holds the balancing table between levels and the mapping from stores to the 43 dictionary tables; flows that depend on D-24, D-25, D-26, or on open questions say so in their label.

## Source documents

`../diagrams/context-dfd.md` (DOT blocks, conventions, balancing table, store-to-table mapping), `../07-data-model.md` (tables behind each store), `../03-business-rules.md` (service lifecycle), `../00-context.md` (D-24 to D-26), and `../09-roadmap.md` (IQ-01 on level numbering).

## Notation and relationships

Yourdon-DeMarco: circles for processes, rectangles for external entities, two parallel lines for data stores, labeled arrows for flows. Each level-1 flow that touches 3.0 reappears at level 2 (balancing table); level 2 introduces no external entity absent from level 1. Numbering is identical in both languages; only label text is translated.

## Language and layout constraints

One version per language: English for the documentation, Spanish for the submission PDF. Left-to-right reading: external entities on the left, processes in the middle, stores on the right at levels 1 and 2; the level-0 process centered with entities around it. Minimum readable text at 100% on a letter page; no flow label crosses another; the cashier has no flow to payment-reference, provider-event, or refund stores (D-04); the performer connects only to 8.0. Keep the process and store numbers visible and the D-24/D-25/D-26 marks in the labels.

## Current renderings and known defects

`exports/<lang>/diagrams/dfd-level-0.png`, `dfd-level-1.png`, and `dfd-level-2-scheduling.png`, rendered with Graphviz at 144 dpi, PNG only (SVG drafts were deleted on 2026-10-18 and the exporter no longer produces them). They remain temporary references until a reviewed Claude Design replacement exists and must not be deleted before that. Known defects for the redesign: level 1 is tall and dense, with many long curved flows crossing between stores; some labels sit close to flows they do not belong to; the level-2 layout places 3.7 far from 3.3.

## Instructions for Claude Design

Attach `docs/diagrams/context-dfd.md`, this brief, and the three current PNGs as references. Prompt: redraw the three data-flow diagrams in Yourdon-DeMarco notation with exactly the processes, stores, external entities, flows, and labels of the DOT sources, in the requested language, laid out left to right with no crossing labels, readable at letter-page size; do not add, remove, or rename any element; mark D-24, D-25, D-26, P-01, and P-21 in the labels as the sources do; deliver one image per level and a list of any source inconsistency found.

## Acceptance checklist

- [x] Three levels rendered in both languages from the current sources; every PNG opened and inspected for clipping and legibility (2026-10-18).
- [x] Symbols follow the notation above and every flow is labeled.
- [x] Every level-1 flow that touches 3.0 reappears at level 2 (balancing table).
- [x] Every dictionary table maps to exactly one store.
- [ ] Claude Design replacement produced, compared element by element with the DOT sources, and reviewed by the team.
- [ ] Readable at 100% inside the Spanish submission PDF (checked when the PDF exists).

## Result

2026-10-18: PNG references rendered with Graphviz `dot` through `scripts/export_diagrams.py` in `exports/en/diagrams/` and `exports/es/diagrams/`; inspected by the author; team review pending. SVG drafts removed. Claude Design was not used; the redesign is pending.
