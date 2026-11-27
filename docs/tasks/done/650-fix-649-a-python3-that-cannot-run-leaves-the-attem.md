# Task 650: Fix #649: a python3 that cannot run leaves the attempt unwatched, not failed

**Feature**: none
**Created**: 2026-11-22
**Docs**: docs/guides/provider-reality.md
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #649
**Crew**: none
**Tests**: docs/tests/test-start-intake.sh
**Refined**: 0
**Reworked**: 0

## Problem

#649 runs each Claude attempt through a python3 watchdog when `command -v
python3` finds one. On macOS without the developer tools, `python3` is the
`xcode-select` stub, which exits 1: the watchdog relays nothing and every AI
call fails (`start`, `work`, audits). `test-start-intake.sh`'s `badpy` case
caught it in the full suite.

## Done when (automated)

- [x] With a `python3` on PATH that exits 1, `./sprint.sh start` with files
  keeps the originals and exits 0 (`bash docs/tests/test-start-intake.sh`, `badpy`).
- [x] With a working python3 the watchdog still runs (`bash docs/tests/test-work-resume.sh`, Test 9).

## Signoff (human)

None.

## Notes



## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

     Then prove it: ./sprint.sh proof <id> "<targeted test command>" runs the
     command and, on a pass, writes the **Proof** line last in ## Completed.
     That line means the task has landed: its tests passed and the tasks
     waiting on it may start.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings exact: the runner reads them word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

## Completed

**Summary**: `cli/claude.sh` uses the silence watchdog only when `python3 -c 'import sys'` succeeds, probed once per process; a python3 that exists but cannot run leaves the attempt unwatched, as KK-19d says, instead of failing every AI call.

### Files changed
docs/sprintbias/cli/claude.sh

### Decided
- Decided: the probe runs once per process and is cached in `_SPRINTBIAS_PY_OK`, because a run makes many CLI calls and the answer cannot change mid-run.
- Decided: no new test, because `test-start-intake.sh`'s `badpy` case already fails on the old check and passes on this one.
- Decided: test-work-resume.sh's Ctrl-C cases failed 10 checks once when nine test scripts ran at the same time and passed 244/0 alone; its stub CLI does not use `claude.sh`, so this change is not the cause. Recorded here for the follow-up that splits that script.

**Proof**: 2026-11-22 · bash docs/tests/test-start-intake.sh · pass
