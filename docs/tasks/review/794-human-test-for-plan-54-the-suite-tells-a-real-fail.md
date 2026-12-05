# Task 794: Human test for plan 54: The suite tells a real failure from a busy machine

**Owner**: human
**Created**: 2026-12-05
**Plan**: 54
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 54 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 54` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:54`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The full suite ends green twice in a row on a clean tree.**

- [ ] #793 assumed: None.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:54 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
