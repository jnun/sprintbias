# Task 778: Every test that fakes the AI uses one shared stub

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Dependents**: 737, 756, 774, 785
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-ai-stub.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

Many test scripts fake the AI with their own copy of a stub. When the worker's output changed in #694, the worker edited about ten stub copies one by one. That took most of its hour. One shared stub turns a contract change into a one-file edit.

## Done when (automated)

- [x] One shared stub in `docs/tests/lib-work-stub.sh` plays every AI step a test fakes (gate, worker, breaker, polish lane, done check), each behavior picked by a `STUB_*` variable; `lib-work-pipeline.sh` and every test that wrote its own step stub use it. `bash docs/tests/test-ai-stub.sh`
- [x] A test can load the stub without building the parallel-pool board, so tests with their own sandbox reuse it. `bash docs/tests/test-ai-stub.sh`
- [x] Every session result line (`"type":"result"`) under `docs/tests/` comes from the shared stub; a guard in the new test lists any other file that writes one and fails on it. Only the two reader tests (`test-run-interpret.sh`, `test-session-result.sh`) build result lines themselves, as reader input. `bash docs/tests/test-ai-stub.sh`
- [x] Each step's result from the stub reads through `sprintbias_session_result` as the verdict and fields `docs/sprintbias/guides/build.md` documents (gate READY/COMPLETE, worker REVIEW/DECISION, breaker CLEAN with `cases`/`fixed`/`filed`, done check with `unmet`). `bash docs/tests/test-ai-stub.sh`
- [x] The migrated tests keep their case counts and pass. `bash docs/tests/test-work-pipeline.sh`, `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-edge-cases.sh`, `bash docs/tests/test-proof.sh`, `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the suite proves it.

## Notes

- Decided: extend `docs/tests/lib-work-stub.sh` into the one stub and fold `lib-work-pipeline.sh`'s stub into it, because two libs already carry the two largest copies (four tests source them).
- Decided: fakes that test the provider surface (a `claude` or `grok` binary on PATH checking flags, hooks, profiles, tmux, model: test-crew, test-grok-provider, test-profile, test-start, test-run-journal, test-session-handoff, test-help-resolve, test-chat, smoke-*) keep their own argument handling and print their result line through the shared stub's helper, because their job is the CLI surface; the result contract still lives in one file.
- Decided: the guard lives in a new `docs/tests/test-ai-stub.sh` and joins the full suite, because a one-time migration drifts back without a check.
- The step stubs to migrate today: test-checks, test-consequences, test-dep-work, test-edge-cases, test-fast, test-files-only, test-finish-rule, test-five-steps, test-live-progress, test-next-action, test-person-only, test-plan-lifecycle, test-plan-think-report, test-policy, test-polish-routing, test-promote-break, test-proof, test-work-landing, test-work-resume.
- Tasks 779–782 also edit test scripts; work holds them apart through Touching.

## References

docs/tests/lib-work-stub.sh
docs/tests/lib-work-pipeline.sh
docs/sprintbias/guides/build.md
docs/guides/running-tests.md

## Grounding

**Touching:** docs/tests/lib-work-stub.sh, docs/tests/lib-work-pipeline.sh, docs/tests/test-ai-stub.sh, docs/tests/test-checks.sh, docs/tests/test-consequences.sh, docs/tests/test-dep-work.sh, docs/tests/test-edge-cases.sh, docs/tests/test-fast.sh, docs/tests/test-files-only.sh, docs/tests/test-finish-rule.sh, docs/tests/test-five-steps.sh, docs/tests/test-live-progress.sh, docs/tests/test-next-action.sh, docs/tests/test-person-only.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-plan-think-report.sh, docs/tests/test-policy.sh, docs/tests/test-polish-routing.sh, docs/tests/test-promote-break.sh, docs/tests/test-proof.sh, docs/tests/test-work-landing.sh, docs/tests/test-work-resume.sh, docs/tests/test-crew.sh, docs/tests/test-grok-provider.sh, docs/tests/test-profile.sh, docs/tests/test-start.sh, docs/tests/test-run-journal.sh, docs/tests/test-session-handoff.sh, docs/tests/test-help-resolve.sh, docs/tests/test-chat.sh, docs/guides/running-tests.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/tests/run-all.sh

**Sources:** `docs/tests/` (the suite: sandboxed project, stub AI CLI), `docs/guides/running-tests.md` (test ladder and unit-script contract), `docs/sprintbias/guides/build.md` (the session JSON result shape).
**Standards:** `docs/sprintbias/guides/build.md` → the JSON result rule (verdict, summary, step fields); `docs/guides/running-tests.md` → AI row: a stub CLI, no network.
**Terms:**
- None.
**Conflicts:**
- The old Note said three tests use the shared stub; two libs hold separate stubs (lib-work-stub.sh: test-work-parallel, test-work-backlog-prereq; lib-work-pipeline.sh: test-work-pipeline, test-work-cost) → fold both into lib-work-stub.sh.
- `**Tests**` named the full suite, which a worker leaves to plan close (CONTRIBUTING.md) → Tests names the new guard and the two stub libs' main tests.
- The task lists the stub in `docs/guides/running-tests.md`, a governing source that stays as written → the line goes under ### Doc follow-ups; the stub's usage lives in the `lib-work-stub.sh` header and `test-ai-stub.sh` guards it.
- The two libs were already folded into `lib-work-stub.sh` (with `--stub`) in the tree when work began → the work migrated the tests and added the guard.

## Questions

**Status: READY**

### Already complete
- `docs/tests/lib-work-stub.sh` holds a step stub (gate, worker, breaker; batch workers) used by test-work-parallel.sh and test-work-backlog-prereq.sh, but it always builds a board.
- `docs/tests/lib-work-pipeline.sh` holds a second stub (gate, worker, breaker, polish lane, repair) for test-work-pipeline.sh and test-work-cost.sh.
- None of the shared-stub outcomes: about 19 other tests write their own step stub, and about 10 provider-surface fakes print their own result line.

### Remaining work
- Merge the two stubs into lib-work-stub.sh with a board-free entry point.
- Migrate each listed step stub to it; route provider fakes' result lines through its helper.
- Add docs/tests/test-ai-stub.sh: the guard plus a result-shape check per step; list it in running-tests.md where the suite's scripts are described.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every test that fakes the AI now prints its session result line with `stub_result` from the shared `docs/tests/lib-work-stub.sh`, and the new `test-ai-stub.sh` fails on any other file that writes one.

Tests run: `bash docs/tests/test-ai-stub.sh` (42 passed; also under /bin/bash 3.2), `test-work-pipeline.sh` (78), `test-work-parallel.sh` (204), `test-edge-cases.sh` (258), `test-proof.sh` (407), `test-work-landing.sh` (225). Also each migrated test, with case counts equal to HEAD's: checks 84, consequences 72, fast 140, files-only 72, finish-rule 149, live-progress 40+33, next-action 39, person-only 104, polish-routing 65, promote-break 49, help-resolve 58, run-journal 77, session-handoff 78, dep-work 152, plan-lifecycle 266, work-resume 140, policy 251 (+1 failure that HEAD has too: the help word cap, 11072 > 11000, from other tasks' help-page edits).

### Decided
- Decided: each test keeps its own stub logic and loads the shared stub (`. "$STUB_LIB" --stub`) for its result line through `stub_result`/`stub_end`, rather than rewriting all 20 stubs as `STUB_HOOK` files, because the result contract was the part that drifted (#694's ten edits) and a one-line swap keeps every case count unchanged.
- Decided: test-five-steps and test-plan-think-report need no change, because neither writes a result line.
- Decided: the guard matches a line that opens a result object (`{"type":"result"`, escaped or spaced) in any file under docs/tests/, with an allow-list of the stub and the two reader tests, because a reader's assert names the type without opening an object.
- Decided: the done check stays in the stub and its shape test (DONE with `unmet`), because build.md still documents the field.

### Edges found
- guard: an assert that greps for `"type":"result"` (test-live-progress) is a reader, not a writer; the pattern requires the opening `{`.
- stub: a provider fake with an unquoted heredoc (test-help-resolve) escapes `\$STUB_LIB`.

### Test log
- `bash docs/tests/test-policy.sh` — help/*.md + _registry at most 11000 words (11072) — fails on HEAD too; not this task's files.

### Doc follow-ups
- `docs/guides/running-tests.md` — the Unit Script Contract's AI row could add: "a test that fakes an AI step prints its result with `stub_result` from `docs/tests/lib-work-stub.sh` (`--stub` loads it alone); `test-ai-stub.sh` guards it", because the rule now has a check.

### Files changed
- docs/tests/test-ai-stub.sh
- docs/tests/test-checks.sh
- docs/tests/test-consequences.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-edge-cases.sh
- docs/tests/test-fast.sh
- docs/tests/test-files-only.sh
- docs/tests/test-finish-rule.sh
- docs/tests/test-help-resolve.sh
- docs/tests/test-live-progress.sh
- docs/tests/test-next-action.sh
- docs/tests/test-person-only.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-policy.sh
- docs/tests/test-polish-routing.sh
- docs/tests/test-promote-break.sh
- docs/tests/test-proof.sh
- docs/tests/test-run-journal.sh
- docs/tests/test-session-handoff.sh
- docs/tests/test-work-landing.sh
- docs/tests/test-work-resume.sh

**Proof**: 2026-12-04 · bash docs/tests/test-ai-stub.sh && bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-work-parallel.sh · pass

**Breaker**: 14 cases tried · polish


**Polished**: 2026-12-05 · 6 fixed · 0 filed
