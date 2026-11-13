# Task 522: plan check and plan start echo an oversized plan id as a wrapped number: plan check 99999999999999999999 prints 'No plan found with ID 7766279631452241919' (plan-check.sh PLAN_ID=$((10#$PLAN_ID)) overflows); print the id as typed. Found by checker gating #506.

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: none
**From plan**: 38
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

`plan check 99999999999999999999` said `No plan found with ID 7766279631452241919`: the id went through `$((10#...))`, which wraps past 64 bits, so the error named a plan nobody typed. Worse, an id that wraps onto a real plan (2^64 + 124 wraps to 124) would open that plan's report. `plan start` already echoed the id as typed.

## Done when (automated)

- [x] An oversized id prints `No plan found with ID <id as typed>` and exits 1. `bash docs/tests/test-plan-lifecycle.sh`
- [x] An id that wraps onto an existing plan opens no report, in plan check and in `sprintbias_plan_files`. `bash docs/tests/test-plan-lifecycle.sh`
- [x] Leading zeros still name the plan (`0124` is plan 124) and `000` reads as id 0. `bash docs/tests/test-plan-lifecycle.sh`

## Signoff (human)

## Notes

- Decided: strip leading zeros as a string (the `${x#"${x%%[!0]*}"}` idiom lib.sh and crew.sh already use) instead of arithmetic, because bash integers wrap silently past 64 bits.
- No manual line needed: the documented forms are unchanged.

## Grounding

**Touching:** docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/lib.sh, docs/tests/test-plan-lifecycle.sh, CHANGELOG.md
**Standards:** `sprintbias_plan_args` wording: the error names the id the person typed.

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

       **Proof**: 2026-11-10 · <targeted test commands> · pass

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

## Completed

**Summary**: plan check and the plan listing compare plan ids as strings with leading zeros stripped, so an oversized id is named as typed and can never wrap onto another plan.

### Files changed
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/lib.sh
docs/tests/test-plan-lifecycle.sh
CHANGELOG.md
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/status-task.sh
docs/sprintbias/scripts/history.sh
docs/sprintbias/scripts/crew.sh

### Edges found
- overflow: `sprintbias_plan_files 18446744073709551740` matched plan 124 through the same `$((10#...))` wrap; fixed in lib.sh with the same string compare.
- overflow: a plan file named `18446744073709551740-….md` (a hand edit) listed as `plan 124` in bare plan check and status, because `sprintbias_plan_summary` and `sprintbias_plan_causes` re-wrapped the id `sprintbias_plan_file_id` had already stripped; dropped the `$((10#...))`.
- overflow: `sprintbias_primary_plan_of` compared plan ids with `[ -lt ]`, which errors (`integer expression expected`) on that file in plan start and status <id>; now compares by length, then digits.
- overflow: the same `$((10#...))` wrap on a typed or recorded id in the chat plan picker (chat-folder.sh), status <id>'s other-plans list (status-task.sh), history's **Plan** key (history.sh) and the crew target (crew.sh, `crew core 18446744073709551658` opened task 42); each now strips zeros as a string.

### Decided
- Decided: fix `sprintbias_plan_files` too, not only plan-check.sh's echo, because the wrap there could open the wrong plan.

**Proof**: 2026-11-10 · `bash docs/tests/test-plan-lifecycle.sh` (390 passed) · `bash docs/tests/test-status-feedback.sh` (125 passed) · `bash docs/tests/test-dep-graph.sh` (29 passed) · `bash docs/tests/test-edge-cases.sh` (231 passed) · `bash docs/tests/test-chat-folder.sh` (132 passed) · `bash docs/tests/test-crew.sh` (367 passed) · `bash docs/tests/test-crew-up.sh` (89 passed) · `bash docs/tests/test-history.sh` (60 passed) · pass

**Breaker**: 22 cases tried · 4 fixed · 0 filed · $1.40
