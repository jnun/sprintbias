# Task 588: promote plan:N runs one plan-wide break pass: full suite, then one breaker per area, until green

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 585, 587
**Dependents**: 594, 595, 596
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-polish-routing.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Under `BREAK=plan`, nothing tries to break the plan's change until someone runs it by hand. The breaker should run once per plan, over the whole change, grouped by area (auth, billing, storage) rather than by task, and only after the workers have stopped, so it never collides with them. `promote plan:N` stays the owner's one sign-off.

## Done when (automated)

- [ ] Under `BREAK=plan`, `promote plan:N` runs the full suite first, reusing a green run on an unchanged tree through `tree_fingerprint` as today. A red suite files fix tasks and stops before any breaker runs; a stub run counts zero breaker runs (`bash docs/tests/test-promote.sh`)
- [ ] On a green suite it runs one breaker per area. Areas are the lanes `sprintbias_break_lanes` builds over every member's `### Files changed`, and each lane's breaker gets all of that lane's tasks in one run. Lanes run in parallel up to the jobs limit (`--jobs`, `--fast`, `--steady`); a stub run with 3 lanes and `--jobs 2` never has more than 2 breakers alive at once (`bash docs/tests/test-promote.sh`)
- [ ] The pass refuses to start while a live `work` run holds any member (`sprintbias_run_live` on the member's file name, in any folder, so a plan-mode audit still running counts), with one line naming the member and what to wait for; it runs nothing and moves nothing (`bash docs/tests/test-promote.sh`)
- [ ] Each lane's breaker fixes what it can and reports the rest; the shell files each reported defect as a fix task in the plan through `sprintbias_file_fix_task`, and a failure that passes on rerun becomes a flaky-test bug as #585 defines, never a fix task. The pass writes one `**Breaker**: <area> · N cases · N fixed · N filed` line per lane under a `## Break pass` section in the plan file, and stamps the tree fingerprint in `docs/tmp/promote-plan-N-break.pass` (`bash docs/tests/test-promote.sh`)
- [ ] Edge cases (test.md ## Edge cases): one lane and many lanes; a member with no `### Files changed` (joins the unlisted lane, area `unlisted`); a lane breaker that crashes or times out writes `**Breaker**: <area> · not run (crashed or timed out)` and the sign-off goes on; a breaker report with no defect lines files nothing; a re-run replaces the plan's `## Break pass` section rather than appending a second one (`bash docs/tests/test-promote.sh`)
- [ ] When the breakers changed code, the suite re-runs once before sign-off. A red re-run files fix tasks through today's suite-failure path and stops, and the owner re-runs `promote plan:N` once they land; one `promote plan:N` runs at most one break pass (`bash docs/tests/test-promote.sh`)
- [ ] On an unchanged tree, a second `promote plan:N` reuses both the suite and the break pass with no AI run, and `--fresh` re-runs both; a stub run counts exactly one breaker run per lane per tree (`bash docs/tests/test-promote.sh`)
- [ ] `--dry-run` lists the lanes with their areas and tasks, and says whether the suite and the break pass would run or be reused; it runs nothing (`bash docs/tests/test-promote.sh`)
- [ ] `./sprint.sh polish --break plan:N` runs the pass alone (suite, lanes, re-run) without signing off; in emit mode, promote prints that command for the agent and moves nothing (`bash docs/tests/test-polish-routing.sh`)
- [ ] Under `BREAK=on`, today's per-task sign-off path (`sprintbias_break_signoff` before the suite) and `polish --break plan:N` per member are unchanged; under `BREAK=off` or `--no-break`, `promote plan:N` runs the suite and no breaker (`bash docs/tests/test-promote.sh`, `bash docs/tests/test-polish-routing.sh`)
- [ ] The plan-area prompt shares its wording with `sprintbias_break_rule` through one function, carries its output contract and a `sprintbias_policy` line, and `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-policy.sh`)

## Signoff (human)

None — the plan's human test (Plan 43 ## Signoff (human)) covers the live run of `promote plan:N`.

## Notes

- Decided: suite before breakers. The suite is deterministic and cheap, and breakers working on a red tree chase known failures.
- The plan-area prompt is a variant of `sprintbias_break_rule` that reads many tasks' Done when and one combined diff. Keep the shared wording in one function.
- Fix tasks go through `sprintbias_file_fix_task` with the plan file, as the full-suite path already does.
- Consequence: a plan file gains a `## Break pass` section with one `**Breaker**: <area> · N cases · N fixed · N filed` line per area, was a `**Breaker**:` line in each task file written at sign-off, because under `BREAK=plan` the breaker checks the whole plan's change once, by area (the glossary word **breaker** changes in #587/#596).
- Decided: a lane's area name is the deepest folder its code paths share (for example `docs/sprintbias/scripts`), `unlisted` for the lane of members with no `### Files changed`, else `lane N`, because `sprintbias_break_lanes` groups by shared files and has no names of its own.
- Decided: the lane breaker never removes a **Proof** line or runs `newtask`; it lists each defect it could not fix in a fixed report form (one line per defect naming the task id it belongs to, or none) and the shell files them, because shell checks beat AI filing and fix tasks must carry **Plan** and **Fixes** the same way the suite path does. Defects it fixed go under that task's `### Edges found` as today, so `sprintbias_lift_edges` keeps working.
- Decided: "the breakers changed code" means the tree changed outside the work-item folders (`docs/tasks/`, `docs/plans/`, `docs/bugs/`), and both stamps are written last with the final full-tree fingerprint, because the pass itself writes the plan file, task files and bug files, and a second `promote plan:N` on that tree must reuse both.
- Decided: one break pass per `promote plan:N`, never a loop, because a breaker pass costs real time and the fix tasks it files go through `work` like any other task; the owner re-runs promote once they land.
- Decided: a lane breaker uses the existing bounds (`BREAK_TIMEOUT`, `BREAK_MAX_TURNS`, `MODEL_BREAK`) per lane run, and a crash or timeout never blocks sign-off, as `sprintbias_break_signoff` does today.
- Decided: the live-run refusal reads the run journal through `sprintbias_run_live`, because a plan-mode audit (#587) runs inside the `work` run after its task lands in review/, so folder alone cannot tell.
- Decided: under emit mode, `polish --break plan:N` hands the agent one lane prompt per area (one subagent each), and promote only prints that command, because the surrounding agent runs the AI steps in emit mode.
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
- `polish --break plan:N` runs the pass alone under `BREAK=plan`; emit mode prints that command from promote.
- Tests in test-promote.sh and test-polish-routing.sh with a stub breaker counting runs per lane; `BREAK=on` and `off` paths unchanged; test-policy.sh under its cap.

### Questions for the developer
None — task is fully defined.

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-16 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
