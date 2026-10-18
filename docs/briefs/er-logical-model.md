# Brief: logical entity-relationship diagram

Status: draft v0.2, 2026-10-18. Producer today: repository scripts (`scripts/er_panels.py` generates the Mermaid panels in `../07-data-model.md` from the data dictionary; `scripts/export_diagrams.py` renders PNG references). Producer of the final visual deliverable: Claude Design, pending. Result: PNG references rendered 2026-10-18; SVG drafts deleted the same day; no Claude Design artifact exists.

## Purpose

First-assessment deliverable "entity-relationship diagram with PK, FK, cardinality, multivalued and composite attributes" (S2, 30%). Readers: the instructor and the team. The Spanish rendering goes into the submission PDF together with the attribute mapping and the data dictionary workbook. The dictionary in `../07-data-model.md` is the authoritative definition of entities, attributes, keys, and relationships; the generated panels prove that every foreign key is drawn once (coverage line in section 3 of that document); a redesign changes the picture, never the facts.

## Required content

The 43 tables of the data dictionary and all their foreign-key relationships, drawn as one overview (entities and relationships only, no labels) and five attribute panels: scheduling and online payments; people and clinical records; catalogs and audit logs; service requests and fulfillment (the D-26 chain); payment orders and sales (the D-25 chain). Each panel shows typed attributes marked PK, FK, or UK and every relationship with its foreign-key column as label; each relationship is drawn in exactly one panel, where the child table shows its attributes, and parent tables repeated for context show no attributes. Composite and multivalued attributes have no crow's-foot symbol, so section 4 of the model document maps them to columns and child tables; the normalization notes follow in section 5.

## Source documents

`../07-data-model.md` (sections 2 to 5 and the data dictionary; the Mermaid blocks between the `er-panels` markers list every entity and relationship of each panel), `scripts/er_panels.py` (panel assignment), and `../03-business-rules.md` (service lifecycle behind the fulfillment panel).

## Notation and relationships

Crow's-foot cardinality and optionality (`||` exactly one, `|o` zero or one, `o{` zero or more, `|{` one or more), as in the Mermaid `erDiagram` sources. Table and column names stay in English in both languages; only surrounding prose is translated. Relationship labels are the foreign-key column names.

## Language and layout constraints

One rendering per language of the same panels; identifiers identical in both. Each panel must fit a landscape letter page at readable size; no relationship label overlaps another or a table box; parent tables shown as context sit near their children; the sales chain reads payment order to sale to sale line to stock movement; the fulfillment chain reads service order to service request to log and incident.

## Current renderings and known defects

`exports/<lang>/diagrams/er-logical-overview.png`, `er-logical-scheduling-payments.png`, `er-logical-people-clinical.png`, `er-logical-catalogs-audit.png`, `er-logical-service-fulfillment.png`, and `er-logical-orders-sales.png`, rendered with the pinned mermaid-cli at scale 2, PNG only (SVG drafts deleted on 2026-10-18; the exporter no longer produces them). They remain temporary references until a reviewed Claude Design replacement exists and must not be deleted before that. Known defects for the redesign: in the catalogs-and-audit panel the labels `actor_account_id` and `specialty_id` overlap beside `consultation_history_log` (not repaired on purpose); in the same panel the labels `user_account_id` and `actor_account_id` of `account_event_log` overlap beside `user_account`; in the scheduling-and-payments panel the labels `booked_by_account_id` and `canceled_by_account_id` overlap beside `appointment`; in the orders-and-sales panel one `medication_id` label is partly hidden behind `payment_order_item`; the overview is very wide and legible only when zoomed; wide panels become small when printed.

## Instructions for Claude Design

Attach `docs/07-data-model.md`, this brief, and the current PNGs as references. Prompt: redraw the overview and the five panels in crow's-foot notation with exactly the entities, attributes, key markers, relationships, cardinalities, and labels of the Mermaid sources, in landscape pages readable at letter size, with no overlapping labels; do not add, remove, or rename any element; keep English identifiers; deliver one image per panel and the overview, and a list of any source inconsistency found.

## Acceptance checklist

- [x] Overview plus five panels rendered in both languages from the current dictionary; every PNG opened and inspected (2026-10-18).
- [x] `er_panels.py --check` passes: every foreign key drawn once; the coverage line in section 3 of the model document gives the counts.
- [x] PK, FK, and UK markers present on every panel; cardinality and optionality on every relationship.
- [x] Composite and multivalued attributes mapped in section 4 of the model document.
- [ ] Claude Design replacement produced, compared entity by entity with the Mermaid sources, and reviewed by the team.
- [ ] Readable at 100% inside the Spanish submission PDF (checked when the PDF exists).

## Result

2026-10-18: panels regenerated by `scripts/er_panels.py` after the D-26 tables were added and rendered with `@mermaid-js/mermaid-cli@11.17.0` through `scripts/export_diagrams.py`; PNG references in `exports/en/diagrams/` and `exports/es/diagrams/`; inspected by the author, team review pending. SVG drafts removed. Claude Design was not used; the redesign is pending.
