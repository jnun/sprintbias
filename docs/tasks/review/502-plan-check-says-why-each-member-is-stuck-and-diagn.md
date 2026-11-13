# Task 502: plan check says why each member is stuck, and diagnoses the unexplained with read-only AI

**Feature**: none
**Created**: 2026-11-09
**Docs**: none
**Plan**: none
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

Checking in on a plan showed which members were stuck but not why: a person had
to open task files, Outcome stamps, logs and journals to find the reason, and
some causes (a crash, a stalled claim, a rework loop) only show up in a log. A
check-in should name the reason from the files when they hold it, and bring in
AI only for what the files cannot explain.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `plan check N` prints one Why line per member not landed or signed off, read from its files, with the command that clears it. `bash docs/tests/test-plan-lifecycle.sh`
- [x] A stalled claim, a failed run, a member sent back twice or more, and a blocked/ task with no question read `[unexplained]`; explained states do not. `bash docs/tests/test-plan-lifecycle.sh`
- [x] `--why` (or a terminal) hands only the unexplained ones to a read-only AI diagnosis that fans out in parallel for two or more; without either, the report ends on `Next: ./sprint.sh plan check N --why`. `bash docs/tests/test-plan-lifecycle.sh`
- [x] A human test already in done/ is not offered again. `bash docs/tests/test-plan-lifecycle.sh`

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ] Run `./sprint.sh plan check <N>` on a real plan that got hung up and confirm the diagnosis names the real cause

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/plan-why.sh
docs/sprintbias/ai/plan-why.md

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

       **Proof**: 2026-11-09 · <targeted test commands> · pass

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

**Summary**: `plan check` names why each plan member is not landed, from its files, and hands the hang-ups the files cannot explain to a read-only AI diagnosis that fans out one subagent per hang-up.

### Files changed
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/plan-why.sh
docs/sprintbias/ai/plan-why.md
docs/sprintbias/scripts/plan.sh
docs/sprintbias/help/plan.md
docs/sprintbias/help/_registry
DOCUMENTATION.md
docs/guides/command-matrix.md
docs/guides/provider-reality.md
docs/tests/test-plan-lifecycle.sh
CHANGELOG.md

**Proof**: 2026-11-09 · bash docs/tests/test-plan-lifecycle.sh (179 passed), bash docs/tests/run-all.sh (53 of 53 scripts), ./sprint.sh validate --commands --docs, live plan check --why on a fixture (1 and 2 hang-ups, 2 parallel subagents) · pass

### Decided
- Decided: the AI runs by itself only at a terminal; elsewhere --why asks for it, because agents (the orcha) call plan check often and an automatic nested run would spend their context and budget each time.
- Decided: the diagnosis is read-only (plan mode, read tools, fast held off) and prints rather than writes, because plan check changes nothing and the person acts on the fix.
- Decided: the shell gathers what it can before the AI (last commits per task, live sessions for a stalled claim), so the model spends its turns on the cause, not on facts a command can fetch.
- Decided: a stalled doing/ claim means no live run, no stamp, and no change for 60 minutes (SPRINTBIAS_STALL_MIN), so a crew member mid-task is not flagged.
- Decided: the model comes from the AUDIT role, because a diagnosis is an audit of the plan, and that avoids a new config key.
- Decided: a wait on a prerequisite carries no command; the prerequisite's own line carries it, so the list shows each fix once.
