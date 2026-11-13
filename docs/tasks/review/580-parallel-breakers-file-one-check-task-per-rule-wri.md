# Task 580: Parallel breakers file one check task per rule: 'Write the check for rule' dedupe holds under polish --break plan:N, and the duplicates #577, #579 (of #576) and #578 (of #574) fold into the first

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: 41
**Depends on**: none
**Held**: fix #581
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

`polish --break plan:41` ran breakers in parallel. Each AI breaker read the open "Write the check for rule: <rule>" titles, then filed one with newtask, so concurrent runs raced and filed duplicates (#577 and #579 of #576, #578 of #574). The dedupe has to hold under parallel runs, without trusting the AI to win the race.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] Parallel `newtask "Write the check for rule: <rule>"` calls for one rule make one open task; later ones name it (`bash docs/tests/test-rules-checked.sh`).
- [x] The same rule in other case, quotes or a wording that holds it points at the open task; a different rule, a plain title, or a rule whose check task is done files a new task (`bash docs/tests/test-rules-checked.sh`).
- [x] #577, #578, #579 fold into #576 and #574, distinct evidence kept, the duplicate files removed.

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

**Standards:** docs/sprintbias/guides/build.md (one source per rule; shell checks over AI), lib.sh's sprintbias_lock (the one ID lock)
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/create-task.sh, docs/tests/test-rules-checked.sh, CHANGELOG.md, docs/tasks/backlog/576-write-the-check-for-rule-edge-cases-empty-one-many.md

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

## Test log

- 2026-11-12 · sent back: docs/sprintbias/lib.sh:876: sprintbias_open_rule_checks only reads titles starting '[Ww]rite the check for rule: ', but create-task.sh:57 accepts the prefix in any case with any leading space and keeps the description verbatim as the title. So when the FIRST filing is in other case, the dedupe misses it: newtask "WRITE THE CHECK FOR RULE: docs build clean" then newtask "Write the check for rule: docs build clean" files two tasks (#N and #N+1), against Done-when 2 ('the same rule in other case points at the open task'). Fix: match the title prefix case-insensitively (tolower before sub, or match on the lowered line) with optional leading space after 'Task N:'; add a test in docs/tests/test-rules-checked.sh where the first filing is uppercase. → fix #581

## Completed

**Summary**: newtask now checks for an open "Write the check for rule" task covering the same rule under its ID lock and names it instead of filing another, so parallel breakers file one task per rule; the duplicates #577, #578 and #579 folded into #576 and #574.

Tests run: `bash docs/tests/test-rules-checked.sh` (126 pass, 9 new for parallel filing), `bash docs/tests/test-create-task.sh`, `bash docs/tests/test-policy.sh`, `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/create-task.sh
docs/tests/test-rules-checked.sh
CHANGELOG.md
docs/tasks/backlog/576-write-the-check-for-rule-edge-cases-empty-one-many.md
docs/tasks/review/546-baseline-an-existing-project-against-its-policy-do.md
docs/tasks/review/562-exec-work-runs-the-breaker-again-test-edge-cases-s.md

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-create-task.sh; bash docs/tests/test-policy.sh; ./sprint.sh validate --commands; bash docs/tests/run-all.sh · pass

### Decided
- Decided: the check-and-create lives in newtask under the existing ID lock (sprintbias_lock), because every filer (AI breaker, person, any parallel run) goes through it, so the dedupe holds without a post-batch fold or trusting the AI to read titles first.
- Decided: a rule matches an open check task the same way sprintbias_judged_fails already matches (case ignored, either text holds the other, surrounding quotes dropped), through one shared helper sprintbias_open_rule_checks, because two match rules would drift.
- Decided: a duplicate filing exits 0 and prints "Already open: <path>" with a line to add the evidence to that task's ## Problem, and the breaker prompt says the same, because the filer's evidence is still worth keeping and a nonzero exit would read as a breaker failure.
- Decided: #577's distinct evidence (the later failing tasks and the #546 sed-across-files case, plus its "many" check outcome) merged into #576; #578 and #579 were empty templates and were removed; the "filed #577/#578/#579" lines in #546 and #562 now point at #576 and #574, because they would otherwise name deleted tasks.
