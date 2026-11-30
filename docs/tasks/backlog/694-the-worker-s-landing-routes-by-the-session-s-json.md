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

#684 moved the gate, breaker, promote's done check and polish audits onto one
JSON session result; the worker's landing still routes by what the worker
wrote in the task file (## Completed, a blocked ## Outcome). It is the last
deciding step outside the one reader.

## Done when (automated)

Left open from #684, word for word, for the worker landing step:

- [ ] Every AI step that returns a decision (gate, worker landing, breaker,
  promote's done check, polish audits) ends its session with one fenced JSON
  result in the single shape documented in `docs/sprintbias/guides/build.md`,
  and one reader in lib.sh parses it for both providers; a stub-output case
  per step proves it (`bash docs/tests/test-session-result.sh`, new).
- [ ] A missing or malformed result reads as "no verdict" the same way for
  every step: the step reports skipped, never pass; cases: no fence, a fence
  that is not JSON, JSON with no `verdict`, an unknown verdict word, two
  fences (the last one counts) (`bash docs/tests/test-session-result.sh`,
  `bash docs/tests/test-work-landing.sh`).

## Signoff (human)

- [ ] One real `./sprint.sh work` on a small task under Claude Code and one
  under Grok Build each route the task by its JSON result (tier 3).

## Notes

- Decided: the worker's words are `LANDED` and `BLOCKED`, read with
  `sprintbias_session_result 'LANDED|BLOCKED'` right after `_work_task`,
  because the worker's two endings are ## Completed and a blocked ## Outcome.
- Decided: LANDED with no ## Completed writes `## Completed` with
  `**Summary**: <summary>`; BLOCKED with no blocked Outcome writes one with
  the summary as **Reason**, because #684 writes the Markdown from the JSON.
- Decided: no result is the existing "finished, no ## Completed" path (one
  resume with the nudge asking for the JSON, then doing/ stamped
  incomplete), because that is work's skipped. This changes #630 ("a run
  that wrote ## Completed lands whatever its exit"): it must be weighed
  there, and the many worker stubs (lib-work-stub.sh, test-work-landing.sh,
  test-work-pipeline.sh, test-edge-cases.sh, test-dep-work.sh, test-fast.sh,
  test-proof.sh) need a JSON result.
- The worker prompt is `work.sh` `_task_prompt` / the rules block; add
  `$(sprintbias_result_contract 'LANDED|BLOCKED')` there.

## References

