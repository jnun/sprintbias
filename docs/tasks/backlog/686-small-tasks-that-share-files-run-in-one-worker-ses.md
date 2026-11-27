# Task 686: Small tasks that share files run in one worker session

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each task gets a fresh worker session, and each session re-reads the
project map, `build.md`, `test.md` and `audit.md` before it starts. For small
tasks that is most of the cost: in plan 45, #659 took 1.2 minutes and #655
2.7. Small tasks that touch the same files also take turns under the
shared-file rule, so they wait in line for a fresh session each.

## Done when (automated)

- [ ] Tasks in one run that the gate marks small and that share a
  **Touching:** file are worked in one session, one after another, each
  landing with its own Proof line (`bash docs/tests/test-work-parallel.sh`, a
  new case).
- [ ] A batched task that fails does not hold back the others: they land, and
  it is left in `doing/` with a resume line, as today
  (`bash docs/tests/test-work-parallel.sh`).
- [ ] A batch stays small: at most 4 tasks, or the first one the gate did
  not mark small ends it (`bash docs/tests/test-work-parallel.sh`).
- [ ] On a stub plan of small shared-file tasks, sessions started drop, shown
  by the cost line (#683) before and after under ## Completed.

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

- Decided: "small" is the gate's call, written as `**Size**: small` on the
  task, because the gate already reads the task and the code.
- Decided: the cap is 4 tasks per batch, so one session never runs long
  enough to need a handoff.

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
