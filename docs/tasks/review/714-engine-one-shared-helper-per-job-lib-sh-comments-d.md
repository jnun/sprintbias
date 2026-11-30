# Task 714: Engine: lib.sh comments down to contracts, lower line caps, one queue runner

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 719, 716, 721, 722
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh, docs/tests/test-work-parallel.sh, docs/tests/test-dep-work.sh, docs/tests/test-proof.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/scripts/gate-to-next.sh, docs/tests/test-policy.sh, docs/tests/test-work-parallel.sh, docs/tests/test-promote.sh, CHANGELOG.md

## Problem

A quarter of lib.sh (1,643 of 6,475 lines) is comments, many narrating history ("compatibility window", lib.sh:3461; "formerly review-code"; "polish REOPEN"; gate-lib.sh:2). lib.sh and work.sh sit just under their line caps (6,500 and 2,900, test-policy.sh:65), and work.sh keeps a sequential queue runner beside the pool that runs the same queue.

## Done when (automated)

- [x] lib.sh comment blocks are 1-3 line contracts: `bash docs/tests/test-policy.sh` gains a check that fails on any run of more than 3 consecutive full-line comments in lib.sh after its file header, and it passes
- [x] History and stale comments are gone from the framework: `grep -rnE 'compatibility window|formerly review-code|polish REOPEN' docs/sprintbias` prints nothing, and gate-lib.sh's header names its own file (`head -2 docs/sprintbias/scripts/gate-lib.sh` reads `gate-lib.sh`, not `gate.sh`)
- [x] lib.sh is at or under 6,000 lines and work.sh at or under 2,750; test-policy.sh's caps are `lib.sh:6000` and `scripts/work.sh:2750`, and `bash docs/tests/test-policy.sh` passes
- [x] The sequential queue runner folds into the pool at jobs=1 when `bash docs/tests/test-work-parallel.sh` still passes with it folded (a one-task run still shows each step live); otherwise a Decided line under ### Decided records why both stay
- [x] The named Tests pass: `bash docs/tests/test-policy.sh`, `bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-dep-work.sh`, `bash docs/tests/test-proof.sh`

## Signoff (human)

None — every outcome is proven by a test or command.

## Notes

Audit: engine auditor items 5, 6, 8-12, 16; scripts auditor items 9, 10, 12, 16. Legacy field readers (**Proven by**, **Blocks**, Success criteria) stay until a validate --fix rewrite exists; that is a follow-up, not this task.

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: the shared-helper half (--model, plan picker, Tests reader, dependency order, exec fallback) is split out as #719, because the two halves together do not fit one worker session and the comment and size cut runs best on the deduplicated code.
- Decided: the caps are fixed numbers (6000, 2750), not "lowered to match", because a cap set to whatever the file reaches guards nothing; later edits stay under it.
- Decided: Tests names test-proof.sh, because it is the proof test on disk.
- Decided: the history-comment sweep covers every file under docs/sprintbias/ that holds the named phrases (lib.sh, polish.sh, promote.sh, promote-to-sprint.sh, chat-sprint.sh, validate-tasks.sh), not only lib.sh, because the named phrases live mostly outside lib.sh and a grep over the framework is the only check that proves them gone.
- Decided: the 1-3 line contract rule is enforced by a test-policy.sh check (no run of more than 3 full-line comments in lib.sh past its header), because a rule with no check drifts back.
- Decided: the comment in test-policy.sh above the caps ("Caps are the size on the day the check landed") is rewritten to say the caps are fixed ceilings, because the new caps sit under today's size on purpose.
- Decided: comments that state a contract the shell reads (output contract, `sprintbias_policy` lines, set -e guards) stay as one-line contracts, because CONTRIBUTING.md requires prompt fragments in lib.sh to carry them.

- Decided: a finished `work` or `promote` run removes its own `docs/tmp/run.lock`: work.sh's EXIT trap (work.sh:1523) and a new EXIT trap in promote.sh after `sprintbias_run_lock promote` run `[ "$(cut -d' ' -f1 docs/tmp/run.lock 2>/dev/null)" = "$$" ] && rm -f docs/tmp/run.lock`, because a stale lock is the next run's first thing to explain.
- Decided: the doc follow-up tracker (lib.sh:1654) writes "Project-map items are settled: `./sprint.sh profile check` is clean." only when the project has a map (`-v hasmap=` from `[ -f "$SPRINTBIAS_PROJECT_MAP" ]`), because `profile check` exits 1 without one and the box could never close.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).
- `docs/sprintbias/lib.sh`, `docs/sprintbias/scripts/work.sh` (sequential branch ~1524 and ~2790-2847; pool ~2444-2720)
- `docs/tests/test-policy.sh:55-68` (line caps)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared helpers, per docs/project.md Patterns), `CONTRIBUTING.md` (lib.sh prompt fragments keep their output contract and `sprintbias_policy` line; test-policy.sh word cap), `docs/guides/running-tests.md` (test ladder; full suite runs at plan close)
**Standards:** `CONTRIBUTING.md` → Making a change step 3 (prompt fragments in lib.sh carry their contract); `CLAUDE.md` → How we work (delete before simplify)
**Terms:**
- None.
**Conflicts:**
- test-policy.sh:55-56 says caps are "the size on the day the check landed" while this task sets caps below today's size → the caps become fixed ceilings (6000, 2750) and the comment is rewritten to match.
- The Done when named 'polish REOPEN' and 'formerly review-code' as lib.sh comments, but they live in promote-to-sprint.sh and polish.sh → the sweep covers all of docs/sprintbias/ (Decided above).
- #708 retires polish --code and #719 dedupes helpers; both shrink these files → this task depends on #719 and measures the caps after it lands; if #708 lands first the polish.sh line is already gone and the grep still proves it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- lib.sh is 6,475 lines with 1,643 full-line comments; work.sh is 2,897 (caps 6500/2900 at test-policy.sh:65).
- 'compatibility window' remains at lib.sh:3461, chat-sprint.sh:55, promote.sh:445, validate-tasks.sh:125; 'formerly review-code' at polish.sh:449; 'polish REOPEN' at promote-to-sprint.sh:5; gate-lib.sh:2 still calls itself gate.sh.
- work.sh still keeps the sequential branch (PARALLEL=0 for one task, work.sh:1524; `_seq_open` loop to work.sh:2847) beside the pool.

### Remaining work
- Cut lib.sh comments to 1-3 line contracts and add the comment-run check to test-policy.sh.
- Remove the history phrases across docs/sprintbias/ and fix gate-lib.sh's header.
- Bring lib.sh to ≤6,000 and work.sh to ≤2,750 lines; set the caps to 6000 and 2750 and reword the cap comment.
- Try folding the sequential runner into the pool at jobs=1; keep it only with a Decided line if test-work-parallel.sh's live-output checks fail.
- Run the four named Tests.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-policy.sh` → `config.sh KNOWN_ROLES = resolved roles` (and 4 more) failed: got an extra `SUFFIX` role. The role scanner greps `sprintbias_(tier|resolve)_model [A-Z_]+` and matched the new comment `sprintbias_resolve_model SUFFIX`; the comments now read `<SUFFIX>`.
- `bash docs/tests/test-work-landing.sh`, run at the same time as five other work tests → `parallel INT group/pid: work exits 130` failed. The concurrent suites kill each other's marked processes. Run alone, it passes (196/196).
- `bash docs/tests/test-finish-rule.sh` → 24 failures (e.g. `rule: blocked/ = no reasonable reading`). The same 24 fail with the old lib.sh and work.sh restored, so they come from other in-flight rule-text changes, not from this task.

## Completed

**Summary**: lib.sh comments are cut to 1-3 line contracts, with a test-policy.sh check that keeps them there. lib.sh is 5,664 lines (cap 6000) and work.sh 2,740 (cap 2750). `work` runs every queue through the one pool: with no `--jobs` or one task, it runs one job at a time and shows each step live. The history phrases are gone from docs/sprintbias/. A finished work or ship run removes its own run.lock.

Tests run: test-policy, test-work-parallel, test-dep-work, test-proof (the named Tests), plus test-live-progress, test-work-resume, test-work-landing, test-promote, test-fast, test-work-pipeline, test-promote-break, test-status-feedback, test-edge-cases and test-doc-followups. All pass. test-finish-rule has 24 failures that are not from this task (see ## Test log).

### Decided

- Decided: the sequential runner folds into the pool, because test-work-parallel.sh and test-live-progress.sh pass with it folded ("Task 1/1: …" shown live, no "Running up to" banner). `_LIVE=1` (no `--jobs`, or one task) sets jobs to 1 and renders the worker and its landing steps on the terminal. It also leaves SPRINTBIAS_SLOT unset, turns the pulse off, and journals `mode sequential`.
- Decided: a tool failure (HARD_FAIL) stops the pool launching more tasks in every mode. The sequential runner stopped its queue on one, and a tool failure fails every later task the same way.
- Decided: the comment-run check skips heredoc bodies, because prompt text inside a heredoc can start lines with `#` and those lines are not comments.
- Decided: gate-lib.sh's header already named itself, so no edit was needed there. The `polish REOPEN` phrase was in gate-to-next.sh, which the sweep covered.
- Decided: test-work-parallel.sh and test-promote.sh now check that a finished work run and a finished ship run each remove their own run.lock (the Notes Decided on run.lock; promote.sh is now ship.sh after #721).
- Decided: `sprintbias_resolve_model <SUFFIX>` in the comments uses angle brackets, so the model-role scanner in test-policy.sh does not read SUFFIX as a role.

### Edges found

- Test isolation: work tests run at the same time kill each other's marked jobs, which shows up as false interrupt failures. Run them one at a time.
- Comment scanners: a comment that names a function call (`sprintbias_resolve_model SUFFIX`) is read as code by grep-based checks.

### Files changed

- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/scripts/gate-to-next.sh
- docs/tests/test-policy.sh
- docs/tests/test-work-parallel.sh
- docs/tests/test-promote.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-policy.sh && bash docs/tests/test-work-parallel.sh && bash docs/tests/test-dep-work.sh && bash docs/tests/test-proof.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
