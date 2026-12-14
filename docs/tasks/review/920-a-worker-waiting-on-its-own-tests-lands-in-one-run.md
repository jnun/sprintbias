# Task 920: A worker waiting on its own tests lands in one run

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: none
**Dependents**: 919, 918
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-resume.sh, bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person running `./sprint.sh work plan <N>` on a project with slow test suites waits hours for tasks that were nearly finished. The worker starts its tests in the background and ends its turn to wait. In a headless run, ending the turn ends the session, so `sprintbias_run_bounded` stops the test run and `_work_task` resumes once with `_NUDGE`. The resumed session has no test result, starts the slow suite again and often ends the same way. One six-task plan took about 10 hours, 7 of them repeat sessions, and its cost line read "0 reruns". A run should keep the work a session started, wait for it, and hand its result to the resume.

## Done when (automated)

- [x] The worker's test-loop rule (`sprintbias_proof_rule harness` in `lib.sh`, with `test.md` ## Test loop holding the judgment) tells the worker to wait for every command it starts before it ends: run it in the foreground, or poll a background run in the same turn until it exits. The rule says that ending the turn ends the session and stops every job the session started. `_NUDGE` in `work.sh` carries the same rule. `bash docs/tests/test-policy.sh` checks both texts.
- [x] A session that ends with no JSON result while a job it started is still running is a wait, not an end. The run leaves the job running until it exits, within `SPRINTBIAS_WORK_TIMEOUT`, and then resumes the session with the job's exit code and the tail of its output. In `bash docs/tests/test-work-resume.sh`, a stub worker backgrounds a stub test longer than its turn and ends with no result. The test passes, the resume receives the exit code and the output tail, and the task lands in review/ with its Proof line in that one run.
- [x] Every other session end stops the session's background jobs as it does today: a clean result, a crash, a `WORK_TIMEOUT`, Ctrl-C, or no result with nothing left running. `bash docs/tests/test-work-resume.sh` checks that no stub job outlives a run in each of those cases.
- [x] A waiting session gets up to 3 resumes (`proof_waiting`), counted apart from the one `result_missing` resume. Each wait writes a `proof_waiting` journal event (`sprintbias_journal`, documented with the other events in `lib.sh`) naming the task, the job's exit code and the seconds it waited. A fourth wait holds the task in doing/, stamped incomplete with a reason that names the waits. `bash docs/tests/test-work-resume.sh`
- [x] The existing resume cases in `bash docs/tests/test-work-resume.sh` still pass unchanged; the wait cases join that script, not a new one.

## Signoff (human)

## Notes

Evidence from the run journals (`docs/tmp/run-work-*-pipeline<pid>-*.jsonl`) on a Claude Code headless plan run with fast mode on:

| Task | Sessions | Outcome |
|---|---|---|
| A | 1 (26 min), tests in the foreground | landed |
| B | run 1: 1 h 51 m no result → resume 11 m no result; run 2: 1 h 37 m → resume 25 m | landed on session 4 |
| C | run 1: 4 h 19 m no result → resume 34 m no result; run 2: 18 m → resume 16 m | landed on session 4 |

- The worker's last lines read like "I'm waiting for the proof run to finish", and the CLI reported `"subtype": "success"` with no JSON result. There was no network or API fault: `"is_error": false` throughout, and every `rate_limit_event` was `"allowed"`.
- Where the jobs die: `sprintbias_run_bounded` (`lib.sh`) ends with `sprintbias_kill_marked "$mark"`, and the pool loop in `work.sh` sweeps `MARKS[$i]` after the session ("Whatever the worker started in the background stops with it."). The wait check runs before both sweeps.
- A live marked process is the signal for a wait. The session's closing words are for the log only; the run decides by process state, because process state is deterministic.
- Decided: the worker leaves `./sprint.sh proof` to the harness in a run, because the harness already runs **Tests** as the proof at landing (`_proof_step`). The prompt keeps today's guidance to run targeted checks while building.
- Decided: the wait cases go in `test-work-resume.sh`, because a new script adds startup cost to every suite run.
- Decided: the cost line's rerun count is left as it is, because it is a report, not the failure; the `proof_waiting` journal event records every wait.
- Decided: the wait limit is 3, a fixed rule, because one resume is too few when the suite alone outlasts a turn, and no setting is needed until a project asks for one.
- Assumption: tasks D and E in that run reached review/ with no Proof line because they had **Tests**: none, which lands "in review, unproven" by design (`_land_completed`). If the worker finds a task with **Tests** set reaching review/ unproven, it fixes that here.
- Decided: the wait check runs before each of the three sweeps that stop a session's jobs: the result watch in `sprintbias_run_bounded` (`SPRINTBIAS_END_AT_RESULT`, KK-19d), the sweep at the end of `sprintbias_run_bounded`, and the pool loop's `MARKS[$i]` sweep in `work.sh`. When the session's log has no JSON verdict and a marked process other than the CLI's own still runs, the run stops the CLI process alone and polls the mark until those processes exit, because a tree kill of the CLI reaches the job too.
- Decided: `tool-shell.sh` records each tool command's exit code in the run's record (it runs the command as its child, then writes the code), because the run does not own a job the worker started and cannot `wait` for it. The output tail comes from the job's stdout file, found when the wait starts (`/proc/PID/fd/1` on Linux, `lsof -p PID` on macOS). A job whose code or output the run cannot read still resumes; the resume names the command and says which part was unreadable.
- Decided: the resume for a wait is its own prompt beside `_NUDGE`, naming the command, its exit code and its output tail, because the worker needs the result, not a reminder to finish.
- Decided: the wait applies to the batch path too, because `_work_batch` runs through the same `sprintbias_run_bounded`.
- Workaround until this lands: run `./sprint.sh plan check <N>` after a run, and run `./sprint.sh work <id>` for each task it lists as "in review, unproven".

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/sprintbias/guides/test.md
docs/sprintbias/guides/doc-style.md
docs/tests/lib-work-resume.sh
docs/tests/test-work-resume.sh
docs/tests/test-policy.sh
docs/guides/provider-reality.md
docs/sprintbias/scripts/tool-shell.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/wait-lib.sh, docs/sprintbias/scripts/tool-shell.sh, docs/guides/provider-reality.md, docs/tests/test-work-resume.sh, docs/tests/lib-work-resume.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/cli/claude.sh, docs/tests/test-work-landing.sh

**Sources:** `docs/guides/provider-reality.md` (KK-19c run mark and tool-shell group record, KK-19d end at the first result), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (a `lib.sh` prompt fragment carries the output contract and a `sprintbias_policy` line; its judgment lives once in the phase guide)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the test-loop rule, `test.md` ## Test loop and the resume prompts; `CONTRIBUTING.md` → ## Making a change step 3, for the prompt fragment and its `test-policy.sh` check.
**Terms:**
- None. The project map lists no glossary.
**Conflicts:**
- KK-19d in `provider-reality.md` says a worker session ends at its first success result and its tree is stopped through the run mark; that result watch is a third sweep the Notes leave out → the wait check runs before all three sweeps, and KK-19c and KK-19d are updated in this task.
- Done when asks for the job's exit code, but the run does not own the job: `tool-shell.sh` execs the command, so nothing keeps its code → `tool-shell.sh` records it (Notes).
- `test.md` ## Test loop already allows "start it in the background and check its output in a short loop", which reads as permission to end the turn → it says to poll in the same turn until the job exits, and that ending the turn ends the session.
- The header of `test-work-resume.sh` routes cleanup and landing cases to `test-work-landing*.sh` → the plan's rule puts the wait cases in `test-work-resume.sh`; its header names them.
- Done when names `test.md` ## Test loop as the home of the wait judgment, but `test.md` is a governing policy doc that only a person changes → the rule ships in `sprintbias_wait_rule` (`lib.sh`), carried by the harness proof rule and both resume prompts; the `test.md` wording goes under ### Doc follow-ups.
- `test-policy.sh` caps `lib.sh` at 6000 lines and `work.sh` at 2750 ("delete or move code out") → the wait helpers live in a new `scripts/wait-lib.sh`, which `sprintbias_run_bounded` sources only when a caller asks for the wait, and the wait loop in `work-lib.sh`.

## Questions

**Status: READY**

### Already complete
- `test.md` ## Test loop has a line on waiting for a long command inside the session, but it allows a background run without saying the turn must stay open until it exits.
- `sprintbias_proof_rule harness` (`lib.sh`) already says the harness runs **Tests** as the proof at landing (Notes, first Decided).
- `sprintbias_kill_marked`, the run mark and the `tool-shell.sh` group record already find a worker's background jobs (KK-19c); the wait reuses them to see what still runs.
- Nothing waits for a live marked job, records a job's exit code, writes a `proof_waiting` event or counts waits: `_work_task` resumes once with `_NUDGE`, and every sweep stops the jobs.

### Remaining work
- Test-loop rule in `sprintbias_proof_rule harness`, `test.md` ## Test loop and `_NUDGE`: wait for every command started, and turn end stops every job; `test-policy.sh` checks both texts.
- `tool-shell.sh` records each tool command's exit code in the run's record; the run reads the job's output tail from its stdout file.
- The wait check before the result watch, the `sprintbias_run_bounded` end sweep and the pool sweep: stop the CLI alone, poll the mark within `SPRINTBIAS_WORK_TIMEOUT`, then resume with the command, exit code and output tail.
- `_work_task`: up to 3 `proof_waiting` resumes apart from the one `result_missing` resume; a fourth wait holds the task in doing/ stamped incomplete, naming the waits; the event is documented with the others in `lib.sh`.
- `test-work-resume.sh`: the wait case lands in one run; no stub job outlives a clean result, crash, `WORK_TIMEOUT`, Ctrl-C or a no-result end with nothing running; the limit case; existing cases unchanged.
- Update KK-19c and KK-19d in `provider-reality.md`, and add a `### Fixed` line to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-policy.sh`: "lib.sh is 6089 lines, over its cap of 6000", "work.sh is 2807 lines, over its cap of 2750", "lib.sh comment blocks are 1-3 line contracts (…lib.sh:377 5)". Fixed by moving the wait helpers to `scripts/wait-lib.sh` (sourced on demand) and the wait loop to `work-lib.sh`, and folding the `sprintbias_run_bounded` header to 3 lines.
- Mutation check: with the wait turned off in `sprintbias_run_bounded`, `bash docs/tests/test-work-resume.sh` fails 20 wait cases (the task stays in doing/, the resume is the nudge, no `proof_waiting`); restored, it passes.

## Completed

**Summary**: A `work` session that ends its turn while a tool command it started still runs now leaves the command running until it exits (within WORK_TIMEOUT) and resumes with its command, exit code and output tail, up to 3 times, so the task lands in one run.

- `tool-shell.sh` runs the tool command as its child and records `>GROUP COMMAND` at start and `!GROUP EXIT` at end in the run's group record.
- `scripts/wait-lib.sh` (sourced by `sprintbias_run_bounded` when `SPRINTBIAS_WAIT_JOBS` is set): `_sprintbias_open_jobs` (recorded tool shells still alive with no exit line), `_sprintbias_job_out` (stdout file via `/proc` or `lsof`), `_sprintbias_has_verdict`, `_sprintbias_stop_cli` (the CLI tree minus the job groups) and `_sprintbias_job_wait` (poll to exit or deadline, write the result file).
- `sprintbias_run_bounded`: the result watch stops the CLI alone on a wait; after the CLI ends, the wait runs before the end sweep; a wait past WORK_TIMEOUT returns 124 and the sweep stops the job.
- `work`: `_run_task` and the batch session ask for the wait; `_work_sessions` (work-lib.sh) resumes with `_wait_prompt` up to `_WAIT_LIMIT`=3, apart from the one `_NUDGE` resume, journals `proof_waiting` (task, exit, seconds, wait); a fourth wait returns, and the router stamps it incomplete naming the waits (the reason keeps "no JSON result", so the next run resumes it). `_NUDGE` and `sprintbias_proof_rule harness` carry `sprintbias_wait_rule`.
- Tests run: `bash docs/tests/test-work-resume.sh` (134 passed), `bash docs/tests/test-policy.sh` (345 passed); neighbors for the changed `tool-shell.sh` and result watch: `bash docs/tests/test-work-landing-tools.sh` (48 passed), `bash docs/tests/test-work-landing.sh` (68 passed), `bash docs/tests/test-work-parallel.sh` (156 passed); `bash docs/tests/test-commands.sh` clean. A scratch batch run (two small tasks in one session) waited once and landed both.
- New tests guard: Test 10 of `test-work-resume.sh` — a worker backgrounds its slow test and ends its turn (the 10-hour plan run); a CLI that stays up after its result; done, crash, WORK_TIMEOUT, Ctrl-C and nothing-running ends leave no job; one wait then the nudge; the fourth wait held, then resumed by the next run. `test-policy.sh` — the wait rule in the harness rule and in `_NUDGE`, absent from the crew/emit rule.

### Decided
- Decided: the wait follows tool commands whose tool shell still runs and has written no exit code, not every live process in a recorded group, because a finished command's stray (a dev server left behind) is not a result the worker waits on, and waiting on it would hold the slot until WORK_TIMEOUT.
- Decided: a wait applies only to a clean end (exit 0, or the result watch) with no JSON verdict in the log, because a crash, a timeout or Ctrl-C keeps today's sweep (Done when 3).
- Decided: the pool's `MARKS[$i]` sweep needs no change, because the wait and its resumes run inside the job (`_work_task` in the pool's subshell) before the job exits and the pool sweeps.
- Decided: a session whose ## Completed has every Done when item ticked goes to the Proof step even after a wait, because its write-up is whole and the harness proof decides (the existing rule for a missing result).
- Decided: tool-shell.sh runs the command as a foreground child, not under its own signal forwarding, because a background child in a non-interactive shell loses stdin and SIGINT; a group kill (the run's sweep, Claude Code's tool stop) still reaches both.
- Decided: the poll interval is a fixed 1 s, because it costs one `ps` per open command and needs no setting.
- Decided: a batch session's wait hands its result to each unfinished member's resume (counted as that member's first wait), because the members share the session that started the command.
- Decided: the wait rule ships as `sprintbias_wait_rule` in `lib.sh`, one text for the harness rule, `_NUDGE` and the wait resume, because one rule said once cannot drift between prompts.
- Decided: test.md stays as written; its change is a Doc follow-up, because only a person changes a policy rule.
- Consequence: the run journal gains a `proof_waiting` event (task, exit, seconds, wait), was none, because each wait must be visible in the run's record and its cost line counts sessions, not waits.

### Assumptions
- Claude Code keeps a backgrounded tool command running after its `-p` session ends, and its stdout is a file (its background output file) or a redirect in the command; when it is a pipe, the resume says the output was unreadable. Proved only live (## Signoff).

### Edges found
- Stays up: a CLI that keeps running after its success result is stopped alone by the result watch; the job runs on.
- Time limit: a job that outlives WORK_TIMEOUT stops at the limit and the task reads timed out.
- Again and after: a task held after its fourth wait resumes on the next run (its reason keeps "no JSON result") and lands.
- Neighbors: a tool command that backgrounds a leftover and exits writes its exit line, so it is no wait and the sweep stops the leftover (test-work-landing-tools.sh still passes).
- Batch: a batch session's wait reaches both members' resumes.

### Doc follow-ups
- `docs/sprintbias/guides/test.md` ## Test loop — the line "Wait on a long command inside the session: run it in the foreground with a long enough timeout, or start it in the background and check its output in a short loop." reads as permission to end the turn while a background run continues. Suggested: "Wait on every command you start before the session ends: run it in the foreground with a long enough timeout, or start it in the background and poll its output in the same turn until it exits. In a harness run, ending the turn ends the session and stops every job it started." (`test-policy.sh` pins the current sentence and needs the same change.)

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/wait-lib.sh
- docs/sprintbias/scripts/tool-shell.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/guides/provider-reality.md
- docs/tests/test-work-resume.sh
- docs/tests/lib-work-resume.sh
- docs/tests/test-policy.sh
- CHANGELOG.md

**Proof**: 2026-12-13 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-policy.sh · pass
