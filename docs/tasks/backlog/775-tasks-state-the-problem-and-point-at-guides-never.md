# Task 775: Tasks state the problem and point at guides, never at line numbers

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: 738
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Some tasks point the worker at a line number. Line numbers go stale with the next edit. The worker then searches for moved code or edits the wrong place. A good task names the problem, what done looks like and the guide to follow. The worker reads the code and decides how.

## Done when (automated)

- [ ] `docs/tasks/.TEMPLATE-task.md` holds the task-writing rules in a few short lines. Name the problem. Name what done looks like. Name the guides it rests on. Point at code by file or function. Write positive, simple, direct sentences. `bash docs/tests/test-docs.sh`
- [ ] Every prompt that writes or rewrites a task body tells the agent to read the template first. This covers newtask, chat, plan think and the readiness check. The prompts carry no copy of the rules. `bash docs/tests/test-docs.sh`
- [ ] Other task-writing guidance points at the template. The rules live in one place. `bash docs/tests/test-docs.sh`
- [ ] `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: the rules live in the task template, and agents read it before they write a task, because every task starts from the template and the template keeps its hints.

## References

docs/tasks/.TEMPLATE-task.md
docs/sprintbias/ai/task-creation.md
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/chat-plan.sh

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
