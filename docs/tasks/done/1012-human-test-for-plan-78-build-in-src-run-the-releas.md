# Task 1012: Human test for plan 78: Build in src/, run the released install

**Owner**: human
**Created**: 2026-12-16
**Plan**: 78
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 78 and proved what a machine can. This is the one pass a
person makes in the real world: on hardware, in the live product, by eye, for
the checks no machine can prove.

When you finish this test, close the plan: `./sprint.sh ship plan:78`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The curl one-liner installs the latest release, and setup.sh's unreleased refusal names a step a curl user can take.**

- [ ] #1006: After a release that commits `src/.release-manifest` is published, the GETSTARTED one-liner run in a fresh folder installs that release with no refusal.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:78 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
