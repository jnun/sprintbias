# Task 937: The three slowest suite scripts finish sooner and pass on a busy machine

**Feature**: none
**Created**: 2026-12-13
**Plan**: 73
**From plan**: none
**Depends on**: 931
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-resume.sh, bash docs/tests/test-work-parallel.sh, bash docs/tests/test-work-parallel-plan.sh, bash docs/tests/test-run-all-summary.sh
**Refined**: 0
**Reworked**: 0

## Problem

Every plan close and release waits on the full suite. Plan 72's run took 371 s on a quiet machine (2,232 CPU seconds, load 4.18 on 10 cores), and three scripts set that time: `test-work-parallel.sh` (207 CPU s), `test-work-parallel-plan.sh` (201 CPU s) and `test-work-resume.sh` (163 s elapsed, only 67 CPU s, so it mostly waits). The parallel scripts start a whole stubbed `work` run to prove decisions a function makes; the resume script waits on fixed sleeps and timeouts. A test that waits on a fixed number of seconds also fails on a busy machine (#945). Make these three scripts prove the same behavior in less time, and wait on events so machine load cannot fail them.

## Done when (automated)

- [x] Goal (wait on events, so a busy machine cannot fail them): `test-work-resume.sh` waits on the event each check needs (a file, a pid, a line in a log), never on a fixed sleep or a timeout running out, and proves the same behaviors. `bash docs/tests/test-work-resume.sh`
- [x] Goal (wait on events), one helper: `lib-work-stub.sh` holds the one event wait (`wait_for CAP CMD…`, polling CMD until it succeeds or CAP seconds pass), and `lib-work-resume.sh`, `lib-work-parallel.sh` (its `until_event` and polling loops) and `test-work-resume.sh` wait only through it, stub scripts they write excepted. A check in `test-work-resume.sh` greps the three files and fails on a polling loop of their own. `bash docs/tests/test-work-resume.sh`
- [x] Antifragile: an event that never arrives ends the wait at its cap with one line naming the event and a failed check, never a hang. A case in `test-work-resume.sh` waits 1 s on a file that never appears and sees that line and a non-zero return. `bash docs/tests/test-work-resume.sh`
- [x] Goal (the slowest scripts prove the same behavior sooner): in `test-work-parallel.sh` and `test-work-parallel-plan.sh`, each section that starts a whole stubbed `work` run to prove one decision (an overlap, a hold, a launch order) proves it through the function that makes the decision; sections that prove the pool itself (slots, landing, stopping) keep their run. `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-work-parallel-plan.sh`
- [x] Goal (the same behavior): no behavior loses its check: ## Completed lists each removed or merged check beside the check that now proves it. `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-work-parallel-plan.sh`, `bash docs/tests/test-work-resume.sh`
- [ ] Goal (sooner): ## Completed records each of the three scripts' elapsed and CPU seconds before and after, and the suite's, from `docs/tmp/run-all-times`. `bash docs/tests/test-work-resume.sh`
- [x] The shared stub still loads and keeps its contract after `wait_for` joins it. `bash docs/tests/test-ai-stub.sh`
- [x] Goal (budgets are goals): a script over `RUN_ALL_BUDGET` prints its `slow:` line and the suite's exit code is unchanged; this task changes no budget. `bash docs/tests/test-run-all-summary.sh`

## Signoff (human)

None — the scripts and their recorded times prove everything.

## Notes

- Decided: the goal is the full suite under 5 minutes on a quiet machine, a goal and never a gate: a run over it still passes, and this task lands on its recorded numbers either way, because a number must never block a test or shipped work.
- Decided: quality first. A speedup that drops a check is not taken; when a script cannot get faster without losing a check, keep the check and record why under ## Completed. If none of the three can, close this task with that record.
- Decided: wait on events, not seconds, because a busy machine stretches seconds and an event arrives when it arrives.
- Decided: only these three scripts, because the CPU measure from #931 shows the others are under budget and were slow from machine load, not their own cost.
- `RUN_ALL_BUDGET` stays a warning (a `slow:` line, exit code unchanged); `RUN_ALL_TIMEOUT` stays the one stop, for a hung script.
- Baseline: take the before numbers from the newest `docs/tmp/run-all-times` when work starts. The 2026-12-14 12:05 run already reads lower than the Problem's (parallel 72 s / 111 CPU s, parallel-plan 75 / 146, resume 150 / 60), and resume is still the one that mostly waits.
- Decided: one `wait_for` in `lib-work-stub.sh`, because both libs already source it and `until_event` plus the resume loops are three copies of the same poll.
- #897 and #898 wait on this task, because they add unit cases to `lib-work-parallel.sh`.
- Decided: `wait_for` sits in the part of `lib-work-stub.sh` every sourcer loads (not only under `--stub`), and the stub scripts it writes (the `for _ in $(seq …)` loops inside generated stubs at `lib-work-stub.sh` ~180/198 and `lib-work-parallel.sh` ~664/810/860/1020) keep their own loops, because they run as separate processes that never source the lib.
- Decided: a fixed `sleep` that stands for work time inside a stub (`STUB_PAUSE`, `sleep 60` as a hung job) stays; only a sleep the test itself waits on becomes an event wait, because the stub's sleep is the behavior under test, not the wait.

## References

## Grounding

**Touching:** docs/tests/lib-work-stub.sh, docs/tests/lib-work-resume.sh, docs/tests/lib-work-parallel.sh, docs/tests/test-work-resume.sh, docs/tests/test-work-parallel.sh, docs/tests/test-work-parallel-plan.sh
**Uses:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/lib.sh, docs/tests/run-all.sh, docs/tests/lib-checks.sh
**Sources:** `docs/guides/running-tests.md` (tiers, unit script contract), `docs/project.md` ## Known edges (Timing and load; Test harness)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (prove a decision at the smallest unit that makes it), ## Edge cases (the cap-reached case); `docs/guides/running-tests.md` → ## Unit Script Contract
**Terms:**
- None.
**Conflicts:**
- `lib-work-stub.sh` is sourced by about 30 other suite scripts, so a name it adds reaches all of them → `wait_for` is a new name (none exists in `docs/tests/` or `docs/sprintbias/scripts/`), and `bash docs/tests/test-ai-stub.sh` guards the stub contract.
- Known edges (Timing and load) says outside load stretches scripts 2–3× → the before/after numbers come from quiet runs of `docs/tmp/run-all-times`, as the Notes say.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `wait_for` exists nowhere in `docs/tests/` or `docs/sprintbias/scripts/`.
- `lib-work-parallel.sh:1023` still defines its own `until_event`; lines 286, 289, 359, 361, 370, 491 poll with their own `while`/`for … sleep` loops, and 280/286/361 add fixed `sleep 1`/`sleep 2`.
- `lib-work-resume.sh:85,92` and `test-work-resume.sh:293-294` wait with fixed `sleep 0.5`/`sleep 0.3` and a private poll loop.
- `test-work-parallel.sh` / `-plan.sh` still run every section (`s1`…`s21`) as whole stubbed `work` runs through `run_groups`.
- #931 (the dependency) is in done/; `run-all.sh` already prints `slow:` against `RUN_ALL_BUDGET` without changing the exit code.

### Remaining work
- Add `wait_for CAP CMD…` to `lib-work-stub.sh`, printing one line naming the event and returning non-zero at the cap.
- Route `until_event`, the parallel lib's polling loops and the resume lib/test waits through it; drop the fixed settle sleeps.
- Add the grep check and the 1 s never-arriving-file case to `test-work-resume.sh`.
- Turn decision-only sections in `lib-work-parallel.sh` (overlap, hold, launch order) into direct calls to the deciding functions; keep pool sections whole.
- Record removed/merged checks and before/after timings under ## Completed.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-work-resume.sh` run as a `&` job (timing harness): `FAIL: Ctrl-C: work says it was interrupted (missing: ▸ Interrupted)`. HEAD fails the same way there; a `&` job starts with SIGINT ignored (Known edges, Signals). In the foreground it passes, 140/140.

## Completed

**Summary**: The suite's waits now go through one `wait_for` in `lib-work-stub.sh`, the resume and parallel tests wait on events instead of fixed sleeps, and the parallel script proves its overlap, hold and launch-order decisions through the functions that make them, cutting its CPU by about a third.

### Files changed
- docs/tests/lib-work-stub.sh
- docs/tests/lib-work-resume.sh
- docs/tests/lib-work-parallel.sh
- docs/tests/test-work-resume.sh
- docs/tests/test-work-parallel.sh

### Decided
- Decided: `wait_for CAP CMD…` polls every 0.1 s and counts tries (CAP × 10), not wall seconds, and prints its one line (`  wait_for: no event after Ns: CMD…`) on stderr, because a loaded machine should stretch the cap, not shorten it, and stderr keeps the line out of a caller's `$(…)` result while run_groups' `2>&1` still shows it.
- Decided: callers write `wait_for … || true` and let the next check fail, because `set -e` would otherwise end the whole group at the first missed event and hide every later check.
- Decided: a negative check that used to wait ("291 has not started while dill holds 290", "412 not started", both after a fixed `sleep 2`) becomes an order check against a `moved ID` line the test writes to `$STUB_EVENTS` when it releases the hold, because the order holds on any machine and a fixed wait proves nothing on a slow one.
- Decided: the resume stub's tool command starts its SECS only once the stub CLI has exited (`while kill -0 $$ …`), because a fixed `sleep 3` bet that the session ends inside 3 s, which a busy machine can lose; the "CLI stays up" case drops from 3 s to 1 s on that event.
- Decided: the resume stub waits for tool-shell.sh's group record (`tool_up`) in place of `sleep 0.5`, and writes `docs/tmp/stub-hang` before its hang so the Ctrl-C case waits on that file in place of `sleep 0.3`, because each is the event the next step reads.
- Decided: Test 3's live journal pid waits until `ps` shows it running fake-work.sh, because before its exec the child still reads as the test script and work would resume the task.
- Decided: the WORK_TIMEOUT (4 s), KILL_GRACE (1 s) and the tool commands' SECS in `test-work-resume.sh` stay, because each is the behavior under test (the run must stop a wait at its limit, or wait a command out), not a wait the test makes.
- Decided: s2b, s2c, s2d, s9's held pair and s17's dead-member case call `sprintbias_task_overlap`, `sprintbias_doing_hold`, `sprintbias_hold_why` and `work --dry-run`'s launch order on the board; section 2 keeps its run as the one proof that the pool honors a hold, prints its wait line once and drains.
- Decided: s17 keeps one whole run, because "the run polls on while a crew member holds a file and starts the task once it leaves doing/" is the pool's own behavior (`_HELD_OUT`), which no function returns.
- Decided: s2c's missing-Tests-script case (#888) keeps a one-task run, because the harness proof that holds it is landing behavior and no other script covers it.
- Decided: s15 and s15b keep their whole runs, because `_batch_from` reads the run's live queue arrays and the dry run shows no batches, so no callable unit proves batching without a work.sh change; filed as #951.
- Decided: the plan script's other sections (s10–s14, s20, s21) keep their runs, because each proves the run itself: follow-ons joining a live run, the landing breaker, slots, the checkout lock, named-run claims.
- Decided: test-work-parallel.sh runs 8 groups in place of 10 (the unit sections share one group), because the units now cost seconds and fewer concurrent boards load the machine less.
- Decided: the grep check (`own_waits`) flags any foreground `sleep` in the three files outside the stub scripts they write (heredoc bodies, `printf` lines, quoted script lines), comments, and a backgrounded `sleep N &` that stands in for a live process, because any foreground sleep there is either a fixed wait or a private poll loop.

### Checks removed or merged (each beside what now proves it)
- s2b "232 starts after 231 ends", "242 starts after 241 ends"; s2c "262 starts after 261 ends"; s2d "255 starts after 254 ends"; s9 "…and the run still drains" → s2 "202 starts after 201 ends" and "all three land" (the pool honors a hold and drains), plus each pair's `why`/`ov` check (the hold itself).
- s2b "232 waits … (one line)", "242 waits … (one line)"; s2d "255 waits … (one line)" → the exact reason through `sprintbias_hold_why` ("…said in its wait line"), and s2 "202 waits on 201's file (one line)" with s8 "6 tasks on one file print one wait line each" for once-per-file printing.
- s2b "all seven land", "all three land" (241 run); s2d "all three land" ×2 → s2 "all three land".
- s2d "three audit-shaped tasks launch together" (overlap in a run, no "waits:") → the same check through `apart` on each pair.
- s2c "six land; 264 (missing Tests script) is held" → "264 (missing Tests script) is held in doing/" (one-task run, Done: 0 completed, 1 failed).
- s17 "291 has not started while dill holds 290" and "291 runs once 290 leaves doing/" → "291 runs only once 290 leaves doing/" (work-start 291 after the moved event), plus "the hold names the task and the member" (`sprintbias_doing_hold`).
- s17 "a dead member's claim holds nothing: 294 runs" → the same check through `sprintbias_doing_hold`; "…and the claim stays with its member" → the same through `work --dry-run`.
- s18 "plan run: still running while 411 sits with dill" (no 412 start) → the kill -0 half stays; the 412 half joins "plan run: 412 starts only once 411 lands, and the run ends" (order against the moved event).
- New: "292 (no lines) is held by nothing"; resume Test 0: the cap case (4 checks), the grep check and its probe.

### Times (before → after)
From `docs/tmp/run-all-times` (2026-12-14 12:05 suite run, elapsed s / CPU s): test-work-parallel.sh 72 / 111, test-work-parallel-plan.sh 75 / 146, test-work-resume.sh 150 / 60; the suite's scripts summed 3459 elapsed / 1995 CPU. This session could not run the full suite (the harness runs it), so the after column comes from each script run alone, HEAD's copy (`docs/tmp/scratch/937/head/`) and this change back to back on the same quiet machine (elapsed s / user+sys CPU s):
- test-work-parallel.sh: 28.4 / 73.4 → 27.7 / 46.7 (CPU −36%; s8's pool-waking runs set the wall time)
- test-work-parallel-plan.sh: 23.1 / 108.7 → 23.6 / 109.4 (unchanged: its one decision-only run, s9's, was small; batching is #951)
- test-work-resume.sh: 58.8 / 27.8 → 56.5 / 28.4 (its time is the product's own waits and about 20 whole runs whose outcome is the run)
The suite's after numbers land in `docs/tmp/run-all-times` with the harness's suite run; expect about 27 CPU s fewer from test-work-parallel.sh.

### Checks run
- `bash docs/tests/test-work-resume.sh` — 140 passed, 0 failed
- `bash docs/tests/test-work-parallel.sh` — 149 passed, 0 failed (three runs)
- `bash docs/tests/test-work-parallel-plan.sh` — 130 passed, 0 failed (two runs)
- `bash docs/tests/test-ai-stub.sh` — 52 passed, 0 failed
- `bash docs/tests/test-run-all-summary.sh` — 46 passed, 0 failed (no budget changed)
- Busy machine: all three scripts at once — parallel and plan pass; resume's one miss is below.

### Edges found
- Timing and load: a live pid started with `cmd &` reads as the parent script in `ps` until its exec, so a liveness check made at once can see the wrong program (Test 3 now waits for `ps` to show it).
- Signals: run from a `&` job, test-work-resume.sh's Ctrl-C case fails ("missing: ▸ Interrupted") at HEAD and after alike, because the job starts with SIGINT ignored (Known edges, Signals); in the foreground and under run-all's shim it passes.
- Malformed: the own_waits grep check missed a fixed wait written `sleep 1 || true`, `sleep 0.5 && x`, `sleep "$n"`, `sleep 0.2 2>/dev/null` or `sleep 2   # settle`, so such a wait could come back unflagged; it now flags each, and still skips a backgrounded `sleep 60 >/dev/null 2>&1 & spid=$!` (test-work-resume.sh:58-71).
- Empty: `apart A B` passed for ids with no task file (`sprintbias_task_overlap "" ""` returns 1), so a typo'd id read as "runs side by side"; it now needs both files (lib-work-parallel.sh:141, check at :200).

### Rules checked
- Prove a decision at the smallest unit; a whole run only when the outcome is the run — pass (docs/tests/lib-work-parallel.sh:125-143)
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/test-work-resume.sh:58, docs/tests/lib-work-parallel.sh:141)
- Each test case names the failure it guards — pass (docs/tests/test-work-resume.sh:39,62,68)
- Each test sets up what it needs (own data, stubs) — pass (docs/tests/test-work-resume.sh:40,65)
- Waits: a condition with a deadline, not a fixed sleep — pass (docs/tests/lib-work-stub.sh:265)
- Timing: assert event order, not elapsed seconds — pass (docs/tests/lib-work-parallel.sh:311-317)
- Each Decided: line holds against the goals and sources of truth — pass (task ### Decided; the "sooner" Done when line still waits on the harness's suite run for its after numbers)

### Doc follow-ups
- `docs/guides/running-tests.md` — ## Unit Script Contract, the Waits row: name the helper ("Wait through `wait_for CAP CMD…` from docs/tests/lib-work-stub.sh: an event with a cap, never a fixed sleep"), because the suite now has one event wait and the contract should point new scripts at it.

**Breaker**: 16 cases tried · 2 fixed · 0 filed · $1.21

**Proof**: 2026-12-14 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-work-parallel-plan.sh; bash docs/tests/test-run-all-summary.sh · pass
