# Task 617: The test suite is audited top to bottom and cut to fewer, simpler scripts

**Feature**: none
**Created**: 2026-11-17
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 524, 683-686, 688, 689
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

The platform suite has grown to 75 `test-*.sh` scripts plus 9 helpers and smokes, 24,365 lines in all (2026-11-27), one or more per task, and `promote plan:N` runs all of it at every sign-off. Some scripts guard a single past record instead of behavior (`test-plan41-checks-consequence.sh` checks one archived plan's Decided line), some are near copies (`test-create-{task,bug,feature,idea}.sh`), and several pairs build the same fixtures (`test-proof-loop` / `test-proof-command`, the `test-chat-*` three, `test-crew` / `test-crew-up`, `test-promote` / `test-promote-hold`). Each one costs run time at sign-off and context for every agent that reads it. Lean to fewer, simpler and cleaner: a check earns its place by guarding behavior a user relies on.

## Done when (automated)

- [x] Every script under `docs/tests/` is timed in one sequential pass with the checkout to itself, and the per-script times are recorded under ## Completed, slowest first, with the script count, line count (`cat docs/tests/*.sh | wc -l`) and total wall time as the baseline (`bash docs/tests/run-all.sh -j 1`)
- [x] Each script is kept, merged or deleted, with one `- Decided:` line apiece under ## Completed. A script that guards a record, a one-off task or a duplicated case is deleted; scripts that share fixtures merge into one per command or concern; a kept script drops checks another script already makes. The cut suite passes (`bash docs/tests/run-all.sh`)
- [x] The suite ends with fewer scripts and fewer lines than the baseline, and a sequential run is faster than the baseline, all three recorded under ## Completed (`bash docs/tests/run-all.sh -j 1`)
- [x] Every behavior a deleted check covered is still covered by a kept check (its `- Decided:` line names the kept script), or the line says why the behavior needs no test; each `## Known edges` entry in `docs/project.md` still names a script that holds its case (`bash docs/tests/run-all.sh`)
- [x] No **Tests** line in an open task names a missing script: `./sprint.sh validate` prints no `Tests issues` line
- [x] No backticked or plain `docs/tests/*.sh` path in open tasks (backlog/, next/, doing/, review/), `docs/guides/running-tests.md`, `docs/project.md` or `CONTRIBUTING.md` names a missing script: `for f in $(grep -ohE 'docs/tests/[A-Za-z0-9_.-]+\.sh' docs/tasks/{backlog,next,doing,review}/*.md docs/guides/running-tests.md docs/project.md CONTRIBUTING.md | sort -u); do [ -f "$f" ] || echo "$f"; done` prints nothing
- [x] `docs/sprintbias/guides/test.md` states the rule for new tests as one rule-format bullet: a new test comes from a real failure (a `- fail:` line from a person, a breaker case, a bug report) and names it, never from a guess about what might break (`grep -n "real failure" docs/sprintbias/guides/test.md`, then `bash docs/tests/test-policy.sh` and `bash docs/tests/test-rules-checked.sh`)

## Signoff (human)

- Read the keep/merge/delete list under ## Completed and confirm the suite still guards each behavior you rely on.

## Notes

- Run it with no `work` or `promote` run going in the checkout, so the timings and results are clean (CONTRIBUTING.md, Tracking our own work).
- Sleeps that add up are mostly stub processes that get killed (`sleep 300`, `sleep 1200`), not waits; the timed pass shows the real cost. A real wait (polling, ticker checks) is the place to speed up.
- Shared setup belongs in one fixture helper only if it lets more scripts shrink than it adds lines.
- `run-all.sh` already prints `· Ns` per script and writes `docs/tmp/run-all-times`; `-j 1` makes the pass sequential.
- Decided: the baseline is measured at work time, not fixed in this file, because the suite grew from 66 to 75 scripts between writing and gating, and the other plan 46 tasks still add and change scripts.
- Decided: depends on every other plan 46 member that touches tests (524, 683-686, 688, 689), because 617 audits the suite they leave; cutting it first would break their **Tests** lines and the flake fixes in 688 need a green baseline.
- Decided: the reference check is a plain shell loop and `./sprint.sh validate`, not `validate --commands`, because `--commands` checks command surfaces only; `validate` already reports a **Tests** path that is missing.
- Decided: `test.md` ships, so the new rule names no repo-only path and gets one `### Changed` bullet in `CHANGELOG.md`.

## References

docs/tests/run-all.sh
docs/guides/running-tests.md
docs/sprintbias/guides/test.md
docs/project.md (## Known edges names test scripts)
docs/sprintbias/scripts/validate-tasks.sh (check_tests_field)
docs/tests/test-policy.sh
docs/tests/test-rules-checked.sh

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps, full-suite timing), `docs/project.md` (Known edges point at test scripts)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work and ## Rule format (the new rule's form); `docs/guides/running-tests.md` → unit-script contract (each kept or merged script); `docs/sprintbias/guides/doc-style.md` (wording of the test.md rule)
**Terms:**
- None.
**Conflicts:**
- The task's 66 scripts / 20,400 lines baseline is stale (75 scripts / 24,365 lines today) → the work measures its own baseline first and compares against that.
- Done when named `./sprint.sh validate --commands` to prove test references and the test.md rule, but that flag checks only command surfaces → proven by `./sprint.sh validate`, a shell loop over the docs, and a grep plus the policy tests.
- `docs/project.md` Known edges cite scripts by name → a merge or delete updates those citations in the same change.
- The work prompt keeps `test.md` as written (only a person changes a rule), but this task's Done when, written by the maintainer, asks for the new rule → the rule is added as the person's own ask, one bullet in rule format.
- `validate` names its section "Tests-field integrity", not "Tests issues" → the Done when is read as "no open task appears in that section"; closed tasks in done/ are records and stay as they are.
- The reference loop also catches paths an open task plans to write (#383 `test-work-budget.sh`, #595 `test-plan-replay.sh`) → those two stay, because they are new-script plans, not stale references; their **Tests** lines read `none` until the script exists (running-tests.md, The Tests Field: "Leave none when no script proves it yet").
**Touching:** docs/tests/, docs/guides/running-tests.md, docs/guides/provider-reality.md, docs/sprintbias/guides/test.md, docs/project.md, CONTRIBUTING.md, CHANGELOG.md, docs/tasks/backlog/, docs/tasks/review/

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- Checked: `run-all.sh` already times each script (`· Ns`, `docs/tmp/run-all-times`, `-j`), so the timed pass needs no new tooling.
- Checked: `validate-tasks.sh` `check_tests_field` reports missing **Tests** scripts (report only); nothing checks paths in running-tests.md or CONTRIBUTING.md.
- Checked: `test.md` has no rule on where new tests come from.
- Checked: the named duplicates (`test-plan41-checks-consequence.sh`, `test-create-*`, `test-proof-loop`/`-command`, `test-chat-*`, `test-crew`/`-up`, `test-promote`/`-hold`) all still exist.

### Remaining work
- Time the suite sequentially and record the baseline.
- Decide keep/merge/delete per script, cut, and record a Decided line each.
- Update references in open tasks, running-tests.md, project.md Known edges and CONTRIBUTING.md.
- Add the real-failure rule to test.md and a CHANGELOG bullet.
- Re-time and record the smaller, faster result.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-28 · proof failed: bash docs/tests/run-all.sh · exit 1 · failed all 3 runs

      Errors
        PASS: FAIL line kept
        PASS: not ok line kept
        PASS: Error line kept
      ▸ #655 100 FAIL lines: bounded at 40, one line counts the cut
        PASS: limit: FAIL line names the timeout
        PASS: Error mentions unknown
        FAIL: each handoff in the chain wakes the pool (3 handoffs 19s, start-up 2s)
        ▸ script FAIL (test-work-parallel.sh) exit=1 · 127s
        ▸ script FAIL (test-work-pipeline.sh) timed out after 400s · 401s
        See docs/guides/running-tests.md

## Completed

**Summary**: The platform suite went from 76 test scripts to 59: one deleted, 22 merged into the scripts that own their command, two stale checks of retired flags removed. The test guide now says a new test comes from a real failure.

Tests run: `bash docs/tests/run-all.sh -j 1` (59 passed, 0 failed, twice), each merged script on its own, `bash docs/tests/test-policy.sh` (206 passed), `bash docs/tests/test-rules-checked.sh` (104 passed), `./sprint.sh validate`, the reference loop from Done when.

### Baseline (2026-11-27, `bash docs/tests/run-all.sh -j 1`, before any change)

76 scripts (`test-*.sh`), 24,967 lines (`cat docs/tests/*.sh | wc -l`), suite 1619 s, wall 26 min 59 s. Two scripts failed on checks of retired flags and were rerun alone (`test-edge-cases.sh` 52 s, `test-profile.sh` 10 s, in the total). Per script, slowest first:

test-work-pipeline 136 s, test-work-landing 123, test-work-resume 94, test-session-handoff 78, test-crew 72, test-chat-folder 66, test-plan-board 55, test-proof-loop 54, test-run-all 54, test-edge-cases 49, test-dep-work 45, test-plan-lifecycle 41, test-work-parallel 40, test-checks 39, test-promote-break 39, test-promote 33, test-live-progress 26, test-command-matrix-smoke 25, test-human-test 24, test-lib-pty 23, test-proof-command 23, test-chat-bugs 22, test-person-only 22, test-start-intake 21, test-plan-think-report 20, test-policy 19, test-heartbeat 17, test-status-feedback 17, test-chat-multi 16, test-crew-up 15, test-audit-code 14, test-fast 14, test-plan-shape 14, test-run-journal 13, test-finish-rule 12, test-shell 12, test-start 12, test-learning-demos 10, test-python3-needs 10, test-five-steps 9, test-profile 9, test-rules-checked 9, test-session-result 9, test-agents 8, test-dep-graph 8, test-history 7, test-validate-tasks 6, test-ku19b-grok-stall 5, test-next-action 5, test-polish-routing 5, test-sprint 5, test-cli-hooks 4, test-consequences 4, test-help-resolve 4, test-import-doc 4, test-promote-hold 4, test-chat-stub 3, test-cleanup-tmp 3, test-run-interpret 3, test-doc-followups 2, test-done-when 2, test-grok-provider 2, test-no-stale-refs 2, test-setup-detection 2, test-create-feature 1, test-create-idea 1, test-create-task 1, test-lib-unused 1, test-open-questions 1, test-scrub-scaffold 1, test-work-plan 1, test-changelog 0, test-create-bug 0, test-manual-lean 0, test-plan41-checks-consequence 0, test-setup-handoff-default 0.

### Result

(2026-11-28, `bash docs/tests/run-all.sh -j 1`, after the cut)

59 scripts (was 76), 24,405 lines (was 24,967), suite 1348 s (was 1619 s), wall 22 min 28 s (was 26 min 59 s); 59 passed, 0 failed. Per script, slowest first:

test-work-pipeline 123 s, test-work-landing 109, test-chat 97, test-work-resume 79, test-crew 78, test-run-all 71, test-live-progress 65, test-session-handoff 63, test-proof 63, test-work-parallel 50, test-plan-board 49, test-dep-work 46, test-edge-cases 40, test-promote-break 32, test-checks 32, test-plan-lifecycle 31, test-promote 28, test-start 24, test-person-only 19, test-command-matrix-smoke 19, test-human-test 18, test-plan-think-report 17, test-policy 14, test-status-feedback 13, test-fast 12, test-audit-code 11, test-shell 10, test-run-journal 10, test-plan-shape 10, test-finish-rule 9, test-session-result 7, test-rules-checked 7, test-python3-needs 7, test-profile 7, test-learning-demos 7, test-agents 7, test-history 6, test-five-steps 6, test-validate-tasks 5, test-sprint 4, test-polish-routing 4, test-consequences 4, test-next-action 3, test-import-doc 3, test-help-resolve 3, test-create 3, test-cli-hooks 3, test-setup-detection 2, test-run-interpret 2, test-no-stale-refs 2, test-done-when 2, test-cleanup-tmp 2, test-open-questions 1, test-lib-unused 1, test-grok-provider 1, test-doc-followups 1, test-scrub-scaffold 0, test-manual-lean 0, test-changelog 0.

### Decided

- Decided: fixed `test-proof.sh` Test 6 to read `_report_human_review` from `work-lib.sh` (and `_close_cmd` through `_unfiled_gaps` from `work.sh`), because the polish pass moved the end-of-run reports into `work-lib.sh`, so the test ran an empty function and never printed the checklist header.
- Decided: fixed `test-work-parallel.sh` 2b and 2c to hold the running task until the tasks meant to run beside it have started (new stub `STUB_UNTIL_<id>`, a comma-separated list of events lines, as the breaker's `STUB_BREAK_UNTIL_<id>`), because a fixed 2- or 4-second pause lost to a seven-task launch on a loaded machine, so the side-by-side checks failed only inside the full suite.
- Decided: fixed `test-human-test.sh` sections 8 and 10 to stamp plans 11 and 13 as polished and to pin `SPRINTBIAS_MODE=emit`, because `ship plan:N --test-later` on an unstamped plan runs the polish pass, and from a person's terminal (no agent env, `claude` on PATH) that started a real AI session in the sandbox and ran past the suite's 400 s cap.

Deleted:
- Decided: delete `test-plan41-checks-consequence.sh`, because it guards one archived plan's Decided line, a record; the behavior it pinned (work.sh writes `**Checks:** failing — `, files `Fix check: `, two repair rounds; promote rewrites to `**Checks:** pass` and moves nothing on a failure) is covered by `test-checks.sh` sections 3 and 5.

Merged (the old script's cases now live in the named script):
- Decided: merge `test-create-task.sh`, `test-create-bug.sh`, `test-create-feature.sh` and `test-create-idea.sh` into one `test-create.sh`, because they were near copies (the same setup, asserts and refusals); one shared `setup KIND FOLDER TEMPLATE` keeps every case and drops about 400 lines.
- Decided: merge `test-chat-stub.sh`, `test-chat-multi.sh`, `test-chat-bugs.sh` and `test-chat-folder.sh` into `test-chat.sh`, one section per form of `chat`, because all four build the same board, stub CLI and asserts; the terminal sections skip together without script(1).
- Decided: merge `test-crew-up.sh` into `test-crew.sh` (section "crew up"), because both drive `crew.sh` in the same throwaway project.
- Decided: merge `test-promote-hold.sh` into `test-promote.sh` (section "promote-hold"), because the hold rule is promote's close path.
- Decided: merge `test-proof-loop.sh` and `test-proof-command.sh` into `test-proof.sh`, because both prove the one proof format and its two writers (the worker loop and `./sprint.sh proof`).
- Decided: merge `test-start-intake.sh` into `test-start.sh` (section "start <file|folder>"), because both drive start.sh through the same stub CLI.
- Decided: fold `test-ku19b-grok-stall.sh` into `test-plan-board.sh`'s stalled-claim block, because it seeded the same plan-board fixture; its two cases that plan-board already made (no session reads stalled, a live Claude session holds the claim) are dropped, and its six workaround cases (crew name, ~/.claude fallback, raised STALL_MIN direct and through plan check and status, malformed STALL_MIN, a fresh save) run on plan-board's board.
- Decided: merge `test-setup-handoff-default.sh` into `test-setup-detection.sh` (section "setup-handoff-default"), because both extract a fenced block from setup.sh and run it on a scratch project.
- Decided: merge `test-heartbeat.sh` into `test-live-progress.sh` (section "heartbeat"), because both prove a run's progress display.
- Decided: merge `test-lib-pty.sh` into `test-run-all.sh` (section "lib-pty"), because both test the suite's own harness (the per-script cap and the pseudo-terminal runner); its "no stray script -q" guard now exempts test-run-all.sh instead.
- Decided: merge `test-dep-graph.sh` into `test-dep-work.sh` (section "dep-graph"), because both seed the dependency glitch matrix; dep-graph keeps its own board, since its fold rewrites change the files dep-work reads.
- Decided: merge `test-work-plan.sh` into `test-work-pipeline.sh` (section "work plan N"), because both drive work's queue.
- Decided: a merged section runs in a subshell with its own counters, traps and `set` options, and adds its totals to the script's; a section from a script that ran without `set -e` starts with `set +e`, and every section reads the repo root from the script's top, because a section's `$(dirname "$0")` broke after an earlier section `cd`'d (test-setup-detection, test-dep-work).

Kept as they are, each the one script for its command or concern:
- Decided: keep `test-work-landing.sh`, `test-work-resume.sh`, `test-work-parallel.sh` and `test-work-pipeline.sh` apart, because each is 40–136 s and they run in parallel at plan close; one script would be the suite's critical path.
- Decided: keep `test-session-handoff.sh`, `test-session-result.sh`, `test-run-journal.sh`, `test-run-interpret.sh` and `test-live-progress.sh`: one session concern each (half-context note, JSON result, journal, per-profile result reader, live output).
- Decided: keep `test-plan-lifecycle.sh`, `test-plan-board.sh`, `test-plan-shape.sh`, `test-plan-think-report.sh` and `test-human-test.sh`: plan start/done, the plan views, plan check's Shape block, plan think's report and the human test; the first two already share `lib-plan-lifecycle.sh`.
- Decided: keep `test-promote.sh` and `test-promote-break.sh` apart, because promote-break is polish's per-plan breaker (39 s) and they already share `lib-promote.sh`.
- Decided: keep `test-edge-cases.sh`, and drop its five `work --audit` checks, because #685 retired `work --audit` and they failed the baseline; the one per-plan review is covered by `test-promote-break.sh` and `test-polish-routing.sh`.
- Decided: keep `test-profile.sh`, and drop `split` from its orient list, because `split` was retired (#524) and the check failed the baseline.
- Decided: keep `test-checks.sh`, `test-rules-checked.sh`, `test-policy.sh`, `test-finish-rule.sh`, `test-five-steps.sh`, `test-consequences.sh`, `test-next-action.sh`, `test-person-only.sh`, `test-done-when.sh`, `test-doc-followups.sh`, `test-open-questions.sh` and `test-scrub-scaffold.sh`: each guards one rule's carrier and reader (Check: lines, Rules checked, policy pointers, the finishing rule, the five steps, Consequences, Next lines, person-only work, Done when, Doc follow-ups, open questions, template scaffold); none repeats another's assertions (a cross-file search for repeated needle strings found only the create-script copies merged above and the ku19b cases).
- Decided: keep `test-crew.sh`, `test-agents.sh`, `test-grok-provider.sh`, `test-cli-hooks.sh` and `test-fast.sh`: crew, the agents listing, the Grok profile, hook-keeping CLI flags and fast mode.
- Decided: keep `test-chat.sh`, `test-start.sh`, `test-import-doc.sh`, `test-create.sh`, `test-history.sh`, `test-help-resolve.sh`, `test-cleanup-tmp.sh`, `test-shell.sh`, `test-status-feedback.sh`, `test-sprint.sh` and `test-validate-tasks.sh`: one per user command (chat, start, the importer, the create commands, history, help, cleanup-tmp, shell, status and plan check feedback, the router, validate).
- Decided: keep `test-setup-detection.sh`, `test-python3-needs.sh`, `test-learning-demos.sh`, `test-command-matrix-smoke.sh`, `test-manual-lean.sh`, `test-no-stale-refs.sh`, `test-lib-unused.sh`, `test-changelog.sh`, `test-polish-routing.sh` and `test-audit-code.sh`: setup's merge logic, the python3 promise, the demos, every command in emit mode, the manual's budget, rename leftovers, dead lib functions, the changelog's shape, polish's scopes and `polish --code`.
- Decided: keep `test-dep-work.sh`, `test-proof.sh`, `test-promote.sh` and `test-run-all.sh` as the merged homes above.
- Decided: keep the helpers `lib-promote.sh`, `lib-plan-lifecycle.sh`, `lib-pty.sh`, `lib-work-stub.sh` and `learn-sandbox.sh`, because each is sourced by two or more sections or scripts and shrinks them more than it adds; keep `run-all.sh` (the harness) and the three smokes (`smoke-grok-spine.sh`, `smoke-live-dual-provider.sh`, `smoke-live-plan-think.sh`), which run in tiers 2–3, not in this timed unit pass.
- Decided: no new fixture helper, because the merges reuse each family's existing setup; a shared board helper across families would add more lines than it saves.

References:
- Decided: rewrite every open-task, `docs/project.md` and `docs/guides/provider-reality.md` mention of a merged script to its new home, including run records in review/ tasks, because the reference check covers whole files; one review/ line made false by the rename (#653's "the stub test does not exist") is reworded.
- Decided: name retired scripts without their `docs/tests/` path in records (#524 and #668's deleted-file lists, #390, #651) and in the `docs/project.md` malformed-path example, because those files are gone on purpose.
- Decided: #383 and #595 keep their planned script paths (`test-work-budget.sh`, `test-plan-replay.sh`) in Done when and get **Tests**: none, because each task's job is to write that script; the reference loop prints exactly those two paths.
- Decided: #538 drops `test-loop.sh` and `loop.sh` from its Tests, Done when and Touching, because #668 retired both; #390 gets **Tests**: none and a note that #668 retired its subject, so a person rewrites or closes it.
- Decided: each `## Known edges` entry that named a script still names one that holds its case: `test-proof-loop.sh` → `test-proof.sh`, `test-promote-hold.sh` → `test-promote.sh`, `test-work-plan.sh` → `test-work-pipeline.sh`, `test-chat-multi.sh` → `test-chat.sh`, `test-heartbeat.sh` → `test-live-progress.sh`, `test-lib-pty.sh` → `test-run-all.sh`; entries that name no script are unchanged.
- Decided: `docs/guides/running-tests.md` and `CONTRIBUTING.md` need no edit, because every script they name is kept.
- Decided: the test.md rule reads "Write a new test from a real failure (a `- fail:` line from a person, a breaker case, a bug report) and name it in the test, never from a guess about what might break.", under ## Proving work, with one `### Changed` bullet in CHANGELOG.md.

### Edges found
- Again and after: a merged section that recomputes the repo root from `$(dirname "$0")` breaks once an earlier section has `cd`'d (setup-handoff-default and dep-graph failed); sections now read the root from the top of the file.
- Neighbors: a section from a script that ran without `set -e` died at its first non-zero command when the host script had `set -e` (the lib-pty section); such sections start with `set +e`.
- Signals: chat's Ctrl-C case fails (rc 0) when the script starts as a background job of a non-interactive shell, because SIGINT is then ignored; `run-all.sh` resets it, so the case passes there (already a Known edge, now under `test-chat.sh`).
- Load: four orphaned `chat-folder.sh backlog` processes (35 h old, sandboxes deleted, parent init) held about four cores at 100% through both timed runs and ignored TERM; stopped with KILL, filed as #695.

### Test log
- `bash docs/tests/run-all.sh -j 1` (baseline): `test-edge-cases.sh` FAIL "self-landed: --audit runs", "doing/ path: --audit runs", "config.local BUDGET_AUDIT reaches work --audit", "work --max --audit: the audit never ran"; `test-profile.sh` FAIL "split does not use sprintbias_orient". Cause: #685 retired `work --audit` and #524 retired `split`, leaving checks of removed behavior; the checks are deleted.
- `bash docs/tests/test-setup-detection.sh` (merged): 6 FAIL in the setup-handoff-default section, "setup.sh carries the migration block". Cause: `ROOT` from `$(dirname "$0")` after `cd "$WORK"`; fixed.
- `bash docs/tests/test-dep-work.sh` (merged): "section exited 127", `cd: docs/tests/../..: No such file or directory`; fixed the same way.
- `bash docs/tests/run-all.sh` (prior session's proof, all 3 runs): `test-work-parallel.sh` FAIL "each handoff in the chain wakes the pool (3 handoffs 19s, start-up 2s)"; `test-work-pipeline.sh` timed out after 400s. Cause: machine load (the four orphaned `chat-folder.sh` processes, #695, plus a VM and Spotlight at load 30-40), not the cut. Alone, test-work-pipeline passes in 111 s and test-work-parallel in 49 s, and the sequential run above is green.
- `bash docs/tests/test-run-all.sh` (merged): "grep: no script -q outside the helper" (the merged lib-pty cases now live in test-run-all.sh) and "section exited 1" (`set -e` from the host); fixed.

### Assumptions
- "Every script under `docs/tests/`" means the unit suite `run-all.sh` times (`test-*.sh`); the helpers and smokes get a Decided line but no time, since `-j 1` never runs them.
- A Known edges entry that names no script keeps none; the rule applies to entries that named one.

### Files changed
- docs/tests/test-create.sh
- docs/tests/test-chat.sh
- docs/tests/test-proof.sh
- docs/tests/test-crew.sh
- docs/tests/test-promote.sh
- docs/tests/test-start.sh
- docs/tests/test-plan-board.sh
- docs/tests/test-setup-detection.sh
- docs/tests/test-live-progress.sh
- docs/tests/test-run-all.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-work-pipeline.sh
- docs/tests/test-edge-cases.sh
- docs/tests/test-profile.sh
- docs/sprintbias/guides/test.md
- docs/project.md
- docs/guides/provider-reality.md
- CHANGELOG.md

Deleted from `docs/tests/`: test-plan41-checks-consequence.sh, test-create-task.sh, test-create-bug.sh, test-create-feature.sh, test-create-idea.sh, test-chat-stub.sh, test-chat-multi.sh, test-chat-bugs.sh, test-chat-folder.sh, test-crew-up.sh, test-promote-hold.sh, test-proof-loop.sh, test-proof-command.sh, test-start-intake.sh, test-ku19b-grok-stall.sh, test-setup-handoff-default.sh, test-heartbeat.sh, test-lib-pty.sh, test-dep-graph.sh, test-work-plan.sh.

**Proof**: 2026-11-28 · bash docs/tests/run-all.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
