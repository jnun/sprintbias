# Task 625: Fix #620: Done when: `.html` keeps headings and paragraphs; an unreadable file c

**Feature**: none
**Created**: 2026-11-18
**Docs**: none
**Plan**: 36
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #620
**Crew**: none
**Tests**: docs/tests/test-import-doc.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #620 (import-doc.py turns Word, ODT, HTML, RTF and text files into project .md files, keeping the originals) was sent back from review on 2026-11-18.
The reported problems are under ## Test log. Fix them in this task; #620
stays in review/ (Held) and releases its dependents once this lands.

## Done when (automated)

- [ ] Add a test that fails on this, then make it pass: Done when: `.html` keeps headings and paragraphs; an unreadable file costs one line — fail (`import-doc.py:297`, `:312-316`): `head` is in `SKIP`, and only `... (`bash docs/tests/test-import-doc.sh`)
- [ ] The original's tests still pass: `bash docs/tests/test-import-doc.sh`

## Signoff (human)

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

docs/tasks/review/620-import-doc-py-turns-word-odt-html-rtf-and-text-fil.md

## Test log

- 2026-11-18 · sent back from review (#620):

```
Done when: `.html` keeps headings and paragraphs; an unreadable file costs one line — fail (`import-doc.py:297`, `:312-316`): `head` is in `SKIP`, and only `</head>` ends the skip. HTML lets you leave out `</head>`, so `<html><head><meta charset="utf-8"><body><h1>No head close</h1><p>Body text</p>` drops the whole body. The output is header-only, yet it prints `converted` and counts as came in: silent content loss. I reproduced it.
```

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

     Then prove it: ./sprint.sh proof <id> "<targeted test command>" runs the
     command and, on a pass, writes the **Proof** line last in ## Completed.
     That line means the task has landed: its tests passed and the tasks
     waiting on it may start.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings exact: the runner reads them word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
