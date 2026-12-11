# Task 835: Human test for plan 59: Standards developers adopt when they choose

**Owner**: human
**Created**: 2026-12-10
**Plan**: 59
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 59 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 59` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:59`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The whole plan.**

- [ ] Run profile in a fresh FastAPI + Next.js project: the offer reads as a choice between options, in one round. Adopt auth and bring your own for db, then read the resulting docs/guides/ and docs/project.md as a developer would.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:59 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
