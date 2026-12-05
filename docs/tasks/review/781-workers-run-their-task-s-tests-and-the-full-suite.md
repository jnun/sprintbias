# Task 781: Workers run their task's Tests and the full suite runs at plan close and release

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof.sh, docs/tests/test-policy.sh, docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

A worker runs its task's Tests and often many related tests as well, again and again. In #694 that cost about half an hour. The full suite already runs once at plan close and before a release. Tests should run only when they answer a question.

## Done when (automated)

- [x] The worker's test rule (`sprintbias_proof_rule` in `docs/sprintbias/lib.sh`) tells the worker, in positive words, to run the task's **Tests** until they pass and leave the full suite to plan close; a fixture work prompt carries that line and still names no `run-all.sh`. `bash docs/tests/test-policy.sh`
- [x] The worker's test rule stays within its word cap and its policy line, and the work prompt stays under its word ceiling. `bash docs/tests/test-policy.sh`
- [x] `docs/sprintbias/guides/test.md` ## Proving work states when each level runs: a task's **Tests** while it is built, the full suite at plan close and before a release. `bash docs/tests/test-proof.sh`
- [x] Tests that pin the old wording (`test-proof.sh`, `test-policy.sh`, `test-crew.sh`) read the new wording and pass. `bash docs/tests/test-crew.sh`

## Signoff (human)

## Notes

- Decided: plan close catches what a task's Tests miss, because polish already runs the full suite and fixes what breaks.
- Decided: the rule names the task's **Tests** as the worker's set, and replaces "targeted tests for the files you changed" with it, because an open-ended "related tests" is what invited the repeated runs in #694; a worker may still run one neighbor script when it answers a question about code it changed.
- Decided: a task in no plan still runs the full suite when its Done when names it, because no plan close follows to catch it (the existing #631 rule stays).
- Decided: "before a release" stays general words in test.md, naming no release script, because test.md ships to users' projects.
- Decided: `docs/guides/running-tests.md` ("After a code change an agent runs tiers 0 and 1") is brought in step to tier 0 plus the task's Tests, because `CONTRIBUTING.md` already says a task's worker leaves the full suite to plan close.

## References

docs/sprintbias/lib.sh (sprintbias_proof_rule)
docs/sprintbias/guides/test.md
docs/guides/running-tests.md
docs/tests/test-proof.sh
docs/tests/test-policy.sh
docs/tests/test-crew.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/guides/test.md, docs/guides/running-tests.md, docs/tests/test-proof.sh, docs/tests/test-policy.sh, docs/tests/test-crew.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/polish-lib.sh

**Sources:** `docs/guides/running-tests.md` (the test ladder, who runs which tier), `CONTRIBUTING.md` (change steps; a task's worker leaves the full suite to plan close), `DOCUMENTATION.md` (product manual: lands, proof line, polish runs the full suite)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (when each test level runs); `docs/sprintbias/guides/doc-style.md` (wording of the guide line); root `CLAUDE.md` → Guiding principles 4 (instruct positively) for the rule text; `CONTRIBUTING.md` → Making a change step 3 (prompt fragment keeps its output contract and policy line, `test-policy.sh` word cap)
**Terms:**
- **lands** — moves to `review/` with a proof line, `**Proof**: YYYY-MM-DD · <targeted test commands> · pass`, which `./sprint.sh proof <id>` writes.
**Conflicts:**
- `docs/guides/running-tests.md` says "After a code change an agent runs tiers 0 and 1", while `CONTRIBUTING.md` and this task leave tier 1 to plan close → running-tests.md is updated in this change to tier 0 plus the task's Tests.
- The task named `test-work-landing.sh` and `test-docs.sh` as proof, but neither reads the worker rule or test.md → Done when names `test-policy.sh`, `test-proof.sh` and `test-crew.sh`, which pin that text.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/guides/test.md` ## Proving work already says "the full suite runs once, at plan close" (pinned by `test-proof.sh` and `test-crew.sh`), but not "before a release", and it sends the worker to "the targeted tests for the files you changed" rather than the task's **Tests**.
- `sprintbias_proof_rule` (`docs/sprintbias/lib.sh`) covers only the case of a Done when line naming the full suite ("run the task's **Tests** and targeted tests"); it has no general rule that the worker's set is the task's **Tests** and the full suite waits for plan close.
- `CONTRIBUTING.md` step 2 already says a task's worker leaves the full suite to plan close; polish (`polish-lib.sh`) already runs the full suite at plan close.

### Remaining work
- One positive line in `sprintbias_proof_rule`: run the task's **Tests** until they pass; the full suite runs at plan close.
- test.md ## Proving work: a task's **Tests** while it is built, the full suite at plan close and before a release.
- running-tests.md agent tier line brought in step.
- Update the pinned phrases in `test-proof.sh`, `test-policy.sh`, `test-crew.sh`; keep the proof rule under its `test-policy.sh` cap.
- One `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The worker's test rule and test.md now name the task's **Tests** as the worker's set, with the full suite at plan close (and, in test.md, before a release); running-tests.md matches. Tests run: `bash docs/tests/test-policy.sh` (246 passed), `bash docs/tests/test-proof.sh` (407 passed), `bash docs/tests/test-crew.sh`.

### Decided
- Decided: fixed CONTRIBUTING.md step 2 now says run the task's **Tests** until they pass, a neighbor only when it answers a question about changed code, and running-tests.md points at test.md ## Proving work (with "before a release"), because CONTRIBUTING still said "the task's Tests and their neighbors" and running-tests.md cited a DOCUMENTATION.md rule that DOCUMENTATION.md does not hold
- Decided: the rule line reads "Run the task's **Tests** until they pass; the full suite runs at plan close (ship plan:N), which meets a Done when line naming it. In no plan, run it.", because it replaces the old full-suite line word for word in size (29 words against 30) and the work prompt had 8 words of headroom under its 1155 ceiling.
- Decided: the one-neighbor-script allowance lives in test.md, not the prompt, because the prompt points at test.md and its word budget is spent.
- Decided: test-policy.sh caps the proof rule at 181 words, its size before this change, because the Done when asks for a word cap and none existed for this fragment.
- Decided: the proof command's `"<targeted test command>"` placeholder stays, because it names the command's argument shape, pinned by test-proof.sh and test-crew.sh, and changing it is outside this task.

### Edges found
- Neighbors: running-tests.md's opening line also said "targeted tests per task"; brought in step with the tier line.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/guides/test.md
- docs/guides/running-tests.md
- docs/tests/test-policy.sh
- docs/tests/test-proof.sh
- docs/tests/test-crew.sh
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-policy.sh · pass

**Breaker**: 14 cases tried · polish


**Polished**: 2026-12-05 · 6 fixed · 0 filed
