# Task 984: A batch of tasks built in one session gets one breaker over the whole batch

**Feature**: none
**Created**: 2026-12-15
**Plan**: 77
**From plan**: none
**Depends on**: 968, 979
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel-plan.sh, bash docs/tests/test-run-journal.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`work` builds up to four small tasks that share a file in one session (a batch, `_work_batch` in `work.sh`), then lands each member in turn in the same job, each with its own breaker session (`_post_land` → `_step_breaker`), and the batch keeps its files held until the last member lands. In plan 76's run on 2026-12-15, #969, #966 and #968 built in one 12-minute session, then their landings ran for 16 more minutes (breakers of 2, 6 and 6 minutes, one after another) while #964 and #976 waited on the batch's files. The members changed the same files, so three breakers read the same code three times.

## Done when (automated)

- [ ] In a batch, each completed member runs its landing steps before the breaker as today; then one breaker session attacks every member whose steps passed, given all their task files, with `BREAK_TIMEOUT` and `BREAK_MAX_TURNS` scaled by the number of members it covers. `bash docs/tests/test-work-parallel-plan.sh`
- [ ] The breaker's result carries one entry per member (verdict, cases, fixed, filed); the shell writes each member's own **Breaker** line, and each finding names the member whose ### Files changed holds the code. `bash docs/tests/test-work-parallel-plan.sh`
- [ ] After any fix, every member the breaker covered is proved again (`./sprint.sh proof <id>`), because a fix in a shared file can break a sibling; a member whose re-proof fails is held as an unproven member is today. `bash docs/tests/test-work-parallel-plan.sh`
- [ ] A member whose proof or checks failed gets no breaker; a single task keeps its own breaker; `--no-break` and `BREAK=off` skip the batch breaker. `bash docs/tests/test-work-parallel-plan.sh`
- [ ] The run journal records one breaker step for the batch with the members it covered (#968's step events). `bash docs/tests/test-run-journal.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: one breaker per batch, because a batch's members share files by construction, so one session reads the shared code once; plan 76's batch would have taken about 6 minutes of breaker in place of 14.
- Decided: the result contract (`_sprintbias_break_result`, `sprintbias_break_route`) grows one entry per member, because one JSON for the whole session cannot give each member its own line.
- Decided: findings name their member by ### Files changed, so attribution stays per task even though the attack is shared, and each member keeps its own Breaker line for sign-off.
- #979 gives a test-only change a short breaker brief; a batch whose members all changed only test files gets that brief.
- This is the first step of the lanes idea (`docs/ideas/work-splits-a-plan-into-lanes-that-build-in-parall.md`: one breaker per lane); a batch is a small lane.
- Source: plan 76's run journal, 2026-12-15 (10:12 to 10:28).

## References

src/docs/sprintbias/scripts/work.sh (`_work_batch`, `_post_land`, `_step_breaker`, `_break_this`)
src/docs/sprintbias/lib.sh (`sprintbias_break_run`, `sprintbias_break_rule`)
docs/tests/lib-work-parallel.sh (s15: batch landing in both modes)

## Grounding

**Touching:** src/docs/sprintbias/scripts/work.sh, src/docs/sprintbias/lib.sh, src/docs/sprintbias/scripts/signoff-lib.sh, docs/tests/lib-work-parallel.sh, docs/tests/test-run-journal.sh, CHANGELOG.md

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->
