# Task 875: A reverted polish fix undoes only its own change

**Feature**: none
**Created**: 2026-12-11
**Plan**: 65
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

When a polish lane's fix still fails after its repair rounds, polish reverts the file it touched. On plan 63 it reverted all of docs/sprintbias/lib.sh, which also removed a good fix another lane had made to the same file (the #855 bracket case), and the suite went red for it.

## Done when (automated)

- [x] A failed fix is undone by reversing only its own lane's change (the lane's diff from its start copy to its end copy, plus whatever its repair rounds changed), so another lane's fix to the same file stays; `bash docs/tests/test-polish-routing.sh` runs two stub lanes that each edit a different part of one file, fails one, and checks the other's edit remains while the failed one is gone.
- [x] When the reverse does not apply cleanly (the hunks overlap, or another lane changed the same file while this lane ran), polish keeps the file as it is, prints why, and files the failure naming both lanes' tasks, never a whole-file revert; `bash docs/tests/test-polish-routing.sh`.
- [x] A file the failed lane added is removed and a file it deleted comes back, as today; the existing Test 5 and Test 6 restore cases (dash names, glob characters, executable bit, `./` paths, task and state paths left alone) still pass; `bash docs/tests/test-polish-routing.sh`.

## Signoff (human)

None — the stub lanes prove every case.

## Notes

- Seen on plan 63's polish: `reverted docs/sprintbias/lib.sh` after #871 failed.
- Today `sprintbias_polish_pass` takes one snapshot at pass start (`_sb_polish_snapshot`), runs lanes in parallel (2 by default) in one tree, and `_sb_polish_restore` copies the whole pass-start file back. That copy is the cause.
- Decided: each lane gets a start copy (taken when the lane launches) and an end copy (taken when its process exits) of the code files, and a failed finding reverses that lane's diff (`diff -u` start→end, applied with `patch -R`, checked with `--dry-run` first) on the finding's files only, because a lane is the smallest unit whose edits the shell can attribute, and the tools are POSIX with no git read (Test 5 forbids `git stash`, `git show`, `git cat-file`, `git diff`).
- Decided: repair rounds run one at a time, so their change is exact: copy the finding's files before the first round and copy them back on failure, before reversing the lane diff.
- Decided: when another lane's run window overlapped this lane's and both changed the same file, the revert counts as not clean, because the end copy then holds the other lane's edits too and reversing it would remove them.
- Decided: a fixed finding of the same lane in the same file is undone with it, and the filed task says so, because inside one lane the shell cannot split hunks per finding.

## References

docs/sprintbias/scripts/polish-lib.sh (revert after repair rounds)
docs/tests/test-polish-routing.sh (Test 5, Test 6: restore cases)
docs/sprintbias/guides/test.md (## Edge cases)
docs/sprintbias/guides/build.md (## Grounding)

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/tests/test-polish-routing.sh, docs/sprintbias/help/polish.md, docs/guides/command-matrix.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/polish.sh
**Sources:** `docs/sprintbias/scripts/polish-lib.sh` (the polish pass: lanes, snapshot, restore, filing), `docs/tests/test-polish-routing.sh` (polish behavior tests), `CHANGELOG.md` (user-facing changes).
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, for the restore cases; `docs/sprintbias/guides/build.md` → ## Every change, for the fix-in-place rule.
**Terms:**
- None.
**Conflicts:**
- The polish-lib.sh header says a finding "still failing after 2 repair rounds is reverted"; with this change it reverts its own lane's change → update the header comment and the filed text ("the change was reverted") to say "its lane's change was reverted", or "kept, could not be undone cleanly".
- Task 874 (next/) moves code into polish-lib.sh → the runner keeps the two apart through Touching; no dependency.

## Questions

**Status: READY**

### Already complete
- `_sb_polish_snapshot` and `_sb_polish_restore` (polish-lib.sh) copy and restore from polish's own copies, handle added and deleted files, odd names and the executable bit, and leave task and state paths alone; Test 5 and Test 6 cover them.
- The restore is whole-file from the pass-start snapshot, so a second lane's fix to the same file is lost. That is the remaining work.

### Remaining work
- Per-lane start and end copies in `sprintbias_polish_pass`; a pre-repair copy in `_sb_polish_finding`.
- Revert a failed finding by reversing its lane's diff on its files (dry run first); on conflict or overlapping lanes keep the file and file the failure naming both lanes.
- New test case in test-polish-routing.sh: two stub lanes on one file, one fails; plus the overlap case.
- One `### Fixed` bullet in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A polish finding that still fails after its repair rounds now reverses only its own lane's change (lane start copy → end copy, after putting back the repair rounds' change), so another lane's fix in the same file stays; an overlap or a clash keeps the file, says why, and files the failure naming both lanes.

Tests run: `bash docs/tests/test-polish-routing.sh` (239 passed, 0 failed; new Test 15, Tests 5 and 6 unchanged and passing), `bash docs/tests/test-docs.sh` (no flag drift), `bash docs/tests/test-work-pipeline.sh` (neighbor: its Test 3 runs the revert path; 140 passed).

### Decided
- Decided: fixed re-wrapped the polish help paragraph for #875's revert text and the stamp line to the page's width, because #875's edit left two lines of 95 and 85 characters in a fixed-width help page; the wording is unchanged
- Decided: each lane takes its start copy inside its own process right before the AI run and its end copy right after it, and the parent records which lanes were still running at each launch as the overlap set, because a lane is only "over" once its end copy is taken, so `kill -0` from the parent gives exact ordering where clock seconds would not.
- Decided: the reverse diff is applied to a scratch copy (`patch -R -f -F 0`) and written back only when it applies, in place of `patch --dry-run` on the file, because it leaves no `.orig`/`.rej` beside the user's file on GNU or BSD patch and is the same check; `-F 0` means a hunk whose context another edit touched counts as overlapping rather than landing by fuzz.
- Decided: `_sb_polish_restore` keeps its old call shape (before copy in SB_POLISH_SNAP; the after copy in SB_POLISH_END, the file as it is now when unset), so the whole-file case is just "nothing changed it since" and Tests 5 and 6 run the same code path.
- Decided: a lane's open findings settle before its fixed ones, so a fixed finding in a file the revert took back prints "undone with its lane's reverted change" and is not recorded as a Decided fix; the filed task lists it ("this also undid the lane's fix: …").
- Decided: another lane counts as having changed a file while this lane ran only when its copies of the file differ and its tasks' paths or its report's files: name the file, because a parallel lane that edited nothing still sees the other lane's edit between its own copies (test-work-pipeline.sh Test 3 went red on the bare copy rule); a lane that edits a file it never names can still lose that edit to another lane's revert.
- Decided: `--safe` lanes take no copies, because they change no code and never revert.
- Decided: the pass-start whole-tree snapshot is gone; each lane's start copy replaces it, because nothing else read it.

### Edges found
- Whole-file revert: plan 63's case, a second lane's fix in the same file lost (Test 15 sequential).
- Overlapping hunks across sequential lanes: reverse cannot apply → kept, both lanes named (Test 15 clash).
- Parallel lanes on one file: end copy holds both lanes' edits → kept, both lanes named (Test 15 overlap).
- Repair rounds edit the file too: their change goes back exactly from the pre-repair copy before the lane reverse (Test 15, "repair try" gone in all three cases).
- A `files:` field whose last path has no trailing newline was dropped by `read` (found while building; fixed in `_sb_polish_files`).

**Proof**: 2026-12-11 · bash docs/tests/test-polish-routing.sh · pass

### Files changed
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/polish.md
- docs/guides/command-matrix.md
- docs/tests/test-polish-routing.sh
- CHANGELOG.md

Test 15 guards: a failed polish fix reverses only its own lane's diff (another lane's same-file fix stays, an added file is removed, the repair rounds' change goes back, a same-lane fix in the file is reported undone), and an overlap or clash keeps the file and files the failure naming both lanes.

## Test log
- `bash docs/tests/test-work-pipeline.sh` — Test 3 / 3b "the half fix is reverted": got 'echo BUG\nhalf'; the parallel lane #101 counted as changing src/bug.sh (its copies saw #102's edit) and the file was kept. Fixed by the names rule above; 140 passed.
- `bash docs/tests/test-polish-routing.sh` — Test 15 "a file the failed lane added is removed": the last `files:` path had no trailing newline and was dropped; fixed; 239 passed.


**Breaker**: 18 cases tried · polish

**Polished**: 2026-12-11 · 4 fixed · 0 filed
