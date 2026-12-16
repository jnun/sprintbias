# Task 948: Human test for plan 72: Docs in step, the philosophy shipped, and a suite you can measure

**Owner**: human
**Created**: 2026-12-14
**Plan**: 72
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 72 and proved what a machine can. This is the one pass a
person makes in the real world: on hardware, in the live product, by eye, for
the checks no machine can prove.

When you finish this test, close the plan: `./sprint.sh ship plan:72`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Ship the SprintBias philosophy: mantra and bias for done in the manual, the five steps reworded in build.md.**

- [x] #929: The mantra, Bias for done and the reworded steps read well at the top of `DOCUMENTATION.md` and in `build.md`.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:72 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
