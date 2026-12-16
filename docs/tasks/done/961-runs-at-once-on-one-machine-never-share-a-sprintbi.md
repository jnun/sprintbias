# Task 961: Runs at once on one machine never share a SPRINTBIAS_SLOT, and a lone run keeps the default test setup

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: none
**Held**: fix #975
**Dependents**: #960
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-parallel-plan.sh
**Refined**: 0
**Reworked**: 0

## Problem

`SPRINTBIAS_SLOT`, the number a project's tests read to keep their data apart, is set only in a parallel `work` job (`_free_slot`: 1 to `--jobs`, counted per run) and in sign-off break lanes; `work.sh` and `ship.sh` unset it everywhere else. Two runs at once, such as `work N` beside a queue run (allowed) or two projects on one machine, test with no slot or both with slot 1, and share one database or simulator. A client's iOS proofs ran beside another run on one Mac this way, where two proofs on one simulator fail at random.

## Done when (automated)

- [x] Goal (runs at once on one machine never share a test slot): one `lib.sh` function hands out slots for the whole machine (one lock per slot under a per-user folder, holding the claimer's pid; a dead pid's slot is free): a sequential run or `ship` asks for the default and gets it (slot unset) when no other live run holds the default, else the lowest free number from 1; a parallel job always gets the lowest free number from 1. A child of a claimer keeps its parent's slot. A unit case calls it directly for each of these, and for a lock left by a dead pid and an unwritable lock folder (it falls back to today's per-run numbering with one ⚠ line). `bash docs/tests/test-work-parallel-plan.sh`
- [x] `_free_slot` in `work.sh`, `sprintbias_lane_slot` in `lib.sh` and the `unset SPRINTBIAS_SLOT` in `work.sh` and `ship.sh` give way to that function, so slots have one source. `bash docs/tests/test-work-parallel-plan.sh`
- [x] Goal (a lone run keeps the default test setup): s13: a lone sequential run and a lone `ship` still run with the slot unset (today's checks pass unchanged); a sequential run started while another holds the default gets slot 1; two parallel runs at once never share a number. `bash docs/tests/test-work-parallel-plan.sh`
- [x] `help work`'s slot sentence says runs at once on one machine never share a slot, and a lone run uses the default test setup; s13 greps `help/work.md` for it. `bash docs/tests/test-work-parallel-plan.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- s13 in `lib-work-parallel.sh` proves slots today; #951 and #956 (plan 74) left that file event-driven, so new s13 cases wait through `wait_for` or a stub event, never a fixed pause.
- The `_free_slot` Decided line names #597 as the owner of a slot pool shared across runs; #597 no longer exists, and this task takes that work.
- Decided: a lone run keeps the slot unset, because s13 proves that on purpose: a project maps the slot to its test data (`TEST_ENV_NUMBER=$SPRINTBIAS_SLOT`), and a lone run on `test1` where it used the default would break a working setup. Only a second run at once changes, and today that run collides.
- Decided: each slot lock follows `sprintbias_run_lock`'s pattern in `lib.sh` (a pid owner, a liveness check, a dead holder's lock taken at once), because one lock pattern is easier to trust, and #897 builds its test lock the same way.
- Decided: a run releases its slot on exit through the trap it already sets, and a crash leaves a lock whose dead pid frees it on the next claim, so no cleanup step is needed.
- A project's tests keep data apart only if they read `SPRINTBIAS_SLOT`; #897 adds the line that tells a project when none do.
- Consequence: a new environment setting `SPRINTBIAS_SLOT_DIR` overrides the slot lock folder (default `${TMPDIR:-/tmp}/sprintbias-slots-$(id -u)`, per user; macOS `TMPDIR` is per user already), was none, because the suite runs scripts in parallel inside a live `work` run here (which holds the default): every test sandbox in `lib-work-stub.sh` sets its own `SPRINTBIAS_SLOT_DIR` after it unsets inherited `SPRINTBIAS_*`, or s13's "lone run" cases would see the outer run and get slot 1.
- Decided: a claim creates its lock atomically (`mkdir` or `set -C` noclobber), and a dead holder's lock is replaced then re-claimed atomically, because two runs starting together must never both win one slot; this is the one step beyond `sprintbias_run_lock`, which writes its lock plainly.
- Decided: a child keeps its parent's slot only when `SPRINTBIAS_SLOT_PID` (exported beside `SPRINTBIAS_SLOT` by the claimer) names a live pid that holds that slot's lock; any other inherited `SPRINTBIAS_SLOT` is dropped and the child claims afresh, because s13 sets `SPRINTBIAS_SLOT=3` from outside and expects a lone run to run unset, while a parallel job's `ship` and Tests must keep the job's slot.
- Decided: break lanes claim through the same function (one lane: the default request; several: parallel claims), each lane subshell holding its own slot until it exits, because slots need one source.
- Source: client feedback on plan 4 (2026-12-14): "Put each run's lock and simulator on its own."

## References

docs/sprintbias/scripts/work.sh (`_free_slot`, the `unset SPRINTBIAS_SLOT` at start)
docs/sprintbias/scripts/ship.sh (`unset SPRINTBIAS_SLOT`)
docs/sprintbias/scripts/signoff-lib.sh (`sprintbias_lane_slot`, the break lanes)
docs/tests/lib-work-parallel.sh (s13)
docs/sprintbias/help/work.md (Parallel and fast)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/help/work.md, docs/tests/lib-work-parallel.sh, docs/tests/lib-work-stub.sh, CHANGELOG.md
**Uses:** docs/tests/test-work-parallel-plan.sh, docs/tests/test-manual-lean.sh

**Sources:** `docs/sprintbias/help/_registry` (command catalog; `help/work.md` is the work command's page), `docs/guides/running-tests.md` (how we prove work), `docs/project.md` ## Known edges (inherited `SPRINTBIAS_*`, bash 3.2)
**Standards:** None — no design calls beyond the shell's own lock pattern (`sprintbias_run_lock` in `lib.sh`), which the Notes follow.
**Terms:**
- None.
**Conflicts:**
- `_free_slot`'s Decided line names #597 as the owner of a shared slot pool; #597 is gone → this task takes the work and drops that line.
- "A child of a claimer keeps its parent's slot" against s13, which sets `SPRINTBIAS_SLOT=3` from outside and expects a lone run unset → a child keeps a slot only when `SPRINTBIAS_SLOT_PID` names a live holder (Notes).
- Known edge: tests unset inherited `SPRINTBIAS_*`, and this repo's suite runs inside a live run → the stub harness sets its own `SPRINTBIAS_SLOT_DIR` per sandbox (Notes).
- `help/work.md` says only "Each job gets `SPRINTBIAS_SLOT`" → the new sentence replaces it, keeping the word `SPRINTBIAS_SLOT` that `test-manual-lean.sh` greps.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `_free_slot` (`work.sh`) numbers slots in memory per run; `sprintbias_lane_slot` (`lib.sh`) numbers break lanes from pid:slot pairs; neither looks past its own run.
- `work.sh` and `ship.sh` `unset SPRINTBIAS_SLOT` at start, so a second run beside another always tests on the default or on slot 1 too.
- No machine-wide lock folder or slot claim exists; `sprintbias_run_lock` locks only per checkout.
- s13 in `lib-work-parallel.sh` covers per-job slots and the unset lone run; `help/work.md` line 123 has the old slot sentence.

### Remaining work
- One `lib.sh` claim/release function with atomic per-slot locks in a per-user folder (`SPRINTBIAS_SLOT_DIR` override), default-or-lowest for sequential runs and `ship`, lowest-from-1 for parallel jobs, child inheritance via `SPRINTBIAS_SLOT_PID`, and a ⚠ fallback to per-run numbering when the folder is unwritable.
- Swap `_free_slot`, `sprintbias_lane_slot` and both `unset SPRINTBIAS_SLOT` lines for it; release on exit through the existing traps.
- `lib-work-stub.sh` gives each sandbox its own `SPRINTBIAS_SLOT_DIR`.
- New s13 cases: the unit cases, a second sequential run gets slot 1, two parallel runs never share; all event-driven (`wait_for`), no fixed pause.
- New `help/work.md` slot sentence, grepped by s13; a `### Fixed` CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-12-14 · sent back: fix pass: `bash docs/tests/test-work-parallel-plan.sh` flaky: failed in the full suite, then passed alone → fix #975

## Completed

**Summary**: Test slots now come from one machine-wide claim in `lib.sh` (`sprintbias_slot_claim`), so runs at once on one machine never share a `SPRINTBIAS_SLOT`, while a lone run still tests with it unset.

### Decided
- Decided: a lone run keeps the slot unset; only a second run at once moves to a number, because a project maps the slot to its test data and a lone run on `test1` would break a working setup.
- Decided: each slot is one lock file holding its claimer's pid (the `sprintbias_run_lock` pattern: pid owner, liveness check, a dead holder's lock taken at once), created whole by writing it aside and hard-linking it into place (`ln` fails when the lock exists), because two runs starting together must never both win one slot; a dead holder's lock is removed only by the claimer holding that slot's `.reap` lock (taken by the same hard link), which reads the lock again before removing it, and then every claimer races the one `ln`; a `.reap` lock whose holder died is cleared on the next pass. (Breaker re-decided: moving the dead lock aside let a later mover take a fresh live lock and lose it on the way back, so two claimers won one slot.)
- Decided: the lock owner is the claiming script's pid (`$$`), and work.sh releases a job's slot once no live job (worker, landing job) holds it (`_free_slots`, run before each launch), because the landing job keeps the worker's slot and a bash 3.2 subshell cannot name its own pid; the run's EXIT trap releases the rest, and a crash leaves locks whose dead pid frees them.
- Decided: a child keeps its parent's slot only when `SPRINTBIAS_SLOT_PID` names a live pid holding that slot's lock (the default included), so s13's outside `SPRINTBIAS_SLOT=3` is dropped and a lone run tests unset.
- Decided: a parallel run's own process claims nothing and clears inherited `SPRINTBIAS_SLOT`/`SPRINTBIAS_SLOT_PID`, because only its jobs run tests and holding the default there would push a sequential run beside it to slot 1 for nothing.
- Decided: break lanes claim through the same function only when more than one lane runs at once; one lane (or `--jobs 1`) runs on ship's own slot, which is the default request ship already made; a lane's slot is released when its subshell ends.
- Decided: a lock folder another user owns counts as unwritable (`[ -O ]`), and the folder is made `0700`, because a shared `/tmp` lets anyone create the default path first.
- Decided: the claim gives up on the folder after 100 live slots and falls back to per-run numbering, so a broken folder can never loop forever.
- Consequence: a new environment setting `SPRINTBIAS_SLOT_DIR` overrides the slot lock folder (default `${TMPDIR:-/tmp}/sprintbias-slots-<uid>`), and a new exported `SPRINTBIAS_SLOT_PID` names a slot's claimer, was none, because the test sandboxes need their own lock folder and a claimer's children must keep its slot; `help work` names `SPRINTBIAS_SLOT_DIR`.

### Assumptions
- None.

### Edges found
- Again and after: a lock left by a dead pid (crash) is free on the next claim; a run's exit leaves no lock behind (s13 checks the folder is empty after lone, sequential and parallel runs).
- Neighbors: this suite runs inside a live work run that holds the default, so each stub board sets its own `SPRINTBIAS_SLOT_DIR` and unsets inherited `SPRINTBIAS_SLOT`/`SPRINTBIAS_SLOT_PID`.
- Malformed: an unwritable lock folder (a path under a regular file) falls back to per-run numbering with one ⚠ line a shell.
- Again and after: claimers starting together over a crashed run's locks (dead pid in `default`, 1, 2, 3) both won one slot: a second mover took the first winner's fresh lock aside and lost it on the way back (12–20 claimers: duplicates in 6 of 6 runs), and the race printed `No such file or directory` lines to stderr. Fixed in `_sprintbias_slot_take` (a per-slot `.reap` lock; reads silenced); s13 guards it.
- Malformed: a lock file with no pid (hand edit) held its slot forever; it now counts as free.

### Tests
- `bash docs/tests/test-work-parallel-plan.sh` — 146 passed, 0 failed. New s13 cases guard: a lone sequential run or ship gets the default (a working single-run test setup stays as is); a run beside a live default holder gets 1, and a real sequential run beside one runs its worker on 1 (the client's two runs on one simulator); parallel jobs take the lowest free numbers past another run's; a child keeps its parent's slot; a dead pid's lock and a dead claimer's inherited slot are dropped; an unwritable folder falls back with one ⚠ line; two parallel runs in two checkouts at once get 1–4, never sharing; `help work`'s slot sentence.
- Mutation: with the liveness check removed from the claim, 5 of the new s13 cases fail.
- Breaker: s13 "claimers starting together over dead holders' locks never share a slot" (12 claimers at once over dead locks) — fails on the move-aside claim (`1 default` shared), passes on the `.reap` claim; 147 passed, 0 failed.
- Neighbors: `test-work-parallel.sh` (s8 pool slots) 150/0, `test-edge-cases-signoff.sh` (break lanes `--jobs 2`) 85/0, `test-manual-lean.sh` (`help work` greps `SPRINTBIAS_SLOT`) 114/0.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/signoff-lib.sh
- docs/sprintbias/help/work.md
- docs/tests/lib-work-parallel.sh
- docs/tests/lib-work-stub.sh
- CHANGELOG.md

### Rules checked
- New test runs in seconds and drives one function — pass (docs/tests/lib-work-parallel.sh:897, `sprintbias_slot_claim` by 12 processes)
- Each check fails when its behavior breaks — fail, fixed (docs/sprintbias/lib.sh:2688: the dead-holder steal let two claimers win one slot; the new s13 case fails on the old code)
- Each test names the failure it guards — pass (docs/tests/lib-work-parallel.sh:897)
- Each test sets up what it needs; waits on events, not fixed sleeps — pass (docs/tests/lib-work-stub.sh `SPRINTBIAS_SLOT_DIR` per sandbox; docs/tests/lib-work-parallel.sh:904 `wait_for`)
- Record each call as a Decided: line with its reason — pass (task ## Completed ### Decided; the steal line re-decided)
- Keep each source of truth in step — pass (docs/sprintbias/help/work.md:123, CHANGELOG.md:14)
- Bash 3.2 safe — pass (probes and suite under /bin/bash 3.2.57)

**Breaker**: 22 cases tried · 2 fixed · 0 filed · $1.36

**Proof**: 2026-12-14 · bash docs/tests/test-work-parallel-plan.sh · pass
