# Plan 44: Clean harness: runs end clean, suite fast, code lean

**Finished**: 2026-11-23 · **Members**: 20

## Goal

Make `./sprint.sh work` a harness a person can trust: every run ends on its
own, reports each task's real state, and leaves nothing running. Make the full
suite fast enough that nobody skips it or waits on it in the background, and
cut `lib.sh` and `work.sh` back so the next change is cheaper to make and to
read. On 2026-11-18 task 478 was built and tested, then reported failed after
128 minutes, because a test hung, the suite's time limit never fired, and the
worker waited on it.

## Why

The harness doubled in size in a month (`lib.sh` 3,900 to 8,100 lines, 37 to
75 test scripts) while each run grew more fragile. Fixing forward keeps
crew, handoff, plan check and plan 36's work. The order follows the five
steps: stop the failures first (627 to 631, with 636 giving every worker an
end and 649 sparing a worker that is still talking), then delete (633, 634,
641), then speed up the suite that remains (632, 647). The human test (637)
proves the whole with the real CLI.

Before `plan start`, the maintainer commits a checkpoint so any task here can
be undone with git.

## Decided

- Decided: #636 joins the plan, because the Goal says every run ends on its
  own and `work.sh` has no time limit on a worker session (only the breaker
  has one, `BREAK_TIMEOUT`); #629 already names a time limit that nothing
  provides.
- Decided: the delete passes (633, 634) come before the suite speed-up (632),
  because the five steps put delete before speed, and the tests that go with
  deleted code should not be timed or tuned first.
- Decided: members name no "`bash docs/tests/run-all.sh` is green" line,
  because test.md says the full suite runs once, at plan close, and this
  repo's `config.local` sets `TEST_SUITE`, so `promote plan:44` runs it; a
  worker waiting on the suite is the 478 failure this plan fixes.
- Decided: the end-to-end proof is the human test's real-CLI run, not another
  stub-CLI script, because `test-work-resume.sh` already drives `work` through
  hang, crash, timeout, a background child and parallel slots, and it is the
  suite's slowest script; a second stub run would add time and find the same
  bugs.
- Decided: the pty-under-load hangs (chat sweep, crew orcha handoff,
  chat-bugs Test 5) are one cause and one task, #643.
- Decided: #649 joins the plan, because a healthy worker killed at the attempt
  cap lands `failed`, and the Goal says each run reports a task's real state.

## What changed

- #627 — run-all.sh stops a hung script and everything under it at the cap: `run-all.sh` caps each script with a shell watchdog that stops the script's whole process tree at `RUN_ALL_TIMEOUT` or on Ctrl-C/TERM, through a new shared `sprintbias_kill_tree` in `lib.sh`, and needs no `timeout`/`gtimeout`. (docs/tasks/done/627-run-all-sh-stops-a-hung-script-and-everything-unde.md)
- #628 — Suite tests cannot hang: test-chat-folder sweep gets a watchdog, test-policy flake fixed: Every pseudo-terminal test now runs through one helper, `docs/tests/lib-pty.sh` (`pty_run`), which stops the whole tree at a time limit and fails the calling script with a line naming the timeout. Test 5 now types its key only once the sweep shows it is waiting. `test-policy.sh` no longer picks up the environment of the run that starts it. (docs/tasks/done/628-suite-tests-cannot-hang-test-chat-folder-sweep-get.md)
- #638 — Fix #628: Decided lines hold up against the goals: `test-policy.sh` renders in a copy that also holds `docs/project.md` and `docs/guides/`, so the renders check the full project form again, and a new check fails when they fall back to the "no project map" form. (docs/tasks/done/638-fix-628-decided-lines-hold-up-against-the-goals.md)
- #629 — A worker run leaves no process behind when it ends: `work` and the breaker now mark each run's processes through an inherited environment variable and, however the run ends (clean exit, crash, Ctrl-C/TERM), stop every process still carrying the mark plus its tree (TERM, grace, KILL), sequentially, in each parallel slot and in the breaker. (docs/tasks/done/629-a-worker-run-leaves-no-process-behind-when-it-ends.md)
- #640 — Fix #629: Done when 2, parallel slots, Ctrl-C to `work --jobs 2`: The parallel `work` Ctrl-C/TERM stop now runs to its end on bash 3.2: while the poll waits in `read -t`, the trap only sets a flag and the read's return runs the stop (TERM, grace, KILL, closing line, exit 130). (docs/tasks/done/640-fix-629-done-when-2-parallel-slots-ctrl-c-to-work.md)
- #630 — A run that wrote ## Completed lands in review, whatever its exit: `work` now lands a task whose worker wrote `## Completed` even when the session crashed, timed out or was stopped, once its **Tests** prove it, and notes how the session ended; unproven, it stays in doing/ failed and names the failing command. (docs/tasks/done/630-a-run-that-wrote-completed-lands-in-review-whateve.md)
- #636 — A worker session stops at WORK_TIMEOUT and lands by what it wrote: Every worker session now stops at `WORK_TIMEOUT` seconds (default 7200, 0 = off) with its whole process tree, prints one line naming the limit, and lands by what it wrote on #630's path. (docs/tasks/done/636-a-worker-session-stops-at-work-timeout-and-lands-b.md)
- #649 — A worker that keeps sending events runs past the attempt cap; only a silent stream is stopped: The Claude profile's per-attempt limit is now silence on the stream: a python3 watchdog relays each attempt's output, resets its clock on every event, and stops (124, resumed) only an attempt that sends nothing for `SPRINTBIAS_ATTEMPT_TIMEOUT` seconds. (docs/tasks/done/649-a-worker-that-keeps-sending-events-runs-past-the-a.md)
- #650 — Fix #649: a python3 that cannot run leaves the attempt unwatched, not failed: `cli/claude.sh` uses the silence watchdog only when `python3 -c 'import sys'` succeeds, probed once per process; a python3 that exists but cannot run leaves the attempt unwatched, as KK-19d says, instead of failing every AI call. (docs/tasks/done/650-fix-649-a-python3-that-cannot-run-leaves-the-attem.md)
- #631 — A plan member's worker runs its task's Tests; the full suite runs once at plan close: The worker prompt's test rule now says a plan member's full-suite Done when line is met at plan close (`promote plan:N`), so the worker runs the task's **Tests** and targeted tests; a task in no plan runs the line itself. (docs/tasks/done/631-work-runs-the-full-suite-once-in-shell-the-worker.md)
- #633 — Delete pass on lib.sh: unused functions, settings and duplicate helpers go: lib.sh lost its dead functions, its duplicate timeout and tree-kill helpers, and its stale function index, and a new check fails whenever a lib.sh function or config key has no shipped reader. (docs/tasks/done/633-delete-pass-on-lib-sh-unused-functions-settings-an.md)
- #641 — lib.sh holds shared helpers only: one-script helpers move to their script, the largest functions shrink: lib.sh now holds shared helpers only: 50 functions whose callers sit in one script moved into that script (or into gate-lib.sh, which all their callers load), and the plan-shape awk lost its redundant cycle prunes and keyword lists. lib.sh went from 8,037 to 6,432 lines. (docs/tasks/done/641-lib-sh-holds-shared-helpers-only-one-script-helper.md)
- #642 — The progress heartbeat never stalls or hangs a command-substitution capture under a terminal: The heartbeat's ticker now holds none of the caller's fds and stops with its sleep at once, so a capture or pipe around a start/stop pair ends when its command does. (docs/tasks/done/642-the-progress-heartbeat-never-stalls-or-hangs-a-com.md)
- #643 — A chat sweep quit under a terminal always ends: no leftover holds the test's capture for 900s: pty_run's timeout now also finds the run's processes that left its tree, and stops them within a second of the limit. They are found through a lease file every process the run starts inherits (lsof) and through the run's mark. Test 5's last unlimited typist wait is bounded, and test-chat-folder.sh proves 20 `q` quits end within 10 s. (docs/tasks/done/643-a-chat-sweep-quit-under-a-terminal-always-ends-no.md)
- #634 — Delete pass on work.sh: one post-landing path: A finished task now goes through one landing function (`_post_land`: proof, checks, breaker, audit, excellence) whose steps all run through one runner (`_step`) with one time limit, one log per step and one `✓ pass / ⚠ findings / · skipped` line, and work.sh dropped from 3418 to 2733 lines (20.0% shorter). (docs/tasks/done/634-delete-pass-on-work-sh-one-post-landing-path.md)
- #646 — Fix #634: An audit that does not finish reads `skipped`, not `findings`: The landing audit reads `findings` only when `polish --code` reaches a verdict that names some (or a read-only audit counts a failing rule); an abort, a missing VERDICT, nothing to audit, or a read-only run that did not finish reads `skipped` with polish's own line as the reason. (docs/tasks/done/646-fix-634-an-audit-that-does-not-finish-reads-skippe.md)
- #645 — Fix #634: A crashed step reads `skipped` (help/work.md and the Decided line say : A breaker that ends with any exit other than 0 or a time limit now reads `· Breaker: skipped — did not finish (exit N)`, so a CLI that exits 1 (no start, an auth error) no longer reads as findings. (docs/tasks/done/645-fix-634-a-crashed-step-reads-skipped-help-work-md.md)
- #632 — Full suite runs in under 3 minutes: timed, parallel, isolated: `run-all.sh` runs the suite in parallel job slots (`-j N`, `RUN_ALL_JOBS`, default the CPU count), each with #627's cap and tree kill, prints each script's buffered block in discovery order with its time, adds `--slowest`, a run-alone list and a 600 s default cap; the suite went from more than 14 minutes to about 4 1/2, and the cut to under 3 minutes is filed as #647. (docs/tasks/done/632-full-suite-runs-in-under-3-minutes-timed-parallel.md)
- #647 — Full suite under 3 minutes: cut the slowest scripts and record two green runs: The full suite runs in about 2½ minutes on 10 CPUs (from about 4½ after #632), green twice in a row. The slow scripts were split, their fixed sleeps became waits on a condition, two load-sensitive wall-clock checks were removed, and `lib.sh` loads in about 30 ms instead of 100 ms. `CAP_DEFAULT` is 400 s. (docs/tasks/done/647-full-suite-under-3-minutes-cut-the-slowest-scripts.md)
- #637 — Human test for plan 44: Clean harness: runs end clean, suite fast, code lean (docs/tasks/done/637-human-test-for-plan-44-clean-harness-runs-end-clea.md)

## Follow-ups

- #648 — The cleanup scan after each bounded step costs less on a busy machine (docs/tasks/backlog/648-each-bounded-step-s-cleanup-scan-ps-e-over-every-u.md)
