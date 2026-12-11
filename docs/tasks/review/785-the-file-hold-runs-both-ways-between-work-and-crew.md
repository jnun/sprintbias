# Task 785: The file hold runs both ways between work and crew members

**Feature**: none
**Created**: 2026-12-03
**Plan**: 52
**From plan**: none
**Depends on**: 760, 778
**Dependents**: 786, 774
**Parent**: 759
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

A crew member and a `work` run can change the same file at once. `work` holds a task apart only from the tasks its own run launched. A member's task in doing/ is invisible to it, and a member never checks what `work` is running. Plan 52 runs both side by side, so each collision would cost a fix task. The hold should run both ways.

## Done when (automated)

- [x] `work` holds a task whose files overlap a task a crew member holds in doing/. Its wait line names the task and the member. `bash docs/tests/test-work-parallel.sh`
- [x] `crew <member> <id>` holds a task whose files overlap a task in doing/ held by `work` or another member. It names that task and waits. `bash docs/tests/test-crew.sh`
- [x] A task with no Touching or Uses line behaves as today on both sides. `bash docs/tests/test-work-parallel.sh`
- [x] `CHANGELOG.md` has a Fixed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: one shared helper in `lib.sh`, beside `sprintbias_files_overlap`, serves both sides, because `work.sh` is near its line cap and one rule should live in one place.
- Decided: a doing/ task counts as held by a member when its **Crew** names a member whose session is live (`sprintbias_task_held_live`), because that is the claim crew already writes, and a dead member's stale claim must not hold `work` forever.
- Decided: the overlap rule is the one `_overlaps_running` already applies (shares, uses, changes), because one rule reads the same from both sides; the wait line adds the holder, e.g. `⏸ #12 waits: shares lib.sh with #9 (crew: dill)`.
- Decided: `crew <member> <id>` checks before it opens the session, prints the hold line once, then polls until the holder leaves doing/ or its session ends, then starts; Ctrl-C ends the wait, because "waits" means the member starts by itself the moment the file is free.
- Decided: a crew task held only by a `work` run is found through `sprintbias_run_live`, because `work` writes no **Crew** on its tasks.
- Decided: crew.sh gains as few lines as it can (call the shared helper), because #787 cuts crew.sh to under 750 lines next.
- Guides: `docs/sprintbias/guides/build.md` ## Grounding (the Touching and Uses lines); `docs/sprintbias/guides/test.md` ## Proving work.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/crew.sh
docs/tasks/next/760-the-uses-hold-rests-on-shell-checks-not-the-ai-alo.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/crew.sh, docs/tests/test-work-parallel.sh, docs/tests/test-crew.sh, CHANGELOG.md
**Uses:** docs/tests/lib-pty.sh, docs/tests/test-policy.sh
**Sources:** `DOCUMENTATION.md` (rule 8: the Touching and Uses lines and the hold; crew in the glossary), `docs/sprintbias/help/_registry` (work and crew commands; no new command or flag), `docs/guides/running-tests.md` (the unit-script contract the two tests keep)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding (the Touching and Uses lines); `docs/sprintbias/guides/test.md` → ## Edge cases (one check per case: no lines on either side, a dead member's claim, a work-held task)
**Terms:**
- **crew** — named AI sessions, one file each in `docs/crew/`; a member's *May touch* is its **lane**, the **lead** (`**Lead**: yes`) holds a plan and routes its tasks, and **emit** is sprint.sh handing its prompt to the agent already running it.
**Conflicts:**
- `docs/tests/test-policy.sh` caps `work.sh` at 2750 lines and it sits at 2741 → the doing/ scan lives in the shared `lib.sh` helper and `work.sh` changes only inside `_overlaps_running` and its wait line.

## Questions

**Status: READY**

### Already complete
- `sprintbias_files_overlap` and `sprintbias_paths_overlap` (`lib.sh`) give the overlap rule; `sprintbias_task_held_live` already tells a live **Crew** member or work run apart from a stale claim.
- `_overlaps_running` (`work.sh`) holds a task against only the tasks this run launched (STATE 1|3); doing/ tasks held by crew members are not scanned.
- `crew.sh` `cmd_start` has no file-overlap check; members are only told in the prompt to read others' Touching lines.

### Remaining work
- A shared `lib.sh` helper that finds a live-held doing/ task (crew member or another work run) whose Touching/Uses overlap a given task, naming the task, the path and the holder.
- `work` waits on such a task with a line naming the task and the member; `crew <member> <id>` names it and waits before the session opens.
- Cases in `test-work-parallel.sh` and `test-crew.sh`: overlap held both ways, no Touching/Uses behaves as today, a dead member's claim holds nothing; a Fixed bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `work` and `crew <member> <id>` now hold a task apart from any doing/ task a live crew member or another work run holds when their files overlap, each naming the task and its holder. Tests run: `bash docs/tests/test-work-parallel.sh` (224 passed), `bash docs/tests/test-crew.sh` (504 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh` (both pass), `bash docs/tests/test-policy.sh` (one failure that this task did not cause, see below).

### Decided
- Decided: fixed guides/crew.md ## Claiming and collisions and the command-matrix crew row name the crew <name> <id> start hold, because the guide only told a member to build around a lower id, so nobody learned the start now waits on an overlapping held doing/ task
- Decided: fixed guides/crew.md ## Claiming and collisions and the command-matrix crew row now name the `crew <name> <id>` start hold, because the guide still told a member only to build around a lower id on shared files, so neither a person nor an agent learned that the start waits; `bash docs/tests/test-crew.sh` (Test 22).
- Decided: the overlap rule moved into `sprintbias_task_overlap` (`lib.sh`); `_overlaps_running` and the new `sprintbias_doing_hold` both call it, so one rule reads the same from both sides. FILE's Touching and Uses lists are read once per check, so the pool's launch checks cost no more than before.
- Decided: `work` skips the doing/ tasks its own run is running (`SKIP`) and its own pid (`OWN_PID`), so the doing/ scan only sees tasks held by other runs or by crew members.
- Decided: when a crew member's hold is the only thing stopping a queued task, the `work` run keeps polling every 3 s until the hold ends instead of ending with "no tasks are currently runnable", because "holds" means the task starts by itself once the file is free.
- Decided: `crew <member> <id>` in emit mode prints the hold line and exits 1 instead of waiting, because emit hands the prompt to a running agent (often the lead's subagent), and a shell call that blocks for minutes would stall it. The agent takes other work. A live session waits and polls every `CREW_HOLD_POLL` seconds (default 5).
- Decided: one phrase helper, `sprintbias_hold_why`, writes the wait reason on both sides: `⏸ #12 waits: shares lib.sh with #9 (crew: dill)`, or `(work)` for a task another work run holds.

### Edges found
- No lines: a task with no Touching, Uses or Tests line starts as today on both sides (work 292, crew 82).
- Stale claim: a doing/ task whose **Crew** member has no live session holds nothing (work 294, crew 84); a dead work run's journal holds nothing (crew 83 after kill).
- Work-held: a doing/ task with no **Crew**, started by a live work run, holds a member (crew 83).
- A stale doing/ claim is picked up by `work` and run itself, so a dead member's task can hold a queued task as `running #N` from this run. That is the existing own-run hold, not a crew hold.
- Test harness: a background `sleep` that keeps a pipe's stdout open blocks `| grep` until it exits. The new tests send it to /dev/null.

### Tests added
- `test-work-parallel.sh` §17: guards that a queued task waits on a live crew member's doing/ task, that the wait line names the task and member, that it starts once that task leaves doing/, that a no-lines task runs alongside, and that a dead member's claim holds nothing.
- `test-crew.sh` Test 18: guards the crew side. It checks the hold line, that emit stops, that a live session waits and then starts by itself with the line printed once, that a work-held task holds a member, and that a dead holder and a no-lines task start as today.

### Test log
- `bash docs/tests/test-policy.sh` — "lib.sh comment blocks are 1-3 line contracts": the new `sprintbias_doing_hold` comment was 4 lines. Cut to 2.
- `bash docs/tests/test-work-parallel.sh` (concurrent groups) — "236 and 237 run side by side" failed once. It passes alone. The extra per-pair reads were removed by passing FILE's lists in once, and the full script then passed.
- `bash docs/tests/test-policy.sh` — "help/*.md + _registry at most 11000 words (11072)": still failing. This task edits no help file. The overage comes from uncommitted edits to `help/ship.md`, `help/status.md` and `help/work.md` by other work in this checkout.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-work-parallel.sh
- docs/tests/test-crew.sh
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-crew.sh && bash docs/tests/test-work-parallel.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed
