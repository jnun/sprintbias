# Idea: Parallel work lands clean the first time

**Status:** READY (plan 52)
**Created:** 2026-12-02
**Sources:** the fix tasks in docs/tasks/done/; plan 46

## What it is

Projects launch slowly mainly because of rework, not slow typing. The shell is the one orchestrator and the only writer of shared files; it keeps that true with checks it can run itself, not with more agents or more formats.

## The problem today

Most fix tasks trace to four causes: shell checks of AI-written text, missed edge cases, passes cut off at their turn limit, and work that strayed from its declared files. Few trace to a bad design call.

## What we'll try first, and why

> We think small, problem-first tasks, passes that always finish, and a landing check against declared files will cut rework for anyone running parallel work, because each one removes a known cause with no new step for an agent to learn.

Plan 46 takes the first cause (one result format per session). Plan 52 takes the rest and the measure.

## Ruled out

More agents per decision (drafts and judges), notes injected into running agents, and new text formats for the shell to read: each adds passes, confusion and parsing for the rarest cause of rework.
