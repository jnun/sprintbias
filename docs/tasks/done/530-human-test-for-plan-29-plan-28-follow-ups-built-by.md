# Task 530: Human test for plan 29: Plan 28 follow-ups, built by a crew

**Owner**: human
**Created**: 2026-11-11
**Plan**: 29
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 29 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 29` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Plan check calls a held original with proof unproven.**

- [ ] #407: Reject a task on a scratch board and read plan check: the held line tells you what to do next.

**2. The teamwork demo is too long to follow in one sitting.**

- [ ] #410: Watch each demo at normal speed: each makes one point, and together they tell the whole story.

**3. Plan close runs the full suite twice.**

- [ ] #409: Run promote plan:N twice on a scratch board with a slow fake suite: the second run skips it and says why.

**4. The manual grew 460 words agents must load every run.**

- [ ] #411: Read Solo and Crew: a new user can tell which mode fits in under a minute.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:29 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
