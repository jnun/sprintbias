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

- [x] The work prompt's rule: past half the session's context (the handoff note from #516, or the session's own read of its window where no count runs), with Done when items still open, finish the current item, prove what is built with `./sprint.sh proof <id> "<targeted test command>"`, file the rest with `./sprint.sh newtask "<what is left>"` stamped **Parent**: <id>, **Plan**: <the same plan> and **Depends on**: <id>, move the open Done when items into it word for word, and end (`bash docs/tests/test-policy.sh`)
- [x] The handoff note #516 gives a `work` session names this split instead of "write ## Notes and resume" whenever Done when items remain open (`bash docs/tests/test-session-handoff.sh`)
- [x] After the worker exits, `work` finds the follow-on (a task in `next/` or `backlog/` whose **Parent** is the finished task's id and that this run did not already hold), prints `↳ #N continued as #M`, and lands #N on its proof as usual (`bash docs/tests/test-work-parallel.sh`)
- [x] In a plan run (`work plan N`), sequential and `--jobs`, the follow-on joins the same run and launches once #N is landed; outside a plan run it waits in `next/` for the next `work` (`bash docs/tests/test-work-parallel.sh`)
- [x] Cases, one check each: no follow-on filed (run as today, no `↳` line); one follow-on; two follow-ons from one task (both join, both print); a follow-on whose **Plan** differs from the run's plan (prints, does not join); a follow-on filed by a worker that then fails (no join, the failure routes as today) (`bash docs/tests/test-work-parallel.sh`)
- [x] `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-policy.sh`)
- [x] Tiers 0 and 1 stay green (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`)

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
**Touching:** docs/sprintbias/lib.sh (sprintbias_orient, sprintbias_split_rule, sprintbias_handoff_steps), docs/sprintbias/scripts/work.sh (_TASK_RULES, _task_prompt, _run_task handoff, BACKLOG_DIR, _follow_ons/_take_follow_ons, pool finish branch, sequential route), docs/tests/test-work-parallel.sh (stub split/fail, section 11), docs/tests/test-session-handoff.sh, docs/sprintbias/help/work.md, CHANGELOG.md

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

## Plan Think

- **Verdict:** KEEP — no follow-on detection by **Parent** exists in `work.sh`, and the work prompt has no split-at-half rule.

## Test log

- `bash docs/tests/run-all.sh` → test-edge-cases.sh "BREAK=off (config): only the worker runs" (expected '1', got '2'). Cause: #587 (in doing/) changed `docs/sprintbias/config` to `BREAK=plan`, but test-edge-cases.sh:165 still seds `^BREAK=on$` → off. The sed matches nothing, so the plan-mode audit runs a second prompt. This is #587's change and its file (lower id owns it); I sent it the fix (`s/^BREAK=.*/BREAK=off/`). This task's tests pass on their own.
- Breaker: `bash docs/tests/test-work-parallel.sh` → 133 passed, 1 failed: section 12 "the audit's product-file edit was put back" (test-work-parallel.sh:476). This is #587's BREAK=plan audit, which is still in doing/ and changing those lines. It does not touch the follow-on code; sections 1–11 and the breaker cases all pass.

## Completed

**Summary**: A `work` worker past half its context now proves what it finished and files the open Done when items as a follow-on task; the runner prints `↳ #N continued as #M`, and in a plan run the follow-on joins the run and starts once #N lands.

### Decided
- Decided: the split rule replaces the generic rule-9 handoff line in the work prompt (`sprintbias_orient work` → `sprintbias_split_rule`) instead of adding a second line, because the work prompt had 19 words left under test-policy.sh's 1155 cap and one handoff rule per session reads cleaner; the prompt is 1151 words.
- Decided: the full recipe (trim **Tests**, copy ## Grounding, **Status: READY**, move to next/) rides in the counted handoff note (`sprintbias_handoff_steps work`), and the prompt line carries the essentials for sessions with no count, because the note costs no prompt words and arrives at the moment it applies.
- Decided: `polish` keeps the `task` handoff note (notes and resume), because polish finishes a task that has already landed and has nothing to split.
- Decided: a follow-on joins only when it reads **Status: READY**, a READY one left in backlog/ is moved to next/, and a joining one is added to the plan file's members through `sprintbias_plan_add_member`, because the plan file is the one authority for membership and the run has no gate pass mid-run.
- Decided: a failed run's follow-on gets no `↳` line and does not join, because the failure routes as today and the follow-on depends on its parent anyway.
- Decided: the emit path is unchanged, because there is no runner after an emit worker to pick the follow-on up.
- Decided (breaker): a follow-on is a task filed during this run; next/ and backlog/ tasks present at the start never count, because **Parent** also groups chat and split children (task-creation.md:202, split.sh:95).

### Edges found
- Empty, one, many: no follow-on, one, two from one task (one in next/, one in backlog/), each run sequential and with `--jobs 2` (test-work-parallel.sh section 11).
- Neighbors: a follow-on in another plan prints and waits; a plain `work` run's follow-on waits in next/; polish's handoff note gains no split.
- Malformed: a **Parent** written `#311` or `311 (split)` still matches; non-numeric values are skipped (`_follow_ons`).
- Overlap: #587 edits work.sh and test-work-parallel.sh at the same time; I built around its edits (lower id owns) and told it where my blocks sit.
- Neighbors: a READY chat or split child filed earlier with **Parent**: N was taken as N's follow-on (moved from backlog/ to next/, added to the plan, run); fixed: a follow-on must be filed during the run (`_FOLLOW_SEEN` seeded with the next/ and backlog/ tasks present at start, work.sh), test "a child filed before the run is no follow-on" (failed without the fix, passes with it).

### Tests run
- `bash docs/tests/test-work-parallel.sh`: 115 passed
- `bash docs/tests/test-session-handoff.sh`: 61 passed
- `bash docs/tests/test-policy.sh`: 191 passed (work prompt 1151 words)
- `./sprint.sh validate --commands`, `./sprint.sh validate --docs`: pass
- `bash docs/tests/run-all.sh`: 65 of 66 scripts pass; test-edge-cases.sh fails one check from #587's work in progress (see ## Test log), none of this task's lines

### Rules checked
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/scripts/work.sh:2205; evidence added to #573)
- Edge cases: empty, one, many, malformed — pass (docs/tests/test-work-parallel.sh:381, :430)
- Edge cases: round trips (**Plan** written `#5(probe)`) — pass (docs/tests/test-work-parallel.sh:430)
- Follow the written standards (prompt fragment carries contract + policy line) — pass (docs/sprintbias/scripts/work.sh:1502, docs/sprintbias/lib.sh:6528)
- Targeted tests for the changed files — pass (test-work-parallel.sh §11 31/31, test-policy.sh 191, test-session-handoff.sh 61)

**Breaker**: 4 cases tried · 1 fixed · 0 filed · $1.59

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/tests/test-work-parallel.sh
- docs/tests/test-session-handoff.sh
- docs/tests/test-policy.sh
- docs/tasks/backlog/573-write-the-check-for-rule-edge-cases-neighbors-that.md
- CHANGELOG.md

**Proof**: 2026-11-17 · bash docs/tests/test-work-parallel.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-session-handoff.sh · pass
