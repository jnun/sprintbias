# Task 664: A shell prefix set in a Claude settings file's env still runs inside the run's tool-shell hook

**Feature**: none
**Created**: 2026-11-25
**Docs**: docs/guides/provider-reality.md
**Plan**: none
**From plan**: none
**Depends on**: 639
**Dependents**: none
**Parent**: 639
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

On Claude Code, `work` reaches what a worker leaves running (on macOS, Apple
programs whose environment is hidden) through a shell prefix it sets in the
process environment (`CLAUDE_CODE_SHELL_PREFIX` → `scripts/tool-shell.sh`,
#639). A person who sets that variable in a Claude settings file's `env`
(project, local or user settings) replaces the run's prefix: proved live
2026-11-25, settings `env` wins over the process environment. Their tool
shells then go unrecorded, and a macOS leftover can outlive the run again.

## Done when (automated)

- [ ] With `CLAUDE_CODE_SHELL_PREFIX` set in a project's `.claude/settings.local.json` `env`, a run still records its tool shells' groups and stops their leftovers, and the person's prefix still runs the command (`bash docs/tests/test-work-landing.sh`).

## Signoff (human)

None.

## Notes

- Lead: pass the hook with `--settings '{"env":{"CLAUDE_CODE_SHELL_PREFIX":"…"}}'` in `cli/claude.sh` (command-line settings rank above project and user files; check the current docs), and read the person's own value from the settings files so `tool-shell.sh` still runs it (`SPRINTBIAS_USER_SHELL_PREFIX`).
- KU-34 in `docs/guides/provider-reality.md` records the gap.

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
