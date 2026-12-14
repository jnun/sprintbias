# Task 914: Human test for plan 67: Targeted tests per task, the full suite once per plan

**Owner**: human
**Created**: 2026-12-11
**Plan**: 67
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 67 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 67` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:67`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Instructions are held to clarity, not word counts.**

- [ ] #906: Read the rewritten worker rules (the work prompt for one fixture task) and confirm each line tells you exactly what to do next.

**2. The whole plan.**

- [ ] Real-world run: in the client project, add a one-test filter to its slow iOS script (that project's own task), update SprintBias there with `./setup.sh`, run one iOS plan with `./sprint.sh work plan N`, and watch each landing's **Test runs** line: each task shows targeted runs and 0 whole-codebase runs, and no whole-codebase run happens inside the plan.
- [ ] Total time per iOS task is clearly shorter than in the 2026-12-11 run of the same kind of task, and no task lands broken that the old loop would have caught.

**New since the last pass.**

- [ ] #888: A real `work` run on a client project shows each worker running only its listed targeted checks, and the landing Proof step running once per task (plus one repair round when it fails).
- [ ] #905: A real `./sprint.sh work` run on Claude Code, in a project with your own `~/.claude/CLAUDE.md`, finishes signed in by OAuth and its log shows no trace of your user-level instructions.
- [ ] #905 assumed: A project's `CLAUDE.md` loads in a headless run inside a git checkout (proven); in a bare `/private/tmp` folder outside any checkout it did not load even without the flag, which is Claude Code's own behavior and unchanged by this task.
- [ ] #891: On a real `work` run, the **Test runs** line matches a hand count of the test commands in one task's session log.
- [ ] #904: confirm on a live Claude Code headless run that the `Bash(git -C * commit)` / `Bash(git -c * push *)` wildcard deny forms block the command — the stub only sees the argument string, and only a signed-in run against the real CLI proves the pattern syntax

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:67 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
