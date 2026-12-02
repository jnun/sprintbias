# Task 745: Framework commands stage no new files

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: none
**Dependents**: 750
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-files-only.sh, docs/tests/test-create.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-chat.sh
**Refined**: 0
**Reworked**: 0

## Problem

Framework commands stage new files in the person's repo: every `create-*.sh` runs `git add` on the new file and `docs/sprintbias.state`, `plan done` `git add`s its record, and the bug inbox `git add`s the task it files and tells the person a discarded report "comes back from git history". A person who staged their own change finds framework files mixed into it. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [ ] `create-task.sh`, `create-bug.sh`, `create-plan.sh`, `create-idea.sh` and `create-feature.sh` write their files and stage nothing; the idea and feature outlines drop "Stage the file with git add" (`bash docs/tests/test-create.sh`, its ~201 assertion flipped)
- [ ] `plan done` writes its record without `git add` (the plan file still goes with `git rm || rm`), and its closing line says only the removal is staged (`bash docs/tests/test-plan-lifecycle.sh`, its ~583 assertion flipped; ~672 stays)
- [ ] The bug inbox files a bug's task without `git add` (`chat-bugs.sh` ~420), and discarding a report says it is deleted, with no promise of git history (~454) (`bash docs/tests/test-chat.sh`)
- [ ] New `docs/tests/test-files-only.sh`: in a git repo holding a staged change and an uncommitted one, `newtask`, `newbug`, `newplan`, `work` (stub), `ship`, `plan start` and `plan done` leave HEAD, every ref and the stash list unchanged, keep the person's staged change as it was, and stage no new file (the index gains only renames and removals of files the command moved or deleted); the same commands work in a folder with no git (`bash docs/tests/test-files-only.sh`)

## Signoff (human)


## Notes

- Consequence: new task, bug, plan, idea and feature files and the `plan done` record appear untracked after the command, was staged automatically, because the person owns what goes into their index.
- Decided: the change gets one `### Changed` bullet in `CHANGELOG.md`, because people see their index behave differently.

- Decided: `sync` keeps its git calls, because it is the person's own commit command run on request; git is its subject, not a narrator of state.
- Decided: new files stay untracked for the person to add, because staging content the person has not seen mixes the framework's work into theirs.

## References

- docs/sprintbias/scripts/create-*.sh, plan-done.sh, chat-bugs.sh

## Grounding

**Touching:** docs/sprintbias/scripts/create-task.sh, docs/sprintbias/scripts/create-bug.sh, docs/sprintbias/scripts/create-plan.sh, docs/sprintbias/scripts/create-idea.sh, docs/sprintbias/scripts/create-feature.sh, docs/sprintbias/scripts/plan-done.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/tests/test-create.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-chat.sh, docs/tests/test-files-only.sh, CHANGELOG.md

**Sources:** `DOCUMENTATION.md` (product manual: what commands do in the person's repo), `CONTRIBUTING.md` (change steps: CHANGELOG bullet for a user-facing change), `docs/guides/running-tests.md` (unit-script contract the new test follows)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the shape of `test-files-only.sh`; `CLAUDE.md` → ## Human-owned actions, for what stays the person's in git.
**Terms:**
- None.
**Conflicts:**
- `history.sh:233` also runs `git add` on its record → left to #748, which owns `history.sh`; this task's new test leaves `history` out of its command list, and #750's guard covers the whole.
- `sync.sh:61,74` runs `git add` → kept, per the `sync` Decided line in Notes.
- `plan-done.sh:199-202` comment says the record is staged beside the removal → the comment changes with the code.

## Questions

**Status: READY**

### Already complete
A stopped run on 2026-12-01 built most of it; the code and its three tests pass as they stand (`test-create.sh`, `test-plan-lifecycle.sh`, `test-chat.sh`):
- The seven `git add` calls and the two "Stage the file with git add" outline lines are gone; `plan-done.sh` keeps `git rm -qf || rm -f`.
- `plan done`'s closing line names only the staged removal; the bug inbox's discard line says the report is deleted.
- `test-create.sh:201` and `test-plan-lifecycle.sh:583` are flipped; `test-chat.sh` checks the filed task stays unstaged and the discard line.

### Remaining work
- Write `docs/tests/test-files-only.sh` (git repo with a staged and an uncommitted change, and a no-git folder) for newtask, newbug, newplan, work (stub), ship, plan start and plan done.
- One `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

