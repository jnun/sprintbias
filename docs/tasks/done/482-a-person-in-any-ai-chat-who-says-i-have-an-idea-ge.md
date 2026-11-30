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
**Touching:** DOCUMENTATION.md, docs/sprintbias/ai/start.md, docs/sprintbias/scripts/start.sh, GETSTARTED.md, docs/tests/test-start.sh, CHANGELOG.md


## Problem

The person this is for may never type `./sprint.sh`. They open the Claude
desktop app or another AI chat in the project and say "I have an idea" or "here
are my notes". The agent there has no cue to run the start flow, so it gives a
one-off answer and nothing is filed. GETSTARTED should show a newcomer that
path before anything else.

## Done when (automated)

- [x] `DOCUMENTATION.md` tells agents, in two lines or fewer near the top of
  "Rules for AI agents", that when a person describes something they want
  built, or hands over files or notes about it, they follow
  `docs/sprintbias/ai/start.md` in the current chat, running the `./sprint.sh`
  steps themselves (`bash docs/tests/test-start.sh` greps the manual).
- [x] `ai/start.md` has a short "already in a chat" section: no nested session.
  The agent runs `import-doc.py` (task 620) on the person's files, writes the
  idea, features and plan with the `./sprint.sh` create commands, and asks
  "Build it now?" itself (task 480). This is the same text `start` emits when no
  AI CLI is installed (task 477) (`test-start.sh`).
- [x] `GETSTARTED.md` opens with a "New to this?" path in a few lines: open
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
- `ai/start.md`, `docs/tests/test-start.sh` and `import-doc.py` came from #477 and #620, both landed in review/ → this task builds on them as they are.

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

## Test log

- 2026-11-28 · re-check: prerequisite #620 was sent back (fix #697); re-run this task's tests once #697 lands

## Completed

**Summary**: An agent already in any AI chat now gets a two-line cue in the manual to run the start flow in place, `ai/start.md` has the "Already in a chat" section that emit-mode `start` points at, and GETSTARTED opens with a "New to this?" path.

Tests run: `bash docs/tests/test-start.sh` (148 passed), `test-manual-lean.sh` (69 passed, manual 3,899 words), `test-start.sh`, `test-no-stale-refs.sh`, `test-help-resolve.sh`, `test-fast.sh`, `test-crew.sh`, `test-finish-rule.sh`, `test-five-steps.sh`, `test-human-test.sh`, `test-person-only.sh`, `test-profile.sh`, `test-proof.sh`, `test-python3-needs.sh`, `test-session-handoff.sh`, `test-setup-detection.sh` (all green); `./sprint.sh validate --commands` and `--docs` clean. The full suite (`run-all.sh`) is left to plan close (`promote plan:36`), so its Done when box stays open.

### Decided

- Decided: the trigger sits as its own two-line paragraph right after the rules' opening line, before rule 1, because that is the first thing an agent reads under "Rules for AI agents" and it fits no numbered rule.
- Decided: the trigger says "running its steps" and leaves the `./sprint.sh` commands to `ai/start.md`, because the two-line limit and the word cap leave no room, and the section names each command.
- Decided: the word budget was paid by tightening rule 3 (one sentence), rule 6 ("The person changes any call with…"), rule 7 (a semicolon), rule 8 (one Touching path in the example, "leave their changes alone", "Use it to keep jobs' data apart") and dropping "the best next step" from the opening line, because each keeps its meaning.
- Decided: the emit prompt and the chat section share one text by pointer: emit mode adds `IN THIS CHAT: … Follow ## Already in a chat in docs/sprintbias/ai/start.md`, and exec mode leaves it out, because emit covers both an agent session and a project with no AI CLI, and a pointer never drifts.
- Decided: the chat section points at ## Files they bring, ## The outline, ## The first plan and step 4 instead of restating them, because the detail already lives there once.
- Decided: GETSTARTED's step 1 says "once SprintBias is installed there (## Install below)", because the path now sits above Install and a newcomer needs to know it comes first.

### Assumptions

- A Claude desktop-app chat opened in an installed project reads `CLAUDE.md`, follows its pointer to the manual, and reaches the trigger (the Signoff (human) check proves it).

### Files changed

- DOCUMENTATION.md
- docs/sprintbias/ai/start.md
- docs/sprintbias/scripts/start.sh
- GETSTARTED.md
- docs/tests/test-start.sh
- CHANGELOG.md

### Rules checked
- Done when 1: the manual trigger is at most two lines near the top of "Rules for AI agents" and covers both describing what they want and handing over notes or files — pass (`DOCUMENTATION.md:59-60`, right after the opening line and before rule 1)
- Done when 1: the trigger points at `ai/start.md` "in this chat", and the `./sprint.sh` steps are named there — pass (`DOCUMENTATION.md:60`; the commands are listed at `docs/sprintbias/ai/start.md:18-20`)
- Done when 2: the "Already in a chat" section says no nested session, uses `import-doc.py`, uses the create commands and asks "Build it now?" itself — pass (`docs/sprintbias/ai/start.md:11-21`)
- Done when 2: the chat section and the prompt `start` prints with no AI CLI share one text — pass (`docs/sprintbias/scripts/start.sh:170-175` adds a pointer to that section; `lib.sh:5601-5604` sends a project with no CLI to emit mode; checked at `docs/tests/test-start.sh:56`)
- Done when 3: GETSTARTED's first section is "New to this?", in a few lines: open Claude in the folder, say what you want, attach or point at files, with `./sprint.sh start` as the terminal route — pass (`GETSTARTED.md:7-15`; the first-section check is at `docs/tests/test-start.sh:283`)
- Done when 4: the full suite is left to plan close, and the box is correctly still open; the word cap holds at 3,899 of 3,900 words — pass (`DOCUMENTATION.md`; `test-manual-lean.sh` passed 69 of 69)
- **Proof** line passes: `test-start.sh` passed 148 of 148 and `test-manual-lean.sh` passed 69 of 69 when re-run now — pass (`docs/tests/test-start.sh`)
- Decided: the trigger stays in the manual and the pointer files are left alone — pass (`src/CLAUDE.md` and `src/AGENTS.md` are not in the diff)
- Decided: the trimmed rules 3, 6, 7 and 8 keep their meaning — pass (`DOCUMENTATION.md:66-67,83-84,92,95-104`; each instruction is still there, only shortened)
- Instruct positively: the trigger and the chat section state the path to take, with no list of prohibitions — pass (`DOCUMENTATION.md:59`, `docs/sprintbias/ai/start.md:13-21`)
- Minimize context cost: the chat section points at existing sections instead of restating them — pass (`docs/sprintbias/ai/start.md:16-21`)
- Dev rules stay out of shipped files: no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" in `GETSTARTED.md` or `ai/start.md` — pass (`GETSTARTED.md`, `docs/sprintbias/ai/start.md`)
- The command surfaces agree: `./sprint.sh validate --commands` reports all 32 commands fully surfaced — pass (`docs/sprintbias/help/_registry`)
- The user-facing change is logged with one CHANGELOG bullet — pass (`CHANGELOG.md:14`)
- The tests check the new behaviour: chat section, emit pointer, trigger position and length, and the GETSTARTED opener — pass (`docs/tests/test-start.sh:56,266-290`)

**Proof**: 2026-11-24 · bash docs/tests/test-start.sh && bash docs/tests/test-manual-lean.sh · pass

**Breaker**: 9 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
