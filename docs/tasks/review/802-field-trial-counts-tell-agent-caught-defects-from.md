# Task 802: Field-trial counts tell agent-caught defects from human-found ones

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote-break.sh, docs/tests/test-promote.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

The field trial in `docs/guides/field-trial.md` measures escaped defects, the ones a person finds, by grepping task files for `**Fixes**:`. Every fix task is filed through `sprintbias_file_fix_task` in `docs/sprintbias/lib.sh`, whether a person files it (`ship --reject`, a failed human-test line in `ship.sh`) or an agent does (polish findings in `polish-lib.sh` `_sb_polish_file`, failed checks in `work.sh`). All carry the same `**Fixes**:` field, so agent-caught defects count as escapes and the trial's primary measure reads wrong.

## Done when (automated)

- [x] A fix task filed by polish carries `**Found by**: agent`: `bash docs/tests/test-promote-break.sh`
- [x] A fix task filed by `ship --reject` carries `**Found by**: person`: `bash docs/tests/test-promote.sh`
- [x] `docs/guides/field-trial.md` gives the two grep counts (caught, escaped) that read that field, and the escaped count matches only person-filed fix tasks: `bash docs/tests/test-promote.sh`

## Signoff (human)



## Notes

- Consequence: fix tasks gain a `**Found by**: agent | person` header line, was none, because the field trial needs a greppable source that tells caught defects from escaped ones and **Fixes** alone cannot.
- Decided: `sprintbias_file_fix_task` writes the field, reading `person` by default and `agent` when its caller sets `SPRINTBIAS_FIX_FOUND_BY=agent` (polish-lib.sh, work.sh's failed-checks path), because the function already takes five positional arguments and the person paths need no change.
- Decided: fix tasks filed before this change carry no field and count as escaped, because that is what the guide's grep counted until now.
- Decided: set the variable as a call prefix (`SPRINTBIAS_FIX_FOUND_BY=agent sprintbias_file_fix_task …`) at both polish call sites in `_sb_polish_file` and at the failed-checks call in `work.sh`, because a prefix stays scoped to that one call and later person-filed fixes in the same shell still read `person`.
- Decided: plan-level polish fixes (`**Fixes**: none`) also carry `agent`, because the caught grep counts every agent-filed fix and the escaped grep already skips `Fixes: none`.
- Decided: `help/ship.md` ## Reject names `**Found by**: person` beside `**Fixes**`, because that page lists the fields a fix task carries.

## References

docs/guides/field-trial.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/work.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/ship.md, docs/tests/test-promote-break.sh, docs/tests/test-promote.sh, CHANGELOG.md
**Uses:** docs/guides/field-trial.md, docs/sprintbias/scripts/ship.sh, docs/tests/lib-promote.sh
**Sources:** `docs/sprintbias/lib.sh` (`sprintbias_file_fix_task`, the one fix-task writer), `docs/guides/field-trial.md` (the trial's measures), `docs/sprintbias/help/ship.md` (fields a fix task carries)
**Standards:** `CONTRIBUTING.md` → Making a change (keep surfaces in step, CHANGELOG bullet); `docs/sprintbias/guides/test.md` → Edge cases
**Terms:**
- None.
**Conflicts:**
- `docs/guides/field-trial.md` already documents `**Found by**` and its caught/escaped greps (uncommitted edit), while no code writes the field yet → the work writes the field to match the guide and leaves the guide as is.

## Questions

**Status: READY**

### Already complete
- `docs/guides/field-trial.md` already describes `**Found by**: agent | person` and gives the caught and escaped grep counts (escaped = `**Fixes**: #` minus `**Found by**: agent`).
- Every fix task already flows through `sprintbias_file_fix_task` in `lib.sh` (callers: `ship.sh` reject and human-test lines, `polish-lib.sh` `_sb_polish_file`, `work.sh` failed checks), and `_sprintbias_write_field` inserts a missing header field after **Depends on**.
- Checked: no code or test writes or reads `Found by` or `SPRINTBIAS_FIX_FOUND_BY` today.

### Remaining work
- `sprintbias_file_fix_task` writes `**Found by**: ${SPRINTBIAS_FIX_FOUND_BY:-person}` on every fix task.
- `_sb_polish_file` (both calls) and the failed-checks call in `work.sh` pass `SPRINTBIAS_FIX_FOUND_BY=agent` as a call prefix.
- `test-promote-break.sh` asserts a polish-filed fix carries `**Found by**: agent`; `test-promote.sh` asserts a `--reject` fix carries `**Found by**: person` and runs the guide's two greps on its fixture board (agent fix counted caught only, person fix and an unfielded legacy fix counted escaped).
- `help/ship.md` ## Reject and a CHANGELOG `### Changed` bullet name the new field.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every fix task now records who found the defect (`**Found by**: agent` from polish and work's checks, `person` otherwise), and the field-trial greps are tested against it.

Tests run: `bash docs/tests/test-promote-break.sh` (51/51), `bash docs/tests/test-promote.sh` (281/281), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-plan-board.sh` (neighbor: also files fix tasks; 176/176).

New tests guard:
- test-promote-break.sh "…found by an agent" (both): a polish finding, on a member or plan-level, counted as an escaped defect.
- test-promote.sh "a --reject fix carries **Found by**: person": a person's reject counted as agent-caught.
- test-promote.sh "field-trial caught/escaped count": the guide's own grep lines (read from field-trial.md) miscount agent, person, unfielded legacy and `Fixes: none` fix tasks.

### Decided
- Decided: fixed cut the sprintbias_file_fix_task comment in lib.sh to 3 lines, because test-policy limits lib.sh comment blocks to 1-3 lines and the new **Found by** line made it 4
- Consequence: fix tasks gain a `**Found by**: agent | person` header line, was none, because the field trial needs a greppable source that tells caught defects from escaped ones and **Fixes** alone cannot.
- Decided: `sprintbias_file_fix_task` writes the field from `SPRINTBIAS_FIX_FOUND_BY` (default `person`), set as a call prefix at both `_sb_polish_file` calls and work.sh's failed-checks call, as the Notes say.
- Decided: the field-trial test runs the guide's own grep lines, picked by their `# caught` / `# escaped` comments, because that keeps the guide and the test from drifting apart.

### Edges found
- Fixture: a plan-level agent fix (`**Fixes**: none`) is counted caught and skipped by the escaped grep.
- Fixture: a legacy fix task with no **Found by** line counts as escaped.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/ship.md
- docs/tests/test-promote-break.sh
- docs/tests/test-promote.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-promote-break.sh && bash docs/tests/test-promote.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
