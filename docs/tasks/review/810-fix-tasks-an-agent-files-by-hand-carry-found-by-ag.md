# Task 810: Fix tasks an agent files by hand carry Found by: agent

**Feature**: none
**Created**: 2026-12-07
**Plan**: 60
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-create.sh, docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

The field trial counts a fix task with no `**Found by**` line as escaped, a defect a person found. Every scripted filer now writes the field, but an agent that files a fix task by hand through `./sprint.sh newtask` with a `**Fixes**:` line writes none, so a defect the agent caught counts against it.

## Done when (automated)

- [x] `./sprint.sh newtask "…" --fixes N` (and `--fixes=N`) writes `**Fixes**: #N` on the new task: `bash docs/tests/test-create.sh`
- [x] Run with an agent-session variable set (`CLAUDECODE`, `GROK_AGENT`, `SPRINTBIAS_IN_AGENT`, …), `--fixes N` also writes `**Found by**: agent`; with every agent variable unset it writes `**Found by**: person`, also when the mode resolves to emit because no AI CLI is installed: `bash docs/tests/test-create.sh`
- [x] A non-numeric `--fixes` value, or an id with no task file, exits 1 with one line naming the problem and creates no file; a `newtask` with no `--fixes` writes no **Found by** line: `bash docs/tests/test-create.sh`
- [x] `--fixes` appears in `help/_registry`, `help/newtask.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md`: `bash docs/tests/test-commands.sh`
- [x] The build guide names `./sprint.sh newtask "<the defect>" --fixes N` as the way an agent files a fix task, and `docs/guides/field-trial.md` counts those hand-filed fix tasks under caught: `grep -n -- '--fixes' docs/sprintbias/guides/build.md docs/guides/field-trial.md`

## Signoff (human)

## Notes

- Decided: detect the filer from the agent-session variables `sprintbias_ai_mode` checks (`CLAUDECODE`, `CLAUDE_CODE_SESSION_ID`, `CURSOR_*`, `GROK_AGENT`, `AI_AGENT`, `SPRINTBIAS_IN_AGENT`), split into one shared lib.sh helper that `sprintbias_ai_mode` also calls, because it needs no new flag for the person and no discipline from the agent.
- Decided: the resolved mode is not the signal, because `sprintbias_ai_mode` falls back to emit on a plain terminal with no AI CLI, and that filer is a person.
- Decided: `--fixes` writes only **Fixes** and **Found by**; it holds nothing (no **Held** line) and moves nothing, because holding a review/ task is `ship --reject`'s job and an agent's own catch on unlanded work needs no hold.
- Decided: `--fixes` accepts `N` or `#N` and requires an existing task file, because a link to nothing is a typo the field trial would count wrongly.
- Consequence: `newtask` gains a `--fixes N` flag that links a fix task to the task it fixes, was hand-editing the **Fixes** line, because agents and people get one command to file a counted fix.
- Tests for the person case unset every agent variable (the suite itself runs inside agent sessions), so the result is the same from a terminal and from Claude Code.
- Log the new flag under `### Added` in CHANGELOG.md.

## References

docs/sprintbias/scripts/create-task.sh
docs/guides/field-trial.md
docs/tasks/review/802-field-trial-counts-tell-agent-caught-defects-from.md
docs/sprintbias/lib.sh (sprintbias_ai_mode, sprintbias_file_fix_task, _sprintbias_write_field)
docs/tests/test-create.sh

## Grounding

**Touching:** docs/sprintbias/scripts/create-task.sh, docs/sprintbias/lib.sh, docs/sprintbias/guides/build.md, docs/sprintbias/help/_registry, docs/sprintbias/help/newtask.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/guides/field-trial.md, docs/tests/test-create.sh, CHANGELOG.md
**Uses:** docs/tasks/.TEMPLATE-task.md, sprint.sh, docs/tests/test-commands.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (user manual), `docs/guides/command-matrix.md` (command surface), `docs/guides/field-trial.md` (escaped vs caught counts)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (a new flag keeps registry, help, manual and matrix in step).
**Terms:**
- **fix task** — None.
**Conflicts:**
- The old Done when said "emit mode or an agent env"; emit mode also covers a plain terminal with no AI CLI → the work keys on agent-session variables only (see Notes).
- The old Tests named `test-promote-break.sh`, which covers polish and reject filing, not `newtask` → the checks live in `test-create.sh`, beside `--from-plan`.

## Questions

**Status: READY**

### Already complete
- `sprintbias_file_fix_task` (lib.sh) writes **Found by** from `SPRINTBIAS_FIX_FOUND_BY`; polish-lib.sh and work.sh set it to agent, and `ship --reject` leaves the person default. `test-promote-break.sh` covers both polish paths.
- `create-task.sh` parses `--from-plan` only; it has no `--fixes` flag and never writes **Found by**. The template carries `**Fixes**: none` and no Found by line.
- `sprintbias_ai_mode` checks the agent variables but returns emit for a terminal with no AI CLI too, so the mode alone can't tell an agent from a person.

### Remaining work
- Add `--fixes N|#N|=N` to `create-task.sh`: check the id, write **Fixes** and **Found by** (agent or person) through `_sprintbias_write_field`.
- Split the agent-variable check out of `sprintbias_ai_mode` into one helper that both use.
- Update the help registry, newtask.md, DOCUMENTATION.md, command-matrix.md, build.md (filing rule at line 22), field-trial.md and CHANGELOG.
- Add the cases to `test-create.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `newtask --fixes N` (also `=N`, `#N`) links a fix task to task N and writes **Found by**: agent inside an agent session, person otherwise; the filing rule, field trial and every command surface name it.

Tests run: `bash docs/tests/test-create.sh` (134 passed), `bash docs/tests/test-commands.sh` (pass), `bash docs/tests/test-docs.sh` (pass).

### Decided
- Decided: help/newtask.md was tightened to make room for `--fixes` (the help set sits at test-policy.sh's 11000-word cap), keeping every field it describes, because the cap is fixed and words are cut rather than the cap raised. Found while building #837, which runs test-policy.sh.
- Decided: agent detection lives in one lib.sh helper, `sprintbias_in_agent_session`, which `sprintbias_ai_mode` now calls, because the two must never disagree on what an agent session is.
- Decided: the **Found by** line lands after **Depends on**, where `_sprintbias_write_field` inserts it for polish and work's fix tasks too, because one placement keeps the field trial's grep and the files alike.
- Decided: an empty `--fixes` value is refused like a non-numeric one, because a fix task with no link would count wrongly.
- Decided: test-commands.sh gains Check 7: each flag in a registry row's usage must be on its help page and in the command matrix, and the flags in `MANUAL_FLAGS` (now `newtask:--fixes`) in the manual too, because the manual lists commands, not every flag, while the filing flag must read the same everywhere.
- Consequence: `newtask` gains a `--fixes N` flag that links a fix task to the task it fixes, was hand-editing the **Fixes** line, because agents and people get one command to file a counted fix.

### Edges found
- input: `--fixes ""`, `--fixes x`, `--fixes 99` (no such task) each exit 1 with one line and create no file (tested).
- environment: emit mode with no agent variable (a terminal with no AI CLI) records person, not agent (tested).

### What each new test guards
- test-create.sh "--fixes links a fix task…": the field trial's caught/escaped split for hand-filed fix tasks, and that a bad link never lands a file.
- test-commands.sh Check 7: a registry flag missing from its help page or the command matrix, and `newtask --fixes` missing from the manual.

### Files changed
- docs/sprintbias/scripts/create-task.sh
- docs/sprintbias/lib.sh
- docs/sprintbias/guides/build.md
- docs/sprintbias/help/_registry
- docs/sprintbias/help/newtask.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/guides/field-trial.md
- docs/tests/test-create.sh
- docs/tests/test-commands.sh
- CHANGELOG.md

### Doc follow-ups
- `docs/sprintbias/guides/build.md` — this task's Done when asked for the `--fixes` filing rule in the ## Every change bullet, so it is edited here; a person should confirm the wording, as build.md is a policy doc.

**Proof**: 2026-12-10 · bash docs/tests/test-create.sh; bash docs/tests/test-commands.sh · pass
