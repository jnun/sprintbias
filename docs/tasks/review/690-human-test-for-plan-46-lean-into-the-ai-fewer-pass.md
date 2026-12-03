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
- [ ] #689 assumed: The live Grok signoff assumes Grok Build's CLI runs under the shell that wrote `session_started` (true for both profiles' exec and interactive paths); the stub tests prove the journal and the `agents` reading, not a real Grok session.

**2. Every work run ends with one cost line: wall time, AI-minutes, sessions, reruns and waits.**

- [ ] #683: After a real `./sprint.sh work` on a plan, the cost line's wall time matches the clock and the line reads plainly at a glance.
- [ ] #683 assumed: The sign-off's wall time reads the same clock as the `▸ Sign-off` line (`SECONDS - START`); the person checks it against a real run (## Signoff).

**3. Each AI session ends with one JSON result that one reader parses, replacing the regex readers.**

- [ ] #684: One real `./sprint.sh work` on a small task under Claude Code and one under Grok Build each route the task by its JSON result, and the run's journal shows the result and summary (tier 3, live accounts).
- [ ] #684 assumed: Claude Code's `result` and Grok Build's `text` / stream `result` carry the session's final message verbatim, fences included (stub-proven only; the live check is this task's Signoff).

**4. Small tasks that share files run in one worker session.**

- [ ] #686: On a real plan with a few small tasks on one file, the batched session's log reads as one worker doing each task in turn, and each task's ## Completed reads as its own.
- [ ] #686 assumed: A real worker given four task blocks works them in order and lands each before the next, as the prompt asks. The stub does this, and the plan's human test checks it on a real plan (## Signoff).

**5. One review pass per plan (break, audit, fix) replaces the per-task read-only audit.**

- [ ] #685: Run the next real plan with `./sprint.sh work plan N` and compare its cost line with plan 45's baseline (1 h 17 min, about 26 audit-minutes for 8 tasks): the run reads faster and polish still catches what the audits did.

**6. The test suite is audited top to bottom and cut to fewer, simpler scripts.**

- [ ] #617: Read the keep/merge/delete list under ## Completed and confirm the suite still guards each behavior you rely on.
- [ ] #617 assumed: "Every script under `docs/tests/`" means the unit suite `run-all.sh` times (`test-*.sh`); the helpers and smokes get a Decided line but no time, since `-j 1` never runs them.
- [ ] #617 assumed: A Known edges entry that names no script keeps none; the rule applies to entries that named one.

**New since the last pass.**

- [ ] #694: One real `./sprint.sh work` on a small task under Claude Code and one under Grok Build each route the task by its JSON result (tier 3).
- [ ] #694 assumed: Both providers' result text reaches `SPRINTBIAS_RUN_VERDICT_TEXT` from `work`'s stream-json log the way #684 proved it for the gate; a live run under each CLI is the Signoff.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:46 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
