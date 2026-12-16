# Task 956: Replace fixed STUB_PAUSE holds in lib-work-parallel.sh sections (s1, s2, s6, s7b, s13, s10, s20) with event waits where a check depends on one task still running

**Feature**: none
**Created**: 2026-12-14
**Plan**: 74
**From plan**: none
**Depends on**: 955
**Size**: small
**Dependents**: none
**Parent**: 955
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh, bash docs/tests/test-work-parallel-plan.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

<!-- sb:hint  2-5 plain sentences at user-story height. -->

Several sections of the parallel pool suite (`docs/tests/lib-work-parallel.sh`) keep one task running with a fixed `STUB_PAUSE_<id>` while a check asserts something that holds only while that task still runs. On a loaded machine the pause loses the race and the check fails for no fault in `work.sh`: #955 found exactly that in section 19. The suite's header promises "Each wait is on an event"; each hold a check depends on should wait on the event it stands for, so a red run always means a real failure.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names, in backticks,
     the targeted test that proves it: the test file, class or case, with its
     filter arguments (`bash docs/tests/test-login.sh`,
     `docs/tests/ios_test.sh --only RetryAfterTests`). The whole-codebase
     suite runs on its own, outside the task (the platform suite, and before
     a release). An example stands for its class (other formats, re-runs,
     empty input). -->

- [x] Each hold a check depends on waits on its event, not a clock, and its checks still pass: s2 (201 runs until 203 starts), s6 (601 moves itself only after 602 ends, so its linger is the window with a free slot), s7b (713 runs until 711 is stopped; the check compares event order), s14 (551 runs until 552 is moved), s20 (801 runs until 802 starts) — `bash docs/tests/test-work-parallel.sh` and `bash docs/tests/test-work-parallel-plan.sh` pass, 0 failed.
- [x] Under load the suites stay green: four copies of each at once, twice, all pass 0 failed — `for i in 1 2 3 4; do bash docs/tests/test-work-parallel.sh & done; wait` and the same for `bash docs/tests/test-work-parallel-plan.sh`.
- [x] Each converted hold fails plainly when its event never comes (the stub's 60 s cap ends the task and the order check reads FAIL, not a hang): proved once by hand-breaking one event name and running `bash docs/tests/test-work-parallel.sh`, then restoring it.
- [x] The file's header comment matches: 7b no longer listed as measuring a duration, and the "moved ID" event note covers s14 — `grep -n "measure a duration" docs/tests/lib-work-parallel.sh`.

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->


## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

- Decided: convert s2, s6, s7b, s14 and s20, and leave s1, s8, s10 and s13 as they are, because only the first five have a check that needs a task still running; s1's 103 can start only after 102 frees its slot (101's breaker holds the other), s10 and s13 already hold the proof on `work-start` of the next task, and s8's 3 s pause only staggers slots with no order check on it.
- Decided: s14 is in scope though the title omits it, because its check (552 moved mid-run is skipped) needs 551 still running when the move lands — the same class; #955 listed its line (885).
- Decided: use the stub's existing `STUB_UNTIL_<id>` and, where no stub event exists (s7b's stop, s14's move), a background subshell that waits on the condition with `wait_for` and appends an event line to `$STUB_EVENTS` (as s14 already does for its move), because it adds no new stub parts.
- Decided: in s7b, 713 waits on a "stopped 711" event the test logs once 711's task file carries `**Reason**: timed out`, and the check compares `at stopped 711` against `at work-end 713`, because the fixed 5 s against a 6 s timeout could end 713 too early on a fast start.
- Hint (s7b): `SPRINTBIAS_WORK_TIMEOUT=6` also caps 713, so 713 must see 711's stop and end before its own 6 s run out. Watch the earliest sign of the stop (the run log in `docs/tmp/run-work-*.jsonl` if it records the timeout, else the `**Reason**` line), and start 713 later by giving 712 a pause (e.g. `STUB_PAUSE_712=3`): 713's deadline then sits about 3 s past 711's stop, and load only pushes 713's start, and so its deadline, later. The default 1 s pause leaves about 1 s, less `SPRINTBIAS_KILL_GRACE`.
- Decided: keep s6's `STUB_LINGER_601=5` as a fixed window, because a short linger under load only weakens that check, it cannot fail it falsely; the `STUB_UNTIL_601="work-end 602"` fixes the order that matters.
- Hint: `STUB_UNTIL` runs after `STUB_PAUSE` and before `STUB_SELF_MOVE`/linger (`_stub_one` in `docs/tests/lib-work-stub.sh`); events match `^<event> ` (e.g. `work-start 203`).
- Hint: sections 9-15 and 20-21 run after "plan" with `STUB_PAUSE=0`; s2, s6 and s7b run with the default `STUB_PAUSE=1`.

## References

<!-- sb:hint  Related docs or files, one path per line. -->

docs/tests/lib-work-parallel.sh
docs/tests/lib-work-stub.sh
docs/tasks/doing/955-fix-plan-74-bash-docs-tests-test-work-parallel-sh.md
docs/sprintbias/guides/test.md
docs/guides/running-tests.md

## Grounding

**Touching:** docs/tests/lib-work-parallel.sh
**Uses:** docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/work.sh, docs/tests/test-work-parallel.sh, docs/tests/test-work-parallel-plan.sh
**Sources:** `docs/tests/` (the test-*.sh suite: sandboxed project, stub AI CLI), `docs/tests/lib-work-parallel.sh` (the parallel pool suite's sections), `docs/tests/lib-work-stub.sh` (the stub CLI and its event waits)
**Standards:** `docs/sprintbias/guides/test.md` → ## Test loop (audit a failing test before the code: one that leans on the clock is wrong); `docs/project.md` → ## Known edges, Timing and load (outside load stretches scripts 2–3×); `lib-work-parallel.sh` header: "Each wait is on an event, through wait_for".
**Terms:**
- None.
**Conflicts:**
- Task title lists s1, s2, s6, s7b, s13, s10, s20; the code shows s1, s10 and s13 have no check that needs a running task, and s14 does → convert s2, s6, s7b, s14, s20; leave s1, s8, s10, s13 (see Notes).
- #955 (doing/, not landed) changes the same file → **Depends on**: 955, so this builds on its s19 fix.

## Questions

**Status: READY**

### Already complete
- s19 already waits on an event (`STUB_UNTIL_502=files-repair`, #955).
- s1's breaker (`STUB_BREAK_UNTIL_101="work-start 103"`), s10's and s13's proof scripts (wait on `work-start 203`/`513`), and s16 (`STUB_UNTIL_763="work-start 762"`) already wait on events; their remaining pauses gate no check.
- `STUB_UNTIL_<id>` (comma-separated events, 60 s cap) exists in `_stub_one`, `docs/tests/lib-work-stub.sh`.

### Remaining work
- s2: `STUB_PAUSE_201=4` → `STUB_UNTIL_201="work-start 203"`.
- s6: add `STUB_UNTIL_601="work-end 602"`; drop or keep `STUB_PAUSE_602=2`.
- s7b: log a "stopped 711" event from a background `wait_for`; `STUB_UNTIL_713="stopped 711"`; check by event order; update the header's duration line.
- s14: the mover subshell logs "moved 552"; `STUB_PAUSE_551=3` → `STUB_UNTIL_551="moved 552"`.
- s20: `STUB_PAUSE_801=2` → `STUB_UNTIL_801="work-start 802"`.
- Run both suites alone and four at once, twice.

### Questions for the developer
None — task is fully defined.

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

## Test log

- `for i in 1 2 3 4; do bash docs/tests/test-work-parallel.sh & done; wait` (round 2, copy 2): FAIL `713 was still running when 711 stopped, and ran to its end`, FAIL `the other slots land`. Under load, 711's `**Reason**: timed out` line landed more than 3 s after its 6 s stop, so 713 hit its own 6 s limit first. Fixed by widening both sides to about 5 s (WORK_TIMEOUT 10, `STUB_PAUSE_712=5`); the next two load rounds passed.

## Completed

**Summary**: Sections s2, s6, s7b, s14 and s20 of the parallel pool suite now hold their running task on the event each check needs (another task's start or end, a logged "moved 552" or "stopped 711") instead of a fixed pause.

### Files changed
docs/tests/lib-work-parallel.sh

### Decided
- Decided: s2 `STUB_UNTIL_201="work-start 203"`, s20 `STUB_UNTIL_801="work-start 802"`, s6 `STUB_UNTIL_601="work-end 602"` (the 602 pause dropped, the 5 s linger kept as the window), s14's mover logs `moved 552` and 551 waits on it, because each check then rests on the order it states.
- Decided: s7b logs `stopped 711` from a background `wait_for` on 711's `**Reason**: timed out` line, 713 waits on it, and the check compares `at stopped 711` with `at work-end 713`, because the stop is the event the check is about, and the run's journal has no earlier sign (the killed session writes no `session_ended`).
- Decided: s7b runs at WORK_TIMEOUT 20 with `STUB_PAUSE_712=5` (re-decided by the breaker; was 10), and its order check reads `at work-start 713` before `at stopped 711`, because 713 waits on the stop, so its end always follows it, and the old clause passed even when 713 started after 711's stop. Under load 712's landing delays 713's start to 17-23 s after 711's, and the stop's stamp lags the kill by up to 9 s; 20 s keeps 713's start inside the window at four or more concurrent suites. It costs about 10 s in the "s7 s7b" group (32 s alone), which still ends under s8 (34 s). The test keeps the stamp event rather than watching 711's stub die, because the stamp's lag widens the window, and a heavily loaded machine then gets at worst a rare false green, never a false red.
- Decided: the header now says only section 8 measures a duration, and that an event the stub cannot see ("moved ID", "stopped ID") is logged by the test itself, because 7b no longer reads seconds.

### Edges found
- Timing and load: the time from a WORK_TIMEOUT kill to the `**Reason**` stamp grows past 3 s under four concurrent suites (each running its groups at once).
- Missing event: a broken event name in s2 (`work-start 299`) leaves the check green after the stub's 60 s cap (the run took 74 s), because 203 really runs beside 201. Only holds whose check reads the event's order fail on it. Breaking s7b's (`stopped 799`) failed plainly in 28 s: `713 was still running when 711 stopped…` and `the other slots land` read FAIL, with no hang. Both edits were restored.
- Timing and load: s7b's order check held by construction: 713 waits on `stopped 711`, so `stopped 711` < `work-end 713` passed even when 713 started after the stop. Six suites at once showed exactly that (711 started at :57, its stop was logged at :75, 713 started at :75); with the start clause, 3 of 4 loaded runs failed at WORK_TIMEOUT 10. Fixed with the start clause and WORK_TIMEOUT 20; 26/26 passed under 10-way load.

### Checks run
- `bash docs/tests/test-work-parallel.sh`: 150 passed, 0 failed; `bash docs/tests/test-work-parallel-plan.sh`: 132 passed, 0 failed (alone, after the final edit).
- Four copies of each at once, twice, after the final edit: 16/16 passed, 0 failed.
- Hand-broken event (s7b `stopped 799`): 2 FAIL in 28 s, then restored.
- `grep -n "measure a duration" docs/tests/lib-work-parallel.sh`: no match; line 101 reads "only 8 measures a duration".
- What the tests guard: s2, s20 (a free task runs alongside a held one), s6 (a self-moved prerequisite that is still running holds its dependent while a slot is free), s7b (a WORK_TIMEOUT stops only its own slot), s14 (a task moved out of next/ mid-run is skipped). Each now fails only when `work.sh` breaks that rule, not when the machine is slow.

### Outside failures
- `bash docs/tests/test-work-parallel.sh` — expected: s7 (a hung breaker past BREAK_TIMEOUT 2 s is killed and its task gets a `**Breaker**: not run` note); actual: once in 8 copies under 4-way load, "the hung breaker never finished (killed)" and "the task gets a not-run note" read FAIL (a `break-end 701` was logged although its pause is 600 s), and 10 loaded copies of s7 alone then passed. s7 is outside this task's converted sections. → #955

### Rules checked
- Each test runs the same without the clock — fail, fixed (docs/tests/lib-work-parallel.sh:571: s7b's window was too narrow for load; WORK_TIMEOUT 20 and a start-order clause)
- A case names the real failure it guards — pass (docs/tests/lib-work-parallel.sh:578)
- Audit a failing test before the code; one leaning on the clock is wrong — pass (docs/tests/lib-work-parallel.sh:181, :537, :898, :1001 wait on events)
- Test each class the Done when names — pass (missing event: s7b `stopped 799` fails plainly in 27 s)

**Breaker**: 7 cases tried · 1 fixed · 1 filed · $1.41

**Proof**: 2026-12-14 · bash docs/tests/test-work-parallel.sh; bash docs/tests/test-work-parallel-plan.sh · pass
