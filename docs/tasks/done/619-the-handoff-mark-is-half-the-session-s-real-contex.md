# Task 619: The handoff mark is half the session's real context window, so a 1M-window worker gets room to build

**Feature**: none
**Created**: 2026-11-17
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: 516
**Crew**: none
**Tests**: docs/tests/test-session-handoff.sh, docs/tests/test-crew.sh, docs/tests/test-setup-handoff-default.sh
**Refined**: 0
**Reworked**: 0

## Problem

`CREW_HANDOFF_TOKENS` defaults to 100000, half of a 200k window, and every counted session hands off once its context passes it. Workers now run a 1,000,000-token window (`contextWindow: 1000000` in the run's result), and a work prompt alone starts near 40k. So a task that must read large files reaches the mark while still reading: #618's worker ran two sessions (18 and 15 turns) and stopped both at the mark with no code written, which held every remaining plan 43 member. The mark should be half the window the session actually has.

## Done when (automated)

- [x] With `CREW_HANDOFF_TOKENS` empty or unset, a counted session's mark is half its model's context window: 500000 for a 1M-window model (a `[1m]` suffix, or a model the known-window table lists at 1M, `opus` included), 100000 for a 200k one, and 100000 when the model is empty or unknown (`bash docs/tests/test-session-handoff.sh`, one check per case)
- [x] A number set in `CREW_HANDOFF_TOKENS` (config or `config.local`) still wins, 0 still turns the count off, and junk (`abc`, CRLF, a trailing comment) reads as unset, so it follows the window (`bash docs/tests/test-session-handoff.sh`)
- [x] The note a session gets names the mark it used and where it came from (the window or `CREW_HANDOFF_TOKENS`) (`bash docs/tests/test-session-handoff.sh`)
- [x] Crew reads the same mark for its orcha and each subagent, from the same helper (`bash docs/tests/test-crew.sh`)
- [x] The shipped `docs/sprintbias/config` carries `CREW_HANDOFF_TOKENS=` empty, and `setup.sh` on update turns the exact old default line `CREW_HANDOFF_TOKENS=100000` into the empty one while any other number stays (`bash docs/tests/test-setup-handoff-default.sh`, new)
- [x] The config comment, `help/config.md`, `DOCUMENTATION.md` rule 9 and `docs/guides/provider-reality.md` say the mark follows the window by default; one CHANGELOG bullet (`./sprint.sh validate --docs`, `./sprint.sh validate --commands`)

## Signoff (human)

## Notes

- The hook reads context per reply in `agents.py` (`last_context`, `hook_handoff`); the mark is fixed at launch in `_sprintbias_handoff_prep` (lib.sh). The window can come from the model the session runs (the resolved model id, a `[1m]` suffix, or a known-model table), whichever the code can read reliably at launch.
- Until this lands, this checkout sets `CREW_HANDOFF_TOKENS=500000` in `config.local`; remove that line once the default follows the window.

- Decided: the window is read at launch from the resolved model id (`sprintbias_resolve_model`/`sprintbias_tier_model`, so the `opus` default counts): a `[1m]` suffix means 1M, otherwise a small known-window table in one lib.sh helper, otherwise 200k; because the hook event and transcript carry no window, and launch is where the mark is fixed today.
- Decided: `opus` and `claude-opus-5-*` sit in the table at 1M, because #618's `opus` worker reported `contextWindow: 1000000` in its run result; other Claude ids stay 200k until a run proves more, and the proof goes in provider-reality.md.
- Decided: one helper returns the mark for both `_sprintbias_handoff_prep` and crew.sh, because the two reading the limit apart is how they drift.
- Consequence: an empty `CREW_HANDOFF_TOKENS` now means "half the model's window" and the shipped value is empty, was a fixed 100000, because a fixed mark stops 1M-window workers at a tenth of their room.
- Consequence: setup turns an untouched `CREW_HANDOFF_TOKENS=100000` into the empty default on update, was kept as is, because merge_config keeps existing values and every install would otherwise stay on the old mark; any other number is the person's and stays.
- Decided: Grok, emit and no-python3 sessions keep judging their own window, because the count only runs on Claude Code (no change there).
- Decided: this checkout's local `CREW_HANDOFF_TOKENS=500000` pin: remove that line from `docs/sprintbias/config.local` once the default lands, because it would mask the new default.

## References

docs/sprintbias/lib.sh (_sprintbias_handoff_prep, sprintbias_handoff_limit, sprintbias_resolve_model, sprintbias_tier_model)
docs/sprintbias/scripts/agents.py (hook_handoff, last_context)
docs/sprintbias/scripts/crew.sh (handoff limit near line 278, notes near 607)
docs/sprintbias/config (CREW_HANDOFF_TOKENS block)
docs/sprintbias/help/config.md
setup.sh (merge_config, dead-key strip)
docs/tests/test-session-handoff.sh
docs/tests/test-crew.sh
docs/guides/provider-reality.md

## Grounding

**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns: the 1M window proof goes here), `DOCUMENTATION.md` (rule 9 names the mark), `CONTRIBUTING.md` (config and setup.sh ship paths), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (empty, one, malformed, round trips for the config value); `CONTRIBUTING.md` → Making a change step 3 (keep the surfaces in step)
**Terms:**
- None.
**Conflicts:**
- `DOCUMENTATION.md:100` states the mark as "`CREW_HANDOFF_TOKENS`, 100000" → the work updates that line to "half the window by default"; it is a surface this task owns, not a governing rule.
- setup.sh's merge_config keeps every existing value, so the new empty default never reaches installed projects → the work migrates only the exact old default line (Consequence above).
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/agents.py, docs/sprintbias/config, docs/sprintbias/help/config.md, docs/sprintbias/help/crew.md, docs/sprintbias/guides/crew.md, DOCUMENTATION.md, docs/guides/provider-reality.md, setup.sh, docs/tests/test-session-handoff.sh, docs/tests/test-crew.sh, docs/tests/test-setup-handoff-default.sh, CHANGELOG.md


## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/lib.sh` `_sprintbias_handoff_prep` reads a fixed `CREW_HANDOFF_TOKENS`; `sprintbias_handoff_limit` maps empty or junk to 100000, never to a window.
- `docs/sprintbias/scripts/crew.sh:278` reads the same fixed value through `sprintbias_handoff_limit`.
- `docs/sprintbias/scripts/agents.py` `hook_handoff` compares against the passed limit; no window is read anywhere (no `contextWindow`/`[1m]` handling in the framework).
- `docs/sprintbias/config:150` ships `CREW_HANDOFF_TOKENS=100000`; the 0 = off path and config.local precedence already work and are tested (test-session-handoff.sh:181-243).

### Remaining work
- One helper: resolved model → window → half, with env/config number winning and 0 off; used by `_sprintbias_handoff_prep` and crew.sh.
- Empty shipped default, setup migration of the exact old default line, new `docs/tests/test-setup-handoff-default.sh`.
- Test cases for 1M, 200k, unknown, explicit number, 0, junk, and crew orcha/subagent.
- Surfaces: config comment, help/config.md, DOCUMENTATION.md rule 9, provider-reality.md, CHANGELOG bullet; drop this checkout's `config.local` 500000 pin.

### Questions for the developer
None — task is fully defined.


## Test log

- `bash docs/tests/run-all.sh` → test-manual-lean.sh: `FAIL: manual is 3916 words (> 3900)`. My rule 9 wording pushed the manual over its cap. I cut it to "Past half (the model's window, or `CREW_HANDOFF_TOKENS`)", and the suite passes again.

## Completed

**Summary**: The handoff mark now defaults to half the context window of the model a session runs (500000 for `opus`, `claude-opus-5-*` or a `[1m]` id, 100000 otherwise), read from one helper by every counted session and by crew, and the note names where the mark came from.

Tests run: `bash docs/tests/test-session-handoff.sh` (84 pass), `bash docs/tests/test-crew.sh` (393 pass), `bash docs/tests/test-setup-handoff-default.sh` (18 pass, new), `./sprint.sh validate --docs`, `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh` (66 of 67 passed; test-manual-lean.sh failed and passes after the fix in ## Test log).

### Decided
- Decided: `sprintbias_handoff_mark MODEL` prints `LIMIT<tab>SOURCE`, and `sprintbias_handoff_limit` now prints nothing for empty or junk (it used to print 100000), because "unset" has to reach the helper as unset for the window to apply.
- Decided: `_sprintbias_handoff_prep` reads the model from the `--model` argument the caller already passes (every caller resolves it through `sprintbias_tier_model`, so `opus` counts); a launch with no `--model` uses the 200k mark, because the CLI then picks its own model and we can't know its window.
- Decided: crew resolves its model before the handoff block (it was resolved later in the same function) and uses that model's mark for the orcha and for each subagent, because subagents run on the crew's model unless the orcha picks another, and one mark keeps them from drifting.
- Decided: the hook takes the source as an optional fourth argument (default `CREW_HANDOFF_TOKENS`), because that keeps the old three-argument command line working.
- Decided: the setup migration is a fenced block (`# >>> SprintBias handoff-default migration >>>`), because then the new test can pull it out and run it on its own, as test-setup-detection.sh does.
- Decided: removed this checkout's `CREW_HANDOFF_TOKENS=500000` pin from `docs/sprintbias/config.local` (gitignored, so it isn't in the file list), as the Notes said to.

### Edges found
- malformed (plan break pass, fixed): a config line `CREW_HANDOFF_TOKENS=100000\r` (CRLF, a config saved on Windows) did not match the exact old line, so that install stayed at 100000; it is the same shipped line, so the migration now matches it and keeps its CRLF (setup.sh, test-setup-handoff-default.sh).
- round trip: running the migration twice is a no-op; `100000  # mine`, ` 100000`, `0`, `500000`, empty and `abc` all stay as written.
- empty: config.local `CREW_HANDOFF_TOKENS=` (empty) clears the tracked value and follows the window (KK-35).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/agents.py
- docs/sprintbias/config
- docs/sprintbias/help/config.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- DOCUMENTATION.md
- docs/guides/provider-reality.md
- setup.sh
- docs/tests/test-session-handoff.sh
- docs/tests/test-crew.sh
- docs/tests/test-setup-handoff-default.sh
- CHANGELOG.md

**Proof**: 2026-11-17 · bash docs/tests/test-session-handoff.sh && bash docs/tests/test-crew.sh && bash docs/tests/test-setup-handoff-default.sh && bash docs/tests/test-manual-lean.sh · pass
