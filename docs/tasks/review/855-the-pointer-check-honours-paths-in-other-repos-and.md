# Task 855: The pointer check honours paths in other repos and globs

**Feature**: none
**Created**: 2026-12-10
**Plan**: 63
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

`profile check` flags pointers that lead nowhere, but it reads any token whose first folder exists locally as a path in this repo. A decision register that cites another repo's paths ("Paths are relative to the api repo") got 29 false alarms. It also strips trailing punctuation before testing for a glob, so `ios/.env.*` is checked as the missing file `ios/.env`.

## Done when (automated)

- [x] A path written `<repo>:<path>` (for example `api:docs/guides/auth.md`, also when a local `api/` folder exists) is read as another repo's and never checked; `bash docs/tests/test-profile.sh`.
- [x] A crew file or Policy doc whose first 10 lines say `Paths are relative to <name>` (any case, any wording after it) has none of its paths checked, while other files' dead paths are still flagged; `bash docs/tests/test-profile.sh`.
- [x] A token holding a glob or placeholder character (`*`, `?`, `[`, `<`, `{`) is tested before trailing punctuation is stripped and is never reported: `ios/.env.*`, `ios/.env.?`, `docs/*.md.` and `` `ios/.env.*`, `` all stay silent; `bash docs/tests/test-profile.sh`.
- [x] Plain dead paths still flag as before (the Test 10d cases stay green) and this repo still scans clean under 1s; `bash docs/tests/test-profile.sh`.
- [x] `help profile` names the dead-pointer check and both ways to mark another repo's paths (`repo:path`, a `Paths are relative to <name>` line); `bash docs/tests/test-docs.sh`.

## Signoff (human)

None — the shell tests prove every outcome.

## Notes

- Decided: the glob fix moves the placeholder test in `sprintbias_dead_pointers` (lib.sh) ahead of the trailing-punctuation `sub`, and adds `?` to the class, because the strip turns `ios/.env.*` into `ios/.env` and `?` is a shell glob too.
- Decided: `repo:path` is recognised as a token whose part before the first `/` holds a `:` (no `://`), skipped explicitly, because today it is skipped only by luck (`api:docs` is not a folder) and the rule should be stated and tested.
- Decided: the "Paths are relative to" marker is read from a file's first 10 lines, case-insensitive, and skips that whole file, because a register that cites another repo does so throughout and a header line is how people already write it.
- Consequence: crew files and Policy docs gain two ways to mark another repo's paths (`repo:path`, a `Paths are relative to <name>` header), was none, because cross-repo registers drew false alarms.

## References

docs/sprintbias/lib.sh (sprintbias_profile_check, pointer extraction)
docs/sprintbias/help/profile.md
docs/tests/test-profile.sh (Test 10d: dead pointers)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/help/profile.md, docs/tests/test-profile.sh, CHANGELOG.md
**Uses:** docs/tests/test-docs.sh
**Sources:** `docs/sprintbias/lib.sh` (sprintbias_dead_pointers, sprintbias_profile_check), `docs/sprintbias/help/profile.md` (profile command help)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (one check per case: glob forms, repo prefix, header marker, re-run)
**Terms:**
- None.
**Conflicts:**
- `help profile` lists what `profile check` flags but omits dead pointers (task 542 added them) → add that line with the two cross-repo forms.

## Questions

**Status: READY**

### Already complete
- `sprintbias_dead_pointers` in lib.sh scans crew files and Policy docs; Test 10d in test-profile.sh covers dead paths, `../` links, fences, comments and CRLF.
- A `repo:path` token is already silent by accident: its first folder (`api:docs`) is never a local dir. Verified with a scratch crew file. No explicit rule or test.
- Brackets already skip (`[`, `<`, `{` are in the placeholder class).
- Defect confirmed: `ios/.env.*` and `ios/.env.?` both report as `ios/.env (docs/crew/a.md)`, because trailing `*`/`.`/`?` are stripped before the placeholder test, and `?` is missing from it.

### Remaining work
- Move the placeholder test ahead of the trailing strip and add `?`.
- Skip `repo:path` tokens explicitly; test with a local folder of the repo's name present.
- Skip files whose first 10 lines carry `Paths are relative to`.
- Add the dead-pointer line and both forms to help/profile.md; one CHANGELOG `### Fixed` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The dead-pointer check now skips `repo:path` tokens, files that say `Paths are relative to <name>` in their first 10 lines, and any token with a glob or placeholder character, tested before trailing punctuation is stripped. Tests run: `bash docs/tests/test-profile.sh` (290 passed), `bash docs/tests/test-docs.sh`; this repo's `sprintbias_dead_pointers` returns nothing and `profile check` runs in 0.7s.

### Decided
- Decided: fixed dead-pointer check flags a plain dead path before a closing bracket (`[see docs/x.md]`) again, by stripping trailing punctuation (never * or ?) before the glob test, because the reordered glob test read the `]` as a glob and silenced a dead path that flagged before
- Decided: `?` and `*` leave the trailing-punctuation strip's class, and the glob/placeholder test (`<>{}[]*?$~`, plus `://`) reads what the strip leaves, because a token holding them is skipped whole.
- Decided: a token that opens with `*` (markdown bold, `**docs/x.md**`) has its closing `*`s stripped before the glob test, because the earlier order checked bold paths and the glob test must keep doing so.
- Decided: `repo:path` is a token whose part before the first `/` holds a `:`, skipped after URLs, because the rule should be stated, not left to `api:docs` never being a folder.
- Decided: the `Paths are relative to` marker is read with `head -n 10 | grep -qi` in the shell before the scan and drops the file from the list, because it skips the whole file and stays out of the awk.
- Consequence: crew files and Policy docs gain two ways to mark another repo's paths (`repo:path`, a `Paths are relative to <name>` header), was none, because cross-repo registers drew false alarms.
- Decided: trailing punctuation (never `*` or `?`) is stripped before the glob test, because testing first read the `]` in `[see docs/x.md]` as a glob and silenced a plain dead path.

### Edges found
- glob forms: `ios/.env.*`, `ios/.env.?`, `docs/*.md.` and `` `ios/.env.*`, `` all silent.
- bold path: `**docs/bold-gone.md**` still flags (the reordering would have hidden it).
- marker: any case, in a Policy doc; a marker on line 12 skips nothing.
- repo prefix: silent with a local `api/` folder present and without one.
- a sentence-final `?` (`see docs/x.md?`) now skips that token, the price of `?` as a glob per the Done when.

### What the new tests guard (test-profile.sh, Test 10d "Task 855")
- repo:path and the header marker keep another repo's paths silent while other files' dead paths still flag; globs never report; bold and plain dead paths still flag. Asserts read `sprintbias_dead_pointers` directly, because the check line names only the first four.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/help/profile.md
- docs/tests/test-profile.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-profile.sh · pass

**Breaker**: 46 cases tried · polish

**Polished**: 2026-12-11 · 6 fixed · 2 filed
