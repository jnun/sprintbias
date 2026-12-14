# Task 877: profile check reads a glob path in the project map (docs/x/*-lib.sh) as missing; match it as a glob

**Feature**: none
**Created**: 2026-12-11
**Plan**: 66
**Size**: small
**From plan**: 65
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

`sprintbias_profile_check` in docs/sprintbias/lib.sh tests each backticked map path with
`[ -e ]`, so a glob such as `docs/sprintbias/scripts/*-lib.sh` in ## Code reads as
"no longer exist" and `./sprint.sh profile check` exits 1 although files match.
Task 870 reworded this repo's map around it.

## Done when (automated)

- [x] A map that lists a glob with at least one match (`docs/lib/*-lib.sh` in ## Code, `docs/lib/*.sh` in ## Sources of truth) checks clean, and `sprintbias_profile_check` returns 0: `bash docs/tests/test-profile.sh`
- [x] A glob that matches nothing (`docs/none/*-x.sh`) is still named on the "no longer exist" line beside a plain missing path, and the check returns 1: `bash docs/tests/test-profile.sh`
- [x] A glob listed under ## Sources of truth or ## Policy feeds the files it matches into `sprintbias_map_fingerprint`: editing a matched file reads "may be out of date" after a fresh stamp: `bash docs/tests/test-profile.sh`
- [x] Paths with spaces, a `?` or `[ab]` glob, and a path with a trailing `/` keep today's verdicts; the check stays bash 3.2 safe and runs clean under `set -euo pipefail`: `bash docs/tests/test-profile.sh`
- [x] This repo's own map checks without a glob complaint: `./sprint.sh profile check`

## Signoff (human)

None — the suite proves every outcome.

## Notes

- Reproduced 2026-12-11 in a docs/tmp sandbox: a map listing `docs/lib/*-lib.sh` with `docs/lib/a-lib.sh` present prints "lists 4 path(s) that no longer exist: … docs/lib/*-lib.sh docs/lib/*.sh …" and returns 1.
- `_sprintbias_map_listed` drops tokens whose first character is `*`, `<`, `>`, `$` or `-`, so `*-lib.sh` alone is skipped today; a glob with a folder in front reaches the `[ -e ]` test in `sprintbias_profile_check`.
- Decided: a listed glob is present when it matches at least one file or folder, tested with `compgen -G` (bash 3.2 safe, no `shopt` change leaks into callers), because that is how a shell reads the same pattern and it keeps the zero-match case reported.
- Decided: a glob listed under ## Sources of truth or ## Policy is tracked through the files it matches in `sprintbias_map_fingerprint`, because the map says those files matter and a stale-map check that skips them silently misses their changes; a ## Code glob stays untracked like every ## Code path.
- Decided: `**` reads as a plain `*` (no `globstar`), because the check is a presence test and a single-level match is enough to prove the pattern points somewhere real.
- Decided: `{a,b}` brace forms and `<placeholder>` tokens stay as they are, because they are not globs to the shell's `-G` test; a gap there gets its own task.

## References

docs/sprintbias/lib.sh (`sprintbias_profile_check`, `_sprintbias_map_listed`, `sprintbias_map_fingerprint`)
docs/tests/test-profile.sh (Test 10d block: dead pointers, #450, Task 747 stamp cases)
docs/sprintbias/scripts/profile.sh (`profile check`)
docs/sprintbias/guides/test.md (## Edge cases)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-profile.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/profile.sh
**Sources:** `docs/guides/running-tests.md` (how we prove work), `CONTRIBUTING.md` (change steps, CHANGELOG bullet), `CLAUDE.md` (human-owned actions)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, the cases the new checks cover; `docs/guides/running-tests.md` → unit-script contract for the new assertions
**Terms:**
- **project map** — None. (no glossary entry; `docs/project.md` names it)
**Conflicts:**
- This repo's map was reworded by task 870 to avoid a folder-prefixed glob → the work leaves the map as written; task 880 owns map wording.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_profile_check` in docs/sprintbias/lib.sh tests each listed path with `[ -e "${p%/}" ]`, which reads a glob as one literal name.
- `_sprintbias_map_listed` filters only tokens that start with `*<>$-` or `http`; `docs/x/*-lib.sh` passes through.
- `sprintbias_map_fingerprint` tracks a src path only when it is a file or folder, so a listed glob adds nothing.
- docs/tests/test-profile.sh covers globs only for `sprintbias_dead_pointers` (#855), never for the listed-path line.

### Remaining work
- Match listed globs with `compgen -G` in `sprintbias_profile_check`; a zero-match glob still reports as missing.
- Expand ## Sources of truth / ## Policy globs to their matched files in `sprintbias_map_fingerprint`.
- Add the cases above to docs/tests/test-profile.sh next to the #450 / Task 747 block.
- One `### Fixed` bullet under `## Unreleased` in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `sprintbias_profile_check` counts a listed glob as present when `compgen -G` finds a match, and `sprintbias_map_fingerprint` tracks the files a ## Sources of truth or ## Policy glob matches.

Tests run: `bash docs/tests/test-profile.sh` (335 passed, under the PATH bash and /bin/bash 3.2), `bash docs/tests/test-commands.sh`, `./sprint.sh profile check`.

New tests (docs/tests/test-profile.sh, "Task 877" block) guard:
- a matching glob checks clean and returns 0 under `set -euo pipefail` (the false "no longer exist" line);
- a zero-match glob is named beside a plain missing path and returns 1 (no silent pass);
- `?`, `[ab]`, `**`, a literal name holding `[x]`, and trailing-`/` folders get the right verdicts;
- edits to files a Sources of truth glob or a Policy glob matches read stale, and a ## Code glob stays untracked.

### Decided
- Decided: fixed help profile says a listed glob counts while it matches, because the help named no glob form for the listed-path check, so users could not learn the map accepts one
- Decided: presence is `[ -e ] || compgen -G`, with no glob-character pre-check, because `compgen -G` on a literal missing path matches nothing and returns 1, so one rule covers both and stays clear of the bash 3.2 parser bug with `case` patterns inside `$( )`.
- Decided: the fingerprint expands a listed path that does not exist through `compgen -G` and walks each match like a listed file or folder, so a matched folder is tracked the same way as a listed one.
- Decided: the `set -euo pipefail` case sources lib.sh first and then turns strict mode on, because that is how `profile.sh` runs the check; sourcing lib.sh in a bare sandbox under `-e` fails before this code runs.
- Decided: this repo's map is left unstamped, because task 880 owns the map; `./sprint.sh profile check` names no glob, and its "may be out of date" line comes from other working-tree edits (the fingerprint is identical under the old and new lib.sh).
- Decided: fixed help profile's check list to say a listed glob counts while it matches, because the help is where people learn which map forms the check accepts.

### Edges found
- bash 3.2: a `case … in *[*?[]*) …` inside `$( )` is a syntax error; dropped in favor of plain `compgen -G`.
- env: sourcing lib.sh under `set -e` in a sandbox with no config exits 1 silently; that failure is older than this change and does not involve the check.

**Proof**: 2026-12-11 · bash docs/tests/test-profile.sh · pass

### Files changed
- docs/sprintbias/lib.sh
- docs/tests/test-profile.sh
- CHANGELOG.md

## Test log
- `bash docs/tests/test-profile.sh`: every test failed with `lib.sh: line 1798: syntax error near unexpected token ';;'` (a case inside a command substitution); fixed by removing the case.
- `bash docs/tests/test-profile.sh`: "#877: globs with a match check clean … (expected exit 0, got 1)": `set -euo pipefail` was set before sourcing lib.sh; fixed by setting it after, as profile.sh does.


**Breaker**: 9 cases tried · polish


**Polished**: 2026-12-11 · 3 fixed · 0 filed
