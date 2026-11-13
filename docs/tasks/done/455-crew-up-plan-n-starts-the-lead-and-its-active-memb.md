# Task 455: crew up plan:N starts the orcha and its Active members in one command

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew-up.sh
**Refined**: 0
**Reworked**: 0

## Problem

Running a crew today means opening one terminal per member by hand and
waiting for the orcha's Active: line to know which ones. For a swarm (an orcha
and members working one plan together, talking by name) the start should be one
command, so the person spends attention on the work instead of on terminals.

## Done when (automated)

- [x] `./sprint.sh crew up plan:N` starts the orcha (the member whose file reads
  **Orcha**: yes) on plan N, waits for the plan's `## Crew` board to carry an
  `Active:` line, then starts each member it names, each in its own tmux window
  of one session named after the plan, each running `./sprint.sh crew <name>`
  (the orcha's window runs `./sprint.sh crew <orcha> plan:N`, so its handoff
  loop still applies). Proven by `bash docs/tests/test-crew-up.sh` (tmux and
  the AI CLI stubbed)
- [x] It prints how to watch and leave (`tmux attach -t <session>`, the window
  per member) and, as its last line, the next command. Proven by
  `bash docs/tests/test-crew-up.sh`
- [x] A member added to `Active:` later is started on the next `crew up
  plan:N`; a member (or the orcha) whose window already runs is left alone.
  Proven by `bash docs/tests/test-crew-up.sh`
- [x] Without tmux, or inside an AI session (emit mode), it prints the
  per-member commands to run by hand and exits 0. Proven by
  `bash docs/tests/test-crew-up.sh`
- [x] Edge cases, each a case in `bash docs/tests/test-crew-up.sh`: no orcha
  in docs/crew/ (clear error, names `crew add <name> "<role>" --orcha`, exit 1);
  no plan N (the shared plan-target error); `Active:` names a member with no
  file (skipped with a warning, the rest start); an empty `Active:` line (only
  the orcha runs); no `Active:` line before the wait ends (says so, prints the
  command to run `crew up plan:N` again, exit 0); `crew up` with no plan target
  (usage, exit 1).
- [x] `up` is a reserved name: `crew add up "<role>"` is refused like `setup`.
  Proven by `bash docs/tests/test-crew.sh`, which still passes in full.
- [x] `help/_registry`, `help/crew.md`, DOCUMENTATION.md and the command matrix
  name `crew up`; `./sprint.sh validate --commands` and `bash docs/tests/run-all.sh`
  pass.

## Signoff (human)

- [ ] On heavymetal, `./sprint.sh crew up plan:<N>` opens the orcha and the
  Active members, and the members message each other by name while the plan
  runs.
- [ ] `tmux attach -t <session>` and the printed leave keys read clearly to
  someone who rarely uses tmux.

## Notes

- Decided: tmux, because the crew guide already runs a crew on a server this
  way and it is on every Mac and Linux box a developer uses.
- Decided: `up` is a `crew` subcommand, not a new command, because fewer
  commands cost less context.
- Decided: the session is named `plan-N` (`<folder>-plan-N` when another
  project's session already holds `plan-N`, read from tmux's `session_path`)
  and each window after its member, because a live window is then the plain
  "already running" check (`tmux list-windows`, pane not dead), with no extra
  state file. Changed by the breaker: plain `plan-N` let a second project on
  the same tmux server see the first one's crew as its own and start nothing.
- Decided: the wait for `Active:` polls the plan file with a default cap of 10
  minutes (`CREW_UP_WAIT` seconds overrides, tests set it low), because an
  orcha that never writes the line must not hang the person's terminal.
- Decided: `crew up` starts only the members named on `Active:`; the orcha
  messages a member with a live session and runs the rest as subagents (its
  rules since #466), so the two paths do not double-run a task.
- Decided: `crew up` uses `sprintbias_plan_args` like `crew <name>`, so
  `plan:N`, `plan N` and the Did-you-mean errors behave the same.
- Origin: the heavymetal plan 69 crew experiment (2026-10-12), started by
  hand in four terminals.

## References

docs/sprintbias/scripts/crew.sh (cmd_start, the dispatch case, reserved names in cmd_add)
docs/sprintbias/help/crew.md
docs/sprintbias/guides/crew.md (A crew on a shared dev server)
docs/sprintbias/lib.sh (sprintbias_ai_mode, sprintbias_plan_args, sprintbias_find_plan)
docs/tests/test-crew.sh (fixture setup to copy for test-crew-up.sh)
docs/plans/35-crew-runs-as-a-swarm-findings-from-the-heavymetal.md

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (command behavior table), `DOCUMENTATION.md` (manual and glossary), `docs/sprintbias/guides/crew.md` (crew practice), `docs/sprintbias/scripts/crew.sh` (crew implementation), `docs/sprintbias/guides/doc-style.md` (doc voice)
**Standards:** command shape and output → `docs/guides/command-matrix.md` (crew row; one plan-target reader for work, promote, polish --break, crew); last line is the next command → `DOCUMENTATION.md` / CONTRIBUTING (`status` ends with the next command, same as `crew <name>`); words and help text → `docs/sprintbias/guides/doc-style.md`; surfaces in step → `CONTRIBUTING.md` → Making a change, step 3.
**Terms:**
- **orcha** — the orchestrator, the crew member that holds a plan and routes its tasks (`**Orcha**: yes` in its file).
- **lane** — the kind of work one crew member owns; its *May touch* sets the paths.
- **Active:** — not in the glossary; read as crew.sh defines it: the line on a plan's ## Crew board naming the members this plan needs running. Suggest adding it to the DOCUMENTATION.md glossary (Doc follow-up).
**Touching:** docs/sprintbias/scripts/crew.sh, docs/tests/test-crew-up.sh, docs/tests/test-crew.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/crew.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/sprintbias/guides/crew.md, CHANGELOG.md
**Conflicts:**
- The task said "lead"; the code, help and glossary now say "orcha" (`**Lead**: yes` is an alias) → the brief uses orcha; the command reads either marker through `is_orcha`.
- Since #466 the orcha runs members as subagents, so `Active:` could read as "members to run as subagents" → `Active:` keeps its crew.sh meaning ("the members this plan needs running"); `crew up` gives them live sessions and the orcha messages live ones instead of starting subagents (Decided in Notes).
- `up` is not yet a reserved crew name, so a member file `docs/crew/up.md` would be shadowed → reserve `up` beside add/list/help/setup.
- The crew guide's server section tells the person to open one tmux window per member by hand → update that row to name `crew up plan:N` (part of this work, guides/crew.md).

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked `docs/sprintbias/scripts/crew.sh` (dispatch has list, add, setup, `<name>`; no `up`, no tmux use), `help/_registry` line 35, `help/crew.md`, DOCUMENTATION.md, `docs/guides/command-matrix.md` line 139: none name `crew up`. `docs/tests/test-crew-up.sh` does not exist.
- Pieces to reuse: `is_orcha`, `sprintbias_plan_args`, `sprintbias_find_plan`, `sprintbias_ai_mode` (emit inside an AI session), and the orcha's `Active:` line rule (crew.sh line 349).

### Remaining work
- `crew up plan:N` in crew.sh: find the orcha, start it in tmux session `plan-N`, wait (capped) for `Active:`, start a window per named member not already running; fallback prints the commands.
- Reserve `up` in member names.
- New `docs/tests/test-crew-up.sh` with stubbed tmux and AI CLI covering every Done when case.
- Surfaces: `_registry`, `help/crew.md`, DOCUMENTATION.md, command matrix, guides/crew.md server row; CHANGELOG `### Added` bullet.

### Questions for the developer
None — task is fully defined.


## Test log

- `bash docs/tests/test-crew-up.sh` → "it waited for the board" failed: the test's tmux stub wrote the Active: line from a background job that kept stdout open, so crew.sh's `$(up_window …)` waited for it and the board was already filled. A test bug; the stub's background job now writes to /dev/null, the way real tmux detaches.
- `bash docs/tests/test-crew-up.sh` → cases 5–14 failed on `sed: …/tmp…//tmp…/docs/plans/5-swarm.md`: the test's `plan` helper printed an absolute path that the test then prefixed again. Test fixed to print the relative path.

## Completed

**Summary**: `./sprint.sh crew up plan:N` starts a plan's crew in one command: the orcha in tmux session `plan-N`, a capped wait for its board's `Active:` line, then one window per member it names, leaving running windows alone; without tmux or inside an AI session it prints the commands.

Tests run: `bash docs/tests/test-crew-up.sh` (79 pass), `bash docs/tests/test-crew.sh` (286 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (46 of 46 scripts green). Also a live run against real tmux with a stub `sprint.sh`: both windows opened, and a second run reported both as already running.

### Decided
- Decided: the orcha is the member the plan's **Crew** field names when that member is an orcha, else the first orcha in docs/crew/, because an orcha holds one plan and the plan already records which.
- Decided: `Active:` is read only inside the plan's `## Crew` section, bold and list markers ignored; names split on commas, semicolons and "and", first word of each part, so `dill (api), pixel and kit` reads three members and `none` reads empty, because orchas write the line in free prose.
- Decided: the orcha's name on its own `Active:` line is skipped, because its window already runs.
- Decided: the wait also stops when the orcha's window has ended (says so, `Next: ./sprint.sh crew up plan:N`), because waiting 10 minutes on a dead orcha wastes the person's terminal.
- Decided: `CREW_UP_POLL` (seconds, default 5) sets the poll step beside `CREW_UP_WAIT`, because the tests need a fast poll; both stay env-only, not config keys, to keep the config small.
- Decided: the leave keys printed are `Ctrl-b w` (pick a window) and `Ctrl-b d` (leave, crew keeps running), not window numbers, because users' tmux base-index varies and `w` shows names.
- Decided: inside tmux the last line is `Next: tmux switch-client -t plan-N`, because `attach` from inside tmux nests sessions.
- Decided: tmux targets use the exact-match `=plan-N` form, so plan-1 never matches plan-12.

### Assumptions
- The members' windows run `./sprint.sh crew <name>` from the repo root (`-c $PWD`), and the tmux server inherits a shell where the AI CLI is on PATH; checked with stubs and real tmux, not with a live AI session (Signoff).

### Edges found
- Neighbor state (fixed): two projects on one tmux server, both running `crew up plan:5` → the second saw the first's `plan-5` windows as "already runs" and started nothing; now it opens `<folder>-plan-5`.
- Again and after (fixed): with tmux `remain-on-exit on`, a member whose session ended left a dead window that read as running, so a re-run never restarted it and the wait sat out 10 minutes on a dead orcha; dead windows now restart in place (`respawn-window`) and end the wait.
- Re-run: an orcha window gone while members still run → only the orcha reopens, as a window in the existing session.
- Malformed target: `plan`, `plan:x`, two targets, a flag → usage, exit 1; a bare plan number → `Did you mean: ./sprint.sh crew up plan:N?`.
- Board text: `Active:` outside `## Crew` (e.g. in `## Notes`) is ignored.

### Files changed
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-crew-up.sh
- docs/tests/test-crew.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- CHANGELOG.md

**Breaker**: 31 cases tried · 2 fixed · 0 filed · $1.17

**Proof**: 2026-10-25 · bash docs/tests/test-crew-up.sh; bash docs/tests/test-crew.sh; ./sprint.sh validate --commands · pass
