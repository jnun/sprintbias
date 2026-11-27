# Task 646: Fix #634: An audit that does not finish reads `skipped`, not `findings`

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

- [ ] Add a test that fails on this, then make it pass: An audit that does not finish reads `skipped`, not `findings` — fail (work.sh:1597-1605; polish.sh:1175, 1181): `polish --code` exits 1 on an abort, on no_st... (`bash docs/tests/test-work-resume.sh`)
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
An audit that does not finish reads `skipped`, not `findings` — fail (work.sh:1597-1605; polish.sh:1175, 1181): `polish --code` exits 1 on an abort, on no_start and on an UNCLEAR verdict (its own words: "a formatting slip, not a crash"). Each of these prints `⚠ Audit: findings — see ### Rules checked in the task` even when no Rules checked section was written.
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

## Completed

**Summary**: The landing audit reads `findings` only when `polish --code` reaches a verdict that names some (or a read-only audit counts a failing rule); an abort, a missing VERDICT, nothing to audit, or a read-only run that did not finish reads `skipped` with polish's own line as the reason.

### Files changed
docs/sprintbias/scripts/work.sh
docs/tests/test-work-resume.sh

### Decided
- Decided: `_step_audit` reads polish's last verdict line instead of its exit code, because polish exits 1 for an abort, no start, UNCLEAR and real warnings alike, and exits 0 for "nothing to audit", which read as a pass before.
- Decided: a read-only audit that counts a failing rule reads findings, because it files fix tasks for them; its `0 fail` form reads pass.
- Decided: polish's exit codes stay as they are, because `polish --code` run by hand already prints the right next step for each case.

**Proof**: 2026-11-22 · bash docs/tests/test-work-resume.sh · pass
