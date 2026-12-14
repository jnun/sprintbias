# Task 911: Retire the polish step; the plan's test task replaces it

**Feature**: none
**Created**: 2026-12-11
**Plan**: 71
**From plan**: none
**Depends on**: 918, 922
**Dependents**: 921
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-plan-close.sh, bash docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

## Problem

Once the plan's test task (#918) runs every member's tests and the full suite,
and the fix pass (#922) handles every failure, polish has nothing left to do.
Its per-area fixing lanes, the snapshot, undo and restore of a lane's edits, the
repair rounds, the second suite run and the pass stamp are a second way to close
a plan. Plan 67's close shows the cost: 25 minutes of fixing lanes and a
14-minute repair session between two suite runs. Code nothing needs still costs
every reader, and two close paths drift apart. Delete it.

## Done when (automated)

- [x] `work plan N` and a queue `work` end once the plan's test task lands: `pipeline.sh` has no polish stage, and the run summary names the test task's result and the fix tasks it filed. `bash docs/tests/test-work-plan-close.sh`
- [x] `ship plan:N` reads the test task's Proof line in place of the `docs/tmp/polish-plan-N.pass` stamp, and runs no polish pass. `bash docs/tests/test-work-plan-close.sh`
- [x] The `polish` command retires: `polish.sh`, its registry row, `help/polish.md` and `polish-lib.sh` are removed. Whatever #918 and #922 still use moves to `signoff-lib.sh`, beside `sprintbias_fix_pass`. `grep -rn` finds no caller of a removed function under docs/sprintbias/ or docs/tests/. `bash docs/tests/test-commands.sh`
- [x] The breaker runs at landing on every task, plan members included. BREAK defaults to `on`, `off` skips it, and the `plan` value retires. It is a fresh session, never the builder's resumed one. It attacks real use first, then the edge-case classes, and writes each probe and repro test under `$SPRINTBIAS_SCRATCH`. The breaker fixes defects in its own task's files, and adds a repro test to the project only when that test guards a defect it fixed. Each failing case outside its task's files goes to `sprintbias_fix_pass` (#922) with its repro command, expected and actual results. The "fixed too, as deep as a solid result needs" line is removed. `bash docs/tests/test-policy.sh`
- [x] `test-polish-lanes.sh` and `test-polish-routing.sh` are deleted. Each check they hold for code that remains moves to `test-work-plan-close.sh`. `bash docs/tests/test-work-plan-close.sh`
- [x] The breaker runs by hand through `ship`: a `**Breaker**: not run` line reads as unchecked, so `./sprint.sh ship <id>` runs the breaker on it again, and ship's emit mode prints the breaker prompt itself. Every not-run stamp and hint names `./sprint.sh ship <id>`. `bash docs/tests/test-promote-break.sh`
- [x] `BREAK` takes `on` or `off`: `./sprint.sh config set BREAK plan` is refused with that message, and a project whose config still holds `BREAK=plan` reads it as `on`. `bash docs/tests/test-config.sh`
- [x] `help work`, `help ship`, `help plan`, the manual, `docs/guides/command-matrix.md`, `test.md` and `CONTRIBUTING.md` describe one close: members land, the test task runs, and failures go to the fix pass. `bash docs/tests/test-docs.sh` and `bash docs/tests/test-commands.sh`

## Signoff (human)

None: tests prove every outcome.

## Notes

- Decided: polish retires entirely, both the command and the stage, because the test task and the fix pass do its job in one path (person's call, 2026-12-13: the test task replaces a separate polish step).
- Decided: one task deletes polish after the test task works, so the old path keeps running until its replacement is proven.
- Decided: the breaker is the one adversarial pass, and plan 70's separate read-only analyzer and its finding router are dropped. The fresh session, scratch-only probes and repro-carrying findings came from that design. Every finding outside the task reaches the one fix pass, so there is no second routing rule.
- Consequence: plan members get the landing breaker under BREAK=on in place of polish's plan-wide lanes, so a plan still gets an adversarial pass, one per task, side by side. BREAK=off skips it, as today.
- Consequence: two test scripts leave the suite, and plan close loses its second suite run, its lanes and its undo.
- Consequence: the hand-run breaker moves from `polish --break <id>` to `./sprint.sh ship <id>`, which already runs the breaker on any task it could close, was `polish --break`, because `polish --break` is the only standalone breaker route and the breaker's not-run stamps and ship's emit hint name it. A not-run line reads as unchecked, so the next ship retries it with no new flag.
- Consequence: `BREAK` keeps two values, `on` (default) and `off`, was `plan` (default), `on`, `off`, because the `plan` value meant "polish breaks the plan", which no longer exists. An old `BREAK=plan` in a project's config reads as `on`, so no install breaks on upgrade.
- Decided: the breaker's flaky-test line routes through `sprintbias_fix_pass` too, in place of `newbug "Flaky test: …"`, because #922 makes a flaky test a fix task and the breaker keeps one routing rule.
- Decided: the optional suite summary contract in `help/polish.md` moves to `help/work.md`, and `test.md` points there, because `help polish` leaves with the command and `test.md` names it.
- Decided: `--safe` and `--no-break` keep their meaning in `work` and `ship` minus the polish pass they also skipped, because the flags still govern the breaker and code changes.
- Decided: every test that drives polish today (`lib-promote-break.sh`, `test-work-pipeline-repair.sh`, `test-edge-cases*.sh`, `test-fast.sh` and the rest the grep finds) drops its polish cases or moves the ones for code that remains into `test-work-plan-close.sh`, because the plan adds no new test script.

## References

docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/pipeline.sh (Stage 4: polish what landed)
docs/sprintbias/scripts/ship.sh (sprintbias_polish_fresh, the polish stamp)
docs/sprintbias/scripts/work.sh (_post_land Breaker step, _break_this)
docs/sprintbias/lib.sh (sprintbias_break_mode, sprintbias_break_rule)
docs/sprintbias/help/_registry, docs/sprintbias/help/polish.md, docs/sprintbias/help/work.md, docs/sprintbias/help/ship.md
DOCUMENTATION.md, docs/guides/command-matrix.md, CONTRIBUTING.md
docs/tests/test-polish-lanes.sh, docs/tests/test-polish-routing.sh, docs/tests/test-work-plan-close.sh
docs/sprintbias/guides/audit.md, docs/sprintbias/guides/test.md (## Edge cases)

## Grounding

**Touching:** docs/sprintbias/scripts/polish.sh (removed), docs/sprintbias/scripts/polish-lib.sh (removed), docs/sprintbias/help/polish.md (removed), docs/tests/test-polish-lanes.sh (removed), docs/tests/test-polish-routing.sh (removed), docs/tests/test-promote-break-fix.sh (removed), docs/tests/lib-promote-break.sh (removed), setup.sh, README.md, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/gate-to-next.sh, docs/sprintbias/scripts/config.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/lib.sh, docs/sprintbias/default.conf, sprint.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/work.md, docs/sprintbias/help/ship.md, docs/sprintbias/help/plan.md, docs/sprintbias/help/config.md, docs/sprintbias/help/proof.md, docs/sprintbias/help/newtask.md, docs/sprintbias/guides/test.md, docs/sprintbias/guides/build.md, docs/sprintbias/guides/crew.md, docs/sprintbias/guides/provider-capabilities.md, docs/sprintbias/ai/crew-setup.md, DOCUMENTATION.md, GETSTARTED.md, CONTRIBUTING.md, CHANGELOG.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/tests/test-work-plan-close.sh, docs/tests/run-all.sh, docs/tests/lib-promote-break.sh, docs/tests/lib-promote.sh, docs/tests/test-promote-break.sh, docs/tests/test-promote-break-fix.sh, docs/tests/test-promote-plan.sh, docs/tests/test-config.sh, docs/tests/test-policy.sh, docs/tests/test-docs.sh, docs/tests/test-commands.sh, docs/tests/test-work-pipeline-repair.sh, docs/tests/test-edge-cases.sh, docs/tests/test-edge-cases-caps.sh, docs/tests/test-edge-cases-signoff.sh, docs/tests/test-fast.sh, docs/tests/test-crew.sh, docs/tests/test-grok-provider.sh, docs/tests/test-next-action.sh, docs/tests/test-proof.sh, docs/tests/test-run-all-summary.sh, docs/tests/test-run-journal.sh, docs/tests/test-setup-guard-update.sh
**Uses:** docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/plan-check.sh, docs/tests/lib-work-stub.sh, docs/tests/test-human-test.sh
**Sources:** `CONTRIBUTING.md` (change steps: a retired command updates every surface), `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surfaces cross-check), `docs/guides/running-tests.md` (test ladder; names polish), `docs/guides/provider-reality.md` (emit and subagent behavior)
**Standards:** `CONTRIBUTING.md` → ## Making a change, step 3 (a retired command leaves `_registry`, its help page, the manual and the command matrix together); `docs/sprintbias/guides/doc-style.md` → ## Instructions (the rewritten breaker rule); `docs/sprintbias/guides/build.md` → ## Session result (the breaker's JSON result stays as it is)
**Terms:**
- None.
**Conflicts:**
- `polish --break <id>` is the only standalone breaker command; the breaker's not-run stamps (`sprintbias_break_run`, `sprintbias_break_signoff` in `lib.sh`), ship's emit hint and `guides/crew.md` name it → the hand-run route moves to `./sprint.sh ship <id>` (Consequence in ## Notes).
- `config set BREAK` accepts `plan`, and existing project configs may hold `BREAK=plan` → `plan` is refused on set and read as `on` (Consequence in ## Notes).
- The breaker rule files flaky tests with `newbug`, and #922 makes every flaky test a fix task → the breaker sends it to `sprintbias_fix_pass` (Decided in ## Notes).
- `test.md` points at `help polish` for the suite summary contract → the contract moves to `help work` (Decided in ## Notes).
- `docs/guides/running-tests.md` says `ship plan:N` runs polish; it is a policy doc → Doc follow-up for #887, which brings it in step.
- `docs/project.md` may name polish in its map → it does not (checked); no follow-up.
- Done when names `test.md` among the docs to bring in step, and `test.md` is a policy doc that stays as written → its one polish line (## Proving work, `help polish` for the suite summary) goes under ### Doc follow-ups, and the summary contract moves to `help work`. `build.md` ## Session result names "a polish audit" → Doc follow-up too.
- `work --safe` only steered polish → it retires with polish (Consequence in ### Decided).
- Four maintainer guides outside this task's surfaces (`field-trial.md`, `grok-provider-tier.md`, `claude-provider-tier.md`, `docs/tests/user-testing.md`) describe polish → filed as #928.

## Questions

**Status: READY**

### Already complete
- The breaker already runs as a fresh session (`sprintbias_break_run` → `_sprintbias_break_exec`, never a resume) and already sets `$SPRINTBIAS_SCRATCH` to `docs/tmp/scratch/break-<id>/` (`sprintbias_scratch`).
- `BREAK=off` already skips the breaker (`sprintbias_break_mode`, `_post_land` Breaker step in `work.sh`).
- `sprintbias_fix_pass` and the plan's test task do not exist yet: #922 and #918 build them.

### Remaining work
- Remove the polish stage from `pipeline.sh` (Stage 4 and the polish sign-off lines) and end the run on the test task's result and its fix tasks.
- `ship plan:N`: read the test task's Proof line in place of `sprintbias_polish_fresh` and the `polish-plan-N.pass` stamp.
- Delete `polish.sh`, `polish-lib.sh`, `help/polish.md`, the `_registry` row and `cmd_polish` in `sprint.sh`; move what #918 and #922 still call into `signoff-lib.sh`.
- `BREAK`: default `on`, values `on`/`off`, `plan` read as `on`; `sprintbias_break_task` drops the plan rule; `work.sh` breaks plan members at landing.
- Rewrite `sprintbias_break_rule`: real use first, then edge classes; probes under `$SPRINTBIAS_SCRATCH`; fix only its own task's files; outside failures and flaky tests to `sprintbias_fix_pass` with repro, expected and actual; drop the "fixed too, as deep as a solid result needs" line.
- Re-point every `polish --break` stamp and hint to `./sprint.sh ship <id>`; a not-run line reads as unchecked in `sprintbias_break_signoff`.
- Delete the two polish test scripts; move their checks for remaining code into `test-work-plan-close.sh`; drop polish cases from the other tests.
- Update help, manual, GETSTARTED, command matrix, test.md, crew.md, CONTRIBUTING.md and CHANGELOG.md to the one close.

### Questions for the developer
None — task is fully defined.


## Test log

- `bash docs/tests/test-work-plan-close.sh` Test 13: "claude-code: the breaker fans out (missing: OWN fresh subagent)" — the moved fixture task had no test script, so ship skipped its breaker; the fixture now names `docs/tests/test-41.sh`, and it passes.
- `bash docs/tests/test-docs.sh`: "undocumented --safe — parsed by the script, absent from help" — the refusal moved from pipeline.sh to sprint.sh `cmd_work`, the retired-flag home; it passes.
- `bash docs/tests/test-run-journal.sh`: "the event list names plan_tests_failed" — the event list now names it; it passes.

## Completed

**Summary**: `polish` is gone: a plan closes on its test task and the fix pass, the breaker runs at every task's landing (BREAK `on`/`off`) and by hand through `ship <id>`, and its failures outside its own task's files reach the fix pass through a new `### Outside failures` section.

### Decided
- Consequence: plan members get the landing breaker under BREAK=on in place of polish's plan-wide lanes, so a plan still gets an adversarial pass, one per task, side by side. BREAK=off skips it, as today.
- Consequence: two test scripts leave the suite (`test-polish-lanes.sh`, `test-polish-routing.sh`), and plan close loses its second suite run, its lanes and its undo. Their checks on code that remains (the no-nesting spawn-site guard, the chain worker's report-back) moved to `test-work-plan-close.sh` Tests 13 and 14.
- Consequence: the hand-run breaker moves from `polish --break` to `./sprint.sh ship <id>`, was `polish --break`, because `polish --break` is the only standalone breaker route and the breaker's not-run stamps and ship's emit hint name it. A not-run line reads as unchecked, so the next ship retries it with no new flag; ship's emit mode prints the breaker prompt itself.
- Consequence: `BREAK` keeps two values, `on` (default) and `off`, was `plan` (default), `on`, `off`, because the `plan` value meant "polish breaks the plan", which no longer exists. An old `BREAK=plan` reads as `on`; `config set BREAK plan` is refused.
- Consequence: the glossary term **breaker** in `DOCUMENTATION.md` now reads "a fresh session that tries to break each task as it lands, plan members included; it fixes defects in the task's own files and sends each failure outside them to the fix pass", was "one per area in a plan's polish pass", because polish's areas are gone.
- Consequence: `work --safe` retires, was "polish reports and files, changes no code", because it only steered polish; typed, it prints `work --safe is retired: use ./sprint.sh work --no-break` and exits 1, the retired-flag form `ship --audit` uses.
- Consequence: `./sprint.sh polish` prints `polish is retired: use ./sprint.sh work plan N (its test task) or ./sprint.sh ship <id> (the breaker)` and exits 1, was the polish command; the registry row and `help polish` are gone, and `setup.sh` removes `polish.sh`, `polish-lib.sh` and `help/polish.md` from an install on update.
- Consequence: a task file gains a `### Outside failures` section under ## Completed, written by the breaker (`- \`<repro command>\` — expected: …; actual: …`) and marked `→ #N` once the fix pass files it, was none (the breaker filed with `newtask`/`newbug` itself), because every failure outside the task reaches the one fix pass and the breaker's JSON result stays as build.md ## Session result defines it.
- Consequence: a `work` run's sign-off list gains a `Plan tests:` block naming each test task's result and the fix tasks it filed this run, and its ready line reads `plan N: test task #T passed → ./sprint.sh ship plan:N`, was `plan N: polished, suite green → …`.
- Decided: the breaker hands outside failures to the harness through `### Outside failures` lines, and `sprintbias_break_route` (signoff-lib.sh) calls `sprintbias_fix_pass` after every headless breaker and at the start of ship's breaker step, because an agent session cannot call a shell function, and a section the harness reads stays idempotent (a marked line is skipped) and covers emit mode.
- Decided: the repro command must run from the project root without `$SPRINTBIAS_SCRATCH`, because the scratch folder is removed when the breaker ends and the fix task's **Tests** is that command.
- Decided: outside failures file among the plan's other members (`--among`), and a task in no plan files a standalone fix task and bug report, because the fix pass already owns that routing.
- Decided: the breaker's flaky-test line routes through `sprintbias_fix_pass` too (an `actual: flaky: …` line), in place of `newbug "Flaky test: …"`, because #922 makes a flaky test a fix task and the breaker keeps one routing rule.
- Decided: `sprintbias_break_signoff` moved from lib.sh to signoff-lib.sh beside the fix pass, and lib.sh loads signoff-lib.sh lazily (`_sprintbias_signoff_lib`) for the breaker's routing, because lib.sh sits at its 6000-line cap.
- Decided: `sprintbias_plan_live_member` moved to signoff-lib.sh; polish's suite runner (`_sb_polish_suite`, `_sb_polish_runall`, `_sb_polish_flaky_*`, `SB_NO_SUITE*`) was deleted, because the test task runs the suite through `sprintbias_suite_failures`.
- Decided: the optional suite summary contract moved from `help/polish.md` to `help/work.md` (## The full suite), because `help polish` leaves with the command.
- Decided: `--no-break` keeps its meaning in `work` and `ship` minus the polish pass it also skipped.
- Decided: ship keeps closing a task an earlier version stamped `**Overwritten**:` without its tests, because a project upgrading mid-plan may still hold one, and holding it would hold back the work that replaced it.
- Decided: `test-promote-break-fix.sh` and `lib-promote-break.sh` were deleted with the polish scripts, because every case drove polish's lanes.

- Decided: the maintainer guides outside this task's surfaces (`field-trial.md`, `grok-provider-tier.md`, `claude-provider-tier.md`, `docs/tests/user-testing.md`) are out of scope, because they are not on the project map's sources of truth; filed as #928.
- Decided: `test-no-stale-refs.sh`'s two failures (the fix pass's `blocked/` loop from #922, "has landed" in the test task's Problem from #918) are out of scope, because they sit in #922's and #918's code; filed as #930. This task's own "landed" wording in pipeline.sh now reads "every member in review".
- Decided: `test-work-pipeline-repair.sh` was deleted too, because every case drove polish's lanes, repairs or undo.
- Decided: the journal's event list in lib.sh names `plan_tests_failed` (#918 writes it), because `test-run-journal.sh` checks every written event is listed; one line.
- Decided: the dead `BREAK=plan` hold branch in `_sprintbias_held_ids` (lib.sh) was deleted, because `sprintbias_break_mode` no longer returns `plan`.

Checks run: `bash docs/tests/test-work-plan-close.sh` (129 passed), `bash docs/tests/test-commands.sh` (every command surfaced), `bash docs/tests/test-policy.sh` (349), `bash docs/tests/test-promote-break.sh` (24), `bash docs/tests/test-config.sh` (119), `bash docs/tests/test-docs.sh` (clean); neighbors for code this changed: test-promote (117), test-run-journal (106), test-work-pipeline (17), test-work-plan-close-stop (10), and the migrated scripts below, each green alone: promote-plan 40, promote-plan-members 36, edge-cases-signoff 85, edge-cases 66, edge-cases-caps 89, command-matrix-smoke 132, crew 349, crew-up 116, fast 135, files-only 67, help-resolve 73, next-action 34, profile 341, proof 199, run-all-summary 37, setup-detection 238, setup-guard-update 25, human-test 160, grok-provider 229, pipeline-bounds 23, pipeline-lock 18, cost-plan 37, cost-rounds 6, landing-path 31, work-parallel 156, work-parallel-plan 131, dep-work 132, dep-work-order 11, ai-stub 52, promote-hold 29, manual-lean 114. `test-no-stale-refs.sh`: 35 passed, 2 failed, both #930. Every touched script parses under /bin/bash 3.2; `grep -rnw` finds no caller of a removed function under docs/sprintbias/ or docs/tests/.

What each new check guards:
- test-work-plan-close.sh Test 12 (#911 lines): a second close path (polish lanes, a second suite run) running after the test task landed; a sign-off that hides the test task's fix tasks; ship plan:N running polish beside the test task.
- test-work-plan-close.sh Tests 13–14 (moved from test-polish-lanes.sh): a fan-out worker, the breaker's emit prompt from `ship <id>` included, spawning without the no-nesting rule (Grok nesting depth one); a chain worker relaunching in place of reporting back.
- test-promote-break.sh: a plan member skipping the breaker; `BREAK=plan` breaking nothing after upgrade; a not-run line blocking a retry; a crash stacking a second Breaker line; emit naming the retired `polish --break`; an outside failure never reaching the fix pass, or filed twice.
- test-config.sh: `config set BREAK plan` accepted with no meaning; an old `BREAK=plan` reading as anything but on.
- test-policy.sh: the breaker rule losing real use first, scratch probes, the fix-pass route, or regaining `newbug` or "as deep as a solid result needs".

### Assumptions
- None.

### Edges found
- Round trips: an outside-failure repro command with quotes, `|`, `[x]*` and an em dash routes whole into the fix task's **Tests** (checked by hand under bash 3.2).
- Again and after: a second `sprintbias_break_route` on the same file files nothing new (each line is marked `→ #N`); a second ship after a breaker crash replaces the not-run line in place of stacking a second.
- Again and after: an older project config holding `BREAK=plan` reads as `on`.
- Malformed (breaker): a fenced example of `### Outside failures`, or one outside ## Completed, filed a fix task for its sample command and was rewritten `→ #N`; `sprintbias_break_route` now reads only the section after ## Completed and outside fences, as the Proof readers do (test-promote-break.sh Test 5).
- Neighbors (breaker): `docs/guides/command-matrix.md` still said ship breaks "once per task in no plan", and provider-reality.md KK-46/KK-50 listed `polish` among live sessions; reworded.

### Rules checked
- Done when met by the change, Proof passed — pass (docs/sprintbias/scripts/ship.sh:955; **Proof** re-run by the breaker)
- Each Decided: line holds against the sources of truth — pass (docs/sprintbias/lib.sh:871, docs/sprintbias/scripts/signoff-lib.sh:598)
- Each test names the failure it guards — pass (docs/tests/test-promote-break.sh Test 5, `# guards (breaker on #911)`)
- Scratch work stays in docs/tmp — pass (docs/sprintbias/lib.sh:136 `sprintbias_scratch`)
- Fix each bug in the code this task changed — fail, fixed (docs/sprintbias/scripts/signoff-lib.sh:716 `_SB_OUTSIDE_AWK`)

### Doc follow-ups
- `docs/sprintbias/guides/test.md` — ## Proving work's full-suite bullet points at `./sprint.sh help polish` for the optional summary; it should point at `./sprint.sh help work` (the full-suite paragraph), because `help polish` is gone (#911); #927 brings test.md in step.
- `docs/sprintbias/guides/build.md` — ## Session result lists "a polish audit" among sessions that return a decision; drop it, because polish is retired (#911).
- `docs/guides/running-tests.md` — lines 44 and 73 say `ship plan:N` runs polish and that polish waits on the full run; it should say the plan's test task runs the suite (#887 brings it in step).

### Files changed
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/help/polish.md
docs/sprintbias/scripts/signoff-lib.sh
docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/scripts/flaky-lib.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/gate-to-next.sh
docs/sprintbias/scripts/config.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/profile.sh
docs/sprintbias/lib.sh
docs/sprintbias/default.conf
docs/sprintbias/help/_registry
docs/sprintbias/help/work.md
docs/sprintbias/help/ship.md
docs/sprintbias/help/plan.md
docs/sprintbias/help/config.md
docs/sprintbias/help/proof.md
docs/sprintbias/help/newtask.md
docs/sprintbias/guides/crew.md
docs/sprintbias/guides/provider-capabilities.md
docs/sprintbias/ai/crew-setup.md
sprint.sh
setup.sh
DOCUMENTATION.md
GETSTARTED.md
README.md
CHANGELOG.md
docs/guides/command-matrix.md
docs/guides/provider-reality.md
docs/tests/test-polish-lanes.sh
docs/tests/test-polish-routing.sh
docs/tests/test-promote-break-fix.sh
docs/tests/lib-promote-break.sh
docs/tests/test-work-pipeline-repair.sh
docs/tests/test-work-plan-close.sh
docs/tests/test-promote-break.sh
docs/tests/test-config.sh
docs/tests/test-policy.sh
docs/tests/test-docs.sh
docs/tests/lib-promote.sh
docs/tests/test-promote-plan.sh
docs/tests/test-promote-plan-members.sh
docs/tests/test-edge-cases-signoff.sh
docs/tests/test-edge-cases-caps.sh
docs/tests/test-work-pipeline.sh
docs/tests/test-work-plan-close-stop.sh
docs/tests/test-work-pipeline-lock.sh
docs/tests/lib-work-parallel.sh
docs/tests/test-work-landing-path.sh
docs/tests/test-dep-work-order.sh
docs/tests/test-dep-work.sh
docs/tests/test-work-cost-plan.sh
docs/tests/test-work-pipeline-bounds.sh
docs/tests/test-work-cost-rounds.sh
docs/tests/lib-work-stub.sh
docs/tests/test-fast.sh
docs/tests/test-next-action.sh
docs/tests/test-files-only.sh
docs/tests/test-command-matrix-smoke.sh
docs/tests/test-help-resolve.sh
docs/tests/test-crew.sh
docs/tests/test-crew-up.sh
docs/tests/test-profile.sh
docs/tests/test-proof.sh
docs/tests/test-run-journal.sh
docs/tests/test-run-all-summary.sh
docs/tests/test-setup-detection.sh
docs/tests/test-setup-guard-update.sh
docs/tests/test-human-test.sh
docs/tests/test-grok-provider.sh
docs/tests/test-ai-stub.sh
docs/tests/test-promote-hold.sh
docs/tests/test-rules-checked.sh
docs/tests/lib-session-handoff.sh
docs/tests/test-work-parallel-plan.sh
docs/tests/run-all.sh

**Proof**: 2026-12-13 · bash docs/tests/test-work-plan-close.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-promote-break.sh · pass

**Breaker**: 14 cases tried · 1 fixed · 0 filed — fenced `### Outside failures` examples no longer file fix tasks; two stale doc lines reworded · $1.85
