# Task 709: Fewer commands: drop status --edges, the chat menu and the chat-sprint overlap

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: 710, 719
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-chat.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-help-resolve.sh, docs/tests/test-edge-cases.sh, docs/tests/test-manual-lean.sh, docs/tests/test-python3-needs.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/edges.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/user-testing.md, docs/project.md, CHANGELOG.md, docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/chat-menu.sh, docs/sprintbias/scripts/chat-sprint.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/sprintbias/lib.sh, docs/sprintbias/help/chat.md, docs/sprintbias/help/status.md, docs/sprintbias/help/promote.md, docs/sprintbias/help/_registry, sprint.sh, setup.sh, DOCUMENTATION.md, GETSTARTED.md, docs/guides/command-matrix.md, docs/tests/test-chat.sh, docs/tests/test-edge-cases.sh, docs/tests/test-manual-lean.sh, docs/tests/test-python3-needs.sh

## Problem

`status --edges` (sprint.sh:368-370, edges.sh) scores the framework's own edge cases, not the user's project. Bare `chat` on a terminal opens chat-menu.sh (chat.sh:136-150), and hidden `chat newtask` / `chat newplan` branches (chat.sh:171, :192) repeat `newtask` and `newplan`, so chat behaves unlike its registry row. chat-sprint.sh repeats chat-folder.sh's next/blocked sweep, preflight and prompt.

## Done when (automated)

- [x] edges.sh and the `status --edges` scorecard are deleted; the **Breaker**: line work writes stays; `./sprint.sh status --edges` prints `status --edges is retired: use ./sprint.sh status` on one line with exit 1 (`bash docs/tests/test-edge-cases.sh`, Test 9 rewritten to prove the retired line and the Breaker line)
- [x] chat-menu.sh and the `chat newtask` / `chat newplan` branches are deleted; `chat newtask` and `chat newplan` print `chat newtask is retired: use ./sprint.sh newtask` (newplan likewise) on one line with exit 1; bare `chat` runs the sprint walk on a terminal and in a pipe alike, and `bash docs/tests/test-chat.sh` proves both (terminal via script(1), skipped without it, as the suite already does)
- [x] chat-sprint.sh's structural preflight (dangling and one-way edges, stage violations, blocked-limbo, stale markers, open questions, orphaned parents, cycles, frontier) and its prompt fold into chat-folder.sh; bare `chat` and `chat sprint` both run chat-folder's next/ sweep with that preflight first, and `bash docs/tests/test-chat.sh` proves it with the stub CLI (a dangling Depends on in next/ shows in the output; empty next/ exits 0 naming `./sprint.sh plan`)
- [x] The registry row, help/chat.md, help/status.md, DOCUMENTATION.md, GETSTARTED.md, docs/guides/command-matrix.md and the script header comments (chat-bugs.sh, chat-folder.sh, lib.sh) no longer name edges.sh, `status --edges`, chat-menu, chat-sprint or `chat newtask/newplan`; `./sprint.sh validate --commands` passes, and `bash docs/tests/test-manual-lean.sh` and `bash docs/tests/test-python3-needs.sh` pass with their `status --edges` checks removed
- [x] edges.sh, chat-menu.sh and chat-sprint.sh are in setup.sh's RETIRED_FRAMEWORK_FILES; `bash docs/tests/test-command-matrix-smoke.sh` and `bash docs/tests/test-help-resolve.sh` pass

## Signoff (human)

- In a real terminal, run bare `./sprint.sh chat` on a board with a queued sprint: it opens straight on the sprint walk (no menu) and the first finding reads clearly.

## Notes

Audit: help auditor items 10, 15, 16; scripts auditor items 4, 6, 7, 8. Keep crew (owner values it). config SERVERS (config:138) goes with agents.

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: the agents retirement is split out as #717 and the config/model/fast merge as #718, because the four retirements together do not fit one worker session; this task keeps edges and the chat overlap.
- Decided: bare `chat` and `chat sprint` both run chat-folder.sh over next/ with the folded structural preflight first, because the registry row says bare `chat` walks sprint health and the Done when names `chat sprint` as the next/ sweep; one path serves both.
- Decided: `chat newtask`, `chat newplan` and `status --edges` print a one-line retired message with exit 1 for one release, because a person or script that used them learns the replacement instead of hitting a task-id error.
- Decided: test-edge-cases.sh Test 9 keeps its breaker-cap and Breaker-line checks and swaps the scorecard checks for the retired line, because the Breaker line stays.
- Decided: docs/project.md's Known edges line naming edges.sh (#544) stays as history of a past break; the worker may trim it to drop the file name.
- Consequence: `status --edges`, the bare-`chat` menu and `chat newtask` / `chat newplan` are gone, was a framework scorecard and a second way to create work, because `newtask` and `newplan` already create work and chat then does one thing.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).
- `sprint.sh:367-371` (cmd_status --edges dispatch)
- `docs/sprintbias/scripts/chat.sh:125-212` (bare chat menu, sprint, newtask, newplan branches)
- `docs/sprintbias/scripts/chat-sprint.sh` (preflight + prompt to fold), `docs/sprintbias/scripts/chat-folder.sh`
- `setup.sh:1747` (RETIRED_FRAMEWORK_FILES)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surfaces cross-check), `DOCUMENTATION.md` (product manual), `CONTRIBUTING.md` (change steps: keep surfaces in step, log in CHANGELOG.md), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CONTRIBUTING.md` → Making a change step 3 (a retired command updates registry, help, manual and command matrix together); `setup.sh` RETIRED_FRAMEWORK_FILES (the existing pattern for removing shipped files on update)
**Terms:**
- **sprint** — the tasks in `next/`, ready to build now.
**Conflicts:**
- The registry row says bare `chat` walks sprint health; Done when names `chat sprint` as chat-folder's next/ sweep → both run the same next/ sweep with the structural preflight (Decided in Notes).
- test-edge-cases.sh, test-manual-lean.sh and test-python3-needs.sh assert `status --edges` exists → they change in this task and join **Tests**.
- DOCUMENTATION.md:432 and GETSTARTED.md:22 list `status --edges` among python3 needs; `agents` there belongs to #717 → this task drops only `status --edges` from those lines.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- edges.sh (184 lines) and the `status --edges` dispatch at sprint.sh:370 are live.
- chat.sh:136-150 opens chat-menu.sh on a terminal; :171 and :192 hold the newtask/newplan branches.
- chat-sprint.sh (456 lines) runs its own preflight and prompt apart from chat-folder.sh.
- setup.sh RETIRED_FRAMEWORK_FILES does not list edges.sh, chat-menu.sh or chat-sprint.sh.

### Remaining work
- Delete edges.sh and the --edges dispatch; add the retired one-liner; rewrite test-edge-cases.sh Test 9's scorecard checks.
- Delete chat-menu.sh and the newtask/newplan branches (retired one-liners); route bare `chat` and `chat sprint` to chat-folder.sh next with the folded preflight.
- Fold chat-sprint.sh's preflight and prompt into chat-folder.sh; delete chat-sprint.sh; extend test-chat.sh with stub-CLI proofs (pipe, terminal, dangling edge, empty next/).
- Update registry, help/chat.md, help/status.md, help/promote.md:128, DOCUMENTATION.md, GETSTARTED.md, command-matrix.md, header comments, test-manual-lean.sh and test-python3-needs.sh; add the three files to RETIRED_FRAMEWORK_FILES; one CHANGELOG.md bullet under ## Unreleased.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Bare `chat` and `chat sprint` now run chat-folder.sh's next/ sweep with chat-sprint's structural preflight folded in first; edges.sh, chat-menu.sh and chat-sprint.sh are deleted (and retired in setup.sh), and `status --edges`, `chat newtask` and `chat newplan` print a one-line retired message with exit 1.

Tests run: `bash docs/tests/test-chat.sh` (302/0), `bash docs/tests/test-edge-cases.sh` (258/0), `bash docs/tests/test-command-matrix-smoke.sh` (141/0), `bash docs/tests/test-help-resolve.sh` (52/0), `bash docs/tests/test-python3-needs.sh` (9/0), `./sprint.sh validate --commands` (pass). `bash docs/tests/test-manual-lean.sh`: 62/4; its `status --edges` check is removed, and the four failures belong to other in-flight work (see below).

### Decided

- Consequence: `status --edges`, the bare-`chat` menu and `chat newtask` / `chat newplan` are gone, was a framework scorecard and a second way to create work, because `newtask` and `newplan` already create work and chat then does one thing.
- Decided: with findings, exec mode runs one walk conversation over them (the folded chat-sprint prompt, strong CHAT model), then the card sweep over what is still in next/; a clean board goes straight to the cards, because the Done when asks for the preflight first and then chat-folder's sweep, and a clean board costs no tokens.
- Decided: emit mode adds the findings and the walk rules to the sweep prompt ("walk them before the cards"), because the agent is the model there and one prompt carries both.
- Decided: the preflight reuses lib's `sprintbias_reverse_edge_value` instead of a copied Dependents←Blocks reader, because lib already holds the one reader.
- Decided: the walk session's name is `sprint-walk`, because the chat-sprint script is gone.
- Decided: the retired lines go to stderr with exit 1, like the other retired commands.
- Decided: docs/project.md's #544 Known edges line keeps the case and drops the edges.sh name, as the Notes allowed.
- Decided: docs/tests/user-testing.md drops its `status --edges` line, because the command is gone.

### Assumptions

- On a real terminal the walk conversation opens before the cards and reads clearly (Signoff (human)); the stub-CLI terminal test proves the preflight prints first with no menu.

### Edges found

- empty folder: bare `chat` with an empty next/ exits 0 and names `./sprint.sh plan` (tested).
- pipe: off a terminal the card sweep reads no key and ends as [q] after the first card's verdict call (pre-existing `chat next` behavior; a pipe now spends one verdict call that chat-sprint did not).

### Overlap

- setup.sh RETIRED_FRAMEWORK_FILES, docs/guides/command-matrix.md's retired-names sentence and the CHANGELOG are shared with #717/#718; only my lines were added.
- test-manual-lean.sh fails 4 checks that are not this task's: `help/fast.md` is deleted (#718's config merge) and DOCUMENTATION.md is 4031 words (> 3900) from other in-flight edits; this task's manual edits cut words.

### Doc follow-ups

- `docs/guides/field-trial.md` — its catch-rate metric reads `./sprint.sh status --edges` (lines 14, 18, 69, 79, 92, 107, 111, 147); the field trial needs a new way to count caught vs escaped defects (Breaker lines vs **Fixes** tasks), or that metric drops. That is a call about the trial's measures, so it is left to the maintainer.

### Files changed

- sprint.sh
- setup.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/chat-bugs.sh
- docs/sprintbias/scripts/edges.sh (deleted)
- docs/sprintbias/scripts/chat-menu.sh (deleted)
- docs/sprintbias/scripts/chat-sprint.sh (deleted)
- docs/sprintbias/lib.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/status.md
- docs/sprintbias/help/promote.md
- DOCUMENTATION.md
- GETSTARTED.md
- docs/guides/command-matrix.md
- docs/project.md
- docs/tests/test-chat.sh
- docs/tests/test-edge-cases.sh
- docs/tests/test-manual-lean.sh
- docs/tests/test-python3-needs.sh
- docs/tests/test-command-matrix-smoke.sh
- docs/tests/user-testing.md
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-chat.sh && bash docs/tests/test-edge-cases.sh && bash docs/tests/test-python3-needs.sh && bash docs/tests/test-help-resolve.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
