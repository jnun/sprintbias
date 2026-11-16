# Task 583: ./sprint.sh proof runs a task's targeted tests and writes its Proof line

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 451, 558
**Dependents**: 584, 585
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-command.sh
**Refined**: 0
**Reworked**: 0

## Problem

Agents write the **Proof**: line by hand, so its date, wording and placement vary, and a task with passing tests can still read unproven. A command that runs the tests and writes the line itself removes that whole class of mistake, and it lets the runner, crew members and people prove a task in the same way.

## Done when (automated)

- [ ] `./sprint.sh proof <id> "<cmd>"` runs `<cmd>` from the repo root; on exit 0 it writes exactly one `**Proof**: YYYY-MM-DD · <cmd> · pass` as the last line of the task's `## Completed`, replacing any earlier Proof line, and opens a column-0 `## Completed` when the file has none (`bash docs/tests/test-proof-command.sh`)
- [ ] With no command, it runs the task's **Tests** entries (read through `sprintbias_tests_entries`); with neither, it exits 2 with one line naming both ways to give a command (`bash docs/tests/test-proof-command.sh`)
- [ ] Several commands (`proof <id> "a" "b"`) must all pass; the line joins them with `; ` (`bash docs/tests/test-proof-command.sh`)
- [ ] A failing command removes any Proof line, adds the command, its exit code and the last 20 lines of output through `sprintbias_add_test_log`, and exits with the command's code (`bash docs/tests/test-proof-command.sh`)
- [ ] It works from any folder, by id, on a task in `doing/` or `review/`, and never moves the file; an id in any other folder, or no such id, exits 2 with one line naming where the task is (`bash docs/tests/test-proof-command.sh`)
- [ ] `--dry-run` runs nothing and changes no file: it prints the command(s) it would run and the Proof line it would write on a pass, and exits 0 (`bash docs/tests/test-proof-command.sh`)
- [ ] After a pass, `sprintbias_has_proof` reads the task as proven and `./sprint.sh status <id>` prints the written line; after a failure it reads unproven, including when the old Proof line sat below a later `## Test log` heading (`bash docs/tests/test-proof-command.sh`)
- [ ] `proof` is in `help/_registry`, `help/proof.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md`; `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass

## Signoff (human)

None — a machine proves everything.

## Notes

- Consequence: people and agents gain `./sprint.sh proof <id> ["<cmd>" …] [--dry-run]`, the one writer of a task's **Proof**: line, was a hand-written line, because a script writes the date, wording and placement the readers count (the manual's **landed** term keeps its meaning).
- Decided: the command is named `proof`, the same word as the field it writes.
- Decided: `--dry-run` is in scope (prints the commands and the line, runs nothing), because it is cheap and lets an agent check its work before it writes.
- Decided: the command runs as a script under `docs/sprintbias/scripts/` (`proof.sh`, dispatched through `run_script` like `status <id>`), and it sits in the `work` group of `_registry` beside `promote`, because it proves work and matches how `status <id>` and `promote` are wired.
- Decided: with no command given, each **Tests** check runs as `sprintbias_test_cmd PATH` plus its arguments, the same way promote and the fix-task proof line build it (`lib.sh` near `proofcmd`), and the Proof line names those commands; a **Tests** value with only prose (no check) counts as "neither" and exits 2.
- Decided: "replacing any earlier Proof line" and "removes any Proof line" use the reader's rule from #451 (any Proof line after the column-0 `## Completed`, outside fences), so the writer never leaves a line the readers would still count; Proof-shaped text in hint comments or fences stays untouched.
- Decided: the Proof line goes last in `## Completed`, meaning just before the next column-0 `##` heading after it, or at end of file, because that is where the template hint shows it and where #451's reader finds it.
- Decided: a command's exit code is passed through on failure; 2 is kept for usage errors (no command, unknown id, wrong folder), because callers (#584) need to tell "tests failed" from "could not run".
- Decided: the test log line reads `- YYYY-MM-DD · proof failed: <cmd> · exit N` followed by the last 20 output lines indented as a code block under it, written through `sprintbias_add_test_log`, because the log stays readable and a fenced block cannot be mistaken for a Proof line.
- #558 (in review/) already teaches `sprintbias_tests_entries` whole entries with arguments and project test roots; build on it, not around it.
- When `SPRINTBIAS_SLOT` is set (#590), it passes through to the command unchanged (plain environment inheritance; no code needed beyond not clearing it).
- #451 (in next/) widens `sprintbias_has_proof`; build the remove/replace step on its shared match so reader and writer agree.

## References

docs/sprintbias/lib.sh (sprintbias_tests_entries, sprintbias_test_cmd, sprintbias_add_test_log, sprintbias_has_proof)
docs/sprintbias/help/_registry
sprint.sh
docs/sprintbias/scripts/status-task.sh (prints the counted Proof line)
docs/sprintbias/help/promote.md (help page shape to follow)
docs/guides/command-matrix.md
docs/tests/test-proof-loop.sh (proof-line fixtures to reuse)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; a new command adds a row), `docs/guides/command-matrix.md` (command surfaces cross-checked), `DOCUMENTATION.md` (manual: the Proof line format and the **landed** term), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (## Human-owned actions)
**Standards:** `CONTRIBUTING.md` → ## Making a change, step 3, for the four command surfaces a new command keeps in step; `docs/sprintbias/guides/test.md` → ## Edge cases, for no command / one / many / failing / wrong folder; `docs/sprintbias/guides/doc-style.md`, for `help/proof.md`.
**Terms:**
- **landed** — in `review/` with a proof line; its dependents may start.
**Conflicts:**
- The current `sprintbias_has_proof` stops at the next `##` heading after `## Completed`, while this task removes or replaces a Proof line anywhere after it → #451 widens the reader first (**Depends on**: 451); the writer uses that same rule.
- `DOCUMENTATION.md` tells agents to write the Proof line by hand → this task adds `proof` to the manual's command list only; #596 owns rewording the manual's how-to-prove guidance for the four stages.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- No `proof` row in `docs/sprintbias/help/_registry`, no `proof)` case in `sprint.sh`'s dispatch, no `help/proof.md`, no `scripts/proof.sh`, no `docs/tests/test-proof-command.sh`.
- Building blocks exist: `sprintbias_tests_entries` (lib.sh ~1546, whole entries with arguments, from #558, landed in review/ with proof), `sprintbias_test_cmd` (~1579), `sprintbias_add_test_log` (~3024), `sprintbias_has_proof` (~2923, not yet widened; #451 is in next/).

### Remaining work
- `scripts/proof.sh` plus the `proof)` dispatch: run the given commands or the **Tests** checks from the repo root, write or remove the Proof line, log failures, pass the exit code through, `--dry-run`.
- `docs/tests/test-proof-command.sh` covering every Done when case above.
- `help/_registry` row, `help/proof.md`, the `DOCUMENTATION.md` command list and `docs/guides/command-matrix.md`; `validate --commands` and `--docs` green.
- A `### Added` bullet under `## Unreleased` in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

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
