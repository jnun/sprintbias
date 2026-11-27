# Task 617: The test suite is audited top to bottom and cut to fewer, simpler scripts

**Feature**: none
**Created**: 2026-11-17
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The platform suite has grown to 66 scripts and about 20,400 lines, one or more per task, and `promote plan:N` runs all of it at every sign-off. Some scripts guard a single past record instead of behavior (`test-plan41-checks-consequence.sh` checks one archived plan's Decided line), some are near copies (`test-create-{task,bug,feature,idea}.sh`), and several pairs build the same fixtures (`test-proof-loop` / `test-proof-command`, the `test-chat-*` three, `test-crew` / `test-crew-up`, `test-promote` / `test-promote-hold`). Each one costs run time at sign-off and context for every agent that reads it. Lean to fewer, simpler and cleaner: a check earns its place by guarding behavior a user relies on.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] Every script under `docs/tests/` is timed in one sequential pass with the checkout to itself, and the times are recorded under ## Completed, slowest first (`bash docs/tests/run-all.sh`)
- [ ] Each script is kept, merged or deleted, with one `- Decided:` line apiece. A script that guards a record, a one-off task or a duplicated case is deleted; scripts that share fixtures merge into one per command or concern; a kept script drops checks another script already makes (`bash docs/tests/run-all.sh`)
- [ ] The suite ends with fewer scripts and fewer lines than 66 scripts / 20,400 lines, and the full run is faster than the timed baseline, both recorded under ## Completed (`bash docs/tests/run-all.sh`)
- [ ] Every behavior a deleted check covered is still covered by a kept check, or the deletion's `- Decided:` line says why the behavior needs no test (`bash docs/tests/run-all.sh`)
- [ ] Every **Tests** line and backticked test command in open tasks (backlog/, next/, doing/, review/), `docs/guides/running-tests.md` and `CONTRIBUTING.md` names a script that still exists (`./sprint.sh validate --commands`)
- [ ] `docs/sprintbias/guides/test.md` states the rule for new tests: a new test comes from a real failure (a `- fail:` line from a person, a breaker case, a bug report) and names it, never from a guess about what might break (`./sprint.sh validate --commands`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->


## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Run it with no `work` or `promote` run going in the checkout, so the timings and results are clean (CONTRIBUTING.md, Tracking our own work).
- Sleeps that add up are mostly stub processes that get killed (`sleep 300`, `sleep 1200`), not waits; the timed pass shows the real cost. A real wait (polling, ticker checks) is the place to speed up.
- Shared setup belongs in one fixture helper only if it lets more scripts shrink than it adds lines.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

docs/tests/run-all.sh
docs/guides/running-tests.md
docs/sprintbias/guides/test.md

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
