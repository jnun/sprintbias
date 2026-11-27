# Task 637: Human test for plan 44: Clean harness: runs end clean, suite fast, code lean

**Owner**: human
**Created**: 2026-11-18
**Plan**: 44
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 44 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 44` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. A plan member's worker runs its task's Tests; the full suite runs once at plan close.**

- [ ] #631: During the plan's next `work` run, a member whose Done when names the full suite finishes without starting it, and `promote plan:N` runs it once.

**2. Delete pass on work.sh: one post-landing path.**

- [ ] #634: Read one `work` run's landing output: each step's line reads the same way and says plainly what it found.
- [ ] #634 assumed: A person reading a landing prefers five short lines (with skipped ones) over silence for steps that did not run (the Signoff check).

**3. Full suite runs in under 3 minutes: timed, parallel, isolated.**

- [ ] #632: Run `bash docs/tests/run-all.sh` once and find the parallel output as easy to read as the old one-at-a-time log: each script's block whole, failures easy to spot at the end.

**4. The whole plan.**

- [ ] A real `./sprint.sh work plan <id>` on a plan of a few tasks, with the real CLI, ends with a summary that matches the task files, and `ps` shows nothing left from the run.
- [ ] `bash docs/tests/run-all.sh` finishes in under 3 minutes on your machine.

**New since the last pass.**

- [ ] #627 assumed: The pty fixtures use util-linux `script -qc CMD /dev/null` on Linux and BSD `script -q /dev/null CMD` on macOS; only macOS ran here. The Linux path waits for its child with stdin at `/dev/null` (util-linux 2.35+), which the release-time Debian run in `running-tests.md` covers.
- [ ] #630: None — every outcome is proved by the stubbed exits in the tests above.
- [ ] #642: Run a real `./sprint.sh work` step in a terminal: dots tick during the AI call and the line closes cleanly when it ends.
- [ ] #642 assumed: A real `./sprint.sh work` step still shows dots and closes the line (Signoff); the ticker's /dev/tty writes are unchanged, so it is expected to.
- [ ] #636: None — every outcome is proven by a stub-CLI test.
- [ ] #647: None.
- [ ] #640 assumed: The parallel cases ran on macOS `/bin/bash` 3.2.57 only; Linux is assumed to behave the same (bash 4+ `read -t` does not abandon traps).

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:44 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
