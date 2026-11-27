# Task 649: A worker that keeps sending events runs past the attempt cap; only a silent stream is stopped

**Feature**: none
**Created**: 2026-11-22
**Docs**: docs/guides/provider-reality.md
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-live-progress.sh, docs/tests/test-run-interpret.sh
**Refined**: 0
**Reworked**: 0

## Problem

`docs/sprintbias/cli/claude.sh` wraps every CLI attempt in
`gtimeout -k 10 "$SPRINTBIAS_ATTEMPT_TIMEOUT"` (1800 s by default). The cap
is there to end a wedged stream that sends nothing, but it times the whole
attempt. So a healthy worker running one long command (a full suite, a long
build) is killed while its stream still sends `tool_progress` heartbeats every
30 s. The kill reads as a transient failure: the session resumes without the
command, and after the last retry the task lands `failed` (exit 124). Seen on
#647, 2026-11-19, session 6e41b9aa, killed at 30:00 mid five-run loop.

## Done when (automated)

- [x] An attempt whose stream keeps sending events (heartbeats included) runs
  past the attempt limit and finishes normally: a stub `claude` on PATH
  (`SPRINTBIAS_CLI=claude`, so `cli/claude.sh` runs) emits one stream-json
  event a second for 6 s under `SPRINTBIAS_ATTEMPT_TIMEOUT=3`, and the task
  lands with one attempt and no retry line
  (`bash docs/tests/test-work-resume.sh`).
- [x] An attempt that sends no event for the limit is stopped and resumed, as
  the wedged-stream guard does today: the stub sends one event, then goes
  silent; the first attempt is stopped near 3 s, the retry line names the
  silence ("no stream event for 3s"), and the `--resume` attempt finishes
  (`test-work-resume.sh`, `SPRINTBIAS_RETRY_WAIT=0`).
- [x] Again and after: a stub that pauses 2 s between events under a 3 s limit
  is never stopped (each event resets the clock); `SPRINTBIAS_ATTEMPT_TIMEOUT=0`
  turns the guard off (`test-work-resume.sh`).
- [x] A stopped attempt leaves no CLI process behind and still reads as a
  transient failure (exit 124 into the existing classification)
  (`test-work-resume.sh`).
- [x] `WORK_TIMEOUT` stays the outer bound on a whole worker session
  (`test-work-resume.sh`, the existing Test 7 WORK_TIMEOUT cases still pass).
- [x] The Claude profile's neighbors still pass: `bash docs/tests/test-live-progress.sh`,
  `bash docs/tests/test-run-interpret.sh`, `bash docs/tests/test-cli-hooks.sh`.
- [x] `docs/guides/provider-reality.md` records the rule (attempt limit =
  silence on the stream, not wall clock) and a line that the Grok profile
  needs none: `cli/grok.sh` has no per-attempt cap or retry loop, so
  `WORK_TIMEOUT` alone bounds a Grok session.

## Signoff (human)

None.

## Notes

- The resume prompt and retry loop are in `claude.sh` around lines 239 to 440;
  the cap is built at lines 249-263 and applied at each of the three exec
  paths (filtered stream, raw stream-json via `tee`, buffered json).
- Lowest-cost shape: the stream reader already sees each event; a silence
  watchdog that it resets per event replaces the wall-clock `gtimeout`.
- `test-work-resume.sh` today runs the default profile (stub CLI); the new
  cases need a stub named `claude` on PATH with `SPRINTBIAS_CLI=claude`, as
  `test-audit-code.sh` does.
- Consequence: `SPRINTBIAS_ATTEMPT_TIMEOUT` now means seconds with no stream event before an attempt is stopped and resumed (default 1800, 0 = off), was seconds of wall clock per attempt, because a healthy worker running one long command was killed while its stream still sent heartbeats (#647). Log it under `### Changed` in `CHANGELOG.md`.
- Decided: keep the name `SPRINTBIAS_ATTEMPT_TIMEOUT` and its 1800 default, because existing overrides keep working and a wedged stream is still caught in the same 30 minutes.
- Decided: the silence rule covers every exec path in `claude.sh`; the buffered json path reads stream-json under the hood (as the filtered path already does) so it sees events, because audit and verdict calls run long too and a wall-clock cap left there would bring the same kill back.
- Decided: the watchdog is plain bash/python3 in the profile, so the GNU `timeout`/`gtimeout` requirement and its install warning go where nothing else uses them, because the guard no longer needs `-k`; leftover processes stay `sprintbias_kill_marked`'s job (#629).
- Decided: the stopped attempt returns 124, because the classification and retry message already key off it; the message names silence, not a wall-clock cap.
- Decided: Grok gets no watchdog, because its profile has no per-attempt cap to misfire; a line in `provider-reality.md` says so.

## References

docs/sprintbias/cli/claude.sh
docs/sprintbias/cli/grok.sh
docs/tests/test-work-resume.sh
docs/tests/test-audit-code.sh
docs/guides/provider-reality.md

## Grounding

**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns; KK-19c and the 2026-11-18 incident name this cap), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps: provider behavior → provider-reality.md, user-facing change → CHANGELOG.md)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (again and after: an event resets the clock; empty: limit 0 = off), `CONTRIBUTING.md` → Making a change step 3 (provider behavior recorded in provider-reality.md)
**Terms:**
- None.
**Conflicts:**
- `provider-reality.md` KK-19c describes the chain as `bash → gtimeout → claude → zsh` and the 2026-11-18 entry calls the cap "wall-clock" → the work updates both to the silence rule in the same change, since provider behavior changes there.
- The task named `test-work-resume.sh`, which runs the default profile and never reaches `cli/claude.sh` → the new cases run the Claude profile with a stub `claude` on PATH.

**Touching:** docs/sprintbias/cli/claude.sh, docs/tests/test-work-resume.sh, docs/guides/provider-reality.md, docs/guides/claude-provider-tier.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/cli/claude.sh:249-263` builds a wall-clock `gtimeout -k 10 $SPRINTBIAS_ATTEMPT_TIMEOUT` prefix applied to all three exec paths (lines ~304, ~317, ~328); nothing resets it per event.
- Exit 124/137 is already classified transient with `timed_out=1` (claude.sh ~375) and resumed via `--resume`; the retry message says "wall-clock cap (wedged stream)".
- `cli/grok.sh:18-19` states the transient loop and wall-clock timeout are intentionally not ported; `provider-reality.md` has no line on it.
- `WORK_TIMEOUT` (work.sh:1449, `sprintbias_run_bounded`) is separate and covered by `test-work-resume.sh` Test 7.
- `test-work-resume.sh` uses the default profile only; no test runs claude.sh's attempt cap.

### Remaining work
- Replace the wall-clock cap with a per-event silence watchdog on every claude.sh exec path; stopped attempt returns 124 and leaves no CLI process.
- Retry message names the silence limit.
- Add Claude-profile cases to `test-work-resume.sh`: heartbeats past the limit finish, silence is stopped and resumed, a near-limit gap is not stopped, 0 = off.
- Update `provider-reality.md` (rule, KK-19c chain, Grok needs none) and a `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The Claude profile's per-attempt limit is now silence on the stream: a python3 watchdog relays each attempt's output, resets its clock on every event, and stops (124, resumed) only an attempt that sends nothing for `SPRINTBIAS_ATTEMPT_TIMEOUT` seconds.

Tests run: `bash docs/tests/test-work-resume.sh` (Test 9 new; Tests 1–8, incl. Test 7 WORK_TIMEOUT, still pass), `bash docs/tests/test-live-progress.sh`, `bash docs/tests/test-run-interpret.sh`, `bash docs/tests/test-cli-hooks.sh`, `bash docs/tests/test-audit-code.sh`, `bash docs/tests/test-session-handoff.sh` (no-python3 path), `./sprint.sh validate --commands`.

**Proof**: 2026-11-22 · bash docs/tests/test-work-resume.sh · pass

### Decided
- Consequence: `SPRINTBIAS_ATTEMPT_TIMEOUT` now means seconds with no stream event before an attempt is stopped and resumed (default 1800, 0 = off), was seconds of wall clock per attempt, because a healthy worker running one long command was killed while its stream still sent heartbeats (#647). Logged under `### Changed`.
- Decided: one python3 watchdog (`_SPRINTBIAS_WATCH_PY`) replaces both `gtimeout` and the old stream filter, so each attempt costs one helper process; it relays raw (stream-json callers) or hands back the one result line (json callers, narrating when streaming is on), because one reader of the stream is simpler than a reader plus a timer.
- Decided: buffered json calls run stream-json under the hood when python3 is present; when the stream has no result line the watchdog hands back the whole stream, so a stopped attempt still shows its session id and resumes instead of starting over.
- Decided: on silence the watchdog stops the CLI's whole tree (TERM, `SPRINTBIAS_KILL_GRACE`, KILL) and exits 124; exit 137 no longer reads as the guard, because only the watchdog's 124 means a stopped stream.
- Decided: the GNU `timeout` lookup, the OS detection and the install warning are deleted, because nothing else used them.
- Decided: a CLI that exits while a process it started still holds its stdout ends the relay at once (within 1 s), instead of waiting for that process.
- Decided: a malformed `SPRINTBIAS_ATTEMPT_TIMEOUT` reads 1800; without python3 an attempt runs unwatched (as before without `gtimeout`).
- Decided: Grok gets no watchdog; `provider-reality.md` KK-19d and KU-32 say `WORK_TIMEOUT` alone bounds a Grok session.

### Edges found
- Again and after: a 2 s gap under a 3 s limit is never stopped; each event resets the clock (Test 9).
- Empty: limit 0 lets a silent attempt run to its end (Test 9).
- Orphaned stdout: a descendant that keeps the CLI's stdout open after it exits no longer holds the attempt open.
- Signals: INT/TERM/HUP pass on to the CLI; a signal the caller ignored (a background job's INT) stays ignored for the CLI.
- Text output: a call with no `--output-format` sends nothing until it ends, so the limit acts as wall clock there, the same as before.

### Files changed
docs/sprintbias/cli/claude.sh
docs/tests/test-work-resume.sh
docs/guides/provider-reality.md
docs/guides/claude-provider-tier.md
CHANGELOG.md

## Test log
- `bash docs/tests/test-work-resume.sh` (full run, 2026-11-22): 33 failed, Tests 6 (Ctrl-C), 8 and 9 — `work.sh: line 133: sprintbias_fast_parallel: command not found`. #641 was moving that helper out of `lib.sh` into `gate-lib.sh` partway through the run; the failures are not from this change (Test 9 passed 18/18 against the tree before that edit). Told the #641 session.
- Rerun after #641 loaded `gate-lib.sh` in `work.sh`: `bash docs/tests/test-work-resume.sh` 223 passed, 0 failed.

