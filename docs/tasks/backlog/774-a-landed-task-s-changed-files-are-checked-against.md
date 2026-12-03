# Task 774: A landed task's changed files are checked against the files it declared

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: 738
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

Parallel work stays conflict-free when each task changes only its declared files. A worker can change other files. A running task may own those files. The collision then shows up later as rework. Landing knows which files the task changed, so landing can catch this at once.

## Done when (automated)

- [ ] At landing, `work` compares the task's changed files with its declared files (Touching, Uses and Tests). It names each extra file in one report line. The task still lands. `bash docs/tests/test-work-landing.sh`
- [ ] When an extra file belongs to a running task, the task goes through the existing repair round before it lands. `bash docs/tests/test-work-parallel.sh`
- [ ] A task with no declared files lands as it does today. `bash docs/tests/test-work-landing.sh`

## Signoff (human)

## Notes

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/guides/build.md

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

<!-- sb:hint
AI: task-writing guidance is in docs/sprintbias/ai/task-creation.md
-->
