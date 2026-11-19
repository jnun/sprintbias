# Task 621: work holds apart tasks that share a file even before they name a Touching line

**Feature**: none
**Created**: 2026-11-18
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

`work` keeps two tasks that edit the same file from running at once, but only
when the waiting task already names its files on a **Touching:** line. A
worker writes that line only after it starts, so a task made by `newtask` or
`chat plan` declares nothing while it waits, and `work` launches it beside a
running task that edits the same file. Two agents then edit one file at the
same time. `plan think` now writes the line for its members; tasks that never
pass through it are still exposed.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] A task that reaches `work` with no **Touching:** line gets one before it
  launches: the gate's grounding names the files it expects to change, in the
  form `sprintbias_declared_files` reads, and leaves an existing line as it is
  (`bash docs/tests/test-work-parallel.sh`).
- [ ] Two tasks with no Touching line that both change one file never run at
  once under `work --jobs 2`; the second waits and says why in one line
  (`bash docs/tests/test-work-parallel.sh`, stub agent writing the line).
- [ ] When grounding cannot name the files (the step times out or the agent
  names none), the task still launches as today and the run says once that it
  runs without a Touching line (`bash docs/tests/test-work-parallel.sh`).

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided: the gate writes the predicted line, not `work`, because the gate
  already reads each task against the code and grounds it, and one writer per
  line keeps it from drifting; the worker refines that same line as it builds.
- `work` reads only the first Touching line in a task (`sprintbias_declared_files`
  in `docs/sprintbias/lib.sh`), so grounding adds one only when none exists.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/lib.sh
docs/tests/test-work-parallel.sh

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
