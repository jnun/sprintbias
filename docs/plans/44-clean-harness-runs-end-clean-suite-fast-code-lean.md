# Plan 44: Clean harness: runs end clean, suite fast, code lean

**Created**: 2026-11-18
**Status:** READY
**Crew**: none

## Goal

Make `./sprint.sh work` a harness a person can trust: every run ends on its
own, reports each task's real state, and leaves nothing running. Make the full
suite fast enough that nobody skips it or waits on it in the background, and
cut `lib.sh` and `work.sh` back so the next change is cheaper to make and to
read. On 2026-11-18 task 478 was built and tested, then reported failed after
128 minutes, because a test hung, the suite's time limit never fired, and the
worker waited on it.

## Why

The harness doubled in size in a month (`lib.sh` 3,900 to 8,100 lines, 37 to
75 test scripts) while each run grew more fragile. Fixing forward keeps
crew, handoff, plan check and plan 36's work. The order follows the five
steps: stop the failures first (627 to 631, with 636 giving every worker an
end), then delete (633, 634), then speed up the suite that remains (632),
then prove the whole (635).

Before `plan start`, the maintainer commits a checkpoint so any task here can
be undone with git.

## Member tasks

- #627 — run-all.sh stops a hung script and everything under it at the cap
- #628 — Suite tests cannot hang: test-chat-folder sweep gets a watchdog, test-policy flake fixed
- #629 — A worker run leaves no process behind when it ends
- #630 — A run that wrote ## Completed lands in review, whatever its exit
- #636 — A worker session stops at WORK_TIMEOUT and lands by what it wrote
- #631 — A plan member's worker runs its task's Tests; the full suite runs once at plan close
- #633 — Delete pass on lib.sh: unused functions, settings and duplicate helpers go
- #634 — Delete pass on work.sh: one post-landing path
- #632 — Full suite runs in under 3 minutes: timed, parallel, isolated
- #635 — End-to-end harness proof: a stub-CLI plan run survives hang, crash and timeout

## Decided

- Decided: #636 joins the plan, because the Goal says every run ends on its
  own and `work.sh` has no time limit on a worker session (only the breaker
  has one, `BREAK_TIMEOUT`); #629 and #635 already name a time limit that
  nothing provides.
- Decided: the delete passes (633, 634) come before the suite speed-up (632),
  because the five steps put delete before speed, and the tests that go with
  deleted code should not be timed or tuned first.
- Decided: members name no "`bash docs/tests/run-all.sh` is green" line,
  because test.md says the full suite runs once, at plan close, and this
  repo's `config.local` sets `TEST_SUITE`, so `promote plan:44` runs it; a
  worker waiting on the suite is the 478 failure this plan fixes.

## Signoff (human)

- [ ] A real `./sprint.sh work plan <id>` on a plan of a few tasks, with the
  real CLI, ends with a summary that matches the task files, and `ps` shows
  nothing left from the run.
- [ ] `bash docs/tests/run-all.sh` finishes in under 3 minutes on your machine.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
