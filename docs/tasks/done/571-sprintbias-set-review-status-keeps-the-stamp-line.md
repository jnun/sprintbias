# Task 571: sprintbias_set_review_status keeps the stamp line when the stamp text also appears mid-line in the last ## Questions section

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: 569
**Crew**: core
**Tests**: docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The one-stamp cleanup #569 added to `sprintbias_set_review_status` (`docs/sprintbias/lib.sh:2504-2507`) splits the last ## Questions section at the first occurrence of the stamp *text*, not at the stamp line it just rewrote. When `**Status: READY**` also appears mid-line before the real stamp (prose such as "Earlier round: **Status: READY** was the stamp."), the real stamp line counts as "later" and is deleted: the file is left with no stamp and `sprintbias_review_verdict` returns empty. A prose line that starts with the stamp text (`**Status: READY** was right; kept.`) loses its first words. The gate routes by that stamp, so it must never be lost.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] A last ## Questions section with the stamp text mid-line above the stamp line keeps exactly one stamp line, reading the new status, and `sprintbias_review_verdict` returns it. Proven by `bash docs/tests/test-policy.sh`.
- [x] Only whole stamp lines (the stamp alone on its line) after the first are removed; a prose line that begins or contains the stamp text is left as written. Proven by `bash docs/tests/test-policy.sh`.
- [x] The #569 resume cases (stamps again, restamps BLOCKED, adds a question) still pass. Proven by `bash docs/tests/test-policy.sh`.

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

- Repro (checker, 2026-11-12): source lib.sh, run `sprintbias_set_review_status FILE READY` on a file whose last ## Questions holds `Earlier round: **Status: READY** was the stamp.` then a `**Status: READY**` line: the stamp line is gone and the verdict reads empty.
- Decided: rewrite at the regex match span and drop later lines matching `^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[ \t]*$` only, because a stamp is a line of its own (gate contract) and prose must stay as written.
- Checked and fine: earlier review rounds' stamps sit outside the last ## Questions section and are untouched; the gate makes at most two AI calls.

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Standards:** the gate contract (a stamp is a line of its own), `sprintbias_review_verdict` comment in docs/sprintbias/lib.sh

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

**Summary**: The gate's stamp rewrite now finds and keeps the stamp line itself, so a sentence that quotes the stamp no longer costs a task its stamp or its first words.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-policy.sh
CHANGELOG.md

### Decided
- Decided: `sprintbias_set_review_status` rewrites at the first whole stamp line's match span (stamp alone on its line, trailing spaces allowed) and drops only later whole stamp lines, because a stamp is a line of its own and prose stays as written.
- Decided: `sprintbias_review_verdict` reads only a whole stamp line too, because otherwise a prose line that begins with `**Status: READY**` above the real stamp is read as the verdict (found by the new test).

### Edges found
- reader: a prose line beginning with the stamp text above the real stamp was read as the verdict; fixed in `sprintbias_review_verdict`.

Tests run: `bash docs/tests/test-policy.sh` (167 passed, 0 failed), `./sprint.sh validate --commands` (clean), `bash docs/tests/run-all.sh` (61 of 62; the one failure, test-rules-checked.sh "gate-lib splices the grounding rule once", is in another agent's untracked test of gate-lib.sh, which this task does not touch).

**Proof**: 2026-11-12 · bash docs/tests/test-policy.sh · pass
