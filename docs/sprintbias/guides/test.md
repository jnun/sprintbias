# How We Test

How work is proven. A task lands when the tests its Done when names pass and
its file carries a **Proof**: line. The project's own test doc, named on the
map's **Test:** line, adds to these and wins where they differ.

## Proving work

- Prove each Done when line with the fewest, fastest checks that answer it, each run without a person. A new test runs in seconds and drives one function or command; it drives a whole run only when the outcome is the whole run.
- Each Done when line and **Tests** entry names the targeted test that proves it (the test file, class or case, with its filter arguments); the whole-codebase suite runs on its own, outside the task.
- Each check fails when the behavior it proves breaks; a fast check that cannot fail proves nothing.
- The full suite is any command whose exit code is its verdict; `./sprint.sh help work` shows the optional summary that names each failing script.
- `plan start` adds the plan's test task: after every member lands, it runs every member's tests, then the full suite, and each failure goes to the fix pass.
- While a task is built, run its **Tests** until they pass, and a neighbor test only when it answers a question about code you changed; the full suite runs at plan close and before a release.
- Each test sets up what it needs (its own data, folders and stubs) and runs the same without the local .env, live keys, network or clock.
- Trial runs, scratch scripts, fixtures and output made only to try something go in the session's scratch folder `docs/tmp/scratch/<task id or lane>/` (`$SPRINTBIAS_SCRATCH`) or elsewhere in `docs/tmp/`, which git ignores; the project's test folder keeps only tests that prove a Done when line or a fixed defect.
- Each test case names, in one line, the real failure or user scenario it guards (a `- fail:` line, a breaker case, a bug report, or a step a person takes), never a guess about what might break.
- A failure found outside a task's own files is proven by a case in the existing test script for its area: that script is its fix's **Tests**, and the probe that showed it travels with the fix in a fenced block.
- Log a failing test under ## Test log, explain it and fix it before the task lands.
- A check only a person can make goes under ## Signoff (human) and moves into the plan's human test once the plan's tests pass.

## Rule format

Every policy doc (build, test, audit) writes its rules this way. A rule is a
top-level bullet in plain words. An indented line may follow it: `Check:`, a
fast command that proves the rule, written as the line's first backticked
span; `Break:`, the attack the breaker tries on changed code; or both. A rule
with neither is judged by the reviewer. Rules in a fenced block are examples.

```
- Queries pass values as parameters, never as joined strings.
  Check: `! grep -rnE "execute\(.*(%|\+ |f\")" app/` prints nothing
- Every route checks the caller's access before it reads data.
  Break: call each changed route signed out, then as a user of another account.
```

## Test loop

1. Build each Done when item and run its targeted check as soon as it is built: the task's **Tests** entry that proves it, or the project's one-test form of a whole-suite entry.
2. Fix each failure and rerun that check until it passes.
3. End the session; the harness runs the task's **Tests** as its proof and sends any failure back for one fix. A session with no harness landing (a crew lane, an emit run) runs `./sprint.sh proof <id>` itself.

- Audit a failing test before the code: one that leans on the local .env, keys, network or clock is wrong; make it set up what it needs, or skip without it, and record why.
- Fix each bug in the code this task changed; file each bug found elsewhere with `./sprint.sh newtask "<the defect>"` (adding `--fixes N` when task N's work caused it) and keep going. A step only a crew lane's owner runs goes to that owner.
- Wait on every command you start before the session ends: run it in the foreground with a long enough timeout, or start it in the background and poll its output in the same turn until it exits. In a harness run, ending the turn ends the session and stops every job it started.

## Edge cases

- Test each class the task's Done when names, and the class its example stands for.

The classes below guide writing a Done when (plan think and the readiness check) and the breaker's attack:

- Round trips: every form the project's docs, UI, templates or examples tell people to write, and what the real tools people use emit (versions, locales, platforms).
- Again and after: run twice; state left by an earlier version, a half-finished run, or a hand edit.
- Empty, one, many, malformed.
- Neighbors: other code that reads or writes the same data still works.
