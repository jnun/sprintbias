# Task 609: The test suite runs the same inside a worker session: run-all.sh clears SPRINTBIAS_FAST (and other SPRINTBIAS_* session vars) so test-loop and test-crew stop failing when fast mode is on

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-loop.sh, docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

A `work --fast` run exports `SPRINTBIAS_FAST=on`, and every command it starts inherits it: worker sessions, and the runner's own proof step (#584). `test-loop.sh` (one check) and `test-crew.sh` (four checks) read that mode in their stubs, so they fail inside a fast run and pass outside one. Plan 43's run proved this way would land #586 unproven while its tests pass, the exact cost the plan exists to remove.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `SPRINTBIAS_FAST=on bash docs/tests/test-loop.sh` passes: the test clears the run's mode before its cases set their own (`bash docs/tests/test-loop.sh`)
- [x] `SPRINTBIAS_FAST=on bash docs/tests/test-crew.sh` passes the same way (`bash docs/tests/test-crew.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->


## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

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

       **Proof**: 2026-11-16 · <targeted test commands> · pass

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


## Plan Think

- Verdict: FINISHED (review/, Proof 2026-11-17). Left as-is: its Done when clears the run's mode inside test-loop.sh and test-crew.sh, which removes the cost the plan named (a fast run's proof failing those suites); the title's run-all.sh wording is broader than what it built, and the plan needs nothing more, so no delta task.
- Architect: the suites now run the same inside and outside a worker. Experience: a proven task no longer reads unproven because of the mode it ran in.

## Completed

**Summary**: `test-loop.sh` and `test-crew.sh` unset `SPRINTBIAS_FAST` right after `set -euo pipefail`, so a run's mode never reaches their stubs.

- Decided: the fix lives in the two tests, not in `run-all.sh` or `proof.sh`, because a worker inside a fast session runs the tests directly too, and a test that sets up what it needs runs the same everywhere (test.md).

### Files changed
- docs/tests/test-loop.sh
- docs/tests/test-crew.sh

**Proof**: 2026-11-17 · bash docs/tests/test-loop.sh; bash docs/tests/test-crew.sh · pass
