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

- [x] #591: Run `./sprint.sh plan check 43` and read the Shape block cold: the critical path, the overlap groups and each flag's reason make sense without opening the tasks.
- [x] #591 assumed: The keyword sets read prose literally, so a task that describes a migration or UI without doing one (such as #592, which describes the field task) gets a flag; `plan think` judges it.

**2. Every agent session gets the half-context token count crew has, not only crew.**

- [x] #516: On real Claude Code, a long `./sprint.sh chat <id>` session past the mark shows the handoff note after a tool call, and the session writes its `Context from chat` note and names the command to resume.
- [x] #516 assumed: Claude Code fires `--settings` hooks and returns their `additionalContext` in headless `-p` runs the same way it does in interactive sessions (KK-46 was proven with `claude -p`); the live chat check is under ## Signoff (human).

**3. plan think splits oversized tasks and moves suite sweeps out of feature tasks.**

- [x] #592: Run `./sprint.sh plan think` on a plan with one oversized member: the split tasks each read as one worker session, the sweep sits in its own task after the change, and each split shows as a `- Decided:` line.

**4. BREAK=plan is the default: tasks land on proof and a read-only audit runs beside their dependents.**

- [x] #587: Run a 3-task chain plan with `--jobs 2` on a scratch project: the second task launches the moment the first reads proven, while the first's audit line still shows running.
- [x] #587 assumed: The Claude Code tool list (`--tools Read,Grep,Glob,Bash`) keeps the audit from using Edit and Write. Other providers may ignore it, and the snapshot put-back covers that case.

**5. Each parallel job gets its own SPRINTBIAS_SLOT so tests can keep their data apart.**

- [x] #590: On a project with a real test database, map the slot in its test setup, run `./sprint.sh work --jobs 2`, and see two tasks test against separate databases with no cross-task failures.
- [x] #590 assumed: A project's test setup reads `SPRINTBIAS_SLOT` from the environment of the test command (the Signoff checks it on a real database).

**6. The manual and the work, polish, promote and plan help describe the four stages.**

- [x] #596: Read `./sprint.sh help work`, `help promote` and `help plan` cold: the four stages read as one story in one pass (this joins the plan's human test).

**7. The whole plan.**

- [x] Run a real 10+ task plan on a scratch project with `--jobs 3`: dependents start as soon as their prerequisite reads proven, no task reads unproven while its tests pass, and `promote plan:N` runs one break pass and signs off.

## Results

## Plan Think

- **Verdict:** FINISHED (review/, the plan's gathered human test) — left as written.
