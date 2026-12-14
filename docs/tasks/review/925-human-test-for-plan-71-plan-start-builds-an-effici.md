# Task 925: Human test for plan 71: Plan start builds an efficient plan and tests it once

**Owner**: human
**Created**: 2026-12-13
**Plan**: 71
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 71 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 71` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:71`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. A worker waiting on its own tests lands in one run.**

- [x] #920: On a live Claude Code `./sprint.sh work plan <N>` run, a worker that backgrounds a slow test and ends its turn lands its task in one run: the job outlives the CLI's end, and the resume reads its exit code and output tail. The stub test proves the harness side; whether Claude Code leaves a backgrounded job running when its `-p` session ends is proved only live.
- [ ] #920 assumed: the resume gets the background job's output. The stub test cannot prove this; only a live Claude Code run can. When the run waits on a job, it reads the job's exit code from its own record and the last 40 lines of output from the job's stdout file. That works when stdout is a file: Claude Code's background output file, or a redirect in the command (`… > test.log`). When stdout is a pipe (`… | tee test.log`), the run cannot read it, so the resume gives the command and exit code and says "Output: unreadable (it went to a pipe or a terminal, not a file)". Check it in the run from the line above:
  - The run journal (`docs/tmp/run-work-*.jsonl`) has a `proof_waiting` event for the task, with the job's real exit code (not `?`) and the seconds it waited.
  - In the task's log, the resumed worker acts on the test result (it names the pass or the failure) instead of starting the slow suite again.
  - Optional pipe case: have a worker run its slow test as `… | tee test.log` in the background. The run still waits and resumes once, and the resumed worker says it could not read the output and reads `test.log` itself.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:71 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
