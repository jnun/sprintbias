# Task 804: ship takes several task ids

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: 801
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

## Problem

The command matrix sets a rule: a command that acts on one task id takes several. `./sprint.sh ship 12 13` closes #12 and silently drops #13, because the argument loop in `docs/sprintbias/scripts/ship.sh` keeps only the first bare number. A person believes both shipped while one still sits in review/.

## Done when (automated)

- [x] `./sprint.sh ship <id> <id>…` signs off each named task, one at a time in **Depends on** order, and prints a result line per id: `bash docs/tests/test-promote.sh`
- [x] One id that fails its sign-off leaves the others' results standing, and the run exits non-zero naming it: `bash docs/tests/test-promote.sh`
- [x] `--accept` and `--reject` still take exactly one id and print their usage line when given two: `bash docs/tests/test-promote.sh`
- [x] The registry, `help/ship.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md` show the several-ids form: `bash docs/tests/test-commands.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Decided: several ids run as one `ship.sh` child per id in turn, the way `chat.sh` runs several ids (its "Several ids" block), because each sign-off's moves then finish before the next starts and the single-id path stays the one tested path.
- Decided: a repeated id runs once and a non-number in an id-first list prints the ids-only usage line, matching `chat`.
- Decided: ids sort by their **Depends on** lines among the named ids (a prerequisite named in the list runs before its dependent; otherwise the order given), because the hold rule would otherwise hold a dependent that ships before its prerequisite in the same run.
- Decided: the run ends with one tally line (signed off, held or failed, per id) and exits non-zero when any id did not reach done/, because a person reading only the last line sees what still sits in review/.
- Decided: `--dry-run` with several ids previews each id in turn, because each child takes the flag as the single-id path does.
- Log the change in `CHANGELOG.md`.

## References

docs/guides/command-matrix.md
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/help/_registry

## Grounding

**Touching:** docs/sprintbias/scripts/ship.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/ship.md, DOCUMENTATION.md, docs/tests/test-promote.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/chat.sh, sprint.sh, docs/tests/test-commands.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (product manual), `docs/guides/command-matrix.md` (surface cross-check), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/guides/command-matrix.md` → **Several ids** (ids only, repeats once, non-number prints the ids-only usage line, each command orders ids by its job); `docs/sprintbias/scripts/chat.sh` → "Several ids" block (the child-per-id pattern)
**Terms:**
- None.
**Conflicts:**
- `docs/guides/command-matrix.md` already shows `ship [id …]` and the `--accept`/`--reject` one-id rule (working tree) while `ship.sh` keeps only the first id → the code follows the matrix; the matrix needs no further edit.

## Questions

**Status: READY**

### Already complete
- `docs/guides/command-matrix.md`: the **Several ids** rule and the `ship [id …]` / `--accept` one-id rows are written.
- `docs/sprintbias/scripts/chat.sh` "Several ids" block: the pattern to copy (ids-only check, repeat dedupe, child per id, tally line).
- Nothing in `ship.sh`: its argument loop (`[0-9]*) [ -z "$ONLY_ID" ] && ONLY_ID=...`) keeps the first number and drops the rest, and `--accept 12 13` closes #12 with no usage line.

### Remaining work
- `ship.sh`: an id-first list of two or more ids runs one `ship.sh` child per id in **Depends on** order, prints a result line per id and a closing tally, exits non-zero naming any id that did not close; a non-number in the list prints the ids-only usage line.
- `ship.sh`: `--accept` or `--reject` with a second id prints its usage line and exits 2.
- `help/_registry` (`ship` syntax to `[id …]`), `help/ship.md` and `DOCUMENTATION.md` (the `ship [id]` line near the command list) show the several-ids form.
- `docs/tests/test-promote.sh`: cases for two ids both closing, a dependent named before its prerequisite, one failing id, a repeated id, a non-number in the list, and `--accept`/`--reject` given two ids.
- One `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `ship` now signs off every id named, one `ship.sh` child per id in **Depends on** order, with a result line per id, one tally line, and a non-zero exit naming any id left out of done/; `--accept`/`--reject` take one id.

Tests run: `bash docs/tests/test-promote.sh` (278 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`; real `./sprint.sh ship 804 abc` and `ship --accept 804 805` print their usage lines (exit 2).

### Decided
- Decided: fixed trimmed help/ship.md from 1151 to 1094 words (shorter several-ids bullet, a new `ship 293 294` usage line, and repeated wording cut from plan:N, the --test-later section, the breaker-jobs note and the exit line), because test-policy caps each help page at 1100 words; the phrases test-promote and test-manual-lean check are unchanged
- Decided: a held id (child exits 0, task still in review/) counts as not done: the tally names it under Held and the run exits 1, because the task says a person reading the last line sees what still sits in review/.
- Decided: usage lines exit 2, matching ship's other argument errors (chat exits 1), because each command keeps its own usage exit code.
- Decided: `--no-break` and the break job count pass to each child; `ship 12 --reject "why"` skips the ids-only check, because the report is a word.
- Decided: plan:N with several ids prints that plan:N stands alone (exit 2), matching the existing plan:N-with-id rule.

### Edges found
- ordering: a dependent named before a prerequisite with no **Proof** line would be held if run in list order (covered by Test S2).

### Files changed
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/ship.md
- DOCUMENTATION.md
- docs/tests/test-promote.sh
- CHANGELOG.md

New tests (docs/tests/test-promote.sh S1–S6) guard: no id dropped and repeats run once (S1), Depends on order (S2), a failure leaves others standing with a non-zero exit (S3), ids-only usage (S4), one-id `--accept`/`--reject` (S5), several-id dry run moves nothing (S6).

**Proof**: 2026-12-07 · bash docs/tests/test-promote.sh; bash docs/tests/test-commands.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
