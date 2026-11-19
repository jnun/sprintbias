# Task 590: Each parallel job gets its own SPRINTBIAS_SLOT so tests can keep their data apart

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 584, 587, 588
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

Parallel workers run their tests against one shared database, so one worker's half-built change breaks another's run, and the failure is blamed on the wrong task. SprintBias cannot set up databases for every stack. It can give each parallel job a number the project's test setup already knows how to use.

## Done when (automated)

- [x] Each parallel pool job runs with `SPRINTBIAS_SLOT=k`, the lowest slot free in the run, counting from 1 (a `--jobs N` run uses only 1 to N). The worker, its `proof` run and its audit all see the same k, two live jobs never share one, and the slot frees only when the job's post-landing step ends (`bash docs/tests/test-work-parallel.sh`)
- [x] Sequential `work`, `promote` and the plan-wide break pass run with `SPRINTBIAS_SLOT` unset, even when the caller's environment set one, so the project's default test setup runs as it always has (`bash docs/tests/test-work-parallel.sh`)
- [x] `DOCUMENTATION.md` shows, in under 60 words, how a project maps the slot to its own test database (for example `TEST_ENV_NUMBER=$SPRINTBIAS_SLOT` for Rails, or a database name suffix), and the manual stays within its word budget (`bash docs/tests/test-manual-lean.sh`)

## Signoff (human)

- [ ] On a project with a real test database, map the slot in its test setup, run `./sprint.sh work --jobs 2`, and see two tasks test against separate databases with no cross-task failures.

## Notes

- Decided: export only `SPRINTBIAS_SLOT`. Setting `TEST_ENV_NUMBER` ourselves would switch projects onto databases that may not exist; the project opts in with one line.
- Consequence: projects see a new environment variable, `SPRINTBIAS_SLOT` (a number from 1 for each parallel job or crew member, unset otherwise), that their test setup may read, was none, because parallel workers shared one test database and blamed each other's failures.
- Decided: slots count per run, in the pool's memory (lowest number from 1 that no live job or audit holds), because the 2026-11-17 Plan Think scoped this task to `work`'s parallel pool; a project-wide registry shared with crew members is #597's.
- Decided: the pool claims a job's slot at launch and frees it after that job's post-landing step, because the audit and proof run there and must test against the job's own data.
- Decided: sequential runs unset an inherited `SPRINTBIAS_SLOT`, because a sequential run inside a crew session would otherwise reuse a slot it does not hold, and the default setup is the expected one.
- Decided: subagents an orcha starts share the orcha's environment, so giving each its own slot is out of scope here, because it needs the emit brief to carry a claimed slot; filed as #597
- Decided: depends on #584, #587 and #588, because the proof write, the audit beside dependents and the plan-wide break pass are the runs the slot must reach or stay out of, and the tests prove them once they exist.
- Hint: `DOCUMENTATION.md` is at 3,898 of its 3,900-word budget; make room by tightening nearby text rather than raising the cap. #596 also rewrites manual text, so keep the slot lines in one short paragraph it can move whole.

## References

docs/sprintbias/scripts/work.sh (parallel pool: `_try_launch`, post-landing job, sequential runner)
docs/sprintbias/scripts/crew.sh (member session start, `cmd_up`, `open_successor` forwarding SPRINTBIAS_*)
DOCUMENTATION.md
docs/tests/test-work-parallel.sh, docs/tests/test-manual-lean.sh

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps: manual and changelog in the same change)
**Standards:** `docs/sprintbias/guides/doc-style.md` → the manual lines; `docs/guides/running-tests.md` → unit-script contract for the new test cases; `docs/sprintbias/guides/build.md` → Grounding and Decided lines
**Terms:**
- None. (No glossary is listed under Sources of truth; "slot" is a new name, recorded as a Consequence.)
**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, CHANGELOG.md, docs/tests/test-work-parallel.sh, docs/tests/test-manual-lean.sh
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


## Plan Think

- **Verdict:** KEEP — no `SPRINTBIAS_SLOT` appears anywhere in `docs/sprintbias/scripts` or `lib.sh`.

## Plan Think

- Verdict: KEEP. No `SPRINTBIAS_SLOT` exists anywhere under docs/sprintbias/ (grep, 2026-11-17), and the field run's shared-database collisions are the cost it removes. Unchanged.
- 2026-11-17 third pass: KEEP, unchanged. `SPRINTBIAS_SLOT` still appears nowhere under docs/sprintbias/ (grep). Its Signoff line (a real test database) gathers into the plan's human test at `promote plan:N`.
- Decided (speed): slots cover `work`'s parallel pool only; crew member slots and a pool shared across runs are #597's, because the field cost was parallel workers on one test database and crew is the rarer path.

## Completed

**Summary**: Each parallel `work` job now runs with `SPRINTBIAS_SLOT` (lowest free from 1 to --jobs, held through its proof and audit); sequential `work` and `promote` unset it; the manual and `help work` show how to map it.

Tests run: `bash docs/tests/test-work-parallel.sh` (144 passed, 0 failed), `bash docs/tests/test-manual-lean.sh` (66 passed, 0 failed), `./sprint.sh validate --commands`.

### Decided
- Decided: `work.sh` unsets `SPRINTBIAS_SLOT` at the top and each pool subshell exports its own, because one unset covers every non-pool path (sequential, single task, the pool parent) without per-path code.
- Decided: an audit inherits its job's slot (`_AUDIT_SLOT`, `AUDIT_SLOTS`) rather than claiming a new one, because the audit tests the job's own data and every holder already counts in RUNNING, so `--jobs N` never needs a number above N.
- Decided: `promote.sh` unsets it at the top, which covers `promote <id>` and the plan-wide break pass, because both run in that script.
- Decided: `test-manual-lean.sh` exempts `SPRINTBIAS_SLOT` and `TEST_ENV_NUMBER` from its config-key check, because they are environment variables, like the already exempt `SPRINTBIAS_MODE`.
- Decided: crew members keep no slot and `open_successor` is unchanged, because crew slots are #597's (the Remaining work's crew line is out of scope per the latest Plan Think).

### Edges found
- many: five tasks at --jobs 2 with uneven lengths: overlapping jobs never share a number, all stay in 1–2.
- older state: a caller's `SPRINTBIAS_SLOT=9`/`=3` never reaches a pool job, a sequential worker or promote's Tests.
- neighbors: a dependent built beside a plan member's audit gets the other slot; a task launched during another's proof gets the other slot.
- neighbors (plan break pass, fixed): `promote plan:N` runs its lane breakers 2 at a time by default, all with `SPRINTBIAS_SLOT` unset, so two breakers' tests shared one test database; each parallel lane now gets the lowest free slot (`sprintbias_lane_slot`, both lane loops in lib.sh) and `--steady` keeps it unset (test-promote.sh Test 24).

### Assumptions
- A project's test setup reads `SPRINTBIAS_SLOT` from the environment of the test command (the Signoff checks it on a real database).

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/promote.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/test-work-parallel.sh
- docs/tests/test-manual-lean.sh

### Rules checked
- Done when 1: each pool job gets the lowest free `SPRINTBIAS_SLOT` from 1, which its worker, proof and audit all share — pass (`docs/sprintbias/scripts/work.sh:2764`, `:2901-2902`, `:2948`, `:2963`, `:2979`, `:2114`). `_free_slot` skips any slot held by a running or post-landing job (STATE 1 or 3) or by a live audit (`AUDIT_SLOTS`). Each holder counts in `RUNNING`, and `_try_launch` only runs while `RUNNING < MAX_JOBS`, so a `--jobs N` run never uses a slot above N. An audit inherits its job's slot when it starts and gives it back when `_audit_reap` clears its pid.
- Done when 2: sequential `work`, `promote` and the plan-wide break pass run with `SPRINTBIAS_SLOT` unset — pass (`work.sh:177`, `promote.sh:53`). Both scripts unset it at the top, before any run starts. Only the pool's own subshells export it again. A sequential audit gets an empty `_AUDIT_SLOT`, so it stays unset (`work.sh:2096`, `:2114`).
- Done when 3: the manual's mapping paragraph is under 60 words and the manual stays within its word budget — pass (`DOCUMENTATION.md:101-103`). The paragraph is about 30 words, one block that #596 can move whole. `test-manual-lean.sh` passed 66 of 66, and the cap was not changed.
- Tests named in **Tests** pass — pass. `test-work-parallel.sh` passed 144 of 0 failed; section 13 is at `docs/tests/test-work-parallel.sh:505-560`. `test-manual-lean.sh` passed 66 of 0 failed. I re-ran both for this audit.
- Unit-script contract (`running-tests.md`): the new cases use the stub CLI and log events; they set no real database and touch no repo state — pass (`test-work-parallel.sh:52-88`, `:148`).
- Exempting `SPRINTBIAS_SLOT` and `TEST_ENV_NUMBER` from the config-key check — pass (`docs/tests/test-manual-lean.sh:61`). They are environment variables, like the `SPRINTBIAS_MODE` that was already exempt.
- Surfaces kept in step: `help/work.md`, the manual and a `CHANGELOG.md` bullet under Unreleased — pass (`docs/sprintbias/help/work.md:80-83`, `CHANGELOG.md:16`).
- Shipped files carry no dev-only text (`ship.sh`, `src/`, `CONTRIBUTING`, "this repo") — pass. A grep of `help/work.md` and the new manual lines finds none.
- Decided: export only `SPRINTBIAS_SLOT`, never `TEST_ENV_NUMBER` — pass. A grep finds no code that sets `TEST_ENV_NUMBER`; it appears only in docs, as the project's own opt-in line.
- Decided: crew slots and `open_successor` stay as they are, under #597 — pass (`work.sh:2762-2763`). This matches the latest Plan Think scope. The Grounding Conflict about `open_successor` forwarding the slot is moot here, because crew never claims one.
- Decided: one top-level unset covers every path outside the pool — pass (`work.sh:172-177`). The pool parent, the single-task run, the sequential runner and the post-pool steps all run in the script after that unset.
- Positive instruction and plain words in the new docs — pass (`help/work.md:80-83`). They say what the slot does and how to map it; "slot" keeps the existing meaning of a job's place in the pool, as the Grounding Conflict says.

**Proof**: 2026-11-17 · bash docs/tests/test-work-parallel.sh; bash docs/tests/test-manual-lean.sh · pass
