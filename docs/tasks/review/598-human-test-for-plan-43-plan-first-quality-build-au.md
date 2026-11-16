# Task 598: Human test for plan 43: Plan-first quality: build, audit, finish the plan, one break pass

**Owner**: human
**Created**: 2026-11-16
**Plan**: 43
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 43 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 43` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. plan check reports a plan's shape: critical path, shared files, oversized tasks.**

- [ ] #591: Run `./sprint.sh plan check 43` and read the Shape block cold: the critical path, the overlap groups and each flag's reason make sense without opening the tasks.

**2. Every agent session gets the half-context token count crew has, not only crew.**

- [ ] #516: On real Claude Code, a long `./sprint.sh chat <id>` session past the mark shows the handoff note after a tool call, and the session writes its `Context from chat` note and names the command to resume.

**3. plan think splits oversized tasks and moves suite sweeps out of feature tasks.**

- [ ] #592: Run `./sprint.sh plan think` on a plan with one oversized member: the split tasks each read as one worker session, the sweep sits in its own task after the change, and each split shows as a `- Decided:` line.

**4. BREAK=plan is the default: tasks land on proof and a read-only audit runs beside their dependents.**

- [ ] #587: Run a 3-task chain plan with `--jobs 2` on a scratch project: the second task launches the moment the first reads proven, while the first's audit line still shows running.

**5. Each parallel job gets its own SPRINTBIAS_SLOT so tests can keep their data apart.**

- [ ] #590: On a project with a real test database, map the slot in its test setup, run `./sprint.sh work --jobs 2`, and see two tasks test against separate databases with no cross-task failures.

**6. A dependent builds against its prerequisite's written interface and proves once it lands.**

- [ ] #594: On a real plan, a dependent stamped `(interface)` starts while its prerequisite is still in `doing/`, and the run summary makes clear it is waiting to prove, not landed.

**7. The manual and the work, polish, promote and plan help describe the four stages.**

- [ ] #596: Read `./sprint.sh help work`, `help promote` and `help plan` cold: the four stages read as one story in one pass (this joins the plan's human test).

**8. The whole plan.**

- [ ] Run a real 10+ task plan on a scratch project with `--jobs 3`: dependents start as soon as their prerequisite reads proven, no task reads unproven while its tests pass, and `promote plan:N` runs one break pass and signs off.
- [ ] Read the `work`, `promote` and `plan` help pages cold: the four stages make sense in one reading.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:43 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
