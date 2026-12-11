# Task 866: The chat conversation's baseline offer creates the policy audit task filled in, as profile's does

**Feature**: none
**Created**: 2026-12-11
**Plan**: 65
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

When a chat conversation adds a project's first `## Policy` section, `docs/sprintbias/ai/conversation.md` (## A correction that holds for good) offers the baseline audit as a bare `./sprint.sh newtask "Audit the code against our policy docs"`. The task it files is the empty template, so the person gets a stub the readiness check bounces. `profile` files the same task filled in, because its prompt carries the body from `sprintbias_baseline_body` in `profile.sh`. Both offers should produce the same filled task from one source.

## Done when (automated)

- [x] `./sprint.sh newtask "Audit the code against our policy docs"` writes the task with the baseline body filled in: ## Problem names the adopted and pointed layers the map records (`none` when it records none), and ## Done when (automated) names the `audit.md` ## Baseline and ## Standards routines, the dated report and `./sprint.sh profile check`; the filed task passes `sprintbias_done_when_testable` (`bash docs/tests/test-policy.sh`).
- [x] Any other newtask title still gets the plain template, and the baseline title in a project with no map files the body with both layer lists reading `none` (`bash docs/tests/test-policy.sh`).
- [x] The conversation.md offer and the profile prompt's offer both run that one newtask; the profile prompt no longer carries the body or the replace-the-body instructions, and still offers once under the same conditions (`bash docs/tests/test-profile.sh`, `bash docs/tests/test-policy.sh`).
- [x] The body text lives in one function, called by both `create-task.sh` and `profile.sh` (`bash docs/tests/test-commands.sh`).

## Signoff (human)

## Notes

- Decided: `newtask` fills the body when the title is exactly `$SPRINTBIAS_BASELINE_TITLE`, because the newtask command is the one step both offers already share; conversation.md stays a static file with no layer data, and the profile prompt drops its body, which saves context.
- Decided: `sprintbias_standards_layers` and `sprintbias_baseline_body` move out of `profile.sh` into a new sourced `docs/sprintbias/scripts/baseline-lib.sh`, because `create-task.sh` needs them and lib.sh is at its cap (#874). A new file under `docs/sprintbias/` ships automatically.
- Decided: the body reads the map at newtask time, so layers adopted earlier in the same profile session are already listed, and profile's "add each layer adopted in this session" line goes away.
- Decided: the profile prompt keeps its one-time offer conditions (`sprintbias_baseline_offer`) and its Write-rule widening; the offer text reduces to "run the newtask; it files the task filled in."
- Edge: the body heredoc holds apostrophes (`team's`, `project's`); keep it out of a `case` and run touched scripts under `/bin/bash` (project.md ## Known edges, Bash 3.2).
- Move Tests 24–25 of `test-profile.sh` that read the body from the prompt to read it from the task file newtask creates in the fixture.

## References

- docs/sprintbias/ai/conversation.md
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/scripts/create-task.sh
- docs/sprintbias/guides/audit.md
- docs/tasks/review/856-profile-records-every-stack-layer-and-offers-a-rea.md
- docs/tests/test-policy.sh
- docs/tests/test-profile.sh

## Grounding

**Touching:** docs/sprintbias/scripts/create-task.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/scripts/baseline-lib.sh, docs/sprintbias/ai/conversation.md, docs/tests/test-policy.sh, docs/tests/test-profile.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/tasks/.TEMPLATE-task.md
**Sources:** `docs/sprintbias/guides/audit.md` (## Baseline and ## Standards: what the baseline task does), `docs/sprintbias/ai/conversation.md` (chat's shared method and its offer), `docs/project.md` (## Sources of truth layer lines the body lists)
**Standards:** `docs/sprintbias/guides/audit.md` → ## Baseline, the task's title and done shape; `CLAUDE.md` → Guiding principles 2, one source and less prompt context.
**Terms:**
- None.
**Conflicts:**
- `test-policy.sh` asserts conversation.md offers the bare newtask line exactly once → the line stays; newtask now fills it, so the test holds.
- `test-profile.sh` Tests 24–25 read the body from the profile prompt → they move to read the created task file, per the Decided line above.

## Questions

**Status: READY**

### Already complete
- `sprintbias_baseline_body` and `sprintbias_baseline_offer` in `profile.sh` file the task filled in from profile (task 856); `test-profile.sh` Tests 24–25 cover it.
- `SPRINTBIAS_BASELINE_TITLE` is defined once in `lib.sh`.
- conversation.md offers the bare newtask once on the first `## Policy`; `create-task.sh` copies only the template, so the chat path files an empty task.

### Remaining work
- Move the two functions into `baseline-lib.sh`; have `create-task.sh` write the body for the baseline title.
- Slim the profile offer to the shared newtask; move its tests to the created file.
- Add `test-policy.sh` cases: baseline title filled (with and without a map), other titles plain.
- One `### Fixed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `./sprint.sh newtask "Audit the code against our policy docs"` now writes the baseline body from the map, so the chat and profile offers file the same filled task from one function in `baseline-lib.sh`.

Tests run: `bash docs/tests/test-policy.sh` (300 passed), `bash docs/tests/test-profile.sh` (324 passed), `bash docs/tests/test-commands.sh` (all surfaced), plus the fixtures that copy single scripts: `test-create.sh` (134), `test-doc-followups.sh` (22), `test-crew.sh` (464).

### Files changed
docs/sprintbias/scripts/baseline-lib.sh
docs/sprintbias/scripts/create-task.sh
docs/sprintbias/scripts/profile.sh
docs/tests/test-policy.sh
docs/tests/test-profile.sh
docs/tests/test-create.sh
docs/tests/test-doc-followups.sh
docs/tests/test-crew.sh
CHANGELOG.md

### Decided
- Decided: fixed newtask now files the filled baseline task when the title arrives as audit.md quotes it ("Audit the code against our policy docs." with its closing period), in another case, or with stray spacing, and writes it under the one exact title, because those forms filed the empty template stub #866 set out to remove, and profile's one-time offer (exact title match) then offered the baseline again
- Decided: `sprintbias_baseline_fill` swaps each body section into the template's section of the same heading, keeping the template's order (Problem, Done when, Signoff, Notes, References), because the filed task then reads like every other task.
- Decided: the profile prompt drops the Write-rule widening too (the Notes kept it), because the session now only runs newtask and writes no task file itself; the widening would grant a write nothing needs.
- Decided: profile.sh sources `baseline-lib.sh` for `sprintbias_standards_layers` (its offer condition) and no longer calls `sprintbias_baseline_body`; the body has one caller, `create-task.sh`, which both offers reach, because the prompt carrying no body is the context saving the task asked for.
- Decided: conversation.md stays as written, because its bare newtask line now files the filled task.
- Decided: test fixtures that copy `create-task.sh` or `profile.sh` alone now copy `baseline-lib.sh` beside them, because both scripts source it.

### Edges found
- Fixture: a baseline task created by a test suppresses the next profile offer; the test helper removes it after reading.
- Locale: a curly `team’s` line under `LC_ALL=C` still names the layer in the filed task (test-profile Test 24).
- No map: both layer lists read `none` (test-policy).

**Proof**: 2026-12-11 · bash docs/tests/test-policy.sh && bash docs/tests/test-profile.sh && bash docs/tests/test-commands.sh · pass

## Test log
- `bash docs/tests/test-profile.sh`: "CRLF map, pointed layer only: offer prints" failed because the task `_newtask` created stayed in backlog/; the helper now removes it.
- `bash docs/tests/test-create.sh`: aborted at "happy path" because its fixture lacked `baseline-lib.sh`; setup copies it now.

**Breaker**: 18 cases tried · polish

**Polished**: 2026-12-11 · 4 fixed · 0 filed
