# Plan 49: The file system is the source of truth

**Finished**: 2026-12-02 · **Members**: 8

## Goal

The file system is the source of truth; git is the person's record, kept by hand or automated. After this plan the framework's only git use is keeping git informed of its own moves and deletes (`git mv || mv`, `git rm || rm`): it stages no new file, never commits, stashes or restores from git, and decides no state from git, so polish, history, plan think, the map check and setup read the files, not git's records, and a guard test keeps it that way. 750 runs last and proves the whole. Git may still serve as a read-only lister of the files on disk.

## What changed

- #744 — The manual names the file system as the source of truth: The manual's How it works item 2 now reads "The file system is the source of truth" and states the git split (git is the person's; agents work from the files, pass on only their own moves and deletes, and do more in git when asked); the learn demo, CONTRIBUTING.md and the project map say the same, and two tests guard the wording. (docs/tasks/done/744-the-manual-names-the-files-as-the-source-of-truth.md)
- #745 — Framework commands stage no new files: Framework commands now write their files and stage nothing new in git; a new `test-files-only.sh` proves that in a git repo with the person's staged change, uncommitted change and stash, and in a folder with no git. (docs/tasks/done/745-framework-commands-stage-no-new-files.md)
- #746 — Polish saves and restores its own copies, not git's: `polish` now snapshots the files `git ls-files -co --exclude-standard` lists into its scratch folder and reverts a failed fix from that copy alone; `git stash create`, `git cat-file` and `git show` are gone and the lane prompt says "read them". (docs/tasks/done/746-polish-saves-and-restores-its-own-copies-with-or-w.md)
- #747 — The project map and plan checks decide what changed from the files, not git: The map's **Checked:** stamp now holds a content fingerprint the staleness check recomputes from the files alone, and a plan's human test swaps any stale `#ID:`-tagged line for its member's new wording with no git lookup. (docs/tasks/done/747-the-project-map-and-plan-checks-decide-what-change.md)
- #748 — History and plan think count on files, not git history: `history --since` takes a date only, `history record` writes its file without git and reads a retired plan's title from its history record, and a partial `plan think` pass drops the `git restore` hint. (docs/tasks/done/748-history-and-plan-think-count-on-files-not-git-hist.md)
- #749 — Setup stages no new files and keeps no git backup promises: Setup now moves the old config whole with `git mv || mv`, keeps the person's own `DOCUMENTATION.md` without asking, carries on when both config files exist, removes a leftover submodule with `git rm || rm` alone, and stages no new file. (docs/tasks/done/749-setup-stages-no-new-files-and-keeps-no-git-backup-.md)
- #750 — A guard test keeps the framework's git use to moves and deletes: `test-files-only.sh` now greps every shipped file for git commands outside sync, moves, deletes, the read-only listers and a reasoned allow-list, proves a planted call is reported by file and line, and runs `history record`, a reverting `polish` and a `setup.sh` upgrade under the git-state comparison. (docs/tasks/done/750-a-guard-test-keeps-the-framework-s-git-use-to-move.md)
- #751 — Human test for plan 49: The file system is the source of truth (docs/tasks/done/751-human-test-for-plan-49-the-file-system-is-the-sour.md)
