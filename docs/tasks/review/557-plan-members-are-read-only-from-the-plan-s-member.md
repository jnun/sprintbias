# Task 557: Plan members are read only from the plan's Member tasks section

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
**Tests**: docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

Every line in a plan file that starts with `- #N` counts as a member, wherever
it sits. A note, decision or crew-board line such as "- #2136 is the human test"
keeps a removed task in the plan, so plan check, plan start and promote work on
the wrong set. In this repo, crew-board lines put five phantom members into
plans 38 and 41.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] Members come only from `## Member tasks`, up to the next `##` heading; a `- #5 is decided` note under `## Notes` is not a member (`bash docs/tests/test-plan-lifecycle.sh`)
- [x] A CRLF plan ends the section at its next heading too, and a plan with no `## Member tasks` heading still reads members from the whole file (`bash docs/tests/test-plan-lifecycle.sh`)
- [x] The currency block asks the same reader whether a plan lists a task (`bash docs/tests/test-plan-lifecycle.sh`)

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

**Touching:** docs/sprintbias/lib.sh (_sprintbias_plan_read, sprintbias_currency_block), docs/tests/test-plan-lifecycle.sh, docs/tests/test-promote.sh, docs/tests/test-human-test.sh

## Completed

**Summary**: A plan lists its members only under ## Member tasks, so notes and crew lines that start with "- #N" no longer count as members.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/test-promote.sh
docs/tests/test-human-test.sh
CHANGELOG.md

**Proof**: 2026-11-12 · bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/run-all.sh (62/62) · pass

### Decided
- Decided: a plan file with no `## Member tasks` heading reads members from the whole file, as before, because older hand-written plans have no section and would otherwise lose every member.
- Decided: test fixtures that appended a member line after another section now add it inside the section (sprintbias_plan_add_member, or in place), because the real writers already put members there.
- Decided: sprintbias_currency_block asks sprintbias_plan_member_ids instead of grepping the whole plan, so the two never disagree.
