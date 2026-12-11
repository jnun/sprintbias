# Task 844: The work log shows each task's own time

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-live-progress.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person watching `./sprint.sh work` reads `▸ Finished 12-login.md (2840s)` and `▸ Landing steps done: … (380s)` as how long that task took. Both numbers are seconds since the run started (`SECONDS - TOTAL_START` in work.sh), so a five-minute task that finished late reads as 47 minutes, and the slow task is impossible to spot.

## Done when (automated)

- [x] Each `▸ Finished` line (single task and one-session batch) and each `▸ Landing steps done` line shows that task's own time since it started, with its AI time beside it (for example `(5m, 4m AI)`), and the run's clock appears only labelled (`at +5h 27m`), on those lines and on the pulse header; `bash docs/tests/test-live-progress.sh`.
- [x] A task resumed or rerun in the same run shows the time of its last attempt; `bash docs/tests/test-live-progress.sh`.
- [x] `help work` describes the times as each task's own; `bash docs/tests/test-docs.sh` and `bash docs/tests/test-policy.sh` stay under the help cap.

## Signoff (human)

## Notes

- Seen in a field run: every task's time grew through the run, which read as each task getting slower.
- Field report: "Finished 140-… (19651s)" read as a 5.5-hour task that took minutes.
- Decided: the task's own time is `SECONDS - STARTS[k]` (set at launch in `_try_launch`), because a stalled or resumed task rejoins the pool and relaunches, which resets STARTS to its last attempt.
- Decided: AI time sums `session_ended` seconds for that task in `$RUN_JOURNAL` since its start (the same events `sprintbias_run_cost` reads), because the journal already holds it and a second counter would drift.
- Decided: times print with `sprintbias_cost_time` (`Ym`, `Zs`, `Xh Ym`), because it matches the `▸ Cost:` line people already read; the task's `5m12s` example stands for that class.
- Decided: the helper lives in `work.sh`, because `lib.sh` sits at 5990 of its 6000-line cap (#842).
- Decided: `help/work.md` is at 1098 of 1100 words; the new sentence replaces or trims words already there to stay under the cap.

## References

docs/sprintbias/scripts/work.sh (the Finished and Landing steps done lines)
docs/sprintbias/help/work.md
docs/sprintbias/lib.sh (sprintbias_run_cost, sprintbias_cost_time, session_ended journal event)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-live-progress.sh
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-work-stub.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; `work` help page), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help page wording; `docs/sprintbias/guides/test.md` → Edge cases (re-runs).
**Terms:**
- None.
**Conflicts:**
- `help/work.md` sits 2 words under its 1,100-word cap in `test-policy.sh` → the wording change trims to fit.
- `lib.sh` sits 10 lines under its 6,000-line cap (#842) → new code goes in `work.sh`.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `work.sh` prints `▸ Finished`, `▸ Finished … one session` and `▸ Landing steps done` with `SECONDS - TOTAL_START` (run clock, unlabelled); the pulse header `· XmYYs` is the run clock too.
- `STARTS[k]` is already set per launch in `_try_launch` but never read.
- Per-session AI seconds exist as `session_ended` journal events; no per-task sum exists.

### Remaining work
- Print each task's own time and AI time on the Finished, one-session Finished and Landing steps done lines; label the run clock `at +…` there and on the pulse.
- A relaunched task reports its last attempt's time.
- Update `help/work.md` within its word cap; add checks to `test-live-progress.sh` (own time, AI time, labelled run clock, relaunch).

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `work` now prints each task's own time and AI time on its Finished and Landing steps done lines, and shows the run's clock only as a labelled `at +…`.

Tests run: `bash docs/tests/test-live-progress.sh` (38 + 45 pass), `bash docs/tests/test-docs.sh` (pass), `bash docs/tests/test-commands.sh` (pass), `bash docs/tests/test-policy.sh` (3 help-budget fails that were already there, see below).

New checks in `test-live-progress.sh`, and what each guards:
- "Finished shows own time, AI time, labelled run clock": the parallel path's `▸ Finished` line prints `(Ns, Ns AI · at +Ns)`, not the bare run clock.
- "Landing steps done shows own time and labelled run clock": the same format on the landing line.
- "a pulse has a labelled run-clock header": the pulse header reads `· at +…`.
- "a relaunched task shows its last attempt": `_task_time` counts AI time only from the task's last `task_started`, and own time from its last launch.
- "a batch member counts the shared session": a one-session batch member counts the session journaled under its lead.
- "no journal: own time and run clock only": with the journal off, the line drops the AI part instead of printing a wrong `0m AI`.

### Decided
- Decided: the line reads `(5m, 4m AI · at +5h 27m)`, and the batch line adds `, one session` at the end, because the task's own time leads and the run clock sits after a separator so it never reads as the task's time.
- Decided: AI time resets at the task's last `task_started` journal event, because that event is written at every launch, so a relaunch counts only its last attempt the same way STARTS does.
- Decided: a batch member counts sessions journaled under its own name or its lead's, because a batch's shared session is journaled under its first task (`_work_batch`) and a member's own resume under its name.
- Decided: with the journal off, the AI part is left out, because `0m AI` would be wrong.
- Decided: the pulse header uses `sprintbias_cost_time` too (`· at +7s`, `· at +12m`), because one time format across the run reads faster.
- Decided: the help sentence is offset by trims elsewhere in `help/work.md` (a duplicate `--force` sentence, "and works it in order", the subagent sentence, two short phrases), so the page is 2 words shorter than before this task.

### Edges found
- Re-runs: a relaunched task (stall or resume) must count only its last attempt's sessions; covered by the relaunch check.
- Batches: a shared session is journaled under the lead only; covered by the batch-member check.
- Name prefixes: `5-a.md` must not match `55-a.md`; the match keeps the JSON quotes, and the relaunch fixture includes a `55-a.md` session.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/tests/test-live-progress.sh
- CHANGELOG.md

### Notes
- `test-policy.sh` was already failing three help budgets before this task: `help/work.md` 1146 words, the chat prompt 1116, the help total 11240, from other uncommitted edits. This task left `help/work.md` at 1144 (2 words shorter). Filed as #869 (plan 62) to trim them back under cap.

**Proof**: 2026-12-11 · bash docs/tests/test-live-progress.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
