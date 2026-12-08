# Task 809: A model pin equal to the other provider's default converts silently

**Feature**: none
**Created**: 2026-12-07
**Plan**: none
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

A one-run `-g` switch should print no model warning unless the person pinned a model. Two paths still warn. `config walk` (`cmd_walk` in config.sh) always writes `MODEL_DEFAULT`, so choosing "[1] opus (tier default)" saves `opus`. Older installs carried the previously shipped `MODEL_DEFAULT=opus` across in the settings migration. In both, the person never chose `opus` on purpose, and every `-g` run warns.

## Done when (automated)

- [ ] `config walk` choosing the tier default saves `MODEL_DEFAULT` empty: `bash docs/tests/test-config.sh`
- [ ] A pin equal to the other provider's tier default (`opus` under a one-run `-g`, `grok-4.5` under `-c`) converts to this provider's tier default with no warning: `bash docs/tests/test-grok-provider.sh`
- [ ] Any other cross-provider pin (`sonnet` under `-g`) still converts with its warning: `bash docs/tests/test-grok-provider.sh`

## Signoff (human)

## Notes

- Decided: treat a pin equal to the other provider's tier default as "no pin" in `sprintbias_coerce_model`, because it covers older installs and walk-saved values with no settings migration and no guess about intent.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/config.sh
docs/tasks/review/803-one-run-grok-switch-prints-no-model-warning.md
docs/guides/grok-provider-tier.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/config.sh, docs/tests/test-grok-provider.sh, docs/tests/test-config.sh

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->
