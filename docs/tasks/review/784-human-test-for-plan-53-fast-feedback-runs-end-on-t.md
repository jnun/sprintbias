# Task 784: Human test for plan 53: Fast feedback: runs end on time and tests fail fast with the cause

**Owner**: human
**Created**: 2026-12-02
**Plan**: 53
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 53 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 53` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:53`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. A worker's session ends the moment it reports its result.**

- [ ] #776: On a live `./sprint.sh work --jobs 2` run under Claude Code, watch a task whose worker finishes early. Its `▸ Finished` line follows the worker's final message within seconds, not minutes.

**2. Work says when it runs in emit mode and how to run the pipeline itself.**

- [ ] #777: Run `./sprint.sh work` from inside a Claude Code session and read the first line: it is clear the run handed its prompts to the session and how to run the pipeline yourself.

**3. The suite runs its scripts in parallel and reports each failure with its cause.**

- [ ] #779: Break one test on purpose, run `bash docs/tests/run-all.sh`, and check the summary alone tells you what broke and how to rerun it.

**4. Workers run their task's Tests and the full suite runs at plan close and release.**

- [ ] #781: Run one task through `./sprint.sh work` and read its session: the worker runs the task's Tests, not the whole suite.

**5. Each test case names the real failure or user scenario it guards.**

- [ ] #782: Read the new test cases a plan adds: each one's name or comment says which failure or user step it guards.

**6. Run warnings print once per run.**

- [ ] #783: Run `./sprint.sh work` on a plan in this repo and read the top of the output: each map warning shows once, and the stage lines below read clean.

**7. A failing suite reruns only its failed scripts.**

- [ ] #780: Break one test on purpose in a plan's code, run `./sprint.sh polish plan:N`, and check the log shows one suite run, one rerun of that script, then the fix lane.

**8. The whole plan.**

- [ ] Run the next plan with `./sprint.sh work plan:<id>`: no task waits on a finished session, and a failing suite names its cause on its first lines.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:53 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
