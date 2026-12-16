# Task 949: ship plan:N --yes closes the plan without the y/N prompt

**Feature**: none
**Created**: 2026-12-14
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-promote-plan.sh, bash docs/tests/test-commands.sh, bash docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`./sprint.sh ship plan:N` ends with `Close plan N: move M task(s) to done/ and retire the plan? [y/N]` and reads the answer from the terminal. Run from an agent's shell, a background job or a script, there is no terminal: the read gets nothing, reads as N, and prints "Not closed — nothing moved". On 2026-12-14 plan 72 ran its full test task and suite green, then closed nothing for that reason, and `ship` offers no way to give the answer up front. The person needs one flag that says yes in advance, and a clear message when no answer could be read.

## Done when (automated)

- [ ] `ship plan:N --yes` runs every step `ship plan:N` runs and answers the close question yes: every member moves to `done/` and the plan retires into `docs/history/`, with no prompt. `bash docs/tests/test-promote-plan.sh`
- [ ] `--yes` answers only the close question: a red test task, an open human-test check or a `- fail:` line under ## Results still stops the close as it does today. `bash docs/tests/test-promote-plan.sh`
- [ ] `--yes` works with `--test-later` (closes now and keeps the human test). `bash docs/tests/test-promote-plan.sh`
- [ ] With no `--yes` and no answer read (no terminal), ship prints "No answer read (no terminal): re-run with --yes to close plan N", moves nothing, and exits 3, the code `plan check` uses for "needs you". `bash docs/tests/test-promote-plan.sh`
- [ ] `help/_registry`, `help/ship.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md` name `--yes` as the person's approval given up front. `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: `--yes` is the person's approval, the same as answering y: agents run it only when the person asks in the conversation (manual rule 5), because it closes a plan.
- Decided: name it `--yes`, because it is the common flag for "answer yes up front" (apt, npm, gcloud) and reads the same to people and agents.
- Decided: exit 3 when no answer was read, because `plan check` already uses 3 for "needs you" and a script can tell it from a failure.

## References

<!-- sb:hint  Related docs or files, one path per line. -->

src/docs/sprintbias/scripts/ship.sh (the close question)
src/docs/sprintbias/help/ship.md
src/docs/sprintbias/help/_registry
docs/tests/test-promote-plan.sh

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
