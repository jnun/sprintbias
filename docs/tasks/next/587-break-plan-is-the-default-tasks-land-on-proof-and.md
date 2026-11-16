# Task 587: BREAK=plan is the default: tasks land on proof and a read-only audit runs beside their dependents

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 584
**Dependents**: 588, 594, 595, 596
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-dep-work.sh, docs/tests/test-audit-code.sh, docs/tests/test-promote.sh
**Refined**: 0
**Reworked**: 0

## Problem

The breaker runs after every task and its dependents wait for it (`_waits_on_post_land`), which roughly doubles each task's wall time along the whole chain. It also runs beside other workers on shared data, so it blames their half-built changes. Most of its value comes from looking at the plan as a whole. The per-task check that dependents need is narrower: is this task correct against its own Done when?

## Done when (automated)

- [ ] `BREAK` takes `plan`, `on` or `off`, and `plan` is the default in `docs/sprintbias/config` and in the lib fallback; `on` keeps today's per-task breaker, while `off` and `--no-break` behave as today (`bash docs/tests/test-work-parallel.sh`)
- [ ] Under `plan`, `work` runs no breaker after a task. A task lands in `review/` the moment it is proven, and its dependents can launch on that same poll (`bash docs/tests/test-dep-work.sh`)
- [ ] Under `plan`, each landed task gets the code audit (`polish --code`) as a background step. It reads the diff against the task's Done when and the policy rules, edits only the task file (`### Rules checked`), adds no tests and touches no database, and uses `MODEL_CODE_AUDIT` (`bash docs/tests/test-audit-code.sh`)
- [ ] Each defect the audit finds becomes a fix task with **Plan**: N and **Fixes**: <id>. The audit never removes a proof and never holds a dependent, and a stub run shows a dependent launching while its prerequisite's audit is still running (`bash docs/tests/test-work-parallel.sh`)
- [ ] A stub audit that edits a product file under `plan` leaves that file unchanged after the step (or reports it and reverts), and the task keeps its proof (`bash docs/tests/test-audit-code.sh`)
- [ ] A task whose plan-mode audit wrote `fail → #N` under `### Rules checked` and filed fix #N still reads landed to `sprintbias_dep_landed`, so a dependent not yet launched launches; under `on`, today's hold stays (`bash docs/tests/test-dep-work.sh`)
- [ ] Under `plan`, a task in no plan (**Plan**: none) keeps today's per-task breaker in `work`, since no plan-wide pass will ever check it (`bash docs/tests/test-work-parallel.sh`)
- [ ] `promote <id>` on a plan member skips the per-task sign-off breaker under `plan` (the plan-wide pass in #588 covers it); a task in no plan keeps today's sign-off breaker (`bash docs/tests/test-promote.sh`)
- [ ] `help/work.md`, `help/config.md`, the `work` and `promote` rows in `help/_registry` and `docs/guides/command-matrix.md` describe the modes; `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass

## Signoff (human)

- [ ] Run a 3-task chain plan with `--jobs 2` on a scratch project: the second task launches the moment the first reads proven, while the first's audit line still shows running.

## Notes

- Decided: dependents start on proof alone, and the audit runs beside them. Audits rarely fail, and a gate would put audit time back on every link of the chain. A finding becomes a fix task in the same plan.
- Consequence: `BREAK` takes `plan | on | off` and defaults to `plan` (plan members land on proof and get a read-only audit; the breaker moves to `promote plan:N`, #588); `BREAK=off` and `--no-break` skip the audit too, so there is no new flag. Was `BREAK=on|off`, default `on` (a breaker after every task, dependents waiting on it), because the per-task breaker doubled wall time along every chain and collided with other workers on shared data.
- Consequence: the glossary word **breaker** ("a fresh agent that tries to break a task right after it lands", `DOCUMENTATION.md:29`) no longer runs right after landing by default; it runs once over the whole plan at `promote plan:N`. Was per task after landing, because most of its value comes from the plan-wide view. The manual wording lands in #596; this task updates the help pages and config comment.
- Decided: a task with **Plan**: none keeps the per-task breaker under `plan`, because no plan-wide pass will ever reach it and it would otherwise lose its only break check.
- Decided: the plan-mode audit is `polish --code` run read-only (an internal switch, not a new public flag): only Read/Grep/Glob/Bash-for-reading plus edits to the task file, and the step snapshots the changed files and restores any product edit, because the task wants a read-only audit and today's `--code` is a fixer that edits product code (polish.sh:339-344).
- Decided: a plan-mode audit finding holds the task's own sign-off, never a dependent's launch; it files through `sprintbias_file_fix_task` and restores the original's **Held** line, as the checks step already does (work.sh:1891-1897), and its `fail → #N` lines do not count as holds in `sprintbias_dep_landed` under `plan`, because the task says the audit never holds a dependent.
- Decided: the audit runs after the parent lands the task in review/ (not before, as `_post_land` does today), because landing must not wait on an AI step.
- The audit job still holds a `--jobs` slot while it runs, because it is an AI run. Dependents just stop waiting for it.

## References

docs/sprintbias/lib.sh (sprintbias_break_on, sprintbias_break_signoff, sprintbias_file_fix_task)
docs/sprintbias/scripts/work.sh (_post_land, _run_breaker, _waits_on_post_land, RUN_AUDIT)
docs/sprintbias/scripts/polish.sh (--code)
docs/sprintbias/guides/audit.md
docs/sprintbias/scripts/promote.sh (sprintbias_break_signoff calls at 741, 1170)
docs/sprintbias/config (BREAK block)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog: `work`, `promote` rows), `docs/guides/command-matrix.md` (surface cross-check), `DOCUMENTATION.md` (manual; glossary word breaker), `docs/guides/running-tests.md` (how the change is proven), `CLAUDE.md` (human-owned actions)
**Standards:** `CONTRIBUTING.md` → Making a change (keep registry, help page, manual and command matrix in step; prompt fragment in lib.sh carries its output contract and a `sprintbias_policy` line), `docs/sprintbias/guides/audit.md` → Before review (what the audit checks), `docs/sprintbias/guides/doc-style.md` (help page wording)
**Terms:**
- **breaker** — a fresh agent that tries to break a task right after it lands.
- **landed** — in `review/` with a proof line; its dependents may start.
**Conflicts:**
- The glossary defines the breaker as running "right after it lands"; under `plan` it runs at plan sign-off → recorded as a Consequence in Notes; the manual text is #596's.
- `polish --code` is a fixer that edits product code (polish.sh:339-344), while this task wants a read-only audit → a read-only mode of the same pass, decided in Notes.
- The rules contract makes a `fail → #N` line hold the task, and `sprintbias_dep_landed` (lib.sh:2970-2978) then holds its dependents → under `plan` an audit finding holds sign-off only, decided in Notes.
- The parallel pool lands a task only after `_post_land` exits (work.sh:2389-2394), and `_waits_on_post_land` holds dependents for the job → under `plan` the pool lands first and the audit job no longer counts in `_waits_on_post_land`.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_break_on` (lib.sh:1100) reads only on/off; `docs/sprintbias/config:52` sets `BREAK=on`.
- `_post_land` (work.sh:1809) runs the breaker, then `polish --code` only with `--audit`; the pool lands after that job (work.sh:2563-2567) and `_waits_on_post_land` (work.sh:2473) holds dependents for it.
- `polish --code` (polish.sh:339) is a fixer with Edit/Write tools and uses `MODEL_CODE_AUDIT` already.
- `promote` calls `sprintbias_break_signoff` for every unchecked task (promote.sh:741, 1170); no plan check.
- `sprintbias_file_fix_task` already copies **Plan** and sets **Fixes**; work.sh:1891-1897 already restores **Held** so a filed fix does not hold dependents.

### Remaining work
- `BREAK=plan|on|off`, default `plan` in config and in the `sprintbias_break_on` fallback (plus a mode reader).
- Under `plan`, plan members: no breaker in `work`, land on proof at once, then a background read-only `polish --code` that edits only the task file, files fix tasks (Plan N, Fixes id), keeps the proof, and holds no dependent; tasks with no plan keep the breaker.
- `promote <id>` skips the per-task breaker for plan members under `plan`.
- Help (`work.md`, `config.md`), registry rows, command matrix; tests in test-work-parallel.sh, test-dep-work.sh, test-audit-code.sh, test-promote.sh; a CHANGELOG bullet.
- Waits on #584 (work writes the proof after the worker exits).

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
