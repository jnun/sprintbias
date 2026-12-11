# Task 883: The suite reaches every script under a minute and the whole run under four minutes on a quiet machine

**Feature**: none
**Created**: 2026-12-11
**Plan**: 64
**From plan**: 64
**Depends on**: 882
**Dependents**: 884
**Parent**: 882
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task 882 cut the framework's process starts: one python3 start per session result, one shared process list per sweep, and one python3 start per pulse. On 2026-12-11 the full suite then ran green in 276 s (608 s user, 979 s system, down from 710 s and 1061 s), but it ran beside mds_stores at about 108% CPU and a VM at about 102%. Three scripts were still at or over 60 s: test-polish-routing 80, test-chat 65 and test-work-plan-close-stop 60. Polish, plan close and release still wait on the suite.

## Done when (automated)

- [ ] (carried to #884) Every test-*.sh in docs/tests/ finishes in under 60 s in a full `bash docs/tests/run-all.sh` at the default job count; `awk '$1 >= 60' docs/tmp/run-all-times` then prints nothing.
- [ ] (carried to #884) The full suite finishes green in under 4 minutes wall at the default job count; `bash docs/tests/run-all.sh`.
- [x] A process sweep runs one `ps`: `bash docs/tests/test-work-parallel.sh` under the counting shims from ## Notes logs under 300 ps starts, against 509 after #882.
- [x] The runner and the touched scripts stay green; `bash docs/tests/test-run-all.sh`, `bash docs/tests/test-polish-routing.sh`, `bash docs/tests/test-chat.sh`, `bash docs/tests/test-work-plan-close-stop.sh`, `bash docs/tests/test-work-landing.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- Carried over word for word from #882's ## Done when. #882 met the python3 half of the last item: in one test-work-parallel run, python3 starts went from 582 to 180, and test-session-result.sh proves one start per session result.
- The ps half still stands. A sweep now reads one process list (`ps -U`, shared across marks and the tool-shell group lookup) and then the environment of the young orphans only (`ps -E -p`). macOS always has some young launchd children (mdworker and other XPC services), so the second ps still runs on most sweeps: 518 → 509 ps starts. One `ps -E -U` per sweep reads every process's environment instead: measured at 80 ms and 2 MB a call, against 16 ms for the list, and test-work-landing.sh caps those whole-list reads. Ways to try: fewer sweeps (the scheduler sweeps a job's mark right after the job's own last step swept its step mark), or a cheaper way to tell our orphans from launchd's services.
- The rest of the CPU: test-polish-routing and test-chat were the slowest scripts. Profile each one alone (`PS4='+${FUNCNAME[0]:-main}:${LINENO} ' bash -x … 2>&1 >/dev/null` piped to a line-timing script) and cut its hot loops. plan-check.sh's cost on a large board is in `sprintbias_task_index_build`, `sprintbias_run_live` (a grep over every docs/tmp/run-work-*.jsonl per doing/ task) and `_sprintbias_held_ids`.
- Counting shims: a directory on PATH holding `python3` and `ps` scripts. Each logs one line, then `exec`s the real binary by absolute path.
- Decided: the timing outcomes are read from a run on a quiet machine (load under the CPU count, no Spotlight indexing), because #881's over-budget scripts ran 30 to 40 s alone.
- Decided: the python3 half of #882's last outcome is met (582 → 180 starts, `bash docs/tests/test-session-result.sh`), so this task carries only the ps half, because a met outcome kept open holds the task.
- Decided: the ps outcome reads "under 300 starts" in test-work-parallel, because most sweeps still start two ps (509 after #882), and one per sweep roughly halves that; fewer sweeps or a cheaper orphan check both count.
- Decided: speed a slow test by cutting its own waits and repeated fixtures before moving it on run-all's heavy list, because a heavy-list move only hides the cost from the wall clock.
- test-polish-routing's hung case waits on `sleep 27.1828` and its `slow` stub on `sleep 6`; test-chat's hang case polls up to 60 s for `in-12`. Start there.

## References

docs/tasks/review/882-the-suite-s-cpu-drops-a-third-so-every-script-stay.md
docs/tests/run-all.sh
docs/guides/running-tests.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/guides/test.md
docs/tests/test-polish-routing.sh
docs/tests/test-chat.sh
docs/tests/test-work-plan-close-stop.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/tests/test-polish-routing.sh, docs/tests/test-polish-lanes.sh, docs/tests/test-work-plan-close-stop.sh, docs/tests/test-work-plan-set.sh, docs/tests/test-ai-stub.sh, docs/guides/provider-reality.md, new tasks via ./sprint.sh newtask
**Uses:** docs/sprintbias/cli/claude.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/chat.sh, docs/tests/test-work-parallel.sh, docs/tests/test-work-landing.sh
**Sources:** `docs/guides/running-tests.md` (test ladder and the full-suite run), `docs/project.md` (## Known edges: timing and load, platform ps -E)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (few fast targeted tests, the full suite once per plan close)
**Terms:**
- None.
**Conflicts:**
- `docs/project.md` ## Known edges says test-work-landing.sh runs near its 100 s bound; #882 measured it at about 17 s alone → the work proceeds on the measured time and names the refresh under ### Doc follow-ups (task #880 brings project.md in step).

## Questions

**Status: READY**

### Already complete
- #882 (review/, proof line): one python3 start per session result (`emit()` in result_pick.py, saved `.read-*` beside each log), one python3 per pulse (`sprintbias_stream_filter`), one shared process list per sweep (`_sprintbias_procs` in lib.sh), `count_field` without subshells in plan-check.sh. Suite green at 276 s on a loaded machine.
- docs/tmp/run-all-times from that run: test-polish-routing 80, test-chat 65, test-work-plan-close-stop 60; every other script under 60 (next highest test-proof-route 57, test-work-cost-plan 56).

### Remaining work
- Profile and cut test-polish-routing.sh, test-chat.sh and test-work-plan-close-stop.sh (and any script near 60 s) until each runs under 60 s in a full run.
- Make a sweep start one ps (`_sprintbias_young_procs`/`ps -E -p` in lib.sh, or fewer sweeps in work.sh's scheduler) so test-work-parallel logs under 300 ps starts.
- Run the full suite on a quiet machine and confirm under 4 minutes wall with no line in run-all-times at 60 or over.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A process sweep now reads environments only for its own young orphans (509 → 267 ps starts in test-work-parallel), polish checks for a free lane slot every 0.2 s, and the two slowest test scripts are split with their fixed waits replaced by handshakes; the two timing outcomes go to #884 because no quiet machine was available.

Tests run: `bash docs/tests/test-run-all.sh` (20 passed), `test-polish-routing.sh` (141), `test-polish-lanes.sh` (98), `test-chat.sh` (165), `test-work-plan-close-stop.sh` (10), `test-work-plan-set.sh` (15), `test-work-landing.sh` (29), `test-work-landing-tools.sh` (48), `test-work-pipeline-lock.sh` (19), `test-pty.sh` (29), `test-policy.sh` (302), `test-ai-stub.sh` (55), and the full `bash docs/tests/run-all.sh` green twice (125 of 125 scripts the second time). test-work-parallel under the counting shims: 156 passed, 267 ps starts (251 sweep lists, the rest kill-tree checks), against 509.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/tests/test-polish-routing.sh
- docs/tests/test-polish-lanes.sh
- docs/tests/test-work-plan-close-stop.sh
- docs/tests/test-work-plan-set.sh
- docs/tests/test-ai-stub.sh
- docs/guides/provider-reality.md

### Decided
- Decided: a sweep leaves out young orphans that lead their own process group and run from /System/ or /usr/libexec/ (launchd's services) or are caffeinate, and `sprintbias_run_lock` starts its caffeinate as its own group leader (`set -m` in its subshell), because the shims showed every second ps in test-work-parallel read the environment of the run locks' caffeinates (1531 of 1534 pids), and a leftover that leads its own session (the STUB_BG-session and setsid tool-shell cases) runs from elsewhere and is still read.
- Decided: polish's lane slot poll sleeps 0.2 s, was 1 s, because the loop runs only builtin `kill -0` checks and each lane at `--jobs 1` waited up to a second for nothing.
- Decided: test-polish-routing's Test 15 runs its overlap case on a file handshake (SYNC) in place of 2 s naps, and Test 7b polls for its hung processes in place of a fixed `sleep 1`, because a handshake holds under any load and ends at once.
- Decided: test-polish-routing.sh splits into it and test-polish-lanes.sh (Tests 12–15), and test-work-plan-close-stop.sh into it and test-work-plan-set.sh (#845), because each was CPU-bound with no single hot spot, a full run stretched each 3× its alone time, and the halves run in parallel. Every check kept its words (239 and 25 checks).
- Decided: the two timing outcomes move to #884 word for word, because every full run here ran beside a VM at 100–240% CPU and Spotlight at up to 110% (the task's quiet-machine rule), and a loaded run reads nothing about the suite.

### Edges found
- platform: launchd's XPC services (mdworker_shared and others) are young orphans in every sweep on macOS; they lead their own group and run from /System/.
- harness: a test launched with `( … ) &` starts with SIGINT ignored, so test-work-landing's Ctrl-C case fails the same way with or without this change; run-all.sh restores SIGINT, and the case passes there and alone.

### Doc follow-ups
- `docs/project.md` — ## Known edges says test-work-landing.sh runs near its 100 s bound; it ran in about 17 s alone (#882) and green in both full runs here. Task #880 brings project.md in step.

**Proof**: 2026-12-11 · bash docs/tests/test-run-all.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed
