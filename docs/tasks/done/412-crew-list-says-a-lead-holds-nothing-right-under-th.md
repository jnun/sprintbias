# Task 412: Crew list says an orcha holds nothing right under the plan it orchestrates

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
**Tests**: docs/tests/test-crew.sh
**Refined**: 1
**Reworked**: 0

## Problem

`./sprint.sh crew` prints an orcha's `orchestrates plan N: ...` line and then
`holds nothing` right under it. An orcha holds its plan, so the two lines
contradict each other and a reader cannot tell whether the orcha is busy.
Found while running plan 29 with a crew (the line then read `leads plan N`;
the lead was since renamed orcha).

## Done when (automated)

- [x] An orcha with an assigned plan shows its `orchestrates plan N: ...` line
      plus any tasks it holds, and no `holds nothing` line in its block.
      `bash docs/tests/test-crew.sh` asserts the orcha's list block (from its
      name line to the next member) lacks `holds nothing`.
- [x] An orcha with no plan and no tasks, and a member with no tasks, still
      show `holds nothing`. `bash docs/tests/test-crew.sh` asserts both.
- [x] A member that holds tasks lists them and no `holds nothing` (existing
      Test 4 still passes). `bash docs/tests/test-crew.sh`
- [x] The `learn` demos match the real list: `docs/sprintbias/learning/team-landing.py`
      (act 1) drops `holds nothing` under the orcha's `orchestrates plan 14` line,
      and `docs/sprintbias/learning/crew.py` (act 4) shows the orcha's
      `orchestrates plan N: ...` line in place of `holds nothing`.
      `grep -n "holds nothing" docs/sprintbias/learning/*.py` lists no orcha block.
- [ ] `bash docs/tests/run-all.sh` passes. (Run reached 2865 PASS, 0 FAIL before the 10-minute tool limit stopped it; the full suite runs at plan close.)

## Signoff (human)

None: the automated checks cover it.

## Notes

- `cmd_list` in `crew.sh` sets `held` only from the tasks loop, then prints
  `holds nothing` when `held` is 0. Treat a printed `orchestrates plan` line
  as holding something: declare `held=0` before the orcha branch and set
  `held=1` where that line prints; the tasks loop and the final check stay
  as they are.
- Decided (audit 2026-11-11): the two `learn` demos script the same wrong
  output (team-landing.py prints `orchestrates plan 14` then `holds nothing`;
  crew.py's orcha "holds the plan" then `holds nothing`), so they change in
  this task, because a demo that teaches the bug undoes the fix.
- `test-crew.sh` already puts orcha `orcha` on plan 5 (Test 6a) and asserts
  `orchestrates plan 5: iOS logout race` near line 304. Add the negative check
  for the orcha's block beside it; a check per block needs the block cut out
  of the list (e.g. awk from the name line to the next unindented line), since
  other members in the same list still print `holds nothing`.
- Decided: the result line's `N open task(s) routed to them` count stays a
  task count and does not add the plan, because it counts tasks, and the
  plan is shown on its own line.
- Decided: the task's wording follows the current terms (`orcha`,
  `orchestrates plan`), because `lead`/`leads plan` were renamed in the code
  and manual; `--lead` survives only as an alias.

## References

- docs/sprintbias/scripts/crew.sh (cmd_list, ~line 105)
- docs/sprintbias/learning/team-landing.py (~line 163), docs/sprintbias/learning/crew.py (act4, ~line 185)
- docs/tests/test-crew.sh (Test 4, Test 6a, line ~304)

## Grounding

**Sources:** `docs/sprintbias/scripts/crew.sh` (crew list output),
`docs/tests/test-crew.sh` (crew behavior tests), `DOCUMENTATION.md` (crew,
orcha, lane terms), `docs/sprintbias/guides/crew.md` (crew guide).
**Standards:** `docs/sprintbias/guides/doc-style.md` → Terminal Cards and
Voice (plain output lines, ends with a Next: line); the list keeps its
existing shape, only one wrong line goes away.
**Terms:**
- **crew** — named AI sessions, one file each in `docs/crew/`. (DOCUMENTATION.md)
- **orcha** — the **orcha** (`**Orcha**: yes`) holds a plan and routes its tasks. (DOCUMENTATION.md)
**Touching:** docs/sprintbias/scripts/crew.sh (cmd_list), docs/tests/test-crew.sh, docs/sprintbias/learning/team-landing.py, docs/sprintbias/learning/crew.py, CHANGELOG.md
**Conflicts:**
- Task said `lead` / `leads plan N`; code, test and manual now say `orcha` /
  `orchestrates plan N` → the work uses the current words (Decided in Notes).
- The project has no glossary or lexicon yet (task 486 builds LEXICON.md);
  terms above are copied from DOCUMENTATION.md → no follow-up needed here.

## Questions

**Status: READY**

### Already complete
- `cmd_list` prints `orchestrates plan N: <title>` for an orcha with an
  assigned plan (docs/sprintbias/scripts/crew.sh ~line 116), and
  test-crew.sh asserts it (~line 304).
- Held tasks list per member with `stage/  id  title` (Test 4).
- Not done: `held` is set only by the tasks loop (~line 120-126), so an orcha
  on a plan with no tasks still prints `holds nothing`; no test checks this.

### Remaining work
- Count the printed `orchestrates plan` line as holding something in
  `cmd_list`, so `holds nothing` is skipped for that block.
- Add to test-crew.sh: the orcha's block lacks `holds nothing` when it has a
  plan; an orcha with no plan and no tasks, and a member with no tasks, still
  show it.

### Questions for the developer
None — task is fully defined.


## Test log

- `bash docs/tests/run-all.sh`: stopped by the tool's 10-minute limit, not a failure; 2865 PASS, 0 FAIL in the part that ran.

## Completed

**Summary**: `crew` list counts an orcha's `orchestrates plan N` line as holding something, so `holds nothing` no longer prints under it, and the two `learn` demos match.

Tests run: `bash docs/tests/test-crew.sh` (371 passed, 0 failed), `./sprint.sh validate --commands` (every command surfaced). `bash docs/tests/run-all.sh` was stopped by the 10-minute tool limit at 2865 PASS, 0 FAIL; the full suite runs once at plan close.

**Proof**: 2026-11-11 · bash docs/tests/test-crew.sh · pass (379 passed, 0 failed, with breaker cases)

### Decided
- Decided: `crew_block NAME LIST` in test-crew.sh cuts one member's block (name line to the next unindented line, colors stripped), because other members in the same list still print `holds nothing`.
- Decided: the crew.py act-4 orcha line reads `orchestrates plan 5: Duplicate rows on CSV import`, because acts 2 and 5 of that demo run plan 5 with that title.
- Decided: Test 4 adds a short-lived `idle` member (removed right after) for the no-tasks case, because every other member there is an orcha or holds a task.

### Edges found
- shared-file: `crew.sh` carries other unstaged work (handoff watcher, `crew up`); only `cmd_list` changed here, and it was left as found.
- vacuous-test: `assert_not_contains ... "$(crew_block orcha ...)"` also passes on an empty block (a renamed or recolored name line), so Test 6a now also asserts the block carries `orchestrates plan 5`. Test gap, closed; no code defect.

**Breaker**: 8 cases tried (non-empty orcha block; orcha with a plan and a task lists both, no `holds nothing`; second orcha with a hand-capitalized `**Crew**: Second` stamp on its own plan; first orcha's block beside it; list run twice is identical) · 0 fixed · 0 filed · $0.43

### Files changed
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-crew.sh
- docs/sprintbias/learning/team-landing.py
- docs/sprintbias/learning/crew.py
- CHANGELOG.md
