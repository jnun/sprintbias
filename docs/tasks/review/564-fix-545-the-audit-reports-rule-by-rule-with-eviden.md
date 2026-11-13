# Task 564: Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: none
**Held**: fix #565
**Dependents**: none
**Parent**: none
**Fixes**: #545
**Crew**: core
**Tests**: docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #545 (The audit reports rule by rule with evidence, and the gate tests decisions against the rules) was sent back from review on 2026-11-12.
The reported problems are under ## Test log. Fix them in this task; #545
stays in review/ (Held) and releases its dependents once this lands.

## Done when (automated)

- [x] Add a test that fails on this, then make it pass: sprintbias_rules_checked splits each verdict line at the FIRST ' — ' (docs/sprintbias/lib.sh:1142), so a rule whose short name holds an em dash is skipped as... (`bash docs/tests/test-rules-checked.sh`)
- [x] The original's tests still pass: `bash docs/tests/test-rules-checked.sh`

## Signoff (human)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-rules-checked.sh

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

docs/tasks/review/545-the-audit-reports-rule-by-rule-with-evidence-and-t.md

## Test log

- 2026-11-12 · sent back from review (#545):

```
sprintbias_rules_checked splits each verdict line at the FIRST ' — ' (docs/sprintbias/lib.sh:1142), so a rule whose short name holds an em dash is skipped as malformed and its hold is lost. Failing case: '- Logs — no customer email — fail → #12' under ### Rules checked prints nothing and sprintbias_held_fixes omits 12, so promote closes the task while #12 is open. Split at the last ' — ' (or ' - ') that is followed by pass/fail, and add the case to test-rules-checked.sh.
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
- 2026-11-12 · sent back: sprintbias_rules_checked takes the LAST ' — '/' - ' followed by pass|fail (docs/sprintbias/lib.sh:1139-1147), so evidence or a trailing note that holds ' - pass...' or ' - fail...' steals the verdict. '- Logs — fail → #12 - failover logs still go to the vendor' parses as rule 'Logs — fail → #12', fail, no id, and sprintbias_held_fixes prints nothing: #12 no longer holds the task. '- Auth — pass (login.sh:12 - password hashed)' parses as rule 'Auth — pass (login.sh:12', evidence 'word hashed'. Fix: anchor on a whole verdict (pass followed by space/( or end; fail followed by ', fixed', ' →'/'->' or end) and prefer the last such match, or split at the first separator whose tail is a well-formed verdict; add both cases to test-rules-checked.sh. → fix #565


## Completed

**Summary**: A Rules checked verdict line now reads its verdict after the last dash before pass or fail, so a rule name that holds a dash keeps its verdict and its fail hold.

Tests run: bash docs/tests/test-rules-checked.sh (54/0), bash docs/tests/test-policy.sh (134/0).

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-rules-checked.sh

### Decided
- Decided: the verdict separator is the first " — " or " - " whose tail is a whole verdict (re-decided in #565; the "last separator" call let a note after the verdict steal it), because rule names and notes may both hold a dash.
- Decided: no CHANGELOG bullet, because the Rules checked feature (#545) is unreleased and its Added bullet already covers it.

### Edges found
- parse: em dash in the rule name, ASCII dash in the rule name before an em-dash verdict, several ASCII dashes before fail, fixed; held_fixes names the fix id in the em-dash case.
- malformed: two spaces (or a space and a tab) after the dash, as in `- Logs —  fail → #12`, dropped the line, so held_fixes lost #12 and promote could close the task; runs of spaces now read as one (docs/sprintbias/lib.sh:1111-1113), tested in test-rules-checked.sh.
- malformed: extra spaces around the rule name (`-  Logs  — ...`) kept them in the rule text, so judged_fails missed the match on text; the rule is trimmed.
- malformed: `- Logs - pass - (a.sh:1)` kept "- (a.sh:1)" as evidence; a leading dash before the evidence is dropped.

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-rules-checked.sh:124)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:1111)
- Edge cases: round trips — pass (docs/tests/test-rules-checked.sh:176)
- Edge cases: again and after — pass (docs/tests/test-rules-checked.sh:142)
- Neighbors: code that reads or writes the same data — pass (docs/tests/test-rules-checked.sh:304)
- Fix each known bug in any code the change reaches — pass (docs/sprintbias/lib.sh:1111)

**Breaker**: 37 cases tried · 3 fixed · 0 filed · $0.79

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-dep-work.sh · pass
