# Task 628: Suite tests cannot hang: test-chat-folder sweep gets a watchdog, test-policy flake fixed

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627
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

- [ ] One shared helper runs a command under a pseudo-terminal with a time
  limit. Past it, the helper kills the whole tree and the calling check fails
  with a line naming the timeout; a typist that sends no key fails in under 30
  seconds with no process left (`bash docs/tests/test-lib-pty.sh`).
- [ ] `test-chat-bugs.sh`, `test-chat-multi.sh`, `test-chat-folder.sh`,
  `test-crew.sh` and `test-heartbeat.sh` all use that helper; a check fails on
  any `script -q` left outside it (`bash docs/tests/test-lib-pty.sh` greps
  `docs/tests/*.sh`).
- [ ] Test 5 sends its key only once the sweep shows it is waiting for one
  (watching the output, not a fixed `sleep`), and both the `[q]` and Ctrl-C
  cases pass 20 runs in a row with four copies running at once (loop recorded
  under `## Completed`).
- [ ] `test-policy.sh` passes 20 runs in a row with a second copy running at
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
- Decided: the helper's own test is `test-lib-pty.sh` and holds both the time
  limit case and the grep for stray `script -q`, because it proves the helper
  once instead of inside one caller.

## References

docs/tests/test-chat-folder.sh (`sweep`, Test 5)
docs/tests/test-policy.sh
docs/bugs/5-flaky-test-bash-docs-tests-test-policy-sh-592.md
docs/guides/running-tests.md (## Unit Script Contract)

**Touching:** docs/tests/test-lib-pty.sh, docs/tests/test-chat-folder.sh, docs/tests/test-chat-bugs.sh, docs/tests/test-chat-multi.sh, docs/tests/test-crew.sh, docs/tests/test-heartbeat.sh, docs/tests/test-policy.sh, docs/tests/lib-pty.sh
