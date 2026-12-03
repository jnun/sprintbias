# Task 772: ship plan:N runs polish itself when the code moved since the last pass

**Feature**: none
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh
**Refined**: 0
**Reworked**: 0

## Problem

`ship plan:N` refuses with "Not polished on this code yet" whenever the code changed after the plan's last green polish. The polish stamp covers the whole tree, so any landed task or release makes it stale, and a plan that waits a day for its human test almost always needs polish again. The person then runs polish by hand and ship a second time. Plan 36 sat for days this way: its only polish ended red, and nothing told the person what to do next. Sign-off should be one command.

## Done when (automated)

- [ ] When the stamp is missing or stale, `ship plan:N` runs polish for the plan, then signs off in the same run on a green pass. `bash docs/tests/test-promote.sh`
- [ ] When polish files work or the suite stays red, ship moves nothing and names what polish filed and the next command, as today. `bash docs/tests/test-promote.sh`
- [ ] A fresh stamp skips polish, as today. `bash docs/tests/test-promote.sh`
- [ ] `help/ship.md` says ship polishes first when it needs to; `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Consequence: `ship plan:N` runs polish itself when the code moved, was "Nothing moved. Run: ./sprint.sh polish plan:N", because sign-off should be one command and the person already asked to ship.
- Decided: keep the polish requirement and its whole-tree stamp, because the plan should close on code the suite proved; only the extra manual step goes.
- Decided: ship still asks once before moving files, after polish passes, because the person's yes covers what is closed, not the AI run before it.
- Filed 2026-12-02 after `ship plan:36` refused on a plan whose only polish (2026-11-28) ended red; the person audits it before work.

## References

docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/help/ship.md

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
