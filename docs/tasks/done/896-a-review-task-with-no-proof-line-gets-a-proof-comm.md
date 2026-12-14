# Task 896: A review/ task with no Proof line gets a proof command, never work

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-status-feedback.sh
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

Tasks built before Proof lines existed sit in review/ with no Proof line, and `plan check` blocks their plan ("in review/ with no proof") and suggests `./sprint.sh work <id>`, which reruns an agent on finished work. A person in a client project proved #130 by hand instead, writing the commands from its Done when. The suggestion should be the proof command itself.

## Done when (automated)

- [x] For a review/ task with no Proof line whose **Tests** names checks, `plan check <N>` (its Needs you line and its `Next:`) and `status <id>` (its cause line and its `Next:`) suggest `./sprint.sh proof <id>`; neither suggests `work <id>` for a review/ task. `bash docs/tests/test-status-feedback.sh`
- [x] With **Tests** none, the suggestion is `./sprint.sh proof <id> "<cmd>" …`, one quoted command per backticked test on its Done when lines (each run as `sprintbias_test_cmd` builds it, duplicates dropped). `bash docs/tests/test-status-feedback.sh`
- [x] With **Tests** none and no backticked test on its Done when lines, the suggestion is `./sprint.sh proof <id> "<cmd>"`, the placeholder the person fills. `bash docs/tests/test-status-feedback.sh`

## Signoff (human)

## Notes

- Decided: no one-time upgrade report; the suggestion appears where the hold is read (plan check, status), because that is where the person meets it.
- Decided: one lib.sh helper (`sprintbias_proof_cmd ID`) builds the suggestion; `sprintbias_cause_cmd` gives it for the `unproven` cause, and plan-check.sh's unproven fallback (the "re-running it adds the proof line" branch) uses it too, because one builder keeps plan check and status <id> in step.
- Decided: with **Tests** naming checks the suggestion is bare `proof <id>`, because proof.sh already runs the task's **Tests** when given no command.
- Decided: the placeholder is `"<cmd>"`, because work's unproven recap and proof.sh's own usage message already print that spelling.
- Decided: a Done when backtick counts as a test when `sprintbias_tests_entries` reads it as a check, because that is the parser ship and proof already use; other spans (`./sprint.sh …`, file names) are skipped.
- Decided: the checks live in `docs/tests/test-status-feedback.sh`, not `test-proof-route.sh`, because that script already asserts plan check's and status <id>'s `Next:` for an unproven member ("unproven: work <id>", "review unproven: work N") and those lines change here; test-proof-route.sh covers the exec router.

## References

docs/sprintbias/lib.sh (`sprintbias_cause_cmd`, `sprintbias_cause_label`, `sprintbias_tests_entries`, `sprintbias_test_cmd`, `sprintbias_done_when`)
docs/sprintbias/scripts/plan-check.sh (the unproven fallback in the Result block)
docs/sprintbias/scripts/status-task.sh (prints `sprintbias_cause_cmd` for the cause)
docs/sprintbias/scripts/proof.sh (no command → the **Tests** checks)
docs/sprintbias/scripts/work.sh (`_report_unproven`, the existing recap spelling)
docs/tests/test-status-feedback.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/tests/test-status-feedback.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/status-task.sh, docs/sprintbias/scripts/proof.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; `proof` usage `<id> ["<cmd>" …]`), `DOCUMENTATION.md` (the manual's "in review, unproven" state), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (one check per case: Tests set, Tests none with backticks, Tests none without); None other — no design calls beyond the Decided lines.
**Terms:**
- None.
**Conflicts:**
- The task named `docs/tests/test-proof-route.sh` as its test; that script covers the exec router, while `test-status-feedback.sh` asserts the `work` suggestion this task replaces → the checks go in test-status-feedback.sh and **Tests** names it.
- The original Done when spelled the placeholder `"<test command>"`; work's recap and proof.sh print `"<cmd>"` → the work uses `"<cmd>"`.

## Questions

**Status: READY**

### Already complete
- `sprintbias_plan_causes` (lib.sh) already records the `unproven` cause, and `sprintbias_cause_label` reads it as "in review/ with no proof".
- `sprintbias_cause_cmd` has no `unproven` case: its default prints `work <id>`, which plan-check.sh (Needs you and `Next:`) and status-task.sh (cause line and `Next:`) print.
- plan-check.sh's Result fallback for `UNPROVEN_IDS` says "re-running it adds the proof line" and sets `_next="work $_first"`.
- work.sh `_report_unproven` already prints `./sprint.sh proof <id>` (or with `"<cmd>"`) after a queue; it stays as is.
- proof.sh with no command runs the task's **Tests** checks.
- test-status-feedback.sh asserts `Next: ./sprint.sh work 51` and `Next: ./sprint.sh work 8` for unproven members; both flip to proof.

### Remaining work
- Add `sprintbias_proof_cmd ID` to lib.sh: `proof <id>` when **Tests** names a check; else `proof <id> "<cmd>" …` from Done when backticks read by `sprintbias_tests_entries` and built by `sprintbias_test_cmd`; else `proof <id> "<cmd>"`. Keep it in bash (Known edges: Performance, Bash 3.2).
- Add the `unproven)` case to `sprintbias_cause_cmd`; point plan-check.sh's unproven fallback line and `_next` at the helper.
- In test-status-feedback.sh: flip the two `work` assertions to proof, and add the Tests-none-with-backticks and Tests-none-without cases for plan check and status <id>.
- One `### Changed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A review/ task with no Proof line now gets `./sprint.sh proof <id>` (bare, with its Done when tests, or with the `"<cmd>"` placeholder) from `plan check` and `status <id>` in place of `work <id>`.

Tests run: `bash docs/tests/test-status-feedback.sh` (181 pass), `bash docs/tests/test-commands.sh`; neighbors `test-plan-lifecycle.sh` and `test-plan-board.sh` (they read the unproven cause) stay green.

### Decided
- Decided: fixed refreshed the plan-board golden so #150 (review/, no Proof line, Tests none) reads `→ ./sprint.sh proof 150 "<cmd>"` and `Next: ./sprint.sh proof 150 "<cmd>"`, because the golden still carried the old `work 150` suggestion that #896 replaced on purpose
- Decided: `sprintbias_proof_cmd ID` (lib.sh) builds the suggestion; `sprintbias_cause_cmd unproven` returns it and plan-check.sh's unproven fallback uses it, with its line now "proof runs its tests and writes the proof line", because one builder keeps plan check and status <id> in step.
- Decided: a Done when backtick counts as a test only when `sprintbias_tests_entries` reads a check whose path sits under a test root (`sprintbias_test_in_root`), because the bare parser also reads a doc path like `docs/project.md` as a check, and proof.sh applies the same root guard to **Tests**.
- Decided: a whole-suite backtick (`sprintbias_is_suite`) is left out beside a targeted one and kept when it is the only test, because #889 made proof treat **Tests** that way.
- Decided: `"`, `\` and `$` inside a built command are backslash-escaped in the quoted suggestion, because the person pastes it into a shell and it must run as written.
- Decided: work.sh's `_report_unproven` stays as is (it already prints `proof <id>`), because it runs once per queue and its dry-run check gives the same answer.

### Edges found
- Policy: the `sprintbias_proof_cmd` comment ran 4 lines against test-policy.sh's 1-3 line comment contract; trimmed to 3 at plan 67's cross-check.
- Round trips: a Done when backtick spelled `./docs/tests/a.sh --only x` and `bash docs/tests/a.sh --only x` build the same command and appear once.
- Neighbors: `./sprint.sh status` and `docs/project.md` backticks are skipped, not offered as tests.
- Empty: Tests none and no Done when test gives the `"<cmd>"` placeholder; a missing task file gives it too.
- Bash 3.2: the helper gives the same output under /bin/bash 3.2 and bash 5.

### Tests added
- test-status-feedback.sh, plan check: unproven member with no Tests (#51), with Tests (#52), with Done when tests (#53), each guarding the reported case of `plan check` suggesting `work <id>` on finished work (a person proved #130 by hand).
- test-status-feedback.sh, status <id>: #8 (Tests set), #17 (Done when test), #18 (placeholder), guarding the same suggestion on `status <id>`.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/tests/test-status-feedback.sh
- CHANGELOG.md

**Proof**: 2026-12-13 · bash docs/tests/test-status-feedback.sh && bash docs/tests/test-policy.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
