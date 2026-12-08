# Task 819: Human test for plan 57: Safe duplicate task ID repair

**Owner**: human
**Created**: 2026-12-07
**Plan**: 57
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 57 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 57` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:57`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. validate --fix resolves duplicate task IDs safely.**

- [ ] #817: In contactcmd: `./sprint.sh validate --fix --dry-run`, then `--fix`, then `./sprint.sh sync`; tasks 68 and 79 in doing/ appear on GitHub under their new IDs, and the review/ issues #35 and #45 keep their tasks.

**New since the last pass.**

- [ ] #818: In contactcmd, push once before `validate --fix` and read the sync run's annotations: one "Task N is held by more than one file" warning per duplicate pair, and issues #35 and #45 unchanged — only a person can push and watch a real Actions run, and it is the one place the new awk runs under the runner's mawk rather than the local awk

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:57 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
