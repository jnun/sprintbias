# Task 648: The cleanup scan after each bounded step costs less on a busy machine

**Feature**: none
**Created**: 2026-11-19
**Docs**: none
**Plan**: 45
**From plan**: 44
**Depends on**: none
**Held**: none
**Dependents**: 658
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`sprintbias_run_bounded` ends every step (worker, breaker, proof, checks,
audit) with `sprintbias_kill_marked`, which on macOS lists every process of
the user with `ps -E -ww` (each process's environment). A plain one-task
`work` run does this 6 times; on a machine running many processes (a test
suite, several agents), each scan is costly kernel time. Found by #647 while
profiling the suite.

## Done when (automated)

- [x] A one-task `work` run with the stub CLI reads the environment of the
  user's whole process list at most twice on macOS (today 6, once per bounded
  step), counted by a `ps` shim on PATH that logs each `ps -E` call made
  without `-p` (`bash docs/tests/test-work-landing.sh`, Test 6).
- [x] Nothing a run started outlives it: every existing Test 6 case still
  passes (done, crash, Ctrl-C, breaker, parallel slots, parallel Ctrl-C and
  TERM) (`bash docs/tests/test-work-landing.sh`, Test 6).
- [x] A step that leaves a marked process behind, including one that left its
  process group and session, has it stopped before the next step starts
  (`bash docs/tests/test-work-landing.sh`, Test 6: a process the worker leaves
  is gone before the proof step runs).
- [x] Edge cases, each a check in Test 6: a step that starts nothing (zero
  leftovers, no full scan needed), one leftover, many leftovers from one step,
  and a mark with characters outside `[A-Za-z0-9_]` (still ignored, no scan).

## Signoff (human)

None — a machine proves everything.

## Notes

- Decided: the measure is full-list environment reads per one-task run on
  macOS (at most 2), because that read is the kernel cost #647 found and a
  `ps` shim counts it without timing a busy machine.
- Decided: per-step cleanup stays (a leftover is stopped before the next
  step), because a stray server or test run from the worker can break the
  proof step; only its cost drops.
- Decided: Linux keeps the /proc scan and needs no count, because reading
  /proc/PID/environ is cheap and the count test is macOS-only (skipped where
  `ps -E` is absent, as Test 6's bg_seen skips today).
- Decided: Test 6 stays in `test-work-resume.sh` for this task, because plan
  45 orders #648 before the split (#656), which moves the finished cases.
- Hint: one way is to narrow the `ps -E` read to processes started since the
  step began (a cheap `ps -o pid=,etime=` list, then `ps -E -p LIST`), another
  is to skip the scan when the step's tree left nothing; how is the
  developer's call.
- #658 (dependent) changes `sprintbias_kill_tree` next and #639 the Apple-binary
  gap after it; keep `_sprintbias_marked_pids` the one place that reads marks.

## References

- docs/sprintbias/lib.sh (`_sprintbias_marked_pids`, `sprintbias_kill_marked`,
  `sprintbias_kill_tree`, `sprintbias_run_bounded`)
- docs/sprintbias/scripts/work.sh (bounded worker and step calls, signal traps)
- docs/tests/test-work-landing.sh (Test 6)
- docs/tasks/done/629-a-worker-run-leaves-no-process-behind-when-it-ends.md
- docs/tasks/done/647-full-suite-under-3-minutes-cut-the-slowest-scripts.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (agent instructions, human-owned actions)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (empty, one, many, malformed; neighbors), `docs/sprintbias/guides/build.md` → build rules
**Terms:**
- None.
**Conflicts:**
- None found.

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-work-resume.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `sprintbias_run_bounded` (lib.sh:1083) ends every step with
  `sprintbias_kill_marked "$mark"`, which on macOS runs
  `ps -E -ww -U uid` over the whole process list (lib.sh:209); Linux reads
  /proc. Test 6 proves nothing outlives a run in every exit path.
- Nothing yet narrows or skips the scan: no matching implementation found.

### Remaining work
- Cut full-list `ps -E` reads in a one-task run to at most 2, keeping each
  step's leftovers stopped before the next step.
- Add the `ps` shim count and the empty / one / many / malformed-mark cases
  to Test 6.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place: lib.sh cut under its line cap (dead interpreter fallback removed), test-work-parallel.sh timing checks made load-safe; no fix task needed.


## Completed

**Summary**: A run mark now carries the time it was made, so each step's cleanup on macOS reads the environment of only the processes started since (`ps -E -p LIST` from a cheap pid/age list), and of none when none started; a one-task `work` run now makes 0 whole-list environment reads (was 6).

Tests run: `bash docs/tests/test-work-resume.sh` (266 passed), `bash docs/tests/test-policy.sh` (205 passed; lib.sh at 6455 of its 6500-line cap), `bash docs/tests/test-chat-bugs.sh` (27 passed; it uses lib-pty.sh, which copies `sprintbias_run_mark` and `_sprintbias_marked_pids` out of lib.sh).

### Decided
- Decided: the mark itself carries its epoch (`SPRINTBIAS_RUN_<epoch>_<random>`), because every caller (each bounded step, work's run-wide mark, the parallel slots, the signal traps) then gets the narrowed scan with no new argument, and `_sprintbias_marked_pids` stays the one place that reads marks.
- Decided: the candidates are the user's processes whose `etime` is no older than the mark, plus 5 s of slack, because a marked process cannot start before its mark exists. Extra candidates cost only a narrowed read. With no candidates, `ps -E` does not run at all.
- Decided: a mark without a leading epoch, or one dated in the future, still gets the whole-list read, because a mark from elsewhere (an older lib-pty copy, say) must still find its processes.
- Decided: Linux keeps the /proc scan unchanged, as the task's Notes decided.

### Edges found
- empty: a step that starts nothing → no `ps -E` call (no live candidate) or one narrowed call; never a whole-list read.
- one / many: one, and six, leftovers in their own sessions → all found by the narrowed read.
- malformed: a mark with `-` or a space → ignored, with no `ps` call at all.
- neighbor: a mark with no epoch → found by the whole-list fallback.
- clock: if the wall clock steps back more than 5 s mid-step, the window may miss a process started just after the mark. `etime` and `date` read the same clock, so only a step-back can cause this; the 5 s slack covers normal drift.
- test harness: a background `&` run of the suite inherits SIGINT as ignored, so the Ctrl-C cases fail there. They pass in the foreground. This is not a product bug.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-work-resume.sh
CHANGELOG.md

### Rules checked
- **Done when 1: at most 2 whole-list `ps -E` reads in a one-task run** — pass (docs/tests/test-work-resume.sh:666-672). The `ps` shim counted 0 whole-list reads and 3 narrowed ones, and the narrowed count shows the shim was on PATH.
- **Done when 2: nothing a run started outlives it (done, crash, Ctrl-C, breaker, parallel slots, parallel Ctrl-C and TERM)** — pass (docs/tests/test-work-resume.sh:540-625). Every existing Test 6 case passed on both of my runs.
- **Done when 3: a step's leftover, even one in its own session, is stopped before the next step** — pass (docs/tests/test-work-resume.sh:700-714). The proof step counted 0 of the worker's processes still running, including the one that called `setsid`.
- **Done when 4: edge cases (empty, one, many, malformed, plus the no-epoch neighbor)** — pass (docs/tests/test-work-resume.sh:675-695). Empty and many make no whole-list read. A mark containing `-` or a space makes no `ps` call at all. A mark with no epoch still finds its process through one whole-list read.
- **`_sprintbias_marked_pids` stays the one place that reads marks** — pass (docs/sprintbias/lib.sh:195). `lib-pty.sh:33` copies the function from lib.sh with `declare -f` when it loads, so there is no second copy to drift.
- **The window cannot miss a marked process** — pass (docs/sprintbias/lib.sh:177-182, 326-341). The mark is stamped with its epoch before the subshell exports it, so no marked process can be older than the mark. The 5 s slack covers clock ticks and the time the list takes; extra candidates only cost a narrowed read.
- **Fallback for marks made elsewhere** — pass (docs/sprintbias/lib.sh:342-344). A mark with no epoch, or one dated in the future, still gets the whole-list read.
- **Linux path unchanged** — pass (docs/sprintbias/lib.sh:199-213). The /proc scan is as before, and the count test is skipped there (docs/tests/test-work-resume.sh:696-697).
- **Mark validation comes before any `ps` call** — pass (docs/sprintbias/lib.sh:197-198).
- **Shipped-file hygiene (no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" in lib.sh's new comments)** — pass (docs/sprintbias/lib.sh:171-236).
- **CHANGELOG has one plain-language bullet under Unreleased → Changed** — pass (CHANGELOG.md:12-17).
- **lib.sh stays under the policy line cap** — pass. The task reports 6455 of 6500 lines, which leaves little room for #658 and #639.

**Proof**: 2026-11-25 · bash docs/tests/test-work-resume.sh · pass
