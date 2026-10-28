---
name: visual-brief
description: Write a Markdown brief in docs/briefs/ before commissioning any diagram, chart, mockup, prototype, or other visual asset through Claude Design (the only producer; the repository never renders visuals), and record the result actually obtained. Use when a visual asset is requested, redesigned, or handed to Claude Design.
argument-hint: "<asset-slug>"
---

Follow the "visual-brief" section of `SKILLS.md` at the project root; it is the single source of the procedure.

Start from `docs/briefs/template.md` and `espanol/docs/briefs/template.md`, writing `docs/briefs/$ARGUMENTS.md` and its mirror. Commission the visual through Claude Design (Artifact tool, Design type); never draw it with Mermaid, Graphviz, DOT, SVG, drawing libraries, HTML canvas, or repository scripts. For M1 DFD and ER diagrams, use only the Spanish brief as input and produce the artifact in Spanish, with no English duplicate. In Codex, `$ARGUMENTS` is the slug the user supplied, and the Claude Design handoff is manual (Claude app). Never state that a design exists until its artifact link is written in the brief's Result section.
