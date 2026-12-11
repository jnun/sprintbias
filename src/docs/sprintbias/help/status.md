Show where the project stands and the one command to run next. No AI.

Each task folder prints with what it means: backlog (waiting to be planned),
next (ready to work; K held on your decision), doing (being
worked now), review (built, waiting for sign-off), done (signed off). The
lists under it name a command per item:

- **Yours** — person work (`**Owner**: human`), a decision task among it:
  write the answer under its `## Decision`, then
  `./sprint.sh ship --accept <id>`.
- **In progress** — each `doing/` task reads `running now`, or `no live run`
  with the `./sprint.sh work <id> --force` that resumes it.
- **Waiting for sign-off** — `review/` is built work. Tests
  set → `./sprint.sh ship <id>` runs them and closes it green. No Tests →
  your sign-off, `./sprint.sh ship --accept <id>`. A human test is yours to
  run; write what you saw under its `## Results`.

**Running now**, under **Last run**, names the `work` or `ship` run that owns
this checkout: its plan, start time, pid (`kill <pid>` stops it) and tasks.
Check it before you start a run.

Plans print one line each, as bare `./sprint.sh plan check` does; a plan that
needs you keeps its folder word and the note names the first cause.
`./sprint.sh plan check <id>` drills down to each cause, member and command.

It ends like every command: one plain result line, then
`Next: ./sprint.sh …`, the single best step for the whole project (ready work
first, then sign-off, a plan in review, a done plan to retire, a plan that
needs you, a plan with open work, the backlog).

## One task (`<id>`)

    ./sprint.sh status <id>

Read-only, no AI. Why one task sits where it does:

- **Folder** and what it means.
- **Plan**: `Plan: 12`, `Plan: 12 (also in 15)` when several plans list it,
  or `none`.
- **Depends on** with each id's folder, and **Dependents**: the tasks whose
  Depends on line names this one.
- **Proof** when it has one, else its **Tests**.
- **Done when**: boxes checked of total. **Signoff**: the checks only you
  can make, and the plan's human test that gathers them; `none` when tests
  prove it all.
- **Needs you**: the same cause lines `plan check <id>` prints, each with its
  command; or **Why**: the reason it is not in review yet.

It ends with one result line and `Next: ./sprint.sh …`: `chat <id>` for an
undefined task, `status <dep>` while it waits on another task, `work <id>`
for ready or stuck work, `ship <id>` for work in review with Tests,
`ship --accept <id>` for your sign-off.

A bare number always means a task. `007` and `#7` read as 7. An unknown id
prints `No task N.` and exits 1; when a plan has that id, the line
`Plan N: ./sprint.sh plan check N` follows, as it does under a task that
shares its id with a plan.

Usage:
  ./sprint.sh status
  ./sprint.sh status <id>
