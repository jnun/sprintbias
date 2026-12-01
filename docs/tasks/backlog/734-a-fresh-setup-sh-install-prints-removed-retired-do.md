# Task 734: A fresh setup.sh install prints 'Removed retired docs/sprintbias/ai/.gitkeep'

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: 48
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

A first `setup.sh` run into an empty folder prints `Removed retired docs/sprintbias/ai/.gitkeep` and `Pruned 1 retired framework file(s)`. setup.sh touches `.gitkeep` into every empty folder (`find docs -type d -empty`, ~line 1332) before `docs/sprintbias/ai/` holds its files, then its retired-files list (`docs/sprintbias/ai/.gitkeep`) removes it. Nothing breaks, but a new user's first install reports pruning a file it just made. Seen 2026-11-29 while testing #733.

## Done when (automated)

- [ ] A fresh `setup.sh` install into an empty folder prints no `Removed retired` or `Pruned` line. Proven in `bash docs/tests/test-setup-guard.sh`.
- [ ] An upgrade from a project that still has `docs/sprintbias/ai/.gitkeep` removes it as before. Proven in `bash docs/tests/test-setup-guard.sh`.

## Signoff (human)

## Notes

- Same cause, second symptom (seen 2026-12-01 in `docs/tests/test-upgrade-layout.sh`): an install leaves `docs/sprintbias/scripts/.gitkeep` beside the scripts, so `docs/sprintbias/` differs from `src/docs/sprintbias/`. That test compares with `diff -r -x .gitkeep` until this lands; drop the `-x .gitkeep` then.

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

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
