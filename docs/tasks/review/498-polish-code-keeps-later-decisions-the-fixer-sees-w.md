# Task 498: polish --code keeps later decisions: the fixer sees which later tasks changed its files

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
**Tests**: docs/tests/test-audit-code.sh, docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`polish --code` gave its fixer the old task as the spec and told it to apply
best-practice fixes, with no view of later work. On stacked plans it could
"fix" code back toward an old task and revert a better decision made since.
The sweep's currency check also saw only committed history, and this kind of
project often runs with much of its work uncommitted.

## Done when (automated)

- [x] One helper, `sprintbias_currency_block`, lists the task's plan state, the later tasks whose `### Files changed` overlap its own (with up to three `- Decided:` lines each), and commits since it landed; hub files many tasks edit are named once, not as overlap (`bash docs/tests/test-polish-routing.sh`).
- [x] The `polish --code` fixer and emit prompts carry that block and the rule that later decisions win; replaced work changes nothing and is reported overwritten (`bash docs/tests/test-audit-code.sh`).
- [x] The sweep uses the same helper.

## Signoff (human)

## Notes

- Source: chat on 2026-10-28 after the overnight polish sweep.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

## Completed

**Summary**: polish --code and the polish sweep now see which later tasks changed the same files and what they decided, so an audit of old work keeps newer decisions.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/help/polish.md
docs/tests/test-audit-code.sh
CHANGELOG.md

### Decided
- Decided: read later decisions from task files, not git, because task files hold the Decided record and exist whether or not the work is committed.
- Decided: a file 4 or more later tasks touched counts as a hub and is not overlap, because the manual and catalogs churn on every task.
- Decided: overwritten work in `--code` ends PASS with "Overwritten by #N" in the Summary, because the code path's verdict tokens drive its pass loop; the sweep owns the OVERWRITTEN stamp.

**Proof**: 2026-10-28 · bash docs/tests/test-audit-code.sh · bash docs/tests/test-polish-routing.sh · ./sprint.sh validate --docs · pass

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
