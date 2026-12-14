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

- [x] Goal (every doc describes plan 71's close): `test-no-stale-refs.sh` fails on a doc that names polish as a live command (`./sprint.sh polish`, `polish plan`, `polish --break`), with `CHANGELOG.md` history and lines that call polish retired allowed. On today's tree it names every stale line before the fixes below. `bash docs/tests/test-no-stale-refs.sh`
- [x] The check catches what it guards: a temp fixture doc with `./sprint.sh polish plan:3` fails it by file and line, and a fixture line "polish is retired" passes, so a widened allowlist or a dropped pattern fails the test. `bash docs/tests/test-no-stale-refs.sh`
- [x] `docs/crew/checker.md` ## May touch runs the landed task's Tests and the breaker through `./sprint.sh ship <id>` where it ran `./sprint.sh polish --code`. `bash docs/tests/test-no-stale-refs.sh`
- [x] The four maintainer guides name polish only as retired, and describe the test task, the fix pass and `./sprint.sh ship <id>` for a hand-run breaker where they described polish. `bash docs/tests/test-no-stale-refs.sh`
- [x] `docs/guides/running-tests.md` says the plan's test task runs the full suite at plan close (lines 44 and 73). Under Timing, "Bring a slow script back under budget" names the split pattern (shared setup in a `lib-*.sh`, each section a `test-<name>-<part>.sh`, assertion text kept) and says a full run's times need a quiet machine. `bash docs/tests/test-no-stale-refs.sh`
- [x] `docs/sprintbias/guides/build.md` ## Session result drops "a polish audit" from the sessions that return a decision. `bash docs/tests/test-no-stale-refs.sh`
- [x] `docs/sprintbias/guides/test.md` says a check only a person can make moves into the plan's human test "once the plan's tests pass", and `test-policy.sh` pins the new phrase. `bash docs/tests/test-policy.sh`

## Signoff (human)

## Notes

- Decided: one task absorbs the doc follow-ups #935 (test.md), #936 (build.md) and #887 (running-tests.md), because each is a line or two with one cause, and one stale-reference check proves them all where three tasks had **Tests**: none (person's call, 2026-12-13).
- Decided: the person approved the edits to the policy guides `test.md`, `build.md` and `running-tests.md` for this task (2026-12-13), so the worker makes them here, not as Doc follow-ups.
- Decided: the check scans the files `test-no-stale-refs.sh` already polices (scripts included, so a printed stamp that names polish fails too) and allows a line that says polish is retired or replaced; the test scripts' `# guards:` comments ("the retired polish --break", "it replaced polish --break") pass on that rule, because a history note is not a live command.
- Decided: `docs/crew/checker.md` joins the scope, because it runs `./sprint.sh polish --code` and the new check fails on it.
- Decided: #935's other two items are already done: test.md names `help work` (#932's breaker) and carries the wait line (#919).

### Absorbed doc follow-ups

Each item below is resolved by a Done when line above; the follow-up filer reads these lines as filed.

- [x] `docs/guides/running-tests.md` — under Timing, "Bring a slow script back under budget by …" could name the split pattern (shared setup in a lib-*.sh, each section a test-<name>-<part>.sh, assertion text kept), and note that a full run's times need a quiet machine. (from #881)
- [x] `docs/guides/running-tests.md` — lines 44 and 73 say `ship plan:N` runs polish and that polish waits on the full run; it should say the plan's test task runs the suite (#887 brings it in step). (from #911)
- [x] `docs/sprintbias/guides/test.md` — ## Proving work's full-suite bullet points at `./sprint.sh help polish` for the optional summary; it should point at `./sprint.sh help work` (the full-suite paragraph), because `help polish` is gone (#911); #927 brings test.md in step. (from #911)
- [x] `docs/sprintbias/guides/test.md` ## Test loop — the line "Wait on a long command inside the session: run it in the foreground with a long enough timeout, or start it in the background and check its output in a short loop." reads as permission to end the turn while a background run continues. Suggested: "Wait on every command you start before the session ends: run it in the foreground with a long enough timeout, or start it in the background and poll its output in the same turn until it exits. In a harness run, ending the turn ends the session and stops every job it started." (`test-policy.sh` pins the current sentence and needs the same change.) (from #920)
- [x] `docs/sprintbias/guides/test.md` — "A check only a person can make goes under ## Signoff (human) and moves into the plan's human test" could add "once the plan's tests pass", so the policy names when the human test is made. (from #921)
- [x] `docs/sprintbias/guides/build.md` — ## Session result lists "a polish audit" among sessions that return a decision; drop it, because polish is retired (#911). (from #911)

## References

## Grounding

**Touching:** docs/tests/test-no-stale-refs.sh, docs/crew/core.md, docs/guides/field-trial.md, docs/guides/grok-provider-tier.md, docs/guides/claude-provider-tier.md, docs/tests/user-testing.md, docs/crew/checker.md, docs/guides/running-tests.md, docs/sprintbias/guides/build.md, docs/sprintbias/guides/test.md, docs/tests/test-policy.sh
**Uses:** docs/tests/run-all.sh
**Sources:** `docs/guides/running-tests.md` (test ladder and timing budget), `docs/guides/provider-reality.md` (provider behavior the two tier guides restate), `docs/sprintbias/help/_registry` (command catalog: polish is gone)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the reworded guide lines; `CLAUDE.md` → Guiding principles 4 (instruct positively), for the test.md and build.md lines.
**Terms:**
- **polish** — None (the project keeps no glossary; the registry no longer lists it).
**Conflicts:**
- `docs/crew/checker.md` runs `./sprint.sh polish --code`, outside the task's file list → it joins the scope (Done when line added).
- Test scripts' `# guards:` comments name `polish --break` as history → the allowlist passes a line that says retired or replaced; reword a comment only when it says neither.
- Edits to the policy guides `test.md`, `build.md` and `running-tests.md` are governing sources (build.md ## Docs in step) → the person approved them for this task (Notes), so they are made here, not filed as Doc follow-ups.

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

## Completed

**Summary**: Every maintainer guide, crew file and policy guide now describes plan close as the test task, the fix pass and `./sprint.sh ship <id>`, and `test-no-stale-refs.sh` fails on any doc or script that names polish as a live command.

### Decided
- Decided: the check fails a script on the command forms (`sprint.sh polish`, `polish plan`, `polish --break|--code|--safe`, a backticked `` `polish …` ``) and a `.md` doc on any mention of the word, because the stale doc lines were mostly prose ("polishes them", "runs polish", "a polish audit") that the command forms alone missed, while test scripts use the word legitimately in assertions that polish is gone.
- Decided: `CHANGELOG.md`, `docs/history/` and dated log entries (`- 2026-08-20 — …` in provider-reality.md) are allowed as history, beside lines that say retired or replaced, because a dated record is not a live instruction.
- Decided: `docs/crew/core.md` joins the scope (it named polish.sh and promote.sh as files it owns), because the new check fails on it and the fix is two lines; its `loop.sh` (gone) is dropped and ship.sh, signoff-lib.sh named.
- Decided: the tier guides name `signoff-lib.sh` (`_sprintbias_break_emit`) as the breaker fan-out that `polish.sh` was, and drop the `polish` subagent-type row, because `ship <id>` in emit mode is where that fan-out lives now.
- Decided: no new CHANGELOG bullet, because the Unreleased section already says polish is retired and the human test comes after the plan's tests; these edits bring docs in step with it.
- Decided: the noisy `grep: … No such file or directory` lines from an older check (lines 315-317, deleted promote/edges files) are out of scope, because they are a separate check's file list; filed as #942

### Edges found
- docs: prose that names polish without a command form (`polishes them`, `in polish`, `a polish audit`) passed a command-only pattern; the `.md` word rule catches it.
- docs: a dated log entry in provider-reality.md names `polish` as a fan-out family member; allowed as history.
- Malformed (breaker): a `.md` line that opens "Polish the plan before ship." passed, because the word rule matched case-sensitively; it now matches any case.
- Malformed (breaker): "Run ./sprint.sh polish to retire stale tasks." passed, because any line containing "retire" was allowed; the allowlist now needs "retired" or "replaced" within a clause of the word polish.

### Checks run
- `bash docs/tests/test-no-stale-refs.sh` — 40 passed, 0 failed. Against the HEAD copies of the touched docs (in `docs/tmp/scratch/928/head`), `polish_hits` named every stale line from ## Questions plus `docs/crew/core.md` 3 and 23.
- `bash docs/tests/test-policy.sh` — 354 passed, 0 failed.
- `bash docs/tests/test-commands.sh` — every command fully surfaced; `./sprint.sh validate` — valid.

### Tests added
- `test-no-stale-refs.sh` live-polish check — guards a doc or script that sends a reader to the retired polish command.
- `test-no-stale-refs.sh` fixture case — guards a widened allowlist or a dropped pattern: a planted `./sprint.sh polish plan:3` must fail as `docs/guides/live.md:2`, and "polish is retired" must pass.
- `test-policy.sh` "test.md: human test once the plan's tests pass" — guards the human test being made before the plan's tests pass (#921).

### Files changed
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-policy.sh
- docs/crew/checker.md
- docs/crew/core.md
- docs/guides/field-trial.md
- docs/guides/grok-provider-tier.md
- docs/guides/claude-provider-tier.md
- docs/tests/user-testing.md
- docs/guides/running-tests.md
- docs/sprintbias/guides/build.md
- docs/sprintbias/guides/test.md

### Rules checked
- Each check fails when the behavior breaks — fail, fixed (docs/tests/test-no-stale-refs.sh:402: the allowlist and case gaps let live lines through; the fixture at :427 now fails on the old patterns)
- Each test case names what it guards — pass (docs/tests/test-no-stale-refs.sh:418, :430; docs/tests/test-policy.sh:58)
- Scratch work stays in docs/tmp — pass (probes in docs/tmp/scratch/break-928/)
- Session result names its sessions — pass (docs/sprintbias/guides/build.md:44)
- Human test moves in once the plan's tests pass — pass (docs/sprintbias/guides/test.md:19)
- Each Decided: line holds up — pass (guides match docs/sprintbias/help/ship.md and work.sh `--no-break`)
- Shipped files name no dev-only paths — pass (grep of test.md, build.md for release.sh, src/, CONTRIBUTING, "this repo" is empty)

### Outside failures
- `bash -c 'grep -n "\`polish\`" CLAUDE.md'` — expected: no output (polish is retired, #911); actual: CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it). → #943

**Breaker**: 12 cases tried · 2 fixed · 1 filed · $0.79

**Proof**: 2026-12-13 · bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-policy.sh · pass
