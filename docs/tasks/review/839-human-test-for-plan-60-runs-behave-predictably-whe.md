# Task 839: Human test for plan 60: Runs behave predictably wherever they start

**Owner**: human
**Created**: 2026-12-10
**Plan**: 60
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 60 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 60` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:60`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. An agent starts a real background run and watches it.**

- [ ] #836: In a real Claude Code or Grok session, asking the agent to "run the next plan in the background and watch it" leads it to the exec command and to `./sprint.sh status` without extra prompting.

**2. Spawned workers get one consistent no-nesting instruction.**

- [ ] #808: On a live Grok session, a `chat` chain runs two links without a nesting-depth error.

**3. A model pin equal to the other provider's default converts silently.**

- [ ] #809: On an install whose settings carry `MODEL_DEFAULT=opus`, a one-run `-g` AI command (for example `./sprint.sh -g chat`) prints no model warning.

**4. The fallback CLI profile drops the chat system prompt.**

- [ ] #730: A real unprofiled CLI (for example `codex`) started through `./sprint.sh chat <id>` follows the chat modes and rules, not only the opening line

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:60 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
