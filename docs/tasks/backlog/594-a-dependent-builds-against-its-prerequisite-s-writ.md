# Task 594: A dependent builds against its prerequisite's written interface and proves once it lands

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: none
**From plan**: 43
**Depends on**: 584, 587, 588, 589, 592
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-dep-work.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-plan-think-report.sh
**Refined**: 0
**Reworked**: 0

## Problem

A dependent usually needs only its prerequisite's interface (a table, a function, a route) and not the finished work, yet it waits for the whole task to land. When the plan writes that interface down up front, the dependent can build at the same time and prove itself once the prerequisite lands. That shortens the critical path itself instead of just packing it better.

## Done when (automated)

- [ ] A task may carry an `## Interface` section (tables and columns, function signatures, routes, file paths), and `plan think` writes one for each member with dependents when it can state it (`bash docs/tests/test-plan-think-report.sh`)
- [ ] A dependent stamped `**Depends on**: N (interface)` may launch once N is in `doing/` or later and has an `## Interface`, and it builds against it. It lands only after N is proven, when `work` runs its proof again (`bash docs/tests/test-dep-work.sh`)
- [ ] A dependent whose proof fails after N lands resumes in `doing/` with the failure in its `## Test log` (`bash docs/tests/test-dep-work.sh`)
- [ ] `validate` accepts the `(interface)` form and flags it when N has no `## Interface` (`bash docs/tests/test-validate-tasks.sh`)
- [ ] A plain `**Depends on**: N` behaves exactly as today (`bash docs/tests/test-dep-work.sh`)
- [ ] Only the launch reads `(interface)`: promote, plan check, status and the crew claim still treat N as unmet until it lands, and a dependent never shows a Proof line while N is unproven (`bash docs/tests/test-dep-work.sh`)
- [ ] Edge cases for the field: `N (interface)` mixed with plain ids and ranges (`12, 14 (interface), 20-22`), `#N (interface)`, `(Interface)` in any case, `(interface)` with no id before it (flagged by validate), and N in `next/` (still waits) each have a check (`bash docs/tests/test-dep-work.sh`, `bash docs/tests/test-validate-tasks.sh`)
- [ ] `DOCUMENTATION.md`'s `Depends on` rule and the task template hint describe the `(interface)` form and the `## Interface` section (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`)

## Signoff (human)

- [ ] On a real plan, a dependent stamped `(interface)` starts while its prerequisite is still in `doing/`, and the run summary makes clear it is waiting to prove, not landed.

## Notes

- Start early, prove late: the dependent's proof is the only gate, so a wrong interface costs one rework, never a broken landing.
- Read `(interface)` from the existing `**Depends on**` value rather than adding a new field. The parser is `sprintbias_iter_id_list` (lib.sh:2883); today it emits `(interface)` as a `bad` token, so `unmet_deps` ignores it (plain gate) and validate flags it as malformed.
- Decided: an `(interface)` dependent whose worker finishes while N is unproven waits in `review/` with no Proof line ("in review, unproven"); when N lands, `work` runs its proof (`./sprint.sh proof`, #583/#584) and writes the line, or moves it back to `doing/` with the failure under `## Test log`, because that reuses the existing unproven state and the proof path instead of a new folder or status word.
- Decided: only the launch check in `work.sh` (`_is_runnable` and the hold lines) reads the interface form; `sprintbias_dep_landed` and `sprintbias_unmet_deps` keep their meaning for promote, plan check, status, gate and crew, because "landed" must stay one rule and an unlanded prerequisite must still hold sign-off.
- Decided: N qualifies once it is in `doing/`, `review/` or `done/` and its file has a column-0 `## Interface` heading with content; N in `backlog/`, `next/` or `blocked/` waits as a plain dependency, because an interface written before work starts is still a draft.
- Decided: `plan think` writes `## Interface` only for a member with dependents in the plan and only when it can name concrete tables, signatures, routes or paths; it leaves the dependents' `Depends on` plain unless it wrote the section, because a vague interface costs a rework instead of saving time.
- Consequence: a task can carry an `## Interface` section and a `**Depends on**: N (interface)` entry, and such a dependent starts while N is still being built, was none (every dependency waited for N to land), because a dependent that needs only N's interface should not wait for N's whole build.

## References

docs/sprintbias/lib.sh (sprintbias_dep_list, sprintbias_dep_landed, sprintbias_unmet_deps)
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/validate-tasks.sh (check_id_list_field)
DOCUMENTATION.md (Depends on rule, line 169)
docs/tasks/.TEMPLATE-task.md

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared dependency parse and landed rule), `docs/sprintbias/scripts/work.sh` (launch gate and proof after exit), `docs/sprintbias/scripts/plan-think.sh` (plan rewrite prompt), `docs/sprintbias/scripts/validate-tasks.sh` (task field integrity), `DOCUMENTATION.md` (manual's task field rules), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding and ## Docs in step (manual updated in the same task); `docs/sprintbias/guides/test.md` → ## Edge cases (the field edge cases above); `CLAUDE.md` → How we work (read the note from the existing field, no new field)
**Terms:**
- None. The project map lists no glossary; "landed" and "in review, unproven" are read as `sprintbias_dep_landed` and `SPRINTBIAS_UNPROVEN_LABEL` define them in `docs/sprintbias/lib.sh`.
**Conflicts:**
- The task's Notes said `sprintbias_dep_list` drops parenthesized notes; it is a display helper (lib.sh:4420), and the parser `sprintbias_iter_id_list` reports `(interface)` as a bad token → the work reads the note in the parser and teaches validate to accept it (Notes updated).
- #596 rewrites the manual for the four stages but does not cover `(interface)` → this task updates the manual's `Depends on` rule itself, as build.md ## Docs in step asks.
- #521 (crew claims only tasks whose Depends on have landed) → crew keeps the landed rule; the interface launch is a `work` behavior only, recorded in Decided.

## Plan Think

- **Verdict:** OFF GOAL — real (`sprintbias_iter_id_list`, lib.sh:2884, reads `(interface)` as a bad token today), but the Goal's four stages and the Why's field costs never name it: no cost in the field run came from a dependent waiting on a prerequisite's whole build.
- **Personas:** Architect: a second dependency meaning in the launch path, landing while #587 and #589 rewrite the same code, is the highest-risk change in the plan. Experience: a new `Depends on` syntax and an "in review, waiting to prove" state blur the **landed** signal this plan is making trustworthy.
- **Tension:** Shorter critical path vs a clean landed meaning: put off until the four stages are proven, so it can build on #595's replay.
- **Change:** Removed from plan 43 (step 2: delete); **Plan** set to none and **From plan** to 43. The file still sits in next/; a person may move it to backlog/.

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

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_iter_id_list` (lib.sh:2883) splits `12 (interface)` into `id 12` and `bad (interface)`; no interface reading exists.
- `sprintbias_unmet_deps` (lib.sh:3353) ignores bad tokens, so the form gates today as a plain dependency (outcome 5 holds now and must keep holding).
- `check_id_list_field` (validate-tasks.sh:126) reports the bad token, so validate rejects the form today.
- No `## Interface` reader or writer in `docs/sprintbias/` (grep), and `plan-think.sh` has no interface instruction.
- `docs/tests/test-dep-work.sh`, `test-validate-tasks.sh`, `test-plan-think-report.sh` exist; none covers the interface form.

### Remaining work
- Parse `(interface)` per id in the dependency value; validate accepts it and flags N without `## Interface` or a note with no id.
- `work` launches an interface dependent once N is in doing/ or later with `## Interface`; the dependent waits unproven in review/ until N lands, then `work` runs its proof, landing it or sending it back to doing/ with a `## Test log` entry.
- Every other reader of the landed rule (promote, plan check, status, gate, crew) stays unchanged, with a test.
- `plan think` prompt writes `## Interface` for members with dependents when it can state it, and marks those dependents `(interface)`; covered in test-plan-think-report.sh.
- Manual `Depends on` rule and task template hint describe the form.

### Questions for the developer
None — task is fully defined.

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
