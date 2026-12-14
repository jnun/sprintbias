Run a task's targeted tests and write its **Proof** line. No AI.

    ./sprint.sh proof <id> ["<cmd>" …] [--dry-run]

The one writer of the line that says a task is in review. It works by id on
a task in `doing/` or `review/` and leaves the file in its folder.

- **Commands** run from the project root, one after another; all must pass.
  With none given, it runs the task's **Tests** checks, each the way `ship`
  runs it (`bash` for a `.sh`, else config `TEST_RUN`), with any filter
  arguments written after the script. An entry that is the whole-codebase
  suite (config `TEST_SUITE`, else the map's **Test:** command) with no
  arguments, beside a targeted entry, is left to the platform suite and named
  on the line; a task whose only entry is the suite runs it.
- **Pass** — one line goes last in `## Completed` (opened when missing),
  replacing any earlier Proof line:

      **Proof**: YYYY-MM-DD · <cmd>; <cmd> · pass
      **Proof**: YYYY-MM-DD · <cmd> · left to the platform suite: <suite> · pass

  A task held in `doing/` by an `## Outcome` stamp, with `## Completed`
  and every Done when item ticked, also gets the command that lands it:
  `./sprint.sh work <id>`.
- **Fail** — every Proof line goes, so the task reads unproven. `## Test log`
  gets the command, its exit code and the lines that explain the failure
  (`FAIL`, `✗`, `not ok`, `Error`: the first 30) plus the output's last
  line, else its last 20 lines. It exits with the command's code.
- **Rerun** — a failing command runs again, up to config `PROOF_RERUNS` more
  times (default 2, 0 = off). A pass on a rerun is a flaky test: the line
  ends `pass (flaky: <failed> of <runs> runs failed)` and the fix pass
  (`help ship`) files a fix task on the task, with the command as its
  **Tests** and the failing run's exit code and failure lines; the same
  command flaking again adds a dated note to that open fix task. Each
  command reruns on its own. The same failure
  twice stops the reruns, and so does a failure that names a file another
  `doing/` task is changing (that task is named). A plan's test task
  reruns each failed command once, alone (`help work`).
- **Time limit** — config `TEST_TIMEOUT` (default 900 s, 0 = none) stops a
  hung run and its whole process tree, with no rerun: `## Test log` gets
  `test hung: <cmd> (<N>m)` and proof exits 124, like any failure.
- **Bug reports** — a pass closes each open bug report whose
  `**Fix task**:` line names this task.
- **`--dry-run`** — runs nothing and changes no file: prints the commands,
  rerun count and rule, limit and the line a pass would write.

Exit 2 means it could not run: no command and no **Tests**, no such id, or
a task outside `doing/` and `review/`.

Examples:

    ./sprint.sh proof 42                              # run its **Tests**
    ./sprint.sh proof 42 "bash docs/tests/test-a.sh" "npm test -- login"
    ./sprint.sh proof 42 --dry-run

Then `./sprint.sh ship 42` closes it once **Tests** pass.
