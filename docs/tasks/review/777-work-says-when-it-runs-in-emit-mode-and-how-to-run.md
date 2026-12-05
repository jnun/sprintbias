# Task 777: Work says when it runs in emit mode and how to run the pipeline itself

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-dep-work.sh, docs/tests/test-docs.sh
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

`work` run from inside an agent session switches to emit mode. It prints prompts for the host agent and stops. A person reading the output can think the run did nothing. They need to see which mode ran and how to run the pipeline itself.

## Done when (automated)

- [x] `SPRINTBIAS_MODE=emit ./sprint.sh work <id>` prints, as its first output line, one line that says the run is in emit mode (prompts for the agent running this session) and names the command that runs the pipeline itself: `SPRINTBIAS_MODE=exec ./sprint.sh work …` with the run's own arguments. New assertions in `bash docs/tests/test-dep-work.sh` (it already runs work in emit mode).
- [x] When emit was picked because no AI CLI is on PATH (not an agent session), that line names the missing CLI and `./sprint.sh config` in place of the exec command. Assertion in `bash docs/tests/test-dep-work.sh` with the agent-session markers unset and `SPRINTBIAS_CLI` set to a name not on PATH.
- [x] Exec mode and `--dry-run` print no emit line. Assertions in `bash docs/tests/test-dep-work.sh`.
- [x] `help/work.md` explains the two modes in two sentences, naming `SPRINTBIAS_MODE=exec`; the help surfaces still agree. `bash docs/tests/test-docs.sh` and `bash docs/tests/test-commands.sh`.

## Signoff (human)

## Notes

- Consequence: `work` output gains one first line in emit mode, `▸ Emit mode: …`, was none (the mode showed only in the long-run provider banner, which emit never prints), because a person reading emit output could think the run did nothing.
- Decided: the line prints once, right after the mode is resolved in work's preflight and before any queue or gate output, because "first line" is what a reader sees and every emit path (gate, prereqs, plan start, queue) passes through preflight.
- Decided: the exec hint repeats the run's own arguments (`SPRINTBIAS_MODE=exec ./sprint.sh work 311`), because a copy-paste command beats a generic one.
- Decided: when emit was chosen for lack of a CLI, the line says so and points at `./sprint.sh config`, because `SPRINTBIAS_MODE=exec` would fail there.
- Decided: `--dry-run` skips the line, because a dry run prints no prompts.
- Decided: tests live in `test-dep-work.sh`, not `test-commands.sh`, because `test-commands.sh` checks command surfaces and `test-dep-work.sh` already drives work in emit mode.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/lib.sh (sprintbias_ai_mode)
docs/sprintbias/help/work.md
docs/tests/test-dep-work.sh
docs/guides/provider-reality.md (KK-02, KK-04)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-dep-work.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work-emit.sh, docs/tests/lib-work-stub.sh

**Sources:** `docs/sprintbias/help/_registry` (command catalog; work's help page), `docs/guides/provider-reality.md` (emit vs exec, mode override KK-02/KK-04), `DOCUMENTATION.md` (glossary: emit), `docs/guides/running-tests.md` (how the change is proven)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help-page wording; root `CLAUDE.md` → Guiding principles (common language, instruct positively) for the new output line.
**Terms:**
- **emit** — "**emit** is sprint.sh handing its prompt to the agent already running it."
- exec — not in the glossary; read as "sprint.sh runs the AI CLI itself", as `provider-reality.md` KK-02 uses it. Suggest adding it beside **emit** (Doc follow-up).
**Conflicts:**
- Task named `test-commands.sh` as the proof for the emit line; that script checks command surfaces, not run output → the proof moves to `test-dep-work.sh`; `test-commands.sh` still runs for the help change.
- The provider banner (`sprintbias_announce_provider`) already prints the mode, but only before long exec runs → left as is; the new line covers emit.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_ai_mode` (lib.sh) resolves emit/exec with `SPRINTBIAS_MODE` override; work.sh sets `AI_MODE` in preflight but prints no mode line before emitting.
- `sprintbias_announce_provider` prints `mode:` only ahead of exec runs; `sprintbias_emit_prompt` prints a "run the following in this session" header, not the mode or the exec path.
- `help/work.md` ends with one sentence on sessions vs terminal, no `SPRINTBIAS_MODE=exec`.

### Remaining work
- Print the emit-mode first line in work.sh preflight (agent session → exec command with the run's args; no CLI → name the CLI and `./sprint.sh config`); none in exec or `--dry-run`.
- Rewrite help/work.md's closing mode sentence into two sentences naming `SPRINTBIAS_MODE=exec`.
- Add the assertions to test-dep-work.sh; one CHANGELOG bullet under Unreleased.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `work` in emit mode now prints, as its first line, that its prompts are for the session's agent and the exec command with the run's own arguments (or, with no AI CLI on PATH, the missing CLI and `./sprint.sh config`); exec and `--dry-run` print no such line, and `help work` explains both modes.

Tests run: `bash docs/tests/test-dep-work.sh` (152 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh` (both clean).

### Decided
- Decided: fixed the emit line's exec command now repeats --safe, --hours and --model as typed (pipeline.sh hands its raw arguments to work.sh in _SPRINTBIAS_WORK_ARGS), because ./sprint.sh work runs pipeline.sh, which consumed those flags first, so `work 9006 --safe --model opus` printed `SPRINTBIAS_MODE=exec ./sprint.sh work 9006` and a pasted run lost --safe
- Decided: fixed the emit line's exec command now repeats the arguments as typed, `--safe`, `--hours` and `--model` included (pipeline.sh hands them to work.sh in `_SPRINTBIAS_WORK_ARGS`), because `./sprint.sh work` runs pipeline.sh, which consumed those flags first, so `work --safe` in a session printed a command that let polish change code
- Decided: fixed the emit line's exec command now keeps the run's leading global flags (`./sprint.sh -g --fast work 9006` prints `SPRINTBIAS_MODE=exec ./sprint.sh -g --fast work 9006`), because sprint.sh consumed -g/-c/--fast/--steady before work.sh saw them, so the copy-paste hint ran the configured CLI instead of the one the person picked
- Consequence: `work` output gains one first line in emit mode, `▸ Emit mode: …`, was none, because a person reading emit output could think the run did nothing.
- Decided: the no-CLI form prints whenever the configured CLI is missing from PATH, including inside an agent session, because `SPRINTBIAS_MODE=exec` fails there too.
- Decided: the line prints right after `AI_MODE` resolves in preflight, from the arguments as `sprintbias_plan_args` normalized them, so every emit path (gate, prereqs, plan start, queue) shows it first.
- Decided: a bare `./sprint.sh work` in emit goes through `pipeline.sh`, which execs `work.sh` with the same arguments, so that path prints the line too.

### Edges found
- Test env: a session running inside a `work` run inherits `SPRINTBIAS_MODE=exec`, so the no-CLI assertion unsets it along with every agent-session marker.

### Doc follow-ups
- `DOCUMENTATION.md` — the glossary defines **emit** but not exec; add "**exec** is sprint.sh running the AI CLI itself" beside it (descriptive, but the manual is outside this task's Touching list).

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/tests/test-dep-work.sh
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-dep-work.sh && bash docs/tests/test-docs.sh && bash docs/tests/test-commands.sh · pass

**Breaker**: 14 cases tried · polish


**Polished**: 2026-12-05 · 6 fixed · 0 filed
