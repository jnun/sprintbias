# Task 600: Write the check for rule: Neighbors: code that reads or writes the same data

**Feature**: none
**Created**: 2026-11-16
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

The audit rule "Neighbors: other code that reads or writes the same data still works" keeps failing on review (#545, #552, #556, #563, and now #557). In #557 the plan-member reader was scoped to `## Member tasks`, but two writers of the same plan lines were not: `sprintbias_plan_add_member` added a heading to a heading-less plan and dropped its members, and `sprintbias_file_fix_task` matched a `- #N` note outside the section. A person judges this rule by eye every time and misses the same kind of case. It needs a fast `Check:` command.

In #558 the **Tests** reader moved to whole entries with arguments, but promote's per-check log (`test_log`) stayed keyed by basename: once `TEST_ROOTS` allowed `scripts/test.sh` beside `ios/scripts/test.sh`, the two runs shared one log and the Rework hint quoted the wrong output. The reader changed shape; a neighbor that keyed on the old shape did not.

In #589 the launch-order size key read **Touching:** with its own comma split, while the shared-file rule reads the same line with `_declared_files`: a bullet-list or `- **Touching:**` form counted 0 paths, `none` counted 1, and a parenthetical note with commas counted each word. Two readers of one field disagreed; the breaker caught it, not a check.

In #559 a human test set aside to run later carries **Plan**: none and **From plan**: N. `sprintbias_plan_followups` learned to skip it, but two other readers of the same fields did not: `plan-done.sh` builds the history record's `## Follow-ups` with its own **From plan** loop and listed the test there, and `sprintbias_human_close` read **Plan**: none and told work and loop to run `promote plan:N` with no plan number. A helper changed what it skips; its siblings that read the same field kept the old reading.

In #451 the three proof readers moved onto one shared match, `SPRINTBIAS_AWK_PROOF`, that counts `**Proof:**`, `- ` bullet and `PROOF` forms. A fourth reader of the same line, `sprintbias_currency_block` in `lib.sh` (the grep for `since` and the Python regex for each later task's date), still matched only `**Proof**:`, so a counted variant line lost its date and the currency block ordered tasks by **Created** instead. The breaker caught it; a check that lists every reader of `**Proof**` and fails when one does not use the shared match would have.

In #591 the plan check overlap groups and work's file-collision check read the same **Touching:** paths with one reader (`sprintbias_declared_files`) but compared them two ways: work's `_paths_overlap` holds `lib.sh` against `docs/sprintbias/lib.sh` and a folder against a file inside it, while the Shape block matched paths exactly and showed no overlap. The same change's `all` mode also read the `**Proof**:` line under `### Files changed` as changed files. One reader was shared; the comparison and a section boundary were not.

In #583 `./sprint.sh proof` read the **Tests** field with `sprintbias_meta_value … Tests` only, while promote's `task_tests` falls back to the legacy **Proven by**: a task promote would run read "no command" in proof. The shared writer `sprintbias_add_test_log` matched `## Test log` and `## Completed` with no fence tracking, so a heading quoted in a fenced example in ## Notes took the log line, while every reader skips fenced lines. Two readers of one field, and a writer whose section rule differed from the readers'.

In #592 `plan think` began reading the Shape block's Flags lines as facts and told the agent a flagged `blocked/` member stays as it is, while the helper's own tail on that same line, shared with `plan check` and `plan start`, still read "plan think splits it". A new reader gave the field a meaning its writer's wording contradicted; the breaker caught it, not a check.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ]
- [ ]
- [ ]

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

       **Proof**: 2026-11-16 · <targeted test commands> · pass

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
