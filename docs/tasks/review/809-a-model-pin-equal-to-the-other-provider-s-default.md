# Task 809: A model pin equal to the other provider's default converts silently

**Feature**: none
**Created**: 2026-12-07
**Plan**: 60
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-grok-provider.sh
**Refined**: 0
**Size**: small
**Reworked**: 0

## Problem

A one-run `-g` switch should print no model warning unless the person pinned a model. Two paths still warn. `config walk` (`cmd_walk` in config.sh) always writes `MODEL_DEFAULT`, so choosing "[1] opus (tier default)" saves `opus`. Older installs carried the previously shipped `MODEL_DEFAULT=opus` across in the settings migration. In both, the person never chose `opus` on purpose, and every `-g` run warns.

## Done when (automated)

- [x] `config walk` choosing the tier default saves `MODEL_DEFAULT` empty: `bash docs/tests/test-config.sh`
- [x] A pin equal to the other provider's tier default (`opus` under a one-run `-g`, `grok-4.5` under `-c`) converts to this provider's tier default with no warning: `bash docs/tests/test-grok-provider.sh`
- [x] Any other cross-provider pin (`sonnet` under `-g`, `grok-4` under `-c`) still converts with its warning: `bash docs/tests/test-grok-provider.sh`
- [x] A native pin (`opus` under `-c`, `grok-4.5` under `-g`) passes through unchanged with no warning: `bash docs/tests/test-grok-provider.sh`

## Signoff (human)

## Notes

- Decided: treat a pin equal to the other provider's tier default as "no pin" in `sprintbias_coerce_model`, because it covers older installs and walk-saved values with no settings migration and no guess about intent.
- Decided: the walk's "(tier default)" choice is option [1] in both lists (`opus` for Claude, `grok-4.5` for Grok); picking it writes `MODEL_DEFAULT` empty, and the walk's current-model line already reads "(none — tier default applies)" for empty, because an empty key is what "tier default" means everywhere else (`default.conf`, KK-31).
- Decided: test the walk's save by its choice-to-value step, run without a terminal (a small function in config.sh the walk calls, or a pseudo-terminal the test drives), because the bare walk exits without a terminal; the implementer picks the lighter one that also runs on Linux.
- Decided: the warning stays once per shell (`_SPRINTBIAS_MODEL_COERCE_WARNED`), and the silent path skips it without setting that flag, so a later real cross-provider pin still warns.
- Decided: update KK-31 in `docs/guides/provider-reality.md` with the "other provider's default counts as no pin" rule, because the map names it the source of truth for model resolution.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/config.sh
docs/tasks/review/803-one-run-grok-switch-prints-no-model-warning.md
docs/guides/grok-provider-tier.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/config.sh, docs/tests/test-grok-provider.sh, docs/tests/test-config.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/default.conf
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior, model resolution KK-30/KK-31), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (change steps, CHANGELOG)
**Standards:** None — no design calls beyond the Decided lines in ## Notes.
**Terms:**
- None.
**Conflicts:**
- KK-31 in `docs/guides/provider-reality.md` says a one-run switch is warning-free only when `MODEL_DEFAULT` is empty → the work widens the rule to a pin equal to the other provider's tier default and updates KK-31 in the same change.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_coerce_model` (lib.sh) converts every Claude id under grok-build and every grok id under claude-code, always with the once-per-shell warning; no tier-default exception.
- `cmd_walk` (config.sh) writes `model_ids[0]` (`opus` / `grok-4.5`) for choice [1] through `cmd_set MODEL_DEFAULT "$new_model"`.
- test-grok-provider.sh Test 8b checks converted values only (stderr dropped); test-config.sh covers only the walk's no-terminal exit.

### Remaining work
- In `sprintbias_coerce_model`, convert `opus` under grok-build and `grok-4.5` under claude-code to the tier default with no warning; keep the warning for every other cross-provider id.
- In `cmd_walk`, save `MODEL_DEFAULT` empty when the person picks the tier-default choice [1].
- Add stderr checks to test-grok-provider.sh (silent for tier default, warned for `sonnet` / `grok-4`, silent for native pins) and a walk-save check to test-config.sh.
- Update KK-31 in provider-reality.md and add one `### Fixed` bullet under `## Unreleased` in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `sprintbias_coerce_model` converts the other provider's tier default (`opus` under grok-build, `grok-4.5` under claude-code) silently, and the `config` walk's "(tier default)" choice saves `MODEL_DEFAULT` empty.

Tests run: `bash docs/tests/test-grok-provider.sh` (91 passed), `bash docs/tests/test-config.sh` (70 passed).

### Decided
- Decided: the walk's choice-to-value step is a small `walk_model_value` function in config.sh that the test extracts with `sed` and evals, as test-chat.sh does for `read_created`, because it runs without a terminal on macOS and Linux with no pseudo-terminal driver.
- Decided: the silent match is exact (`opus`/`OPUS`, `grok-4.5`/`GROK-4.5`), and pinned ids such as `claude-opus-5-5` still warn, because only the floating tier-default alias is what installs and the walk saved without the person choosing it.
- Decided: the Grok list's [1] line now reads "(tier default)" like the Claude list, because the walk saves the same empty value for both.
- Decided: test-grok-provider.sh Test 17's "pinned opus on grok still warns" now asserts no warning for `opus` and adds the same check with `sonnet`, which still warns, because #809 changes exactly that behavior.

### Edges found
- state: a silent conversion must leave `_SPRINTBIAS_MODEL_COERCE_WARNED` unset, so a later real cross-provider pin in the same shell still warns (tested).
- input: an older install's `MODEL_DEFAULT=opus` read through `sprintbias_tier_model` under `-g` (Test 17, tested).

### What each new test guards
- test-grok-provider.sh Test 8c: silent for the other provider's tier default, warned for `sonnet`/`grok-4`, unchanged and silent for native pins, and the warn-once flag left unset by the silent path.
- test-config.sh walk checks: choice [1] saves an empty `MODEL_DEFAULT` for both providers, and the walk saves through `walk_model_value`.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/config.sh
- docs/tests/test-grok-provider.sh
- docs/tests/test-config.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-grok-provider.sh; bash docs/tests/test-config.sh · pass
