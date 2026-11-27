# Task 663: Fix #654: Changelog: one plain Fixed bullet under Unreleased

**Feature**: none
**Created**: 2026-11-25
**Docs**: none
**Plan**: 45
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #654
**Crew**: none
**Tests**: docs/tests/test-changelog.sh, docs/tests/test-chat-folder.sh
**Refined**: 0
**Reworked**: 0

## Problem

`CHANGELOG.md`'s `## Unreleased` section carries two `### Fixed` headings (lines 19 and 25), so the next `./ship.sh` roll copies the duplicate into the release notes and readers see the fixes split in two lists. Review of #654 caught it; #654's own bullet sits under the second heading. Nothing checks the changelog's shape, so the same slip already shipped once (`## 0.0.152` has two `### Changed`) and will recur whenever parallel tasks each add a heading.

## Done when (automated)

- [x] A new `docs/tests/test-changelog.sh` fails when any `## ` section of `CHANGELOG.md` holds the same `### ` heading twice, or a `### ` heading with no bullet under it, and names the section and heading. It covers each case with a fixture: one heading per kind (pass), a duplicate `### Fixed` (fail), an empty `### Fixed` directly before another heading (fail), an empty heading at the end of the file (fail), and the repo's real `CHANGELOG.md` (pass). (`bash docs/tests/test-changelog.sh`)
- [x] `## Unreleased` has one `### Fixed` list holding every Fixed bullet now under either heading, #654's sweep bullet included, with no blank line splitting the list; `## 0.0.152`'s two `### Changed` lists become one. Wording of the bullets is unchanged. (`bash docs/tests/test-changelog.sh`)
- [x] The original's tests still pass: `bash docs/tests/test-chat-folder.sh`

## Signoff (human)

None — the outcome is proven by the tests above.

## Notes

- Decided: the check lives in a new `docs/tests/test-changelog.sh`, not `test-chat-folder.sh`, because the defect is in the changelog's shape, not the sweep; the sent-back line named the original's test only as its home by default.
- Decided: the check covers every `## ` section, not just Unreleased, because the 0.0.152 duplicate shows released sections drift too and merging its two Changed lists is a one-file, wording-preserving edit to a repo-only file.
- Decided: `ship.sh`'s roll stays as is (no auto-merge of headings), because a test that fails before ship is simpler than teaching the roll to rewrite sections.
- Decided: the test reads the repo's `CHANGELOG.md` from the project root and uses fixture copies in a temp dir for the failing cases; it follows the unit-script contract in `docs/guides/running-tests.md`.

## References

- docs/tasks/review/654-the-chat-folder-sweep-exits-when-its-terminal-inpu.md
- `CHANGELOG.md:10-32` (Unreleased), `CHANGELOG.md:158-198` (0.0.152)
- `ship.sh:211-244` (`roll_changelog`: renames Unreleased whole, keeps its headings as written)
- `docs/guides/running-tests.md` (unit-script contract)

## Grounding

**Sources:** `CONTRIBUTING.md` (change steps: one bullet under `## Unreleased` per user-facing change), `docs/guides/running-tests.md` (unit-script contract for the new test)
**Standards:** `CONTRIBUTING.md` → ## Making a change, step 4 (bullets go under `### Added`, `### Changed` or `### Fixed` in `## Unreleased`); `docs/guides/running-tests.md` → unit-script contract, for the new script's shape.
**Terms:**
- None.
**Touching:** docs/tests/test-changelog.sh, CHANGELOG.md
**Conflicts:**
- The sent-back Done when named `test-chat-folder.sh` as the test for a changelog defect → the changelog check goes in a new `test-changelog.sh`; `test-chat-folder.sh` stays as the regression run for #654.

## Test log

- 2026-11-25 · sent back from review (#654):

```
Changelog: one plain Fixed bullet under Unreleased — fail (`CHANGELOG.md:18-20`). The bullet is fine, but `## Unreleased` now has an empty `### Fixed` heading immediately followed by a second `### Fixed`. When `ship.sh` rolls the section, the release notes will carry the duplicate. The diff mixes several tasks' work, so I can't tell whether this task added it. The 654 bullet sits under the second heading.
```

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked: `CHANGELOG.md` still has `### Fixed` at lines 19 and 25 under `## Unreleased` (the first is no longer empty; it now holds three bullets) and a blank line inside the second list (line 30); `## 0.0.152` has `### Changed` at lines 168 and 188; no script under `docs/tests/` checks the changelog's shape; `ship.sh` `roll_changelog` renames the section without touching headings.

### Remaining work
- Write `docs/tests/test-changelog.sh` with the five fixture cases, failing on the current file.
- Merge Unreleased's two `### Fixed` lists and 0.0.152's two `### Changed` lists; the new test then passes.
- Run `bash docs/tests/test-chat-folder.sh` to confirm #654 still holds.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A new `docs/tests/test-changelog.sh` fails on a repeated or empty `### ` heading in any `CHANGELOG.md` section, and the changelog's two duplicate headings (Unreleased `### Fixed`, 0.0.152 `### Changed`) are merged into one list each with bullet wording unchanged.

Tests run: `bash docs/tests/test-changelog.sh` (failed on the real changelog before the merge, 5/5 after), `bash docs/tests/test-chat-folder.sh` (146 passed).

### Decided
- Decided: a heading counts as empty when no line starting with `- ` follows it before the next `## `/`### ` heading or the end of the file, because every bullet in the changelog uses that marker and it keeps the check a few lines of awk.
- Decided: 0.0.152's second `### Changed` bullets join the end of its first `### Changed` list, in their original order, because that keeps wording and order and only removes the heading.

### Edges found
- shape: a released section (0.0.152) already carried a duplicate heading, so the check covers every section, not only Unreleased.
- malformed: `### Fixed ` (trailing space) or `###  Fixed` beside `### Fixed` passed as two headings though both render as Fixed; headings are now compared with blanks and CR normalized, and a CRLF file names them without the CR.
- many: a second `## Unreleased` (two parallel tasks each adding the section) passed, and `ship.sh`'s roll renames only the first; a repeated `## ` section now fails.
- malformed: `### fixed` beside `### Fixed` passed as two headings; heading keys now ignore case.
- malformed: `### Fixed ###` (closing hashes, which render as Fixed) beside `### Fixed` passed; closing hashes are now dropped before comparing.
- malformed: a heading whose only bullets use `*` or `+` (valid Markdown list markers) was reported as having no bullet; `*` and `+` now count.

### Files changed
- docs/tests/test-changelog.sh
- CHANGELOG.md

Overlap: task 665 also touches `CHANGELOG.md`; this task changed only the heading layout of the Unreleased `### Fixed` list and 0.0.152, re-read right before the edit.

### Rules checked
- **Done when 1: the new test fails on a repeated or empty `### ` heading and names the section and heading** — pass (`docs/tests/test-changelog.sh:22-39`). The awk check resets `seen` at each `## ` section and reports "`<section>: <heading> appears twice`" or "`has no bullet`". It also checks the last heading at the end of the file (`END { close_heading() }`).
- **Done when 1: all five fixtures are there** — pass (`docs/tests/test-changelog.sh:56-116`). It has one heading of each kind (pass), a duplicate `### Fixed` (fail), an empty `### Fixed` right before `### Changed` (fail), an empty heading at the end of the file (fail), and the real `CHANGELOG.md` (pass). Each fail case also matches the message text, so the case only passes when the section and heading are named. `bash docs/tests/test-changelog.sh` gives 5 passed, 0 failed.
- **Done when 2: Unreleased has one Fixed list with no blank line splitting it** — pass (`CHANGELOG.md:19-28`). There is a single `### Fixed`, its eight bullets are contiguous, and #654's sweep bullet is included (`CHANGELOG.md:24`).
- **Done when 2: 0.0.152's two Changed lists become one** — pass (`CHANGELOG.md:164-177`). The second list's nine bullets now follow the first list in their original order, and the second `### Changed` heading is gone.
- **Done when 2: bullet wording is unchanged** — pass (`CHANGELOG.md`). Every line the diff removes reappears word for word among its added lines (`grep -vxFf` of removed against added returns nothing).
- **Done when 3: the original's tests still pass** — pass (`docs/tests/test-chat-folder.sh`): 146 passed, 0 failed. Its diff (the `lib-pty.sh` typist and the per-run `SLOW` sleep) isn't in this task's Files changed and belongs to the other plan 45 work.
- **Unit-script contract** — pass (`docs/tests/test-changelog.sh:1-19,118-120`):
- **The test reads the live file but never writes it (Decided)** — pass (`docs/tests/test-changelog.sh:116`). It only reads `$ROOT/CHANGELOG.md`, and the failing cases use temp fixtures.
- **`ship.sh`'s roll is left alone (Decided)** — pass. `ship.sh` is not in the diff, and checking before ship keeps the roll simple.
- **Only repo-only files changed, nothing shipped** — pass. `CHANGELOG.md` and `docs/tests/` are both dev-only in the CONTRIBUTING repo map, so nothing under `src/` or the shipped surfaces needs a matching edit.
- **No `CHANGELOG.md` bullet for this change** — pass. The change is internal to the changelog and tests, with no user-facing behaviour, so CONTRIBUTING step 4 asks for none.

**Proof**: 2026-11-25 · bash docs/tests/test-changelog.sh && bash docs/tests/test-chat-folder.sh · pass
