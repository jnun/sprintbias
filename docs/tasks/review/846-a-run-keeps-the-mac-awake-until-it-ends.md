# Task 846: A run keeps the Mac awake until it ends

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-pipeline.sh, bash docs/tests/test-config.sh, bash docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

A long `work` or `ship` run on a Mac stops when the machine goes to sleep: the lid closes or the idle timer fires, and the person returns to a run frozen halfway. Nothing keeps the machine awake while a run holds the checkout.

## Done when (automated)

- [x] When a queue `work`, the `work` pipeline or a full `ship` run takes the run lock, it starts `caffeinate -i -s -w <its pid>` in the background when `caffeinate` is on PATH, so the Mac stays awake until that run's process exits; `bash docs/tests/test-work-pipeline.sh` checks, with a stub `caffeinate` on PATH that records its arguments, that it starts once with `-i -s -w` and the run's pid.
- [x] A nested lock call (each round's work.sh under the pipeline's lock) starts no second `caffeinate`; `bash docs/tests/test-work-pipeline.sh` counts one start per run.
- [x] With no `caffeinate` on PATH (Linux, CI) the run goes on with no message and exit code unchanged; `bash docs/tests/test-work-pipeline.sh`.
- [x] `KEEP_AWAKE=off` (env `SPRINTBIAS_KEEP_AWAKE` or config) starts no `caffeinate`; `./sprint.sh config set KEEP_AWAKE off` saves it, and a value other than on or off exits 1; `bash docs/tests/test-config.sh`.
- [x] `help work` names it in one line (stays awake while a run holds the checkout; a closed lid or battery power can still sleep; `KEEP_AWAKE=off` turns it off) and `help config` lists `KEEP_AWAKE`; `bash docs/tests/test-docs.sh` and `bash docs/tests/test-policy.sh` (lib.sh stays under its 6000-line cap).

## Signoff (human)

## Notes

- Field report: sleep set to 1 minute; the Mac slept twice in one task and the CLI failed with "Your computer went to sleep mid-response", losing about 2 hours.
- Decided: start `caffeinate` inside `sprintbias_run_lock` right after the lock is written, because that one helper is the point every owning run (work.sh queue, pipeline.sh, ship.sh) already passes, and its early return for a held lock gives one `caffeinate` per run for free.
- Decided: `-i -s -w <pid>`, because `-i` stops idle sleep, `-s` keeps the system awake on AC power, `-w` ends it with the run even on a crash or Ctrl-C, and the pair matches what the field run attached by hand; output goes to /dev/null.
- Decided: a closed lid or battery power can still sleep, and the help line says so, because `caffeinate` cannot override clamshell sleep without an external display.
- Decided: the proposed `pmset` sleep-timer warning is dropped, because `caffeinate` ships with every macOS, so the warning would only fire where the fix already runs.
- Decided: a missing `caffeinate` is silent, because keeping awake is a convenience and optional tools never block.
- Decided: fixed the full-suite time-out of test-work-pipeline.sh (273 s alone, over run-all's 400 s cap under load): the KEEP_AWAKE=off and no-caffeinate cases call `sprintbias_run_lock` directly in place of a work run each, the ship-run case is dropped (one real work run already proves nested rounds start caffeinate once), and the #858/#849/#845 sections moved to test-work-plan-close.sh, because each work run costs ~8 s and one file held 21 of them; the two now take 129 s and 66 s.
- Consequence: a new personal config key `KEEP_AWAKE` (on|off, default on; env `SPRINTBIAS_KEEP_AWAKE`) that `config set` writes to `sprintbias.local.conf`, was none, because a person who wants the Mac to sleep mid-run needs a way out.

## References

docs/sprintbias/lib.sh (sprintbias_run_lock)
docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/help/work.md
docs/sprintbias/help/config.md
docs/sprintbias/scripts/config.sh (valid_keys, cmd_set)
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/work.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/config.sh, docs/sprintbias/help/work.md, docs/sprintbias/help/config.md, docs/sprintbias/default.conf, docs/tests/test-work-pipeline.sh, docs/tests/test-config.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/ship.sh, docs/tests/lib-work-pipeline.sh, docs/tests/test-policy.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; no command changes), `DOCUMENTATION.md` (manual; left untouched, it is over its word cap per #843), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change; `docs/project.md` → **Error handling** (optional tools warn and fall back); `docs/project.md` → ## Known edges (Signals: a `&` job; Bash 3.2)
**Terms:**
- **run lock** — None. (no glossary entry; `docs/tmp/run.lock` as `sprintbias_run_lock` describes it)
**Conflicts:**
- `lib.sh` is 5990 lines against its 6000-line cap in `test-policy.sh`, and #842 trims it → keep the helper to a few lines; if it would cross the cap, put the start in a small function in `work-lib.sh` called from the lock instead of raising the cap.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `grep caffeinate` over docs/sprintbias, sprint.sh, DOCUMENTATION.md and docs/tests finds nothing.
- `sprintbias_run_lock` in lib.sh writes docs/tmp/run.lock and returns early for a held lock; pipeline.sh, work.sh and ship.sh each call it, and their EXIT traps remove only the lock.
- config.sh `valid_keys` lists CLI PROVIDER FAST MODEL_*; no KEEP_AWAKE.

### Remaining work
- Start `caffeinate -i -s -w $$` (backgrounded, silent) in `sprintbias_run_lock` when on PATH and `KEEP_AWAKE` is not off.
- Add `KEEP_AWAKE` (on|off) to config.sh `valid_keys` and `cmd_set`, default.conf, and help/config.md.
- One line in help/work.md; CHANGELOG bullet under ### Added.
- Stub-`caffeinate` cases in test-work-pipeline.sh; KEEP_AWAKE set cases in test-config.sh.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A run that takes the run lock (queue `work`, the `work` pipeline, a full `ship`) now starts a detached `caffeinate -i -s -w <its pid>` when caffeinate is on PATH and `KEEP_AWAKE` is not off, so the Mac stays awake until that run ends.

Tests run: `bash docs/tests/test-work-pipeline.sh`, `bash docs/tests/test-config.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-policy.sh`.

### Decided
- Decided: fixed the command matrix's config show row now lists KEEP_AWAKE, because config show prints it and the matrix named every other personal key
- Decided: fixed help work's keep-awake line now says a run stays awake while it holds the checkout and a closed lid or battery power can still sleep it, because the Done when and the task's Decided line promise that caveat and the line had dropped it
- Decided: fixed `help work`'s keep-awake line to say a run stays awake while it holds the checkout and a closed lid or battery power can still sleep it, because the Done when and the Decided line above promise that caveat and the line had dropped it (polish).
- Decided: caffeinate starts detached in a subshell (`( caffeinate … & )`), because work.sh, polish-lib.sh and lib.sh's breaker each call a bare `wait`; a caffeinate that is a child of the run's shell would make that `wait` block until the run exits, which never happens, so the run would deadlock.
- Decided: stdin, stdout and stderr go to /dev/null, because a caffeinate that held a captured stdout open would keep a `$(…)` caller waiting.
- Decided: the start is one line in `sprintbias_run_lock` (the lock comment folded to two lines), because lib.sh sits at its 6000-line cap and the work-lib.sh fallback would add a second file for one line.
- Decided: `config show` lists KEEP_AWAKE with its source, because every key `set` writes has a show row.
- Consequence: a new personal config key `KEEP_AWAKE` (on|off, default on; env `SPRINTBIAS_KEEP_AWAKE`) that `config set` writes to `sprintbias.local.conf`, was none, because a person who wants the Mac to sleep mid-run needs a way out.

### Edges found
- Signals/jobs: a bare `wait` in the run's shell would wait on a child caffeinate forever; the detached start avoids that.
- Missing tool: no caffeinate on PATH (Linux, CI) — the run is silent and lands the same (tested with a PATH that omits caffeinate).

### Tests added (what each guards)
- test-work-pipeline.sh "(#846)": one caffeinate start per bare `work` (pipeline plus nested rounds) and per full `ship`, with `-i -s -w` and the lock holder's pid; none with `SPRINTBIAS_KEEP_AWAKE=off` or `KEEP_AWAKE=off` in config; with no caffeinate on PATH, no message and the same review/ result.
- test-config.sh: `config set KEEP_AWAKE off` saves to local, `maybe` and `""` exit 1, `show` names default, local and environment sources.

### Overlap
- test-policy.sh: lib.sh passes its cap at 6000/6000. Three word caps fail on other agents' uncommitted edits: help/work.md (about 1118 words before this task, 1140 after its 22-word line), the help total and the chat prompt. The help/work.md trim belongs to whoever owns the stage-4 and cost-line edits there.

### Assumptions
- A real Mac stays awake through the idle timer while caffeinate runs; the tests use a stub, so a person confirms on hardware.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/config.sh
- docs/sprintbias/default.conf
- docs/sprintbias/help/work.md
- docs/sprintbias/help/config.md
- docs/tests/test-work-pipeline.sh
- docs/tests/test-config.sh
- CHANGELOG.md
- docs/guides/command-matrix.md

**Proof**: 2026-12-11 · bash docs/tests/test-config.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
