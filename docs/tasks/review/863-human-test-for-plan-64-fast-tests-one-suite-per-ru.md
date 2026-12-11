# Task 863: Human test for plan 64: Fast tests: one suite per run, few short tests

**Owner**: human
**Created**: 2026-12-10
**Plan**: 64
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 64 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 64` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:64`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Polish runs the full suite once per run, at the end.**

- [ ] #858: One real `./sprint.sh work` over two plans in review runs the suite once at the end, and its log reads clearly (which plans the green run stamped).

**2. Tests stay few and fast: the policy and polish's prompt say so.**

- [ ] #859: The new test.md lines read as plain, short guidance a newcomer follows without translating.

**3. The whole plan.**

- [ ] #861 — A release ships only from a green full suite and a working fresh install
- [ ] #862 — Headless workers run long commands without wake-ups or sleeps

**New since the last pass.**

- [ ] #862: One live headless run (`./sprint.sh polish --break <id>` or a `work` task with a long test) on Claude Code shows no ScheduleWakeup, Cron or Monitor call in its log, and the worker waits on its long command inside the session.
- [ ] #861: run ./release.sh once on the live tree to watch the suite and install gates on a real release — release.sh is the maintainer's to run (CLAUDE.md Human-owned actions); agents proved it only through --dry-run and the fixture copy

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:64 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
