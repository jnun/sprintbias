Run everything forward until only your sign-off is left.

One `work` runs every stage, in order:

  1. resume the tasks an earlier run left in doing/
  2. work all of next/: each task lands in review/ with a proof line
  3. look again: work what became workable during the run, at most 3 rounds
  4. polish what is in review (`help polish`)
  5. print the sign-off list: what is ready, what needs you, and the commands

`work` runs doing/ and next/, plus the backlog/ prerequisites they wait on;
it starts no plan from backlog/. `work plan N` starts plan N first.

`count N` and `--dry-run` run only the queue (stage 2).

**The queue.** Each task in next/ runs in a fresh AI session, the one most
others wait on first. A task without `Status: READY` gets the readiness
check first. A `(Suggestion: …)` answers its
question, recorded as `- Decided:`. A question with no
suggestion becomes a decision task for you (**Owner**: human); the task waits
in next/. `--force` skips the readiness check.

**`work N` finds task N wherever it lives:**

  next/        — worked as the queue would (→ doing/ → review/)
  backlog/     — readiness check first: READY → next/ and worked; a Done
                 when that names no test → stays in backlog/; COMPLETE → review/
  review/ done/ — pulled back to doing/ and reworked
  doing/       — resumed once the run that left it ends

Task N brings in its unfinished **Depends on** chain and works it in order,
N last. N waits ("held: waiting on <id>") only while a
prerequisite needs you: in review/ without a proof line, a person-only task
with a **Safety hold** line, or a dependency cycle.

**`work 12 13 …`** works the named tasks as one queue, with a result line
per id; it exits non-zero while one is short of review/.

**Dependencies** are met in review (review/ with a proof line, or done/). A
prerequisite in backlog/ gets the readiness check once per run; READY joins
the run first. It holds the dependent when person-only, untested, or kept in
backlog/ by an earlier check and unchanged since.

**Person-only tasks** (**Owner**: human) stay in next/, listed at the end
under **Yours** with `./sprint.sh ship --accept <id>`. A task whose **Crew**
names a member is left to that member.

**Each worker** builds by `guides/build.md` (build, test, adjust, resolve, fix,
submit), records each open call as `- Decided: X, because Y` under
`### Decided` in `## Completed`, and finishes.
Missing access is built to a stub and filed as your step. Only a call that
changes the goal ends the worker with `**Result**: decision`. Past half its
context, a worker files the rest as a follow-on (`↳ #12 continued as #15`).

**How a run ends for each task:**

  finished with ## Completed   → review/
  finished without it          → resumed once to finish, else doing/ (incomplete)
  **Result**: decision         → next/, waiting on your decision task
  spent its budget cap         → next/ (budget); the next `work` resumes it
  crashed or hit a turn cap    → doing/ (failed); the queue stops
  ran past WORK_TIMEOUT        → stopped (7200 s; 0 = none); review/ when
                                 ## Completed and its Tests pass, else doing/

**Landing steps**, each one line: **Proof** (its **Tests**), **Files** (each
changed path that Touching, Uses and Tests leave out; one repair round), **Checks** (the policy docs'
`Check:` commands, 2 repair rounds), then the **Breaker**. A step that crashes
or runs past BREAK_TIMEOUT (2400 s) reads skipped.

    ⚠ Breaker: findings — 4 cases tried · 1 fixed · 1 filed

**The breaker** is a fresh agent that tries to break work in review. A known bug is fixed now, in any code the change reaches, as deep as a solid result needs; only what it cannot fix is filed. Each case is listed under `### Edges found` and joins the project map's `## Known edges` at ship.
`BREAK` in config: `plan` (default) breaks a plan once in polish and a task
in no plan as it lands; `on` breaks every task; `off` or `--no-break` none.
BREAK_MAX_TURNS (50) and MODEL_BREAK tune it.

**Parallel and fast.** Fast mode (`config set FAST on`, or `--fast` for one
run) skips permission prompts and runs 4 jobs. Tasks take turns
when one changes a file the other changes or uses (**Touching:**, **Uses:**,
or a file its **Tests** scripts name). Each job
gets `SPRINTBIAS_SLOT`; map it in test setup
(`TEST_ENV_NUMBER=$SPRINTBIAS_SLOT`) to keep job data apart.
`PARALLEL_SHARED_FILES` in config lists files all tasks share, and up to
4 `**Size**: small` tasks sharing a file run in one session. `work N` can run
beside a queue run in another terminal.

**The sign-off list** ends every run, with the cost (a plan run counts its
**Fixes** tasks) and one next command:

    ▸ Sign-off — 12m 40s, 2 work round(s)
    ▸ Cost: 12m wall · 18m AI in 5 sessions · 1 rerun · 0 repair rounds · 3m waiting · 1 fix task
      Ready for you:
        plan 32: polished, suite green → ./sprint.sh ship plan:32
      Needs you:
        #320 is held on #321, a decision only you can make → answer it, then ./sprint.sh ship --accept 321
    Next: ./sprint.sh ship plan:32

A second AI CLI crash stops the run. There is no budget cap until you set
BUDGET_WORK=5.00 in docs/sprintbias.local.conf (Claude Code). Commit, push
and release are yours.

Usage:
  ./sprint.sh work                  # run everything forward to your sign-off
  ./sprint.sh work 311              # the same stages on task 311
  ./sprint.sh work 311 312          # the same stages on several tasks
  ./sprint.sh work plan 32          # the same stages on plan 32 only
  ./sprint.sh work count 3          # run at most 3 ready tasks
  ./sprint.sh work --dry-run        # list what a run would work; move nothing
  ./sprint.sh work --safe           # polish reports and files, changes no code
  ./sprint.sh work --hours 4        # start no new stage after 4 hours
  ./sprint.sh work --force          # skip the readiness check
  ./sprint.sh work --no-break       # skip the breaker and the polish pass
  ./sprint.sh work --fast           # no prompts, 4 jobs (--jobs N, --parallel = 2, --steady = 1)
  ./sprint.sh work --max            # clear the budget cap for this run
  ./sprint.sh work --model opus     # pin the model for this run

Inside an AI session, work prints prompts for its agent, which hands each
task to a fresh subagent. Each prompt ends with the command that runs it as
its own process, `SPRINTBIAS_MODE=exec ./sprint.sh work …`:
start that in the background, then watch `./sprint.sh status` → **Running now**
and the logs in docs/tmp/ (log-work-<task>-*.json). `-g`/`-c` and the model
order are in `help config`.
