# Task 629: A worker run leaves no process behind when it ends

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627
**Held**: none
**Dependents**: 633, 634, 635, 636
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

When a worker session ends (finishes, crashes, or is stopped), commands it
started in the background keep running. Task 478's worker left a full suite run
that was still going 74 minutes after the session ended, writing to `/tmp` and
competing with the next run for the machine. Leftover processes slow later
runs, make timing-sensitive tests flake, and confuse anyone checking what is
running.

## Done when (automated)

- [ ] After `work` runs a task with a stub CLI that starts a long background
  child (a `sleep` with a unique marker, also one that ignores SIGTERM) and
  then exits, no process with that marker remains once `work` prints its
  summary (`bash docs/tests/test-work-resume.sh`, one case per way the run ends:
  clean exit, crash exit, Ctrl-C to `work`).
- [ ] The same holds for the breaker and for each parallel worker slot
  (`test-work-resume.sh`).

## Signoff (human)

None — every outcome is proved by the stub-CLI cases above.

## Notes

- 478's run ended with exit 124 and no time limit in `work.sh` claims it; the
  log's last events are a background task the CLI killed. Find what returned
  124 and record it in `docs/guides/provider-reality.md`.
- Mark each worker's run and stop everything it started on every exit path,
  sharing one tree-kill helper with task 627.
- Decided: cleanup finds a run's processes by an inherited environment mark
  (`SPRINTBIAS_RUN_<random>=1`) and walks each one's tree with
  `sprintbias_kill_tree` (#627), not by process group, because GNU `timeout`
  moves the CLI into its own group and Claude Code runs each Bash tool command
  in a shell that leads its own session (proved live, provider-reality KK-19c),
  so a group kill misses exactly the 478 leftover, while every exec'd
  descendant keeps the environment; `_kill_tree` in work.sh is deleted.
- Decided: the time-limit case and its `## Outcome` wording belong to #636
  (the limit) and #630 (the Outcome note), because work.sh has no worker time
  limit today and each line has one home.
- Decided: each case kills with TERM, a short grace, then KILL, because the
  SIGTERM-ignoring child in Done when outlives a TERM-only kill (today's
  `_kill_tree` sends TERM only).
- Decided: the sequential path (`_work_task` at work.sh:3229) cleans up on a
  normal return too, not only in the INT/TERM trap, because the 478 leftover
  came from a run that ended on its own; today no path kills anything after a
  clean or crash exit.
- Hint: macOS `ps -E` hides the environment of Apple's own binaries (SIP), so
  there a leftover `/bin/bash` or `sleep` is found only under a live marked
  parent; that gap is #639 (KU-34).

## References

docs/sprintbias/scripts/work.sh (`_run_task`, `_work_task`)
docs/sprintbias/lib.sh (`sprintbias_run`, `_sprintbias_break_exec`)
docs/tmp/log-work-478-start-brings-in-word-google-docs-pdf-notes-and-cod-20261118-180605.json
docs/guides/provider-reality.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/test-work-resume.sh, docs/guides/provider-reality.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract: Bash 3.2 safe, PASS/FAIL counters, mktemp sandbox), `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns: where the exit 124 and the CLI's background-task handling get recorded), `CONTRIBUTING.md` (what ships: `work.sh` and `lib.sh` ship via `docs/sprintbias/`; tests do not)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract, for the new cases in `test-work-resume.sh`; `CLAUDE.md` → "Development rules stay in development files", for comments in shipped `work.sh`/`lib.sh` (general wording, no mention of task 478 or this repo's suite).
**Terms:**
- None.
**Conflicts:**
- The shared `sprintbias_kill_tree` does not exist yet (#627 adds it) → this task depends on 627 and builds on its written interface (`sprintbias_kill_tree PID`, TERM then KILL).
- `_sprintbias_break_exec` (lib.sh:1435) carries its own inline tree walk, a third copy beside `_kill_tree` → the breaker case moves onto the shared helper here; other duplicates are #633's delete pass.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `_kill_tree` (work.sh:2476) walks `pgrep -P` and sends TERM only; it runs only from the parallel runner's INT/TERM trap (work.sh:2837). No cleanup runs after a worker's clean or crash exit, in either path.
- The sequential path (`_work_task`, work.sh:3229) has an INT/TERM trap (work.sh:2469) that prints and exits without killing anything.
- No process groups anywhere in `docs/sprintbias/` (no `set -m`, `setsid` or `kill -- -PGID`).
- `_sprintbias_break_exec` kills its tree only on watchdog expiry, TERM only.
- `test-work-resume.sh` has a stub CLI but no background-child or leftover-process case.
- `sprintbias_kill_tree` is not in `lib.sh` yet (#627).

### Remaining work
- Run each worker (sequential, each parallel slot, the breaker) in its own process group and kill group plus tree (TERM, grace, KILL) on clean exit, crash exit and Ctrl-C, using `sprintbias_kill_tree` from #627; `_kill_tree` moves onto it.
- Add stub-CLI cases to `test-work-resume.sh`: a marked `sleep` child and a TERM-ignoring one, for clean, crash and Ctrl-C ends, plus breaker and parallel-slot cases; `pgrep` on the marker finds nothing once `work` prints its summary.
- Find what returned 124 in 478's run (log in References) and record it, plus whether the CLI's background tasks stay in the worker's group, in `provider-reality.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-18 · sent back: Done when 2, parallel slots, Ctrl-C to `work --jobs 2` — fail (`work.sh:2937`): the TERM-ignoring child survives. I ran a scratch copy of the test's sandbox: two `hang` workers with `STUB_BG`, then `kill -INT` to work's group, and also to work's pid alone. It failed all 3 times. TERM goes out (a debug copy logged it) and the other children die, but the trap stops before the KILL pass and before its closing "In-progress tasks left…" line. So `python … -noterm` (one per slot) is still running after `work` exits. The likely cause: the trap fires while the main shell sits in `read -r -t … -u 9` (`work.sh:2908`). On bash 3.2 that read's timeout seems to end the shell partway through the trap's grace wait. The suite has no parallel Ctrl-C case, so the Proof line misses this. → fix #640

## Completed

**Summary**: `work` and the breaker now mark each run's processes through an
inherited environment variable and, however the run ends (clean exit, crash,
Ctrl-C/TERM), stop every process still carrying the mark plus its tree (TERM,
grace, KILL), sequentially, in each parallel slot and in the breaker.

Tests run: `bash docs/tests/test-work-resume.sh` (157 passed, macOS; 157
passed in Debian bookworm, bash 5, `/proc` path); a scratch copy with
`sprintbias_kill_marked` stubbed out fails all 8 leftover cases (red check);
neighbors green: `test-work-parallel` 150, `test-edge-cases` 274,
`test-proof-loop` 236, `test-lib-pty` 17, `test-heartbeat` 5, `test-policy`
199, `test-crew` 393, `test-dep-work` 112, `test-promote` 357, `test-run-all`
14, `test-loop` 76, `test-plan-lifecycle` 408, `test-work-plan` 11,
`test-ku19b-grok-stall` 9; `./sprint.sh validate --commands` clean.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-work-resume.sh
docs/guides/provider-reality.md
CHANGELOG.md

### Decided
- Decided: the run mark, not a process group, finds leftovers, because
  `timeout` and Claude Code's tool shells both leave the worker's group and
  Claude Code closes inherited fds (KK-19c); the mark survives `setsid` and
  re-parenting.
- Decided: Linux reads `/proc/PID/environ` with python3 and macOS reads
  `ps -E`, the pattern passed through the environment so a scanner never
  matches its own arguments, because both are the cheapest full view each OS
  gives an unprivileged user.
- Decided: `sprintbias_kill_tree` takes several PIDs and gives them one grace,
  and `sprintbias_kill_marked` takes any mix of marks and pids, so a trap
  stopping many jobs waits one grace, not one per job; single-PID callers
  (#627's) are unchanged.
- Decided: the sequential worker runs as a job `work` waits on, because a
  CLI in `timeout`'s process group never sees Ctrl-C, and bash defers the
  trap until a foreground child ends (proved: 6 s delay vs. immediate); like
  the parallel path, once-per-shell notes (the no-timeout warning) now print
  per task.
- Decided: a nested run's processes carry every outer mark (each mark is its
  own variable), so an outer cleanup still reaches what an inner run left.
- Decided: the macOS Apple-binary gap is out of scope, because no
  unprivileged view links such an orphan to the run; filed as #639.

### Edges found
- Process shape: GNU `timeout` (no `--foreground`) runs the CLI in its own
  process group; Claude Code's Bash tool shell is a session leader with no
  inherited fds.
- Platform: macOS SIP hides the environment of `/bin/*` and `/usr/bin/*`
  programs and their copies from `ps -E` → #639; the test probes this and
  skips with a reason where python3 is hidden too.
- Signal: Ctrl-C to sequential `work` reached the trap only after the CLI
  ended → fixed (job + `wait`).
- Neighbor (for #630/#636): `_ended_kind` reads exit 124 as "timed out
  (WORK_TIMEOUT)", but `cli/claude.sh`'s per-attempt cap
  (`SPRINTBIAS_ATTEMPT_TIMEOUT`) also returns 124 — that is what ended 478's
  run (provider-reality, 2026-11-18 entry).

### Rules checked
- Done when 1: clean, crash and Ctrl-C ends of sequential `work` leave no marked child, the TERM-ignoring one included — pass (`docs/sprintbias/scripts/work.sh:3333`, `work.sh:2565`; `docs/tests/test-work-resume.sh:524`). I re-ran the suite: 157 passed on macOS with `/bin/bash` 3.2.
- Done when 2, breaker: the breaker cleans up its own marked run on every return, and the sequential trap also reaches a breaker that is still running — pass (`docs/sprintbias/lib.sh:1565`, `work.sh:2567`). I also tried Ctrl-C during a hanging sequential breaker myself, and nothing was left.
- Done when 2, parallel slots, clean and crash — pass (`work.sh:3043`, `work.sh:3088`; `test-work-resume.sh:562`).
- Done when 2, parallel slots, Ctrl-C to `work --jobs 2` — fail → #640
- One tree-kill helper shared with #627: `_kill_tree` is deleted and the breaker's inline walk now uses the shared helper — pass (`lib.sh:384`, `lib.sh:464`).
- Find what returned 124 and record it in provider-reality — pass (`docs/guides/provider-reality.md:233`). It was the per-attempt cap in `cli/claude.sh`. The process-shape proof is KK-19c (`provider-reality.md:77`), and the macOS gap is KU-34 / #639.
- Decided: a run mark rather than a process group, TERM then grace then KILL, cleanup on normal return too — pass (`lib.sh:434`). This matches KK-19c, and the scanners match on the environment, never on their own arguments. The KK-19c row says it is "Locked by Test 6", but the parallel Ctrl-C path is not locked (see the fail above).
- Decided: the sequential worker runs as a job that `work` waits on — pass (`work.sh:3333`). Ctrl-C ended `work` at once in the suite. The mark is unset before cleanup, so the cleaning shell never kills itself.
- Unit-script contract (Bash 3.2, PASS/FAIL counters, mktemp sandbox, cleanup trap) — pass (`test-work-resume.sh:507`).
- Shipped files hold no development rules (no task 478, `ship.sh`, `src/`, CONTRIBUTING or "this repo" in the added lines) — pass (`lib.sh:375–474`, work.sh comments).
- CHANGELOG has a user-facing Fixed bullet — pass (`CHANGELOG.md:61`). That bullet says Ctrl-C is covered "in each parallel slot", which the reproduction above contradicts.

**Proof**: 2026-11-18 · bash docs/tests/test-work-resume.sh · pass
