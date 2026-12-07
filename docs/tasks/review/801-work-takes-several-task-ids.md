# Task 801: work takes several task ids

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: 804
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

## Problem

The command matrix sets a rule: `chat`, `ship` and `work` take several task ids. `./sprint.sh work 12 13` stops with "work takes one task id" (the argument loop in `docs/sprintbias/scripts/work.sh`), so a person who wants two named tasks worked runs `work` twice and waits on each. #804 brings `ship` to the rule; this task brings `work`.

## Done when (automated)

- [x] `./sprint.sh work <id> <id>…` works the named tasks through the same scheduler as a queue run and prints a result line per id: `bash docs/tests/test-work-parallel.sh`
- [x] Named tasks that touch the same files run in sequence, and tasks with no shared files run in parallel, exactly as `work` orders a queue today; two named tasks never edit one file at once: `bash docs/tests/test-work-parallel.sh`
- [x] A named task's **Depends on** still holds: its prerequisite runs first, or the task waits and the result line says why: `bash docs/tests/test-work-parallel.sh`
- [x] `work <id> plan N` and an id list with a non-number still print their usage line, and a repeated id runs once: `bash docs/tests/test-work-parallel.sh`
- [x] The full `work` run (`pipeline.sh`) scopes its rounds, polish and sign-off list to every named id, and its header names them all: `bash docs/tests/test-work-parallel.sh`
- [x] The registry, `help/work.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md` show the several-ids form: `bash docs/tests/test-commands.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Decided: follow the matrix rule (task 475) and extend `ship` and `work`, because the rule is the spec and dropping ids silently is a bug. (Confirmed by the maintainer 2026-12-07, on the condition that agents never collide.)
- Decided: several ids feed the existing `work` ordering (the Touching / Uses / Tests overlap ranking and the orchestrator grouping), so collision rules live in one place; no separate path for named ids.
- Decided: each named id gathers its prerequisite chain as the one-id path does today, and the union runs as one queue restricted to those tasks, because the single-id chain logic and the queue scheduler then stay the only two code paths.
- Decided: `pipeline.sh` takes the id list too (its `SCOPE_TASK` becomes a list feeding `_SCOPE_IDS`), because `./sprint.sh work` runs `pipeline.sh` first and it keeps only the last bare number today.
- Decided: the several-ids run keeps the `_SINGLE` path (no queue lock, stall scope = the run's tasks), because it is a narrowed run that steps around tasks other runs hold, as `work <id>` does today.
- Decided: one id held or failing its gate gets its own result line and the other ids still run, and the run exits non-zero when any id did not reach review/, matching #804's tally rule.
- Decided: flags (`--dry-run`, `--fast`, `--jobs N`, `--force`) still combine with an id list; any other non-number token after an id prints the ids-only usage line.
- Decided: `--dry-run` with several ids prints the per-id chain preview the one-id path prints, then the launch order.
- Decided: **Depends on** 804 stays, because both add the same ids-only rule and share the registry, `DOCUMENTATION.md` and `CHANGELOG.md`; this task copies #804's usage line and tally wording.
- Log the change in `CHANGELOG.md`.

## References

docs/guides/command-matrix.md
docs/sprintbias/scripts/work.sh
docs/sprintbias/help/_registry
docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/chat.sh

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-parallel.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/gate-lib.sh, docs/tests/lib-work-stub.sh, sprint.sh, docs/tests/test-commands.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (product manual), `docs/guides/command-matrix.md` (surface cross-check), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/guides/command-matrix.md` → **Several ids** (ids only, a repeat runs once, a non-number prints the ids-only usage line, `work` orders ids through the queue scheduler); `docs/sprintbias/scripts/work.sh` → `_rank_tasks` and the Touching / Uses / Tests overlap rule (the one collision rule)
**Terms:**
- None.
**Conflicts:**
- `docs/guides/command-matrix.md` already carries the `work <id> <id> …` row (working tree) while `work.sh` stops with "work takes one task id" and `pipeline.sh` keeps the last number → the code follows the matrix; the matrix needs no further edit, so it leaves Touching.
- The registry's `work` syntax reads `[N]` → it becomes `[id …]` to match the matrix.

## Questions

**Status: READY**

### Already complete
- `docs/guides/command-matrix.md`: the **Several ids** rule and the `work <id> <id> …` row are written.
- `work.sh` single-id path (the "Single named task (work N)" block): chain walk, cycle peel, hold lines, gate and promote, dry-run preview — the per-id logic to loop over.
- `work.sh` `_rank_tasks` and the pool's Touching / Uses / Tests overlap waits already order any `TASK_FILES` list, so collision rules need no new code.
- Nothing accepts two ids yet: `work.sh`'s argument loop exits on the second number, and `pipeline.sh`'s `[0-9]*) SCOPE_TASK="$1"` keeps the last.

### Remaining work
- `work.sh`: collect a deduped id list; run the single-id resolve / hold / chain / gate steps per id, gathering each id's files into one `TASK_FILES` (union, no repeats) for the `_SINGLE` run; a held or ungated id prints its own result line and the rest run; `--dry-run` previews each id; the closing recap prints a result line per named id and exits non-zero when any did not reach review/.
- `work.sh` and `pipeline.sh`: a non-flag, non-number token in an id list prints the ids-only usage line; `work <id> plan N` keeps its "not both" line.
- `pipeline.sh`: `SCOPE_TASK` becomes the id list; `_SCOPE_IDS`, the header line, the sign-off `_target` and the carry-on command cover every id.
- `docs/tests/test-work-parallel.sh`: cases for two ids with disjoint Touching (run together), two sharing a file (run in sequence), a named dependent whose prerequisite is unnamed (prerequisite runs first), one id held on a review/-unproven prerequisite (its line says why, the other runs), a repeated id, `work 1 2 plan 3` and `work 1 foo` (usage lines), and the pipeline header naming both ids.
- `help/_registry` (`work` syntax `[id …]`), `help/work.md` and `DOCUMENTATION.md` (the `work [N]` line) show the several-ids form.
- One `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `work 12 13 …` now resolves each named id the way `work 12` does (chain, holds, gate) and runs their files as one queue through the existing scheduler, with a result line per id, one tally line and a non-zero exit when an id is short of review/; `pipeline.sh` scopes its rounds, polish and sign-off list to every id.

Tests run: `bash docs/tests/test-work-parallel.sh` (262 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`; neighbors for the one-id path: `test-dep-work.sh` (159), `test-person-only.sh` (115), `test-work-pipeline.sh` (83), `test-work-resume.sh` (140), `test-work-backlog-prereq.sh`, `test-sprint.sh` (38), all green.

### Decided
- Decided: fixed trimmed help/work.md from 1164 to 1097 words (shorter several-ids paragraph, a new `work 311 312` usage line, and cuts to the landing example, the SPRINTBIAS_SLOT range and the queue-run line), because test-policy caps each help page at 1100 words; the sentences other tests guard are unchanged
- Decided: fixed `work count 2 12` (count before the ids) now prints the ids-only usage line, as `work 12 count 2` already did,, because before the fix it ran and silently dropped the count
- Decided: fixed moved the named-task helpers (_named_resolve, _named_add, _named_gate_route, _named_recap, _named_next, _named_note) from work.sh into work-lib.sh, so work.sh is 2538 lines, under its 2750 cap,, because the several-ids change pushed it to 2830 and the policy says to move code out instead of raising the cap
- Decided: the one-id block became `_named_resolve`, which sets `_ONE_RC` / `_ONE_WHY` and returns instead of exiting, and a one-id run maps those back to its old exits (1 error, 0 otherwise), because the one-id output and exit codes stay exactly as before and set -e still holds inside the resolver.
- Decided: each id's chain and own file join `_NAMED_FILES` once (a file another id brought in is not added twice), and that list becomes `TASK_FILES` for the `_SINGLE` run, so `_rank_tasks` and the pool's Touching / Uses / Tests waits order them with no new collision code.
- Decided: an id list exits 1 when any id is short of review/ (review/ or done/ counts as reached); one id keeps exit 0, because existing callers read a one-id run's 0.
- Decided: inside the pipeline, work.sh prints the per-id lines and the pipeline prints the one tally line above `Next:`, with the `✗ Not in review/` line on stderr after it, because one tally per run reads cleaner than one per round.
- Decided: a look-again round passes only the named ids still short of review/ and not held by the run, and stops when none are left, because round 1 already re-ran a named review/ task and a second pass would rework it again.
- Decided: polish runs once per distinct target of the named ids (an open plan's `plan:P`, else the id once in review/), and the sign-off list keeps plans among those targets, because each id keeps the target `work <id>` gave it.
- Decided: `count` after an id prints the ids-only usage line; `count N` before the ids still parses, because the matrix rule covers id-first lists only.
- Decided: per-id messages that ended the one-id run with `Next:` print `→ <command>` in a list, so the run keeps one `Next:` line.
- Decided: the s18 run-end wait in `test-work-parallel.sh` caps at 120 s instead of 40 s, because it failed when seven suites ran at once and the loop ends as soon as the run does.
- Decided: fixed test-work-cost.sh Test 6b now runs `work 201 --no-break` instead of `work count 1 201`, and its plan-N section pulls `_routed_to` from work-lib.sh beside `_queue_files`, because `count` with ids now stops at the ids-only usage line (so no worker ran and nothing journaled), and `_routed_to` moved to work-lib.sh with the named-task helpers.

### Edges found
- again: a named id already in review/ would be pulled back on every look-again round (covered: rounds pass only ids short of review/).
- one, many, malformed: a repeated id, `012` vs `12` (normalized), a word, `count` and `plan N` after an id (covered by s20).
- load: s18's 40 s run-end cap failed under seven suites at once (fixed).

### Test log
- `bash docs/tests/test-work-parallel.sh` run beside six other suites: s18 "plan run: 412 starts once 411 lands, and the run ends" (and the two checks after it) failed; the run outlived the 40 s wait. Passed alone; cap raised to 120 s.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/test-work-parallel.sh
- CHANGELOG.md

New tests (`docs/tests/test-work-parallel.sh` s20) guard: `work 12 13` stopping on the second id; disjoint named tasks running together and a shared file in sequence; an unnamed prerequisite running first; a held id's line saying why while the others run, with a non-zero exit; a repeat running once; the ids-only and not-both usage lines; the several-id dry run moving nothing; and pipeline.sh keeping only the last number (header, scope, tally, exit).

**Proof**: 2026-12-07 · bash docs/tests/test-work-parallel.sh; bash docs/tests/test-commands.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
