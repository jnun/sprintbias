# Task 831: A test keeps every standard in shape

**Feature**: none
**Created**: 2026-12-10
**Plan**: 59
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-standards.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

The standards are a shipped reference that every project may copy, so each file must keep its shape: an Updated date, one-line rules with a reason, and dated sources. Without a guard, a later edit can drop a reason, leave a source undated, or leak a project-specific name into a file that ships to everyone.

## Done when (automated)

- [x] `bash docs/tests/test-standards.sh` passes on the current library and fails on a fixture that lacks an `Updated:` line, has a bullet under ## Rules without `Why:`, or has a ## Sources bullet that does not end in `checked YYYY-MM-DD`, `cited YYYY-MM-DD`, or (for a field-decisions line) `— YYYY-MM-DD`.
- [x] The test fails on a fixture that names `release.sh`, `src/`, `CONTRIBUTING`, `this repo`, or a word from the short source-project deny list kept in the test; `bash docs/tests/test-standards.sh`.
- [x] The test fails when a layer row in `_index.md` ## Layers names a folder or file that is missing, or a standard file on disk has no row; `bash docs/tests/test-standards.sh`, and `bash docs/tests/run-all.sh` picks it up.

## Signoff (human)

None — the test proves every outcome.

## Notes

- Shape reference: docs/sprintbias/standards/_index.md ## Shape.
- Decided: the Why: check reads only ## Rules, because ## Boundary bullets state a contract, not a rule with a reason (auth/README.md ## Boundary).
- Decided: the table check reads only the ## Layers section, because #829 adds a ## Stacks table to the same file.
- Decided: each failure prints the file and the broken line, because the maintainer fixes it from that one line.
- Decided: a ## Sources bullet passes when it ends in `checked <date>`, `cited <date>`, or `— <date>`, because the three auth files carry a `Field decisions from a production … build — 2026-12-10` line that _index.md ## Shape allows as a source with its date.
- Decided: the test builds its failing fixtures as temp copies of one real standard with one line broken each, and points the checks at a library root it takes as an argument or variable, because the real library stays untouched and each case proves one check.
- Decided: the Layers check splits rows on runs of tabs and reads the last column as a comma list of file stems under the layer folder, because that is the table's form in _index.md today.
- Decided: the test lives under docs/tests/ and never ships, because it is maintainer tooling; run-all.sh already globs test-*.sh, so no edit there.

## References

docs/sprintbias/standards/_index.md
docs/tests/test-docs.sh
docs/guides/running-tests.md

## Grounding

**Touching:** docs/tests/test-standards.sh
**Uses:** docs/sprintbias/standards/, docs/tests/run-all.sh

**Sources:** `docs/guides/running-tests.md` (unit-script contract: sandboxed, ends `Results: N passed, M failed`), `CONTRIBUTING.md` (repo map: docs/tests/ never ships; shipped files carry no release.sh, src/, CONTRIBUTING or "this repo")
**Standards:** `docs/sprintbias/standards/_index.md` → ## Shape (the form each check enforces), ## Layers (the table the coverage check reads)
**Terms:**
- None.
**Conflicts:**
- The first Done when line asked every Sources line for `checked` or `cited`, but auth/README.md, auth/sessions.md and auth/native-tokens.md each end with a dated field-decisions line that has neither → the check also accepts `— <date>`, recorded under ## Notes, and the current library passes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-standards.sh` does not exist.
- Scanned the 32 standard files: each has one `Updated:` line, every ## Rules bullet carries `Why:`, every ## Sources bullet ends in a dated `checked`, `cited` or field-decisions line, and none names release.sh, src/, CONTRIBUTING or "this repo"; every Layers row's files exist on disk.
- `docs/tests/run-all.sh` runs every test-*.sh, so a new script is picked up with no edit.

### Remaining work
- Write `docs/tests/test-standards.sh`: pass on the live library; fail, naming file and line, on fixtures missing `Updated:`, a Rules bullet without `Why:`, an undated Sources bullet, a deny-listed word, a Layers row naming a missing file, and a standard file with no row.
- Confirm `bash docs/tests/run-all.sh --list` shows it.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Added `docs/tests/test-standards.sh`, which checks every shipped standard for an Updated date, one-line rules with Why:, dated sources, no maintainer or source-build words, and a matching ## Layers row, and proves each check on a broken temp copy.

Tests run: `bash docs/tests/test-standards.sh` (20 passed, 0 failed); `bash docs/tests/test-standards.sh docs/sprintbias/standards` (exit 0) and on a copy with one Why: stripped (exit 1, prints `auth/sessions.md:9: rule has no Why: - …`); `bash docs/tests/run-all.sh --list` lists it.

### Files changed
docs/tests/test-standards.sh

### Decided
- Decided: fixed a rule needs its path before ` Why:`, because a bullet `- Why: …` with no rule passed
- Decided: fixed each standard must have ## Rules and a ## Sources source, because a file with either section deleted passed
- Decided: fixed every non-blank line under ## Sources must be a dated `- ` bullet, because an undated `* https://…` source passed
- Decided: fixed a Layers row's Files column ignores trailing tabs and spaces, because a trailing tab crashed the script with `stems[@]: unbound variable` on macOS bash 3.2
- Decided: fixed check_lib strips a trailing slash from the library root, because `bash docs/tests/test-standards.sh docs/sprintbias/standards/` (tab completion) failed every file with "no row in _index.md ## Layers"
- Decided: the deny list holds the source build's domain nouns (heavy equipment, equipment, work order, service log) and leaves the project's own name out, because the test sits in a published repo and naming the project there would publish it.
- Decided: a fixture copies the whole live library rather than one file, because the Layers coverage check needs every file present; each fixture still breaks one line.
- Decided: a non-bullet line under ## Rules fails as "rule runs past one line", because ## Shape asks for one bullet per atomic rule and a wrapped rule copies badly into a guide.
- Decided: `bash docs/tests/test-standards.sh <root>` checks one library root and exits 1 with the broken lines, because a maintainer can check an edited copy without running the fixtures.

- Decided: the library root drops a trailing slash, because tab completion hands `docs/sprintbias/standards/` and every file then failed with "no row".
- Decided: a Layers row's Files column ignores trailing tabs and spaces, because an empty last column crashed the script (`stems[@]: unbound variable` on macOS bash 3.2).
- Decided: every non-blank line under ## Sources must be a dated `- ` bullet, and each file must have ## Rules and a ## Sources source, because a `*` bullet with no date and a deleted section both passed.
- Decided: a rule needs its path before ` Why:`, because `- Why: …` alone passed as a rule.

### What each test guards
- live library passes: the shipped standards meet ## Shape today.
- Updated fixtures (missing, undated): a file without its refresh date.
- Why: fixture: a rule that lost its reason; asserts `file:line` and the line text.
- past-one-line fixture: a rule wrapped onto a second line.
- Boundary fixture: contract bullets stay free of Why:.
- source fixtures (undated URL, undated field-decisions line, cited <date>): every source carries a date, in any of the three allowed forms.
- deny fixtures (7 words): maintainer names and source-build nouns never ship.
- Layers fixtures (missing file, unknown stem, extra file, new layer folder): the index and the files on disk agree both ways.
- polish fixtures (trailing-slash root, trailing whitespace on a Layers row, `*` source bullet, missing ## Sources, missing ## Rules, Why:-only rule): forms people type and hand edits.

### Edges found
- test harness: a fixture counter incremented inside `$(...)` never advanced, so all fixtures shared one dir; fixed with `mktemp -d` per fixture.

**Proof**: 2026-12-10 · bash docs/tests/test-standards.sh · pass

## Test log
- `bash docs/tests/test-standards.sh` — "Boundary bullets need no Why:" and "cited <date> source passes" failed: every fixture landed in the same `lib1` dir (counter set in a subshell), so earlier breaks leaked in. Fixed by giving each fixture its own `mktemp -d`.

**Breaker**: 16 cases tried · polish

**Polished**: 2026-12-10 · 11 fixed · 0 filed
