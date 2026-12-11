Post-work fixing pass: the full suite, one fixing run per area, the suite
again. `work` runs it on what the run built (below); run it by hand on a
target:

  Polish           polish [plan N | id] [--safe] [--jobs N|--fast|--steady]
                   Bare: every plan all in review that polish has not
                   passed on this code, and every task in review in no plan
                   that polish has not seen. plan N: that plan. id: that
                   one task in review (review/ or done/).

  Breaker          polish --break <id|task.md|plan:N>
                   The breaker alone on work in review (review/ or done/):
                   a fresh agent writes tests designed to fail, from real
                   use to edge cases, and fixes, re-decides or files what
                   breaks. plan:N runs each unchecked member (the human
                   test aside) in parallel lanes.

A bare number is a task; a plan is `plan N` or `plan:N`. Given a plan number
as a task, polish names the plan form.

── The polish pass ────────────────────────────────────────────────────

Polish runs once every worker on the scope has finished. For each scope:

  1. The full suite once: config TEST_SUITE, else the `**Test:**` command
     under `## Commands` in docs/project.md. With neither, polish runs steps
     2 and 3, every record reads `no full suite ran` where it would read
     `suite green`, and the plan still closes. Exit 0 is green, any other
     exit red, with the output's failure lines (or last lines) as the cause.
     A log with the summary below names the scripts: each under `Failed:`
     goes to the fix (red even on exit 0), each under `Flaky (` files a
     flaky-test bug. Another suite on red: each script named as
     `script FAIL (<name>)` runs once more, alone (a pass files a flaky-test
     bug, a second fail goes to the fix); a log that names no script, and a
     timed-out script, go to the fix. A suite past config TEST_TIMEOUT
     (default 900 s) stops red: `test hung: <suite> (<N>m)`. Each flaky-test
     bug quotes its script's output and exit code; several scripts flaky in
     one run file one bug, and a later loaded run adds a note to it.
  2. One fixing run per area: tasks that changed a common code file share an
     area and run in turn; areas run side by side (2 at a time, 4 in fast
     mode, --jobs N, --steady one). Each run audits the change against the
     policy rules it touches, runs the breaker (when on and the task has no
     **Breaker** line), fixes the suite failures in its files, re-runs the
     touched tests and writes a report.
  3. The shell settles each finding: a fix re-runs its test and becomes
     `- Decided: fixed <what>, because <why>` under its task's ### Decided.
     An open finding gets up to 2 repair rounds, then its own lane's change to
     its files is reversed (another lane's fix in the same file stays) and it
     is filed as ONE task. When that reverse cannot apply cleanly (the edits
     overlap, or another lane changed the file while this one ran), the file
     is kept as it is and the task says why and names both lanes. A step
     only a person can take (access, credentials, hardware, a call on the
     goal) joins the task's ## Signoff (human) and the plan's human test;
     nothing waits on it.
  4. The suite again when the runs changed code. Still red: 2 repair rounds,
     then one task for the whole failure.

── Suite output ──────────────────────────────────────────────────────

Any suite works as it is: pytest, jest, go test or your own script, read by
its exit code. The failure goes to the fixing run whose task files the
output names (`tests/test_x.py::test_y`, `FAIL src/x.test.js`,
`x_test.go:12:`, a go package after `FAIL<TAB>`), else to the first. A
suite of many scripts can print this optional summary so polish names each
failing script (the last summary counts). Less this page's two-space
indent, `──` and `▸ Suite:` start the line, `Failed:` and `Flaky (` sit two
spaces in, each `- name` four:

  ── tests/test-a.sh ──                  each script's block header
  ▸ script FAIL (test-a.sh) exit=1      a failing script and its exit code
  ▸ Suite: 5 passed, 1 failed (of 6 scripts)
    Failed:
      - test-a.sh
    Flaky (failed beside the others, passed alone):
      - test-b.sh

**Inside `work`** the suite runs once for the whole run. Each scope's pass
takes only what the run built (a plan stamped green on unchanged files is
skipped) and runs steps 2 and 3 with no suite; each fix proves itself with
its task's Tests. Then the full suite runs once. Red: each failing script
goes to the polished task whose files it names, else one shared repair;
each round reruns only those scripts, then the whole suite once more.
Still red: one task for the whole failure. A run that stops early (time
limit, Ctrl-C, crash) stamps nothing.

Each task gets `**Polished**: <date> · N fixed · N filed`; a plan gets a
`## Polish` section, one line per area. A green pass with nothing filed
stamps docs/tmp/polish-plan-N.pass with a fingerprint of the files it ran
on. `ship plan:N` signs off on that stamp and runs this pass itself when
the stamp is missing (no green pass yet) or stale (the code changed since).

--safe: analyze and report; every finding is filed as one task and the code
stays as it is.

Fixing runs use the breaker's limits: BREAK_MAX_TURNS (50), BREAK_TIMEOUT
(2400 s), BUDGET_BREAK when set, MODEL_BREAK. In emit mode polish prints
each area's instruction for the agent; run polish again once the reports
are written to record them.

Usage:
  ./sprint.sh polish                 # everything in review polish has not passed
  ./sprint.sh polish plan 9          # plan 9
  ./sprint.sh polish 874             # task 874
  ./sprint.sh polish --safe          # report and file; the code stays as it is
  ./sprint.sh polish --fast          # 4 areas at a time
  ./sprint.sh polish --steady        # one area at a time
  ./sprint.sh polish --jobs N        # N areas at a time
  ./sprint.sh polish --parallel      # accepted for work's flags; areas already run side by side
  ./sprint.sh polish --max           # clear the budget cap (where one applies)
  ./sprint.sh polish --break 874     # the breaker on task 874
  ./sprint.sh polish --break plan:9  # …on each unchecked member of plan 9
  ./sprint.sh polish --model opus    # pin the model for this run (role BREAK)

`-g`/`-c` and the model order are in `help config`.
