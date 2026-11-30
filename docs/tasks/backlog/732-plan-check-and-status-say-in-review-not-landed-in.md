# Task 732: plan check and status say in review, not landed, in the Standing column

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: 48
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

#716 made "in review" the word for a proven task in review/, but `plan check <id>` still prints `landed` in its Standing column (lib.sh `_sb_standing`, ~3883), and the value feeds counts and about 24 test files. A person reads two words for one state.
## Done when (automated)

- [ ] `./sprint.sh plan check <id>` prints `in review` where it printed `landed`; the internal value may keep its name if only the printed label changes
- [ ] Tests that assert the printed column read the new word; `bash docs/tests/run-all.sh` passes

## Signoff (human)

## Notes

## References

