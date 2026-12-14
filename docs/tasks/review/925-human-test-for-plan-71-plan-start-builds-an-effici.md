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

- [ ] #920: On a live Claude Code `./sprint.sh work plan <N>` run, a worker that backgrounds a slow test and ends its turn lands its task in one run: the job outlives the CLI's end, and the resume reads its exit code and output tail. The stub test proves the harness side; whether Claude Code leaves a backgrounded job running when its `-p` session ends is proved only live.
- [ ] #920 assumed: Claude Code keeps a backgrounded tool command running after its `-p` session ends, and its stdout is a file (its background output file) or a redirect in the command; when it is a pipe, the resume says the output was unreadable. Proved only live (## Signoff).

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:71 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
