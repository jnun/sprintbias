# Task 776: A worker's session ends the moment it reports its result

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

In plan 46's run, #693's worker reported success at 3 minutes. `work` saw it finish at 12 minutes. A task that needed the same test file waited the whole time. Every minute a finished session stays open delays the tasks behind it.

## Done when (automated)

- [x] `work` treats a worker session as finished once its stream carries a successful result event. Within a few seconds the session and everything it started are stopped, and the task routes and lands as it does today. Its slot then goes to the next task. A new case in `bash docs/tests/test-work-parallel.sh` proves it: a stub worker prints its result and then sleeps for 60 s. The task lands in review/, a second queued task starts in the freed slot well before the sleep ends, and `pgrep` finds no stub left running.
- [x] A session that reports a result and keeps running holds neither its slot nor its **Touching** files. In the same case, a task that shares a Touching file with the stub's task starts right after it lands. `bash docs/tests/test-work-parallel.sh`
- [x] An error result (`is_error`, or an `error_*` subtype) keeps today's path: the profile's retry or resume still runs, and the outcome still reads `max_turns`, `budget` or `error`. `bash docs/tests/test-run-interpret.sh` and `bash docs/tests/test-work-landing.sh` stay green.
- [x] A session that never prints a result still ends as it does today: at its own exit, at the silence watchdog, or at WORK_TIMEOUT. `bash docs/tests/test-work-parallel.sh` (case 7b) stays green.

## Signoff (human)

- On a live `./sprint.sh work --jobs 2` run under Claude Code, watch a task whose worker finishes early. Its `▸ Finished` line follows the worker's final message within seconds, not minutes.

## Notes

- Decided: "reported its result" means the session's first `"type":"result"` event with a success subtype, because both providers end their stream with that event (`docs/guides/provider-reality.md` KK-19b, #382). The pick reads it the same way (`_SPRINTBIAS_RESULT_PICK_PY`).
- Decided: an error result does not end the session early, because the Claude profile retries or resumes after an error attempt, and cutting it short would break that path.
- Decided: once the result arrives, the session gets a short grace (`SPRINTBIAS_KILL_GRACE`), and then its whole tree is stopped through its run mark (`sprintbias_kill_marked`). This is the same stop every other end of a run uses, so background shells the worker left behind stop with it.
- Decided: the check stays provider-neutral. It works on any stream the run's log receives, so the stub CLI in the tests, Claude and Grok all take the same path. The implementer chooses where it lives: a watcher on the log in `sprintbias_run_bounded` or `_run_task`, or the attempt watchdog in each profile.
- Likely cause of the 3→12 min gap: the CLI process stays alive after its result, for example waiting on a background shell or a hook. Today the pool sees a session end only when its pid exits (`kill -0` in the poll loop).

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/sprintbias/cli/claude.sh
docs/sprintbias/cli/grok.sh
docs/tests/lib-work-stub.sh
docs/guides/provider-reality.md

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/test-work-parallel.sh, docs/tests/lib-work-stub.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/sprintbias/cli/default.sh, docs/sprintbias/scripts/tool-shell.sh, docs/tests/test-run-interpret.sh, docs/tests/test-work-landing.sh

**Sources:** `CONTRIBUTING.md` (change steps; provider behavior goes in provider-reality), `docs/guides/provider-reality.md` (stream-json result event per provider, KK-19b/KK-19d), `docs/guides/running-tests.md` (unit-script contract)
**Standards:** `docs/sprintbias/guides/build.md` → ## Session result (the result a session ends with); `CONTRIBUTING.md` → Making a change, step 3 (provider behavior → provider-reality.md)
**Terms:**
- None.
**Conflicts:**
- provider-reality KK-19d says `WORK_TIMEOUT` is the outer bound on a session, and it never mentions ending at the result. → Add one line or entry there for the new end-of-session rule. It stays in step in this task.

## Questions

**Status: READY**

### Already complete
None. No matching implementation exists. What I checked:
- The pool sees a session end only when its pid exits: `kill -0 "${PIDS[$i]}"` in the poll loop in `work.sh`, then `wait`. `sprintbias_run_bounded` also waits on the pid, so a session that prints its result and lingers holds its slot and its Touching files until the process exits.
- `cli/claude.sh`'s watchdog already parses each event and spots `"type":"result"` lines in `take()`, but it uses them only to pick the result. It never stops the attempt there.
- `lib-work-stub.sh` already fakes result events, so the new case can reuse its stub with a sleep after the result.

### Remaining work
- Stop a worker session (and its tree) shortly after its first successful result event. Then route it and free its slot.
- Leave error results on the existing retry and resume path.
- Add the lingering-stub case to `test-work-parallel.sh`.
- Note the rule in `provider-reality.md` and add a `### Changed` line to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A `work` worker session now ends a grace after its first success result event, so a lingering CLI frees its slot and Touching files within seconds.

Tests run: `bash docs/tests/test-work-parallel.sh` (204 passed, new section 16; its three timing checks fail with the fix removed), `bash docs/tests/test-run-interpret.sh` (31), `bash docs/tests/test-work-landing.sh` (225), `bash docs/tests/test-live-progress.sh` (33), `bash docs/tests/test-grok-provider.sh` (68), `bash docs/tests/test-commands.sh`.

### Decided
- Decided: the watch lives in `sprintbias_run_bounded`, opted into by `SPRINTBIAS_END_AT_RESULT` (the session's log), which only `_run_task` and `_work_batch` set, because that one spot covers solo, batch, resume and both providers, and the landing steps (breaker, checks), whose function does work after its CLI ends, stay as they are.
- Decided: the watcher follows the log from its size at the session's start, so an earlier attempt's result in the same log (the resume after a missing JSON result) never ends the next session.
- Decided: a session stopped at its result returns 0, even when WORK_TIMEOUT fires in the same moment, because the result is what routes the task.
- Decided: `cli/claude.sh` and `cli/grok.sh` stay unchanged, because the provider-neutral watch on the log covers both; they left the Touching list.
- Decided: without a working python3 the watcher exits and the session ends as before, because an optional speed-up never blocks the run.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/tests/lib-work-stub.sh
- docs/tests/test-work-parallel.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-work-parallel.sh · pass
