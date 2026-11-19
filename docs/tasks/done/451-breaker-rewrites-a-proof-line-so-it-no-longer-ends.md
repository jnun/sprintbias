# Task 451: Breaker rewrites a proof line so it no longer ends in pass

**Feature**: none
**Created**: 2026-10-11
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: 583, 585
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-loop.sh, docs/tests/test-promote-hold.sh
**Refined**: 0
**Reworked**: 0

## Problem

A **Proof**: line counts only when it ends in exactly `pass` and sits directly under `## Completed`. Agents and the breaker add notes (`pass (90)`, `pass (breaker re-run…)`, `pass.` followed by a sentence) or insert a `## Test log` heading above the line, and the task reads "in review, unproven" while its tests pass. Its dependents then wait silently. In one 24-task field plan, 6 tasks were held this way.

## Done when (automated)

- [x] `sprintbias_has_proof` accepts a dated Proof line whose last ` · ` field starts with the word `pass`: `pass`, `pass.`, `pass (90)`, `pass (76 passed)`, `pass. Re-ran after the fix.`; it rejects `fail`, `fail (pass on rerun)`, `passes`, and a line with no result field (`bash docs/tests/test-proof-loop.sh`)
- [x] A Proof line anywhere after the column-0 `## Completed` heading counts, including below a `## Test log` or other `##` heading inserted later; a Proof line inside a code fence or before `## Completed` still does not (`bash docs/tests/test-proof-loop.sh`)
- [x] The task index's proof flag (the cached copy set beside `SPRINTBIAS_IDX_PROOF` in `lib.sh`) uses the same rule, so `plan check`, `work` and `promote` agree on every case above (`bash docs/tests/test-promote-hold.sh`)
- [x] `./sprint.sh status <id>` prints the same Proof line the rule counts, for each accepted case above, including one below a later `## Test log` heading (`bash docs/tests/test-proof-loop.sh`)
- [x] The breaker prompt (`sprintbias_break_rule`) tells the breaker to keep the Proof line in its written format, ending in `pass`, and to put its notes on the **Breaker**: line (`bash docs/tests/test-proof-loop.sh`)

## Signoff (human)

None — a machine proves everything.

## Notes

- Decided: widen the reader rather than police the writer, because hand-written lines already exist in users' projects. #583 then makes a script the only writer from here on.
- One rule, one place: the awk in `sprintbias_has_proof`, the index build in `sprintbias_task_index_build` and the printer in `scripts/status-task.sh` must not drift. Factor the match into one shared awk fragment (as `SPRINTBIAS_AWK_FENCE` already is) if that is the simplest way.
- Decided: the result field is the text after the last ` · `, matched case-insensitively as `pass` followed by end of line, `.`, space or `(`, because that accepts every note shape seen in the field and still rejects `passes`, `passed` and `fail (pass on rerun)`.
- Decided: once the column-0 `## Completed` heading is seen, a Proof line counts until end of file (a later `##` heading no longer closes the section), because agents insert `## Test log` and similar headings between Completed and the proof; a fence still hides a line, and a line before `## Completed` still does not count.
- Decided: the manual's format line (`DOCUMENTATION.md`, "ends in `pass`") stays as the format a writer uses; only the reader widens, so no manual change is needed here. #596 owns the manual's wording for the four stages.
- Decided: `sprintbias_has_proof`'s header comment is rewritten to state the widened rule, because it is the one prose statement of what the readers count.

## References

docs/sprintbias/lib.sh (sprintbias_has_proof, the task index build near SPRINTBIAS_IDX_PROOF)
docs/sprintbias/lib.sh (sprintbias_break_rule)
docs/sprintbias/scripts/status-task.sh (prints the counted Proof line for `status <id>`)
docs/tests/test-proof-loop.sh
docs/tests/test-promote-hold.sh

## Grounding

**Sources:** `DOCUMENTATION.md` (manual: the proof line format and the landed / in review, unproven meaning), `docs/guides/running-tests.md` (test ladder and unit-script contract)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, for the accepted and rejected Proof line cases; `CLAUDE.md` → ## How we work, for one shared rule over three copies.
**Terms:**
- **landed** — in `review/` with a proof line; its dependents may start.
**Conflicts:**
- The manual says the proof line "ends in `pass`" while the reader will accept `pass` followed by a note → the manual keeps describing the format writers use; the reader is lenient, so nothing a person reads changes meaning.
**Touching:** docs/tests/test-plan-lifecycle.sh (stray-byte proof fixture), docs/sprintbias/lib.sh (SPRINTBIAS_AWK_PROOF, sprintbias_has_proof, proof match in sprintbias_task_index_build, sprintbias_break_rule), docs/sprintbias/scripts/status-task.sh, docs/tests/test-proof-loop.sh, docs/tests/test-promote-hold.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/lib.sh:2923` `sprintbias_has_proof`: still requires the line to end in `pass` / `pass.` (`/[[:space:]]pass\.?[[:space:]]*$/`) and resets on any `## ` heading after `## Completed`.
- `docs/sprintbias/lib.sh:2273-2281` index build: same old match, cached in `SPRINTBIAS_IDX_PROOF`.
- `docs/sprintbias/scripts/status-task.sh:81-89`: a third copy of the same awk, used to print the proof for `status <id>`.
- `docs/sprintbias/lib.sh:1216` `sprintbias_break_rule`: says "keep the **Proof**: line current" with no format, and gives no place for notes besides ### Edges found and **Breaker**:.
- `docs/tests/test-proof-loop.sh` covers fences and the format rule, but none of the note or later-heading cases.

### Remaining work
- One shared proof match used by `sprintbias_has_proof`, the index build and `status-task.sh`: last ` · ` field starts with the word `pass`; counts anywhere after `## Completed` outside fences.
- Cases in `test-proof-loop.sh` for each accepted and rejected line, the later `## Test log` heading, before-Completed and in-fence lines, through both the live and indexed paths, and `status <id>` output.
- A case in `test-promote-hold.sh` showing promote/work treat a `pass (90)` prerequisite as landed.
- The breaker prompt states the Proof format and sends notes to the **Breaker**: line; a test asserts that text.

### Questions for the developer
None — task is fully defined.

## Plan Think

- **Verdict:** KEEP — `sprintbias_has_proof` (docs/sprintbias/lib.sh:2923-2941) still requires the line to end in `pass`/`pass.` and resets on any later `## ` heading; `status-task.sh` and the index build carry copies of the same match.

## Completed

**Summary**: The three proof readers (live check, task index, `status <id>`) now share one awk match, `SPRINTBIAS_AWK_PROOF`. It accepts a dated line whose last ` · ` field starts with the word `pass`, anywhere after `## Completed` outside fences. The breaker prompt now states the Proof format and sends notes to the **Breaker**: line.

Tests run: `bash docs/tests/test-proof-loop.sh`, `bash docs/tests/test-promote-hold.sh`, `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`.

**Proof**: 2026-11-16 · bash docs/tests/test-proof-loop.sh; bash docs/tests/test-promote-hold.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-consequences.sh · pass

### Decided
- Decided: the shared match is one awk function `sb_proof(line)` in `SPRINTBIAS_AWK_PROOF`, placed beside `SPRINTBIAS_AWK_FENCE`, while each caller keeps its own three-line section state, because the index build interleaves that state with its other fields.
- Decided: a dated line that ends in the word `pass` still counts, with or without ` · ` fields (`2026-10-11 bash t.sh pass`, `· 12/12 pass`), and a result field starts with the word `pass` when any character but a letter, digit, `_`, `/` or `-` follows it (`pass, 90 tests`, `pass: 90`), after leading `*`, `` ` `` or `_` markup (`**pass**`). The breaker changed this: the first build rejected every line without ` · ` and every result not ending in `pass`, so lines the old reader counted in users' projects would read unproven after an update. Widening the reader must never narrow it. `fail`, `fail (pass on rerun)`, `passes`, `passed`, `pass-through`, `pass/fail` and a field-less line still do not count.
- Decided: a note that itself contains ` · ` moves the "last field" into the note. This is accepted as a known edge, because the writer's format puts nothing after `pass` and #583 makes a script the only writer.

### Edges found
- result field: `pass` followed by a tab, a trailing CR or trailing spaces counts; `passed`/`passes` do not.
- section: a proof under a later `## Test log`, inside a fence there, does not count.
- round trips: a line the old reader counted (`**Proof**: 2026-10-11 bash t.sh pass`, `— pass.`, `· 12/12 pass`) read unproven under the new match; fixed in `SPRINTBIAS_AWK_PROOF` (lib.sh).
- round trips: `pass, 90 tests`, `pass: 90`, `**pass**` and `` `pass` `` did not count as starting with the word pass; fixed in `SPRINTBIAS_AWK_PROOF`.
- neighbors: `sprintbias_currency_block` read the proof date only from `**Proof**:`, so a counted `**Proof:**`, `- ` bullet or `PROOF` line lost its date; fixed (shell grep and Python regex in lib.sh).

**Breaker**: 31 cases tried · 3 fixed · 0 filed. Cases: 17 hand-typed result and separator forms through the live reader, the index and `status <id>`; the same match under Debian's mawk 1.3.4; currency-block dates for variant forms. New tests: `docs/tests/test-proof-loop.sh` (Breaker (#451) block), `docs/tests/test-consequences.sh` (currency block). · $1.37

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-proof-loop.sh:235, docs/tests/test-promote-hold.sh:47)
- Each test sets up what it needs — pass (docs/tests/test-proof-loop.sh:238 sandbox `$idxd`, docs/tests/test-consequences.sh:186)
- Prompt fragment carries contract + policy line — pass (docs/sprintbias/lib.sh:1243 `sprintbias_policy test`, the Proof format in `sprintbias_break_rule`)
- Edge cases: round trips (every form people write) — fail, fixed (docs/sprintbias/lib.sh:199)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/lib.sh:6399, 6419); failed before, evidence added to #600
- Fix each known bug in any code the change reaches — pass (currency block fixed in this change)

### Overlap
- `docs/tests/test-plan-lifecycle.sh`: the stray-byte fixture's proof line (`2026-11-10 \xe9 x \xb7 pass`) had no ` · ` result field, so the new rule rejects it. I gave it the written ` · ` fields and kept its stray bytes. Its other two failures (the clean.golden "Shape:" line) come from #591's in-flight plan-check work. test-loop.sh's "one pause between the two passes" failure is in #586's file. Elsewhere in run-all, test-crew.sh fails on orcha prompt text (#516's in-flight crew work) and test-chat-folder.sh fails on handoff temp-file cleanup; neither touches proof.
- While I worked, `docs/sprintbias/scripts/work.sh` briefly failed `bash -n` because of #589's in-progress `_rank_tasks` edit, which made test-proof-loop.sh's work-sandbox cases fail. #589 fixed it, and both targeted tests now pass in the live tree (178/0, 29/0).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/status-task.sh
- docs/tests/test-proof-loop.sh
- docs/tests/test-promote-hold.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-consequences.sh
- CHANGELOG.md
