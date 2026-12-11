# Task 850: An update never rewrites a script a live run is reading

**Feature**: none
**Created**: 2026-12-10
**Plan**: 63
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-setup-guard.sh
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

Updating SprintBias while a `work` run is in its polish pass rewrote `sprint.sh`, `pipeline.sh` and `polish.sh` in place: `setup.sh` copies each file with `cp -f`, which keeps the inode. bash reads a running script from its open file as it goes, so the live run resumed in the new file at the old byte offset. The person had to stop the run by hand and rerun polish.

## Done when (automated)

- [x] setup.sh installs each framework file (`safe_copy`, so the `src/` walk and the `.github/` files alike) by writing a temp file in the destination folder and renaming it into place, so a running bash keeps reading the old file; `bash docs/tests/test-setup-guard.sh` holds an installed script open on a file descriptor, updates, and checks the open copy still reads the old bytes while the path reads the new ones.
- [x] setup.sh into a project whose `docs/tmp/run.lock` names a live run (`sprintbias_run_holder`) stops before it writes anything, names the run (kind, scope, pid, start time) and how to go ahead, and leaves the project byte-for-byte unchanged; `bash docs/tests/test-setup-guard.sh`.
- [x] `./setup.sh --force <path>` (the flag before or after the path) installs over a live run, and a stale lock (dead pid) never stops an install; `bash docs/tests/test-setup-guard.sh`.
- [x] After an update every installed `.sh` and `.py` is executable, every other framework file is readable by the group and others as before (no `0600` from the temp file), and no temp file is left beside any framework file, including when a rename fails; `bash docs/tests/test-setup-guard.sh`.

## Signoff (human)

None — a machine proves everything.

## Notes

- Field report: upgrade to 0.0.169 at 22:13 during `work plan 10`'s polish.
- The live-run check is the one status uses; reuse it.
- Decided: rename-into-place replaces copy-in-place for every file `safe_copy` writes, because a rename gives the running bash's open inode a clean exit and makes each write all-or-nothing (the same temp-then-`mv -f` shape `_copy_stamped` already uses).
- Decided: the temp file is made in the destination folder (`mktemp "$dest.XXXXXX"`), because a rename is atomic only within one filesystem.
- Decided: the temp file gets its mode set before the rename (`0644`, plus `+x` for `.sh` and `.py`), because `mktemp` creates `0600` and the install must keep the modes it gives today.
- Decided: setup.sh calls `sprintbias_run_holder` from the source tree's `docs/sprintbias/lib.sh` in a subshell, inside the target folder, because the target may have no lib.sh or an older one without the function, and a subshell keeps lib.sh's settings out of setup.sh.
- Decided: the live-run check runs right after `cd "$TARGET_PATH"`, before detection, migrations and any write, because the guard means nothing once one file has changed.
- Decided: a refused install exits 1 with two lines in `sprintbias_run_lock`'s voice: the live run, then "Let it finish (or stop it: kill <pid>), or rerun with ./setup.sh --force <path>."
- Consequence: `setup.sh` takes `--force`, which installs over a live run; was none (setup.sh took only the target path), because a person must be able to update anyway when they know the run is safe to break.
- Decided: `install.sh` forwards `--force` to setup.sh, because the curl bootstrap is the documented update path and would otherwise have no way past the guard.
- Decided: a symlinked destination is replaced by a regular file, because framework files are setup.sh's to own and a rename never writes through a link.
- Test hint: fake the live run with a background script named `work.sh` that sleeps, write its pid to `docs/tmp/run.lock`, and kill it in the test's cleanup trap.
- The braces around `sprint.sh`, `polish.sh` and `ship.sh` already make bash parse each whole script first; rename-into-place covers every script, including the ones without braces and the ones a run sources later.

## References

setup.sh (the cp -f install loop)
docs/sprintbias/lib.sh (sprintbias_run_holder, sprintbias_run_lock)
install.sh (the call to setup.sh)
docs/sprintbias/guides/test.md (## Edge cases: again and after, a half-finished run)

## Grounding

**Touching:** setup.sh, install.sh, docs/tests/test-setup-guard.sh, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh
**Sources:** `setup.sh` (installer, `safe_copy` and the `src/` walk), `docs/sprintbias/lib.sh` (shared helpers, the run lock), `DOCUMENTATION.md` (manual: how a project updates), `CONTRIBUTING.md` (what ships: setup.sh and install.sh are installers, not mirrored)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (again and after, a half-finished run); `docs/guides/running-tests.md` → unit-script contract
**Terms:**
- None.
**Conflicts:**
- `DOCUMENTATION.md` names `setup.sh` as the update path but has no word on a live run → add one line there: an update waits for a live run, `--force` goes ahead.
- The task named `docs/tests/test-setup-detection.sh` for file modes, but `test-setup-guard.sh` already runs updates into a sandbox and is this task's **Tests** → all checks go in `test-setup-guard.sh`.

## Questions

**Status: READY**

### Already complete
- `_copy_stamped`, `_prepend_md_block` and `_replace_md_block` in `setup.sh` already write through a temp file and `mv -f`.
- `sprintbias_run_holder` in `docs/sprintbias/lib.sh` already reads `docs/tmp/run.lock` and tells a live work/ship run from a stale lock.
- `sprint.sh`, `polish.sh` and `ship.sh` wrap their bodies in braces so bash parses each whole file first.

### Remaining work
- `safe_copy` in `setup.sh` still copies with `cp -f` (same inode); switch it to temp-in-folder, set the mode, rename.
- `setup.sh` takes only a positional path: parse `--force` and add the live-run guard right after `cd "$TARGET_PATH"`.
- `install.sh` forwards `--force`.
- New sections in `docs/tests/test-setup-guard.sh`: open-fd survives update, live-run refusal leaves the project unchanged, `--force` and stale lock install, modes kept and no temp files left.
- One line in `DOCUMENTATION.md` on updating during a live run; a `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `setup.sh` now installs each framework file by writing a temp file beside it and renaming it into place, refuses to update over a live `work`/`ship` run unless given `--force` (which `install.sh` forwards), and keeps install modes. Tests run: `bash docs/tests/test-setup-guard.sh` (145 pass), `bash docs/tests/test-setup-detection.sh` (234 pass, neighbor for the shared temp-file writers).

### Decided
- Decided: fixed the live-run refusal names the command the person ran (install.sh exports SPRINTBIAS_SETUP_CMD, its curl line), because a curl update has no ./setup.sh to rerun with --force
- Consequence: `setup.sh` takes `--force` (before or after the path), which installs over a live run; was none (setup.sh took only the target path), because a person must be able to update anyway when they know the run is safe to break. `install.sh` forwards it.
- Decided: the live-run check sources `src/docs/sprintbias/lib.sh` (the copy this install ships) rather than the source tree's `docs/sprintbias/lib.sh`, because `src/` is the one tree every setup.sh source has (a release-shaped folder carries no root `docs/`), and at a release tag the two are the same file.
- Decided: `safe_copy` writes `mktemp "$dest.XXXXXX"`, sets `0644` (or `0755` for `.sh`, `.py`, or an executable source) and renames with `mv -f`; on any failure it removes the temp file and reports `Failed to copy`, leaving the old file in place.
- Decided: a destination that is a folder fails with a named error, because `mv -f` onto a folder would move the temp file inside it.
- Decided: the other temp-then-rename writers (`_copy_stamped`, the CLAUDE.md/AGENTS.md block writers, `.gitignore`, the state file, README.md) go through one `_sb_mktemp` helper: the framework manual takes `0644`, a person's own file keeps its existing mode (0644 when new), because each of them was landing `0600` from mktemp (the test caught `DOCUMENTATION.md` at `-rw-------`).
- Decided: the refusal prints two lines in `sprintbias_run_lock`'s voice and exits 1, checked right after `cd "$TARGET_PATH"` and before any write.
- Decided: the live-run refusal names the command the person ran: install.sh exports `SPRINTBIAS_SETUP_CMD` (its curl line) and setup.sh prints `${SPRINTBIAS_SETUP_CMD:-./setup.sh} --force <path>`, because a curl update has no ./setup.sh to rerun.

### Tests added
- `test-setup-guard.sh` §10 guards: a script held open on fd 7 still reads its old bytes after an update while the path reads the new ones; every `.sh`/`.py` stays executable and every framework file group- and other-readable; no `<file>.XXXXXX` is left, including when a stubbed `mv` fails the rename (the old file stays); a live fake `work.sh` holding `run.lock` stops the update with exit 1, the run named, the `--force` hint, and a byte-identical project; `--force` after and before the path installs; a stale lock (dead pid) installs.

### Edges found
- Again and after: an earlier install wrote `DOCUMENTATION.md` (and user files rewritten through temp files) as `0600`; fixed through `_sb_mktemp`. A project already at `0600` gets `DOCUMENTATION.md` back to `0644` on its next update; a person's own file keeps the mode it has.
- Input: `--force` before or after the path, both covered.
- Failure: a rename that fails mid-install leaves the old file and no temp file; covered.

### Files changed
- setup.sh
- install.sh
- docs/tests/test-setup-guard.sh
- DOCUMENTATION.md
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-setup-guard.sh · pass

**Breaker**: 46 cases tried · polish

**Polished**: 2026-12-11 · 6 fixed · 2 filed
