# Task 848: Doc follow-ups stay small: one task per document

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: 842
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-doc-followups.sh
**Refined**: 0
**Reworked**: 0

## Problem

Doc follow-ups from every finished task append to one "Bring project docs in step with finished work" task (lib.sh, the tracker filer). In a busy project that task grows past 45 items across many documents, is too big for one worker session, and keeps growing faster than it can be closed.

## Done when (automated)

- [x] Follow-ups group by the document they name: each document gets its own tracker task ("Bring `docs/guides/auth.md` in step with finished work"), and a new item joins the open tracker for its document; an item with no backticked path joins the general "Bring project docs in step with finished work" tracker; `bash docs/tests/test-doc-followups.sh`.
- [x] A tracker that reaches 15 items takes no more; the next item opens a second tracker for that document; `bash docs/tests/test-doc-followups.sh`.
- [x] An existing oversized or mixed tracker in backlog/ is split by document the next time follow-ups are filed, keeping every item and its `(from #N)` once, and the emptied tracker is removed (`git rm || rm`); a re-run files and splits nothing; `bash docs/tests/test-doc-followups.sh`.
- [x] An item whose target is a task already in review/ or done/, or a path that no longer exists, is dropped: a tracker item dropped during filing or a split prints one line naming it; a new stale item is skipped quietly, so re-runs stay silent; `bash docs/tests/test-doc-followups.sh`.
- [x] The existing reader and dedupe cases still pass, and lib.sh stays under its line cap; `bash docs/tests/test-doc-followups.sh`, `bash docs/tests/test-policy.sh`.
- [x] `ship` help and the emit run's closing line say follow-ups file into one backlog task per document; `bash docs/tests/test-docs.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Field report: a single tracker held more than 45 items.
- Keep the item line format and the dedupe check as they are.
- Field report: #141 held 45+ items from about 20 tasks across a lexicon, guides, a runbook and other backlog tasks; many were stale. This repo's own #841 holds about 40.
- Consequence: doc follow-ups file into one backlog task per document, titled "Bring `<path>` in step with finished work" (a second one once the first holds 15), was one "Bring project docs in step with finished work" task for everything, because one task per document fits one worker session and closes as fast as it grows.
- Decided: an item's document is the first backticked path in its text; an item with none goes to the general tracker, because the format build.md asks for is "- `path` — what needs to change".
- Decided: a tracker's document is read from its title, and the `<!-- sb:doc-followups -->` marker stays as it is, because the dedupe finds every tracker by that marker and a new stored field would add a name to keep in step.
- Decided: the cap counts every bullet under ## Follow-ups, checked or not, because a tracker's size is what a worker session reads.
- Decided: only backlog/ trackers are split or refilled; one in next/, doing/ or review/ is being worked and is left whole, because a live worker reads it.
- Decided: a target task is found by its id in any docs/tasks/ folder (it may have moved since the item was written), so a task path counts as stale only when that id sits in review/ or done/.
- Decided: depends on #842, because lib.sh sits 10 lines under its 6000-line cap and this filer grows it; if room is still short, move the filer into its own sourced file rather than raising the cap.

## References

docs/sprintbias/lib.sh (sprintbias_file_doc_followups, sprintbias_doc_followups)
docs/tests/test-doc-followups.sh
docs/sprintbias/guides/build.md (## Docs in step)
docs/sprintbias/help/ship.md
docs/sprintbias/scripts/work-emit.sh (closing Doc follow-ups line)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-doc-followups.sh, docs/tests/test-profile.sh, docs/tests/test-promote.sh, docs/sprintbias/help/ship.md, docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/work.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/create-task.sh, docs/tasks/.TEMPLATE-task.md, docs/tests/test-policy.sh
**Sources:** `DOCUMENTATION.md` (manual: ## Docs stay in step names `### Doc follow-ups`), `docs/guides/running-tests.md` (unit-script contract), `CONTRIBUTING.md` (change steps and CHANGELOG)
**Standards:** `docs/sprintbias/guides/build.md` → ## Docs in step (what becomes a follow-up, and its format: a bullet that opens with the backticked path); `docs/sprintbias/guides/test.md` → ## Edge cases (re-runs, empty input, CRLF)
**Terms:**
- None.
**Conflicts:**
- `help/ship.md` ("the one backlog task that tracks them"), `work-emit.sh` ("filed into one backlog task") and the ship.sh/work.sh comments describe one tracker → reword each to one task per document in this task.
- lib.sh is 10 lines under the 6000-line cap `test-policy.sh` enforces → depends on #842; move the filer out of lib.sh if room is still short.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_file_doc_followups` (lib.sh) files every item into the first backlog tracker carrying `<!-- sb:doc-followups -->`, with no grouping, cap, split or stale check.
- `sprintbias_doc_followups` reads the section correctly and its dedupe (text + `(from #N)`, ignoring checkbox and `~~`) works; `test-doc-followups.sh` covers the reader and single-tracker filing.
- help/ship.md and work-emit.sh still describe "one backlog task".

### Remaining work
- Group new items by their first backticked path into per-document backlog trackers titled "Bring `<path>` in step with finished work"; pathless items go to the general tracker.
- Cap each tracker at 15 bullets; open a second tracker for the same document past that.
- Split an oversized or mixed backlog tracker by document, keeping each item once, and remove the emptied tracker.
- Drop stale items (target task in review/ or done/, or a missing path) with one line per tracker item dropped; skip new stale items quietly.
- Add these cases to `docs/tests/test-doc-followups.sh`, including re-run idempotence; keep lib.sh under its cap.
- Reword help/ship.md, the work-emit.sh closing line and the ship.sh/work.sh comments; add a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Doc follow-ups now file into one backlog tracker per document (15 items each), and the filer splits mixed or oversized backlog trackers and drops stale items.

Tests run: `bash docs/tests/test-doc-followups.sh` (59 pass), `bash docs/tests/test-policy.sh` (302 pass; lib.sh 5440/6000), `bash docs/tests/test-docs.sh` (324 pass), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-profile.sh` and `bash docs/tests/test-promote.sh` (neighbors that call the filer; all pass). Also ran the filer on a scratch copy of this repo with #841 moved to backlog/: 39 items became 6 dropped and 33 moved into 12 per-document trackers, #841 was removed, and a re-run printed nothing.

New tests guard: Test 5, grouping by document, joining the open tracker, and the general tracker for pathless items. Test 6, the 15-item cap and a second tracker. Test 7, splitting a legacy mixed 22-item tracker: each item kept once with its checkbox, strike and indented note; stale tracker items dropped with one line each; new stale items skipped quietly; the emptied tracker removed; a re-run changes nothing. Test 8, a doing/ tracker left whole. Test 9, which backticked span counts as the document.

### Decided
- Consequence: doc follow-ups file into one backlog task per document, titled "Bring `<path>` in step with finished work" (a second one once the first holds 15), was one "Bring project docs in step with finished work" task for everything, because one task per document fits one worker session and closes as fast as it grows.
- Decided: a backticked span counts as a path when it holds a "/" or ends in a file extension, and a `#anchor`, `:line` or leading `./` is dropped from it, because commands (`./sprint.sh profile check`) and words (`audit`) sit in backticks too, and `auth.md#login` names the same document as `auth.md`.
- Decided: an item moves with its indented continuation lines, because a worker's note under a bullet belongs to that item.
- Decided: the filer keeps its home in lib.sh, because #842 left lib.sh at 5440 of its 6000 lines.
- Decided: when a new tracker cannot be created, the items moving out of an existing tracker stay where they are, and only new items count in the "Could not file" warning, because a failed split must not lose an item.

### Edges found
- Re-runs: a second run after a split or a filing prints nothing and changes no file (Tests 5–7).
- CRLF: tracker lines are read with the carriage return stripped, and moved lines are written without it.
- Fixtures: `test-profile.sh` and `test-promote.sh` filed items for files their sandbox lacked (`GLOSSARY.md`, `README.md`). Under the stale rule those items would now be skipped, so both sandboxes now create the file.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/help/ship.md
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-doc-followups.sh
docs/tests/test-profile.sh
docs/tests/test-promote.sh
CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-doc-followups.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
