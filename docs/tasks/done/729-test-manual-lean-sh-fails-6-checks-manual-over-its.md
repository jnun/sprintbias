# Task 729: test-manual-lean.sh fails 6 checks: manual over its word cap, retired help/fast.md, word-list closes

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: none
**From plan**: 48
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

`bash docs/tests/test-manual-lean.sh` fails 6 checks that failed before #722 started: DOCUMENTATION.md is 4101 words against its 3900 cap, three checks read `docs/sprintbias/help/fast.md`, which the config consolidation retired, and the **Words used here** list has no close for **human test** and **person-only task**. The plan-close suite cannot pass with them.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] DOCUMENTATION.md sits at or under the cap in `test-manual-lean.sh` (cut words, or the cap moves with a recorded Decided line), the fast-mode checks read the page that now documents fast mode (`help/config.md`), and the word list closes each entry the test names; `bash docs/tests/test-manual-lean.sh` passes.

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

- Found by #722 (2026-11-29): all 6 failed in its baseline run before its edits.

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

     Then prove it: ./sprint.sh proof <id> "<targeted test command>" runs the
     command and, on a pass, writes the **Proof** line last in ## Completed.
     That line means the task is in review: its tests passed and the tasks
     waiting on it may start.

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

     Keep the headings exact: the runner reads them word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

## Completed

**Summary**: test-manual-lean.sh passes: #713 cut DOCUMENTATION.md to 2,473 words and #727 pointed the retired help/fast.md checks at help/config.md.

### Files changed
none (the fix landed in #713 and #727)

### Decided
- Decided: closed on the existing test, because the failure it reports is gone and the test proves it.

### Rules checked
- Done when met by the change that landed, Proof passed — pass (docs/tests/test-manual-lean.sh:36, :100-103, :151)
- Each Decided: line holds up — pass (docs/tests/test-manual-lean.sh:151; closing on the existing test is right, no new code was needed)
- Write a new test from a real failure, not a guess — pass (no test added; mutations below confirm the existing checks bite)
- Empty, one, many / again and after — pass (run twice, run from /, no stdin)

### Edges found
- none

**Breaker**: 7 cases tried · 0 fixed · 0 filed — mutated a copy of the repo: human test entry loses its ship close (3 FAIL), person-only task loses its close (1 FAIL), manual at 2512 words (FAIL), help/config.md loses --jobs, banner, and both dev-server/clean-git phrasings (each FAIL); no check reads help/fast.md; runs pass twice and from another cwd. Corrected the Summary: #727 redirected the fast checks to help/config.md, it did not drop them. · $0.57

**Proof**: 2026-12-01 · bash docs/tests/test-manual-lean.sh · pass
