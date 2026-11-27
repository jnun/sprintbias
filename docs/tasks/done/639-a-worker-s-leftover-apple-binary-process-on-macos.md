# Task 639: A worker's leftover Apple-binary process on macOS is stopped too

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/provider-reality.md
**Plan**: 45
**From plan**: none
**Depends on**: 629
**Held**: none
**Dependents**: 656
**Parent**: 629
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

On macOS, `work` finds what a worker left running by the run mark in each
process's environment (#629), but macOS hides the environment of Apple's own
programs. A worker that backgrounds `bash docs/tests/run-all.sh` (or a bare
`sleep`) and exits leaves a process with nothing visible tying it to the run,
so it can still outlive the run, the way #478's suite did.

## Done when (automated)

- [x] After `work` runs a task with a stub CLI that starts a long `/bin/sleep`
  (a unique marker in its arguments) from a shell in its own session and then
  exits, no process with that marker remains once `work` prints its summary
  (`bash docs/tests/test-work-landing.sh`), on macOS and Linux.
- [x] A process another session started is never stopped by that cleanup
  (`test-work-landing.sh`: a marked-looking `sleep` started outside the run
  survives it).

## Signoff (human)

None.

## Notes

- KU-34 in `docs/guides/provider-reality.md` holds what is proved: Claude
  Code's Bash tool shell leads its own session and gets no inherited fds;
  GNU `timeout` moves the CLI into its own process group; `ps -E` hides Apple
  binaries' environment (SIP), copies included.
- Lead: Claude Code's shell-prefix setting (check its docs for the current
  name) wraps each tool command; the wrapper can record its process group in
  a run file, and cleanup then kills those groups (`kill -- -PGID`), which an
  orphan keeps unless it calls `setsid` itself. Grok Build needs its own probe.
- Grok Build's tool-shell shape (group, session, fds) is unproven.
- Decided: the stub CLI in the test reaches the cleanup through the same hook the real Claude CLI gets (the wrapper or run file the fix adds), not a test-only path, because the test must prove the mechanism `work` ships.
- Decided: a person's own shell-prefix setting, when set, still runs inside the wrapper, because the project's settings belong to the person.
- Decided: when this is proved, KU-34's Claude part moves to KK-19c in `docs/guides/provider-reality.md`, because provider behavior is recorded there (CONTRIBUTING.md step 3).
- Decided: Grok Build's tool-shell probe is out of scope, because its shape is unproven and needs a live probe of its own; filed as #660.

## References

docs/sprintbias/lib.sh (`sprintbias_run_mark`, `_sprintbias_marked_pids`, `sprintbias_kill_marked`)
docs/sprintbias/scripts/work.sh (`_stop_run`, the parallel pool's reaps)
docs/sprintbias/cli/claude.sh (`sprintbias_provider_exec`)
docs/guides/provider-reality.md (KK-19c, KU-34)

## Grounding

**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns: KK-19c, KU-34), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps: provider behavior updates provider-reality.md).
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (provider or dual-host behavior → provider-reality.md); `docs/sprintbias/guides/test.md` → Edge cases.
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/tool-shell.sh, docs/tests/test-work-resume.sh, docs/tests/lib-pty.sh, docs/guides/provider-reality.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/lib.sh`: `sprintbias_run_mark`, `_sprintbias_marked_pids` (Linux `/proc/PID/environ`; macOS `ps -E`), `sprintbias_kill_marked`; `work.sh` calls it on every end (`_stop_run`, parallel pool reaps) (#629, done).
- `docs/tests/test-work-landing.sh` Test 6 (in `test-work-resume.sh` until #656) proves cleanup for python3 children (plain, TERM-ignoring, own session) on clean, crash, Ctrl-C, TERM, breaker and parallel runs. It skips on systems that hide python3's environment and never covers an Apple binary.
- Linux already catches `/bin/sleep` through `/proc`; macOS does not (KU-34 STILL OPEN).

### Remaining work
- A way to reach a macOS orphan with no visible mark (Notes lead: record each tool shell's process group in a run file through Claude Code's shell-prefix wrapper, then kill those groups on every end).
- Test 6 case: the stub starts `/bin/sleep` with a unique marker from a shell in its own session and exits; no such process is left after the summary (macOS and Linux).
- Test 6 case: a marker-looking `sleep` started outside the run survives the cleanup.
- KK-19c / KU-34 in `docs/guides/provider-reality.md` updated with what is proved.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place: lib.sh cut under its line cap (dead interpreter fallback removed), test-work-parallel.sh timing checks made load-safe; no fix task needed.
- 2026-11-25 · sent back: Decided: a nested run adds its record to the outer run's — fail (`docs/sprintbias/lib.sh:294-297` with `scripts/tool-shell.sh:16-19`). → fix #665



## Completed

**Summary**: Each AI tool command in a `work` run now goes through a shell prefix (`scripts/tool-shell.sh`). The prefix records the command's process group, and the run's cleanup stops what is left in those groups. On macOS this reaches leftover Apple programs such as `/bin/sleep`, whose environment, and so whose run mark, is hidden.

Tests run: `bash docs/tests/test-work-resume.sh` (282 passed, macOS; its #639 cases also pass on Debian bookworm), `test-lib-pty.sh`, `test-work-parallel.sh`, `test-proof-loop.sh`, `test-edge-cases.sh`, `test-heartbeat.sh` (all pass), `./sprint.sh validate --commands` (pass). Negative control: with the prefix export turned off, the new "no /bin/sleep left" checks fail on macOS. Live proof: a real `claude -p` (haiku) that backgrounded `/bin/sleep` under the hook left a recorded group, and the cleanup stopped the sleep, also with a hook path that contains a space.

### Decided
- Decided: the hook is the `CLAUDE_CODE_SHELL_PREFIX` environment variable, set in `sprintbias_mark_env` wherever a run is marked (`sprintbias_run_bounded`, `work.sh`'s sequential job and both parallel-pool jobs), not in `cli/claude.sh`. That way every Claude call inside a run gets it, and the test's stub reaches it the same way the real CLI does. Grok ignores the variable.
- Decided: the hook records a group only when it leads that group (pgid = its pid). The cleanup stops only members that started after the mark was made and are outside the cleaning shell's own group. This keeps a host that does not give its tool shell a new group from recording the terminal's group, and keeps a reused pgid from reaching an older process.
- Decided: `SPRINTBIAS_RUN_GROUPS` is a colon-separated list, and a nested run adds its file to the outer run's. Either cleanup then reaches the inner run's tool shells. Each record is read and removed by the cleanup.
- Decided: a person's own prefix from the environment is kept in `SPRINTBIAS_USER_SHELL_PREFIX` and run by the hook with the command, because their settings belong to them. With none set, the hook runs the command with `$SHELL -c` (bash or zsh), else `/bin/bash -c`.
- Decided: a prefix set in a Claude settings file's `env` is out of scope. It replaces the run's prefix (proved live), and handling it needs a `--settings` path and a reading of the person's settings files; filed as #664.
- Decided: `cli/claude.sh` needed no change, so it came off **Touching**. `docs/tests/lib-pty.sh` went on, because it copies `_sprintbias_marked_pids` by name and now also needs `_sprintbias_mark_since` and `_sprintbias_young_procs`.

### Edges found
- Host behavior: Claude Code runs hooks (PreToolUse, Stop) through the shell prefix too; each one records a short-lived group, which is harmless.
- Precedence: a settings-file `env` `CLAUDE_CODE_SHELL_PREFIX` replaces the process environment's (#664).
- again and after: a recorded group's pgid freed when its tool command ended and taken by another program later in a long run (the pid space wraps) was stopped by the cleanup; the hook now also records the leader's start time (`#GROUP START`), and a group whose live leader started at another time is left alone (`test-work-landing.sh`, "reused pgid").
- round trips: a person's own `CLAUDE_CODE_SHELL_PREFIX` at a path with a space (as Claude Code runs it outside a run) was word-split by `tool-shell.sh` and every tool command failed with 126; a prefix that names one executable file now runs as is (`test-work-landing.sh`, "own prefix at a path with a space").
- Platform: on Debian, `test-work-resume.sh` Test 8 fails 4 checks with or without this change (filed as bug #9, `docs/bugs/9-on-debian-test-work-resume-sh-test-8-fails-4-check.md`).

### Doc follow-ups
- `docs/project.md` — under ## Known edges, add: a macOS worker leftover that is an Apple binary (`/bin/sleep`, `/bin/bash run-all.sh`) is reached only through the tool-shell group record (#639). Refresh with `./sprint.sh profile`.

### Files changed
- docs/sprintbias/scripts/tool-shell.sh
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/tests/test-work-resume.sh
- docs/tests/lib-pty.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

### Rules checked
- Done when 1: no marked `/bin/sleep` left after the summary — pass (`docs/tests/test-work-resume.sh:730-768`). The stub starts its tool shell in its own session through `CLAUDE_CODE_SHELL_PREFIX`, the same hook the real CLI gets, and the test checks `tool_left` for `--jobs 1`, `--jobs 2` and a person's own prefix. The task records a negative control and a Debian run.
- Done when 2: a look-alike started outside the run survives — pass (`docs/tests/test-work-resume.sh:746-748,761-762`). Only recorded groups are stopped, only members started since the mark, and never the cleaner's own group (`docs/sprintbias/lib.sh` `_sprintbias_group_pids`).
- Cleanup runs on every end (clean, crash, signal, timeout, parallel reaps) — pass (`docs/sprintbias/scripts/work.sh:2233-2244,2559,2663,2702`; `lib.sh:1174-1194`). `sprintbias_kill_marked` reads the group record for each mark.
- Decided: the hook lives in `sprintbias_mark_env`, not `cli/claude.sh` — pass (`lib.sh:289-298`).
- Decided: a person's own environment prefix still runs inside the hook — pass for a single run (`tool-shell.sh:16-20`, tested with "own prefix").
- Decided: a nested run adds its record to the outer run's — fail → #665
- Shipped file carries no dev rules (`ship.sh`, `src/`, CONTRIBUTING, "this repo") — pass (`docs/sprintbias/scripts/tool-shell.sh:1-22`).
- Provider behavior recorded in `provider-reality.md`; KU-34's Claude part moves to KK-19c — pass (`docs/guides/provider-reality.md:77,173`). #664 and #660 are named.
- Tests that copy lib functions by name stay in step — pass (`docs/tests/lib-pty.sh:33` adds `_sprintbias_mark_since` and `_sprintbias_young_procs`).
- CHANGELOG has one plain-language user-facing bullet — pass (`CHANGELOG.md:21`).
- Bash 3.2 compatibility of the new shell code (`read -ra`, `${g// /}`, no `BASHPID`) — pass (`tool-shell.sh:11-14`).

**Proof**: 2026-11-25 · bash docs/tests/test-work-resume.sh · pass
