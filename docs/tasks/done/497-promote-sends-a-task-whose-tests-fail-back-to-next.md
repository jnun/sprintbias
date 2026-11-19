# Task 497: promote sends a task whose tests fail back to next/ with a Rework item

**Feature**: none
**Created**: 2026-10-28
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-promote-hold.sh
**Refined**: 0
**Reworked**: 0

## Problem

`promote` left a task whose Tests failed in review/ with a hint, so the
failure sat in the person's folder with no work queued. A failing test is
bounded work: it belongs back in next/ with the failure written down.

## Done when (automated)

- [x] A failing, missing or out-of-tree Tests path sends the task to next/ with a `## Rework (round N)` item per failure: the project's test command and the failing lines (`bash docs/tests/test-promote.sh`).
- [x] A task whose proof the breaker removed goes back the same way, pointing at its `## Test log`.
- [x] The result line reads "N sent back to work" and the next command is `./sprint.sh work`; the run still exits 1 (`bash docs/tests/test-promote-hold.sh`).
- [x] `help/promote.md` matches (`./sprint.sh validate --docs`).

## Signoff (human)

## Notes

- Source: chat on 2026-10-28 after the overnight polish sweep.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

## Completed

**Summary**: promote now sends a task whose tests fail back to next/ with a Rework item naming each failure, instead of leaving it in review/.

### Files changed
docs/sprintbias/scripts/promote.sh
docs/sprintbias/help/promote.md
docs/tests/test-promote.sh
docs/tests/test-promote-hold.sh
docs/tests/test-edge-cases.sh
CHANGELOG.md

### Decided
- Decided: move straight to next/ in shell, no AI gate, because promote is pure shell and work gates any next/ task without a READY stamp before it runs it.
- Decided: leave **Reworked** alone, because that counter is polish's round cap.
- Decided: keep exit 1 when a task is sent back, because callers read it as "not everything closed".

**Proof**: 2026-10-28 · bash docs/tests/test-promote.sh · bash docs/tests/test-promote-hold.sh · bash docs/tests/test-edge-cases.sh · bash docs/tests/run-all.sh · pass

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

       **Proof**: 2026-10-28 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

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

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
