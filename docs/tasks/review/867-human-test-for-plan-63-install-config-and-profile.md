# Task 867: Human test for plan 63: Install, config and profile you can trust

**Owner**: human
**Created**: 2026-12-11
**Plan**: 63
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 63 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 63` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:63`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. SPRINTBIAS_MODE=exec runs every AI command headless from an agent session.**

- [ ] #852: From a live Claude Code session, `SPRINTBIAS_MODE=exec ./sprint.sh work plan:N </dev/null` (no `env -u`) runs a real worker headless to review/.

**2. config set takes TEST_SUITE, and profile writes it once confirmed.**

- [ ] #853: On a real project, `./sprint.sh profile` asks to confirm the test command, then sets TEST_SUITE, and the next polish runs that suite.

**3. Profile records every stack layer and offers a ready audit task.**

- [ ] #856: A real `./sprint.sh profile` run on a project with one stack writes a line for every layer on its row, and the audit task it files reads as ready work.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:63 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
