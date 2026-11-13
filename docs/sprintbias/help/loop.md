Continuous task runner — **autopilot**: drains next/ one task per fresh session;
--refill starts the next READY plan when next/ empties.

Wraps `work` to run one task per pass, each in a fresh CLI context. With
--parallel, --fast or --jobs N (or FAST=on in config), each pass is one
parallel batch: work's dependency-aware pool drains next/, starting each
dependent as its prerequisite lands. Failures don't halt the run — tasks that
land in blocked/ (they cannot start) are skipped and the loop continues.

A run that stops short stays in doing/ with its `## Outcome` stamp: `failed`
(the AI CLI crashed, a tool failure, not a bad task) or `incomplete` (it ended
without ## Completed, even after one nudge). Each pass's `work` resumes it
there first. A task that stops short twice in one loop run is held in doing/:
the loop prints its resume command (./sprint.sh work <id>) and log, lists it
at the end, and goes on with the rest. A second crash also stops the loop,
since repeat crashes usually mean the CLI or provider is down. The status line
counts crashes apart from failures (a task that ran but did not finish).

A person-only task (**Owner**: human) is never queued work: it does not keep
next/ "non-empty" against --refill and is never a pass's task. A next/ holding
only person-only tasks ends the loop with `Next: ./sprint.sh promote --accept
<id>` (see `help work`).

A task the worker moves out of the sprint itself counts as run, so the loop
goes on to the rest of next/: done/ counts as completed; backlog/ or a deleted
file counts as failed, with one line naming it.

Usage:
  ./sprint.sh loop                       # drain next/ via work
  ./sprint.sh loop --hours 2             # stop after 2 hours
  ./sprint.sh loop --max 10              # stop after 10 tasks
  ./sprint.sh loop --fast                # parallel batches, 4 jobs
  ./sprint.sh loop --jobs 3              # parallel batches, 3 jobs
  ./sprint.sh loop --steady              # one task per pass, even with FAST=on
  ./sprint.sh loop --cooldown 30         # 30s pause between passes (default 0)
  ./sprint.sh loop --refill              # plan start next READY plan, then work, when next/ empties
  ./sprint.sh loop --retry               # re-gate tasks that landed in blocked/ this run (once; not a spent budget)
  ./sprint.sh loop --refill --retry      # full autopilot
  ./sprint.sh loop --model <id>          # pin the model for the whole run (see ./sprint.sh model)

--model pins every AI leg of the loop — the refill gate, the retry gate, and
the work drain — for this run only (it does not rewrite config).
Other flags (--audit, --drift, --fast, --parallel, --jobs N, etc.) are
forwarded to work. --drift: before each task, an AI checks it is still needed
(not already built, its files still exist) and fixes or skips an outdated one.

--max counts every task that ran (completed, failed, or crashed). It is
checked between passes, and a parallel batch is capped at the attempts left,
so the limit holds. --hours is checked between passes too: a batch that starts
before the limit runs to the end. With --hours, a parallel batch is capped at
twice the job count (--jobs N; 4 with --fast; else 2), so the limit is checked
every couple of rounds. Without it, each pass drains all of next/.

Beyond `work`, loop exports the active plan's goal as
SPRINTBIAS_ACTIVE_PLAN_GOAL. Tasks an interrupted run left in doing/ need no
step of their own: `work` resumes them first.

It ends with one result line, then the one command to run next (`promote`
when tasks landed, the resume or `gate` command when it had to stop):

  ▸ Loop stopped: next/ is empty. 5 completed, 0 failed, 0 crashed.
  Next: ./sprint.sh promote   # sign off what landed in review/

Provider for this run only (leading flags; does not rewrite config):
  ./sprint.sh -g loop --refill       # Grok Build
  ./sprint.sh -c loop --hours 2      # Claude Code

Composable with Claude Code's /loop (or equivalent) for crash recovery:
  /loop ./sprint.sh loop --hours 2
