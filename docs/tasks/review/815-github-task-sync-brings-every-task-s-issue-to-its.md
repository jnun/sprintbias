# Task 815: GitHub task sync brings every task's issue to its file's state on each run

**Feature**: none
**Created**: 2026-12-07
**Plan**: 56
**From plan**: 56
**Depends on**: 807
**Dependents**: 811
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

The task sync in `.github/workflows/sync-tasks-reusable.yml` updates only the files one push changed, so a run that misses a push loses that change for good, and nobody is told.
- Concurrency: with `cancel-in-progress: false`, GitHub keeps one running and one pending run; a third push cancels the pending one, and its title, body and label edits are never applied.
- Determine files: after a force-push the `before` SHA is unknown, `git diff` fails with "bad object", `|| true` hides it, and the run logs "No files to process".
- A push of more than 300 files can skip the caller's `paths:` filter, so nothing runs.
- First sync on a repo with hundreds of tasks: Reconcile creates and closes issues back to back, past GitHub's secondary limit (about 80 content-creating requests a minute) and toward the 15-minute job timeout.

## Done when (automated)

- [x] Every run compares every task file with its issue and edits only the issues whose title, body, status label or open/closed state differ; a task whose issue already matches gets no write: `bash docs/tests/test-github-sync.sh`
- [x] A run after a skipped or cancelled push, or after a force-push, brings every changed task's issue to its file's state: `bash docs/tests/test-github-sync.sh`
- [x] Reconcile paces its writes, stops before the job timeout, logs how many tasks are left, and a later run finishes them: `bash docs/tests/test-github-sync.sh`
- [x] A `force_sync_all` dispatch from an installed caller still runs and succeeds: `bash docs/tests/test-github-sync.sh`
- [x] The Projects step and the Summary still run after the converge step: the Projects step sets Status for each task whose issue the run created or moved, and the Summary reports the converge counts and fails the job on errors: `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- Decided: one converge loop over every task file replaces the changed-files path; the Determine files and Sync tasks steps are deleted, because a run that converges on the files' state makes a missed, cancelled or force-pushed run cost one run of delay and never a lost change, and deletion removes the diff failures instead of guarding them.
- Decided: the caller's `concurrency` and `paths:` stay as they are, because GitHub always keeps the newest pending run and that run converges; a push that skips `paths:` is caught by the next run or `./sprint.sh sync --all`.
- Decided: `force_sync_all` stays declared and changes nothing, because installed callers and `sync --all` still pass it.
- Decided: writes go through the find and create helpers #807 puts in the Write helpers step, because each rule then lives once.
- Decided: pace with a short sleep between content-creating calls and a run budget under the timeout, because GitHub's secondary limit counts creates per minute; the test proves the budget stop and the left-over count with a fake `gh`, and the real rate is left to GitHub.
- Decided: the converge step writes each task file whose issue it created or whose status label or open/closed state it changed to `/tmp/task_files.txt`, and the Projects step's `if:` drops `steps.files.outputs.count`, because the Projects step and its fake-`gh` test read that list today, and #811 then takes the board over to converge on every card.
- Decided: the Summary reads one table of converge counts (created, updated, closed, unknown, errors, left), because the separate Sync tasks and Reconciliation tables describe steps that no longer exist.

## References

.github/workflows/sync-tasks-reusable.yml
docs/guides/github-projects-setup.md

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, docs/tests/test-github-sync.sh, docs/guides/github-projects-setup.md, CHANGELOG.md
**Uses:** .github/workflows/sync-tasks-to-issues.yml (the caller that passes `force_sync_all`, tokens and inputs)

**Sources:** `.github/workflows/` (CI: task↔issue and label↔status sync, per docs/project.md), `docs/guides/running-tests.md` (how we prove work), `docs/guides/github-projects-setup.md` (what a person sets up for the board)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the new fake-`gh` cases; `docs/project.md` → Error handling (`set -euo pipefail`, guarded reads), for the converge step's failure path.
**Terms:**
- None.
**Conflicts:**
- The reusable workflow lives only at the repo root and installed callers run it from `jnun/sprintbias@main`, so it reaches users on push to main, not through `src/` → edit the root file only; the callers in `src/.github/workflows/` stay unchanged.
- The GitHub Projects integration step gates on `steps.files.outputs.count` and reads `/tmp/task_files.txt` from the Determine files step this task deletes → the converge step writes that list (see Notes), and #811 reworks the board.
- The Summary step reads `steps.sync.outputs.*` from the Sync tasks step this task deletes → the Summary reads the converge step's outputs.

## Questions

**Status: READY**

### Already complete
- Reconcile issues with filesystem already compares every task file with its issue for the status label and open/closed state, creates missing issues and labels orphans `unknown`. It does not compare title or body, and it does not pace or budget its writes.
- `force_sync_all` is declared and read only by Determine files.
- Missing pieces: the title/body comparison, pacing, the run budget, the left-over count, and fake-`gh` coverage of these steps.

### Remaining work
- Merge Sync tasks into Reconcile as one converge loop over every task file. It edits only the issues whose title, body, status label or state differ, using #807's lookup and create helpers.
- Delete the Determine files, Build issue cache and Sync tasks steps. Keep `force_sync_all` declared as a no-op.
- Pace content-creating calls, stop on a run budget under the 15-minute timeout, and log how many tasks are left.
- Write `/tmp/task_files.txt` for the Projects step, drop its `steps.files` gate, and point the Summary at the converge outputs.
- Extend `docs/tests/test-github-sync.sh` with fake-`gh` cases: an issue that already matches gets no write, a drifted title/body/label/state gets fixed, a force-push or missed push converges, the budget stop and left-over count, a `force_sync_all` run, and the Projects step and Summary after the converge step.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The task sync is now one step, "Sync issues with task files", that compares every task file with its issue on each run and writes only what differs, paced and under a run budget, so a cancelled, skipped or force-pushed run loses nothing.

Tests: `bash docs/tests/test-github-sync.sh` (99 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `actionlint` on the workflow (no new findings; the SC2016 infos in the Projects step are from before).

### Decided
- Decided: fixed task_title drops trailing spaces, because GitHub trims stored titles, so a hand-edited title with trailing spaces was rewritten on every run
- Decided: fixed status labels match as whole names in any letter case and a stale one is removed by its own name, because grep -w read needs-review as review and a title-case Doing as missing, so those issues were edited on every run and never converged
- Decided: one step named "Sync issues with task files" (id `sync`) replaces Determine files, Build issue cache, Sync tasks and Reconcile, because one compare-and-write loop over every task file has nothing to diff and each rule lives once.
- Decided: a matched issue gets one `gh issue edit` carrying whatever differs (title, body, status labels), then close or reopen only when its open state differs from done/, because one call per drift spends the least of GitHub's write limit.
- Decided: bodies compare with carriage returns and trailing spaces dropped, because GitHub stores a web-edited body with CRLF and an exact compare would rewrite it every run.
- Decided: `task_issues` (#807's helper) also emits `title` and `body`, because the compare needs them and the one listing already returns them.
- Decided: an issue with no task file in a status folder gets the `unknown` label once and, when no file for the task is left anywhere under the tasks path, is closed as not planned with "Task file deleted"; a task in `blocked/` stays open, and an issue already labelled `unknown` is left alone, because this keeps the old Sync tasks close-on-delete and Reconcile labelling while a person's reopen sticks.
- Decided: one second between writes (`SYNC_PACE`, default 1) and 600 seconds of writing per run (`SYNC_BUDGET`, default 600) are script defaults, not workflow inputs, because they guard GitHub's limits and the 15-minute timeout and no caller needs to tune them; the test sets them.
- Decided: a run that stops at the budget warns with the count left and stays green, because the next push or `./sprint.sh sync --all` finishes the rest and a red run would read as a failure.
- Decided: the checkout drops `fetch-depth: 0`, because no step reads git history now.
- Decided: the Projects step exits at once when the list of created or moved tasks is empty, because then it has no card to set and listing the project and issues costs calls for nothing.
- Decided: the Summary reads the sync counts through `env:` and defaults each to 0, because the test can then run it as written and a run whose sync step never ran still writes a table.
- Decided: the caller files in `src/.github/workflows/` stay unchanged, because installed callers reach this workflow at `@main` and still pass `force_sync_all`.
- Decided: (polish) status labels match as whole label names in any letter case (`label_of`) and a stale one is removed by its own name, and `task_title` drops trailing spaces, because `grep -w` read `needs-review` as `review` and `Doing` as missing, and GitHub trims titles, so those issues were edited on every run and never converged.

### Edges found
- Portability: an empty bash array under `set -u` is unbound on bash 3.2 (macOS), so the orphan edit expands `${ARGS[@]+"${ARGS[@]}"}`.
- Data: a body stored with CRLF compares equal to the file's body (test case, issue 2017).
- Lifecycle: a task in `blocked/` is outside the status folders; its issue is labelled `unknown` and never closed.

### Assumptions
- `gh issue close --reason "not planned"` is the gh spelling of the not-planned reason (the old step passed `not_planned` under `|| true`, so a wrong spelling never showed).

### New tests guard
- An issue that matches its file, including a CRLF body, gets no write.
- A renamed, untagged, relabelled or closed issue is fixed in one pass; a deleted task's issue is labelled `unknown` and closed; a blocked task's is labelled only.
- No step reads the push diff or git history.
- A spent budget writes nothing and reports every task left; a paced, short budget stops part way; the next run finishes with none left.
- `force_sync_all` stays a declared boolean the caller passes, and every `steps.<id>` the workflow reads exists.
- The Projects step reads only created and moved tasks and makes no call when there are none; the Summary shows one table, fails on errors and passes with no counts.

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-github-sync.sh
- docs/guides/github-projects-setup.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 11 cases tried · polish

**Polished**: 2026-12-07 · 9 fixed · 0 filed
