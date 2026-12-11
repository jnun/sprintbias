# Task 861: A release ships only from a green full suite and a working fresh install

**Feature**: none
**Created**: 2026-12-10
**Plan**: 64
**From plan**: none
**Depends on**: 851, 858
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-release-tag.sh, bash docs/tests/test-run-all.sh, bash docs/tests/test-run-all-summary.sh
**Refined**: 0
**Reworked**: 0

## Problem

`./release.sh` mirrors docs/ into src/ and bumps the version without running any test, and the fresh-install check in CONTRIBUTING.md is a manual step. Release 0.0.169 shipped with four red suite scripts. With faster tests the gate costs minutes, so a release can require it every time.

## Done when (automated)

- [x] A full `bash docs/tests/run-all.sh` (unit or `--emit`) that ends green writes `docs/tmp/run-all.pass` holding the release fingerprint (`sb_release_fingerprint`); a red, stopped (`--fail-fast`) or `--list` run removes or leaves no stamp; `bash docs/tests/test-run-all-summary.sh`.
- [x] `./release.sh` mirrors only after a full suite passed on the files it is about to mirror: a stamp matching the current fingerprint is taken as green with one line; a missing or stale stamp makes release.sh run `bash docs/tests/run-all.sh` itself; a red suite stops the release before the mirror, names the failing scripts, and leaves src/ and src/VERSION unchanged; `bash docs/tests/test-release-tag.sh` (fresh stamp, stale stamp, red suite).
- [x] After the mirror and the existing gates, release.sh installs the new src/ into a temp folder with setup.sh and runs `./sprint.sh status` and `./sprint.sh --version` there; a failure prints the install output, removes the temp folder, and exits before the version bump and changelog roll; `bash docs/tests/test-release-tag.sh` (passing install, broken install).
- [x] `./release.sh --dry-run` reports the suite gate (stamp green, or the suite would run) and the install gate (would run) and runs neither; it still changes no file; `bash docs/tests/test-release-tag.sh`.
- [x] CONTRIBUTING.md step 5 and `docs/guides/running-tests.md` ## Fresh Install say release.sh runs both gates, in place of the manual install commands; `bash docs/tests/test-release-tag.sh` greps both.

## Signoff (human)

## Notes

- Dev-only: release.sh, run-all.sh and CONTRIBUTING.md never ship, so there is no CHANGELOG entry.
- Decided: one helper `sb_release_fingerprint` in `docs/tests/lib-release-src.sh` is sourced by both run-all.sh (writer) and release.sh (reader), because writer and reader must hash the same files the same way.
- Decided: the fingerprint hashes (git hash-object, bytes plus executable bit, as `sprintbias_tree_fingerprint` in polish-lib.sh does) docs/sprintbias/ minus tmp/ and bytecode, docs/tests/, the `docs/*/.TEMPLATE-*` files, setup.sh, sprint.sh, DOCUMENTATION.md, GETSTARTED.md and src/.github/; it leaves out src/ mirrors, CHANGELOG.md and work items (tasks, plans, bugs), because those never change what ships or what the suite proves, and including task files would stale the stamp on every task edit.
- Decided: outside a git work tree the fingerprint is empty and release.sh always runs the suite, because a gate that cannot verify a stamp runs the check.
- Decided: the suite gate runs before Step 2 (mirror), on the live files; the install gate runs after Step 4 and before Step 5 (bump), so neither failure bumps the version; `--no-bump` runs both gates too.
- Decided: no bypass flag, because a release from a red suite is the failure this task removes (0.0.169 shipped four red scripts).
- Decided: the install gate installs with the repo's own `./setup.sh <tmpdir>` into `mktemp -d`, unsets inherited `SPRINTBIAS_*`, and removes the folder on every exit path via trap, because the Known edges Environment entry says inherited `SPRINTBIAS_*` changes command paths.
- Decided: test-release-tag.sh proves the real-run gates on a fixture copy of the repo (`sb_release_src` plus release.sh and a stub `docs/tests/run-all.sh` that exits 0 or 1 and writes or skips the stamp), never on this checkout, because test-release-tag.sh runs inside run-all.sh and a real release from it would recurse into the suite and rewrite src/.
- Decided: `--version` comes from #851 (listed under Depends on), so the smoke runs both commands from the start.

## References

release.sh
docs/tests/run-all.sh
docs/tests/lib-release-src.sh
CONTRIBUTING.md

## Grounding

**Touching:** release.sh, docs/tests/run-all.sh, docs/tests/lib-release-src.sh, docs/tests/test-release-tag.sh, docs/tests/test-run-all.sh, CONTRIBUTING.md, docs/guides/running-tests.md
**Uses:** setup.sh, sprint.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/lib.sh
**Sources:** `CONTRIBUTING.md` (repo map and change steps; step 5 changes), `docs/guides/running-tests.md` (test ladder: full suite before a release; ## Fresh Install changes)
**Standards:** `docs/guides/running-tests.md` → full suite at plan close and before a release, ## Fresh Install; `docs/sprintbias/guides/test.md` → targeted Tests per task; CLAUDE.md → ## Human-owned actions (release.sh stays the maintainer's to run)
**Terms:**
- None.
**Conflicts:**
- CONTRIBUTING.md step 5 and running-tests.md ## Fresh Install describe the install check as a manual step after `./release.sh` → release.sh runs it; both docs are updated in this task.
- The task listed `bash docs/tests/test-docs.sh` for the CONTRIBUTING wording, but test-docs.sh never reads CONTRIBUTING.md → test-release-tag.sh greps it instead.
- CLAUDE.md keeps `./release.sh` the human's → the worker tests release.sh only through `--dry-run` and the fixture copy, never a real run on this checkout.

## Questions

**Status: READY**

### Already complete
- release.sh already mirrors, verifies the mirror byte for byte, and gates the distribution (legacy refs, orphan dirs, git-ignored shipped files) before the bump in Step 5; a failing gate exits with src/VERSION unchanged.
- `--dry-run` already previews the mirror, gates, version and changelog and changes no file; test-release-tag.sh proves that with a snapshot.
- `sb_release_src` in lib-release-src.sh already builds a release-shaped folder from the live tree, the base for a fixture.
- `sprintbias_tree_fingerprint` (polish-lib.sh) is a working model for the fingerprint.
- Nothing yet for the gates: release.sh never runs a test or an install, and run-all.sh writes no stamp (it ends with exit 0/1 only).

### Remaining work
- Add `sb_release_fingerprint` to lib-release-src.sh; run-all.sh writes `docs/tmp/run-all.pass` on a green full run and removes it otherwise.
- release.sh: suite gate before the mirror (fresh stamp or run the suite; red stops, failing scripts named); install gate after Step 4 (setup.sh into a temp folder, `status` and `--version`); dry-run reports both and runs neither.
- Extend test-run-all.sh (stamp written, removed) and test-release-tag.sh (fixture: fresh, stale, red, broken install, dry-run lines, doc greps).
- Update CONTRIBUTING.md step 5 and running-tests.md ## Fresh Install.

### Questions for the developer
None — task is fully defined.
- Decided: this task no longer waits on #860, because #860 trims the suite after every task that adds cases lands, this one included; the gate works at any suite speed.

## Completed

**Summary**: `./release.sh` now mirrors only after a green full suite on the files it ships (a current `docs/tmp/run-all.pass` stamp, or it runs the suite itself) and bumps only after `setup.sh` installs the new `src/` into a temp folder where `status` and `--version` run.

Tests run: `bash docs/tests/test-release-tag.sh` (39 passed), `bash docs/tests/test-run-all.sh` (103 passed), `bash docs/tests/test-commands.sh`, `./release.sh --dry-run`.

New tests guard:
- test-run-all.sh "release stamp": only a green full run writes the stamp; red, `--fail-fast` and no-git runs leave none; `--list` leaves it alone; a framework edit changes the fingerprint, a task or CHANGELOG edit keeps it.
- test-release-tag.sh fixture: a fresh stamp is one green line and no suite run; a stale stamp runs the suite and ships; a red suite stops before the mirror, names the script, leaves src/ unchanged; a broken install prints its output, keeps VERSION and CHANGELOG, and leaves no temp folder; the dry run reports both gates and runs neither; both docs name the gates.

### Decided
- Decided: fixed Tests field and the stamp Done when line now name test-run-all-summary.sh beside test-run-all.sh, because #883 split test-run-all.sh and moved the release-stamp checks there, so the Tests run no longer reached them
- Decided: run-all.sh takes the fingerprint as the run starts and writes it only on a green end, because a file edited mid-run must leave a stale stamp, never a green one for code the suite did not see.
- Decided: a real run removes the old stamp at its start, and `--list`/`--live` leave it alone, because neither runs the suite; Ctrl-C then leaves no stamp too.
- Decided: outside a git work tree run-all.sh writes no stamp, because an empty fingerprint proves nothing; release.sh then always runs the suite.
- Decided: release.sh keeps the suite output in `docs/tmp/release-suite.log` and prints only the failing scripts from run-all's Failed: block, because the full suite output is too long to read inline.
- Decided: the install gate reports which step failed (setup, status, or --version) above that step's output, because the step tells the maintainer where to look.
- Decided: running-tests.md ## Fresh Install and its checklist line 7 are rewritten as the task's Done when asks; they describe the release procedure, and no rule or Check: line changed.

- Decided: the Tests field names test-run-all-summary.sh beside test-run-all.sh, because #883 moved the release-stamp checks there and test-run-all.sh alone no longer proves the stamp.

### Files changed
- release.sh
- docs/tests/run-all.sh
- docs/tests/lib-release-src.sh
- docs/tests/test-release-tag.sh
- docs/tests/test-run-all.sh
- CONTRIBUTING.md
- docs/guides/running-tests.md

**Proof**: 2026-12-11 · bash docs/tests/test-release-tag.sh && bash docs/tests/test-run-all.sh · pass

**Breaker**: 17 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed
