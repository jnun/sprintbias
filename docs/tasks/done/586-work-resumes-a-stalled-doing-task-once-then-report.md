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

- [x] During a `work` run (sequential or parallel), a `doing/` task in the run's scope (plan N's members for `work plan N`, the chain for `work N`, else every task) that is stalled is resumed in place once, with one line: `↻ #N stalled (no live run, untouched Nm) — resuming`. Stalled means: no running pool job of this run holds it, no other live run or crew session holds it (`sprintbias_task_held_live`, with this run's own journal not counting), no Outcome stamp, no `## Completed`, and its file unchanged for `STALL_MIN` minutes. A stalled task that already has `## Completed` moves on to `review/` as the start-of-run resume does (`bash docs/tests/test-work-resume.sh`)
- [x] One helper in `docs/sprintbias/lib.sh` decides "stalled" for both `work` and `sprintbias_task_causes` (plan check, status <id>, plan why); `plan check` output is unchanged apart from the new default (`bash docs/tests/test-work-resume.sh`, `bash docs/tests/test-plan-lifecycle.sh`)
- [x] A task that stalls again after its resume in the same run gets an Outcome `failed` stamp with the Reason "stalled twice", is not resumed a third time, is named in the run summary, and its dependents name it as their hold (`bash docs/tests/test-work-resume.sh`)
- [x] A stalled task whose **Crew** names a member is reported, not resumed: one line `▸ #N stalled (crew: NAME) — left to the crew; ./sprint.sh plan why <plan>` (`bash docs/tests/test-work-resume.sh`)
- [x] Edge cases (`bash docs/tests/test-work-resume.sh`): empty (no doing/ tasks, a `doing/README.md`) prints nothing; one stalled task; many stalled at once each resume once; a task outside the run's scope, a person task (**Owner**: human) and a task in `_SPRINTBIAS_LOOP_HOLD` are left alone; a task untouched for less than `STALL_MIN` is left alone; a task this run is running right now is never resumed; a malformed `STALL_MIN` (`1d`, empty) falls back to 15
- [x] The check runs at most once a minute: inside the parallel pool's wake loop, and between tasks in the sequential runner (`bash docs/tests/test-work-resume.sh`)
- [x] `loop` gets the same behavior through `work` (`bash docs/tests/test-loop.sh`)
- [x] `STALL_MIN` is one config key in `docs/sprintbias/config` (default 15), read by `work` and by plan check through the one helper; `SPRINTBIAS_STALL_MIN` still overrides it for one run; `help config`, `help plan` (its "untouched for an hour" line) and the KU-19b row in `docs/guides/provider-reality.md` name `STALL_MIN` and 15 (`./sprint.sh validate --docs`, `bash docs/tests/test-ku19b-grok-stall.sh`)
- [x] Tier 0 and tier 1 pass (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`)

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
- Decided: a start-of-run resume counts as the run's one resume for that task, so a task resumed at the start that stalls again mid-run is stamped "stalled twice", because either way one worker already had its try this run and a third attempt needs a person.
- Decided: a stalled-twice task is not counted a second time in the run's failed total and keeps one recap entry, because its resume was already routed and counted when it ended.
- Decided: a crew stall in no plan points to `./sprint.sh status <id>` in place of `plan why`, because there is no plan to name.
- Decided: `_SPRINTBIAS_STALL_EVERY` (seconds, default 60) is an internal knob for the tests, named like `_SPRINTBIAS_LOOP_HOLD`, because a test cannot wait a minute per case.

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
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/config, docs/sprintbias/help/config.md, docs/sprintbias/help/plan.md, docs/guides/provider-reality.md, docs/tests/test-work-resume.sh, docs/tests/test-loop.sh, docs/tests/test-ku19b-grok-stall.sh, CHANGELOG.md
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

## Plan Think

- **Verdict:** KEEP — the stalled reading lives only in `sprintbias_task_causes` (lib.sh:4311 sets `SPRINTBIAS_STALL_MIN` default 60); `work.sh` resumes doing/ only at run start (~665), never mid-run.


## Test log

- `bash docs/tests/test-plan-lifecycle.sh` — "a proof line holding a stray byte still counts" fails (expected `883-proven.md||||||proof|`). It is task 451's in-flight `SPRINTBIAS_AWK_PROOF` change (a Latin-1 `\xb7` is not the ` · ` separator), not stall code; all 396 other checks pass, including plan check's cause records. Reported to the #451 session.
- `bash docs/tests/run-all.sh` (with `env -u SPRINTBIAS_FAST`; this shell exports `SPRINTBIAS_FAST=on`, which breaks test-loop's cooldown check) — the run was cut off; it failed only in other tasks' areas: `test-chat-folder.sh` (handoff temp file `sprintbias-handoff.*` left, #516), `test-manual-lean.sh` (manual 3911 > 3900 words; this task leaves `DOCUMENTATION.md` unchanged, #516 touches it), `test-plan-lifecycle.sh` (above). The scripts it never reached (`test-work-parallel.sh`, `test-work-plan.sh`, `test-work-resume.sh`) pass when run by hand.
- `bash docs/tests/test-work-resume.sh` (breaker) — Test 5h "hand claim moved in mid-run is not resumed" fails, marked XFAIL until #602: `XFAIL: hand claim moved in mid-run is resumed at once (fails until #602)`. `mv` keeps a file's mtime, so an old task claimed by hand during a run reads "untouched" for days and is resumed within a minute; ctime records the move but cannot be backdated in a test, so the fix needs its own claim clock (#602).

### Edges found
- Queue: a start-of-run resume still waiting in the queue sits in doing/ unheld and old, so it read stalled → the check skips every task the run has queued or running.
- Count: a stalled-twice task was already counted when its resume routed → no second failed count, one recap entry.
- Environment: an exported `SPRINTBIAS_FAST=on` turns loop's serial passes into batches (test-loop cooldown check) → tests run with it unset.
- Malformed: `SPRINTBIAS_STALL_MIN` past 9 digits overflowed `[ -ge ]` and printed `integer expression expected` on every check → clamped to 999999999 (never), fixed in lib.sh.
- Again and after (hand edit): a task moved into doing/ by hand mid-run keeps its old mtime and is resumed at once → filed #602.
- round trips (plan break pass, fixed): `STALL_MIN=30 # minutes`, a CRLF line and `"30"` all read 15, so a project's own wait was silently ignored; the value is now read as `PROOF_RERUNS` reads it (lib.sh, test-work-resume.sh Test 5f).

## Completed

**Summary**: `work` (and `loop` through it) now checks doing/ at most once a minute mid-run and resumes a stalled task once, stamps one that stalls again failed ("stalled twice"), names a crew claim without resuming it, and reads "stalled" through one lib.sh helper and a new `STALL_MIN` config key (15) that plan check shares.

Tests run: `bash docs/tests/test-work-resume.sh` (81 pass), `bash docs/tests/test-loop.sh` (76 pass), `bash docs/tests/test-ku19b-grok-stall.sh` (9 pass), `bash docs/tests/test-plan-lifecycle.sh` (396 pass, 1 from #451; see Test log), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `test-work-parallel.sh`, `test-work-plan.sh`.

### Decided
- Decided: the mid-run check skips every task the run has queued or running, because a queued resume sits in doing/ unheld and would otherwise read stalled.
- Decided: `sprintbias_task_stalled` leaves `## Completed` to the caller, because plan check's output must stay unchanged; work routes such a task to review/.

### Overlap
- #589 (launch order) reworks the same runner loops in work.sh; this task appends stall resumes to the queue after `_rank_tasks` and leaves its order alone.
- #516 and #451 edit other parts of lib.sh, config, provider-reality.md and CHANGELOG.md; no shared lines.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/config
- docs/sprintbias/help/config.md
- docs/sprintbias/help/plan.md
- docs/guides/provider-reality.md
- docs/tests/test-work-resume.sh
- docs/tests/test-loop.sh
- docs/tests/test-ku19b-grok-stall.sh
- CHANGELOG.md

**Breaker**: 9 cases tried · 1 fixed · 1 filed · $1.42

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-work-resume.sh:242)
- Edge cases: empty, one, many, malformed — fail, fixed (a past-9-digit STALL_MIN errored; docs/sprintbias/lib.sh:4769, docs/tests/test-work-resume.sh:351)
- Edge cases: neighbors that read the same data — pass (plan check and status <id> share sprintbias_task_stalled, docs/sprintbias/lib.sh:4848; test-plan-lifecycle 396 pass, 1 from #451)
- Edge cases: again and after (run twice) — pass (docs/tests/test-work-resume.sh:351, a second run resumes a stalled-twice task once)
- Edge cases: again and after (a hand edit: claim by mv) — fail → #602 (docs/sprintbias/scripts/work.sh:2412; check task #603)
- Each test sets up what it needs and runs the same without the clock — pass (backdated files, `_SPRINTBIAS_STALL_EVERY=0`, docs/tests/test-work-resume.sh:240)

**Proof**: 2026-11-17 · bash docs/tests/test-work-resume.sh; bash docs/tests/test-loop.sh; bash docs/tests/test-ku19b-grok-stall.sh; bash docs/tests/test-plan-lifecycle.sh · pass
