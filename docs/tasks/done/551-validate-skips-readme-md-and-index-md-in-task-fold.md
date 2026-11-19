# Task 551: validate skips README.md and INDEX.md in task folders, and reports a prose Tests field once

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

## Problem

A README.md or INDEX.md in a task folder makes `./sprint.sh validate` fail with
"Invalid task ID", although those files describe the folder and are not tasks.
The scripts that walk the task folders each decide on their own which files
count, so some read README.md as a task and others skip it. A prose **Tests**
field such as "Fixed the one failing test" gives one warning per word.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] validate skips README.md, INDEX.md and templates in task folders, and still fails foo.md and 12.md (`bash docs/tests/test-validate-tasks.sh`, Test 16)
- [x] Every script that walks task folders counts only `<id>-<slug>.md` files, through the lib.sh helpers (`bash docs/tests/run-all.sh`)
- [x] A prose **Tests** field gives one report line, and path-like entries are still checked one by one (`bash docs/tests/test-validate-tasks.sh`, Test 17)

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

## Completed

**Summary**: Task folders may hold a README.md or INDEX.md: every script skips them, validate still flags any other misnamed file, and a prose Tests field is reported once.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/scripts/check-alignment.sh
docs/sprintbias/scripts/chat-sprint.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/gate.sh
docs/sprintbias/scripts/loop.sh
docs/sprintbias/scripts/plan-done.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/search.sh
docs/sprintbias/scripts/split.sh
docs/tests/test-validate-tasks.sh
CHANGELOG.md

**Proof**: 2026-11-12 · bash docs/tests/test-validate-tasks.sh; bash docs/tests/run-all.sh (every failure tracks the local config.local, bug 4: with it, grok-provider and work-resume fail; without it, crew, edge-cases and promote fail; each passes in the other setup) · pass

### Decided
- Decided: two lib.sh helpers with one rule between them. `sprintbias_is_folder_doc` (README.md, INDEX.md, TEMPLATE*, .TEMPLATE*) is what validate skips; `sprintbias_is_task_name` is what every other walker counts. Those walkers also skip a misnamed foo.md quietly, because validate is the one place that reports it.
- Decided: a Tests word is checked as a path when it has a `/` or ends in .sh/.py/.bash. The remaining words (prose, a `bash` prefix, `(new)`) go on one line, since promote also reads each of them as a path and would fail it.
- Decided: README and INDEX match in any case (readme.md, Index.md), because a lowercase README is common and should not fail validate.
- Decided: `split` counts only `<id>-<slug>.md` files when deciding the split worked, because that count decides whether the parent task is deleted.
- Decided: gate and polish filter inside their existing loops through `sprintbias_is_task_name`, so there is one copy of the task-name rule and no extra grep process per run.
- Decided: promote's own Tests parsing is unchanged. A prose Tests field still sends the task back to work, and validate now names the cause.

