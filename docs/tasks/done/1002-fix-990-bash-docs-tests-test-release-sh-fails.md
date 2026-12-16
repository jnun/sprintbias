# Task 1002: Fix #990: bash docs/tests/test-release.sh fails

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #990
**Crew**: none
**Tests**: bash docs/tests/test-release.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-release.sh` failed: expected on the switch release (no `docs/sprintbias.installed`), the suite gate proves the code the release ships, so an edit made only in the installed copy reruns the suite on it (or the switch mirror runs before the gate), got the gate tests `src/` with a green stamp that ignores `docs/`, then the switch mirror copies the untested `docs/sprintbias/` edit into `src/` and installs it (`release.sh:648` gate runs before `release.sh:671` mirror).. Add a case for this failure to it, then fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #990 because its **Tests** runs it. Its failure lines:

      expected: on the switch release (no `docs/sprintbias.installed`), the suite gate proves the code the release ships, so an edit made only in the installed copy reruns the suite on it (or the switch mirror runs before the gate)
      actual: the gate tests `src/` with a green stamp that ignores `docs/`, then the switch mirror copies the untested `docs/sprintbias/` edit into `src/` and installs it (`release.sh:648` gate runs before `release.sh:671` mirror).
      found by the breaker on #991

The breaker's probe:

```
# in a copy of the repo with no docs/sprintbias.installed (git init, no commit)
bash -c '. docs/tests/lib-release-src.sh; sb_release_fingerprint > docs/tmp/run-all.pass'
echo "# edit only in installed copy" >> docs/sprintbias/lib.sh
./release.sh --dry-run | grep -E "Switch|lib.sh|Suite gate"
# ▸ Switch: no docs/sprintbias.installed yet, so this release first mirrors docs/ into src/ once:
#   ~ docs/sprintbias/lib.sh (edited)
# ▸ Suite gate: green — docs/tmp/run-all.pass matches these files; the suite would not rerun
```

## Done when (automated)

- [x] `bash docs/tests/test-release.sh` passes and holds a case for this failure.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/tasks/review/990-release-sh-installs-src-into-this-repo-the-way-set.md

## Test log

- 2026-12-15 · fix pass round 1 of plan 78: `bash docs/tests/test-release.sh` failed: expected on the switch release (no `docs/sprintbias.installed`), the suite gate proves the code the release ships, so an edit made only in the installed copy reruns the suite on it (or the switch mirror runs before the gate), got the gate tests `src/` with a green stamp that ignores `docs/`, then the switch mirror copies the untested `docs/sprintbias/` edit into `src/` and installs it (`release.sh:648` gate runs before `release.sh:671` mirror).:

````
      expected: on the switch release (no `docs/sprintbias.installed`), the suite gate proves the code the release ships, so an edit made only in the installed copy reruns the suite on it (or the switch mirror runs before the gate)
      actual: the gate tests `src/` with a green stamp that ignores `docs/`, then the switch mirror copies the untested `docs/sprintbias/` edit into `src/` and installs it (`release.sh:648` gate runs before `release.sh:671` mirror).
      found by the breaker on #991

The breaker's probe:

```
# in a copy of the repo with no docs/sprintbias.installed (git init, no commit)
bash -c '. docs/tests/lib-release-src.sh; sb_release_fingerprint > docs/tmp/run-all.pass'
echo "# edit only in installed copy" >> docs/sprintbias/lib.sh
./release.sh --dry-run | grep -E "Switch|lib.sh|Suite gate"
# ▸ Switch: no docs/sprintbias.installed yet, so this release first mirrors docs/ into src/ once:
#   ~ docs/sprintbias/lib.sh (edited)
# ▸ Suite gate: green — docs/tmp/run-all.pass matches these files; the suite would not rerun
```
````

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
- 2026-12-16 · fix pass round 2 of plan 78: `bash docs/tests/test-release.sh` flaky: 1 of 2 runs failed (last exit 1), then passed again:

        FAIL: this checkout's docs/sprintbias/, sprint.sh and src/ are unchanged (expected '3192072471 3109 docs/sprintbias/ai/bug-creation.md
      Results: 73 passed, 1 failed
- 2026-12-16 · flaky: bash docs/tests/test-release.sh · 1 of 2 runs failed (last exit 1), then passed · fix task #1002



## Completed

**Summary**: On the switch release, `release.sh` now mirrors `docs/` into `src/` before the suite gate, so the gate and its stamp fingerprint cover the code the release ships, and an edit made only in the installed copy reruns the suite.

### Files changed
release.sh
docs/tests/test-release.sh

### Decided
- Decided: the switch mirror moves ahead of the suite gate (no change to the fingerprint), because the fingerprint already covers `src/`: once the mirror has run, an old stamp no longer matches and the suite reruns on the mirrored code. One order fixes the hole, with no second fingerprint rule to keep in step.
- Decided: the switch copies `src/` to `docs/tmp/release-switch-src/` before it mirrors, and a red suite restores it, because a red suite should leave `src/` as it was (the contract `test-release-tag.sh` "red suite" checks).
- Decided: on the switch, `--dry-run` reports "Suite gate: would run … (the switch mirror changes src/ first)" whenever the mirror has changes, because the real run's stamp cannot match code that is not mirrored yet.

### Assumptions
- None.

### Doc follow-ups
- None. `docs/guides/running-tests.md` and `CONTRIBUTING.md` step 5 still say the suite gate runs "before the mirror"; #992 already rewrites those sections for the `src/` model.

### Tests
- `bash docs/tests/test-release.sh`: 74 passed, 0 failed, under `bash` and `/bin/bash`. The new breaker case writes a green stamp, edits only `docs/sprintbias/lib.sh`, then checks three things: the dry run says the suite would rerun, the release runs the suite, and the mirror line prints before the suite gate. Against the old order those three checks fail.
- `bash docs/tests/test-release-tag.sh`: 66 passed, 0 failed (`bash` and `/bin/bash`).
- `test-upgrade-layout.sh` 42/0, `test-files-only.sh` 67/0, `test-shell.sh` 103/0, `test-setup-guard.sh` 72/0.

**Proof**: 2026-12-16 · bash docs/tests/test-release.sh · pass (flaky: 1 of 2 runs failed)
