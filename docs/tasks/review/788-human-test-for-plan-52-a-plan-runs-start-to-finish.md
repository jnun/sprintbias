# Task 788: Human test for plan 52: A plan runs start to finish with no person in the loop and lands clean

**Owner**: human
**Created**: 2026-12-03
**Plan**: 52
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 52 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 52` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:52`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. The run's Cost line counts only real AI sessions.**

- [ ] #738: After the next real `work plan:N` run, the Cost line's AI time reads as believable against the wall time and job count.
- [ ] #738 assumed: A real `work plan:N` run's AI time now reads close to wall time × jobs (Signoff).

**2. Tasks state the problem and point at guides, never at line numbers.**

- [ ] #775: Run `./sprint.sh newtask "try the rules"` and open the new file; the rules read as a few plain lines at the top of the brief, and the file stays easy to fill.

**3. ship plan:N runs polish itself when the code moved since the last pass.**

- [ ] #772: On a plan that waited for its human test while other work landed, one `./sprint.sh ship plan:N` polishes, then asks the close question; the output reads clearly as one step.
- [ ] #772 assumed: A plan's polish pass with no landed non-human members returns green without a stamp, and ship goes on to the close question; the plan-state gate makes this rare.

**4. AI passes on a large plan finish their job instead of stopping at the turn limit.**

- [ ] #737: On the next large plan, `plan start` and `plan think` finish their passes without a person finishing half-edited files by hand.
- [ ] #737 assumed: A live `claude --resume ID -p …` after `error_max_turns` gets a fresh `--max-turns` budget; stubbed here, checked by the sign-off on the next large plan.

**5. Crew sheds what repeats work and the lead handover.**

- [ ] #787: Read `./sprint.sh help crew` cold: it is plain when to use crew (a member's power, a session you steer) and when to run `work plan:N`.

**6. The whole plan.**

- [ ] Run the next plan with `./sprint.sh work plan:<id>` and read its Cost line: fewer fix tasks per task than plans 45 and 48.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:52 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
