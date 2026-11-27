# Task 683: Every work run ends with one cost line: wall time, AI-minutes, sessions, reruns and waits

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: none
**Dependents**: 684, 685, 686, 617
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

Nobody can see what a `work` run cost without rebuilding it by hand from
`docs/tmp/run-work-*.jsonl`. Plan 45's first run took 1 h 17 min for 8 tasks,
and its audits about 26 AI-minutes, but those numbers came from a one-off
script. Without a number on every run, slowness is found only when someone
goes looking, and no change can show it made things faster.

## Done when (automated)

- [ ] Every `work` run ends with one line: wall time, AI-minutes (the sum of
  each AI session's own time), sessions started, reruns and repair rounds,
  and time spent waiting (shared files, dependencies)
  (`bash docs/tests/test-work-pipeline.sh`, a new case with a stub CLI).
- [ ] The same numbers are written to the run's journal as one `run_cost` event,
  so later runs can be compared (`bash docs/tests/test-work-pipeline.sh`).
- [ ] `./sprint.sh status` shows the last run's cost line
  (`bash docs/tests/test-work-pipeline.sh`).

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

- Decided: AI-minutes are measured from each session's start and end events
  in the journal, not from token counts, because time is what the person
  waits for and every provider reports it the same way.
- Decided: this task goes first in plan 46, because #684, #685 and #686 each
  prove their result with these numbers.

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
