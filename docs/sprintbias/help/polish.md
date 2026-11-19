Post-work quality pass. The argument shape selects the mode:

  Sweep (bare)     polish [limit] [--rounds N] [--parallel|--fast|--steady|--jobs N]
                   Judge every finished task in review/. When a second
                   execution pass would close a real gap, rewrite that same
                   task with concrete improvements and reopen it to next/.
                   Each task is judged independently, so a long queue can fan
                   out concurrently (same flags as work).
                   Protocol: docs/sprintbias/ai/refine.md

  Deep-judge       polish <id|file|task.md>
                   Judge ONE finished piece against a higher bar than "it
                   runs." Target it by task id or by path. Never edits product
                   code — enhancements are filed as backlog tasks via newtask.
                   Protocol: docs/sprintbias/ai/audit-excellence.md

  Code audit       polish --code <id|file|task.md> [passes]
                   Fixer/verifier loop over a finished task's code diff.
                   May fix issues inline. Answers "is it correct?"

  Breaker          polish --break <id|task.md|plan:N>
                   The breaker alone on landed work (review/ or done/): a
                   fresh agent writes tests designed to fail, starting from
                   real use, then edge cases; fixes, re-decides or files what
                   breaks. plan:N runs each landed member not yet checked
                   (not the human test) in parallel lanes: tasks that
                   changed a common code file run in turn (--jobs N, 4 in
                   fast mode). Re-run a checked task by its id. No rework,
                   no gate. (`promote plan:N` runs it in the break
                   pass; `work` runs it on a task in no plan.)

A bare number that names a task (any folder) targets that task — the deep
judge, or the code audit under `--code`. A number with no task behind it is a
sweep limit. Under `--break` a plan is `plan N` or `plan:N`. A bare path is the
deep judge; with `--code`, the code audit. `--rounds` is sweep-only.

── Sweep ──────────────────────────────────────────────────────────────

The sweep reopens the SAME task for another pass (deep-judge files separate
tasks instead). Each task is judged in a fresh context.

The judge first checks the task is current: its plan still lists it, and no
later task rewrote its code or reversed its decisions (later tasks are read
from their `### Files changed` and `- Decided:` lines, committed or not). Only current work is
graded.

Verdicts (last line of each task's report):
  OVERWRITTEN — later work replaced it; '**Overwritten**:' is stamped and it
                stays in review/, where promote closes it to done/
  PASS        — meets the bar; stays in review/
  REOPEN      — a '## Rework (round N)' section is appended (an **Improve:**
                list, one line per outcome to verify); the task re-enters next/
                through the workability gate
  BLOCKER     — cannot be worked as written (misses its goal, no bounded
                rework closes it); the judge's question goes under ## Questions
                (stamped BLOCKED) and the task moves to blocked/
  (none)      — the judge did not finish; '**Repolish**:' names why and the
                command to re-run it, and the task stays in review/

Correctness is presumed only when a `polish --code` has passed; otherwise a
defect the judge finds is a REOPEN item, so `work` fixes it. The sweep never
edits product code.

Round cap: each task gets --rounds reopens (default 1), counted by the
'**Reworked**:' header that only polish bumps. A capped task is skipped;
--force overrides the cap for one run.

Parallel (sweep only): --parallel (2 judges), --fast (4), --jobs N, --steady
(one). Fast mode fans out at 4 with no flag. Only the judging overlaps; the
verdicts, counters and gate run one at a time. Deep-judge and --code are
single-target and ignore these flags.

── Deep-judge ─────────────────────────────────────────────────────────

Judges engineering quality against a "could this be better?" bar: every
dimension in the excellence protocol (effectiveness, efficiency, design fit,
operability, robustness, antifragility). Verdicts:
  EXCELLENT  — meets the bar, nothing filed            (exit 0)
  FILED — n (x → next/, y → backlog/) — n enhancement tasks filed (exit 0)
  BLOCKER  — work fails its own task's goal            (exit 1)

Filed tasks go to `backlog/`; at most 2 act-now findings go to `next/`
through the workability gate.

A '## Excellence' section is appended to the task file (date, verdict,
correctness, tasks filed, routing, files reviewed, context source, code state,
summary). `correctness:` is `audited` (a passed `polish --code` is on file),
`unverified` (none ran), or `failed` (one ran and did not clear the work).
`code state:` hashes the audited files. A re-run skips a task while its files
still match that hash, and re-judges in place once they change; `--force`
always re-judges. `plan polish` uses the same guard.

── Code audit ─────────────────────────────────────────────────────────

Runs an iterative fixer/verifier loop:
  - FIXER: full tools, can read and edit code, fixes issues
  - VERIFIER: read-only tools, confirms fixes are correct

Later decisions win: the fixer sees each later task that changed the same
files, with its `- Decided:` lines, and keeps that code as it is. When later
work replaced the task outright, it changes nothing and reports it overwritten.

Context modes (how the audit knows what changed):
  1. MANIFEST FILE — work writes a manifest listing changed files
  2. TASK FILE — parses the ## Completed section for changed files
  3. EXPLICIT FILE LIST — pass file paths directly

Exits 0 (clean) or 1 (warnings). A '## Audit' section is appended when a
task file is provided.

If a step aborts (turn limit or CLI error), the fixer's edits are kept, one
verifier pass checks them, and a '## Audit (aborted — fixes landed)' note
records it. The note and the report name the aborted step's log, the salvage
verifier's log, and every patch banked this run. Re-run `polish --code` to
continue; raise SPRINTBIAS_AUDIT_MAX_TURNS if it keeps stalling.

Usage:
  ./sprint.sh polish                 # sweep all of review/
  ./sprint.sh polish 874             # deep-judge task 874 (any folder)
  ./sprint.sh polish 3               # sweep at most 3 tasks (if no task 3)
  ./sprint.sh polish --rounds 2      # allow up to 2 reopens per task
  ./sprint.sh polish --parallel      # sweep review/ with 2 concurrent judges
  ./sprint.sh polish --fast          # --parallel with 4 judges, fast mode on for this run
  ./sprint.sh polish --steady        # fast mode off for this run (see: help fast)
  ./sprint.sh polish --jobs N        # sweep with N concurrent judges
  ./sprint.sh polish --force         # sweep: ignore the round cap this run
  ./sprint.sh polish --force 874     # deep-judge: re-judge an already-judged task
  ./sprint.sh polish --max           # clear the budget cap (where one applies)
  ./sprint.sh polish <task.md>       # deep-judge one finished piece
  ./sprint.sh polish file1.py file2  # deep-judge explicit files
  ./sprint.sh polish --code 874      # code-audit task 874
  ./sprint.sh polish --code <task.md> [max-passes]
  ./sprint.sh polish --code f1 f2 -- 3
  ./sprint.sh polish --break 874     # run the breaker on landed task 874
  ./sprint.sh polish --break plan:9  # …on each unchecked landed member of plan 9
  ./sprint.sh polish --model <id>    # pin the model for this run only

Provider for this run only (leading flags; does not rewrite config):
  ./sprint.sh -g polish              # Grok Build
  ./sprint.sh -c polish --code f.py  # Claude Code

Model for this run only: add --model <id> (e.g. ./sprint.sh polish --model opus)
to pin every mode's model without editing config. Precedence, highest first:
  --model flag / matching SPRINTBIAS_MODEL_* env (POLISH / EXCELLENCE / CODE_AUDIT)
    → config MODEL_<ROLE> → config MODEL_DEFAULT → tier default → CLI default
See and set persistent pins with ./sprint.sh model (help model).

Full loop:
  ./sprint.sh work                   # execute the sprint → review/
  ./sprint.sh polish                 # raise the bar; reopen what falls short
  ./sprint.sh work                   # re-execute the reopened tasks
