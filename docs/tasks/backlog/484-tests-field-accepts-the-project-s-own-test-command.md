# Task 484: Tests field accepts the project's own test command, not only docs/tests/ scripts

**Feature**: none
**Created**: 2026-10-25
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

A task's **Tests** field takes only script paths under `docs/tests/`, and
`promote` refuses anything else. A project that tests with `npm test`, `pytest`
or `go test` has to add a wrapper script before promote can close a task on its
own. The task template's Done when example already names `npm test -- login`,
so people expect Tests to take the same.

## Done when (automated)

- [ ] **Tests** may name a project test command in backticks (`` `npm test -- login` ``) or a repo-relative test path outside `docs/tests/`; `promote` runs it and closes the task when it exits 0 (`bash docs/tests/test-promote.sh`)
- [ ] An absolute path, a path with `..`, or a missing file still keeps the task in `review/` with a plain reason (`bash docs/tests/test-promote.sh`)
- [ ] `validate` reports the same rules as promote (`bash docs/tests/test-validate-tasks.sh`)
- [ ] `help promote`, the manual's Task fields and `ai/task-creation.md` describe the new form, and drop the wrapper-script workaround

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

- Today's limit is a deliberate guardrail (promote.sh `TESTS_PREFIX`,
  validate-tasks.sh): "promote never runs an arbitrary script". Commands in a
  task file run with the person's rights, so keep the backtick form explicit.
- The current docs tell people to add a small `docs/tests/` script that calls
  their runner.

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

       **Proof**: 2026-10-25 · <targeted test commands> · pass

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
