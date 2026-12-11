# Task 845: A plan grows only by tasks its own run files, each one named

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: 842
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-pipeline.sh, bash docs/tests/test-dep-work.sh, bash docs/tests/test-plan-board.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person who starts `./sprint.sh work plan:10` with one task can come back to a plan with twelve, built from plans 1, 3 and 4 over hours. During a run, fix tasks, decision tasks and follow-ons join the plan's ## Member tasks (`sprintbias_plan_add_member` from work.sh `_take_follow_ons`, lib.sh's fix filer and decision filer) silently, and backlog prerequisites the readiness check pulls in (gate-lib.sh `sprintbias_pull_backlog_prereqs`) are named without their plan or the task that needs them. The person cannot tell up front what the run will build, nor afterwards which members they planned and which the run added, or why.

## Done when (automated)

- [x] Before any task launches, `work plan N` prints the full set the run will build, grouped by each task's own plan (`plan 10: #140 · prerequisites from other plans: plan 3: #25, #167 · plan 4: …`), with a rough time when past run journals give one, then goes on (a terminal run and an exec run alike); `bash docs/tests/test-work-pipeline.sh`.
- [x] A backlog prerequisite the readiness check pulls in is named as it comes in, with its plan and the task that needs it (`#25 (plan 3), needed by #140`); `bash docs/tests/test-dep-work.sh`.
- [x] Every task a run adds to a plan prints one line as it joins, naming the task, the plan and the reason (fix for #N, decision for #N, follow-on of #N), and the run's closing summary lists them; `bash docs/tests/test-work-pipeline.sh`.
- [x] Only a task this run filed for this plan joins its members; a task that names another plan, or that the run did not file, stays where it is and the run names it once as left out; a prerequisite from another plan runs in this run and stays a member of its own plan; `bash docs/tests/test-work-pipeline.sh`.
- [x] Each joined line in the plan's ## Member tasks carries its reason (for example `- #57 — Fix the empty state (fix for #12)`), every member reader still parses it, and `plan check` shows planned and added members apart; `bash docs/tests/test-plan-board.sh`.

## Signoff (human)

## Notes

- Field report: plan 10 had one member; after a retired dependency the readiness check added #25 and #167, and `work plan 10` built 12 tasks from plans 1, 3 and 4 over 5.5 hours with no line up front. Start by reproducing that with the stub CLI.
- Decided: the up-front set prints and the run goes on, with no confirm prompt at a terminal, because a run biases toward forward motion and a person who wants to look first has `work plan N --dry-run`.
- Decided: the set prints in `work plan N` only; `plan start` keeps its gate lines, because work runs plan start itself and one listing is enough.
- Decided: the rough time is left out when no past run journal gives a per-task time, because a guessed number misleads more than none.
- Decided: the join line and the member suffix come from one helper beside `sprintbias_plan_add_member` (an optional reason argument), because three filers would otherwise drift.
- Consequence: a run-added member line in a plan file ends with its reason in parentheses (`(fix for #12)`, `(decision for #12)`, `(follow-on of #12)`), was a bare `- #ID — <title>`, because the plan file is where a person reads what the plan holds.
- Decided: depends on #842, because this adds lines to lib.sh, which is over its line cap until #842 trims it.

## References

docs/sprintbias/scripts/work.sh (follow-on join, sprintbias_plan_add_member)
docs/sprintbias/lib.sh (sprintbias_plan_add_member and its callers)
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/gate-lib.sh (sprintbias_pull_backlog_prereqs)
docs/sprintbias/guides/build.md
docs/sprintbias/guides/test.md

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/help/work.md, docs/sprintbias/help/plan.md, docs/tests/test-work-pipeline.sh, docs/tests/test-dep-work.sh, docs/tests/test-plan-board.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-pipeline.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/plan-start.sh
**Sources:** `CONTRIBUTING.md` (change steps, CHANGELOG), `docs/guides/running-tests.md` (targeted tests per task), `docs/sprintbias/help/_registry` (no command or flag changes, so untouched)
**Standards:** `CLAUDE.md` → ## Guiding principles (common language for the reason words; context cost: one line per join), `docs/sprintbias/guides/build.md` → ## Docs in step
**Terms:**
- None.
**Conflicts:**
- The field report asked for a confirm prompt at a terminal; the forward-motion bias in `CLAUDE.md` and the existing `--dry-run` cover a look first → print and go on (Decided in Notes).
- `test-policy.sh` caps lib.sh at 6000 lines; #842 (in review/) brought it to 5339, so the cap holds.
- The task names lib.sh as the fix filer's home; it now lives in `signoff-lib.sh` (`sprintbias_file_fix_task`) → routed there.

## Questions

**Status: READY**

### Already complete
- work.sh `_take_follow_ons` already prints `↳ #P continued as #M (joins this run…)` for a follow-on in the run's plan and journals `follow_on`; it adds only follow-ons whose **Plan** matches the run's plan, and names other-plan ones as waiting in next/.
- lib.sh's fix filer prints `✓ Filed fix task #F` with its plan, but the member join (`sprintbias_plan_add_member`, or the awk insert under the original's line) is silent and carries no reason.
- lib.sh's decision filer joins the decision task to the plan silently (`>/dev/null 2>&1`).
- gate-lib.sh says `Queued work depends on backlog/ task(s) …` with no plan or needing task.
- work.sh prints `▸ up to N task(s) queued` with a count only; no per-plan grouping, no time, no closing list of added members. plan-check.sh shows no planned/added split.

### Remaining work
- One join helper with a reason (fix/decision/follow-on of #N) that writes the member suffix and prints the line; route the three filers through it; collect joins for the closing summary.
- Up-front set grouped by plan, with rough time when the journal has one.
- Name pulled prerequisites with plan and needing task.
- `plan check` splits planned from added members by the suffix.
- Tests in test-work-pipeline.sh, test-dep-work.sh, test-plan-board.sh; CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-work-pipeline.sh`, Test 12 first run: `151:3:next: command not found` — the stub env line needed quotes around a two-value STUB_SPLIT; fixed in the test. The launch assertion looked for `Launched`, which only a parallel run prints; it now also reads `▸ Task 1/`.
- `bash docs/tests/test-policy.sh`: `help/work.md at most 1100 words (1115)` — trimmed the new paragraph (now 1085).
- `bash docs/tests/test-work-pipeline.sh`, run beside eight other suites at once: Test 11 (#858, run stopped during polish) failed 4 checks on its interrupt timing; alone it passes (155 passed, 0 failed). Untouched by this change.

## Completed

**Summary**: `work plan N` now names its whole set up front by plan (with a rough time from past runs), names each pulled backlog prerequisite with its plan and the task needing it, and every fix, decision or follow-on a run adds to a plan joins through one helper that prints a join line, ends the member line with its reason, and journals it for the sign-off list and `plan check`.

Tests run: `bash docs/tests/test-work-pipeline.sh`, `bash docs/tests/test-dep-work.sh`, `bash docs/tests/test-plan-board.sh`; neighbors that read the changed code: `test-chat.sh`, `test-human-test.sh`, `test-work-parallel.sh`, `test-policy.sh`, `test-checks.sh`, `test-commands.sh`, `test-docs.sh`, `test-no-stale-refs.sh`.

New tests and what each guards:
- test-work-pipeline.sh Test 12 — the field report with the stub CLI: the up-front set grouped by plan, before any launch, with the rough time from a seeded journal (and none without one); the pulled prerequisite line; a follow-on for plan N joining with its join line, member suffix and sign-off entry; a follow-on for another plan named once as left out and joining no plan; prerequisites running in the run and staying in their own plan.
- test-dep-work.sh "a pulled backlog prerequisite is named…" — plan from the plan file, plan from **Plan** when no plan file lists it, "no plan" with a pulled task as the needer.
- test-plan-board.sh "(#845) a run-added member…" — a fix lands under its original with `(fix for #N)` and one join line; a decision prints its join line; member readers parse the suffix; a reasonless add prints nothing; `plan check` shows `planned … · added by runs …`, and nothing when no member was added.

### Decided
- Decided: fixed the suite failure in docs/tests/test-work-pipeline.sh, because all three pass on the current tree: test-policy.sh (302 passed; the lib.sh comment run is now 3 lines) and test-run-journal.sh (103 passed; plan_joined is in the EVENTS block), both already corrected before this check, and test-work-pipeline.sh passes alone (102 passed, 0 failed) in 130s, under its 400s limit, so its suite timeout came from load during the parallel full suite, not a hang.
- Decided: the join line, member suffix and `plan_joined` journal event come from `sprintbias_plan_add_member PLAN ID [REASON [AFTER]]`, and the fix filer's own awk insert under the original's line is folded into it (AFTER), because one writer cannot drift and the copy was a second member writer.
- Decided: a fix or decision task joins the plan of the task it serves, named with that plan, because the work it repairs lives there; in a plan-N run that is plan N unless it serves a prerequisite from another plan.
- Decided: the join line goes to stderr from the fix and decision filers, because their stdout is a captured id or result; work's checks filer shows it from that stream.
- Decided: the rough time is the median per-task worker time across past `run-work-*.jsonl` journals times the task count, labelled "one at a time", because a median ignores a few runaway tasks and parallel runs finish sooner than any honest single number.
- Decided: the set prints only on a queue `work plan N` (not on `work N` or look-again rounds), because rounds 2–4 run named ids and one listing is enough.
- Decided: `plan check` prints the Members line only when a run added a member, because a plan with none reads the same as before and each line costs context.
- Consequence: a run-added member line in a plan file ends with its reason in parentheses (`(fix for #12)`, `(decision for #12)`, `(follow-on of #12)`, or `(fix for the full suite)` for polish's plan-wide fix), was a bare `- #ID — <title>`, because the plan file is where a person reads what the plan holds.

### Edges found
- Shell quoting: an awk program inside single quotes cannot carry an apostrophe in its comments (`AFTER's` broke lib.sh's parse); reworded.
- Ordering: launch order ranks prerequisites first, so the set groups by first-seen plan, not by queue position.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/signoff-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/help/work.md
- docs/sprintbias/help/plan.md
- docs/tests/test-work-pipeline.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-plan-board.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-dep-work.sh && bash docs/tests/test-plan-board.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
