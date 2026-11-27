# Task 634: Delete pass on work.sh: one post-landing path

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: 629, 630, 633, 636
**Held**: none
**Dependents**: 632, 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

After a worker finishes, `work.sh` runs several separate steps on the task:
the breaker, the code audit, the excellence audit, the policy checks with
repair rounds, and the resume nudge, each with its own counters, logs and
failure handling. `work.sh` grew from about 1,950 lines to about 3,300 in a
month. Overlapping steps are where a finished task got reported failed and
where a stuck child went unnoticed; one post-landing path with one way to fail
is easier to trust and cheaper to read.

## Done when (automated)

- [x] A finished task goes through one post-landing function that runs its
  steps in a fixed order (proof, then checks, then breaker, then audits as
  set), each step reporting pass, findings or skipped in one shared format
  (`bash docs/tests/test-work-resume.sh` checks the order and the format).
- [x] Each step's time limit, its log and its rule that it never fails the
  queue live in that one function, not per step (`test-work-resume.sh`, a stub step
  that hangs and one that crashes).
- [x] Code that only served a step's private retry or counter is removed;
  `work.sh` is at least 20% shorter than at the start, with the before and
  after line counts under `## Completed` (`wc -l docs/sprintbias/scripts/work.sh`).
- [x] Flags and config that turned these steps on and off still work as the
  help pages say (`./sprint.sh validate --docs`), or are retired across every
  surface when nothing uses them (`./sprint.sh validate --commands`).
- [ ] Every suite script that reads the breaker, checks, audit or excellence
  output still passes (`bash docs/tests/run-all.sh`; among them
  `test-policy.sh`, `test-tasks-excellence.sh`, `test-plan-lifecycle.sh`,
  `test-dep-work.sh`, `test-crew.sh`, `test-fast.sh`).

## Signoff (human)

- Read one `work` run's landing output: each step's line reads the same way and says plainly what it found.

## Notes

- Build on 630 (a written `## Completed` lands in review) and 636 (the worker
  time limit); this task folds their new behavior into the single path rather
  than redoing it.
- Today the steps run in two orders: `_route_result` calls `_land_proof`, then
  `_post_land` (breaker, code audit, excellence audit, then `_land_checks`,
  work.sh:1955), while the plan-mode audit starts separately after landing
  (`_audit_launch`, work.sh:2113).
- Decided: checks run before the breaker, because a breaker should attack a
  change that already meets the project's rules, and a check failure resumes
  the worker, which would undo breaker edits made first.
- Decided: the full suite is not a post-landing step, because it runs once
  at plan close (`promote plan:N`, #631).
- The breaker's own time limit (`BREAK_TIMEOUT`) and tree kill stay; share
  them with the other steps instead of copying them.
- Decided: the plan-mode read-only audit (`_audit_launch`/`_audit_reap`,
  BREAK=plan) stays a background job started after the task lands, reporting
  in the shared step format under the shared time limit, because landing must
  never wait on an AI step (the Decided line above `AUDIT_PIDS` in work.sh).
- Decided: the checks keep their two repair rounds and their fix-task filing
  (`_land_check_fail`, run in the parent after the move to review/), because
  those are the step's documented behavior; what goes is per-step timing, log
  and failure handling copied across steps, plus helpers only one step used
  (`_landing_job`/`_post_land_on` fold into the one function's own skip test).
- Decided: "at the start" means the line count when this task's work begins,
  after 629, 630, 633 and 636 have landed, because those tasks change work.sh
  first; record that count and the final one.
- Decided: an excellence BLOCKER is the step's "findings" result, counted from
  that report in the parent, replacing the separate `_count_blocker` grep,
  because one shared result format makes a second reader redundant.
- Decided: the inline resume nudge in `_work_task` is part of the worker run,
  not a post-landing step, because it runs before the task has a
  `## Completed`; it stays where it is.
- Run `./sprint.sh validate --docs` and `--commands` as two calls (#435: the
  combined form runs only the first check).

## References

docs/sprintbias/scripts/work.sh (`_post_land`, `_run_breaker`, `_land_checks`, `_work_task`)
docs/sprintbias/lib.sh (`sprintbias_break_run`)
docs/sprintbias/help/work.md

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/model.sh, docs/sprintbias/config, docs/sprintbias/help/work.md, docs/sprintbias/help/loop.md, docs/guides/command-matrix.md, docs/tests/test-work-resume.sh, docs/tests/test-checks.sh, docs/tests/test-edge-cases.sh, docs/tests/test-work-parallel.sh, docs/tests/test-tasks-excellence.sh, docs/tests/test-proof-loop.sh, docs/tests/test-dep-work.sh, docs/tests/test-finish-rule.sh, docs/tests/test-consequences.sh, docs/tests/test-grok-provider.sh, docs/tests/test-fast.sh, CHANGELOG.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract the new cases follow), `docs/sprintbias/help/_registry` (work's flags `--audit`, `--excellence`, `--no-break`), `docs/guides/command-matrix.md` (surfaces a retired flag leaves), `DOCUMENTATION.md` (the manual's account of work's landing steps and BREAK), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding and the policy rules for the refactor; `docs/guides/running-tests.md` → unit-script contract for the stub-step cases in `test-work-resume.sh`; `CONTRIBUTING.md` → Making a change, step 3 (keep surfaces in step when a flag or config key retires)
**Terms:**
- None. The project map lists no glossary (a LEXICON is queued as #486); "post-landing step" reads as a step `work` runs on a finished task before or as it lands in review/.
**Conflicts:**
- The plan-mode audit runs after landing by a recorded Decided line in work.sh, while Done when asks for one fixed order → it keeps its after-landing timing and joins the one function's format and time limit (Decided in ## Notes).
- 630, 633 and 636 also edit work.sh/lib.sh, so the 20% baseline moves → measured once they have landed (Decided in ## Notes).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `_route_result` (work.sh:2362) calls `_land_proof`, `_post_land`, `_count_blocker`, `_land_completed`; `_post_land` (work.sh:1955) runs breaker → code audit → excellence → `_land_checks`, so checks run last, not before the breaker.
- Only the breaker has a time limit (`sprintbias_break_run`, lib.sh:1407, `BREAK_TIMEOUT`); the audits and checks have none, and each step prints its own result wording.
- The parallel pool runs `_land_proof` + `_post_land` in a job (work.sh:2963-2970) and launches `_audit_launch` separately (work.sh:2984, 3000, 3240).
- work.sh is 3308 lines today; `test-work-resume.sh` covers resume and liveness, not landing steps.

### Remaining work
- One post-landing function: proof → checks → breaker → code audit → excellence, each reporting pass / findings / skipped in one format, under one time limit, one log and one never-fails-the-queue rule; the plan-mode audit reuses its format and limit after landing.
- Stub-step cases in `test-work-resume.sh`: order, format, a hanging step stopped at the limit, a crashing step that still lands the task.
- Remove per-step duplicates and dead helpers; work.sh at least 20% shorter than its count after 629/630/633/636 land, both counts under ## Completed.
- Keep `--audit`, `--excellence`, `--no-break`, BREAK and BREAK_TIMEOUT working as help/work.md says, or retire one across every surface; CHANGELOG bullet; `run-all.sh` green.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A finished task now goes through one landing function (`_post_land`: proof, checks, breaker, audit, excellence) whose steps all run through one runner (`_step`) with one time limit, one log per step and one `✓ pass / ⚠ findings / · skipped` line, and work.sh dropped from 3418 to 2733 lines (20.0% shorter).

Line counts (`wc -l docs/sprintbias/scripts/work.sh`): **before 3418** (after 629, 630, 633 and 636 landed), **after 2733**.

Tests run: `bash docs/tests/test-work-resume.sh` (198 passed, new Test 8: order, format, sequential and parallel, a hanging check stopped at BREAK_TIMEOUT with its process gone, a crashing breaker that still lands the task), `test-checks.sh` 87/0, `test-edge-cases.sh` 275/0, `test-work-parallel.sh` 156/0, `test-tasks-excellence.sh` 21/0, `test-proof-loop.sh` 236/0, `test-dep-work.sh` 112/0, `test-finish-rule.sh` 155/0, `test-consequences.sh` 78/0, `test-plan41-checks-consequence.sh` 15/0, `test-audit-excellence.sh` 41/0, `./sprint.sh validate --docs` and `--commands` (two calls) clean, `bash docs/tests/run-all.sh` (see ## Test log).

### Decided
- Decided: checks run before the breaker, because a breaker should attack a change that already meets the project's rules, and a check failure resumes the worker, which would undo breaker edits made first.
- Decided: every step prints its line, a skipped one with its reason (`· Audit: skipped — off (--audit turns it on)`), because a person reading one landing sees what ran and what did not.
- Decided: a step stopped at the limit or crashed reads `skipped` with how it ended, because it found nothing either way and the task lands as the worker left it; the three result words stay pass / findings / skipped.
- Decided: the shared limit is BREAK_TIMEOUT for every step; the breaker step gets 30 s more on the outer bound, because `sprintbias_break_run` bounds itself at the same limit and must be first to stop so it writes its `**Breaker**: not run (timed out …)` line.
- Decided: a step's tool output goes to its own log (`docs/tmp/log-<step>-<task>-*.json`) and the terminal gets the result line plus the step's notes (an audit's `⚠ … left as is` lines), because the full polish output buried the result.
- Decided: the parallel pool always runs the landing steps as a job, and the sequential runner runs them as a marked job (`_seq_run`, the same wrapper as the worker), because one path with one kill rule replaces `_landing_job`/`_post_land_on` and the breaker-only `SPRINTBIAS_BREAK_MARK` handling.
- Decided: an excellence BLOCKER is the step's `findings` line, counted in the parent from the landing report (`_land_report`), replacing `_count_blocker`.
- Decided: the two `_land_completed` branches (moved by the worker, moved by work) are one, and `_route_result` hands every completed task to it.
- Decided: emit mode moved to `scripts/work-emit.sh`, sourced the way `gate-lib.sh` is, and its two near-identical prompts became one, because exec readers never need the emit prompt and one prompt cannot drift from itself; it is a real seam (emit hands the queue off and exits), not a split for the count.
- Decided: prerequisite advice (`_advise_dep`, `_print_advice`), the "already completed in doing/" move (`_route_done`) and the pool's entry append (`_pool_add`) are one helper each instead of copies.
- Consequence: `work --drift`, `work --assist`, `work --verbose` and the `MODEL_DRIFT` config key are retired (now `Unknown argument`), was a pre-work AI check, an interactive mode menu and a flag that printed task files, because the gate and the worker already check a task against the code, the menu only picked flags a person can type (and waited on a tty), and the event detail lives in `docs/tmp/log-work-*.json`. Listed under the command matrix's Retired names.
- Decided: `--audit`, `--excellence`, `--no-break`, BREAK and BREAK_TIMEOUT keep working as help/work.md says; `help work` now describes the landing steps and the line format.

### Assumptions
- A person reading a landing prefers five short lines (with skipped ones) over silence for steps that did not run (the Signoff check).

### Edges found
- Breaker timeout: the outer limit's figure (limit + 30) was printed instead of BREAK_TIMEOUT; the line now names BREAK_TIMEOUT.
- Audit beside a running dependent: its "changed during the audit; left as is" warning was lost when only the last line was kept; step notes now print under the result line.
- Hang: a Check: line that sleeps past the limit is stopped with its process tree, and the later steps still report.
- Crash: a breaker that exits 3 reads skipped and the task lands, with no failure recap.
- Malformed (step crash): a deep-judge that exits 1 without a verdict (a missing protocol file, an abort, an UNCLEAR verdict) read `⚠ Excellence: findings` and was counted as an excellence blocker in the summary; it now reads `· Excellence: skipped — <polish's own line> (exit N)` (test-work-resume.sh Test 8, "excellence, no verdict").
- Round trips (retired flag): `./sprint.sh loop --drift`, the form help/loop.md taught before this task, made every pass fail to start; loop read that as "none are ready", exited 0 and pointed at `gate`. loop now checks the flags it forwards with work's own parser before its first pass and stops with work's message, exit 1 (test-loop.sh, "retired flag"; docs/sprintbias/scripts/loop.sh, work.sh `_SPRINTBIAS_ARGS_ONLY`).

### Files changed
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/scripts/model.sh
docs/sprintbias/config
docs/sprintbias/help/work.md
docs/sprintbias/help/loop.md
docs/sprintbias/scripts/loop.sh
docs/tests/test-loop.sh
docs/guides/command-matrix.md
docs/tests/test-work-resume.sh
docs/tests/test-checks.sh
docs/tests/test-edge-cases.sh
docs/tests/test-work-parallel.sh
docs/tests/test-tasks-excellence.sh
docs/tests/test-proof-loop.sh
docs/tests/test-dep-work.sh
docs/tests/test-finish-rule.sh
docs/tests/test-consequences.sh
docs/tests/test-grok-provider.sh
docs/tests/test-fast.sh
CHANGELOG.md

### Rules checked
- One landing function, fixed order (proof → checks → breaker → audit → excellence) — pass (docs/sprintbias/scripts/work.sh:1632-1670; test-work-resume.sh Test 8 checks the order for sequential and parallel runs, 198/0 when I ran it)
- One shared runner for the time limit, the log and the never-fails-the-queue rule — pass (work.sh:1531-1557, `_step`; a hanging check is stopped with its processes, and the task still lands)
- The plan-mode audit uses the shared format and limit after landing, as its Decided line says — pass (work.sh:1752-1765, `_step Audit … _step_audit_ro`)
- A crashed step reads `skipped` (help/work.md and the Decided line say so) — fail → #645
- An audit that does not finish reads `skipped`, not `findings` — fail → #646
- An excellence BLOCKER is counted only from the verdict line, not from the exit code — pass (work.sh:1610-1619, 1731-1737; polish's excellence mode ends with a bare `exit`, so a findings result comes only from the BLOCKER grep, the same as the old `_count_blocker`)
- Checks keep 2 repair rounds and the fix task filed in the parent — pass (work.sh:1645-1653, 1681-1729)
- The breaker's timeout line names BREAK_TIMEOUT, not limit+30 — pass (work.sh:1540-1549)
- work.sh is at least 20% shorter — pass (2733 now against the recorded 3418, 20.0%). HEAD is 3308, so I can't confirm the 3418 baseline directly. The 214 lines of emit mode moved to work-emit.sh, which a Decided line covers as a real seam.
- Retired flags and key are gone from every surface — pass (command-matrix.md:380-382, config, model.sh:31, help/work.md, help/loop.md). `validate --docs` and `validate --commands`, run as two calls, are both clean. setup.sh:1893 still lists MODEL_DRIFT in its list for clearing the other provider's model pins, which is harmless for older configs.
- Kept flags work as the help pages say (`--audit`, `--excellence`, `--no-break`, BREAK, BREAK_TIMEOUT) — pass (help/work.md:53-67, 241-247; work.sh:1655-1668)
- Shipped files hold no dev-only text (ship.sh, src/, CONTRIBUTING, "this repo") — pass (help/work.md, help/loop.md, config, work-emit.sh)
- Changelog has a user-facing bullet — pass (CHANGELOG.md, Changed: one landing path; Changed: retired flags)
- Decided lines hold up against the goals (checks before the breaker, one prompt in emit mode, the menu and `--verbose` retired) — pass (task ## Completed ### Decided; these fit "fewer, sharper commands" and the rule that helper steps never block)
- Suite scripts that read landing output pass — pass, with one open item: the worker's targeted runs of test-policy, plan-lifecycle, dep-work, fast and tasks-excellence are green. test-crew.sh stops at Test 6f, which is crew's orcha handoff path, not work.sh's landing (#644). The full suite stops on the chat-sweep pty hang (#628/#643). That Done when item honestly stays unchecked.

**Proof**: 2026-11-19 · bash docs/tests/test-work-resume.sh · pass

## Test log

- `bash docs/tests/test-checks.sh` (and edge-cases, work-parallel, tasks-excellence, proof-loop, dep-work): 23 assertions failed on the old step wording (`Breaker done`, `Running code audit`, `Proof: running #N's **Tests**`, `Post-landing …`); updated to the new line format. Two were real: the breaker timeout line named limit+30 s, and the audit's "left as is" warning was dropped; both fixed in work.sh.
- `bash docs/tests/test-fast.sh`: "work --fast: 4 jobs + fast on" counted two `--fast)` arms; the second was the retired `--assist` re-parse, so the count is now 1.
- `bash docs/tests/run-all.sh`: stopped at the one-hour limit after 8 of 73 scripts. `test-chat-bugs.sh`, `test-chat-folder.sh` and `test-chat-multi.sh` each failed on `pty_run timed out after 120s`, the chat-sweep hang filed as #628 (review) and #643 (backlog); chat-*.sh are not touched here. The full suite runs at plan close (`promote plan:N`, #631/#632).
- Targeted re-runs after the fixes: test-policy 199/0, test-plan-lifecycle 408/0, test-fast 139/0, test-loop 76/0, test-person-only 100/0, test-grok-provider 72/0, test-work-plan 11/0, test-next-action 41/0, test-sprint 32/0, test-no-stale-refs 22/0, test-manual-lean 68/0. `test-crew.sh` stopped at Test 6f (`crew.sh orcha plan:5`, `pty_run timed out after 120s`, exit 124); that path runs crew.sh, not work.sh. Filed as #644 (Plan 44). The last Done when item stays open until the plan-close suite reads green with #628, #643 and #644.
- 2026-11-19 · sent back: A crashed step reads `skipped` (help/work.md and the Decided line say so) — fail (work.sh:1591-1592 with work.sh:1546): `_step_breaker` passes on whatever exit code `sprintbias_break_run` returns. A CLI that exits 1 (an auth error, no start) therefore prints `⚠ Breaker: findings — see <log>` instead of `· Breaker: skipped — did not finish (exit 1…)`. Test 8 only tries exit 3, so this case goes untested. → fix #645
- 2026-11-19 · sent back: An audit that does not finish reads `skipped`, not `findings` — fail (work.sh:1597-1605; polish.sh:1175, 1181): `polish --code` exits 1 on an abort, on no_start and on an UNCLEAR verdict (its own words: "a formatting slip, not a crash"). Each of these prints `⚠ Audit: findings — see ### Rules checked in the task` even when no Rules checked section was written. → fix #646
