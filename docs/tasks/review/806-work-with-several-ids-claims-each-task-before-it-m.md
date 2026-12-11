# Task 806: work with several ids claims each task before it moves, and orders by Depends on

**Feature**: none
**Created**: 2026-12-07
**Plan**: 60
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

`./sprint.sh work 12 13` must never let two runs work one task. Today `_named_resolve` (work-lib.sh) moves #12 into doing/ while it resolves the list, then runs the readiness check for #13, which can take minutes, before anything launches. A queue `work` started in that window sees #12 in doing/ with no `task_started` event, reads "its last run is over" (`sprintbias_run_live` in lib.sh), and resumes it too. Separately, `work` keeps the typed order: `work 13 12` holds #13 as unproven when it depends on #12, while `work 12 13` runs both, so the result depends on typing order.

## Done when (automated)

- [x] From the moment a named run moves a task into doing/, a second `work` run reads that task as held by a live run and leaves it alone: `bash docs/tests/test-work-parallel.sh`
- [x] `work 13 12` and `work 12 13` give the same result when #13 depends on #12: the prerequisite runs first: `bash docs/tests/test-work-parallel.sh`
- [x] A named run that ends early (error, Ctrl-C) leaves no claim that holds a task forever: the next run resumes it: `bash docs/tests/test-work-parallel.sh`

## Signoff (human)

## Notes

- Decided: the claim reuses the run journal `sprintbias_run_live` already reads (write the run's `run` event and a per-task claim before the first move), because one liveness test then serves queue runs, named runs and plan check.
- Decided: order named ids by Depends on before resolving, the same rule `ship` uses for several ids (ship.sh), because both commands then read the list the same way.
- Decided: open the run journal (and its `run` event with this pid) before `_named_resolve` runs in work.sh, and journal `task_started` (or a `task_claimed` event `sprintbias_run_live` also reads) the moment a named task moves into doing/, because the gap today is that the journal opens near `_note_wait`, long after the moves. The later journal open must append, never truncate the claims already written.
- Decided: the EXIT trap that writes `run_end` is set when the journal opens, so an early exit (✗ error, Ctrl-C) ends every claim at once, and a dead pid already reads as over in `sprintbias_run_live`; no claim file needs cleanup.
- Decided: this run's own claims read as its own (pass `$$` as OWN_PID where `_named_resolve` and the queue check `sprintbias_run_live`), because #13's chain walk must still resume #12 that this same run just claimed.
- Decided: emit mode keeps today's behavior: its work.sh exits after printing, so its pid dies and the claim reads as over, which is right for a run the agent continues in session.
- The maintainer's condition for several ids (task 801): agents never collide.

## References

docs/tasks/review/801-work-takes-several-task-ids.md
docs/sprintbias/scripts/work-lib.sh
docs/sprintbias/lib.sh
docs/guides/command-matrix.md

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/ship.sh, docs/tests/test-work-parallel.sh, docs/guides/command-matrix.md, CHANGELOG.md
**Uses:** docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/ship.sh

**Sources:** `docs/sprintbias/help/_registry` (command catalog; `work` takes several ids, no new flag), `docs/guides/running-tests.md` (unit-script contract for the new test sections), `CONTRIBUTING.md` (change steps; CHANGELOG bullet under ### Fixed)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change, for the claim design; `docs/sprintbias/guides/test.md` → ## Edge cases, for the early-exit and reversed-order cases.
**Terms:**
- None.
**Conflicts:**
- Notes say write the claim "before the first move", but work.sh opens the run journal (`RUN_JOURNAL`, `: > "$RUN_JOURNAL"`) only after the named ids resolve → the work moves the journal open ahead of `_named_resolve` and makes the later open keep what is written.
- `sprintbias_run_live` is also read by polish-lib.sh and the doing/ hold check (lib.sh `sprintbias_doing_hold`) → a new claim event keeps its existing meaning there: live while the pid is a live work.sh and the journal has no `run_end`.

## Questions

**Status: READY**

### Already complete
- `sprintbias_run_live` (lib.sh) reads the last `task_started` journal line, the `run` event's pid and `run_end`; a dead or finished run reads as over, so outcome 3's resume path already exists once the claim lives in that journal.
- `_named_resolve` (work-lib.sh) refuses a doing/ task whose run is live and resumes one whose run is over; ship.sh already orders several ids by in-list Depends on (the "Several ids" block), the rule to copy.
- Not done: work.sh opens the journal and writes `run`/`task_started` only after every named id resolves and moves (the gap in Problem), and the `TASK_IDS` loop in work.sh resolves ids in typed order. test-work-parallel.sh has no section for named lists.

### Remaining work
- Open the run journal with its `run` event and EXIT trap before the named-id loop in work.sh; journal a claim for each task as `_named_resolve` moves it into doing/; keep this run's own claims readable as its own.
- Order `TASK_IDS` by in-list **Depends on** before the loop (ship.sh's rule; a cycle keeps typed order).
- Add test-work-parallel.sh sections: a second `work` during a slow readiness check leaves the claimed task alone; `work 13 12` and `work 12 13` give the same order and result; a named run killed mid-resolve leaves its task resumable by the next run.
- One `### Fixed` bullet under `## Unreleased` in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A named `work` run opens its journal before resolving ids, journals a `task_claimed` event for each task it moves into or resumes in doing/, and resolves ids in **Depends on** order, so no second run takes a claimed task and typed order no longer changes the result.

Tests run: `bash docs/tests/test-work-parallel.sh` (276 passed, 0 failed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-promote.sh` (290 passed; ship's several-id order), `bash docs/tests/test-work-resume.sh` (140 passed).

### Decided
- Decided: the claim is a new journal event `task_claimed` that `sprintbias_run_live` (lib.sh) reads beside `task_started`, because `task_started` is counted by pipeline.sh's round score and the cost report's wait spans, which a pre-launch claim would skew.
- Decided: `_journal_open` (work.sh) opens the journal once with `run pid` and an EXIT trap writing `run_end`; a named exec run calls it before the id loop, and the later queue-section call keeps what is written (no truncate), because one open path then serves both kinds of run. A named run's journal carries two `run` lines with the same pid; `sprintbias_run_live` reads the first.
- Decided: claims are written for a review/ or done/ re-run (before the move), a doing/ resume, a `--force` takeover, and a doing/ prerequisite in the chain whose run is over (after the hold check, so a held id claims nothing), because those are every path where a named run takes a doing/ task.
- Decided: the ordering rule moved into one lib.sh helper, `sprintbias_ids_by_deps`, which ship.sh now calls too, because both commands read an id list one way; it also compares ids numerically, so `012` in **Depends on** matches a typed `12`.
- Decided: the prerequisite pass in work.sh passes `$$` to `sprintbias_run_live` and seeds its seen list with queued doing/ files, because a prerequisite this run already named and claimed must not join the queue a second time (before this, `work 882 883` with 882 re-run from review/ started 882 twice).
- Decided: emit and `--dry-run` open no journal early, as the Notes say, because neither moves a task the run then keeps working.

### Edges found
- Duplicate launch: `work 12 13` with #12 in review/ and #13 depending on it started #12 twice (the named file and the prerequisite resume both queued it). Fixed by the seen-list seeding; guarded by section 21.
- Race in next/: a named run's next/ task a queue run takes first is skipped at launch with "left the queue" (`_left_queue`), so one run works it; no claim needed there.

### Tests added (test-work-parallel.sh section 21)
- "a named id another run claimed reads as in flight" and "a queue run leaves the claimed doing/ task to its run": guard the claim during a held readiness check.
- "the next run resumes a task its dead run claimed": guards that a killed run (SIGKILL, no `run_end`) holds nothing.
- "work 883 882 / work 882 883: both land, prerequisite first, once": guard Depends on order and the single launch.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/sprintbias/scripts/ship.sh
- docs/tests/test-work-parallel.sh
- docs/guides/command-matrix.md
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-work-parallel.sh · pass
