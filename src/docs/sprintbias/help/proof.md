Run a task's targeted tests and write its **Proof** line. No AI.

    ./sprint.sh proof <id> ["<cmd>" …] [--dry-run]

The one writer of the line that says a task is in review. It works by id on
a task in `doing/` or `review/` and leaves the file in its folder.

- **Commands** run from the project root, one after another; all must pass.
  With none given, it runs the task's **Tests** checks, each the way `ship`
  runs it (`bash` for a `.sh`, else config `TEST_RUN`).
- **Pass** — one line goes last in `## Completed` (opened when missing),
  replacing any earlier Proof line:

      **Proof**: YYYY-MM-DD · <cmd>; <cmd> · pass

- **Fail** — every Proof line goes, so the task reads unproven. `## Test log`
  gets the command, its exit code and the lines that explain the failure
  (`FAIL`, `✗`, `not ok`, `Error`: the first 30) plus the output's last
  line, else its last 20 lines. It exits with the command's code.
- **Rerun** — a failing command runs again, up to config `PROOF_RERUNS` more
  times (default 2, 0 = off). A pass on a rerun is a flaky test: the line
  ends `pass (flaky: <failed> of <runs> runs failed)` and a
  `Flaky test: <cmd> (#<id>)` bug is filed with the failing run's exit code
  and failure lines; the same command flaking again adds a dated line to
  that bug's `## Notes`. Each command reruns on its own. Polish's full suite
  reruns each failed script once at most (`help polish`).
- **Time limit** — config `TEST_TIMEOUT` (default 900 s, 0 = none) stops a
  hung run and its whole process tree, with no rerun: `## Test log` gets
  `test hung: <cmd> (<N>m)`, its bug is filed or noted, and proof exits 124.
- **`--dry-run`** — runs nothing and changes no file: prints the commands,
  rerun count, limit and the line a pass would write.

Exit 2 means it could not run: no command and no **Tests**, no such id, or
a task outside `doing/` and `review/`.

Examples:

    ./sprint.sh proof 42                              # run its **Tests**
    ./sprint.sh proof 42 "bash docs/tests/test-a.sh" "npm test -- login"
    ./sprint.sh proof 42 --dry-run

Then `./sprint.sh ship 42` closes it once **Tests** pass.
