# Task 733: setup.sh tells a past shell-prompt user their frozen prompt files are theirs now, and how to drop them

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: 48
**Depends on**: none
**Held**: fix #735
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-shell.sh
**Refined**: 2
**Size**: small
**Reworked**: 0

## Problem

#707 retired `shell`. A machine that ran `shell install` keeps prompt.zsh, prompt.bash and tmux.conf in ~/.config/sprintbias/shell, and its rc files may source them. setup.sh now refreshes only statusline.sh and reply-done.sh there, so the prompt files stay as they were, never updated, and no command removes them any more. An upgrade test from 0.0.157 to 0.0.160 on 2026-11-29 confirmed the files are kept (nothing breaks) and orphaned.
## Done when (automated)

- [x] On the run where setup.sh's retired-files loop removes `docs/sprintbias/shell/prompt.zsh`, `prompt.bash` or `tmux.conf` from the project, and `${XDG_CONFIG_HOME:-~/.config}/sprintbias/shell` holds prompt.zsh, prompt.bash or tmux.conf, setup.sh prints one line saying those files are yours to keep, and to drop them you delete the `# >>> sprintbias shell >>>` block in each rc file that has one, then delete those files. The line names only the rc files that actually hold the block, checked by grep in `${ZDOTDIR:-~}/.zshrc`, `~/.bashrc`, `~/.bash_profile`, `~/.bash_login`, `~/.profile`, `~/.tmux.conf` and `${XDG_CONFIG_HOME:-~/.config}/tmux/tmux.conf`. Proven in `bash docs/tests/test-shell.sh` with the glue helper and a fake HOME.
- [x] After setup.sh runs, the prompt files and every rc file are byte-identical to before. Proven in `bash docs/tests/test-shell.sh` (cmp before and after).
- [x] No new output when the HOME has no prompt files, when it has only statusline.sh and reply-done.sh, or on a later run once the project's prompt files are already gone. Proven in `bash docs/tests/test-shell.sh`.

## Signoff (human)

- [ ] On a machine that ran `shell install` under 0.0.157, upgrade a project, then judge whether the line reads clearly and is enough to drop the prompt.

## Notes

- Decided: the line prints only on the run that retires the project's framework prompt files, because that run is the moment of change, it needs no new state, and someone who keeps the files is not reminded on every run. A project already past 0.0.160 never sees it; the #707 CHANGELOG line covers those.
- Decided: setup.sh reads rc files with grep and names only the ones holding our block, because a line that names the exact files beats a generic list, and reading changes nothing.
- Decided: the line prints with or without a terminal, and with `--yes`, because it only informs and asks nothing.
- Decided: no manual paragraph, because the CHANGELOG line for #707 already covers the upgrade and this note is for the few machines that have the files.
- Decided: the rc list adds `~/.bash_login` and `~/.profile`, because the retired shell.sh's `all_targets` put the bash login block in whichever of `.bash_profile`, `.bash_login`, `.profile` existed first.
- Decided: the check is one setup.sh function next to `sb_statusline_refresh`, because test-shell.sh's `glue` helper already tests setup.sh functions that way.

## References

- `setup.sh` (`RETIRED_FRAMEWORK_FILES` loop at ~1900, `sb_statusline_refresh` at ~1081)
- `docs/tests/test-shell.sh` (`glue` helper at ~228)
- retired shell.sh, in git (`git show ab6b209~1:docs/sprintbias/scripts/shell.sh`): `BEGIN_MARK`, `zshrc`, `bashrc`, `tmux_conf`, `all_targets`
- `CHANGELOG.md` #707 line under ## Unreleased

## Grounding

**Touching:** setup.sh, docs/tests/test-shell.sh
**Sources:** `setup.sh` (installer and retired-file pruning), `docs/tests/test-shell.sh` (status line and setup glue tests), `CHANGELOG.md` (#707 upgrade note)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change; `docs/sprintbias/guides/test.md` → ## Edge cases (the three quiet cases and the byte-identical check)
**Terms:**
- None.
**Conflicts:**
- The Done when rc list omitted `~/.bash_login` and `~/.profile`, where the retired shell.sh also wrote its bash login block → the list now includes them.
- The #707 CHANGELOG line names `~/.zshrc`, `~/.bashrc` or `~/.tmux.conf` only → the setup line names the exact files found; the CHANGELOG line stays as written (this task adds a Fixed/Changed bullet of its own).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `setup.sh:1900-1913` removes the three project prompt files and prints only `Removed retired …`; nothing looks in `~/.config/sprintbias/shell` for prompt.zsh/prompt.bash/tmux.conf.
- `sb_statusline_refresh` (`setup.sh:1081`) refreshes only statusline.sh and reply-done.sh through shell_ai.py.
- `docs/tests/test-shell.sh` has the `glue` helper but no prompt-file case.

### Remaining work
- A setup.sh function beside `sb_statusline_refresh` that, when this run removed a project prompt file and the HOME's `sprintbias/shell` holds prompt files, prints one line naming the rc files holding `# >>> sprintbias shell >>>` and saying to delete those blocks, then the files.
- Call it after the retired-files loop, keyed on whether the loop removed one of the three prompt paths.
- test-shell.sh cases via `glue` and a fake HOME: the line with the exact rc files named; prompt files and rc files cmp-identical after; silent with no prompt files, with only statusline.sh/reply-done.sh, and when the project files are already gone.
- One CHANGELOG bullet under ## Unreleased.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-29 · sent back: human: on a machine that ran `shell install` under 0.0.157, upgrade a project and judge whether the note reads clearly — only a person with that machine state can judge the wording → fix #735

## Completed

**Summary**: setup.sh now prints one line, on the run that retires the project's shell prompt files, telling a past `shell install` user their prompt files are theirs and naming the rc files whose block to delete to drop them.

Tests run: `bash docs/tests/test-shell.sh` (90 passed), `bash docs/tests/test-setup-guard.sh` (69 passed), `bash docs/tests/test-setup-detection.sh` (180 passed).

### Decided
- Decided: fixed test-promote's sandbox now zeroes the copied DOC_STATE.md ID counters, so new IDs come from its fixtures, because filing #734 raised the live sprint_TASK_ID to 734 and the sandbox copy drew #735 where Test 8 expects #734
- Decided: the line is `msg_info`, after the `Pruned N retired framework file(s)` line, because it informs and asks nothing.
- Decided: paths print with `~` for `$HOME`, through a variable (`t="~"`), because bash 3.2 (macOS /bin/bash) keeps the backslash of `${f/#$HOME/\~}` in the output.
- Decided: with prompt files but no rc block, the line says only to delete the files, because there is no block to name.
- Decided: `docs/tests/lib-promote.sh` `setup` zeroes the copied DOC_STATE.md ID counters, because filing #734 here raised the live `sprint_TASK_ID` to 734 and test-promote's sandbox, which copies it, then drew #735 where its fixtures expect #734; IDs now come from the fixtures on disk.
- Decided: test-shell.sh also runs the real setup.sh into a temp project (about a second per run), because the "only on the retiring run" rule lives in the main flow, beyond the glue helper's reach.

### Assumptions
- The signoff line reads as built: `ℹ Your shell prompt files (prompt.zsh, tmux.conf) are yours to keep; to drop them, delete the '# >>> sprintbias shell >>>' block in ~/.zshrc, ~/.tmux.conf, then delete them from ~/.config/sprintbias/shell`.

### Edges found
- bash 3.2: `\~` in a pattern-substitution replacement prints the backslash; fixed with a variable.
- Fresh install: the first `setup.sh` run into an empty folder prints `Removed retired docs/sprintbias/ai/.gitkeep` (seen while testing; not from this change); filed as #734.
- Malformed input: a `$HOME` holding glob characters (`*`, `[`) was read as a pattern, so `/x*z/.zshrc` printed as `~shrc` and `/b[1]/.zshrc` kept its full path; a trailing-slash `$HOME` printed `~//.zshrc`. Fixed: the prefix is quoted and `$HOME` is trimmed of its trailing slash (`setup.sh:1090`).

### Files changed
- setup.sh
- docs/tests/test-shell.sh
- CHANGELOG.md

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-shell.sh:245-292)
- Each test sets up its own data (fake HOME, temp project, no network) — pass (docs/tests/test-shell.sh:248, docs/tests/test-shell.sh:107)
- Write a new test from a real failure (breaker case) — pass (docs/tests/test-shell.sh:268)
- Edge cases: again and after (retiring run, later run) — pass (docs/tests/test-shell.sh:285-290)
- Edge cases: empty, one, many, malformed (no files, one, three, odd HOME) — fail, fixed (setup.sh:1090)
- Edge cases: neighbors (rc and prompt files untouched; setup guard and detection) — pass (docs/tests/test-shell.sh:257)

**Breaker**: 12 cases tried · 1 fixed · 0 filed (HOME with space, `*`, `[`, `?`, trailing slash; ZDOTDIR; XDG_CONFIG_HOME outside HOME; quoted-prefix fix checked under /bin/bash 3.2; new tests fail on the old code) · $0.69

**Proof**: 2026-11-29 · bash docs/tests/test-shell.sh · pass

**Polished**: 2026-11-29 · 1 fixed · 1 filed
