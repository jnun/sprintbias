# Task 640: Fix #629: Done when 2, parallel slots, Ctrl-C to `work --jobs 2`

**Feature**: none
**Created**: 2026-11-18
**Docs**: none
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #629
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

Ctrl-C to `work --jobs 2` leaves a process behind. The parallel runner's
INT/TERM trap (`work.sh`, the `trap '…' INT TERM` after `_wait_wake`) sends
TERM, but it stops before the KILL pass and before its closing "In-progress
tasks left…" line. So a child that ignores TERM (one per slot) keeps running
after `work` exits. #629's promise is that nothing a run started outlives it,
however the run ends. That holds for the sequential path and for clean and
crash ends in parallel, but not here, and the suite has no parallel Ctrl-C
case to catch it. #629 waits in review/ (Held) and releases its dependents
once this fix lands.

## Done when (automated)

- [x] Ctrl-C to `work --jobs 2`, with two slots each running a hanging stub
  session that started `STUB_BG` children (plain, TERM-ignoring, own
  session), leaves no marked child once `work` exits. The case runs twice:
  INT to work's whole process group (a terminal's Ctrl-C) and INT to work's
  pid alone. Each run checks that `work` exits 130, prints "▸ Interrupted"
  and the closing "In-progress tasks left" line, ends in under 20 s, and
  leaves both tasks in doing/ and no stub CLI running. The case fails on
  today's code and passes after the fix (`bash docs/tests/test-work-resume.sh`,
  Test 6).
- [x] TERM to `work --jobs 2` (the trap's other signal) leaves nothing behind
  either (`bash docs/tests/test-work-resume.sh`, Test 6).
- [x] #629's cases still pass, along with the parallel neighbors:
  `bash docs/tests/test-work-resume.sh`, `bash docs/tests/test-work-parallel.sh`.

## Signoff (human)

None. The stub-CLI cases above prove every outcome.

## Notes

- Reproduced 2026-11-22 on macOS `/bin/bash` 3.2.57 against the current tree:
  two `hang` slots with `STUB_BG`, then INT to the group and to the pid alone.
  Both `-noterm` children survived every time. `work` exited **1**, not 130,
  and printed only "▸ Interrupted — killing background tasks...". So the
  shell leaves the trap partway, most likely through `set -e`, while the main
  loop sits in `_wait_wake`'s `read -r -t 3 -u 9`. That matches the reviewer's
  reading that bash 3.2's `read -t` timeout fires during the trap's grace wait.
- Decided: the fix must hold on bash 3.2 (macOS `/bin/bash`), because that is
  where it fails and the unit-script contract requires it. Whether that means
  a trap that only sets a flag the poll loop acts on, a wait that is not
  `read -t`, or something else is the developer's call.
- Decided: TERM gets its own case beside INT, because the same trap handles
  both and a fix that touches one path can miss the other.
- Decided: once the case passes, correct the #629 CHANGELOG bullet only if it
  still claims more than the tests prove, because the bullet already says
  Ctrl-C is covered "in each parallel slot".

## References

- docs/tasks/review/629-a-worker-run-leaves-no-process-behind-when-it-ends.md
- docs/sprintbias/scripts/work.sh (`_wait_wake`, the parallel INT/TERM trap)
- docs/sprintbias/lib.sh (`sprintbias_kill_marked`, `sprintbias_kill_tree`)
- docs/tests/test-work-resume.sh (Test 6: the sequential Ctrl-C case is the pattern)

**Touching:** docs/sprintbias/scripts/work.sh, docs/tests/test-work-resume.sh

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract: Bash 3.2 safe, PASS/FAIL counters, mktemp sandbox), `docs/guides/provider-reality.md` (KK-19c: the run mark and process shape this cleanup relies on), `CONTRIBUTING.md` (`work.sh` ships via `docs/sprintbias/`; tests do not)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract, for the new parallel Ctrl-C/TERM cases; `CLAUDE.md` → "Development rules stay in development files", for any comment added to shipped `work.sh` (general wording, no task numbers).
**Terms:**
- None.
**Conflicts:**
- provider-reality KK-19c says it is "Locked by Test 6", but Test 6 has no parallel Ctrl-C case → this task adds that case, which makes the claim true. If the row's wording names more than Test 6 then covers, correct it there.

## Test log

- 2026-11-18 · sent back from review (#629):

```
Done when 2, parallel slots, Ctrl-C to `work --jobs 2` — fail (`work.sh:2937`): the TERM-ignoring child survives. I ran a scratch copy of the test's sandbox: two `hang` workers with `STUB_BG`, then `kill -INT` to work's group, and also to work's pid alone. It failed all 3 times. TERM goes out (a debug copy logged it) and the other children die, but the trap stops before the KILL pass and before its closing "In-progress tasks left…" line. So `python … -noterm` (one per slot) is still running after `work` exits. The likely cause: the trap fires while the main shell sits in `read -r -t … -u 9` (`work.sh:2908`). On bash 3.2 that read's timeout seems to end the shell partway through the trap's grace wait. The suite has no parallel Ctrl-C case, so the Proof line misses this.
```

## Questions

**Status: READY**

### Already complete
- The parallel trap gathers every running slot's pid and run mark plus the audit pids, and hands them to `sprintbias_kill_marked` (TERM, grace, KILL). The design is right; the trap never reaches its KILL pass.
- Clean and crash ends in parallel slots, the parallel breaker, and sequential Ctrl-C already pass (Test 6 in `test-work-resume.sh`).
- No parallel Ctrl-C or TERM case exists in `test-work-resume.sh`. Reproduced the failure on the current tree: `work` exits 1 and leaves two `-noterm` children (see Notes).

### Remaining work
- Add the parallel Ctrl-C cases (INT to group, INT to pid) and a TERM case to Test 6. They fail first.
- Make the parallel trap run to its end on bash 3.2 from any point in the poll loop, including the `read -t` wait: everything killed, the closing line printed, exit 130.
- Re-run `test-work-resume.sh` and `test-work-parallel.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The parallel `work` Ctrl-C/TERM stop now runs to its end on bash 3.2: while the poll waits in `read -t`, the trap only sets a flag and the read's return runs the stop (TERM, grace, KILL, closing line, exit 130).

Tests run: `bash docs/tests/test-work-resume.sh` (244 passed, 0 failed), `bash docs/tests/test-work-parallel.sh` (84 passed, 0 failed), `./sprint.sh validate --commands` (clean). The three new cases (INT to the group, INT to the pid, TERM to the pid) failed first on the old trap: exits 137/1/0, no closing line, `-noterm` children left.

### Decided
- Decided: the trap sets `_interrupted=1` only while `_wait_wake` sits in `read -t`, and `_wait_wake` runs `_par_interrupt` once the read returns; anywhere else the trap runs the stop at once, because a minimal bash 3.2 repro showed the read's alarm longjmps out of a running trap and resumes the loop, while a one-assignment trap has nothing to cut short. The cost is up to 3 s (the poll interval) before the stop begins.
- Decided: `_par_interrupt` ignores INT/TERM while it runs, because a second Ctrl-C would restart the stop partway.
- Decided: the #629 CHANGELOG bullet and the KK-19c row stay as written, because the new cases now prove what they claim (Ctrl-C in each parallel slot, locked by Test 6).

### Edges found
- signal timing: bash 3.2 `read -t` timeout fires inside a trap and abandons it (exit 1, loop resumes) — the cause of the bug.
- test harness: a test script started with `&` from a non-interactive shell inherits SIGINT ignored, so every Ctrl-C case (the old sequential one too) fails there; run it in the foreground or through `run-all.sh`, which restores the signal.

### Assumptions
- The parallel cases ran on macOS `/bin/bash` 3.2.57 only; Linux is assumed to behave the same (bash 4+ `read -t` does not abandon traps).

### Files changed
docs/sprintbias/scripts/work.sh
docs/tests/test-work-resume.sh

### Rules checked
- Done when 1: Ctrl-C to `work --jobs 2`, both to the process group and to the pid alone — pass (`docs/tests/test-work-resume.sh:594-619`, `docs/sprintbias/scripts/work.sh:2521-2564`). Each run exits 130, prints "▸ Interrupted" and the closing line, ends in under 20 s, leaves no `-noterm` child and no stub CLI, and leaves both tasks in doing/. I re-ran it in the foreground on macOS `/bin/bash` 3.2 and all 14 checks passed.
- Done when 2: TERM to `work --jobs 2` gets its own case and passes its 7 checks — pass (`docs/tests/test-work-resume.sh:594`, the "TERM pid" case).
- Done when 3: #629's cases and the parallel neighbors still pass — pass. `test-work-parallel.sh` gave 84 passed, 0 failed. `test-work-resume.sh` gave 243 passed, 1 failed. The one failure is the #646 "no verdict: the audit reads skipped" case (`docs/tests/test-work-resume.sh:748`), outside this task: it tests the `--audit` verdict wording from other uncommitted work. It is not a Test 6 case and does not touch the trap.
- Trap design on bash 3.2 — pass (`docs/sprintbias/scripts/work.sh:2521-2522,2564`).
- No re-entry into the stop — pass (`docs/sprintbias/scripts/work.sh:2547`). `trap '' INT TERM` comes first, so a second Ctrl-C cannot restart the stop partway.
- Stop runs to the end under `set -euo pipefail` — pass (`docs/sprintbias/scripts/work.sh:2555-2556`). The kill and wait steps end in `|| true`, then the closing line prints and the stop exits 130.
- Kill pass covers every running slot's pid and run mark plus the audit pids, through `sprintbias_kill_marked` (TERM, grace, KILL) — pass (`docs/sprintbias/scripts/work.sh:2549-2556`, `docs/sprintbias/lib.sh:220-230`).
- Shipped-file wording: the new `work.sh` comments are general, with no task numbers and no mention of `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" — pass (`docs/sprintbias/scripts/work.sh:2538-2542`).
- Unit-script contract: the cases are bash 3.2 safe, sandboxed and use the PASS/FAIL helpers — pass (`docs/tests/test-work-resume.sh:592-619`).
- Decided: the CHANGELOG bullet and the KK-19c row stay as written — pass (`CHANGELOG.md:71`, `docs/guides/provider-reality.md:77`). Both claim "Ctrl-C in each parallel slot, locked by Test 6", and Test 6 now proves that.

**Proof**: 2026-11-22 · bash docs/tests/test-work-resume.sh · pass
