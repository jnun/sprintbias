# Task 643: A chat sweep quit under a terminal always ends: no leftover holds the test's capture for 900s

**Feature**: none
**Created**: 2026-11-19
**Docs**: none
**Plan**: 44
**From plan**: none
**Depends on**: 642
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-lib-pty.sh, docs/tests/test-chat-folder.sh, docs/tests/test-crew.sh, docs/tests/test-chat-bugs.sh
**Refined**: 0
**Reworked**: 0

## Problem

In `test-chat-folder.sh`, about one sweep in eight under pty_run never ends
after `q` (Test 5, 6 and 9, and Test 2's fallback, each seen once). pty_run
times out, and then some leftover keeps the test's `$(sweep …)` capture open
for about 900 s more, so a 40 s limit turns into a 948 s wait. Found in #633:
it happens the same way with the old `run_with_timeout` and `_pf_tree`
restored (A/B, 2026-11-19), so it predates that change.
`test-crew.sh` Test 6g2 timed out in pty_run the same way.
`test-chat-bugs.sh` Test 5 did too, during #633's proof run, and `test-crew.sh`
Test 6f (`crew.sh orcha plan:5`) timed out at 120 s while #634 was proved,
with Test 6f3 failing once under load. One cause, one fix: pty_run under load.


## Done when (automated)

- [x] When pty_run times out, it returns within 5 s of its limit, and a
  `$(pty_run … | tr -d '\r')` capture around it ends within 5 s of the limit
  too, with no process left from the run. Cases, each its own check: a
  command that never ends; a command whose background child left its parent
  (reparented, as a sweep's prefetch can be); a child in its own session
  (`setsid` or python `os.setsid`); a typist that never ends
  (`bash docs/tests/test-lib-pty.sh`, a new test with a unique marker).
- [x] 20 sweeps in a row that quit with `q` under pty_run each end within 10 s
  (`bash docs/tests/test-chat-folder.sh`, Test 6 run in a loop, or a loop
  check the test adds).
- [x] `bash docs/tests/test-chat-folder.sh` passes 5 runs in a row with no
  `pty_run timed out` line (Tests 2, 5, 6 and 9 included).
- [x] `bash docs/tests/test-crew.sh` (Tests 6f, 6f3 and 6g2) and
  `bash docs/tests/test-chat-bugs.sh` (Test 5) each pass 5 runs in a row.
- [x] `bash docs/tests/test-lib-pty.sh` Tests 1 to 3 still pass.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- The quit path (`q` then the summary) and the timeout path are two outcomes:
  first find why a sweep sometimes never ends after `q` under load (a
  prefetch the quit waits on, a key lost in the terminal, a `pty_quiet` that
  settles too early), then make pty_run's timeout path end the capture no
  matter what is left.
- The ~900 s tail after a timeout means some process still holds the write
  end of the caller's pipe, or `wait "$pid"` waits on it.
  `sprintbias_kill_tree` walks children with `pgrep -P` from the `&` job, so
  anything reparented to launchd/init or in its own session is missed; a
  pty's session leader dying can leave its group alive.
- Under load is the trigger: reproduce with a parallel batch (load 10+), as
  #633 did, or a CPU hog loop beside the test.
- Decided: one fix in `docs/tests/lib-pty.sh` (plus the quit path in
  `chat-folder.sh` if the cause is there) covers every caller, because all
  pty tests go through pty_run (#628) and the task names one cause.
- Decided: the timeout bound is the limit plus 5 s, because
  `sprintbias_kill_tree`'s TERM grace is 2 s and the rest is room for a busy
  machine.
- Decided: depends on #642, because `test-chat-bugs.sh` Test 5 runs the pool
  that starts the heartbeat inside a capture, and #642's hang would fail the
  5-in-a-row check for a reason outside this task.
- Decided: a hang found outside pty_run and the sweep's quit path is filed as
  its own task, because this one proves the pty runner and the quit.
- The typist loops in `test-chat-folder.sh` (`PREFETCHED`, `pty_wait`,
  `pty_quiet`) are already bounded; the unbounded `until grep` #633 named is
  gone.

## References

docs/tests/lib-pty.sh
docs/sprintbias/scripts/chat-folder.sh
docs/tests/test-chat-folder.sh
docs/tests/test-lib-pty.sh
docs/sprintbias/lib.sh (`sprintbias_kill_tree`)
docs/tests/test-crew.sh
docs/tests/test-chat-bugs.sh
docs/tasks/review/628-suite-tests-cannot-hang-test-chat-folder-sweep-get.md
docs/tasks/review/633-delete-pass-on-lib-sh-unused-functions-settings-an.md

## Grounding

**Sources:** `docs/tests/lib-pty.sh` (the one pseudo-terminal runner the tests share), `docs/sprintbias/lib.sh` (`sprintbias_kill_tree`), `docs/sprintbias/scripts/chat-folder.sh` (the sweep and its quit), `docs/guides/running-tests.md` (the test ladder and unit script contract).
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, for the timeout cases; `docs/guides/running-tests.md` → unit script contract, for a new test's markers and Results line.
**Terms:**
- None.
**Conflicts:**
- The task names Tests 6f, 6f3, 6g2 in `test-crew.sh` and Test 5 in `test-chat-bugs.sh` as the same cause; `test-chat-bugs.sh` Test 5 also runs the heartbeat (#642) → depend on #642 and prove the rest here.
- #641 moves helpers in `chat-folder.sh` and `lib.sh` → no dependency; a worker that changes `sprintbias_kill_tree` names it on its Touching line so the runner takes turns.

**Touching:** docs/tests/lib-pty.sh, docs/tests/test-lib-pty.sh, docs/tests/test-chat-folder.sh

## Questions

**Status: READY**

### Already complete
- `docs/tests/lib-pty.sh:65-91`: pty_run bounds the run at `PTY_TIMEOUT`, kills the tree with `sprintbias_kill_tree`, prints the timeout, returns 124 and logs it for `pty_tally` (#628).
- `docs/tests/test-lib-pty.sh` Test 1 proves a silent typist is stopped, but only checks an end under 30 s, and never checks a capture around pty_run or a child that left the tree.
- The typist steps in `docs/tests/test-chat-folder.sh:88-91` are all bounded.

### Remaining work
- Find and fix why a `q` quit sometimes never ends under load; prove 20 in a row within 10 s.
- Make pty_run's timeout end within 5 s of the limit with the caller's capture closed, covering reparented and own-session children and a typist that never ends; add those checks to `test-lib-pty.sh`.
- Run `test-chat-folder.sh`, `test-crew.sh` and `test-chat-bugs.sh` 5 times each, all passing.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: pty_run's timeout now also finds the run's processes that left its tree, and stops them within a second of the limit. They are found through a lease file every process the run starts inherits (lsof) and through the run's mark. Test 5's last unlimited typist wait is bounded, and test-chat-folder.sh proves 20 `q` quits end within 10 s.

Tests run: `bash docs/tests/test-lib-pty.sh` (29/0); `bash docs/tests/test-chat-folder.sh`, `bash docs/tests/test-crew.sh` and `bash docs/tests/test-chat-bugs.sh`, 5 runs each in a row, all three loops at once (load average 11): 133/0, 393/0 and 27/0 every run, no `pty_run timed out` line.

### Decided
- Decided: pty_run's timeout stops the job's tree, every process holding the run's lease file (fd 19, via `lsof -t`), and every process carrying the run's mark (`_sprintbias_marked_pids`), all collected before any kill, because a child that is reparented and in its own session drops out of the `pgrep -P` walk, and macOS hides the environment of Apple's own binaries (`/bin/sleep`, `/bin/bash`) from `ps -E`. An inherited open file reaches them all; the mark covers Linux, where `/proc` shows every environment, and hosts without lsof.
- Decided: a run that ends by itself is left as it is, because the sweep's own cleanup (Test 5, "no prefetch process left") must stay visible; pty_run cleaning it would hide that bug.
- Decided: the 20-quit check runs as 4 waves of 5 sweeps at once (Test 6b, about 7 s), because 20 in a row would add about 28 s to the script, and running them in parallel also adds the load that triggers the hang.
- Decided: no change in `chat-folder.sh`, because the quit hang did not reproduce. 150 sequential and 10-way-parallel quits, 8 parallel full runs, a 14-core CPU hog and the 15 runs above found none. The one unbounded step left was the typist's `until grep` in Test 5, now `$PREFETCHED` (20 s cap). That is the loop #633 named next to its 928 s case.
- Decided: no CHANGELOG entry, because only `docs/tests/` changed and it never ships.

### Edges found
- Reparented: a child whose parent exited and that ignores HUP outlived the old timeout path; the new path stops it (test-lib-pty.sh Test 4 "reparented").
- Own session: a reparented child in its own session (`os.setsid`) with no terminal open outlived the old timeout path; the new path stops it (Test 4 "own session").
- macOS: `ps -E` shows no environment for Apple-signed binaries, so a run mark alone cannot find `/bin/sleep`; recorded in lib-pty.sh's header.
- A program that closes inherited fds and starts its own session, under an Apple binary on macOS, is still unreachable. No caller does this today.

### Rules checked
- Done when 1: a timeout returns within 5 s of the limit and the `$(pty_run … | tr -d '\r')` capture closes too, with all four cases each checked on its own (never ends, reparented, own session, typist never ends) — pass (docs/tests/test-lib-pty.sh:72-89, docs/tests/lib-pty.sh:73-101). I re-ran it: each case ended in 3 s with no process left, 29/0.
- Leftovers outside the tree are found before any kill, through the lease file (lsof), the run's mark and the tree walk — pass (docs/tests/lib-pty.sh:85-94). The caller is safe because the mark is exported and fd 19 is opened only inside the `&` job, so the caller's shell is never marked and never holds the lease (docs/tests/lib-pty.sh:85,87).
- The run's output goes to a file, so a leftover holding stdout cannot keep the caller's capture open — pass (docs/tests/lib-pty.sh:81-87,96,105).
- A run that ends by itself is not cleaned up, so the sweep's own cleanup check stays meaningful — pass (docs/tests/lib-pty.sh:104-106; docs/tests/test-chat-folder.sh:191-193).
- Done when 2: 20 `q` quits each end within 10 s — pass (docs/tests/test-chat-folder.sh:218-230). It runs as 4 parallel waves of 5 rather than one after another. The Done when allows "a loop check the test adds", and the Decided line gives the reason (it adds the load that triggers the hang). I re-ran it: 20 of 20 ended in time.
- Done when 3: test-chat-folder.sh passes with no `pty_run timed out` line, and `pty_tally` adds the timeouts to FAIL before the Results line — pass (docs/tests/test-chat-folder.sh:402). My single re-run: 133/0, no timeout line, 46 s. The 5 runs in a row are on the worker's record; I did not repeat them.
- Done when 4: test-crew.sh (6f, 6f3, 6g2) and test-chat-bugs.sh (Test 5), 5 runs each — pass on the worker's record (393/0 and 27/0, under load average 11). I did not re-run these.
- Done when 5: test-lib-pty.sh Tests 1–3 still pass — pass (docs/tests/test-lib-pty.sh:33-70, re-run green).
- Every typist wait is bounded: the `until grep` in Test 5 is now `$PREFETCHED` with a 20 s cap, and the fixed sleeps became `pty_wait`/`pty_quiet` — pass (docs/tests/test-chat-folder.sh:83-91,184).
- Unit script contract: each test has a unique marker (`$$` in `MARK`, `LEFT` and `SLOW`, so copies can share a machine), cleans up on EXIT, and ends with a Results line — pass (docs/tests/test-lib-pty.sh:26-28,93; docs/tests/test-chat-folder.sh:26-27,403).
- Every `script -q` goes through lib-pty.sh — pass (docs/tests/test-lib-pty.sh:66-70; the sweep at docs/tests/test-chat-folder.sh:76-81).
- Dev rules stay in dev files and the CHANGELOG is not needed: only `docs/tests/` changed, and that does not ship — pass (Files changed list).
- Decided lines hold: no change in chat-folder.sh because the quit hang did not reproduce, and the timeout path now covers every caller — pass. The remaining blind spot is a program that closes inherited fds and starts its own session under an Apple binary. It is written down in the task's Completed notes, and no caller does this today.

**Proof**: 2026-11-22 · bash docs/tests/test-lib-pty.sh && bash docs/tests/test-chat-folder.sh · pass

### Files changed
- docs/tests/lib-pty.sh
- docs/tests/test-lib-pty.sh
- docs/tests/test-chat-folder.sh

## Test log
- `bash docs/tests/test-lib-pty.sh` against the old timeout path (tree kill only): `FAIL: leftover reparented: no process left`, `FAIL: leftover own session: no process left`. Both pass with the fix.

