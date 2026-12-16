# Task 967: The test-runs count reads a looped script name as a loop, not as a script called $t

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: 965
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing-test-runs.sh
**Refined**: 0
**Reworked**: 0

## Problem

The landing's Test runs step (`_test_runs_step`, reading the session log through `_TEST_RUNS_PY` in `work-lib.sh`) records the script a worker ran. When a worker loops over scripts (`for t in policy validate; do bash docs/tests/$t.sh; done`), `run()` records the literal `docs/tests/$t.sh` as one targeted script. Plan 75's own run journaled `"docs/tests/$t.sh":"4"` for #958, so the counts name a script that does not exist, and a loop over suite scripts would read as targeted.

## Done when (automated)

Delivers plan 76's Goal: the test count reads a script loop as a loop.

- [x] A script word that still holds an unexpanded `$` (`docs/tests/$t.sh`, `${dir}/x.sh`, `$(pwd)/x.sh`), run directly, through `bash`, or inside `bash -c`, is counted once per run under the one key `(script loop)`, in neither the targeted nor the whole total, never as a script path; plain script paths count as today. `bash docs/tests/test-work-landing-test-runs.sh`
- [x] A session log with `for t in a b; do bash docs/tests/$t.sh; done` produces that key and no `docs/tests/$t.sh` key. `bash docs/tests/test-work-landing-test-runs.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Consequence: the Test runs line and the `test_runs` journal event can carry the key `(script loop)` for a script word with an unexpanded `$`, was the literal word (`docs/tests/$t.sh`) read as a script path, because the log holds the command as written and the scripts it ran are unknown.
- Decided: count the loop rather than expand it, because the log holds the command as written, and expanding a shell loop in Python would be a second shell.
- Decided: the loop key counts in neither total, because the scripts it ran are unknown and either guess would mislead the targeted-or-whole finding; the line still shows the loop ran.
- Decided: a session whose only test runs are loops still prints a Test runs line that names the loop (not `none`), because the line exists to show the cost a person cannot see; `bash docs/tests/test-work-landing-test-runs.sh` covers it.
- Decided: mark it in `run()` in `_TEST_RUNS_PY`, where every script word passes, so the bash classifier only adds one key.
- Source: plan 75's own run journal, 2026-12-14.

## References

docs/sprintbias/scripts/work-lib.sh (`_TEST_RUNS_PY`: `run()`, `rel()`; `_test_runs_step`)

## Grounding

**Touching:** docs/sprintbias/scripts/work-lib.sh, docs/tests/test-work-landing-test-runs.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-landing.sh, docs/sprintbias/lib.sh

**Sources:** `docs/guides/running-tests.md` (unit-script contract the test follows), `CHANGELOG.md` (user-facing change log)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (one check per listed case: direct, `bash`, `bash -c`, `${…}`, `$(…)`, plain path unchanged)
**Terms:**
- None.
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `run()` in `_TEST_RUNS_PY` (`docs/sprintbias/scripts/work-lib.sh`) passes `rel(rest[0])` / `rel(t0)` through as the script with no `$` check, so `docs/tests/$t.sh` is yielded as a script path.
- `_test_runs_step` then classifies it targeted through `sprintbias_test_in_root` (prefix `docs/tests/` matches), and keys the journal on the literal word.
- `docs/tests/test-work-landing-test-runs.sh` has no loop case; no `(script loop)` string exists under `docs/sprintbias` or `docs/tests`.
- `for t in a b; do …; done` already splits into segments and `do` is in `SKIP`, so the inner `bash docs/tests/$t.sh` reaches `run()` once per command.

### Remaining work
- In `run()`, yield a loop kind with script `(script loop)` when the script word holds a `$` (direct, `bash X`, inside `bash -c`).
- In `_test_runs_step`, count that kind under the `(script loop)` key in the journal and on the line, in neither the targeted nor the whole total.
- Add cases to `docs/tests/test-work-landing-test-runs.sh`: a `for` loop log, `${dir}/x.sh`, `$(pwd)/x.sh`, `bash -c` form; assert the `(script loop)` key, no `docs/tests/$t.sh` key, totals unchanged, plain paths as before.
- A log whose only test runs are loops prints a Test runs line naming `(script loop)`, not `none`.
- Mind `$(pwd)/x.sh`: `segments()` splits it at `(` `)` into `bash $`, `pwd`, `/docs/tests/x.sh`, so it would count the loop and a stray `/docs/tests/x.sh` run; keep `$(…)` in one word (or drop the remainder) so it counts once.
- One `### Fixed` bullet under `## Unreleased` in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log

No failing runs.

## Completed

**Summary**: The Test runs count now reads a script word that still holds an unexpanded `$` as one `(script loop)` run, counted in neither total, instead of a script named `docs/tests/$t.sh`.

Checks run: `bash docs/tests/test-work-landing-test-runs.sh` (25 passed, 0 failed).

- [x] Unexpanded `$` script words (direct, `bash`, `bash -c`, `${…}`, `$(…)`) count once each under `(script loop)`, in neither total; plain paths as today.
- [x] A `for t in a b; do bash docs/tests/$t.sh; done` log journals `(script loop)` and no `docs/tests/$t.sh` key.

New test (Test 4 in `docs/tests/test-work-landing-test-runs.sh`) guards: a loop journaling a script that does not exist, `$(pwd)/x.sh` splitting into a stray `/docs/tests/x.sh` run, a loop over suite scripts reading as targeted, and a loop-only session reading `none`.

### Decided
- Consequence: the Test runs line and the `test_runs` journal event can carry the key `(script loop)` for a script word with an unexpanded `$`, was the literal word (`docs/tests/$t.sh`) read as a script path, because the log holds the command as written and the scripts it ran are unknown.
- Decided: count the loop rather than expand it, because the log holds the command as written, and expanding a shell loop in Python would be a second shell.
- Decided: the loop key counts in neither total, because the scripts it ran are unknown and either guess would mislead the targeted-or-whole finding; a word whose `$` sits only in its folder (`$PWD/docs/tests/run-all.sh`) and whose name is a whole-codebase script still counts whole under that name (breaker: was hidden as a loop, while the classifier already judges whole by the script's name alone).
- Decided: the line shows loops as a trailing ` · (script loop) ×N`, and a loop-only session prints that line instead of `none`, because the line exists to show the cost a person cannot see.
- Decided: the mark sits in `run()` (a wrapper over the old body, now `run1()`), so every script kind — `bash X`, `python X.py`, a direct path, `bash -c` — passes one `$` check.
- Decided: `$(…)` and backtick substitutions are folded to one `$_` word before lexing, because shlex splits `$(pwd)/x.sh` at the parens and counted a stray `/docs/tests/x.sh` run; backticks are the same class of unexpanded word. The fold skips single-quoted text and leaves an unclosed `$(` or backtick as text (breaker: `grep -n '$(' x; bash docs/tests/a.sh` swallowed the test run after it).
- Decided: a pytest file word with an unexpanded `$` is a loop too (breaker: `pytest tests/test_$f.py` journaled that literal file as targeted).

### Edges found
- substitution: `$(pwd)/docs/tests/x.sh` lexed into `bash $`, `pwd`, `/docs/tests/x.sh` — folded to one word.
- substitution: `` `pwd`/x.sh `` holds no `$` yet is unexpanded — folded to `$_`, counts as a loop.
- nesting: `$((…))` and nested `$(…)` are matched by paren depth, not a regex.
- substitution: `bash "$PWD/docs/tests/run-all.sh"` (a $ only in the folder) read as a loop, hiding a whole-codebase run — now whole under `run-all.sh`.
- malformed: a quoted unclosed `'$('` or `` '`' `` swallowed the rest of the line, dropping the test run after it — single quotes and unclosed substitutions now stay text.
- round trip: `for f in a b; do pytest tests/test_$f.py; done` journaled `tests/test_$f.py` as a targeted file — now `(script loop)`.

### Files changed
- docs/sprintbias/scripts/work-lib.sh
- docs/tests/test-work-landing-test-runs.sh
- CHANGELOG.md

**Proof**: 2026-12-15 · bash docs/tests/test-work-landing-test-runs.sh · pass

**Breaker**: 34 cases tried · 3 fixed · 0 filed · $1.12

Breaker fixes in `run()` and `subst()` (`docs/sprintbias/scripts/work-lib.sh`), the classifier in `_test_runs_step`, task 230 in Test 4 of `docs/tests/test-work-landing-test-runs.sh` (31 passed under `/bin/bash`), and the `CHANGELOG.md` bullet. Tried and holding: `bash -c` with a quoted loop, `$((…))` and nested `$(…)`, `$(echo ")")`, escaped `\$(`, heredoc inside `$(…)`, `$` in arguments only (stays a plain script), `python3 $d/t.py`, `"$t"` run bare with no folder (not counted, as before the change: a bare variable command reads as no script).

### Rules checked
- Smallest change that meets Done when — pass (docs/sprintbias/scripts/work-lib.sh:414)
- Record each call as a Decided: line — pass (docs/tasks/doing/967-the-test-runs-count-reads-a-looped-script-name-as.md ### Decided)
- Docs in step (CHANGELOG, work help) — pass (CHANGELOG.md:28; docs/sprintbias/help/work.md:73 still holds)
- Each check fails when the behavior breaks — pass (docs/tests/test-work-landing-test-runs.sh:91)
- Each test case names the failure it guards — pass (docs/tests/test-work-landing-test-runs.sh:124)
- Tests set up their own data, no network or clock — pass (docs/tests/test-work-landing-test-runs.sh:91)
- Known edges: Bash 3.2 (run touched scripts under /bin/bash) — pass (docs/sprintbias/scripts/work-lib.sh:539)
- Edge cases: round trips, malformed, neighbors — fail, fixed (docs/sprintbias/scripts/work-lib.sh:335)
