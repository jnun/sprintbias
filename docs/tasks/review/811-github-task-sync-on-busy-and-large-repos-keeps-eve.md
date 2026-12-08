# Task 811: GitHub task sync keeps every board card in its task's column

**Feature**: none
**Created**: 2026-12-07
**Plan**: 56
**From plan**: 55
**Depends on**: 815
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

The Project board drifts from the task files, and the run still reports success.
- The GitHub Projects integration step in `.github/workflows/sync-tasks-reusable.yml` sets Status only for the files one push changed, so an issue Reconcile creates or moves never gets a card, and a missed run leaves its card in the old column.
- It matches Status options case-sensitively (`select(.name == $n)`), so a default board's `Done` column fails for `done/` tasks, while the label workflow and `docs/guides/github-projects-setup.md` treat case as equal.

## Done when (automated)

- [x] Every run brings every task's board card to its folder's Status, and sets only the cards whose Status differs: `bash docs/tests/test-github-sync.sh`
- [x] Every issue Reconcile creates or moves gets its board card in the same run: `bash docs/tests/test-github-sync.sh`
- [x] Status options match the folder name regardless of letter case (`Done` serves `done/`): `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- Decided: the Projects step reads the board's items once (paginated) and writes only differing Status values, because converging on every run costs reads, not writes, and keeps a busy board inside GitHub's limits.
- Decided: matching lowercases both sides, because folder names are lowercase and board columns are often title case.
- Decided: a task whose issue is missing from the board gets added (`addProjectV2ItemById`) and set; a card already in the right column gets no write, because the item listing tells the step both facts in one read.
- Decided: the step loops over every task file in `STATUS_FOLDERS` instead of `/tmp/task_files.txt`, because #815 deletes the changed-files path and the board converges the same way the issues do.
- Decided: the setup guide's line that the Projects step needs "the exact lowercase folder name" changes to say both workflows match case-insensitively, because the doc must match the code it describes.

## References

.github/workflows/sync-tasks-reusable.yml
docs/guides/github-projects-setup.md

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, docs/tests/test-github-sync.sh, docs/guides/github-projects-setup.md
**Uses:** .github/workflows/sync-tasks-to-issues.yml (the caller that passes `project_number` and `GH_PROJECT_TOKEN`), .github/workflows/sync-status-to-label-reusable.yml (its `tolower` option match is the rule this step follows)
**Sources:** `.github/workflows/` (task↔issue and label↔status sync), `docs/tests/` (the bash suite with a fake `gh`)
**Standards:** `docs/guides/github-projects-setup.md` → Status options (option names are the folder names); `docs/sprintbias/guides/test.md` → Edge cases (re-runs, empty board, title-case options)
**Terms:**
- None.
**Conflicts:**
- `docs/guides/github-projects-setup.md` says the task sync sets a column only for the exact lowercase option name, while the label workflow matches case-insensitively → the task sync follows the label workflow and the guide is updated in this task.
- #815 rewrites the same step's input (`/tmp/task_files.txt`) and its `if:` → this task waits on #815 (Depends on) and builds on its converge step.

## Questions

**Status: READY**

### Already complete
- The Projects step in `.github/workflows/sync-tasks-reusable.yml` finds the project for a user or organization owner, adds each changed task's issue to the board and sets its Status; failures warn and the step exits 0 (covered in `docs/tests/test-github-sync.sh` section 7 with a fake `gh`).
- The label workflow `sync-status-to-label-reusable.yml` already matches options with `tolower`.
- Nothing yet reads the board's items, compares current Status, covers tasks outside the push's changed files, or matches case-insensitively in the task sync (`select(.name == $n)`).

### Remaining work
- After #815 lands: read the board's items once, paginated, with each item's issue and Status value.
- Loop over every task file; add a missing card, set Status only where it differs from the folder; log counts of set and unchanged cards.
- Match option names with both sides lowercased.
- Extend the fake-`gh` test: a card already right gets no mutation, a card in the wrong column is set, an issue not on the board is added and set, a `Done` option serves `done/`, and a re-run writes nothing.
- Update the setup guide's case-matching line.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The board step now reads the Project's cards once (paginated) and brings every task's card to its folder's Status each run, adding missing cards, writing only cards that differ, and matching option names in any letter case.

Tests run: `bash docs/tests/test-github-sync.sh` (125 passed), `bash docs/tests/test-sync.sh` (47 passed), `bash docs/tests/test-commands.sh` (pass).

New tests guard: a card in the wrong column is set and one already right gets no write; an issue missing from the board (created this run) is added and set; a title-case `Done` option serves `done/`; the card listing reads every page; a re-run on a converged board writes nothing; a failed card listing writes nothing and warns once; a spent board budget writes nothing and reports the cards left; a folder with no option warns once.

### Decided
- Decided: the Projects step reads the sync step's `/tmp/fs.tsv` (every task file, one folder per task id) instead of listing folders again, because the task list rule then lives once; `/tmp/task_files.txt` and the sync step's `moved` tracking are deleted.
- Decided: the step lists issues itself after the sync step, so an issue created this run has its node id and gets its card in the same run.
- Decided: a failed card listing warns once and writes nothing, because writing blind would re-set every card.
- Decided: a folder with no Status option warns once per folder, not once per task, because every run now visits every task and a per-task warning would repeat on each run.
- Decided: a task with no issue yet is counted (`no_issue=`) in the step's log line, not warned, because the sync step already warns why its issue is missing.
- Decided: board writes pace with `SYNC_PACE` and stop at a 180-second `BOARD_BUDGET`, reporting cards left, because a first board sync on hundreds of tasks would otherwise run past the 15-minute job timeout after the sync step's 600 seconds.
- Decided: option ids are looked up from a plain `folder=id` list, because the test suite runs on macOS bash 3.2, which has no associative arrays.
- Decided: `docs/guides/github-projects-setup.md`'s line that other folders warn `Unexpected pattern` now says their issues are labelled `unknown`, because #815's converge step replaced that warning.

### Edges found
- Re-run: a converged board gets zero mutations.
- Empty input: no task files → no gh call.
- Title case: a default board's `Done` option.
- Board contents: drafts and other repos' issues are left alone; a card with no Status value is set.
- Platform: `declare -A` exits 127 on macOS bash 3.2 (the local test shell).

### Test log
- `bash docs/tests/test-github-sync.sh`: board checks exited 127 (`declare -A` on bash 3.2) and the `if:` grep -A4 missed after a longer comment; both fixed.

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-github-sync.sh
- docs/guides/github-projects-setup.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 11 cases tried · polish

**Polished**: 2026-12-07 · 9 fixed · 0 filed
