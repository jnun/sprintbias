# Task 742: validate --fix renumbers a hand-made duplicate task id

**Feature**: none
**Created**: 2026-12-01
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

An agent sometimes writes a task, bug or plan file by hand instead of with
`./sprint.sh newtask`. When it picks an id above the counter, the next
`newtask` already skips past it (allocation takes the higher of the counter in
`docs/sprintbias.state` and the highest id on disk). When it reuses an id that
already exists, `./sprint.sh validate` names the duplicate, but nothing fixes
it: the person renames the file and its title line by hand.

## Done when (automated)

- [ ] `./sprint.sh validate --fix` renumbers a duplicate task id: it moves the newer file (later modification time) to a fresh id from `alloc_id`, rewrites its `# Task N:` title line, raises `TASK_ID` in `docs/sprintbias.state`, and prints every `**Depends on**` / `**Dependents**` line that names the old id for the person to check (it rewrites none of them, because a reference to a shared id is ambiguous). `bash docs/tests/test-validate-tasks.sh`
- [ ] A duplicate where either copy is in `doing/` is named, not renumbered, because a live run may hold it. `bash docs/tests/test-validate-tasks.sh`
- [ ] `validate --dry-run` prints the renumbering it would do and changes nothing. `bash docs/tests/test-validate-tasks.sh`

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these gather into one human test at the end. Empty when a machine
     proves everything. -->

- [ ]

## Notes

- Decided: the newer file (later modification time) is the one renumbered, not the copy git does not track, because the files are the source of truth and validate decides nothing from git.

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
