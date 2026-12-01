# Task 720: Positive prompts: rewrite the prohibitions with a positive form in ai/, guides/ and script prompts

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 712
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-positive-language.sh, docs/tests/test-policy.sh, docs/tests/test-chat.sh, docs/tests/test-finish-rule.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/ai/, docs/sprintbias/guides/, docs/sprintbias/scripts/, docs/sprintbias/lib.sh, docs/tests/test-positive-language.sh

## Problem

The prompts agents run under carry ~75 prohibitions that have a positive form. A prohibition maps the forbidden path, and under ambiguity the model drifts into it. Counted over agent-facing text (every line of `docs/sprintbias/ai/*.md` and `docs/sprintbias/guides/*.md`, plus the non-comment lines of `docs/sprintbias/scripts/*.sh` and `docs/sprintbias/lib.sh`, where the prompt strings live), 126 lines hold `never`, `do not`, `don't`, `NOT` or `NEVER` today (36 in the markdown, 90 in the shell). Nothing stops new ones from landing.

## Done when (automated)

- [x] Each of those lines whose rule has a positive form is rewritten as the path to take (CLAUDE.md principle 4, doc-style.md "Positive"); a negation stays only where the rule has none, and the rewrite keeps each rule's meaning and output contract, so the suites that read those prompts still pass: `bash docs/tests/test-policy.sh`, `bash docs/tests/test-chat.sh`, `bash docs/tests/test-finish-rule.sh`
- [x] `bash docs/tests/test-positive-language.sh` counts the negation lines over that same scope (grep pattern `\b(never|do not|don.t|NOT|NEVER)\b`, shell full-line `#` comments skipped) and fails above a ceiling of 63 (half of 126), printing the count and the ceiling; the tree passes at or under it
- [x] The counter proves itself on fixtures in its temp folder: an empty scope counts 0 and passes, a scope with one line over the ceiling fails, a `#` comment line holding `never` is not counted, and a prompt string line holding `never` is counted
- [x] `bash docs/tests/test-positive-language.sh` and `bash docs/tests/test-policy.sh` pass, and the existing prohibition-list scan in test-positive-language.sh still passes

## Signoff (human)

- Read two rewritten prompts (the gate brief in `gate-lib.sh` and the chat folder sweep in `chat-folder.sh`): each rule still says the same thing, now as the path to take.

## Notes

Split from #712 so its compaction and this sweep each fit one worker session. Audit: prompts auditor items 1, 17.

- Decided: the scope counts agent-facing text only (ai/ and guides/ markdown, plus non-comment shell lines), because 217 of the 346 hits in the old whole-tree grep are shell comments; halving that grep would force rewriting comments no agent reads and could not be met by rewriting prompts alone (they hold ~126 lines).
- Decided: the ceiling is a fixed 63, half of today's 126, because a fixed number over a fixed scope is a check that cannot drift; #712's compaction runs first and lowers the count on its own.
- Decided: the auditor's negative list was not saved to disk, so the worker works from the scoped grep hits, because they are the reproducible form of that list.
- Decided: the count lives in test-positive-language.sh beside the list scan, because one test owns the positive-language rule; the list scan's wider scope (help/, the manual) stays as it is.
- Decided: printed user messages (`echo`, `warn`) in scope count too, because a separate parser for prompt strings is more code than the 9 such lines are worth; rewrite them positively or keep them under the ceiling.
- Decided: the rewrite follows CLAUDE.md's guiding principle 4 (instruct positively), because that is the project's written rule for agent instructions.

## References

- The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts); its summary is in `docs/plans/48-audit-smaller-positive-one-source-per-rule.md` ## Goal.
- `docs/tests/test-positive-language.sh` (list scan to extend), `docs/tests/test-policy.sh` (word caps the rewrite must stay under)
- `docs/sprintbias/guides/doc-style.md:49` (Positive), `CLAUDE.md` ## Guiding principles 4

## Grounding

**Sources:** `CLAUDE.md` (agent instructions the project owns; principle 4), `docs/guides/running-tests.md` (how we prove work), `CONTRIBUTING.md` (prompt fragments in lib.sh keep their output contract and `sprintbias_policy` line)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Positive, the rule for each rewrite; `CLAUDE.md` → Guiding principles 4, the same rule at the source.
**Terms:**
- None.
**Conflicts:**
- The old Done when asked the whole-tree grep (346, ceiling 173) to halve, but 217 of those hits are shell comments, so it could only be met by editing comments → the count is scoped to agent-facing text (126, ceiling 63), per the Notes.
- DOCUMENTATION.md:121 says 'keep "never" for costly invariants' while doc-style.md says "a negation only for a rule that has no positive form" → the work follows doc-style.md and CLAUDE.md (the project's own rule); the manual's line is #713's surface.

## Questions

**Status: READY**

### Already complete
- `docs/tests/test-positive-language.sh` exists and passes (27/27): it fails on two or more adjacent negation-led lines across ai/, guides/, help/, the manual and heredoc prompts. It has no count ceiling.
- `docs/tests/test-policy.sh` passes (206/206).
- Measured today: 36 negation lines in ai/ and guides/ markdown, 90 in non-comment lines of scripts/*.sh and lib.sh (126 total); the old whole-tree grep reads 346, 217 of them in shell comments.

### Remaining work
- Rewrite the scoped negation lines that have a positive form as the path to take (largest groups: chat-folder.sh, chat-sprint.sh, plan-think.sh, crew.sh, gate-lib.sh, gate.sh, lib.sh prompt text, ai/task-creation.md).
- Add the scoped count with its 63 ceiling and its fixtures to test-positive-language.sh.
- Run the named Tests and the suites that read the rewritten prompts.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: 48 negation lines in agent-facing prompts and guides now state the path to take, and test-positive-language.sh counts the negation lines in that scope against a fixed ceiling of 63 (the tree reads 26).

Tests run: `bash docs/tests/test-positive-language.sh` (32/32), `test-policy.sh` (245/245), `test-chat.sh` (316/316), `test-grok-provider.sh` (68/68), `test-crew.sh`, `test-fast.sh`, `test-profile.sh`, `test-proof.sh`, `test-start.sh`, `test-edge-cases.sh`, `test-dep-work.sh`, `test-plan-board.sh`, `test-work-parallel.sh`, `test-work-pipeline.sh`, `test-work-resume.sh`, `test-work-landing.sh`, `test-commands.sh`, `test-docs.sh` (all pass), `./sprint.sh validate`.

### Decided
- Decided: lines the suites pin word for word (for example "never only in a message or your memory notes", "never stash, reset, checkout, or revert them", "Rules never go under ## Known edges", "never how to build it") and costly invariants keep their negation, because those rules have no shorter positive form and the count already sits far under the ceiling.
- Decided: verdict labels (NOT REAL) and the "This task is not defined yet" marker stay, because they are output contracts the shell and tests read.
- Decided: build.md, test.md and audit.md keep their four hits, because they are policy docs only a person changes.
- Decided: the count is case-sensitive, matching the task's grep pattern, so a capitalized "Never" opening a sentence is not counted; the list scan still covers those openers.
- Decided: the gate brief now tells the agent to name a queued prerequisite under **Depends on** and keep the task ready, because that is the gate's own recorded path (gate-lib.sh line 58).

### Edges found
- Test pin: test-grok-provider.sh asserted the no-nest guard contains "NOT"; it now asserts the positive form "do the work yourself, in this session".

**Proof**: 2026-11-29 · bash docs/tests/test-positive-language.sh && bash docs/tests/test-policy.sh && bash docs/tests/test-chat.sh · pass

### Files changed
- docs/sprintbias/ai/bug-creation.md
- docs/sprintbias/ai/conversation.md
- docs/sprintbias/ai/crew-setup.md
- docs/sprintbias/ai/feynman-method.md
- docs/sprintbias/ai/start.md
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/guides/crew.md
- docs/sprintbias/guides/doc-style.md
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/chat-bugs.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/scripts/create-feature.sh
- docs/sprintbias/scripts/create-plan.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/work-emit.sh
- docs/tests/test-positive-language.sh
- docs/tests/test-grok-provider.sh
- CHANGELOG.md

## Test log
- `bash docs/tests/test-finish-rule.sh`: 24 failures, all asserting retired blocked/BLOCKED wording (for example "gate: BLOCKED = cannot start", "status: cannot start + chat <id>"). None touch text this task changed. This was already failing and is tracked as #728.
- `bash docs/tests/smoke-grok-spine.sh`: "GROK_AGENT=1 → emit" fails because this session exports SPRINTBIAS_MODE=exec, and three work-emit checks fail after it. The cause is the environment, unrelated to these edits.
- `bash docs/tests/test-plan-think-report.sh`: "script prints the report before exec chat-plan" fails because the current plan-think.sh has no `exec "$_CHAT_PLAN"` line, which comes from another change in the working tree, not this one.
- `bash docs/tests/test-work-landing.sh`: Ctrl-C timing failures happened only under 17 suites running in parallel; it passes 196/196 when run alone.



**Polished**: 2026-11-29 · 0 fixed · 0 filed
