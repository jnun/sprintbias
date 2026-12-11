# Task 808: Spawned workers get one consistent no-nesting instruction

**Feature**: none
**Created**: 2026-12-07
**Plan**: 60
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

A spawned worker can receive two instructions that disagree. A chain subagent (`_CONTINUE_INSTR` in chat.sh, `sprintbias_next_dep_resolution` in lib.sh) is told to do its work itself, then runs `./sprint.sh chat <id>`, whose emitted prompt ends with FINISH step 4: "Launch a NEW subagent … Launch each reported id the same way". In fast mode, `sprintbias_fast_rules` ("Start a subagent to build a missing piece") goes into every work-emit worker beside the no-spawn line. Under Grok (nesting depth one), a worker that follows the spawn line fails. The guard in test-polish-routing.sh checks whole files, so a second spawn site in a file that already carries one no-nesting call passes unseen, and it misses `sprintbias_subagent_parallel_dispatch` and spawns written as plain prose (chat-plan.sh fast block, chat-bugs.sh).

## Done when (automated)

- [x] A `chat` prompt emitted for a spawned chain worker (worker marker set) carries no launch line: FINISH step 4 reads "report the next id back to the session that spawned you", and no fast-mode "Start a subagent" line appears; checked on claude-code and grok-build, fast on and off: `bash docs/tests/test-polish-routing.sh`
- [x] The same `chat` prompt at top level (no marker) still launches the chain ("Launch each reported id the same way"): `bash docs/tests/test-polish-routing.sh`
- [x] The chain and dependency-handoff instructions (`_CONTINUE_INSTR` in chat.sh, `sprintbias_next_dep_resolution` in lib.sh) tell the worker to run `SPRINTBIAS_WORKER=1 ./sprint.sh chat <id>`: `bash docs/tests/test-polish-routing.sh`
- [x] The work-emit worker instruction carries the worker wording of the fast rules ("build a missing piece yourself"), with no "Start a subagent" line, when fast is on: `bash docs/tests/test-polish-routing.sh`
- [x] Every prompt that spawns subagents puts `sprintbias_subagent_no_nest` in the spawned worker's instruction, including the chat-plan.sh fast block ("hand it to a subagent") and chat-bugs.sh ("Sort reports in parallel with subagents"): `bash docs/tests/test-polish-routing.sh`
- [x] The guard checks each spawn site, not each file: every call to `sprintbias_subagent_own_fresh`, `sprintbias_subagent_spawn_phrase`, `sprintbias_subagent_parallel_dispatch`, and each prose spawn phrase (`subagent (Agent tool)`, `with subagents`, `FRESH subagent`) has `sprintbias_subagent_no_nest` within the same prompt string; a planted second site without it in a file that already has one fails the guard: `bash docs/tests/test-polish-routing.sh`
- [x] The suite's command checks still pass: `bash docs/tests/test-commands.sh`

## Signoff (human)

## Notes

- Decided: a worker knows it is a worker from the env var `SPRINTBIAS_WORKER=1`, set in the command the spawn instruction hands it (`SPRINTBIAS_WORKER=1 ./sprint.sh chat <id>`), because the same `chat` prompt serves the top-level session, which still launches the chain, and an env var is a deterministic shell check where a prompt line is a judgment call.
- Decided: `SPRINTBIAS_WORKER` stays internal (no help page, no manual entry), because only a spawn instruction sets it and a person never types it.
- Decided: `sprintbias_fast_rules` gives the worker wording when `SPRINTBIAS_WORKER=1` or when called with `worker` (work-emit.sh splices it into a subagent's instruction inside the orchestrator's prompt, where no env var reaches), because one function keeps the two wordings in step.
- Decided: exec-mode workers (work.sh, crew.sh) keep the full fast rules, because each runs as its own top-level CLI process and may spawn.
- Decided: the gate's parallel dispatch already carries `sprintbias_subagent_no_nest` (gate-lib.sh `sprintbias_gate_parallel`); the guard covers it with no code change there.
- Decided: the provider record gets the worker marker in KK-23, because CONTRIBUTING sends dual-host subagent behavior to provider-reality.md.

## References

docs/sprintbias/scripts/chat.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work-emit.sh
docs/guides/provider-reality.md

## Grounding

**Touching:** docs/sprintbias/scripts/chat.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/chat-plan.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/tests/test-polish-routing.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/chat-folder.sh, docs/tests/lib-work-stub.sh
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior; KK-23 nesting depth one, KU-15), `docs/guides/running-tests.md` (unit-script contract), `CONTRIBUTING.md` (keep surfaces in step: provider behavior and lib.sh prompt fragments)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (a lib.sh prompt fragment carries its output contract; provider behavior goes to provider-reality.md); `CLAUDE.md` → Guiding principles 4 (instruct positively: the worker line says "do it yourself, report the id back")
**Terms:**
- None.
**Conflicts:**
- provider-reality.md KK-23 says every fan-out carries the no-nesting rule and the chain worker reports the next id back, but the `chat` prompt a chain worker runs still ends with a launch line, and chat-plan.sh / chat-bugs.sh spawn in prose without the rule → the work makes the code match KK-23 and adds the worker marker to that row.

## Questions

**Status: READY**

### Already complete
- `sprintbias_subagent_no_nest` (lib.sh) exists and is spliced into the chain spawn (`_CONTINUE_INSTR`, chat.sh), the dependency handoff (`sprintbias_next_dep_resolution`, lib.sh), the work-emit worker and breaker, polish --break, and the gate's parallel dispatch (`sprintbias_gate_parallel`, gate-lib.sh).
- test-polish-routing.sh Test 12 checks per file (any file with a spawn helper must also call `sprintbias_subagent_no_nest`) and the chain lines; it passes today (136/136) because it checks whole files.

### Remaining work
- Add the `SPRINTBIAS_WORKER=1` marker: spawn instructions in chat.sh and lib.sh pass it on the `./sprint.sh chat` command; chat.sh reads it and swaps FINISH step 4 for "report the next id back".
- `sprintbias_fast_rules` gives the "build it yourself" wording under the marker or a `worker` arg; work-emit.sh uses the worker form.
- chat-plan.sh fast block and chat-bugs.sh carry `sprintbias_subagent_no_nest` in what their subagents are told.
- Rewrite the Test 12 guard to check each spawn site (helpers plus prose phrases, `sprintbias_subagent_parallel_dispatch` included) and add the worker/top-level prompt checks on both tiers, fast on and off.
- Update provider-reality.md KK-23 and add a `### Fixed` CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A spawned chain or dependency worker now runs `SPRINTBIAS_WORKER=1 ./sprint.sh chat <id>` and gets a prompt that reports the next id back with no spawn line, work's emitted workers get the "build it yourself" fast wording, chat-plan's fast block and the bug sweep carry the no-nesting rule, and the guard checks every spawn site against its own prompt string.

Tests run: `bash docs/tests/test-polish-routing.sh` (179/179), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-policy.sh` (265/265), `bash docs/tests/test-fast.sh` (140/140), `bash docs/tests/test-grok-provider.sh` (91/91), `bash docs/tests/test-proof.sh` (411/411).

New tests guard: Test 12 (per-site guard) catches a spawn helper call or prose spawn phrase whose outermost double-quoted prompt string lacks `sprintbias_subagent_no_nest`, including a planted second site in a file that already has one; Test 13 catches a chain worker prompt that still launches subagents or tells the worker "Start a subagent" (claude-code and grok-build, fast on and off), a top-level prompt that lost its chain launch, and a work-emit worker that gets the spawning fast wording.

### Decided
- Decided: `sprintbias_is_worker` (lib.sh) is the one check for the marker; `sprintbias_next_dep_resolution` also reads it, so a worker that lands in a folder sweep reports the dependency back instead of spawning, because the marker should mean the same thing everywhere.
- Decided: work-emit.sh always uses `sprintbias_fast_rules worker`, on the one-at-a-time tier too, because that tier has no subagent tool to start.
- Decided: work-emit.sh's orchestrator intro says "its own fresh subagent" in prose and the `sprintbias_subagent_own_fresh` call moved into step 2 beside the worker's no-nesting line; polish.sh folds its `_nest` line into `_how`, because the guard reads one prompt string per site and the emitted text is unchanged.
- Decided: the guard is a small python3 parser inside the test (outermost double-quoted strings, comments and heredocs dropped), because a whole-file grep cannot tell two sites apart and python3 is already a stated dependency.
- Decided: `sprintbias_subagent_spawn_phrase` drops its no-purpose branches (every caller passes a purpose), and the chat chain line reads "instructed:" for "with this instruction:", to keep lib.sh under its 6000-line cap and the chat prompt under its 1,100-word cap.

### Edges found
- caps: lib.sh line cap and the chat prompt word cap both tripped on the added lines; trimmed dead code and two words.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/work-emit.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/scripts/chat-bugs.sh
- docs/tests/test-polish-routing.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-polish-routing.sh · pass
