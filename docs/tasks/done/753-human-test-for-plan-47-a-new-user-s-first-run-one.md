# Task 753: Human test for plan 47: A new user's first run: one front door, and the stack lands in the guides

**Owner**: human
**Created**: 2026-12-01
**Plan**: 47
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 47 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 47` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:47`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Setup hands a new user one front door: start for an empty folder, profile then start for code.**

- [x] #701: Install into a new empty folder: setup goes straight into the start interview, with no second front door.
- [x] #701: Install into a folder with code: setup offers the map, and when profile ends it tells you to run `./sprint.sh start "what you want"`.
- [x] #701 assumed: The start interview, opened with no words, reads well as setup's last step at a real terminal (Signoff).

**2. A new project's stack choices land in docs/guides/build.md, with docs/project.md pointing at them.**

- [x] #702: Run `./sprint.sh start "a booking page"` in an empty folder. When the interview ends, `docs/guides/build.md` names the framework and tools with a reason for each, and `docs/project.md` points at it in a line or two.
- [x] #702 assumed: The Signoff run (`./sprint.sh start "a booking page"` in an empty folder) follows the prompt text the tests pin; the AI's actual output is only checkable by a person.

**3. The whole plan.**

- [x] From a fresh empty folder, install, say what you want in the start interview, and finish it: setup never asks about the stack first, and `docs/guides/build.md` plus a short `docs/project.md` are there at the end.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:47 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
