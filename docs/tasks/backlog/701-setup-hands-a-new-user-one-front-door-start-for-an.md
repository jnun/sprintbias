# Task 701: Setup hands a new user one front door: start for an empty folder, profile then start for code

**Feature**: none
**Created**: 2026-11-28
**Docs**: GETSTARTED.md
**Plan**: 47
**From plan**: none
**Depends on**: none
**Dependents**: 702
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-setup-detection.sh docs/tests/test-start.sh
**Refined**: 1
**Reworked**: 0

## Problem

A new user who finishes `setup.sh` meets two first steps at once. The summary
says "Type ./sprint.sh start and say what you want", and the very next prompt
(default yes) execs into `./sprint.sh profile` (setup.sh, the "OPTIONAL: start
the project map now" block). For an empty folder, profile asks about stack and
hosting before the person has said what they are building. Setup should hand
off to one front door: `start` for a new project, so the idea interview comes
first and the stack follows from it, and `profile` and then `start` for a
project that has code.

## Done when (automated)

- [ ] On a fresh install into an empty folder (`SB_NEW_PROJECT` true), at a
  terminal with the AI CLI present, setup's last prompt offers
  `./sprint.sh start` (default yes) and execs into it; profile is not offered
  (`bash docs/tests/test-setup-detection.sh`).
- [ ] On a fresh install into a folder with code, setup still offers the
  project map (default yes), and the text it prints before handing off names
  `./sprint.sh start "what you want"` as the step after the map (same test).
- [ ] With no terminal or no AI CLI, setup prints one `Next:` line that matches
  the case: `start` for an empty folder, `profile` for code (same test).
- [ ] Profile's closing message on a project with code names
  `./sprint.sh start "what you want"` as the next step, since setup's text has
  scrolled away under the profile session (`bash docs/tests/test-profile.sh`).
- [ ] The summary's "Get started" text and GETSTARTED.md's First run show the
  same order setup takes: empty folder → `start`; code → `profile`, then
  `start` (`bash docs/tests/test-start.sh`, which already reads setup's Get
  started block).
- [ ] An update run (`UPDATE_MODE`) still prints no first-run offer or `Next:`
  line (`bash docs/tests/test-setup-detection.sh`).

## Signoff (human)

- [ ] Install into a new empty folder: setup goes straight into the start
  interview, with no second front door.
- [ ] Install into a folder with code: setup offers the map, and when profile
  ends it tells you to run `./sprint.sh start "what you want"`.

## Notes

- Decided: an empty folder goes to `start`, because the stack can only be
  chosen once the person has said what they are building. Code goes to
  `profile` first, because the map is real and every agent works better
  knowing it.
- Decided: where a new project's stack choices are recorded is task #702
  (`docs/guides/build.md`, with `docs/project.md` pointing at it). This task
  only routes setup's handoff. #702 runs after it, because both change
  profile's closing message and `test-profile.sh`.
- Decided: the end-of-setup choice (empty folder or code, terminal or not, AI
  CLI or not → the offer or the `Next:` line) is testable without a terminal,
  for example as a helper inside the test's extraction sentinels, because
  `test-setup-detection.sh` tests extracted helpers and never runs setup at a
  tty. The final `exec` stays one line.
- Consequence: an empty-folder install opens the start interview instead of
  the profile session, was profile ("Set up your project's environment
  now?"), because the idea comes before the stack.
- Reported by the person during the plan 46 human test prep (#690).
- Shipped-file rule: GETSTARTED.md ships; keep it free of maintainer terms.

## References

setup.sh
GETSTARTED.md
docs/sprintbias/help/start.md
docs/sprintbias/help/profile.md
docs/sprintbias/scripts/profile.sh
docs/tests/test-setup-detection.sh
docs/tests/test-start.sh
docs/tests/test-profile.sh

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

## Refine (round 1)

**Sharpened:** Corrected the false claim that `start` writes the map; where a
new project's stack choices are recorded now belongs to #702. Added a profile
closing-message check for code projects, an update-mode check, and a
no-terminal test approach for setup's handoff.
