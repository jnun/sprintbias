# Task 555: Record #541's new **Checks:** task line as a Consequence in plan 41 ## Decided, which says no new task fields: add a Consequence line (the **Checks:** failing/pass line and the 'Fix check: <rule>' task title, was none) so the plan and the landed work agree

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: lead
**Tests**: `bash docs/tests/test-plan41-checks-consequence.sh`
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->



## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ]
- [ ]
- [ ]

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

## Completed

**Summary**: Plan 41's ## Decided records #541's `**Checks:**` line, its `Fix check:` fix task and promote's hold as a Consequence, worded to match the code.

### Files changed
docs/plans/41-rules-are-docs-we-build-test-and-audit-by-them.md
docs/tests/test-plan41-checks-consequence.sh

### Decided
- Decided (breaker): the Consequence says the rule's `Check:` command fails and names promote's hold, was "a task whose `Check:` line" with no hold, because tasks carry no `Check:` line (rules do) and the hold is what a person meets; the test reads the code's own strings so the plan and the landed work keep agreeing.

### Edges found
- round trips: the Consequence named "a task whose `Check:` line", a line no task carries (`Check:` lives on policy rules); reworded to the rule's `Check:` command (plan 41:73)
- neighbors that read the same data: the line left out promote's hold (promote.sh moves nothing while a check fails), the part a person meets; added
- malformed: the task had no ### Files changed; added

### Rules checked
- Prove each Done when with a test that runs without a person — fail, fixed (docs/tests/test-plan41-checks-consequence.sh:1; was only a grep)
- Consequence line shape `- Consequence: X, was Y, because Z` — pass (docs/plans/41-rules-are-docs-we-build-test-and-audit-by-them.md:73)
- Neighbors: code that reads the same data — pass (sprintbias_consequence_list reads it whole, test-plan41-checks-consequence.sh:38)
- Edge cases: empty, one, many, malformed — pass (exactly one #541 Consequence under ## Decided; a missing plan fails, test-plan41-checks-consequence.sh:28)
- Edge cases: again and after — pass (the plan is found in docs/history/ once closed, test-plan41-checks-consequence.sh:28)
- Sources of truth are the authority — pass (the plan was changed to match work.sh:1465 and promote.sh:557, not the other way)

**Breaker**: 7 cases tried · 3 fixed · 0 filed · $0.62

**Proof**: 2026-11-12 · bash docs/tests/test-plan41-checks-consequence.sh; bash docs/tests/test-consequences.sh; ./sprint.sh plan check 41 · pass
