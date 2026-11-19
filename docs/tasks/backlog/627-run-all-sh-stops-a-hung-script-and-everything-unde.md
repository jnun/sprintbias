# Task 627: run-all.sh stops a hung script and everything under it at the cap

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: 628, 629, 632, 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

`run-all.sh` caps each script with `timeout --foreground`, which signals only
the script and never its children. On 2026-11-18 a hung `test-chat-folder.sh`
ran 74 minutes past the 30-minute cap, and an earlier one sat orphaned for 34
hours. Any run waiting on the suite (a worker, `promote`, a person) waits
forever, so one hung test costs a whole plan run.

## Done when (automated)

- [ ] A script that hangs with a child tree (a `sleep` under a subshell, and a
  `script -q` pseudo-terminal) is stopped at `RUN_ALL_TIMEOUT`, reported as
  `script FAIL (<name>) timed out after <N>s`, and leaves no process behind:
  `pgrep` on a unique marker finds nothing (`bash docs/tests/test-run-all.sh`,
  cap set to a few seconds, one case each).
- [ ] After a timed-out script the suite runs the rest, prints the right totals
  and exits 1 (`test-run-all.sh`).
- [ ] The cap is one shell watchdog and needs no coreutils: the same hang case
  passes with `timeout` and `gtimeout` off `PATH` (`test-run-all.sh`).
- [ ] Ctrl-C (SIGINT or SIGTERM) to `run-all.sh` mid-script stops that script's
  whole tree before the suite exits (`test-run-all.sh`, unique marker).
- [ ] The caller keeps its terminal: a `read` from the terminal right after a
  run under a pseudo-terminal is not stopped as a background job, the reason
  `--foreground` was chosen (`test-run-all.sh`).

## Signoff (human)

## Notes

- The `--foreground` comment in `run-all.sh` names the constraint: a new
  process group must not leave the caller's `y/N` prompt in the background.
  Keep that, and kill the script's whole tree on expiry.
- `_sprintbias_break_exec` in `lib.sh` already kills a process tree, children
  first; reuse or share that walk rather than writing a second one.
- Decided: the cap is a shell watchdog (the script runs as a plain background
  job, then a tree kill on expiry) and `timeout --foreground` goes, because a
  background job of a non-interactive shell stays in the caller's process
  group (the terminal concern) and one path replaces three
  (`run-all.sh` picks `timeout`, `gtimeout` or none today).
- Decided: the tree kill is one shared function in `lib.sh`
  (`sprintbias_kill_tree PID`: walk `pgrep -P` leaves-first, TERM, then KILL
  after a short grace) that `run-all.sh` sources, because `script -q` starts
  its child in a new session, so a process-group kill alone misses it, and
  `lib.sh` has the walk three times today (`_sprintbias_break_exec`
  lib.sh:1455, `_kill_tree` work.sh:2476, `_pf_tree` chat-folder.sh:74);
  #629 and #633 move the other callers onto it.
- The test suite runs scripts with stub inputs only; fixture scripts for this
  test live under `docs/tests/fixtures/` and are skipped by the suite's glob.

## References

docs/tests/run-all.sh
docs/sprintbias/lib.sh (`_sprintbias_break_exec`, `run_with_timeout`)
docs/tests/test-chat-folder.sh (Test 5, the hang seen on 2026-11-18)

**Touching:** docs/sprintbias/lib.sh, docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/tests/fixtures/, docs/guides/running-tests.md
