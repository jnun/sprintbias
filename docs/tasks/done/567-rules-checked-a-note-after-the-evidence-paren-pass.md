# Task 567: Rules checked: a note after the evidence paren (pass (a.sh:1) - see #9) leaks into the evidence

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

sprintbias_rules_checked strips only a trailing `)` from pass/fixed evidence (docs/sprintbias/lib.sh:1132), so a note after the closing paren leaks in: `- Note — pass (a.sh:1) - see also #9` yields evidence `a.sh:1) - see also #9`. The evidence should be the balanced paren group right after the verdict, and the note after it dropped.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `- Note — pass (a.sh:1) - see also #9` yields evidence `a.sh:1`, and `- Nested — pass (a.sh:1 (b))` still yields `a.sh:1 (b)` (`bash docs/tests/test-rules-checked.sh`)
- [x] `- X — fail, fixed (b.sh:2) note` yields evidence `b.sh:2` (`bash docs/tests/test-rules-checked.sh`)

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

**Summary**: Rules checked evidence for a pass or fixed verdict is now the balanced paren group right after the verdict, so a note after the closing paren no longer leaks into it.

Tests run: bash docs/tests/test-rules-checked.sh (72 passed), bash docs/tests/test-dep-work.sh (88 passed), bash docs/tests/test-plan-lifecycle.sh (392 passed).

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-rules-checked.sh

### Decided
- Decided: take the balanced paren group by depth count, because nested parens (`a.sh:1 (b)`) must stay whole while text after the matching close is a note.
- Decided: an unclosed paren keeps everything after it as evidence, because dropping the cite would lose the file:line the reviewer wrote.
- Decided: evidence with no paren (`pass, login.sh:12`) is read as the rest of the line, unchanged from #566, because there is no group boundary to cut at.
- Decided: no CHANGELOG bullet, because Rules checked is itself still under ## Unreleased.
- Decided: built after #566 in the same function, because both touch the same evidence line; #566 owns the verdict anchor, #567 only the evidence cut.

### Edges found
- malformed: `- Note — pass (a.sh:1) - see also #9` gave `a.sh:1) - see also #9`; now `a.sh:1`.
- malformed: unclosed `pass (c.sh:3` gives `c.sh:3`.

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · bash docs/tests/test-dep-work.sh · bash docs/tests/test-plan-lifecycle.sh · pass
