# Plan 27: Portable shell setup

**Created**: 2026-10-04
**Status:** STARTED

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A developer running SprintBias with Claude Code, Grok Build, or both can see
their environment at a glance, the same way on macOS and Linux. The shell
prompt shows machine, folder, branch and clock (#393, #394, done). Inside
every AI window, a status line shows which session and machine it is, context
left, cost, and when it last replied, so a person watching a large
cross-platform swarm, or sharing one with other developers, knows which
window is which, which is near handoff, and which has gone quiet. All of it
installs with one command into the person's own settings and comes out
cleanly.

## Why

For one developer in one session this changes little. For swarms it is the
missing view: the shell prompt disappears inside the AI window, and
`./sprint.sh agents` sees Claude sessions only. A Grok check on 2026-11-11
found Grok Build has the status line and Stop hook #395 needs.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->


<!--
AI: Full plan guidance is in DOCUMENTATION.md → Plans. A plan is a relational
index, not a container: Status is DRAFT | READY | STARTED, and members stay in
their own lifecycle folders. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
- [x] #393 — Portable zsh and bash prompt files under docs/sprintbias/shell
- [x] #394 — Add sprint shell command to install, update, and remove the prompt
- #395 — Swarm status line for Claude Code and Grok Build as opt-in shell add-on
- #534 — Human test for plan 27
