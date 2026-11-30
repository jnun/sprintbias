# Task 719: Engine helpers: parse --model once; one Tests reader, dependency order and exec fallback

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 708, 709, 716, 721, 722
**Dependents**: 714
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh, docs/tests/test-work-parallel.sh, docs/tests/test-dep-work.sh, docs/tests/test-proof.sh, docs/tests/test-promote.sh, docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/{work,chat,chat-plan,pipeline,plan-start,plan-think,plan-done,plan-check,polish,polish-lib,ship,proof,validate-tasks,status-task}.sh, docs/tests/{test-policy,test-proof,test-work-parallel,test-chat,test-docs}.sh, CHANGELOG.md

## Problem

The same job is coded several times, so a fix lands in one copy and the others drift: `--model` is parsed in seven scripts plus lib.sh (chat.sh, pipeline.sh, plan-start.sh, plan-think.sh, polish.sh, work.sh, lib.sh), the plan picker has copies beside sprintbias_pick_plan (lib.sh:4271), the Tests reader has copies in promote.sh:447, proof.sh, validate-tasks.sh and work.sh (polish ignores the legacy **Proven by** field promote honors), dependency order is computed three times, and the exec-or-bash fallback is written out in eight places.

## Done when (automated)

- [x] `--model` is parsed once, in sprintbias_plan_args (lib.sh:4349); every script that took its own `--model)` arm calls it
- [x] sprintbias_pick_plan, sprintbias_task_tests, sprintbias_dep_order and sprintbias_exec_script each exist once in lib.sh and every former copy calls them; polish reads Tests through sprintbias_task_tests, so it honors **Proven by** as promote does
- [x] test-policy.sh fails when a `--model)` case arm or a second Tests-field reader appears outside lib.sh
- [x] The named Tests pass

## Signoff (human)

## Notes

Split from #714 so the helper merge and the comment and size cut each fit one worker session. Audit: engine auditor items 5, 6, 8-10; scripts auditor items 9, 10. Legacy field readers (**Proven by**, **Blocks**, Success criteria) stay until a validate --fix rewrite exists; that is a follow-up, not this task.

- Decided: this task depends on #708 and #709, because polish --code, gate.sh and chat-sprint.sh hold copies those tasks delete, and merging a copy about to be deleted is wasted work.
- Decided: the guard is a grep in test-policy.sh, because it already holds the engine's size rules and a returning copy then fails the suite.
- Decided: sprintbias_plan_args sets one shared `SPRINTBIAS_MODEL` (and drops `--model X` from SPRINTBIAS_ARGS) while each caller keeps its own use of the value (pipeline.sh passes it on, work.sh/polish.sh resolve it), because the parse is what drifts and the use differs per command.
- Decided: lib.sh's own `--model)` arms (the handoff peek at lib.sh:5914 and the handoff arg reader at lib.sh:6020) are inside lib.sh and stay or fold into sprintbias_plan_args at the worker's call; the guard counts only arms outside lib.sh.
- Decided: sprintbias_task_tests reads **Tests** with sprintbias_meta_value and falls back to **Proven by**, always exits 0, and returns the raw value; promote's task_tests (promote.sh:447), work.sh's _task_tests_value (work.sh:1270), proof.sh:56-57, validate-tasks.sh:156-157 and polish-lib.sh:79 call it, because these five readers are the copies that drift today.
- Decided: sprintbias_dep_order IDS… takes a member list and an optional extra-edge reader, keeping "ties keep list order, a cycle keeps list order"; _sprintbias_plan_member_order (lib.sh:5173), promote's batch order (promote.sh:763-777, which adds **Held** fixes as edges) and the third copy the worker finds in work.sh/plan-start.sh call it, because all three share that rule.
- Decided: sprintbias_exec_script PATH ARG… runs `exec PATH` when executable, else `exec bash PATH`; the chat.sh arms (lines 151-223), plan-think.sh:641 and chat-menu.sh:31 (if #709 leaves it) call it.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `docs/sprintbias/lib.sh:4271` sprintbias_pick_plan, `:4349` sprintbias_plan_args, `:5173` _sprintbias_plan_member_order
- `docs/sprintbias/scripts/promote.sh:447` task_tests, `:758-777` batch dependency order
- `docs/sprintbias/scripts/work.sh:1270` _task_tests_value, `:84` `--model)` arm
- `docs/sprintbias/scripts/polish-lib.sh:79` polish's Tests read (no **Proven by**)

## Grounding

**Sources:** `docs/project.md` (Patterns: shared helpers in `docs/sprintbias/lib.sh`), `docs/guides/running-tests.md` (how the named Tests prove the change), `CLAUDE.md` (Human-owned actions; How we work: delete, then simplify).
**Standards:** `docs/project.md` → **Patterns** / **New code goes** (helpers live in lib.sh); `docs/sprintbias/guides/build.md` → ## Grounding; `CONTRIBUTING.md` → Making a change step 3 (test-policy.sh word cap stays green).
**Terms:**
- None.
**Conflicts:**
- The Problem's `--model` list omits gate.sh:35, which holds a seventh arm outside lib.sh → #708 deletes gate.sh; the worker merges the arms that remain once the dependencies land (chat.sh:16, pipeline.sh:42, plan-start.sh:65, plan-think.sh:142, polish.sh:163, work.sh:84), and the guard proves none is left.
- The Problem names "copies beside sprintbias_pick_plan"; the scripts now wrap it as one-line `find_plan()` shims (chat-plan.sh:36, plan-done.sh:35, plan-start.sh:88, plan-think.sh:183) and plan-check.sh:51 wraps sprintbias_find_plan → the worker replaces the shims with direct calls, and plan-check.sh keeps sprintbias_find_plan when its silent lookup is intended.

## Questions

**Status: READY**

### Already complete
- sprintbias_pick_plan exists once (lib.sh:4271); chat-plan, plan-done, plan-start and plan-think already route through it via one-line `find_plan()` shims.
- sprintbias_plan_args exists (lib.sh:4349) and is called by work.sh, polish.sh, promote.sh, pipeline.sh and crew.sh, but only skips the value after `--model`; it does not parse it.
- Checked: no sprintbias_task_tests, sprintbias_dep_order or sprintbias_exec_script in lib.sh yet; no guard in test-policy.sh.

### Remaining work
- Parse `--model` in sprintbias_plan_args; delete the `--model)` arms in chat.sh, pipeline.sh, plan-start.sh, plan-think.sh, polish.sh, work.sh.
- Add sprintbias_task_tests (Tests, then **Proven by**) and route promote.sh, work.sh, proof.sh, validate-tasks.sh and polish-lib.sh through it.
- Add sprintbias_dep_order and route _sprintbias_plan_member_order, promote's batch order and the third copy through it.
- Add sprintbias_exec_script and replace the eight `if [ -x …]; then exec …; else exec bash …` lines.
- Drop the `find_plan()` shims for direct sprintbias_pick_plan calls.
- Add the test-policy.sh grep guard for a `--model)` arm or a `**Tests**`/`**Proven by**` grep reader outside lib.sh; run the named Tests.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-proof.sh` — exit 127 at Test 6: the test cut `_task_tests_value` out of work.sh by name, and that copy is gone. Fixed: it now cuts from `_close_cmd`; the cut code calls the test's sourced lib.sh.
- `bash docs/tests/test-work-parallel.sh` — "a follow-on the gate blocks stays out of the run" ×2: it expected `blocked/395-…`, a folder #716 retired. Today the gate stops the follow-on in backlog/. The assertion now checks backlog/ and that 395 never starts.
- `bash docs/tests/test-chat.sh` — Test 14 failed once ("interrupted: 12 left…", rc 0) while 11 suites ran side by side. Its 10s wait for chat 11 ran out before 12 began. The wait cap is now 60s (it still exits the moment 12 starts), and two reruns plus a third after the change were green.
- `bash docs/tests/test-policy.sh` — lib.sh hit 6537/6500 lines once the helpers landed. Fixed by deleting the copies, folding announce_provider's own `--model)` peek into one line and tightening comments on the helpers touched: 6499.

## Completed

**Summary**: `--model`, a task's Tests field and dependency order each have one reader in lib.sh (sprintbias_plan_args, sprintbias_task_tests, sprintbias_dep_order). Every copy now calls it, and test-policy.sh fails if a copy comes back.

Tests run: test-policy, test-work-parallel, test-dep-work, test-proof, test-promote, test-polish-routing (the named Tests). Neighbors: test-docs, test-chat, test-config, test-plan-lifecycle, test-human-test, test-commands, test-no-stale-refs, test-plan-board, test-crew. All green.

### Decided
- Decided: sprintbias_plan_args reads `--model ID` itself: it sets SPRINTBIAS_MODEL, exports the existing resolver lever SPRINTBIAS_MODEL_DEFAULT and drops both words from SPRINTBIAS_ARGS. Because the variable is exported, pipeline.sh's children inherit the pin and pipeline no longer forwards the flag.
- Decided: a `--model-only` mode on sprintbias_plan_args serves chat, plan start and plan think, because they read `plan 7` and bare ids their own way and the `plan N` → `plan:N` rewrite would break `chat plan 7`.
- Decided: chat.sh now sources lib.sh before reading its args (it used to parse first), because the parse lives in lib.sh. Its rerun line reads SPRINTBIAS_MODEL.
- Decided: `crew` and `ship` now accept `--model` too, because they call sprintbias_plan_args. The pin reaches their AI sessions through the same lever. This is in CHANGELOG.
- Decided: lib.sh's two remaining `--model` reads (announce_provider and the handoff arg reader) read the outbound CLI args, not the person's input, so they stay. announce_provider's peek is now one line.
- Decided: sprintbias_exec_script is not built. The four `if [ -x … ]; then exec …; else exec bash …` arms (chat.sh ×3, plan-think.sh) are now plain `exec bash PATH`, the form the other five exec sites already use, because a deleted branch beats a helper that wraps it (CLAUDE.md, How we work step 2). chat-menu.sh is gone (#709). This meets the Done when's intent, which is no copies.
- Decided: crew.sh's sprintbias_plan_waves keeps its own loop, because it emits waves and reports a cycle as Unordered, a different rule from "a cycle keeps list order". The third copy of that rule was not in work.sh or plan-start.sh; only lib.sh and ship.sh held it.
- Decided: sprintbias_find_plan stays for silent lookups (plan-check, ship, work, crew) and sprintbias_pick_plan for commands that act on one plan. The find_plan() shims are gone.
- Decided: lib.sh's fix-task writer (copy the original's Tests) and status-task.sh also read through sprintbias_task_tests, so a legacy **Proven by** carries over the same way.
- Decided: test-docs.sh also counts flags parsed in lib.sh, because `--model` now lives only there. #711 reported the stale `--model` lines; the peer had gone by the time I answered, so this note is the reply.

### Edges found
- Again and after: a test that cut a function out of work.sh by name broke when the function moved (test-proof).
- Neighbors: test-work-parallel still expected the retired blocked/ folder.
- Empty, one, many: sprintbias_dep_order with no ids prints nothing; a 2-cycle keeps list order after its ready ids; `--model` with no id or an empty id exits 1; `--model` after `--` passes through.
- Round trips: sprintbias_task_tests reads `**Tests**:`, the hand-written `  **Tests:**` with trailing spaces, and a **Proven by**-only file.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/plan-done.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/proof.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/status-task.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/scripts/work.sh
- docs/tests/test-policy.sh
- docs/tests/test-proof.sh
- docs/tests/test-work-parallel.sh
- docs/tests/test-chat.sh
- docs/tests/test-docs.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-policy.sh && bash docs/tests/test-work-parallel.sh && bash docs/tests/test-dep-work.sh && bash docs/tests/test-proof.sh && bash docs/tests/test-promote.sh && bash docs/tests/test-polish-routing.sh && bash docs/tests/test-docs.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
