# Plan 71: Plan start builds an efficient plan and tests it once

**Created**: 2026-12-13
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

A plan runs fast and closes on one clean check. `plan start` organizes the
whole plan and adds one test task. Workers build and prove only their own
change, and wait for their own tests. Once every member lands, the test task
runs each member's tests and then the full suite. Every failure, whoever caused
it, goes through one fix pass that fixes it and stops after 10 rounds. A person
signs off once, last, and only on what a machine cannot prove. Polish retires.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

Plan runs take hours where they used to take minutes. In one six-task run, 7 of
10 hours were repeat sessions: a worker backgrounded its slow tests, ended its
turn, and the run stopped the tests (#920). Instructions widen every task (fix
any code the change reaches, test every edge class). No member's tests run again
after it lands, so a later member can break an earlier one unseen. A failure is
handled four different ways: polish lanes fix in place, polish files suite
fixes, the human test files fix tasks, and the flaky helpers file bugs. Plan 67's
close spent 25 minutes in fixing lanes and 14 in repair between two suite runs.

- Decided: one test task per plan, created at plan start. It runs every member's **Tests**, then the full suite, and replaces the polish step (person's call, 2026-12-13).
- Decided: one fix pass handles every failure: test task failures, human test `- fail:` lines and `ship --reject`. Fix if fixable is the rule. A failure no member owns also gets a bug report, which stays open in docs/bugs/ until its fix lands (person's call, 2026-12-13).
- Decided: the fix pass stops at 10 rounds. Each command still failing gets a research task in backlog/ (person's call, 2026-12-13).
- Decided: plan start organizes the whole plan in one pass every time. `plan think` stays a separate, optional, deeper pass, and the two share one instruction fragment (person's call, 2026-12-13).
- Decided: a human test is one task, created after the test task is green and every member has landed, and only for checks a machine cannot prove. Emulation comes first (person's call, 2026-12-13).
- Decided: no new test scripts. Each task extends an existing script, and two polish scripts are deleted, because every script adds time to every suite run (person's call, 2026-12-13).
- Decided: machines run cheapest first and humans come last. Each task proves itself at landing, then the breaker reviews it, then the test task runs member tests, then the full suite, then the fix pass. A person sees the plan only once all of that is green. Each step stops before a slower step runs on a known failure.
- Decided: a flaky or slow check is a bug. A flaky test is fixed or deleted, and a command past TEST_TIMEOUT fails like any other, so neither stays in the run (#922).
- Decided: the plan stands alone and absorbs plan 70, which is deleted. #911 deletes the in-run fixing machinery and makes the breaker the one adversarial pass, keeping plan 70's fresh session, scratch-only probes and repro-carrying findings. Plan 70's read-only analyzer, local-or-wider routing and follow-up plans are dropped, because the fix pass handles every finding one way.
- Decided: the plan's test set is its members' own **Tests**, with no separate plan list, because a second list drifts when members split, merge or drop.
- Consequence: plan members get the landing breaker under BREAK=on in place of polish's plan-wide lanes, and BREAK's `plan` value retires (#911).
- Note: #922, #918 and #911 change the close a run reads live, so this plan's own close runs the new code. If it misbehaves, `./sprint.sh ship plan:71` reruns it.
- Order: #920 first (biggest time saving), then #919 (both edit the test loop). #922 builds the fix pass beside them, since it shares no file with either. #918 waits for #920 and #922 (it edits `work.sh` too). #918 adds the test task that feeds the fix pass. #911 retires polish once the test task works. #921 organizes plan start and moves the human test to the end of the close #911 leaves.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #920 — A worker waiting on its own tests lands in one run
- #919 — Worker test scope stays on the task's own changed code
- #922 — Every failure goes through one fix pass
- #918 — Plan start adds one test task that runs every member's tests, then the full suite
- #911 — Retire the polish step; the plan's test task replaces it
- #921 — Plan start organizes the plan, and human sign-off comes last
- #925 — Human test for plan 71
- #932 — Fix plan 71: bash docs/tests/test-lib-unused.sh fails (fix for the full suite)
- #933 — Fix plan 71: bash docs/tests/test-no-stale-refs.sh fails (fix for the full suite)
- #934 — Fix plan 71: bash docs/tests/test-work-forks.sh fails (fix for the full suite)
- #926 — Tests for plan 71: Plan start builds an efficient plan and tests it once

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start moves these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Fix pass

- Round 1 · 2026-12-13 · `bash docs/tests/test-lib-unused.sh` → #932 (bug); `bash docs/tests/test-no-stale-refs.sh` → #933 (bug); `bash docs/tests/test-work-forks.sh` → #934 (bug)
