# Task 482: A person in any AI chat who says I have an idea gets the start flow

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 477, 480
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0


## Problem

The person this is for may never type `./sprint.sh`. They open the Claude
desktop app or another AI chat in the project and say "I have an idea" or "here
are my notes". The agent there has no cue to run the start flow, so it gives a
one-off answer and nothing is filed. GETSTARTED should show a newcomer that
path before anything else.

## Done when (automated)

- [ ] `DOCUMENTATION.md` tells agents, in two lines or fewer near the top of
  "Rules for AI agents", that when a person describes something they want
  built, or hands over files or notes about it, they follow
  `docs/sprintbias/ai/start.md` in the current chat, running the `./sprint.sh`
  steps themselves (`bash docs/tests/test-start.sh` greps the manual).
- [ ] `ai/start.md` has a short "already in a chat" section: no nested session.
  The agent runs `import-doc.py` (task 478) on the person's files, writes the
  idea, features and plan with the `./sprint.sh` create commands, and asks
  "Build it now?" itself (task 480). This is the same text `start` emits when no
  AI CLI is installed (task 477) (`test-start.sh`).
- [ ] `GETSTARTED.md` opens with a "New to this?" path in a few lines: open
  Claude in your project folder, tell it what you want, attach or point at
  your files. `./sprint.sh start` is the terminal equivalent (`test-start.sh`).
- [ ] `bash docs/tests/run-all.sh` is green.

## Signoff (human)

- [ ] In the Claude desktop app, open an installed project, type "I have an idea
  for a booking page", and watch it follow the start flow without being told
  the command.

## Notes

- Decided: the trigger lives in `DOCUMENTATION.md`, not in the user-owned pointer
  files, per the rule that pointers stay pointers.
- Keep the manual addition to a few lines (context cost). The detail lives in
  `ai/start.md`.

## References

DOCUMENTATION.md
GETSTARTED.md
src/CLAUDE.md
src/AGENTS.md
docs/sprintbias/ai/start.md

## Plan Think

- Verdict: KEEP. The manual has no idea trigger: "Rules for AI agents"
  (`DOCUMENTATION.md:60-110`) starts from `status` when no work is named, and
  `GETSTARTED.md:1-30` opens with install steps for a terminal user.
- Platform Architect: the in-chat path and emit mode are the same thing
  (`docs/sprintbias/lib.sh:4066-4068` prints the prompt for the surrounding
  agent), so the "already in a chat" section is one text serving both. Added
  480 to Depends on, since that section names the build question 480 defines.
  Dropped the `git diff --quiet src/CLAUDE.md src/AGENTS.md` check: it fails on
  any unrelated edit to those files in a dirty tree, and this task never
  touches them; the Notes' pointers-stay-pointers call already covers it.
- Experience Officer: this is the zero-command path, likely the most used one
  for this audience, so GETSTARTED leads with it.
- Tension and resolution: discoverability versus manual context cost. Capped at
  two lines in the manual; the detail lives in `ai/start.md`.
- Lens: context cost (two-line cap) and antifragility (no test that breaks on
  unrelated edits).

