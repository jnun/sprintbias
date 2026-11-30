# Task 690: Human test for plan 46: Lean into the AI: fewer passes, fewer parsers, every run measured

**Owner**: human
**Created**: 2026-11-27
**Plan**: 46
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 46 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 46` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. One run journal every command writes, in one shape for every provider.**

- [ ] #689: During a live `./sprint.sh work` on Grok, `./sprint.sh agents` in a second terminal shows the Grok worker with its task and step.

**2. Every work run ends with one cost line: wall time, AI-minutes, sessions, reruns and waits.**

- [ ] #683: After a real `./sprint.sh work` on a plan, the cost line's wall time matches the clock and the line reads plainly at a glance.

**3. Each AI session ends with one JSON result that one reader parses, replacing the regex readers.**

- [ ] #684: One real `./sprint.sh work` on a small task under Claude Code and one under Grok Build each route the task by its JSON result, and the run's journal shows the result and summary (tier 3, live accounts).

**4. Small tasks that share files run in one worker session.**

- [ ] #686: On a real plan with a few small tasks on one file, the batched session's log reads as one worker doing each task in turn, and each task's ## Completed reads as its own.

**5. One review pass per plan (break, audit, fix) replaces the per-task read-only audit.**

- [ ] #685: Run the next real plan with `./sprint.sh work plan N` and compare its cost line with plan 45's baseline (1 h 17 min, about 26 audit-minutes for 8 tasks): the run reads faster and polish still catches what the audits did.

**6. The test suite is audited top to bottom and cut to fewer, simpler scripts.**

- [ ] #617: Read the keep/merge/delete list under ## Completed and confirm the suite still guards each behavior you rely on.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:46 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
