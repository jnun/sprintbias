# Task 519: Bring project docs in step with landed work

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

Landed work changed what project documents describe, or found gaps in
them (a missing term, a moved source). Each item under ## Follow-ups names
the document, what must change, and the task it came from.

## Done when (automated)

- [ ] Every item under ## Follow-ups is resolved: the named document states
      the current facts, or the item is struck with a one-line reason.
- [ ] Project-map items are settled: `./sprint.sh profile check` is clean.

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

       **Proof**: 2026-11-10 · <targeted test commands> · pass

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

<!-- sb:doc-followups -->
## Follow-ups

- [ ] `LEXICON.md` (task 486) — add "passive" (reads files, changes none, calls no AI) and plan "blocked" (the P3 list; task 507 owns the word). (from #505)
- [ ] `docs/sprintbias/help/plan.md`, `DOCUMENTATION.md`, `docs/sprintbias/scripts/promote.sh` — the report's `Plan state: STARTED / LANDED / SIGNED OFF` labels and `sign off a LANDED plan` still use the old state words; task 510 moves them to the folder words (and updates clean.golden with a one-line reason). (from #507)
- [ ] `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` — its Decided says 507 built the budget-stop-reads-paused rule; 510 built it (lib.sh `_sprintbias_budget_stop`). (from #510)
- [ ] `docs/project.md` (project map): when this repo builds its map with `./sprint.sh profile`, it lands at the new path. (from #535)
- [ ] `src/` — still carries the old path until the person runs `./ship.sh`. (from #535)
- [ ] `docs/sprintbias/DOC_STATE.md` — still project state inside the framework folder; #536 moves it. (from #535)
- [ ] `LEXICON.md` (#486) — add "Consequence": a call that changes words, stored names or what a person can do. (from #452)
- [ ] `docs/project.md` — replace the Invariants line with `## Policy` (the refresh nudge now fires on it). (from #540)
- [ ] `DOCUMENTATION.md` — still teaches writing the Proof line by hand; #596 rewords it for the four stages (named in this task's Grounding). (from #584)
- [ ] `DOCUMENTATION.md` — the glossary word **breaker** ("right after it lands") and the BREAK wording follow the new modes in #596, as Notes record. (from #587)
- [ ] `docs/sprintbias/guides/audit.md` — no rule changed. A line saying the plan-mode audit is read-only and runs beside dependents could go under "Before review", for a person to decide. (from #587)
- [ ] `docs/sprintbias/guides/audit.md` — could name the per-task audit as read-only and the break pass as plan-wide by area if the owner wants the policy docs to carry the stage words; today it only says each `Break:` was tried, which stays true. (from #596)
- [ ] `docs/guides/running-tests.md` — the ## Unit Script Contract table could gain a row such as "Terminal: drive a pseudo-terminal only through `docs/tests/lib-pty.sh` (`pty_run`, `pty_tally` before Results)" and a second, "Env: unset inherited `SPRINTBIAS_*` at start". This is a governing doc, so a person makes the change. (from #628)
- [ ] `docs/guides/running-tests.md` — the Unit Script Contract could add two rows that parallel runs now lean on: a script's process checks are scoped to its own pids or a unique mark, and it waits on a condition with a deadline rather than a fixed sleep. It is a rule change in a governing doc, so it is left to a person. (from #632)
- [ ] `docs/project.md` — under ## Known edges, add: a macOS worker leftover that is an Apple binary (`/bin/sleep`, `/bin/bash run-all.sh`) is reached only through the tool-shell group record (#639). Refresh with `./sprint.sh profile`. (from #639)
- [ ] `docs/project.md` — ## Known edges (Signals) names "`test-work-resume.sh`'s Ctrl-C case"; that case is now in `test-work-landing.sh` Test 6. Refresh with `./sprint.sh profile`. (from #656)
