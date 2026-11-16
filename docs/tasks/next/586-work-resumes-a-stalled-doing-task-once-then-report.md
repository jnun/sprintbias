# Task 586: work resumes a stalled doing/ task once, then reports it

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-loop.sh, docs/tests/test-ku19b-grok-stall.sh, docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

A task sat in `doing/` for about 6 hours with no live run. `plan check` called it "claim stalled", but the `work` run that owned the plan never noticed and never picked it up again. The run should recover a stalled claim on its own, and say so when that does not work.

## Done when (automated)

- [ ] During a `work` run (sequential or parallel), a `doing/` task in the run's scope (plan N's members for `work plan N`, the chain for `work N`, else every task) that is stalled is resumed in place once, with one line: `↻ #N stalled (no live run, untouched Nm) — resuming`. Stalled means: no running pool job of this run holds it, no other live run or crew session holds it (`sprintbias_task_held_live`, with this run's own journal not counting), no Outcome stamp, no `## Completed`, and its file unchanged for `STALL_MIN` minutes. A stalled task that already has `## Completed` moves on to `review/` as the start-of-run resume does (`bash docs/tests/test-work-resume.sh`)
- [ ] One helper in `docs/sprintbias/lib.sh` decides "stalled" for both `work` and `sprintbias_task_causes` (plan check, status <id>, plan why); `plan check` output is unchanged apart from the new default (`bash docs/tests/test-work-resume.sh`, `bash docs/tests/test-plan-lifecycle.sh`)
- [ ] A task that stalls again after its resume in the same run gets an Outcome `failed` stamp with the Reason "stalled twice", is not resumed a third time, is named in the run summary, and its dependents name it as their hold (`bash docs/tests/test-work-resume.sh`)
- [ ] A stalled task whose **Crew** names a member is reported, not resumed: one line `▸ #N stalled (crew: NAME) — left to the crew; ./sprint.sh plan why <plan>` (`bash docs/tests/test-work-resume.sh`)
- [ ] Edge cases (`bash docs/tests/test-work-resume.sh`): empty (no doing/ tasks, a `doing/README.md`) prints nothing; one stalled task; many stalled at once each resume once; a task outside the run's scope, a person task (**Owner**: human) and a task in `_SPRINTBIAS_LOOP_HOLD` are left alone; a task untouched for less than `STALL_MIN` is left alone; a task this run is running right now is never resumed; a malformed `STALL_MIN` (`1d`, empty) falls back to 15
- [ ] The check runs at most once a minute: inside the parallel pool's wake loop, and between tasks in the sequential runner (`bash docs/tests/test-work-resume.sh`)
- [ ] `loop` gets the same behavior through `work` (`bash docs/tests/test-loop.sh`)
- [ ] `STALL_MIN` is one config key in `docs/sprintbias/config` (default 15), read by `work` and by plan check through the one helper; `SPRINTBIAS_STALL_MIN` still overrides it for one run; `help config`, `help plan` (its "untouched for an hour" line) and the KU-19b row in `docs/guides/provider-reality.md` name `STALL_MIN` and 15 (`./sprint.sh validate --docs`, `bash docs/tests/test-ku19b-grok-stall.sh`)
- [ ] Tier 0 and tier 1 pass (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`)

## Signoff (human)

None — the stub tests prove every outcome.

## Notes

- Reuse the stalled test in `sprintbias_task_causes`; factor it into one helper that both callers use, so plan check and work never disagree on what stalled means.
- Decided: 15 minutes. A live run is already excluded, so the age check only guards a person editing the file by hand.
- Decided: this run's own journal does not count as a holder in the mid-run check; the pool's own job state decides instead, because `sprintbias_run_live` reads every task this run ever started as held while the run lives, so a task this run lost would never read stalled.
- Decided: a crew-claimed stall (**Crew** set) is reported, not resumed, because KU-19b means a live Grok Build member reads as unheld, and resuming it would put two workers on one task. Plan check keeps calling it stalled as today.
- Decided: "stalls again" is counted within one run; the start-of-run resume (#382) keeps its own once-per-run rule, because a fresh run is a fresh attempt.
- Decided: a stall resume adds to the run's task count rather than taking a slot from queued next/ work, because it recovers work already claimed.
- Decided: `SPRINTBIAS_STALL_MIN` stays as an env override over the config key, because KU-19b's documented workaround and `test-ku19b-grok-stall.sh` use it.
- Consequence: a new config key `STALL_MIN` (default 15) sets when a `doing/` claim reads stalled, and plan check now calls a claim stalled after 15 minutes, was the env-only `SPRINTBIAS_STALL_MIN` with a 60-minute default, because work now recovers stalled claims and both must agree.
- Decided: the key lives in `docs/sprintbias/config` with the other keys; #536 moves project settings out later and carries it along.

## References

docs/sprintbias/lib.sh (SPRINTBIAS_STALL_MIN ~4311, sprintbias_task_causes ~4346, sprintbias_task_held_live ~4301, sprintbias_run_live ~2350, sprintbias_cfg ~478)
docs/sprintbias/scripts/work.sh (start-of-run doing/ resume ~665, parallel pool wake loop ~2551, sequential runner ~2635, _stamp_outcome ~292, _route_result)
docs/sprintbias/scripts/status-task.sh:93, docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/config, docs/sprintbias/help/config.md, docs/sprintbias/help/plan.md:120
docs/guides/provider-reality.md (KU-19b)
docs/tests/test-work-resume.sh, docs/tests/test-loop.sh, docs/tests/test-ku19b-grok-stall.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; no command changes), `DOCUMENTATION.md` (manual; no stall wording today), `docs/guides/provider-reality.md` (KU-19b names the stall threshold), `docs/guides/running-tests.md` (tiers 0–1 and the unit-script contract), `CLAUDE.md` (human-owned actions)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, for the case list; `docs/sprintbias/guides/doc-style.md`, for help and config wording; config keys follow the existing `KEY=value` lines with a comment above in `docs/sprintbias/config`.
**Terms:**
- None. (The project has no glossary; "stalled" follows plan check's existing cause word.)
**Conflicts:**
- `sprintbias_task_held_live` reads a task as held whenever the live run that last started it is this run → the mid-run check ignores this run's own journal and uses its pool state (Decided above).
- KU-19b: a live Grok Build crew member reads unheld, and a 15-minute default makes that false stall come sooner → crew-claimed stalls are reported, never resumed; the KU-19b row is updated to `STALL_MIN` and 15 in this task.
- `help/plan.md` says stalled means "untouched for an hour" → updated to `STALL_MIN` (15) in this task.

## Questions

**Status: READY**

### Already complete
- Start-of-run resume: `work.sh` ~665-715 resumes each unheld `doing/` task once, ahead of `next/`, scoped to plan N members, skipping person tasks and `_SPRINTBIAS_LOOP_HOLD`, and routes one with `## Completed` to `review/`.
- The stalled reading exists in `sprintbias_task_causes` (`lib.sh` ~4375-4382), with `SPRINTBIAS_STALL_MIN` env, default 60.
- `_stamp_outcome` and `_outcome_brief` already stamp Outcomes and show them in dependents' hold lines.
- The parallel pool has a wake loop (`_wait_wake 3`), but nothing in it looks at `doing/` mid-run, and the sequential runner never checks between tasks. No `STALL_MIN` config key exists.

### Remaining work
- One lib.sh stalled helper (file, minutes, optional own-run pid), used by `sprintbias_task_causes` and work.
- A rate-limited (once a minute) mid-run check in the pool loop and between sequential tasks: resume once, a "stalled twice" failed stamp on the second stall, crew-claimed stalls reported only, named in the run summary.
- The `STALL_MIN` config key (15), with the env override; update help config, help plan and KU-19b.
- Tests in `test-work-resume.sh` for each case under Done when; `test-loop.sh` coverage through loop.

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
