# Task 569: Gate grounding resume re-sends the whole gate contract: keep the first verdict's stamp and invariants after it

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
**Tests**: docs/tests/test-policy.sh docs/tests/test-person-only.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The grounding resume #544 added (`docs/sprintbias/scripts/gate-lib.sh:418-434`)
sends `${prompt}`, the whole gate contract, again. That second run is told to
review and stamp the task, and it runs after the open-question and
testable-Done-when invariants (gate-lib.sh:402-417). It can append a second
`**Status:**` stamp (the stub case #544 hit in test-person-only), restamp
BLOCKED while the shell routes READY into next/, or add an unanswered question
to a task the shell has already passed. The rerun itself runs once, with no
loop. Owner: jnun.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] The resume prompt asks only for the missing `## Grounding` lines (the
  grounding contract plus the gap), not the full review contract. Proven by
  `bash docs/tests/test-policy.sh` (the resume prompt a stub records carries no
  `Verdicts:` text).
- [x] After the resume, the file carries exactly one `**Status:**` stamp and it
  matches the verdict the shell routes by, and the open-question and
  testable-Done-when invariants run on the file as the resume left it. Proven by
  `bash docs/tests/test-policy.sh` (stub resume that appends `**Status: READY**`:
  one stamp; stub resume that restamps BLOCKED: stamp reads READY again; stub
  resume that adds a question with no suggestion: verdict BLOCKED).
- [x] The gate still makes at most two AI calls per task. Proven by
  `bash docs/tests/test-person-only.sh` and `bash docs/tests/test-policy.sh`.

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

## Grounding

**Sources:** `docs/sprintbias/scripts/gate-lib.sh` (gate review and its verdict invariants), `docs/sprintbias/lib.sh` (grounding contract, stamp writer)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding; `docs/sprintbias/guides/test.md` → ## Test loop
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/lib.sh, docs/tests/test-policy.sh

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

## Completed

**Summary**: The gate's one ## Grounding follow-up run now asks only for the missing lines with the grounding contract, runs before the open-question and testable-Done-when checks, and writes the review's verdict back as the file's one stamp.

Tests run: `bash docs/tests/test-policy.sh` (160 pass, 9 new resume cases), `bash docs/tests/test-person-only.sh` (96 pass), plus neighbors test-done-when, test-consequences, test-checks, test-chat-folder.

### Files changed
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/lib.sh
docs/tests/test-policy.sh
CHANGELOG.md

### Decided
- Decided: do both halves, the narrow resume prompt and running it before the invariants, because Done when needs both (no `Verdicts:` text in the resume, and the invariants judging the file as the resume left it), and moving the block costs no extra code.
- Decided: after the resume the shell writes the first review's verdict back with `sprintbias_set_review_status`, because the resume is asked only for grounding, so the full review's verdict is the one the shell routes by.
- Decided: `sprintbias_set_review_status` now drops any later stamp line in the last ## Questions section, because a file carries one stamp and every caller means "this is the stamp".

### Edges found
- again and after: a resume that appends `**Status: READY**` left two stamps; now one (test-policy "resume stamps again").
- neighbors: a resume that restamps BLOCKED routed READY with a BLOCKED stamp; now the stamp reads READY (test-policy "resume restamps BLOCKED").
- neighbors: a resume that adds an unanswered question after the checks passed; the checks now run after it and stamp BLOCKED (test-policy "resume adds a question").

**Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-person-only.sh · pass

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
