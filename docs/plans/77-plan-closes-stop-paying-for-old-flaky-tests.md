# Plan 77: Plan closes stop paying for old flaky tests

**Created**: 2026-12-15
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A plan's close spends its time on the plan's own work. A flaky test outside the plan's files no longer holds the close, the suite stops producing flaky timing tests by waiting on events everywhere, a test-only change gets a short breaker brief that checks the test still catches what it guards, plan start reviews its members in parallel, a batch gets one breaker, and the New files check blames only a session's own files.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

On 2026-12-14, five runs took 352 minutes: 41% building, 32% breakers, 26% proofs and full-suite passes. About 131 minutes went to known flaky tests no plan had caused: each cost a fix worker, its breaker and another 9 to 15 minute suite pass, and the same scripts flaked again at the next close.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #977 — A flaky test outside the plan's own files no longer holds the plan's close; its fix is filed to backlog
- #978 — The suite waits on events everywhere, so plan closes stop finding new flaky timing tests
- #979 — A change that touches only test files gets a short breaker brief: does the test still catch what it guards
- #981 — Plan start runs its readiness reviews in parallel in exec mode, as emit mode already does
- #983 — The New files check holds a task only for files its own session created
- #984 — A batch of tasks built in one session gets one breaker over the whole batch
- #987 — Fix the elapsed-seconds and count bounds that made the suite flaky at plan close
- #988 — The breaker's load trials run inside a time budget
- #989 — A plan's test task runs its member commands in parallel before the full suite

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. Once the plan lands and its tests
     pass, these and every member's Signoff (human) move into one human test.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
