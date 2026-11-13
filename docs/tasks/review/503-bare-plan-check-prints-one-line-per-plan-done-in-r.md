# Task 503: Bare plan check prints one line per plan: done, in review, incomplete, defined, draft

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

To see which plans are worked and which are not, a person had to run
`plan check` and read every plan's full report. They want one line per plan
that says where it stands, in plain words.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] Bare `plan check` prints `plan N  <word>  <title>` for each plan, and no full report (`bash docs/tests/test-plan-lifecycle.sh`)
- [x] The words come from the folder-computed state: done (SIGNED OFF), in review (LANDED), incomplete (STARTED, with "(K of T open)"), defined (not started, READY), draft (not started, otherwise), empty
- [x] It ends with `Next:` for the plan most in need: incomplete, then in review, then defined, then draft, then done
- [x] `plan check all` prints every full report, and `--why` with no id reads all

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ] Run `./sprint.sh plan check` here and the words match how you see each plan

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

**Summary**: Bare `plan check` prints one line per plan (done, in review, incomplete, defined, draft) and a Next; `plan check all` keeps the full reports.

### Files changed
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/plan.sh
docs/sprintbias/help/plan.md
docs/sprintbias/help/_registry
DOCUMENTATION.md
docs/guides/command-matrix.md
docs/tests/test-plan-lifecycle.sh
CHANGELOG.md

### Decided
- Decided: the bare form always lists, even with one plan, because one consistent answer beats a mode switch.
- Decided: the interactive picker is gone; the list is the overview and `plan check <id>` is the drill-down.
- Decided: "done" means SIGNED OFF (not yet retired by `plan done`), because that is the last state a live plan file can hold.

### Edges found
- portability: GNU stat read `-f` as file-system mode and broke the age math; now probed BSD then GNU
- free text: a '|' in a Reason, question or Rework line split the record; free text is now the last field
- exit code: `plan check all --why` exited 1 after success; finish now returns 0 and prints one Next
- wording: a plan held only by an unproven, held or missing member read "(0 of N open)"; it names the hold now

**Proof**: 2026-11-10 · bash docs/tests/test-plan-lifecycle.sh (197 passed) · bash docs/tests/run-all.sh (53/53) · pass
