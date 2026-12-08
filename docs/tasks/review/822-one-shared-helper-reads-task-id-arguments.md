# Task 822: One shared helper reads task-id arguments

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: none
**Dependents**: 821, 823
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-work-parallel.sh, docs/tests/test-lib-unused.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task-id arguments are read four ways. `ship.sh` strips leading zeros as text; `work.sh` and `pipeline.sh` use `$((10#…))`, which `lib.sh` itself notes wraps an oversized id to another task; `lib.sh` holds about eight more inline zero-strip copies. Each copy decides repeats, zeros and non-numbers its own way, so `ship 012`, `work 012` and a lookup can disagree, and every fix lands in one copy only.

## Done when (automated)

- [x] One `lib.sh` helper turns a word into a task id (leading zeros stripped as text, never arithmetic; a non-number rejected) and one turns an argument list into unique ids in order: `bash docs/tests/test-promote.sh`
- [x] `ship.sh`, `work.sh`, `pipeline.sh` and the inline zero-strip copies in `lib.sh` use them, and no `10#` remains on a task id: `bash docs/tests/test-lib-unused.sh`
- [x] `ship 012`, `ship 12 012`, `work 012 12` and an id longer than 19 digits behave the same in ship and work (one task, no wrap): `bash docs/tests/test-promote.sh`
- [x] A zero-padded file name (`012-x.md`) still resolves by the id as typed: `bash docs/tests/test-promote.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Found by the 2026-12-07 elegance review (ship.sh, work.sh:73, pipeline.sh, lib.sh ~8 inline copies).
- The file lookup keeps the id as typed so `012-x.md` resolves; the helper's normalized form is for comparison and dedupe.
- Decided: the helper is the zero-strip `ship.sh` and `sprintbias_plan_files` already use (`${id#"${id%%[!0]*}"}`, empty becomes 0), moved into lib.sh under one name, because that form is already proven not to wrap; `ship.sh`'s loop is the model for the list helper.
- Decided: the oversized-id check lives in `test-lib-unused.sh` as a grep for `10#` on a task-id variable in `work.sh`, `pipeline.sh` and `lib.sh`, because a grep fails the moment a copy comes back; the date arithmetic in lib.sh keeps its `10#`.
- Decided: `alloc_id` and the range expansion in `sprintbias_iter_id_list` keep their arithmetic and the grep exempts them by function name, because counting up (`+ 1`, `lo..hi`) needs a number; #823 reshapes the range parser.
- Decided: `proof.sh` and `status-task.sh` are out of scope, because they cap the id at 18 digits before `10#`, so they cannot wrap; `validate-tasks.sh` is #821's and #823's.
- Decided: `work.sh`'s other task-id compares (dependency read, `_claim`-style `local id=$((10#$1))`, plan-member and stall-scope matches) and `lib.sh`'s **Depends on** reverse lookup move to the helper too, because the grep check covers every task-id `10#` in those three files.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/pipeline.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/tests/test-promote.sh, docs/tests/test-work-parallel.sh, docs/tests/test-lib-unused.sh
**Uses:** sprint.sh
**Sources:** `CONTRIBUTING.md` (what ships, change steps), `docs/guides/running-tests.md` (test ladder)
**Standards:** None — no design calls.
**Terms:**
- **task id** — None. (the project keeps no glossary)
**Conflicts:**
- Notes name `test-promote.sh` for work cases; work's argument parsing is also exercised in `test-work-parallel.sh` → add the `work 012 12` and oversized-id cases where work's parser is already tested, `test-promote.sh` for ship.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `ship.sh` arg loop strips zeros as text and dedupes by key (the model for the list helper), but inline, not a lib.sh helper.
- `work.sh:73` and `pipeline.sh:45,94` still use `$((10#…))`; `work.sh` has more at 469-470, 576, 1676, 1714-1715, 2102; `lib.sh:3177` compares **Depends on** ids with `10#`.
- `lib.sh` holds inline text zero-strips (e.g. 3791, 3812, 4383, 4757, 5124, 5199-5205, 5550).

### Remaining work
- Add the word→id helper and the list→unique-ids helper to `lib.sh`.
- Route `ship.sh`, `work.sh`, `pipeline.sh` and lib.sh's inline copies through them; lookups keep the id as typed.
- Add the `10#` grep to `test-lib-unused.sh` (exempting `alloc_id`, the range expansion and date math) and the ship/work cases for `012`, `12 012`, `012 12`, a 20-digit id and `012-x.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Task ids are read through one `lib.sh` helper pair (`sprintbias_id`, `sprintbias_ids`) in ship, work, pipeline and lib.sh, so `012`, `12 012` and a 20-digit id behave the same everywhere and never wrap.

Tests run: `bash docs/tests/test-promote.sh` (290 passed), `bash docs/tests/test-work-parallel.sh` (267 passed), `bash docs/tests/test-lib-unused.sh` (19 passed), `bash docs/tests/test-commands.sh`, and neighbors `test-dep-work.sh`, `test-human-test.sh`, `test-plan-board.sh`, `test-plan-lifecycle.sh`, `test-validate-tasks.sh` (all green).

New tests and what each guards:
- `test-lib-unused.sh` "task ids read as text": fails when a `10#` returns on a task id in lib.sh, work.sh or pipeline.sh (checked by planting one; the guard named it).
- `test-promote.sh` S9: `ship 012` ships `12-x.md`. S10: a 2^64+777 id names no task and leaves 777 alone.
- `test-work-parallel.sh` s20: `work 0851 851` runs 851 once; `work 0852` finds `0852-x.md`; a 2^64+855 id finds no task, and beside `855` stays a second id.

### Decided
- Decided: `sprintbias_id WORD` sets `_sb_tid` with no subshell and returns 1 for a non-number, because `_sprintbias_plan_read` calls it once per plan line and lib.sh already returns scratch values this way (`_sb_meta`, `_sb_loc`).
- Decided: `sprintbias_ids` keeps each id as typed and drops a later repeat by key, and work.sh now keeps typed ids too (it stored `$((10#…))`), because the notes require the lookup to keep the id as typed.
- Decided: `_sprintbias_locate` tries the typed id first, then its stripped form for a leading-zero id, because otherwise keeping the typed id would make `work 012` lose `12-x.md`, which it found before; ship gains the same behavior, so `ship 012` and `work 012` agree.
- Decided: ship's review/ filter compares by `sprintbias_id` key, because the exact-text compare missed `12-x.md` for `ship 012`; a 012/12 duplicate pair in review/ ships both, which is the duplicate-id case #817 repairs.
- Decided: the rework count (`sprintbias_task_causes`) and the handoff limit (`sprintbias_handoff_limit`) keep their inline zero-strip, because they are counts, not task ids.
- Decided: the redundant zero-strips after `sprintbias_plan_file_id` (plan_person_steps, plan_files) are deleted, because that function now returns the helper's form.

### Edges found
- lookup: a typed `012` found only `012-*.md`, so keeping typed ids would have lost `12-x.md`; fixed by the locate fallback.
- ship: the review/ filter compared ids as exact text, so `ship 0775` reported "No task #0775" for `775-x.md`; fixed.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/tests/test-promote.sh
- docs/tests/test-work-parallel.sh
- docs/tests/test-lib-unused.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-promote.sh && bash docs/tests/test-work-parallel.sh && bash docs/tests/test-lib-unused.sh · pass

## Test log

- `bash docs/tests/test-promote.sh` — S9 "in done/" failed: `No task #0775 in docs/tasks/review/` (ship's review/ filter compared ids as text); fixed by comparing keys.

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed
