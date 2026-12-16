# Task 1005: test-work-resume.sh passes when two copies run at once

**Feature**: none
**Created**: 2026-12-16
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

On 2026-12-15, #995's breaker found that `test-work-resume.sh`'s Ctrl-C case fails with `missing: ▸ Interrupted` when two copies of the script run at the same time. It failed in both copies on two tries. Run alone, it passed three times, even with every CPU core kept busy. Two copies share something: a fixed path, a port, a lock, or a process lookup by name. Plan close, the breaker's load trials, and two agents testing side by side all run scripts at once.


## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names, in backticks,
     the targeted test that proves it: the test file, class or case, with its
     filter arguments (`bash docs/tests/test-login.sh`,
     `docs/tests/ios_test.sh --only RetryAfterTests`). The whole-codebase
     suite runs on its own, outside the task (the platform suite, and before
     a release). An example stands for its class (other formats, re-runs,
     empty input). -->

- [x] Two copies of `bash docs/tests/test-work-resume.sh` started together both pass, three times in a row. Each copy uses its own sandbox, temp paths and process lookups. `bash docs/tests/test-work-resume.sh`
- [x] The Ctrl-C case waits on an event with a cap (`wait_for` in lib-work-stub.sh), never a fixed sleep. `bash docs/tests/test-work-resume.sh`

## Signoff (human)

None. The scripts prove it.

## Notes

- Found by #995's breaker, `docs/tmp/log-breaker-995-*.json`.

## References

docs/tests/test-work-resume.sh, docs/tests/lib-work-stub.sh (`wait_for`), docs/guides/running-tests.md

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

## Completed

**Summary**: The Ctrl-C case now starts work with SIGINT restored, so a copy of the script started in the background still has a work run that traps Ctrl-C.

The two copies shared nothing: paths, marks and pgrep patterns are already per pid. A script started with `&` (both copies in a breaker's trial, the first one in any pair) inherits SIGINT ignored; `set -m` gives work its own group but keeps the ignore, and bash cannot trap a signal ignored at its start, so work ran its 60 s hang out and never printed "▸ Interrupted". Reproduced: of a pair, the `&` copy failed and the foreground copy passed. The fix is the one test-chat.sh and run-all.sh use: python3 sets SIGINT to default, then execs work. test-work-landing.sh's Ctrl-C case had the same gap and takes the same fix (#987).

### Files changed
docs/tests/test-work-resume.sh
docs/tests/test-work-landing.sh

### Decided
- Decided: also wait 60 s, not 10 s, for the session's hang marker, because the cap only bounds a hang.
- Decided: the two "< 25 s" checks (CLI stays up, WORK_TIMEOUT) now run against 600 s stays with a 120 s bound, and wait_for's cap check allows 60 s past a 1 s cap, by #987's rule.

### Tests
Before: two copies with `&`, two rounds: both copies failed "Ctrl-C: work says it was interrupted" each round. After: two copies, three rounds under /bin/bash (3.2): 143/143 ×6; three rounds under bash 5: the Ctrl-C case passed ×6 (the round's one failure was the own_waits guard reading a sed line, then reworded), plus a final bash 5 round after that fix.

### Assumptions
### Doc follow-ups

**Proof**: 2026-12-16 · bash docs/tests/test-work-resume.sh · pass
