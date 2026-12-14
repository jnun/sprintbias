# Task 919: Worker test scope stays on the task's own changed code

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: 920
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh, bash docs/tests/test-plan-think-report.sh
**Refined**: 0
**Reworked**: 0

## Problem

Workers spend hours on tasks that used to take minutes, because the instructions
widen every task. The test guide tells a worker to "fix each known bug in any code
the change reaches, this task's or not, as deep as a solid result needs", and
## Edge cases asks every task to test round trips, re-runs, empty/one/many/malformed
input and neighbors. `plan think` lens 4 asks for a test on every failure path, so
Done when lists grow before work starts. Each task should prove its own change and
file the rest.

## Done when (automated)

- [x] `docs/sprintbias/guides/test.md` ## Test loop says: fix each bug in the code this task changed; file each bug found elsewhere with `./sprint.sh newtask "<the defect>"` (adding `--fixes N` when task N's work caused it) and keep going. The "this task's or not, as deep as" line is gone, and `test-policy.sh` checks the new line once in `test.md` and never in a prompt (its `MARKERS` list and count line move to the new text); `bash docs/tests/test-policy.sh`.
- [x] `test.md` ## Edge cases says to test the classes the task's Done when names, and the class its example stands for; the general class list becomes guidance for writing a Done when (plan think and the readiness check), not a worker checklist; `bash docs/tests/test-policy.sh`.
- [x] The work prompt's test-loop lines in `lib.sh` match the narrowed guide and keep their `sprintbias_policy` line; `bash docs/tests/test-policy.sh`.
- [x] `plan think` lens 4 asks for a test on each failure path the member's own change can cause, sends a failure path that spans members to the **Tests** of the member that completes the flow, and leaves one only the whole suite can show to the plan's test task, which runs the full suite last (#918). `test-plan-think-report.sh` checks the captured prompt (`PROMPT`) for the member-scoped wording; `bash docs/tests/test-plan-think-report.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Decided: the scope cap applies to the worker only. The breaker keeps its wider attack, and the plan's test task (#918) runs every member's tests and the full suite once every member lands.
- Decided: a bug found outside the change is filed, never fixed in place, so the task lands on time and the fix runs as its own task (fix, don't file is for task-local slips).
- Decided: depends on #920, because both edit the test-loop rule (`sprintbias_proof_rule` in `lib.sh`) and `test.md` ## Test loop, and same-file work runs in sequence.
- Decided: a bug outside the change is filed with `--fixes N` only when task N's work caused it, else as a plain `newtask` (the harness prompt's existing `--from-plan <its Plan>` line), because `create-task.sh` --fixes links a fix to the task whose work it repairs, and most outside bugs have no such task.
- Decided: `test.md` ## Edge cases keeps its class list (round trips, again and after, empty/one/many/malformed, neighbors) under a lead line that names it as guidance for writing a Done when and for the breaker's attack, because `sprintbias_break_attack` in `lib.sh` and the readiness check in `gate-lib.sh` both read those classes from there; only the worker's duty narrows to the classes its Done when names.
- Decided: the breaker's "A defect in a neighboring code path is fixed too, as deep as a solid result needs" line in `sprintbias_break_rule` stays, because the breaker keeps its wider attack (first Decided above); #911 reshapes the breaker.
- Decided: lens 4 may name the plan's test task before #918 builds it, because it is prompt wording only and this plan lands #918 in the same run; no dependency on #918 is added, following the plan's order (#919 before #918).
- Decided: no new test script; `test-policy.sh` and `test-plan-think-report.sh` are extended (plan 71 rule, person's call, 2026-12-13).

## References

docs/sprintbias/guides/test.md (## Test loop, ## Edge cases)
docs/sprintbias/guides/build.md
docs/sprintbias/lib.sh (work prompt test loop)
docs/sprintbias/scripts/plan-think.sh (lens 4: more antifragile)
docs/sprintbias/guides/doc-style.md (## Instructions)
docs/sprintbias/scripts/gate-lib.sh (readiness check reads test.md ## Edge cases)
docs/sprintbias/scripts/create-task.sh (--fixes)
docs/tests/test-policy.sh (MARKERS, test.md counts)
docs/tests/test-plan-think-report.sh (PROMPT capture)

## Grounding

**Touching:** docs/sprintbias/guides/test.md, docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-think.sh, docs/tests/test-policy.sh, docs/tests/test-plan-think-report.sh, docs/tests/test-proof.sh, docs/tests/test-edge-cases.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/create-task.sh
**Sources:** `docs/guides/running-tests.md` (tests ladder and policy), `DOCUMENTATION.md` (product manual), `CONTRIBUTING.md` (change steps: prompt fragments carry a `sprintbias_policy` line, judgment lives once in the phase guide)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the rewritten test.md lines, prompt lines and lens 4.
**Terms:**
- None.
**Conflicts:**
- `test-policy.sh` asserts "this task's or not" appears once in `test.md` and lists it in `MARKERS` → the work replaces both with the new Test loop line, so the guard keeps its meaning.
- `sprintbias_break_attack` (`lib.sh`) and the readiness check (`gate-lib.sh`) read the classes in `test.md` ## Edge cases → the class list stays there as guidance; only the worker's duty narrows.
- #920 edits the same `sprintbias_proof_rule` and `test.md` ## Test loop → this task waits on #920 (**Depends on**) and builds on its text.
- #911 and #921 later edit `test.md` ## Edge cases and `plan-think.sh` → they run after this task in plan order; work holds them apart by Touching.
- `test-proof.sh` and `test-edge-cases.sh` also pin the old Test loop and Edge cases wording → their pins move to the new lines, so each guard keeps its meaning.


## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `test.md` ## Test loop still says "Fix each known bug in any code the change reaches, this task's or not, as deep as a solid result needs".
- `test.md` ## Edge cases still opens "Test each case the task names, and the class its example stands for, then the classes below", making the class list a worker checklist.
- `sprintbias_proof_rule` in `lib.sh` points workers at "test.md ## Test loop and ## Edge cases" with no scope line.
- `plan-think.sh` lens 4 asks that "a test covers that path" for every way it can fail, with no member scope.

### Remaining work
- Rewrite the ## Test loop bug line in `test.md`: fix bugs in this task's changed code; file the rest and keep going.
- Rewrite the ## Edge cases lead in `test.md`: the worker tests the classes its Done when names and the class its example stands for; the list below guides writing a Done when and the breaker's attack.
- Bring `sprintbias_proof_rule` (both forms) in step, keeping `sprintbias_policy test`.
- Rewrite lens 4 in `plan-think.sh`: own-change failure paths in the member's Done when, cross-member paths in the completing member's **Tests**, suite-only paths to the plan's test task (#918).
- Update `test-policy.sh` (MARKERS, count line, new-line check) and add a lens 4 `has` on `PROMPT` in `test-plan-think-report.sh`; add a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A worker now fixes bugs only in the code its task changed and files the rest, tests the edge-case classes its Done when names, and plan think scopes lens 4's failure-path tests to each member's own change. Tests run: `bash docs/tests/test-policy.sh` (pass), `bash docs/tests/test-plan-think-report.sh` (pass), plus `bash docs/tests/test-proof.sh` and `bash docs/tests/test-edge-cases.sh` (pass; both pin the test.md lines this task rewrote).

### Decided
- Decided: the test.md ## Test loop bug line reads "Fix each bug in the code this task changed; file each bug found elsewhere with `./sprint.sh newtask "<the defect>"` (adding `--fixes N` when task N's work caused it) and keep going.", keeping the crew-lane owner sentence after it, because the Done when sets that wording and the person approved test.md edits for this task (2026-12-13).
- Decided: test.md ## Edge cases opens "Test each class the task's Done when names, and the class its example stands for.", then a lead line naming the class list as guidance for writing a Done when (plan think and the readiness check) and the breaker's attack, because `sprintbias_break_attack` and the readiness check still read the classes there.
- Decided: the ## Test loop wait line is replaced with #920's Doc follow-up text ("Wait on every command you start before the session ends: … stops every job it started."), and `test-policy.sh`'s pin moves to it, because the person approved applying that follow-up in this task (2026-12-13).
- Decided: the work prompt carries the scope as "on the code this task changes" in the header of both `sprintbias_proof_rule` forms, pointing at test.md for the judgment, because a prompt names the steps and points at the guide (task 570); its `A new problem: ./sprint.sh newtask` line already files outside bugs.
- Decided: the `test-policy.sh` marker is "file each bug found elsewhere", checked once in test.md and absent from every prompt render, because it is the new line's distinctive phrase.
- Decided: the breaker's "in any code the change reaches" line in `help/work.md` stays, because the breaker keeps its wider attack (## Notes).

### Edges found
- Neighbors: `test-proof.sh` and `test-edge-cases.sh` pinned the old test.md wording; their pins now name the new lines.

### Files changed
- docs/sprintbias/guides/test.md
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/tests/test-policy.sh
- docs/tests/test-plan-think-report.sh
- docs/tests/test-proof.sh
- docs/tests/test-edge-cases.sh
- CHANGELOG.md

**Proof**: 2026-12-13 · bash docs/tests/test-policy.sh; bash docs/tests/test-plan-think-report.sh · pass
