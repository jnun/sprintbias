# Task 827: Human test for plan 58: Lean and self-healing: ids, validate and GitHub sync

**Owner**: human
**Created**: 2026-12-07
**Plan**: 58
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 58 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 58` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:58`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Sync follows the default branch and installs pin a release.**

- [ ] #825: On a test repo installed at a pinned tag, push a task move and see the sync run from that tag.

**2. The label workflow degrades as gently as the task sync.**

- [ ] #826: In a real repo with `PROJECT_NUMBER` set and no `GH_PROJECT_TOKEN` secret, applying a `doing` label gives a green run with the warning in its annotations.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:58 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
