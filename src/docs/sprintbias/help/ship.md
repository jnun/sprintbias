Ship finished work: close `review/` tasks to `done/`. `work` lands a task in
`review/`; `ship` is the one way on to `done/`.

Bare `ship` lists what waits in `review/` and what each needs, and closes the
tasks whose Tests pass; a started plan's members wait for `ship plan:N`, so
the plan closes as one unit. An agent may run `ship <id>` or bare `ship`,
which close only what Tests prove. `--accept` and `plan:N` are your
sign-off. In order:

- **The breaker first** — for a task in no plan, or every task under
  `BREAK=on`, ship runs the breaker once on each task without a
  `**Breaker**:` line, 2 at a time (4 in fast mode; `--steady` one,
  `--jobs N` N). Under `BREAK=plan` (the default) a plan member was broken
  in polish already. A task whose proof the breaker removed goes back to
  `next/`. A breaker crash or timeout stamps the task checked-not-run and it
  signs off as it was. `--no-break` or `BREAK=off` skips it.
- **Checks next** — the policy docs' `Check:` commands run once, before any
  Tests; a failure exits 1 and moves nothing.
- **Tests** — each task's named scripts run; all green → `done/`.
- **`--accept <id>`** — your sign-off for a task with no **Tests** (named
  Tests still run and must pass). A person-only task (**Owner**: human)
  closes on it from `backlog/`, `next/` or `review/`.
- **`--reject <id> "what is wrong"`** — files a linked fix task (below).
- **`plan:N`** — your sign-off for a whole plan; it polishes first when the
  code moved since the last green polish (below).

Before closing anything, ship files the `### Doc follow-ups` lines from
review/ and done/ into the one backlog task that tracks them.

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
- Scripts live under `docs/tests/` or a folder in config `TEST_ROOTS`
  (`TEST_ROOTS=scripts/ ios/scripts/`); ship runs only those.
- `.sh` runs with bash; other files with config `TEST_RUN`
  (`TEST_RUN=scripts/pytest.sh {file}`), else `.py` with
  `python3 -m pytest -q`, an executable directly. Each runs once per run.
- `none`, no field, or prose naming no script → the task waits for
  `./sprint.sh ship --accept <id>`.

A failing, missing or out-of-tree test sends the task back to `next/` with a
`## Rework (round N)` item per failure, so `work` fixes it. A task polish
stamped `**Overwritten**:` goes to `done/` without its tests. Once every
member of a plan sits in `done/`, ship names `./sprint.sh plan done <id>`.

## Reject

    ./sprint.sh ship --reject 412 "Saving crashes with TypeError
    - export drops the last row
    - human: the empty state reads cramped"

- The fix task carries `**Fixes**: #412` and the original's **Crew**,
  **Plan** and **Tests**.
- Each `- ` item (else each paragraph) becomes a **Done when (automated)**
  line; one marked `human:` or about look and feel goes under
  **Signoff (human)**. The full report goes in its `## Test log`.
- The original stays in `review/` with `**Held**: fix #<new>` and closes
  once the fix is in `done/`. Each dependent in review or done gets a
  re-check line in its `## Test log`.
- With a project map, the report becomes one line under its
  `## Known edges`, phrased as class and case: "re-import: the same file
  twice duplicates contacts".
- A task in `done/` gets the same fix task and stays in `done/`.

## Plan sign-off (`plan:N`)

Your one sign-off for a plan `work` built. It closes on code polish proved,
and runs the polish pass itself when it needs to. `--dry-run` previews it,
runs no polish and moves nothing.

0. **Your results first.** Each `- fail: <what you saw>` line under the
   human test's `## Results` becomes a fix task and turns into
   `- filed #N: …`; nothing moves, exit 1. This runs at any plan state.
1. The plan must read **review** (`help plan`). Otherwise ship names each
   open, unproven or missing member, each `held: fix #N`, and each open fix
   task, then stops.
2. A live work run on a member holds the sign-off.
3. Polish must have passed on this code: `docs/tmp/polish-plan-N.pass`
   matches a fingerprint of the files outside `docs/tasks/`, `docs/plans/`,
   `docs/bugs/` and `docs/tmp/`, and then ship runs no suite and no breaker.
   With the stamp missing or stale, ship prints `Not polished on this code
   yet` and runs the plan's polish pass (`help polish`). A green pass goes
   on to step 4; a pass that files work or stays red names what it filed and
   `./sprint.sh work`, moves nothing, exit 1. `--dry-run` says ship polishes
   first and runs nothing.
4. It refreshes the human test (every `## Signoff (human)` item tagged
   `#ID:`, every `### Assumptions` line tagged `#ID assumed:`), lists each
   `- Consequence:` line, and asks **Is plan N ready to close?** On `y`,
   every member, each person-only member and the human test move to
   `done/`, and the plan retires into `docs/history/`. Any other answer
   moves nothing.

**`--test-later`** closes the plan now and parks its human test in
`review/` (`**Plan**: none`, `**From plan**: N`, a dated `**Deferred**:`
line) for checks that need the product live. Later refreshes add new checks
to that same test. Run it, then `ship --accept <id>`: each `- fail:` line
becomes a fix task first, and the test closes once its fixes are in `done/`.

## Usage

    ./sprint.sh ship                  # list review/; close what Tests prove
    ./sprint.sh ship 293              # only task #293
    ./sprint.sh ship --dry-run        # run the tests, report, move nothing
    ./sprint.sh ship --no-break       # skip the breaker
    ./sprint.sh ship --steady         # breakers one at a time (--jobs N: N)
    ./sprint.sh ship --accept 293     # your sign-off for #293
    ./sprint.sh ship --reject 293 "what is wrong"
    ./sprint.sh ship plan:28          # sign off plan 28 (same as plan 28)
    ./sprint.sh ship plan:28 --test-later

Exit 0 when no named test failed, 1 when one did (those tasks went back to
`next/`) or when `plan:N`'s polish pass files work or stays red. Each run ends with one
result line and the next command:

    ▸ 1 shipped, 0 sent back to work, 1 held, 0 skipped (no **Tests**)
    Next: ./sprint.sh status
