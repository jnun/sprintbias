# Task 553: The Consequence rule reaches the remaining call-recording prompts: docs/sprintbias/ai/refine.md (~76, polish Rework items) and docs/sprintbias/ai/task-creation.md (~70, a filed task's Decided reading) say a call that changes a word people read, a stored or public name, or what a person can do is written as - Consequence: X, was Y, because Z, as #452 did for assume_rule and the chat prompts; test-consequences.sh greps both

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: 454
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

#452 taught assume_rule and the chat prompts to write a product-facing call as
a Consequence line, but polish's Rework items (ai/refine.md) and the chat's
decided-question rule (ai/task-creation.md) still asked only for Decided lines,
so those calls never reached the end report's Consequences block.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] docs/sprintbias/ai/refine.md and docs/sprintbias/ai/task-creation.md name the three trigger classes and the line shape (`bash docs/tests/test-consequences.sh`)
- [x] Tests that read both guides still pass (`bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-polish-routing.sh`, `bash docs/tests/test-audit-excellence.sh`)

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

**Touching:** docs/sprintbias/ai/refine.md, docs/sprintbias/ai/task-creation.md, docs/tests/test-consequences.sh
**Standards:** sprintbias_consequence_rule in docs/sprintbias/lib.sh (the line shape and its three trigger classes)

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

**Summary**: polish's Rework items and chat's decided questions now write a call that changes a word people read, a stored or public name, or what a person can do as a Consequence line, and test-consequences.sh checks both guides.

Tests run: test-consequences, test-finish-rule, test-polish-routing, test-audit-excellence, test-scrub-scaffold, test-human-test, validate --commands --docs (all green).

### Files changed
docs/sprintbias/ai/refine.md
docs/sprintbias/ai/task-creation.md
docs/tests/test-consequences.sh
docs/sprintbias/ai/conversation.md
docs/sprintbias/lib.sh

### Decided
- Decided: each guide carries one short sentence naming the three trigger classes and the line shape, not the full sprintbias_consequence_rule text, because these are static guides and the full rule already reaches every worker prompt.
- Decided: the test flattens each guide before grepping, because a rewrap must not break the check.
- Decided: no new CHANGELOG bullet, because the Unreleased Consequence bullet already covers recording these calls.

### Edges found
- Neighbors: ai/conversation.md, the method every chat reads, still recorded a self-settled call only as a Decided bullet; it now names the three triggers and the Consequence line (fixed, test-consequences.sh `ai/conversation.md` cases).
- Again and after: a Rework item's Consequence copied by the executor into ## Completed printed twice in the end report; sprintbias_consequence_list now lists a repeated line once per file (fixed, `rework: copied call listed once`).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-consequences.sh:74)
- Run the targeted tests for the files you changed — pass (this file, **Proof** line)
- Each test sets up what it needs — pass (docs/tests/test-consequences.sh:51, mktemp sandbox, no live AI)
- Fix each known bug in any code the change reaches — fail, fixed (docs/sprintbias/lib.sh:1573)
- Edge cases: round trips (a Rework item in refine.md's own shape) — pass (docs/tests/test-consequences.sh:119)
- Edge cases: again and after (round 2, re-run, copied call) — fail, fixed (docs/sprintbias/lib.sh:1573)
- Edge cases: empty, one, many, malformed — pass (docs/tests/test-consequences.sh:82)
- Edge cases: neighbors that read or write the same data — fail, fixed (docs/sprintbias/ai/conversation.md:33); failed twice, check filed as #573

**Breaker**: 9 cases tried · 2 fixed · 0 filed · $1.05

**Proof**: 2026-11-12 · bash docs/tests/test-consequences.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-polish-routing.sh; bash docs/tests/test-audit-excellence.sh; bash docs/tests/test-fast.sh; bash docs/tests/test-five-steps.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-human-test.sh · pass
