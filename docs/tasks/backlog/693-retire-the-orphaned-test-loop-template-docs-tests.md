# Task 693: Retire the orphaned test-loop template docs/tests/.TEMPLATE-test.md now that newtest is gone

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 524
**Dependents**: none
**Parent**: 524
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

`newtest` is retired (#524), so nothing creates a test loop from
`docs/tests/.TEMPLATE-test.md` any more, yet every install still receives it.
It costs context and points users at a command that no longer exists.

## Done when (automated)

- [ ] `docs/tests/.TEMPLATE-test.md` is deleted and gone from `ship.sh`'s
  `TEMPLATE_FILES` and from `src/` (`./ship.sh --dry-run` shows it pruned).
- [ ] Re-running `setup.sh` on an older install removes it: it joins
  setup.sh's retired-files list (`bash docs/tests/test-no-stale-refs.sh`).
- [ ] `docs/guides/running-tests.md` drops the "product test loops a user
  writes with newtest" row and the `.TEMPLATE-test.md` sentence (a policy doc:
  the person approves the wording).

## Signoff (human)

- [ ]

## Notes

## References

