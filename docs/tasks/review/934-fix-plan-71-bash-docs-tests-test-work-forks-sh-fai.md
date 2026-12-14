# Task 934: Fix plan 71: bash docs/tests/test-work-forks.sh fails

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-forks.sh, bash docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-work-forks.sh` exited 1 in the full suite. Fix what it reports: the code when the code is wrong, the test when the test is wrong. No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:

        FAIL: the run starts at most half the baseline (327 ≤ 318)
        ▸ script FAIL (test-work-forks.sh) exit=1 · 11s

## Done when (automated)

- [x] `bash docs/tests/test-work-forks.sh` passes.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/plans/71-plan-start-builds-an-efficient-plan-and-tests-it-o.md

## Grounding

**Touching:** `docs/sprintbias/lib.sh` (task_title, sprintbias_open_questions), `docs/sprintbias/scripts/work.sh` (_task_calls, _unfiled_gaps)
**Sources:** `docs/sprintbias/lib.sh` (shared helpers), `docs/sprintbias/scripts/work.sh` (the work run), `docs/tests/test-work-forks.sh` (process-start budget, task 879)
**Standards:** `docs/sprintbias/guides/test.md` → ## Test loop (fix the code when the code is wrong): the budget is right, the run grew past it.
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-12-13 · fix pass round 1 of plan 71: `bash docs/tests/test-work-forks.sh` exited 1 in the full suite:

```
        FAIL: the run starts at most half the baseline (327 ≤ 318)
        ▸ script FAIL (test-work-forks.sh) exit=1 · 11s
```

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->
- 2026-12-13 · bug report docs/bugs/28-failing-test-bash-docs-tests-test-work-forks-sh-pl.md closes when this lands

## Questions

**Status: READY**

## Completed

**Summary**: A stubbed work run starts 304 processes again (limit 318, was 321–327): four helpers that piped grep/tr/sed/cut now run as one awk or in the shell, with byte-identical output.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-validate-tasks.sh

### Decided
- Decided: fix the code, not the test, because the 318 limit is half the measured baseline (task 879) and the run had grown past it through uncommitted work-path changes; raising the limit would hide the growth.
- Decided: rewrite `sprintbias_open_questions` (7 starts → 1 awk reading the file twice), `task_title` (3 → shell read loop), `_task_calls` (grep|sed + sed → folded into its one awk, items on stdin between the two file passes) and `_unfiled_gaps` (4 → 1 awk, the shell cuts to 100 characters), because each runs per task and each keeps its exact output order and text.

### Edges found
- Order: `_task_calls` prints Decided lines, then Assumed, then taken suggestions; a first draft moved Assumed ahead, caught by comparing old and new output.
- Empty stdin in a multi-file awk: an empty assumptions list must not shift the pass count, so the pass is set from FILENAME == "-", not FNR alone.
- Multibyte cut: `cut -c1-100` counts characters; the shell's `${gap:0:100}` does too (checked with a long é line).
- Malformed (breaker): a heading with invalid UTF-8 (`# Task 8: bad \xff bytes`) kept its `Task 8:` prefix, because bash `=~` fails to match bytes that are not valid characters in a UTF-8 locale. `task_title` now strips the prefix with parameter expansion; test-validate-tasks.sh Test 934 locks it in.

### Checks run
- `bash docs/tests/test-work-forks.sh`: 7 passed, count 304 ≤ 318 (twice, stable).
- Old vs new output, byte-compared: `task_title` and `sprintbias_open_questions` on every `.md` under docs/ plus a synthetic file covering each filter (resolved/answered/none prefixes, — and - suffixes, (settled), \b word edge, CRLF, missing file); `_task_calls` and `_unfiled_gaps` on 300 done tasks plus a synthetic file. No differences.
- test-open-questions, test-consequences, test-finish-rule, test-edge-cases, test-validate-tasks, test-human-test, test-dep-work, test-commands: all pass. Shellcheck warning count unchanged (120 → 120).
- New tests: none; test-work-forks.sh guards the count and the existing suites above guard the output.

**Breaker**: 31 cases tried · 1 fixed · 0 filed. Compared old and new `task_title` on 21 headings (spacing, `Task :`, `Tasks`, `21x:`, CRLF, lone CR, BOM, NUL, no heading, no final newline, empty file, directory, invalid UTF-8) under macOS bash 3.2 and Debian bash 5.2, in C and UTF-8 locales: the same except invalid UTF-8, where the old pipeline printed nothing (tr/grep reject the bytes) and the new code keeps the prefix (fixed). Ran `_unfiled_gaps` against the old pipeline on 10 Decided: forms (indent, case, #N and Task N, because chains, 110 é) with byte-identical output, and `_task_calls` order on Decided, Assumed and Settled lists, empty and missing files. FILENAME == "-" reads the same in bwk awk, mawk 1.3.4, gawk and busybox. Fork count stays at 304 ≤ 318. · $1.13

### Rules checked
- Prove with the fewest, fastest checks that can fail — pass (docs/tests/test-validate-tasks.sh:934 fails on the regex version, passes in under a second)
- Each test case names the failure it guards — pass (docs/tests/test-validate-tasks.sh:935)
- Scratch work goes in docs/tmp/scratch — pass (docs/tmp/scratch/934/)
- Record each call as a Decided: line — pass (task file ### Decided)
- Leave changes you did not make — pass (lib.sh:2748 task_title only; sprintbias_plan_title is unchanged)

**Proof**: 2026-12-13 · bash docs/tests/test-work-forks.sh; bash docs/tests/test-validate-tasks.sh · pass
