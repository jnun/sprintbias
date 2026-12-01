# Task 728: test-finish-rule.sh still asserts the retired blocked/ and BLOCKED gate wording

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
**Tests**: docs/tests/test-finish-rule.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

`bash docs/tests/test-finish-rule.sh` fails 30 of 149 checks because they still assert wording #715 retired: the blocked/ folder rule, the gate's BLOCKED verdict and its `chat <id>` label, and a "person's decision" stop in the work prompts. The suite cannot go green at plan close while those stale checks remain.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] Each check in `docs/tests/test-finish-rule.sh` that names blocked/, BLOCKED or a person's-decision stop asserts the current five-folder rule (fix within policy, file new problems, an **Owner**: human decision task for a call only the person makes) or is deleted where the rule is gone; `bash docs/tests/test-finish-rule.sh` passes.

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

- Found by #722 (2026-11-29) running neighbors; its crew/lead checks pass, so the 30 failures are wording from #715's blocked/ retirement.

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

**Summary**: test-finish-rule.sh now passes 149/149: the retired blocked/ and BLOCKED gate assertions were updated by #720 and plan 48's polish round, and the gate render is clean on stderr after the tr|grep fix in #731.

### Decided
- Decided: closed on the existing test, because the failure it reports is gone and the test proves it.

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-finish-rule.sh:52, :107-108, :150-154, :207, :259, :288, :299, :301-308)
- Each test sets up what it needs (sandbox, stub CLI, no live AI) — pass (docs/tests/test-finish-rule.sh:121-140, :213-222)
- Done when met and Proof passed — pass (149/149, run twice under a clean env with no stdin)
- Decided line holds up against the sources of truth — pass (the #715 five-folder rule: decision Outcome → next/, docs/sprintbias/scripts/work-emit.sh:194; docs/sprintbias/scripts/work.sh:1590)

**Breaker**: 6 cases tried · 0 fixed · 0 filed — Mutation-tested each retired-wording `lacks` check in a repo copy so none passes on an empty render: a blocked/ route in work-emit.sh (3 checks fail), a blocked/ route in the exec proof rule in lib.sh (4 fail), a "person's decision" stop in the retry nudge (1 fail), a `BLOCKED —` verdict in the gate contract (1 fail), and an old phrase wrapped across lines in DOCUMENTATION.md (the guard fails). Every rendered body a `lacks` reads also has a paired `has` check, so a blank render fails. Two clean-env runs plus test-commands.sh pass. Remaining BLOCKED/blocked/ text in shipped files is legacy-input handling (validate --fix migration, old verdicts read as READY/UNDEFINED), which is correct to keep. · $0.71

**Proof**: 2026-12-01 · bash docs/tests/test-finish-rule.sh · pass
