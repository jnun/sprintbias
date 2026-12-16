# Task 901: Profile check names a stack layer with no line, and a standard update reaches a pointer layer

**Feature**: none
**Created**: 2026-12-11
**Plan**: 69
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-standards.sh
**Refined**: 0
**Reworked**: 0

## Problem

The profile prompt already asks for one ## Sources of truth line per layer on the stack's row (adopted, the team's own, or later), but nothing checks it: a client project's profile left three layers with no line at all, so they had no rules anywhere and no prompt to adopt them. And a layer pointed at the team's own guide carries no `From:` line, so when its published standard updates, `profile check` says nothing; pointing means never comparing.

## Done when (automated)

- [ ] `profile check` names each layer on the map's stack row (`standards/_index.md` ## Stacks) that ## Sources of truth gives no line, with the fix: `./sprint.sh profile` to adopt, point or mark later. `bash docs/tests/test-standards.sh`
- [ ] When a published standard's `Updated:` date is newer than the map's **Checked:** date and a layer points at the team's own guide for it, `profile check` prints one line naming the layer, the team's guide and the standard to compare. `bash docs/tests/test-standards.sh`
- [ ] A map with no stack row, or a layer marked later, prints nothing new. `bash docs/tests/test-standards.sh`

## Signoff (human)

## Notes

- Decided: the check reads the stack row and the Sources lines already parsed by `sprintbias_standards_layers`, so the map needs no new field.
- Field case: client project; auth, db, permissions, storage, sync and ios pointed at the team's guides, _cross-cutting, fastapi and mobile missing.

## References

src/docs/sprintbias/scripts/baseline-lib.sh (sprintbias_standards_layers)
src/docs/sprintbias/scripts/profile.sh (sprintbias_stale_standards, the STANDARDS prompt)
src/docs/sprintbias/standards/_index.md
docs/tests/test-standards.sh

## Grounding

**Touching:** src/docs/sprintbias/scripts/profile.sh, src/docs/sprintbias/scripts/baseline-lib.sh, src/docs/sprintbias/lib.sh, docs/tests/test-standards.sh, CHANGELOG.md
