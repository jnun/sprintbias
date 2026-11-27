# Task 636: A worker session stops at WORK_TIMEOUT and lands by what it wrote

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/sprintbias/help/work.md
**Plan**: 44
**From plan**: none
**Depends on**: 627, 629, 630
**Dependents**: 633, 634, 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-work-parallel.sh, docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

Nothing in `work` ends a worker session that stops making progress: the
breaker has `BREAK_TIMEOUT`, but a worker runs as long as its agent does. On
2026-11-18 task 478's worker sat 128 minutes in a polling loop and only an
outside exit ended it. A run a person cannot trust to end on its own holds the
whole plan behind one task.

## Done when (automated)

- [x] A stub CLI that sleeps past `WORK_TIMEOUT` (a few seconds in the test) is
  stopped at the limit with its whole tree gone (`pgrep` on a unique marker
  finds nothing), and `work` prints one line naming the limit
  (`bash docs/tests/test-work-resume.sh`).
- [x] Stopped after writing `## Completed` with passing **Tests**, the task
  lands in `review/` (the #630 path); stopped before, it stays in `doing/`
  stamped failed, its `## Outcome` reads `timed out (WORK_TIMEOUT Ns)`, and
  the next step is `./sprint.sh work <id>` (`test-work-resume.sh`, one case
  each).
- [x] `WORK_TIMEOUT` empty reads as 7200 seconds, `0` turns the limit off, and
  any other non-number reads as the default with no error
  (`test-work-resume.sh`, one case each).
- [x] Each parallel slot gets its own limit: one slot timing out leaves the
  other slots running to their end (`bash docs/tests/test-work-parallel.sh`).
- [x] `docs/sprintbias/config` and `help/work.md` describe `WORK_TIMEOUT` in
  one place each (`bash docs/tests/test-manual-lean.sh` gains a check for
  each), and `./sprint.sh validate --commands` and `--docs` stay clean.

## Signoff (human)

- None — every outcome is proven by a stub-CLI test.

## Notes

- Consequence: a new config key `WORK_TIMEOUT` (seconds, default 7200, 0 =
  off) ends any worker session at the limit, was none (a worker ran
  unbounded), because the Goal promises every run ends on its own.
- Decided: the default is 7200 seconds, because it is three times the
  breaker's 2400 and well past a normal task, so it only ends a session that
  has stopped making progress.
- Decided: the limit reuses #629's process group and `sprintbias_kill_tree`
  (#627) and parses its value with `_sprintbias_break_cap` (lib.sh), because
  one watchdog, one tree kill and one cap parser serve worker and breaker.
- Decided: a timed-out session is one more exit kind on #630's path, so it
  lands by what it wrote, because a finished, tested task must never read
  failed.
- Decided: the limit covers both `_run_task` paths, the sequential one that
  pipes through `tee | sprintbias_stream_filter` and the parallel one that
  writes the log directly, and the one inline `_NUDGE` resume gets a fresh
  limit of its own, because a hang can happen in either path and in either
  run.
- Decided: the proof for the config and help text is a `file_has` check in
  `test-manual-lean.sh` (as `BREAK_TIMEOUT` has), because `validate --docs`
  checks help flags against scripts, not config keys.

## References

docs/sprintbias/scripts/work.sh (`_run_task`, `_work_task`)
docs/sprintbias/lib.sh (`_sprintbias_break_exec`, `_sprintbias_break_cap`)
docs/sprintbias/config
docs/sprintbias/help/work.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/config, docs/sprintbias/help/work.md, docs/tests/test-work-resume.sh, docs/tests/test-work-parallel.sh, docs/tests/test-manual-lean.sh, CHANGELOG.md

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; `work` keeps its flags, so no change), `DOCUMENTATION.md` (product manual; config keys live in `config` and `help/work.md`, not the manual), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (## Human-owned actions).
**Standards:** `docs/sprintbias/config` → the `BREAK_TIMEOUT` block (comment form, seconds, `0 = no limit`); `docs/sprintbias/help/work.md:154` → the breaker limits line; `docs/sprintbias/scripts/work.sh` `_run_breaker` → the one-line timeout message (`⚠ … timed out (KEY Ns) …`).
**Terms:**
- None.
**Conflicts:**
- Done when named `./sprint.sh validate --docs` as the proof for the config and help text, but `--docs` checks help flags against scripts and never reads config keys → proof moved to a `file_has` check in `test-manual-lean.sh`; `validate` stays as a regression check.
- Notes reuse `sprintbias_kill_tree` from #627, which `lib.sh` lacks today (the tree walk exists inline in `_sprintbias_break_exec` and as `_kill_tree` in work.sh:2476) → 627 added to **Depends on**; build on its interface.

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked: no `WORK_TIMEOUT` anywhere in `docs/sprintbias/` or `docs/tests/`; `_run_task` (work.sh:1854) runs `sprintbias_run` with no watchdog in either path; `_work_task` (work.sh:1908) has no timeout outcome.
- What it can reuse: `_sprintbias_break_cap` (lib.sh:8087) already parses blank, `0` and malformed values the way Done when needs (`_sprintbias_break_cap "$v" 7200 0`); `_sprintbias_break_exec` (lib.sh:1435) is the watchdog pattern to share; `_run_breaker` (work.sh:1936) is the message to mirror.

### Remaining work
- `WORK_TIMEOUT` in `config` (default 7200, 0 = off) and read into `SPRINTBIAS_WORK_TIMEOUT` in lib.sh beside the `BREAK_*` caps.
- A watchdog on each `_run_task` run (both paths, and the nudge resume) that kills the worker's tree with #627's `sprintbias_kill_tree` / #629's process group and returns 124.
- 124 routed on #630's path: `## Completed` with passing Tests → `review/`; without it → `doing/`, failed, `## Outcome` `timed out (WORK_TIMEOUT Ns)`, next step `./sprint.sh work <id>`; one `work` line naming the limit.
- Tests: stub-CLI cases in `test-work-resume.sh` (stopped tree, both landing cases, empty/0/malformed values), a per-slot case in `test-work-parallel.sh`, `file_has` checks in `test-manual-lean.sh`; a CHANGELOG `### Added` bullet.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-18 · re-check: prerequisite #629 was sent back (fix #640); re-run this task's tests once #640 lands

## Completed

**Summary**: Every worker session now stops at `WORK_TIMEOUT` seconds (default 7200, 0 = off) with its whole process tree, prints one line naming the limit, and lands by what it wrote on #630's path.

Tests run: `bash docs/tests/test-work-resume.sh` (177 passed), `bash docs/tests/test-work-parallel.sh` (156 passed), `bash docs/tests/test-manual-lean.sh` (68 passed); neighbors of the breaker refactor `test-edge-cases.sh`, `test-policy.sh`, `test-promote-hold.sh`, `test-proof-loop.sh` all pass; `./sprint.sh validate --commands` and `--docs` clean.

### Decided
- Consequence: a new config key `WORK_TIMEOUT` (seconds, default 7200, 0 = off; per run `SPRINTBIAS_WORK_TIMEOUT`) ends any worker session at the limit, was none (a worker ran unbounded), because the Goal promises every run ends on its own.
- Decided: one watchdog, `sprintbias_run_bounded SECS MARK CMD…` in lib.sh, now serves both the worker (`_run_task`) and the breaker (`_sprintbias_break_exec`, refactored onto it), because the two copies would drift; it kills with `sprintbias_kill_marked` (#629's mark + #627's tree kill) and returns 124.
- Decided: the limit wraps each `_run_task` call, so the first run, the `_NUDGE` resume and each checks-repair round get a fresh limit, and both the sequential (`tee | sprintbias_stream_filter`) and parallel (log-only) paths are covered by the one `_run_cli` helper.
- Decided: the "one line naming the limit" is `⚠ #N timed out (WORK_TIMEOUT Ns) and was stopped (log: …)`, printed once at the stop (mirrors the breaker's line); the routing lines that follow name how the session ended in #630's words, because they say where the task went.
- Decided: a timeout with no `## Completed` takes the failed branch with **Reason** `timed out (WORK_TIMEOUT Ns) — see <log>`, and `_ended_kind` prints the seconds only when the limit is on (a 124 with the limit off reads `timed out`), because a CLI may exit 124 on its own.

### Edges found
- Format: `_ended_kind` once printed `timed out (WORK_TIMEOUT)` when the key was unset; now the key is always set (7200 default), so #630's Test 2b expects `timed out (WORK_TIMEOUT 7200s)`.
- Value: `2h`, `-5`, `abc` and empty read 7200 with no shell error; `0` runs a 3 s session to its end.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/config
- docs/sprintbias/help/work.md
- docs/tests/test-work-resume.sh
- docs/tests/test-work-parallel.sh
- docs/tests/test-manual-lean.sh
- CHANGELOG.md

**Proof**: 2026-11-18 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-manual-lean.sh · pass
