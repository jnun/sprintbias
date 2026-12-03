# Task 748: History and plan think count on files, not git history

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: none
**Dependents**: 750
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-history.sh, docs/tests/test-plan-think-report.sh
**Refined**: 0
**Reworked**: 0

## Problem

`history` reads a retired plan's title from `git log` / `git show`, takes `--since <git ref>` to pick records from a ref's tree, and `git add`s its record. When a `plan think` pass ends early it tells the person "'git restore <path>' undoes a tracked edit". Each leans on git as the record or the backup. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [x] `history --since` takes a date (YYYY-MM-DD) only; anything else (a tag, a commit, a typo) prints one line naming the date form and exits 1, inside git or out; the ref cases in `test-history.sh` (~95-117, the subfolder `--since m1` case ~160 and `--since r1` ~248) become that one-line refusal or move to dates (`bash docs/tests/test-history.sh`)
- [x] Every surface that names the flag reads `--since <date>`: `help/_registry` (line 32), `help/history.md`, `DOCUMENTATION.md` (~199), `docs/guides/command-matrix.md` (~215) (`bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`)
- [x] In `history record`, a retired plan's title comes from its `docs/history/*-plan-N-*.md` record (`# Plan N: title`), else "Plan N"; the "title from git" / "from HEAD" / subfolder-title checks (~220-223, ~268-269) become record-file and "Plan N" cases (`bash docs/tests/test-history.sh`)
- [x] `history record` writes without `git add` and prints no "staged" line; the "record is staged" checks (~226, ~270) assert nothing is staged; `grep -n 'git ' docs/sprintbias/scripts/history.sh` finds no command (`bash docs/tests/test-history.sh`)
- [x] A `plan think` pass that ends early lists the files it changed (already true via `print_change_report`) and drops the `git restore` hint (~587); the partial case in `test-plan-think-report.sh` (~186) asserts the output lacks `git restore` (`bash docs/tests/test-plan-think-report.sh`)
- [x] `CHANGELOG.md` ## Unreleased carries one ### Changed bullet: `history --since` takes a date

## Signoff (human)


## Notes

- Decided: git may serve as a read-only tool over the files on disk (`git ls-files -co --exclude-standard` to list them, `git hash-object` to hash their current content), because git is required, it is fast and reads the files themselves; git's records (log, show, HEAD, stash, a commit's diff) never decide state.
- Consequence: `history --since` takes a date only, was a date or a git ref, because the records in `docs/history/` carry their dates and git refs are the person's narrator, not the framework's.
- Decided: a retired plan's title skips `docs/plans/` (its file is gone by definition: `sprintbias_find_plan` already sent open plans to `plan done`) and reads the plan's history record, else "Plan N", because the record is the file that outlives the plan.
- Decided: two releases on one day split by date only now; the person picks the later date or trims the notes, because a same-day split is rare and the date form needs no git.
- Decided: the refusal reads like `Error: --since takes a date (YYYY-MM-DD), e.g. --since 2026-10-01.` on stderr, exit 1, because one line naming the form is all the person needs.

## References

- docs/sprintbias/scripts/history.sh (~5-270), docs/sprintbias/help/history.md
- docs/sprintbias/scripts/plan-think.sh (~587)

## Grounding

**Touching:** docs/sprintbias/scripts/history.sh, docs/sprintbias/help/history.md, docs/sprintbias/help/_registry, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/sprintbias/scripts/plan-think.sh, docs/tests/test-history.sh, docs/tests/test-plan-think-report.sh, CHANGELOG.md

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (user manual), `docs/guides/command-matrix.md` (command surface map), `docs/history/` (plan and tasks records)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (a changed flag updates registry, help page, manual and command matrix together); `docs/sprintbias/guides/doc-style.md` for the help text.
**Terms:**
- None.
**Conflicts:**
- `DOCUMENTATION.md` (~199), `help/_registry` (32), `help/history.md` and `command-matrix.md` (~215) promise `--since <date|tag/ref>` → the work narrows all four to a date in this change (the Consequence in Notes).
- Plan 49 lists 744 as touching DOCUMENTATION.md and says 744-749 share no file; this task's one-line edit at DOCUMENTATION.md ~199 shares that file → `work` holds the two apart by **Touching:**; no dependency, either may land first.
- `plan-think.sh` ~49 uses `git hash-object` → allowed by the read-only-lister Decided line; left as is.

## Questions

**Status: READY**

### Already complete
- `plan-think.sh` ~584 already calls `print_change_report` on a partial run, so the early-ending pass already lists the files it changed; only the `git restore` line (~587) remains.
- Date-form `--since` already works without git (`test-history.sh` ~116 "date form works without git").

### Remaining work
- `history.sh`: drop the ref branch (~260-275), `IN_GIT`, `git add` and the "staged" line (~140, ~233-235), and replace `retired_plan_title` (~178-195) with a read of `docs/history/*-plan-N-*.md`'s `# Plan N:` heading; update the header comment and usage line.
- Narrow `--since` to a date in `_registry`, `help/history.md`, `DOCUMENTATION.md`, `command-matrix.md`; add the CHANGELOG bullet.
- Remove the `git restore` hint in `plan-think.sh` ~587.
- Rework the ref, git-title and staged cases in `test-history.sh`; add a lacks-`git restore` check to `test-plan-think-report.sh`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `history --since` takes a date only, `history record` writes its file without git and reads a retired plan's title from its history record, and a partial `plan think` pass drops the `git restore` hint.

Tests run: `bash docs/tests/test-history.sh` (61 passed), `bash docs/tests/test-plan-think-report.sh` (142 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh` (both clean); `grep -n 'git' docs/sprintbias/scripts/history.sh` finds nothing.

### Decided
- Decided: fixed history --since refuses a month outside 01-12 or a day outside 01-31 (2026-13-01, 2026-10-32, 2026-00-10) with the one date-form line, exit 1, because the YYYY-MM-DD shape check took such a typo as a date and printed "No history records since 2026-13-01." with exit 0, against the help page's "anything else prints one line naming the date form and exits 1"
- Decided: fixed history record's retired-plan title skips a record whose slug names the plan but whose heading is another plan's (plan-3-plan-7-…), scanning on to the plan's own `# Plan N:` record, because the glob stopped at the first match and wrote "Plan N" over the real title
- Consequence: `history --since` takes a date only, was a date or a git ref, because the records in `docs/history/` carry their dates and git refs are the person's narrator, not the framework's.
- Decided: the date check runs at argument parse, so a missing value and a non-date print the same one line and exit 1, because one rule covers both.
- Decided: the partial `plan think` message keeps "The files above may be half-updated" and points at re-running or fixing by hand, because the warning still helps once the git hint is gone.
- Decided: the help page tells a person with two same-day releases to pick the later date or trim the notes, because the ref split is gone.
- Decided: a retired plan's title reads only a record headed `# Plan N:`, skipping another plan's record whose slug names plan N (`plan-29-plan-28-…`), because the glob matched that record first and wrote "Plan N" over the real title.
- Decided: fixed `history --since` to refuse a month outside 01-12 or a day outside 01-31 (2026-13-01) with the date-form line, because it took that typo as a date and printed "No history records since 2026-13-01." with exit 0

### Edges found
- CRLF plan record: the title read strips `\r` (covered in test-history.sh, plan 12).
- Retired plan whose file git still knows but with no history record: now "Plan N", git ignored (subfolder case, plan 6).

### Overlap
- `bash docs/tests/test-policy.sh` fails one check: `docs/sprintbias/lib.sh` comment blocks at ~1471 and ~4862 run 4 lines. lib.sh is task 747's Touching file, not changed here.

### Files changed
- docs/sprintbias/scripts/history.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/help/history.md
- docs/sprintbias/help/_registry
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-history.sh
- docs/tests/test-plan-think-report.sh
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-history.sh && bash docs/tests/test-plan-think-report.sh · pass

**Breaker**: 14 cases tried · polish


**Polished**: 2026-12-02 · 10 fixed · 0 filed
