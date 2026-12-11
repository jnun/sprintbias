# Task 851: sprint.sh --version prints the installed version

**Feature**: none
**Created**: 2026-12-10
**Plan**: 63
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-sprint.sh, bash docs/tests/test-status-feedback.sh, bash docs/tests/test-commands.sh
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

`./sprint.sh --version` prints "Unknown option". The installed version lives only in `docs/sprintbias.state`, so a person or agent checking which release a project runs, before an update or in a bug report, has to know that file.

## Done when (automated)

- [x] `./sprint.sh --version` and `./sprint.sh version` print `SprintBias <version>` from docs/sprintbias.state and exit 0; `bash docs/tests/test-sprint.sh`.
- [x] The `status` header names the version (`=== Project Status === (SprintBias 0.0.169)`); `bash docs/tests/test-status-feedback.sh`.
- [x] With no `VERSION=` line (or no state file), `./sprint.sh version` prints `SprintBias unknown` and exits 0, and the status header drops the version; `bash docs/tests/test-sprint.sh`.
- [x] `help` lists `version` through `help/_registry`, with its `help/version.md` page, a `DOCUMENTATION.md` row and a `docs/guides/command-matrix.md` row; `bash docs/tests/test-commands.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Consequence: people can run `./sprint.sh version` (or `--version`) and see the version in the `status` header, was none, because checking the installed release before an update or in a bug report should take one command.
- Decided: the version comes from `docs/sprintbias.state` (`VERSION=`), because `setup.sh` writes it there at every install and update; `src/VERSION` exists only in the framework's own repo.
- Decided: `--version` is caught in the global-flag loop in `sprint.sh` before the `-*` "Unknown option" arm, and dispatches like `version`; `version` routes to a small `cmd_version` so `test-commands.sh` sees the arm.
- Decided: a missing version prints `SprintBias unknown` and exits 0, because a bug report still wants the line, and the command reads nothing else that can fail.
- Decided: `version` sits in the `look` group of `help/_registry`.

## References

sprint.sh
docs/sprintbias/help/_registry
docs/sprintbias.state

## Grounding

**Touching:** sprint.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/version.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-sprint.sh, docs/tests/test-status-feedback.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/test-commands.sh, docs/tests/test-docs.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surface cross-check), `DOCUMENTATION.md` (manual), `CONTRIBUTING.md` (change steps: a new command updates registry, help page, manual and matrix)
**Standards:** `CONTRIBUTING.md` → ## Making a change, step 3 (a user-facing command keeps all four surfaces in step); `CLAUDE.md` → ## Guiding principles (common language: `version` is the word every CLI uses).
**Terms:**
- **version** — None.
**Conflicts:**
- This repo's own `docs/sprintbias.state` holds `VERSION=0.0.3` while `src/VERSION` is 0.0.169, because setup.sh never installs into its own source repo → the command reads the state file as written; tests use their own fixture state (`VERSION=2.2.0` in test-sprint.sh), and the stale dev value stays dev-only.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprint.sh` global-flag loop sends `--version` to the `-*` arm ("Unknown option"); the dispatch `case "$CMD"` has no `version` arm.
- `cmd_status` prints a bare `=== Project Status ===` header.
- `help/_registry` has no `version` row; no `help/version.md`.

### Remaining work
- Add `cmd_version` in `sprint.sh` reading `VERSION=` from `docs/sprintbias.state`; route `version` and `--version` to it.
- Append `(SprintBias <version>)` to the `status` header when a version is known.
- Add the `version` row to `help/_registry` (look group), `help/version.md`, the `DOCUMENTATION.md` and `command-matrix.md` rows, and a `### Added` CHANGELOG bullet.
- Extend `test-sprint.sh` (both spellings, missing version) and `test-status-feedback.sh` (header).

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh version` and `--version` print `SprintBias <version>` from `docs/sprintbias.state` (`unknown` when absent), and the `status` header names it. Tests run: `bash docs/tests/test-sprint.sh`, `bash docs/tests/test-status-feedback.sh`, `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`.

### Decided
- Decided: fixed `./sprint.sh --version --help` printed "Unknown command: --version" and exited 1; sprint.sh now maps --version to version once after reading the command and drops the separate --version arm, because the --help intercept looked up a help page named "--version"
- Consequence: people can run `./sprint.sh version` (or `--version`) and see the version in the `status` header, was none, because checking the installed release before an update or in a bug report should take one command.
- Decided: one `installed_version` helper in `sprint.sh` feeds both `cmd_version` and the `status` header, because the two must read the same line the same way; it strips quotes and a CR so a hand-edited state file still reads.
- Decided: `sprint.sh` maps `--version` to `version` once, right after reading the command, because `--version --help` passed `--version` to the help lookup and printed "Unknown command"; one `version)` arm now serves both spellings, and a global flag before it (`-c --version`) still works.

### Tests added
- `test-sprint.sh` Test 19 guards: both spellings (and after a global flag, and `--version --help` opening the version page) print the state's version and exit 0; the status header names it; with no `VERSION=` line or no state file, `SprintBias unknown`, exit 0, and a bare header.
- `test-status-feedback.sh` "the header names the installed version" guards the header with and without a state file.

### Edges found
- Input: a global flag before `--version` (`-c --version`) — the flag loop now leaves `--version` for dispatch instead of "Unknown option"; covered.

### Files changed
- sprint.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/version.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-sprint.sh
- docs/tests/test-status-feedback.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-sprint.sh; bash docs/tests/test-status-feedback.sh; bash docs/tests/test-commands.sh · pass

**Breaker**: 19 cases tried · polish

**Polished**: 2026-12-11 · 6 fixed · 2 filed
