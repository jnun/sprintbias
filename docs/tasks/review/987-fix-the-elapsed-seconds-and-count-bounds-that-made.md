# Task 987: Fix the elapsed-seconds and count bounds that made the suite flaky at plan close

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-pty.sh, bash docs/tests/test-work-forks.sh, bash docs/tests/test-work-landing.sh, bash docs/tests/test-live-progress.sh, bash docs/tests/test-person-only.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

The flakes that held plan closes since plan 71 were checks that bound elapsed seconds or a resource count and lost under `run-all.sh`'s parallel load: `test-pty.sh` ("capture ends within 5 s", #954), `test-work-forks.sh` (a fork count over 318, #934 and #974, bug 25), `test-work-landing.sh` ("Ctrl-C: work took 20s", #957), `test-live-progress.sh` (bug 23), `test-person-only.sh` (#944) and `test-work-parallel.sh` (#945, #955, bug 24). Each was widened one at a time, and the same scripts came back at the next close. `docs/guides/running-tests.md` ### Timing already says the rule: assert event order, and check a duration the code promises against a margin a loaded machine meets.

## Done when (automated)

- [x] Each check in these six scripts that bounds elapsed seconds or a process or fork count asserts event order, or a margin tied to the behavior it guards (a hang is minutes, so a bound in tens of seconds), per `docs/guides/running-tests.md` ### Timing; ## Completed lists each changed check beside what now proves it. `bash docs/tests/test-pty.sh`
- [x] `test-work-forks.sh` counts the forks the code under test makes, not the test's own polling, so machine load cannot change the count. `bash docs/tests/test-work-forks.sh`
- [x] Each of the six scripts passes three times in a row while a second copy of itself runs alongside; ## Completed records the runs. Bugs 23, 24 and 25 close with a line naming this task. `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: these six scripts, because they are every script that held a plan close from plans 71 to 75; another script that flakes later goes through the fix pass as today.
- Decided: run each beside a copy of itself, not two full suites, because that is the contention that broke them and it costs minutes, not a suite pass.
- #978 guards fixed sleeps; this task fixes the time and count bounds, the class that actually flaked.
- Source: fix tasks #934, #944, #945, #954, #955, #957, #974; bugs 22 to 25; breaker review of plan 77.

## References

docs/guides/running-tests.md (## Unit Script Contract: Timing)
docs/tests/lib-work-stub.sh (`wait_for`)
docs/bugs/23-*.md, docs/bugs/24-*.md, docs/bugs/25-*.md

## Grounding

**Touching:** docs/tests/test-pty.sh, docs/tests/lib-pty.sh, docs/tests/test-work-forks.sh, docs/tests/test-work-landing.sh, docs/tests/test-live-progress.sh, docs/tests/test-person-only.sh, docs/tests/lib-work-parallel.sh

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

**Summary**: Every elapsed-seconds and fork-count bound in the six scripts now asserts event order or a margin far from the hang it guards, and test-work-forks counts only the run's fixed path.

Each changed check and what now proves it:
- test-pty.sh, "limit: ends" and the four "leftover: capture ends": every sleep the run starts lasts 240+ s (MARK/LEFT were 41/43 s), so the bound is 120 s, half the shortest hang.
- test-pty.sh, "limit: no process left / typist stopped" and "leftover: no process left": `wait_for 10` on the process being gone, in place of a fixed 0.5 s sleep or an instant pgrep.
- test-pty.sh, "pty_wait: limit is short" (<10 s) became "gives up before the run's limit": event order, the run's 15 s limit sits under pty_wait's 20 s default, so a pty_wait that ignored its 1 s limit would end in a 124.
- test-work-forks.sh: the count leaves out every start in sprintbias_kill_tree (its poll waits for exits) beside sleep and the marked-pid ps, and pins SPRINTBIAS_KILL_GRACE=600 so the result watch's after-grace stop never runs because a session was slow to exit. The count read 310 (184 + 126) in every run, alone and four at once under full CPU load.
- test-work-landing.sh, Ctrl-C: the sandbox stub's hang becomes 600 s and the bound 120 s (was 60 s and 30 s); the wait for the hang is `wait_for 60`, not a seq loop; work starts with SIGINT restored (see #1005).
- test-live-progress.sh, "first step is in the log before the CLI exits" (bug 23): a held stub streams its first step, then waits (`wait_for`) on a release file the test writes after reading the log; the test waits on the log with `wait_for 60`, in place of `sleep 1.5`.
- lib-work-parallel.sh (test-work-parallel.sh): the wake check's fallback poll is 120 s, not 30 s, and its bound 120 s, not 45 s (unwoken is about 6 minutes, woken under load 11-17 s); section 17 and 18's waits for the run to end cap at 300 s, not 120 s (bug 24). Section 7's bound (<300 s against a 600 s hang) already met the rule.
- test-person-only.sh: holds no time or count bound; its #944 failure was a live-AI leak, fixed there.

### Files changed
docs/tests/test-pty.sh
docs/tests/test-work-forks.sh
docs/tests/test-work-landing.sh
docs/tests/test-live-progress.sh
docs/tests/lib-work-parallel.sh
docs/bugs/23-flaky-test-bash-docs-tests-test-live-progress-sh-p.md
docs/bugs/24-flaky-test-bash-docs-tests-test-work-parallel-sh-p.md
docs/bugs/25-flaky-test-bash-docs-tests-test-work-forks-sh-poli.md

### Decided
- Decided: lengthen the hang a check guards (sandbox stub edited in the test) rather than tighten the bound, because a hang of minutes leaves a bound in tens of seconds that load cannot reach.
- Decided: pin the kill grace in the counted run rather than exclude the result watch's starts, because the pinned path is the one every unloaded run takes.

### Tests
Two copies started together with `&`, three rounds each, bash 5: test-pty 29/29 ×6, test-work-forks 7/7 ×6, test-live-progress 30/30 ×6, test-person-only 115/115 ×6, test-work-parallel 150/150 ×6, test-work-landing 161/161 ×6. One two-copy round under /bin/bash (3.2) for each: all pass. Other agents' suites ran alongside. `bash docs/tests/test-policy.sh`: 367 passed.

### Assumptions
### Doc follow-ups

**Proof**: 2026-12-16 · bash docs/tests/test-pty.sh; bash docs/tests/test-work-forks.sh; bash docs/tests/test-work-landing.sh; bash docs/tests/test-live-progress.sh; bash docs/tests/test-person-only.sh; bash docs/tests/test-work-parallel.sh · pass
