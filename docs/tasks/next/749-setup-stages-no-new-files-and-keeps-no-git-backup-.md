# Task 749: Setup stages no new files and keeps no git backup promises

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: none
**Dependents**: 750
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-setup-guard.sh, docs/tests/test-upgrade-layout.sh, docs/tests/test-setup-detection.sh
**Refined**: 0
**Reworked**: 0

## Problem

`setup.sh` installs into someone else's repo. It moves and deletes with `git mv || mv` and `git rm || rm`, which stays, but it also runs `git add` on the new config and `git submodule deinit` on an old submodule install, it stops a fresh install to ask whether to replace the person's own `DOCUMENTATION.md` (promising "yours → git history"), and it slims the old config only when a commit holds every line of it. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [ ] Setup's migrations keep `git mv || mv` and `git rm || rm` and stage no new file: `git add docs/sprintbias.conf` (~2144) is gone, and the symlinked project-map move in `migrate_project_map` (~1089, `git rm --cached` + `git add`) moves the link with `git mv || mv` and re-bases it in place; an upgrade in a repo holding a staged change leaves HEAD and every ref unchanged and the person's staged change as it was (`bash docs/tests/test-upgrade-layout.sh`, `bash docs/tests/test-setup-detection.sh` for the tracked-symlink case)
- [ ] The old `docs/sprintbias/config` moves whole to `docs/sprintbias.conf` (`git mv || mv`), every line kept (comments and default-equal values included); `sb_conf_slim`, its `git cat-file`/`git diff` checks and the "git keeps the old file" wording are gone; a fresh install still writes a header-only `docs/sprintbias.conf` (`bash docs/tests/test-upgrade-layout.sh`, `bash docs/tests/test-setup-guard.sh`)
- [ ] When both `docs/sprintbias/config` and `docs/sprintbias.conf` exist, setup keeps going: `docs/sprintbias.conf` stays the settings file, the old one is left as it is, and one line names it as an older copy to delete when the person likes; `sb_fail`'s "both exist" stop is gone (`bash docs/tests/test-setup-guard.sh`)
- [ ] A `DOCUMENTATION.md` that is not ours: setup asks nothing, keeps theirs, installs ours as `SPRINTDOCUMENTATION.md` and says so in one line; `prompt_manual_conflict`, its Replace path and the `MANUAL_REPLACED="you chose Replace"` branch are gone; a non-interactive run with that file reads no input (`bash docs/tests/test-setup-guard.sh`, `bash docs/tests/test-setup-detection.sh`)
- [ ] A leftover submodule install goes with the delete form it already has (`git rm -f || rm -rf`, then `.gitmodules` the same way); the `git submodule deinit` line is gone and setup prints no clean-up for the person; a new case in `docs/tests/test-setup-detection.sh` covers a registered `submodules/5daydocs` in a git repo and the same leftover without git (`bash docs/tests/test-setup-detection.sh`)

## Signoff (human)



## Notes

- Decided: the old config moves whole, not slimmed, because a move loses nothing and needs no backup; the slim was cosmetic.
- Decided: setup keeps no backup copies, because it never removes a file of the person's and the config move loses nothing.
- Consequence: a fresh install over someone's own `DOCUMENTATION.md` keeps theirs and installs ours as `SPRINTDOCUMENTATION.md` without asking, was a prompt offering Replace, because the safe guess needs no decision and setup never stops for one; the person swaps the files by hand if they want ours under the plain name.
- Consequence: an upgrade that finds both `docs/sprintbias/config` and `docs/sprintbias.conf` keeps the new file and carries on, was a stop asking the person to delete one and re-run, because `docs/sprintbias.conf` is the file the framework reads and setup never stops for a safe guess.
- Decided: a leftover submodule goes with `git rm || rm` like any other delete, with no printed clean-up, because the delete form covers it and the person has nothing to decide.
- Decided: the symlinked map move drops its `git add` too, because it stages a new path; `git mv` moves the tracked link and a rewrite of the link target in place keeps it resolving.
- Decided: the fresh-install path keeps writing the three-line header that `sb_conf_slim /dev/null` printed, inline or as a small header writer, because a fresh project still needs the team file; the header drops "only the values it changed" wording only if it no longer fits a moved-whole file.
- Decided: `test-upgrade-layout.sh`'s "a value equal to its default is not repeated" check flips to "every old line kept", because the config now moves whole.
- Decided: `git rev-parse` / `git ls-files` reads that pick `git mv` vs `mv` stay, because the plan allows git as a read-only lister of files on disk.

## References

- setup.sh

## Grounding

**Touching:** setup.sh, docs/tests/test-setup-guard.sh, docs/tests/test-upgrade-layout.sh, docs/tests/test-setup-detection.sh

**Sources:** `setup.sh` (installer and migrations), `DOCUMENTATION.md` (manual: already explains `SPRINTDOCUMENTATION.md`), `docs/plans/49-the-files-are-the-source-of-truth.md` (git use limited to moves and deletes)
**Standards:** `CLAUDE.md` → Guiding principles (positive, plain one-line messages); `docs/sprintbias/guides/build.md` → build rules for each change; `docs/guides/running-tests.md` → which tests to run.
**Terms:**
- None.
**Conflicts:**
- Done when said `sb_conf_slim` goes, but the fresh-install path (~2148) uses it to write the header → the header is written directly; see Notes.
- The symlinked project-map move (~1089) also runs `git add`, which the original Done when missed → added to Done when; it goes with the rest.
- `test-upgrade-layout.sh` asserts default-equal values are dropped → that check flips with the move-whole decision.

## Questions

**Status: READY**

### Already complete
- `DOCUMENTATION.md` line 6 already explains `SPRINTDOCUMENTATION.md`; `resolve_manual_file` (setup.sh ~1000) already picks it as the safe default.
- Migrations already use `git mv || mv` for task folders, epics and the project map, and `_legacy_rm` / submodule removal already use `git rm || rm`.
- None of the four outcomes is in the code yet: `sb_conf_slim` (~467) with `git cat-file`/`git diff` (~2128), `git add docs/sprintbias.conf` (~2144), `prompt_manual_conflict` (~1016, called ~1626), `git submodule deinit` (~2002) and the symlink-map `git add` (~1089) are all present.

### Remaining work
- Move `docs/sprintbias/config` whole with `git mv || mv` (when both exist, keep `docs/sprintbias.conf`, leave the old file and say so in one line); delete `sb_conf_slim` and its git checks; write the fresh-install header directly; reword the move message without git.
- Remove `git add docs/sprintbias.conf` and the symlink-map `git rm --cached`/`git add` pair (use `git mv || mv`, then re-base the link).
- Delete `prompt_manual_conflict` and its call; print one line when ours installs as `SPRINTDOCUMENTATION.md`.
- Drop the `git submodule deinit` line; keep `git rm -f || rm -rf` and the `.gitmodules` delete; add the submodule cases to `test-setup-detection.sh`.
- Update `test-upgrade-layout.sh` (move-whole, staged change and refs untouched) and `test-setup-guard.sh` (no prompt, no slim).

### Questions for the developer
None — task is fully defined.

