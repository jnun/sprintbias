# Task 618: promote plan:N's break pass engine: full suite, then one breaker per area, filing what it cannot fix

**Feature**: none
**Created**: 2026-11-17
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 585, 587
**Dependents**: 588
**Parent**: none
**Fixes**: 587
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Under `BREAK=plan`, nothing breaks a plan's change as a whole. Build the plan-wide break pass as one function: run the full suite first, then one breaker per area over every member's change at once, after the workers have stopped, and file each defect it cannot fix as a fix task in the plan. #588 calls it from `promote plan:N`, and #599 from `polish --break plan:N`.

## Done when (automated)

- [x] Under `BREAK=plan`, `promote plan:N` runs the full suite first, reusing a green run on an unchanged tree through `tree_fingerprint` as today. A red suite files fix tasks and stops before any breaker runs; a stub run counts zero breaker runs (`bash docs/tests/test-promote.sh`)
- [x] On a green suite it runs one breaker per area. Areas are the lanes `sprintbias_break_lanes` builds over the `### Files changed` of every member with a **Proof** line, in review/ or already in done/ (a member signed off alone with `promote <id>` stays in its lane), and each lane's breaker gets all of that lane's tasks in one run. Lanes run in parallel up to the jobs limit (`--jobs`, `--fast`, `--steady`); a stub run with 3 lanes and `--jobs 2` never has more than 2 breakers alive at once (`bash docs/tests/test-promote.sh`)
- [x] Each lane's breaker fixes what it can and reports the rest; the shell files each reported defect as a fix task in the plan through `sprintbias_file_fix_task`, and a failure that passes on rerun becomes a flaky-test bug as #585 defines, never a fix task. The pass writes one `**Breaker**: <area> · N cases · N fixed · N filed` line per lane under a `## Break pass` section in the plan file, and stamps the tree fingerprint in `docs/tmp/promote-plan-N-break.pass` (`bash docs/tests/test-promote.sh`)
- [x] Edge cases (test.md ## Edge cases): one lane and many lanes; a member with no `### Files changed` (joins the unlisted lane, area `unlisted`); a lane breaker that crashes or times out writes `**Breaker**: <area> · not run (crashed or timed out)` and the sign-off goes on; a breaker report with no defect lines files nothing; a plan whose landed members were all signed off alone with `promote <id>` still gets its pass; a re-run replaces the plan's `## Break pass` section rather than appending a second one (`bash docs/tests/test-promote.sh`)
- [x] The pass is one function `promote plan:N` calls, so #599 can call it from `polish --break plan:N` unchanged (`bash docs/tests/test-promote.sh`)
- [x] The plan-area prompt shares its wording with `sprintbias_break_rule` through one function, carries its output contract and a `sprintbias_policy` line, and `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-policy.sh`)

## Signoff (human)

None — the plan's human test (Plan 43 ## Signoff (human)) covers the live run of `promote plan:N`.

## Notes

- Decided: suite before breakers. The suite is deterministic and cheap, and breakers working on a red tree chase known failures.
- The plan-area prompt is a variant of `sprintbias_break_rule` that reads many tasks' Done when and one combined diff. Keep the shared wording in one function.
- Fix tasks go through `sprintbias_file_fix_task` with the plan file, as the full-suite path already does.
- Consequence: a plan file gains a `## Break pass` section with one `**Breaker**: <area> · N cases · N fixed · N filed` line per area, was a `**Breaker**:` line in each task file written at sign-off, because under `BREAK=plan` the breaker checks the whole plan's change once, by area (the glossary word **breaker** changes in #587/#596).
- Decided: a lane's area name is the deepest folder its code paths share (for example `docs/sprintbias/scripts`), `unlisted` for the lane of members with no `### Files changed`, else `lane N`, because `sprintbias_break_lanes` groups by shared files and has no names of its own.
- Decided: the lane breaker never removes a **Proof** line or runs `newtask`; it lists each defect it could not fix in a fixed report form (one line per defect naming the task id it belongs to, or none) and the shell files them, because shell checks beat AI filing and fix tasks must carry **Plan** and **Fixes** the same way the suite path does. Defects it fixed go under that task's `### Edges found` as today, so `sprintbias_lift_edges` keeps working.
- Decided: a lane breaker uses the existing bounds (`BREAK_TIMEOUT`, `BREAK_MAX_TURNS`, `MODEL_BREAK`) per lane run, and a crash or timeout never blocks sign-off, as `sprintbias_break_signoff` does today.
- Decided: the pass covers members signed off alone with `promote <id>` (folded in from #614, so this task carries #614's **Fixes**: 587), because `promote plan:N` batches only `landed` members (promote.sh:705-709) while `promote <id>` skips a plan member's breaker under `BREAK=plan` (promote.sh:1190-1192), so the pass's own input is where that gap closes and `promote <id>` keeps its meaning.
- Decided: under `BREAK=plan` the pass replaces today's per-member `sprintbias_break_signoff` call in `promote plan:N` (promote.sh:757-760, which checks only `sprintbias_break_on` and so still runs one breaker per member), and this task wires that one call; the live-run refusal, suite re-run, reuse of the break stamp and `--dry-run` lanes stay #588's, because #588 depends on this task and owns the sign-off safety.
- Decided: `BREAK=on` and `BREAK=off` keep today's paths untouched here, because #588 proves them and this task only adds the plan-mode branch.
- Decided: this is the first part of #588, split by plan think because #588 held 11 Done when items; #588 keeps the sign-off wiring and depends on this task.

### Handoff (session 1, 2026-11-17): design read, no code changed yet

Done: read build.md, test.md, running-tests.md, promote.sh plan:N (440-900), lib.sh breaker block (1165-1560), `sprintbias_file_fix_task` (3503-3700), `sprintbias_run_reruns`/`sprintbias_flaky_bug` (3285-3400), test-promote.sh plan fixtures (`plan_board`, `set_suite`, `make_member` at 461-505) and test-policy.sh (`expect` at 155-170). Task 602 also touches lib.sh (work resume); edit only the breaker and suite functions.

Next step, in this order:
1. **Move the suite into lib.sh** so `polish` can call the pass. Move `suite_cmd`, `tree_fingerprint`, `member_paths`, `member_hit` and `failing_tests` (promote.sh:475-603) into lib.sh as `sprintbias_suite_cmd`, `sprintbias_tree_fingerprint`, `sprintbias_member_paths`, `sprintbias_member_hit` and `sprintbias_failing_tests`. Keep thin promote.sh wrappers with the old names (`tree_fingerprint() { sprintbias_tree_fingerprint "$@"; }`) so the dry-run lines keep working. Lift the "full suite, once" block (promote.sh:798-875) into `sprintbias_plan_suite PLAN_FILE FRESH "BATCH_IDS"` (returns 0 green or no suite, 1 red with fix tasks filed; it prints the same lines). promote.sh calls it in the same place, so BREAK=on and BREAK=off read as before (Test 16 proves this).
2. **Split `sprintbias_break_run`**: move the CLI run plus watchdog into `_sprintbias_break_exec LOG PROMPT` (returns 124 on timeout). `sprintbias_break_run` keeps its file stamping on top of it.
3. **Prompt**: pull the shared bullets ("Start from real use…" and "Write tests designed to fail…") out of `sprintbias_break_rule` into `sprintbias_break_attack`, used by both `sprintbias_break_rule` and the new `sprintbias_break_plan_rule PLAN_FILE AREA REPORT FILE…`. The plan rule carries `$(sprintbias_policy test)` and `$(sprintbias_policy audit)`, lists the lane's task files (read each ## Done when and ### Files changed; one combined `git diff`), and says: never remove **Proof**:, never run newtask; put fixed defects under that task's `### Edges found`; write REPORT in this fixed form:
   `cases: N` / `fixed: N` / one `defect #ID: <case> | test: <cmd>` or `defect none: <case>` line per unfixed defect.
   test-policy.sh: add `expect "plan break rule" … 0 1 1`.
4. **`sprintbias_plan_break_pass PLAN_FILE JOBS FRESH`** (lib.sh):
   - Run `sprintbias_plan_suite`; on red, return 1 before any breaker runs.
   - Input: each plan member in review/ or done/ that has **Proof** and is no human task.
   - Lanes: `sprintbias_break_areas` (break_lanes' python behind `SB_AREAS=1`) prints `idx idx<TAB>area`. The area is the deepest common folder of the lane's code paths, `unlisted` for a lane of members with no list, else `lane N`.
   - One `_sprintbias_break_exec` per lane, at most JOBS alive at once (the same pool as break_signoff). Report and log go under `docs/tmp/promote-plan-N-break-<k>.{report,log}`.
   - Shell filing: run a defect's `test:` cmd through `sprintbias_run_reruns` with `sprintbias_proof_reruns`. A run that passes is flaky, so call `sprintbias_flaky_bug cmd "plan N"`; when the shell's first run already passed, count the breaker's run as the failure. Any other defect goes to `sprintbias_file_fix_task ID report` when ID is a pass member. Otherwise it is unattributed: `sprintbias_file_fix_task "" report "Fix plan N: <case>" PLAN_FILE`, plus a new optional 6th arg for the Problem text so it does not say "full suite failed".
   - Rewrite `## Break pass` in the plan file (replace it, never append a second one), one `**Breaker**: <area> · N cases · N fixed · N filed` line per lane. A non-zero rc or no report writes `**Breaker**: <area> · not run (crashed or timed out)`.
   - Then `sprintbias_lift_edges` on the input files, and last the stamp `docs/tmp/promote-plan-N-break.pass` (`<fingerprint> <time>`).
   - Emit mode: set SPRINTBIAS_BREAK_EMIT=1 and print the lanes. Decide the wording then; `polish --break plan:N` is #599's.
5. **promote.sh plan:N**: when `sprintbias_break_mode` = plan, skip the per-member `sprintbias_break_signoff` block (757-777) and call the pass in place of the suite call after `--dry-run` exits. Red returns exit 1. Fix tasks filed returns exit 1 with "Nothing moved". BREAK=on and off stay on today's path.
6. **Tests** in test-promote.sh (new Test 23, `SPRINTBIAS_BREAK=plan SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=<stub>`). The stub reads `Report file: <path>` from `-p`, logs its start and end times to count live breakers (a sleep), and writes a report picked by env. Cases: red suite with zero breaker runs; 3 lanes with `--jobs 2` and at most 2 alive; defect `#id` files a fix; `defect none` files an unattributed fix; a `test:` cmd that passes files a flaky bug and no fix; an empty report files nothing; a stub exiting 1 writes the not-run line and sign-off goes on; a member in done/ is still covered; a re-run leaves one `## Break pass`; the stamp exists; one lane vs many; a member without `### Files changed` gets area `unlisted`.
7. CHANGELOG `### Changed` bullet; command-matrix/DOCUMENTATION only if user-visible text changes (the plan file's `## Break pass`). Then `./sprint.sh proof 618 "bash docs/tests/test-promote.sh && bash docs/tests/test-policy.sh"`, then move to review/.

### Handoff (session 2, 2026-11-17): re-read and calls decided, still no code changed

Session 2 re-read the same code (the line numbers above still hold) and hit the context handoff before editing. Start at step 1. New facts for the next session:
- The test stub to copy is the heredoc `STUB` in `docs/tests/test-edge-cases.sh:54-86`. It matches `*"You are the breaker"*` in the prompt, so the plan rule must also open with "You are the breaker" or the stub needs its own pattern. Match the plan rule on `Report file: `.
- test-promote.sh exports `SPRINTBIAS_BREAK=off` at line 25, so the new Test (number it 24, since 22 and 23 are already used twice) sets `SPRINTBIAS_BREAK=plan` on its own `run_promote` calls. `plan_board`, `make_member` and `set_suite` (461-505) build the fixture. Members 741/742/743 have distinct files, which gives 3 lanes.
- `--no-break` sets `SPRINTBIAS_BREAK=off` (promote.sh:111), so it skips the pass with no extra code.
- The suite block calls `exit 1` when `sprintbias_file_fix_task` fails. In `sprintbias_plan_suite`, make that `return 1`. PLAN_ID comes from `sprintbias_plan_file_id`.
- Decided: in emit mode the pass lists each lane (area and task ids) and, for each input task with no **Breaker**: line, prints `./sprint.sh polish --break <id>`. It sets SPRINTBIAS_BREAK_EMIT=1 and returns, so promote stops with "Nothing moved". Once every input task has a **Breaker**: line, emit mode writes the `## Break pass` lines as `**Breaker**: <area> · checked per task (emit mode)` and goes on, because `polish --break plan:N` (#599) does not exist yet and those commands work today.
- Decided: a breaker-reported defect whose shell run passes on the first try is flaky, filed through `sprintbias_flaky_bug`, because the failure did not reproduce (#585's rule). Set SB_FAILS=1 and SB_RUNS=SB_RUNS+1 before the call, so the bug counts the breaker's failing run. Whether a breaker-reported defect whose shell run passes on the first try counts as flaky; suggested yes (the failure did not reproduce, the #585 rule).

## References

docs/sprintbias/scripts/promote.sh (tree_fingerprint at 531, landed batch at 704-708, per-member breaker at 757-777, full suite at 785-850, promote <id> skip under BREAK=plan at 1190-1192)
docs/sprintbias/lib.sh (sprintbias_break_mode at 1172, sprintbias_break_task at 1197, sprintbias_break_rule at 1315, sprintbias_break_run at 1363, sprintbias_break_signoff at 1473, sprintbias_break_lanes at 1557, sprintbias_flaky_bug at 3342, sprintbias_lift_edges at 3447, sprintbias_file_fix_task at 3503, sprintbias_member_standing at 4864)
docs/tests/test-promote.sh
docs/tests/test-policy.sh
docs/tasks/review/585-a-failure-that-does-not-reproduce-on-rerun-keeps-t.md (flaky rule)
docs/tasks/review/587-break-plan-is-the-default-tasks-land-on-proof-and.md (BREAK=plan)

## Grounding

**Sources:** `DOCUMENTATION.md` (manual; glossary words breaker and landed), `docs/guides/running-tests.md` (how the change is proven), `CLAUDE.md` (human-owned actions; promote plan:N stays the owner's)
**Standards:** `CONTRIBUTING.md` → Making a change (a lib.sh prompt fragment carries its output contract and a `sprintbias_policy` line; test-policy.sh word cap), `docs/sprintbias/guides/test.md` → Edge cases (the classes the breaker attacks and the Done when edge line), `docs/sprintbias/guides/audit.md` (what a break pass checks), `docs/sprintbias/guides/doc-style.md` (plan-file line wording)
**Terms:**
- **breaker** — a fresh agent that tries to break a task right after it lands.
- **landed** — in `review/` with a proof line; its dependents may start.
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/help/promote.md, docs/tests/test-promote.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Conflicts:**
- The glossary defines the breaker as running right after a task lands; here it runs once per plan area at sign-off → the glossary change is #587's Consequence and #596's manual text; this task records the plan-file Consequence in Notes.
- `sprintbias_break_rule` tells the breaker to remove **Proof** and file with `newtask` → the plan-area variant reports defects in a fixed form and the shell files them through `sprintbias_file_fix_task`, decided in Notes.
- `sprintbias_break_lanes` builds lanes from shared files, not named areas → the area name is derived from the lane's shared folder, decided in Notes.
- `promote plan:N` batches only `landed` members (promote.sh:704-708), while the pass must also cover members already in done/ (standing `signed-off`) → the pass builds its own input from every member with a **Proof** line, decided in Notes.
- `tree_fingerprint` covers the plan and task files the pass writes → the break stamp is written last with the final fingerprint; its reuse is #588's.

## Plan Think

- Verdict: KEEP, TRIM-in (#614 folded in). Nothing builds a plan-wide pass yet: `promote plan:N` calls `sprintbias_break_signoff` per member (promote.sh:757-760) and no `## Break pass` or break stamp exists in lib.sh or promote.sh (grep, 2026-11-17).
- Architect: the pass's input is one rule (every proven member, review/ or done/), so no path around it exists. Experience: the owner can still close one member alone and trust the plan close to break it.
- Tension: a re-run also re-breaks members already closed by an earlier `promote plan:N`; resolved by the tree-fingerprint stamp, which reuses the pass on an unchanged tree. Step: delete (one task where two described one input).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked (2026-11-17):
- No `## Break pass`, `promote-plan-N-break.pass` or plan-area breaker exists in lib.sh, promote.sh or the tests (grep).
- `promote plan:N` calls `sprintbias_break_signoff` per member (promote.sh:757-760) before the full suite; it gates only on `sprintbias_break_on`, so under `BREAK=plan` it still runs one breaker per member.
- Reusable parts exist: `tree_fingerprint` and the suite stamp (promote.sh:531, 785-850), the parallel lane pool with a jobs limit (lib.sh:1473-1555), `sprintbias_break_lanes` (lib.sh:1557), `sprintbias_break_run` bounds and timeout (lib.sh:1363), `sprintbias_flaky_bug` (lib.sh:3342), `sprintbias_file_fix_task` with a plan file (lib.sh:3503).
- Prerequisites #585 (flaky rule) and #587 (`BREAK=plan`, `sprintbias_break_task`) are in review/ with passing **Proof** lines.

### Remaining work
- One pass function (lib.sh) that runs the suite first, stops with fix tasks on red, then runs one breaker per lane over every proven member (review/ or done/), in parallel up to the jobs limit.
- A plan-area prompt sharing wording with `sprintbias_break_rule` through one function, with a fixed defect-report contract and a `sprintbias_policy` line.
- Shell filing of reported defects via `sprintbias_file_fix_task` (flakes via #585's rule), a rewritten `## Break pass` section with one `**Breaker**:` line per area, crash/timeout lines, and the `docs/tmp/promote-plan-N-break.pass` stamp.
- `promote plan:N` calls the function under `BREAK=plan` in place of the per-member breaker.
- test-promote.sh cases with a stub breaker for each Done when line and edge case; test-policy.sh stays under its cap.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Under `BREAK=plan`, `promote plan:N` now runs one break pass (`sprintbias_plan_break_pass` in lib.sh): the full suite first, then one breaker per area over every proven member in review/ or done/, filing what the breakers cannot fix as fix tasks (or flaky bugs) and writing the plan's `## Break pass` section.

Tests run: `bash docs/tests/test-promote.sh` (296 passed; new Test 24), `bash docs/tests/test-policy.sh` (195 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

### Decided
- Decided: the suite helpers (`suite_cmd`, `tree_fingerprint`, `member_paths`, `member_hit`, `failing_tests`) and the "full suite, once" block moved into lib.sh as `sprintbias_*` and `sprintbias_plan_suite`; promote.sh keeps one-line wrappers, because `polish --break plan:N` (#599) must call the pass without promote.sh.
- Decided: `sprintbias_break_run` sits on `_sprintbias_break_exec LOG PROMPT` (the bounded CLI run and watchdog, 124 on timeout), because the lane breaker needs the same bounds with a different prompt and no per-task stamping.
- Decided: the pass returns 0 (clean), 1 (suite red) or 2 (fix tasks filed); promote exits 1 on either failure with "Nothing moved".
- Decided: the break stamp `docs/tmp/promote-plan-N-break.pass` is written only when every lane ran and no fix task was filed, because a stamp says the tree was broken clean; a crashed lane or an open fix must not be reused by #588.
- Decided: a flaky-test bug counts toward a lane's `N filed`, because it is filed work the breaker found; it never holds sign-off.
- Decided: a reported defect with no `test:` command is filed as a fix task with no rerun, because nothing can show it is flaky.
- Decided: a defect naming a task outside the pass's input reads as unattributed (`Fix plan N: <case>`), and `sprintbias_file_fix_task` gained an optional 6th PROBLEM argument so that fix's ## Problem names the break pass, not the full suite.
- Decided: with no proven member the pass runs only the suite and writes no `## Break pass`.
- Consequence: a plan file gains a `## Break pass` section (`Checked <date>, one breaker per area.` and one `**Breaker**: <area> · N cases · N fixed · N filed` line per area), was a `**Breaker**:` line in each task file written at sign-off, because under `BREAK=plan` the breaker checks the whole plan's change once, by area. Documented in `help/promote.md`; the glossary word **breaker** is #596's.

### Edges found
- Repeat: a re-run rewrote `## Break pass` in place; the test proves one section and the plan's other sections kept.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/help/promote.md
docs/tests/test-promote.sh
docs/tests/test-policy.sh
docs/tests/test-edge-cases.sh
CHANGELOG.md

**Proof**: 2026-11-17 · bash docs/tests/test-promote.sh && bash docs/tests/test-policy.sh · pass

## Test log

- `bash docs/tests/run-all.sh` · test-edge-cases.sh Test 7 · `FAIL: plan dry-run: lists the check (missing: #420  would be checked)`: Test 7 checked the per-member breaker at plan:N under the default BREAK, which the pass now replaces. Test 7 is pinned to `SPRINTBIAS_BREAK=on` (the path it proves, unchanged); BREAK=plan is test-promote.sh Test 24.
