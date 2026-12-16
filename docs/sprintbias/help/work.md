Run everything forward until only your sign-off is left.

One `work` runs every stage, in order:

  1. resume the tasks an earlier run left in doing/
  2. work all of next/: each task lands in review/ with a proof line
  3. look again: work what became workable, at most 3 rounds
  4. close each plan: once every member lands, the plan's test task runs every
     member's tests, then the full suite; each failure goes to the fix pass,
     its fix tasks join this run, and the test task runs again
  5. print the sign-off list: each test task's result and the fix tasks it
     filed, what is ready and what needs you

`work` runs doing/ and next/, plus the backlog/ prerequisites they wait on;
it starts no plan from backlog/. `work plan N` starts plan N first and names
the whole set up front. Prerequisites stay in their own plan; a fix, decision
or follow-on joins with one line (`+ #57 joins plan 10 (fix for #12)`).
`count N` and `--dry-run` run only the queue (stage 2).

**The queue.** Each task in next/ runs in a fresh AI session, most-awaited first. A task without `Status: READY` gets the readiness
check first: a `(Suggestion: …)` answers its question, recorded as
`- Decided:`; a question with no suggestion becomes a decision task for you
(**Owner**: human) and the task waits in next/.

**`work N` finds task N wherever it lives:**

  next/        — worked as the queue would (→ doing/ → review/)
  backlog/     — readiness check first: READY → next/ and worked; a Done
                 when that names no test → stays in backlog/; COMPLETE → review/
  review/ done/ — pulled back to doing/ and reworked
  doing/       — resumed once the run that left it ends; with ## Completed,
                 every Done when ticked and a passing proof, it lands with
                 no session, whatever its ## Outcome stamp says

`work 12 13 …` works the named tasks as one queue, with a result line per
id; it exits non-zero while one is short of review/.

**Dependencies** are met in review (review/ with a proof line, or done/).
Task N brings in its unfinished **Depends on** chain, N last; a backlog/
prerequisite gets the readiness check once per run and READY joins first.
N waits ("held: waiting on <id>") only while a prerequisite needs you: in
review/ without a proof line, a person-only task with a **Safety hold** line,
a backlog/ one that is person-only, untested, or unchanged since an earlier
check kept it there, or a dependency cycle.

**The plan's test task** (from `plan start`) runs with no AI session after every member lands: every member's tests, then the full suite; each failure goes to the fix pass, its fix tasks join the run, and the test task runs again.

**Person-only tasks** (**Owner**: human) stay in next/, listed at the end
under **Yours** with `./sprint.sh ship --accept <id>`. A task whose **Crew**
names a member is left to that member.

**Each worker** builds by `guides/build.md`, runs each targeted check (the
prompt lists them from **Tests**) as soon as its piece is built, fixes what
fails, records each open call as `- Decided: X, because Y` under
`### Decided` in `## Completed`, and finishes.
Missing access is built to a stub and filed as your step. Only a call that
changes the goal ends the worker with `**Result**: decision`. Past half its
context, a worker files the rest as a follow-on (`↳ #12 continued as #15`).

**How a run ends for each task:**

  finished with ## Completed   → review/ once its proof passes; still
                                 failing after one repair → doing/ (failed)
  no JSON result               → the Proof step when ## Completed is there
                                 and every Done when item is ticked
  finished without it          → resumed once to finish, else doing/ (incomplete)
  **Result**: decision         → next/, waiting on your decision task
  spent its budget cap         → next/ (budget); the next `work` resumes it
  crashed or hit a turn cap    → doing/ (failed); the queue stops
  ran past WORK_TIMEOUT        → stopped (7200 s; 0 = none); review/ when
                                 ## Completed and its Tests pass, else doing/

**Landing steps**: **Test runs** (how many times the session ran a targeted
test and the whole-codebase suite (or a script the suite's own script runs, with
no filter arguments), read from its log; a whole-codebase run in a
plan member is a finding, and nothing holds the task); **Proof** (the harness
runs `./sprint.sh proof <id>` on its **Tests**, whatever Proof line the session wrote; each run stops at
TEST_TIMEOUT; a failure goes back to the worker for one repair round, then a
second proof; still failing, the task stays in doing/ with the failure in its
## Test log. A failure on missing local setup (an unset variable, `command not
found`, a refused connection, no simulator) skips the repair round: the task
stays in doing/ with that line named; set it up, then `./sprint.sh proof <id>`.
A failure that names only files another member of the task's plan (in
review/ or done/) changed skips it too: a fix task is filed on that member,
the task stays in doing/ (`held: fix #N on #B`) with the fix in its
**Depends on**, and goes to review once the fix does.
`work <id>` on a held task proves it first; a session starts only if it still
fails); **Files** (changed paths
Touching, Uses and Tests leave out) and **New files** (an unnamed new file
outside `docs/tmp/` holds it in doing/), one repair round each; **Checks**
(`Check:` commands, 2 repair rounds); then the **Breaker**. Sessions try
things in `SPRINTBIAS_SCRATCH` (`docs/tmp/scratch/<id>/`, removed at
landing). A later step that crashes or runs past BREAK_TIMEOUT (2400 s) reads
skipped. `▸ Finished` shows the task's own and AI time; `at +…` is the run's clock.

    ⚠ Breaker: findings — 4 cases tried · 1 fixed · 1 filed

**The breaker** is a fresh session that tries to break each task as it lands:
real use first, then the edge-case classes, its probes in `SPRINTBIAS_SCRATCH`.
It fixes a defect in the task's own files, adding a test only for a defect it
fixed. Each failure outside those files, and each flaky test, it lists under
`### Outside failures`, and the fix pass files it as a fix task. Each case is
listed under `### Edges found` and joins the project map's `## Known edges` at ship.
`BREAK` in config: `on` (default) breaks every task, plan members included;
`off` or `--no-break` none. Run it by hand on one task: `./sprint.sh ship <id>`.
BREAK_MAX_TURNS (50) and MODEL_BREAK tune it.

**The full suite** is TEST_SUITE (else the map's **Test:** command); its exit
code is the verdict, and the plan's test task runs it last. A suite of many
scripts can print this optional summary so each failing script gets its own
fix task (the last summary counts). Less this page's two-space indent, `──` and
`▸ Suite:` start the line, `Failed:` and `Flaky (` sit two spaces in, each
`- name` four:

  ── tests/test-a.sh ──                  each script's block header
  ▸ script FAIL (test-a.sh) exit=1      a failing script and its exit code
  ▸ Suite: 5 passed, 1 failed (of 6 scripts)
    Failed:
      - test-a.sh
    Flaky (failed beside the others, passed alone):
      - test-b.sh

Each script under `Failed:` fails, even on exit 0; each under `Flaky (` is a
flaky test and gets a fix task. Another suite on red: each script its log names
as `script FAIL (<name>)` runs once more, alone (a pass is flaky); a log that
names none, or a suite past TEST_TIMEOUT, is the suite's own failure.

**Parallel and fast.** A plan run (`work plan N`) is parallel by default at 2
jobs, since `plan start` checked its members for overlap; `--steady` runs it one
task at a time, and `--jobs N` sets the count. A plain queue and `work <id>` run
one task at a time. Fast mode (`config set FAST on`, or `--fast`) skips
permission prompts and runs 4 jobs on any run. Tasks take turns when one changes a file
the other changes or uses (**Touching:**, **Uses:**, or its **Tests** scripts); `PARALLEL_SHARED_FILES` lists files every task shares, and up
to 4 `**Size**: small` tasks sharing a file run in one session. Each job gets
`SPRINTBIAS_SLOT` to keep test data apart (`TEST_ENV_NUMBER=$SPRINTBIAS_SLOT`):
runs at once on one machine never share a slot, and a lone run uses the default test setup
(the slot unset). Slot locks live in a per-user temp folder (`SPRINTBIAS_SLOT_DIR` moves it).
`work N` can run beside a queue run.

**The sign-off list** ends every run, with the cost (a plan run counts its
**Fixes** tasks) and one next command:

    ▸ Sign-off — 12m 40s, 2 work round(s)
    ▸ Cost: 12m wall · 18m AI in 5 sessions · 1 rerun · 0 repair rounds · 3m waiting (1m shared files, 2m dependencies) · 1 fix task
      Plan tests:
        plan 32: test task #340 passed after fix tasks #341
      Ready for you:
        plan 32: test task #340 passed → ./sprint.sh ship plan:32
    Next: ./sprint.sh ship plan:32

A run keeps the Mac awake (`KEEP_AWAKE=off` stops it); a closed lid still sleeps it. A second AI CLI
crash stops the run. For a budget cap, set
BUDGET_WORK=5.00 in docs/sprintbias.local.conf (Claude Code).

Usage:
  ./sprint.sh work                  # run everything forward to your sign-off
  ./sprint.sh work 311              # the same stages on task 311
  ./sprint.sh work 311 312          # the same stages on several tasks
  ./sprint.sh work plan 32          # the same stages on plan 32 only
  ./sprint.sh work count 3          # run at most 3 ready tasks
  ./sprint.sh work --dry-run        # list what a run would work; move nothing
  ./sprint.sh work --hours 4        # start no new stage after 4 hours
  ./sprint.sh work --force          # skip the readiness check
  ./sprint.sh work --no-break       # skip the breaker
  ./sprint.sh work --fast           # no prompts, 4 jobs (--jobs N, --parallel = 2, --steady = 1)
  ./sprint.sh work --max            # clear the budget cap for this run
  ./sprint.sh work --model opus     # pin the model for this run

Inside an AI session, work prints a prompt per task for a fresh subagent;
run its `SPRINTBIAS_MODE=exec ./sprint.sh work …` in the background and watch
`./sprint.sh status`. `-g`/`-c` and the model order are in `help config`.
