# Task 928: Every doc reads polish as retired, and the policy guides name the test task

**Feature**: none
**Created**: 2026-12-13
**Plan**: 72
**From plan**: 71
**Depends on**: none
**Dependents**: 929, 931
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

#911 retired `polish`: a plan closes on its test task, failures go to the fix pass,
and the breaker runs at landing and by hand through `./sprint.sh ship <id>`.
Docs still describe polish as a live command: four maintainer guides
(`docs/guides/field-trial.md`, `docs/guides/grok-provider-tier.md`,
`docs/guides/claude-provider-tier.md`, `docs/tests/user-testing.md`), the
maintainer test guide (`docs/guides/running-tests.md` lines 44 and 73) and
`docs/sprintbias/guides/build.md` ## Session result ("a polish audit"). A reader
who follows them runs a command that no longer exists. No check catches a new
mention, so each retirement leaves its own trail of follow-up tasks.

## Done when (automated)

- [ ] Goal (every doc describes plan 71's close): `test-no-stale-refs.sh` fails on a doc that names polish as a live command (`./sprint.sh polish`, `polish plan`, `polish --break`), with `CHANGELOG.md` history and lines that call polish retired allowed. On today's tree it names every stale line before the fixes below. `bash docs/tests/test-no-stale-refs.sh`
- [ ] The check catches what it guards: a temp fixture doc with `./sprint.sh polish plan:3` fails it by file and line, and a fixture line "polish is retired" passes, so a widened allowlist or a dropped pattern fails the test. `bash docs/tests/test-no-stale-refs.sh`
- [ ] `docs/crew/checker.md` ## May touch runs the landed task's Tests and the breaker through `./sprint.sh ship <id>` where it ran `./sprint.sh polish --code`. `bash docs/tests/test-no-stale-refs.sh`
- [ ] The four maintainer guides name polish only as retired, and describe the test task, the fix pass and `./sprint.sh ship <id>` for a hand-run breaker where they described polish. `bash docs/tests/test-no-stale-refs.sh`
- [ ] `docs/guides/running-tests.md` says the plan's test task runs the full suite at plan close (lines 44 and 73). Under Timing, "Bring a slow script back under budget" names the split pattern (shared setup in a `lib-*.sh`, each section a `test-<name>-<part>.sh`, assertion text kept) and says a full run's times need a quiet machine. `bash docs/tests/test-no-stale-refs.sh`
- [ ] `docs/sprintbias/guides/build.md` ## Session result drops "a polish audit" from the sessions that return a decision. `bash docs/tests/test-no-stale-refs.sh`
- [ ] `docs/sprintbias/guides/test.md` says a check only a person can make moves into the plan's human test "once the plan's tests pass", and `test-policy.sh` pins the new phrase. `bash docs/tests/test-policy.sh`

## Signoff (human)

## Notes

- Decided: one task absorbs the doc follow-ups #935 (test.md), #936 (build.md) and #887 (running-tests.md), because each is a line or two with one cause, and one stale-reference check proves them all where three tasks had **Tests**: none (person's call, 2026-12-13).
- Decided: the person approved the edits to the policy guides `test.md`, `build.md` and `running-tests.md` for this task (2026-12-13), so the worker makes them here, not as Doc follow-ups.
- Decided: the check scans the files `test-no-stale-refs.sh` already polices (scripts included, so a printed stamp that names polish fails too) and allows a line that says polish is retired or replaced; the test scripts' `# guards:` comments ("the retired polish --break", "it replaced polish --break") pass on that rule, because a history note is not a live command.
- Decided: `docs/crew/checker.md` joins the scope, because it runs `./sprint.sh polish --code` and the new check fails on it.
- Decided: #935's other two items are already done: test.md names `help work` (#932's breaker) and carries the wait line (#919).

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->


### Absorbed doc follow-ups

Each item below is resolved by a Done when line above; the follow-up filer reads these lines as filed.

- [x] `docs/guides/running-tests.md` — under Timing, "Bring a slow script back under budget by …" could name the split pattern (shared setup in a lib-*.sh, each section a test-<name>-<part>.sh, assertion text kept), and note that a full run's times need a quiet machine. (from #881)
- [x] `docs/guides/running-tests.md` — lines 44 and 73 say `ship plan:N` runs polish and that polish waits on the full run; it should say the plan's test task runs the suite (#887 brings it in step). (from #911)
- [x] `docs/sprintbias/guides/test.md` — ## Proving work's full-suite bullet points at `./sprint.sh help polish` for the optional summary; it should point at `./sprint.sh help work` (the full-suite paragraph), because `help polish` is gone (#911); #927 brings test.md in step. (from #911)
- [x] `docs/sprintbias/guides/test.md` ## Test loop — the line "Wait on a long command inside the session: run it in the foreground with a long enough timeout, or start it in the background and check its output in a short loop." reads as permission to end the turn while a background run continues. Suggested: "Wait on every command you start before the session ends: run it in the foreground with a long enough timeout, or start it in the background and poll its output in the same turn until it exits. In a harness run, ending the turn ends the session and stops every job it started." (`test-policy.sh` pins the current sentence and needs the same change.) (from #920)
- [x] `docs/sprintbias/guides/test.md` — "A check only a person can make goes under ## Signoff (human) and moves into the plan's human test" could add "once the plan's tests pass", so the policy names when the human test is made. (from #921)
- [x] `docs/sprintbias/guides/build.md` — ## Session result lists "a polish audit" among sessions that return a decision; drop it, because polish is retired (#911). (from #911)

## References

<!-- sb:hint  Related docs or files, one path per line. -->

## Grounding

**Touching:** docs/tests/test-no-stale-refs.sh, docs/guides/field-trial.md, docs/guides/grok-provider-tier.md, docs/guides/claude-provider-tier.md, docs/tests/user-testing.md, docs/crew/checker.md, docs/guides/running-tests.md, docs/sprintbias/guides/build.md, docs/sprintbias/guides/test.md, docs/tests/test-policy.sh
**Uses:** docs/tests/run-all.sh
**Sources:** `docs/guides/running-tests.md` (test ladder and timing budget), `docs/guides/provider-reality.md` (provider behavior the two tier guides restate), `docs/sprintbias/help/_registry` (command catalog: polish is gone)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the reworded guide lines; `CLAUDE.md` → Guiding principles 4 (instruct positively), for the test.md and build.md lines.
**Terms:**
- **polish** — None (the project keeps no glossary; the registry no longer lists it).
**Conflicts:**
- `docs/crew/checker.md` runs `./sprint.sh polish --code`, outside the task's file list → it joins the scope (Done when line added).
- Test scripts' `# guards:` comments name `polish --break` as history → the allowlist passes a line that says retired or replaced; reword a comment only when it says neither.
- Edits to the policy guides `test.md`, `build.md` and `running-tests.md` are governing sources (build.md ## Docs in step) → the person approved them for this task (Notes), so they are made here, not filed as Doc follow-ups.

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `test-no-stale-refs.sh` checks only `sprint.sh help polish` (line 390); no pattern for `./sprint.sh polish`, `polish plan` or `polish --break`, and no fixture case.
- Stale lines remain: `field-trial.md` 16, 72, 74, 85, 137, 152; `grok-provider-tier.md` 30, 123, 134, 143, 158, 168; `claude-provider-tier.md` 94, 99, 108, 128, 139; `user-testing.md` 26, 30, 102, 112, 113; `crew/checker.md` 28; `running-tests.md` 44, 73; `build.md` 44.
- `running-tests.md` Timing names no split pattern and no quiet machine.
- `test.md` line 19 lacks "once the plan's tests pass"; `test-policy.sh` line 59 pins the old phrase.

### Remaining work
- Add the live-polish patterns to `test-no-stale-refs.sh` with the retired/replaced allowlist and a temp-fixture case (fails with file and line on `./sprint.sh polish plan:3`, passes "polish is retired").
- Reword the four maintainer guides and `docs/crew/checker.md` to the test task, the fix pass and `./sprint.sh ship <id>`.
- Fix `running-tests.md` lines 44 and 73 and add the split pattern and quiet-machine note under Timing.
- Drop "a polish audit" from build.md ## Session result; add "once the plan's tests pass" to test.md and pin it in `test-policy.sh`.

### Questions for the developer
None — task is fully defined.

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
