# Task 559: A plan's human test can be deferred, refreshed in place, and closed on its own

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 42
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-human-test.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

A person wants to close a plan once the agents have built it and run its human
test later, for example after the product is live with real users. Taking the
test off the plan makes the next refresh build a second one, and `promote
--accept <id>` refuses a human test, so once the plan is retired the test can
never close.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `promote plan:N --test-later` takes the human test off the plan, sets **Plan**: none, **From plan**: N and a dated **Deferred** line, parks it in review/, and signs off the plan without it (`bash docs/tests/test-human-test.sh`)
- [x] Later refreshes (plan start, ensure, promote plan:N) add only new checks to the deferred test and never make a second one; it is no follow-up of its plan; plan check does not ask to run it (`bash docs/tests/test-human-test.sh`)
- [x] `promote --accept <id>` files each `- fail:` line as a fix task and keeps the test open, waits while a fix is open, and moves it to done/ when nothing failed; `--dry-run` counts the fix tasks (`bash docs/tests/test-human-test.sh`)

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

       **Proof**: 2026-11-12 · <targeted test commands> · pass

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

**Touching:** docs/sprintbias/lib.sh (sprintbias_plan_ensure_human_test, sprintbias_defer_human_test, sprintbias_plan_deferred_human_test, sprintbias_is_deferred_human_test, sprintbias_plan_followups), docs/sprintbias/scripts/promote.sh, docs/sprintbias/help/promote.md, docs/sprintbias/help/_registry, docs/guides/command-matrix.md, DOCUMENTATION.md

## Completed

**Summary**: A plan can close now and keep its human test for later with promote plan:N --test-later; the test is refreshed in place and closes on its own with promote --accept.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/help/promote.md
docs/sprintbias/help/_registry
docs/guides/command-matrix.md
DOCUMENTATION.md
docs/tests/test-human-test.sh
CHANGELOG.md
docs/sprintbias/scripts/plan-done.sh

**Proof**: 2026-11-16 · bash docs/tests/test-human-test.sh · pass

### Decided
- Decided: deferring is a `--test-later` flag on `promote plan:N`, not a new command, because sign-off is the moment a person chooses it and every command costs context.
- Decided: a deferred human test is found by its fields (**Owner**: human, ## Results, **Plan**: none, **From plan**: N), so tests deferred by hand before this change are picked up too.
- Decided: `--accept` on a deferred test holds while any fix it filed is outside done/, the same rule a rejected task follows.
- Decided: `sprintbias_plan_followups` skips human tests, because a deferred test carries **From plan** and would otherwise join `newplan from:N`.

### Edges found
- Round trips: `promote plan:N --test-later --dry-run` on a plan with checks but no human test yet said "no open human test to set aside" while the real run makes one and sets it aside (fixed, promote.sh).
- Round trips: `promote --accept <id> --dry-run` said "would move to done/" while a fix it filed was still open; the real run holds (fixed, promote.sh).
- Again and after: a deferred test moved by hand out of review/ with a `- fail:` line closed to done/ with the failure unfiled, because fix tasks file only from review/ (fixed: it goes back to review/ first, and any failure left unfiled keeps it open).
- Neighbors: `sprintbias_human_close` read **Plan**: none on a deferred test and printed `promote plan:N` for work and loop (fixed, lib.sh: deferred tests close with `promote --accept <id>`).
- Neighbors: `plan-done.sh` listed the deferred test under the history record's `## Follow-ups` with its own **From plan** loop (fixed: it gets its own `## Human test (run later)` line).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-human-test.sh:276)
- Each test sets up what it needs (sandbox, fixed date, no AI) — pass (docs/tests/test-human-test.sh:24)
- Keep each source of truth in step with the code — pass (docs/sprintbias/help/promote.md:220)
- Record each call as a Decided: line — pass (task ## Completed ### Decided)
- Edge cases: round trips (every form the docs promise, --dry-run) — fail, fixed (docs/sprintbias/scripts/promote.sh:195)
- Edge cases: again and after (hand edit) — fail, fixed (docs/sprintbias/scripts/promote.sh:205)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/lib.sh:5146, docs/sprintbias/scripts/plan-done.sh:93); failed again, evidence added to #600

**Breaker**: 13 cases tried · 5 fixed · 0 filed · $1.65
