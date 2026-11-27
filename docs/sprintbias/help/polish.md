Post-work fixing pass: the full suite, one fixing run per area, the suite
again. `work` runs it once the work has landed; run it by hand on a target:

  Polish           polish [plan N | id] [--safe] [--jobs N|--fast|--steady]
                   Bare: every plan whose members all landed (and that polish
                   has not passed on this code), and every landed task in no
                   plan that polish has not seen. plan N: that plan. id: that
                   one landed task (review/ or done/).

  Code audit       polish --code <id|file|task.md> [passes]
                   Fixer/verifier loop over a finished task's code diff.
                   May fix issues inline. Answers "is it correct?"

  Breaker          polish --break <id|task.md|plan:N>
                   The breaker alone on landed work (review/ or done/): a
                   fresh agent writes tests designed to fail, starting from
                   real use, then edge cases; fixes, re-decides or files what
                   breaks. plan:N runs each landed member not yet checked
                   (not the human test) in parallel lanes. No rework, no gate.

A bare number is always a task; a plan is `plan N` or `plan:N`. With no task N
but a plan N, polish stops: `No task N. Did you mean: ./sprint.sh polish plan:N?`

── The polish pass ────────────────────────────────────────────────────

Polish runs once no worker is live on the scope (a live run holds it; nothing
runs). For each scope:

  1. The full suite once (config TEST_SUITE; reruns per PROOF_RERUNS, and a
     pass on rerun files a flaky-test bug and counts green).
  2. One fixing run per area: tasks that changed a common code file share an
     area and run in turn; areas run side by side (2 at a time, 4 in fast
     mode, --jobs N, --steady one). Each run audits the change against the
     policy rules it touches, tries to break it (when the breaker is on and a
     task has no **Breaker** line yet), and fixes the suite failure whose files
     it owns. It fixes each real defect in place, re-runs the touched tests and
     writes a report.
  3. The shell settles each finding: a fix re-runs its test and becomes
     `- Decided: fixed <what>, because <why>` under its task's ### Decided. A
     finding still open gets up to 2 repair rounds; one still failing is
     reverted to how the code stood when polish began and filed as ONE task. A
     step only a person can take (access, credentials, hardware, a call on the
     goal) is filed as the person's task (**Owner**: human).
  4. The suite again when the runs changed code. Still red: 2 repair rounds,
     then one task for the whole failure, never one per member.

Each task gets `**Polished**: <date> · N fixed · N filed`; a plan gets a
`## Polish` section, one line per area. A green pass with nothing filed stamps
docs/tmp/polish-plan-N.pass with the code's fingerprint: `promote plan:N`
signs off only on that stamp, so any later code change asks for polish again.

--safe: analyze and report, change no code. Every finding is filed as one task
and the code stays as it is.

Fixing runs use the breaker's limits: BREAK_MAX_TURNS (50), BREAK_TIMEOUT
(2400 s), BUDGET_BREAK when set, MODEL_BREAK. In emit mode polish prints each
area's instruction for the agent; run polish again once the reports are
written, and it records them.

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
  ./sprint.sh polish                 # every landed plan and task polish has not passed
  ./sprint.sh polish plan 9          # polish plan 9 (every member landed)
  ./sprint.sh polish 874             # polish landed task 874
  ./sprint.sh polish --safe          # report and file; change no code
  ./sprint.sh polish --fast          # 4 areas at a time, fast mode on for this run
  ./sprint.sh polish --steady        # one area at a time (see: help fast)
  ./sprint.sh polish --jobs N        # N areas at a time
  ./sprint.sh polish --parallel      # accepted for work's flags: areas already run side by side
  ./sprint.sh polish --max           # clear the budget cap (where one applies)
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
  --model flag / matching SPRINTBIAS_MODEL_* env (BREAK / CODE_AUDIT)
    → config MODEL_<ROLE> → config MODEL_DEFAULT → tier default → CLI default
See and set persistent pins with ./sprint.sh model (help model).

Full flow:
  ./sprint.sh work                   # build, polish, then the sign-off list
  ./sprint.sh promote plan:N         # your sign-off once polish left it green
