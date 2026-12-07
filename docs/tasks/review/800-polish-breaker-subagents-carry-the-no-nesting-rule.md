# Task 800: Polish breaker subagents carry the no-nesting rule

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`polish --break` in emit mode tells the driver to launch one fresh subagent per task (`sprintbias_subagent_own_fresh polish` in `docs/sprintbias/scripts/polish.sh`), but that subagent's instruction leaves out `sprintbias_subagent_no_nest`, the rule that a spawned worker does its work itself. The work and gate fan-outs (`work-emit.sh`, `gate-lib.sh`) include it. Under Grok, where nesting depth is one, a breaker subagent that re-spawns fails, and under Claude it multiplies cost.

## Done when (automated)

- [x] The emit-mode breaker prompt carries the `sprintbias_subagent_no_nest` line when it fans out to subagents: `bash docs/tests/test-polish-routing.sh`
- [x] Every script that builds a fan-out prompt (one that calls `sprintbias_subagent_own_fresh` or launches a "FRESH subagent") also calls `sprintbias_subagent_no_nest`, so the next fan-out cannot ship without it: `bash docs/tests/test-polish-routing.sh`
- [x] Subagents launched through `sprintbias_subagent_spawn_phrase` (the `chat` chain in `chat.sh` and the dependency subagents in `lib.sh`) carry the no-nesting rule, and the guard above covers that phrase too: `bash docs/tests/test-polish-routing.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Decided: put `$(sprintbias_subagent_no_nest)` at the head of the breaker instruction inside the `---` fence in the orchestration branch only, because the one-at-a-time branch spawns nothing.
- Decided: the "every fan-out" guard is a text check over `docs/sprintbias/scripts/*.sh` in `test-polish-routing.sh`, because a pure grep is cheap and fails the moment a new fan-out forgets the rule.
- Decided: the guard scans `docs/sprintbias/lib.sh` as well as `docs/sprintbias/scripts/*.sh`, skipping the helper definitions themselves, because `sprintbias_next_dep_resolution` in `lib.sh` builds a fan-out through `sprintbias_subagent_spawn_phrase`.
- Decided: a chain subagent (the `chat` handoff in `chat.sh`, the dependency handoff in `sprintbias_next_dep_resolution`) carries the no-nesting rule and reports the next task id back instead of launching it; the session that spawned it launches the next one, because the `chat` prompt that subagent runs also asks for a spawn, and depth one makes the parent the only safe launcher.
- Decided: the emit-mode test runs `polish.sh --break` with `SPRINTBIAS_MODE=emit` and a tier forced to `claude-code`, then `grok-build`, and checks the tier's no-nesting sentence in the printed prompt; the one-at-a-time branch (a non-orchestrating tier) prints no no-nesting line.

## References

docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/chat.sh
docs/guides/provider-reality.md

## Grounding

**Touching:** docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/lib.sh, docs/tests/test-polish-routing.sh, docs/guides/provider-reality.md
**Uses:** docs/tests/lib-work-stub.sh, docs/tests/test-grok-provider.sh, docs/tests/test-policy.sh
**Sources:** `CONTRIBUTING.md` (repo map and change steps: provider behavior goes in `docs/guides/provider-reality.md`, a `lib.sh` prompt fragment stays under the `test-policy.sh` word cap), `docs/guides/running-tests.md` (unit-script contract for `test-polish-routing.sh`)
**Standards:** `docs/guides/provider-reality.md` → KK-23 (a worker does its work itself; every fan-out puts `sprintbias_subagent_no_nest` in its worker instruction); `docs/sprintbias/guides/build.md` → ## Session result (the breaker's result shape stays as it is)
**Terms:**
- None. The project map lists no glossary.
**Conflicts:**
- `docs/guides/provider-reality.md` KK-23, KK-28 and KU-15 already say every fan-out carries `sprintbias_subagent_no_nest` since #800, and `polish.sh`, `chat.sh` and `lib.sh` do not yet → the work makes the code match the guide, and widens KK-23 to name the `chat` chain and dependency handoffs.
- The chain subagent's instruction runs `./sprint.sh chat <id>`, whose emitted prompt asks it to launch the next subagent, against the no-nesting rule → the chain worker reports the next id back and its parent launches it (see Notes).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_subagent_no_nest` exists in `docs/sprintbias/lib.sh` with Claude and Grok wording; `work-emit.sh` (both fan-outs) and `gate-lib.sh` call it.
- `polish.sh` `--break` emit branch calls `sprintbias_subagent_own_fresh polish` with no no-nesting line inside the `---` fence.
- `chat.sh` `_CONTINUE_INSTR` and `sprintbias_next_dep_resolution` in `lib.sh` spawn through `sprintbias_subagent_spawn_phrase` with no no-nesting line.
- `docs/tests/test-polish-routing.sh` covers exec-mode routing only; it has no emit `--break` check and no fan-out guard.

### Remaining work
- Add `$(sprintbias_subagent_no_nest)` to the breaker instruction in the orchestration branch of `polish.sh --break`.
- Add the no-nesting rule, plus "report the next id back", to the chain instructions in `chat.sh` and `sprintbias_next_dep_resolution`, and have the parent launch the reported next id.
- In `test-polish-routing.sh`: an emit `--break` check per tier, and a guard over `scripts/*.sh` and `lib.sh` that fails any file calling `sprintbias_subagent_own_fresh`, `sprintbias_subagent_spawn_phrase` or writing "FRESH subagent" without `sprintbias_subagent_no_nest`.
- Update KK-23 in `docs/guides/provider-reality.md` to name the chain handoffs; keep `bash docs/tests/test-policy.sh` and `bash docs/tests/test-grok-provider.sh` passing.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The `polish --break` fan-out, the `chat` chain and the backlog-dependency handoff now put `sprintbias_subagent_no_nest` in their subagent's instruction, chain subagents report the next id back for the parent to launch, and `test-polish-routing.sh` fails any fan-out script that leaves the rule out.

Tests run: `bash docs/tests/test-polish-routing.sh` (136 pass), `bash docs/tests/test-chat.sh` (320 pass), `bash docs/tests/test-grok-provider.sh` (75 pass), `bash docs/tests/test-policy.sh` (258 pass, 2 fail in files this task does not touch: the `lib.sh` comment block at `sprintbias_file_fix_task` and `help/ship.md` over 1,100 words, both from other work in progress).

New tests (Test 12 in `test-polish-routing.sh`) guard: the emit `--break` prompt carries the tier's no-nesting sentence on `claude-code` and `grok-build`, and none on a one-at-a-time tier; every file in `scripts/*.sh` and `lib.sh` that builds a fan-out prompt (`sprintbias_subagent_own_fresh`, `sprintbias_subagent_spawn_phrase`, "FRESH subagent") also calls `sprintbias_subagent_no_nest` (proven red by removing the rule from `polish.sh`: 3 failures); both chain handoffs carry the rule, report the next id, and have the parent launch each link.

### Decided
- Decided: the breaker's no-nesting line sits at the head of the `---` fenced rule, set only in the orchestration branch, because the one-at-a-time branch spawns nothing.
- Decided: a chain subagent reports "the next id it names" and the parent "launches each reported id the same way", because the `chat` prompt the subagent runs also asks for a spawn, and depth one leaves the parent as the only safe launcher.
- Decided: trimmed three phrases in the `chat` prompt (": the fastest good outcome", "in a few sentences", "(typically 3–7)") to keep it under the `test-policy.sh` 1,100-word budget after adding the no-nesting sentence, because each repeated or softened a rule the prompt already states.

### Edges found
- test: `printf … | grep -q` under `pipefail` broke the pipe on the long `lib.sh` body and silently skipped it in the guard; the guard reads through here-strings instead.

### Files changed
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/lib.sh
- docs/tests/test-polish-routing.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-polish-routing.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
