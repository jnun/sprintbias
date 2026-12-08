# Task 807: GitHub task sync never duplicates an issue or silently drops a task

**Feature**: none
**Created**: 2026-12-07
**Plan**: 56
**From plan**: 55
**Depends on**: none
**Dependents**: 815
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

The task sync in `.github/workflows/sync-tasks-reusable.yml` turns API hiccups into duplicate issues or silent skips, and people stop trusting the board.
- Build issue cache and Reconcile write an empty cache when `gh issue list` fails (`… > cache || echo "" > cache`), so Sync tasks opens a new issue for every changed file and Reconcile for every task on disk (proved with a fake `gh`).
- `--limit 1000` counts non-task issues, so past 1000 issues older task issues fall out of the cache and Reconcile duplicates them on every run.
- An unguarded `ISSUE_URL=$(gh issue create …)` under `set -e` ends Sync tasks at the first failure: the rest of the files, Reconcile and the Projects step never run (proved).
- A task file with no title line exits Sync tasks and Reconcile under `pipefail` before the empty-title check runs.
- Setup labels reads `gh label list` with its default limit of 30, so in a larger repo an existing status label reads as missing and `gh label create` stops the job.
- The GitHub Projects integration step maps tasks to issues by the `Task N:` title prefix, so a person editing an issue title loses its board card; Sync tasks and Reconcile accept `SprintBias-task-id: N` anywhere in a body, so an issue quoting another task's tag takes its slot.
- Build issue cache, Reconcile and the Projects step each list issues their own way, so every lookup fix has to land three times.

## Done when (automated)

- [x] A failed issue list stops the step with one error line and creates nothing: `bash docs/tests/test-github-sync.sh`
- [x] Every task issue is found in a repo with more than 1000 issues (paginated or looked up by task id): `bash docs/tests/test-github-sync.sh`
- [x] One failed `gh issue create` logs a warning naming the task, and the remaining tasks, Reconcile and the Projects step still run; the step reports the failure count at the end: `bash docs/tests/test-github-sync.sh`
- [x] A task file with no title line is skipped with one warning naming it: `bash docs/tests/test-github-sync.sh`
- [x] Setup labels sees every existing label past 30 and creates only missing ones: `bash docs/tests/test-github-sync.sh`
- [x] Sync tasks, Reconcile and the Projects step match an issue to its task by the `SprintBias-task-id` tag on its own line, through one shared lookup (a title edit keeps the match and the card; a quoted tag inside other text does not): `bash docs/tests/test-github-sync.sh`
- [x] Setup labels, Sync tasks and Reconcile each run in the test against a fake `gh`, beyond `bash -n`: `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- Found by the second and third GitHub sync audits (2026-12-07); the failing cases were reproduced by running each step's `run:` block against a fake `gh`.
- The fake `gh` and step extraction in test-github-sync.sh already serve the Projects step; extend them.
- Decided: one helper in the Write helpers step lists every issue with `gh api --paginate` and stops the run on a failed list, and the three steps read it, because one paginated listing fixes the 1000 cap, the empty-cache flood and the title match once.
- Decided: issue lookup and issue create live as helpers in the Write helpers step, each create guarded so a failure warns and counts, because #815 then merges Sync tasks into Reconcile without moving any rule.
- Decided: an issue with no tag at all still matches by its `Task N:` title, and the next edit writes the tag into its body, because issues from older installs carry no tag and the fallback then retires itself.
- Decided: Setup labels reads every label through `gh api --paginate` (the same paging as the issue list) and creates a label only when it is absent; a create that fails because the label already exists counts as present, because a status label is never worth stopping the job and a fixed `--limit` only moves the cap.
- Decided: the tag matches only as its own line, `<!-- SprintBias-task-id: N -->` or the legacy `<!-- sprint.md-task-id: N -->`, because that is the exact line `issue_body` writes first and a quote inside prose then never claims a slot.
- Decided: the Projects step keeps its own repo token and keeps its warn-and-exit-0 on a failed listing, and reads task ids through the shared lookup, because the board is optional and must never fail the issue sync.

## References

.github/workflows/sync-tasks-reusable.yml
docs/guides/github-projects-setup.md

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, docs/tests/test-github-sync.sh
**Uses:** .github/workflows/sync-tasks-to-issues.yml (the caller that passes `STATUS_FOLDERS`, tokens and inputs)

**Sources:** `.github/workflows/` (CI: task↔issue and label↔status sync, per docs/project.md), `docs/guides/running-tests.md` (how we prove work), `docs/guides/github-projects-setup.md` (what a person sets up for the board)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the new fake-`gh` cases; `docs/project.md` → Error handling (`set -euo pipefail`, guarded reads), for each step's failure path.
**Terms:**
- None.
**Conflicts:**
- The reusable workflow lives only at the repo root `.github/workflows/` and installed callers run it as `jnun/sprintbias/.github/workflows/sync-tasks-reusable.yml@main`, so it reaches users on push to main, not through `src/` and `./release.sh` → edit the root file only; there is no `src/` copy to keep in step.
- docs/guides/github-projects-setup.md says only that issues are titled `Task <ID>: <title>`, which stays true → no guide change.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked in `.github/workflows/sync-tasks-reusable.yml`:
- Build issue cache and Reconcile still run `gh issue list --limit 1000 … > cache || echo "" > cache`, so a failed list yields an empty cache.
- Sync tasks still runs an unguarded `ISSUE_URL=$(gh issue create …)` under `set -euo pipefail`, and Reconcile has the same create.
- The title read `grep -E '^# Task [0-9]+:' | sed | head -1` exits under `pipefail` on a file with no title, before the `-z "$TITLE"` check.
- Setup labels reads `gh label list` with the default limit of 30 and runs an unguarded `gh label create`.
- Sync tasks matches with `contains("<!-- SprintBias-task-id: N -->")` anywhere in a body; Reconcile greps the tag anywhere; the Projects step maps by `^Task N:` title only.
- docs/tests/test-github-sync.sh runs only Write helpers, Validate structure and the Projects step against a fake `gh`; Setup labels, Sync tasks and Reconcile are only parsed with `bash -n`.

### Remaining work
- Add to the Write helpers library: a paginated issue listing (`gh api --paginate`) that stops the step with one error line on failure, a task-id lookup keyed on the tag line (title fallback for untagged issues), and a guarded create that warns, names the task and counts.
- Point Build issue cache, Sync tasks, Reconcile and the Projects step at those helpers; drop their own listings.
- Skip a title-less task file with one warning naming it, in Sync tasks and Reconcile.
- Read every label in Setup labels with paging; create only absent labels, tolerating an already-exists answer.
- Report the failure count at the end of Sync tasks and Reconcile.
- Extend the fake `gh` in docs/tests/test-github-sync.sh to page issues and labels, fail a list or one create on demand, and run Setup labels, Sync tasks and Reconcile for each Done when case.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The reusable task sync now reads every issue and label through paginated `gh api` calls and one shared tag-line lookup, stops on a failed listing, and warns, counts and carries on past a failed create or a title-less task file.

Tests run: `bash docs/tests/test-github-sync.sh` (90 passed, under macOS `/bin/bash` 3.2), `actionlint .github/workflows/sync-tasks-reusable.yml` (no SC1010/SC2337 left in changed code; the remaining notes are style and info warnings that were already there).

### Decided
- Decided: fixed tagged issues outrank title-matched ones in the sync and board lookup, and only tagged issues are labelled unknown or closed, because oldest-first let a person's own untagged "Task N:" issue take a task's place and get rewritten, and closed it as "Task file deleted" when no file matched
- Decided: the Write helpers library carries `task_issues` (paginated `gh api repos/$GITHUB_REPOSITORY/issues`, pull requests dropped, oldest first, task id from the tag line or else the `Task N:` title), `task_issue` (one field for a task id), `task_title` and `create_issue`, and Build issue cache, Sync tasks, Reconcile and the Projects step all read them, because one listing fixes the 1000 cap, the empty-cache flood and the title match once.
- Decided: when two issues carry one task id, the oldest wins in Sync tasks, Reconcile and the board alike, because the three used to disagree (Reconcile took the last one read).
- Decided: Sync tasks reads labels and state from the cache and drops its per-issue `gh issue view`, because the listing already carries both and an unguarded view call was one more way to end the step.
- Decided: a create or update failure warns, adds to the step's failure count, and the step exits 0; Summary fails the run when Sync tasks or Reconcile counted any, because Reconcile and the Projects step then still run and the run still shows red.
- Decided: a title-less task file is a warning, not an error, and is left out of the failure count, because the task asks for a skip with one warning and there is nothing for the sync to retry.
- Decided: a failed label listing stops Setup labels with one error line, and a label create that fails for another reason warns, because a run that cannot list labels cannot list issues either, while one missing label is not worth stopping the job.
- Decided: Setup labels and Reconcile drop `declare -A` for a `case` color map and awk joins over TSV files, because the test then runs them under the macOS bash 3.2 the unit-script contract names, as well as on the Ubuntu runner.
- Decided: Reconcile lists issues before it opens its log group, so a failed listing prints only its one error line.
- Decided: (polish) tagged issues sort before title-matched ones, and only a tagged issue with no file is labelled `unknown` or closed, because oldest-first let a person's own untagged `Task N:` issue claim a task that had its tagged issue, and closed untagged issues as "Task file deleted"; every issue the sync makes has carried a tag since the first public release.

### Edges found
- Pipefail race: `echo " $labels " | grep -qw x` can read as no match when grep exits before echo writes (actionlint SC2337) → the changed steps now use `grep -qw x <<<" $labels "`.
- Shell portability: `declare -A` fails on macOS bash 3.2, so Reconcile and Setup labels could not run in the local test.
- Fake fidelity: `gh api --paginate` puts the flag before the path; the fake gh pages only when `--paginate` is present, so a listing that forgets it fails the >1000 case.
- Neighbor: the Projects step now reads the tag line, so a renamed issue keeps its board card (checked).

### Assumptions
- `gh api --paginate` prints each page's JSON array one after another, and jq reads them as a stream (documented gh behavior; the fake gh does the same).
- `gh label create` answers an existing label with an "already exists" message.

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-github-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 11 cases tried · polish

**Polished**: 2026-12-07 · 9 fixed · 0 filed
