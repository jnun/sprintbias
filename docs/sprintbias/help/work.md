Build the ready tasks: the AI works each one in a fresh session, tests it and lands it in review/.

Picks up READY tasks from docs/tasks/next/ in order (by leading number)
and works each one in a fresh AI context window.

Work one task by number: `work N` (a bare number is a task id; `work count N`
runs at most N tasks). `work N` finds task N wherever it lives:

  next/, Status: READY  — work it exactly as the queue would (→ doing/ → review/)
  next/, not READY      — held (unvetted); pass --force to run it anyway
  backlog/ or blocked/  — screen it through the gate first (the same gate plan
                          start runs). READY → next/ then work it; BLOCKED →
                          blocked/ and report (NOT worked); COMPLETE → review/
  review/ or done/      — re-run: pull back to doing/, reset the ## Completed
                          audit block, rework, re-route to review/
  **Owner**: human      — yours (person-only work): refused, with its close
                          command `./sprint.sh promote --accept N`
  doing/                — resumed in place when the run that left it is over;
                          refused while another work run has it live (`--force`
                          takes it anyway)
  no such task          — error

A task N with unfinished prerequisites brings them in first: `work N` walks its
**Depends on** chain (each prerequisite's own prerequisites too), gates each
backlog/ one into next/, then works the chain in dependency order with N last.
`work N --dry-run` names the chain. N is held ("held: waiting on <id>") and
left as it is only when a prerequisite needs you: in review/ without a proof
line (sign it off), in blocked/ (`chat <id>`), a person-only task with a
**Safety hold** line, or a dependency cycle. A person-only prerequisite without
one is met already: N builds to the assumption that your step happens. A prerequisite the gate does not grade READY stops the run.

Work one plan: `work plan N` runs only plan N's member tasks and leaves the
rest of next/ in place (for a closer look, or to do by hand). Members still in
backlog/ come in first through `plan start N` (the same gate), so no separate
start is needed.

Person-only tasks: a task with **Owner**: human is work only you can do (a
store listing, a production switch, an approval). Every run (plan N,
--parallel, fast, emit, and `loop`) leaves one in next/, never moves it to
doing/, and lists it once at the end under **Yours** with its close command,
`./sprint.sh promote --accept <id>`. A next/ holding only person-only tasks
works nothing and says so. `--dry-run` prints what a run would work and what it
leaves for you, and moves nothing.

Before the queue runs, work checks the project map (profile check, no AI; one
line when it has drifted). Each worker grounds its task (the gate normally
writes ## Grounding; the worker fills gaps), keeps docs in step, and files
every ### Doc follow-ups line from review/ and done/ into one backlog task,
*Bring project docs in step with landed work*, tagged "(from #id)" and filed
once. Every noted conflict repeats in the end-of-run checklist.
As each task lands, work runs the policy docs' `Check:` commands; a failure gets
up to 2 repair rounds, then one *Fix check: <rule>* task and **Checks:** failing — #N.

Parallel agents: `work 1443` and `work 1452` can run side by side, one per
terminal in the same checkout. Each worker announces its files as **Touching:**
in ## Grounding (DOCUMENTATION.md rule 8). A task a live run holds in doing/ is
claimed: `work N` refuses it without --force, and other runs leave it alone.
For named sessions you steer, see `help crew`.

Fast mode (`./sprint.sh fast on`, or `--fast` for one run): agents skip the AI
CLI's permission prompts and the queue runs 4 jobs at a time. `--jobs N` sets
the count; `--steady` runs one task at a time. Two tasks whose **Touching:**
files overlap never run at once: the later one waits (`⏸ #13 waits: shares x.sh
with running #12`) and starts when the other lands. A partial path
(`help/chat.md`) overlaps any path ending in it; a task with no Touching line
runs alongside any; files every task appends to stay shared
(`PARALLEL_SHARED_FILES` in config, default CHANGELOG.md). A task's breaker and
audits run in the background, holding its job slot; its dependents wait until
they finish. See `help fast`.

Progress: a single task shows each step live (`-> Edit app/x.tsx`). Parallel
tasks print one line per running task every 30 seconds (`· #12  4m10s  Bash pnpm
run lint`); SPRINTBIAS_PROGRESS_SECS sets the pace (0 turns it off). Each
task's full log is docs/tmp/log-work-<task>-*.json.

Readiness gate: only tasks stamped 'Status: READY' run. An ungated next/ task
goes through the gate first (the same gate `gate` runs), then routes by
verdict: READY is worked; BLOCKED (cannot start) moves to blocked/ with a
`chat <id>` pointer; COMPLETE (already built) moves to review/. An open
question never holds the task: its `(Suggestion: …)` is taken as the answer and
recorded as `- Decided:`. In emit mode the gate goes to the surrounding agent;
re-run `work` to execute what landed READY. `--force` skips the gate.

Dependencies: a task's '**Depends on**:' prerequisites are honored within one
run, by stage:

  done/             — signed off; dependent may run
  review/ + proof   — landed; dependent may run
  review/, no proof — in review, unproven: dependent holds
  doing/            — resumed this run
  next/             — runs first in this same run
  backlog/, blocked/ — dependent holds; the line suggests `./sprint.sh chat <id>`
  missing           — a broken reference, or one folded into another id
                      (repoint **Depends on** at the fold target)

So a chain (A→B→C) drains in one run. That is sequencing, not a blocked task.

**Finish-first**: READY + met deps → build, test, adjust, resolve, fix, submit, in that order
→ `## Completed` → `review/`. Prefer clear best practice; decide each open call, record it as
`- Decided: X, because Y` under `### Decided` in `## Completed`, and finish.
Only a task that cannot start (no reasonable reading, or access or credentials
only you hold) gets a one-line `## Outcome` and lands in `blocked/`. The test
loop, edge cases and proof line are in DOCUMENTATION.md (**Test loop**, **Edge
cases**); a task that lands without `**Proof**:` is reported as in review,
unproven.

**Breaker** (on by default): after a task lands, a fresh agent tries to break
it. A known bug is fixed now, in any code the change reaches, as deep as a
solid result needs; only what it cannot fix after auditing is filed with
`newtask`, and that task loses its proof line. Each case is listed under
`### Edges found` and joins the project map's `## Known edges` at promote. It adds `**Breaker**: N cases tried · N fixed · N filed`
under `## Completed`. Limits: targeted tests only, BREAK_MAX_TURNS (50),
BREAK_TIMEOUT (2400 s; 0 = none; past it the task lands as the worker left it),
BUDGET_BREAK when set; MODEL_BREAK picks its model. Off: `BREAK=off` in
config, or `--no-break`. `promote` runs it on any task without a Breaker line.
A bare number is always a task; a plan is always `plan N` or `plan:N`. With no
task N but a plan N, `work N` stops: `No task N. Did you mean: ./sprint.sh work plan N?`

`## Outcome` (incomplete | failed | budget | blocked) says why dependents wait;
a later success drops it on the way to `review/`.

Every run first resumes the tasks left in doing/ by an earlier run, in place
and once each, before it takes next/ (a doing/ task that already has
## Completed just moves on to review/). A task another work run has live is
left to that run. `work plan N` resumes only plan N's members.

For each ready task it:
  - Moves the task file to doing/ (`git mv SRC DEST || mv SRC DEST`)
  - Reads the task, reads CLAUDE.md, makes all code changes
  - Streams progress live (one line per step); full event log in docs/tmp/
  - Checks off completed items, adds a ## Completed summary
  - Routes it by how the run ended (the CLI's own result, not just its exit code):
      finished with ## Completed   → review/
      finished without it          → resumed once with a nudge to finish; still
                                     none → stays in doing/ (Outcome: incomplete)
      worker wrote **Result**: blocked → blocked/ (it cannot start)
      spent its budget cap         → blocked/ (Outcome: budget): raise
                                     BUDGET_WORK or split the task
      crashed, never started, or hit a turn cap → stays in doing/ (Outcome:
                                     failed) and the queue stops
    blocked/ holds work that cannot start. A run that stopped
    short stays in doing/, and the next `work` resumes it.

Landed work waits in `review/` for your sign-off: `./sprint.sh promote`, or
`promote plan:N` for a whole plan. Anything that did not complete is listed
under **Needs your attention** with its reason, where it is, and its next
command: `./sprint.sh work <id>` to resume a doing/ task, `./sprint.sh chat
<id>` for a blocked/ one.

Every run ends with one result line, then the one command to run next:

    ▸ Done: 2 completed, 0 failed, 0 incomplete, 0 skipped — total 4m 10s
    Next: ./sprint.sh promote   # sign off what landed, after the checklist above

The next command is `chat <id>` when a task did not complete, the close
command for one landed task, `plan check N` after `work plan N`, the close
command for a person-only task when nothing else landed, and `status` when
nothing is left.

No turn limit and no budget cap by default. To set a ceiling, put
BUDGET_WORK=5.00 in docs/sprintbias/config.local (Claude Code only). Commit,
push and release are yours: `work` builds the change and stops.

Usage:
  ./sprint.sh work                  # run all ready tasks in next/
  ./sprint.sh work 311              # work just task 311 (a bare number is a task id)
  ./sprint.sh work count 3          # run at most 3 ready tasks
  ./sprint.sh work count 1          # run just the next task in the queue
  ./sprint.sh work plan 32          # work only plan 32's tasks in next/
  ./sprint.sh work --dry-run        # list what this run would work (and leave for you); move nothing
  ./sprint.sh work --force          # skip the readiness gate
  ./sprint.sh work --drift          # before each task, an AI checks it is still needed (not already built,
                                    # its files still exist) and fixes or skips an outdated one
  ./sprint.sh work --no-break       # skip the breaker for this run
  ./sprint.sh work --audit          # enable post-task code audit (polish --code)
  ./sprint.sh work --excellence     # enable post-task deep-judge (polish <file>, after --audit)
  ./sprint.sh work --parallel       # run all tasks concurrently (2 jobs)
  ./sprint.sh work --fast           # fast mode for this run: no prompts, 4 jobs
  ./sprint.sh work --steady         # steady for this run: one task at a time
  ./sprint.sh work --jobs N         # run parallel with N concurrent jobs
  ./sprint.sh work --max            # clear the budget cap (where one applies)
  ./sprint.sh work --fast --max     # parallel (4 jobs), cap cleared
  ./sprint.sh work --assist         # interactive mode picker
  ./sprint.sh work --verbose        # stream full per-task event detail
  ./sprint.sh work --model <id>     # pin the model for this run only

Quality chain: the breaker, then --audit (polish --code, correctness), then
--excellence (polish <file>, deep-judge). A deep-judge BLOCKER is recorded in
the task's '## Excellence' section and counted in the summary; the queue keeps
going.

Inside an AI session (Claude Code, Grok Build, Cursor, …) tasks are dispatched
to fresh subagents in the current session. In a plain terminal they run via the
CLI in docs/sprintbias/config. Override the provider for one run with a leading
flag (does not rewrite config):
  ./sprint.sh -g work                   # Grok Build for this run
  ./sprint.sh -c work                   # Claude Code for this run
Or env prefixes:
  SPRINTBIAS_CLI=codex ./sprint.sh work   # exec a specific CLI standalone
  SPRINTBIAS_MODE=emit ./sprint.sh work   # force prompt emit for any agent
An agent (an orcha draining a plan) that wants the headless pool from inside
its session runs it in exec mode, with stdin closed:
  SPRINTBIAS_MODE=exec ./sprint.sh work --parallel plan:N </dev/null

Model for this run only: add --model <id> (e.g. ./sprint.sh work --model opus)
to pin the model without editing config. Precedence, highest first:
  --model flag / SPRINTBIAS_MODEL_WORK env
    → config MODEL_WORK → config MODEL_DEFAULT → tier default → CLI default
See and set persistent pins with ./sprint.sh model (help model).

Full workflow: `./sprint.sh plan start <id>` (gate + commit a plan into next/),
then `./sprint.sh work` (or `loop`).
