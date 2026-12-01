# Task 717: Retire the agents command: its handoff hooks move to handoff.py and bare crew lists who is running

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
**Tests**: docs/tests/test-agents.sh, docs/tests/test-crew.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-fast.sh, docs/tests/test-plan-board.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/status-task.sh, docs/sprintbias/shell/statusline.sh, GETSTARTED.md, README.md, docs/project.md, docs/guides/provider-reality.md, docs/tests/test-sprint.sh, docs/tests/test-python3-needs.sh, docs/tests/user-testing.md, docs/tests/fixtures/plan-board/seed.sh, docs/tests/fixtures/plan-board/clean.golden, CHANGELOG.md, docs/sprintbias/scripts/agents.py, docs/sprintbias/scripts/agents.sh, docs/sprintbias/scripts/handoff.py, docs/sprintbias/help/agents.md, docs/sprintbias/help/_registry, docs/sprintbias/lib.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/plan-why.sh, docs/sprintbias/help/crew.md, docs/sprintbias/guides/crew.md, docs/sprintbias/config, sprint.sh, setup.sh, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-agents.sh, docs/tests/test-crew.sh, docs/tests/test-fast.sh, docs/tests/test-plan-board.sh, docs/tests/test-command-matrix-smoke.sh

## Problem

`agents` (agents.py, 783 lines, plus agents.sh and a 359-word help page) is a system monitor for every AI session on this machine and on remote servers. A person running a crew needs to know who holds which task and whether it is running, which crew already mostly shows. The product depends on agents.py in three places only: the session handoff hook (lib.sh `sprintbias_handoff_settings`, `--hook-handoff`), crew's context watcher and its hook (crew.sh `watch_context` `--contexts`, `handoff_hook_settings` `--hook-note`), and the prompts and next-step lines that tell people and agents to read `./sprint.sh agents` (crew.sh take-held, orcha and takeover rules; plan-check.sh `_next="agents"`; plan-why.sh `--local`).

## Done when (automated)

- [x] `docs/sprintbias/scripts/handoff.py` holds only the hook and context code (`--hook-handoff`, `--hook-note`, `--contexts` and the helpers they need); lib.sh's `sprintbias_handoff_settings` / `sprintbias_handoff_counted` and crew.sh's `watch_context` / `handoff_hook_settings` call it, and `bash docs/tests/test-crew.sh` passes, its stub-transcript cases proving the hook fires past CREW_HANDOFF_TOKENS and the "no handoff.py" case still starting the session with the self-estimate
- [x] agents.py, agents.sh, help/agents.md, the `agents` registry row, `cmd_agents` and its dispatch, and config's AGENT_HOSTS block are deleted; setup.sh lists the three files in RETIRED_FRAMEWORK_FILES and AGENT_HOSTS in its dead-key strip (`bash docs/tests/test-command-matrix-smoke.sh`, `./sprint.sh validate --commands`)
- [x] Bare `./sprint.sh crew` prints, per member, the task it holds and `running` or `not running` (from `sprintbias_crew_live` or a live tmux window crew up named after it), checked in `bash docs/tests/test-crew.sh`
- [x] Every rule and next step that named `./sprint.sh agents` names `./sprint.sh crew` (crew.sh take-held, orcha-build, live-session and takeover lines; plan-check.sh's all-in-flight Next; help/crew.md; guides/crew.md; DOCUMENTATION.md), with `bash docs/tests/test-fast.sh` and `bash docs/tests/test-plan-board.sh` asserting the new text; `grep -rn "sprint.sh agents\|agents\.py" docs/sprintbias sprint.sh DOCUMENTATION.md` prints nothing
- [x] `./sprint.sh agents` prints `agents is retired: use ./sprint.sh crew` on one line and exits 1, checked in `bash docs/tests/test-command-matrix-smoke.sh`
- [x] test-agents.sh is reduced to handoff.py (hook-handoff, hook-note, contexts; malformed and empty event input exits 0 with no output) and passes: `bash docs/tests/test-agents.sh`

## Signoff (human)

- In a real Claude Code crew session, bare `./sprint.sh crew` shows the running member as running and a stopped one as not running.

## Notes

Split from #709 so each command retirement fits one worker session. Audit: help auditor item 10; scripts auditor items 4, 6. Keep crew (owner values it).

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Consequence: `./sprint.sh agents` is gone and bare `./sprint.sh crew` shows who holds what and whether it is running, was a machine-wide and remote session monitor (and `agents label`), because crew is where a person running several sessions already looks.
- Consequence: the config key AGENT_HOSTS is removed (setup strips it from config), was the ssh hosts `agents` checked, because nothing else reads it.
- Decided: "running" reads `sprintbias_crew_live` (the Claude session registry lib.sh already parses for live holds) or a tmux window crew up named after the member, because both exist, need no process scan, and cover members started in a plain terminal and in tmux; neither found reads `not running`.
- Decided: handoff.py also carries `--hook-note` and `--contexts`, because crew's watcher and its hook use them; the brief's "only the hook-handoff code" missed those callers.
- Decided: plan-why.sh drops its agents.py `--local` session listing and lists bare crew's output instead, because the session monitor is gone and #710 moves plan-why out of the shipped files anyway.
- Decided: config.local's AGENT_HOSTS is left as the person wrote it, because config.local is personal and an unread key is harmless.
- Decided: statusline.sh and help/shell.md comments that mention agents are reworded to the session name alone, because #707 retires the shell command and those lines only need to stop naming a gone command.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `docs/sprintbias/scripts/agents.py` — `hook_note` :462, `hook_handoff` :505, `contexts_of` :435, `session_of` :391, `last_context` :156
- `docs/sprintbias/lib.sh` — `sprintbias_crew_live` :4639, `sprintbias_handoff_settings` :5943, `sprintbias_handoff_counted` :6003
- `docs/sprintbias/scripts/crew.sh` — `cmd_list` :184, take_held :388, orcha rules :452-470, `watch_context` :675, `handoff_hook_settings` :710
- `docs/sprintbias/scripts/plan-check.sh:287`, `docs/sprintbias/scripts/plan-why.sh:41`
- `setup.sh` — dead keys :1889, RETIRED_FRAMEWORK_FILES :1747

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surfaces cross-check), `DOCUMENTATION.md` (product manual), `CONTRIBUTING.md` (what ships, change steps), `docs/guides/running-tests.md` (test ladder), `docs/guides/provider-reality.md` (Claude hook and session-registry behavior)
**Standards:** `CONTRIBUTING.md` → Making a change step 3 (a retired command updates registry, help, manual and command matrix together); `CLAUDE.md` → Guiding principles 2 (fewer, sharper commands); `docs/sprintbias/guides/doc-style.md` for the reworded help and guide lines.
**Terms:**
- None.
**Conflicts:**
- The brief names config `SERVERS` (config:138); the key is `AGENT_HOSTS` (config:141) → retire AGENT_HOSTS.
- The brief says handoff.py holds only hook-handoff; crew.sh also calls agents.py `--contexts` and `--hook-note` → handoff.py carries all three.
- The brief names only crew.sh:388; crew.sh:452, :464, :470, plan-check.sh:287, plan-why.sh:41, help/crew.md, guides/crew.md and lib.sh comments also name agents, and test-fast.sh / test-plan-board.sh assert that text → all move to crew, and the Tests line adds those two scripts.
- The brief's Decided read "running" from tmux only; lib.sh `sprintbias_crew_live` already reads live sessions without tmux → use both.

## Questions

**Status: READY**

### Already complete
- Bare `./sprint.sh crew` (crew.sh `cmd_list` :184) already lists each member and the tasks it holds; it lacks the running column.
- `sprintbias_crew_live` (lib.sh:4639) already detects a live named session in this project from the Claude registry.
- No handoff.py exists; agents.py still holds the hooks; `agents` is still in the registry, sprint.sh dispatch (:684, :830) and config.

### Remaining work
- Extract handoff.py (`--hook-handoff`, `--hook-note`, `--contexts` and helpers) and point lib.sh and crew.sh at it.
- Delete agents.py, agents.sh, help/agents.md, the registry row, dispatch and AGENT_HOSTS; add them to setup.sh's retired files and dead-key strip; add the one-line retired message.
- Add running/not running to bare crew.
- Replace every `./sprint.sh agents` reference in prompts, next steps, help, guides and the manual; update test-crew, test-fast, test-plan-board, test-command-matrix-smoke; reduce test-agents.sh to handoff.py.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `agents` is retired (one-line message, exit 1); its hook and context code lives in `handoff.py`, which lib.sh and crew.sh call, and bare `./sprint.sh crew` shows each member `running` or `not running`.

Tests run: `bash docs/tests/test-agents.sh` (51 passed), `bash docs/tests/test-crew.sh` (487 passed, incl. new Test 4b and 6g–6i on handoff.py), `test-command-matrix-smoke.sh` (141), `test-fast.sh`, `test-plan-board.sh` (175), `test-sprint.sh` (38), `test-python3-needs.sh`, `test-session-handoff.sh`, `./sprint.sh validate --commands` and `--docs`; the Done-when grep prints nothing.

### Decided
- Consequence: `./sprint.sh agents` is gone and bare `./sprint.sh crew` shows who holds what and whether it is running, was a machine-wide and remote session monitor (and `agents label`), because crew is where a person running several sessions already looks.
- Consequence: the config key AGENT_HOSTS is removed (setup strips it and its three shipped comment lines from config), was the ssh hosts `agents` checked, because nothing else reads it.
- Decided: handoff.py carries `--contexts`, `--hook-note` and `--hook-handoff` only; the singular `--context` had no caller left and is dropped, because crew reads `--contexts`.
- Decided: "running" reads `sprintbias_crew_live` or a live (`pane_dead` 0) tmux window named after the member in a session started in this folder (`$PWD` or `pwd -P`), shown at the end of each member's header line (`dill — role — running`), because it keeps the held-task lines as they were.
- Decided: status-task.sh's "doing, maybe held by a session" Next also moves from `agents` to `crew`, because it named the same gone command.
- Decided: plan-why.sh lists bare crew's output (colors stripped) when docs/crew/ exists, in place of the agents.py session listing.
- Decided: the manual's python3 line now names the counted context handoff in place of `agents`; GETSTARTED and README show `./sprint.sh crew` where they showed `agents`; user-testing.md checks for leftover sessions with `pgrep -fl 'claude|grok'`.
- Decided: fixed in place two test leftovers from the earlier `fast` retirement: the plan-board golden's Mode line now reads `config set FAST on|off`, and test-sprint Test 17 stubs `config` in place of the retired `fast`.

### Assumptions
- A Claude Code member started in a plain terminal writes its `--name` to `~/.claude/sessions/<pid>.json` with this folder as `cwd` (as #396 proved), so crew reads it as running.

### Edges found
- stale registry: a pid reused after the session ended reads not running (sprintbias_crew_live's started_after check; handoff.py test covers it).
- tmux: a dead pane (remain-on-exit) or a same-named window in another folder's session reads not running (test-crew 4b).
- bad hook input: empty, garbage, a JSON array, truncated JSON, `null` and a non-numeric limit all exit 0 with no output.

### Files changed
- docs/sprintbias/scripts/handoff.py
- docs/sprintbias/scripts/agents.py
- docs/sprintbias/scripts/agents.sh
- docs/sprintbias/help/agents.md
- docs/sprintbias/help/_registry
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/plan-why.sh
- docs/sprintbias/scripts/status-task.sh
- docs/sprintbias/shell/statusline.sh
- docs/sprintbias/config
- sprint.sh
- setup.sh
- DOCUMENTATION.md
- GETSTARTED.md
- README.md
- docs/project.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- CHANGELOG.md
- docs/tests/test-agents.sh
- docs/tests/test-crew.sh
- docs/tests/test-fast.sh
- docs/tests/test-plan-board.sh
- docs/tests/test-command-matrix-smoke.sh
- docs/tests/test-sprint.sh
- docs/tests/test-python3-needs.sh
- docs/tests/user-testing.md
- docs/tests/fixtures/plan-board/seed.sh
- docs/tests/fixtures/plan-board/clean.golden

**Proof**: 2026-11-29 · bash docs/tests/test-agents.sh && bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-fast.sh && bash docs/tests/test-plan-board.sh && bash docs/tests/test-crew.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
