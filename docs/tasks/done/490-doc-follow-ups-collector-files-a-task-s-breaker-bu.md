# Task 490: Doc follow-ups collector files a task's Breaker bullets as doc follow-ups (reads past the ### Doc follow-ups list into the **Breaker** block)

**Feature**: none
**Created**: 2026-10-25
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-doc-followups.sh
**Refined**: 0
**Reworked**: 0

## Problem

The docs tracker (*Bring project docs in step with landed work*) filled with
lines that are not doc gaps. `sprintbias_doc_followups` reads bullets until the
next heading, so the `- Fixed:` and `- Held up:` bullets under a task's
`**Breaker**:` line, which sit right after `### Doc follow-ups` with no heading
between, are filed as follow-ups. Five of #447's eight items came from #421
this way, and someone had to strike each one by hand.

## Done when (automated)

- [x] `sprintbias_doc_followups` returns only the `### Doc follow-ups` list:
  it stops at the first line at the margin that is not a bullet (a bold field
  such as `**Breaker**:` or `**Proof**:`, a plain paragraph such as `Tests
  run:`) as well as at a heading; an indented continuation line of a bullet
  keeps the bullet. Proven by `bash docs/tests/test-doc-followups.sh`
- [x] Cases, each one a check in that test: #421's real shape (follow-up,
  paragraph, `**Breaker**:` with bullets, proof) yields one item; a blank line
  inside the list keeps reading; follow-ups as the last section; `- None`;
  CRLF line endings; no section at all yields nothing.
- [x] A filing run (`sprintbias_file_doc_followups`) over a fixture like #421
  adds one tracker line, not six; re-running adds nothing. Proven by
  `bash docs/tests/test-doc-followups.sh`
- [x] A CRLF task file files its item without a carriage return: the tracker
  line ends `(from #N)` with no `\r` before it. Proven by
  `bash docs/tests/test-doc-followups.sh`
- [x] Neighbors still pass: `bash docs/tests/test-profile.sh` (Test 9, the
  existing filing, re-run, checked and struck cases) and
  `bash docs/tests/run-all.sh`.

## Signoff (human)

- None: the reader is fully proven by the fixture tests above.

## Notes

- Decided: fix the reader, not the worker prompt, because the template puts
  `**Breaker**:` and its bullets under `## Completed` by design, and one reader
  rule covers every past and future task file.
- Decided: trackers already filed stay as they are; #447 struck its misfiled
  lines by hand.
- Decided: a blank line does not end the list, because workers often leave one
  between bullets; the next margin line that is not a bullet does.
- Decided: an indented line (any leading space or tab) inside the list keeps
  reading, and only margin text that is not `- ` ends it, because a wrapped
  follow-up bullet is the common hand-written shape and the template's own
  example sits at the margin.
- Decided: strip a trailing `\r` from each item, because a CRLF file today
  leaks the carriage return into the tracker line (checked: `od -c` shows
  `y\r` before the newline), which also defeats the already-filed match.
- Decided: the new cases live in a new `docs/tests/test-doc-followups.sh`
  (picked up by `run-all.sh`'s `test-*.sh` glob); Test 9 in
  `test-profile.sh` stays as it is.
- Origin: #447, whose gate found the five #421 Breaker bullets, 2026-10-25.

## References

docs/sprintbias/lib.sh (sprintbias_doc_followups ~1176, sprintbias_file_doc_followups)
docs/sprintbias/scripts/work.sh (~574, start- and end-of-run filing)
docs/tasks/review/421-plan-done-writes-a-history-record-to-docs-history.md (the real shape)
docs/tasks/review/447-bring-project-docs-in-step-with-landed-work.md
docs/tests/test-profile.sh (Test 9 ~255, the existing filing tests and fixture setup to copy)
docs/sprintbias/lib.sh (sprintbias_grounding_conflicts, the sibling reader that already stops at a bold field)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (the follow-up reader and filer), `docs/tasks/.TEMPLATE-task.md` (the ## Completed shape workers write, including `### Doc follow-ups`), `CLAUDE.md` and `CONTRIBUTING.md` (repo rules; no project map or glossary yet).
**Standards:** `docs/tasks/.TEMPLATE-task.md` → the after-work hint (`### Doc follow-ups` is a `- ` bullet list; `**Proof**` and other bold fields are separate lines). Closest example: `sprintbias_grounding_conflicts` in `docs/sprintbias/lib.sh`, which ends a bullet list at the next bold field; this task follows the same rule. No further design calls.
**Terms:** None.
**Conflicts:**
- Task vs current code: `sprintbias_doc_followups` ends the list only at a `##`/`###` heading, so `**Breaker**:` bullets are read as follow-ups (#421 shows it) → change the reader as Done when states.
- Task vs current code: a CRLF item keeps its `\r` → strip it in the reader (Decided in Notes).
- The header comment above `sprintbias_doc_followups` says "Stops at the next heading" → update it with the new stop rule in the same change.

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-doc-followups.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_doc_followups` (`docs/sprintbias/lib.sh:1176`) prints every
  `- ` line until the next `##`/`###` heading; #421's five `**Breaker**:`
  bullets (`- Fixed:`, `- Held up:`) pass through. Confirmed against the file.
- CRLF: `### Doc follow-ups\r` is matched (`[[:space:]]*$`), but the item
  keeps its `\r` (checked with `od -c`).
- `docs/tests/test-doc-followups.sh` does not exist; `test-profile.sh` Test 9
  covers filing, re-run, checked and struck items with one plain fixture only.
- Callers: `work.sh:576`, `work.sh:2529`, `promote.sh:198`, `promote.sh:669`
  all go through `sprintbias_file_doc_followups`; no other reader.

### Remaining work
- The reader ends the list at margin text that is not a `- ` bullet as well as
  at a heading; blank and indented lines keep reading; trailing `\r` stripped.
- New `docs/tests/test-doc-followups.sh` with one check per listed case, plus a
  filing run over a #421-shaped fixture (one line, re-run adds nothing).
- Header comment on the reader and a `### Fixed` line in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The doc follow-ups reader now stops at the first unindented line that is not a bullet (such as `**Breaker**:`) as well as at a heading, and strips CRLF carriage returns, so the docs tracker gets only real doc gaps.

Tests run: `bash docs/tests/test-doc-followups.sh` (22 pass), `bash docs/tests/test-profile.sh` (63 pass, Test 9 unchanged), `bash docs/tests/run-all.sh` (49/49 scripts).

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-doc-followups.sh
CHANGELOG.md

### Decided
- Decided: an indented continuation line keeps the list going but is not joined to its bullet, because tracker lines from wrapped bullets were already filed as the first line only; joining would change the item text, defeat the already-filed match and file those items a second time.
- Decided: any Markdown heading (`#`, `##`, `###`, `####`, …) ends the list, not only `##`/`###`, because a deeper heading is still a new section.

### Edges found
- Format: a tab-indented line inside the list keeps the list going, the same as a space-indented one (tested).
- Format: a missing file yields nothing (tested).
- Format: a follow-up starting with "None" (`- Nonexistent docs/x.md …`) was dropped as a `- None` bullet; the skip now needs "None" as a whole word (fixed, tested).
- Format: a `* ` or `+ ` bullet ended the list and lost every follow-up after it; both are now read as items and filed as `- ` (fixed, tested).

**Breaker**: 8 cases tried · 2 fixed · 0 filed · $0.63
- Held up: every real task file in docs/tasks reads the same as before except #421 (its five Breaker bullets gone); the template's indented example inside its comment is not read; two follow-up sections both read; a tracker line an earlier version filed with a `\r` still blocks a second filing.

### Notes for other agents
- `CHANGELOG.md` has a `### Fixed` block with two bullets (`plan check …`, `**Fixes:** #N …`) sitting above `## Unreleased`, outside any release section. It is another agent's uncommitted change, so I left it in place. It probably belongs under `## Unreleased`, and `ship.sh` may skip it when it rolls the section.

**Proof**: 2026-10-27 · bash docs/tests/test-doc-followups.sh; bash docs/tests/test-profile.sh; bash docs/tests/run-all.sh · pass
