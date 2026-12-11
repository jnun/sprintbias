# Task 685: One review pass per plan (break, audit, fix) replaces the per-task read-only audit

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683, 684
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-pipeline.sh
**Refined**: 0
**Reworked**: 0

## Problem

Every plan member goes through a read-only audit after it lands, and then
the plan gets a breaker and polish at the end. In plan 45 the audits took
about 26 AI-minutes for 8 tasks and filed 3 fix tasks that the polish pass
would have caught anyway; the breaker then tried 55 more cases. Since #668,
polish fixes in place with the whole change in view, which is how a model
reviews best. The per-task audit is now a second review of the same work.

## Done when (automated)

- [x] A plan member lands with proof and checks only; the plan's single polish
  pass (break, audit, fix) reviews all members together, and no step line
  for a per-task Audit prints (`bash docs/tests/test-work-pipeline.sh`).
- [x] A task in no plan keeps one review after it lands: the breaker when it
  lands, then bare polish's "tasks in no plan" pass, so it is still reviewed
  (`bash docs/tests/test-work-landing.sh`).
- [x] `work --audit` is gone: `_step_audit`, `RUN_AUDIT`, the emit-mode audit
  step and their tests are deleted, and `./sprint.sh work --audit` stops as
  an unknown flag; `polish --code <task>` still audits one task by hand
  (`bash docs/tests/test-work-landing.sh`).
- [x] On the same stub plan, AI sessions per plan drop by the number of
  members (a run with the old `--audit` measured before the deletion, one
  without after), and the run's cost line (#683) for both is recorded under
  ## Completed (`bash docs/tests/test-work-pipeline.sh`).
- [x] `help/work.md`, `DOCUMENTATION.md`, `docs/guides/command-matrix.md` and
  the BREAK comment in `docs/sprintbias/config` describe one review per plan
  and name no per-task audit (`./sprint.sh validate --commands`).

## Signoff (human)

- [ ] Run the next real plan with `./sprint.sh work plan N` and compare its
  cost line with plan 45's baseline (1 h 17 min, about 26 audit-minutes for
  8 tasks): the run reads faster and polish still catches what the audits
  did.

## Notes

- Decided: the per-task audit code goes, not just its call, because a
  switch to bring it back is a second system to keep.
- Consequence: `work --audit` is removed; a person audits one landed task
  with `./sprint.sh polish --code <task>`, was `work --audit` (a code audit
  as each task lands), because polish reviews every landed change once
  with the whole change in view (#668).
- Decided: the "before" session count is measured with `--audit` on the stub
  plan before the flag is deleted, because the default already skips the
  audit since #668 and the flag is the only way left to reproduce the old
  path.
- Decided: a task in no plan keeps its per-task breaker plus bare polish's
  no-plan pass as its one review, because that path already exists
  (polish.sh:355-361) and needs no new step.
- Decided: depends on #684 as well as #683, because plan 46 decided the
  single review pass reads its verdict through #684's one JSON reader.
- Decided: the real-plan comparison is a Signoff check, because it needs a
  live run on a real plan.

## References

docs/sprintbias/scripts/work.sh (RUN_AUDIT, _step_audit, _post_land)
docs/sprintbias/scripts/work-emit.sh (_audit_step)
docs/sprintbias/scripts/polish.sh (bare pass, tasks in no plan)
docs/sprintbias/help/work.md
docs/sprintbias/config (BREAK comment)
docs/guides/command-matrix.md
docs/tests/test-work-landing.sh
docs/tests/test-work-pipeline.sh
docs/plans/46-lean-into-the-ai-fewer-passes-fewer-parsers-every.md

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (command surfaces), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CONTRIBUTING.md` → Making a change (a retired flag updates help, manual and command matrix in the same change); `docs/sprintbias/guides/test.md` → Edge cases
**Terms:**
- **breaker** — a fresh agent that tries to break landed work, one per area in a plan's **polish** pass.
- **landed** — in `review/` with a proof line; its dependents may start.
**Conflicts:**
- `docs/sprintbias/config` BREAK comment still says plan tasks "get a read-only code audit beside their dependents", which the code dropped in #668 → the work rewrites the comment to the one review per plan.
- `help/work.md` (Landing steps, Quality chain, examples) and `command-matrix.md:136` still name `--audit` → the work rewrites them with the flag's removal.
**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/check-docs.sh, docs/sprintbias/help/work.md, docs/sprintbias/config, docs/guides/command-matrix.md, DOCUMENTATION.md, docs/tests/test-work-landing.sh, docs/tests/test-work-pipeline.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- Plan members already skip the per-task audit by default: `RUN_AUDIT=0`
  (work.sh:20), `_post_land` prints `· Audit: skipped — off ...`
  (work.sh:1784-1786); the background read-only audit pool was removed in
  8a9d7c9. test-work-pipeline.sh:141 checks no "Read-only audit" prints.
- A plan member gets no per-task breaker (`_break_this`, lib.sh:879); a task
  in no plan does, and bare polish runs "the tasks in no plan"
  (polish.sh:355-361, test-work-pipeline.sh Test 1).

### Remaining work
- Delete `--audit`, `RUN_AUDIT`, `_step_audit` and the Audit step call
  (work.sh:20, 77, 1728-1786), `_audit_step` (work-emit.sh:81-83), the stale
  check-docs.sh:105 comment, and the `--audit` cases in test-work-landing.sh
  (656-729, 817-860); add a case that `work --audit` stops as unknown.
- Measure sessions on the stub plan with `--audit` before deleting, then
  without, through #683's cost line; record both under ## Completed.
- Rewrite help/work.md (79-83, 249, 259), command-matrix.md:136, the config
  BREAK comment (59-66) and any DOCUMENTATION.md mention to one review per
  plan; one CHANGELOG bullet under ### Changed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The per-task code audit is deleted, so a plan member lands on proof and checks, and the plan's one polish pass reviews all members together. `work --audit` now stops as an unknown flag.

Tests run: `bash docs/tests/test-work-pipeline.sh` (95 passed), `bash docs/tests/test-work-landing.sh` (180 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`.

### Sessions measured (stub plan 1, two members, test-work-pipeline.sh board)
- Before, with `--audit`: `▸ Cost: 7s wall · 0m AI in 8 sessions · 0 reruns · 0 repair rounds · 0m waiting`. That is 2 workers, 2 audit sessions per member (the stub auditor writes no JSON result, so polish --code took 2 steps) and the polish pass.
- After, with no audit: `▸ Cost: 4s wall · 1s AI in 4 sessions · 0 reruns · 0 repair rounds · 0m waiting`.
- The drop is 4 sessions: at least one per member, and here two each because the stub audit retried. Test 8 pins the 4.

### Decided
- Consequence: `work --audit` is removed. A person audits one landed task with `./sprint.sh polish --code <task>`. It was `work --audit` (a code audit as each task lands), and it goes because polish reviews every landed change once, with the whole change in view (#668).
- Decided: the per-task audit code goes, not just its call, and so does the unused `POLISH_SCRIPT` variable it alone read, because a switch to bring it back is a second system to keep.
- Decided: the Test 10 audit-verdict classifier cases are deleted with `_step_audit`, because they copied its deleted match logic. The C-locale STEPRE and multibyte-bracket checks stay, now on the Breaker line.
- Decided: DOCUMENTATION.md needed no change, because it already describes the polish pass (audit, breaker, suite failures) as a plan's one review and names no per-task audit.

### Edges found
- after: `work plan 1 --audit` now stops before the gate and starts no session (pipeline Test 8, landing Test 8).
- neighbors: `polish --code <task>` on a landed task still prints `✓ Code audit passed` (landing Test 8).

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-emit.sh
- docs/sprintbias/scripts/check-docs.sh
- docs/sprintbias/help/work.md
- docs/sprintbias/config
- docs/guides/command-matrix.md
- docs/tests/test-work-landing.sh
- docs/tests/test-work-pipeline.sh
- CHANGELOG.md

**Proof**: 2026-11-27 · bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-work-landing.sh · pass

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
