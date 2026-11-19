# Task 581: Fix #580: Parallel breakers file one check task per rule: 'Write the check for rule' dedupe holds under polish --break plan:N, and the duplicates #577, #579 (of #576) and #578 (of #574) fold into the first

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #580
**Crew**: core
**Tests**: docs/tests/test-rules-checked.sh docs/tests/test-create-task.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #580 (Parallel breakers file one check task per rule: 'Write the check for rule' dedupe holds under polish --break plan:N, and the duplicates #577, #579 (of #576) and #578 (of #574) fold into the first) was sent back from review on 2026-11-12.
The reported problems are under ## Test log. Fix them in this task; #580
stays in review/ (Held) and releases its dependents once this lands.

## Done when (automated)

- [x] Add a test that fails on this, then make it pass: docs/sprintbias/lib.sh:876: sprintbias_open_rule_checks only reads titles starting '[Ww]rite the check for rule: ', but create-task.sh:57 accepts the prefix ...

## Signoff (human)

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-rules-checked.sh
**Standards:** newtask's own title rule (create-task.sh: prefix in any case, any leading space) is the one the reader follows.

## References

docs/tasks/review/580-parallel-breakers-file-one-check-task-per-rule-wri.md

## Test log

- 2026-11-12 · sent back from review (#580):

```
docs/sprintbias/lib.sh:876: sprintbias_open_rule_checks only reads titles starting '[Ww]rite the check for rule: ', but create-task.sh:57 accepts the prefix in any case with any leading space and keeps the description verbatim as the title. So when the FIRST filing is in other case, the dedupe misses it: newtask "WRITE THE CHECK FOR RULE: docs build clean" then newtask "Write the check for rule: docs build clean" files two tasks (#N and #N+1), against Done-when 2 ('the same rule in other case points at the open task'). Fix: match the title prefix case-insensitively (tolower before sub, or match on the lowered line) with optional leading space after 'Task N:'; add a test in docs/tests/test-rules-checked.sh where the first filing is uppercase.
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

       **Proof**: 2026-11-12 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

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

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

## Completed

**Summary**: The open check-task reader now matches the "Write the check for rule:" title in any case and with any spacing, so an uppercase first filing still dedupes later ones.

Tests run: bash docs/tests/test-rules-checked.sh (130 pass); bash docs/tests/test-create-task.sh (14 pass).

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-rules-checked.sh

### Decided
- Decided: match on the lowered title and cut by match length, keeping the rule in its original case, because create-task.sh accepts the prefix in any case and the rule compare already lowers both sides.

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-create-task.sh · pass
