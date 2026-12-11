# Plan 59: Standards developers adopt when they choose

**Created**: 2026-12-10
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A developer who builds with FastAPI, Next.js, or an API serving native iOS and Android clients starts from tested best practice instead of a blank page. They can pull a standard into the project's guides at any point: on day one, mid-build, or when a new layer arrives. Profile makes the first offer once it knows the stack, naming the matching layers in `docs/sprintbias/standards/` and asking per layer whether to adopt the standard or bring the team's own; afterwards a developer asks any agent to adopt a layer, and every adoption follows the same steps. Either answer lands in `docs/guides/` and `docs/project.md`, so every task grounds in a rule the project owns.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

Task #828 shipped the standards library as a reference, and today an agent finds it only when it writes a missing rule. Profile is the one moment a person states the stack, so it is the natural place for the first offer; later needs arrive mid-build, so adoption works any time. The standards stay templates: nothing enters a project's guides until its developer picks it.

## Decided

- Decided: the plan's one human test also judges that profile's offer reads as a choice between options in one round, because that check runs in the same profile session as the plan's end-to-end check.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #829 — Developers adopt a standard any time, and profile offers them first
- #830 — Profile check flags an adopted guide older than its standard
- #831 — A test keeps every standard in shape
- #832 — A maintainer routine keeps the standards current
- #835 — Human test for plan 59

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start moves these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Completed

### Decided
- Decided: fixed plan-board clean.golden rewritten (UPDATE_GOLDEN=1), because task 834 changed status output (Running now line, per-task live state) and the golden still held the old In progress block; the diff is only those lines
- Decided: fixed the iOS standard says "short commit hash" instead of "short git commit", because test-files-only.sh read the prose as a git call outside the allow-list
- Decided: fixed help/status.md Running now, In progress and Plans text tightened (total now 10998 of 11000, 2 words of room), because task 834's added status text also counted toward the help cap

## Polish

Polished 2026-12-10, one fixing run per area.

- docs: 5 fixed · 0 filed
- docs/tests: 5 fixed · 0 filed
- suite: green
