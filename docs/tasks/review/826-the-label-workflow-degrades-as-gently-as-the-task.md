# Task 826: The label workflow degrades as gently as the task sync

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

The label workflow (`.github/workflows/sync-status-to-label-reusable.yml`) fails harder than the task sync it sits beside. A missing `GH_PROJECT_TOKEN` turns the label run red (`fail` in the sync-status job), while the task sync warns and stays green. Its label cleanup runs `gh issue edit … || true` and then always prints "Cleaned up conflicting status labels", even when the edit failed, so a failure reads as success.

## Done when (automated)

- [x] A status label with `PROJECT_NUMBER` set and no token (neither `GH_PROJECT_TOKEN` nor `project_token`) ends the folder check green with one `::warning::` naming `GH_PROJECT_TOKEN` and where to add it, leaves `folder` empty so the sync job never starts, and the summary reads `skipped (GH_PROJECT_TOKEN is not set)`: `bash docs/tests/test-github-sync.sh`
- [x] A label that is not a status, or a repo with no `PROJECT_NUMBER`, skips as before with no token warning (the token check runs last in the folder check): `bash docs/tests/test-github-sync.sh`
- [x] A failed cleanup edit (fake `gh issue edit` exits 1) prints one `::warning::` naming the labels left on the issue, prints no "Cleaned up conflicting status labels" line, and the step stays green; a successful edit prints the success line, and no edit needed prints no warning: `bash docs/tests/test-github-sync.sh`
- [x] The `## Unreleased` `### Fixed` section of `CHANGELOG.md` carries one bullet for both changes: `grep -n 'label' CHANGELOG.md`

## Signoff (human)

## Notes

- Found by the 2026-12-07 antifragility review.
- Keep the label workflow's step names and output wording elsewhere unchanged; installed callers reach it at their pinned ref (#825).
- Decided: a missing `PROJECT_NUMBER` stays as it is, because the check-folder job already skips it green with a notice.
- Decided: the summary job stays as it is, because it already reads updated, skipped with its reason, or failed; the new skip feeds it through the existing `outcome` and `reason` outputs.
- Decided: a set but wrong token still fails red, because the person set it and needs to see it does not work; only an absent token is a skip.
- Decided: the token check moves into the check-folder job (after the `PROJECT_NUMBER` check) as an env flag such as `HAS_TOKEN: ${{ secrets.GH_PROJECT_TOKEN != '' || secrets.project_token != '' }}`, skipping through the existing `skip` helper, because then the summary's existing "folder empty → skipped (reason)" branch reports it unchanged, and the per-issue concurrency job never starts for a run that cannot write. The secret value never enters that job, only whether it is set.
- Decided: the sync step keeps its own `GH_TOKEN` guard as a defensive `fail`, because it now fires only when the folder check was bypassed; its existing test case stays.
- Decided: the cleanup step lists the labels it meant to remove in the warning (`::warning::Could not remove status labels from #N: a, b; remove them by hand.`), because the person needs to know which labels to clear; the step stays green, because the board Status is already set.
- Decided: `docs/guides/github-label-project-sync.md` gains one line saying a missing token skips green with a warning, because its troubleshooting section is where a person looks.

## References

.github/workflows/sync-status-to-label-reusable.yml
.github/workflows/sync-tasks-reusable.yml
docs/guides/github-label-project-sync.md

## Grounding

**Touching:** .github/workflows/sync-status-to-label-reusable.yml, docs/tests/test-github-sync.sh, docs/guides/github-label-project-sync.md, CHANGELOG.md
**Uses:** none
**Sources:** `.github/workflows/` (CI: task↔issue and label↔status sync, per `docs/project.md`), `docs/guides/github-label-project-sync.md` (end-user setup guide for the label workflow), `CHANGELOG.md` (user-facing change log)
**Standards:** `.github/workflows/sync-tasks-reusable.yml` → its Projects step (a missing `GH_PROJECT_TOKEN` warns and stays green), the model this task matches; `CONTRIBUTING.md` → Making a change, step 4 (one changelog bullet).
**Terms:**
- None.
**Conflicts:**
- The reusable workflow lives only in the root `.github/workflows/`, not `src/.github/` (callers reach it by ref) → edit the root file; nothing to mirror.
- #825 also touches `docs/tests/test-github-sync.sh` and the label caller → the two run in sequence by Touching; neither needs the other's result, so no Depends on.

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked:
- `sync-status-to-label-reusable.yml` sync step: `[ -n "${GH_TOKEN:-}" ] || fail "The GH_PROJECT_TOKEN secret is not set…"` turns a missing token red.
- Cleanup step: `gh issue edit … >/dev/null 2>&1 || true` then an unconditional `echo "Cleaned up conflicting status labels"`.
- Check-folder already skips green with a notice for no `docs/tasks` and no `PROJECT_NUMBER`; the summary already maps an empty folder to `skipped (reason)`.
- `docs/tests/test-github-sync.sh` section 11 runs each step against a fake gh (143 pass today); its fake `issue edit` always exits 0.

### Remaining work
- Add the token-presence flag and the `skip "GH_PROJECT_TOKEN is not set"` warning branch at the end of the folder check.
- Make the cleanup edit report its failure as one warning naming the labels, and print the success line only on success.
- Extend section 11: folder-check cases with and without the flag, a fake `issue edit` failure switch, and a summary case for the new reason.
- One guide line and one `CHANGELOG.md` Fixed bullet.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The label workflow now skips green with one `GH_PROJECT_TOKEN` warning when no token is set, and its label cleanup warns naming the labels left when the edit fails instead of always reporting success.

Tests run: `bash docs/tests/test-github-sync.sh` (150 passed, 0 failed; was 143), `bash docs/tests/test-commands.sh` (pass).

New tests guard:
- no token → one warning naming `GH_PROJECT_TOKEN` and Settings → Secrets, green, empty folder, reason `GH_PROJECT_TOKEN is not set` (the run went red before);
- a non-status label and a repo with no `PROJECT_NUMBER` give no token warning (the token check stays last);
- the folder check reads only `secrets.… != ''`, never the token value;
- a failed cleanup edit warns once with `backlog, Review`, prints no success line, stays green; a successful edit prints the success line; no edit needed gives no warning;
- the summary reads `skipped (GH_PROJECT_TOKEN is not set)`.

### Decided
- Decided: the no-edit-needed cleanup still prints "Cleaned up conflicting status labels", because the task keeps the step's output wording unchanged outside the failure case.
- Decided: the folder check treats any `HAS_TOKEN` other than `true` as no token, because a run that cannot prove a token is set cannot write the board.

### Edges found
- configuration: a status label with `PROJECT_NUMBER` set and no secret under either name (`GH_PROJECT_TOKEN`, legacy `project_token`).
- partial failure: board Status set, then the label edit fails (rate limit or permission); the run stays green and names the labels.

### Files changed
- .github/workflows/sync-status-to-label-reusable.yml
- docs/tests/test-github-sync.sh
- docs/guides/github-label-project-sync.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed
