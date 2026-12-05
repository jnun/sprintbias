Plan verbs: improve, start, check and retire a plan. Write one with
`chat plan` (`help chat`).

**plan think [id]** — improves a plan and aligns its members, product first,
by the five steps in `docs/sprintbias/guides/build.md`. As **Product Owner**
it names the big problem, sketches from the code how to solve it, and holds
the plan to that sketch: a stronger member replaces a weaker one, a gap gets
a new member. As **Chief Platform Architect** it checks each unstarted member
against the code and gives a verdict: KEEP, TRIM (scope cut in place), or
DONE ALREADY / NOT REAL / OFF GOAL (taken out of the plan with file:line
evidence; the task file stays). Each kept member is reworked into the
leanest provable build and names its files on a **Touching:** line.

It reads `plan check`'s Shape block as facts: a `split` member becomes tasks that each fit one session, wired with **Depends on**; a `sweep` moves into its own task after the change.
It applies the result to the plan and its unstarted members; a sound plan
passes a second time unchanged. A member already
in doing/, review/ or done/ stays as it is; more from it becomes a new task.

Each call is written once, in the file it governs: a member's in its
`## Notes`, the plan's under `## Decided` (`- Decided: X, because Y`), and a
call that changes what people read or can do as `- Consequence: X, was Y,
because Z`. It ends with a **Changes** list (every file touched, `+N −M`)
and a **Deleted** list (each part it removed, and why). A goal question
goes to `chat plan <id>`.
`plan think` leaves task files in their folders; `plan start` moves them.

**plan start [id] [--commit-only]** — check, then move the plan's workable
members into `next/`. Each member goes through the readiness check (the
one `work <id>` runs):

  backlog/  → READY → next/ · a Done when that names no test → stays ·
              COMPLETE (already built) → review/
  next/     → vetted stays · unvetted goes back to backlog/ and is checked
  doing/ review/ done/ → skipped with a notice
  missing   → error

A member enters `next/` when each prerequisite is in `next/`, `doing/`,
review or done, or starts with it. A prerequisite left in `backlog/` holds the
member there, with a line naming it. A question with no suggestion becomes
your `**Owner**: human` decision task with `**Safety hold**: <the
question>`; the member waits on it in `next/`. Answer it under
`## Decision`, then `./sprint.sh ship --accept <id>`.

`--commit-only` moves `backlog → next` without the readiness check; the
dependency rule still holds. When the plan or a member lists
`## Signoff (human)` items, the start moves them, tagged `#ID:`, into the
plan's **human test**: one `**Owner**: human` task in `review/` you run once
the plan lands. A check added later moves on the next `plan start`, `work plan N` or
`plan check N`.
It ends with one line per person-only task:

  You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID

Bare `plan start` asks which plan.

**plan check [id]** — a plan health report from the files; it calls no AI
and changes no file but the human test.

Bare, it prints one line per plan, the line `status` prints, in the folder
words:

  backlog   every member in `backlog/`; `work plan N` starts it
  next      started, nothing worked yet
  doing     work begun: `(K of T open, running)` or `(… paused)`
  review    every member in review; sign-off next
  done      every member signed off

A plan that needs you adds the cause: `next (held on #N: <question>)`. With
an id it reports:

  - **Counts** — open · in review (with proof) · signed off, plus flags for
    each member unproven, `held: fix #N`, or an open fix task.
  - **Lifecycle** — the folder of each member; a member with no task file
    reads `missing`.
  - **Definition** — `undefined`, `defined`, `in process`, `abandoned`.
  - **Shape** — member count, the critical path (longest **Depends on**
    chain), the widest set that can run at once, any loop, and the members
    that edit the same file. A member too big for one session gets a flag:
    `split` (3 or more kinds of change among migration, rule, UI and suite
    update; over 8 Done when items; or over 15 Touching paths) or `sweep`
    (one item updates 10 or more suites). Shape is advice.
  - **Person steps** — the `You need to do` lines, while open.
  - **Needs you** — `#ID cause: evidence` and the command that clears it:
    `held`, `failed`, `stalled` (an idle `doing/` claim, STALL_MIN 15
    minutes), `sent-back` (twice or more), `missing`, `unproven`.
  - **Why it is not in review** — one line per other open member: its open
    question, the prerequisite it waits on, its `## Rework` reason, or its
    last `## Outcome`.

Each report ends with `Next: ./sprint.sh …`; a review plan lists its close
steps:

    Plan 27 reads review: every member in review. To close it:
      1. Run the human test #534 (2 open check(s)), top to bottom:
           docs/tasks/review/534-human-test-for-plan-27-portable-shell-setup.md
         Write each failure as '- fail: <what you saw>' under its ## Results.
      2. Read what changes for people:
           #558    the store listing names the shell, not the installer
      3. Approve:  ./sprint.sh ship plan:27

Exit codes: `0` nothing needs you, or no plans yet · `1` misuse · `3` a plan
needs you. Under `set -e`, read 3 as a finding: `plan check 4 || rc=$?`.

**plan done [id]** — retire a plan once every member is in `done/`. It
writes `docs/history/YYYY-MM-DD-plan-N-<slug>.md` (Goal, Why, Decided, one
line per member with its `**Summary**:`), removes the plan file, and prints
a changelog line. With a member open it reports what remains. `ship plan:N` runs it on your `y`. Tasks filed from the plan's work
(**From plan**: N) are named with `./sprint.sh newplan "… — follow-ups"
from:N`. Pure shell, no AI.

Usage:
  ./sprint.sh plan think  [id] [--model <id>]
  ./sprint.sh plan start  [id] [--commit-only] [--model <id>]
  ./sprint.sh plan check  [id]
  ./sprint.sh plan done   [id]

Model roles: plan think → PLAN_THINK, plan start → GATE (e.g. `--model
opus`); the order and `-g`/`-c` are in `help config`.

The path: `newplan` → `chat plan` → `plan think` (optional) → `work plan N`
(starts, builds and polishes) → `plan check` → `ship plan:N` (yours).
