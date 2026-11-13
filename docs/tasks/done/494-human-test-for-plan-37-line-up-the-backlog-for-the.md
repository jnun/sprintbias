# Task 494: Human test for plan 37: Line up the backlog for the orcha: one walk from task card to plan

**Owner**: human
**Created**: 2026-10-27
**Plan**: 37
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 37 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 37` reads
LANDED (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. chat backlog card shows age, code alignment score, impact, and workable or needs update.**

- [ ] #492: Read five cards from `./sprint.sh chat backlog` on this repo. Each tells you, without opening the file, whether to keep, define, or kill the task, and the second card onward shows up without the wait line.

**2. chat backlog adds a task to a plan and ends with the plans ready for the orcha.**

- [ ] #493: In `./sprint.sh chat backlog`, the `[p]` plan list is quick to read and choosing a plan takes one key and no typing beyond a new plan's name.

**3. The whole plan.**

- [ ] Walk `./sprint.sh chat backlog` on this repo end to end: judge five cards without opening their files, put three tasks into a new plan and two into an existing one, then follow the end summary's commands to an orcha session on the new plan.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:37 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
