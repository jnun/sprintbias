# Task 798: Unfinished turn-limit passes report failure

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-turn-limit.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

A headless pass that hits its turn limit is continued up to twice by `_sprintbias_continue` in `docs/sprintbias/lib.sh`. When the last continuation also stops at the limit, the function prints "the next run picks it up" and then returns that pass's exit status. A Grok pass cut off at its turn limit exits 0, so every caller that reads the exit status of `sprintbias_run` (plan start, gate, polish, plan think) reads unfinished work as a finished pass.

## Done when (automated)

- [x] When the last continuation still ends at the turn limit, `_sprintbias_continue` returns non-zero for Grok as it does for Claude (Test 9 asserts the exit): `bash docs/tests/test-turn-limit.sh`
- [x] A continuation that finishes returns 0, as today (Tests 1 and 8): `bash docs/tests/test-turn-limit.sh`

## Signoff (human)

None — the fake-CLI test proves the exit status.

## Notes

- The warning already says "the next run picks it up"; make the exit status agree with it.
- Decided: the fix lives in `_sprintbias_continue` alone (return non-zero whenever `SPRINTBIAS_EXEC_STOP` still reads `max_turns` after the loop), because that one place serves every caller and the profiles stay as they are.
- Decided: keep a non-zero exit from the last pass as it is and set 1 only when that pass exited 0, because Claude's own exit code already says what stopped it.
- Decided: no change to `work.sh`, because `_run_outcome` already reads a non-zero exit as never finished and routes the task by its log.

## References

docs/sprintbias/lib.sh
docs/sprintbias/cli/grok.sh
docs/sprintbias/cli/claude.sh
docs/guides/provider-reality.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-turn-limit.sh
**Uses:** docs/sprintbias/cli/grok.sh, docs/sprintbias/cli/claude.sh, docs/tests/lib-work-stub.sh
**Sources:** `docs/sprintbias/lib.sh` (the run layer: `sprintbias_run`, `_sprintbias_continue`), `docs/guides/provider-reality.md` (KK-19e, provider turn-limit behavior)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- `docs/guides/provider-reality.md` KK-19e already states a non-zero exit on both providers and names Test 9 (#798), while `_sprintbias_continue` returns Grok's exit 0 and Test 9 asserts no exit → the code and test catch up to the guide; the guide needs no edit.

## Questions

**Status: READY**

### Already complete
- `_sprintbias_continue` in `docs/sprintbias/lib.sh` continues a `max_turns` pass up to twice and prints the one ⚠ line; a finishing continuation returns 0 (Tests 1 and 8).
- Claude's last pass exits 1 at the limit, so it already returns non-zero (Test 2 asserts it).
- `docs/guides/provider-reality.md` KK-19e already describes the fixed behavior.
- `work.sh` `_run_outcome` already reads a non-zero exit as unfinished.

### Remaining work
- In `_sprintbias_continue`, when `SPRINTBIAS_EXEC_STOP` still reads `max_turns` after the loop, return non-zero (1 when the last pass exited 0).
- Add the exit assertion to Test 9 in `docs/tests/test-turn-limit.sh`, and run the test with `bash docs/tests/test-commands.sh`.
- Add a `### Fixed` bullet under `## Unreleased` in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `_sprintbias_continue` now returns non-zero (1 when the last pass exited 0) whenever the work is still at its turn limit after two continuations, so a Grok pass cut off at the limit reports failure.

Tests run: `bash docs/tests/test-turn-limit.sh` (44/44), `bash docs/tests/test-commands.sh`.

New tests guard:
- Test 9 "unfinished work exits non-zero": Grok exits 0 at its turn limit, so callers read unfinished work as finished.
- Test 8 "exit 0 after the continuation": a Grok continuation that finishes still exits 0.

### Decided
- Decided: fixed cut the _sprintbias_continue comment in lib.sh to 3 lines, because test-policy limits lib.sh comment blocks to 1-3 lines and the non-zero-return note made it 4
- Decided: the fix lives in `_sprintbias_continue` alone and keeps a non-zero exit from the last pass as it is, setting 1 only when that pass exited 0, as the Notes say.

### Files changed
- docs/sprintbias/lib.sh
- docs/tests/test-turn-limit.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-turn-limit.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
