# Task 730: The fallback CLI profile drops the chat system prompt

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
**Tests**: docs/tests/test-default-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

When `SPRINTBIAS_CLI` names a CLI with no profile, `docs/sprintbias/cli/default.sh` drops `--append-system-prompt` without a word. Every interactive session (`chat <id>`, `chat plan`, `newidea`, `newfeature`, `start`) then hands that CLI only its one-line opening turn ("Read the task file at …"), so the agent runs with none of the modes, rules or files to write. Found while building #712.

## Done when (automated)

- [ ] With an unprofiled CLI, the system prompt reaches the run: the profile sends it ahead of the `-p` turn (or prints the one-line dropped-capability warning when it cannot); `bash docs/tests/test-default-profile.sh` (new) proves it with a stub CLI that logs its arguments
- [ ] Stub CLIs in the suite that read only the opening turn still pass: `bash docs/tests/test-chat.sh`

## Signoff (human)

## Notes

- Decided: filed rather than fixed in #712, because many suite stubs read the argument list the fallback profile passes today, and the change needs its own test pass.

## References

- `docs/sprintbias/cli/default.sh` (the `--append-system-prompt` case)
- `docs/sprintbias/scripts/chat.sh` (`sprintbias_run_interactive --append-system-prompt`)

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
