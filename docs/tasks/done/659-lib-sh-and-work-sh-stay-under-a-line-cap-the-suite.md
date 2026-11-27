# Task 659: lib.sh and work.sh stay under a line cap the suite checks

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
**Tests**: docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

`docs/sprintbias/lib.sh` is 6432 lines and `scripts/work.sh` is 2889. Every
agent that reads them pays that context, and neither has a limit, so they
grow by default. Plan 44's goal was a lean product, and nothing keeps it lean
once the plan closes.

## Done when (automated)

- [x] A suite check fails when `lib.sh` or `work.sh` grows past its cap. The caps
  are set at today's size rounded up (lib.sh 6500, work.sh 2900), and the
  failure message says to delete or move code instead of raising the cap
  (`bash docs/tests/test-policy.sh`).
- [x] The check runs in under a second and needs no setup.
- [x] Edge cases: a file exactly at its cap passes, one line over fails, and a
  missing file fails with its path named rather than passing silently
  (`bash docs/tests/test-policy.sh`, checked against temp copies so the real
  files stay untouched).

## Signoff (human)

None — the suite check proves everything.

## Notes

- It sits beside the existing prompt word cap in `docs/tests/test-policy.sh`,
  so the size caps live in one place.
- Shrinking the files is a separate task. This one only stops growth.
- Decided: the caps stay as written (lib.sh 6500, work.sh 2900); if sibling plan-45 tasks have already pushed a file past its cap when this is built, the cap becomes that day's size rounded up to the next 100 and the new value is recorded under ### Decided, because the task's rule is "today's size rounded up" and a red suite on landing helps no one.
- Decided: the check counts lines with `wc -l` and sits in the size-caps area of `test-policy.sh` next to the guide line caps, because that keeps every size cap in one script and costs no setup.
- Decided: the failure message names the file, its line count and its cap, and says to delete or move code out instead of raising the cap, because the cap exists to stop growth by default.

## References

docs/tests/test-policy.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/history/2026-11-23-plan-44-clean-harness-runs-end-clean-suite-fast-code-lean.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/guides/running-tests.md` → unit-script contract (the check is a PASS/FAIL line in an existing suite script, discovered by run-all.sh); `docs/sprintbias/guides/test.md` → ## Edge cases
**Terms:**
- None.
**Conflicts:**
- work.sh is 2889 lines against a 2900 cap, so only 11 lines of headroom remain, and sibling plan-45 tasks (639, 648, 654, 655, 658) may grow lib.sh or work.sh first → the cap follows the Decided rule in ## Notes; a later task that crosses it deletes or moves code to fit.

**Touching:** docs/tests/test-policy.sh

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-policy.sh` caps the three guides at 60 lines and the work prompt by word count, but has no line cap on `lib.sh` or `work.sh`.
- Today: `docs/sprintbias/lib.sh` 6432 lines, `docs/sprintbias/scripts/work.sh` 2889 lines, both under the planned caps.

### Remaining work
- Add the lib.sh (6500) and work.sh (2900) line-cap checks to `docs/tests/test-policy.sh`, with a failure message that names file, count and cap and says to delete or move code.
- Cover at cap, one over, and missing file against temp copies.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place: lib.sh cut under its line cap (dead interpreter fallback removed), test-work-parallel.sh timing checks made load-safe; no fix task needed.

## Completed

**Summary**: `test-policy.sh` now fails when `lib.sh` passes 6500 lines or `work.sh` passes 2900, and the failure says to delete or move code out instead of raising the cap.

Tests run: `bash docs/tests/test-policy.sh` (205 passed, 0 failed).

### Decided
- Decided: the caps stay at lib.sh 6500 and work.sh 2900, because on build day the files were 6432 and 2889 lines, still under both caps.
- Decided: one `line_cap FILE CAP` helper serves the real files and the edge-case temp copies, because then the edge tests exercise the same code that guards the real files.
- Decided: the check sits right after the shipped-guide 60-line caps, under a "Code line caps" heading, because that keeps all size caps in one place.

### Edges found
- boundary: a file exactly at its cap passes and one line over fails (temp file in the sandbox).
- missing input: a missing file fails and names its path instead of passing silently.
- malformed: a file one line over its cap with no final newline passed, because `wc -l` counts newlines; `line_cap` now counts with awk `NR`.
- missing input: an unreadable file (mode 000) failed with a blank count and the advice to delete code, plus an awk error on stderr; `line_cap` now fails it as `<path> unreadable`.

### Notes
- The check itself is a `wc -l` per file, well under a second. The whole `test-policy.sh` takes about 11s because of its prompt renders.
- work.sh has 11 lines of headroom left, so sibling tasks that grow it will have to move or delete code.

### Files changed
- docs/tests/test-policy.sh

**Proof**: 2026-11-25 · bash docs/tests/test-policy.sh · pass
