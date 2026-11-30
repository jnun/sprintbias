# Task 707: Retire the shell command; keep the AI status line

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: 710
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-shell.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-setup-guard.sh
**Refined**: 0
**Reworked**: 0

## Problem

`shell` ships ~1,340 lines that install a personal zsh/bash prompt, a tmux bar and edits to the user's AI settings files. That is not project management and it edits files the user owns. Only the AI status line (context %, which serves the half-context handoff) and its reply-done hook tie to the product. setup.sh offers that line, but through `shell.sh install --statusline` (setup.sh:1048-1059, :2174-2185), and shell_ai.py is the code that writes it into the Claude Code and Grok settings files.

## Done when (automated)

- [x] scripts/shell.sh, shell/prompt.bash, shell/prompt.zsh, shell/tmux.conf and help/shell.md are deleted and listed in setup.sh's RETIRED_FRAMEWORK_FILES; shell/statusline.sh, shell/reply-done.sh and scripts/shell_ai.py stay
- [x] setup.sh adds the status line and reply-done hook by calling shell_ai.py directly (one `install` mode that copies statusline.sh and reply-done.sh to `~/.config/sprintbias/shell`, then runs the Claude and Grok steps shell.sh ran: keep the user's own line, back up before the first change, Grok's own hook file only when `~/.claude/settings.json` will not carry ours); `sb_statusline_offerable` checks for shell_ai.py instead of shell.sh, proven in `bash docs/tests/test-shell.sh`
- [x] A setup.sh re-run on a machine that has the line refreshes the copied statusline.sh and reply-done.sh, so a framework update reaches them (shell.sh's `install` did this before), proven in `bash docs/tests/test-shell.sh`
- [x] No shipped file or provider guide names `./sprint.sh shell` (the task-creation.md Signoff example, setup.sh's skip messages, provider-reality KK-48), proven by `grep -rn "sprint.sh shell" setup.sh sprint.sh DOCUMENTATION.md GETSTARTED.md docs/sprintbias docs/guides` printing nothing and `bash docs/tests/test-no-stale-refs.sh`
- [x] The `shell` registry row, dispatch and manual lines are gone and `shell` moves to command-matrix.md's **Retired names**; `./sprint.sh shell` prints `shell is retired: use ./setup.sh (it offers the AI status line)` on one line and exits 1, checked in `bash docs/tests/test-command-matrix-smoke.sh`'s retired list
- [x] The status line is documented once in DOCUMENTATION.md: what it shows, that setup.sh offers it, and how to take it back (the `.sprintbias-bak` backup shell_ai.py writes)
- [x] `bash docs/tests/test-shell.sh` drops its shell.sh and prompt checks and covers shell_ai.py's install, re-run (one line, one hook) and remove paths on sandbox settings files, keeping the docs/project.md Known edges cases (#395); the named Tests and `./sprint.sh validate --commands` pass

## Signoff (human)

- [ ] On a real machine, run `./setup.sh` into a fresh project, accept the status line, and see the context % in a Claude Code window.

## Notes

Audit: scripts auditor item 1, help auditor item 7. setup.sh:1042-1059 and :2174 hold the install hooks. 

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Consequence: `./sprint.sh shell` is gone and setup.sh is the one place that offers the AI status line, was `shell install/remove` with zsh, bash, tmux and status-line choices, because only the status line serves project work.
- Decided: shell_ai.py stays, because it is the status-line installer setup.sh needs (shell_ai.py:1-19), and setup.sh:1055 reaches it today through shell.sh.
- Decided: removal is the backup restore, not a command, because shell_ai.py already backs up before its first change and a remove command for one line costs a registry row on every run.
- Decided: the setup steps shell.sh ran around shell_ai.py (copy the two files, per-tool plan, Grok hook-file choice) move into one shell_ai.py `install` mode with setup.sh's keep-their-line answer, because setup.sh stays a thin caller and the logic keeps one home next to the per-tool modes it calls.
- Decided: the claude-remove and grok-remove modes stay in shell_ai.py, because they carry the exact take-back (put back the backup only when nothing changed since) and test-shell.sh proves it; the manual points at the backup for people.
- Decided: replacing the person's own status line is out of scope, because setup.sh's `--yes` path already keeps it and the manual says how to swap by hand (edit the settings file).

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).
- `docs/sprintbias/scripts/shell.sh:205-300` — the AI status-line steps that move into shell_ai.py
- `docs/sprintbias/scripts/shell_ai.py:1-19, 331-352` — the modes setup.sh will call
- `setup.sh:1042-1060, 2171-2234` — offer, install and update hooks
- `sprint.sh:680-682, 834, 842-845` — shell dispatch and the retired-command lines
- `docs/sprintbias/ai/task-creation.md:271, 280` — Signoff example that names `shell install --statusline`
- `docs/guides/provider-reality.md` KK-48 — names the shell command as the install path

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surface cross-check and Retired names), `DOCUMENTATION.md` (manual), `docs/guides/provider-reality.md` (KK-48 status line), `CONTRIBUTING.md` (what ships; setup.sh retires files), `docs/guides/running-tests.md` (test ladder).
**Standards:** `docs/guides/command-matrix.md` → retirement rule (a retired name moves to **Retired names**); `sprint.sh:842-845` → retired-command line form `<cmd> is retired: use <replacement>`, exit 1; `docs/sprintbias/guides/doc-style.md` for the manual paragraph.
**Terms:**
- None.
**Conflicts:**
- provider-reality.md KK-48 and task-creation.md name `./sprint.sh shell install --statusline`, which this task retires → update both in the same change to name setup.sh (Done when line 4).
- setup.sh's comments and skip messages (setup.sh:1047, :1059, :2174-2179, :2193, :2231) tell people to run the shell command → they say re-run `./setup.sh` instead.
- docs/project.md Known edges name `test-shell.sh` for status-line cases → the file keeps its name and those cases, so the map stays right.
**Touching:** docs/sprintbias/scripts/shell_ai.py, docs/sprintbias/scripts/shell.sh, docs/sprintbias/shell/*, docs/sprintbias/help/shell.md, docs/sprintbias/help/_registry, sprint.sh, setup.sh, DOCUMENTATION.md, docs/sprintbias/ai/task-creation.md, docs/guides/provider-reality.md, docs/guides/command-matrix.md, docs/project.md, docs/tests/test-shell.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/user-testing.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `scripts/shell_ai.py` already holds every per-tool mode (claude-/grok- other, has, install, remove, grok-hook, grok-compat-off) with the `.sprintbias-bak` backup (shell_ai.py:16, 60-62).
- setup.sh already offers the line on fresh install and update (setup.sh:2182-2234), but through `shell.sh install --statusline --yes` (setup.sh:1055) and gates on shell.sh (setup.sh:1051).
- `sprint.sh` already has the retired-command pattern (sprint.sh:842-845) and test-command-matrix-smoke.sh its retired list (line 340).
- Nothing of the retirement itself is done: shell.sh, prompt.*, tmux.conf, help/shell.md, the registry row (_registry:58), dispatch (sprint.sh:680, 834) and manual line (DOCUMENTATION.md:300) are all live.

### Remaining work
- Move shell.sh's AI steps (file copy to `~/.config/sprintbias/shell`, per-tool plan, Grok hook choice) into one shell_ai.py `install` mode; point setup.sh's install/offerable/refresh at it.
- Delete the five files, add them to RETIRED_FRAMEWORK_FILES, drop the registry row, dispatch and manual line; add the `shell` retired line and its smoke-test pair; move `shell` to Retired names.
- One DOCUMENTATION.md paragraph on the status line and taking it back.
- Reword task-creation.md's Signoff example, provider-reality KK-48 and setup.sh's messages.
- Rewrite test-shell.sh around shell_ai.py; run the named Tests and `./sprint.sh validate --commands`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh shell` and its prompt, tmux and help files are gone; setup.sh adds and refreshes the AI status line by calling shell_ai.py's new `install` and `refresh` modes directly, and the manual documents the line once.

Tests run: `bash docs/tests/test-shell.sh` (80 passed), `bash docs/tests/test-no-stale-refs.sh` (26 passed), `bash docs/tests/test-command-matrix-smoke.sh` (134 passed), `bash docs/tests/test-setup-guard.sh` (47 passed), `./sprint.sh validate --commands --docs` (26 commands, all surfaced), and the Done-when grep (prints nothing).

### Decided
- Consequence: `./sprint.sh shell` is gone and setup.sh is the one place that offers the AI status line, was `shell install/remove` with zsh, bash, tmux and status-line choices, because only the status line serves project work.
- Decided: shell_ai.py gets `install SRC` and `refresh SRC` and works out DEST, `~/.claude` and `~/.grok` itself from the same env vars shell.sh read (`XDG_CONFIG_HOME`, `CLAUDE_CONFIG_DIR`, `GROK_HOME`), because setup.sh stays a two-line caller.
- Decided: setup.sh refreshes the scripts on every run where the line is on, with or without a terminal, because the copies are ours alone and no user file changes.
- Decided: setup.sh gates offer and refresh on the installed shell_ai.py carrying the `"install":` / `"refresh":` modes, because setup.sh installs from `src/`, and an older mirror without them must skip quietly, as the `--statusline` grep did for shell.sh.
- Decided: a re-run of `install` backs up a settings file only before its first change (no line of ours in it yet), because the second shell.sh install backed up our own created Grok config, leaving a stale `.sprintbias-bak` after remove.
- Decided: the Grok block's comment now reads "Delete this block to take it out", because the remove command it named is retired.
- Decided: the `--replace` path in grok-install and the saved-line restore in claude-remove stay, because a machine that replaced its line through the old shell command still takes it back exactly with them.
- Decided: the retired-name grep in test-no-stale-refs.sh skips `CHANGELOG.md` and `docs/history/`, because they record what shipped then.

### Assumptions
- A real Claude Code session reads the `statusLine` command setup.sh writes the same way it read shell.sh's (the JSON written is the same bytes: same function, same DEST).

### Edges found
- re-run: a second `shell_ai.py` install backed up a config file we had created, so remove left a `.sprintbias-bak` holding our block; fixed and checked ("re-run: no backup of our own created files").
- upgrade: a prompt block an earlier `shell install` put in `~/.zshrc`, `~/.bashrc` or `~/.tmux.conf` keeps loading from `~/.config/sprintbias/shell/`; setup.sh leaves it as the user's file, and the changelog says how to delete it.

### Files changed
- docs/sprintbias/scripts/shell_ai.py
- docs/sprintbias/scripts/shell.sh
- docs/sprintbias/shell/prompt.bash
- docs/sprintbias/shell/prompt.zsh
- docs/sprintbias/shell/tmux.conf
- docs/sprintbias/shell/statusline.sh
- docs/sprintbias/shell/reply-done.sh
- docs/sprintbias/help/shell.md
- docs/sprintbias/help/_registry
- docs/sprintbias/ai/task-creation.md
- sprint.sh
- setup.sh
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/project.md
- docs/tests/test-shell.sh
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-command-matrix-smoke.sh
- docs/tests/user-testing.md
- CHANGELOG.md

### Overlap
- #705 also touches setup.sh and test-no-stale-refs.sh; this task changed only the status-line functions, the retired-files list and the optional status-line section of setup.sh, and added one check plus the shell names to the retired-files loop in test-no-stale-refs.sh.
- `docs/features/portable-shell-setup.md` still describes the retired command as built; it is a feature record (not shipped, not policed), left as written.

**Proof**: 2026-11-29 · bash docs/tests/test-shell.sh && bash docs/tests/test-no-stale-refs.sh && bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-setup-guard.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
