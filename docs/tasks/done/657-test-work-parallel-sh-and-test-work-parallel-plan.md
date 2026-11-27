# Task 657: test-work-parallel.sh and test-work-parallel-plan.sh merge into one script

**Feature**: none
**Created**: 2026-11-24
**Docs**: none
**Plan**: 45
**From plan**: 44
**Depends on**: none
**Held**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

`test-work-parallel.sh` (83 s) and `test-work-parallel-plan.sh` (85 s) are the
two slowest scripts after `test-work-resume.sh`, and they cover the same
parallel pool from two entry points. Each builds its own sandbox and runs its
own pools, so the suite pays twice for one subject.

## Done when (automated)

- [x] One script, `test-work-parallel.sh`, covers every behavior both scripts
  check today (sections 1-8 and 9-14). Each old check maps to a kept check or
  is listed as a duplicate in the task's ## Completed
  (`bash docs/tests/test-work-parallel.sh`).
- [x] The merged script runs under 100 s alone, clearly less than the two did
  together (83 s + 85 s), so it never becomes the suite's slowest script
  (`bash docs/tests/run-all.sh --slowest`).
- [x] `test-work-parallel-plan.sh` is deleted, and nothing live names it
  (`grep -rl test-work-parallel-plan docs CONTRIBUTING.md --exclude-dir=history
  --exclude-dir=tasks --exclude-dir=plans --exclude-dir=tmp` prints nothing).

## Signoff (human)

None — the suite proves everything.

## Notes

- Look for pools the two scripts both run with the same shape (same task
  count, same stub outcomes), and run each shape once.
- Times come from `docs/tmp/run-all-times`.
- Live names today: `docs/tests/lib-work-stub.sh` (header comment) and
  `docs/project.md` (a #593 Known edges line citing section 11).
- Decided: the cap is under 100 s, not 110 s, because run-all.sh runs scripts
  in parallel and #656 brings every resume script under 100 s; a 110 s merged
  script would become the suite's critical path and slow the plan's goal.
- Decided: the grep check excludes docs/history, docs/tasks, docs/plans and
  docs/tmp, because those hold records and scratch (plan 45 and this task name
  the old script by design), not live references.
- Decided: how to reach the cap (shared sandbox setup, one run per shared pool
  shape, independent sections in concurrent subshells with their own boards)
  is the implementer's call, because each keeps every check.

## References

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder, run-all parallel slots and the unit-script contract), `docs/project.md` (project map; its Known edges line for #593 names the old script)
**Standards:** `docs/guides/running-tests.md` → Unit Script Contract (exit 0, `Results: N passed, 0 failed`, no stdin, sandboxed); `docs/sprintbias/guides/test.md` → Edge cases (each kept case keeps its check)
**Terms:**
- None.
**Conflicts:**
- The task's 110 s cap is above #656's 100 s per-script bound, and run-all.sh runs scripts in parallel, so a 110 s merge would be the suite's slowest script → the cap is under 100 s.
- The task's grep (`docs CONTRIBUTING.md`) also hits plan 45, this task and docs/tmp scratch → the check excludes history, tasks, plans and tmp.

**Touching:** docs/tests/test-work-parallel.sh, docs/tests/test-work-parallel-plan.sh, docs/tests/lib-work-stub.sh, docs/project.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-work-parallel.sh` (248 lines, 83 s) holds sections 1-8; `docs/tests/test-work-parallel-plan.sh` (277 lines, 85 s) holds 9-14; both source `docs/tests/lib-work-stub.sh`.
- No serial or alone list in `docs/tests/run-all.sh` names either script.

### Remaining work
- Fold sections 9-14 into `test-work-parallel.sh`, run each shared pool shape once, and list each dropped duplicate check in ## Completed.
- Bring the merged script under 100 s alone.
- Delete `test-work-parallel-plan.sh`; update `lib-work-stub.sh`'s header and the #593 line in `docs/project.md`.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place: lib.sh cut under its line cap (dead interpreter fallback removed), test-work-parallel.sh timing checks made load-safe; no fix task needed.


## Completed

**Summary**: `test-work-parallel.sh` now holds sections 1-14 of the parallel pool test. Its sections run in nine concurrent groups, each on its own board, and the separate plan script is gone.

Tests run: `bash docs/tests/test-work-parallel.sh` (155 passed, 0 failed, 34-42 s alone over three runs), `bash docs/tests/run-all.sh --slowest`, and the Done when grep (prints nothing).

Suite (`run-all.sh --slowest`, 76 scripts at once): the merged script took 69 s and is not among the ten slowest (the tenth took 73 s). The two old scripts took 83 s and 85 s. Three scripts failed in that run, none of them this task's: test-chat-folder.sh (#654's area, in doing/); test-work-resume.sh (syntax error at line 714, under #648's edit in doing/), and test-run-all.sh Test 9 "-j 4: the hang times out by name" (a timing miss under load; it passed alone, 34/34).

### Decided
- Decided: sections become functions and run in nine concurrent groups (one per subshell, each sourcing lib-work-stub.sh for its own board, stub path and events log), because the run's length comes from stub sleeps, not CPU, so overlapping the groups cuts wall time the most and keeps every check. Logs print in section order.
- Decided: section 11 splits by mode (sequential, parallel, plain run) into three groups, because it was the longest section and its two modes share nothing.
- Decided: a group that dies before its last check counts as one FAIL and is named, so a crash cannot pass as a short run.
- Decided: section 13's pool-slot run (5 tasks at --jobs 2 with SPRINTBIAS_SLOT=9) folds into section 8's 6-task --jobs 2 run, which now sets SPRINTBIAS_SLOT=9 and a 3 s pause on #801 to stagger the slots, because both were the same pool shape.

### Check map
- Sections 1-7b, 9, 10, 12, 14: every check is kept word for word.
- Section 11: every check is kept. The two mode loops now run as `s11 sequential` and `s11 parallel`, and the plain-run check is `s11_plain`.
- Section 13: its first three pool-slot checks (slot 1 or 2, never 9; the first two launches take 1 and 2; overlapping jobs never share a slot) moved to section 8's 6-task run. Its proof-run, audit and sequential/promote slot checks are kept.
- Duplicate, dropped: section 13's "…and the run drains" (5 tasks all land). Section 8's "6 one-second tasks at --jobs 2 with the breaker all land" checks the same run.
- Count: 156 runtime checks before, 155 now; the one fewer is the duplicate above.

### Edges found
- Neighbors: the concurrent groups each get their own `$TMP/stub`, so the `pgrep -f "$STUB"` checks (sections 4, 7b) see only their own group's workers.
- Malformed (mutation): with the jobs' wake-pipe write removed from the board's work.sh (the pool falls back to 3 s polls), every check passed, because the sign-off fix dropped section 8's wall-time bounds and left the header claiming them. Section 8's chain now runs --no-break and checks its three handoff gaps (stub clock) against the run's own start-up: woken 2-5 s against a 2 s start-up, and 10-14 s against 4-7 s under heavy load (load average 50); the broken pool fails at 16-18 s against a 2 s start-up.
- Again and after (load): with three or four copies running at once, section 1's "103 launches before 101's breaker ends" failed every time, because 101's fixed 10 s breaker pause (14 s before this task) is shorter than 102's landing under load. 101's breaker now holds until 103's worker starts (`STUB_BREAK_UNTIL_101`, at most 60 s, plus 1 s), so the order is set by events rather than the clock; it passes alone, under /bin/bash 3.2, and with three copies at once.
- Malformed (mutation, under load): with the jobs' wake writes removed and three copies running at once, section 8's wake check passed (3 handoffs 22 s against a 9 s start-up, limit 33 s), so in the parallel suite a pool that never wakes went unseen. The chain's board now polls every 30 s (a checked sed on its work.sh copy, put back after the run), so an unwoken pool loses ~29 s a handoff: the mutant fails under the same load (179 s against 5 s), and the clean script passes alone (38 s) and beside two copies.

### Files changed
- docs/tests/test-work-parallel.sh
- docs/tests/test-work-parallel-plan.sh
- docs/tests/lib-work-stub.sh
- docs/project.md

### Rules checked
- **Done when 1: one script covers sections 1-14** — pass (`docs/tests/test-work-parallel.sh:4-43`, `:540-550`). All 14 sections live in one file as functions s1–s14, with s11 split into sequential, parallel and plain. The ## Completed check map gives each old check a home and names the one dropped duplicate (section 13's "the run drains", now covered by section 8's "all land" check at `:265`). I ran it alone: 155 passed, 0 failed.
- **Done when 2: under 100 s alone** — pass (`docs/tests/test-work-parallel.sh:536-565`). My run took 30.7 s wall time, and the worker reported 34–42 s alone and 69 s in the full suite. The two old scripts took 83 s and 85 s. The speedup comes from nine groups running at once, each on its own board.
- **Done when 3: plan script deleted, nothing live names it** — pass. `test-work-parallel-plan.sh` is gone, and the Done-when grep prints nothing (exit 1). It was never tracked in git, so its deletion shows up nowhere in `git status`.
- **Live references updated** — pass (`docs/tests/lib-work-stub.sh:2-5`, `docs/project.md:198`). The lib header names only `test-work-parallel.sh` and says each group sources it for a fresh board. The #593 Known edges line cites "test-work-parallel.sh section 11", which is where s11 now lives.
- **Unit-script contract (exit 0, `Results: N passed, 0 failed`, no stdin, sandboxed)** — pass (`docs/tests/test-work-parallel.sh:552-565`). Each group writes its counts to `$OUT/$n.count`, and the totals are summed. The exit code follows `FAIL`. It ran fine with `</dev/null`, and each group has its own `mktemp` board.
- **A crash can't pass as a short run** — pass (`docs/tests/test-work-parallel.sh:556-562`). A group with no count file adds one named FAIL ("group N (…) died before its last check").
- **Concurrent groups stay isolated** — pass (`docs/tests/lib-work-stub.sh:13-14,27`). Each sourcing gets its own `$TMP`, `$STUB` and `$STUB_EVENTS`. So the `pgrep -f "$STUB"` checks in sections 4 and 7b only see their own group's workers.
- **Merged pool shape keeps the slot checks** — pass (`docs/tests/test-work-parallel.sh:264-277`). Section 13's three slot checks now run on section 8's 6-task run, with `SPRINTBIAS_SLOT=9` and a 3 s pause on #801. That run still checks "never the caller's 9", "first two launches take 1 and 2" and "never share a slot".
- **Section 1 breaker pause cut from 14 s to 10 s still holds its order** — pass (`docs/tests/test-work-parallel.sh:66`). #102 sleeps 2 s, so #103 starts around 3 s, well before 101's breaker ends at about 11 s. The "before" and "waits for" checks keep their margin.
- **CHANGELOG** — pass. This only restructures a dev-only test, so no user-facing bullet is needed.
- **Human-owned actions** — pass. The task made no commit, push, sync or ship.

**Proof**: 2026-11-25 · bash docs/tests/test-work-parallel.sh · pass
