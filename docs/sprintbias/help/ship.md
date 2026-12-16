Ship finished work: close `review/` tasks to `done/`, the one way there.

Bare `ship` lists what waits in `review/` and closes the tasks whose Tests
pass; a started plan's members wait for `ship plan:N`. An agent may run
`ship <id>` or bare `ship`; `--accept` and `plan:N` are your sign-off. In
order:

- **The breaker first** — ship runs the breaker once on each task without a
  `**Breaker**:` line, or with a `**Breaker**: not run` line, 2 at a time
  (4 in fast mode, or `--jobs N`); so `ship <id>` is how you run it by hand.
  Each `### Outside failures` line it left goes to the fix pass first. A task
  whose proof the breaker removed goes back to `next/`; a breaker crash or
  timeout stamps the task not run, and the next ship tries again. In emit mode
  ship prints the breaker prompt for your agent. `--no-break` or `BREAK=off`
  skips it.
- **Checks next** — the policy docs' `Check:` commands run once, before any
  Tests; a failure exits 1 and moves nothing.
- **Tests** — each task's named scripts run; all green → `done/`.
- **Several ids** — `ship 12 13` closes each in turn, prerequisites first,
  one result line per id; exit 1 when one stays short of `done/`.
- **`--accept <id>`** — your sign-off for a task with no **Tests** (named
  Tests still must pass). A person-only task (**Owner**: human) closes on
  it from `backlog/`, `next/` or `review/`.
- **`--reject <id> "what is wrong"`** — files a linked fix task through the
  fix pass (below).
- **`plan:N`** — your sign-off for a whole plan (below).

First, ship files `### Doc follow-ups` lines into one backlog task per document
(15 items each), and drops items whose document or task is gone.

**The hold rule.** A `review/` task closes only when every **Depends on**
prerequisite is in review (in `review/` with a `**Proof**:` line, or in `done/`)
and every fix its **Held** line names is in `done/`. A `fail → #N` line under
`### Rules checked` holds it the same way. A held task stays in `review/`
with each open item named, and a later `ship` releases it.

## The Tests field

    **Tests**: docs/tests/test-plan-lifecycle.sh

- One script or several (comma- or semicolon-separated); **all** must pass.
  Words after a script are its arguments; a leading `bash`, backticks and
  `(notes)` are ignored.
- Ship runs only scripts under `docs/tests/` or a config `TEST_ROOTS` folder.
- `.sh` runs with bash; other files with config `TEST_RUN`, else `.py` with
  `python3 -m pytest -q`, an executable directly.
- `none`, no field, or no script named → the task waits for `--accept`.

A failing, missing or out-of-tree test sends the task back to `next/` with a
`## Rework (round N)` item per failure. A task an earlier version stamped
`**Overwritten**:` closes without its tests.

## Reject

    ./sprint.sh ship --reject 412 "- export drops the last row
    - human: the empty state reads cramped"

- The fix task, titled `Fix #412: <the report's first line>`, carries
  `**Fixes**: #412` and the original's **Plan** and **Tests**.
- Each `- ` item (else each paragraph) becomes a **Done when (automated)**
  line; one marked `human:` or about look and feel goes under
  **Signoff (human)**. The full report goes in its `## Test log`.
- An original in `review/` gains `**Held**: fix #<new>` and closes once the
  fix is in `done/`; one in `done/` stays there. Each dependent in review or
  done gets a re-check line in its `## Test log`.
- With a project map, the report also becomes one class-and-case line
  under its `## Known edges`.

## The fix pass

Every failure found after a task lands goes through one fix pass: a plan's
failing test commands, a flaky test at a task's landing (`help proof`), the
human test's `- fail:` lines and `--reject`. Fix if fixable is the rule.

- Each failing command gets one fix task (**Found by**: agent) with the
  command as its **Tests**, its Done when naming the command, and its
  failure lines under `## Test log`. It points at its owner: the plan member
  whose **Tests** runs the command, else the member whose
  `### Files changed` the failure lines name.
- A flaky test (failed, then passed its rerun) gets a fix task too: it makes
  the test pass on every run, or deletes it when another test proves the
  same behavior. A command stopped at `TEST_TIMEOUT` is a failure like any
  other.
- A failure no member owns also gets a bug report in `docs/bugs/` with a
  `**Fix task**: #N` line, so `status` counts it; `proof` removes the report
  when that fix lands.
- A command an open fix task already runs adds a dated note to that task's
  `## Test log` in place of a second task.
- Each call is one round, one `- Round N` line in the plan's `## Fix pass`
  section. After round 10 a command still failing gets one `backlog/` task,
  `Research: <command> still fails after 10 fix rounds`, with every round's
  failure lines and the fix tasks tried; the plan stays open. A person's
  report (`- fail:` or `--reject`) always gets its fix task.

## Plan sign-off (`plan:N`)

Your one sign-off for a plan `work` built; it closes on code its test task
proved. `--dry-run` says when ship runs the test task first, and moves nothing.

0. **Your results first.** Each `- fail: <what you saw>` line under the
   human test's `## Results` becomes a fix task through the fix pass and turns into
   `- filed #N: …`; nothing moves, exit 1. This runs at any plan state.
1. The plan must read **review** (`help plan`). Otherwise ship names each
   open, unproven or missing member, each `held: fix #N`, and each open fix
   task, then stops. When a member or fix waits in `backlog/`, `next/` or
   `doing/`, its last line is `Next: ./sprint.sh work plan N, then
   ./sprint.sh ship plan:N`; otherwise each line names its own step.
2. A live work run on a member, or a prerequisite outside the plan not yet
   in review, holds the sign-off; then the Checks run; a failing one exits 1
   before the test task.
3. The plan's test task (from `plan start`: every member's tests, then the
   full suite, each failure to the fix pass) must have passed on this code:
   its Proof line, and `docs/tmp/plan-test-N.pass` matching a fingerprint of
   the code (files outside `docs/tasks/`, `plans/`, `bugs/`, `tmp/`). With the
   pass missing or stale, ship runs it first; a failure files fixes, names
   `./sprint.sh work plan N`, moves nothing, exit 1. A plan with nothing to
   test has no test task and goes straight on.
4. With the tests green, it makes or refreshes the human test, last: each
   `## Signoff (human)` item, tagged with its task id. A human test exists
   only when a check needs a person; a worker's `### Assumptions` are its
   calls, never checks. It lists each `- Consequence:` line and asks
   **Is plan N ready to close?** On `y`,
   every member and the human test move to `done/` and the plan retires
   into `docs/history/`.

**`--test-later`** closes the plan now and parks its human test in
`review/` (`**From plan**: N`, a dated `**Deferred**:` line) for checks that
need the product live. Run it, then `ship --accept <id>`: each `- fail:`
line becomes a fix task, and the test closes once its fixes are done.

## Usage

    ./sprint.sh ship                  # list review/; close what Tests prove
    ./sprint.sh ship 293              # only task #293
    ./sprint.sh ship --dry-run        # run the tests, report, move nothing
    ./sprint.sh ship --no-break       # skip the breaker
    ./sprint.sh ship --steady         # breakers one at a time (--jobs N: N)
    ./sprint.sh ship --accept 293     # your sign-off for #293
    ./sprint.sh ship --reject 293 "what is wrong"
    ./sprint.sh ship plan:28          # sign off plan 28
    ./sprint.sh ship plan:28 --test-later

Exit 1 when a named test fails or `plan:N`'s test task fails,
else 0. Each run ends with one result line and the next command:

    ▸ 1 shipped, 0 sent back to work, 1 held, 0 skipped (no **Tests**)
    Next: ./sprint.sh status
