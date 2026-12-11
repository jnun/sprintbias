# How We Test

How work is proven. A task lands when the tests its Done when names pass and
its file carries a **Proof**: line. The project's own test doc, named on the
map's **Test:** line, adds to these and wins where they differ.

## Proving work

- Prove each Done when line with the fewest, fastest checks that answer it, each run without a person. A new test runs in seconds and drives one function or command; it drives a whole run only when the outcome is the whole run.
- Each check fails when the behavior it proves breaks; a fast check that cannot fail proves nothing.
- The full suite is any command whose exit code is its verdict; `./sprint.sh help polish` shows the optional summary that names each failing script.
- While a task is built, run its **Tests** until they pass, and a neighbor test only when it answers a question about code you changed; the full suite runs at plan close and before a release.
- Each test sets up what it needs (its own data, folders and stubs) and runs the same without the local .env, live keys, network or clock.
- Each test case names, in one line, the real failure or user scenario it guards (a `- fail:` line, a breaker case, a bug report, or a step a person takes), never a guess about what might break.
- Log a failing test under ## Test log, explain it and fix it before the task lands.
- A check only a person can make goes under ## Signoff (human) and moves into the plan's human test.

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

- Build the smallest testable outcome first, then grow it.
- Audit a failing test before the code: one that leans on the local .env, keys, network or clock is wrong; make it set up what it needs, or skip without it, and record why.
- Fix each known bug in any code the change reaches, this task's or not, as deep as a solid result needs; a step only a crew lane's owner runs goes to that owner.
- Wait on a long command inside the session: run it in the foreground with a long enough timeout, or start it in the background and check its output in a short loop.
- Re-run until green. Only a failure still unexplained lands without **Proof**.

## Edge cases

- Test each case the task names, and the class its example stands for, then the classes below.
- Round trips: every form the project's docs, UI, templates or examples tell people to write, and what the real tools people use emit (versions, locales, platforms).
- Again and after: run twice; state left by an earlier version, a half-finished run, or a hand edit.
- Empty, one, many, malformed.
- Neighbors: other code that reads or writes the same data still works.
