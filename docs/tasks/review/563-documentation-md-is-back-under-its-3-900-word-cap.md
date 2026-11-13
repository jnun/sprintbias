# Task 563: DOCUMENTATION.md is back under its 3,900-word cap (test-manual-lean.sh reads 3,908 after #541, #454, #545 and #543 each edited it): trim 8+ words without losing a rule, keeping the Check: and settled-correction sentences in The project map

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: none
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

The manual grew past its 3,900-word cap (3,937 when claimed) as plan 41 tasks
each added a line, so test-manual-lean.sh fails.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `bash docs/tests/test-manual-lean.sh` passes with about 30 words of headroom
- [x] Tests that read the manual still pass (no-stale-refs, person-only, human-test, finish-rule, fast, five-steps, proof-loop, python3-needs, help-resolve)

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

**Touching:** DOCUMENTATION.md
**Standards:** docs/sprintbias/guides/doc-style.md (Length: cut every word the reader already knows)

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

**Summary**: The manual is back under its 3,900-word cap (3,937 to 3,869) by cutting repeated wording; every rule still has one home.

Tests run: test-manual-lean, test-no-stale-refs, test-person-only, test-human-test, test-finish-rule, test-fast, test-five-steps, test-proof-loop, test-python3-needs, test-help-resolve (all green).

### Files changed
DOCUMENTATION.md
docs/tests/test-manual-lean.sh

### Decided
- Decided: the Owner field points at Words used here for how a human test and a person-only task close, and keeps one clause saying the gate keeps person work out of `next/`; the human-test entry names `promote plan:N` as its normal close. Re-decided by the breaker (was: the glossary already states both close rules in full), because the glossary named only the `--test-later` path and the gate rule had no other home in the manual.
- Decided: the breaker paid for those 10 words by cutting Solo's "Both land work the same way." and "One task, start to finish:" to "One task's path:", because neither carries a rule.
- Decided: Solo drops its stop-short sentence, because the Folders table's doing/ row states the same resume rule and help loop carries the detail.
- Decided: Fast mode drops "Commit, push, release and sign-off stay yours", because rule 5 owns that invariant.
- Decided: the budget-cap sentence in The pipeline stays as written, because test-no-stale-refs pins it.
- Decided: no CHANGELOG bullet, because a wording trim changes nothing a user does.

### Edges found
- doubled words after a join: none (test-manual-lean section 6).
- neighbors: the Owner trim dropped "the gate keeps person work out of `next/`" (gate-lib.sh leaves a READY Owner: human task in backlog/) with no other home in the manual; restored at DOCUMENTATION.md:181.
- round trips: Owner's pointer to Words used here landed on a human-test entry that named only `--test-later`, not the normal `promote plan:N` close; restored at DOCUMENTATION.md:32.

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-manual-lean.sh:31, :99)
- Run the targeted tests for the files changed — pass (the ten manual readers in **Proof**)
- Fix each known bug in any code the change reaches — fail, fixed (DOCUMENTATION.md:32, :181)
- Edge cases: again and after — pass (test-manual-lean.sh run twice, and under /bin/bash)
- Edge cases: empty, one, many, malformed — pass (docs/tests/test-manual-lean.sh:97 doubled-word join check)
- Edge cases: neighbors that read the same data — fail, fixed (DOCUMENTATION.md:181; test-manual-lean.sh:99 pins it)

**Breaker**: 9 cases tried · 2 fixed · 0 filed · $1.00

**Proof**: 2026-11-12 · bash docs/tests/test-manual-lean.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-person-only.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-fast.sh; bash docs/tests/test-five-steps.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-python3-needs.sh; bash docs/tests/test-help-resolve.sh · pass
