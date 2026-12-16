# Plan 74: A faster suite and a fix pass that reads every command — follow-ups

**Finished**: 2026-12-14 · **Members**: 6

## Goal

Finish what #937 left open in `test-work-parallel-plan.sh`: its small-task batch edges are proved by calling the functions that decide them, not by whole stubbed work runs, and the one untested edge (a batch inside `work count N`) gets its check. Test-only; the product stays as it is.

## Decided

- Decided: #951's Done when lines each name the part of the Goal they deliver, because the plan has one member and every Goal clause (edges by function, the `work count N` edge, test-only) must trace to a check.
- Decided: #951 adds a check that s15b starts no worker session, because the speed is the point of the task and a whole `work` run left in s15b would otherwise still pass.
- Decided: #951 adds a check that each function loaded by name is found in `work.sh`, because a renamed function would load as nothing and the edge checks could pass on an empty batch.
- Decided: #951's many-edge line reads 3 members then 1 (4 then 2 with the lead), because `_batch_from` returns members beside the lead and the Notes already count it that way.

## What changed

- #951 — s15b proves the small-task batch edges by calling the batch functions, without seven whole work runs: s15b now proves the small-task batch edges, plus the new `work count N` edge, by calling `_batchable` and `_batch_from` loaded by name from `work.sh`, with no whole `work` run. (docs/tasks/done/951-s15b-proves-the-small-task-batch-edges-by-calling.md)
- #953 — Tests for plan 74: A faster suite and a fix pass that reads every command — follow-ups: Every member's tests and the full suite passed on the plan as built. (docs/tasks/done/953-tests-for-plan-74-a-faster-suite-and-a-fix-pass-th.md)
- #954 — Fix plan 74: bash docs/tests/test-pty.sh is flaky: The four leftover checks in test-pty.sh now take a capture that ends in under 30 s past a 3 s limit as a pass; the old bound was 5 s past the limit, which a loaded machine missed. (docs/tasks/done/954-fix-plan-74-bash-docs-tests-test-pty-sh-is-flaky.md)
- #955 — Fix plan 74: bash docs/tests/test-work-parallel.sh is flaky: Section 19 of the parallel pool suite now holds task 502 running until 501's repair round starts, in place of a fixed 4-second pause that a loaded machine could outrun. (docs/tasks/done/955-fix-plan-74-bash-docs-tests-test-work-parallel-sh.md)
- #956 — Replace fixed STUB_PAUSE holds in lib-work-parallel.sh sections (s1, s2, s6, s7b, s13, s10, s20) with event waits where a check depends on one task still running: Sections s2, s6, s7b, s14 and s20 of the parallel pool suite now hold their running task on the event each check needs (another task's start or end, a logged "moved 552" or "stopped 711") instead of a fixed pause. (docs/tasks/done/956-replace-fixed-stub-pause-holds-in-lib-work-paralle.md)
- #957 — Fix plan 74: bash docs/tests/test-work-landing.sh is flaky: The Ctrl-C check in test-work-landing.sh now sends INT once the session's hang command runs, stops its clock at work's exit, and allows 30 s against the session's 60 s hang, so suite load no longer fails it. (docs/tasks/done/957-fix-plan-74-bash-docs-tests-test-work-landing-sh-i.md)
