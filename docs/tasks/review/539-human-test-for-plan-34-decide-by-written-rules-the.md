# Task 539: Human test for plan 34: Consequences first: the calls that change the product lead every report

**Owner**: human
**Created**: 2026-11-12
**Plan**: 34
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 34 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 34` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. A product-facing call is a Consequence line, listed first in every end report.**

- [ ] #452: On heavymetal, run `./sprint.sh plan think` on a copy of plan 69: the final message opens with Holder, Checkout's new meaning, `held_since` and Return replacing Release, readable without opening a task.

**2. The whole plan.**

- [ ] Run `./sprint.sh plan think` on an open plan: its final message lists any Consequence first.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:34 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
