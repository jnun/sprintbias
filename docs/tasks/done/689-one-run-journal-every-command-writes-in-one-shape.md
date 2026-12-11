# Task 689: One run journal every command writes, in one shape for every provider

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: none
**Dependents**: 683, 684
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-journal.sh, docs/tests/test-agents.sh, docs/tests/test-work-resume.sh, docs/tests/test-dep-work.sh
**Refined**: 0
**Reworked**: 0

## Problem

In SprintBias the file system is the source of truth, so any agent on either
provider should be able to pick up a project from its files alone. Task files
already read the same whoever wrote them, but the AI sessions leave no
uniform record. Only `work` keeps a journal (`docs/tmp/run-work-*.jsonl`), it
names no provider, model, pid or log for a session, and landing shows only as
`routed`. `gate`, `polish`, `promote` and `chat` start AI sessions and leave
nothing. So `./sprint.sh agents` cannot see a Grok worker, and no cost or
handoff can be read from the files.

## Done when (automated)

- [x] The journal writer lives in `lib.sh` (`sprintbias_journal EVENT key val
  …`), and `work`, `gate`, `polish`, `promote` and `chat` each write to the
  run's journal through it; a command started inside a `work` run writes to
  that run's file (`bash docs/tests/test-run-journal.sh`).
- [x] Every AI session started through `sprintbias_run` or
  `sprintbias_run_interactive` writes one `session_started` and one
  `session_ended` event with the same keys for Claude and Grok: command,
  step, task, provider, model, mode, pid and log path; the end adds exit code
  and seconds. Emit mode writes none (`bash docs/tests/test-run-journal.sh`,
  one case per provider stub).
- [x] A task that lands writes one `task_landed` event with its folder and its
  Proof line (`bash docs/tests/test-run-journal.sh`).
- [x] `./sprint.sh agents` lists a live harness session from the journal (a
  `session_started` with no `session_ended` whose pid is alive), with its
  task, step, provider and model, for Grok as for Claude
  (`bash docs/tests/test-agents.sh`, a journal fixture with a live stand-in
  pid).
- [x] `DOCUMENTATION.md` describes the journal in one short section: where it
  lives, one line per event, and each event's keys, so an agent reads it
  without the code (`./sprint.sh validate --docs`).
- [x] The existing readers still pass: `sprintbias_run_live` and resume
  (`bash docs/tests/test-work-resume.sh`, `bash docs/tests/test-dep-work.sh`).
- [x] Edge cases, one check each in `bash docs/tests/test-run-journal.sh`:
  a value holding quotes, backslashes, a newline or a tab still writes one
  valid JSON line (malformed); an unwritable `docs/tmp/` leaves the command's
  exit code and output unchanged; two sessions writing at once leave whole
  lines only (many); a command run twice opens two journals (again); an
  older `run-work-*.jsonl` with no session events still reads in `agents`
  and resume (after); every event name the code writes appears in the
  `DOCUMENTATION.md` section (round trip).

## Signoff (human)

- [ ] During a live `./sprint.sh work` on Grok, `./sprint.sh agents` in a
  second terminal shows the Grok worker with its task and step.

## Notes

- Decided: one JSONL journal per run is the session log every agent reads,
  and the provider's raw stream (`docs/tmp/log-*.json`) stays as the detail
  behind it, because the journal is small, uniform and already read by
  resume.
- Decided: the session events are written in `sprintbias_run` and
  `sprintbias_run_interactive` (lib.sh), around the
  `sprintbias_provider_exec` / `sprintbias_provider_interactive` call,
  because every AI session on both providers passes through those two.
- Decided: a command run outside `work` opens its own journal
  `docs/tmp/run-<command>-<time>-<pid>.jsonl`, and a command run inside a
  `work` run reuses `_SPRINTBIAS_RUN_JOURNAL`, because one run should read as
  one file.
- Decided: `agents` reads the journals for harness sessions and keeps Claude
  Code's registry for interactive Claude sessions, because a process-name
  scan guesses where the journal knows the task and step.
- Decided: event names stay plain snake_case words and every value stays a
  JSON string, as `_journal` writes today, because the current readers
  depend on that shape.
- Decided: writing the journal never fails or slows a command; a write error
  is dropped, as `_journal` does today.
- Decided: the journal opens on its first write, named from the running
  command (`basename $0` without `.sh`), so `gate`, `polish`, `promote`,
  `chat` and every other command that starts an AI session journal through
  `sprintbias_run` without setup of their own, because one writer beats five
  call-site openers.
- Decided: `work` passes its journal to the commands it starts through an
  exported variable distinct from `_SPRINTBIAS_RUN_JOURNAL`, because
  `work.sh` unsets that one on entry so the pipeline's per-round file is not
  inherited by later rounds.
- Decided: the session `pid` is the shell running the session (`$BASHPID`
  at the launch), because the CLI's own pid is not known before it starts
  and that shell lives exactly as long as the session; `agents` treats a pid
  whose process started after the event's `ts` as reused (as `started_after`
  does today).
- Decided: `step` and `task` come from the caller (work passes the task
  basename and its step: worker, resume, land check; gate, polish and
  promote pass theirs), and `model` is the `--model` argument or, without
  one, the model the profile resolves; a key with no value is written as
  `""`, never left out, because every reader then sees one shape.
- Decided: `log` is the provider stream file when the caller keeps one
  (work's `docs/tmp/log-*.json`), else `""`, because sessions that print to
  the terminal keep no file.
- Decided: a session killed before it ends (timeout, kill -9) leaves only
  `session_started`; readers count it ended once its pid is gone, because a
  trap cannot run on kill -9.
- Decided: `task_landed` is written where `work` routes a task to review/
  with a Proof line (`_land_completed`, and the already-promoted branch),
  next to the existing `routed` event, which stays for the pipeline and
  resume, because landed means review/ plus a proof line.
- Decided: `agents` reads the current project's `docs/tmp/run-*.jsonl`
  (and the remote host's, under `--collect`), and a Claude row whose process
  descends from a journal session's pid is shown once, as the journal row,
  because the journal knows the task and step.
- Decided: values are escaped for quotes, backslashes and control characters
  (newline, tab, CR), fixing `_journal`, which today escapes only quotes and
  backslashes, because one newline in a value breaks the JSONL line.
- Consequence: the run journal becomes a documented read surface in
  `DOCUMENTATION.md` (`docs/tmp/run-<command>-<time>-<pid>.jsonl`, its events
  and keys) that agents on either provider read, was an undocumented
  `work`-only file, because the files are the source of truth for handoff.
- Consequence: `./sprint.sh agents` lists `work`, `gate`, `polish`,
  `promote` and `chat` AI sessions on Grok and Claude with their task and
  step, was Claude Code registry sessions only, because a Grok worker was
  invisible.
- Decided: `docs/guides/provider-reality.md` KU-19b gets a dated line that
  `agents` now sees harness Grok sessions through the journal (crew
  members started outside a harness command stay open there), because
  CONTRIBUTING step 3 keeps provider behavior in step there.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/agents.py
docs/sprintbias/scripts/pipeline.sh
DOCUMENTATION.md
docs/tests/test-agents.sh
docs/tests/test-work-resume.sh
docs/tests/test-dep-work.sh
docs/sprintbias/scripts/gate-lib.sh
docs/guides/provider-reality.md

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual; gains the journal section), `docs/guides/provider-reality.md` (Claude/Grok behavior; KU-19b on Grok sessions in agents), `docs/guides/running-tests.md` (unit-script contract for the new test), `docs/sprintbias/help/_registry` (agents' catalog entry; no new command or flag), `CONTRIBUTING.md` (surfaces kept in step, CHANGELOG bullet)
**Standards:** `CONTRIBUTING.md` → ## Making a change step 3 (provider behavior → provider-reality), `docs/guides/running-tests.md` → unit-script contract (stub CLI, no AI), `docs/sprintbias/guides/doc-style.md` (the manual section); the data shape follows the closest example, today's `_journal` in `work.sh` (flat object, `ts` and `event` first, string values).
**Terms:**
- None. (The project map lists no glossary; "run journal" is the manual's word once this lands.)
**Conflicts:**
- `_journal` escapes only quotes and backslashes, against one valid JSON object per line → the shared writer escapes control characters too (Decided above).
- `work.sh` unsets `_SPRINTBIAS_RUN_JOURNAL` on entry, against "a command started inside a `work` run writes to that run's file" → a distinct exported variable carries the run's journal to children (Decided above).
- provider-reality KU-19b says plan check and agents cannot see a Grok member → harness Grok sessions become visible here; crew members started by hand stay open in KU-19b, recorded as a dated line.

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/agents.py, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/gate.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/chat.sh, DOCUMENTATION.md, docs/guides/provider-reality.md, docs/tests/test-run-journal.sh, docs/tests/test-agents.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `work.sh:1523-1554` writes a JSONL run journal through a local `_journal`
  (flat string values, `run` with pid, `task_started`, `routed`, `crashed`,
  `follow_on`, `run_end` on EXIT); `pipeline.sh:136-157` names it per round
  and scores rounds from it; `lib.sh:2186` `sprintbias_run_live` reads
  `task_started`/`run`/`run_end` from `docs/tmp/run-work-*.jsonl`.
- `sprintbias_run` (`lib.sh:5835`) and `sprintbias_run_interactive`
  (`lib.sh:5958`) are the two launchers every AI session passes through
  (work's worker at `work.sh:1589/1597` included); both route emit mode
  first, so the emit-writes-none rule has one natural spot.
- None of the session events, `task_landed`, a shared `sprintbias_journal`,
  journals for gate/polish/promote/chat, a journal reader in `agents.py`
  (registry + `claude` process scan only) or a `DOCUMENTATION.md` journal
  section exists. `docs/tests/test-run-journal.sh` does not exist yet.

### Remaining work
- Move the writer to `lib.sh` as `sprintbias_journal`, lazy-open per command,
  inherit a `work` run's file, escape control characters; `work.sh` calls it.
- Write `session_started`/`session_ended` in both launchers (exec and
  interactive, not emit) with command, step, task, provider, model, mode,
  pid, log; end adds exit code and seconds; callers pass step and task.
- Write `task_landed` with folder and Proof line where work lands a task.
- `agents.py` lists live journal sessions (pid alive, not reused), deduped
  against Claude rows; fixture case in `test-agents.sh`.
- New `docs/tests/test-run-journal.sh` with Claude and Grok stub cases and
  the edge cases above; `DOCUMENTATION.md` section; provider-reality KU-19b
  dated line; CHANGELOG bullet; resume and dep-work tests stay green.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-11-27 · proof failed: bash docs/tests/test-run-journal.sh, bash docs/tests/test-agents.sh, bash docs/tests/test-work-resume.sh, bash docs/tests/test-dep-work.sh · exit 127 · failed all 3 runs

      bash: docs/tests/test-run-journal.sh,: No such file or directory

  Explained and fixed: the commands were passed as one comma-joined string, so bash read `test-run-journal.sh,` as a file name. `./sprint.sh proof 689` (the task's **Tests**) then passed.

## Completed

**Summary**: One shared writer in `lib.sh` (`sprintbias_journal`) now records every AI session's start and end in the same shape for Claude and Grok, `work` records each landed task with its Proof line, `./sprint.sh agents` lists live journal sessions, and `DOCUMENTATION.md` describes the file.

Tests run: `bash docs/tests/test-run-journal.sh` (63 pass, also 3 copies at once), `test-agents.sh` (72), `test-work-resume.sh`, `test-dep-work.sh` (111), `test-work-landing.sh` (197), `test-session-handoff.sh`, `test-grok-provider.sh`, `test-polish-routing.sh`, `test-promote.sh`, `test-chat.sh`, `test-plan-board.sh`, `test-live-progress.sh`, `test-live-progress.sh`, `test-lib-unused.sh`, `test-policy.sh`, `test-no-stale-refs.sh`, `test-manual-lean.sh`; `./sprint.sh validate --docs` and `--commands` clean.

### Decided
- Decided: fixed the session_started/session_ended pid is read with $(exec sh -c 'echo $PPID'), because under bash 3.2 (macOS) a plain command substitution journaled its own short-lived subshell, not the shell running the session
- Decided: fixed sprintbias_journal joins SPRINTBIAS_RUN_JOURNAL only when it is in this project's docs/tmp/ (or a relative docs/tmp/ path), because the pipeline and each round export an absolute journal path, so every test the run started in its own sandbox wrote its stub sessions into the live run's journal and the cost line read 1720 sessions / 66h AI for one 7h plan run
- Decided: callers name a session with the shell locals `SPRINTBIAS_SESSION_STEP`, `SPRINTBIAS_SESSION_TASK` and `SPRINTBIAS_SESSION_LOG`, never exported or set as a one-command prefix, because a prefix assignment on a function call exports the value to children, and a nested `./sprint.sh` would then inherit the wrong step.
- Decided: the journal's time stamp is taken once, when `lib.sh` loads, because a session started in a `$(…)` subshell then names the same file as its parent (same `$$`, same time), so one command reads as one file.
- Decided: the session `pid` comes from `sh -c 'echo $PPID'`, because macOS bash 3.2 has no `$BASHPID`.
- Decided: work's steps are `worker`, `resume`, `land check` and each landing step's name (`breaker`, …); gate writes `gate` / `gate report`, polish `audit <mode>`, `audit salvage`, `polish lane`, `polish repair`; promote `acceptance`; chat `chat`, because each names the step the person sees in that command's output.
- Decided: `task_landed` is also written for a stalled task that already had ## Completed and a Proof line and is routed to review/ (`stalled-complete`), because it lands the same way.
- Decided: `agents` reads `docs/tmp/run-*.jsonl` under the current folder and under each Claude Code session's cwd (so `--collect` on a remote host finds its projects), and skips journals untouched for 7 days. A journal row takes context tokens and model from a Claude row running under it, because one row should hold everything known about the session.
- Decided: `test-agents.sh` runs `agents.py` from its temp folder, because a live run journal in the developer's checkout must not change the counts it checks.
- Decided: the manual's `## Learn more` table is cut and its guides pointer joins the Commands intro, to make room for the journal section under the 3,900-word cap (`test-manual-lean.sh`), because help and `learn` are already in the command list.
- Decided: the journal writer joins `SPRINTBIAS_RUN_JOURNAL` only when it sits in this project's `docs/tmp/`, because a test the run started in its own sandbox inherited the run's absolute path and its stub sessions inflated the cost line (1720 sessions in one 7h run); `bash docs/tests/test-run-journal.sh` holds it. (polish lane 1)
- Decided: the session `pid` is read with `$(exec sh -c 'echo $PPID')`, because on bash 3.2 a plain command substitution journaled its own short-lived subshell instead of the shell running the session; `bash docs/tests/test-run-journal.sh` holds it. (polish lane 1)
- Consequence: the run journal becomes a documented read surface in `DOCUMENTATION.md` (`docs/tmp/run-<command>-<time>-<pid>.jsonl`, its events and keys) that agents on either provider read, was an undocumented `work`-only file, because the files are the source of truth for handoff.
- Consequence: `./sprint.sh agents` lists `work`, `gate`, `polish`, `promote` and `chat` AI sessions on Grok and Claude with their task and step, was Claude Code registry sessions only, because a Grok worker was invisible.

### Assumptions
- The live Grok signoff assumes Grok Build's CLI runs under the shell that wrote `session_started` (true for both profiles' exec and interactive paths); the stub tests prove the journal and the `agents` reading, not a real Grok session.

### Edges found
- malformed: `_journal` escaped only quotes and backslashes. A newline, tab or CR broke the JSONL line. Now escaped, and other control bytes are dropped.
- unwritable: the old `>> file 2>/dev/null` order printed bash's redirect error before the 2>/dev/null took effect. Writes are now wrapped in `{ …; } 2>/dev/null`.
- again/subshell: a session in a `$(…)` subshell would have opened a second journal for the same command. Fixed by fixing the time at load.
- neighbors: the run-all flake task 688 reported for this test ("gate: a gate session for task 21", an empty journal path) came from an early copy that ran `gate` on a task already READY, so gate skipped it. The test now runs `gate --force`. A reply to that session failed (its socket was gone).
- neighbors: `test-ku19b-grok-stall`, `test-live-progress`, `test-dep-work` and `test-work-landing` failed only while 14 tests ran at once beside another full suite. Each passes alone.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/agents.py
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/gate.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/promote.sh
- docs/sprintbias/scripts/chat.sh
- DOCUMENTATION.md
- docs/guides/provider-reality.md
- docs/tests/test-run-journal.sh
- docs/tests/test-agents.sh
- CHANGELOG.md

**Proof**: 2026-11-27 · bash docs/tests/test-run-journal.sh; bash docs/tests/test-agents.sh; bash docs/tests/test-work-resume.sh; bash docs/tests/test-dep-work.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
