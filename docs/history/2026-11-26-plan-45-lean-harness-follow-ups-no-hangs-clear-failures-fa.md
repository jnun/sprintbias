# Plan 45: Lean harness follow-ups: no hangs, clear failures, faster suite

**Finished**: 2026-11-26 · **Members**: 12

## Goal

Every harness run ends on its own, and every failure says what failed. The
suite gets faster and the core files stop growing. This finishes plan 44's
goal (runs end clean, suite fast, code lean) with the gaps found after it
closed: a chat sweep that outlived its terminal for five days, proof logs that
cut off the failing lines, the three slowest test scripts, and cleanup that
can scan too often or kill the wrong process.

## Why

Plan 44 left the suite green at 76/76 in 2:44, but one hang went unexplained
and #645's failure could not be read afterward. Fixing the cause of each makes
the next plan cheaper to test.

## Decided

- Decided: #648 then #658 then #639 then #656, because all four touch
  process cleanup or `test-work-resume.sh` Test 6, and the split (#656) goes
  last so it moves finished cases rather than ones still changing.
- Decided: #654, #655, #657 and #659 have no shared files and run in any
  order beside the cleanup chain.
- Decided: #659 only caps growth; shrinking lib.sh is a separate plan.

## What changed

- #654 — The chat-folder sweep exits when its terminal input closes, and its test can never hang: The chat-folder sweep now ends on end of input (Ctrl-D, closed input) with an "Input closed, ending the sweep" line and the summary, exits through its cleanup on HUP, and its test covers both and fails loudly when a prefetch never starts. (docs/tasks/done/654-the-chat-folder-sweep-exits-when-its-terminal-inpu.md)
- #663 — Fix #654: Changelog: one plain Fixed bullet under Unreleased: A new `docs/tests/test-changelog.sh` fails on a repeated or empty `### ` heading in any `CHANGELOG.md` section, and the changelog's two duplicate headings (Unreleased `### Fixed`, 0.0.152 `### Changed`) are merged into one list each with bullet wording unchanged. (docs/tasks/done/663-fix-654-changelog-one-plain-fixed-bullet-under-unr.md)
- #655 — A failed proof keeps the failing lines, not only the last 20: `sprintbias_tail_block` now keeps a failing run's failure lines (first 30, a count of the rest) and its last non-empty line, falling back to the last 20 lines when none match, so proof's `## Test log` and the flaky-test bug show why a run failed. Tests run: `bash docs/tests/test-proof-command.sh` (149 passed), `bash docs/tests/test-promote-break.sh` (108 passed), `./sprint.sh validate --commands`. (docs/tasks/done/655-a-failed-proof-keeps-the-failing-lines-not-only-th.md)
- #656 — test-work-resume.sh splits into two scripts that each run under 100 s: Tests 6–9 (run cleanup, WORK_TIMEOUT, the landing path, the attempt limit) moved out of `test-work-resume.sh` into a new `test-work-landing.sh`, each script with its own trimmed stub and header, no check lost. (docs/tasks/done/656-test-work-resume-sh-splits-into-two-scripts-that-e.md)
- #666 — Fix #656: Open tasks that name Tests 6–9 point at the new script: Tasks #639, #648 and #658 now name `test-work-landing.sh` in **Tests** and their Done when lines, and #656's **Tests** names both halves of the split. (docs/tasks/done/666-fix-656-open-tasks-that-name-tests-6-9-point-at-th.md)
- #657 — test-work-parallel.sh and test-work-parallel-plan.sh merge into one script: `test-work-parallel.sh` now holds sections 1-14 of the parallel pool test. Its sections run in nine concurrent groups, each on its own board, and the separate plan script is gone. (docs/tasks/done/657-test-work-parallel-sh-and-test-work-parallel-plan.md)
- #658 — The forced kill only stops processes that still belong to the run: `sprintbias_kill_tree` now reads start times for the whole pid set in one `ps -o pid=,lstart=` call before TERM and one before KILL, and KILLs only pids whose start time still matches; the grace loop's liveness check is one batched `ps -o pid=,stat=` call per tick, narrowed to survivors. (docs/tasks/done/658-the-forced-kill-only-stops-processes-that-still-be.md)
- #648 — The cleanup scan after each bounded step costs less on a busy machine: A run mark now carries the time it was made, so each step's cleanup on macOS reads the environment of only the processes started since (`ps -E -p LIST` from a cheap pid/age list), and of none when none started; a one-task `work` run now makes 0 whole-list environment reads (was 6). (docs/tasks/done/648-each-bounded-step-s-cleanup-scan-ps-e-over-every-u.md)
- #639 — A worker's leftover Apple-binary process on macOS is stopped too: Each AI tool command in a `work` run now goes through a shell prefix (`scripts/tool-shell.sh`). The prefix records the command's process group, and the run's cleanup stops what is left in those groups. On macOS this reaches leftover Apple programs such as `/bin/sleep`, whose environment, and so whose run mark, is hidden. (docs/tasks/done/639-a-worker-s-leftover-apple-binary-process-on-macos.md)
- #665 — Fix #639: Decided: a nested run adds its record to the outer run's: A run nested inside another run's tool command keeps the person's prefix the outermost run saved instead of saving the outer framework hook as it, so each tool command runs once and lands in both runs' records. (docs/tasks/done/665-fix-639-decided-a-nested-run-adds-its-record-to-th.md)
- #659 — lib.sh and work.sh stay under a line cap the suite checks: `test-policy.sh` now fails when `lib.sh` passes 6500 lines or `work.sh` passes 2900, and the failure says to delete or move code out instead of raising the cap. (docs/tasks/done/659-lib-sh-and-work-sh-stay-under-a-line-cap-the-suite.md)
- #667 — Human test for plan 45: Lean harness follow-ups: no hangs, clear failures, faster suite (docs/tasks/done/667-human-test-for-plan-45-lean-harness-follow-ups-no.md)
