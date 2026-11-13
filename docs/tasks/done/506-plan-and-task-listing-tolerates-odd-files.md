# Task 506: Plan and task listing tolerates odd files

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: 505
**Dependents**: 507
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-plan-lifecycle.sh docs/tests/test-status-feedback.sh docs/tests/test-dep-graph.sh
**Refined**: 0
**Reworked**: 0

## Problem

The plan and task listings trip on files real projects hold. A duplicate plan id prints the first file twice in plan check while status shows both with different states; a non-plan `docs/plans/notes.md` shows in status as a plan with `next: chat plan ` and no id; plans list in glob order (10 before 2); a CRLF plan prints a raw `\r` in its title and drops the last id of `**Depends on**: 5, 6`; `README.md` or `3.md` in `next/` counts as ready work; a READY plan whose only member is a ghost (`#007`, no file) reads "defined" with Next plan start, and notes like "(1 missing)" print only for STARTED plans; plan check with zero plans exits 1. One listing that both views use should read these the same way everywhere.

## Done when (automated)

- [x] One plan listing function in `docs/sprintbias/lib.sh` yields plan files in numeric id order, skips files with no numeric id prefix and the templates, and warns once per duplicate id naming both files while listing both. Plan check (bare and `<id>`) and status use it. Assertions in `bash docs/tests/test-plan-lifecycle.sh` on a board with plans 2 and 10, `notes.md`, and `10-ten.md` + `10-dupe.md`: numeric order, `notes.md` absent, both dup files plus the warning, in both views.
- [x] Plan titles and member and Depends-on id lists read with CR stripped: no `\r` in either view's output for a CRLF plan, and `**Depends on**: 5, 6` in a CRLF task yields both ids. Assertions in `bash docs/tests/test-plan-lifecycle.sh` and `bash docs/tests/test-dep-graph.sh`.
- [x] Task counting and the ready-work count ignore `.md` files without the `<id>-<slug>.md` shape (`README.md`, `3.md`) in every task folder: status's Next does not say work for them. Assertion in `bash docs/tests/test-status-feedback.sh`.
- [x] Padded ids (`#007`) resolve to task 7, and a ghost member counts as missing in every plan state: a READY plan with only a ghost member does not read "defined" / plan start, and "(1 missing)" prints whatever the state. Assertions in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] Zero plans: bare `plan check` prints "No plans yet." and `Next: ./sprint.sh newplan "<name>"`, exit 0. Assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] `bash docs/tests/run-all.sh` passes.

## Notes

- Decided: zero plans is not an error; it is an empty state with a next step.
- Decided: a duplicate plan id is shown, not hidden: both files list and a warning names them, because hiding one would make a plan's work disappear.
- Each fault gets its own direct assertion; there is no golden file for odd input.
- Fix the readers at the source (`sprintbias_plan_member_ids`, the Depends-on reader, the title reader, the task-name filter), not per caller, so every command gains the fix.
- Keep `sprintbias_plan_file_id` the one id parser; `notes.md` returns no id and is skipped.
- bash 3.2 and BSD/GNU tools: strip CR with `tr -d '\r'` or `${var%$'\r'}`; numeric sort with `sort -n` on the id field.
- **Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/work.sh, sprint.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-status-feedback.sh, docs/tests/test-dep-graph.sh, CHANGELOG.md
- Decided: `plan check <id>` on a duplicated id reports every file with that id (each in turn, after the one warning), because the bare listing shows both and the by-id view must not hide one; `sprintbias_find_plan` callers that need one file keep the lowest-sorting name.
- Decided: strip CR inside `sprintbias_meta_value` (and the title reader), because every Depends-on, Dependents, Plan and Owner reader goes through it, so one fix covers all callers.
- Decided: padded ids normalize by dropping leading zeros (`#007` → 7, `#0` stays 0) in `sprintbias_plan_member_ids`, because the task files carry unpadded ids.
- Decided: a ghost member counts as missing in the plan state ahead of the READY latch, so a plan whose members include a missing file never reads as ready to start; the note "(N missing)" prints in every state.
- Decided: assertions check the property (no "defined", no "plan start", "(1 missing)" present, no `\r`), not the exact line, because #507 and #510 reshape the plan line and its words after this task.
- Decided: a task file counts only when its name matches `^[0-9]+-.+\.md$`; one helper in lib.sh serves `count_files` for task folders and the ready-work count.

## References

docs/sprintbias/lib.sh (sprintbias_list_plans ~3569, sprintbias_plan_member_ids ~2742, sprintbias_plan_file_id ~2817, sprintbias_find_plan ~2919, sprintbias_meta_value ~2043, sprintbias_plan_counts ~3127, sprintbias_plan_state ~3163, sprintbias_primary_plan_of ~2825)
docs/sprintbias/scripts/plan-check.sh (summary_line, the bare/all picker ~518)
sprint.sh (count_files ~43, cmd_status counts ~341, status_plans ~519)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared plan and task readers: the one id parser, member list, rollup and state), `DOCUMENTATION.md` (task and plan file shapes, lifecycle folders), `docs/sprintbias/guides/doc-style.md` (plain-text output style), `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` (plan Decided lines this task inherits).
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain text, no emoji or color in new messages; empty-state output follows the existing pattern in `plan-check.sh` and `status`: one plain line, then `Next: ./sprint.sh <command>` (CONTRIBUTING.md "status ... ends with the next command"). The warning for a duplicate plan id goes to stderr as one line naming both paths, matching the existing `▸`-free warnings in lib.sh (`Task N is already in plan ...`).
**Terms:**
- None. The project has no glossary or lexicon yet (#486 will add LEXICON.md); folder words are as DOCUMENTATION.md uses them.
**Conflicts:**
- Task wants zero plans to print "No plans yet." and exit 0; `plan-check.sh` prints "No plans to check." and exits 1 → follow the task and plan 38's Decided line; update any test that pins the old text.
- Task says "(1 missing)" prints for every state; `summary_line` adds notes only for STARTED, and `sprintbias_plan_state` returns "not started" for a READY plan whose only member is a ghost → change state/notes as decided above; #510 later renames the words and must keep this behavior.
- Task vs current code: `sprintbias_meta_value` returns the CR, so `**Depends on**: 5, 6` in a CRLF file yields `6\r` as a `bad` token → fix at the reader, per the Notes.
- `status_plans` in `sprint.sh` and `sprintbias_list_plans` each glob `docs/plans/*.md` separately; the task asks for one listing both use → status_plans moves onto the lib.sh listing; #507 then rebuilds the line on top of it.
- #505 (in next/) edits `plan-check.sh` first → already recorded in **Depends on**: 505; work starts from its result.
- No glossary term for "ghost member" → read it as "a plan member line whose id has no task file" (what the code calls `missing`); suggest #486 add it to LEXICON.md.
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/work.sh, sprint.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-status-feedback.sh, docs/tests/test-dep-graph.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_list_plans` (lib.sh ~3569) and `status_plans` (sprint.sh ~529) glob `docs/plans/*.md` in shell order (10 before 2), and status_plans skips no non-numeric file (`notes.md` shows with an empty id in `next: chat plan `).
- `sprintbias_find_plan` takes `head -1`, so plan check over `ALL_IDS` reports the first duplicate file twice; no duplicate warning exists.
- `sprintbias_meta_value` and the title readers (`grep '^# '`) keep the CR; `sprintbias_iter_id_list` then marks `6\r` as `bad`.
- `sprintbias_plan_member_ids` keeps `007`; `sprintbias_task_path` looks for `007-*.md` and finds nothing.
- `sprintbias_plan_state` returns "not started" for a ghost-only plan, so `summary_line` prints "defined" and Next `plan start`; "missing" notes print only for STARTED.
- `count_files` (sprint.sh ~43) counts every `*.md`, so `README.md` / `3.md` in next/ raise the ready-work count.
- Zero plans: `plan-check.sh` ~520 prints "No plans to check." and exits 1.

### Remaining work
- One numeric-ordered plan listing in lib.sh (skips non-id files and templates, one stderr warning per duplicate id naming both files, lists both); plan check (bare and by id) and status use it.
- CR stripped in meta values, plan titles and member lists; assertions for a CRLF plan and a CRLF `**Depends on**: 5, 6` task.
- Task-file name filter (`<id>-<slug>.md`) for every task-folder count and the ready-work count; assertion with `README.md` and `3.md` in next/.
- Padded member ids normalized; ghost members count as missing in every state, with "(1 missing)" shown and no "defined"/plan start for a ghost-only READY plan.
- Zero plans: "No plans yet." plus `Next: ./sprint.sh newplan "<name>"`, exit 0.
- New assertions in `docs/tests/test-plan-lifecycle.sh`, `docs/tests/test-status-feedback.sh`, `docs/tests/test-dep-graph.sh`; `bash docs/tests/run-all.sh` green; one `### Fixed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: Plan check and status now read plans through one numeric-ordered listing in lib.sh, so odd files no longer trip them: non-plan files are skipped, a duplicated plan id shows both files with a warning, CRLF files read clean, padded member ids resolve, missing members count in every state, stray `.md` files in task folders are not work, and zero plans is an empty state.

Tests run: `bash docs/tests/test-plan-lifecycle.sh` (264 pass), `bash docs/tests/test-status-feedback.sh` (47 pass), `bash docs/tests/test-dep-graph.sh` (29 pass), `./sprint.sh validate --commands` (all surfaced), `bash docs/tests/run-all.sh` (53 of 53 scripts green); real-repo `./sprint.sh plan check` and `./sprint.sh status` read as before.

### Decided
- Decided: the one listing is `sprintbias_plan_files [ID]` (paths, numeric order, ties by name); `sprintbias_list_plans` (the picker) now reads it too, because a second plan glob is how the views drifted apart.
- Decided: a ghost member makes the plan state STARTED (bare line "incomplete … (1 missing)", Next `plan check N`, report Next `chat plan N`), because missing work is open work, never ready to start.
- Decided: `plan check 010` reads as plan 10, because ids are numbers and the listing normalizes them.
- Decided: the status lists of blocked/, doing/ and review/ glob `[0-9]*-?*.md`, and counts go through `sprintbias_count_tasks`, so a README in any task folder neither counts nor lists.

### Edges found
- Neighbor: `work` queued `README.md` / `3.md` from next/ and "resumed" them from doing/; both collectors in `work.sh` now use `sprintbias_is_task_name`.
- Neighbor: `sprintbias_person_tasks` matched `3.md` (`^[0-9]+.*\.md$`); now `^[0-9]+-.+\.md$`.
- CRLF: `sprintbias_iter_id_list` also turns a stray CR into a separator, so a value read elsewhere with a CR still parses.
- Neighbor: `task_title` strips CR, so every task and plan title reader (promote, waves, history) gains it.
- Malformed: a `docs/plans/` holding only `notes.md` is zero plans (exit 0, "No plans yet.").
- Neighbor: status listed `1a-b.md` (doing/), `2.x-y.md` (blocked/) and `9.5-z.md` (review/, with `promote --accept 9.5`) while the counts skipped them; the three lists in `sprint.sh` now use the same `<id>-<slug>.md` rule as the counts.
- Neighbor: `newplan "<name>" backlog` bound `#README.md` and `#3.md` as plan members; the backlog token, the `parent:N` scan and the interactive backlog list in `create-plan.sh`, and the `chat plan` backlog snapshot, now take only task-shaped names.
- Duplicate id: `plan start 7` (and done/think/polish, `chat plan`) silently acted on the lowest-sorting file of a duplicated id; they now go through `sprintbias_pick_plan`, which keeps the duplicate warning and prints `Using <file> for plan 7.`

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/work.sh
sprint.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/test-status-feedback.sh
docs/tests/test-dep-graph.sh
CHANGELOG.md
docs/sprintbias/scripts/create-plan.sh
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/plan-done.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/plan-polish.sh

**Proof**: 2026-11-10 · bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-status-feedback.sh; bash docs/tests/test-dep-graph.sh · pass

**Breaker**: 24 cases tried · 3 fixed · 0 filed · $1.64
