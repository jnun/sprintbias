# Task 772: ship plan:N runs polish itself when the code moved since the last pass

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: none
**Dependents**: 786
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

`ship plan:N` refuses with "Not polished on this code yet" whenever the code changed after the plan's last green polish. The polish stamp covers the whole tree, so any landed task or release makes it stale, and a plan that waits a day for its human test almost always needs polish again. The person then runs polish by hand and ship a second time. Plan 36 sat for days this way: its only polish ended red, and nothing told the person what to do next. Sign-off should be one command.

## Done when (automated)

- [x] When the stamp is missing, `ship plan:N` runs the polish pass for the plan, then reaches the one close question in the same run on a green pass. `bash docs/tests/test-promote.sh`
- [x] When the stamp is stale (code changed since), the same happens. `bash docs/tests/test-promote.sh`
- [x] When polish files work or the suite stays red, ship moves nothing, exits 1, and names what polish filed and the next command (`./sprint.sh work`). `bash docs/tests/test-promote.sh`
- [x] A fresh stamp skips polish and runs no suite, as today. `bash docs/tests/test-promote.sh`
- [x] `ship plan:N --dry-run` with a missing or stale stamp runs no polish and no suite, moves nothing, and says ship polishes first. `bash docs/tests/test-promote.sh`
- [x] `help/ship.md` says ship polishes first when it needs to; `docs/guides/command-matrix.md` reads the same; `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`

## Signoff (human)

## Notes

- Consequence: `ship plan:N` runs polish itself when the code moved, was "Nothing moved. Run: ./sprint.sh polish plan:N", because sign-off should be one command and the person already asked to ship.
- Decided: keep the polish requirement and its whole-tree stamp, because the plan should close on code the suite proved; only the extra manual step goes.
- Decided: ship still asks once before moving files, after polish passes, because the person's yes covers what is closed, not the AI run before it.
- Decided: `--dry-run` runs no polish, because a dry run moves nothing and spends no AI; it names that ship polishes first.
- Decided: polish runs after the plan-state, live-run and outside-hold gates and the Checks, and before the close question, because those gates already stop a sign-off and an AI pass spent on a plan that cannot close is waste.
- Decided: ship runs the same pass as `polish plan:N` (one code path in `polish-lib.sh`), because two polish entry points would drift.
- Filed 2026-12-02 after `ship plan:36` refused on a plan whose only polish (2026-11-28) ended red; the person audits it before work.

## References

docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/help/ship.md
docs/sprintbias/scripts/polish-lib.sh
docs/tests/test-promote.sh

## Grounding

**Touching:** docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/help/ship.md, docs/tests/test-promote.sh, docs/tests/test-edge-cases.sh, docs/guides/command-matrix.md, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/lib.sh
**Sources:** `docs/sprintbias/help/_registry` (ship command; no new command or flag), `DOCUMENTATION.md` (manual: `ship plan:N` is the sign-off, polish runs the suite), `docs/guides/running-tests.md` (unit-script contract test-promote.sh keeps)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (one check per case: missing stamp, stale stamp, fresh stamp, red polish, dry-run); `docs/sprintbias/guides/build.md` → ## Docs in step (help, matrix and changelog move with the command)
**Terms:**
- **signed off** — in `done/`. Only `ship` moves work there: on its own when **Tests** pass, with your approval otherwise.
**Conflicts:**
- `help/ship.md` ## Plan sign-off and `docs/guides/command-matrix.md` say `ship plan:N` "runs no suite and no breaker" and refuses on a stale stamp → this task rewrites both: it runs polish (suite and breaker) only when the stamp is missing or stale.
- test-promote.sh Test 14 asserts an unpolished plan "runs no suite" → rewritten to the new behavior, with polish's AI lanes stubbed.

## Questions

**Status: READY**

### Already complete
- `ship.sh` plan:N path checks `sprintbias_polish_fresh "plan-N"` and on a fresh stamp prints "✓ Polished <date>" and proceeds (Test 12, Test 14 dry-run).
- `polish-lib.sh` `sprintbias_polish_pass` already does the whole pass and writes `docs/tmp/polish-plan-N.pass` only on green with nothing filed; returns 1 otherwise, 3 when a live run holds a member.
- A fresh stamp already skips any suite run.

### Remaining work
- `ship.sh` plan:N: on a missing or stale stamp, run the plan's polish pass (members in review with proof, no human task) instead of exiting; on green continue to the close question, else exit 1 naming what polish filed and `./sprint.sh work`.
- `--dry-run` reports that ship polishes first and runs nothing.
- Rewrite test-promote.sh Test 14 and add cases for stale stamp, red polish and dry-run, with the AI lanes stubbed.
- Update `help/ship.md` (plan sign-off step 2, intro, exit codes), `docs/guides/command-matrix.md`, and a `CHANGELOG.md` Changed bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `ship plan:N` now runs the plan's polish pass itself when the polish stamp is missing or stale, then asks the close question in the same run; a pass that files work or stays red moves nothing, exits 1 and names what it filed and `./sprint.sh work`.

Tests run: `bash docs/tests/test-promote.sh` (241 pass), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, `bash docs/tests/test-polish-routing.sh`, `bash docs/tests/test-promote-break.sh`, `bash docs/tests/test-edge-cases.sh`, `bash docs/tests/test-work-pipeline.sh`.

New tests guard: Test 14 (missing and stale stamp polish then reach the close question; the y closes), Test 14b (red polish moves nothing, exits 1, names the filed fix task and `./sprint.sh work`, writes no stamp), Test 14c (fresh stamp runs no polish and no suite; `--dry-run` on a stale or missing stamp runs nothing and says ship polishes first). Polish lanes run on the shared stub (`lib-work-stub.sh --stub`).

### Decided
- Decided: fixed a failing Check on ship plan:N now names ./sprint.sh ship plan:N as the re-run, because bare ship leaves a started plan's members waiting, so the person never reaches sign-off
- Decided: fixed help/ship.md ## Plan sign-off now names the outside-prerequisite hold and the Checks that run before polish because the numbered steps read as ship's order and left out two gates that stop the plan before polish (its test still fails: bash docs/tests/test-promote.sh), because the numbered steps read as ship's order and Tests 14d/14e in test-promote.sh asserted lines the page had lost; bash docs/tests/test-promote.sh passes 297/0
- Decided: fixed DOCUMENTATION.md, help/polish.md, the help/ship.md intro and the CHANGELOG bullet said ship plan:N polishes only when the code moved since the last green polish; each now also covers a plan with no green pass yet (missing stamp), because ship.sh polishes on a missing stamp too, the plan-36 case (only polish ended red) the task exists for
- Decided: fixed the DOCUMENTATION.md main path said ship "polishes first when the code moved since" with no reference point; it now says since that pass, because the person needs to know which change triggers the polish
- Decided: fixed help/ship.md back under its 1100-word cap (1122 → 1095) by cutting the duplicate `ship 293 294` usage line, the re-run clause the Checks step repeated from ship's own output, and tightening the --dry-run and exit lines, because test-policy.sh caps each help page and the plan-52 polish additions pushed it over; bash docs/tests/run-all.sh passes 75/75
- Decided: fixed the crew lead's plan-close prompt said ship plan:N "files a fix task per failure"; it now says ship runs polish, which fixes what it can and files the rest, because ship now polishes in place rather than filing per failure
- Decided: fixed help/polish.md said any later code change "asks for polish again"; it now says ship plan:N runs the pass itself on a stale stamp, because the old line sent the person back to a manual polish run, the exact step task 772 removes
- Consequence: `ship plan:N` runs polish itself when the code moved, was "Nothing moved. Run: ./sprint.sh polish plan:N", because sign-off should be one command and the person already asked to ship.
- Decided: the members a plan's pass covers moved from `polish.sh`'s local `_plan_files` into `polish-lib.sh` as `sprintbias_polish_members`, and ship calls `sprintbias_polish_pass` with it, because one code path keeps `polish plan:N` and ship from drifting.
- Decided: ship names the tasks polish filed from a per-run list (`SPRINTBIAS_POLISH_FILED_LIST`), passing them on to a caller's list when one is set, because the person needs ids, not a count.
- Decided: polish runs 2 lanes at once, 4 in fast mode, as `polish` does by default, because ship has no lane flags for the plan path.
- Decided: in emit mode a non-green pass says to run the polish steps above and re-run `ship plan:N`, because there `./sprint.sh work` is not the next step.
- Decided: `--dry-run` on a missing or stale stamp exits 0, because it moves nothing and only previews.
- Decided: the live-run gate is step 2 in `help/ship.md` and the polish step 3, because that is the order ship runs them.
- Decided: fixed `help/polish.md`, which said a later code change "asks for polish again", to say `ship plan:N` runs the pass itself on a stale stamp, because that line sent the person back to a manual polish run; Test 14d in test-promote.sh guards it.
- Decided: fixed the crew lead's plan-close prompt in `crew.sh`, which said `ship plan:N` "files a fix task per failure", to say it runs polish, which fixes what it can and files the rest, because ship now polishes rather than filing per failure.
- Decided: fixed the `DOCUMENTATION.md` main-path line to say ship polishes again when the code moved since that pass, because "moved since" named no point in time.
- Decided: fixed DOCUMENTATION.md at 2503 words (cap 2500) by tightening the main-path sentence to "`ship plan:N`, your sign-off, re-polishes first if the code moved since that pass", because test-manual-lean.sh caps the manual at 2,500 words and the reference point "since that pass" had to stay
- Decided: fixed the manual, `help polish`, the `help ship` intro and the CHANGELOG bullet, which said ship polishes only when the code moved since the last green polish; they now also cover a plan with no green pass yet (missing stamp), because a plan whose only polish ended red (plan 36) is exactly the case ship now polishes; Test 14d in test-promote.sh guards each.
- Decided: fixed help/ship.md ## Plan sign-off, which skipped the outside-prerequisite hold and the Checks that run before polish; step 2 now names both, because the numbered steps read as ship's order and a Checks failure stops the plan before polish spends any AI; Test 14e in test-promote.sh guards it
- Decided: fixed a failing Check on `ship plan:N` naming `./sprint.sh ship` as the re-run; it now names `./sprint.sh ship plan:N`, because bare ship leaves a started plan's members waiting and the person would not reach sign-off; Test 14e guards it
- Decided: fixed help/ship.md ## Plan sign-off step 2 to say a failing Check exits 1 before any polish and names `./sprint.sh ship plan:N`, and the intro to say `--dry-run` names when ship polishes first, because the numbered steps read as ship's order and the dry-run line had dropped out; Tests 14d and 14e in test-promote.sh guard both

### Assumptions
- A plan's polish pass with no landed non-human members returns green without a stamp, and ship goes on to the close question; the plan-state gate makes this rare.

### Edges found
- dry-run: a stale stamp used to exit 1; it now exits 0 and runs nothing.
- shared file: `docs/tests/test-edge-cases.sh` Test 7 asserted the old "./sprint.sh polish plan:12" dry-run line; one assertion now reads "ship polishes first". Task 778 also touches that file; only that line changed.

### Files changed
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/help/ship.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-promote.sh
- docs/tests/test-edge-cases.sh
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-promote.sh; bash docs/tests/test-docs.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-edge-cases.sh · pass

**Breaker**: 10 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed
