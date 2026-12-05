Post-work fixing pass: the full suite, one fixing run per area, the suite
again. `work` runs it once the work is in review; run it by hand on a target:

  Polish           polish [plan N | id] [--safe] [--jobs N|--fast|--steady]
                   Bare: every plan whose members are all in review (and that polish
                   has not passed on this code), and every task in review in no
                   plan that polish has not seen. plan N: that plan. id: that
                   one task in review (review/ or done/).

  Breaker          polish --break <id|task.md|plan:N>
                   The breaker alone on work in review (review/ or done/): a
                   fresh agent writes tests designed to fail, starting from
                   real use, then edge cases; fixes, re-decides or files what
                   breaks. plan:N runs each member in review not yet checked
                   (the human test aside) in parallel lanes, as they stand.

A bare number is always a task; a plan is `plan N` or `plan:N`. With no task N
but a plan N, polish stops: `No task N. Did you mean: ./sprint.sh polish plan:N?`

── The polish pass ────────────────────────────────────────────────────

Polish runs once every worker on the scope has finished (a live run holds
it). For each scope:

  1. The full suite once (config TEST_SUITE). Polish follows the suite's own
     verdict: when the log carries a `▸ Suite: N passed, M failed (of T
     scripts)` summary (the last one counts), each script listed after it
     under `Failed:` goes to the fix, each under `Flaky (` files a
     flaky-test bug, and nothing under Failed counts green. Another suite on
     red: each script its log names as `script FAIL (<name>)` runs once
     more, alone (a pass files a flaky-test bug, a second fail goes to the
     fix); a log that names no script goes straight to the fix. A timed-out script always goes to the fix. Each
     flaky-test bug quotes its own script's output and exit code; several
     scripts flaky in one run file one bug ("Flaky suite run: N scripts
     failed together and passed alone"), and a later loaded run adds a note
     to it.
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
     goal) joins its task's ## Signoff (human), and so the plan's human test;
     nothing waits on it.
  4. The suite again when the runs changed code. Still red: 2 repair rounds,
     then one task for the whole failure.

Each task gets `**Polished**: <date> · N fixed · N filed`; a plan gets a
`## Polish` section, one line per area. A green pass with nothing filed stamps
docs/tmp/polish-plan-N.pass with the code's fingerprint: `ship plan:N`
signs off on that stamp, and runs this pass itself first when the stamp is
missing (no green pass yet) or stale (the code changed since).

--safe: analyze and report; every finding is filed as one task and the code
stays as it is.

Fixing runs use the breaker's limits: BREAK_MAX_TURNS (50), BREAK_TIMEOUT
(2400 s), BUDGET_BREAK when set, MODEL_BREAK. In emit mode polish prints each
area's instruction for the agent; run polish again once the reports are
written, and it records them.

Usage:
  ./sprint.sh polish                 # every plan and task in review polish has not passed
  ./sprint.sh polish plan 9          # polish plan 9 (every member in review)
  ./sprint.sh polish 874             # polish task in review 874
  ./sprint.sh polish --safe          # report and file; the code stays as it is
  ./sprint.sh polish --fast          # 4 areas at a time, fast mode on for this run
  ./sprint.sh polish --steady        # one area at a time (see: help config)
  ./sprint.sh polish --jobs N        # N areas at a time
  ./sprint.sh polish --parallel      # accepted for work's flags: areas already run side by side
  ./sprint.sh polish --max           # clear the budget cap (where one applies)
  ./sprint.sh polish --break 874     # run the breaker on task in review 874
  ./sprint.sh polish --break plan:9  # …on each unchecked member in review of plan 9
  ./sprint.sh polish --model opus    # pin the model for this run (role BREAK)

`-g`/`-c` and the model order are in `help config`.

Full flow:
  ./sprint.sh work                   # build, polish, then the sign-off list
  ./sprint.sh ship plan:N         # your sign-off once polish left it green
