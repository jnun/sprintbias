Plan verbs: improve, start, check and retire a plan. Write one with
`chat plan` (`help chat`).

**plan think [id]** — improves a plan and aligns its members, product first,
by the five steps in `docs/sprintbias/guides/build.md`. As **Product Owner**
it names the big problem, sketches the fix from the code, and holds the plan
to it: a stronger member replaces a weaker one, a gap gets a new member.
As **Chief Platform Architect** it checks each unstarted member against the
code and gives a verdict: KEEP, TRIM (scope cut in place), or
DONE ALREADY / NOT REAL / OFF GOAL (taken out of the plan with file:line
evidence; the task file stays). Each kept member is reworked into the
leanest provable build and names its files on a **Touching:** line.

It reads `plan check`'s Shape block as facts: a `split` member becomes tasks
that each fit one session, wired with **Depends on**; a `sweep` moves into
its own task after the change. A sound plan passes a second time unchanged.
A started member stays as it is; more from it becomes a new task.

Each call is written once, in the file it governs: a member's in its
`## Notes`, the plan's under `## Decided` (`- Decided: X, because Y`), and a
call that changes what people read or can do as `- Consequence: X, was Y,
because Z`. It ends with a **Changes** list (every file touched, `+N −M`)
and a **Deleted** list (each part it removed, and why). A goal question
goes to `chat plan <id>`.

**plan start [id] [--commit-only]** — organize the plan, then move its
workable members into `next/` through the readiness check (the one
`work <id>` runs); bare, it asks which plan.

First, one AI pass organizes the plan: it reads every `backlog/` and `next/`
member together beside the Shape block, sets **Depends on** so each area is
built once, foundation first, merges a member that would rebuild another's,
gives each member a targeted check, and has each Done when name the part of
the Goal it delivers. Each `## Signoff (human)` item a machine can prove (a
simulated flow, an emulated device, a rendered page) becomes a Done when line
with its test; the kept ones say why only a person can judge them. Each change
is a `- Decided:` line in the plan. The shell then checks the result (no
**Depends on** cycle, a targeted check per member); a failure gets one repair
turn, then plan start stops, names the check, and moves nothing. A **Tests**
line that names only the whole suite, or only scripts the suite's own script
runs (with no filter arguments), goes to the repair turn too; one left
after it prints a ⚠ and the start goes on. A re-run on
unchanged members prints `Organized: unchanged since <time>`; `--commit-only`
skips the pass. `plan think` is the deeper, optional pass; both read the same
architect questions. Then each member goes through the readiness check:

  backlog/  → READY → next/ · a Done when that names no test → stays ·
              COMPLETE (already built) → review/
  next/     → vetted stays · unvetted goes back to backlog/ and is checked
  doing/ review/ done/ → skipped with a notice
  missing   → error

A member enters `next/` when each prerequisite is in `next/` or later, or
starts with it; a prerequisite left in `backlog/` holds it there, named. A
question with no suggestion becomes your `**Owner**: human` decision task
with `**Safety hold**: <the question>`; the member waits on it in `next/`.
Answer it under `## Decision`, then `./sprint.sh ship --accept <id>`.

Plan start adds the plan's test task, listed last: after every member lands, it runs every member's tests, then the full suite, and each failure goes to the fix pass.

`--commit-only` skips the readiness check; the dependency rule still holds.
Plan start leaves each `## Signoff (human)` item in its member and prints
`Human test after the plan's tests: N checks`, or `Human test: none needed`.
A human test exists only when a check needs a person, and it comes after all
automated work: once every member lands and the test task is green, the run
moves every member's and the plan's items, tagged `#ID:`, into the plan's
**human test**, one `**Owner**: human` task in `review/`, listed last. A
worker's `### Assumptions` print with its calls and are never checks. A check
added later moves on the next `work plan N`, `plan check N` or `ship plan:N`.
It ends with one line per person-only task:

  You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID

**plan check [id]** — a plan health report from the files; it calls no AI
and changes no file but the human test and the test task.

Bare, it prints one line per plan, the line `status` prints:

  backlog   every member in `backlog/`; `work plan N` starts it
  next      started, nothing worked yet
  doing     work begun: `(K of T open, running)` or `(… paused)`
  review    every member in review; sign-off next
  done      every member signed off

A plan that needs you adds the cause: `next (held on #N: <question>)`. With
an id it reports:

  - **Counts** — open · in review (with proof) · signed off, with flags for
    unproven, `held: fix #N`, or an open fix task.
  - **Members** — once a run added any: `planned #140 · added by runs #57
    (fix for #12)`, read from the reason a run-added member line ends with.
  - **Lifecycle** — each member's folder, or `missing`.
  - **Definition** — `undefined`, `defined`, `in process`, `abandoned`.
  - **Shape** — member count, the critical path (longest **Depends on**
    chain), the widest set that can run at once, any loop, and members that
    edit the same file. A member too big for one session gets a flag:
    `split` (3 or more kinds of change among migration, rule, UI and suite
    update; over 8 Done when items; or over 15 Touching paths) or `sweep`
    (one item updates 10 or more suites). Shape is advice.
  - **Person steps** — the `You need to do` lines, while open.
  - **Needs you** — `#ID cause: evidence` and the command that clears it:
    `held`, `failed`, `stalled` (an idle `doing/` claim, STALL_MIN 15
    minutes), `sent-back` (twice or more), `missing`, `unproven`.
  - **Why it is not in review** — per other open member: its open question,
    the prerequisite it waits on, its `## Rework` reason, or last `## Outcome`.

Each report ends with `Next: ./sprint.sh …`. A review plan lists its close
steps instead: run the human test, read what changes for people, then
`ship plan:N`.

Exit codes: `0` nothing needs you, or no plans yet · `1` misuse · `3` a plan
needs you.

**plan done [id]** — retire a plan once every member is in `done/`. It
writes `docs/history/YYYY-MM-DD-plan-N-<slug>.md` (Goal, Why, Decided, one
line per member with its `**Summary**:`), removes the plan file, and prints
a changelog line; with a member open it reports what remains. `ship plan:N`
runs it on your `y`. It names follow-ups (**From plan**: N) with a
`newplan … from:N` line. No AI.

Usage:
  ./sprint.sh plan think  [id] [--model <id>]
  ./sprint.sh plan start  [id] [--commit-only] [--model <id>]
  ./sprint.sh plan check  [id]
  ./sprint.sh plan done   [id]

Model roles: plan think → PLAN_THINK, plan start → GATE; the order and
`-g`/`-c` are in `help config`.

The path: `newplan` → `chat plan` → `plan think` (optional) → `work plan N`
(starts, builds, then runs the plan's test task) → `plan check` → `ship plan:N` (yours).
