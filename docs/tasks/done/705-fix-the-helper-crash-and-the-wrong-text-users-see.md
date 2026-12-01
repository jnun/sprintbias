# Task 705: Fix the helper crash and the wrong text users see (plan why, suite at sign-off, crew up, model roles)

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: 718
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-no-stale-refs.sh, docs/tests/test-promote.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-policy.sh, docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/plan.md, docs/sprintbias/config, GETSTARTED.md, docs/sprintbias/scripts/model.sh, docs/sprintbias/help/model.md, docs/tests/test-promote.sh, docs/tests/test-policy.sh, docs/tests/test-work-resume.sh, docs/tests/test-no-stale-refs.sh, setup.sh

## Problem

A best-effort helper can end a work or promote run: three callers (lib.sh:1650, lib.sh:3207, lib.sh:5505) parse create-task.sh's output with a pipeline that exits the caller under `set -euo pipefail` when no path comes back. Several messages describe behavior wrongly: work.sh:2382 sends users to `./sprint.sh plan why`, which plan.sh does not dispatch; help/plan.md:198 and config:116-118 say `promote plan:N` runs the full suite, which polish runs (polish-lib.sh:211); GETSTARTED.md:83 shows `crew orcha plan:7` as "one terminal per member", which is `crew up plan:7`. model.sh:31 KNOWN_ROLES lists EXCELLENCE and POLISH, which nothing resolves, and lacks CREW, which crew.sh resolves, so `model set polish X` silently does nothing and `model set crew X` is refused.

## Done when (automated)

- [x] One `sprintbias_new_task TITLE` helper in lib.sh prints the new task path or returns 1; lib.sh:1650, :3207 and :5505 use it; test-promote.sh stubs create-task.sh to print no path under `set -euo pipefail` and proves the caller goes on with a one-line warning
- [x] work.sh:2382 points to `./sprint.sh plan check $plan`; help/plan.md:198 and config:116-118 say polish runs the full suite and `promote plan:N` runs none; test-no-stale-refs.sh fails on `plan why`; test-work-resume.sh:379 expects the `plan check 7` line
- [x] GETSTARTED.md:83 shows `crew up plan:7` for one terminal per member
- [x] model.sh KNOWN_ROLES equals the set of roles passed to `sprintbias_tier_model` and `sprintbias_resolve_model` in lib.sh and scripts/; config drops MODEL_EXCELLENCE and MODEL_POLISH and gains MODEL_CREW; help/model.md and model.sh's usage text list the same set (drift and sprint go); setup.sh's `_model_keys` (setup.sh:1992) holds MODEL_DEFAULT plus that set and its dead-key strip (setup.sh:1890-1896) gains MODEL_EXCELLENCE, MODEL_POLISH and MODEL_DRIFT; test-policy.sh computes both sets with grep and fails when they differ
- [x] The dead SPRINTBIAS_SIGNOFF_HEADING (lib.sh:2600), SPRINTBIAS_DEP_MISSING_AS (lib.sh:3497) and SPRINTBIAS_TEST_RUN (lib.sh:1460) are gone
- [x] The named Tests pass

## Signoff (human)

None — every outcome is proven by the named tests.

## Notes

Audit: engine auditor item 4 (crash, reproduced with `bash -c 'set -euo pipefail; f(){ local t; t="$(printf "x\n"|grep -oE zzz|tail -1)"; echo after; }; f'`), item 15; scripts auditor item 3; manual auditor items 2, 3, 12; help auditor items 4, 5. Also drop dead SPRINTBIAS_SIGNOFF_HEADING (lib.sh:2600), SPRINTBIAS_DEP_MISSING_AS (lib.sh:3497), SPRINTBIAS_TEST_RUN (lib.sh:1460).

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: the round-count item is dropped, because pipeline.sh already agrees with itself: "round $ROUND of 4" (pipeline.sh:141) and "after 3 look-again rounds" (:169) both describe round 1 plus at most 3 look-again rounds, capped at `ROUND -ge 4` (:166).
- Decided: the role-set check computes the resolved roles from the code instead of a fixed list, because #708 and #710 delete the last callers of CODE_AUDIT, ACCEPT and AUDIT, and the check then makes each of them drop its role in the same change.
- Decided: setup.sh's dead-key strip (setup.sh:1885-1900) gains MODEL_EXCELLENCE and MODEL_POLISH, because an updated project otherwise keeps keys nothing reads.
- Decided: MODEL_DRIFT joins the strip and leaves setup.sh's `_model_keys`, help/model.md and model.sh's usage, because nothing resolves DRIFT (no `sprintbias_tier_model DRIFT` anywhere) and the role-set check makes every listed set equal the resolved one.
- Decided: the three create-task.sh callers keep their own failure policy on top of the helper: the doc tracker (lib.sh:1650) warns and returns 0; the fix-task and human-test callers (lib.sh:3207, :5505) print the output and return 1 to their caller, which already treats that as a warning, because the crash is the pipeline exit, not the return code.
- Consequence: `./sprint.sh model set crew X` sets the crew session model, and `model set excellence|polish|drift` is refused, was accepted and silently ignored, because the settable roles now equal the roles the code resolves.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `docs/sprintbias/lib.sh` — create-task callers 1650, 3207, 5505; `sprintbias_tier_model` 603; dead vars 1460, 2600, 3497
- `docs/sprintbias/scripts/work.sh:2382`, `docs/tests/test-work-resume.sh:379`
- `docs/sprintbias/scripts/polish-lib.sh:211` (`_sb_polish_suite`), `docs/sprintbias/scripts/promote.sh:32` (promote runs no suite)
- `docs/sprintbias/scripts/model.sh:31`, `docs/sprintbias/scripts/crew.sh:358` (`sprintbias_tier_model CREW`), `setup.sh:1885-1900`, `setup.sh:1992`

## Grounding

**Sources:** `CONTRIBUTING.md` (repo map, change steps), `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding, `docs/sprintbias/guides/test.md` → ## Edge cases (malformed: create-task prints no path), `CLAUDE.md` → Instruct positively (message wording)
**Terms:**
- None.
**Conflicts:**
- config:116-118 and help/plan.md:198 say `promote plan:N` runs the full suite; promote.sh:32 says it runs none and polish does → the code wins; the text changes to match it.
- test-work-resume.sh:379 asserts the stale `plan why 7` line → the test changes with work.sh:2382, so it joins **Tests** and **Touching:**.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- lib.sh:1650, :3207, :5505 still parse create-task.sh output with an inline `grep -oE … | tail -1` pipeline; no `sprintbias_new_task` helper exists.
- work.sh:2382 still prints `./sprint.sh plan why $plan`; test-work-resume.sh:379 asserts it.
- config:116-118 and help/plan.md:198-199 still say sign-off runs the full suite.
- GETSTARTED.md:83 still shows `crew orcha plan:7`.
- model.sh:31 KNOWN_ROLES still lists EXCELLENCE and POLISH and lacks CREW; the code resolves WORK CHAT GATE FEATURE IDEA PROFILE CODE_AUDIT BREAK ACCEPT AUDIT TRIAGE PLAN_THINK CREW.
- SPRINTBIAS_SIGNOFF_HEADING (lib.sh:2600), SPRINTBIAS_DEP_MISSING_AS (lib.sh:3497) and SPRINTBIAS_TEST_RUN (lib.sh:1460) are still present.

### Remaining work
- Add `sprintbias_new_task` to lib.sh and route the three callers through it; stub test in test-promote.sh.
- Fix work.sh:2382 and test-work-resume.sh:379; add the `plan why` guard to test-no-stale-refs.sh.
- Correct config and help/plan.md suite wording; GETSTARTED.md `crew up plan:7`.
- Align KNOWN_ROLES, config MODEL_* keys, help/model.md, model.sh usage and setup.sh key lists with the resolved set; add the computed set check to test-policy.sh within its word cap.
- Delete the three dead variables; one CHANGELOG bullet for the model role change.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A shared `sprintbias_new_task` helper stops a missing task path from ending a work or promote run, the stale `plan why`, sign-off suite and `crew orcha` text now matches the code, and the settable model roles equal the roles the code resolves, checked by test-policy.sh.

Tests run: test-promote.sh (207/0), test-policy.sh (212/0), test-no-stale-refs.sh (26/0), test-work-pipeline.sh (115/0), test-work-resume.sh (140/0), `./sprint.sh validate --commands` (clean). Test 24's stub makes HEAD's lib.sh exit 1 before "after", so the test catches the crash.

### Decided
- Decided: `sprintbias_new_task` sends create-task's output to stderr on failure, because callers then keep their own policy with one line each: the doc tracker drops stderr and prints its one-line warning, and the fix-task and human-test callers pass it on and return 1.
- Decided: config:121's "full suite at sign-off" (PROOF_RERUNS) also now reads "in polish", because it made the same wrong claim.
- Decided: test-policy.sh also checks config's MODEL_* keys, setup.sh's `_model_keys`, help/model.md and model.sh's Roles: usage against the resolved set, because each one is a list that can drift.
- Consequence: `./sprint.sh model set crew X` sets the crew session model, and `model set excellence|polish|drift` is refused, was accepted and silently ignored, because the settable roles now equal the roles the code resolves.

### Edges found
- malformed: create-task.sh exits 0 but prints no path. Every caller now goes on (Test 24).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/model.sh
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/model.md
- docs/sprintbias/config
- GETSTARTED.md
- setup.sh
- docs/tests/test-promote.sh
- docs/tests/test-policy.sh
- docs/tests/test-work-resume.sh
- docs/tests/test-no-stale-refs.sh
- CHANGELOG.md

Overlap: #707 also touched setup.sh and test-no-stale-refs.sh, in separate sections; nothing collided.

**Proof**: 2026-11-29 · bash docs/tests/test-promote.sh && bash docs/tests/test-policy.sh && bash docs/tests/test-no-stale-refs.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
