# Task 524: Retire align, newtest, deps and split from every surface

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 46
**From plan**: 38
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-command-matrix-smoke.sh
**Refined**: 0
**Reworked**: 0

## Problem

Four commands nobody uses still cost context on every `help`, in the manual
and in the command matrix: `align` (scripts/check-alignment.sh), `newtest`
(scripts/create-test.sh), `deps` (scripts/deps.sh) and `split`
(scripts/split.sh). No script calls them and no plan has used them since
plan 38. Fewer, sharper commands are the product's own rule.

## Done when (automated)

- [ ] `align`, `newtest`, `deps` and `split` are gone from `help/_registry`,
  their `help/*.md` pages, `DOCUMENTATION.md`, `docs/guides/command-matrix.md`
  and the `sprint.sh` dispatch, and their scripts are deleted
  (`./sprint.sh validate --commands`).
- [ ] Each one, typed, prints one line naming what to use instead (`chat`,
  `newtask`, `plan think`) and exits 1 (`bash docs/tests/test-command-matrix-smoke.sh`).
- [ ] Tests that only covered them are deleted (`test-check-alignment.sh`, the
  `split.sh` and `deps.sh` rows in `test-grok-provider.sh`), and the full
  suite passes (`bash docs/tests/run-all.sh`).
- [ ] Their `MODEL_SPLIT` and `MODEL_DEPS` config keys are removed, and a
  project that still sets them gets no error (`bash docs/tests/test-grok-provider.sh`).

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

- Decided: one task for all four, because they are the same change on the
  same files; #525, #526 and #527 were merged here.
- Decided: a typed retired command prints its replacement instead of
  "unknown command", because people and agents with old notes will type it.
- Consequence: `align`, `newtest`, `deps` and `split` are no longer commands,
  was four commands, because no script, test plan or recent work uses them
  and each costs context in every help listing.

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
