# Task 978: The suite waits on events everywhere, so plan closes stop finding new flaky timing tests

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-waits-are-events.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

Every plan close since plan 71 has found new flaky tests in our own suite, and the same scripts come back: `test-work-parallel.sh` (#945, #955, bug 24) and `test-work-forks.sh` (#934, #974, bug 25), with `test-pty.sh`, `test-work-landing.sh`, `test-live-progress.sh` and `test-person-only.sh` between them. Each was a check timed in seconds that lost under `run-all.sh`'s parallel load, and each was fixed one at a time. #937 set the rule (wait on an event with a cap, never a fixed sleep; `wait_for` in `lib-work-stub.sh`) and `test-work-resume.sh`'s `own_waits` enforces it for three files only; a rough count still finds fixed sleeps or seconds bounds in about 15 scripts.

## Done when (automated)

- [ ] `own_waits` moves from `test-work-resume.sh` into `lib-work-stub.sh` (its probe self-tests stay in `test-work-resume.sh` and pass) and honors one inline marker, `# work-time`, for a sleep that stands for work time or a runner's own cap or poll (`wait_for`'s loop, stub pauses, `run-all.sh`'s cap, a kill guard). `bash docs/tests/test-work-resume.sh`
- [ ] A new guard script `docs/tests/test-waits-are-events.sh` runs `own_waits` over every `docs/tests/*.sh` and fails on each unmarked foreground fixed sleep or poll loop. `bash docs/tests/test-waits-are-events.sh`
- [ ] Each line the guard flags today either waits through `wait_for` on the event its check needs or carries `# work-time` with a reason; each changed script's own tests still pass, named under ## Completed. `bash docs/tests/test-waits-are-events.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: scope is the lines the guard flags (about 31 lines in 14 files on 2026-12-15: among them `test-crew-up.sh`, `test-chat-folder-end.sh`, `test-chat.sh`, `test-plan-board-index.sh`, `test-edge-cases-caps.sh`, `lib-run-all.sh`, `lib-work-landing.sh`), because a rule enforced in three files let the others drift.
- Decided: an inline marker for legitimate sleeps, because a guard with no exemption flags `wait_for` itself and stub work time.
- Elapsed-seconds and count bounds, the class that actually flaked on 2026-12-14 (`test-pty.sh` "within 5 s", `test-work-forks.sh` "319 > 318", the Ctrl-C bound), are #987's.
- Source: fix tasks #932 to #934, #944, #945, #954, #955, #957, #974; bugs 22 to 25; breaker review of plan 77.

## References

docs/tests/test-work-resume.sh (`own_waits`)
docs/tests/lib-work-stub.sh (`wait_for`)
docs/tests/run-all.sh (parallel jobs, heavy list)
docs/guides/running-tests.md (## Unit Script Contract: Waits, Timing)
docs/bugs/22-*.md to docs/bugs/25-*.md

## Grounding

**Touching:** docs/tests/lib-work-stub.sh, docs/tests/test-work-resume.sh, docs/tests/test-waits-are-events.sh (new), and each script the guard flags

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
