# Task 395: Swarm status line for Claude Code and Grok Build as opt-in shell add-on

**Feature**: docs/features/portable-shell-setup.md
**Created**: 2026-10-04
**Docs**: none
**Plan**: 27
**From plan**: none
**Depends on**: 394
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-shell.sh
**Refined**: 2
**Reworked**: 0

## Problem

Someone running a large agent swarm, often across machines and alongside other
developers, has many AI sessions open at once in Claude Code and Grok Build.
Inside each AI window the shell prompt is gone, so nothing says which machine
and session a window is, how close it is to its half-context handoff, what it
has spent, or whether it has gone quiet. Both tools can run a status-line
script and fire a hook when a reply finishes, but SprintBias offers neither.
The maintainer's own Claude-only, macOS-only scripts prove the idea.

## Done when (automated)

- [x] `docs/sprintbias/shell/` holds one status-line script and one
      reply-finished hook script that serve both Claude Code and Grok Build.
      Fed sample status-line JSON from each tool, the line prints, in order:
      session name, short machine name, `ctx:N%`, `$X.XX session`, and
      `done <time>` from the hook. `bash docs/tests/test-shell.sh` asserts
      each segment for a Claude fixture and a Grok fixture.
- [x] Session name: from the input's `session_name` when present (Grok);
      otherwise from `~/.claude/sessions/<pid>.json` (or
      `$CLAUDE_CONFIG_DIR/sessions`) matched by `session_id`, the source
      `./sprint.sh agents` reads; otherwise the short session id.
      `bash docs/tests/test-shell.sh` asserts all three with fixture folders.
- [x] Both scripts use only calls that work on macOS and Linux, make no network
      call, and still print a line when `jq` or `git` is missing.
      `bash docs/tests/test-shell.sh` asserts a line with each removed from
      `PATH` and no `npx` or `curl` call.
- [x] `./sprint.sh shell install --statusline` sets up each AI tool it finds:
      Claude Code by merging `statusLine` and the Stop hook into
      `~/.claude/settings.json`; Grok Build by setting `[ui.status_line]` in
      `${GROK_HOME:-~/.grok}/config.toml` and adding a Stop hook file under
      `~/.grok/hooks/`. It asks first, backs up each file, and keeps every
      other key and hook. When either tool already has its own status line,
      install says so and keeps it unless the person confirms.
      `./sprint.sh shell remove` takes back only what install added.
      `bash docs/tests/test-shell.sh` asserts install, keep-existing and remove
      against fixture Claude and Grok settings that each hold an unrelated key
      and hook.
- [x] `bash docs/tests/test-shell.sh` passes with `NO_COLOR=1` set in the
      calling shell (the two color checks clear it themselves; the explicit
      `NO_COLOR` check keeps it).
- [x] `./sprint.sh validate --commands` and `./sprint.sh validate --docs`
      pass, and `bash docs/tests/run-all.sh` passes.

## Signoff (human)

- [ ] Install: in this project on your Mac, run
      `./sprint.sh shell install --statusline`. It finds Claude Code and Grok
      Build, says Claude Code already has its own status line, and asks before
      replacing it: type `yes`. Then `./sprint.sh shell` shows
      `AI installed Claude Code Grok Build`.
- [ ] Claude Code: open a new terminal tab, `cd` into this project, run
      `claude`, and send any short message. Under the prompt box one line shows,
      in order: the session name, your machine name, `ctx:N%`, `$X.XX session`,
      and `done HH:MM` with the time the reply finished. Send a second message a
      minute later: the `done` time moves to the new time.
- [ ] Grok Build: in another new tab in this project, run `grok` and send the
      same two messages. The same line shows with Grok's session name, and
      `done` moves after each reply.
- [ ] Crew: start the next plan you give a crew with
      `./sprint.sh crew up plan:<N>` (three or more windows; plan 39 runs lead,
      core and demos), then `tmux attach -t plan-<N>`. Step through the windows
      with `Ctrl-b n`: each line names its member, `ctx` turns yellow past 40%
      and red past 50%, and a window that stopped working keeps an old `done`
      time while the others move. Leave with `Ctrl-b d`; the crew keeps running.
- [ ] Linux: on a Linux machine with Claude Code or Grok Build, `cd` into a
      project that has SprintBias, run `./sprint.sh shell install --statusline`,
      and repeat the Claude Code (or Grok Build) check above.

## Notes

- Decided: the line carries only what a swarm-watcher needs inside an AI
  window: session name, machine, context, cost, last reply. Path, branch and
  clock stay in the shell prompt and tmux bar (#393, #394), because repeating
  them crowds the line.
- Decided: machine name stays, because swarms run across machines and
  developers share them.
- Decided: no today-across-sessions total (`ccusage` via `npx`); it needs the
  network and is Claude-only.
- Grok Build facts from the 2026-11-11 Grok check (recorded here,
  mostly from Grok's docs, live pipe unproven): status line is
  `[ui.status_line]` with `type = "command"` and `command = "..."`; stdin JSON
  has `session_id`, `session_name`, `cwd`, `workspace.*`,
  `context_window.used_percentage`, `cost.total_cost_usd`; hook event `Stop`
  via `~/.grok/hooks/*.json`, project `.grok/hooks/`, or `config.toml`; Grok
  also reads Claude `settings.json` hooks, so install must not double-register
  the hook when both tools are set up. Sessions live under
  `~/.grok/sessions/<url-encoded-cwd>/<id>/summary.json`.
- Write the per-session done time under the per-user SprintBias folder from
  #394 (`${XDG_CONFIG_HOME:-$HOME/.config}/sprintbias/shell`), never inside
  `~/.claude/` or `~/.grok/`, and prune old session files.
- Merge Claude JSON with `python3` (already required). Edit Grok TOML as a
  marked block with `python3` text handling; Python 3.11+ `tomllib` reads but
  does not write, so do not depend on a TOML writer.
- Reference scripts on the maintainer's machine:
  `~/.claude/statusline-command.sh`, `statusline-combined.sh`,
  `statusline.sh`, `hooks/record-stop-time.sh`. The tests above define the
  required behavior where those files are absent.
- Update `help/shell.md`, `DOCUMENTATION.md` if it lists shell flags,
  `docs/guides/command-matrix.md`, and `docs/guides/provider-reality.md`:
  record Grok's status line, Stop hook and session layout from the Grok check,
  marked proven or unproven as reported. Bring
  `docs/features/portable-shell-setup.md` in step (status, checked boxes,
  Grok in the status-line requirement). Add an `### Added` bullet to
  `CHANGELOG.md`.

## References

docs/features/portable-shell-setup.md
docs/guides/provider-reality.md
docs/sprintbias/shell/
docs/sprintbias/scripts/shell.sh
docs/tests/test-shell.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (command surfaces), `DOCUMENTATION.md` (manual), `docs/guides/provider-reality.md` (Claude/Grok behavior), `docs/guides/running-tests.md` (test contract), `docs/sprintbias/guides/doc-style.md` (doc style), `docs/features/portable-shell-setup.md` (feature spec)
**Standards:** `docs/sprintbias/scripts/shell.sh` → header comment (ask first, back up before the first change, touch only our marked block, `remove` restores byte for byte) — followed for JSON and TOML: the same `.sprintbias-bak` backup, our TOML lines inside the same `# >>> sprintbias shell >>>` markers, and remove restores the backup bytes when nothing else changed. `docs/sprintbias/help/shell.md` layout (Quick start, Usage, What you get, Options) → followed for the new flag.
**Terms:**
- None. (The project keeps no glossary file; command words come from `help/_registry`.)
**Conflicts:**
- Feature spec says the status line shows path, branch, clock; the task's Notes decide they stay out → follow the task (newer decision, plan 27); feature doc brought in step.
- Grok reads `~/.claude/settings.json` hooks by default (`[compat.claude] hooks`) → the Grok hook file is written only when the Claude Stop hook is not in `~/.claude/settings.json` or that compat is off; never both.
- Test suite checks for color fail under a caller's `NO_COLOR=1` today → the color checks clear `NO_COLOR` themselves (Done-when item 5).
**Touching:** docs/sprintbias/shell/statusline.sh, docs/sprintbias/shell/reply-done.sh, docs/sprintbias/scripts/shell.sh, docs/sprintbias/scripts/shell_ai.py, docs/tests/test-shell.sh, docs/sprintbias/help/shell.md, docs/sprintbias/help/_registry, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/features/portable-shell-setup.md, CHANGELOG.md

## Questions

**Status: READY**

- Decided in plan 27 authoring (2026-11-11): both providers, slimmed segments,
  no network total. See Notes.

## Completed

**Summary**: `./sprint.sh shell install --statusline` now gives Claude Code and Grok Build windows one shared status line (session name, machine, `ctx:N%`, `$X.XX session`, `done <time>`) and a reply-done Stop hook, merged into each tool's own settings with a backup and taken back exactly by `shell remove`.

Tests run: `bash docs/tests/test-shell.sh` (118 pass, also with `NO_COLOR=1` in the caller, under macOS bash 3.2), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`. Sanity check: two deliberate breaks to the line format each failed the segment checks, then were reverted.

### Decided
- Decided: the done time shows `HH:MM` today and `Dow HH:MM` on another day, because the status line is not redrawn while a session sits idle, so an "Nm ago" would be stale and misleading; the hook stores `YYYYMMDD HH:MM Dow`, which needs no epoch-to-date call (BSD `date -r` and GNU `date -d @` differ).
- Decided: `ctx:N%` is context used (not left), yellow from 40% and red from 50%, because the half-context handoff is the mark a swarm-watcher acts on.
- Decided: each AI tool is found by its settings folder (`${CLAUDE_CONFIG_DIR:-~/.claude}`, `${GROK_HOME:-~/.grok}`), not by the binary on `PATH`, because the folder is what install edits, it exists once the tool has run once, and detection stays deterministic in tests.
- Decided: without `jq` the scripts read the few fields they need with `sed`, and they call no `git` at all, because the line carries no branch; `python3` is used only at install and remove time, never per redraw.
- Decided: under `--yes` an existing status line is kept (the replace question needs a typed yes), because overwriting someone's own setup must be a deliberate choice; when kept, that tool is left wholly untouched (no Stop hook either), since the hook only feeds our line.
- Decided: replacing a Grok status line sets the user's lines aside as `# sprintbias-off: ` comments (TOML forbids a second `[ui.status_line]`), and a replaced Claude `statusLine` is saved under `~/.config/sprintbias/shell/`; `remove` puts both back.
- Decided: `remove` restores a settings file's backup bytes when nothing else changed since install, else writes the file minus our entries and keeps the backup, the same rule `shell.sh` already follows for rc files.
- Decided: the Grok hook file `~/.grok/hooks/sprintbias-reply-done.json` is written only when the Claude Stop hook is not in `~/.claude/settings.json` or `[compat.claude] hooks = false` (or `GROK_COMPAT_CLAUDE_HOOKS` is off), and a later install that adds Claude deletes it, so the hook never runs twice.
- Decided: the guided `shell install` asks about the AI status line (default no, yes when already installed) only where a Claude or Grok settings folder exists; `--yes` with no parts named still leaves it out, because it is opt-in.
- Decided: settings commands run `bash '<path>'` with an absolute path, because both tools run the command through a shell and an absolute path does not depend on the tool's `HOME` handling.

### Assumptions
- Grok Build sends the status-line input its docs describe, and its status line
  and reply-done hook see the same session id, so `done` shows in Grok windows.
  Tested only on sample input; the Grok Build check proves it (KU-44).
- Claude Code sends context used and session cost under the field names the
  status line reads, so `ctx:N%` and `$X.XX session` show. The Claude Code check
  proves it (KK-48).

### Edges found
- test isolation: the existing color checks failed under a caller's `NO_COLOR=1`; `render_bash` now clears it (`env -u NO_COLOR`), the `NO_COLOR` check sets it again.
- test isolation: `run()` now clears `CLAUDE_CONFIG_DIR` and `GROK_HOME`, so a maintainer's own values never point install at real settings.
- path safety: a session id that is not a plain name (`../../x`) is ignored by both scripts, since it names a file.
- malformed input: empty or broken status JSON still prints the machine name; broken `settings.json` is left byte for byte and the other tool is still set up.
- again and after: two installs leave one status line and one Stop hook per tool; a hand edit after install survives remove.
- path safety: a session id of `.`, `..` or `...` passed the plain-name check, so the hook wrote stray files beside and above `done/` (and `mv` printed an error); both scripts now need an id that starts with a letter or digit.
- malformed input: a newline in `session_name` cut the jq read short, dropping ctx and cost; control characters in a session name (Grok's or Claude's registry) reached the terminal raw. Names are now stripped of control characters in both paths.
- malformed input: a non-finite `used_percentage` or `total_cost_usd` (`1e400`) printed `ctx:inf%` / `$inf`; those segments now drop out.
- round trip: Grok `config.toml` with an inline `ui = { ... }` table became invalid TOML after install (a `[ui.status_line]` header cannot join it); install now checks the edit with `tomllib` when present and leaves such a file as it is, with no backup.
- again and after: Claude `settings.json` holding `"hooks": {}`, `"Stop": []` or `"statusLine": null` lost them on remove and kept a stale backup; remove now matches the backup when only those empty shells differ and restores its bytes.
- neighbors: a settings file that `shell_ai.py` refused (Claude hooks as a list, the Grok inline case) aborted the whole install under `set -e`, so the other tool was never set up; `ai_install` now skips just that tool.

### Files changed
- docs/sprintbias/shell/statusline.sh
- docs/sprintbias/shell/reply-done.sh
- docs/sprintbias/scripts/shell_ai.py
- docs/sprintbias/scripts/shell.sh
- docs/sprintbias/help/shell.md
- docs/sprintbias/help/_registry
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/features/portable-shell-setup.md
- docs/tests/test-shell.sh
- CHANGELOG.md

**Breaker**: 20 cases tried · 6 fixed · 0 filed

**Proof**: 2026-11-11 · bash docs/tests/test-shell.sh · NO_COLOR=1 bash docs/tests/test-shell.sh · ./sprint.sh validate --commands · ./sprint.sh validate --docs · bash docs/tests/run-all.sh · pass
