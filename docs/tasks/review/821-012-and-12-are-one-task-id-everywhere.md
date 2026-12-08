# Task 821: 012 and 12 are one task ID everywhere

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: 817, 818, 822
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh, docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

`012-x.md` and `12-y.md` are one task ID to a person and two to the tools. `validate` reports them as unique (`index_tasks` compares the filename prefixes as text), `sprintbias_task_path 12` quietly picks one, and GitHub sync tags them as two issues (the workflow's `grep -oE '^[0-9]+'`). The duplicate repair never sees the collision, so the two tasks keep fighting over one number.

## Done when (automated)

- [x] `validate` reports `012-x.md` and `12-y.md` as one duplicate ID 12, in one folder or in two, and `validate --fix` repairs it like any other duplicate (one file keeps 12, the other gets a fresh ID): `bash docs/tests/test-validate-tasks.sh`
- [x] `sprintbias_task_path 12` and `sprintbias_task_path 012` both find `012-x.md`, with the task index built and without it: `bash docs/tests/test-validate-tasks.sh`
- [x] With `012-x.md` and `12-y.md` both on disk, `sprintbias_task_path 12` returns no path and prints one line naming both files and `./sprint.sh validate --fix`: `bash docs/tests/test-validate-tasks.sh`
- [x] GitHub sync reads `012-x.md` as task 12: its issue tag and title use 12, an issue tagged 12 is its issue (not an orphan), and `012-x.md` beside `12-y.md` gets the one duplicate warning for 12: `bash docs/tests/test-github-sync.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Uses the id helper from #822 in `index_tasks`, `sprintbias_task_index_build` and `_sprintbias_locate`; the workflow is plain bash outside lib.sh, so it strips the zeros as text in the line that reads the filename id.
- Decided: a lookup that meets two files for one id returns no path, because acting on the wrong one of two tasks is worse than stopping, and `validate --fix` is the one-step repair the line names.
- Found by the 2026-12-07 antifragility review (proved with a scratch project).
- Today `index_tasks` keys the index by the raw prefix (`task_id`), `sprintbias_task_index_build` and `_sprintbias_idx_has` skip a padded prefix (`^([1-9][0-9]{0,17}|0)$`), `_sprintbias_locate_scan` globs `ID-*.md` only, and the workflow's file listing keeps `012` as text.
- The scan fallback can glob `docs/tasks/<stage>/[0-9]*-*.md` filtered by the normalized id, or `ID-*.md` plus `0*ID-*.md` filtered the same way (`0*` alone also matches `0x12-`); the worker picks the cheaper one that stays one glob pass per stage.
- Decided: the lookup compares ids in the #822 helper's normalized form, so `12` and `012` reach the same file, because #822 already makes `012` find `012-x.md` as typed and this task widens that to every spelling of the id.
- Decided: `validate --fix` keeps its existing keeper rules for a padded twin, because a padded name is one more way two files claim one ID and the repair already decides which copy keeps it.
- Decided: depends on #817 and #818 as well as #822, because plan 58 starts after those two land and this task reshapes the duplicate repair and the sync duplicate warning they wrote.

## References

docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/lib.sh
.github/workflows/sync-tasks-reusable.yml

## Grounding

**Touching:** docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/lib.sh, .github/workflows/sync-tasks-reusable.yml, docs/tests/test-validate-tasks.sh, docs/tests/test-github-sync.sh
**Uses:** docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/tests/test-promote.sh

**Sources:** `docs/sprintbias/lib.sh` (shared helpers: task index, lookup, the #822 id helper), `docs/sprintbias/scripts/validate-tasks.sh` (validate and the duplicate repair), `.github/workflows/sync-tasks-reusable.yml` (task↔issue sync, CI per the map's Environments), `docs/guides/running-tests.md` (test ladder)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- #822's Notes keep the file lookup "as typed so `012-x.md` resolves"; this task wants `12` to find `012-x.md` too → the lookup matches on the normalized id, which keeps #822's case working and adds this one.
- #820 (validate checks done/ only for duplicate IDs) and #823 (one id-list parser) also change `validate-tasks.sh` → they run in sequence by Touching; this task changes the key the index and duplicate list use, whichever lands first.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `index_tasks` (validate-tasks.sh) indexes the raw prefix, so `012` and `12` stay two IDs and `DUP_IDS` misses them.
- `sprintbias_task_index_build`, `_sprintbias_idx_has` and `_sprintbias_locate` (lib.sh) skip a zero-padded prefix; `_sprintbias_locate_scan` globs `ID-*.md`, so `sprintbias_task_path 12` misses `012-x.md` and there is no two-file check.
- The workflow's file listing (`grep -oE '^[0-9]+'`) keeps `012`, so `012-x.md` and `12-y.md` sync as two tasks; `test-validate-tasks.sh` and `test-github-sync.sh` hold no padded-id case.

### Remaining work
- Key the validate index and duplicate list by the normalized id, so `--fix` sees and repairs a padded twin.
- Index and look up tasks by the normalized id in lib.sh; on two files for one id return no path and print the one-line `validate --fix` hint.
- Strip leading zeros as text in the workflow's file-listing line.
- Add the padded-id cases to `test-validate-tasks.sh` and `test-github-sync.sh`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `012-x.md` and `12-y.md` are one task ID 12 in validate and its duplicate repair, in the lib.sh task index and lookup (which refuses an id spelled two ways with one line naming both files and `./sprint.sh validate --fix`), and in GitHub task sync.

Tests run: `bash docs/tests/test-validate-tasks.sh` (170 passed), `bash docs/tests/test-github-sync.sh` (153 passed); neighbors for the lookup change: `test-plan-board.sh`, `test-promote.sh`, `test-lib-unused.sh`, `test-sync.sh`, `test-work-parallel.sh`, `test-commands.sh`, `test-docs.sh`. The new validate and lookup cases fail against `src/` (the last release) and pass now.

New tests guard: validate reading a padded twin as unique (one folder and two), `--fix` leaving the padded prefix behind the new id (`41-012-x.md`), the lookup missing `012-x.md` by `12` (and `12-x` by `012`) with and without the index, the lookup quietly picking one of two spellings, a longer id or suffix (`112`, `2`) matching `012-x.md`, and sync filing `012-x.md` as task 012, orphaning an issue tagged 12 (or 013), or syncing `012-x.md` and `12-y.md` as two tasks.

### Decided
- Decided: fixed shortened help/validate.md's 012 note and done/ line, and help/sync.md's default-branch lines,, because the help pages went over their 11000-word cap (11013)
- Decided: fixed trimmed the task_index_build, _sprintbias_locate and _sprintbias_locate_scan comments to three lines, because test-policy caps lib.sh comment blocks at three (suite failure lib.sh:1877)
- Decided: the lookup refuses an id spelled two ways (`012-x.md` and `12-y.md`) and keeps the first-folder-wins rule for a same-name twin (`805-twin.md` in backlog/ and done/), because `test-plan-board.sh` locks that precedence and validate already reports such twins; the padded case is the one the tools could not see before.
- Decided: the lookup scan reads every lifecycle folder with one glob each (`*ID-*.md`, filtered to a prefix that is ID with zeros or none) instead of stopping at the first hit, because seeing a second spelling needs every folder; the per-run index keeps hot loops off this path.
- Decided: the index records a split id in `SPRINTBIAS_IDX_SPLIT` and sends its lookups to the live scan, so a repair made after the build reads at once and the message names real files.
- Decided: the "two files" line goes to stderr from `_sprintbias_locate`, so every caller (ship, work, stage reads) says why it found nothing, worded like the plan board's "Plan id N is on more than one file".
- Decided: validate's title check compares ids in normalized form, so `012-x.md` titled `# Task 12:` is clean and `--fix` writes the canonical id into a title.
- Decided: the open-fix pairs (`SPRINTBIAS_IDX_FIX_PAIRS`) keep the raw file prefix, because they must match the live scan that `test-plan-board.sh` compares them with.
- Decided: GitHub sync also strips leading zeros from an issue's tag (`<!-- SprintBias-task-id: 013 -->`), so an issue an older sync tagged with a padded id stays its task's issue instead of an orphan.
- Decided: the duplicate repair builds the new name from everything after the first dash, so `012-x.md` becomes `41-x.md`, like `12-y.md` becomes `41-y.md`.
- Decided (polish): the comments on `sprintbias_task_index_build`, `_sprintbias_locate` and `_sprintbias_locate_scan` fit in three lines each, and help/validate.md says `(012 counts as 12)`, because test-policy caps lib.sh comment blocks at three lines and the help pages at 11000 words.

### Edges found
- Padded twin: `012-x.md` and `12-y.md` in one folder or two (validate, lookup, sync).
- Lookup glob over-match: `*12-*.md` also matches `112-…` and `5-fix-12-…`; the prefix filter rejects both.
- Stale padded tag: an issue tagged `013` from an earlier sync.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/help/validate.md
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-validate-tasks.sh
- docs/tests/test-github-sync.sh
- CHANGELOG.md

### Overlaps
- #820 and #823 also change `validate-tasks.sh`; this task changed the index key (`index_tasks`), the title-id compare, the repair's destination name and one `10#` in the reference scan; `dup_norm`'s `10#` stays for #823.
- `.github/workflows/sync-tasks-reusable.yml` has no `src/` copy; it is edited in place at the repo root.

**Proof**: 2026-12-07 · bash docs/tests/test-validate-tasks.sh && bash docs/tests/test-github-sync.sh · pass

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed
