Show where the project stands and the one command to run next. No AI.

Each task folder prints with what it means: backlog (waiting to be planned),
next (ready to work: the sprint), doing (being worked now), blocked (cannot
start yet), review (built, waiting for sign-off), done
(signed off). The lists under it name a command per item:

- **Blocked** — `./sprint.sh chat <id>` answers its questions.
- **In progress** — a run has it; if that run stopped,
  `./sprint.sh work <id> --force` resumes it.
- **Waiting for sign-off** — `review/` is built work, not blocked work. Tests
  set → `./sprint.sh promote <id>` runs them and closes it green. No Tests →
  your sign-off, `./sprint.sh promote --accept <id>`. A human test is yours to
  run; write what you saw under its `## Results`.

Plans print one line each, the same line bare `./sprint.sh plan check`
prints: `plan N  <word>  <title>  (note)`, in the folder words backlog, next,
doing (running or paused), blocked (the note names the first cause), review
and done; `./sprint.sh help plan` defines each word. `./sprint.sh plan check
<id>` is the drill-down: each cause, each member, and its command. Nothing is
stamped; folders stay the status.

It ends like every command: one plain result line, then
`Next: ./sprint.sh …`, the single best step for the whole project (ready work
first, then sign-off, a plan in review, a done plan to retire, a blocked
task, a plan with open work, the backlog).

## One task (`<id>`)

    ./sprint.sh status <id>

Read-only, no AI. Answers why one task sits where it does:

- **Folder** and what it means.
- **Plan**: `Plan: 12`, `Plan: 12 (also in 15)` when several plans list it,
  or `none`.
- **Depends on** with each id's folder, and **Dependents**: the tasks whose
  Depends on line names this one.
- **Proof** when it has one, else its **Tests**.
- **Blocked**: the same cause lines `plan check <id>` prints, each with its
  command; or **Why**: the reason it is not landed yet.

It ends with one result line and `Next: ./sprint.sh …`: `chat <id>` for an
undefined task, `status <dep>` while it waits on another task, `work <id>`
for ready or stuck work, `promote <id>` for landed work with Tests,
`promote --accept <id>` for your sign-off. A task in no plan gets the task
form (`work <id>`) wherever a plan command would go.

A bare number always means a task. `007` and `#7` read as 7. An unknown id
prints `No task N.` and exits 1; when a plan has that id, the line
`Plan N: ./sprint.sh plan check N` follows, as it does under a task that
shares its id with a plan.

## Edge-case scorecard (`--edges`)

    ./sprint.sh status --edges [plan:N]

Read-only, no AI. How well the agents catch defects before you see the work:

- **Caught by agents** — the `**Breaker**: N cases tried · N fixed · N filed`
  lines on landed tasks (`review/` + `done/`), summed, with the `· $cost` each
  run adds.
- **Found by you (escaped)** — fix tasks carrying `**Fixes**: #N`, filed by
  `promote --reject` (a `review/` task, or a `done/` task found broken later)
  or by a human test's failures.
- Landed tasks split into **Breaker** vs **No breaker** columns, so the escape
  rate per 10 tasks with the breaker sits next to the rate without it.
- **Catch rate** = agent-found ÷ (agent-found + you-found), on checked work.
- **Escaped past the breaker** lists each such fix task: the cases to learn
  from. Report every defect you find through `promote --reject` so the count
  stays honest; each also becomes a `## Known edges` line in the project map.

`plan:N` limits it to plan N's tasks.

Usage:
  ./sprint.sh status
  ./sprint.sh status <id>
  ./sprint.sh status --edges [plan:N]
