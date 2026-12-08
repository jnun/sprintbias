# Task 820: validate checks done/ tasks only for duplicate IDs

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

## Problem

`./sprint.sh validate` spends most of its time re-checking finished work. On a 476-task project it takes 16.3s; with `done/` moved aside it takes 4.7s, because the per-file checks (title line, id-list fields, the **Tests** check) run on all 402 finished tasks. Finished tasks change rarely and no runtime reads their fields, so the cost grows with every task a project closes and buys nothing. A done/ task still needs one guarantee: its ID stays unique.

## Done when (automated)

- [x] Plain `validate` and `validate --fix` give a `done/` task the ID-uniqueness check only; every other stage keeps every check: `bash docs/tests/test-validate-tasks.sh`
- [x] A duplicate ID between a `done/` task and an open task is still reported and repaired: `bash docs/tests/test-validate-tasks.sh`
- [x] A `done/` task with a wrong title line, a malformed **Depends on** token and a missing **Tests** script draws no line from `validate`, and the same file in `review/` draws all three: `bash docs/tests/test-validate-tasks.sh`
- [x] On a generated 200-task project with 160 in `done/`, `validate` takes under 60% of the time it takes with the same 160 tasks moved to `review/` (both timed in one test run): `bash docs/tests/test-validate-tasks.sh`

## Signoff (human)


## Notes

- Measured by the 2026-12-07 efficiency review: 16.3s → 4.7s with done/ aside; the **Tests** check alone was about 4.6s.
- Decided: a hand-broken done/ file goes unflagged, because nothing reads a finished task's fields and the ID check still guards the one thing other work depends on.
- Update `help/validate.md` in one line.
- Decided: a `done/` file still needs a numeric filename ID and still counts in the summary's Total files, because the uniqueness check reads that ID and the total should match the files on disk.
- Decided: the per-file proof is the structural check (no line for a broken `done/` file) and the timing is a relative ratio inside one run on 200 tasks, because an absolute time or a 500-task fixture turns red on a busy machine and slows the suite.

## References

docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/help/validate.md

## Grounding

**Touching:** docs/sprintbias/scripts/validate-tasks.sh, docs/tests/test-validate-tasks.sh, docs/sprintbias/help/validate.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh

**Sources:** `docs/sprintbias/help/validate.md` (what validate checks, per the command catalog), `docs/guides/running-tests.md` (unit-script contract for the timing case), `DOCUMENTATION.md` (one-line validate summary; stays true)
**Standards:** `docs/sprintbias/guides/doc-style.md` → the help-page line; `docs/sprintbias/guides/test.md` → ## Edge cases for the done/-vs-review/ pair. None other — no design calls.
**Terms:**
- None.
**Conflicts:**
- `help/validate.md` says the default path checks title ID, dependency tokens and **Tests** on every task → the work adds one line saying a `done/` task gets the duplicate-ID check only.
- The duplicate repair's mention scan (`repair_duplicates`) reads every task, `done/` included → it stays as is: it runs only when duplicates exist and guards the ID itself.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `validate_task` in `validate-tasks.sh` runs the title, duplicate, Depends on / Dependents and (review/ only) structure checks on every collected file, `done/` included.
- The **Tests**-field loop (`check_tests_field` over `TASK_FILES`) also runs on every `done/` file.
- `index_tasks` already indexes all stages for duplicates, and the Plan drift check already skips `done/`; both stay as they are.

### Remaining work
- In `validate_task`, give a `done/` file the numeric-ID and duplicate-ID checks only (still counted in Total files).
- Skip `done/` files in the **Tests**-field loop.
- Keep `--fix` duplicate renumbering across `done/` and open tasks unchanged.
- Tests in `test-validate-tasks.sh`: the broken-file pair (`done/` silent, `review/` three lines), a done/-vs-open duplicate reported and repaired, and the 200-task relative timing case.
- One line in `help/validate.md`; a `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `validate` now gives a `done/` task the numeric and duplicate-ID checks only (no title, Depends on / Dependents or **Tests** check); every other folder keeps every check. Ran `bash docs/tests/test-validate-tasks.sh` (196 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, and `./sprint.sh validate` on this repo (484 files valid).

### Decided
- Decided: `validate_task` sets one `open` flag from the path and wraps the title and id-list checks in it, and the **Tests** loop skips `done/`, because one path test in each place is the smallest change and leaves the duplicate check and its `--fix` repair untouched.
- Decided: `repair_duplicates` still reads and rewrites a `done/` copy as before, because it runs only when duplicates exist and guards the ID itself.
- Decided: the timing case compares two runs in one test with bash's `time` (`TIMEFORMAT=%R`), because it works on bash 3.2 and a ratio holds on a busy machine.
- Decided (polish): help/validate.md says "A `done/` task gets only the ID checks.", because the help pages sit at their 11000-word cap.

### Tests added
- `done/` broken file silent, the same file in `review/` draws the title, Depends on and Tests lines — guards validate re-checking finished tasks' fields.
- `done/` vs `backlog/` duplicate reported on both files and renumbered by `--fix` (done/ keeps the ID) — guards the skip dropping the uniqueness check.
- 160 `done/` of 200 tasks under 60% of the same in `review/` (measured 1.5s vs 5.0s; the previous script measured 4.4s vs 6.0s, 74%, so it fails there) — guards per-file checks creeping back onto `done/`.

### Edges found
- Counting: a `done/` file still counts in Total files and Valid files, so totals match the files on disk.
- Folder pair: the same broken file reads clean in `done/` and fails in `review/`.

### Files changed
- docs/sprintbias/scripts/validate-tasks.sh
- docs/tests/test-validate-tasks.sh
- docs/sprintbias/help/validate.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-validate-tasks.sh · pass

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed
