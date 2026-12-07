# Task 803: One-run Grok switch prints no model warning

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

`docs/sprintbias/default.conf` ships `MODEL_DEFAULT=opus`. A person who switches one run to Grok with `-g` gets a model-conversion warning from `sprintbias_coerce_model` in `docs/sprintbias/lib.sh` every time, for a choice they never made. Warnings that fire on the normal path teach people to ignore warnings.

## Done when (automated)

- [x] A one-run `-g` switch on a default install resolves `grok-4.5` and prints no conversion warning: `bash docs/tests/test-grok-provider.sh`
- [x] A Claude run on a default install still passes `--model opus`, in exec and interactive alike: `bash docs/tests/test-grok-provider.sh`
- [x] A model the person pinned for the other provider still converts with its warning: `bash docs/tests/test-grok-provider.sh`

## Signoff (human)



## Notes

- Decided: leave `MODEL_DEFAULT` empty in `default.conf` and let each profile fill its own default, `opus` in `cli/claude.sh` as `cli/grok.sh` already fills `grok-4.5` for an empty model, because each provider then owns its default and the shipped config names no provider.
- Decided: the tests live in `test-grok-provider.sh`, because its fake CLIs already assert the built `--model` for an empty and a coerced model.
- Decided: the new cases read the shipped `docs/sprintbias/default.conf` (copy it into the sandbox or point `SPRINTBIAS_CONFIG_DEFAULT_FILE` at it) and assert stderr is free of `is not a grok-build model`, because the sandbox `sprintbias.conf` clears `MODEL_DEFAULT` and so never sees the shipped value that causes the warning.
- Decided: the `default.conf` comment reads `Default model for every role; empty = the provider's strong default (opus on Claude, grok-4.5 on Grok).`, because a person reading the file then still sees what an empty value means.
- Decided: an existing install whose `docs/sprintbias.conf` pins `MODEL_DEFAULT=opus` keeps its pin and its warning on `-g`, because that pin is the person's choice and KK-36 governs it.

## References

docs/sprintbias/default.conf
docs/sprintbias/lib.sh
docs/sprintbias/cli/claude.sh
docs/sprintbias/cli/grok.sh
docs/guides/provider-reality.md

## Grounding

**Touching:** docs/sprintbias/default.conf, docs/sprintbias/cli/claude.sh, docs/tests/test-grok-provider.sh, docs/tests/test-config.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/cli/grok.sh
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior, KK-30/31/36), `docs/guides/running-tests.md` (how we prove work), `CONTRIBUTING.md` (what ships: `default.conf` and `cli/` ship via release.sh)
**Standards:** `docs/guides/provider-reality.md` → KK-31 and KK-36, the tier default and coercion rules; `CONTRIBUTING.md` → Making a change, step 4, the CHANGELOG bullet.
**Terms:**
- None.
**Conflicts:**
- `docs/guides/provider-reality.md` KK-31 and KK-36 (working tree) already state `default.conf` ships `MODEL_DEFAULT` empty and `cli/claude.sh` passes `--model opus` for an empty model, while the code still ships `MODEL_DEFAULT=opus` and `cli/claude.sh` passes no `--model` when empty → the work brings the code in step with the doc; the doc stays as written.

## Questions

**Status: READY**

### Already complete
- `sprintbias_tier_model` in `docs/sprintbias/lib.sh` already fills `opus` on claude-code and `grok-4.5` on grok-build for an empty resolve, and every spine script calls it (`work.sh`, `chat.sh`, `gate-lib.sh`, `plan-think.sh`, `profile.sh`, `crew.sh`, the breaker in lib.sh).
- `cli/grok.sh` exec and interactive already fill `grok-4.5` for an empty model.
- `sprintbias_coerce_model` already converts a foreign pin with one warning per process; Tests 8b and 9 in `test-grok-provider.sh` cover it.
- `docs/guides/provider-reality.md` KK-31/KK-36 already describe the target behavior.
- `config walk` already prints `(none — tier default applies)` for an empty `MODEL_DEFAULT`.

### Remaining work
- `docs/sprintbias/default.conf`: set `MODEL_DEFAULT=` and sharpen its comment.
- `docs/sprintbias/cli/claude.sh`: fill `opus` for an empty model after coercion, in `sprintbias_provider_exec` and `sprintbias_provider_interactive`.
- `docs/tests/test-grok-provider.sh`: add cases against the shipped `default.conf`: `-g` resolves `grok-4.5` with no conversion warning on stderr; a Claude fake CLI receives `--model opus` in exec and interactive; a pinned `opus` on grok still converts and warns.
- `CHANGELOG.md`: one `### Fixed` bullet under `## Unreleased`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The shipped config leaves `MODEL_DEFAULT` empty and the Claude profile fills `opus` itself, so a one-run `-g` switch resolves `grok-4.5` with no conversion warning.

Tests run: `bash docs/tests/test-grok-provider.sh` (75 passed), `bash docs/tests/test-config.sh` (66 passed), `test-chat.sh`, `test-fast.sh`, `test-profile.sh`, `test-upgrade-layout.sh`, `test-start.sh`, `test-run-journal.sh`, `test-commands.sh` (all pass).

### Decided
- Decided: the Claude profile fills `opus` after coercion in both `sprintbias_provider_exec` and `sprintbias_provider_interactive`, mirroring `cli/grok.sh`, because the profile then always passes `--model` and owns its own default.
- Decided: Test 17 in `test-grok-provider.sh` guards the shipped `default.conf`: `-g` resolves `grok-4.5` with no `is not a grok-build model` on stderr; a Claude exec and interactive call on an empty resolve both pass `--model opus`; a pinned `MODEL_DEFAULT=opus` on grok still converts and warns.
- Decided: `test-config.sh` now expects `MODEL_DEFAULT (empty) default` and `MODEL_WORK opus tier default` from `config show`, because it pinned the old shipped value.

### Edges found
- Config: `test-config.sh` read the shipped `MODEL_DEFAULT=opus`; it failed after the change until updated to the tier-default source.

### Test log
- `bash docs/tests/test-config.sh` — "show: MODEL_DEFAULT opus from default", "show: role falls to MODEL_DEFAULT" failed (expected the old shipped `opus`); updated to the new shipped value, 66 passed.

### Files changed
- docs/sprintbias/default.conf
- docs/sprintbias/cli/claude.sh
- docs/tests/test-grok-provider.sh
- docs/tests/test-config.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-grok-provider.sh; bash docs/tests/test-config.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
