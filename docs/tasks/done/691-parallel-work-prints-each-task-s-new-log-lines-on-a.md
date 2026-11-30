# Task 691: Parallel work prints each task's new log lines, in plain words, on a pulse

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-live-progress.sh
**Refined**: 2
**Reworked**: 0

## Problem

A person watching `./sprint.sh work --jobs N` gets a line per running task
every 30 seconds: the latest raw shell command, cut off (`Bash cd /repo; sed -n
2160,2260p ...`), often the same line six times in a row. It says neither what
the task did nor what it is doing. The worker already writes its actual work to
its stream log, and the sequential path already narrates that stream for Claude
and Grok; the parallel path ignores both and guesses from the log's tail.

## Done when (automated)

- [ ] On each pulse, parallel work reads each running task's stream log from where the last pulse stopped, up to its last complete line, runs those lines through `sprintbias_stream_filter`, and prints what it gives: each line prefixed `#ID`, under one `· 2m01s` header (run elapsed), at most the last 3 per task, each cut to 100 columns. A pulse lists only the tasks with new lines, and prints only when at least one task has something to show. `bash docs/tests/test-live-progress.sh`
- [ ] Each pulse prints whole lines; a half-written last line waits for the next pulse. A log that shrank (rewritten by a retry) is read again from the start. `bash docs/tests/test-live-progress.sh` checks both.
- [ ] `sprintbias_stream_filter` speaks plain words, the same on the sequential and parallel paths and for a Claude stream-json and a Grok `streaming-messages-json` stream: the agent's own text collapsed to one line, `edited <basename>` for an edit or write, `ran: <description>` for a shell command that carries a description. Those three kinds of line are the whole output; reads, searches and undescribed commands stay in the stream log. `bash docs/tests/test-live-progress.sh` checks one case of each, on both streams.
- [ ] A task quiet for 5 minutes gets one line `#ID working (quiet 5m)`, and another every 5 minutes after, so a long test run reads as alive. A task entering its landing steps prints `#ID landing` once. `bash docs/tests/test-live-progress.sh`
- [ ] The pulse defaults to 60s (`SPRINTBIAS_PROGRESS_SECS`, 0 turns it off), and `help/work.md` describes the new lines. `bash docs/tests/test-live-progress.sh`; `./sprint.sh validate --docs`
- [ ] The `▸ Provider:` banner prints once per parallel run, above `▸ Running up to`, still ending with `· model: <id>`. `bash docs/tests/test-live-progress.sh`
- [ ] `sprintbias_stream_last_step` is gone, and the stream log stays the one file per task. `bash docs/tests/test-live-progress.sh`

## Signoff (human)

- [ ] Watch a `work --jobs 2` run: each pulse reads at a glance and shows what each task actually did.

## Notes

Decided: the pulse reads the stream log the worker already writes, from a saved byte offset, through the narrator the sequential path already uses. Writing a second plain log was weighed and dropped: it adds a writer (live in the provider's stream path, where Grok has no wrapper) or a second copy that can drift, plus a cleanup rule. This way each file keeps one writer, nothing is added to the AI path, and Claude and Grok read the same.

Decided: plain words keep what a person would call work (the agent's words, edits, described commands). Claude's Bash tool carries a plain-words `description`; a command without one stays in the stream log. This changes the sequential path's `-> Bash ...` lines too, on purpose: one narrator, one voice.

Decided: Grok is in scope. Its `streaming-messages-json` carries the same `assistant`/`result` events as Claude's stream-json (provider-reality.md KU-31), and the sequential path's filter already reads it. Record the parallel result there.

Decided: the parent's single banner passes the work model args, so it still ends with `· model: <id>`, because a person checks the model pin there before a long run.

The pulse keeps one byte offset per task, advanced only past the last newline it read. Without python3, `sprintbias_stream_filter` falls back to `cat`; the pulse then prints only the quiet and landing lines.

`tell()` in `docs/sprintbias/cli/claude.sh` narrates other buffered commands on a terminal and is out of scope.

The banner comes from `sprintbias_announce_provider` in lib.sh, which guards once per process; each parallel job is a subshell that has not announced yet. Announcing in the parent before launch (the guard variable is inherited) fixes it.

Task 686 (next/) may run several small tasks in one worker session; its lines then carry the ID of the session's first task.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/tests/test-live-progress.sh
docs/guides/provider-reality.md
docs/sprintbias/help/work.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/tests/test-live-progress.sh, docs/sprintbias/help/work.md, docs/guides/provider-reality.md, CHANGELOG.md

## Test log

- 2026-11-28 · flaky: bash docs/tests/test-live-progress.sh · 1 of 2 runs failed (last exit 1), then passed · filed docs/bugs/12-flaky-test-bash-docs-tests-test-live-progress-sh-6.md

## Completed

**Summary**: Parallel work now prints, on each 60-second pulse, the plain-words lines each task's log gained since the last pulse, through the same narrator the single-task path uses, for Claude and Grok alike.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-live-progress.sh
docs/sprintbias/help/work.md
docs/guides/provider-reality.md
CHANGELOG.md

### Decided
- Decided: the quiet line comes after five pulses (5 minutes at the 60s default), derived from SPRINTBIAS_PROGRESS_SECS instead of a new setting, because one knob is enough and it lets the test run fast.
- Decided: lines from non-JSON output in a log (a CLI error, a profile warning) still show as `! ...`, because an error is work a person needs to see.
- Decided: a session's closing `== success: N turns, ...` line shows on the pulse too; it is the one plain summary of the session.
- Decided: a batch of small tasks sharing one session speaks under its first task's ID, since they share one log.
- Decided: the `#ID landing` line is proven by the test's landing case (the stub completes two tasks whose 4 s proof runs under a 1 s pulse). Re-decided by the breaker: the earlier line said no test drove it, which no longer held.

- Decided: the pulse cuts each line to 100 characters in Python (`_pulse_cut`), not with a bash substring, because bash counts bytes under a C locale and split an em dash mid-character; Python counts characters in any locale. Breaker fix.
- Decided: `sprintbias_stream_filter` skips an event whose fields have an unexpected type and keeps reading, because one odd event used to crash it, drop every later line and print a traceback on the pulse. Breaker fix.
- Decided: the parallel test's stub pauses 12 s per session, because at 8 s the 5 s quiet mark could miss its window when the 3 s poll ran late under load (1 of 2 proof runs failed); fixed in place, no bug filed.

### Assumptions
- Grok's `search_replace`/`write` events carry the file under `path` or `file_path`, and its `bash` tool carries a `description`; checked against hand-written events only, not a live Grok run.

### Edges found
- Malformed: an event with a field of an odd type (`message` a string, `text` null, `input` a string, a string cost) crashed the filter, dropped every later line on the sequential and parallel paths, and printed a Python traceback on the pulse. Fixed in `docs/sprintbias/lib.sh`.
- Malformed: a shell step whose description is only spaces printed a bare `ran:`. Fixed in `docs/sprintbias/lib.sh`.
- Round trips (locale): under `LC_ALL=C` the 100-column cut split a multibyte character and printed invalid UTF-8. Fixed with `_pulse_cut` in `docs/sprintbias/scripts/work.sh`.
- Again and after: if `_pulse_read` ever failed to write its offset file, the next task picked up the previous task's offset from the shared file. The pulse now removes that file before each read. Fixed in `docs/sprintbias/scripts/work.sh`.

### Rules checked
- Prove each Done when case with a test that runs without a person: pass (docs/tests/test-live-progress.sh:96-150, landing case included)
- Tests set up their own data, folders and stubs: pass (docs/tests/test-live-progress.sh:27-46, temp board and stub CLI)
- Write a new test from a real failure: pass (breaker cases named in docs/tests/test-live-progress.sh, "Breaker (#691)")
- Record each call as a Decided: line: fail, fixed (landing Decided line was stale; replaced in this file)
- Keep each source of truth in step: pass (docs/sprintbias/help/work.md describes the pulse lines; validate --docs clean)
- Helper steps never crash the main flow: fail, fixed (docs/sprintbias/lib.sh sprintbias_stream_filter, per-event guard)

**Breaker**: 9 cases tried · 4 fixed · 0 filed. Tried: odd-typed fields in assistant/text/input/result events, blank description, multibyte cut under LC_ALL=C and UTF-8, stale shared offset file, missing log, shrunk log, PROGRESS_SECS=0. Neighbors green: test-work-parallel, test-dep-work, test-run-journal, test-work-landing. The Test log's flaky entry names docs/bugs/12-…, which no longer exists; the 12 s stub pause fixed it in place. · $1.05

**Proof**: 2026-11-28 · bash docs/tests/test-live-progress.sh · pass
