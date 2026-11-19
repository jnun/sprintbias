# Task 482: A person in any AI chat who says I have an idea gets the start flow

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 477, 478, 480, 620
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0
**Touching:** DOCUMENTATION.md, docs/sprintbias/ai/start.md, GETSTARTED.md, docs/tests/test-start.sh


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
  The agent runs `import-doc.py` (task 620) on the person's files, writes the
  idea, features and plan with the `./sprint.sh` create commands, and asks
  "Build it now?" itself (task 480). This is the same text `start` emits when no
  AI CLI is installed (task 477) (`test-start.sh`).
- [ ] `GETSTARTED.md` opens with a "New to this?" path in a few lines: open
  Claude in your project folder, tell it what you want, attach or point at
  your files. `./sprint.sh start` is the terminal equivalent (`test-start.sh`).
- [ ] `bash docs/tests/run-all.sh` is green, `docs/tests/test-manual-lean.sh`
  (the manual's 3,900-word cap) among them.

## Signoff (human)

- [ ] In the Claude desktop app, open an installed project, type "I have an idea
  for a booking page", and watch it follow the start flow without being told
  the command.

## Notes

- Decided: the trigger lives in `DOCUMENTATION.md`, not in the user-owned pointer
  files, per the rule that pointers stay pointers.
- Keep the manual addition to a few lines (context cost). The detail lives in
  `ai/start.md`.
- Decided: the two-line trigger is paid for by tightening nearby manual lines,
  so `bash docs/tests/test-manual-lean.sh` stays green under its 3,900-word
  cap, because #477 spends the little headroom left (3,896 words today).
- Decided: Depends on adds 478 and 620, because the "already in a chat" section
  runs `import-doc.py` (#620) the way the intake step (#478) wires it; the
  section points at those steps rather than restating them.
- Decided: `src/CLAUDE.md` and `src/AGENTS.md` stay unchanged (they already send
  every agent to `DOCUMENTATION.md`), because users own those files and the
  pointer stays a pointer.
- Decided: the chat section and the emit-mode prompt share one text (the emit
  prompt points at the section, or both read one block), so the two never drift;
  `test-start.sh` checks the emit output names that section.

## References

DOCUMENTATION.md
GETSTARTED.md
src/CLAUDE.md
src/AGENTS.md
docs/sprintbias/ai/start.md

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual; Rules for AI agents, 3,900-word cap), `CONTRIBUTING.md` (repo map: GETSTARTED.md and `ai/` ship via ship.sh; pointer files edited in `src/`), `docs/guides/running-tests.md` (test ladder), `docs/sprintbias/help/_registry` (the `start` row #477 adds)
**Standards:** `docs/sprintbias/guides/doc-style.md` → manual and guide wording; root `CLAUDE.md` → Guiding principles (minimize context cost, instruct positively) for the two-line trigger
**Terms:**
- **emit** — sprint.sh hands its prompt to the agent already running it.
**Conflicts:**
- The manual sits at 3,896 of 3,900 words and #477 also adds lines → the trigger is paid for by tightening nearby manual lines (see Notes); the cap stays.
- `ai/start.md`, `docs/tests/test-start.sh` and `import-doc.py` do not exist yet → built by #477 and #620; this task waits on them (Depends on).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `DOCUMENTATION.md` "Rules for AI agents" (line 54) has no trigger for a person describing an idea or handing over files.
- `GETSTARTED.md` opens with "What you need" and Install; no "New to this?" path.
- `docs/sprintbias/ai/start.md`, `docs/tests/test-start.sh` and `docs/sprintbias/scripts/import-doc.py` are absent (tasks 477 and 620, both in next/).
- `src/CLAUDE.md` already points every agent at `DOCUMENTATION.md`, so the manual trigger reaches a desktop-app chat with no pointer change.

### Remaining work
- Two-line trigger near the top of "Rules for AI agents", paid for by trimming nearby lines; manual stays under 3,900 words.
- "Already in a chat" section in `ai/start.md` (no nested session; import-doc.py, create commands, "Build it now?"), the same text the emit-mode `start` prints.
- "New to this?" opener in `GETSTARTED.md` naming `./sprint.sh start` as the terminal route.
- Assertions in `test-start.sh` for all three; `bash docs/tests/run-all.sh` green; a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.
