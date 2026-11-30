# Task 661: Fix #479: Decided ("resuming with `--into` keeps the folder even when nothing ca

**Feature**: none
**Created**: 2026-11-24
**Docs**: none
**Plan**: 36
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #479
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0

## Problem

When a person resumes an idea and names files that all turn out missing or
unreadable (`./sprint.sh start docs/ideas/salon.md ./gone.pdf`), `start` tells
the AI "THEIR FILES: what the person brought came in to <the idea's folder>/"
and the AI then reads that folder as new material. Nothing came in. The idea's
own sources folder is kept on purpose (task #479), so the converter's last
line still names a folder that exists, and `start.sh:113` reads "a folder
exists" as "files arrived". The person should hear, in one line, that none of
their files came in, exactly as a fresh `start` with bad paths already says.

## Done when (automated)

- [x] Resuming an idea with only missing paths (`start docs/ideas/salon.md ./gone.txt`) keeps the idea's sources folder, prints "No files came in", and the prompt carries "THEIR FILES: none came in" and not "came in to docs/ideas/sources/" (`bash docs/tests/test-start.sh`)
- [x] Resuming with one good file and one missing path still reports the good file in the idea's folder ("came in to docs/ideas/sources/2026-01-01-0900/") (`bash docs/tests/test-start.sh`)
- [x] The no-python3 fallback (a `python3` on PATH that exits non-zero) gives the same result for the all-missing resume: folder kept, "THEIR FILES: none came in" (`bash docs/tests/test-start.sh`)
- [x] The new check fails against the current `start.sh` and passes after the fix (mutation check noted in ## Completed)
- [x] The original's tests still pass: `bash docs/tests/test-start.sh`, `bash docs/tests/test-start.sh`

## Signoff (human)

- Resume one of your ideas naming a file path that does not exist: the AI says in one line that nothing came in and asks you to drop the files in again, instead of describing files from the idea's folder as new.

## Notes

- Root cause: `import-doc.py` (main, around lines 655-666) prints the destination folder last and exits 1 when nothing came in; with `--into` it keeps the folder, so `start.sh` (around line 113) sees an existing folder and sets `_SOURCES`. The fallback `_sb_kept_as_is` already returns 1 without printing the folder when nothing came in.
- Decided: `start.sh` sets `_SOURCES` only when the converter exits 0 (at least one file came in), and keeps the existing "last line is a folder" check, because the exit code is the converter's written contract for "nothing came in" and needs no change to `import-doc.py`.
- Decided: the idea's folder still stays when nothing came in, because #479 settled that and the reviewer agreed ("keeping the folder is fine"); only the AI's message changes.
- Decided: the resume prompt still names the idea's own sources folder ("Read it and its sources folder ...") when nothing came in, because those older sources are real material for the resumed idea; only the THEIR FILES line changes.

## References

- docs/tasks/review/479-start-turns-scattered-notes-into-one-owner-level-o.md
- docs/sprintbias/scripts/start.sh (intake block and the THEIR FILES prompt)
- docs/sprintbias/scripts/import-doc.py (`main`, `session_folder`)
- docs/tests/test-start.sh (resume cases around lines 170-235)

## Grounding

**Sources:** `docs/sprintbias/scripts/start.sh` (start intake and prompt), `docs/sprintbias/scripts/import-doc.py` (file intake contract), `docs/sprintbias/ai/start.md` (## Files they bring, ## Coming back to an idea)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (empty, one, many: none came in, one of two came in); `docs/sprintbias/guides/build.md` → fix the case in the code the change reaches.
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/scripts/start.sh, docs/tests/test-start.sh, CHANGELOG.md

## Test log

- 2026-11-24 · sent back from review (#479):

```
Decided ("resuming with `--into` keeps the folder even when nothing came in") — fail (docs/sprintbias/scripts/start.sh:113, with import-doc.py:662-666): keeping the folder is fine, but the AI is then told files arrived when none did.
```

## Completed

**Summary**: `start` now sets the AI's THEIR FILES folder only when the converter exits 0, so a resume whose named files all failed says "none came in" while the idea's folder stays.

Tests run: `bash docs/tests/test-start.sh` (165 passed), `bash docs/tests/test-start.sh` (56 passed), `./sprint.sh validate --commands` (clean).

Mutation check: with the `[ "$_rc" -eq 0 ]` guard removed from `start.sh`, test-start.sh fails 3 checks (converter all-missing: "No files came in", "THEIR FILES: none came in", found "came in to docs/ideas/sources/"); restored, all pass. The fallback cases pass either way: `_sb_kept_as_is` was already correct and now has its test.

### Decided
- Decided: `start.sh` gates `_SOURCES` on the converter's exit code plus the existing "last line is a folder" check, because exit 1 is import-doc.py's contract for nothing came in; import-doc.py is unchanged.
- Decided: the new cases run twice in one loop, once through the converter and once with a `python3` stub that exits 1, because both intake paths must give the same message and a loop keeps the test lean.

### Edges found
- Empty: resume with only missing paths, converter path → was told files arrived (fixed).
- Empty: same through the no-python3 fallback → already right, now tested.
- One of two: one good, one missing → good file reported in the idea's folder on both paths.

### Files changed
- docs/sprintbias/scripts/start.sh
- docs/tests/test-start.sh
- CHANGELOG.md

### Rules checked
- Done when 1: a resume where every named file is missing keeps the idea's folder, prints "No files came in", and tells the AI "THEIR FILES: none came in" — pass (docs/sprintbias/scripts/start.sh:114, tested at docs/tests/test-start.sh:228-234)
- Done when 2: a resume with one good file and one missing path still reports the good file in the idea's folder — pass (docs/tests/test-start.sh:239-244)
- Done when 3: the no-python3 fallback gives the same result for an all-missing resume — pass (start.sh:99 `_sb_kept_as_is` returns 1 and prints no folder; tested at test-start.sh:221-225, where a `python3` stub exits 1)
- Done when 4: the new check fails without the fix — pass (## Completed records it: with the `_rc` guard removed, 3 converter checks fail. I did not rerun it, because this audit changes no files; the guard is the only thing that sets `_SOURCES` differently, so the record is plausible.)
- Done when 5: the original task's tests still pass — pass (I ran `bash docs/tests/test-start.sh`: 165 passed; `bash docs/tests/test-start.sh`: 56 passed)
- Decided: gating on the converter's exit code holds up against the converter's written contract — pass (import-doc.py:668 `return 0 if came_in else 1`; every early-error return is 1, so a run where nothing came in can never set `_SOURCES`)
- Decided: the idea's folder stays when nothing came in, as #479 settled — pass (import-doc.py:662 removes the folder only when there is no `--into`; start.sh:99 does the same for the fallback; tested at test-start.sh:230)
- Decided: the resume prompt still names the idea's own sources folder — pass (start.sh:135 `${_INTO:+ and its sources folder …}`; tested at test-start.sh:234)
- Test edge cases (none came in, one of two came in) are covered on both intake paths — pass (test-start.sh:223 loop)
- Shipped files carry no development-only references (`ship.sh`, `src/`, `CONTRIBUTING`, "this repo", task numbers) — pass (grep of docs/sprintbias/scripts/start.sh finds none)
- The user-facing change is logged under Unreleased in plain words — pass (CHANGELOG.md:20)

**Proof**: 2026-11-24 · bash docs/tests/test-start.sh · pass

## Questions

**Status: READY**

### Already complete
- `import-doc.py` keeps an `--into` folder and exits 1 when nothing came in; the default run removes its empty folder (import-doc.py main).
- The no-python3 fallback `_sb_kept_as_is` returns 1 and prints no folder when nothing came in (start.sh `_sb_kept_as_is`), so it already gives "none came in"; it has no test.
- A fresh `start` with only bad paths already says "No files came in" and "THEIR FILES: none came in".
- Resume with a good file into the idea's folder is tested (test-start.sh "idea plus a file").

### Remaining work
- `start.sh`: treat the converter's non-zero exit as nothing came in, so `_SOURCES` stays empty on an all-missing resume.
- `test-start.sh`: add the all-missing resume case, the one-good-one-missing resume case, and the no-python3 fallback resume case.

### Questions for the developer
None — task is fully defined.


**Breaker**: 9 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
