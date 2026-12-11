# Task 865: Human test for plan 62: Runs you can leave alone: honest times, steady plans, no hangs

**Owner**: human
**Created**: 2026-12-11
**Plan**: 62
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 62 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 62` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:62`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. A run keeps the Mac awake until it ends.**

- [ ] #846: On a real Mac on AC power with a short sleep timer, a `work` run lasting past the timer keeps going, and `pgrep caffeinate` shows nothing once the run ends.
- [ ] #846: On a Mac with sleep set to 1 minute, a `./sprint.sh work` run longer than that stays awake until it ends (`pmset -g assertions` lists caffeinate while it runs).
- [ ] #846 assumed: A real Mac stays awake through the idle timer while caffeinate runs; the tests use a stub, so a person confirms on hardware.

**2. Bring project docs in step with finished work.**

- [ ] #841: `docs/sprintbias/guides/build.md` wording added by #684 (## Session result), #810 (the `--fixes` filing rule in ## Every change) and #837 reads right as policy.
- [ ] #841: `docs/sprintbias/guides/audit.md` "the change in review" reads right as policy.
- [ ] #841: Confirm the audit.md ## Before review wording "the change in review" (a policy doc a person owns). (#841)
- [ ] #841 assumed: The audit.md one-word fix stays as written unless the person changes it under ## Signoff (human).

**3. lib.sh is 6030 lines, over its 6000-line cap in test-policy.sh.**

- [ ] #842: None — the test-policy.sh line count proves it.

**4. A plan grows only by tasks its own run files, each one named.**

- [ ] #845: On a real plan run, the up-front set and the joined lines read clearly enough to tell planned work from added work at a glance.

**5. The whole plan.**

- [ ] #857 — Filing tasks never makes two tasks wait on each other

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:62 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
