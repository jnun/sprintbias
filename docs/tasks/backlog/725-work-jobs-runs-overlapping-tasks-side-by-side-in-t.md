# Task 725: work --jobs runs overlapping tasks side by side in their own worktrees and merges by hunk

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh
**Refined**: 1
**Reworked**: 0

## Problem

The parallel runner holds two tasks apart when they share any file in **Touching:**. A sweep across the product (plan 48: 19 tasks) touches lib.sh, sprint.sh, help/_registry and the help pages in almost every task, so `--jobs 2` ran one task at a time for over two hours. Two edits to different parts of one file rarely conflict; the file-level hold treats them as if they always do. Sweeps, audits and clean-ups are a common shape of work, so `--jobs N` should mean N at once for them too.

## Done when (automated)

- [ ] With `--jobs N`, tasks that share a file but not a dependency run at once, each in its own git worktree made from the current tree, uncommitted and untracked work included (`docs/tests/test-work-parallel.sh` section 2 rewritten: two overlapping tasks run side by side)
- [ ] A finished task's changes merge back into the main checkout by hunk when it lands; a hunk conflict holds that task and runs it again in a fresh worktree from the merged tree, once; a second conflict runs it alone in the main checkout after the pool drains (`docs/tests/test-work-parallel.sh`)
- [ ] Files in `PARALLEL_SHARED_FILES` (default `CHANGELOG.md`) merge keeping both sides, so two tasks that each add a bullet under the same heading never conflict (`docs/tests/test-work-parallel.sh`)
- [ ] A stub run of two tasks editing different functions of one file finishes both in about the time of one, timed against the run's own start-up like section 8 (`docs/tests/test-work-parallel.sh`)
- [ ] The run leaves the person's git state as it found it: HEAD, every branch and tag, the index, the stash list and the remote are unchanged, and merged work lands only as uncommitted working-tree edits; no worktree remains after the run, including after TERM (a test compares `git rev-parse HEAD`, `git for-each-ref`, `git diff --cached`, `git stash list` and `git worktree list` before and after)
- [ ] Each worktree links every top-level gitignored entry of the main checkout (as `git ls-files --others --ignored --exclude-standard --directory` lists them; `docs/tmp` excepted), so a job's tests find `node_modules/`, `.env`, `docs/sprintbias/config.local` and the like; removing the worktree leaves the linked originals intact (`docs/tests/test-work-parallel.sh`)
- [ ] Without git, or when the snapshot or a worktree cannot be made, the runner keeps today's file-level hold and says so in one line (`docs/tests/test-work-parallel.sh`)
- [ ] `help/work.md`, `DOCUMENTATION.md` rule 8 and the `PARALLEL_SHARED_FILES` comment in `docs/sprintbias/config` describe the new behavior; `./sprint.sh validate --commands` and `bash docs/tests/test-docs.sh` pass

## Signoff (human)

- [ ] Run `./sprint.sh work --jobs 2` on two backlog tasks that both touch `lib.sh`: both run at once, both land, and `git status` shows their edits uncommitted with nothing staged

## Notes

Found while running plan 48 on 2026-11-29: every wait line named a shared file (lib.sh, _registry, sprint.sh, help/work.md), never a dependency. Worktrees start from a commit, so the runner has to carry the uncommitted tree into each worktree; a checkout where the person has not committed is the common case.

- Decided: one worktree per job, merged back by hunk, over running side by side in one checkout, because every test sources shared files like `lib.sh` and a job must never test another job's half-made edit.
- Decided: the snapshot is a throwaway object (as `git stash create` or a temp-index `write-tree` make) and each worktree is detached, because nothing may commit, move a ref, or touch the person's index or stash; commit stays the product owner's (DOCUMENTATION.md rule on commit).
- Decided: the merge changes working files only (as `git merge-file` does per file), because `git apply --3way` also writes the index and would stage the person's changes.
- Decided: the parent keeps every task-file move, ## Completed / Proof read, the journal and `docs/tmp` in the main checkout and merges only the job's other changes, because the parent already owns every move and landing (`_land_completed`), and a dependent must start on the merged tree.
- Decided: gitignored entries are linked into each worktree, not copied or listed in config, because it needs no setup, costs no time or disk, and dependencies and env files are safe to share.
- Decided: small-task batches (`_batch_from`) stay and run as one job in one worktree, because they already share a session.
- Decided: a conflict rerun is the AI's to resolve on the merged tree, guided by rule 8 (lower id first, build around the other's change), because agents rebuild around a neighbor's code well when told what landed.

## References

- docs/sprintbias/scripts/work.sh (## Parallel runner, `_overlaps_running`, `_try_launch`, `_land_completed`, `_batch_from`)
- docs/sprintbias/lib.sh (`sprintbias_declared_files`)
- docs/sprintbias/config (`PARALLEL_SHARED_FILES`)
- docs/sprintbias/help/work.md
- DOCUMENTATION.md (rule 8)
- docs/tests/test-work-parallel.sh

## Refine (round 1)

**Sharpened:** Settled the approach (one worktree per job, merged by hunk into working files only, never a commit, ref move, index or stash change) and how a worktree gets gitignored files (linked). Added the git-state, union-merge, second-conflict, linked-files and docs checks, a Signoff run, and named test-work-parallel.sh as the proof.
