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

- [ ] The `plan think` prompt carries the plan's Shape block from #591 (counts, critical path, widest set, overlap groups, one flag line per `split` / `sweep` member with its reason) as facts, rendered by the same lib.sh helper `plan check N` uses; the test's stub CLI saves the prompt it receives and the test checks it for a fixture plan with a field-shaped member (`bash docs/tests/test-plan-think-report.sh`)
- [ ] The prompt's rule: split each `split` member into tasks that each fit one worker session (for example migration, rule change, screen), wired with **Depends on**; move each `sweep` into its own task that depends on the change; record each as a `- Decided:` line. Only members in `backlog/` or `next/` split, as today; a flagged member in `blocked/`, `doing/`, `review/` or `done/` stays as it is (`bash docs/tests/test-plan-think-report.sh`)
- [ ] The prompt names overlapping Touching groups and leaves their order to the runner's shared-file rule, adding no waves (`bash docs/tests/test-plan-think-report.sh`)
- [ ] Edge cases: a plan with no flagged member still gets its Shape facts and no flag lines; a shape helper that fails or prints nothing leaves the prompt as it is today and the run still completes (`bash docs/tests/test-plan-think-report.sh`)
- [ ] The existing report, partial, failed and held cases in `docs/tests/test-plan-think-report.sh` still pass, and `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-plan-think-report.sh`, `bash docs/tests/test-policy.sh`)
- [ ] `help/plan.md`'s plan think paragraph says it reads the Shape block, splits `split` members and moves `sweep` work into its own task (`bash docs/tests/test-plan-think-report.sh`, `./sprint.sh validate --commands`)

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
