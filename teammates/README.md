# Teammates' work for review

This folder receives work produced by teammates (documents, diagrams, spreadsheets, scripts, exported designs) so Claude or Codex can review it against the project's confirmed decisions, requirements, and business rules. Teammates read the Spanish version of this page in `espanol/teammates/README.md`.

## What belongs here

- `submissions/`: the originals exactly as the author delivered them. Nobody but the author edits, moves, renames, or deletes them. Git ignores them, so they stay on the reviewer's machine unless the author agrees to share them.
- `reviews/`: one review report per submission, written from `reviews/template.md`, tracked in Git with its Spanish mirror in `espanol/teammates/reviews/`.

Work that is already a project document (a spec, a diagram source, a data-model change) moves to its project folder once the team accepts it; the submission is where it waits for review.

## How to name files

- One folder per submission: `submissions/YYYY-MM-DD-<author>-<topic>/`, with the files inside under their original names. A single file may be dropped directly as `submissions/YYYY-MM-DD-<author>-<topic>.<ext>`.
- `<author>` is a first name or handle in lowercase without spaces; `<topic>` is a short hyphenated slug (`dfd-nivel-1`, `reglas-cancelacion`).
- The review takes the same stem: `reviews/YYYY-MM-DD-<author>-<topic>.md`; a second round adds `-r2`.

## How to request a review

1. Copy the files into a new submission folder.
2. Add `request.md` (any language) with: author, date, what the work is, which deliverable or document it relates to (for example the S2 context diagrams or `docs/03-business-rules.md`), the questions you want answered, and whether the originals may be shared in the repository.
3. Cite the project's identifiers as the owner documents define them (`D-*` and `P-*` in `docs/00-context.md`, `RF-*`/`RNF-*` in `docs/02-requirements.md`, `RN-*`/`PRN-*` in `docs/03-business-rules.md`, `UI-*` in `docs/04-view-design.md`) instead of numbering your own rules or requirements; a parallel numbering collides with the project's and the review has to translate it. Leave genuinely new items unnumbered or with a visible draft label; the team assigns identifiers in the owner document.
4. Ask the repository owner, or Claude/Codex directly: "Review `teammates/submissions/<folder>`". The report appears in `reviews/` with its Spanish version in `espanol/teammates/reviews/`.

## Review rules

- The submission belongs to its author: the reviewer never edits, moves, renames, or deletes it. Converted copies made for reading (PDF or DOCX to text) live outside the repository.
- The review compares the work with the confirmed decisions (`docs/00-context.md`), the requirements (`docs/02-requirements.md`), the business rules (`docs/03-business-rules.md`), the view inventory, the data model, and the source requirements (`docs/06-source-requirements.md`). It cites identifiers and separates confirmed decisions from proposals (`PRN-*`, plan items) and open questions (`P-*`, `IQ-*`).
- Every finding has a location, a basis, a severity, and a suggested change. A divergence from a proposal is a point to resolve with the team, not an error.
- If the submission reveals a gap in the project documents, the report says so; the owner documents change only through the usual procedure, never inside the review.
- Sharing: a submission enters Git only when its author said so in `request.md` or in writing, and then explicitly with `git add -f`. Reports quote only what is needed to locate an issue.
