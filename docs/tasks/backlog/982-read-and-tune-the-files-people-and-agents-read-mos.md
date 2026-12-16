# Task 982: Read and tune the files people and agents read most for focus, consistency and format

**Feature**: none
**Created**: 2026-12-15
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Owner**: human
**Tests**: none
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

The files people and agents read most were written and rewritten by many agent sessions across 80-odd plans. Each pass followed `doc-style.md`, but no one has read them end to end, as one voice, since. The person's own read is the check an agent cannot make: does each file say one thing, in the order a reader needs it, in the same words as the others, and does it still sound like SprintBias. Focus and consistency here are the product's first impression and every agent's working context.

## Done when (automated)

None — a person's read; close it with `./sprint.sh ship --accept 982`.

## Signoff (human)

- [ ] **Shipped, read first** (users and their agents): `DOCUMENTATION.md` (2,903 words), `GETSTARTED.md` (680), the pointer text in `setup.sh` (`pointer_block`). Each says one thing per section, in the order a new person meets it.
- [ ] **Shipped guides** (`docs/sprintbias/guides/`: `build.md`, `test.md`, `audit.md`, `doc-style.md`, `crew.md`, `provider-capabilities.md`; 6,920 words). Each rule is stated once, positively, and the guides use the same words for the same things.
- [ ] **Help pages** (`docs/sprintbias/help/`, 22 files, 10,356 words). Same shape on every page (what it does, usage, how do I), same voice, no page restating another.
- [ ] **AI prompt guides** (`docs/sprintbias/ai/`, 8 files, 7,657 words) and the standards index (`docs/sprintbias/standards/`). Each reads as one clear instruction set, not accumulated patches.
- [ ] **Templates** (`docs/*/.TEMPLATE-*.md`: task, plan, bug, feature, idea, crew). The hints are short, positive and consistent across templates.
- [ ] **Development files** (do not ship): `CLAUDE.md` (627), `CONTRIBUTING.md` (994), `README.md` (544), `docs/guides/` (10 files, 24,868 words, the largest set). Each holds only what it owns; the four principles and the five steps read the same everywhere they appear.
- [ ] For each change you want: make small edits yourself, or file it with `./sprint.sh newtask "<the change you want>"` so an agent does it and the tests keep the surfaces in step.

## Notes

- Suggested order: `DOCUMENTATION.md` first (every other file points to it), then the guides, help, templates, AI prompts, and the development files last.
- Read for: one idea per section; the same word for the same thing across files (the lifecycle folders, `task`, `plan`, `work`, `ship`); positive instructions; no file repeating another's rule; format per `docs/sprintbias/guides/doc-style.md`.
- The tests guard what agents can check (help flags, the command catalog, word caps, policy lines); this pass is for what only a reader can judge.
- Created 2026-12-15 at the person's request.


## References

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->
