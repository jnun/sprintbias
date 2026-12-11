# Task 876: Human test for plan 65: Green suite, and caps that hold

**Owner**: human
**Created**: 2026-12-11
**Plan**: 65
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 65 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 65` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:65`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The chat conversation's baseline offer creates the policy audit task filled in, as profile's does.**

- [ ] #866: In a live `chat` that adds the first `## Policy`, the offered task lands in backlog/ filled in and reads right.

**2. Bring project docs in step with finished work.**

- [ ] #870: None — the commands above prove every outcome.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:65 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
