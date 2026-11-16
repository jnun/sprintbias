# Task 582: Nothing waits on a person mid-sprint; a plan that reads review says how to close it

**Feature**: none
**Created**: 2026-11-15
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-person-only.sh, docs/tests/test-promote.sh, docs/tests/test-human-test.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-learning-demos.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

Plans stop for a person mid-sprint when nothing requires it. A person-only task
holds every task that depends on it, and the gate sends a task to blocked/ when
it needs access only the person has, so the sprint waits on human steps that
could run at the end. Once a plan does land, the way to close it is unclear:
plans sit in review with no list of what the person must do, and closing them
takes two commands.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] A person-only task without a `**Safety hold**:` line counts as met for its dependents in work and plan start; one with it holds them (`bash docs/tests/test-person-only.sh`)
- [x] `plan check N` on a plan that reads review lists numbered close steps (human test, person-only members, calls) ending in `promote plan:N`, and bare `plan check`/`status` note `(ready to close)` (`bash docs/tests/test-plan-lifecycle.sh`)
- [x] `promote plan:N` asks "Is plan N ready to close?" with those steps, and its `y` moves the batch (open person-only members too) to done/ and retires the plan into docs/history/ (`bash docs/tests/test-promote.sh`, `bash docs/tests/test-human-test.sh`)
- [x] The learning demos show the new close lines (`bash docs/tests/test-learning-demos.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ] Run `./sprint.sh plan check 27`; the close steps read clearly and name what you must do
- [ ] Run `./sprint.sh promote plan:27`, read the "Is plan 27 ready to close?" block, and answer `n`; nothing moves

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided: the safety hold is an explicit `**Safety hold**: <why>` field on the person-only task, because the default must be "never wait" and the exception must be visible and give a reason.
- Decided: approving `promote plan:N` also retires the plan (runs plan done), because a second close command was the unclear step; `plan done` stays for plans whose members reached done/ another way.
- Decided: approving the plan closes its open person-only members too, because the close steps list them as yours before you answer y.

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

       **Proof**: 2026-11-15 · <targeted test commands> · pass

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

**Summary**: The sprint no longer waits on a person: person-only tasks hold nothing unless they carry a Safety hold, and a plan that reads review lists its close steps and closes and retires in one promote plan:N approval.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/ai/task-creation.md
docs/sprintbias/help/plan.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/work.md
docs/sprintbias/help/crew.md
docs/sprintbias/learning/work.py
docs/sprintbias/learning/team-signoff.py
DOCUMENTATION.md
docs/tests/test-person-only.sh
docs/tests/test-promote.sh
docs/tests/test-human-test.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/test-learning-demos.sh
docs/tests/test-finish-rule.sh
docs/tests/test-crew.sh
docs/tests/test-edge-cases.sh
docs/tests/test-status-feedback.sh
docs/tests/fixtures/plan-board/clean.golden

**Proof**: 2026-11-15 · bash docs/tests/run-all.sh (63 of 63) · ./sprint.sh validate --commands · ./sprint.sh validate --docs · pass
