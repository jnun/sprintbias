# Task 588: promote plan:N runs one plan-wide break pass: full suite, then one breaker per area

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 585, 587, 618
**Dependents**: 594, 596
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Under `BREAK=plan`, nothing tries to break the plan's change until someone runs it by hand. #618 builds the pass itself (suite first, one breaker per area, filing what it cannot fix). This task puts that pass under `promote plan:N` safely: never beside a live run, at most once per tree, previewed by `--dry-run`, with `BREAK=on` and `off` unchanged. `promote plan:N` stays the owner's one sign-off.

## Done when (automated)

- [x] The pass refuses to start while a live `work` run holds any member (`sprintbias_run_live` on the member's file name, in any folder, so a plan-mode audit still running counts), with one line naming the member and what to wait for; it runs nothing and moves nothing (`bash docs/tests/test-promote.sh`)
- [x] When the breakers changed code, the suite re-runs once before sign-off. A red re-run files fix tasks through today's suite-failure path and stops, and the owner re-runs `promote plan:N` once they land; one `promote plan:N` runs at most one break pass (`bash docs/tests/test-promote.sh`)
- [x] On an unchanged tree, a second `promote plan:N` reuses both the suite and the break pass with no AI run, and `--fresh` re-runs both; a stub run counts exactly one breaker run per lane per tree (`bash docs/tests/test-promote.sh`)
- [x] `--dry-run` lists the lanes with their areas and tasks, and says whether the suite and the break pass would run or be reused; it runs nothing (`bash docs/tests/test-promote.sh`)
- [x] Under `BREAK=on`, today's per-task sign-off path (`sprintbias_break_signoff` before the suite) is unchanged; under `BREAK=off` or `--no-break`, `promote plan:N` runs the suite and no breaker (`bash docs/tests/test-promote.sh`)

## Signoff (human)

None — the plan's human test (Plan 43 ## Signoff (human)) covers the live run of `promote plan:N`.

## Notes

- Decided: "the breakers changed code" means the tree changed outside the work-item folders (`docs/tasks/`, `docs/plans/`, `docs/bugs/`), and both stamps are written last with the final full-tree fingerprint, because the pass itself writes the plan file, task files and bug files, and a second `promote plan:N` on that tree must reuse both.
- Decided: one break pass per `promote plan:N`, never a loop, because a breaker pass costs real time and the fix tasks it files go through `work` like any other task; the owner re-runs promote once they land.
- Decided: the live-run refusal reads the run journal through `sprintbias_run_live`, because a plan-mode audit (#587) runs inside the `work` run after its task lands in review/, so folder alone cannot tell.
- Decided: help pages and the manual describe the pass in #596; this task adds no command or flag, so the registry and command matrix stay as they are.

## References

docs/sprintbias/scripts/promote.sh (tree_fingerprint at 514, the per-task breaker at 739-756, the full-suite block at 785-847, the dry-run block at 770-778)
docs/sprintbias/lib.sh (sprintbias_break_lanes at 1455, sprintbias_break_rule at 1216, sprintbias_break_run at 1261, sprintbias_break_signoff at 1371, sprintbias_run_live at 2350, sprintbias_file_fix_task at 3140)
docs/sprintbias/scripts/polish.sh (--break plan:N at 149-240)
docs/tasks/next/585-a-failure-that-does-not-reproduce-on-rerun-keeps-t.md (flaky rule)
docs/tasks/next/587-break-plan-is-the-default-tasks-land-on-proof-and.md (BREAK=plan)

## Grounding

**Sources:** `DOCUMENTATION.md` (manual; glossary words breaker and landed), `docs/guides/running-tests.md` (how the change is proven), `CLAUDE.md` (human-owned actions; promote plan:N stays the owner's)
**Standards:** `CONTRIBUTING.md` → Making a change (a lib.sh prompt fragment carries its output contract and a `sprintbias_policy` line; test-policy.sh word cap), `docs/sprintbias/guides/test.md` → Edge cases (the classes the breaker attacks and the Done when edge line), `docs/sprintbias/guides/audit.md` (what a break pass checks), `docs/sprintbias/guides/doc-style.md` (plan-file line wording)
**Terms:**
- **breaker** — a fresh agent that tries to break a task right after it lands.
- **landed** — in `review/` with a proof line; its dependents may start.
**Touching:** docs/sprintbias/lib.sh (sprintbias_plan_break_pass, sprintbias_tree_fingerprint, new sprintbias_plan_live_member), docs/sprintbias/scripts/promote.sh (plan:N), docs/tests/test-promote.sh, CHANGELOG.md
**Conflicts:**
- The glossary defines the breaker as running right after a task lands; here it runs once per plan at sign-off → the glossary change is #587's Consequence and #596's manual text; this task records the plan-file Consequence in Notes.
- `promote plan:N` today runs the per-task breakers before the full suite (promote.sh:739-756, then 785) → under `BREAK=plan` the suite runs first; under `BREAK=on` today's order stays.
- `sprintbias_break_rule` tells the breaker to remove **Proof** and file with `newtask` → the plan-area variant reports defects and the shell files them through `sprintbias_file_fix_task`, decided in Notes.
- `tree_fingerprint` covers the plan and task files the pass itself writes, so a stamp taken before them would never be reused → both stamps are written last, and code change is judged outside the work-item folders, decided in Notes.
- `sprintbias_break_lanes` builds lanes from shared files, not named areas → the area name is derived from the lane's shared folder, decided in Notes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `promote plan:N` (promote.sh:739-756) runs `sprintbias_break_signoff` per member before the full suite, one breaker per task (lanes only serialize tasks sharing a file), and writes each `**Breaker**:` line into the task file; no `## Break pass` section or break stamp exists.
- The full-suite block (promote.sh:785-847) already reuses a green run through `tree_fingerprint` and `docs/tmp/promote-plan-N-suite.pass`, and files fix tasks through `sprintbias_file_fix_task` (attributed or unattributed on the plan); this is the path the pass reuses.
- `sprintbias_break_lanes` (lib.sh:1455) and the parallel lane pool with a jobs limit (lib.sh:1405-1427) exist; `sprintbias_run_live` (lib.sh:2350) exists but promote never calls it.
- `sprintbias_break_on` (lib.sh:1100) knows only on/off; `BREAK=plan` comes from #587. The flaky rule comes from #585.
- `polish --break plan:N` (polish.sh:149-240) runs per-member breakers via `sprintbias_break_signoff`; test-polish-routing.sh has no break case yet.

### Remaining work
- Under `BREAK=plan`, reorder `promote plan:N`: live-run refusal, suite (reused when stamped), one breaker per lane in parallel up to the jobs limit, suite re-run once when code changed, then the sign-off step.
- A plan-area breaker prompt sharing wording with `sprintbias_break_rule`, with a fixed defect-report form the shell reads and files through `sprintbias_file_fix_task`; flakes follow #585.
- `## Break pass` section with one `**Breaker**:` line per area in the plan file, rewritten each pass; `docs/tmp/promote-plan-N-break.pass` stamp; reuse on an unchanged tree, `--fresh` re-runs both; dry-run lists lanes.
- Build the pass as one function promote calls; `polish --break plan:N` and the emit hand-off are #599's.
- Tests in test-promote.sh with a stub breaker counting runs per lane; `BREAK=on` and `off` paths unchanged; test-policy.sh under its cap.

### Questions for the developer
None — task is fully defined.

## Plan Think

- **Verdict:** TRIM — real: under plan mode nothing runs a plan-wide pass today (`sprintbias_break_signoff`, lib.sh:1371, is per task; `sprintbias_break_lanes`, lib.sh:1455, already groups by shared files). Trimmed: the `polish --break plan:N` entry and the emit hand-off moved to #599.

## Plan Think

- Verdict: KEEP, split. The plan-wide pass does not exist yet: `promote.sh:706-708` batches landed members and `polish --break plan:N` breaks each member on its own (polish.sh:82); `sprintbias_break_lanes` (lib.sh:1557) is the grouping it reuses.
- Split (shape rule, 11 Done when items): the pass engine went to #618 (suite gate, lanes, filing, `## Break pass`, edge cases, one function, shared prompt); this task keeps the last part, wiring the pass into sign-off, and depends on #618, so #590, #599 and #596 still wait for the whole change.
- Architect: the engine and its call site split along the one function #599 also calls, so each part tests on its own. Experience: the owner still sees one `promote plan:N`.
- 2026-11-17 third pass: KEEP. promote.sh:757-760 still runs per-member breakers and calls no `sprintbias_run_live`. #614 folded into #618, so it leaves this task's Dependents; the live-run refusal and reuse lines are unchanged.

## Completed

**Summary**: Under `BREAK=plan`, `promote plan:N` now refuses while a live `work` run holds a member, reuses a clean suite and break pass on an unchanged tree (`--fresh` re-runs both), re-runs the suite once when the breakers changed code, and previews the lanes under `--dry-run`; `BREAK=on`, `off` and `--no-break` are unchanged.

Tests run: `bash docs/tests/test-promote.sh` (353 passed; new Test 25), `bash docs/tests/test-policy.sh` (195 passed), `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`.

### Decided
- Decided: the live-run refusal, the reuse check and the suite re-run live inside `sprintbias_plan_break_pass` (it returns 3 when a live run holds a member), and `promote plan:N` also checks before it writes the human test, because #599's `polish --break plan:N` calls the pass unchanged and must be just as safe, and a refusal must write nothing.
- Decided: the refusal exits 0, like the other "wait" outcomes of `promote plan:N` (not review, held outside the plan), because nothing failed; the line names the member and the command to run once that run ends.
- Decided: "changed code" compares `sprintbias_tree_fingerprint SUITE code` (the tree without docs/tasks, docs/plans, docs/bugs, docs/tmp) taken right before and right after the lane breakers; a tree git cannot fingerprint counts as changed, because sign-off must never rest on a suite run from before an unseen edit.
- Decided: when a fix task is filed (return 2) the suite does not re-run, because sign-off stops anyway and the fix goes through `work`.
- Decided: at the end of a clean pass both stamps are rewritten with the final full-tree fingerprint (the suite stamp too, though `sprintbias_plan_suite` wrote one earlier), because the pass's own writes (## Break pass, ### Edges found, ## Known edges) changed the tree after that stamp.
- Decided: a malformed or empty break stamp reads as stale, so the pass runs again.

### Edges found
- Again and after: a hand edit to code after a clean pass re-runs the breakers; a malformed or empty stamp re-runs them (Test 25).
- Again and after: a suite red after the breakers' edit retries through PROOF_RERUNS, so the test counts suite passes, not script runs.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/promote.sh
docs/tests/test-promote.sh
CHANGELOG.md

### Rules checked
- Done when 1: live-run refusal — pass (docs/sprintbias/scripts/promote.sh:621-626, docs/sprintbias/lib.sh:3892-3905). `sprintbias_plan_live_member` calls `sprintbias_run_live` with the member's basename, wherever the file sits. Promote refuses before it writes the human test, `--dry-run` refuses the same way, and the pass itself returns 3 so polish is covered too. Test 25 shows exit 0, no suite run, no breaker run, nothing moved and no human test written.
- Done when 2: suite re-runs once when code changed; a red re-run files fixes and stops; at most one pass — pass (lib.sh:3847-3853, promote.sh:735-749). `code_before`/`code_after` use the `code` fingerprint, which leaves out the work-item folders. An unfingerprintable tree counts as changed. A red re-run goes through `sprintbias_plan_suite`, so it uses the suite-failure filing path, and promote exits 1. Test 25 counts two suite passes and one break pass.
- Done when 3: reuse on an unchanged tree, `--fresh` re-runs both, one breaker run per lane per tree — pass (lib.sh:3737-3741, 3854-3861). Both stamps are written last with the full-tree fingerprint, as the Decided line says. A malformed or empty stamp reads as stale. Test 25 counts 3→3 on reuse, 6 with `--fresh`, and 9 after a hand edit.
- Done when 4: `--dry-run` preview — pass (promote.sh:718-727, lib.sh:3908-3925). It lists each area with its tasks and says run or reused for both the suite and the pass. It runs nothing and writes no `## Break pass`.
- Done when 5: `BREAK=on` / `off` / `--no-break` unchanged — pass (promote.sh:114, 687-709, 1066-1068). `--no-break` exports `SPRINTBIAS_BREAK=off`, so `sprintbias_break_mode` sees it. Under `on`, `sprintbias_break_signoff` still runs before `sprintbias_plan_suite`. Under `off`, Test 25 records no breaker of either kind.
- Decided: refusal exits 0, like the other wait outcomes — pass (promote.sh:625, 740).
- Decided: no suite re-run once a fix task is filed (return 2) — pass (lib.sh:3846).
- Stamp means "ran clean" — fail, fixed (lib.sh:3855, 3861). Both filing failures now set `ran_all=0`, so no stamp is written and the next run retries the defect (test-promote.sh: "a defect whose fix cannot be filed"). When `sprintbias_file_fix_task` fails for a reported defect, the loop warns and runs `continue`. `filed_fix` stays 0 and `ran_all` stays 1, so the pass returns 0, sign-off goes on, and the break stamp is written. Case: a breaker reports `defect #741: … | test: …`, the test still fails on rerun, and filing fails (for example `newtask` errors). The defect is never filed, and every later `promote plan:N` on that tree prints "Break pass reused: it ran clean" without retrying it. Only `--fresh` or a code edit brings it back. Fix: set `ran_all=0` (or return nonzero) when filing fails, so the stamp is skipped.
- Moved helpers keep their behavior (`tree_fingerprint`, `suite_cmd`, `member_paths`, `member_hit`, `failing_tests` now in lib.sh) — pass (promote.sh:478-484, lib.sh:3572-3600). The wrappers keep the old names, and the bodies are unchanged apart from the new `code` exclusion.
- Shipped files carry no development rules — pass. The added lines in promote.sh and lib.sh don't mention `ship.sh`, `src/`, `CONTRIBUTING` or "this repo".
- CHANGELOG logs the user-facing change — pass (CHANGELOG.md, `## Unreleased`, the bullet "The plan break pass at `promote plan:N` runs safely…").
- test-policy.sh word cap — pass (`bash docs/tests/test-policy.sh`: 195 passed).
- Proof line — pass. I re-ran `bash docs/tests/test-promote.sh` (353 passed, 0 failed) and `bash docs/tests/test-policy.sh` (195 passed, 0 failed).

**Proof**: 2026-11-17 · bash docs/tests/test-promote.sh && bash docs/tests/test-policy.sh · pass
