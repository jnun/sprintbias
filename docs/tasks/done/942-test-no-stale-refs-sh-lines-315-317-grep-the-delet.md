# Task 942: The stale-refs check reads only files that exist, and fails on one that is gone

**Feature**: none
**Created**: 2026-12-13
**Plan**: 73
**From plan**: 72
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

The "not started" check in `docs/tests/test-no-stale-refs.sh` greps a fixed file list that still names `docs/sprintbias/help/promote.md`, `docs/sprintbias/scripts/promote.sh` and `docs/sprintbias/scripts/edges.sh`, all gone (promote became ship). Every run prints three `grep: … No such file or directory` lines, and the check has silently stopped reading the files that replaced them. A file list that names a deleted file should say so plainly, so the next rename is caught the day it happens. Found by #928.

## Done when (automated)

- [x] Goal (the stale-refs check reads only files that exist): the "not started" check's file list names `help/ship.md`, `scripts/ship.sh` and `scripts/signoff-lib.sh` in place of the promote and edges files, and a run prints no `No such file or directory` line. `bash docs/tests/test-no-stale-refs.sh`
- [x] Goal and antifragile (a rename is caught the day it happens): a file in that list that does not exist fails the check with one line naming the file and saying to update the list. A fixture case points the list at a missing file and sees that line. `bash docs/tests/test-no-stale-refs.sh`

## Signoff (human)

## Notes

- Checked 2026-12-14: grepping the three replacement files for "not started" finds nothing, so the swap adds no failure.
- Decided: a missing file fails the check, because a check that skips a missing file stops protecting it without a word.
- Decided: the fixture follows the `polish_hits` shape already in this script (a helper takes the file list; the fixture calls it inside a `mktemp -d` folder with one name that does not exist), because one way to fixture a check keeps the script readable.
- Decided: only the "not started" list changes; the `[ -f ] &&` filters on `FILES`, `PLAN_WORD_FILES` and `DEMO_FILES` stay, because those lists come from git or globs, so every name they hold exists by construction.

## References

docs/tests/test-no-stale-refs.sh (lines 312-326, the "not started" check; lines 420-430, the `polish_hits` fixture to copy)
docs/guides/running-tests.md (## Unit Script Contract)
docs/sprintbias/guides/test.md (## Proving work, ## Edge cases)

## Grounding

**Touching:** docs/tests/test-no-stale-refs.sh
**Uses:** none
**Sources:** `docs/guides/running-tests.md` (unit-script contract: counters, sandbox, Bash 3.2), `docs/project.md` (tests live as test-*.sh in `docs/tests/`)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract (fixture in a `mktemp -d` sandbox with trap cleanup, PASS/FAIL counters, Bash 3.2 safe)
**Terms:**
- None.
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/help/ship.md`, `docs/sprintbias/scripts/ship.sh` and `docs/sprintbias/scripts/signoff-lib.sh` exist and hold no "not started" line, so the swap adds no failure (checked 2026-12-14).
- Today `bash docs/tests/test-no-stale-refs.sh` passes 40/40 but prints three `grep: … No such file or directory` lines for `help/promote.md`, `scripts/promote.sh` and `scripts/edges.sh` (lines 315 and 317).

### Remaining work
- Swap `promote` → `ship` in the help brace list, and `promote` and `edges` → `ship` and `signoff-lib` in the scripts brace list.
- Before the grep, check each named file exists. A missing one fails the check with one line naming the file and saying to update the list.
- Add a fixture in a `mktemp -d` folder, as `polish_hits` does: point the list at a missing file and see that FAIL line.
- Run `bash docs/tests/test-no-stale-refs.sh`: it passes and prints no `No such file or directory` line. Under `/bin/bash`, it stays Bash 3.2 safe.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The "not started" check in `test-no-stale-refs.sh` now greps `help/ship.md`, `scripts/ship.sh` and `scripts/signoff-lib.sh` in place of the deleted promote and edges files, and fails with one line naming any listed file that is gone.

### Decided
- Decided: the check moves into a `not_started_hits` helper that takes the file list, because the fixture then calls the same code the live check runs (the `polish_hits` shape).
- Decided: a missing file reports only the missing-name lines and skips the grep, because the list must be fixed first and one plain line per missing file is the whole message.

### Checks run
- `bash docs/tests/test-no-stale-refs.sh`: 41 passed, 0 failed; `grep -c 'No such file'` on its output is 0.
- `/bin/bash docs/tests/test-no-stale-refs.sh` (Bash 3.2): 41 passed, 0 failed.

### Tests added
- "a \"not started\" list naming a missing file fails with one line naming it": guards that a deleted or renamed file in the list fails by name instead of grep skipping it with a stderr line. Removing the existence check makes it fail (grep's stderr line differs from the wanted line).

### Edges found
- rename: a fixed file list outlives a rename; grep skips the missing file and the check passes on less than it claims.

### Files changed
- docs/tests/test-no-stale-refs.sh

### Rules checked
- Fast check that fails when the behavior breaks (test.md ## Proving work) — pass (docs/tests/test-no-stale-refs.sh:339; with the existence check removed the fixture fails on grep's stderr line)
- Unit script contract: Bash 3.2, PASS/FAIL counters, `mktemp -d` fixture (running-tests.md ## Unit Script Contract) — pass (docs/tests/test-no-stale-refs.sh:341; 41/41 under /bin/bash; the fixture removes its folder on the next line instead of with a trap, the same as the `polish_hits` fixture, and nothing between those lines can exit the script)
- Edge cases: empty, one, many, malformed; neighbors (test.md ## Edge cases) — pass (docs/tests/test-no-stale-refs.sh:316; one/two missing names, a directory, a broken symlink, a name with a space, a real hit and the `planned, not started` filter all behave)

**Breaker**: 10 cases tried · 0 fixed · 0 filed · $0.36

**Proof**: 2026-12-14 · bash docs/tests/test-no-stale-refs.sh · pass
