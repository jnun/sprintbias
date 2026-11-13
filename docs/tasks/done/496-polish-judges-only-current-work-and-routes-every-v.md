# Task 496: polish judges only current work and routes every verdict out of limbo

**Feature**: none
**Created**: 2026-10-28
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

A polish sweep leaves its hard verdicts in limbo. A BLOCKER stays in review/
with its reason only in a docs/tmp log, and a judge that never reached a verdict
leaves no trace in the task. On stacked plans the judge also grades work whose
decisions a later task already replaced, so it reports defects in code that no
longer matters and holds the queue back.

## Done when (automated)

- [x] **Current first.** Before it judges anything, the judge checks the task
  is current: its plan (**Plan** field, the plan's state, whether the plan
  still lists it) and its decisions (later commits and tasks that rewrote its
  changed files or reversed its ### Decided calls). The runner hands it both as
  context. A task whose work was replaced ends `VERDICT: OVERWRITTEN — <what
  replaced it>`, and the judge stops there.
- [x] **Overwritten moves forward.** The runner writes
  `**Overwritten**: <date> · <reason>` into the task and leaves it in review/.
  `promote` moves it to done/ without running its Tests, and lists it as
  overwritten.
- [x] **A defect is a reopen.** A defect found while correctness is unproven
  becomes a `## Rework (round N)` item (file:line and repro), and the task goes
  through the gate to next/, so `work` fixes it.
- [x] **A task that cannot be worked goes to blocked/.** BLOCKER now means the
  work misses its goal and no bounded pass would fix it. The runner writes the judge's
  reason as a `## Questions` section stamped BLOCKED and moves the task to
  blocked/.
- [x] **An unfinished judge leaves a note.** No verdict (turn cap, CLI error,
  no VERDICT line) keeps the task in review/ with
  `**Repolish**: <date> · <why> · <command>`. After a turn-cap abort, the
  command raises `SPRINTBIAS_AUDIT_MAX_TURNS`. The end summary lists these
  tasks with their command.
- [x] **Tests run in the foreground.** The judge prompt says to run tests in
  the foreground and wait for the result.
- [x] Emit mode routes the same verdicts, `refine.md`, `help/polish.md` and
  `help/promote.md` match, and `bash docs/tests/test-polish-routing.sh`,
  `./sprint.sh validate --commands` and `--docs` pass.

## Signoff (human)

- [ ] Run `./sprint.sh polish` on a stacked plan and read the summary: every
  task ends in done-ready, next/, blocked/, or review/ with a note.

## Notes

- Order of checks: current → judge → route. An overwritten task is never
  graded.
- Overwritten is not a failure. It must never block a plan's sign-off.
- Source: last night's sweep (2026-10-27). #382, #413, #426 and #475 stayed in
  review/ as BLOCKER with their reasons only in logs. #493's judge
  backgrounded `test-chat-folder.sh` and ended its turn waiting.

## References

docs/sprintbias/scripts/polish.sh
docs/sprintbias/ai/refine.md
docs/sprintbias/scripts/promote.sh
docs/sprintbias/help/polish.md

## Completed

**Summary**: polish now checks that a task is still current before judging it, and every verdict leaves the task where it gets acted on: overwritten work goes on to done/, defects go back to next/, decisions go to blocked/, and unfinished judges leave a repolish note.

### Files changed
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/ai/refine.md
docs/sprintbias/help/polish.md
docs/sprintbias/help/promote.md
docs/tests/test-polish-routing.sh
CHANGELOG.md

### Decided
- Decided: a defect found before any code audit is a REOPEN with a Rework item, not a BLOCKER, because work fixes defects and a blocker in review/ held the queue.
- Decided: BLOCKER means the task cannot be worked as written (blocked/ = cannot start, per the finishing rule); the runner writes the judge's reason as the open question and moves it to blocked/, so `chat <id>` picks it up.
- Decided: the currency context is shell-built (the plan's state and member list, plus git log since the **Proof** date on the changed files), and the AI judges from it, because shell checks are cheap and the "was this reversed" call needs reading.
- Decided: promote closes an Overwritten task without its Tests or the breaker, because those tests may cover code that no longer exists.
- Decided: the Repolish command for a turn-cap abort doubles SPRINTBIAS_AUDIT_MAX_TURNS (30 → 60).

**Proof**: 2026-10-28 · bash docs/tests/test-polish-routing.sh · bash docs/tests/test-promote.sh · bash docs/tests/test-finish-rule.sh · bash docs/tests/test-next-action.sh · ./sprint.sh validate --commands · ./sprint.sh validate --docs · pass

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

       **Proof**: 2026-10-28 · <targeted test commands> · pass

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
