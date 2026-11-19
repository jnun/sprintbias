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

- [x] `./sprint.sh proof <id> "<cmd>"` runs `<cmd>` from the repo root; on exit 0 it writes exactly one `**Proof**: YYYY-MM-DD · <cmd> · pass` as the last line of the task's `## Completed`, replacing any earlier Proof line, and opens a column-0 `## Completed` when the file has none (`bash docs/tests/test-proof-command.sh`)
- [x] With no command, it runs the task's **Tests** entries (read through `sprintbias_tests_entries`); with neither, it exits 2 with one line naming both ways to give a command (`bash docs/tests/test-proof-command.sh`)
- [x] Several commands (`proof <id> "a" "b"`) must all pass; the line joins them with `; ` (`bash docs/tests/test-proof-command.sh`)
- [x] A failing command removes any Proof line, adds the command, its exit code and the last 20 lines of output through `sprintbias_add_test_log`, and exits with the command's code (`bash docs/tests/test-proof-command.sh`)
- [x] It works from any folder, by id, on a task in `doing/` or `review/`, and never moves the file; an id in any other folder, or no such id, exits 2 with one line naming where the task is (`bash docs/tests/test-proof-command.sh`)
- [x] `--dry-run` runs nothing and changes no file: it prints the command(s) it would run and the Proof line it would write on a pass, and exits 0 (`bash docs/tests/test-proof-command.sh`)
- [x] After a pass, `sprintbias_has_proof` reads the task as proven and `./sprint.sh status <id>` prints the written line; after a failure it reads unproven, including when the old Proof line sat below a later `## Test log` heading (`bash docs/tests/test-proof-command.sh`)
- [x] `proof` is in `help/_registry`, `help/proof.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md`; `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass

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
- The current `sprintbias_has_proof` stops at the next `##` heading after `## Completed`, while this task removes or replaces a Proof line anywhere after it → #451 widens the reader first (**Depends on**: 451); the writer uses that same rule. (#451 has landed in review/ with proof, so the reader already reads anywhere after `## Completed`.)
- `DOCUMENTATION.md` tells agents to write the Proof line by hand → this task adds `proof` to the manual's command list only; #596 owns rewording the manual's how-to-prove guidance for the four stages.
- `sprintbias_add_test_log` opened a second `## Test log` when the existing one sat below `## Completed` → fixed in place (a shared helper this task's failure path writes through); the fix touches only that function in lib.sh, which #591 also touches.
**Touching:** docs/sprintbias/scripts/proof.sh, sprint.sh, docs/sprintbias/lib.sh (sprintbias_add_test_log only), docs/sprintbias/help/_registry, docs/sprintbias/help/proof.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-proof-command.sh, CHANGELOG.md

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

## Plan Think

- **Verdict:** KEEP — no `scripts/proof.sh`, no `proof` row in `help/_registry`, no `docs/tests/test-proof-command.sh` exist today; the building blocks (`sprintbias_tests_entries`, `sprintbias_add_test_log`) are in lib.sh.


## Completed

**Summary**: `./sprint.sh proof <id> ["<cmd>" …] [--dry-run]` runs a task's targeted tests from the project root and writes, replaces or removes its **Proof** line, logging a failure's tail under `## Test log`.

Tests run: `bash docs/tests/test-proof-command.sh` (54 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (66 scripts; test-crew and test-loop fail only with SPRINTBIAS_FAST=on in the shell, the leak #609 tracks, and pass with it unset; test-manual-lean passes after trimming four Commands comments to keep the manual at 3,900 words).

### Decided
- Decided: the remove/replace step drops every column-0 `**Proof**:`-shaped line after `## Completed` outside fences (dated or not, pass or fail), a superset of the reader's sb_proof match, because the writer must never leave a line any reader might count and one Proof line is the rule.
- Decided: several commands run in order and stop at the first failure, which is the one logged, because the rest cannot turn the result into a pass.
- Decided: commands run with stdin from /dev/null and their output streams to the terminal (tee) as it is captured, because an agent must never hang on a prompt and a person still sees the run.
- Decided: the log tail is indented six spaces (a code block inside the `- ` bullet), not four, and a leading ``` or ~~~ in it is escaped with `\`, because four spaces under a list item reads as paragraph text and an unescaped fence in the log would hide a later Proof line from the readers.
- Decided: a **Tests** entry outside a test root exits 2 naming the roots, the same guard promote applies, because proof must not run a script promote would refuse.
- Decided: `--dry-run` still checks the id, folder and command source and exits 2 on those, because it previews a real run.
- Decided: `sprintbias_add_test_log` now appends to an existing `## Test log` wherever it sits, because it opened a second one above `## Completed` when the log sat below it (found by this task's test).

### Edges found
- Shared helper: `sprintbias_add_test_log` duplicated `## Test log` when the existing section sat below `## Completed` (fixed in lib.sh).
- Output tail: a test that prints a ``` line would have opened a fence in the log (escaped).
- Neighbors: a task with only the legacy **Proven by** field read "no command" in proof while promote runs it (proof.sh now falls back the same way).
- Malformed: output that is not UTF-8 (`printf '\xff'`) made `tr` abort under `set -e`, so a failure exited 1 with no ## Test log entry (tail pipeline runs under LC_ALL=C).
- Neighbors: `sprintbias_add_test_log` took a `## Test log` quoted in a fenced example in ## Notes as the section (now fence-aware, like the readers).

### Rules checked
- Prove each Done when with a test — pass (docs/tests/test-proof-command.sh:37)
- Fix each known bug the change reaches — pass (docs/sprintbias/lib.sh:3054)
- Each test sets up what it needs — pass (docs/tests/test-proof-command.sh:23)
- Edge cases: round trips (forms the docs promise, incl. legacy **Proven by**) — fail, fixed (docs/sprintbias/scripts/proof.sh:49)
- Edge cases: again and after — pass (docs/tests/test-proof-command.sh:166)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/scripts/proof.sh:124)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/lib.sh:3068); failed before, evidence added to #600
- Each Decided: line holds up — pass (docs/sprintbias/scripts/proof.sh:72)

### Files changed
docs/sprintbias/scripts/proof.sh
sprint.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/_registry
docs/sprintbias/help/proof.md
DOCUMENTATION.md
docs/guides/command-matrix.md
docs/tests/test-proof-command.sh
CHANGELOG.md
docs/tasks/backlog/600-write-the-check-for-rule-neighbors-code-that-reads.md

**Breaker**: 9 cases tried · 3 fixed · 0 filed · $1.30

**Proof**: 2026-11-17 · bash docs/tests/test-proof-command.sh · pass
