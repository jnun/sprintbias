# Task 724: Bare help at a terminal asks one question: list, search, or walk me through

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 61
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-help-resolve.sh, docs/tests/test-commands.sh, docs/tests/test-positive-language.sh
**Refined**: 1
**Reworked**: 0

## Problem

A newcomer who types `./sprint.sh help` gets about 1,000 words of commands at once, then a free-text prompt. It is a lot to take in before they know what they need. At a terminal, bare help should show the handful of main commands first, then ask what they want as a short multiple-choice question and take them straight there.

## Done when (automated)

- [x] Bare `./sprint.sh help` at a terminal (`SPRINTBIAS_HELP_TTY=1`) opens one screen of 16 lines or fewer. At the top are the main commands, one plain line each, in the order a newcomer uses them: start, chat <id>, work, ship, status. Below them are three numbered choices: 1 list all commands and their use, 2 search for a command (e.g. work, chat), 3 walk me through the whole process. It reads one answer. `bash docs/tests/test-help-resolve.sh` checks that the main-command lines and the three choices appear.
- [x] Choice 1 prints the full command list (today's `show_help` output) and exits 0; test-help-resolve.sh checks it.
- [x] Choice 2 asks for a command or plain words and resolves them as `help <words>` does today: one match prints its page, several print the short list, and a miss offers the read-only AI (`help-ask.sh`). test-help-resolve.sh checks a hit (`work`), a plain-word hit (`new idea`) and a miss.
- [x] Choice 3 runs `./sprint.sh learn` (test-help-resolve.sh checks that the learn demo starts, with `--fast` or a stub so the test stays quick).
- [x] Enter, end of input, or any other answer exits 0 quietly, with no list dump and no error; test-help-resolve.sh checks Enter and an unknown answer.
- [x] Off a terminal (`SPRINTBIAS_HELP_TTY=0`, a pipe, an agent, CI), bare help prints the full command list with no menu and no prompt, exactly as today; `help <command>` and `help <plain words>` are unchanged everywhere. The existing test-help-resolve.sh checks still pass.
- [x] `help` lives in the dispatcher, not the registry: the `help` section of docs/guides/command-matrix.md (today it names the old prompt) and the manual's help line (DOCUMENTATION.md, the `help` lists the commands sentence near the top) describe the menu; `bash docs/tests/test-commands.sh` and `bash docs/tests/test-positive-language.sh` pass.

## Signoff (human)

- [ ] Run `./sprint.sh help` in a real terminal: the menu reads cleanly and each choice lands where it says.

## Notes

- Consequence: bare `./sprint.sh help` at a terminal opens with the main commands and a three-choice menu instead of printing the full list followed by "What command would you like to understand better?", was list-then-free-text prompt, because a newcomer needs one small choice before a page of commands.
- Decided: the main commands are start, chat <id>, work, ship and status, because they are the main flow (start → chat → work → ship) plus the one look command; #721 has landed, so `ship` replaces `promote`.
- Decided: the main-command lines live in one place in the code (a list or a registry tag), so the menu and any later front page read the same set.
- Decided: the menu shows only for a person at a terminal (`help_is_terminal`), because agents and scripts read the plain list and must never hang on a prompt.
- Decided: choice 2 reuses `help_resolve` and its AI offer, because the lookup already handles names, plain words and misses; this task adds an entry point, not a second search.
- Decided: choice 3 runs `learn` as it stands, because it is the existing walkthrough of start → work → review → ship; making learn deeper is separate work.
- Decided: one question, one answer, then exit (no loop back to the menu), because it is simpler and the person can type help again.
- Decided: the menu words stay few and plain, because #711 (done) trimmed the help pages and registry to one line per command; the main-command lines reuse the registry summaries where they read plainly.
- Decided: a new screen `help` test (prompt text, choices) replaces the old `PROMPT` check in test-help-resolve.sh, because the free-text prompt goes away at the menu.

## References

sprint.sh (show_help, help_resolve, help_is_terminal, help_prompt, the `help|--help|-h` dispatch case)
docs/sprintbias/scripts/help-ask.sh
docs/sprintbias/scripts/learn.sh
docs/sprintbias/help/_registry
docs/sprintbias/help/learn.md
docs/tests/test-help-resolve.sh
docs/guides/command-matrix.md
DOCUMENTATION.md

## Grounding

**Touching:** sprint.sh, docs/tests/test-help-resolve.sh, docs/guides/command-matrix.md, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/help/_registry, docs/sprintbias/scripts/learn.sh, docs/sprintbias/scripts/help-ask.sh
**Sources:** `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog; `help` itself lives in the dispatcher), `docs/guides/command-matrix.md` (surfaces cross-check, `help` section), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CLAUDE.md` → ## Guiding principles (minimize context cost, common language, instruct positively) for the menu words; `docs/sprintbias/guides/build.md` → ## Docs in step for the manual and matrix lines.
**Terms:**
- None.
**Conflicts:**
- The task named `promote` as a main command; #721 (done) renamed it to `ship` → the menu lists `ship`.
- The task pointed at DOCUMENTATION.md:17; the help sentence now sits near line 28 → the work edits that sentence by content, not line.
- command-matrix.md's `help` row and test-help-resolve.sh lock the old free-text prompt → both change to the menu in this task.

## Refine (round 1)

**Sharpened:** Turned the one-line stub into an interactive bare-help screen: the five main commands on top, then a menu (list, search, walk through via learn), shown only at a terminal; off a terminal help stays as it is. Page and registry wording stays with #711.

## Questions

**Status: READY**

### Already complete
- `sprint.sh`: `help_resolve` (name → joined words → keyword match; page, list or miss), `help_is_terminal` (with `SPRINTBIAS_HELP_TTY` override) and the AI offer via `help-ask.sh` already exist and are reused by choice 2.
- `learn.sh` already accepts `--fast` for a quick demo run (choice 3's test).
- Off-terminal bare help already prints the full `show_help` list with no prompt.
- None of the menu exists yet: bare help at a terminal still prints the full list, then `help_prompt`'s free-text question.

### Remaining work
- Add the main-command list in one place in `sprint.sh` (start, chat <id>, work, ship, status) and a menu function that shows it plus the three choices, in 16 lines or fewer, and reads one answer.
- Wire choices: 1 → `show_help`; 2 → ask for words, `help_resolve`, AI offer on a non-page result; 3 → `learn`; Enter/EOF/other → exit 0 quietly. Retire `help_prompt`'s old free-text question.
- Update `docs/tests/test-help-resolve.sh`: screen lines and choices, each choice, Enter and an unknown answer, off-terminal unchanged.
- Update the `help` section of `docs/guides/command-matrix.md` and the manual's help sentence; add a `### Changed` bullet to `CHANGELOG.md`.
- Run `bash docs/tests/test-help-resolve.sh`, `bash docs/tests/test-commands.sh`, `bash docs/tests/test-positive-language.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Bare `./sprint.sh help` at a terminal now shows the five main commands and one three-choice question (list, search, walk me through); off a terminal it prints the full list as before.

Tests run: `bash docs/tests/test-help-resolve.sh` (73 passed), `bash docs/tests/test-commands.sh` (every command surfaced), `bash docs/tests/test-positive-language.sh` (32 passed).

### Decided
- Consequence: bare `./sprint.sh help` at a terminal opens with the main commands and a three-choice menu instead of printing the full list followed by "What command would you like to understand better?", was list-then-free-text prompt, because a newcomer needs one small choice before a page of commands.
- Decided: the main commands live in one `HELP_MAIN` array in `sprint.sh` ("usage|line" entries) with plain lines written for the menu, because the registry summaries for `ship` and `chat` carry flag-level detail a newcomer does not need yet.
- Decided: `help_prompt` is replaced by `help_menu`; choice 2 keeps the old prompt's resolve-then-offer-AI path word for word, so search and the AI fallback behave as before.
- Decided: choice 2 and choice 3 exit 0 whatever the lookup or demo found, because the menu is a guide, not a check; `help <words>` keeps its exit 1 on a miss.
- Decided: the menu screen is 11 lines, well under the 16-line limit.

### Tests guard
- `test-help-resolve.sh` Terminal menu: the screen (main-command order, `chat <id>`, three choices, the question, ≤16 lines, no list dump), Enter / end of input / unknown answer exit 0 with nothing more printed, 1 prints the full list, 2 resolves `work`, `new idea`, a miss and a candidate list with the AI offer, 3 starts learn (stubbed).
- `test-help-resolve.sh` Unchanged: off a terminal bare help prints the list with no menu and no prompt.

### Edges found
- input: end of input at the menu and at the search prompt both end quietly with exit 0.

### Assumptions
- The menu reads well in a real terminal (colors, line widths); a person checks look and feel.

### Files changed
- sprint.sh
- docs/tests/test-help-resolve.sh
- docs/guides/command-matrix.md
- DOCUMENTATION.md
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-help-resolve.sh && bash docs/tests/test-commands.sh && bash docs/tests/test-positive-language.sh · pass
