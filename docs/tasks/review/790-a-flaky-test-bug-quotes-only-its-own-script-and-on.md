# Task 790: A flaky-test bug quotes only its own script, and one loaded run files one bug

**Feature**: none
**Created**: 2026-12-04
**Plan**: 54
**From plan**: 53
**Depends on**: 789
**Dependents**: 793
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh, docs/tests/test-proof.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each flaky-test bug is meant to show what went wrong with its own script. Today `_sb_polish_suite` cuts one tail from the whole suite log and pastes it into every bug it files, with the suite's exit code. So bugs 15–20 carry identical bodies full of other scripts' failures, and bug 15 says "exited 1" for a script that timed out. Each repeat adds the same fixed note ("1 of 2 runs failed"), so separate events read as copies. When several scripts fail together and pass alone, that is one event, a loaded machine, and it should be one bug that a person can act on.

## Done when (automated)

- [x] A flaky-test bug quotes only its own script's block from the suite log (from its `── docs/tests/<name> ──` header to its `script FAIL (<name>)` line) and that script's own exit code. `bash docs/tests/test-polish-routing.sh`
- [x] When one suite run reports two or more flaky scripts, polish files one bug, "Flaky suite run: N scripts failed together and passed alone", listing each script with its first failing line; it files no per-script bugs for that run. `bash docs/tests/test-polish-routing.sh`
- [x] A single flaky script still files or updates its own `Flaky test: <cmd> (` bug through `sprintbias_flaky_bug`. `bash docs/tests/test-polish-routing.sh`
- [x] Each note on an open flaky bug carries the time of day (`- YYYY-MM-DD HH:MM · <who> · …`) and, from polish, how many scripts failed in that run (`· N scripts failed in the run`), so two events read as two events. `bash docs/tests/test-polish-routing.sh`
- [x] A later loaded run with an open `Flaky suite run:` bug adds one note there (time, count, each script) instead of filing a second bug. `bash docs/tests/test-polish-routing.sh`
- [x] A suite log with no `── <path> ──` header for the script (a custom `TEST_SUITE`) still quotes the whole log's failure lines, as today. `bash docs/tests/test-polish-routing.sh`
- [x] proof's flaky note keeps its shape with the time added, and its existing checks pass on the new note. `bash docs/tests/test-proof.sh`
- [x] `help/polish.md` step 1 says a run with several flaky scripts files one bug. `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Runs after #789, which decides which scripts polish files; this task decides what each bug says. Both change `_sb_polish_suite`.
- `print_block` in run-all.sh writes each script's output as one contiguous block, so a per-script slice is a small cut.
- Decided: the per-script slice runs `sprintbias_tail_block` over the block only, and the exit code comes from that block's `script FAIL (<name>) exit=N` line (a `timed out after Ns` line reads as "timed out after Ns"); with no block, the whole log's tail and the suite's exit code, because a custom suite prints no headers.
- Decided: "two or more flaky scripts in one run" counts the scripts polish files as flaky after #789 (run-all's Flaky list, or polish's own reruns for a custom suite), because that is the list both paths already produce.
- Consequence: a loaded run files one bug titled `Flaky suite run: N scripts failed together and passed alone (polish)`, listing each script's command and its first failing line, was one `Flaky test: <cmd> (polish)` bug per script, because several scripts failing together and passing alone is one event (a busy machine) a person acts on once.
- Decided: an open bug whose title starts `Flaky suite run:` takes later loaded runs as notes, because each run is an event on the same cause, and a fresh bug per run repeats bugs 15–20.
- Decided: the note shape is `- YYYY-MM-DD HH:MM · <who> · F of R runs failed[ · N scripts failed in the run]`; proof runs one command and omits the count, because only polish knows the run's script count. Update `test-proof.sh`'s note matches to the new date-and-time prefix.
- Decided: the count reaches `_sprintbias_flaky_bug_locked` through an optional variable set by the caller (like `SB_RUNS`/`SB_FAILS` today), because proof's call stays unchanged.

## References

docs/sprintbias/scripts/polish-lib.sh (`_sb_polish_suite`)
docs/sprintbias/lib.sh (`sprintbias_flaky_bug`, `_sprintbias_flaky_bug_locked`, `sprintbias_tail_block`)
docs/tests/run-all.sh (`print_block`)
docs/sprintbias/scripts/proof.sh (its `sprintbias_flaky_bug` call)
docs/sprintbias/help/polish.md (step 1)
docs/tests/test-polish-routing.sh (Test 7)
docs/tests/test-proof.sh (flaky-bug notes)

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/help/polish.md, docs/tests/test-polish-routing.sh, docs/tests/test-proof.sh, CHANGELOG.md
**Uses:** docs/tests/run-all.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/create-bug.sh, docs/bugs/.TEMPLATE-bug.md
**Sources:** `docs/sprintbias/lib.sh` (shared helpers: flaky-bug filing and notes), `docs/sprintbias/scripts/polish-lib.sh` (the polish suite step), `docs/sprintbias/help/polish.md` (the polish command's help), `docs/guides/running-tests.md` (run-all's block and Flaky output), `CHANGELOG.md` (user-facing change log)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help-text wording for polish.md step 1; `docs/guides/running-tests.md` → the run-all block format (`── <path> ──` … `script FAIL (<name>)`) the slice reads
**Terms:**
- None.
**Conflicts:**
- #789 and this task both change `_sb_polish_suite` and `help/polish.md` → this task waits on #789 (Depends on) and builds on its flaky list.
- proof shares `_sprintbias_flaky_bug_locked`, so the note's new time prefix reaches proof's notes and `test-proof.sh` matches → the note change covers both callers and the test updates in this task.

## Questions

**Status: READY**

### Already complete
- `sprintbias_flaky_bug` / `_sprintbias_flaky_bug_locked` (lib.sh) file or note one `Flaky test: <cmd> (` bug per command under a lock; a single flaky script already goes through it.
- `print_block` (run-all.sh) writes each script as one block from `── <path> ──` to its `script FAIL (<name>) exit=N` or `timed out after Ns` line.
- Gap: `_sb_polish_suite` (polish-lib.sh) cuts one `sprintbias_tail_block` from the whole log and passes it, with the suite's `$rc`, to every flaky bug; the note is `- YYYY-MM-DD · who · F of R runs failed`, no time and no script count; no grouped bug exists.

### Remaining work
- A per-script slice of the suite log (block tail and its own exit code), whole-log fallback when the block is missing.
- Polish files one `Flaky suite run: N scripts …` bug (or notes the open one) when two or more scripts are flaky in a run; one flaky script keeps `sprintbias_flaky_bug`.
- Note shape gains `HH:MM` and, from polish, the run's failed-script count; update `test-proof.sh` matches.
- Test 7 in `test-polish-routing.sh`: a stub suite log with run-all style blocks for two scripts proves the slice, the own exit code, the grouped bug, its later note, and the single-script path.
- `help/polish.md` step 1 and a `### Changed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: Polish's flaky-test bugs now quote each script's own block and exit code, a run with several flaky scripts files one "Flaky suite run:" bug (later loaded runs note it), and every flaky note carries the time of day plus, from polish, the run's failed-script count.

Tests run: `bash docs/tests/test-polish-routing.sh` (118 passed), `bash docs/tests/test-proof.sh` (407 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`.

New tests guard: Test 11 in test-polish-routing.sh guards bugs 15–20's failure (whole-suite tail and suite exit code pasted into every bug, one bug per script on a loaded run): per-script slice, own exit code, timed note with count, grouped bug, its later note, and the no-header fallback; Test 10's new two-Flaky case guards the run-all path grouping. test-proof.sh's `note` helper guards proof's timed note shape (no count).

### Decided
- Consequence: a loaded run files one bug titled `Flaky suite run: N scripts failed together and passed alone (polish)`, listing each script's command, how it failed and its first failing line, was one `Flaky test: <cmd> (polish)` bug per script, because several scripts failing together and passing alone is one event a person acts on once.
- Decided: the lock loop moved into `_sprintbias_flaky_lock FN …`, and filing into `_sprintbias_flaky_file`, so the per-command and the grouped bug share one lock, one open-bug lookup and one template fill.
- Decided: a non-numeric failure (`timed out after Ns`) reads "The failing run timed out after Ns." instead of "exited …", because "exited timed out" misreads.
- Decided: the note says "1 script failed in the run" in the singular, because "1 scripts" reads as a typo.
- Decided: the grouped note ends with the run's flaky commands (`· cmd, cmd`), so each event names its scripts.
- Decided: "scripts failed in the run" counts every script the run first reported failed (Failed plus Flaky for run-all; every named script for a custom suite), because that is what shows how loaded the run was.
- Decided: Test 11 is a new test rather than an extension of Test 7, because Test 7 guards the rerun count (#780) and a new block suite keeps each test to one question.

### Edges found
- format: a custom suite printing run-all style `── docs/tests/<name> ──` blocks gets the per-script slice too; one with no headers keeps the whole-log tail and the suite's exit code.
- format: a block with no closing `script FAIL (<name>)` line runs to the end of the log (the existing `_sb_runall_block` rule).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/polish.md
- docs/tests/test-polish-routing.sh
- docs/tests/test-proof.sh
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-polish-routing.sh; bash docs/tests/test-proof.sh · pass

**Breaker**: 10 cases tried · polish

**Polished**: 2026-12-05 · 7 fixed · 0 filed
