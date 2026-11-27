# Task 667: Human test for plan 45: Lean harness follow-ups: no hangs, clear failures, faster suite

**Owner**: human
**Created**: 2026-11-25
**Plan**: 45
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 45 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 45` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The chat-folder sweep exits when its terminal input closes, and its test can never hang.**

- [ ] #654: Start `./sprint.sh chat backlog` in a terminal window, close the window on the first card, then `ps -ef | grep chat-folder` in another shows no sweep left.
- [ ] #654 assumed: Closing a terminal window behaves like killing the pty's `script` process (the master closes, HUP to the foreground group); the Signoff checks a real window.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:45 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
