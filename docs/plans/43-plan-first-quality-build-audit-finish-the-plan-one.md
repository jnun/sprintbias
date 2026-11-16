# Plan 43: Plan-first quality: build, audit, finish the plan, one break pass

**Created**: 2026-11-16
**Status:** STARTED
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A plan runs in four stages instead of build, test and breaker one task at a
time. Build: the worker builds a task and runs its targeted tests, and a script
writes the proof. Audit: a cheap read-only review checks the task against its
Done when and the policy rules while its dependents are already building.
Finish: every member drains this way, longest chain first. Break pass: at
`promote plan:N`, the full suite runs once, then one breaker per area runs over
the whole plan's change, and each defect becomes a fix task in the plan until
it is green. `promote plan:N` stays the owner's one sign-off.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

A 24-task field plan ran seven hours and more. The per-task breaker roughly
doubled each task's wall time and collided with other workers on one shared
database. 6 tasks read unproven while their tests passed, a flake that never
reproduced held two tasks for hours, a stalled claim sat 6 hours unnoticed, and
one oversized task outlived its worker session. Each member removes one of
those costs; together they should cut a plan of that shape to roughly a third
of its wall time, and #595 proves the flow on a stub replay.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #451 — Breaker rewrites a proof line so it no longer ends in pass
- #583 — ./sprint.sh proof runs a task's targeted tests and writes its Proof line
- #584 — work writes each task's proof after the worker exits, and landing tidies the task file
- #585 — A failure that does not reproduce on rerun keeps the proof and files a flaky-test bug
- #586 — work resumes a stalled doing/ task once, then reports it
- #587 — BREAK=plan is the default: tasks land on proof and a read-only audit runs beside their dependents
- #588 — promote plan:N runs one plan-wide break pass: full suite, then one breaker per area, until green
- #589 — work launches the ready task with the longest chain behind it first
- #590 — Each parallel job gets its own SPRINTBIAS_SLOT so tests can keep their data apart
- #591 — plan check reports a plan's shape: critical path, shared files, oversized tasks
- #592 — plan think splits oversized tasks and moves suite sweeps out of feature tasks
- #516 — Every agent session gets the half-context token count crew has, not only crew
- #593 — A worker past half its budget lands what is done and files the rest as a follow-on task
- #594 — A dependent builds against its prerequisite's written interface and proves once it lands
- #595 — A stub replay of a 24-task plan proves the four-stage flow end to end
- #596 — The manual and the work, polish, promote and plan help describe the four stages
- #598 — Human test for plan 43

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

- [ ] Run a real 10+ task plan on a scratch project with `--jobs 3`: dependents start as soon as their prerequisite reads proven, no task reads unproven while its tests pass, and `promote plan:N` runs one break pass and signs off.
- [ ] Read the `work`, `promote` and `plan` help pages cold: the four stages make sense in one reading.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
