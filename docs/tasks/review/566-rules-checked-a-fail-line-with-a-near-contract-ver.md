# Task 566: Rules checked: a fail line with a near-contract verdict (fail - #12, fail (#12), fail: #12) is skipped, so #12 silently stops holding the task

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #565
**Crew**: core
**Tests**: docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The #565 parser (docs/sprintbias/lib.sh:1120, 1124) accepts only a whole verdict and skips every other line. Before #565 a line like `- Logs — fail - #12`, `- Logs — fail (#12)` or `- Logs — fail: #12` parsed as fail with #12; now it is dropped with no warning, so sprintbias_held_fixes no longer names #12 and the task can reach done/ while its rule still fails. Near-contract pass lines (`- Auth — pass.`, `- Auth — pass, login.sh:12`, `- Auth — Pass (a.sh:1)`) and `- X — fail, fixed.` are dropped the same way. Fix: when no separator has a whole verdict, fall back to the first separator whose tail starts with the word pass or fail (case-insensitive, then any punctuation), and keep a fail line's first #N.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `- Logs — fail - #12`, `- Logs — fail (#12)` and `- Logs — fail: #12` each parse as Logs, fail, #12, and sprintbias_held_fixes names #12 (`bash docs/tests/test-rules-checked.sh`)
- [x] `- Auth — pass.`, `- Auth — pass, login.sh:12`, `- Auth — Pass (a.sh:1)` parse as pass and `- X — fail, fixed.` as fixed (`bash docs/tests/test-rules-checked.sh`)
- [ ] The #565 cases still pass: a dash in the evidence or a trailing note keeps rule and verdict (`bash docs/tests/test-rules-checked.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

## Grounding

**Touching:** docs/sprintbias/lib.sh (sprintbias_rules_checked only), docs/tests/test-rules-checked.sh
**Standards:** docs/sprintbias/guides/test.md (## Edge cases: malformed, neighbors)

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

**Summary**: The Rules checked parser falls back to the first dash followed by the word pass or fail (any case, then punctuation) when no line separator carries a whole verdict, so near-contract lines like `fail - #12` and `Pass (a.sh:1)` read again and a fail's #N keeps holding the task.

Tests run: bash docs/tests/test-rules-checked.sh (68 passed), bash docs/tests/test-dep-work.sh (88 passed), bash docs/tests/test-plan-lifecycle.sh (392 passed).

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-rules-checked.sh

### Decided
- Decided: two tiers, strict whole verdict first and the loose verdict word only when no separator has one, because the #565 cases (`Retry - fail closed - pass`, `Tokens — pass-through stays off — fail`) need the strict pass to keep the rule name whole.
- Decided: in the loose tier a hyphen after the word does not count as a boundary, because `pass-through` and `fail-safe` are words in rule names, not verdicts.
- Decided: pass/fixed evidence drops leading `.,:;` and a trailing period, because `pass.` and `pass, login.sh:12` should give empty and `login.sh:12`.
- Decided: `fail, fixed` matches in any case with loose spacing around the comma, because it is the same near-contract class as `Pass`.

- Decided: no CHANGELOG bullet, because Rules checked is itself still under ## Unreleased, so its entry already describes the fixed behavior.

### Edges found
- malformed: `- Logs — fail - #12`, `fail (#12)`, `fail: #12` were dropped, so held_fixes lost #12; now read as fail #12.
- neighbors: `pass-through off` stays skipped (no verdict).

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · bash docs/tests/test-dep-work.sh · bash docs/tests/test-plan-lifecycle.sh · pass
