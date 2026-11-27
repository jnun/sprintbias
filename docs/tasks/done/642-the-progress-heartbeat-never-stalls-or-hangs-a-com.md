# Task 642: The progress heartbeat never stalls or hangs a command-substitution capture under a terminal

**Feature**: none
**Created**: 2026-11-19
**Docs**: none
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: 633
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-heartbeat.sh
**Refined**: 0
**Reworked**: 0

## Problem

Under a terminal, `out=$( _sprintbias_heartbeat_start >/dev/null 2>&1; CMD;
_sprintbias_heartbeat_stop )` takes about 2 s even for a 0.3 s CMD, and after
7 to 15 calls in a row it hangs (found in #633). The heartbeat's own test
also timed out now and then. Any caller that starts the heartbeat inside a
capture can stall a run.


## Done when (automated)

- [x] Under a pty, 25 captures in a row that start and stop the heartbeat
  each finish within 1 s of CMD, with no hang (`bash docs/tests/test-heartbeat.sh`).
- [x] A ticker left running past its stop (killed mid-sleep) holds no fd of the
  caller's capture: a capture whose heartbeat start is not redirected also ends
  within 1 s of CMD (`bash docs/tests/test-heartbeat.sh`).
- [x] The existing three heartbeat checks still pass (`bash docs/tests/test-heartbeat.sh`).
- [x] Every existing heartbeat caller (cli/claude.sh lines 320 and 331,
  chat-bugs.sh `pool`) is checked for whether it runs inside a capture, and the
  result is recorded under `## Completed`
  (`grep -n _sprintbias_heartbeat_ docs/sprintbias/cli/claude.sh docs/sprintbias/scripts/chat-bugs.sh`).

## Signoff (human)

- [ ] Run a real `./sprint.sh work` step in a terminal: dots tick during the
  AI call and the line closes cleanly when it ends.

## Notes

- Likely cause, for the implementer to confirm: the ticker `( … ) &` inherits
  the caller's stdout/stderr, so inside `$(…)` it and its `sleep` child hold the
  capture pipe open; `trap 'exit 0' TERM` only runs after the current `sleep`
  ends, so a stop waits up to one heartbeat interval, and an un-reaped or
  pid-reused ticker can hold the pipe indefinitely. Detaching the ticker's fds
  (`</dev/null >/dev/null 2>&1`, writing only to /dev/tty) and stopping its
  sleep along with it is one fix; another is retiring the backgrounded ticker
  in favour of the foreground loop `sprintbias_run_bounded_dots` already uses.
- The claude.sh stream-json branch starts the heartbeat with no redirect, so
  its ticker shares the caller's stdout; if the provider call runs inside a
  capture there, this is the live path to fix first.
- Decided: the pty repro (25 captures in a row, each within 1 s of CMD) goes
  into test-heartbeat.sh as a new test, because that is the task's named Tests
  script and the pty harness (`lib-pty.sh`) already bounds it.
- Decided: the 1 s budget is measured per capture with a 0.3 s CMD and
  SPRINTBIAS_HEARTBEAT_SECS=1 or 2, because that is the case #633 measured.
- Decided: the caller audit is recorded under ## Completed, not built into a
  test, because which callers run inside a capture can change; the capture-safe
  heartbeat is what the test proves.

## References

docs/sprintbias/lib.sh
docs/tests/test-heartbeat.sh
docs/tests/lib-pty.sh
docs/sprintbias/cli/claude.sh
docs/sprintbias/scripts/chat-bugs.sh
docs/tasks/review/633-delete-pass-on-lib-sh-unused-functions-settings-an.md (Edges found: the repro)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared helpers, the heartbeat), `docs/guides/running-tests.md` (test ladder and unit-script contract), `docs/guides/provider-reality.md` (provider exec behavior, if the claude.sh call path changes)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the new check in test-heartbeat.sh (bounded by pty_run, ends `Results: N passed, M failed`); `docs/sprintbias/guides/test.md` → Edge cases (again and after: 25 runs in a row; many: nested skipped pairs).
**Terms:**
- None.
**Conflicts:**
- None found.

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-heartbeat.sh

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/lib.sh:295-352`: `_sprintbias_heartbeat_start` backgrounds a ticker that inherits the caller's fds and traps TERM only between sleeps; `_stop` sends TERM and does not wait or reap.
- `docs/sprintbias/lib.sh` `sprintbias_run_bounded_dots`: already uses a foreground loop because a backgrounded ticker inside `$(…)` stalls (#633).
- `docs/tests/test-heartbeat.sh`: covers nested pairs, retry, and watchdog kill; no capture or repeat check.
- Callers: `cli/claude.sh:320-323` (stream-json, no redirect), `cli/claude.sh:331-333`, `scripts/chat-bugs.sh` `pool`.

### Remaining work
- Make the heartbeat capture-safe: a start/stop pair inside `$(…)` under a pty adds under 1 s and never hangs, 25 times in a row.
- Add that check (and the unredirected-start case) to `docs/tests/test-heartbeat.sh`; keep its three checks passing.
- Audit the three caller sites for capture use and record the result under ## Completed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The heartbeat's ticker now holds none of the caller's fds and stops with its sleep at once, so a capture or pipe around a start/stop pair ends when its command does.

Tests run: `bash docs/tests/test-heartbeat.sh` (7 passed, three runs in a row; the same script against HEAD's lib.sh fails tests 4 and 5 at ~1750 ms past CMD), `./sprint.sh validate --commands`, `bash -n docs/sprintbias/lib.sh`.

### Decided
- Decided: keep the backgrounded ticker and detach it (`</dev/null >/dev/null 2>&1`, dots to /dev/tty only) with an interruptible sleep (`sleep & wait`, the TERM trap kills the sleep), because the cause was the inherited fds plus a TERM that waited out the current sleep; the foreground loop of `sprintbias_run_bounded_dots` would need every caller to hand over its command, a wider change for the same result.
- Decided: tests 4 and 5 run at SPRINTBIAS_HEARTBEAT_SECS=2, because at 1 s the old ticker added ~750 ms and slipped under the 1 s budget; at 2 s a held capture costs a whole interval and fails.
- Decided: the `sprintbias_run_bounded_dots` comment no longer says a backgrounded ticker stalls a capture, because that is no longer true; it keeps its own loop.

### Caller audit
- `cli/claude.sh:331` (captured-output branch): runs inside captures — `gate.sh:164` (`verdict=$(sprintbias_run_bounded … sprintbias_run …)`) and `deps.sh:78` (`out="$(… sprintbias_run_bounded …)"`). Its start is not redirected; it was the capture that waited an interval. Fixed by the detached ticker.
- `cli/claude.sh:320` (stream-json branch, no redirect): no `$(…)` caller; its callers pipe or append to a log — `plan-think.sh:481` (`| tee -a | sprintbias_stream_filter`), `work.sh:1467/1475`, `lib.sh` breaker (`> "$log"`). A pipe reader waits on EOF the same way, so the pipe case had the same delay; fixed by the same change.
- `chat-bugs.sh` `pool`: called at top level (`pool verdict_one`, `pool glean_one`), never inside a capture; its workers write to `$WORK_DIR`.
- `chat-folder.sh:471` uses `sprintbias_run_bounded_dots`, which claims the line itself; nested heartbeats skip.

### Edges found
- again and after: 25 captures in a row — the old ticker added a full interval to every one (1.75 s at SECS=2), with no hang reproduced in 25 runs on this machine; the fix holds each to ~50 ms past CMD.
- crash mid-run: ticker KILLed mid-sleep inside an unredirected capture — the orphan sleep held the pipe for the rest of its interval; now it holds /dev/null.
- flake: against HEAD's lib.sh, Test 3 ("the run started a ticker") failed once — the old flake the Problem names; it passed in every run with the fix.

### Assumptions
- A real `./sprint.sh work` step still shows dots and closes the line (Signoff); the ticker's /dev/tty writes are unchanged, so it is expected to.

### Files changed
- docs/sprintbias/lib.sh
- docs/tests/test-heartbeat.sh
- CHANGELOG.md

### Rules checked
- Done when 1: under a pty, 25 captures in a row each end within 1 s of CMD — pass (`docs/tests/test-heartbeat.sh:65-75`; two runs today gave "worst 53 ms past CMD")
- Done when 2: a ticker killed mid-sleep inside a capture with no redirect holds no fd of the capture — pass (`docs/sprintbias/lib.sh:338` detaches the ticker with `</dev/null >/dev/null 2>&1`, so its orphaned `sleep` holds only /dev/null; `test-heartbeat.sh:77-83` measured 33–35 ms)
- Done when 3: the three existing heartbeat checks still pass — pass (7 passed, 0 failed, two runs in a row)
- Done when 4: each caller checked for capture use, with the result under `## Completed` — pass (in the task file under `### Caller audit`). The `cli/claude.sh` line numbers in it are stale: a later change merged both branches into one start/stop pair at `cli/claude.sh:383/397`, which now runs around both the stream-json and the captured path. That pair is still covered by the detached ticker, so the result holds.
- Root cause fixed, not hidden: the ticker inherited the caller's fds, and its TERM trap only ran after the current sleep. Both are fixed: the fds are detached, and `sleep & wait` lets the trap kill the sleep right away — pass (`lib.sh:329-338`)
- Stop stays prompt and leaves nothing behind: the trap kills the sleep `$s` and then exits; `_stop` and the guard that exits when the owner shell is gone are unchanged — pass (`lib.sh:330`, `lib.sh:344-357`)
- Dots still reach the terminal: the ticker writes to `/dev/tty` only, so the line output is unchanged — pass (`lib.sh:335-337`). Seeing dots in a real terminal is the human's signoff item.
- Unit-script contract: the test is bounded by `pty_run` from `lib-pty.sh`, ends with `Results: N passed, M failed`, and skips without script(1) — pass (`test-heartbeat.sh:16-23`, `:85-87`)
- Test design per the task's Decided lines: SECS=2 with a 0.3 s CMD, so a capture held open costs a whole interval and fails — pass (`test-heartbeat.sh:61-63`). Timing calls python3, which CONTRIBUTING lists as required.
- Decided (keep a detached background ticker instead of the foreground loop): holds up — it is the smallest change and leaves every caller as it was — pass
- Decided (fix the `sprintbias_run_bounded_dots` comment): its comment no longer says a background ticker stalls a capture — pass (`lib.sh:1371-1377`)
- Shipped-file hygiene: the added lib.sh lines have no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" text, and no task numbers in the heartbeat comments — pass (`lib.sh:325-338`)
- Changelog: one plain-language bullet under Unreleased — pass (`CHANGELOG.md:35` of the diff)
- Proof line written and passing — pass (task file `**Proof**: 2026-11-22 · bash docs/tests/test-heartbeat.sh · pass`)

**Proof**: 2026-11-22 · bash docs/tests/test-heartbeat.sh · pass
