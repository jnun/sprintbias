# Task 694: The worker's landing routes by the session's JSON result

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 684
**Dependents**: none
**Parent**: 684
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-session-result.sh, docs/tests/test-work-landing.sh, docs/tests/test-work-parallel.sh, docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

Every deciding AI step now ends with one JSON result that one reader parses, except the worker. The shell still decides a worker's landing by reading what it wrote in the task file. Shell parsing of AI-written text is the top cause of rework here. The worker should end with the same JSON result as every other step.

## Done when (automated)

- [x] The worker's prompt ends with the shared result contract, verdict `REVIEW` or `DECISION`, in the shape `docs/sprintbias/guides/build.md` ## Session result documents, and that section names the worker among the deciding steps. `work` reads the result with the one shared reader (`sprintbias_session_result`) and routes the task by it. `bash docs/tests/test-session-result.sh`
- [x] `REVIEW` with no `## Completed` in the task file writes one with **Summary**: <the result's summary>. `DECISION` with no decision `## Outcome` writes one with **Result**: decision and the summary as its **Reason**, then holds the task on the person's decision task as today. `bash docs/tests/test-work-landing.sh`
- [x] A run that leaves the task in doing/ with a missing or malformed result takes the existing "finished, no ## Completed" path: one resume whose nudge asks for the JSON result, then doing/ stamped incomplete. One case each: no fence, a fence that is not JSON, no `verdict`, an unknown verdict word, two fences (the last counts). `bash docs/tests/test-session-result.sh`, `bash docs/tests/test-work-landing.sh`
- [x] A task the worker already moved to review/ with a **Proof**: line lands with no result, and the run journal records the missing result. `bash docs/tests/test-work-landing.sh`
- [x] A batch session (several small tasks, one session) ends with one result for the batch; a member left in doing/ gets its own solo resume, and that resume's result routes it. `bash docs/tests/test-work-pipeline.sh`
- [x] The worker stubs the work tests use end with a JSON result, and the work tests pass. `bash docs/tests/test-work-pipeline.sh`, `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-no-stale-refs.sh`

## Signoff (human)

- [ ] One real `./sprint.sh work` on a small task under Claude Code and one
  under Grok Build each route the task by its JSON result (tier 3).

## Notes

- Decided: the worker's verdict words are `REVIEW` and `DECISION`, because they name its two endings in words the framework already uses (the review/ folder, **Result**: decision); `LANDED` is a retired plan-state word that `docs/tests/test-no-stale-refs.sh` bars from the shipped surface.
- Decided: the shell writes the Markdown from the JSON when the worker left it out, as the other deciding steps already do.
- Decided: a run that leaves the task in doing/ with no JSON result is resumed once, even when it wrote `## Completed`, because one reader decides every landing; this narrows #630 ("a run that wrote ## Completed lands whatever its exit") to tasks the worker proved into review/.
- Decided: a task in review/ with a **Proof**: line lands without a result, because the proof is a shell-run test, a stronger check than the AI's word; resuming a proven task only spends a session.
- Decided: a batch session ends with one result for the batch and each member's file stays its own record, because one JSON verdict cannot route several tasks; a member left in doing/ gets the solo resume it already gets, which ends with its own result.
- Decided: the existing per-step stub case in `test-session-result.sh` gains a worker case, because #684 proved each deciding step there.

## References

- `docs/sprintbias/scripts/work.sh` — `_TASK_RULES`, `_task_prompt`, `_batch_prompt`, `_NUDGE`, `_work_task`, `_needs_resume`, `_route_result`, `_worker_decision`
- `docs/sprintbias/lib.sh` — `sprintbias_session_result`, `sprintbias_result_contract`, `sprintbias_proof_rule`
- `docs/sprintbias/scripts/gate-lib.sh` — the gate's use of the shared reader, the closest example
- `docs/tasks/done/684-each-ai-session-ends-with-one-json-result-that-one.md`, `docs/tasks/done/630-a-run-that-wrote-completed-lands-in-review-whateve.md`

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/guides/build.md, docs/tests/test-session-result.sh, docs/tests/test-work-landing.sh, docs/tests/lib-work-stub.sh, docs/tests/lib-work-pipeline.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-work-parallel.sh, docs/tests/test-dep-work.sh, docs/tests/test-checks.sh, docs/tests/test-consequences.sh, docs/tests/test-edge-cases.sh, docs/tests/test-files-only.sh, docs/tests/test-live-progress.sh, docs/tests/test-person-only.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-proof.sh, docs/tests/test-work-resume.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/session-result.py, docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/default.sh, docs/tests/test-no-stale-refs.sh

**Sources:** `CONTRIBUTING.md` (change steps; a `lib.sh` prompt fragment carries the output contract), `docs/guides/running-tests.md` (test ladder), `docs/guides/provider-reality.md` (both providers' result text)
**Standards:** `docs/sprintbias/guides/build.md` → ## Session result, the one result shape every deciding step uses.
**Terms:**
- None.
**Conflicts:**
- The brief named `LANDED` as a verdict word; `docs/tests/test-no-stale-refs.sh` bars `LANDED` from `docs/sprintbias/scripts/` and `guides/` → the words are `REVIEW` and `DECISION` (Decided above).
- The brief named a `BLOCKED` ending; the worker's own ending for a person's call is `## Outcome` **Result**: decision (`sprintbias_proof_rule`, `_worker_decision`) → the verdict is `DECISION`, routed by the existing hold-on-decision path.
- #630 lands any run that wrote `## Completed` → narrowed to tasks proven into review/ (Decided above).
- `_needs_resume` and the batch path read the task file, not the session → the solo and resume sessions route by their result; batch members keep their file as record (Decided above).

## Questions

**Status: READY**

### Already complete
- #684 (done/) built the shared reader `sprintbias_session_result` and `sprintbias_result_contract` in `docs/sprintbias/lib.sh`, `scripts/session-result.py`, and `docs/tests/test-session-result.sh`; the gate (`gate-lib.sh`) and breaker use them.
- None of it reaches the worker yet: `work.sh` `_task_prompt` and `_batch_prompt` carry no result contract, and `_work_task`, `_needs_resume` and `_route_result` route by `## Completed`, the task's folder, and `_worker_decision`.
- `build.md` ## Session result lists gate, breaker, promote's done check and polish audits, not the worker.

### Remaining work
- Add the `REVIEW|DECISION` contract to the worker and batch prompts, and ask for it in `_NUDGE`.
- Read the result after each worker session; route by it; write `## Completed` or the decision `## Outcome` from it when the file lacks them.
- Missing or bad result in doing/ → the one resume, then incomplete; proven review/ lands with a journal note.
- Name the worker in `build.md` ## Session result.
- Stubs return JSON; add the worker case and the five malformed cases; work tests and `test-no-stale-refs.sh` pass.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The worker now ends with the shared JSON result (`REVIEW` or `DECISION`), and `work` reads it with `sprintbias_session_result` and lands the task by it. When the worker left out `## Completed` or the decision `## Outcome`, the shell writes it from the result; a missing or malformed result gets one resume, then the task stays in doing/ marked incomplete.

Tests run: `bash docs/tests/test-session-result.sh`, `test-work-landing.sh`, `test-work-pipeline.sh`, `test-work-parallel.sh`, `test-no-stale-refs.sh`, `test-policy.sh`, `test-commands.sh`, `test-docs.sh`, and every test whose worker stub changed (`test-dep-work`, `test-checks`, `test-consequences`, `test-edge-cases`, `test-files-only`, `test-live-progress`, `test-person-only`, `test-plan-lifecycle`, `test-proof`, `test-work-resume`, `test-work-cost`): all pass.

### Decided
- Decided: fixed the test-run-journal.sh worker stub now ends with the worker's JSON result (verdict REVIEW), because work routes a task by that result, and without it the task was resumed then held in doing/ as incomplete, so it never reached review/ and task_landed never fired (for claude and for grok)
- Decided: fixed the event list beside sprintbias_journal in lib.sh now names `result_missing` (task, folder), because _take_result in work.sh writes that event and the round trip in test-run-journal.sh requires every written event to be listed
- Decided: the shell reads a worker's result only when its session finished clean; an early end (time limit, crash, turn cap, budget) keeps #630's file-based landing, because a stopped session wrote no result.
- Decided: each solo session's verdict is noted in `docs/tmp/.result-<task>-<pid>`, alongside the batch scratch files, because the pool routes in the parent shell while the session runs in a job; the run's exit trap removes them.
- Decided: a `DECISION` result holds the task on the person's decision even when the file has `## Completed`, because the result decides the landing.
- Decided: any task the worker moved to review/ lands with no result, proven or not, and the journal records `result_missing`, because the landing's proof step runs the **Tests** of an unproven one.
- Decided: the next `work` resumes a doing/ task stamped incomplete for no JSON result instead of sweeping it to review/ by its `## Completed`, because one reader decides every landing.
- Decided: to keep the worker prompt under `test-policy.sh`'s word cap, the prompt drops "(or an older ## Success criteria)" (plan-think converts those) and "Prior '## Outcome': fix its Reason" (the shell now drops or rewrites a stale Outcome from the result), and the doc-sync lines read shorter.
- Decided: `_reset_completed` and `_strip_outcome` became one `_strip_section`, to keep `work.sh` at its 2750-line cap.
- Decided: `build.md` ## Session result names the worker, because this task's Done when asks for it.
- Decided: fixed session-result.py drops every `\r` before it finds the fences, because a final message with CRLF line ends read as no verdict and sent a finished task down the resume path; `bash docs/tests/test-session-result.sh` holds both providers.

### Edges found
- Lifecycle: a task held incomplete for no JSON result still has `## Completed`, so the next run's doing/ sweep would have moved it to review/ with no session; fixed (`_done_in_doing`), tested in `test-work-landing.sh` 12.
- Stubs: worker stubs that exit before printing any result line (`bare:0`, `wrote:0`) read as no result; they now print it, then exit.
- Environment: the Ctrl-C cases in `test-work-landing.sh` 6 fail when the test runs inside a background `( … ) &` job (that shell ignores SIGINT); run alone, they pass.

### Assumptions
- Both providers' result text reaches `SPRINTBIAS_RUN_VERDICT_TEXT` from `work`'s stream-json log the way #684 proved it for the gate; a live run under each CLI is the Signoff.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/guides/build.md
- docs/guides/provider-reality.md
- CHANGELOG.md
- docs/tests/test-session-result.sh
- docs/tests/test-work-landing.sh
- docs/tests/test-work-pipeline.sh
- docs/tests/lib-work-pipeline.sh
- docs/tests/lib-work-stub.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-checks.sh
- docs/tests/test-consequences.sh
- docs/tests/test-edge-cases.sh
- docs/tests/test-files-only.sh
- docs/tests/test-live-progress.sh
- docs/tests/test-person-only.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-proof.sh
- docs/tests/test-work-resume.sh

**Proof**: 2026-12-02 · bash docs/tests/test-session-result.sh && bash docs/tests/test-work-landing.sh && bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-work-parallel.sh && bash docs/tests/test-no-stale-refs.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
