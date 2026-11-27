Discuss a task with an AI to turn it into a well-defined, workable task.
It sizes the task up first, then routes to the right depth:

  - Blank stub → drafts the durable brief (## Problem + ## Done when
    (automated) + ## Signoff (human)) from what the project already holds:
    the title, linked feature, plan or parent, the project map, features,
    ideas and past decisions. It opens with that draft and says the size:
    small (one confirm and done), one job (fills the gaps), or bigger
    (proposes a split or a plan). It asks only what the context cannot
    settle, one numbered choice at a time with a (suggested) pick; how to
    implement stays the developer's call
  - Several jobs bundled together → proposes a breakdown, and on your OK
    creates the sub-tasks with `./sprint.sh newtask` (real IDs, standard
    template, **Parent** linked back so `newplan "…" parent:N` gathers
    them), then chats through each to add real detail. The parent folds into
    its first child, so every dependency edge stays valid.
  - Genuinely one rough job → refines it in place, one detail at a time:
    ask a question, polish your answer with you, edit the file right then,
    move to the next gap.
  - Already looks defined → stress-tests it across goal fit, scope,
    criteria, assumptions, risk, dependencies, and alternatives, recording
    what it finds in a ## Think Notes block.

It moves between these modes as facts emerge. The result is a user-story
brief: clear problem, what done looks like, optional hints and file paths; no
code. To split a task without the conversation, use `split`.

Several tasks to define? Give `chat` several ids — `./sprint.sh chat 11 12 13`
— and it talks them through one after another, each in a fresh session. When
one conversation ends (`/quit`), it shows `[2/3]` and the next id: Enter goes
on, `q` stops. The run ends with the ids done and the ids left, any that failed
offered again with them as a copyable `./sprint.sh chat …` line. A missing id is reported and skipped, a
repeated id runs once, and `--model` applies to every task. An id-first list is
ids only (no ranges, no words); `chat bugs` ends with such a line for its new
tasks.

With no task id, on a real terminal `chat` opens a short menu: **new task**,
**new plan**, **sweep a folder** (backlog / next / blocked), **author a plan**,
and **bug inbox**. Each has a direct word: `chat newtask [name]`,
`chat newplan [name]`, `chat <folder>`, `chat plan`, `chat bugs`. Off a
terminal (agent or CI) bare `chat` goes straight to the sprint walk.

`chat sprint` (and bare `chat` off a terminal) widens the lens from one task to
the whole sprint — a fast health check over `next/` and `blocked/`. A shell
preflight (no AI, so cost scales with problems found, not sprint size) checks dependency integrity, stage correctness, and stale markers, then the
conversation walks what it found one finding at a time, most-blocking first:

  - broken dependency edges (a Depends on / Dependents id with no task on disk;
    a one-way edge where A depends on B but B's Dependents omits A)
  - dependency-stage violations (a `next/` task depending on something still
    in `backlog/` — ordering gap — or in `blocked/` — dependent on hold while
    the prerequisite is undefined)
  - blocked-limbo (a `blocked/` task with no `**Status: BLOCKED**` and no
    `## Questions` — almost always mis-filed; the default fix is to move it
    back to `backlog/` to reconsider)
  - stale-ready (a `next/` task with no `**Status: READY**` stamp)
  - outstanding questions (an open item that leaves a task short of READY) —
    each surfaced verbatim; once you answer, the answer becomes body
    instruction and the question is deleted
  - orphaned parents and dependency cycles

It opens with a ≤3-line summary (queued count, runnable frontier, findings
count) and offers to act on each finding — fix an edge, move a mis-parked
file, stamp a marker — or chain into `chat <id>` for anything that needs
real definition work. (`plan think` critiques a *plan* instead.) A clean
board or an empty `next/` reports and exits without spending a token.

With a STAGE FOLDER name (`blocked`, `next`, or `backlog`), `chat` sweeps that
whole folder one task at a time, verdict first. Each task gets a card from a
cheap model, so you can keep, define or kill it without opening the file:

    [1/12] 214-export-button.md  backlog/
      Created 2026-09-10 (47 days), alignment 7/10, RELEVANT
      Solves: <what the task does or fixes>
      Impact: <what landing it changes today: files or behavior>
      WORKABLE                      (or NEEDS UPDATE: <the one thing to change>)
      Status: READY
      <recommendation>
      [w] … (suggested)  [d] …  [p] Add to plan  [k] …  [s] Skip  [q] Quit

Created and its age come from the task header. Alignment (1-10) and
**OUTDATED** (already done, not a real problem, or superseded) are judged
against the code, `docs/project.md` when present, and the
`- Decided:` lines in `review/` and `done/` tasks that touch the same files. A
value the model leaves out prints `?`. One key is marked `(suggested)`:
COMPLETE on `backlog/` or `blocked/` suggests [w] (the gate files it to
`review/`), otherwise OUTDATED suggests [k], NEEDS UPDATE [d], WORKABLE [w].
The next card's verdict loads in the background while you read this one; a
card whose file changed meanwhile (say, by [d]) is fetched again.
Verdict **BLOCKED** means *this* task cannot start — no reasonable reading of
it, or it needs access or credentials only you hold — not “has an open Depends
on.” An open choice with a reasonable pick is decided and recorded as
`- Decided: X, because Y`, not blocked. A BLOCKED verdict names
`./sprint.sh chat <id>`. **UNDEFINED** means too thin to act on yet.
Ordinary deps are pipeline ordering: the task is **dependent** (on hold); `work`
holds it until prerequisites finish. A dep that sits in the `blocked/` *folder*
is different (that prerequisite cannot start yet) and is called out separately —
the dependent stays on hold; the prerequisite is the blocked one.

  - [w] work it   — from `next/`: start it (`doing/`). From `blocked/` or
                    `backlog/`: **commit to sprint via the shared workability
                    gate** (READY → `next/`, BLOCKED → `blocked/` with a reason,
                    COMPLETE → `review/`). Never a raw promote into `next/`.
  - [d] define it — go deep: hand the task to the full `chat <id>` conversation
                    (the strongest model). When define is done, type `/quit` (or `quit`) to leave the
                    nested session and return to the next task in the sweep
  - [p] add to plan — file the task into a plan; it stays in its folder. The
                    open plans (no members yet, or one not in `done/`) list
                    one per line, `N  title  STATUS`, then `n  new plan`. One
                    key picks a plan; `n` asks for a name and runs `newplan`.
                    Enter cancels. A task already in a plan is refused and the
                    plan named. After a [d] session returns, [p] is offered
                    again before the sweep moves on
  - [k] kill it   — delete after confirming
  - [s] skip / [q] quit
                    (end of input, Ctrl-D or a closed window, ends the
                    sweep like [q] and prints the summary)

The sweep files tasks into plans but never starts one or edits its
**Status:**. Its summary lists each plan it touched, once, with its member count
and the next command in full: `./sprint.sh plan start N` for a plan with
`**Status:** STARTED` (the re-run gates the new member); otherwise
`./sprint.sh plan think N`, then `./sprint.sh crew up plan:N` when a crew member
is the orcha, else `./sprint.sh plan start N`.

When a swept task's **Depends on** points into `blocked/`, the sweep defines
that dependency too (in a fresh context), as `chat <id>` does.

**Decisions come one at a time.** In any chat session, when the AI has two or
more calls for you, it writes them as a checklist in
`docs/tmp/<subject>_discuss.md` (e.g. `task-231_discuss.md`): one `- [ ]` line
per issue, follow-up questions indented beneath it. Then it runs the work loop
on the first unchecked line: ask (numbered options, suggested pick), work it
through with you, do the doc or task updates your answer calls for, note the
decision, check the line off, re-read the checklist, and take the next
unchecked line. Clear-cut questions it settles itself. If you leave early, the
next `chat` on the same task or plan picks up at the first unchecked line.

With `plan` (or `plan <id>`), `chat` authors a plan file in `docs/plans/` —
conversational grouping, not task refinement. Bare `chat plan` picks a plan
(like bare `chat backlog`); `chat plan <id>` uses a *plan* id (never a task
id). Create the scaffold first with `newplan`. The session writes the plan
file — Goal, ordered member task IDs, parallelism notes (recorded, not acted
on), and `**Status:** DRAFT → READY` when you confirm — and does the planning
work around it: creates missing tasks with `newtask`, edits member tasks and
other plans' tasks, sets **Depends on** / **Dependents** across plans on both
sides (noting `Touched by plan N` on the other plan), and moves READY tasks
between `backlog/` and `next/`. With fast on it also builds and starts the
plan: it gets subagents, may run `plan start` and `work`, and builds a missing piece
itself or through a subagent, landing it in `review/` with a proof line. With
fast off, building and starting agents stay with `plan start` and `work`.
Commit, push, release, `promote --accept` and `promote plan:N` stay yours in
every mode.
When `plan think` has listed decisions for you (docs/tmp/plan-<id>_discuss.md),
`chat plan <id>` runs the work loop over that checklist first: plan-level
lines, then each task's lines in plan order. Each held task is raised by its verdict: DONE ALREADY shows where the
code already does it, then offers close (→ review/), trim to the gap, or
delete; NOT REAL walks the evidence that the problem isn't one, then offers
delete or keep-with-your-context; OFF GOAL says why it's off topic, then offers
delete or put off (stays in backlog/).
After authoring: optional `./sprint.sh plan think <id>` (dual-persona critique),
then `./sprint.sh plan start <id>` to commit members into the sprint (fast on:
the session may run it for you).

With `bugs`, `chat` sorts the bug inbox (`docs/bugs/`) into backlog tasks,
fast, and asks you nothing. A bug report is not a task: it lives flat, has no
dependency or status metadata. Handled reports leave the workspace (delete), so
one run empties the inbox.

Each report gets a quick verdict on a cheap model, several at once. The verdict
checks the code and names the **Standard** the report touches (the written rule
the fix follows, or the doc where a missing rule is written first). Then the
sweep acts on its lane:

  - FIXED  — the code already does it, or a task covers it: the report is
             deleted, and the summary lists each one with its evidence
  - TASK   — a clear defect: a fix task lands in `backlog/`, gleaned from the
             report as far as the code allows (Problem with steps, Done when
             naming the Standard, Decided lines where the report is thin)
  - DECIDE — you should settle it (unclear, or a decision bigger than one
             fix): the same backlog task, carrying the one question and its
             `(Suggestion: …)` under `### Questions for the developer`. Answer
             it with `chat <id>`, or all with `chat backlog` (that talk can
             also turn the answer into a plan). If `work` reaches it first, it
             takes the suggestion and records `- Decided:`.

The summary ends with one copyable `./sprint.sh chat <id>` line per new task,
marking the ones waiting on your answer with their question.

File a bug with `./sprint.sh newbug "…"`; a fix you already know is real
work goes straight in as `newtask`.

Usage:
  ./sprint.sh chat              # entry menu on a terminal (else the sprint walk)
  ./sprint.sh chat newtask [name]  # create a task and define it right away
  ./sprint.sh chat newplan [name]  # create a plan and author it right away
  ./sprint.sh chat <task-id>    # chat one task through
  ./sprint.sh chat <id> <id> …   # several tasks, one after another
  ./sprint.sh chat <folder>     # sweep one folder: blocked, next, or backlog
  ./sprint.sh chat plan [id]    # author a plan (plan id; bare = pick one)
  ./sprint.sh chat bugs         # sort the bug inbox → backlog tasks
  ./sprint.sh chat sprint       # walk the whole sprint's structural health
  ./sprint.sh chat <id> --model <id>   # pin the model for this run only

Provider for this run only (leading flags; does not rewrite config):
  ./sprint.sh -g chat <id>      # Grok Build
  ./sprint.sh -c chat <id>      # Claude Code
Default comes from docs/sprintbias/config (CLI / PROVIDER) or setup.sh.

Model for this run only: add --model <id> anywhere in the args, e.g.
  ./sprint.sh chat 42 --model opus
Precedence, highest first:
  --model flag / SPRINTBIAS_MODEL_CHAT env
    → config MODEL_CHAT → config MODEL_DEFAULT → tier default → CLI default
See and set persistent pins with ./sprint.sh model (help model).

What it does:
  - Checks the task against the current code (paths, dependencies,
    assumptions that moved on) and updates the brief to match
  - Asks one focused question at a time, each with a suggested answer and its
    trade-offs (security, performance), then edits the file right away: the
    answer becomes instruction and the question is deleted
  - Re-gates a blocked task once it is clear: READY → next/, or BLOCKED only
    when it still cannot start
  - Chains to the next dependency that needs work in a fresh context, seeding
    its file with a short "Context from chat" note (inside an agent it starts a
    subagent; in a terminal it prints `./sprint.sh chat <id>`)

Searches: blocked/, backlog/, next/, doing/
