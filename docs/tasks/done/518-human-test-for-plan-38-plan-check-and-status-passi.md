# Task 518: Human test for plan 38: Plan check and status: passive, plain, fast

**Owner**: human
**Created**: 2026-11-10
**Plan**: 38
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 38 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 38` reads
LANDED (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Plan check is passive: no AI, no Status explanation.**

- [ ] #505: At your own terminal, `./sprint.sh plan check <id>` on a plan with a hang-up runs no AI and changes no file.

**2. Status and plan check share one plan line in the folder words.**

- [ ] #507: `./sprint.sh status` in a real project: the Plans section reads at a glance, and the closing Next is the step you would take.
- [ ] #507 assumed: Claude Code's session registry writes compact JSON (`"name":"runner"`, numeric `"pid"`), as it does today; a spaced or quoted form would read as no live session (paused, never wrongly running).

**3. Plan rollup reads the task folders and fix tasks once per run.**

- [ ] #508: `./sprint.sh status` and `./sprint.sh plan check` in this repo and one larger real project feel instant, and each plan line reads the same as before the change.
- [ ] #508 assumed: "A fixed number of times" reads as a bound that does not grow with plans or tasks on a healthy board; a blocked/ member with an open question and a doing/ claim still read their own file (bounded by how many such members there are, not by plans x tasks). Bound asserted: find 5, grep 40, sed 20.

**4. status <id> explains one task.**

- [ ] #509: `./sprint.sh status <id>` on a few real tasks (one stuck, one landed, one in no plan) tells you what you would have dug for.
- [ ] #509 assumed: The person reads `Next: ./sprint.sh agents` as the safe step for a doing/ task a session may still hold (Signoff checks this on a real stuck task).

**5. Audit DOCUMENTATION.md: positive, brief, no redundancy, no unused commands or broken ideas.**

- [ ] #517: Read the trimmed manual top to bottom as a new agent would: each rule reads as the path to take, plain and short, and no fact is said twice.
- [ ] #517: Skim the `### Decided` list of retired commands, moved rules and kept "never" lines, and agree with each.

**6. The whole plan.**

- [ ] `./sprint.sh status` in this repo and one real project: each plan reads in one line in the folder words, and the closing Next is the step you would take.
- [ ] `./sprint.sh plan check` and `./sprint.sh plan check <id>` at your terminal: no AI runs, no file changes, and a broken plan says blocked with its cause.
- [ ] `./sprint.sh status <id>` on a stuck task, a landed one and one in no plan tells you what you would have dug for.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:38 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
