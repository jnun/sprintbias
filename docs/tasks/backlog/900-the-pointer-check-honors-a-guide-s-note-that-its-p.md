# Task 900: The pointer check honors a guide's note that its paths belong to another repo

**Feature**: none
**Created**: 2026-12-11
**Plan**: 69
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

`profile check` reported 29 "pointers lead nowhere" in a client project's decision register. The file says "Paths are relative to the heavymetal repo", but the checker reads any token whose first folder exists locally (`docs/`, `api/`, `ios/`) as a path in this repo. The agent rewrote every source with a `heavymetal:` prefix to quiet it. A guide that says its paths belong elsewhere should be read that way.

## Done when (automated)

- [ ] A file whose first 20 lines hold "Paths are relative to <name>" (any case, with or without "the" and "repo") has none of its tokens checked as local paths. `bash docs/tests/test-profile.sh`
- [ ] A token written `<name>:<path>` (a word, a colon, then a path) is never checked as a local path, anywhere. `bash docs/tests/test-profile.sh`
- [ ] The doc-style guide says both in one line, so writers know the forms. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: two forms, a file note and a per-path prefix, because a register of another repo's paths needs the first and a guide mixing both needs the second; no skip list to maintain.

## References

src/docs/sprintbias/lib.sh (sprintbias_dead_pointers)
src/docs/sprintbias/guides/doc-style.md
docs/tests/test-profile.sh

## Grounding

**Touching:** src/docs/sprintbias/lib.sh, src/docs/sprintbias/guides/doc-style.md, docs/tests/test-profile.sh, CHANGELOG.md
