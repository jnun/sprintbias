# Task 561: Person tasks keep go-live steps out of the plan's human test

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 42
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-human-test.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

A person-only task often mixes steps that put something live (set secrets, roll
out a release) with checks that it works. Writers had no rule for where each
belongs, so go-live steps landed where the human test gathers checks.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] The gather already skips person-only tasks (**Owner**: human): their lines never join the human test (`bash docs/tests/test-human-test.sh`)
- [x] The task-writing guide says to write go-live steps in the person-only task and the check that it works under the Signoff (human) of the agent task that built it (`bash docs/tests/test-human-test.sh`, section 7 reads the guide)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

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

**Touching:** docs/sprintbias/ai/task-creation.md

## Completed

**Summary**: The task-writing guide now says go-live steps belong in the person-only task and the check that it works in the agent task that built it.

### Files changed
docs/sprintbias/ai/task-creation.md
CHANGELOG.md
docs/tests/test-human-test.sh

**Proof**: 2026-11-16 · bash docs/tests/test-human-test.sh · pass

### Decided
- Decided: no `## Steps (owner)` section, because the gather already skips person-only tasks; one sentence in the guide covers the case without a new section to learn.

### Edges found
- Proving work: the first Done when named `docs/tests/test-human-test.sh`, but no case in it had an **Owner**: human member, so nothing proved the gather skips one; section 11 now does (each Owner form, Safety hold, assumptions, refresh, dependency order).
- Changelog: the guide change shipped in 0.0.152 with no CHANGELOG bullet though ### Files changed listed it; added under 0.0.152 ### Changed.
- Neighbors: `audit.md:23` (Person steps) still says a deploy or key step joins the plan's human test, against the new guide sentence; filed #608 (a person edits the policy doc).

### Rules checked
- Prove each Done when with a test that runs without a person — fail, fixed (docs/tests/test-human-test.sh section 11); failed twice → #607
- Each test sets up what it needs — pass (docs/tests/test-human-test.sh:36, sandbox board, no AI)
- Run the targeted tests for the files changed — pass (docs/tests/test-human-test.sh, 145/145)
- Edge cases: round trips (every Owner form people write) — pass (`human`, `Human (store account)`, backticks; docs/sprintbias/lib.sh:5087)
- Edge cases: again and after (refresh with a person task added later writes nothing) — pass (docs/tests/test-human-test.sh section 11)
- Edge cases: empty, one, many (a plan whose only checks sit in a person-only task makes no human test) — pass (docs/sprintbias/lib.sh:5606)
- Edge cases: neighbors that read the same data (one gather feeds plan start, refresh and the promote preview) — pass (docs/sprintbias/lib.sh:5301, docs/sprintbias/scripts/promote.sh:631)
- Each Decided: line holds against sources of truth — pass (no new section; task-creation.md:254-265)
- Before release: person steps join the plan's human test — fail → #608 (docs/sprintbias/guides/audit.md:23 contradicts docs/sprintbias/ai/task-creation.md:263)

**Breaker**: 17 cases tried · 2 fixed · 1 filed · $1.23
