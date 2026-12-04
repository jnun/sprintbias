Run a task's targeted tests and write its **Proof** line. No AI.

    ./sprint.sh proof <id> ["<cmd>" …] [--dry-run]

The one writer of the line that says a task is in review. It works from any
folder, by id, on a task in `doing/` or `review/`, and leaves the file in its folder.

- **Commands** run from the project root, one after another; all must pass.
  With none given, it runs the task's **Tests** checks, each the way `ship`
  runs it (`bash` for a `.sh`, else config `TEST_RUN`).
- **Pass** — one line goes last in `## Completed`, replacing any earlier
  Proof line, and opens `## Completed` when the task has none:

      **Proof**: YYYY-MM-DD · <cmd>; <cmd> · pass

- **Fail** — every Proof line goes, so the task reads unproven. `## Test log`
  gets the command, its exit code and the lines that explain the failure
  (`FAIL`, `✗`, `not ok`, `Error`: the first 30, with a count of any left
  out) plus the output's last line; output with no such line logs its last
  20 lines. It exits with the command's code.
- **Rerun** — a failing command runs again, up to config `PROOF_RERUNS` more
  times (default 2, 0 = off). A pass on a rerun is a flaky test: the line
  ends `pass (flaky: <failed> of <runs> runs failed)`, `## Test log` names the
  flake, and a `Flaky test: <cmd> (#<id>)` bug is filed with the failing run's
  exit code and the same failure lines. The same command flaking again, on any task,
  adds a dated line to that bug's `## Notes` instead. With several commands,
  each reruns on its own. Polish's full suite reruns only its failed
  scripts, once each, alone (`help polish`).
- **`--dry-run`** — runs nothing and changes no file: prints the commands, the
  rerun count, and the line a pass would write.

Exit 2 means it could not run: no command and no **Tests** checks, no such
id, or a task outside `doing/` and `review/`.

Examples:

    ./sprint.sh proof 42                              # run its **Tests**
    ./sprint.sh proof 42 "bash docs/tests/test-a.sh" "npm test -- login"
    ./sprint.sh proof 42 --dry-run

Then `./sprint.sh status 42` prints the line, and `./sprint.sh ship 42`
closes it once **Tests** pass.
