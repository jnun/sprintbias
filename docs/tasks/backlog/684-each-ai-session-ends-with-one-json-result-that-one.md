# Task 684: Each AI session ends with one JSON result that one reader parses, replacing the regex readers

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683
**Dependents**: 685
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

The harness reads what an AI session decided with about 89 regex matches
over free text: `### Rules checked` lines, `Status: READY|BLOCKED|COMPLETE`
stamps, breaker reports (`cases:`, `fixed:`, `defect …`) and verdicts
(`sprintbias_rules_checked`, `sprintbias_parse_verdict` in lib.sh). Each format
is a rule the AI can drift from and a parser that can break, and each has its
own tests. Asking for one small JSON object at the end of a session, and
reading it in one place, plays to what models do reliably.

## Done when (automated)

- [ ] Every AI step that returns a decision (gate, worker landing, breaker,
  audit, polish) ends its session with one fenced JSON result in a single
  documented shape, and one reader in lib.sh parses it
  (`bash docs/tests/test-policy.sh`, a new case per step with stub output).
- [ ] A missing or malformed result reads as "no verdict", the same way for
  every step: the step reports skipped, never pass (`bash docs/tests/test-work-landing.sh`).
- [ ] The regex readers it replaces are deleted, and the shell that read AI
  text shrinks by at least half; the before and after counts are recorded
  under ## Completed (`grep -c` command recorded there).
- [ ] The files people read keep their Markdown (`## Completed`, `### Decided`):
  the JSON result is how the shell reads the outcome, not a new format for
  people (`bash docs/tests/test-work-pipeline.sh`).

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

- Decided: the JSON is the last fenced block of the session's final message,
  because both CLIs return the final text and the stream already carries it.
- Decided: the shape is one object per step with `verdict` plus step fields,
  documented once in `docs/sprintbias/guides/build.md`.
- Pairs with #524 (retire align, newtest, deps, split): fewer commands,
  fewer readers.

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
     That line means the task has landed: its tests passed and the tasks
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
