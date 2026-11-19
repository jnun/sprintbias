# Task 414: promote plan:N blames a failure that predates the plan on its last member

**Feature**: none
**Created**: 2026-10-08
**Docs**: none
**Plan**: 40
**From plan**: 29
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh
**Refined**: 1
**Reworked**: 0

## Problem

When the full suite fails at `promote plan:N` and no member's files match the
failure, promote blames the plan's last member anyway. It files a fix task
against that member and holds it. At plan 29's close a failure that predated the
plan (`test-cleanup-tmp.sh` Test 8) was filed as fix #413 against #411, which
had nothing to do with it. Whoever finishes last takes the blame for old
breakage, and the fix task's link points at the wrong work.

## Done when (automated)

- [x] When no member matches a failure, `promote plan:N` files one unattributed
      fix task: `**Fixes**: none`, no `**Held**` on any member, `**Crew**: none`
      (the orcha routes it), `**Tests**` naming the failing test script(s), and
      a member line added to the plan. Output says the failure matches no member's work and names the
      fix task. `bash docs/tests/test-promote.sh` asserts this (rewrite Test
      14b, which today expects a fix for the last member, #743).
- [x] Re-running `promote plan:N` while that unattributed fix task is still
      open lists it again and files no second one. `bash
      docs/tests/test-promote.sh` asserts one fix task after two runs.
- [x] A failure that matches a member still files a fix against that member and
      holds it, as today. The existing Test 14 cases keep passing.
- [x] The sign-off is still refused while the suite is red, and nothing moves.
      `bash docs/tests/test-promote.sh` asserts exit 1 and every member still
      in review/.
- [x] `bash docs/tests/run-all.sh` passes.

## Signoff (human)

None: the automated checks cover it.

## Notes

- Decided: no baseline of past failures. Attribute by file match only; an
  unmatched failure is unattributed. A red suite still refuses the sign-off;
  the unattributed fix task is the path back to green.
- The fallback is `[ -n "$TARGETS" ] || TARGETS="$LAST"` in `promote.sh`'s
  plan:N failure routing. Replace it with the unattributed path.
- `sprintbias_file_fix_task` (`lib.sh`) takes an original id, refuses an
  original outside review/, and always writes `Fixes` and `Held`. Give it an
  unattributed mode that takes the plan instead (an empty id plus the plan
  file), skipping the original's lookup, `Fixes`, `Held` and dependent
  re-checks. Decided (audit 2026-11-11): a mode, not a sibling, because the
  report-to-Done-when parsing must stay one code path.
- Pick a stable way to recognize "an open unattributed fix task for this plan"
  so the second run can find it, for example its title or a field. Keep it
  plain and documented in the function header.
- Update DOCUMENTATION.md in the same change: the `Fixes` line in Task fields
  (an unmatched failure files a fix with `Fixes: none` on the plan) and crew
  rule 4 ("routes each fix to the member who built the original"; an
  unattributed fix goes to the closest lane, like any task no lane covers).
- Decided (audit 2026-11-11, replaces the earlier "plan's lead" call): the fix
  task's `**Crew**` stays `none`. A plan's `**Crew**` names its orcha
  (`set_plan_crew` in crew.sh writes the orcha's name there), not a lane, so
  copying it would route build work to the orcha; rule 4 already has the orcha
  send a task no lane covers to the closest lane.
- Decided: the second run finds the open unattributed fix through the plan
  member line it already gets: the plan then reads backlog, not review, so
  plan:N stops at the "Still open" list before the suite runs and files
  nothing. The function header still documents a stable marker (title
  `Fix plan N: full suite failed at sign-off`), because a hand-moved or
  re-membered task must stay recognizable; the test asserts the one-file count.
- Decided: the unattributed fix's `## Problem` says the failure matched no
  member's files and may predate the plan. Its `**Tests**` lists the failing
  scripts the suite log names (`run-all.sh` prints `script FAIL (<name>)`) that
  exist under docs/tests/, else the suite command's script when that is a
  docs/tests/ path, else `none`. Decided (audit 2026-11-11): failing scripts
  first, because the fix's proof then reruns the one broken script (e.g.
  `test-cleanup-tmp.sh`), not the whole suite.

## References

docs/sprintbias/scripts/promote.sh (promote plan:N failure routing)
docs/sprintbias/lib.sh (sprintbias_file_fix_task)
docs/tests/test-promote.sh

## Grounding

**Sources:** `docs/sprintbias/scripts/promote.sh` (plan:N sign-off and failure routing), `docs/sprintbias/lib.sh` (sprintbias_file_fix_task, sprintbias_plan_add_member, sprintbias_plan_open_fixes), `DOCUMENTATION.md` (Task fields: `Fixes`, `Held`), `docs/plans/.TEMPLATE-plan.md` (plan `**Crew**` field), `docs/tests/test-promote.sh` (promote suite)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Voice, Terminal Cards (the new output line); `DOCUMENTATION.md` → Task fields (`Fixes` text when it changes).
**Terms:**
- None. The project has no glossary or lexicon yet (#486 will write LEXICON.md).
**Conflicts:**
- The task says "the plan's lead"; plans record no lead, only `**Crew**`, and crew files mark an orcha and a plan's `**Crew**` holds the orcha's name → Decided: the fix's `**Crew**` stays `none` and the orcha routes it (see Notes).
- `sprintbias_file_fix_task` requires a review/ original and always writes `Fixes`/`Held` → add an unattributed mode or sibling that takes the plan, as Notes say; the attributed path keeps its contract.
- DOCUMENTATION.md says a failing full suite files a fix with `Fixes` naming the task it repairs → add that an unmatched failure files an unattributed fix (`Fixes: none`) on the plan; a Doc follow-up if left out.
- Test 14b asserts the old last-member fallback → rewrite it, as Done when says.

**Touching:** docs/sprintbias/scripts/promote.sh, docs/sprintbias/lib.sh, docs/tests/test-promote.sh, DOCUMENTATION.md, docs/sprintbias/help/promote.md, docs/sprintbias/guides/crew.md, docs/guides/command-matrix.md, CHANGELOG.md


## Questions

**Status: READY**

### Already complete
- Attributed routing works: `promote.sh:661-672` files a fix per member whose files the failing lines name (`member_hit`), and holds it; Test 14 covers it and passes (`test-promote.sh`: 189 passed, 0 failed today).
- Red suite refuses sign-off and moves nothing (`promote.sh:673-676`, exit 1; Test 14 asserts `all_review`).
- A re-run with an open fix member stops at the "Still open" list before the suite (`promote.sh:501-528`), so a member-linked unattributed fix already blocks a second filing.
- Not done: `promote.sh:666` still falls back to `TARGETS="$LAST"`; Test 14b still expects `*-fix-743-*`.

### Remaining work
- Replace the last-member fallback with an unattributed fix: `Fixes: none`, no `Held` anywhere, `Crew` from the plan's `**Crew**` when set, member line on the plan, output naming the fix and saying no member's work matched.
- Unattributed mode (or sibling) of `sprintbias_file_fix_task` taking the plan, with its header documenting the stable marker.
- Rewrite Test 14b; add the two-run "one fix task" check and the exit 1 / all-in-review check for the unmatched case.
- Update DOCUMENTATION.md's `Fixes` line for the unattributed case.
- `bash docs/tests/run-all.sh` green.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-11 · `bash docs/tests/run-all.sh` · 55 passed, 1 failed: `test-manual-lean.sh` "manual is 3936 words (> 3900)". Fixed by tightening the new DOCUMENTATION.md lines; `bash docs/tests/test-manual-lean.sh` 57 passed, 0 failed.
- 2026-11-11 · `bash docs/tests/run-all.sh` · 56 passed, 0 failed.

## Completed

**Summary**: A full-suite failure at `promote plan:N` that matches no member's files now files one unattributed fix task on the plan (`Fixes: none`, nothing held, `Tests` = the failing scripts) instead of blaming the plan's last member.

Tests run: `bash docs/tests/test-promote.sh` (219 passed, 0 failed after the breaker's Test 14d), `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`.

### Decided
- Decided: the unattributed mode is `sprintbias_file_fix_task "" REPORT [TITLE] PLAN_FILE [TESTS]`, because an empty id plus the plan file keeps the report-to-Done-when parsing on one path, as the audit called.
- Decided: the failing-script lookup (`failing_tests` in promote.sh) lives with the suite run, not in lib.sh, because only promote has the suite log and command.
- Decided: the unattributed fix joins the plan through `sprintbias_plan_add_member` (last line of ## Member tasks), because it repairs the plan, not a member, so there is no original's line to sit under.
- Decided: its proof line reads "The failing tests pass: `bash docs/tests/<script>`", because there is no original whose tests could "still pass".
- Decided: the help page, crew guide and command matrix were updated alongside DOCUMENTATION.md, because they described the old last-member fallback.

### Edges found
- quoting: an apostrophe inside `${var:-…'s…}` in a double-quoted bash string opens a single quote and breaks the parse; awk text uses `\047` and plain branches instead.
- budget: the manual's 3,900-word cap (`test-manual-lean.sh`) failed the first full run at 3,936 words after the new `Fixes` and rule 4 text; both were tightened to 3,898.
- path form: `TEST_SUITE=bash ./docs/tests/full-suite.sh` with no named failing script gave the unattributed fix `**Tests**: none`; `failing_tests` now strips a leading `./` (fixed, Test 14d).
- again and after: the unattributed fix lands, the suite stays red and the failure names nothing its files cover: a second `Fixes: none` fix with the same marker title was filed; promote now routes it back to the landed unattributed fix (`Fixes: #<that fix>`), members stay unheld (fixed, Test 14d).

### Files changed
docs/sprintbias/scripts/promote.sh
docs/sprintbias/lib.sh
docs/tests/test-promote.sh
DOCUMENTATION.md
docs/sprintbias/help/promote.md
docs/sprintbias/guides/crew.md
docs/guides/command-matrix.md
CHANGELOG.md

**Breaker**: 7 cases tried · 2 fixed · 0 filed · $1.30

**Proof**: 2026-11-11 · bash docs/tests/test-promote.sh, bash docs/tests/test-manual-lean.sh, bash docs/tests/run-all.sh · pass
