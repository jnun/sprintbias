# Task 882: The suite's CPU drops a third so every script stays under a minute and the suite under four

**Feature**: none
**Created**: 2026-12-11
**Plan**: 64
**From plan**: 64
**Depends on**: 881
**Dependents**: none
**Parent**: 881
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task 881 cut every slow suite script to 30 s or less run alone, and the suite went from 93 to 123 scripts. The full run is still CPU-bound: 330 s wall with 710 s user and 1061 s system time, so splitting cannot reach four minutes. The CPU is in the framework the scripts drive: work.sh, plan-check.sh and status start many processes per run. Polish, plan close and release wait on the suite.

## Done when (automated)

- [ ] Every test-*.sh in docs/tests/ finishes in under 60 s in a full `bash docs/tests/run-all.sh` at the default job count, read from the times it writes to docs/tmp/run-all-times.
- [ ] The full suite finishes in under 4 minutes wall at the default job count; `bash docs/tests/run-all.sh`.
- [x] The full suite stays green with the fewer process starts, and the run-all runner still checks out; `bash docs/tests/run-all.sh`, `bash docs/tests/test-run-all.sh`.
- [ ] A Claude session result is read by one python3 start, and a process sweep runs one `ps`; `bash docs/tests/test-work-parallel.sh` under the counting shims from ## Notes shows the drop against 742 python3 and 538 ps starts.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Run 881's full measurement on a quiet machine. On 2026-12-11 the last run started at load 28: a VM used about 210% CPU, Spotlight (mds_stores) about 200% while it indexed the suite's temp folders, and an Xcode build ran. Over budget in that run (seconds): test-polish-routing 90, test-validate-tasks 82, test-upgrade-layout 73, test-work-resume 67, test-work-pipeline-lock 64, test-setup-guard-update 62. Alone, each of these ran in 30 to 40 s.
- Where the framework's CPU goes, measured with counting shims on PATH (a shim's own body must call real binaries by absolute path, or it recurses into itself):
  - Each Claude session result is parsed by python3 three to four times (`last_result` in cli/claude.sh: 742 starts in one test-work-parallel run).
  - Each process sweep runs `ps -U` piped to awk (`_sprintbias_young_procs`, `_sprintbias_marked_pids` in lib.sh: 538 pairs in one test-work-parallel run).
  - The pulse reader starts one python3 per pulse (171).
  - plan-check.sh takes about 0.4 s per run and `sprint.sh status` about 0.9 s, mostly system time.
- Decided: cut process starts in those framework paths first (one python3 per session result, one ps per sweep), because system time is 60% of the suite's CPU and a fork costs the same in a user's project.
- test-session-handoff.sh runs a four-session stub per case; lib-session-handoff.sh's `STUB_LAND=1` makes it one session, once its resume-command assertions are checked.
- Decided: the timing outcomes are read from a run on a quiet machine (load under the CPU count), because 881's over-budget scripts ran 30 to 40 s alone and the 2026-12-11 excess came from other load.
- Decided: an orphaned child of a timed-out breaker is a clear-fix bug fixed in place in `_sprintbias_break_exec`/`sprintbias_run_bounded`, proved by `bash docs/tests/test-edge-cases-caps.sh`, because a leaked process costs CPU in a user's project too.
- An orphaned `sleep 30` stays after a stubbed hung breaker past BREAK_TIMEOUT (test-edge-cases-caps.sh). Check whether `_sprintbias_break_exec`'s timeout stops the child tree.

## References

docs/tasks/review/881-the-remaining-slow-suite-scripts-finish-in-under-a.md
docs/tests/run-all.sh
docs/guides/running-tests.md
docs/sprintbias/lib.sh
docs/sprintbias/cli/claude.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/result_pick.py

## Grounding

**Touching:** docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/cli/default.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/result_pick.py, docs/sprintbias/scripts/session-result.py, docs/tests/test-session-handoff.sh, docs/tests/test-session-result.sh, docs/tests/test-live-progress.sh, docs/tests/test-edge-cases-caps.sh, docs/guides/provider-reality.md, CHANGELOG.md, new tasks via ./sprint.sh newtask
**Uses:** docs/tests/test-work-parallel.sh, docs/tests/test-edge-cases-caps.sh, docs/sprintbias.conf
**Sources:** `docs/guides/running-tests.md` (test ladder and suite timing), `docs/guides/provider-reality.md` (Claude result reading and stream-json), `CLAUDE.md` (## Human-owned actions)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change, the rule for keeping helper steps fast and the result contract intact; `docs/sprintbias/guides/test.md` → ## Proving work, the rule for sizing the checks.
**Terms:**
- None.
**Conflicts:**
- `docs/project.md` ## Known edges says `test-work-landing.sh` runs near its 100 s bound, which the under-60 s outcome overrides → the work brings it under 60 s with the rest and notes the changed bound under ### Doc follow-ups.
- A Claude result read change touches provider behavior → the implementer records it in `docs/guides/provider-reality.md` per CONTRIBUTING.md step 3 when the observable behavior changes.

## Questions

**Status: READY**

### Already complete
- `docs/tests/run-all.sh` writes per-script times to `docs/tmp/run-all-times` and defaults its job count to the CPU count, so both timing outcomes are measurable today.
- Task 881 (review/) split the slow scripts; the last times file still shows six scripts over 60 s (test-polish-routing 90 s, test-validate-tasks 82 s, and others).
- The hot spots in ## Notes are in the code as described: `_SPRINTBIAS_RESULT_PICK_PY` (`scripts/result_pick.py`) runs through separate `python3 -c` starts in cli/claude.sh; `_sprintbias_young_procs` and `_sprintbias_marked_pids` in lib.sh pipe `ps -U` to awk on every sweep; work.sh's pulse reader starts python3 per pulse.

### Remaining work
- Read each Claude session result with one python3 start and pass the fields the callers need from that one read.
- Run one `ps` per sweep and share it across the young-process and marked-pid lookups.
- Read pulses without a python3 start each time (batch them, or read in bash).
- Cut plan-check.sh and `sprint.sh status` system time (fewer subprocesses in hot loops).
- Make test-session-handoff.sh use `STUB_LAND=1` once its resume-command assertions are checked.
- Check that a timed-out breaker stops its child tree; fix it in place if not.
- Prove it: a quiet-machine `bash docs/tests/run-all.sh` with every script under 60 s and the whole suite under 4 minutes.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: One python3 start now reads each session result (shared across processes through a saved read), each work pulse reads its log in one start, each leftover sweep reads one shared process list and the environment of young orphans only, and the suite stays green; the under-60 s and under-4-minute timing outcomes and the one-ps sweep move to #883.

Tests run: `bash docs/tests/test-run-all.sh` (20 passed), `bash docs/tests/run-all.sh` (123 of 123 scripts green, 276 s, 608 s user / 979 s system against 881's 710 s / 1061 s), `bash docs/tests/test-session-result.sh`, `test-live-progress.sh`, `test-work-parallel.sh`, `test-work-landing*.sh`, `test-edge-cases-caps.sh`, `test-session-handoff.sh`, `test-run-interpret.sh`, `test-turn-limit.sh`, `test-profile.sh`, `test-policy.sh`, `test-commands.sh`.

Counting shims on `bash docs/tests/test-work-parallel.sh` (this machine's baseline before the change, then after): python3 582 → 180 (88 result reads for about 86 sessions, 74 result watchers, 3 filters, 15 others; session-result.py 172 → 0); ps 518 → 509.

New tests guard:
- `test-session-result.sh` "one python3 start reads a session result": the read and the verdict pick share one start, another process loads the saved read with no start, and a log that grew is read again.
- `test-live-progress.sh` "pulse read": the pulse form of `sprintbias_stream_filter` (whole lines only, a shrunk log reread, the last three lines after the prefix, the 100-character cut in a C locale).
- `test-edge-cases-caps.sh` "sign-off, hung breaker: its child stops with it": no child of a timed-out breaker is left running.

### Files changed
docs/sprintbias/cli/claude.sh
docs/sprintbias/cli/grok.sh
docs/sprintbias/cli/default.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/result_pick.py
docs/sprintbias/scripts/session-result.py
docs/tests/test-session-handoff.sh
docs/tests/test-session-result.sh
docs/tests/test-live-progress.sh
docs/tests/test-edge-cases-caps.sh
docs/guides/provider-reality.md
CHANGELOG.md

### Decided
- Decided: every profile's read ends in `emit()` in result_pick.py, which also picks the fenced JSON result, and `sprintbias_session_result` uses that pick when the text matches, because one python3 start then serves the outcome, the message and the verdict for Claude, Grok and the default profile alike.
- Decided: `sprintbias_interpret_run` saves each read beside its log as `.read-<log name>`, keyed by the log's size and exit code, and a new session on the log drops it, because the journal line, the job and the scheduler read the same log in three processes; docs/tmp is ignored scratch, so the hidden file costs nothing.
- Decided: Claude's retry classifier starts python3 only after a failed exit or when the log holds `"is_error": true`, because a clean run cannot hold an errored result.
- Decided: `_run_outcome` sets `_OC` in the caller's shell instead of printing into `$(…)`, because a subshell read is lost to the next reader.
- Decided: the pulse reads, words and cuts each session's new lines in one python3 start (`sprintbias_stream_filter LOG OFFSET PREFIX`), replacing `_pulse_read`, `_pulse_cut` and the sed/grep/tail chain, because a pulse started three python3 processes per session.
- Decided: a sweep reads one process list shared by every mark and the tool-shell group lookup (`_sprintbias_procs`), which also gives the own group and the reuse check, and reads the environment of young orphans only, because a swept run has ended, so its leftovers are orphans or under one; a caller that stops a live run passes its pid as well.
- Decided: one ps per sweep stays open and moves to #883, because one `ps -E -U` reads every process's environment (80 ms and 2 MB a call against 16 ms for the list) and test-work-landing.sh caps those reads; macOS always has young launchd children, so the narrowed second ps still runs on most sweeps.
- Decided: plan-check.sh's `count_field` uses parameter expansion and sets `_cf`, because it started a subshell and `cut` per record per rollup (104 starts per run on plan 64).
- Decided: test-session-handoff.sh's work runs set `STUB_LAND=1`, because every assertion reads the first session (13 s → 6 s alone).
- Decided: a timed-out breaker's child tree already stops: no leftover in the test or in five runs under 12 busy loops, so no fix was needed; the test now asserts it.
- Decided: the timing outcomes stay open and move to #883, because the 2026-12-11 suite ran at 276 s beside mds_stores at about 108% CPU and a VM at about 102%, so this was not the quiet machine the Notes require; filed as #883.

### Edges found
- concurrency: test-work-landing.sh and test-work-landing-parallel.sh Ctrl-C cases failed (INT unhandled, work ran out its 60 s hang) twice while 8 other scripts ran beside them, and passed alone, under 12 busy loops, and beside 2 or 3 other scripts; the full suite passed them. Not reproduced; noted for #883's quiet-machine runs.
- stale saved read: on bash 3.2 `-nt` has one-second resolution, so a log rewritten at the same size in the same second as its saved read would load the old read; a new session drops the saved read before it writes, and size changes catch appends.

### Doc follow-ups
- `docs/project.md` — ## Known edges says `test-work-landing.sh` runs near its 100 s bound; alone it now runs in about 17 s, and #883 owns the under-60 s outcome. Refresh with ./sprint.sh profile.

**Proof**: 2026-12-11 · bash docs/tests/test-run-all.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed
