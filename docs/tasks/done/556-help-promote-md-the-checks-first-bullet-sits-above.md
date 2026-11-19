# Task 556: help/promote.md: the 'Checks first' bullet sits above 'The breaker first', but promote.sh runs promote_checks after the breaker (line 1058 after 1037; plan:N 663 after 633); reorder the bullets or reword so the order matches the code

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: 553
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: docs
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

help promote listed the Check: commands before the breaker, but promote.sh runs
the breaker first (single-task and plan:N paths), so a reader got the order wrong.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] help/promote.md lists the breaker bullet above the Checks bullet, and promote.sh runs the breaker before promote_checks on both paths (`bash docs/tests/test-promote-hold.sh`)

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

## Grounding

**Touching:** docs/sprintbias/help/promote.md, docs/tests/test-promote-hold.sh
**Standards:** help pages follow docs/sprintbias/guides/doc-style.md

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

**Summary**: help promote now lists the breaker before the Check: commands ("Checks next — after the breaker"), matching the order promote.sh runs them, and test-promote-hold.sh checks both orders.

Tests run: test-promote-hold, test-rules-checked, test-manual-lean, test-profile, test-policy, test-help-resolve, validate --commands --docs (all green).

### Files changed
docs/sprintbias/help/promote.md
docs/tests/test-promote-hold.sh

### Decided
- Decided: move the bullet and rename it "Checks next", because two bullets both saying "first" cannot both be true; the code order is the truth.
- Decided: the test also asserts the order in promote.sh, because a later code reorder must fail the help check rather than silently drift.
- Decided: no CHANGELOG bullet, because a help-page reorder changes nothing a user does.

### Edges found
- Empty, one, many, malformed: the order check's grep pipelines ran under set -e + pipefail, so a renamed or missing bullet (or call) aborted test-promote-hold.sh with no FAIL line and no Results line; each now ends `|| true` and reports the FAIL (renamed, swapped and moved-call mutations each give 1 failed).
- Neighbors: `--audit --move` runs the Check: commands with no breaker, which "after the breaker" left out; the bullet now names it.

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-promote-hold.sh:99)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/tests/test-promote-hold.sh:100)
- Neighbors: code that reads or writes the same data — fail, fixed (docs/sprintbias/help/promote.md:19)
- Both fails are second fails; their check tasks already exist: #576 (empty, one, many, malformed), #573 (neighbors).
- Edge cases: again and after — pass (test-promote-hold.sh run twice, 24 passed both times)
- Fix each known bug in any code the change reaches — pass (docs/sprintbias/scripts/promote.sh:898)

**Breaker**: 6 cases tried · 2 fixed · 0 filed · $0.60

**Proof**: 2026-11-12 · bash docs/tests/test-promote-hold.sh; bash docs/tests/test-rules-checked.sh; bash docs/tests/test-help-resolve.sh; bash docs/tests/test-manual-lean.sh; ./sprint.sh validate --commands --docs · pass
