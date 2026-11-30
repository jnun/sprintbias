Talk a task through with an AI until it is well defined and workable. The
result is a user-story brief: the problem, what done looks like, optional
hints and file paths; the code is left to the worker.

**chat <id>** sizes the task up first and works at the right depth:

  - Blank stub → drafts `## Problem`, `## Done when (automated)` and
    `## Signoff (human)` from what the project holds (title, feature, plan,
    parent, project map, past decisions) and says the size: small (one
    confirm), one job (fills the gaps), or bigger (proposes a split or plan).
  - Several jobs bundled → proposes a breakdown and, on your OK, creates the
    sub-tasks with `newtask` (**Parent** linked back), then talks through
    each. The parent folds into its first child, so dependencies stay valid.
  - One rough job → refines it in place, one detail at a time.
  - Already defined → stress-tests goal fit, scope, criteria, assumptions,
    risk, dependencies and alternatives, into a `## Think Notes` block.

It checks the task against the current code, asks one question at a time
with a suggested answer and its trade-offs, and edits the file right away:
the answer becomes instruction and the question is deleted. A task with no
reasonable reading yet goes back to backlog/. A dependency that needs work
gets the next `chat <id>`, seeded with a short "Context from chat" note.

**chat <id> <id> …** talks several tasks through, one after another, each
in a fresh session. After each one (`/quit`) it shows `[2/3]` and the next
id: Enter goes on, `q` stops. It ends with the ids done and a copyable
`./sprint.sh chat …` line for the rest.

**Decisions come one at a time.** With two or more calls for you, the AI
writes them as a checklist in `docs/tmp/<subject>_discuss.md` and takes each
unchecked line in turn: ask (numbered options, a suggested pick), work it
through, update the files, check it off. Clear-cut calls it settles itself.
Leave early and the next `chat` on that task or plan picks up where it
stopped.

**chat** (or `chat sprint`) walks `next/`. A shell preflight (no AI) finds
broken dependency edges, a `next/` task that depends on one in `backlog/`,
a `next/` task without `Status: READY`, open questions, orphaned parents and
cycles. One conversation then takes each finding, most-blocking first, and
offers the fix: repair an edge, move a file, stamp a marker, or `chat <id>`.
An empty `next/` points to `plan`.

**chat next** or **chat backlog** sweeps that folder one task at a time,
verdict first. Each task gets a card from a fast model:

    [1/12] 214-export-button.md  backlog/
      Created 2026-09-10 (47 days), alignment 7/10, RELEVANT
      Solves: <what the task does or fixes>
      Impact: <what landing it changes today>
      WORKABLE                      (or NEEDS UPDATE: <the one thing to change>)
      Status: READY
      <recommendation>
      [w] … (suggested)  [d] …  [p] Add to plan  [k] …  [s] Skip  [q] Quit

Alignment (1-10) and **OUTDATED** (done already, not a real problem, or
superseded) are judged against the code, `docs/project.md`, and the
`- Decided:` lines of finished tasks that touch the same files. The marked
key follows the verdict: COMPLETE suggests [w], OUTDATED [k], NEEDS UPDATE
[d], WORKABLE [w]. **UNDEFINED** means *this* task cannot start: it is too
thin to act on yet, and [d] defines it.

  - [w] work it    — from `next/`: start it. From `backlog/`: the readiness
                     check (READY → `next/`, COMPLETE → `review/`)
  - [d] define it  — the full `chat <id>` conversation; `/quit` returns to
                     the sweep
  - [p] add to plan — pick an open plan, or `n` for a new one
  - [k] kill it    — delete after confirming
  - [s] skip · [q] quit (Ctrl-D ends the sweep the same way)

The summary names each plan the sweep touched and its next command
(`plan start N` or `plan think N`). The sweep files tasks into plans and
leaves starting them to you.

**chat plan [id]** writes a plan file in `docs/plans/` (a plan id; bare
picks one; scaffold first with `newplan`): the Goal, ordered member ids and
notes on what can run at once. Around it, the session creates missing tasks
with `newtask`, edits members and other plans' tasks, wires **Depends on** /
**Dependents** on both sides (noting `Touched by plan N`), and moves vetted
tasks between `backlog/` and `next/`. In fast mode it can also run
`plan start` and `work` and build a missing piece itself or with a subagent,
landing it in `review/` with a proof line.

When `plan think` left calls for you (`docs/tmp/plan-<id>_discuss.md`),
`chat plan <id>` takes that checklist first, plan lines then each task's.
A member taken out is raised by its verdict: DONE ALREADY (close, trim to
the gap, or delete), NOT REAL (delete or keep with your context), OFF GOAL
(delete or put off in backlog/). Then `plan start <id>` commits members.

**chat bugs** sorts the bug inbox (`docs/bugs/`) into backlog tasks and asks
you nothing. Each report gets a verdict from a fast model, several at once,
naming the **Standard** the fix follows:

  - FIXED  — the code does it already, or a task covers it: the report is
             deleted and the summary shows the evidence
  - TASK   — a clear defect: a fix task lands in `backlog/`
  - DECIDE — a call for you: the same task, carrying the question and its
             `(Suggestion: …)`; `work` takes the suggestion if it gets
             there first

Handled reports are deleted, so one run empties the inbox. The summary ends
with one `./sprint.sh chat <id>` line per new task.

Where it runs:
  - Inside an agent session (Claude Code, Grok Build, Cursor): your agent
    holds the conversation right there
  - A terminal with CLI=claude or CLI=grok: a live session opens on the
    task; edits save as you go, and `/quit` ends it
  - Piped, CI, or another CLI: one refinement pass, then it exits.
    MODE=emit or MODE=exec in config picks one path

Usage:
  ./sprint.sh chat                     # walk next/, health first
  ./sprint.sh chat 42                  # talk one task through
  ./sprint.sh chat 11 12 13            # several tasks, one after another
  ./sprint.sh chat backlog             # sweep a folder: next or backlog
  ./sprint.sh chat plan [id]           # write a plan
  ./sprint.sh chat bugs                # sort the bug inbox into tasks
  ./sprint.sh chat 42 --model opus     # pin the model for this run

Searches backlog/, next/, doing/. `-g`/`-c` and the model order are in
`help config`.
