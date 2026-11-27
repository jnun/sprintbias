# Task 655: A failed proof keeps the failing lines, not only the last 20

**Feature**: none
**Created**: 2026-11-24
**Docs**: none
**Plan**: 45
**From plan**: 44
**Depends on**: none
**Held**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-command.sh
**Refined**: 0
**Reworked**: 0

## Problem

When `./sprint.sh proof` fails, the task's `## Test log` keeps only the last 20
lines of output (`sprintbias_tail_block`). Suite scripts end with a summary,
so the FAIL lines that explain the failure are usually cut off. Task #645's
proof failed once under load, and which checks failed can no longer be
known.

## Done when (automated)

- [x] A failed proof's `## Test log` entry holds every line that reads as a
  failure (`FAIL`, `✗`, `not ok`, `Error`), in order, up to 30 of them, plus
  the output's last non-empty line as the summary
  (`bash docs/tests/test-proof-command.sh`, a new case whose failure lines sit
  well before the last 20).
- [x] The entry stays bounded: at most 40 lines however long the output is,
  with one line saying how many failure lines were left out when the cap
  cuts (`bash docs/tests/test-proof-command.sh`, a case with 100 FAIL lines).
- [x] Output with no failure lines falls back to the plain last-20 tail, as
  today (`bash docs/tests/test-proof-command.sh`, the existing `line30` case
  still passes).
- [x] Code-fence escaping and CR stripping still hold for the kept lines
  (`bash docs/tests/test-proof-command.sh`, a failure line starting with
  three backticks).
- [x] The flaky-test bug body uses the same block and no longer says "Its
  last 20 lines" (`bash docs/tests/test-proof-command.sh`, the #585 flaky
  case).

## Signoff (human)

None — a machine proves everything.

## Notes

- `sprintbias_tail_block` (docs/sprintbias/lib.sh) is also used for
  `SB_FAIL_TAIL` in `sprintbias_run_reruns`. A flaky run benefits the same
  way, so change it once there.
- Keep the code-fence escaping it already does.
- Decided: failure lines match case-sensitively on `FAIL`, `✗`, `not ok` and
  `Error` as substrings, because those are the forms the suite scripts and
  common runners print, and case-sensitive matching keeps words like
  "failover" or "error-free" prose out.
- Decided: keep the first 30 failure lines (the earliest failure is usually
  the cause), then a `… N more failure lines` line when cut, then the last
  non-empty line unless it is already kept, because that fits the 40-line
  bound with room and reads in output order.
- Decided: change `sprintbias_tail_block` itself (callers unchanged), because
  proof.sh and the flaky bug both read it and task #659 caps lib.sh's size.

## References

docs/sprintbias/lib.sh (sprintbias_tail_block, sprintbias_run_reruns, flaky bug body)
docs/sprintbias/scripts/proof.sh (failure path)
docs/tests/test-proof-command.sh

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (agent instructions; ## Human-owned actions)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, the cases each new test covers (empty, one, many, malformed; neighbors); `docs/sprintbias/guides/build.md` → ## Every change, the build rules.
**Terms:**
- None.
**Conflicts:**
- None found.

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-proof-command.sh

## Questions

**Status: READY**

### Already complete
- `sprintbias_tail_block` (docs/sprintbias/lib.sh:2752) keeps the last 20 lines, strips CR and escapes fence lines; proof.sh:128 writes it to ## Test log on a failure.
- `sprintbias_run_reruns` sets `SB_FAIL_TAIL` from the same function; the flaky bug body (lib.sh:2861) introduces it as "Its last 20 lines".
- test-proof-command.sh covers the plain tail (`line30`, line 114) and the flaky bug's last line (`flake25`, line 190); no case has failure lines outside the last 20.

### Remaining work
- Teach `sprintbias_tail_block` to keep failure lines plus the summary line, bounded at 40, falling back to the tail when none match.
- Reword the flaky bug's "Its last 20 lines" lead-in to fit.
- Add the new cases to test-proof-command.sh.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place: lib.sh cut under its line cap (dead interpreter fallback removed), test-work-parallel.sh timing checks made load-safe; no fix task needed.

## Completed

**Summary**: `sprintbias_tail_block` now keeps a failing run's failure lines (first 30, a count of the rest) and its last non-empty line, falling back to the last 20 lines when none match, so proof's `## Test log` and the flaky-test bug show why a run failed. Tests run: `bash docs/tests/test-proof-command.sh` (149 passed), `bash docs/tests/test-promote-break.sh` (108 passed), `./sprint.sh validate --commands`.

### Decided
- Decided: one awk pass over the CR-stripped output keeps failure lines, the last non-empty line and a 20-line ring for the fallback, because it reads the file once and keeps lib.sh small (task #659).
- Decided: the flaky bug's lead-in reads "Its failing output:", because the block is either failure lines or a tail and that reads true for both.
- Decided: the cut line reads `… N more failure lines` and the summary still follows it when the last line is itself a cut failure line, because the summary is the reader's count.

### Edges found
- empty: output with no lines logs an empty block (no tail), as before.
- many: 100 FAIL lines → 32 lines (30 + cut line + summary).
- malformed: a failure line opening with a fence and ending in CR is escaped and stripped.
- neighbors: `help proof`, the `proof.sh` header and `docs/guides/command-matrix.md` still said a failure logs "the last 20 lines"; they now describe the failure lines (first 30, a count of the rest, the last line; else the last 20).
- neighbors: lowercase "failover"/"error-free" prose is not kept; a summary line that is itself a kept failure line is not repeated.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-proof-command.sh
CHANGELOG.md

### Rules checked
- Failure lines kept in order, up to 30, plus the last non-empty line as summary — pass (docs/sprintbias/lib.sh:2850-2859; test docs/tests/test-proof-command.sh:126-140 has failure lines 40+ lines before the end, and they are kept in order)
- Entry stays bounded, with one line counting the cut — pass (lib.sh:2853,2858; the 100-FAIL case gives 32 lines: 30 + `… 70 more failure lines` + summary; at most 32 lines for any input, under the 40 cap)
- No failure lines falls back to the plain last-20 tail — pass (lib.sh:2849,2856; the ring buffer gives the same output as the old `tail -n 20`; `line30` and `flake6`/`flake5` trim cases still pass)
- Code-fence escaping and CR stripping kept for the kept lines — pass (lib.sh:2848,2860; the `\``` ✗ fenced` line with CR is escaped and stripped, and the fence count stays even)
- Flaky bug body uses the same block and drops "Its last 20 lines" — pass (lib.sh:2968 now reads "Its failing output:"; tests at test-proof-command.sh:223-224)
- Decided: case-sensitive substring match — pass (lib.sh:2851; `failover`/`error-free` are left out, test :139). Known side effect: a passing line whose name holds `Error` (e.g. `PASS: Error line kept` in this very suite) is kept as a "failure line". That is noise inside the bound, not a broken Done-when item.
- Decided: summary not repeated when it is already a kept failure line, and printed when it is a cut one — pass (lib.sh:2850,2853,2859)
- Decided: change `sprintbias_tail_block` itself and leave callers alone — pass (proof.sh and `sprintbias_run_reruns` lib.sh:2884 are unchanged)
- Empty output — pass (lib.sh:2856: NR=0 prints nothing, same as before)
- Byte-safe on non-UTF-8 output (LC_ALL=C across tr/awk/sed; `✗` and `…` match as byte strings) — pass (lib.sh:2848,2860)
- Shipped file carries no dev-only text (`ship.sh`, `src/`, `CONTRIBUTING`, "this repo") — pass (lib.sh:2842-2861, 2920, 2968)
- User-facing change logged under Unreleased — pass (CHANGELOG.md, the `./sprint.sh proof` bullet under Changed)
- Proof line passed — pass (`bash docs/tests/test-proof-command.sh` rerun now: 149 passed, 0 failed)

**Proof**: 2026-11-25 · bash docs/tests/test-proof-command.sh · pass
