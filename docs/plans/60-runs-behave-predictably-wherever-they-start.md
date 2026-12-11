# Plan 60: Runs behave predictably wherever they start

**Created**: 2026-12-10
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A run does the same thing whether a person starts it at a terminal or an agent starts it in the background: it claims each task once, gives spawned workers one consistent instruction, warns about a model only when someone pinned one, keeps the chat prompt on any CLI, and records who found each fix. An agent asked to run work in the background sees the exact command that starts a real run it can watch with `./sprint.sh status`.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

Running plan 59 from an agent session showed both gaps: the first start emitted instead of running, and the run lock disappeared during polish. Each task removes a surprise rather than adding a mode.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #836 — An agent starts a real background run and watches it
- #806 — work with several ids claims each task before it moves, and orders by Depends on
- #808 — Spawned workers get one consistent no-nesting instruction
- #809 — A model pin equal to the other provider's default converts silently
- #810 — Fix tasks an agent files by hand carry Found by: agent
- #730 — The fallback CLI profile drops the chat system prompt
- #839 — Human test for plan 60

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
