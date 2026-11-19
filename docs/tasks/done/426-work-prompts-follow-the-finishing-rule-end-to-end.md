# Task 426: Work prompts follow the finishing rule end to end

**Feature**: none
**Created**: 2026-10-10
**Docs**: none
**Plan**: 32
**From plan**: none
**Depends on**: 424
**Dependents**: 428, 432
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-loop.sh, docs/tests/test-finish-rule.sh
**Refined**: 0
**Reworked**: 1

## Problem

work's own rules contradict the finishing rule they splice in. `_TASK_RULES` ends with "Product/scope fork that needs a human: one-line ## Outcome Reason, then stop", `_WORKER_GOAL` says "## Outcome, then blocked/", and the emit routing step offers "product/scope fork for a human" as a Reason. Other lines restate the rule ("pick a sensible default and finish", "A person-only check never holds a task"), so each prompt says it twice in different words. The emit checklist spec lists fewer call sources than `_task_calls`, and the "Your turn" header counts tasks whose files have gone.

## Done when (automated)

- [x] The exec prompt and both emit prompts carry no fork-stop line; the only stop left is the proof rule's cannot-start case (`bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-proof-loop.sh`)
- [x] The emit routing Reason names only cannot-start causes: no reasonable reading, or access or credentials the person holds (`bash docs/tests/test-finish-rule.sh`)
- [x] The rule text appears once per prompt: the restating lines in `_TASK_RULES` and `_WORKER_GOAL` are gone (`bash docs/tests/test-finish-rule.sh`)
- [x] The emit checklist spec lists the same call sources as `_task_calls`: Grounding conflicts, `Decided:` lines, and suggestions the gate took (`bash docs/tests/test-proof-loop.sh`)
- [x] The "Your turn" header counts only tasks still in review/ (`bash docs/tests/test-proof-loop.sh`)

## Signoff (human)

Checked in the plan's one human test, #434.

## Notes

- Decided: tasks that finish a run with no ## Completed keep today's route (blocked/ with an Incomplete reason), because changing it touches the retry loop in `loop`; a follow-up task records the question (task 433).
- Decided: the cannot-start case in `sprintbias_proof_rule` names both causes (no reasonable reading; access or credentials the person holds), because the emit Reason and 424's finishing rule name both and the one stop left in each prompt should match them.
- Decided: the third call source is worded "suggestions the gate took" (the `Settled (accept suggestions)` block), because 427 retires `settle` but keeps that block, and `_task_calls` keeps reading it.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/tests/test-proof-loop.sh
docs/tests/test-finish-rule.sh (created by 424)
docs/tasks/backlog/433-*.md (routing follow-up)

## Grounding

**Sources:** `CLAUDE.md` (guiding principles: positive instruction, context cost), `DOCUMENTATION.md` (task workflow and lifecycle folders), `docs/sprintbias/lib.sh` (shared prompt rules: `sprintbias_assume_rule`, `sprintbias_proof_rule`, `sprintbias_grounding_rule`), `docs/sprintbias/scripts/work.sh` (`_TASK_RULES`, `_WORKER_GOAL`, emit prompts, `_task_calls`, `_report_human_review`)
**Terms:**
- None. (No project glossary yet; `docs/sprintbias/project.md` is absent.)
**Conflicts:**
- `docs/tests/test-finish-rule.sh` does not exist yet → task 424 creates it (Depends on: 424); this task adds its assertions there.
- `sprintbias_proof_rule` names only "missing access or credentials" as cannot-start, while the emit Reason here also names "no reasonable reading" → align the proof rule to both causes (recorded as `Decided:` in Notes).
- `_task_calls` comment credits suggestions "taken by settle", which 427 retires → describe that source as suggestions the gate took; keep reading the `Settled (accept suggestions)` block.
- Rework 1: #436 (done) wrote help/work.md as "blocked/ holds only work that needs your decision" and asserted it; that wording is the same stop under a third spelling → help/work.md says "cannot start", and the #436 assertion follows it.
**Standards:** None — no design calls.
**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/loop.sh, docs/sprintbias/help/work.md, docs/sprintbias/help/loop.md, DOCUMENTATION.md, docs/tests/test-finish-rule.sh, docs/tests/test-proof-loop.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `_task_calls` (docs/sprintbias/scripts/work.sh ~886) already gathers all three sources: Grounding conflicts, `Decided:` bullets, and the `Settled (accept suggestions)` block. Clean.
- `sprintbias_proof_rule` (lib.sh ~728) already carries the cannot-start stop (`**Result**: blocked`), the one stop meant to remain.
- test-proof-loop.sh Test 5 already renders both emit prompts (orchestrated and sequential), so new assertions slot in there.

### Remaining work
- Remove the fork-stop lines: `_TASK_RULES` "Product/scope fork that needs a human: one-line ## Outcome Reason, then stop." and `_WORKER_GOAL` "Product/scope fork that needs a human: ## Outcome, then blocked/."
- Remove the restating lines: "pick a sensible default and finish" (`_TASK_RULES`), "Choose best practice and finish." and "A person-only check never holds a task: assume, record it, land it." (`_WORKER_GOAL`); the spliced `sprintbias_assume_rule` carries the rule once.
- Both emit routing steps (3b): Reason names only cannot-start causes (no reasonable reading, or access or credentials the person holds).
- `_EMIT_REPORT` step 1 lists all three call sources, matching `_task_calls`.
- `_report_human_review` header counts only `TO_REVIEW` entries whose file is still in review/; `_EMIT_REPORT` says to count tasks still in review/.
- Align the cannot-start wording in `sprintbias_proof_rule` (see Notes).
- Add assertions to test-finish-rule.sh (no fork-stop, no restating line, Reason causes) and test-proof-loop.sh (checklist sources, header count with a missing file).

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-proof-loop.sh` Test 4 — its stub worker blocked on "pick JSON or YAML for the store", a decision the finishing rule now makes → corrected the stub Reason to "needs the production API key", because the test checks routing of a cannot-start Outcome and its example should be one.
- Rework 1: `bash docs/tests/test-finish-rule.sh` "blocked/ = cannot start (436)" — after widening the regex to `needs? (?:a |a person.s |your )?decision`: "old blocked/ meaning found: scripts/loop.sh: needs a person's decision; help/loop.md: need your decision; DOCUMENTATION.md: needs your decision" → the test was right; fixed all three surfaces.
- `bash docs/tests/test-proof-loop.sh` Test 6 (new) — "Emit spec: suggestions the gate took" failed: the exec run before it had moved the task to review/, so emit had nothing to print → test setup fixed (fresh sandbox before the emit call); work.sh was right.

## Completed

**Summary**: Rework 1: the work prompts, retry nudge, `help work`, `help loop`, the manual's folder table and code comments now say a blocked Outcome means the task cannot start, and the banned-phrase guard catches "needs a person's decision" and "needs your decision".

- Rework 1: emit route b in both prompts reads "blocked (the task cannot start)"; `_NUDGE` writes a blocked Outcome only when the work cannot go on (no reasonable reading, or access or credentials only the person holds).
- Rework 1: test-finish-rule.sh asserts "person's decision" is absent from exec, both emits and `_NUDGE`; the #436 guard regex also matches "a person's decision" and "your decision". test-proof-loop.sh Test 5 asserts both emits lack "needs a person's decision".
- `_TASK_RULES` lost the fork-stop line, the "pick a sensible default" restatement and its duplicate commit/ship line (the finishing rule carries it); `_WORKER_GOAL` says workers decide, record and finish, and only work that cannot start goes to blocked/.
- Both emit routing steps send to blocked/ only a worker's own **Result**: blocked Outcome (the task cannot start, whose causes the proof rule names); a run that stopped short stays in doing/ stamped incomplete with its own Reason.
- `sprintbias_proof_rule`'s cannot-start case names both causes.
- The emit checklist spec lists all three call sources; the exec "Your turn" header counts only tasks still in review/.

### Edges found
- recap gap: `work --drift` moved an OUTDATED task to blocked/ without recording it, so the closing recap omitted it and `Next:` said `status` instead of `chat <id>`; it now records it like the drift manual-review route.
- wording drift: the drift-check prompt still said OUTDATED "needs human rewrite"; it now reads as the cannot-start case (no reasonable reading you can fix).
- wording drift: the same stop was spelled "needs your decision" in help/work.md, help/loop.md, DOCUMENTATION.md and loop.sh; the widened guard now catches all spellings, whitespace-wrapped.

### Assumptions
- Decided: emit route b carries no Reason of its own and keeps the worker's blocked Outcome, whose causes the proof rule names; a stopped-short run is route c (doing/, incomplete). Replaces the earlier "or the run ran out" third cause, which Rework 1 already removed from the prompts; the breaker found the record stale.

### Files changed
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/loop.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/work.md
docs/sprintbias/help/loop.md
DOCUMENTATION.md
docs/tests/test-proof-loop.sh
docs/tests/test-finish-rule.sh
CHANGELOG.md

### Doc follow-ups
- `CHANGELOG.md` — two `### Fixed` bullets (`plan check`, `**Fixes:** #N`) sit above `## Unreleased` in the working tree, outside any section; they belong under Unreleased → Fixed. Left for their author.

**Breaker**: 12 cases tried · 2 fixed · 0 filed · $0.98

**Proof**: 2026-10-28 · bash docs/tests/test-finish-rule.sh, bash docs/tests/test-proof-loop.sh, bash docs/tests/test-loop.sh, bash docs/tests/test-fast.sh, bash docs/tests/test-dep-work.sh, ./sprint.sh validate --commands · pass

## Plan Think

FINISHED (review/). The fork-stop lines are gone from the work prompts, and the checklist sources match `_task_calls`. Architect: there is now one stop path, the proof rule's cannot-start case. Experience: "Your turn" counts only real review/ tasks. Tension: help/work.md:102 and :120 still describe the fork-stop, and work.sh:1789's drift label says "needs decision". This task's Done when named only the prompts, so delta #436 carries the doc and the label. Left as-is.

## Rework (round 1)

**Why:** Polish (2026-10-27) found the fork-stop back in the work prompts
under new wording. Both emit routing steps and the exec retry nudge say a
blocked Outcome means "it needs a person's decision". That contradicts the
finishing rule (blocked/ is for work that cannot start), and the banned-phrase
check misses this spelling.

**Improve:**
- [x] **No person's-decision stop in work prompts** — emit routes and `_NUDGE` name only the cannot-start case; `bash docs/tests/test-finish-rule.sh` guards against "person's decision" rather than asserting it.
      Hint: `docs/sprintbias/scripts/work.sh:1549`, `:1593`, `:1715`; `docs/tests/test-finish-rule.sh:142`.
- [x] **Banned-phrase check catches the variant** — the #436 check bans "needs a person's decision" as well as "needs a decision" (`bash docs/tests/test-proof-loop.sh`).
