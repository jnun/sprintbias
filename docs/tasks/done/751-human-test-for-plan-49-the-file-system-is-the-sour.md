# Task 751: Human test for plan 49: The file system is the source of truth

**Owner**: human
**Created**: 2026-12-01
**Plan**: 49
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 49 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 49` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:49`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The manual names the file system as the source of truth.**

- [x] #744: Read "How it works" in `DOCUMENTATION.md`: a new user sees that git is theirs, agents work from the files, and an agent does more in git only when asked.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:49 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
