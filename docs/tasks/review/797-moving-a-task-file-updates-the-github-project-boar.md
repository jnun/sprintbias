# Task 797: Moving a task file updates the GitHub Project board

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: 795-796
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

Partners watch the GitHub Project board, and moving a task file never moves its card there on its own. The task sync already sets Project status in its "GitHub Projects integration" step (`.github/workflows/sync-tasks-reusable.yml`), but the caller template leaves `project_number` commented out, and the step reads a `project_token` secret while the guides tell people to create `GH_PROJECT_TOKEN`; with `secrets: inherit` a secret reaches the reusable workflow under its own name, so the token never arrives and the step falls back to `GITHUB_TOKEN`, which cannot write a user's Project. Every failure in that step is swallowed (`2>/dev/null || true`), so the run reads green while the board stays still.

## Done when (automated)

- [x] With the `PROJECT_NUMBER` variable and the `GH_PROJECT_TOKEN` secret set, the caller turns the Projects step on and the step sets each moved task's Project status in the same run (step script run against a fake `gh`): `bash docs/tests/test-github-sync.sh`
- [x] One secret name, `GH_PROJECT_TOKEN`, is used across both reusable workflows, the caller templates and the guides: `bash docs/tests/test-github-sync.sh`
- [x] With the project number set and no token, the sync logs one plain line naming `GH_PROJECT_TOKEN` and finishes the issue and label work: `bash docs/tests/test-github-sync.sh`
- [x] A Project owned by an organization resolves as well as one owned by a user (the fake `gh` answers the GraphQL query with the other owner kind's error): `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- Decided (confirmed by the maintainer 2026-12-07): the task sync sets Project status itself, because a label-triggered second workflow cannot fire from `GITHUB_TOKEN`. Keep the label workflow for hand-applied labels.
- Decided: the caller passes `project_number: ${{ vars.PROJECT_NUMBER }}`, the same variable `sync-status-to-label.yml` reads, because one variable and one secret (guide Step 7) then turn the board on. The guides in the working tree already say this (Step 7, troubleshooting "The run log names `GH_PROJECT_TOKEN`"); the workflows come into step with them.
- Decided: the Projects step runs whenever `project_number` is set; with no token it logs one `::warning::` line naming `GH_PROJECT_TOKEN` and exits 0, because the guide's troubleshooting promises that line and the issue and label steps run before it.
- Decided: the step queries `user` and `organization` separately (or reads the data `gh` prints on a partial error) instead of `2>/dev/null || echo "{}"`, because a combined query always errors on the owner kind that does not exist and the fallback discards the half that resolved.
- Decided: a GraphQL failure in the per-task loop logs a `::warning::` naming the task, because a swallowed failure reads green while the board stays still.
- Consequence: the Projects token secret is `GH_PROJECT_TOKEN` in both reusable workflows, was `project_token` (and `PROJECT_TOKEN` in the guide's Step 8), because `secrets: inherit` passes the caller's secret under its own name and the guides already name `GH_PROJECT_TOKEN`.
- The header comment of `sync-status-to-label.yml` (both `src/.github/workflows/` and the repo-root copy) says the task sync's labels trigger it; rewrite it to say the label workflow serves labels a person applies by hand, since `GITHUB_TOKEN` events start no workflow.
- The test extracts the Projects step's `run:` script with python3 and runs it against a fake `gh` on PATH; no live GitHub call.

## References

.github/workflows/sync-tasks-reusable.yml
.github/workflows/sync-status-to-label-reusable.yml
src/.github/workflows/sync-tasks-to-issues.yml
src/.github/workflows/sync-status-to-label.yml
docs/guides/github-projects-setup.md
docs/guides/github-label-project-sync.md

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, .github/workflows/sync-status-to-label-reusable.yml, .github/workflows/sync-tasks-to-issues.yml, src/.github/workflows/sync-tasks-to-issues.yml, .github/workflows/sync-status-to-label.yml, src/.github/workflows/sync-status-to-label.yml, docs/tests/test-github-sync.sh, CHANGELOG.md
**Uses:** docs/tests/run-all.sh, docs/guides/github-projects-setup.md, docs/guides/github-label-project-sync.md
**Sources:** `CONTRIBUTING.md` (repo map: `src/.github/` ships and is edited in `src/`), `docs/guides/github-projects-setup.md` and `docs/guides/github-label-project-sync.md` (the setup the workflows must honor), `docs/guides/running-tests.md` (unit-script contract)
**Standards:** `CONTRIBUTING.md` → ## Making a change (CHANGELOG bullet for the user-facing fix); `docs/guides/running-tests.md` → ## The Tests Field and the unit-script contract for `docs/tests/test-github-sync.sh`
**Terms:**
- None.
**Conflicts:**
- The guides name `GH_PROJECT_TOKEN` and `PROJECT_NUMBER` with no workflow edits, while `sync-tasks-reusable.yml` reads `secrets.project_token` and the caller comments out `project_number` → the workflows follow the guides.
- The header comment of `sync-status-to-label.yml` says the task sync's labels trigger it, while `github-label-project-sync.md` says `GITHUB_TOKEN` events start no workflow → the comment follows the guide.

## Questions

**Status: READY**

### Already complete
- `docs/guides/github-projects-setup.md` and `docs/guides/github-label-project-sync.md` (uncommitted edits) already name one variable `PROJECT_NUMBER` and one secret `GH_PROJECT_TOKEN`, drop the second-token step, say the task sync sets board Status in the same run, and document the "run log names `GH_PROJECT_TOKEN`" line.
- `src/.github/workflows/sync-status-to-label.yml` already passes `project_token: ${{ secrets.GH_PROJECT_TOKEN }}` explicitly, so the label workflow receives the token today.

### Remaining work
- `.github/workflows/sync-tasks-reusable.yml` "GitHub Projects integration": read the `GH_PROJECT_TOKEN` secret (rename the declared secret), log one plain warning and exit 0 when it is absent, resolve user and organization owners without the `2>/dev/null || echo "{}"` that discards a partial result, and warn per task when a mutation fails.
- `.github/workflows/sync-status-to-label-reusable.yml`: declare and read `GH_PROJECT_TOKEN` in place of `project_token`; both `sync-status-to-label.yml` callers pass it under that name.
- Both `sync-tasks-to-issues.yml` copies: pass `project_number: ${{ vars.PROJECT_NUMBER }}` (keep `secrets: inherit`).
- Both `sync-status-to-label.yml` copies: header says the workflow serves labels a person applies by hand.
- `docs/tests/test-github-sync.sh` (created by #795): add the four cases from Done when, extracting the Projects step script with python3 and running it against a fake `gh` on PATH.
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The task sync now sets each moved task's GitHub Project Status in the same run, reading the one `GH_PROJECT_TOKEN` secret and the `PROJECT_NUMBER` variable, resolving user and organization owners, and logging a plain warning instead of failing silently. Tests run: `bash docs/tests/test-github-sync.sh` (56 passed), `bash docs/tests/test-commands.sh`, `actionlint` on the workflows (only SC2016 info notes on GraphQL `$vars` in single quotes, intended).

### Decided
- Decided: the task sync sets Project status itself, because a label-triggered second workflow cannot fire from `GITHUB_TOKEN`; the label workflow stays for hand-applied labels.
- Decided: the caller passes `project_number: ${{ vars.PROJECT_NUMBER }}` and keeps `secrets: inherit`, because one variable and one secret then turn the board on, as the guides say.
- Decided: with the project number set and no token, the step logs one `::warning::` line naming `GH_PROJECT_TOKEN` and exits 0, because the guide's troubleshooting promises that line and the issue and label steps run before it.
- Decided: the step asks for `user` and `organization` in one combined query and reads the data `gh` prints beside the partial NOT_FOUND error, the same shape the label workflow uses, because it costs one call for either owner kind.
- Decided: the step maps task ids to issue node ids from one `gh issue list` listing with the repo token, in place of one `--search` per task, because the search index can lag behind issues the same run just created, and the listing needs no Projects access.
- Decided: GraphQL calls use only `GH_PROJECT_TOKEN` (no fallback to `token` or `GITHUB_TOKEN`), because `GITHUB_TOKEN` cannot write a user's Project and a silent fallback is what hid the bug.
- Decided: a task with no issue, a folder with no matching Status option, a failed add and a failed Status mutation each log a `::warning::` naming the task; a project not found or with no Status field logs one warning and exits 0, because a swallowed failure reads green while the board stays still, and the board never fails the issue sync.
- Decided: the label workflow keeps its own "create the option when missing" behavior; the task sync warns on a missing option and leaves board shape to the person, because the label workflow already owns option creation.
- Consequence: the Projects token secret is `GH_PROJECT_TOKEN` in both reusable workflows and the label caller (`GH_PROJECT_TOKEN: ${{ secrets.GH_PROJECT_TOKEN }}`), was `project_token`, because `secrets: inherit` passes the caller's secret under its own name and the guides already name `GH_PROJECT_TOKEN`. A project pinning an older `sync-status-to-label.yml` caller that passes `project_token:` must take the new caller file.

### Edges found
- Search lag: a per-task `gh issue list --search` misses an issue the Sync tasks step created moments earlier; fixed by the single listing.
- Owner kind: an organization owner returned `user: null` plus an error, and the old `2>/dev/null || echo "{}"` dropped the resolved half; fixed by separate queries.
- Deleted task files in the change list: skipped (no file on disk), as before.
- Callers in `src/` and repo root stay byte-identical (checked by test 3).

### Assumptions
- A live GitHub run (a real Project, user and organization owners, a real fine-grained PAT) is untested here; the fake `gh` models GitHub's GraphQL `NOT_FOUND` partial-error shape and the `--jq` output. A person confirms on a real board in the plan's human test.

### Tests added
- `docs/tests/test-github-sync.sh` section 7 guards: the caller passes `PROJECT_NUMBER`; one secret name across workflows and guides; the Projects step runs after the issue and label steps; the step, run against a fake `gh`, sets each moved task's Status for user and organization owners with the project token, logs exactly one `GH_PROJECT_TOKEN` line and calls no `gh` without a token, warns per task on a failed mutation and still sets the others, and warns once when the project is not found.

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- .github/workflows/sync-status-to-label-reusable.yml
- .github/workflows/sync-tasks-to-issues.yml
- .github/workflows/sync-status-to-label.yml
- src/.github/workflows/sync-tasks-to-issues.yml
- src/.github/workflows/sync-status-to-label.yml
- docs/tests/test-github-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
