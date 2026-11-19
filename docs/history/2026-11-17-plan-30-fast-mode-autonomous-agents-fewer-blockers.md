# Plan 30: Fast mode: autonomous agents, fewer blockers

**Finished**: 2026-11-17 · **Members**: 6

## Goal

One clear switch, `./sprint.sh fast on|off`, lets agents work at full speed:
they decide by best practice, good security, elegant code and the best UX, start
subagents to build missing pieces, and reach across plans to edit, create or
take over the tasks a goal needs. They ask the person only yes/no or 1/2/3
questions that change what gets delivered. Steady (off) keeps today's pace, but
plan chat can create and edit tasks and set dependencies across plans in either
mode.

## Why

Agents stall on rules written into the prompts: plan chat may write only its
plan file, crew members stay in their lanes, the lead sends every decision to
the person, and every session waits on permission prompts.

## What changed

- #415 — Add a clear fast on/off switch: `./sprint.sh fast [on|off]` is the switch: on/off write `FAST=` to `docs/sprintbias/config.local` through `sprintbias_cfg_set`, which now takes an optional target file. (docs/tasks/done/415-add-a-clear-fast-on-off-switch.md)
- #416 — Fast mode skips permission prompts and runs work in parallel: Fast mode now skips permission prompts and runs work/polish in parallel. (docs/tasks/done/416-fast-mode-skips-permission-prompts-and-runs-work-i.md)
- #417 — Fast mode lets agents decide and ask only goal questions (docs/tasks/done/417-fast-mode-lets-agents-decide-and-ask-only-goal-que.md)
- #418 — Plan chat cannot create tasks, set cross-plan deps, or build: Plan chat now does planning work in every mode: newtask, edits to member and other plans' tasks, reciprocal cross-plan **Depends on** / **Dependents** (plus the `Touched by plan N` note), and backlog/ ↔ next/ moves for READY tasks. (docs/tasks/done/418-plan-chat-cannot-create-tasks-set-cross-plan-deps.md)
- #419 — Crew lanes and task holds stall work in fast mode: In fast mode a crew member takes over a held task only when the orcha confirms the holder stalled or neither has a live session, and the orcha takes over only tasks whose subagent has returned or stopped, so a busy subagent's task is never taken. (docs/tasks/done/419-crew-lanes-and-task-holds-stall-work-in-fast-mode.md)
- #420 — Human test for plan 30: Fast mode: autonomous agents, fewer blockers (docs/tasks/done/420-human-test-for-plan-30-fast-mode-autonomous-agents.md)
