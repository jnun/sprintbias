# Plan 28: enhance crews and efficiency

**Finished**: 2026-11-10 · **Members**: 9

## Goal

Agents stop waiting on human sign-off. A task counts as landed when it is in
review/ with recorded test proof, and landed work releases its dependents at
once. Humans sign off whole plans in one batch, after one full-suite run, and a
rejection becomes a linked fix task. Solo agents and crews each get a workflow
written for how they work: one context versus maximum parallel throughput.

## Why

Today done/ is the human's final approval and also the point where work counts,
so every dependency chain waits on a person. Crews sit idle and solo runs stall.

## What changed

- #398 — Dependents wait on done/ instead of proven work in review/: `sprintbias_has_proof` and `sprintbias_dep_landed` in lib.sh are the one "is this prerequisite met" rule: done/, or review/ with a passing `**Proof**:` line under `## Completed` (date first, ends in `pass`). (docs/tasks/done/398-dependents-wait-on-done-instead-of-proven-work-in.md)
- #399 — Tasks lack a testable automated done-when separate from human sign-off: Helper: `sprintbias_done_when FILE` (lib.sh) prints a task's `## Done when (automated)` body with hint comments removed, falling back to an older `## Success criteria`; `sprintbias_done_when_heading` names the heading a file carries (writers use it), and `sprintbias_done_when_testable` holds when the section names a test or command in backticks. (docs/tasks/done/399-tasks-lack-a-testable-automated-done-when-separate.md)
- #400 — Workers land tasks without targeted test proof or a test log: Added `sprintbias_proof_rule` to lib.sh (next to `sprintbias_parallel_rule`, 11 lines): smallest testable outcome first, targeted tests from Done when and the **Touching:** files, every failure under `## Test log`, a decision stops with `**Result**: blocked`, and landing ends ## Completed with the plan 28 proof line. (docs/tasks/done/400-workers-land-tasks-without-targeted-test-proof-or.md)
- #401 — Plan check cannot tell landed work from signed-off work: Plan state and counts now come from one lib.sh rollup (sprintbias_member_standing, sprintbias_plan_counts, sprintbias_plan_state, sprintbias_plan_open_fixes) shared by plan check and status. (docs/tasks/done/401-plan-check-cannot-tell-landed-work-from-signed-off.md)
- #402 — A rejected review/ task has no linked fix task or dependent trace: **Held rule:** `sprintbias_dep_landed` counts a review/ task with `**Held**: fix #N` as landed only once every fix it names has landed (one rule for work, loop, promote and the queue prompts). (docs/tasks/done/402-a-rejected-review-task-has-no-linked-fix-task-or-d.md)
- #403 — Signing off a plan means one task at a time with no full-suite gate: `./sprint.sh promote plan:N` is the sign-off batch. (docs/tasks/done/403-signing-off-a-plan-means-one-task-at-a-time-with-n.md)
- #404 — Crew lead routes slowly and leaves members idle: The lead prompt now runs plan 28's routine: split on disjoint **Touching:** sets (overlap goes to one member or runs in order, lower id first), route on landing in the same turn, a task now and a task next for every member on the ## Crew board, "built on #N (landed)" marks, and plan close at LANDED ending in one `./sprint.sh promote plan:N` the human answers. (docs/tasks/done/404-crew-lead-routes-slowly-and-leaves-members-idle.md)
- #405 — Docs treat done/ as the agent gate and blur solo and crew modes: DOCUMENTATION.md states the landed vs signed off policy once (Distinctions that trip up agents), adds Solo or crew / Solo / Crew sections (the old ## Crew reorganized; rule 8 points at them), the worker Test loop, task sections and the Held field, and `TEST_SUITE` under Provider and model and in Solo. (docs/tasks/done/405-docs-treat-done-as-the-agent-gate-and-blur-solo-an.md)
- #406 — Demos do not show a plan finishing on landed work with one sign-off: Extended `work.py` (the `work --demo`) rather than adding a demo: its ACT 1 already held #83 on #80. (docs/tasks/done/406-demos-do-not-show-a-plan-finishing-on-landed-work.md)

## Follow-ups

- #407 — Plan check calls a held original with proof unproven (docs/tasks/done/407-plan-check-calls-a-held-original-with-proof-unprov.md)
- #408 — Batch sign-off lists an open fix task twice (docs/tasks/done/408-batch-sign-off-lists-an-open-fix-task-twice.md)
- #409 — Plan close runs the full suite twice (docs/tasks/done/409-plan-close-runs-the-full-suite-twice.md)
- #410 — The teamwork demo is too long to follow in one sitting (docs/tasks/done/410-the-teamwork-demo-is-too-long-to-follow-in-one-sit.md)
- #411 — The manual grew 460 words agents must load every run (docs/tasks/done/411-the-manual-grew-460-words-agents-must-load-every-r.md)
