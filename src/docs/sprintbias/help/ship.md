Ship finished work: close `review/` tasks to `done/`, the one way there.

Bare `ship` lists what waits in `review/` and closes the tasks whose Tests
pass; a started plan's members wait for `ship plan:N`. An agent may run
`ship <id>` or bare `ship`; `--accept` and `plan:N` are your sign-off. In
order:

- **The breaker first** — for a task in no plan, or every task under
  `BREAK=on`, ship runs the breaker once on each task without a
  `**Breaker**:` line, 2 at a time (4 in fast mode, or `--jobs N`). Under
  `BREAK=plan` (the default) polish broke plan members already. A task whose
  proof the breaker removed goes back to `next/`; a breaker crash or timeout
  stamps the task checked-not-run. `--no-break` or `BREAK=off` skips it.
- **Checks next** — the policy docs' `Check:` commands run once, before any
  Tests; a failure exits 1 and moves nothing.
- **Tests** — each task's named scripts run; all green → `done/`.
- **Several ids** — `ship 12 13` closes each in turn, prerequisites first,
  one result line per id; exit 1 when one stays short of `done/`.
- **`--accept <id>`** — your sign-off for a task with no **Tests** (named
  Tests still must pass). A person-only task (**Owner**: human) closes on
  it from `backlog/`, `next/` or `review/`.
- **`--reject <id> "what is wrong"`** — files a linked fix task (below).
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
`## Rework (round N)` item per failure. A task polish stamped
`**Overwritten**:` closes without its tests.

## Reject

    ./sprint.sh ship --reject 412 "- export drops the last row
    - human: the empty state reads cramped"

- The fix task carries `**Fixes**: #412` and the original's **Plan** and
  **Tests**.
- Each `- ` item (else each paragraph) becomes a **Done when (automated)**
  line; one marked `human:` or about look and feel goes under
  **Signoff (human)**. The full report goes in its `## Test log`.
- An original in `review/` gains `**Held**: fix #<new>` and closes once the
  fix is in `done/`; one in `done/` stays there. Each dependent in review or
  done gets a re-check line in its `## Test log`.
- With a project map, the report also becomes one class-and-case line
  under its `## Known edges`.

## Plan sign-off (`plan:N`)

Your one sign-off for a plan `work` built; it closes on code polish proved.
`--dry-run` says when ship polishes first, and moves nothing.

0. **Your results first.** Each `- fail: <what you saw>` line under the
   human test's `## Results` becomes a fix task and turns into
   `- filed #N: …`; nothing moves, exit 1. This runs at any plan state.
1. The plan must read **review** (`help plan`). Otherwise ship names each
   open, unproven or missing member, each `held: fix #N`, and each open fix
   task, then stops.
2. A live work run on a member, or a prerequisite outside the plan not yet
   in review, holds the sign-off; then the Checks run; a failing one exits 1
   before any polish.
3. Polish must have passed on this code: `docs/tmp/polish-plan-N.pass`
   matches a fingerprint of the code (files outside `docs/tasks/`,
   `plans/`, `bugs/`, `tmp/`). With the stamp missing or stale, ship prints
   `Not polished on this code yet` and runs the plan's polish pass
   (`help polish`). A pass that files work or stays red names what it filed
   and `./sprint.sh work`, moves nothing, exit 1.
4. It refreshes the human test (each `## Signoff (human)` item and
   `### Assumptions` line, tagged with its task id), lists each
   `- Consequence:` line, and asks **Is plan N ready to close?** On `y`,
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

Exit 1 when a named test fails or `plan:N`'s polish files work or stays red,
else 0. Each run ends with one result line and the next command:

    ▸ 1 shipped, 0 sent back to work, 1 held, 0 skipped (no **Tests**)
    Next: ./sprint.sh status
