Integrity checks for task files (IDs + dependency references).

Usage:
  ./sprint.sh validate              # integrity check all tasks, report issues
  ./sprint.sh validate --fix        # auto-fix safe issues (title ID, review/ structure, Plan reverse index, old blocked/ files)
  ./sprint.sh validate --fix --dry-run  # show what --fix would change

Default path (no flags) checks what the runtime needs:

  - numeric filename ID
  - title ID matches filename (`# Task N:` == `N-*.md`)
  - no duplicate task IDs across any stage under docs/tasks/*/
  - **Depends on** / **Dependents** tokens are well-formed (numeric IDs or
    none/n/a/-; bare IDs with no file are treated as archived/gone)
  - **Plan** reverse-index matches plan-file membership (plan file is authority;
    primary = lowest plan id when multi-plan; `done/` skipped)
  - **Tests** scripts are close-path-sound (report only): every script the
    field names exists and lives under a test root (`docs/tests/`, plus config
    `TEST_ROOTS`) — a typo, missing or out-of-root script is named with its
    task id, and prose that names no script is reported once per task

**Dependents** is the reverse of **Depends on**: if A depends on B, then B
lists A under **Dependents**. It is graph metadata; the folder stays the status.

`Depends on` gates `work`; **Tests** gates `ship` (`help ship`). A broken
**Tests** path is reported here with its task id and leaves the exit code as
it is. Validate checks IDs and links; template sections and dependency cycles
are outside it.

An old `docs/tasks/blocked/` folder (task states are five: backlog, next,
doing, review, done) gets a warning; --fix moves its files to backlog/ and
removes the folder.

--fix rewrites three safe classes only: a mismatched or missing `# Task N:`
title line (to match the filename ID), a drifted **Plan** field (to the
primary plan that lists the task, or `none`), and a review/ task's structure:
a second `## Completed` merges into the first, and a `##` section caught
inside `## Completed` moves after it, every line kept, one `Repaired:` line
each. Plain validate reports the structure issue; a doing/ task is left to its
worker. Depends on / Dependents values and sections stay as written.

An option it does not know stops validate with exit 1 and the usage line.
