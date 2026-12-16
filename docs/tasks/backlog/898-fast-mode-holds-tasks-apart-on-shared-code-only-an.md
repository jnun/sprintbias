# Task 898: Fast mode holds tasks apart on shared code, and shared docs are edited in place

**Feature**: none
**Created**: 2026-12-11
**Plan**: 68
**From plan**: none
**Depends on**: 897, 945, 937
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

In a client project's `--fast` run (4 jobs, 20 tasks), nearly every iOS task listed `ios/README.md`, a sync guide, `ios/project.yml` or `docs/tests/ios_test.sh` under **Touching:**, so the file hold kept them apart ("#172 waits: shares ios/README.md with running #179"): 7 tasks in 2¼ hours, one or two at a time. Both tasks changing a doc is the common case, since most tasks update a guide. Parallel jobs share one checkout, and an agent's edit tool changes a doc by exact text and refuses a file that changed since it read it, so two agents editing different sections of one doc both land. Code, config and test scripts keep the hold.

## Done when (automated)

- [ ] A Markdown file (`*.md`) on two tasks' **Touching:** or **Uses:** lines holds nothing apart; code, config and test scripts still do. Section 3 of `docs/tests/lib-work-parallel.sh` proves it through `sprintbias_task_overlap` directly: two tasks sharing only a README do not overlap, two sharing a `.swift` file do. `bash docs/tests/test-work-parallel.sh`
- [ ] `docs/sprintbias/guides/build.md` ## Every change says: change a shared doc in place, one section at a time. `bash docs/tests/test-policy.sh`
- [ ] `docs/guides/provider-reality.md` records, per provider, whether the edit tool refuses to write over a file changed since it was read, from a live two-session trial run in `docs/tmp/`. On a provider that does not refuse, Markdown keeps the hold: the same section 3 case, under that provider's setting, shows the README pair overlapping. `bash docs/tests/test-work-parallel.sh`
- [ ] `help work` says in one line which files hold tasks apart (code, config and test scripts) and that shared docs are edited in place. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: docs both tasks change run in parallel, edited in place, because the edit tool's exact-text change and changed-since-read refusal make concurrent section edits land, and the file system stays the source of truth with no merge step.
- Decided: no end-of-run hint to tune `PARALLEL_SHARED_FILES`, because with docs out of the hold the waits that remain are on code, where the hold is right.
- Decided: a provider whose edit tool does not refuse a changed file keeps the doc hold, because a lost doc edit is silent.
- Depends on #897 because both edit the lane grouping in lib.sh and work.sh, and on #945, which fixes the same test script.
- Decided: every check is a unit case through `sprintbias_task_overlap`, with no new full `work` run, because `test-work-parallel.sh` is among the slowest suite scripts (#937) and was flaky (#945).
- Field case: client plan 4, 11 waits on `ios/README.md`.

## References

src/docs/sprintbias/lib.sh (PARALLEL_SHARED_FILES, the shared-files lock)
src/docs/sprintbias/help/work.md
docs/tests/test-work-parallel.sh

## Grounding

**Touching:** src/docs/sprintbias/lib.sh, src/docs/sprintbias/scripts/work.sh, src/docs/sprintbias/guides/build.md, src/docs/sprintbias/help/work.md, docs/guides/provider-reality.md, docs/tests/lib-work-parallel.sh, docs/tests/test-policy.sh, CHANGELOG.md
