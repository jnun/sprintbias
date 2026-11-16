# Task 590: Each parallel job gets its own SPRINTBIAS_SLOT so tests can keep their data apart

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 584, 587, 588
**Dependents**: 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-crew.sh, docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

Parallel workers run their tests against one shared database, so one worker's half-built change breaks another's run, and the failure is blamed on the wrong task. SprintBias cannot set up databases for every stack. It can give each parallel job a number the project's test setup already knows how to use.

## Done when (automated)

- [ ] Each parallel pool job runs with `SPRINTBIAS_SLOT=k`, the lowest slot free at launch, counting from 1; a lone `work --jobs N` run uses only 1 to N. The worker, its `proof` run and its audit all see the same k, and the slot frees only when the job's post-landing step ends (`bash docs/tests/test-work-parallel.sh`)
- [ ] Two live jobs never share a slot, in one pool and across runs: a pool started while crew members hold slots 1 and 2 starts its jobs at 3; a slot whose holder process is gone is free again (`bash docs/tests/test-work-parallel.sh`)
- [ ] Sequential `work`, `promote` and the plan-wide break pass run with `SPRINTBIAS_SLOT` unset, even when the caller's environment set one, so the project's default test setup runs as it always has (`bash docs/tests/test-work-parallel.sh`)
- [ ] Each crew member session (`crew <name>` and each `crew up` window) holds its own slot from the same pool for its whole session and frees it on exit; the orcha holds one only when it builds (fast mode) (`bash docs/tests/test-crew.sh`)
- [ ] `DOCUMENTATION.md` shows, in under 60 words, how a project maps the slot to its own test database (for example `TEST_ENV_NUMBER=$SPRINTBIAS_SLOT` for Rails, or a database name suffix), and the manual stays within its word budget (`bash docs/tests/test-manual-lean.sh`)

## Signoff (human)

- [ ] On a project with a real test database, map the slot in its test setup, run `./sprint.sh work --jobs 2`, and see two tasks test against separate databases with no cross-task failures.

## Notes

- Decided: export only `SPRINTBIAS_SLOT`. Setting `TEST_ENV_NUMBER` ourselves would switch projects onto databases that may not exist; the project opts in with one line.
- Consequence: projects see a new environment variable, `SPRINTBIAS_SLOT` (a number from 1 for each parallel job or crew member, unset otherwise), that their test setup may read, was none, because parallel workers shared one test database and blamed each other's failures.
- Decided: one slot registry for the whole project (one claim file per slot under the run-log folder, holding its owner's pid; a dead pid frees it), shared by the pool and crew, because a pool an orcha starts runs beside crew members, and per-run counting would hand both slot 1.
- Decided: the pool claims a job's slot at launch and frees it after that job's post-landing step, because the audit and proof run there and must test against the job's own data.
- Decided: sequential runs unset an inherited `SPRINTBIAS_SLOT`, because a sequential run inside a crew session would otherwise reuse a slot it does not hold, and the default setup is the expected one.
- Decided: subagents an orcha starts share the orcha's environment, so giving each its own slot is out of scope here, because it needs the emit brief to carry a claimed slot; filed as #597
- Decided: depends on #584, #587 and #588, because the proof write, the audit beside dependents and the plan-wide break pass are the runs the slot must reach or stay out of, and the tests prove them once they exist.
- Hint: `DOCUMENTATION.md` is at 3,898 of its 3,900-word budget; make room by tightening nearby text rather than raising the cap. #596 also rewrites manual text, so keep the slot lines in one short paragraph it can move whole.

## References

docs/sprintbias/scripts/work.sh (parallel pool: `_try_launch`, post-landing job, sequential runner)
docs/sprintbias/scripts/crew.sh (member session start, `cmd_up`, `open_successor` forwarding SPRINTBIAS_*)
DOCUMENTATION.md
docs/tests/test-work-parallel.sh, docs/tests/test-crew.sh, docs/tests/test-manual-lean.sh

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps: manual and changelog in the same change)
**Standards:** `docs/sprintbias/guides/doc-style.md` → the manual lines; `docs/guides/running-tests.md` → unit-script contract for the new test cases; `docs/sprintbias/guides/build.md` → Grounding and Decided lines
**Terms:**
- None. (No glossary is listed under Sources of truth; "slot" is a new name, recorded as a Consequence.)
**Conflicts:**
- The manual's 3,900-word cap in `test-manual-lean.sh` leaves 2 words for a sub-60-word addition → the work trims other manual text to stay under the cap; the cap stays.
- `crew.sh` `open_successor` forwards every `SPRINTBIAS_*` variable to a fresh orcha, which would copy the outgoing orcha's slot → the successor claims its own slot instead of inheriting one.
- `work.sh` comments already say "--jobs slot" for a pool's run capacity → keep that meaning; the new slot number is the same idea, a job's place in the pool.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `grep` for `SPRINTBIAS_SLOT` and `TEST_ENV_NUMBER` across `docs/sprintbias`, `DOCUMENTATION.md`, `sprint.sh` and `docs/tests` finds nothing.
- `work.sh` parallel pool (`_try_launch`, ~line 2510) launches `_work_task` in a subshell and the post-landing job (`_post_land`) in a second one; neither sets a per-job variable, so a slot exported in each subshell reaches the worker and its audit.
- `crew.sh` starts each member via `sprintbias_run_interactive` and `crew up` via tmux windows (`up_window`); no per-member value is set.
- Sequential runner and `promote` set nothing either.

### Remaining work
- A slot registry helper (claim lowest free, free on exit, reclaim dead pids) in `lib.sh`, used by the pool and crew.
- Pool: claim at launch, export into the worker and post-landing subshells (and the proof write from #584), free after post-landing.
- Sequential `work`, `promote` and the plan-wide break pass (#588): unset `SPRINTBIAS_SLOT`.
- Crew: each member session claims a slot for its life; the fast-mode orcha too; `open_successor` stops forwarding the slot.
- Manual paragraph under 60 words, within the word budget; `CHANGELOG.md` bullet under `### Added`.
- Test cases in `test-work-parallel.sh` and `test-crew.sh` for each Done when line.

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
