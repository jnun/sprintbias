# Task 732: plan check and status say in review, not landed, in the Standing column

**Feature**: none
**Created**: 2026-11-29
**Plan**: 61
**From plan**: 48
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-plan-board.sh docs/tests/test-plan-lifecycle.sh docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

#716 made "in review" the word for a proven task in review/, but `./sprint.sh plan check <id>` still prints `landed` in its Standing column. The row comes from the else branch of the member table in `plan-check.sh` `report_plan`, which prints the internal standing value (`sprintbias_member_standing` in lib.sh) with its dash turned to a space. The Counts line above it already says `in review`, so a person reads two words for one state.

## Done when (automated)

- [x] `./sprint.sh plan check <id>` prints `in review` in the Standing column for a member in review/ with a proof line, and `in review, unproven` (`SPRINTBIAS_UNPROVEN_LABEL`) for one without; the golden `docs/tests/fixtures/plan-board/clean.golden` reads `in review` on each row that read `landed` (#50, #60, #80, #81, #140) and nothing else changes: `bash docs/tests/test-plan-board.sh`
- [x] The internal standing value stays `landed`, so `ship.sh`, `status-task.sh` and the counts behave as before: `bash docs/tests/test-plan-lifecycle.sh` and `bash docs/tests/test-promote.sh`
- [x] No printed `landed` reaches people: `bash docs/tests/test-no-stale-refs.sh`

## Signoff (human)

None — a test proves every outcome.

## Notes

- Decided: only the printed label changes; the internal value `landed` keeps its name, because ship.sh, status-task.sh, sprintbias_plan_counts and test-plan-lifecycle.sh compare against it, and renaming it buys people nothing.
- Decided: the unproven row prints `SPRINTBIAS_UNPROVEN_LABEL` too, because the Counts line and the ⚠ flag already use that label and the column should read the same word.
- Decided: `status` needs no change, because `status <id>` already prints "in review with proof" in its Result line and the bare status board prints no Standing word (the golden's `=== status` block holds no `landed`).
- Rewrite the golden with `UPDATE_GOLDEN=1 bash docs/tests/test-plan-board.sh`, then diff it: only the five Standing cells change.
- Log one `### Changed` bullet under `## Unreleased` in CHANGELOG.md.

## References

- docs/sprintbias/scripts/plan-check.sh (`report_plan`, per-member table)
- docs/sprintbias/lib.sh (`sprintbias_member_standing`, `SPRINTBIAS_UNPROVEN_LABEL`)
- DOCUMENTATION.md (word list: **in review**)
- docs/tests/test-plan-board.sh, docs/tests/fixtures/plan-board/clean.golden

## Grounding

**Touching:** docs/sprintbias/scripts/plan-check.sh, docs/tests/fixtures/plan-board/clean.golden, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/test-plan-board.sh
**Sources:** `DOCUMENTATION.md` (product manual; its word list defines in review), `docs/guides/running-tests.md` (how we prove work), `CONTRIBUTING.md` (change steps, changelog)
**Standards:** `DOCUMENTATION.md` → word list (**in review**), the word the column prints; `docs/sprintbias/lib.sh` `SPRINTBIAS_UNPROVEN_LABEL` for the unproven case.
**Terms:**
- **in review** — in `review/` with a proof line; its dependents may start. Without one it is *in review, unproven* and releases nothing.
**Conflicts:**
- The plan check Standing column prints `landed` against the manual's word **in review** → the column prints the manual's word.
- The old Done when asked for `bash docs/tests/run-all.sh` against CONTRIBUTING.md, which leaves the full suite to plan close → Done when names the targeted scripts.

## Questions

**Status: READY**

### Already complete
- The Counts line in `plan-check.sh` `report_plan` already says `in review` and the ⚠ flag uses `SPRINTBIAS_UNPROVEN_LABEL`.
- `status-task.sh` Result already says "in review with proof"; bare `status` prints no standing word.
- The Standing column still prints `landed` (the `${4/-/ }` else branch) and `unproven`; the golden holds five `landed` rows.

### Remaining work
- Map `landed` → `in review` and `unproven` → `$SPRINTBIAS_UNPROVEN_LABEL` in the member-table print in `plan-check.sh`; leave the internal value alone.
- Rewrite and diff `clean.golden`; run `test-plan-board.sh`, `test-plan-lifecycle.sh`, `test-promote.sh`, `test-no-stale-refs.sh`.
- Add the CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `plan check` prints `in review` (and `in review, unproven`) in its Standing column in place of `landed` and `unproven`; the internal standing value is unchanged.

Tests run: `bash docs/tests/test-plan-board.sh` (176 passed), `bash docs/tests/test-plan-lifecycle.sh` (273 passed), `bash docs/tests/test-promote.sh` (290 passed), `bash docs/tests/test-no-stale-refs.sh` (37 passed). The golden `clean.golden` guards the printed words; its diff changed the five `landed` rows and the one `unproven` row (#150) and nothing else.

### Decided
- Decided: the member table maps `landed` and `unproven` to their printed words in two `elif` branches beside the other label branches, because the internal value stays `landed` for ship.sh, status-task.sh and the counts.
- Consequence: the plan check Standing column reads **in review** / **in review, unproven**, was `landed` / `unproven`, because the manual's word list defines **in review** and the Counts line already used it.

### Edges found
- label: the unproven row (#150 in the golden) also changed, to `in review, unproven`, as the Notes decided.

### Files changed
- docs/sprintbias/scripts/plan-check.sh
- docs/tests/fixtures/plan-board/clean.golden
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-plan-board.sh && bash docs/tests/test-plan-lifecycle.sh && bash docs/tests/test-no-stale-refs.sh · pass
