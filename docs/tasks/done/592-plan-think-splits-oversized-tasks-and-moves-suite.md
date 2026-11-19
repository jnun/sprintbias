# Task 592: plan think splits oversized tasks and moves suite sweeps out of feature tasks

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 591
**Dependents**: 594, 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-plan-think-report.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

`plan think` critiques a plan from its prose alone, so it plans a big task like a small one. Given the Shape facts, it can do the splitting while that is still cheap: before any worker starts.

## Done when (automated)

- [x] The `plan think` prompt carries the plan's Shape block from #591 (counts, critical path, widest set, overlap groups, one flag line per `split` / `sweep` member with its reason) as facts, rendered by the same lib.sh helper `plan check N` uses; the test's stub CLI saves the prompt it receives and the test checks it for a fixture plan with a field-shaped member (`bash docs/tests/test-plan-think-report.sh`)
- [x] The prompt's rule: split each `split` member into tasks that each fit one worker session (for example migration, rule change, screen), wired with **Depends on**; move each `sweep` into its own task that depends on the change; record each as a `- Decided:` line. Only members in `backlog/` or `next/` split, as today; a flagged member in `blocked/`, `doing/`, `review/` or `done/` stays as it is (`bash docs/tests/test-plan-think-report.sh`)
- [x] The prompt names overlapping Touching groups and leaves their order to the runner's shared-file rule, adding no waves (`bash docs/tests/test-plan-think-report.sh`)
- [x] Edge cases: a plan with no flagged member still gets its Shape facts and no flag lines; a shape helper that fails or prints nothing leaves the prompt as it is today and the run still completes (`bash docs/tests/test-plan-think-report.sh`)
- [x] The existing report, partial, failed and held cases in `docs/tests/test-plan-think-report.sh` still pass, and `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-plan-think-report.sh`, `bash docs/tests/test-policy.sh`)
- [x] `help/plan.md`'s plan think paragraph says it reads the Shape block, splits `split` members and moves `sweep` work into its own task (`bash docs/tests/test-plan-think-report.sh`, `./sprint.sh validate --commands`)

## Signoff (human)

- [ ] Run `./sprint.sh plan think` on a plan with one oversized member: the split tasks each read as one worker session, the sweep sits in its own task after the change, and each split shows as a `- Decided:` line.

## Notes

- Decided: no explicit waves. `work` already holds tasks whose files overlap until the other lands, and it does that as the run goes, which beats a fixed plan.
- Decided: plan think renders the Shape block by calling #591's lib.sh helper, never a second copy of the rule, because the rule must live once in the code and `plan check` and `plan think` must show the same flags.
- Decided: the split and sweep rule lives in the plan-think.sh prompt (Pass 1), not in a `sprintbias_policy` fragment, because only plan think acts on it; `test-policy.sh` stays as the regression guard for the shared fragments.
- Decided: a failed or empty shape helper is a warning-free fallback to today's prompt, because a helper step never blocks the main flow.
- Decided: the CHANGELOG gets one `### Changed` bullet ("plan think splits oversized tasks and moves suite sweeps into their own task"), because the behavior people see changes.

## References

docs/sprintbias/scripts/plan-think.sh (Pass 1 prompt)
docs/sprintbias/scripts/plan-check.sh (Shape block from #591)
docs/sprintbias/lib.sh (#591's shape helper)
docs/sprintbias/help/plan.md (plan think paragraph)
docs/tests/test-plan-think-report.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; no new command or flag, so unchanged), `docs/guides/running-tests.md` (unit-script contract the test follows), `CLAUDE.md` (## Human-owned actions), `CONTRIBUTING.md` (change steps: help page and CHANGELOG in step)
**Standards:** `docs/sprintbias/guides/build.md` → five steps (split and sweep are step 1–3 calls plan think already makes); `docs/sprintbias/guides/test.md` → ## Edge cases (the edge-case Done when line); `docs/guides/running-tests.md` → unit-script contract (sandboxed project, ends `Results: N passed, M failed`)
**Terms:**
- None.
**Touching:** docs/sprintbias/scripts/plan-think.sh, docs/tests/test-plan-think-report.sh, docs/sprintbias/help/plan.md (plan think paragraph only), CHANGELOG.md
**Conflicts:**
- #591 flags members in `blocked/` too, while plan think splits only `backlog/` and `next/` → the prompt leaves a flagged `blocked/` member as it is; the flag stays advice.
- #596 also edits `help/plan.md` → this task writes only the plan think paragraph; the runner's shared-file rule orders the two.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/plan-think.sh` builds its prompt from the plan file and the member list only; no Shape block, size, flag or overlap facts reach it.
- Pass 1 already limits cut, defer and split to `(backlog/)` and `(next/)` members, so the folder rule exists and only needs the flags behind it.
- `docs/tests/test-plan-think-report.sh` covers the change report and checks prompt text by grepping the script; its stub does not save the prompt it receives.
- The Shape helper is #591's work (in next/, not built yet).

### Remaining work
- Feed #591's Shape block into the plan think prompt, with a silent fallback when the helper fails or prints nothing.
- Add the split / sweep / Touching-group rule to Pass 1.
- Extend `test-plan-think-report.sh`: the stub saves its prompt; cases for a flagged plan, an unflagged plan and a failing helper.
- Update the plan think paragraph in `help/plan.md`; add a CHANGELOG `### Changed` bullet.

### Questions for the developer
None — task is fully defined.


## Plan Think

- **Verdict:** KEEP — the `plan think` prompt carries no shape facts today; #591's helper does not exist yet.

## Test log

- 2026-11-17 · flaky: bash docs/tests/test-policy.sh · 1 of 2 runs failed (last exit 1), then passed · filed docs/bugs/5-flaky-test-bash-docs-tests-test-policy-sh-592.md

## Completed

**Summary**: `plan think` now gets the plan's Shape block from `sprintbias_plan_shape` (the helper `plan check` uses) with a Pass 1 rule that splits `split` members, moves `sweep` work into its own task, and leaves overlap order to `work`.

Tests run: `bash docs/tests/test-plan-think-report.sh` (74 passed), `bash docs/tests/test-policy.sh` (184 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

### Decided
- Decided: the Shape facts and the split/sweep/overlap rule go in as one section that is added only when the helper succeeds and prints something, because with no facts the rule has nothing to act on, and the prompt then matches today's byte for byte.
- Decided: a split keeps its last part in the original task, which **Depends on** the parts filed before it with `newtask`, because every task that waits on the original then still waits for the whole change (re-decided by the breaker: keeping the first part let #594 and #595 start after part one).
- Decided: the helper-failure case runs a copied framework whose lib.sh overrides `sprintbias_plan_shape`, because the script sources lib.sh from its own folder and an env hook in shipped code would only exist for the test.
- Decided: a helper that fails after printing part of a block is treated as failed and its output is dropped, because half a block reads as facts that are wrong.

### Edges found
- helper: fails after printing partial output → output dropped (tested).
- helper: succeeds but prints nothing → section left out (tested).
- folder: a flagged member in blocked/ still shows a Flags line from #591; the prompt says it stays as it is (tested).

- order: a split that kept its first part in the original task let the original's dependents start after part one → the original keeps the last part (fixed, tested).
- neighbors: the Shape helper's Flags tail told plan check, plan start and the plan think prompt that plan think splits a `blocked/` member, while the prompt says it stays → the tail now reads "once it leaves blocked/" (fixed, tested).
- output: the `▸ Plan:` banner lost its space in this change (fixed, tested).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-plan-think-report.sh:175)
- Each test sets up what it needs — pass (docs/tests/test-plan-think-report.sh:41)
- Edge cases: again and after (run twice) — pass (docs/tests/test-plan-think-report.sh:217)
- Edge cases: empty, one, many, malformed (no flags, failing or empty helper, shell-looking paths) — pass (docs/tests/test-plan-think-report.sh:205)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/lib.sh:4346); evidence added to #600
- Follow the project's written standards (prompt fragment carries contract + policy line) — pass: the rule lives in the plan-think.sh prompt, not a lib.sh fragment (docs/sprintbias/scripts/plan-think.sh:156)
- Before release: person steps join the plan's human test — pass (docs/tasks/review/598-human-test-for-plan-43-plan-first-quality-build-au.md:33)
- Each Decided: line holds up — fail, fixed (docs/sprintbias/scripts/plan-think.sh:158)
- Helper steps never block the main flow — pass (docs/sprintbias/scripts/plan-think.sh:153)

**Breaker**: 11 cases tried · 3 fixed · 0 filed · $1.48

### Files changed
- docs/sprintbias/scripts/plan-think.sh
- docs/tests/test-plan-think-report.sh
- docs/sprintbias/help/plan.md
- docs/sprintbias/lib.sh
- docs/tasks/backlog/600-write-the-check-for-rule-neighbors-code-that-reads.md
- CHANGELOG.md

**Proof**: 2026-11-17 · bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-policy.sh · pass (flaky: 1 of 3 runs failed)
