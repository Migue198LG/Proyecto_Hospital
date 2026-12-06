# Brief: Sequence diagrams

Status: v1.0, 2026-12-01. Producer: Claude Code drew the draw.io XML directly (owner exception of 2026-11-22; Claude Design is optional for these diagrams). Result: produced.

## Purpose

The rubric item "Sequence diagrams" of the second assessment (10%): how the actor, the browser, the API, and SQL Server collaborate in the main workflows. The instructor and the team see it in the presentation.

## Content

Exactly the content of [`../diagrams/sequence-diagrams.md`](../diagrams/sequence-diagrams.md): the participants, the numbered messages, and the fragments of "Agendar cita" (one branch per error code), "Registrar la llegada", and "Venta en caja". Left out on purpose because the decisions withdrew it: sale voids and incidents, the administrator review section, the custom service, and doctor absences (D-119; D-123; D-132).

## Style and notation

UML 2, the default notation of task 1, because the notation of the instructor's textbook was not found in the repository. Lifelines with a header, synchronous messages with a filled arrow, dashed returns, self messages, and alt, opt, loop, and break fragments with their guard in brackets. Labels in Spanish; every element carries its identifier or number.

## Format

Uncompressed draw.io XML, one file with one page:

- `espanol/diagramas/secuencia-es/secuencia-completo-es.xml`

The repository never exports or stores images of these diagrams.

## Constraints

Confirmed decisions only (D-01–D-09, D-24–D-133); what has no route or procedure yet is marked "(pendiente de definir)". Reception never collects money or sees clinical content; the cashier never collects consultations; the administrator validates nothing; staff functions only from the hospital network.

## Instructions for Claude Design

Not used. If the owner commissions them, attach `../diagrams/sequence-diagrams.md` with this prompt:

```text
Draw in Spanish the sequence diagrams in UML 2 notation exactly from the attached tables: same names, identifiers, and relationships. Do not add, remove, rename, or reinterpret elements.
```

## Acceptance list

- [x] Every drawn element is in the tables with the same name, and the other way around.
- [x] The files are uncompressed XML and open in app.diagrams.net.
- [x] Nothing withdrawn by D-83, D-119, D-123, or D-132 appears.

## Result

2026-12-01: Claude Code generated the draw.io XML from the tables (Claude Design was not used) and reviewed it in the draw.io viewer without storing images. Files in `espanol/diagramas/secuencia-es/`. They replace the task-1 files, which came only from the home screens. Pending: team review and confirming the notation of the instructor's textbook.
