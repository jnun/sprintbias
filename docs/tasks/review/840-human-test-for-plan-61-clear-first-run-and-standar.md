# Task 840: Human test for plan 61: Clear first run, and standards in every task

**Owner**: human
**Created**: 2026-12-10
**Plan**: 61
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 61 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 61` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:61`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Bare help at a terminal asks one question: list, search, or walk me through.**

- [ ] #724: As a newcomer, type `./sprint.sh help` in a terminal: the main commands and the menu fit on one screen and read clearly at a glance, and each of the three choices lands where its label says.

**2. Audit compares a project with its standards and files a task per gap.**

- [ ] #838: In a project with an adopted standard, "audit us against our standards" in `./sprint.sh chat` files gap tasks a team can plan from: each names the rule, its source, the current choice and the files.

**3. Bring project docs in step with landed work.**

- [ ] #726: Read the policy-guide wording changes in `build.md`, `test.md` and `audit.md` and the merged Known edges in `docs/project.md`; each still says what you mean.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:61 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
