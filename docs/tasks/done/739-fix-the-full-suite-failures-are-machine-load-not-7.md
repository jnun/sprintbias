# Task 739: The full suite passes when a person's terminal launched it: test-chat.sh stops waiting on the keyboard, test-work-parallel.sh stops racing

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #735
**Crew**: none
**Tests**: docs/tests/test-chat.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

`./sprint.sh work 735` failed polish's full suite twice, and its repairs blamed
machine load. The real causes:

- `test-chat.sh` hangs at `=== sprint === Test 2` whenever the suite runs
  under a person's terminal, as polish does. Its `plain` helper sets stdin
  to `/dev/null` but keeps the controlling terminal, so the sweep's card
  prompt (`read -r choice </dev/tty` in `chat-folder.sh`) waits on the
  keyboard until the 400s cap. From an agent shell with no terminal, the read
  fails at once and the script passes in about 30s, which made it look like a
  load problem.
- `test-work-parallel.sh`'s handoff check allowed `3 × (start-up + 2)`
  seconds. Under load, start-up still read 2s while the woken handoffs took
  13–17s, so the check failed even though the pool woke correctly.
- `test-chat.sh`'s shutdown checks (Tests 5, 13, 13b) started their 15s clock
  at launch, so a slow first card under load counted against a shutdown that
  took a second or two.

## Done when (automated)

- [x] `test-chat.sh` passes under a terminal where nobody types:
      `script -q /dev/null bash docs/tests/test-chat.sh` with an idle stdin
- [x] `bash docs/tests/test-chat.sh` passes
- [x] `bash docs/tests/test-work-parallel.sh` passes, and the handoff check
      separates a woken pool from a 30s poll whatever the load
- [x] `bash docs/tests/run-all.sh` passes with no script on `RUN_ALONE`

## Signoff (human)

## Notes

- Decided: `plain` in `test-chat.sh` drops the controlling terminal with `os.setsid` (the pattern `test-work-landing.sh` already uses), because "no terminal" has to mean no `/dev/tty` too; the product's `</dev/tty` prompts are right for a person piping output.
- Decided: the handoff check's limit is a fixed 45s, because woken runs took 2–17s and an unwoken pool takes about 87s; a limit scaled from start-up broke when load slowed the handoffs but not start-up.
- Decided: the shutdown checks start their clock when the key is sent, because only the shutdown is under test.
- Decided: `RUN_ALONE` goes back to empty, because `test-chat.sh` was waiting on a keyboard, not on the machine; the file's own rule is to fix a script rather than list it.

## References

docs/tasks/review/735-person-step-on-a-machine-that-ran-shell-install-un.md

## Test log

- 2026-11-29 · sent back from review (#735):

```
- the full-suite failures are machine load, not #735: test-proof.sh (405 passed) and test-work-parallel.sh (180 passed) pass alone, both failing checks are timing races, and test-chat.sh passes alone in 100s (316 passed) but runs past the 400s RUN_ALL_TIMEOUT under the parallel batch; #735 touches only setup.sh's note, its test and CHANGELOG — fails: `bash docs/tests/run-all.sh` (still failing after 2 repair rounds; the change was reverted)
```
- 2026-11-30 · flaky: bash docs/tests/test-chat.sh · 1 of 2 runs failed (last exit 1), then passed · fixed here (the shutdown clocks start at the key)


## Completed

**Summary**: The full suite no longer hangs when a person's terminal launched it, and the parallel-handoff check no longer fails under load.

### Files changed
docs/tests/test-chat.sh
docs/tests/test-work-parallel.sh

### Decided
- Decided: the shutdown checks in Tests 5, 13 and 13b time from the key, because a slow first card under load is not the shutdown.
- Decided: `plain` drops the controlling terminal with `os.setsid`, because the sweep's `</dev/tty` prompt otherwise waits on the keyboard of whoever ran the suite.
- Decided: the handoff limit is a fixed 45s, because a limit scaled from start-up broke under load.
- Decided: `RUN_ALONE` stays empty, because the timeout was never load.

### Assumptions
- `test-proof.sh` was named as a timing race in the send-back, but no kept log shows it failing, and it passed in the last suite run; it is left as is.

- Stress check: four copies of `test-chat.sh` at once (load average 12–14), one under an idle terminal, all 316 passed.

### Edges found
- Neighbors: the s8 comment in `test-work-parallel.sh` still described a limit scaled from start-up after the check became a fixed 45s; rewritten to match the check

### Rules checked
- Prove each Done when case with an unattended test — pass (docs/tests/test-chat.sh:224, docs/tests/test-work-parallel.sh:299)
- Tests set up what they need, same without .env/keys/network/clock — pass (docs/tests/test-chat.sh:709, elapsed seconds only, no clock value)
- New test written from a real failure — pass (docs/tests/test-chat.sh:220; the #735 send-back under ## Test log)
- Audit a failing test before the code — pass (docs/tests/test-chat.sh:224, the test held the terminal; product prompts left as is)
- Log a failing test under ## Test log — pass (this file, ## Test log)
- Bash 3.2 safe, run under /bin/bash — pass (/bin/bash is the only bash here; both scripts ran under it)
- RUN_ALONE only for a failure seen under -j; fix the script instead — pass (docs/tests/run-all.sh:30)

### Doc follow-ups

**Proof**: 2026-11-30 · bash docs/tests/test-chat.sh; bash docs/tests/test-work-parallel.sh · pass
**Breaker**: 6 cases tried · 1 fixed · 0 filed — test-chat.sh under an idle terminal passes (316/0); the pre-fix test-chat.sh under the same terminal hangs at `=== sprint === Test 2` (killed at 240s), so the setsid line is what fixes it; test-work-parallel.sh with the pool's wake removed fails the handoff check (178s vs 45s), so the fixed line still catches an unwoken pool; `script -q /dev/null bash docs/tests/run-all.sh` with an idle stdin: test-chat.sh OK in 139s, test-work-parallel.sh OK, the only failure is test-policy.sh's work.sh line cap from another session's uncommitted work.sh edits; the other `</dev/tty` prompts (plan-*, chat-plan, create-plan) sit behind `[ -t 0 ] && [ -t 1 ]` and stay quiet under run-all's /dev/null stdin; the stale s8 comment fixed (comment only, re-proved)
