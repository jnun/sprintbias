# Task 632: Full suite runs in under 3 minutes: timed, parallel, isolated

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 627, 628, 633, 634
**Dependents**: 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

`run-all.sh` runs 75 scripts one at a time and takes more than 14 minutes. A
slow suite gets skipped by people, pushed into the background by agents, and
it stretches every plan run. Most scripts work in their own temp sandbox and
could run at once.

## Done when (automated)

- [ ] `run-all.sh` prints each script's time, and with `--slowest` lists the
  ten slowest (`bash docs/tests/test-run-all.sh`).
- [ ] Scripts run in parallel (a job count that defaults to the machine's CPU
  count, `-j 1` for one at a time), each with its own output buffered and
  printed whole in a stable order, with the same totals and exit code as a
  one-at-a-time run (`test-run-all.sh`, fixture scripts that pass, fail and
  time out).
- [ ] A script that cannot share the machine (a fixed port, a global `pgrep`,
  writes outside its sandbox) is marked in one list in `run-all.sh` and runs
  alone after the parallel batch; every script on the list has a one-line
  reason.
- [ ] The full suite passes five runs in a row at the default job count, and
  takes under 3 minutes on the maintainer's machine (times recorded under
  `## Completed`).
- [ ] The slowest scripts found are cut down: repeated setup shared, `sleep`
  waits replaced by waiting on a condition, duplicate cases between scripts
  removed, with each cut named under `## Completed`.
- [ ] `docs/guides/running-tests.md` describes the job count and the run-alone
  list.

## Signoff (human)

## Notes

- The per-script cap drops to a few times the slowest measured script once
  times are known; record the number chosen under `### Decided`.
- Decided: parallel slots reuse #627's watchdog per script, so each slot keeps
  its own cap and tree kill, because one cap path serves both modes.
- Decided: this pass times the suite left after the delete passes (633, 634),
  because tests of deleted code go with it and should not be tuned first.

## References

docs/tests/run-all.sh
docs/guides/running-tests.md

**Touching:** docs/tests/run-all.sh, docs/tests/test-run-all.sh, docs/guides/running-tests.md, docs/tests/
