# Task 817: validate --fix resolves duplicate task IDs safely

**Feature**: none
**Created**: 2026-12-07
**Plan**: 57
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

## Problem

Projects that grew through older tools carry historic duplicate task IDs: two files share one number in different folders. contactcmd has two (68 and 79: an old task in review/ and a current one in doing/). `./sprint.sh validate` reports "Duplicate task IDs detected", and `validate --fix` stops with "duplicates … need a human", so the person has no safe way to repair them. The damage spreads: GitHub sync keys an issue by task ID, so one of each pair never gets an issue and never shows on the board. One command should repair these collisions safely and repeatably, leaving each task a unique ID.

## Done when (automated)

- [x] `./sprint.sh validate --fix` resolves each duplicate ID: the older task keeps the ID (the later lifecycle folder; on a tie, the earlier **Created** date; then the lower path), and each other copy (two, three or more) moves to the next free ID from the `TASK_ID` counter, through `git mv` with `mv` as the fallback, with its title line, filename and counter updated: `bash docs/tests/test-validate-tasks.sh`
- [x] The renumbered task carries one header line, `**Renumbered from**: N (duplicate ID)`, so the history stays traceable: `bash docs/tests/test-validate-tasks.sh`
- [x] A reference to the duplicated ID that only one task can mean is rewritten (a reciprocal **Depends on** / **Dependents** entry in a task the renumbered task links to, and a plan listing only the renumbered task can mean); every other task that names the old ID is listed with its file and left unchanged for a person or `chat` to decide: `bash docs/tests/test-validate-tasks.sh`
- [x] `validate --fix --dry-run` prints the full renumbering plan (keeps, moves, new IDs, references to check) and changes no file; a second `--fix` run changes nothing: `bash docs/tests/test-validate-tasks.sh`
- [x] A doing/ copy a live run holds (`sprintbias_task_held_live`) is named with "re-run validate --fix after the run ends" and left unchanged, while the other duplicates in the same run are repaired: `bash docs/tests/test-validate-tasks.sh`
- [x] A fixture shaped like contactcmd (a 5daydocs-era task in review/ and a current task in doing/ sharing an ID, with **Depends on** links to that ID) repairs in one `--fix` run, after which `./sprint.sh validate` reports no duplicate ID, and a CRLF task file and one with no **Created** line repair the same way: `bash docs/tests/test-validate-tasks.sh`

## Signoff (human)

## Notes

- Decided: the older task keeps the ID, because it already owns the GitHub issue tagged with that ID, so the board needs no repair.
- Decided: ambiguous references are listed, never guessed, because a wrong rewrite silently re-points a dependency.
- Consequence: `validate --fix` renumbers duplicate task IDs, was "duplicates … need a human", because a historic collision has one safe, repeatable repair.
- Consequence: a renumbered task carries a new header field `**Renumbered from**: N (duplicate ID)`, was none, because the old ID stays traceable from the file itself.
- Decided: "the renumbered task's own edges" means reciprocal entries: a task K that the renumbered task lists under **Depends on** / **Dependents** and that names N back in the mirror field points at the renumbered task, so that entry is rewritten with `_sprintbias_rewrite_field` on K alone. `sprintbias_rewrite_dep_id` itself is the wrong tool here, because it rewrites N in every task and appends a `<!-- folded into -->` marker to N's file.
- Decided: a plan file that lists N is rewritten only when the renumbered task's **Plan** names that plan and the keeper's does not; every other plan listing is reported with the task references, because plan membership is the same kind of edge.
- Decided: a doing/ copy that `sprintbias_task_held_live` reports held is named and left for this run ("re-run validate --fix after the run ends"); an unheld doing/ copy is renumbered, because a live worker may be writing the file, and contactcmd's doing/ copies are stale claims.
- Decided: the new ID comes from `alloc_id TASK_ID` over every stage's task files, and `bump_doc_state` raises `TASK_ID` to it, because that is the one allocator `newtask` uses.
- Decided: the repair runs in this order: allocate the new ID and raise `TASK_ID`, move the file, then write the title line, the header and the references, because an interrupted run then leaves every ID unique and the next `--fix` heals the title through validate's existing title repair.
- Decided: `**Renumbered from**` is written with `_sprintbias_write_field` (inserted after **Depends on**); a file with no **Depends on** line gets it right under the title line, because 5daydocs-era files may lack the newer header fields.
- Decided: sync's duplicate warning is its own task, #818, because it touches the shared reusable workflow only and needs nothing from this repair.
- Update `help/validate.md`, `DOCUMENTATION.md` where it describes `validate --fix`, and `docs/guides/command-matrix.md`; log the change in CHANGELOG.md.
- Out of scope: closing pre-SprintBias issues (untagged `Task N:` issues with old labels like `working`); that is GitHub reconcile work.

## References

docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/create-task.sh
docs/sprintbias/help/validate.md
docs/guides/github-projects-setup.md

## Grounding

**Touching:** docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/lib.sh, docs/tests/test-validate-tasks.sh, docs/sprintbias/help/validate.md, DOCUMENTATION.md, docs/guides/command-matrix.md, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/create-task.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; validate keeps its flags), `DOCUMENTATION.md` (manual: validate line), `docs/guides/command-matrix.md` (validate surface), `docs/guides/running-tests.md` (how we prove it), `CONTRIBUTING.md` (moves through `git mv || mv`)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding, ## Docs in step; `docs/sprintbias/guides/test.md` → ## Edge cases (again and after: second `--fix` is a no-op; malformed: CRLF and a missing **Created**); `CONTRIBUTING.md` → Tracking our own work (files are the source of truth, `git mv || mv`)
**Terms:**
- None.
**Conflicts:**
- Task 742 (backlog) builds the same repair in the same file with opposite rules (the newer file by mtime moves; any doing/ copy is only named) → this task's rules hold: the older task keeps the ID, and only a live-held doing/ copy is skipped (see Notes). 817 covers every 742 outcome, so 742 retires when this lands; run both in sequence, never in parallel.
- `help/validate.md` says "Depends on / Dependents values … stay as written" and lists three safe classes → it gains the duplicate-ID repair and its reciprocal-edge rewrite.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `validate-tasks.sh` detects duplicates (`DUP_IDS`, `id_is_duplicate`, `paths_for_id`) and reports "Duplicate task ID N (also at: …)"; `--fix` leaves them and ends with "duplicates / bad dependency tokens need a human".
- `alloc_id` / `bump_doc_state` in `lib.sh` allocate and raise `TASK_ID`; `_sprintbias_rewrite_field` rewrites one field in one file; `sprintbias_task_held_live` tells a live-held doing/ task.
- `test-validate-tasks.sh` only asserts the duplicate report.

### Remaining work
- Duplicate repair in `validate-tasks.sh --fix`: keeper order (later folder, earlier **Created**, lower path), `git mv || mv` to the `alloc_id` ID, title line, `**Renumbered from**` header, counter raised, live-held doing/ copy skipped.
- Reciprocal edge and plan-member rewrites; every other reference to N listed with its file.
- `--fix --dry-run` prints the full plan and writes nothing; a second `--fix` changes nothing.
- contactcmd-shaped fixture (5daydocs-era review/ task + doing/ task, Depends on links) repairs in one run, then validate reports no duplicate.
- Update `help/validate.md`, `DOCUMENTATION.md`, `docs/guides/command-matrix.md`, and CHANGELOG.md.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `validate --fix` now renumbers every duplicate task ID but the older copy, moves the file through `git mv || mv`, stamps `**Renumbered from**`, rewrites the links only the renumbered task can mean, and lists the rest.

Tests run: `bash docs/tests/test-validate-tasks.sh` (122 pass), `bash docs/tests/test-dep-work.sh` (neighbor of the lib.sh field writers, 159 pass), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, and `./sprint.sh validate --fix --dry-run` on this repo (no duplicates, nothing planned).

New tests and what each guards:
- contactcmd shape (5daydocs-era review/ task with no **Created** + current doing/ task on 68, a CRLF pair on 79): one of each pair never got a GitHub issue; guards the dry-run plan writing nothing, keeper order, title, one header line, counter, reciprocal **Blocks** rewrite, plan member rewrite, ambiguous **Depends on** listed and left, CRLF kept on every line, plain validate clean after, second `--fix` a no-op.
- keeper order with three copies in one folder: earlier **Created** keeps, an undated copy never reads older, the move goes through `git mv` (index holds the new name).
- live-held doing/ copy: renumbering a file a live worker writes; it is named with "re-run validate --fix after the run ends" while the other duplicate in the same run repairs.

### Decided
- Decided: fixed help/validate.md now lists only the mentions of N "that could mean either copy", because a mention the keeper mirrors back is left silent by design, and the help said every other mention is listed
- Decided: fixed trimmed the DOCUMENTATION.md validate line and the help/validate.md repair paragraph back under their word caps (manual 2500, help 10998), because the change pushed the manual to 2502 words and help to 11010, failing the full suite
- Consequence: `validate --fix` renumbers duplicate task IDs, was "duplicates … need a human", because a historic collision has one safe, repeatable repair.
- Consequence: a renumbered task carries a new header field `**Renumbered from**: N (duplicate ID)`, was none, because the old ID stays traceable from the file itself.
- Decided: a missing **Created** sorts after every date, because an unknown date never proves a task older.
- Decided: a mention of N that the one copy keeping N mirrors back (it lists that task in the mirror field, no other copy does) is left silent, not listed, because it can only mean the keeper and stays correct as written.
- Decided: `--fix --dry-run` allocates new IDs from a scratch copy of the state file, because `alloc_id` heals a missing counter by writing it and a dry run writes nothing.
- Decided: `_sprintbias_rewrite_field` and `_sprintbias_write_field` keep a CRLF line's ending, because a repaired CRLF file otherwise ends with mixed line endings; every caller benefits.
- Decided: the repair holds the ID-allocation lock (`sprintbias_lock`) while it allocates, because `newtask` allocates under the same lock.
- Decided: **Parent** mentions of N are always listed, because Parent has no mirror field to tell which copy it means.
- Decided: the manual's validate line reads "check IDs, deps; --fix renumbers duplicates" and the help's repair paragraph is trimmed, because the change pushed the manual to 2502 words (cap 2500) and help to 11010 (cap 11000).
- Decided: help/validate.md lists only the mentions of N "that could mean either copy", because a mention the keeper mirrors back is left silent and the help said every mention is listed.

### Edges found
- again and after: second `--fix` changes nothing (tested).
- malformed: CRLF file and a file with no **Created** or **Depends on** (tested; header goes under the title line).
- many: three copies of one ID take consecutive new IDs in keeper order (tested).
- neighbors: counter below the highest ID on disk; `alloc_id` takes disk max + 1 (seen in the first fixture run).

### Overlap
- Task 742 (backlog) builds the same repair with opposite rules; this task covers every 742 outcome, so 742 retires when this lands (left for the person, since retiring it deletes their task).

### Files changed
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/lib.sh
- docs/tests/test-validate-tasks.sh
- docs/sprintbias/help/validate.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-validate-tasks.sh · pass

**Breaker**: 9 cases tried · polish

**Polished**: 2026-12-07 · 2 fixed · 0 filed
