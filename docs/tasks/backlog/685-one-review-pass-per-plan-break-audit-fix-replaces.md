# Task 685: One review pass per plan (break, audit, fix) replaces the per-task read-only audit

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683, 684
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

Every plan member goes through a read-only audit after it lands, and then
the plan gets a breaker and polish at the end. In plan 45 the audits took
about 26 AI-minutes for 8 tasks and filed 3 fix tasks that the polish pass
would have caught anyway; the breaker then tried 55 more cases. Since #668,
polish fixes in place with the whole change in view, which is how a model
reviews best. The per-task audit is now a second review of the same work.

## Done when (automated)

- [ ] A plan member lands with proof and checks only; the plan's single polish
  pass (break, audit, fix) reviews all members together
  (`bash docs/tests/test-work-pipeline.sh`).
- [ ] A task in no plan keeps one review after it lands, so it is still reviewed
  once (`bash docs/tests/test-work-landing.sh`).
- [ ] On the same stub plan, AI sessions per plan drop by the number of
  members, and the run's cost line (#683) shows the before and after,
  recorded under ## Completed (`bash docs/tests/test-work-pipeline.sh`).
- [ ] The help pages and `DOCUMENTATION.md` describe one review per plan
  (`./sprint.sh validate --commands`).

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided: the per-task audit code goes, not just its call, because a
  switch to bring it back is a second system to keep.
- Measure on a real plan too: run the next real plan and compare its cost
  line with plan 45's baseline (1 h 17 min, about 26 audit-minutes for 8).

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
