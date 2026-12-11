# Plan 46: Lean into the AI: fewer passes, fewer parsers, every run measured

**Created**: 2026-11-27
**Status:** STARTED
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Lean into what the AI does well and cut the harness around it. Every AI
session writes one uniform record to the run's journal, so any agent on
either provider can read what ran. Every run reports what it cost, so each change below proves itself with a number. The
shell reads one JSON result per AI session instead of regex over free text.
A plan is reviewed once, as a whole, instead of once per task and again at
the end. Small tasks that share files share one session. The suite shrinks,
and from now on a new test comes from a real failure.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

Plan 45 took 1 h 17 min for 8 tasks, about 26 AI-minutes of it in per-task
audits that filed 3 fix tasks needing a second run. The framework is about
24,500 lines of shell (lib.sh 6,211), much of it parsing what the AI wrote,
and the suite is 75 scripts and 24,232 lines. Each of those costs time on
every run and context for every agent.

## Decided

- Decided: #689 (the run journal) goes first and #683 (the cost line) reads
  it, because in SprintBias the file system is the source of truth: one
  uniform journal lets any agent on either provider see what ran, and the
  cost line, `agents` and handoffs all read it.
- Decided: #684, #685, #686 and #617 depend on #683, because each proves its
  result with its numbers.
- Decided: #684 before #685, because the single review pass should read its
  verdict through the one JSON reader rather than add another parser.
- Decided: #524 retires align, newtest, deps and split in one task, because
  nothing uses them and each costs context in every help listing.
- Decided: "new tests come from real failures" is a line in #617, not its own
  task, because it is a rule in test.md, not code.
- Decided: the rest of the backlog (42 tasks) and docs/bugs are audited
  into this plan before it starts: each is fixed now, added here, closed as
  done, deleted, or kept as person work.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #689 — One run journal every command writes, in one shape for every provider
- #683 — Every work run ends with one cost line: wall time, AI-minutes, sessions, reruns and waits
- #684 — Each AI session ends with one JSON result that one reader parses, replacing the regex readers
- #685 — One review pass per plan (break, audit, fix) replaces the per-task read-only audit
- #686 — Small tasks that share files run in one worker session
- #617 — The test suite is audited top to bottom and cut to fewer, simpler scripts
- #524 — Retire align, newtest, deps and split from every surface
- #693 — Retire the orphaned test-loop template now that newtest is gone
- #694 — The worker's landing routes by the session's JSON result
- #690 — Human test for plan 46

Touched by plan 47: #701 — moved to plan 47 with #702; a first-run front door is its own small goal, not part of making the harness leaner.

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Polish

Polished 2026-12-10, one fixing run per area.

- lane 1: 5 fixed · 0 filed
- suite: green

## Completed

### Decided
- Decided: fixed DOCUMENTATION.md was 2558 words; trimmed wordy phrases to exactly 2500 and kept every phrase a test pins, because the manual's word budget is a hard cap
- Decided: fixed test-finish-rule.sh and test-proof.sh expected the old build.md and help/work.md wording that commit 5592bf8 rewrote (standards line, the six steps now in parentheses across a line break); the checks now read the current wording with help/work.md joined onto one line, because the docs changed on purpose and the tests went stale
