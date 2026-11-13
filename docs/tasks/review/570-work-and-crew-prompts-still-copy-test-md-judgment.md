# Task 570: Work and crew prompts still copy test.md judgment: drop the test-loop prose and the edge-case class list beside the test policy line

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: 544
**Crew**: core
**Tests**: docs/tests/test-policy.sh docs/tests/test-edge-cases.sh docs/tests/test-proof-loop.sh docs/tests/test-finish-rule.sh docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

#544 moved test-loop and edge-case judgment into `docs/sprintbias/guides/test.md`,
but `sprintbias_proof_rule` still copies it beside its own `sprintbias_policy test`
line: step 1 (`lib.sh:1048`, "the smallest testable outcome first, then grow it")
repeats test.md:32, and step 5 (`lib.sh:1054`, "each known bug, in any code it
reaches, this task's or not") repeats test.md ## Test loop. `sprintbias_edge_cases`
still exists and is spliced into the proof rule (`lib.sh:1064`) and the gate
(`gate-lib.sh:201`), each next to a test policy line, though 544's Done when says
it leaves the prompts. Every work and crew run pays for the same rule twice.
Owner: jnun.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] `sprintbias_proof_rule` keeps only its output contract (`## Test log`,
  `### Edges found`, `## Completed` with `**Summary**:`, the `**Proof**:` line,
  `## Outcome`) and its policy line; no sentence of test.md ## Test loop appears
  in it. Proven by `bash docs/tests/test-policy.sh` (marker sentences
  "smallest testable outcome" and "this task's or not" absent from every
  prompt, present once in test.md).
- [ ] `sprintbias_edge_cases` is gone, and the gate, work and crew prompts name
  test.md ## Edge cases only through `sprintbias_policy test`. Proven by
  `bash docs/tests/test-edge-cases.sh` (no `Edge cases to test:` line in any prompt).
- [ ] The work exec prompt word count drops below its current figure (1155) and
  the neighbors stay green: `bash docs/tests/test-proof-loop.sh`,
  `bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-crew.sh`.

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

Handoff (core, 2026-11-12):
- Done: `sprintbias_edge_cases` removed from `docs/sprintbias/lib.sh` (and its header line). `sprintbias_proof_rule` now prints the test policy line plus only the output contract (one "Test loop: build, test, adjust, resolve, fix, submit, in that order (test.md ## Test loop and ## Edge cases say how)" line, ## Test log, ### Edges found, ## Completed **Summary**:, **Proof**:, blocked ## Outcome). Gate contract (`docs/sprintbias/scripts/gate-lib.sh`) drops `$(sprintbias_edge_cases)` and says cases are "drawn from test.md ## Edge cases". `docs/tests/test-edge-cases.sh` updated and green (242 pass).
- Next: update `docs/tests/test-proof-loop.sh` Test 1/2/5: drop the numbered-step checks (`1. Build what was defined` … `6. Submit for review`, "exactly six numbered steps", "smallest testable outcome first", "this task's or not", "add one assertion per", "full suite runs once", "## Done when (automated) names", "**Touching:**", `sprintbias_edge_cases` line count) and check those in test.md instead; keep loop_phrase, Proof format, Summary, Test log, Outcome checks; "6. Submit for review" prompt checks become "Submit for review:". Then in `docs/tests/test-policy.sh` (near the 1676-word cap, ~line 173) add: marker sentences "smallest testable outcome" and "this task's or not" absent from every rendered prompt (p.*.txt, emit outputs) and present once in test.md; record the work exec word count (below 1155). Fix `docs/guides/field-trial.md:119` (names `sprintbias_edge_cases`; point at test.md ## Edge cases). Run test-policy, test-edge-cases, test-proof-loop, test-finish-rule, test-crew; add a CHANGELOG Changed bullet only if user-facing (prompt shrink; likely fold into existing 30%-shorter bullet, no new bullet needed).
- Decided: keep the one "Test loop: build, test, adjust, resolve, fix, submit, in that order" line in the proof rule, because it is the step names only (test.md says how) and the manual and work help pin the same phrase.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/tests/test-edge-cases.sh, docs/tests/test-proof-loop.sh, docs/tests/test-policy.sh, docs/tests/test-crew.sh, docs/guides/field-trial.md


## Completed

**Summary**: The work and crew prompts no longer copy test.md's test-loop prose or edge-case class list; they name the loop's steps and the output contract and point at test.md through the test policy line, and the work prompt drops from 1155 to 1063 words.

Tests run: test-policy (163 pass), test-edge-cases (242), test-proof-loop (133), test-finish-rule (159), test-crew (386), test-person-only (96).

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/gate-lib.sh
docs/tests/test-edge-cases.sh
docs/tests/test-proof-loop.sh
docs/tests/test-policy.sh
docs/tests/test-crew.sh
docs/guides/field-trial.md

### Decided
- Decided: keep the one "Test loop: build, test, adjust, resolve, fix, submit, in that order" line in the proof rule, because it is the step names only (test.md says how) and the manual and work help pin the same phrase.
- Decided: test-policy adds the two marker sentences to its existing MARKERS list, because expect() already runs over every rendered prompt (orient, proof rule, breaker, gate, work exec and emit, crew, promote, polish, break), so one list covers all of them.
- Decided: test-proof-loop and test-crew now check the moved sentences in test.md, and check that the prompt carries the test policy line; the rule's line cap drops from 20 (plus edge cases) to 10.
- Decided: no new CHANGELOG bullet, because the Unreleased "about 30% shorter" bullet already says the test loop and edge cases live once in guides/test.md.
- Decided: src/ still holds sprintbias_edge_cases until the next ship.sh run, which belongs to the person.

**Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-person-only.sh · pass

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
