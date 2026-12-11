# Task 854: Polish reads any suite's exit code, and the summary format it parses is documented

**Feature**: none
**Created**: 2026-12-10
**Plan**: 63
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-polish-routing.sh, bash docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Polish parses a particular suite summary (`▸ Suite: N passed, M failed (of T scripts)`, a `Failed:` list, `── …/name ──` headers, `▸ script FAIL (name)` lines) to route failures to lanes. No shipped runner prints it and no doc describes it, so a project with pytest, jest or its own script gets weaker routing without knowing why, and one team reverse-engineered the awk to write its own runner.

## Done when (automated)

- [x] Polish reads any TEST_SUITE's exit code first: 0 is green and non-zero is red, with the output's failure lines (or its last lines) as the cause. The run-all summary, when present, only sharpens which scripts failed; a log whose summary lists nothing under Failed but whose exit code is non-zero reads red with its tail as the cause. `bash docs/tests/test-polish-routing.sh` covers a plain pytest-style red log, a plain green log, the summary format green and red, and a summary with nothing under Failed and a non-zero exit.
- [x] Polish routes a failing suite to the lane whose task files the output names, reading the file names that pytest (`tests/test_x.py::test_y`), jest (`FAIL src/x.test.js`) and go test (`x_test.go:12:`, `FAIL<TAB>module/pkg`) print. Output that names no lane's file goes to the first lane, which is the one shared lane. `bash docs/tests/test-polish-routing.sh` has one fixture per runner that lands on the second lane, plus one that names no file and lands on the first lane.
- [x] `help polish` describes the optional summary format in a few lines: the `▸ Suite: N passed, M failed (of T scripts)` line, `  Failed:` and `  Flaky (` lists of `    - name` entries, `── …/name ──` block headers and `▸ script FAIL (name) exit=N` lines. It also says that any suite works without that format, by exit code. guides/test.md points at `help polish` for it in one line. `bash docs/tests/test-docs.sh` asserts both.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Shipping a generic run-all runner is an option; prefer reading common output first, since most projects already have a suite command.
- Decided: read common runner output, and ship no runner, because most projects already have a suite command, and a second runner adds context cost and upkeep.
- Decided: the exit code is the verdict, and the summary only names scripts, because every runner sets an exit code and run-all.sh exits 0 when the only failures are flaky. A summary that disagrees with its own exit code is a broken run, and reading it as red is the safe call.
- Decided: "one shared lane" is the existing fallback (the first lane in `sprintbias_polish_pass`'s routing in `polish-lib.sh`), because a new lane would mean a new AI session and more cost for output that names no file.
- Decided: pull the file names into the routing text that `sprintbias_member_hit` reads (pytest `path::`, jest `FAIL path`, go `file_test.go:N:` and the package path after `FAIL\t`), because `sprintbias_tail_block` keeps only lines that contain FAIL, ✗, not ok or Error. Go's `x_test.go:12:` lines carry none of those, so today they never reach the routing check. Also match a go package path against a member's directory.
- Hint: a test drives `_sb_polish_suite` with a fake `TEST_SUITE` script that prints canned pytest, jest or go output and exits 1 or 0, the way Test 7 and Test 11 do (`suite()`, `t/blocks.sh`). Routing can be tested by calling the routing step with two member task files.

## References

docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/help/polish.md
docs/sprintbias/guides/test.md
docs/tests/test-polish-routing.sh
docs/tests/test-docs.sh
docs/tests/run-all.sh

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/help/polish.md, docs/sprintbias/guides/test.md, docs/tests/test-polish-routing.sh, docs/tests/test-docs.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/run-all.sh
**Sources:** `docs/sprintbias/scripts/polish-lib.sh` (how polish reads the suite and routes failures to lanes), `docs/sprintbias/help/polish.md` (the user-facing polish contract), `docs/sprintbias/guides/test.md` (the shipped test guide), `docs/guides/running-tests.md` (the test ladder and the unit-script contract)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (one check per runner format and per green, red and mismatch case); `docs/sprintbias/guides/doc-style.md` (help and guide wording); `CLAUDE.md` → Development rules stay in development files (help/polish.md and guides/test.md ship, so they describe the format in general terms and leave out this repo's run-all.sh path).
**Terms:**
- None.
**Conflicts:**
- In `_sb_polish_suite` and `_sb_polish_runall`, a run-all summary overrides the exit code (nothing under Failed counts green even when the exit is non-zero), which conflicts with the exit-code-first outcome → exit code first, as Decided in Notes. `help polish` step 1 ("nothing under Failed counts green") is reworded to match.
- The project map says the test scripts end `Results: N passed, M failed`, a line polish does not parse. → No change: run-all.sh's `▸ Suite:` summary is the format polish reads, and this task documents it.

## Questions

**Status: READY**

### Already complete
- `_sb_polish_suite` (polish-lib.sh): a suite with no summary is green on exit 0. On red it reruns each `script FAIL (name)` script once, alone, and falls back to `sprintbias_tail_block` (failure lines, else the last 20 lines) as the cause, with "exited N with no output" when the log is empty.
- `_sb_runall_summary` and `_sb_polish_runall` parse the `▸ Suite:` line and the Failed and Flaky lists. `_sb_runall_block` reads `── …/name ──` blocks, and `_sb_polish_flaky_add` reads `exit=N`.
- `sprintbias_polish_pass` already sends the suite failure to the lane whose member paths `sprintbias_member_hit` finds in it, by full path or by a basename of 4+ characters, and to the first lane otherwise. So pytest and jest file paths that show up on FAIL lines already route.
- `help polish` step 1 names the `▸ Suite:` summary, `Failed:`, `Flaky (` and `script FAIL (<name>)`. It does not name the block headers or `exit=N`, and it does not say the format is optional.

### Remaining work
- When a summary is present, the exit code decides the verdict: with a non-zero exit and nothing under Failed, the run reads red and the cause is the tail.
- Feed the file names that pytest, jest and go test print (including go's `x_test.go:N:` lines and the package path) into the routing check, and match a go package path to a member's directory.
- Add fixtures to test-polish-routing.sh: a plain pytest log red and green, a summary green and red, a summary that disagrees with its exit code, and one routing case each for pytest, jest, go and a log that names no file.
- Write a short paragraph on the optional summary format in help/polish.md, add a one-line pointer in guides/test.md, add assertions for both to test-docs.sh, and add a CHANGELOG bullet under Unreleased → Changed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Polish now takes any suite's exit code as the verdict, routes a failure by the file names pytest, jest and go test print, and `help polish` documents the optional summary format.

Tests run: `bash docs/tests/test-polish-routing.sh` (215 passed, 0 failed; new Test 14), `bash docs/tests/test-docs.sh` (no drift; new suite-format assertions).

### Decided
- Decided: fixed help polish's summary example now reads 5 passed (a flaky script counts as passed) and says where each line starts, because a summary copied with the page's two-space indent was silently ignored by the parser
- Decided: fixed a script the suite summary names outside docs/tests/ now goes to the fix by its real path (block header, else a test root, else the whole suite reruns), because it went as docs/tests/<name>, a missing file, so every repair rerun failed
- Decided: the exit code is the verdict, and a summary script under Failed reads red even on exit 0, because a summary that disagrees with its exit code is a broken run and red is the safe call.
- Decided: a summary with nothing under Failed and a non-zero exit takes the log's failure lines (else its last lines) as the cause, not the empty Failed block, because the empty block tells the fix nothing.
- Decided: `_sb_suite_files` pulls `path.ext::` / `path.ext:N` (pytest, go, most runners), `FAIL path` (jest) and `package <path>` (go's `FAIL<TAB>path`) into SB_SUITE_FILES, which rides along only in the routing text, because the fix prompt already carries the failure lines and the file list is noise there.
- Decided: `sprintbias_member_hit` matches a `package <path>` line when it equals or ends in `/<dir>` of a member path, because go names packages by module path, never by a file the task touched.
- Decided: the routing loop moved into `_sb_polish_route` so a test can call it with two member files; `sprintbias_polish_finish` also routes a suite that names no script by SB_SUITE_FILES, because the same output deserves the same routing there.
- Decided: the help example uses `── tests/test-a.sh ──` rather than this repo's run-all path, because help/polish.md ships and the block finder only needs `/<name> ──`.
- Decided: the one-line pointer in guides/test.md is a plain fact under ## Proving work, not a new rule, because the task's Done when asks for it and it changes no existing rule.
- Decided: fixed a script the summary names outside docs/tests/ going to the fix as `docs/tests/<name>` (a path that does not exist, so every repair rerun failed); `_sb_runall_path` takes the path from its `── PATH ──` header, else a test root, else the fix reruns the whole suite, because help polish now offers the summary to any project.
- Decided: fixed the help polish summary example, which read `4 passed` beside one flaky script (a flaky script counts as passed, so 5), and said nothing of indent (a summary copied with the page's two-space indent was silently ignored); it now says where each line starts, because the parser anchors `▸ Suite:` and `──` at the line start.

### Edges found
- Format: go's `x_test.go:12:` lines carry no FAIL/Error word, so `sprintbias_tail_block` dropped them before routing; now they reach routing through SB_SUITE_FILES.
- Mismatch: `▸ Suite: … 0 failed` with exit 2 read green before; now red with the tail.
- Malformed: `10.0.0.1:8080` is not taken as a file (an extension must start with a letter).

### Files changed
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/polish.md
- docs/sprintbias/guides/test.md
- docs/tests/test-polish-routing.sh
- docs/tests/test-docs.sh
- CHANGELOG.md

New tests guard: Test 14 in test-polish-routing.sh guards a summary with nothing under Failed reading green on a non-zero exit, and go output never reaching routing; the test-docs.sh block guards the suite format going undocumented again.

**Proof**: 2026-12-11 · bash docs/tests/test-polish-routing.sh && bash docs/tests/test-docs.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 6 fixed · 2 filed
