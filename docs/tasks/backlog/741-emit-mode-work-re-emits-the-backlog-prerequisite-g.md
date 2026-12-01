# Task 741: Emit-mode work re-emits the backlog-prerequisite gate on every run and its work prompt says backlog prerequisites stay put

**Feature**: none
**Created**: 2026-12-01
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-backlog-prereq.sh
**Refined**: 0
**Reworked**: 0

## Problem

Run inside an agent session (emit mode, the default under Claude Code, Cursor
or Grok Build), plain `./sprint.sh work` with a next/ task that Depends on a
backlog/ task prints the readiness-check prompt for the backlog/ task, then the
work prompt, which still tells the agent "Prerequisites still in backlog/ stay
in backlog/ … tell the user to run ./sprint.sh chat <id>" next to a
"Consider: ./sprint.sh chat N" hold line. The two instructions disagree. When
the check keeps the task in backlog/, every later `work` prints the same check
again: exec mode records a fingerprint after the verdict (#736), but emit mode
never sees the verdict, so the agent pays for that check on each run.

## Done when (automated)

- [ ] `bash docs/tests/test-work-backlog-prereq.sh` covers emit mode (`SPRINTBIAS_MODE=emit`): the first plain `work` emits the readiness check for the backlog/ prerequisite, and its work prompt and hold lines agree with it (no "stay in backlog/" or "chat N" advice for a prerequisite this run gates)
- [ ] In the same test, once the check has kept the prerequisite in backlog/ and nobody edits its file, the next emit-mode `work` emits no readiness check for it; an edit to the file brings the check back

## Signoff (human)

## Notes

- Found by the breaker on #736: exec mode is covered there; emit mode was left as it was.
- Hint: the existing emit readiness block in `work.sh` (next/ unvetted tasks) emits the check and exits ("Emit mode gates and works in separate passes"); the backlog pull-in after it emits and carries on.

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
