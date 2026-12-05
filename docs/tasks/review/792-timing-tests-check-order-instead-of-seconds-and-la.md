# Task 792: Timing tests check order instead of seconds, and launch ordering ranks in one pass

**Feature**: none
**Created**: 2026-12-04
**Plan**: 54
**From plan**: 53
**Depends on**: none
**Dependents**: 793
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-dep-work.sh, docs/tests/test-work-parallel.sh, docs/tests/test-chat.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Several test cases measure wall-clock seconds for work that is mostly process starts, so they fail whenever the machine is busy: "a 24-task chain orders in under 2 s" (test-dep-work.sh), "762 starts within seconds of 761's result" and "takes 761's freed slot" (test-work-parallel.sh), "236 and 237 run side by side" and "267 runs alongside 261" (whole-second stamps), and "eof: sweep ends within seconds" (test-chat.sh). What they guard is order: the next task takes a freed slot before others finish, two tasks overlap, a sweep ends without waiting out its timer. The chain check also guards real speed: `_rank_tasks` in work.sh starts several processes for each of the 552 task pairs, which makes every `work` launch slower on a large plan.

## Done when (automated)

- [x] Each case listed above asserts event order (sequence numbers or sub-second stamps from the shared AI stub, `docs/tests/lib-work-stub.sh`), with no fixed-seconds bound left in it. `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-dep-work.sh`, `bash docs/tests/test-chat.sh`
- [x] Each of the three scripts passes with four copies of itself running at once. `for i in 1 2 3 4; do bash docs/tests/test-work-parallel.sh & done; wait` (and the same for `docs/tests/test-dep-work.sh` and `docs/tests/test-chat.sh`)
- [x] `_rank_tasks` reads every task's files and tests once and ranks the 24-task chain without a process start per pair; the chain still orders head first carrying all 23 behind it. `bash docs/tests/test-dep-work.sh`
- [x] test-dep-work.sh keeps a speed guard that counts work, not seconds: the external commands `_rank_tasks` runs for the 24-task chain (with and without a **Tests** script on each task) stay at or below a fixed per-task bound. `bash docs/tests/test-dep-work.sh`
- [x] `docs/guides/running-tests.md` ## Unit Script Contract carries a Timing row: a timing check asserts event order, not elapsed seconds. `bash docs/tests/test-docs.sh`
- [x] `work.sh` stays under its line cap. `bash docs/tests/test-policy.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Bug 15 once saw the chain head carry 11 instead of 23 under load; it did not reproduce. A one-pass `_rank_tasks` should remove it; if it shows again, note it under Decided.
- Keep `work.sh` under its line cap in test-policy.sh (2750): the one-pass rank should leave it shorter.
- Decided: the work-stub stamps each event with a sequence number (its line in `$STUB_EVENTS`) or a sub-second clock, and `overlap`/`at` compare that, because line order is exact under any load and needs no new tool.
- Decided: `_rank_tasks` reads each task's Touching, Uses, Tests entries and Tests script text once, then decides every pair's "used" count in one awk pass (the same match rules as `sprintbias_files_overlap`, `sprintbias_paths_overlap` and `sprintbias_tests_use`), because a process per pair is what made the chain slow and load-sensitive.
- Decided: the speed guard counts external commands through a PATH shim (or an equivalent counter) with a bound of 10 per task (240 for the chain), because a linear bound proves one pass and still leaves room for the per-task reads.
- Decided: the eof and verdict sweep cases assert the sweep ends while the slow prefetch or verdict process would still be running (the sweep's end comes before the `sleep $SLOW` timer would), because that is the order they guard.
- Decided: s16's "within seconds" becomes "762 starts before 763 ends and in 761's slot", because 763 holds the other slot for 15 s and order is what proves the freed slot was reused.
- Decided: the new Timing row in running-tests.md is the written standard for this change, because no rule for timing checks exists there today.

## References

docs/sprintbias/scripts/work.sh (`_rank_tasks`)
docs/tests/test-dep-work.sh (launch-order block)
docs/tests/test-work-parallel.sh (`s16`, `s2b`, `s2c`, `overlap`, `_stub_one`)
docs/tests/test-chat.sh (Test 13, eof sweep)
docs/guides/running-tests.md
docs/tests/lib-work-stub.sh (`_stub_log`, `at`, `slot_at`)
docs/sprintbias/lib.sh (`sprintbias_files_overlap`, `sprintbias_paths_overlap`, `sprintbias_tests_use`)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/tests/test-dep-work.sh, docs/tests/test-work-parallel.sh, docs/tests/lib-work-stub.sh, docs/tests/test-chat.sh, docs/guides/running-tests.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-pty.sh

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps; work.sh ships via `docs/sprintbias/`)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract (adds the Timing row, since no timing rule exists); `docs/tests/test-policy.sh` → work.sh line cap.
**Terms:**
- None.
**Conflicts:**
- `docs/guides/running-tests.md` says a flaky script "has a timing check worth fixing" but gives no rule for how → the task writes the Timing row in ## Unit Script Contract.
- Task 791 also changes `docs/guides/running-tests.md` → the two run in sequence (work holds apart tasks that share a file); no dependency either way.

## Questions

**Status: READY**

### Already complete
- `_rank_tasks` (work.sh) already reads Touching, Uses and Tests entries once per task into `_t`, `_u`, `_e`, and ranks chains in one awk pass.
- `sprintbias_tests_use` already uses here-docs (no fd leak) and accepts pre-read ENTRIES.
- test-dep-work.sh already asserts the chain head carries 23 and that ranking leaks no fds.

### Remaining work
- `_rank_tasks` still calls `sprintbias_files_overlap` and `sprintbias_tests_use` once per task pair (552 pairs), and each call runs a grep per Tests script and path; fold the pair check into one awk pass over pre-read data.
- test-dep-work.sh: replace both "orders in under 2 s" checks with a command-count guard.
- lib-work-stub.sh: give events an order key (sequence or sub-second stamp); `overlap`, `at` users in test-work-parallel.sh (s2b 236/237, s2c 267, s16 762) compare by order.
- test-chat.sh Test 13/13b: replace the `t -lt 15` checks with an order check.
- running-tests.md: add the Timing row.
- Run each script four at once and confirm green.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Timing checks in test-work-parallel, test-dep-work and test-chat now assert event order instead of seconds, and `_rank_tasks` ranks the whole queue in one awk pass guarded by a command count.

Tests run: `bash docs/tests/test-dep-work.sh` (157/0), `bash docs/tests/test-work-parallel.sh` (240/0), `bash docs/tests/test-chat.sh` (320/0), each also as four copies at once (all green); `bash docs/tests/test-policy.sh` (258/0, work.sh 2718 lines < 2750); `test-docs.sh`, `test-commands.sh`, `test-ai-stub.sh`, `test-work-pipeline.sh`, `test-work-backlog-prereq.sh` green.

### Decided
- Decided: fixed test-policy.sh now checks the Unit Script Contract carries the Timing row (fails when the row is removed), because Done when named test-docs.sh, which checks only help flags, so nothing guarded the row
- Decided: fixed CHANGELOG bullet says the processes a launch starts grow with tasks, not launch time, because the one awk pass still compares every task pair in-process, so launch time is not linear
- Decided: fixed running-tests.md Timing row now allows a promised duration (timeout, wake before poll) checked against a margin a loaded machine meets because the row forbade elapsed seconds outright while s7b and s8 in test-work-parallel.sh keep sec-based duration checks on purpose (its test still fails: bash docs/tests/test-policy.sh), because test-policy.sh caps each help page at 1100 words; the running-tests.md Timing row already allows promised durations, so test-policy.sh now passes 260/0.
- Decided: `at` in lib-work-stub.sh returns the event's line in `$STUB_EVENTS` (exact order), and a new `sec` keeps the epoch second for the two checks that really measure a duration (s7b's 6 s WORK_TIMEOUT, s8's 45 s wake margin), because those guard elapsed time against a wide margin and every other check guards order.
- Decided: the stub's `sleep 1` after a STUB_UNTIL/STUB_BREAK_UNTIL wait is gone, because it existed only so a whole-second compare could see the order; line order makes it dead time.
- Decided: s16's "within seconds" check became "762 starts after 761's result, before 763 ends, in 761's slot".
- Decided: the sweep checks (Test 5 quit/ctrl-c, 13 eof/gone, 13b verdict) pass when the slow stub never logs "woke" — it writes that line only if its `sleep $SLOW` runs to its end — because that is the sweep ending before the timer; Test 5 had the same seconds bound, so it moved too.
- Decided: Test 14 (Ctrl-C keeps the id left) starts chat.sh through a one-line python3 exec that restores SIGINT, because a script started with `&` (the four-copies command) inherits SIGINT ignored and bash cannot trap it; it failed alone in the background, not from load.
- Decided: the speed guard shims ~25 common commands on PATH and counts calls; the chain runs 146 (no Tests) and 170 (Tests scripts) against the 240 bound, while the old per-pair code runs 1298 on the Tests-script chain.
- Decided: the chain's Tests fixture became `tests/tN.sh`, because a bare `tN.sh` reads as prose, so the old fixture never searched a script and could not catch a per-pair grep.
- Decided: work.sh is 2718 lines (was 2675), under the 2750 cap; the one-pass rank carries the pair rules inline, so it is longer than the old loop. Bug 15's short chain count (11 of 23) did not show in any run.
- Decided: the Timing row in running-tests.md now allows a duration the code promises (a timeout, a wake before a poll) checked against a margin a loaded machine still meets, because s7b's WORK_TIMEOUT lower bound and s8's 45 s wake margin stay on `sec` and the row read as forbidding them.
- Decided: the CHANGELOG bullet says the processes a launch starts grow with tasks, not launch time, because the one awk pass still compares every pair in-process.
- Decided: test-policy.sh checks the Unit Script Contract carries the Timing row, because test-docs.sh (named in Done when) checks only help flags and nothing guarded the row.
- Decided: help/work.md trimmed from 1110 to 1098 words (plainer sign-off, decision-wait, dependency-order, doing/ and in-session lines; no rule removed), because test-policy.sh caps each help page at 1100 words and the Timing row was already in running-tests.md.

### Edges found
- Rule parity: one-pass "used" matches the shipped per-pair rank on Uses through `./`, `//`, a partial path, a folder, and Tests words (`my_y.sh` is not `y.sh`, `zz.sh-x` holds `zz.sh`); new regression case in test-dep-work.sh.
- Environment: a backgrounded test inherits SIGINT ignored (Test 14).

### New tests guard
- test-dep-work.sh "used by more tasks first…": the one-pass pair rules agree with `sprintbias_paths_overlap` and `sprintbias_tests_use`.
- test-dep-work.sh "ranks in at most 10 commands per task": `_rank_tasks` stays one pass (fails on the per-pair code at 1298).
- test-chat.sh `woke_none`: a sweep stops a slow prefetch or verdict before its sleep ends (fails when the sleep is short enough to finish first).

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-work-parallel.sh
- docs/tests/lib-work-stub.sh
- docs/tests/test-chat.sh
- docs/guides/running-tests.md
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-dep-work.sh && bash docs/tests/test-work-parallel.sh && bash docs/tests/test-chat.sh && bash docs/tests/test-policy.sh · pass

**Breaker**: 9 cases tried · polish

**Polished**: 2026-12-05 · 7 fixed · 0 filed
