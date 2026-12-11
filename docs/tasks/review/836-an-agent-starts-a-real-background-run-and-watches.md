# Task 836: An agent starts a real background run and watches it

**Feature**: none
**Created**: 2026-12-10
**Plan**: 60
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

An agent asked to "run the next plan in the background and watch it" runs `./sprint.sh plan start` or `work`, and inside its session SprintBias prints the prompt for that agent instead of running its own AI. The agent then either does the work inline or gives up; nothing tells it that `SPRINTBIAS_MODE=exec` starts a real, separate run it can watch with `./sprint.sh status`.

## Done when (automated)

- [x] Every emit banner (`── SprintBias: run the following in this session ──`) printed by `work`, `plan start` and `ship plan:N` ends with one line naming the exact command that runs the same step as its own process: `SPRINTBIAS_MODE=exec ./sprint.sh <run flags> <the command as typed>`, run flags (`-c`, `-g`, `--fast`, `--steady`) and arguments kept; `bash docs/tests/test-work-pipeline.sh` checks the line for each of the three commands.
- [x] With no AI CLI on PATH, the banner ends with the existing "install the CLI or pick another: `./sprint.sh config`" line instead; `bash docs/tests/test-work-pipeline.sh`.
- [x] Banners from other commands (`chat`, `start`, `plan think`) stay as they are; `bash docs/tests/test-chat.sh` and `bash docs/tests/test-start.sh` pass unchanged.
- [x] `help work` says how an agent starts a background run and watches it: the exec command, `./sprint.sh status` → **Running now**, and the run's log under docs/tmp/; `bash docs/tests/test-docs.sh` passes and `bash docs/tests/test-policy.sh` keeps help/work.md at most 1100 words.
- [x] An exec run started from inside an agent session (`CLAUDECODE=1` and `SPRINTBIAS_IN_AGENT=1` set, `SPRINTBIAS_MODE=exec`) runs its stub CLI sessions to the end, lands its task in review/ and frees `docs/tmp/run.lock`; `bash docs/tests/test-work-pipeline.sh` covers it.
- [x] `bash docs/tests/test-commands.sh` passes.

## Signoff (human)

## Notes

- Seen on plan 59: the agent's first `plan start` emitted, returned in 4 seconds and moved nothing; `SPRINTBIAS_MODE=exec` then ran start, work and polish in 63 minutes.
- Keep the hint to one line; help/work.md is at 1097 of its 1100-word cap, so trim elsewhere in help/work.md (the last paragraph already names `SPRINTBIAS_MODE=exec`; fold the hint into it).
- Decided: the line is printed by `sprintbias_emit_prompt` in lib.sh when the launcher exports the typed command (e.g. `_SPRINTBIAS_TYPED`, set in sprint.sh for `work`, `plan start` and `ship`), because one helper then covers every banner of those three commands and every other command stays untouched.
- Decided: the banner line takes over the "To run the pipeline yourself" clause of work.sh's opening `▸ Emit mode:` line, because one place naming the exec command beats two; the no-CLI branch of that line stays.
- Decided: the Tests field moves from test-start.sh to test-work-pipeline.sh, because test-start.sh covers the `start` command and test-work-pipeline.sh already drives `sprint.sh` end to end with a stub CLI and checks the run lock.
- Decided: the agent-session exec check sets the env markers explicitly instead of relying on the caller's shell, because the suite also runs outside agent sessions.
- Decided: no new command, flag or config key, so `help/_registry` and command-matrix.md stay as they are; CHANGELOG.md gets one `### Changed` bullet.

## References

docs/sprintbias/lib.sh (sprintbias_ai_mode, emit banner)
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/help/work.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, sprint.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/help/work.md, docs/tests/test-work-pipeline.sh, docs/tests/test-dep-work.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-pipeline.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/work-emit.sh, docs/tests/test-policy.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; unchanged, no new command or flag), `DOCUMENTATION.md` (manual; read for the emit/exec wording, no change expected), `docs/guides/provider-reality.md` (KK-03: agent markers → emit; unchanged), `docs/guides/running-tests.md` (test ladder)
**Standards:** None — no design calls beyond the Decided lines in ## Notes.
**Terms:**
- None.
**Conflicts:**
- The task named test-start.sh as its test, but that script covers `./sprint.sh start`, not work/plan start/ship → the work proves the banner in test-work-pipeline.sh (Decided in ## Notes).
- work.sh already prints an opening `▸ Emit mode: … To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh work …` line, so `work` names the command once today → the banner line replaces that clause rather than adding a second copy (Decided in ## Notes).

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/scripts/work.sh` preflight prints `▸ Emit mode: … To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh <flags> work <args>` once per emit-mode `work`, using `_SPRINTBIAS_RUN_FLAGS` from sprint.sh; `plan start` and `ship plan:N` print no such line.
- `sprintbias_emit_prompt` in lib.sh prints the banner with no exec line.
- `help/work.md` already ends with "`SPRINTBIAS_MODE=exec ./sprint.sh work …` runs the CLI in config instead", but says nothing about `status` → Running now or the log; it sits at 1097 of 1100 words.
- `sprintbias_run_lock` and the EXIT trap in work.sh free `docs/tmp/run.lock`; test-work-pipeline.sh checks it, but its `run()` sets no agent-session marker explicitly.

### Remaining work
- Export the typed command from sprint.sh for `work`, `plan start` and `ship`, and have `sprintbias_emit_prompt` close each banner with the exec line (no-CLI case keeps the config hint).
- Drop the duplicate clause from work.sh's opening emit line.
- Fold the background-run-and-watch hint into help/work.md's last paragraph, trimming to stay at most 1100 words.
- Add the banner checks (work, plan start, ship plan, no CLI) and the agent-session exec run-to-end + lock-freed check to test-work-pipeline.sh.
- One `### Changed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every emit banner from `work`, `plan start` and `ship` now ends with the `SPRINTBIAS_MODE=exec ./sprint.sh …` command as typed (or the config line when no CLI is installed), and `help work` says how to start and watch that run.

Tests run: `bash docs/tests/test-work-pipeline.sh` (95 passed), `bash docs/tests/test-dep-work.sh` (156 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-policy.sh` (265 passed), `bash docs/tests/test-chat.sh`, `bash docs/tests/test-start.sh` — all pass.

### Decided
- Decided: sprint.sh exports `_SPRINTBIAS_TYPED` (run flags plus the `%q`-quoted command as typed) for `work`, `ship` and `plan start`, and unsets it for every other command, because a nested agent session started by an exec run would otherwise inherit it and print the line on a `chat` banner.
- Decided: the line prints after the banner's closing rule and ends with the command (`▸ Or run it as its own process and watch ./sprint.sh status: SPRINTBIAS_MODE=exec ./sprint.sh …`), because the prompt above stays the agent's prompt and the command copies cleanly from the line end.
- Decided: the line says "watch ./sprint.sh status" without naming **Running now**, because a standalone `plan start` takes no run lock, so Running now shows only `work` and `ship`; help/work.md names Running now for `work`.
- Decided: work.sh's emit line drops the exec clause and its `_RUN_ARGS` / pipeline.sh `_SPRINTBIAS_WORK_ARGS` plumbing, because the banner line now carries the command and those variables fed only that clause.
- Decided: test-dep-work.sh's emit-line asserts change to the shorter line, and its run-flag / `--safe --hours --model` checks move to test-work-pipeline.sh Test 8, which drives `./sprint.sh` itself.
- Decided: help/work.md folds "Full logs" into the last paragraph and tightens the worker and Suggestion sentences, to stay at 1096 of 1100 words.
- Decided: the lib.sh block is 4 lines, because lib.sh sits at its 6000-line cap (test-policy.sh); it is now 5998.

### Edges found
- quoting: an argument with a space (`--model "a b"`) is `%q`-quoted in the printed command, so it pastes back as one argument.
- nesting: an exec run's own agent sessions run `./sprint.sh chat` etc. with the variable cleared, so their banners stay unchanged.

### Tests added
- test-work-pipeline.sh Test 8 guards: every banner of `work` (with `-g --fast` and `--safe --hours 2 --model opus`), `plan start 2` and `ship plan:1` ends with the exact exec command; with no CLI, each ends with the config line; `plan think` prints no exec line.
- Test 8b guards: an exec run with `CLAUDECODE=1 SPRINTBIAS_IN_AGENT=1` prints no banner, lands both plan members in review/ and frees docs/tmp/run.lock.

### Files changed
- sprint.sh
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/help/work.md
- docs/tests/test-work-pipeline.sh
- docs/tests/test-dep-work.sh
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-work-pipeline.sh · pass
