# Task 593: A worker past half its budget lands what is done and files the rest as a follow-on task

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 516, 583, 584
**Dependents**: 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-parallel.sh, docs/tests/test-policy.sh, docs/tests/test-session-handoff.sh
**Refined**: 0
**Reworked**: 0

## Problem

Planning will miss some oversized tasks. When a worker runs out of room partway through, today it times out or hands back a half-done task that holds every dependent. A worker that notices it is past half its budget should land what is finished and hand the rest on as its own task, so the plan keeps moving.

## Done when (automated)

- [ ] The work prompt's rule: past half the session's context (the handoff note from #516, or the session's own read of its window where no count runs), with Done when items still open, finish the current item, prove what is built with `./sprint.sh proof <id> "<targeted test command>"`, file the rest with `./sprint.sh newtask "<what is left>"` stamped **Parent**: <id>, **Plan**: <the same plan> and **Depends on**: <id>, move the open Done when items into it word for word, and end (`bash docs/tests/test-policy.sh`)
- [ ] The handoff note #516 gives a `work` session names this split instead of "write ## Notes and resume" whenever Done when items remain open (`bash docs/tests/test-session-handoff.sh`)
- [ ] After the worker exits, `work` finds the follow-on (a task in `next/` or `backlog/` whose **Parent** is the finished task's id and that this run did not already hold), prints `↳ #N continued as #M`, and lands #N on its proof as usual (`bash docs/tests/test-work-parallel.sh`)
- [ ] In a plan run (`work plan N`), sequential and `--jobs`, the follow-on joins the same run and launches once #N is landed; outside a plan run it waits in `next/` for the next `work` (`bash docs/tests/test-work-parallel.sh`)
- [ ] Cases, one check each: no follow-on filed (run as today, no `↳` line); one follow-on; two follow-ons from one task (both join, both print); a follow-on whose **Plan** differs from the run's plan (prints, does not join); a follow-on filed by a worker that then fails (no join, the failure routes as today) (`bash docs/tests/test-work-parallel.sh`)
- [ ] `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-policy.sh`)
- [ ] Tiers 0 and 1 stay green (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`)

## Signoff (human)

None — a machine proves everything.

## Notes

- The follow-on task's Done when is the original's open items, word for word, so nothing is reinterpreted on the way.
- Decided: the trigger is half the session's context window, not a turn or dollar count, because `work` runs with no turn cap (work.sh:220) and a worker cannot see its spend against BUDGET_WORK; "budget" in the title reads as the context window.
- Decided: the worker writes **Parent**, **Plan** and **Depends on** into the new file's fields after `newtask`, with no new `newtask` flags, because the template already carries those fields and a flag adds a registry, help and manual surface for one caller.
- Decided: the follow-on copies the parent's ## Grounding and carries `**Status: READY**` under ## Questions, because its Done when items were already gated with the parent; the runner's usual readiness check then admits it with no second gate pass.
- Decided: the worker files the follow-on in `next/` (moved from where `newtask` creates it) so a plan run can pick it up, and the runner detects it by **Parent** id, because that field is task-to-task and already names exactly this link.
- Decided: the parent's **Tests** keep only what proves its finished items; the follow-on takes the rest, because a proof that runs tests for unbuilt items can never pass.
- Decided: the `work` handoff note from #516 points at this split when Done when items remain, so a `work` session has one handoff rule, not two (write-notes-and-resume stays the case for a task with nothing left to split off).

## References

docs/sprintbias/scripts/work.sh (the work prompt)
docs/sprintbias/guides/build.md
docs/sprintbias/scripts/crew.sh (CREW_HANDOFF_TOKENS)
docs/sprintbias/scripts/work.sh:1380 (_TASK_RULES), :2406 (parallel pool), :2620 (sequential runner)
docs/sprintbias/lib.sh (sprintbias_proof_rule and the handoff line, lib.sh:684)
docs/tests/test-work-parallel.sh, docs/tests/test-policy.sh
docs/tasks/next/516-every-agent-session-gets-the-half-context-token-co.md (the count and the note)

## Grounding

**Sources:** `CONTRIBUTING.md` (repo map, change steps), `DOCUMENTATION.md` (rule 9 handoff, **Words used here**), `docs/guides/running-tests.md` (test tiers), `docs/sprintbias/help/_registry` (newtask stays as it is), `CLAUDE.md` (human-owned actions)
**Standards:** `CONTRIBUTING.md` → Making a change (a prompt fragment in `lib.sh` carries the output contract and a `sprintbias_policy` line; judgment lives once in `build.md`; keep `test-policy.sh` under its cap), `docs/sprintbias/guides/doc-style.md` (prompt and doc wording)
**Terms:**
- **landed** — in `review/` with a proof line; its dependents may start.
**Conflicts:**
- The original Done when named a "turn budget"; `work` runs with no turn cap (work.sh:220) → the trigger is the context window only (Decided in Notes).
- DOCUMENTATION.md rule 9 and #516's `work` note say "write the handoff in the task's ## Notes" and resume; this task lands done items and files the rest → for `work` with open Done when items the split is the handoff; rule 9's wording ("land what is done") already fits, and #516's note is updated here. Doc follow-up if rule 9 needs a word for the split: none expected.
- The parallel pool and sequential runner hold a fixed TASK_FILES list (work.sh:2408) → the run grows that list when a follow-on joins; COUNT grows with it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- work.sh `_TASK_RULES` (work.sh:1380) and `_task_prompt` carry no split rule; no `continued as` output anywhere in work.sh.
- The parallel pool (work.sh:2406) and sequential runner (work.sh:2620) work a fixed TASK_FILES list; nothing adds a task mid-run.
- `create-task.sh` takes only `--from-plan`; **Parent** is a template field (task-creation.md:202).
- The half-context count exists only in crew (crew.sh:273, CREW_HANDOFF_TOKENS); #516 brings it to `work`. `./sprint.sh proof` comes from #583, runner proof from #584.

### Remaining work
- Add the split rule to the work prompt (one short line in `_TASK_RULES` or the handoff fragment, judgment in build.md), within the test-policy.sh word caps.
- Point #516's `work` handoff note at the split when Done when items remain.
- After each worker exits, find follow-ons by **Parent**, print `↳ #N continued as #M`, and in a plan run add them to the pool (both runners) so they launch once #N lands.
- Cover the listed cases in test-work-parallel.sh with the stub CLI; keep test-policy.sh green.
- CHANGELOG `## Unreleased` bullet.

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
