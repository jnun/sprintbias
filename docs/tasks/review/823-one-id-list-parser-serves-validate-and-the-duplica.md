# Task 823: One id-list parser serves validate and the duplicate repair

**Feature**: none
**Created**: 2026-12-07
**Plan**: 58
**From plan**: none
**Depends on**: 821, 822
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh, docs/tests/test-dep-work.sh
**Refined**: 0
**Reworked**: 0

## Problem

Two parsers read id-list fields (**Depends on**, **Dependents**, **Blocks**, **Parent**). `sprintbias_iter_id_list` in `lib.sh` serves validate and the runtime; the duplicate repair's `dup_norm` / `dup_read` in `validate-tasks.sh` re-implement the same rules (none / n-a, commas, `#`, ranges) in-shell. Two copies drift, and the lib one is the slow one: `check_id_list_field` forks `tr` per field per file.

## Done when (automated)

- [x] One in-shell core in `lib.sh` reads an id-list value into a variable (ids, ranges expanded, zeros stripped by #822's helper; bad tokens, including a range whose low end is above its high end, kept apart), and `sprintbias_iter_id_list` prints from it with the same `id N` / `bad TOK` lines and accepted forms (none, n/a, `-`, commas, spaces, `#`, CR, `N-M`); `#012` and `012` print `id 12`: `bash docs/tests/test-validate-tasks.sh`
- [x] The core and `check_id_list_field` contain no `$(`, pipe or `tr` (a grep in the test fails when one returns): `bash docs/tests/test-validate-tasks.sh`
- [x] The duplicate repair uses the core, and `dup_norm` / `dup_read` are gone; its existing repair cases still pass: `bash docs/tests/test-validate-tasks.sh`
- [x] The parse-count test counts calls to the core, so a dry run still parses id lists no more often than plain validate, and the count is above zero: `bash docs/tests/test-validate-tasks.sh`
- [x] The runtime callers of `sprintbias_iter_id_list` (work, ship, plan, status) behave as before, CRLF case included: `bash docs/tests/test-dep-work.sh`

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Found by the 2026-12-07 elegance review.
- Decided: the core sets a variable instead of printing, because `dup_read` reads five fields per file and a `$(…)` capture per field is the subprocess this task removes; the printing form stays for the runtime callers.
- Decided: `#012` in an id list reads as 12, because #821 makes 012 and 12 one task ID everywhere and `dup_norm` already reads it so.
- Decided: the speed proof is the no-subprocess grep, not a before/after timing, because a test cannot time the code it replaced and #820 already times validate.
- Decided: `check_id_list_field` reads its field values in the shell (the one-pass field read that replaces `dup_read`'s loop, or a variable-setting form of `sprintbias_meta_value`), because `raw=$(sprintbias_meta_value …)` is a `$(` the grep forbids.
- Decided: a reversed range (`9-5`) stays a bad token, because `sprintbias_iter_id_list` reports it today and `dup_norm` dropped it silently; the repair skips bad tokens as before.
- Decided: depends on #821 as well as #822, because the stripped `id 12` reaches the runtime lookup, which finds `012-x.md` only once #821 lands, and #821 edits the same two files.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/validate-tasks.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/tests/test-validate-tasks.sh
**Uses:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/status-task.sh, docs/tests/test-dep-work.sh
**Sources:** `CONTRIBUTING.md` (what ships, change steps), `docs/guides/running-tests.md` (test ladder)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- `check_id_list_field` captures `raw=$(sprintbias_meta_value …)`, against the no-`$(` outcome → the field values are read in the shell (see Notes).
- The parse-count test in `test-validate-tasks.sh` wraps `sprintbias_iter_id_list`; once validate and the repair call the core, both counts read zero and the test passes empty → the test wraps the core and checks the count is above zero.
- `sprintbias_iter_id_list` prints `id 012` today; the stripped `id 12` resolves to `012-x.md` only after #821 → this task depends on #821.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_iter_id_list` (`lib.sh`) forks `tr` twice per call and keeps zero-padded ids as typed.
- `dup_norm` / `dup_read` (`validate-tasks.sh`) are the second, in-shell copy; `check_id_list_field` still captures with `$(`, and its caller captures it again.

### Remaining work
- Add the variable-setting core in `lib.sh`; rebuild `sprintbias_iter_id_list` on it.
- Move `check_id_list_field` and the duplicate repair onto it; delete `dup_norm` / `dup_read`.
- Add the no-subprocess grep, the zero-strip and reversed-range cases, and point the parse-count wrapper at the core in `test-validate-tasks.sh`.
- Run `bash docs/tests/test-validate-tasks.sh` and `bash docs/tests/test-dep-work.sh`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: One in-shell core, `sprintbias_id_list` in `lib.sh`, now reads every id list for validate, the duplicate repair and (through `sprintbias_iter_id_list`) the runtime, with no subprocess; `dup_norm` / `dup_read` are gone.

Tests run: `bash docs/tests/test-validate-tasks.sh` (181 pass), `bash docs/tests/test-dep-work.sh` (159 pass), `bash docs/tests/test-lib-unused.sh`, `bash docs/tests/test-commands.sh`, plus neighbors `test-plan-lifecycle.sh`, `test-status-feedback.sh`, `test-plan-board.sh`; `./sprint.sh validate` on this repo exits 0.

New tests guard: the accepted forms (none / n/a / - / empty, commas, `#`, CR, ranges), `#012` → 12, a zero-padded range, a reversed range and a glob token as bad tokens; the no-`$(` / pipe / `tr` grep over the core and `check_id_list_field` (a planted `$(printf | tr)` fails it); the parse count, which now counts core calls and checks plain > 0, repair > 0 and repair ≤ plain (54 / 42 on the fixture; a per-duplicate re-parse gives 126).

### Decided
- Decided: fixed trimmed the sprintbias_id_list comment to three lines, because test-policy caps lib.sh comment blocks at three (suite failure)
- Decided: fixed sprintbias_id_list builds ids in an array and joins once, makes a range end past 18 digits a bad token, and pins its own IFS, because string appends made 1-20000 take 14s (0.1s before), a 20-digit range end spun validate forever with a `[` error, and a caller's IFS=, broke the split
- Decided: the core sets `_sb_list_ids` (" a b c ") and the array `_sb_list_bad`, and `sprintbias_iter_id_list` prints every `id` line first, then every `bad` line, because each caller reads ids and bad tokens separately and none reads their interleave.
- Decided: the parse-count test compares the repair's own core calls (dry run minus plain) with plain validate's, because a dry run runs the repair and then plain validate, so a raw dry-vs-plain equality fails the moment the repair parses at all.
- Decided: the repair skips the parse for a value with no digit (`field_ids`), because such a value names no id and the repair ignores bad tokens; it keeps the repair's parse count under plain validate's.
- Decided: `id_fields` (one in-shell read of the five id-list fields) serves both `check_id_list_field` and the repair, and `check_id_list_field` appends to the `ID_ISSUES` array instead of printing, so validate drops two `$(` captures per file.
- Decided: range ends strip zeros through `sprintbias_id`, so the core needs no `10#`, and `sprintbias_iter_id_list` leaves the `10#` exemption list in `test-lib-unused.sh`.
- Decided (polish): `sprintbias_id_list` collects ids in an array and joins once, treats a range end past 18 digits as a bad token, and pins its own IFS, because string appends made `1-20000` take 14s, a 20-digit end spun validate forever, and a caller's `IFS=,` changed the split.
- Decided (polish): the `sprintbias_id_list` comment fits in three lines, because test-policy caps lib.sh comment blocks at three.

### Edges found
- glob: an unquoted `for tok in $(…)` expanded a `*` token against the folder; `read -ra` keeps it a bad token.
- empty token: a lone `#` became an empty bad token; the core now skips it.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/tests/test-validate-tasks.sh
- docs/tests/test-lib-unused.sh

**Proof**: 2026-12-07 · bash docs/tests/test-validate-tasks.sh && bash docs/tests/test-dep-work.sh · pass

**Breaker**: 34 cases tried · polish

**Polished**: 2026-12-08 · 5 fixed · 0 filed
