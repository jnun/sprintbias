# Task 628: Suite tests cannot hang: test-chat-folder sweep gets a watchdog, test-policy flake fixed

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627
**Held**: none
**Dependents**: 632, 635
**Parent**: none
**Fixes**: bug 5
**Crew**: none
**Tests**: docs/tests/test-lib-pty.sh, docs/tests/test-chat-folder.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Tests that drive a pseudo-terminal with `script -q` can wait forever. In
`test-chat-folder.sh` Test 5, the Ctrl-C byte sometimes lands before
`chat-folder.sh` reads keys, or is lost, and the sweep then waits for a key
that never comes, because `script` never passes end-of-input on. The same
pattern lives in five test scripts. Separately, `test-policy.sh` fails about one
run in two while other runs share the checkout (bug 5). A suite that hangs or
flakes hides real failures and stalls every run that waits on it.

## Done when (automated)

- [x] One shared helper runs a command under a pseudo-terminal with a time
  limit. Past it, the helper kills the whole tree and the calling check fails
  with a line naming the timeout; a typist that sends no key fails in under 30
  seconds with no process left (`bash docs/tests/test-lib-pty.sh`).
- [x] `test-chat-bugs.sh`, `test-chat-multi.sh`, `test-chat-folder.sh`,
  `test-crew.sh` and `test-heartbeat.sh` all use that helper; a check fails on
  any `script -q` left outside it (`bash docs/tests/test-lib-pty.sh` greps
  `docs/tests/*.sh`).
- [x] Test 5 sends its key only once the sweep shows it is waiting for one
  (watching the output, not a fixed `sleep`), and both the `[q]` and Ctrl-C
  cases pass 20 runs in a row with four copies running at once (loop recorded
  under `## Completed`).
- [x] `test-policy.sh` passes 20 runs in a row with a second copy running at
  once; the cause is named under `## Completed` and bug 5 is closed.

## Signoff (human)

## Notes

- Bug 5's failing run read `docs/sprintbias/guides/build.md: Permission
  denied` while workers and breakers shared the checkout. Look for a test or
  breaker that changes file modes or swaps files under `docs/sprintbias/`
  instead of working in a sandbox copy.
- Each test should work in its own temp sandbox and never in the live
  `docs/sprintbias/`; that is also what lets task 632 run scripts at once.
- `<path>: Permission denied` from bash at a line number is the error for
  running a file as a command, not for reading it: look for a variable that
  expanded to `build.md` in command position (a stub or `SPRINTBIAS_CLI`
  value) as well as for mode changes.
- Decided: the helper stops its tree with `sprintbias_kill_tree` from #627,
  because `script -q` puts its child in a new session and one tree kill
  serves the suite, the runner and the tests.
- Decided: Test 5's "no prefetch process left" check is scoped to this run's
  own stub (a sandbox-unique sleep argument or recorded pid) in this task,
  because the four-copies Done when cannot pass while it greps the whole
  machine; this covers #623, which can close once this lands.
- Decided: the helper lives at `docs/tests/lib-pty.sh` (sourced, not a
  `test-*.sh`, so discovery skips it), because it serves tests only and never
  ships.
- Decided: the helper's own test is `test-lib-pty.sh` and holds both the time
  limit case and the grep for stray `script -q`, because it proves the helper
  once instead of inside one caller.

## References

docs/tests/test-chat-folder.sh (`sweep`, Test 5)
docs/tests/test-policy.sh
docs/bugs/5-flaky-test-bash-docs-tests-test-policy-sh-592.md
docs/guides/running-tests.md (## Unit Script Contract)

**Touching:** docs/tests/test-lib-pty.sh, docs/tests/test-chat-folder.sh, docs/tests/test-chat-bugs.sh, docs/tests/test-chat-multi.sh, docs/tests/test-crew.sh, docs/tests/test-heartbeat.sh, docs/tests/test-policy.sh, docs/tests/lib-pty.sh

## Grounding

**Sources:** `docs/guides/running-tests.md` (unit-script contract: sandbox, counters, Bash 3.2), `CONTRIBUTING.md` (docs/tests/ is our suite and never ships)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract, for the new helper's test shape (mktemp sandbox with trap cleanup, PASS/FAIL counters, header comment)
**Terms:**
- None.
**Conflicts:**
- Test 5's machine-wide `pgrep -f "sleep 29.17"` (test-chat-folder.sh:181, filed as #623) fails with four copies running, against this task's Done when → this task scopes the check to its own run (Decided in Notes).
- `sprintbias_kill_tree` does not exist yet in `lib.sh`; #627 (next/) adds it → recorded under Depends on; build against #627's written interface (`sprintbias_kill_tree PID`).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- No `docs/tests/lib-pty.sh` or `docs/tests/test-lib-pty.sh` exists.
- `script -q` still runs raw in all five scripts (`test-chat-bugs.sh`, `test-chat-multi.sh`, `test-chat-folder.sh`, `test-crew.sh`, `test-heartbeat.sh`); test-chat-folder.sh:73-80 `sweep()` has no time limit.
- Test 5 (test-chat-folder.sh:173) sends `q`/Ctrl-C after a fixed `sleep 4`.
- Bug 5 (`test-policy.sh` flake, `build.md: Permission denied` at line 349) is open with no cause named.

### Remaining work
- Add `docs/tests/lib-pty.sh`: run a command under `script -q` (macOS and util-linux forms) with a time limit; past it, `sprintbias_kill_tree` the tree and print a line naming the timeout.
- Add `docs/tests/test-lib-pty.sh`: silent typist fails under 30s with no process left; grep `docs/tests/*.sh` for `script -q` outside the helper.
- Move the five scripts onto the helper.
- Test 5: send the key once the sweep output shows it waits for one; scope the leftover-process check to this run; record a 20-run, four-copies loop under `## Completed`.
- Find and fix the `test-policy.sh` cause (look for mode changes or a stub/`SPRINTBIAS_CLI` value expanding to `build.md`, and anything touching the live `docs/sprintbias/`); record a 20-run loop beside a second copy, name the cause, close bug 5.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-18 · sent back: Decided lines hold up against the goals — fail (`docs/tests/test-policy.sh:171`): the framework copy has no `docs/project.md` and no project `docs/guides/`, so four renders now check only their "no project map" form. The Decided line claims the copy only keeps out other runs' rewrites, but it also changes what the renders produce. → fix #638

## Completed

**Summary**: Every pseudo-terminal test now runs through one helper, `docs/tests/lib-pty.sh` (`pty_run`), which stops the whole tree at a time limit and fails the calling script with a line naming the timeout. Test 5 now types its key only once the sweep shows it is waiting. `test-policy.sh` no longer picks up the environment of the run that starts it.

Tests run: `bash docs/tests/test-lib-pty.sh` (17/0), `test-heartbeat.sh` (5/0), `test-chat-bugs.sh` (27/0), `test-chat-multi.sh` (60/0), `test-chat-folder.sh` (132/0), `test-crew.sh` (393/0), `test-policy.sh` (195/0), all under `/bin/bash` on macOS.

Loops:
- Test 5 (`[q]` and Ctrl-C), with the preamble and Test 5 cut out of `test-chat-folder.sh` into a temp script: four copies at once, 20 runs each. Result: `copy 1: 20/20`, `copy 2: 20/20`, `copy 3: 20/20`, `copy 4: 20/20` (3m10s).
- `test-policy.sh`: two copies at once, 20 runs each, the second with `SPRINTBIAS_FAST=on` exported, the way a `--fast` worker runs it. Result: `policy copy 1: 20/20 passed`, `policy copy 2: 20/20 passed` (5m07s); no run printed `Permission denied`.

Bug 5 cause: `test-policy.sh` read the environment of the run that started it, and the `Permission denied` line was a separate decoy.
- The environment: a worker exports `SPRINTBIAS_*` settings (`FAST`, `RUN_LOCK`, `SLOT`, `CALLER_DIR`) to the tests it runs, and `run-all.sh` scrubs them but a targeted run does not. The failing run was inside plan 43's `--fast` run, and with `SPRINTBIAS_FAST=on` the sandbox `work` prompt picks up the fast rules and fails its two word-count checks (reproduced: 193/2). The script now unsets every `SPRINTBIAS_*` at start. It also renders `lib` and the gate contract in a framework copy instead of the live checkout, so a file another run rewrites mid-test cannot change what it reads.
- The decoy: line 361 had `"We build by `docs/sprintbias/guides/build.md`"` in double quotes, so bash ran `build.md` as a command, printed `Permission denied` on every run, and checked only `We build by `. The needle is now in single quotes and checks the whole line. No file modes were ever changed.

### Decided

- Decided: `pty_run CMD [TYPIST]` takes the typist as shell code that it evals with `PTY_OUT` pointing at the live output, because the chat sweeps need to type keys, edit files and watch the screen. `pty_wait TEXT [SECS]` is the one way to watch, so no typist needs a fixed `sleep` before its first key.
- Decided: the limit is `PTY_TIMEOUT` seconds (120 by default). It is an env knob rather than an argument because only `test-lib-pty.sh` changes it, and 120 s covers the slowest caller (the crew watcher with `STUB_WAIT=40`) with room to spare.
- Decided: a timeout prints `pty_run: timed out after Ns` on stdout and `FAIL: pty_run timed out after Ns: <cmd>` on stderr, returns 124, and is logged to a file that `pty_tally` adds to `FAIL` before the Results line. The file is needed because callers run `pty_run` inside `$(…)`, where a counter would be lost.
- Decided: `pty_run` always starts `script(1)` through `python3`'s SIGINT reset. The run is a `&` job, which starts with SIGINT ignored, and bash cannot trap a signal ignored at its start, so without the reset a typed `\003` never stopped the sweep (Test 5 Ctrl-C timed out on the first try). This also replaces test-crew's own `dfl` wrapper. `python3` is already a listed requirement in `CONTRIBUTING.md`.
- Decided: the helper takes the tree kill from `lib.sh` with `sed`/`eval` of `sprintbias_kill_tree` only, as `test-chat-folder.sh` already does for `read_created`, because sourcing all of `lib.sh` sets its `SPRINTBIAS_*` globals in every caller.
- Decided: Test 5's typist waits for card 1's `[q] Quit` row, then for card 2 in the stub log (the prefetch is running), then for the `  > ` prompt. Each step is bounded by `pty_wait`'s own limit or by `pty_run`'s.
- Decided: the stub's slow sleep is `sleep 29.<pid>7`, and both the leftover check and the cleanup match it with an anchored pattern (`sleep $SLOW$`), so copies running at once never see each other's prefetch. This covers #623, which can close once this lands.
- Decided: the stray check counts any non-comment `script -q` in `docs/tests/*.sh` outside `lib-pty.sh` and `test-lib-pty.sh`. Fixtures under `docs/tests/fixtures/` are #627's own and the suite does not run them directly.
- Decided: no CHANGELOG entry, because `docs/tests/` never ships and nothing users run changed.
- Decided: bug 5's report is deleted now that its cause is fixed, because handled reports leave the workspace (`help/chat.md`, `bugs`).

### Edges found

- Signals: a `&` job starts with SIGINT ignored, and that carries through `script(1)` into the sweep, so Ctrl-C typed into the pseudo-terminal echoed `^C` and did nothing. `pty_run` resets it.
- Signals: `test-chat-multi.sh`'s "interrupted" case (which does not use a pseudo-terminal) fails (rc 0) when the whole script is started as a background job of a non-interactive shell, for the same reason. `run-all.sh`'s shim from #627 covers the suite. Run by hand in the foreground, it passes.
- Shell quoting: backticks inside a double-quoted test needle run as a command and empty the needle, so the check passes against almost anything.
- Inherited environment: a targeted test run by a worker sees the worker's `SPRINTBIAS_*`, which `run-all.sh` scrubs but a direct run does not.

### Doc follow-ups

- `docs/guides/running-tests.md` — the ## Unit Script Contract table could gain a row such as "Terminal: drive a pseudo-terminal only through `docs/tests/lib-pty.sh` (`pty_run`, `pty_tally` before Results)" and a second, "Env: unset inherited `SPRINTBIAS_*` at start". This is a governing doc, so a person makes the change.

### Files changed

docs/tests/lib-pty.sh
docs/tests/test-lib-pty.sh
docs/tests/test-chat-folder.sh
docs/tests/test-chat-bugs.sh
docs/tests/test-chat-multi.sh
docs/tests/test-crew.sh
docs/tests/test-heartbeat.sh
docs/tests/test-policy.sh
docs/bugs/5-flaky-test-bash-docs-tests-test-policy-sh-592.md (deleted)

### Rules checked
- One shared helper runs a command under a pseudo-terminal with a time limit — pass (`docs/tests/lib-pty.sh:46-70`): past `PTY_TIMEOUT` it calls `sprintbias_kill_tree`, prints `pty_run: timed out after Ns` plus a FAIL line, logs the timeout to a file and returns 124.
- A typist that sends no key fails in under 30 s with no process left — pass (`docs/tests/test-lib-pty.sh:28-38`): I re-ran it with 17 passed and 0 failed, covering the 124 status, the time, the timeout line, the leftover check and the typist being stopped.
- All five scripts use the helper, and a stray `script -q` fails a check — pass (`test-chat-bugs.sh:59`, `test-chat-multi.sh:55`, `test-chat-folder.sh:79`, `test-crew.sh:559,602,648,705,856`, `test-heartbeat.sh:17`; grep at `test-lib-pty.sh:58-61`): the grep also matches `script -qc`.
- Timeouts raised inside `$(…)` still count as fails — pass (`lib-pty.sh:72-77`): `pty_tally` runs before the Results line in chat-bugs, chat-multi, chat-folder and crew. Heartbeat skips the tally, but a timeout there drops the `0 failed` Results line, so it still fails (`test-heartbeat.sh:17-19`).
- Test 5 types only once the sweep shows it is waiting — pass (`test-chat-folder.sh:174`): it waits for `[q] Quit`, then for card 2 in the stub log, then for the `  > ` prompt. There is no fixed sleep, and each wait is bounded by `pty_wait` or `pty_run`.
- The leftover-process check covers only this run's own stub — pass (`test-chat-folder.sh:26-27,66,183,185`): it matches an anchored `sleep 29.$$7`. #623 is still in `backlog/` and can close now.
- Every check reads a sandbox, never the live board (Unit Script Contract) — pass (`test-policy.sh:171-172`): the renders moved from `$ROOT` into a framework copy.
- `test-policy.sh` cause named and fixed, bug 5 closed — pass (`test-policy.sh:28`, `:367`): inherited `SPRINTBIAS_*` settings are unset, and the backtick needle that ran `build.md` as a command is now in single quotes. I re-ran it with 195 passed, 0 failed and no `Permission denied`. The bug file is deleted.
- Bash 3.2 safe — pass (`lib-pty.sh`, `test-policy.sh:28`): `compgen -e`, `${var:0:100}` and `< <(…)` all work in 3.2.
- Decided lines hold up against the goals — fail → #638
- No CHANGELOG entry needed — pass: only `docs/tests/` changed, and it never ships.

**Proof**: 2026-11-18 · bash docs/tests/test-lib-pty.sh && bash docs/tests/test-chat-folder.sh && bash docs/tests/test-policy.sh · pass
