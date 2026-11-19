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

- [x] `BREAK` takes `plan`, `on` or `off`, and `plan` is the default in `docs/sprintbias/config` and in the lib fallback; `on` keeps today's per-task breaker, while `off` and `--no-break` behave as today (`bash docs/tests/test-work-parallel.sh`)
- [x] Under `plan`, `work` runs no breaker after a task. A task lands in `review/` the moment it is proven, and its dependents can launch on that same poll (`bash docs/tests/test-dep-work.sh`)
- [x] Under `plan`, each landed task gets the code audit (`polish --code`) as a background step. It reads the diff against the task's Done when and the policy rules, edits only the task file (`### Rules checked`), adds no tests and touches no database, and uses `MODEL_CODE_AUDIT` (`bash docs/tests/test-audit-code.sh`)
- [x] Each defect the audit finds becomes a fix task with **Plan**: N and **Fixes**: <id>. The audit never removes a proof and never holds a dependent, and a stub run shows a dependent launching while its prerequisite's audit is still running (`bash docs/tests/test-work-parallel.sh`)
- [x] A stub audit that edits a product file under `plan` leaves that file unchanged after the step (or reports it and reverts), and the task keeps its proof (`bash docs/tests/test-audit-code.sh`)
- [x] A task whose plan-mode audit wrote `fail → #N` under `### Rules checked` and filed fix #N still reads landed to `sprintbias_dep_landed`, so a dependent not yet launched launches; under `on`, today's hold stays (`bash docs/tests/test-dep-work.sh`)
- [x] Under `plan`, a task in no plan (**Plan**: none) keeps today's per-task breaker in `work`, since no plan-wide pass will ever check it (`bash docs/tests/test-work-parallel.sh`)
- [x] `promote <id>` on a plan member skips the per-task sign-off breaker under `plan` (the plan-wide pass in #588 covers it); a task in no plan keeps today's sign-off breaker (`bash docs/tests/test-promote.sh`)
- [x] `help/work.md`, `help/config.md`, the `work` and `promote` rows in `help/_registry` and `docs/guides/command-matrix.md` describe the modes; `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass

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
**Touching:** docs/sprintbias/lib.sh (break mode, held ids), docs/sprintbias/scripts/work.sh (_run_breaker, _post_land_on, audit helpers, pool + sequential audit launch), docs/sprintbias/scripts/polish.sh (read-only --code), docs/sprintbias/scripts/promote.sh (sign-off breaker filter), docs/sprintbias/config, docs/sprintbias/help/{work,config,promote}.md, docs/sprintbias/help/_registry, docs/guides/command-matrix.md, docs/tests/test-{work-parallel,dep-work,audit-code,promote}.sh, CHANGELOG.md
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

## Plan Think

- **Verdict:** KEEP — `docs/sprintbias/config:52` is `BREAK=on`, and `work.sh:2473` `_waits_on_post_land` holds dependents on the breaker.


## Completed

**Summary**: `BREAK` now takes `plan` (the default), `on` or `off`. Under `plan`, a plan member lands on its proof with no breaker, and its dependents launch on that same poll. A read-only `polish --code` audit then runs in the background, writes `### Rules checked`, files each fail as a fix task in the plan, and holds no dependent. A task in no plan keeps the per-task breaker in `work` and in `promote <id>`. Tests run: `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-dep-work.sh`, `bash docs/tests/test-audit-code.sh`, `bash docs/tests/test-promote.sh`, `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

### Decided
- Decided (re-decided from Notes): the read-only audit gets no Edit or Write tool at all (Read, Grep, Glob, Bash). It reports its `### Rules checked` lines in its final message, and the shell writes them into the task file and files each fail through `sprintbias_file_fix_task`. The agent therefore never needs to edit any file, and the snapshot only catches a run that writes through Bash anyway.
- Decided (re-decided by the breaker): a product file that changed during the audit is put back from the snapshot only when no other work ran beside it. When a task sat in doing/ or landed in review/ during the audit, the change is reported and left as is, because under `plan` a dependent builds beside the audit and a **Touching:** line is a plan, not a guarantee (brace forms, a task that landed meanwhile). Was: left only when a doing/ task's **Touching:** names the file, which reverted a landed dependent's edit.
- Decided: "in a plan" means the task's **Plan** names a plan file still in docs/plans/ (`sprintbias_in_open_plan`). A task whose plan has already been archived gets no plan-wide pass, so it keeps the per-task breaker.
- Decided: under `plan`, any `fail → #N` line on a plan member leaves its dependents free, whether the worker or the audit wrote it (`_sprintbias_held_ids FILE dep`). A **Held**: fix line from `promote --reject` still holds them, and `sprintbias_held_fixes` still holds the task's own sign-off. The rule is "dependents start on proof alone", and nothing in the file says which writer added a line.
- Decided: with `--audit`, the fixing `polish --code` runs before landing as it does today, and the read-only audit is skipped, because the task has already been audited.
- Decided: the sequential runner also runs the audit in the background, beside the next task. Both runners wait for every audit before the run summary, because landing and the next launch must not wait on an AI step.
- Decided: emit mode (the in-session prompt) limits its breaker step to tasks whose **Plan** is none under `plan`. Plan members get the breaker at `promote plan:N`, and the read-only audit runs only in exec mode, because an emit session has no background job to run it in.
- Decided: an audit that runs again on a task with an open `Fix #<id>: <rule>` task names that task again instead of filing a second one.
- Decided: `promote plan:N` still runs `sprintbias_break_signoff` on every member (promote.sh, plan path), and `polish --break` is unchanged. Only the per-task `promote [id]` path filters through `sprintbias_break_task`, so the plan-wide pass (#588, #599) can reuse both.

### Edges found
- Again and after: a re-landed task audited twice filed the same fix twice. It now reuses the open fix task (test-audit-code Test 13, "Run again").
- Neighbors: reverting a product file after the audit could undo a dependent's edits made during the audit. It is now left in place and reported whenever other work ran beside the audit (test-audit-code Tests 14-15, test-work-parallel section 12).
- Neighbors: `polish --break plan:N` calls `sprintbias_break_signoff`, so filtering plan members inside that function would have emptied the plan-wide pass. The filter lives in promote's per-task path instead.
- Neighbors: test-edge-cases.sh turned the breaker off with `s/^BREAK=on$/BREAK=off/`, which stopped matching once the default became `plan`. It now matches any `BREAK=` value (reported by #593's session).
- Malformed: a `fixed` verdict from a read-only run fixed nothing. It is treated as a fail and filed.

### Assumptions
- The Claude Code tool list (`--tools Read,Grep,Glob,Bash`) keeps the audit from using Edit and Write. Other providers may ignore it, and the snapshot put-back covers that case.

### Doc follow-ups
- `DOCUMENTATION.md` — the glossary word **breaker** ("right after it lands") and the BREAK wording follow the new modes in #596, as Notes record.
- `docs/sprintbias/guides/audit.md` — no rule changed. A line saying the plan-mode audit is read-only and runs beside dependents could go under "Before review", for a person to decide.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/promote.sh
- docs/sprintbias/config
- docs/sprintbias/help/work.md
- docs/sprintbias/help/config.md
- docs/sprintbias/help/promote.md
- docs/sprintbias/help/_registry
- docs/guides/command-matrix.md
- docs/tests/test-work-parallel.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-audit-code.sh
- docs/tests/test-promote.sh
- docs/tests/test-edge-cases.sh
- CHANGELOG.md

**Proof**: 2026-11-17 · bash docs/tests/test-work-parallel.sh; bash docs/tests/test-dep-work.sh; bash docs/tests/test-audit-code.sh; bash docs/tests/test-promote.sh · pass
