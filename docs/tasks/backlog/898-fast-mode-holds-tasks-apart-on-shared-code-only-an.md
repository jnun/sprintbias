# Task 898: Fast mode holds tasks apart on shared code only, and names the file that serialized a run

**Feature**: none
**Created**: 2026-12-11
**Plan**: 68
**From plan**: none
**Depends on**: 897
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

In a client project's `--fast` run (4 jobs, 20 tasks), nearly every iOS task listed `ios/README.md`, a sync guide, `ios/project.yml` or `docs/tests/ios_test.sh`, and the file lock held the rest back each time ("#172 waits: shares ios/README.md with running #179"): 7 tasks in 2¼ hours, one or two at a time. PARALLEL_SHARED_FILES exists but defaults to CHANGELOG.md, and the wait lines never mention it. Docs merge cleanly; code is what needs holding apart.

## Done when (automated)

- [ ] Markdown files (`*.md`) never hold tasks apart; code, config and test scripts still do. `bash docs/tests/test-work-parallel.sh` runs two tasks sharing only a README in two lanes, and two sharing a `.swift` file in one.
- [ ] At the end of a parallel run, when one file held tasks apart three or more times, work prints one line: "N waits on <file>; list it in PARALLEL_SHARED_FILES if edits to it merge cleanly". `bash docs/tests/test-work-parallel.sh`
- [ ] help work says which files hold tasks apart, in one line. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: `.md` files are shared by default, because two agents editing different sections of a guide merge cleanly and the file system stays the source of truth (each edit lands in place).
- Depends on #897 because both edit the lane grouping in lib.sh.
- Field case: client plan 4, 11 waits on `ios/README.md`.

## References

docs/sprintbias/lib.sh (PARALLEL_SHARED_FILES, the shared-files lock)
docs/sprintbias/help/work.md
docs/tests/test-work-parallel.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-work-parallel.sh, CHANGELOG.md
