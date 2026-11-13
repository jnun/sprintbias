# Task 538: Goal and Decided readers handle numbered goals and dated owner marks

**Feature**: none
**Created**: 2026-11-11
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-history.sh docs/tests/test-loop.sh docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

Plans now write ## Goal as numbered lines (`G1. …`; plans 38 and 39 already do), and the history reader breaks on them: `goal_sentence` in `docs/sprintbias/scripts/history.sh` (~89) cuts at the first ". " before a capital or backtick, so plan 38's record reads just `G1.`.

## Done when (automated)

- [ ] `goal_sentence` in `history.sh` returns the first goal's text without its `G1.` label for a numbered Goal (`plan check` is passive: …), and keeps today's first-sentence result for a prose Goal. Two cases in `bash docs/tests/test-history.sh`.
- [ ] The other Goal readers keep reading a numbered Goal whole: `plan_goal_oneline` in `loop.sh`, `plan_goal_text` in `plan-start.sh`, the Goal excerpt in `chat.sh` (~382) and the Goal copy in `plan-done.sh`. One numbered-Goal case each in `bash docs/tests/test-loop.sh` and `bash docs/tests/test-plan-lifecycle.sh` (plan start and plan done); chat's excerpt is covered by the plan-lifecycle case or a grep in it.
- [ ] `bash docs/tests/run-all.sh` passes.

## Signoff (human)

## Notes


- Serves: G1, G2.
- Plan files predate the owner mark; every reader treats an unmarked line as agent-owned.
- **Touching:** docs/sprintbias/scripts/history.sh, docs/sprintbias/lib.sh, docs/tests/test-history.sh, docs/tests/test-loop.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-done-when.sh, CHANGELOG.md

## References

docs/sprintbias/scripts/history.sh (goal_sentence ~86)
docs/sprintbias/scripts/loop.sh (plan_goal_oneline ~256)
docs/sprintbias/scripts/plan-start.sh (plan_goal_text ~122)
docs/sprintbias/scripts/plan-done.sh (~96)
docs/sprintbias/scripts/chat.sh (~382)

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

       **Proof**: 2026-11-11 · <targeted test commands> · pass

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
