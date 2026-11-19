# Plan 27: Portable shell setup

**Finished**: 2026-11-17 · **Members**: 4

## Goal

A developer running SprintBias with Claude Code, Grok Build, or both can see
their environment at a glance, the same way on macOS and Linux. The shell
prompt shows machine, folder, branch and clock (#393, #394, done). Inside
every AI window, a status line shows which session and machine it is, context
left, cost, and when it last replied, so a person watching a large
cross-platform swarm, or sharing one with other developers, knows which
window is which, which is near handoff, and which has gone quiet. All of it
installs with one command into the person's own settings and comes out
cleanly.

## Why

For one developer in one session this changes little. For swarms it is the
missing view: the shell prompt disappears inside the AI window, and
`./sprint.sh agents` sees Claude sessions only. A Grok check on 2026-11-11
found Grok Build has the status line and Stop hook #395 needs.

## What changed

- #393 — Portable zsh and bash prompt files under docs/sprintbias/shell (docs/tasks/done/393-portable-zsh-and-bash-prompt-files-under-docs-spri.md)
- #394 — Add sprint shell command to install, update, and remove the prompt (docs/tasks/done/394-add-sprint-shell-command-to-install-update-and-rem.md)
- #395 — Swarm status line for Claude Code and Grok Build as opt-in shell add-on: `./sprint.sh shell install --statusline` now gives Claude Code and Grok Build windows one shared status line (session name, machine, `ctx:N%`, `$X.XX session`, `done <time>`) and a reply-done Stop hook, merged into each tool's own settings with a backup and taken back exactly by `shell remove`. (docs/tasks/done/395-portable-claude-code-status-line-and-done-time-hoo.md)
- #534 — Human test for plan 27: Portable shell setup (docs/tasks/done/534-human-test-for-plan-27-portable-shell-setup.md)
