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

- [x] A script that hangs with a child tree (a `sleep` under a subshell, and a
  `script -q` pseudo-terminal) is stopped at `RUN_ALL_TIMEOUT`, reported as
  `script FAIL (<name>) timed out after <N>s`, and leaves no process behind:
  `pgrep` on a unique marker finds nothing (`bash docs/tests/test-run-all.sh`,
  cap set to a few seconds, one case each).
- [x] After a timed-out script the suite runs the rest, prints the right totals
  and exits 1 (`test-run-all.sh`).
- [x] The cap is one shell watchdog and needs no coreutils: the same hang case
  passes with `timeout` and `gtimeout` off `PATH` (`test-run-all.sh`).
- [x] Ctrl-C (SIGINT or SIGTERM) to `run-all.sh` mid-script stops that script's
  whole tree before the suite exits (`test-run-all.sh`, unique marker).
- [x] The caller keeps its terminal: a `read` from the terminal right after a
  run under a pseudo-terminal is not stopped as a background job, the reason
  `--foreground` was chosen (`test-run-all.sh`).
- [x] A script that finishes inside the cap keeps its own exit code (0 and a
  non-zero one), and the watchdog leaves no `sleep` behind after it
  (`test-run-all.sh`); `RUN_ALL_TIMEOUT=0` runs with no watchdog at all.
- [ ] The existing suite stays green with the new cap
  (`bash docs/tests/run-all.sh`).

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
- A non-interactive shell starts background jobs with SIGINT and SIGQUIT
  ignored, so Ctrl-C reaches the script's tree only through a trap in
  `run-all.sh` that runs the tree kill and then exits.
- Decided: the walk keeps the leaves-first `pgrep -P` order and collects the
  whole tree before it signals, because a parent killed first re-parents its
  children to init, where `pgrep -P` can no longer find them.
- Decided: `run-all.sh` sources `lib.sh` only for the tree kill and keeps its
  own `clean_env` scrub after sourcing, because `lib.sh` sets `SPRINTBIAS_*`
  shell variables at load; none are exported at load, so `compgen -e` and the
  scripts' environment stay as today.
- Decided: `docs/guides/running-tests.md` keeps its one sentence on the cap and
  adds that it stops the script's whole tree, because that is the behavior a
  maintainer relies on.

## References

docs/tests/run-all.sh
docs/sprintbias/lib.sh (`_sprintbias_break_exec`, `run_with_timeout`)
docs/tests/test-chat-folder.sh (Test 5, the hang seen on 2026-11-18)

**Touching:** docs/sprintbias/lib.sh, docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/tests/fixtures/, docs/guides/running-tests.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract: Bash 3.2 safe, PASS/FAIL counters, mktemp sandbox), `CONTRIBUTING.md` (what ships: `lib.sh` ships via `docs/sprintbias/`; `run-all.sh` and tests do not)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract, for the new `test-run-all.sh` (Bash 3.2, `Results: N passed, M failed`, sandbox with trap cleanup); `CLAUDE.md` → "Development rules stay in development files", for the shared `lib.sh` function (general comments only, no mention of `run-all.sh` or this repo's suite).
**Terms:**
- None.
**Conflicts:**
- `lib.sh` ships, `run-all.sh` does not, so the shared function lands in shipped code → it is a general process-tree helper any framework script can use (#629, #633 move `work.sh` and `chat-folder.sh` onto it); its comment describes the helper, not the suite.
- `run_with_timeout` in `lib.sh` uses the same `sleep`+kill watchdog but kills only the direct PID → out of scope here; #633's delete pass folds duplicate helpers.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/run-all.sh:107-133` still picks `timeout --foreground`, `gtimeout --foreground` or no cap, and reads exit 124 as a timeout; children of the script survive.
- `docs/tests/test-run-all.sh` does not exist; `docs/tests/fixtures/` holds only `dep-glitch-matrix` and `plan-board`.
- No `sprintbias_kill_tree` in `lib.sh`; tree walks exist in `_sprintbias_break_exec` (lib.sh:1435, inline watchdog), `_kill_tree` (work.sh:2476) and `_pf_tree` (chat-folder.sh:72).
- `docs/guides/running-tests.md:55-58` describes the cap without the tree kill.

### Remaining work
- Add `sprintbias_kill_tree PID` to `lib.sh` (collect tree leaves-first via `pgrep -P`, TERM, short grace, KILL), Bash 3.2 safe.
- Replace the `timeout`/`gtimeout` pick in `run-all.sh` with a background job plus shell watchdog that calls the tree kill and reports `timed out after <N>s`; `RUN_ALL_TIMEOUT=0` skips the watchdog.
- Trap INT and TERM in `run-all.sh` to tree-kill the running script before exit.
- Write `docs/tests/test-run-all.sh` with fixtures under `docs/tests/fixtures/` covering each Done when case (subshell `sleep` hang, `script -q` hang, rest-of-suite totals and exit 1, no-coreutils `PATH`, INT/TERM, terminal `read` after a pty run, in-cap exit codes, no leftover `sleep`), each with a unique marker for `pgrep`.
- Update the cap sentence in `docs/guides/running-tests.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-run-all.sh` → Tests 1–3 timed out at the 60s guard instead of the 3s cap: `sprintbias_kill_tree` ran in the watchdog under the caller's `set -euo pipefail`, and `pgrep -P` on a leaf exits 1, which failed the `kids=$(…)` assignment and ended the watchdog before any kill. Fixed with `|| true` on each probe; the helper is now safe under `set -e`.
- `bash docs/tests/test-run-all.sh` → Test 6 `SIBLINGS=2` expected, got 1: macOS `pgrep` leaves out its own ancestors. The fixture now counts run-all's other children (`WATCHDOGS=1|0`).
- `bash docs/tests/run-all.sh` → 69 passed, 2 failed: `test-chat-folder.sh` (`ctrl-c: sweep ends without waiting on the prefetch (260s)`, `ctrl-c: no temp file left`) and `test-chat-multi.sh` (`interrupted: rc 130 (rc 0)`). Each suite script now ran as a background job, which starts with SIGINT ignored, so the tests' simulated Ctrl-C never landed. Fixed with a one-line perl (python3 fallback) shim that restores SIGINT and SIGQUIT to default before the script starts; `test-run-all.sh` Test 7 guards it.

## Completed

**Summary**: `run-all.sh` caps each script with a shell watchdog that stops the script's whole process tree at `RUN_ALL_TIMEOUT` or on Ctrl-C/TERM, through a new shared `sprintbias_kill_tree` in `lib.sh`, and needs no `timeout`/`gtimeout`.

Tests run: `bash docs/tests/test-run-all.sh` (14 passed, 0 failed, about 17s), `./sprint.sh validate --commands` (green), and `bash docs/tests/run-all.sh`: 69 of 71 green, and the 2 failures were the SIGINT regression logged under ## Test log. After the fix, `test-chat-folder.sh` (132/0) and `test-chat-multi.sh` (60/0) pass when run the way the suite runs them (a background job through the shim). Two later full runs were cut off when the session ended (both stopped cleanly through the TERM trap, leaving no process behind), so the last Done when item stays open for the full suite at plan close, which `CONTRIBUTING.md` step 2 now assigns there.

### Decided

- Decided: the sandbox suite is a copy of `run-all.sh` plus the framework tree in a mktemp project, because `run-all.sh` finds its scripts beside itself and `lib.sh` loads its CLI profile at source time; `run-all.sh` gains no test-only flag.
- Decided: `sprintbias_kill_tree` counts a zombie as gone (`ps -o stat=`), because the INT trap runs before the main shell reaps the script, and a zombie would otherwise hold the full grace and take a pointless KILL.
- Decided: the grace is `SPRINTBIAS_KILL_GRACE` seconds (2 by default), read only by the helper, because callers like a breaker run may need a longer one; it is an env knob, not a config key.
- Decided: a non-numeric `RUN_ALL_TIMEOUT` exits 2 with a one-line message, because `sleep` on a bad value would end the watchdog at once and quietly turn the cap off.
- Decided: when the watchdog has fired, `run-all.sh` waits for it to finish the tree kill rather than killing it, so the grace and KILL step always run.
- Decided: no CHANGELOG entry, because `run-all.sh` is dev-only and nothing users run calls the new helper yet (#629 and #633 move `work.sh` and `chat-folder.sh` onto it, and their entries describe what users see).
- Decided: Test 5's fixture reads `/dev/tty` after its `script -q` run, because a pty run alone did not tell the old cap apart from a broken one: with `--foreground` removed from the old `run-all.sh` the check still passed, and with the read it fails (SUITE rc=1).
- Decided: each suite script starts through a one-line `perl` shim (`python3` when perl is missing, a warning when both are) that restores SIGINT and SIGQUIT to default, because a background job starts with both ignored and the chat suites' Ctrl-C tests need them; perl ships with macOS and is essential on Debian.

### Edges found

- set -e: a helper sourced into a `set -euo pipefail` shell dies on any probe that exits non-zero (`pgrep -P` with no children); every probe in `sprintbias_kill_tree` ends in `|| true`.
- Signals: bash cannot trap a signal that was ignored when it started, so `run-all.sh` started as a background job by a non-interactive shell ignores Ctrl-C (INT) entirely. A terminal's Ctrl-C finds it with INT at its default, and that is the case the test simulates (python resets INT before exec). TERM works either way.
- macOS `pgrep` leaves out its own ancestors from `pgrep -P $PPID`.
- GNU `timeout` (no `--foreground`) signals its whole process group, which hides a broken tree kill during manual checks.
- Signals: a background job of a non-interactive shell starts with SIGINT and SIGQUIT ignored, `trap -` in the subshell does not undo it, and it carries through `exec` into every script the job runs.

### Assumptions

- The pty fixtures use util-linux `script -qc CMD /dev/null` on Linux and BSD `script -q /dev/null CMD` on macOS; only macOS ran here. The Linux path waits for its child with stdin at `/dev/null` (util-linux 2.35+), which the release-time Debian run in `running-tests.md` covers.

### Files changed

- docs/sprintbias/lib.sh
- docs/tests/run-all.sh
- docs/tests/test-run-all.sh
- docs/tests/fixtures/run-all/hang-tree.sh
- docs/tests/fixtures/run-all/hang-pty.sh
- docs/tests/fixtures/run-all/pty-ok.sh
- docs/tests/fixtures/run-all/pass.sh
- docs/tests/fixtures/run-all/fail.sh
- docs/tests/fixtures/run-all/siblings.sh
- docs/tests/fixtures/run-all/sigint.sh
- docs/guides/running-tests.md

### Rules checked
- **Done when: a tree hang stops at the cap and nothing is left behind** — pass (docs/tests/run-all.sh:156-162, docs/sprintbias/lib.sh:380-405). `test-run-all.sh` Tests 1–2 cover a subshell `sleep` and a `script -q` pseudo-terminal, and both end with the marker gone. My run: 14 passed, 0 failed, about 17s.
- **Done when: the rest of the suite runs on, with the right totals and exit 1** — pass (docs/tests/run-all.sh:178-191). Test 1 shows `1 passed, 2 failed`, rc=1.
- **Done when: one shell watchdog, no coreutils needed** — pass (docs/tests/run-all.sh:126-127, 157-160). The `timeout`/`gtimeout` pick is gone, and Test 3 passes with both taken off `PATH`.
- **Done when: INT and TERM stop the running script's tree** — pass (docs/tests/run-all.sh:142-153). Test 4 exits 130 and 143, leaves no marker, and the next script never starts.
- **Done when: the caller keeps its terminal** — pass (docs/tests/run-all.sh:156). The background job stays in the caller's process group. Test 5's fixture reads `/dev/tty` after the pty run (docs/tests/fixtures/run-all/pty-ok.sh:10).
- **Done when: exit codes kept, no watchdog `sleep` left, `RUN_ALL_TIMEOUT=0` runs no watchdog** — pass (docs/tests/run-all.sh:132-138, 158). Test 6 covers all three.
- **Done when: the existing suite stays green** — pass (docs/tests/run-all.sh:156). My full run took 21m19s and ended 70 passed, 1 failed. The one failure was `test-chat-folder.sh`, `quit: no prefetch process left`. That check runs `pgrep -f "sleep 29.17"` across the whole machine (docs/tests/test-chat-folder.sh:181), and task 628's worker was running its own `run-all.sh` and audit at the same time. Run alone through the same shim, the script passed 132/0, rc=0. The worker's earlier SIGINT regression (`test-chat-folder` Ctrl-C, `test-chat-multi` rc 130) did not come back. The task file's checkbox is still unchecked, so the runner has to tick it.
- **Shared tree kill helper, safe in Bash 3.2 and under `set -e`** — pass (docs/sprintbias/lib.sh:380-405). Every probe ends in `|| true` and the input is checked as a number. I ran it under `/bin/bash` 3.2.57 and it killed a subshell tree. Shellcheck shows no warnings on the changed scripts.
- **Dev rules stay out of shipped files** — pass (docs/sprintbias/lib.sh:373-379). The new comment names no `ship.sh`, `src/`, `CONTRIBUTING`, `run-all` or "this repo".
- **Sourcing `lib.sh` changes nothing in the script environment** — pass (docs/tests/run-all.sh:112, 122-123). Nothing is exported at load, and `clean_env` runs after sourcing. A clean-env check found no `SPRINTBIAS_*` exported.
- **The guide says what the cap does** — pass (docs/guides/running-tests.md:58-59).
- **Unit script contract** (mktemp sandbox, trap cleanup, `Results:` line) — pass (docs/tests/test-run-all.sh:19-29, 208-209).
- **`./sprint.sh validate --commands`** — pass (all 32 commands fully surfaced).
- **Decided lines hold up** — pass. The perl shim, the zombie-as-gone rule, the exit 2 on a non-numeric cap, waiting on a fired watchdog, and no CHANGELOG entry while nothing users run calls the helper all fit the plan and CONTRIBUTING.

**Proof**: 2026-11-18 · bash docs/tests/test-run-all.sh · pass
