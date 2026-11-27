# Task 645: Fix #634: A crashed step reads `skipped` (help/work.md and the Decided line say 

**Feature**: none
**Created**: 2026-11-19
**Docs**: none
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #634
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #634 (Delete pass on work.sh: one post-landing path) was sent back from review on 2026-11-19.
The reported problems are under ## Test log. Fix them in this task; #634
stays in review/ (Held) and releases its dependents once this lands.

## Done when (automated)

- [ ] Add a test that fails on this, then make it pass: A crashed step reads `skipped` (help/work.md and the Decided line say so) — fail (work.sh:1591-1592 with work.sh:1546): `_step_breaker` passes on whatever ex... (`bash docs/tests/test-work-resume.sh`)
- [ ] The original's tests still pass: `bash docs/tests/test-work-resume.sh`

## Signoff (human)

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

docs/tasks/review/634-delete-pass-on-work-sh-one-post-landing-path.md

## Test log

- 2026-11-19 · sent back from review (#634):

```
A crashed step reads `skipped` (help/work.md and the Decided line say so) — fail (work.sh:1591-1592 with work.sh:1546): `_step_breaker` passes on whatever exit code `sprintbias_break_run` returns. A CLI that exits 1 (an auth error, no start) therefore prints `⚠ Breaker: findings — see <log>` instead of `· Breaker: skipped — did not finish (exit 1…)`. Test 8 only tries exit 3, so this case goes untested.
```

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

     Then prove it: ./sprint.sh proof <id> "<targeted test command>" runs the
     command and, on a pass, writes the **Proof** line last in ## Completed.
     That line means the task has landed: its tests passed and the tasks
     waiting on it may start.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings exact: the runner reads them word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
- 2026-11-22 · proof failed: bash docs/tests/test-work-resume.sh · exit 1 · failed all 3 runs

        PASS: parallel: the same order for each task
        PASS: parallel: both land
        PASS: hang: the step is stopped at the limit
        PASS: hang: the run does not wait it out
        PASS: hang: nothing it started is left
        PASS: hang: the task still lands
        PASS: hang: the later steps still report
        PASS: crash: the step reads skipped with its exit
        PASS: crash: the task still lands
        PASS: crash: the steps after it still run
        PASS: crash: the queue does not read it failed
        PASS: exit 1: the breaker reads skipped
        PASS: exit 1: never findings
        PASS: nothing to audit: the audit reads skipped
        PASS: nothing to audit: never a pass
        PASS: no verdict: the audit reads skipped
        PASS: no verdict: never findings
        PASS: no verdict: the task still lands
      
      Results: 203 passed, 2 failed


## Completed

**Summary**: A breaker that ends with any exit other than 0 or a time limit now reads `· Breaker: skipped — did not finish (exit N)`, so a CLI that exits 1 (no start, an auth error) no longer reads as findings.

### Files changed
docs/sprintbias/scripts/work.sh
docs/tests/test-work-resume.sh

### Decided
- Decided: a step returns 2 for "did not finish" and its last line is the reason, because `_step` already reads 0 and 1 as pass and findings, and a third code keeps each step's reason in one place without a second channel.
- Decided: the breaker's own 124 passes through unchanged, so a breaker past its limit still reads `timed out after Ns`.

**Proof**: 2026-11-22 · bash docs/tests/test-work-resume.sh · pass
