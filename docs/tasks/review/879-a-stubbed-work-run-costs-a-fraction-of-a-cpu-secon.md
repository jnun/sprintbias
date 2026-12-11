# Task 879: A stubbed work run costs a fraction of a CPU second

**Feature**: none
**Created**: 2026-12-11
**Plan**: 64
**From plan**: 64
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-forks.sh
**Refined**: 0
**Reworked**: 0

## Problem

A `work.sh` run on one task with the stub AI and nothing else to do takes 1.4 s wall and about 1 CPU-second (0.46 user, 0.55 sys, 215k page reclaims, measured 2026-12-11), mostly from forking a large bash process many times. The suite runs `work.sh` hundreds of times, so this cost sets its floor: 2160 CPU-seconds in all, 60% kernel time. A person's real runs pay it on every step too.

## Done when (automated)

- [x] A stubbed `work.sh` run on one READY task (lib-work-stub.sh's board, STUB_PAUSE=0) starts at most half the processes it starts today: the new `bash docs/tests/test-work-forks.sh` counts them (bash forks plus external commands) and checks the count against half the baseline recorded in its header.
- [x] The same run keeps every outcome: the task lands in review/ with its Proof line and the sign-off list prints; `bash docs/tests/test-work-forks.sh`.
- [x] The work paths the cuts touch still pass: `bash docs/tests/test-work-pipeline.sh`, `bash docs/tests/test-work-landing.sh`, `bash docs/tests/test-work-parallel.sh` and `bash docs/tests/test-commands.sh`, each under `/bin/bash`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Measure before cutting: `bash -x` with `PS4='+$SECONDS ${BASH_SOURCE##*/}:$LINENO '` on one run shows where the command substitutions and helper processes are; lib.sh's config and meta readers already read in the shell.
- Found while building task 860; the suite-wide time goal in task 878 rests on it (878 lists 879 under **Depends on**).
- Decided: the check lives in a new script, docs/tests/test-work-forks.sh, because test-work-pipeline.sh is the slowest suite script (285 s) and task 878 is cutting it down.
- Decided: the test counts process starts, not seconds, because docs/guides/running-tests.md (Timing) says speed is a count of work done; a count is the same under any load.
- Decided: the count comes from one xtrace of the run (BASH_XTRACEFD to a file, PS4 carrying `$BASHPID`): each distinct `$BASHPID` is one bash fork, and each traced command word that `type -t` reads as `file` is one external start; the sum is the count. The worker records today's count as the baseline in the test header with its date, and the test fails above half of it.
- Decided: the cuts keep every message, file move and exit code the same; a hot helper reads in the shell (parameter expansion, `read` loops, `printf -v`) in place of `$(…)` and pipes, by the ## Known edges Performance rule in docs/project.md.
- Decided: the full suite runs at plan close, because docs/guides/running-tests.md leaves it out of a task worker's run.
- Decided: one ### Changed bullet in CHANGELOG.md ("work runs start fewer processes, so each step is faster"), because every person's run gains from it.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/tests/lib-work-stub.sh
docs/guides/running-tests.md
docs/tasks/next/878-the-slow-suite-scripts-finish-in-under-a-minute-a.md

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/tests/test-work-forks.sh, docs/tests/lib-pty.sh, docs/tests/test-work-landing.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/polish-lib.sh, sprint.sh, docs/tests/run-all.sh

**Sources:** `docs/sprintbias/scripts/work.sh` (the work command), `docs/sprintbias/lib.sh` (shared readers every command loads), `docs/tests/` (the suite), `docs/guides/running-tests.md` (test ladder, Timing rule), `docs/project.md` (## Known edges: Bash 3.2, Performance)
**Standards:** `docs/guides/running-tests.md` → Timing (speed is a count of work done, never elapsed seconds); `docs/sprintbias/guides/test.md` → proving work (the new check fails when the count climbs back); `docs/project.md` → ## Known edges, Performance (keep hot lookups in bash) and Bash 3.2 (run touched scripts under `/bin/bash`)
**Terms:**
- None.
**Conflicts:**
- The old Done when named `bash docs/tests/run-all.sh` for a worker's run, and docs/guides/running-tests.md keeps the full suite for plan close → Done when names the targeted work scripts; the full suite runs at plan close.
- The old Done when put the count in test-work-pipeline.sh, which task 878 is cutting for time → the count lives in the new test-work-forks.sh.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- work.sh holds 251 `$(…)` substitutions, lib.sh 427, work-lib.sh 66; no test counts the processes a work run starts.
- test-validate-tasks.sh already guards one function body against `$(`, pipes and `tr` (the id-list core); work.sh has no such guard.
- lib-work-stub.sh builds the board (task, work helpers) the new test needs.

### Remaining work
- Add docs/tests/test-work-forks.sh: one stubbed run on one READY task, count bash forks plus external starts from an xtrace, record the baseline, assert at most half, and assert review/ landing, the Proof line and the sign-off list.
- Profile the run, then replace hot `$(…)`, pipes and helper processes in work.sh, work-lib.sh and lib.sh with in-shell reads until the count halves; keep output and moves identical.
- Run the targeted work scripts under /bin/bash; add the CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A stubbed one-task work run now starts 302 processes, down from 637, because the hot helpers in lib.sh, work.sh and work-lib.sh read in the shell in place of `$(…)` subshells and tr/sed/awk/date pipes; the new docs/tests/test-work-forks.sh counts them and fails above 318.

Tests run, each under `/bin/bash`, all green: `docs/tests/test-work-forks.sh` (7/7, count 302), `test-work-pipeline.sh` (102/102, 1m44s), `test-work-landing.sh` (237/237), `test-work-parallel.sh` (287/287), `test-commands.sh`, plus neighbours that read the changed helpers: `test-proof`, `test-policy`, `test-work-cost`, `test-dep-work`, `test-live-progress`, `test-pty`, `test-run-journal`, `test-rules-checked`, `test-fast`, `test-done-when`, `test-five-steps`, `test-open-questions`, `test-plan-board`, `test-profile`, `test-validate-tasks`, `test-config`, `test-sprint`, `test-ai-stub`, `test-lib-unused`. The plain stubbed run (board setup included) went from 0.48 user + 0.65 sys to 0.40 user + 0.46 sys.

New test: `docs/tests/test-work-forks.sh` guards the process count of one stubbed work run (fails when a cut is undone and the count climbs back above half the 637 baseline) and the run's outcomes (review/ landing, Proof line, sign-off list, tally line).

### Decided
- Decided: the count comes from a DEBUG trap loaded through BASH_ENV, not from xtrace with BASHPID and BASH_XTRACEFD, because macOS runs bash 3.2, which has neither; the trap records the shell's pid (a child sh's PPID, cached per $BASH_SUBSHELL so each process asks once) and each command's first word, so lines a script sends to /dev/null still count. A forked pipeline member that is a builtin is unseen, so the count reads low by a constant few.
- Decided: the stub CLI is left out of the count (known by its command line, since $0 reads "bash" while BASH_ENV loads), because the cuts are in work's code and the stub's cost is fixed.
- Decided: the baseline is 637 (371 bash processes, 266 external commands, 2026-12-11), recorded in the test header; the limit is 318.
- Decided: the clock is read in the shell: lib.sh reads `date +%s` once and adds `$SECONDS` (`sprintbias_now`), and the journal's UTC timestamp comes from integer date arithmetic (`_sprintbias_iso_utc`, checked against `date -u` across leap days and year ends), because `date` was the most-started command. Log file names keep `date` for local time.
- Decided: each hot reader gets a variable form beside its printing form (`sprintbias_meta_get`, `sprintbias_cfg_get`, `sprintbias_tests_get`, `_sprintbias_tier`, `_sprintbias_policy_doc_v`, `_sprintbias_ct`), so the many other callers keep working unchanged and hot callers skip the subshell.
- Decided: `sprintbias_run_mark` now sets `_sb_mark` instead of printing, and `_sprintbias_groups_file` sets `_sb_gfile`; `_sprintbias_mark_since` and `_sprintbias_instructions_file` were deleted, because their last shipped caller went (test-lib-unused.sh); lib-pty.sh and test-work-landing.sh call the new forms. Marks drop mktemp for `$$` and three `$RANDOM` draws, which bash reseeds in each subshell.
- Decided: the timeout and result-watch flag files keep `mktemp -u` (dropping only the `rm`), because a name built from the mark would be guessable in a shared /tmp.

### Edges found
- Bash 3.2 heredoc: `$'\n'` inside a heredoc body stays literal, so `sprintbias_tests_entries` split on a variable holding the newline (caught by test-proof.sh).
- Signals: test-work-landing.sh's Ctrl-C cases fail when the script runs as a `&` job (SIGINT ignored) and pass in the foreground, as ## Known edges says.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/tests/test-work-forks.sh
- docs/tests/lib-pty.sh
- docs/tests/test-work-landing.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-work-forks.sh · pass

## Test log
- `bash docs/tests/test-proof.sh` — "line names the built commands" failed: got `--fast$'\n'; bash …` (the heredoc kept `$'\n'` literal); fixed with a newline variable, 427/427.
- `test-work-landing.sh` run as a `&` job — 10 Ctrl-C checks failed (exit 0, no "Interrupted"); the foreground run passed 237/237.


**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed
