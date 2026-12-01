# Task 727: test-manual-lean fails: DOCUMENTATION.md is 4016 words (cap 3900) and its help-fast checks read the retired help/fast.md

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

`bash docs/tests/test-manual-lean.sh` fails 4 checks, seen during #708's full-suite run: DOCUMENTATION.md is 4016 words against its 3,900 cap (HEAD had 3,874, so uncommitted plan-48 edits grew it), and three `help fast:` checks (lines 76-79) still read docs/sprintbias/help/fast.md, which was deleted when `fast` retired into `config set FAST`. Trim the manual under the cap and point those checks at the live page (help/config.md or help/work.md), or drop them if the content left with the command.

## Done when (automated)

- [x] DOCUMENTATION.md is 3,900 words or fewer with every rule section 7 of the test guards still present, proved by `bash docs/tests/test-manual-lean.sh` (section 1 budget and section 7 pass)
- [x] The three `help fast:` checks in docs/tests/test-manual-lean.sh read docs/sprintbias/help/config.md (labels `help config: …`): `--jobs` and `banner` match its Fast mode section as it stands, and the dev-server advice matches a restored line there ("Fast is safest on a dev server or a clean git tree."), proved by `bash docs/tests/test-manual-lean.sh` reporting 0 failed
- [x] No test script names the deleted help/fast.md, proved by `grep -rn 'help/fast.md' docs/tests/` printing nothing; `bash docs/tests/test-docs.sh` and `bash docs/tests/test-no-stale-refs.sh` still pass

## Signoff (human)

- [ ] None — a machine proves everything.

## Notes

- Decided: point the fast checks at help/config.md, because `fast` retired into `config set FAST` and config.md's Fast mode section is the page that now carries the jobs count and the banner.
- Decided: restore the one-line "safest on a dev server or a clean git tree" advice in help/config.md's Fast mode section, because it is safety guidance that left with help/fast.md and nothing else carries it; one line keeps the check meaningful.
- Decided: trim the manual by deleting restated text (lines another page already holds), not by lowering detail a reader needs, because #713 rewrites the manual down to 2,500 words next and this task only restores a green suite.
- Decided: this task lands before #713 and keeps the 3,900 cap, because the suite is red now; #713 then lowers the cap to 2,500 and moves checks again. Both touch DOCUMENTATION.md and test-manual-lean.sh, so the runner takes them in turn.

## References

- docs/tests/test-manual-lean.sh (budget :34-36, moved-rule checks :65-83)
- docs/sprintbias/help/config.md (Fast mode :52-57)
- DOCUMENTATION.md
- docs/tasks/next/713-manual-config-and-templates-one-glossary-one-line.md (the larger manual trim that follows)

## Grounding

**Touching:** DOCUMENTATION.md, docs/tests/test-manual-lean.sh, docs/sprintbias/help/config.md
**Sources:** `DOCUMENTATION.md` (product manual for users' projects), `docs/sprintbias/help/config.md` (config command help, home of fast mode), `docs/guides/running-tests.md` (test ladder and unit-script contract)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain, short sentences for the manual trim; `CLAUDE.md` → Guiding principles 2 (minimize context cost) for what to cut.
**Terms:**
- None.
**Conflicts:**
- test-manual-lean.sh reads docs/sprintbias/help/fast.md, which no longer exists → the checks move to help/config.md (Decided above).
- #713 (next) also edits DOCUMENTATION.md and this test, lowering the cap to 2,500 → this task keeps 3,900 and only restores green; #713 builds on it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `bash docs/tests/test-manual-lean.sh`: 62 passed, 4 failed — manual is 4,004 words (> 3,900), and `help fast: --jobs`, `banner`, `dev server advice` fail on the missing docs/sprintbias/help/fast.md.
- help/config.md:54 and :57 already carry `--jobs` and the `fast: on|off` banner; the dev-server / clean-git-tree advice (HEAD's help/fast.md:25-26) exists nowhere now.

### Remaining work
- Trim DOCUMENTATION.md by at least 104 words, keeping the section 5 and 7 rules.
- Repoint the three fast checks to help/config.md and add the one-line dev-server advice there.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-manual-lean.sh` (start): 69 passed, 6 failed — manual 4,115 words (> 3,900); `help fast:` --jobs, banner, dev server advice read the deleted help/fast.md; section 7 "Words used here lacks a close for **human test** / **person-only task**" (its grep still wanted `promote`, renamed to `ship`).

## Completed

**Summary**: The manual is trimmed from 4,115 to 3,892 words by deleting lines other pages hold, the fast checks read help/config.md (which again carries the dev-server advice), and section 7's close check looks for `ship` instead of the retired `promote`.

Tests run: `bash docs/tests/test-manual-lean.sh` (75 passed, 0 failed), `test-docs.sh`, `test-no-stale-refs.sh`, `test-run-journal.sh`, `test-human-test.sh`, `test-plan-lifecycle.sh`, `test-config.sh`, `test-fast.sh`, `test-shell.sh` all pass; `grep -rn 'help/fast.md' docs/tests/` prints nothing.

### Decided
- Decided: section 7's Words-used-here close check matches `ship`, not `promote`, because `promote` was renamed to `ship` and the manual's glossary now closes both terms with `ship --accept`/`ship plan:N`; the check's intent is unchanged.
- Decided: cuts were the Solo bullets (folded into one sentence), crew rule 4's routing detail (guides/crew.md holds it), `config show` example, the status line's hand-removal steps (the `.sprintbias-bak` restore stays), restated pipeline/polish/Grounding/full-suite lines, the `chat plan N` paragraph (help/chat.md holds it), and two long command comments, because each is said elsewhere and no test guards it.

### Edges found
- Stale test: section 7 of test-manual-lean.sh still grepped `promote` after the rename to `ship`; fixed here.
- Neighbor: `bash docs/tests/test-finish-rule.sh` fails 24 checks on the retired blocked/ wording in prompts and build.md (none on the manual); already filed as #728.

### Files changed
- DOCUMENTATION.md
- docs/sprintbias/help/config.md
- docs/tests/test-manual-lean.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-manual-lean.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
