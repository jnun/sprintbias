# Task 565: Fix #564: Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #564
**Crew**: core
**Tests**: docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #564 (Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules) was sent back from review on 2026-11-12.
The reported problems are under ## Test log. Fix them in this task; #564
stays in review/ (Held) and releases its dependents once this lands.

## Done when (automated)

- [x] Add a test that fails on this, then make it pass: sprintbias_rules_checked takes the LAST ' — '/' - ' followed by pass|fail (docs/sprintbias/lib.sh:1139-1147), so evidence or a trailing note that holds ' - p... (`bash docs/tests/test-rules-checked.sh`)
- [x] The original's tests still pass: `bash docs/tests/test-rules-checked.sh`

## Signoff (human)

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## Grounding

**Touching:** docs/sprintbias/lib.sh (sprintbias_rules_checked only), docs/tests/test-rules-checked.sh
**Standards:** the Rules checked contract in sprintbias_rules_contract (docs/sprintbias/lib.sh): `pass (<file:line>)`, `fail, fixed (<file:line>)`, `fail → #N`

## References

docs/tasks/review/564-fix-545-the-audit-reports-rule-by-rule-with-eviden.md

## Test log

- 2026-11-12 · sent back from review (#564):

```
sprintbias_rules_checked takes the LAST ' — '/' - ' followed by pass|fail (docs/sprintbias/lib.sh:1139-1147), so evidence or a trailing note that holds ' - pass...' or ' - fail...' steals the verdict. '- Logs — fail → #12 - failover logs still go to the vendor' parses as rule 'Logs — fail → #12', fail, no id, and sprintbias_held_fixes prints nothing: #12 no longer holds the task. '- Auth — pass (login.sh:12 - password hashed)' parses as rule 'Auth — pass (login.sh:12', evidence 'word hashed'. Fix: anchor on a whole verdict (pass followed by space/( or end; fail followed by ', fixed', ' →'/'->' or end) and prefer the last such match, or split at the first separator whose tail is a well-formed verdict; add both cases to test-rules-checked.sh.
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

**Summary**: The Rules checked parser now splits each line at the first dash followed by a whole verdict (pass then end or "(", fail, fixed then end or "(", fail then end or "→"), so a dash in the evidence or a note after the verdict no longer steals the rule or drops the fix id.

Tests run: `bash docs/tests/test-rules-checked.sh` (115 passed, 0 failed; the breaker's 11 new assertions failed before its fix), plus test-dep-work.sh, test-plan-lifecycle.sh and `./sprint.sh validate --commands`.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-rules-checked.sh

### Edges found
- malformed: `- Logs — fail → #12 - failover logs still go to the vendor` parsed as rule "Logs — fail → #12" with no fix id, so #12 no longer held the task; now Logs, fail, #12, and held_fixes names it.
- malformed: `- Auth — pass (login.sh:12 - password hashed)` parsed as rule "Auth — pass (login.sh:12"; now Auth, pass, evidence intact.
- malformed (breaker): a near-contract verdict before a dashed note lost the verdict: `- Logs — fail - #12 - pass (later)` read as rule "Logs — fail - #12", pass, so #12 no longer held the task; the same for `Fail → #12 - fail`, `fail: #12 - fail`, `fail #12`, `fail (#12)`, `failed → #14`, `Fail, Fixed (a:1)`, `Pass (login.sh:12 - pass (hashed))` and a backticked pass. Fixed: tier 1 reads those shapes in any case (docs/sprintbias/lib.sh:1133).
- neighbors: a rule name holding verdict-like words (`Retry - fail closed`, `pass-through`) stays in the rule; `- Vague — passes mostly` is skipped; a bare `— pass` or `- fail` parses with empty evidence.

### Decided
- Decided: the verdict is the first " — " or " - " whose tail is a whole verdict in any case (pass or passed then end or "("; fail, fixed then end or "("; fail or failed then end, "→" or "#N", with punctuation or a backtick allowed between), because evidence and notes are free text written after the verdict while the rule name is short and written first. Changed by the breaker: the first version matched only the lowercase contract shapes, so every near-contract form the parser promises to read ("Fail →", "fail: #12", "fail - #12", "failed", a backticked pass) still lost to a " - pass (...)" or " - fail" in the note, and "- Logs — fail - #12 - pass (later)" read as a pass with no hold.
- Decided: a loose verdict with free text after it ("pass. note - fail", "pass, a.sh:1 - fail → #3") still yields to a later whole verdict, because "pass." or "pass," followed by prose cannot be told apart from a rule name holding " - pass, ..."; the contract and every near-contract form with an id or paren read right.
- Decided: a rule name that itself holds a whole verdict (for example "Retries — fail → #3 path — pass (x)") reads as its first verdict, because that ambiguity cannot be resolved from the line and the contract asks for a short rule; the first match keeps the author's evidence and notes intact in every other case.
- Decided: no new CHANGELOG bullet, because the Rules checked parser is unreleased and its existing ## Unreleased entry already describes the behavior.

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-rules-checked.sh:178)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:1133)
- Edge cases: round trips — pass (docs/tests/test-rules-checked.sh:187; the 13 real Rules checked sections under docs/tasks/ parse the same before and after)
- Edge cases: again and after — pass (docs/tests/test-rules-checked.sh:142)
- Neighbors: code that reads or writes the same data — pass (docs/tests/test-rules-checked.sh:232; held_fixes, judged_fails, test-dep-work.sh and test-plan-lifecycle.sh green)
- Fix each known bug in any code the change reaches — fail, fixed (docs/sprintbias/lib.sh:1133)

**Breaker**: 14 cases tried · 1 fixed · 0 filed (the malformed-rule repeat is already covered by #576) · $0.97

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · pass
