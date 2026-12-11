# Task 683: Every work run ends with one cost line: wall time, AI-minutes, sessions, reruns and waits

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 689
**Dependents**: 684, 685, 686, 617
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-pipeline.sh, docs/tests/test-status-feedback.sh, docs/tests/test-run-journal.sh
**Refined**: 0
**Reworked**: 0

## Problem

Nobody can see what a `work` run cost without rebuilding it by hand from
`docs/tmp/run-work-*.jsonl`. Plan 45's first run took 1 h 17 min for 8 tasks,
and its audits about 26 AI-minutes, but those numbers came from a one-off
script. Without a number on every run, slowness is found only when someone
goes looking, and no change can show it made things faster.

## Done when (automated)

- [x] `./sprint.sh work` (the pipeline) ends with one cost line, right under
  its `▸ Sign-off` line, totalled over every look-again round and the polish
  pass: wall time, AI-minutes (the sum of each AI session's own seconds),
  sessions started, reruns, repair rounds, and time tasks spent waiting,
  split into shared files and dependencies, e.g.
  `▸ Cost: 1h 17m wall · 26m AI in 9 sessions · 2 reruns · 1 repair round · 4m waiting (3m shared files, 1m dependencies)`
  (`bash docs/tests/test-work-pipeline.sh`, a new case with the stub CLI
  and known session seconds, checking each number).
- [x] A queue-only exec run (`./sprint.sh work count N`) prints the same
  line after its `▸ Done:` line; `--dry-run` and emit mode start no AI
  session and print none (`bash docs/tests/test-work-pipeline.sh`).
- [x] `work` writes `task_waiting` (task, reason `files` or `deps`) when it
  first holds a task back, and the wait ends at that task's `task_started`
  or at the run's end; the land check and polish repair rounds start their
  AI session with step `repair`, and a worker resumed in the same run with
  step `resume`, so the counts come from the journal alone
  (`bash docs/tests/test-work-pipeline.sh`).
- [x] The same numbers are written once per run as one `run_cost` event
  (keys `wall_s`, `ai_s`, `sessions`, `reruns`, `repairs`, `wait_files_s`,
  `wait_deps_s`, string values as every journal value), so later runs can
  be compared (`bash docs/tests/test-work-pipeline.sh`).
- [x] `./sprint.sh status` shows the newest `run_cost` across
  `docs/tmp/run-*.jsonl` as one `Last run:` line with its date, and prints
  no such line when no journal holds one
  (`bash docs/tests/test-status-feedback.sh`).
- [x] `DOCUMENTATION.md`'s journal section lists `task_waiting` and
  `run_cost` with their keys, and `help/work.md`'s example output shows the
  cost line (`bash docs/tests/test-run-journal.sh` round-trip case,
  `./sprint.sh validate --docs`).
- [x] Edge cases, one check each in `bash docs/tests/test-work-pipeline.sh`:
  a run that starts no session prints `0m AI in 0 sessions` (empty); a
  session killed with no `session_ended` counts from its start to the run's
  end (malformed); a journal line that is not JSON is skipped and the rest
  still count (malformed); three rounds sum into one line and one
  `run_cost` (many); a second run's `run_cost` is the one status shows
  (again); an older journal with no session events reads as zero AI-minutes
  and status still runs (after).

## Signoff (human)

- [ ] After a real `./sprint.sh work` on a plan, the cost line's wall time
  matches the clock and the line reads plainly at a glance.

## Notes

- Decided: AI-minutes are summed from the `session_started` and
  `session_ended` events #689 writes to the journal, not from token counts, because time is what the person
  waits for and every provider reports it the same way.
- Decided: this task goes right after #689, because #684, #685 and #686 each
  prove their result with these numbers.
- Decided: the pipeline prints and journals the total, and each round's
  `work.sh` inside it prints none, because the person reads one run, not
  one line per round.
- Decided: one lib.sh helper reads a run's journals and returns the
  numbers; `work`, the pipeline and `status` all call it, because one reader
  keeps the line, the event and status in step.
- Decided: waiting is task-time (two tasks waiting 2 minutes each is 4m),
  because it is what a better schedule would win back; it can exceed wall
  time, and the line says "waiting", not "idle".
- Decided: reruns count `resume` sessions and repair rounds count `repair`
  sessions; the gate's own grounding resume counts as a rerun, because
  each is a second AI session on the same work.
- Decided: wall time runs from the pipeline's start to the sign-off line
  (the `START` the sign-off line already uses), because that is the time the
  person waited.
- Decided: times print as `Xh Ym` (minutes under an hour as `Ym`, under a
  minute as `Zs`), as the run's other lines print them.
- Consequence: every `work` run ends with a `▸ Cost:` line and `status`
  shows a `Last run:` line, was no cost shown anywhere, because slowness
  should be seen on every run, not found by a one-off script.
- Consequence: the run journal gains the `task_waiting` and `run_cost`
  events and the session steps `resume` and `repair`, documented in
  `DOCUMENTATION.md`'s journal section, was none (the journal had no wait or
  cost record), because later runs and #684–#686 compare these numbers.

## References

docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/lib.sh
sprint.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-work-pipeline.sh
docs/tests/test-status-feedback.sh
docs/tasks/next/689-one-run-journal-every-command-writes-in-one-shape.md

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual; its journal section from #689 gains `task_waiting` and `run_cost`), `docs/sprintbias/help/_registry` (command catalog; no new command or flag, so no catalog change), `docs/guides/running-tests.md` (unit-script contract: stub CLI, sandboxed board, Results line), `CONTRIBUTING.md` (surfaces in step: `help/work.md` example output, CHANGELOG bullet)
**Standards:** `docs/guides/running-tests.md` → unit-script contract (stub CLI, no AI); `docs/sprintbias/guides/doc-style.md` (the manual and help lines); event shape follows #689's `sprintbias_journal` (flat object, `ts` and `event` first, every value a JSON string); end-of-run line style follows the existing `▸ Sign-off` / `▸ Done:` lines in `pipeline.sh` and `work.sh`.
**Terms:**
- None. (The project map lists no glossary.)
**Conflicts:**
- The brief said "the run's journal", but the pipeline writes one journal per round (`run-work-…-pipeline$$-N.jsonl`) and #689 gives other commands their own → the pipeline sums every journal of its run and writes `run_cost` once through `sprintbias_journal`; `status` reads the newest `run_cost` in any `docs/tmp/run-*.jsonl`, so the file name does not matter.
- Waits and repair rounds have no journal record today (the shared-file wait is only an `⏸` echo in `_try_launch`, repair rounds only an `↻` echo) → this task adds `task_waiting` and the `repair`/`resume` steps (Done when 3), so the numbers come from the files.

**Touching:** docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/lib.sh, sprint.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-pipeline.sh, docs/tests/test-status-feedback.sh, docs/tests/test-run-journal.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `work.sh` keeps a run journal (`_journal`, work.sh:1522-1554) with `run`, `task_started`, `routed`, `crashed`, `stall_resumed` and `run_end`; no session, wait or cost events.
- `pipeline.sh:221` prints `▸ Sign-off — Xm Ys, N work round(s)` (wall time only) and `work.sh:2729` prints `▸ Done: … — total Xm Ys`; nothing totals AI time, sessions, reruns, repairs or waits.
- Shared-file waits are only echoed (`work.sh:2511-2514`), dependency holds only listed (`work.sh:1221-1238`), repair rounds only echoed (`work.sh:1773`, `polish-lib.sh:253`).
- `cmd_status` (`sprint.sh:367`) reads no journal.
- Session start/end events do not exist yet; #689 (next/) adds them.

### Remaining work
- One lib.sh reader that turns a run's journals into the cost numbers, with the edge cases above.
- `task_waiting` events and the `resume`/`repair` session steps in `work.sh` and `polish-lib.sh`.
- The `▸ Cost:` line and the `run_cost` event at the end of the pipeline and of a queue-only exec run.
- The `Last run:` line in `./sprint.sh status`.
- `DOCUMENTATION.md` journal section, `help/work.md` example, CHANGELOG bullet; the new test cases.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every `work` run (the pipeline, and a queue-only `work count N`) now ends with one `▸ Cost:` line and one `run_cost` journal event, read by one `lib.sh` reader from the run's journals, and `./sprint.sh status` shows the newest as `Last run:`.

Tests run: `bash docs/tests/test-work-pipeline.sh` (84 pass, new Test 6), `bash docs/tests/test-status-feedback.sh` (136), `bash docs/tests/test-run-journal.sh` (76); neighbors `test-agents.sh`, `test-dep-work.sh` (111), `test-work-resume.sh` (140), `test-work-landing.sh` (197), `test-polish-routing.sh`, `test-live-progress.sh`, `test-session-handoff.sh`, `test-grok-provider.sh`, `test-lib-unused.sh`, `test-policy.sh`, `test-no-stale-refs.sh`, `test-manual-lean.sh` (66); `./sprint.sh validate --docs` and `--commands` clean.

### Decided
- Decided: fixed the cost line's waiting split floored each part alone, so a real run's status read "12m waiting (3m shared files, 8m dependencies)"; it now splits on whole minutes so the parts add up,, because a person reads the parts as the total
- Decided: the cost line splits waiting on whole minutes (`sprintbias_cost_line`), because flooring each part alone printed `12m waiting (3m shared files, 8m dependencies)` in a real run; tested in `bash docs/tests/test-work-cost.sh`.
- Decided: the reader is `sprintbias_run_cost` in `lib.sh`, written in awk, not python3, because `status` calls it through `sprintbias_cost_last` and python3 is only needed for `agents`, the demos and `status --edges`; `sprintbias_cost_line` formats the line, and `sprintbias_cost_report` reads, journals `run_cost` and prints, for `work.sh` and `pipeline.sh` alike.
- Decided: the pipeline keeps its own journal, `run-work-<time>-pipeline<pid>.jsonl`, beside each round's, and exports it as `SPRINTBIAS_RUN_JOURNAL` so plan start (gate) and polish sessions land in it; the cost sums that journal and every round's (the `JOURNALS` list), because plan start runs before a round's file exists and `work.sh` truncates its own file when it opens it.
- Decided: a session with no `session_ended` counts to its journal's `run_end`, else to the time the cost is read; a wait with no `task_started` ends the same way, because that is the run's end for the file it sits in.
- Decided: a task's first hold in a run sets its reason; a later hold for another reason is not a new wait, because the task spec counts a wait from the first hold to its start.
- Decided: zero prints `0m` (the spec's `0m AI in 0 sessions`), 1–59 seconds print `Zs`, and minutes round down, because a partial minute is not yet a minute.
- Decided: the `(… shared files, … dependencies)` split prints only when something waited, so an idle-free run reads `· 0m waiting` and stays short.
- Decided: `Last run:` shows the UTC date from the event's `ts`, because the journal stores UTC and converting needs a platform-specific `date`.
- Decided: the land-check repair round's step was `land check` and polish's was `polish repair`; both are now `repair`, and the gate's grounding resume runs with step `resume`, as the task's Notes decide.
- Decided: `DOCUMENTATION.md` stays under its 3,900-word cap by tightening the journal section and one clause in **landed ≠ signed off** (polish green for `promote plan:N` is already in the command list), and dropping "`agents` lists live ones" (the `agents` command line already says it).
- Consequence: every `work` run ends with a `▸ Cost:` line and `status` shows a `Last run:` line, was no cost shown anywhere, because slowness should be seen on every run, not found by a one-off script.
- Consequence: the run journal gains the `task_waiting` and `run_cost` events and the session steps `resume` and `repair` (replacing `land check` and `polish repair`), documented in `DOCUMENTATION.md`'s journal section, was none, because later runs and #684–#686 compare these numbers.

### Assumptions
- The sign-off's wall time reads the same clock as the `▸ Sign-off` line (`SECONDS - START`); the person checks it against a real run (## Signoff).

### Edges found
- Again: the pipeline's own journal is a second `run-work-*.jsonl` per run; `test-run-journal.sh` picked the newest file by name and counted one file, so it now picks the file holding `"event":"run"` and checks that every journal is a work journal.
- Neighbors: the gate's grounding resume makes a bare `work` count reruns from the gate too (2 on the test board: the worker resume and the gate resume).
- Malformed: a non-JSON line, a session with no end, a second hold of the same task, a missing journal file.

### Test log
- `bash docs/tests/test-run-journal.sh`: "claude: a worker session for the task, with its log" and 7 more failed — the newest `run-work-*` file was now the pipeline's own journal. Fixed in the test (see Edges found).
- `bash docs/tests/test-manual-lean.sh`: "manual is 3946 words (> 3900)" — fixed by tightening (see Decided).
- `bash docs/tests/test-work-landing.sh`: the Ctrl-C cases failed (work took 123s to end) only while 11 suites ran at once; alone it passes 197/197, so the failure was load on the interrupt timing, not this change.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/gate-lib.sh
- sprint.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/test-work-pipeline.sh
- docs/tests/test-status-feedback.sh
- docs/tests/test-run-journal.sh
- CHANGELOG.md

**Proof**: 2026-11-27 · bash docs/tests/test-work-pipeline.sh; bash docs/tests/test-status-feedback.sh; bash docs/tests/test-run-journal.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
