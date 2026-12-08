# Task 818: GitHub task sync warns on a duplicate task ID and leaves that ID's issue untouched

**Feature**: none
**Created**: 2026-12-07
**Plan**: 57
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

GitHub task sync keys an issue by task ID. When two task files share an ID, the sync step's file list (the awk building `/tmp/fs.tsv` in `.github/workflows/sync-tasks-reusable.yml`) keeps the later folder's file and drops the other without a word. The dropped task never gets an issue and never shows on the board, and the person sees no reason. Sync should say plainly that it met a duplicate, point at the repair, and keep its hands off that ID until the files are fixed.

## Done when (automated)

- [x] A task ID held by two or more files produces one `::warning::` line for that ID, naming every file and `./sprint.sh validate --fix`: `bash docs/tests/test-github-sync.sh`
- [x] That ID's issue gets no create, edit or close for the run, it is not counted as an orphan, and the Projects step sets no card for it; every other task syncs as before: `bash docs/tests/test-github-sync.sh`
- [x] A re-run with the duplicate still present warns once again and writes nothing for that ID: `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- Decided: the duplicate ID leaves `/tmp/fs.tsv` and is also dropped from the orphan list, because an ID missing from the file list would otherwise read as an orphan and close the keeper's issue.
- Decided: warn and skip, never pick a file, because any pick can move the issue and its board card onto the wrong task; `validate --fix` (#817) is the repair.
- Decided: the warning lives in the reusable workflow only, because installed callers reach it at `@main`; `src/.github/workflows/` callers stay as they are.
- Decided: this task stands apart from #817 with no **Depends on**, because the two share no code: sync needs only to see the duplicate, and #817 needs only sync's existing new-ID path.
- Decided: the guide `docs/guides/github-projects-setup.md` gains a Troubleshooting entry for the duplicate warning, because a person who sees the warning looks there for the fix.
- Decided: the warning is plain `::warning::` with no `file=`, because one annotation must name several files.
- Log the change in CHANGELOG.md under `## Unreleased`.

## References

.github/workflows/sync-tasks-reusable.yml
docs/tests/test-github-sync.sh
docs/guides/github-projects-setup.md

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, docs/tests/test-github-sync.sh, docs/guides/github-projects-setup.md, CHANGELOG.md
**Uses:** none
**Sources:** `CONTRIBUTING.md` (repo map: the reusable sync is consumed from main by every install; `src/.github/` callers stay byte-equal to the root copies), `docs/guides/running-tests.md` (how we prove it)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (again and after: a re-run warns again; neighbors: the Projects step and the orphan list read the same `/tmp/fs.tsv`); `docs/sprintbias/guides/build.md` → ## Docs in step (the setup guide's Troubleshooting)
**Terms:**
- None.
**Conflicts:**
- The workflow comment above the file list says "a task id in two folders: the later folder" → that rule is replaced: a duplicate ID is warned and skipped, and the comment says so.
- Two files with one ID in the same folder are also duplicates (the awk keys by ID alone) → the warning covers any two or more files, in one folder or several.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sync-tasks-reusable.yml` "Sync issues with task files" builds `/tmp/fs.tsv` with an awk that keeps the last row per ID and drops the rest silently; the orphan awk and the Projects step both read `/tmp/fs.tsv`.
- `test-github-sync.sh` runs the step against a fake gh (`run_step`, `creates`, `warnings`) but has no duplicate-ID case.

### Remaining work
- In the file-list build, find every ID held by two or more files, print one `::warning::` per ID naming each file and `./sprint.sh validate --fix`, and leave that ID out of `/tmp/fs.tsv`.
- Leave duplicate IDs out of the orphan list too, so no create, edit, close or card write touches that ID's issue.
- Tests in `test-github-sync.sh`: a duplicate pair (and a same-folder pair) warns once per ID with every file named, gets no gh write and no board card, other tasks sync as before, and a re-run warns again and writes nothing for that ID.
- Troubleshooting entry in `docs/guides/github-projects-setup.md`; CHANGELOG bullet under `## Unreleased`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: GitHub task sync now warns once per task ID held by two or more files, naming each file and `./sprint.sh validate --fix`, and leaves that ID's issue and board card untouched; every other task syncs as before.

Tests run: `bash docs/tests/test-github-sync.sh` (142 passed), `bash docs/tests/test-commands.sh`. A mutation check (orphan list without the duplicate IDs) fails the "no write" checks, so the test guards the orphan exclusion.

New tests guard: the file list silently keeping the later folder's file; a dropped duplicate ID reading as an orphan and closing the keeper's issue; the Projects step setting a card for a duplicate ID; a re-run going quiet.

### Decided
- Decided: the file-list awk writes duplicates to `/tmp/dups.tsv` (ID, files) and the orphan awk reads it alongside `/tmp/fs.tsv` by `FILENAME`, because that also covers an all-duplicate tree where `fs.tsv` is empty (an `NR == FNR` test would then treat the issue list as the file list).
- Decided: one warning text, "Task N is held by more than one file (a, b), so its issue and board card were left as they are. Run ./sprint.sh validate --fix to give each file its own ID.", listing files in folder order, because the person needs the IDs, the files and the fix in one line.
- Decided: the "Task files: N" count leaves duplicates out, because it counts what the run syncs.

### Edges found
- neighbors: two files with one ID in the same folder are a duplicate too (covered: task 20 in backlog/).
- again: a re-run with the duplicate still present warns again and writes nothing (covered).
- neighbors: the Projects step reads `/tmp/fs.tsv`, so a duplicate ID gets no card even when its issue sits on the board in the wrong column (covered).

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-github-sync.sh
- docs/guides/github-projects-setup.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 8 cases tried · polish

**Polished**: 2026-12-07 · 2 fixed · 0 filed
