# Task 708: Retire the duplicate judges: the gate command, polish --code and promote --audit

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: 710, 712, 719
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-polish-routing.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-policy.sh, docs/tests/test-checks.sh, docs/tests/test-finish-rule.sh, docs/tests/test-grok-provider.sh, docs/tests/test-next-action.sh, docs/tests/test-config.sh, docs/tests/test-session-result.sh, docs/tests/test-rules-checked.sh, docs/tests/test-run-journal.sh, docs/tests/test-session-handoff.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/gate.sh, docs/sprintbias/help/gate.md, docs/sprintbias/ai/accept.md, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/config.sh, docs/sprintbias/help/polish.md, docs/sprintbias/help/promote.md, docs/sprintbias/help/plan.md, docs/sprintbias/help/work.md, docs/sprintbias/help/config.md, docs/sprintbias/help/_registry, docs/sprintbias/config, docs/sprintbias/lib.sh, docs/sprintbias/guides/crew.md, docs/sprintbias/guides/use_chat.md, docs/sprintbias/ai/crew-setup.md, sprint.sh, setup.sh, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/guides/claude-provider-tier.md, docs/guides/grok-provider-tier.md, docs/tests/*

## Problem

Three off-path AI judges repeat the main path: `gate` (registry:33 calls it "not the happy path"; work and plan start already gate through gate-lib.sh), `polish --code` (the old fixer/verifier loop nothing calls, polish.sh:10-210 and :433-1114; polish's audit lanes and the breaker do the job) and `promote --audit [--move]` (promote.sh:196-258, :882-1126, a third judge beside the breaker and polish). Together ~1,470 lines plus prompts, help and model roles. `work N` on an unvetted next/ task tells the user to run `gate` (work.sh:550).

## Done when (automated)

- [x] gate.sh, help/gate.md and the gate registry row are deleted; gate-lib.sh stays for work and plan start; `work N` on an unvetted next/ task gates it inline through gate-lib.sh instead of pointing at `gate` (test-plan-lifecycle.sh covers it with the stub CLI)
- [x] polish.sh's --code mode, the CODE_AUDIT role, AUDIT_MAX_PASSES / MAX_PASSES and their help lines are deleted; `polish <id>` covers one task
- [x] promote --audit / --move, ai/accept.md and the ACCEPT role (MODEL_ACCEPT) are deleted; promote keeps Tests, --accept, --reject, plan:N and its breaker for tasks in no plan
- [x] `./sprint.sh gate` prints `gate is retired: use ./sprint.sh work <id>` and `polish --code` / `promote --audit` print their live form, each on one line with exit 1, checked in test-command-matrix-smoke.sh
- [x] Every message that named a retired form names the live one (`grep -rn 'sprint.sh gate\|--code\|promote --audit' docs/sprintbias DOCUMENTATION.md GETSTARTED.md` finds none); the deleted files are in setup.sh's RETIRED_FRAMEWORK_FILES and the deleted keys in its dead-key strip
- [x] Tests that pinned a retired form follow it: test-audit-code.sh (polish --code) is deleted, test-checks.sh drops its `promote --audit --move` case, test-finish-rule.sh reads the blocked labels from gate-lib.sh, test-grok-provider.sh drops CODE_AUDIT and test-promote.sh drops `--audit` (`bash docs/tests/test-checks.sh`, `bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-grok-provider.sh`)
- [x] The named Tests, `./sprint.sh validate --commands` and `--docs` pass

## Signoff (human)

- Run `./sprint.sh work <id>` on a next/ task with no READY stamp and read the output: it gates the task and goes on, with no mention of `gate`.

## Notes

Audit: engine auditor items 1-3, help auditor items 9, 11, 13. Also: promote's own breaker copy (promote.sh 1127-1157) only catches hand-moved tasks with BREAK=plan; drop it and --no-break if the tests agree (engine item 7).

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: promote's breaker and --no-break stay, because under BREAK=plan (config:70) it is the only breaker for a task in no plan (promote.sh:1133-1135, sprintbias_break_task), not a copy for hand-moved tasks.
- Decided: the AUDIT role stays until #710, because plan-why.sh:59 still resolves it; #705's role-set check removes it when its last caller goes.
- Decided: `work N` on an unvetted next/ task runs gate-lib.sh's review on that one task and works it when it stamps READY (demoted otherwise, as plan start does), because work already gates prerequisites that way (work.sh:535-539) and a pointer to a retired command is a dead end.
- Decided: the learning demos follow the code: learning/gate.py and its `--demo` mapping go, and polish.py / promote.py lose their `--code` / `--audit` scenes, because a demo of a retired form fails the stale-refs grep; #706 deleting the rest later is harmless overlap, not a dependency.
- Decided: maintainer guides (provider-reality.md, claude-/grok-provider-tier.md, command-matrix.md) drop the CODE_AUDIT and ACCEPT roles and the gate row in the same change, because CONTRIBUTING.md step 3 keeps those surfaces in step.
- Consequence: `./sprint.sh gate`, `polish --code` and `promote --audit [--move]` are gone and each prints its live form, was three extra judges a person could run off the main path, because work, plan start, polish and the breaker already judge every task.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `sprint.sh:842-845` — the retired-command pattern to follow; `docs/tests/test-command-matrix-smoke.sh:337-350` — its check loop
- `docs/sprintbias/scripts/work.sh:546-552` — the unvetted next/ hold that names `gate`
- `docs/sprintbias/scripts/chat-sprint.sh:220`, `plan-start.sh:9,39`, `lib.sh:888,6389` — other text naming a retired form
- `setup.sh:1747` — RETIRED_FRAMEWORK_FILES

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surfaces cross-check), `DOCUMENTATION.md` (manual), `docs/guides/provider-reality.md` (model roles per provider), `CONTRIBUTING.md` (what ships, surfaces kept in step), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CONTRIBUTING.md` → ## Making a change step 3 (a retired command updates registry, help, manual and command-matrix together); `sprint.sh:842-845` retired-command form (`<cmd> is retired: use <live>`, one line, exit 1); `CLAUDE.md` → ## How we work (delete the part)
**Terms:**
- None.
**Conflicts:**
- The stale-refs grep in Done when matches any `--code`, which can hit unrelated text (e.g. a `--code` in another tool's flags) → the work rewords or confirms each hit; only retired-form mentions must go.
- `DOCUMENTATION.md:393` says "the gate writes each task's ## Grounding" — "gate" there is the review step in work/plan start, not the command → it stays; only `./sprint.sh gate` mentions go.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `scripts/gate.sh`, `help/gate.md` and the registry row (`_registry:33`) still exist; `work.sh:550` still says `Vet it: ./sprint.sh gate`.
- `polish.sh` still carries `--code` (lines 10, 141, 152, 384-1114), `CODE_AUDIT` (:452) and `MAX_PASSES` / `SPRINTBIAS_AUDIT_MAX_PASSES` (:126).
- `promote.sh` still parses `--audit` / `--move` (:196-258) and runs the accept judge (:878-1126); `ai/accept.md` exists.
- `sprint.sh:842-845` and `test-command-matrix-smoke.sh:337` have the retired pattern for align/newtest/deps/split only.

### Remaining work
- Delete gate.sh, help/gate.md and the registry row; `work N` gates an unvetted next/ task inline through gate-lib.sh; fix the gate pointers in chat-sprint.sh, plan-start.sh comments and the `--demo` mapping.
- Strip polish `--code`, CODE_AUDIT, AUDIT_MAX_PASSES / MAX_PASSES and their help/config lines; keep `polish <id>`, the audit lanes and `--break`.
- Strip promote `--audit` / `--move`, ai/accept.md and MODEL_ACCEPT (config, model.sh, help/model.md, lib.sh); keep Tests, `--accept`, `--reject`, plan:N, the breaker and `--no-break`.
- Add `gate`, `polish --code` and `promote --audit` retired lines to sprint.sh and the smoke loop.
- List the deleted files in setup.sh's RETIRED_FRAMEWORK_FILES and the dead keys in its strip; update the manual, GETSTARTED, command-matrix and provider guides; update or delete the tests that pinned the retired forms; add a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `gate`, `polish --code` and `promote --audit [--move]` are deleted and each prints its live form; `work <id>` on an unvetted next/ task now gates it through gate-lib.sh and works it when it grades READY.

Tests run: the 9 named Tests plus test-next-action, test-config, test-session-result, test-rules-checked, test-run-journal, test-session-handoff and test-work-landing (all green); `./sprint.sh validate`, `validate --commands`, `validate --docs` pass; the Done when grep finds none; a fresh `setup.sh` install, then a re-run over a config holding the dead keys and a stray gate.sh, strips both. Full suite (`bash docs/tests/run-all.sh`): 57 of 61 green on the first run; test-consequences, test-profile and test-plan-board pinned the deleted currency block or promote's prompt and now pass; test-manual-lean fails on work from before this task, filed as #727.

### Decided

- Consequence: `./sprint.sh gate`, `polish --code` and `promote --audit [--move]` are gone and each prints its live form, was three extra judges a person could run off the main path, because work, plan start, polish and the breaker already judge every task.
- Consequence: the config keys `MODEL_CODE_AUDIT`, `MODEL_ACCEPT` and `AUDIT_MAX_PASSES` are gone (`config set` refuses them; setup.sh strips them with their shipped comments), was three settings for the retired passes, because nothing reads them.
- Decided: the `polish --code` and `promote --audit|--move` retired lines live in `cmd_polish` / `cmd_promote` in sprint.sh, matching any argument exactly, because the Done when grep covers docs/sprintbias (a retired line inside polish.sh would name `--code`), the dispatch arm must stay one line for `validate --commands`, and an exact match leaves a `--reject` report that mentions `--move` alone.
- Decided: `work <id>` routes the gate's verdict through one `_gate_route` helper shared by the backlog/blocked and unvetted next/ branches, because both branches printed the same four outcomes and work.sh sits at its 2,900-line cap.
- Decided: `sprintbias_change_manifest`, `sprintbias_run_hint` and polish's `sprintbias_currency_block` are deleted, because polish --code was their only caller.
- Decided: test-session-result, test-rules-checked, test-session-handoff, test-next-action, test-policy, test-config and test-run-journal drop their retired-form cases; test-run-journal checks the polish journal through `polish --break`, and smoke-grok-spine checks the multi-member gate wording by calling `sprintbias_gate_parallel` directly (was `gate --force`, state-dependent), because the code those cases pinned is gone and the live paths keep their coverage.
- Decided: fixed the breaker's journal events, which carried an empty `task`, by setting `SPRINTBIAS_SESSION_TASK` from the task file in `sprintbias_break_run`, because `polish --break`'s journal should name its task like every other session.
- Decided: fixed test-finish-rule's two `chat sprint` checks, which still read the retired chat-sprint.sh prompt, to the live chat-folder sweep wording, because bare `chat` now runs that sweep (an earlier change in this plan retired chat-sprint.sh).
- Decided: test-consequences, test-plan-board and test-profile drop their currency-block and promote-prompt cases, and test-consequences sources gate-lib.sh so `_task_calls` finds `sprintbias_grounding_conflicts`, because those cases pinned code this task deleted.
- Decided: the dated 2026-08-20 provider-reality entry for `promote --audit` stays as history, and a 2026-11-29 entry records the retirement, because that section is a dated log.

### Assumptions

- A person who typed `gate next` to re-gate the queue now runs `work <id>` (one task) or `plan start N` (a plan); bare `work` already skips unvetted next/ tasks.

### Edges found

- Round trip: `promote --reject 5 "use --move here"` must not trip the retired `--move` line; the exact-argument match leaves it alone.
- Neighbor: polish --code was the only caller of three lib/polish helpers; they would have been dead code.
- Again and after: `setup.sh` re-run over an old config carrying `MODEL_CODE_AUDIT=x`, `AUDIT_MAX_PASSES=2`, `MODEL_ACCEPT=` and the `# Code audit max iterative passes` comment strips all four lines; a stray gate.sh is removed.
- Neighbor: the gate demands a Done when with a backticked command and a ## Grounding section; the `work <id>` test fixture carries both, or the gate stamps BLOCKED.

### Notes for the maintainer

- test-manual-lean fails on work that came before this task: DOCUMENTATION.md is 4016 words (HEAD 3,874; this task only removed words) and its `help fast:` checks read the retired help/fast.md. Filed as #727 (Plan 48).

- `smoke-grok-spine.sh` fails `GROK_AGENT=1 → emit` in this session's environment (AI-mode detection, untouched here); its section 5 passes.
- test-work-landing uses a machine-wide `pgrep`: two copies at once fail each other's Ctrl-C cases (seen while a stray earlier run overlapped). It passes alone.

### Doc follow-ups
- `docs/sprintbias/guides/build.md` — ## Session result lists "promote's done check" and its `unmet` field among deciding sessions; that check is retired, so the list should read gate, breaker and the polish audit.
- `docs/project.md` — two ## Known edges lines (#541, #556) name `promote --audit --move`; refresh the map with `./sprint.sh profile` so they describe the live promote checks.

### Files changed
- docs/sprintbias/scripts/gate.sh (deleted)
- docs/sprintbias/help/gate.md (deleted)
- docs/sprintbias/ai/accept.md (deleted)
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/promote.sh
- docs/sprintbias/scripts/config.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/promote.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/work.md
- docs/sprintbias/help/config.md
- docs/sprintbias/config
- docs/sprintbias/lib.sh
- docs/sprintbias/guides/crew.md
- docs/sprintbias/guides/use_chat.md
- docs/sprintbias/ai/crew-setup.md
- sprint.sh
- setup.sh
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/guides/claude-provider-tier.md
- docs/guides/grok-provider-tier.md
- docs/tests/test-audit-code.sh (deleted)
- docs/tests/test-command-matrix-smoke.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-promote.sh
- docs/tests/test-checks.sh
- docs/tests/test-finish-rule.sh
- docs/tests/test-grok-provider.sh
- docs/tests/test-policy.sh
- docs/tests/test-next-action.sh
- docs/tests/test-config.sh
- docs/tests/test-session-result.sh
- docs/tests/test-rules-checked.sh
- docs/tests/test-run-journal.sh
- docs/tests/test-session-handoff.sh
- docs/tests/test-work-landing.sh
- docs/tests/smoke-grok-spine.sh
- docs/tests/user-testing.md
- docs/tests/test-consequences.sh
- docs/tests/test-profile.sh
- docs/tests/test-plan-board.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-promote.sh; bash docs/tests/test-polish-routing.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-command-matrix-smoke.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-checks.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-grok-provider.sh; bash docs/tests/test-next-action.sh; bash docs/tests/test-config.sh; bash docs/tests/test-session-result.sh; bash docs/tests/test-rules-checked.sh; bash docs/tests/test-run-journal.sh; bash docs/tests/test-session-handoff.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
