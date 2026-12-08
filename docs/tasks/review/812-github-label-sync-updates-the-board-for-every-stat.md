# Task 812: GitHub label sync updates the board for every status label

**Feature**: none
**Created**: 2026-12-07
**Plan**: 56
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

The label workflow (`.github/workflows/sync-status-to-label-reusable.yml`) reports green while the board stays still.
- It promises to create a missing Status option with `createProjectV2FieldOption`, a mutation GitHub's API does not have (checked against the live schema). Every run for a custom folder or a board missing an option lands on "Could not auto-create", blames the token, exits 0, and still strips the other status labels.
- Its concurrency group is per issue with `cancel-in-progress: true` for every label, so adding `bug` or `priority` within seconds of `doing` cancels the status run and the board never moves; a cancel between the update and the cleanup leaves two status labels.
- The Summary step (`if: always()`) writes "#N → label" even when the sync step failed.
- A repo with no `docs/tasks` on the default branch fails every label red, `bug` included; so does a hand-applied status label in a repo using sync without a board.
- Folder matching is case-sensitive (`grep -qxF`), so a `Doing` label is skipped; a token that cannot see the repo reads as "Issue #N not found".

## Done when (automated)

- [x] A label naming a folder with no matching Status option adds that option (current options plus the new one, through `updateProjectV2Field`) and sets it: `bash docs/tests/test-github-sync.sh`
- [x] A non-status label applied at the same time as a status label never cancels the status update (folder check in its own job; only the sync job holds the per-issue group): `bash docs/tests/test-github-sync.sh`
- [x] The summary line reports what happened: updated, skipped (with why), or failed: `bash docs/tests/test-github-sync.sh`
- [x] No `docs/tasks` folder, or no `PROJECT_NUMBER`, skips with one notice instead of failing: `bash docs/tests/test-github-sync.sh`
- [x] Label-to-folder matching ignores letter case, and an access error names the token: `bash docs/tests/test-github-sync.sh`
- [x] The other status labels are removed only after the board Status is set; a failed or skipped update leaves the issue's labels as they were: `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- The workflow header and `docs/guides/github-label-project-sync.md` describe auto-create; keep them true to the result.
- Decided: `updateProjectV2Field` sends every current option with its id, name, color and description plus the new one, because the mutation replaces the option list and an option sent without its id can clear the cards that use it; the test checks the request carries every existing option id.
- Decided: a missing `docs/tasks` or `PROJECT_NUMBER` ends the run green with one `::notice::`, because a repo that has not set up the board is not broken, and a red run on every `bug` label teaches people to ignore red.
- Decided: a new option goes in with color `GRAY` and an empty description, because the mutation requires both and gray reads as a neutral new column the person can recolor.
- Decided: a missing `GH_PROJECT_TOKEN` with `PROJECT_NUMBER` set stays a red error naming the token, because that repo asked for a board and the run cannot reach it (the existing check keeps it).
- Decided: the sync job holds the per-issue group with `cancel-in-progress: true`, because the newest status label is the one the person means; the folder-check job runs for every label with no group.
- Decided: the reusable workflow is live at `@main` for every installed caller (it has no `src/` copy), so the caller files change only where their header comment no longer matches the result.

## References

.github/workflows/sync-status-to-label-reusable.yml
docs/guides/github-label-project-sync.md

## Grounding

**Touching:** .github/workflows/sync-status-to-label-reusable.yml, .github/workflows/sync-status-to-label.yml, src/.github/workflows/sync-status-to-label.yml, docs/guides/github-label-project-sync.md, docs/tests/test-github-sync.sh, docs/guides/github-projects-setup.md, CHANGELOG.md
**Uses:** none

**Sources:** `CONTRIBUTING.md` (repo map: `src/.github/` ships and is edited in place; the reusable workflow is called at `@main`), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (case, empty input, failure paths for each Done when line); `docs/sprintbias/guides/doc-style.md` (guide edits)
**Terms:**
- None.
**Conflicts:**
- The workflow headers and `docs/guides/github-label-project-sync.md` (step 5 and the "Could not auto-create status option" troubleshooting entry) promise auto-create the code never delivers → the work makes auto-create real and rewrites those lines to the result.
- #807, #811 and #815 also change `docs/tests/test-github-sync.sh` → no build dependency; work holds the tasks apart on the shared file.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sync-status-to-label-reusable.yml` still calls `createProjectV2FieldOption`, holds one workflow-level per-issue group with `cancel-in-progress: true`, writes the Summary on `if: always()` from `match` alone, errors on a missing tasks folder and on an empty `PROJECT_NUMBER`, matches folders with `grep -qxF` (case-sensitive), reports any `gh issue view` failure as "Issue #N not found", and strips status labels whenever the label matched, whatever the sync step did.
- `test-github-sync.sh` covers only user/org owners and the missing token for the label step.

### Remaining work
- Replace option creation with `updateProjectV2Field` carrying every existing option (id, name, color, description) plus the new one; read the new option id back and set it.
- Split into a folder-check job (no group) and a sync job holding the per-issue group; cleanup runs only after the Status is set.
- Summary reports updated, skipped (with why) or failed.
- Missing `docs/tasks` or `PROJECT_NUMBER` ends green with one `::notice::`.
- Case-insensitive folder match; an access error on the issue names the token.
- Fake-`gh` checks in `test-github-sync.sh` for each line above; update the workflow headers and the guide.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The label workflow now splits into a folder-check job, a sync job that alone holds the per-issue group, and a summary job; it adds a missing Status option through `updateProjectV2Field` (every existing option kept by id), skips green with one notice when `docs/tasks` or `PROJECT_NUMBER` is missing, matches folders in any letter case, names the token on access errors, removes other status labels only after the Status is set, and reports updated, skipped (why) or failed. Tests run: `bash docs/tests/test-github-sync.sh` (119 passed), `bash docs/tests/test-commands.sh`, `actionlint` on both label workflows.

New tests in `docs/tests/test-github-sync.sh` § 11 guard: a non-status label cancelling the status run (group only on the sync job); labels stripped after a failed update (cleanup gated on `outcome == 'updated'`); the nonexistent `createProjectV2FieldOption` (add-option request carries every existing option id, color and description, then the new gray one, and its id is set); red runs on repos with no `docs/tasks` or `PROJECT_NUMBER` (one notice, green); case-sensitive matching (`Doing` label, `Review` option); "Issue #N not found" for an access error (names GH_PROJECT_TOKEN); and the `if: always()` summary claiming success (each outcome's line).

### Decided
- Decided: every API failure in the sync step (project not found, add-option refused, issue unreadable, add-to-board or Status set refused) ends the run red with one `::error::` line, because the earlier warn-and-exit-0 paths are what let the board sit still behind a green run.
- Decided: the summary is its own job (`needs` both, `if: always()`), because it is the only place that sees a sync job that was cancelled while queued or failed before writing outputs; a cancelled sync reads "skipped (a newer status label on #N took over)".
- Decided: `project_number` is no longer a required input (default `''`), because an unset `vars.PROJECT_NUMBER` should reach the folder check and skip with a notice rather than risk failing input validation.
- Decided: the folder check passes the folder's own name (its case) to the sync job, and cleanup keeps any label equal to the applied one in any case, because the folder is the source of truth for the option name while the person's label stays as they typed it.
- Decided: the no-tasks-folder notice fires for every label, because without folders the check cannot tell a status label from any other; it is one notice per run and the run stays green.

### Edges found
- case: `Doing` label vs `doing/` folder, and `Review` board option vs `review` folder, both now match.
- empty input: no `docs/tasks` folder; empty `PROJECT_NUMBER`; empty `GH_PROJECT_TOKEN` (stays red by the Notes).
- failure path: add-option mutation refused leaves the Status and labels untouched; repo-access error vs missing issue read apart by gh's "Could not resolve to an issue" text.
- concurrency: a sync job cancelled while queued never writes outputs; the summary job reads `needs.sync-status.result == 'cancelled'`.

### Assumptions
- GitHub's live `updateProjectV2Field` accepts `singleSelectOptions` entries with `id`, `name`, `color`, `description` and keeps cards on options sent with their id (per the task's schema check); the fake `gh` proves the request shape, not GitHub's behavior.
- Job outputs of a failed `sync-status` job reach the summary job; when they do not, the summary falls back to "failed (see the sync-status job log)".

### Files changed
- .github/workflows/sync-status-to-label-reusable.yml
- .github/workflows/sync-status-to-label.yml
- src/.github/workflows/sync-status-to-label.yml
- docs/guides/github-label-project-sync.md
- docs/guides/github-projects-setup.md
- docs/tests/test-github-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 11 cases tried · polish

**Polished**: 2026-12-07 · 9 fixed · 0 filed
