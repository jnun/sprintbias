# Task 724: Bare help at a terminal asks one question: list, search, or walk me through

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: none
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

- [ ] Bare `./sprint.sh help` at a terminal (`SPRINTBIAS_HELP_TTY=1`) opens one screen of 16 lines or fewer. At the top are the main commands, one plain line each, in the order a newcomer uses them: start, chat <id>, work, promote, status. Below them are three numbered choices: 1 list all commands and their use, 2 search for a command (e.g. work, chat), 3 walk me through the whole process. It reads one answer. `bash docs/tests/test-help-resolve.sh` checks that the main-command lines and the three choices appear.
- [ ] Choice 1 prints the full command list (today's `show_help` output) and exits 0; test-help-resolve.sh checks it.
- [ ] Choice 2 asks for a command or plain words and resolves them as `help <words>` does today: one match prints its page, several print the short list, and a miss offers the read-only AI (`help-ask.sh`). test-help-resolve.sh checks a hit (`work`), a plain-word hit (`new idea`) and a miss.
- [ ] Choice 3 runs `./sprint.sh learn` (test-help-resolve.sh checks that the learn demo starts, with `--fast` or a stub so the test stays quick).
- [ ] Enter, end of input, or any other answer exits 0 quietly, with no list dump and no error; test-help-resolve.sh checks Enter and an unknown answer.
- [ ] Off a terminal (`SPRINTBIAS_HELP_TTY=0`, a pipe, an agent, CI), bare help prints the full command list with no menu and no prompt, exactly as today; `help <command>` and `help <plain words>` are unchanged everywhere. The existing test-help-resolve.sh checks still pass.
- [ ] `help` lives in the dispatcher, not the registry: the `help` section of docs/guides/command-matrix.md (today it names the old prompt) and the manual's help line (DOCUMENTATION.md:17) describe the menu; `bash docs/tests/test-commands.sh` and `bash docs/tests/test-positive-language.sh` pass.

## Signoff (human)

- [ ] As a newcomer, type `./sprint.sh help` in a terminal: the main commands and the menu fit on one screen and read clearly at a glance, and each of the three choices lands where its label says.

## Notes

- Consequence: bare `./sprint.sh help` at a terminal opens with the main commands and a three-choice menu instead of printing the full list followed by "What command would you like to understand better?", was list-then-free-text prompt, because a newcomer needs one small choice before a page of commands.
- Decided: the main commands are start, chat <id>, work, promote and status, because they are the main flow (start → chat → work → promote) plus the one look command; use `ship` in place of `promote` once #721 lands.
- Decided: the main-command lines live in one place in the code (a list or a registry tag), so the menu and any later front page read the same set.
- Decided: the menu shows only for a person at a terminal (`help_is_terminal`), because agents and scripts read the plain list and must never hang on a prompt.
- Decided: choice 2 reuses `help_resolve` and its AI offer, because the lookup already handles names, plain words and misses; this task adds an entry point, not a second search.
- Decided: choice 3 runs `learn` as it stands, because it is the existing walkthrough of start → work → review → promote; making learn deeper is separate work.
- Decided: one question, one answer, then exit (no loop back to the menu), because it is simpler and the person can type help again.
- #711 rewrites the help pages and registry wording; keep this task's menu words few and plain, so #711's trim has nothing here to cut. Use the command names as #721/#722 leave them when they have landed.

## References

sprint.sh (show_help, help_resolve, help_is_terminal, help_prompt, the help dispatch near line 769)
docs/sprintbias/scripts/help-ask.sh
docs/sprintbias/scripts/learn.sh
docs/sprintbias/help/_registry
docs/sprintbias/help/learn.md
docs/tests/test-help-resolve.sh
docs/guides/command-matrix.md
DOCUMENTATION.md

## Refine (round 1)

**Sharpened:** Turned the one-line stub into an interactive bare-help screen: the five main commands on top, then a menu (list, search, walk through via learn), shown only at a terminal; off a terminal help stays as it is. Page and registry wording stays with #711.

