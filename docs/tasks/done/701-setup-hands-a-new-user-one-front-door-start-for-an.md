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
**Tests**: docs/tests/test-setup-detection.sh docs/tests/test-start.sh docs/tests/test-profile.sh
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

- [x] On a fresh install into an empty folder (`SB_NEW_PROJECT` true), at a
  terminal with the AI CLI present, setup's last prompt offers
  `./sprint.sh start` (default yes) and execs into it; profile is not offered
  (`bash docs/tests/test-setup-detection.sh`).
- [x] On a fresh install into a folder with code, setup still offers the
  project map (default yes), and the text it prints before handing off names
  `./sprint.sh start "what you want"` as the step after the map (same test).
- [x] With no terminal or no AI CLI, setup prints one `Next:` line that matches
  the case: `start` for an empty folder, `profile` for code (same test).
- [x] Profile's closing message on a project with code names
  `./sprint.sh start "what you want"` as the next step, since setup's text has
  scrolled away under the profile session (`bash docs/tests/test-profile.sh`).
- [x] The summary's "Get started" text and GETSTARTED.md's First run show the
  same order setup takes: empty folder → `start`; code → `profile`, then
  `start` (`bash docs/tests/test-start.sh`, which already reads setup's Get
  started block).
- [x] An update run (`UPDATE_MODE`) still prints no first-run offer or `Next:`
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

## Grounding

**Touching:** setup.sh, GETSTARTED.md, docs/sprintbias/scripts/profile.sh, docs/tests/test-setup-detection.sh, docs/tests/test-start.sh, docs/tests/test-profile.sh, CHANGELOG.md
**Sources:** `DOCUMENTATION.md` (product manual; first-run order), `CONTRIBUTING.md` (repo map: setup.sh and GETSTARTED.md ship), `docs/sprintbias/help/_registry` (command catalog; no command changes here), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain-language copy for GETSTARTED.md and setup's printed text; `CLAUDE.md` → Development rules stay in development files (GETSTARTED.md ships; grep it for maintainer terms)
**Terms:**
- None.
**Conflicts:**
- setup.sh's comments ("It changes the wording of the profile offer at the end", the OPTIONAL block header "start the project map now") describe the old handoff → update them with the new routing.
- profile.sh's NEW PROJECT prompt still helps choose a stack in an empty folder; setup no longer routes there, but `./sprint.sh profile` run by hand still may → keep that branch as is; #702 owns where those choices land.
- Task #749 also edits setup.sh → same-file work runs in sequence; Touching keeps them apart.

## Refine (round 1)

**Sharpened:** Corrected the false claim that `start` writes the map; where a
new project's stack choices are recorded now belongs to #702. Added a profile
closing-message check for code projects, an update-mode check, and a
no-terminal test approach for setup's handoff.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `setup.sh` (OPTIONAL block, ~line 2514): an empty folder (`SB_NEW_PROJECT` true) still gets "Set up your project's environment now?" and execs `./sprint.sh profile`; code gets "Map this project now?" → profile. The no-terminal branch prints one `Next: ./sprint.sh profile` line for both cases.
- `setup.sh` Get started block already opens with `./sprint.sh start` (checked by `test-start.sh` line ~362), but it does not split empty folder vs code.
- `GETSTARTED.md` ## First run lists `learn` and `profile` only; `start` is missing.
- `profile.sh` closing instruction (code mode) says the map is done and names `profile check`; it does not name `./sprint.sh start "what you want"`.
- The handoff decision is inline in setup.sh, outside any extraction sentinel, so no test covers it today. Update mode already prints no offer.

### Remaining work
- Move setup's end-of-install choice into a helper inside a tested sentinel block; empty folder → offer `start` (default yes) and exec it; code → offer the map, naming `./sprint.sh start "what you want"` as the next step.
- No terminal or no AI CLI: one `Next:` line, `start` for an empty folder, `profile` for code; update mode prints nothing.
- Profile's code-mode closing message names `./sprint.sh start "what you want"`.
- Get started text and GETSTARTED.md First run show the same order; cover each in `test-setup-detection.sh`, `test-profile.sh`, `test-start.sh`.

### Questions for the developer
None — task is fully defined.

## Test log


## Completed

**Summary**: setup's last step now opens `start` for an empty folder and the project map (then `start`) for code, through one tested helper; profile, the Get started text and GETSTARTED.md name the same order.

Tests run: `bash docs/tests/test-setup-detection.sh` (202 passed), `bash docs/tests/test-start.sh` (240 passed), `bash docs/tests/test-profile.sh` (150 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`; a non-terminal `./setup.sh` into a fresh empty folder and a folder with code, then an update run of each (one matching `Next:` line on install, none on update, exit 0).

### Decided
- Decided: fixed setup's new-project detection skips the person's own CLAUDE.md and AGENTS.md, and the detection now sits in a tested sentinel block, because a folder holding only CLAUDE.md read as code and was sent to profile's stack questions instead of start, while setup itself writes those two files
- Decided: fixed a folder holding only the person's CLAUDE.md or AGENTS.md read as a project with code and went to profile; setup's new-project detection (now a tested sentinel block) skips those two files, because setup itself writes them and an empty idea must reach start first (polish 2)
- Consequence: an empty-folder install opens the start interview instead of the profile session, was profile ("Set up your project's environment now?"), because the idea comes before the stack.
- Decided: the end-of-install choice lives in `first_run_handoff` inside a `# >>> SprintBias first-run handoff` sentinel block, taking update/new/live as arguments and setting `SB_HANDOFF`, because the test can then run every case without a terminal by stubbing `prompt_yes_no`; the one `exec` line stays outside the helper.
- Decided: the final `exec` sits in an `if`, because a bare `[ -n ] && exec` as setup's last line would exit 1 whenever no handoff is chosen.
- Decided: the Get started block keeps `start` as its first line and adds "Project with code: ./sprint.sh profile maps it first, then ./sprint.sh start", because `test-start.sh` already pins the first line and one added line shows both orders.
- Decided: profile's closing instruction names `./sprint.sh start "what you want"` for a project with code and leaves the NEW PROJECT branch's own next step in place, because #702 owns where a new project's stack choices land.

### Assumptions
- The start interview, opened with no words, reads well as setup's last step at a real terminal (Signoff).

### Edges found
- exit status: setup ending on a false `[ -n "$SB_HANDOFF" ]` test would report failure after a clean install; covered by the `if` form and the smoke run's rc=0.

### Files changed
- setup.sh
- GETSTARTED.md
- docs/sprintbias/scripts/profile.sh
- docs/tests/test-setup-detection.sh
- docs/tests/test-start.sh
- docs/tests/test-profile.sh
- CHANGELOG.md

**Proof**: 2026-12-01 · bash docs/tests/test-setup-detection.sh && bash docs/tests/test-start.sh && bash docs/tests/test-profile.sh · pass

**Breaker**: 14 cases tried · polish



**Polished**: 2026-12-02 · 3 fixed · 0 filed
