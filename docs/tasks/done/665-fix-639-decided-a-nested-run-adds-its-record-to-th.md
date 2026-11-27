# Task 665: Fix #639: Decided: a nested run adds its record to the outer run's

**Feature**: none
**Created**: 2026-11-25
**Docs**: none
**Plan**: 45
**From plan**: none
**Depends on**: none
**Held**: none
**Dependents**: none
**Parent**: none
**Fixes**: #639
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh, docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

#639 sends every AI tool command in a run through `scripts/tool-shell.sh`
(`CLAUDE_CODE_SHELL_PREFIX`) and records its process group so cleanup can stop
what the command left behind. Its Decided "a nested run adds its record to the
outer run's" fails review: `sprintbias_mark_env` (`docs/sprintbias/lib.sh`)
only skips the swap when the prefix is its own hook path. A run nested inside
another run from a different framework copy (a separate clone, a test project,
an installed project driven from this checkout) saves the outer hook as the
person's prefix (`SPRINTBIAS_USER_SHELL_PREFIX`). The outer hook then reads the
same variable and execs itself again (`tool-shell.sh:16-19`), forever: every
tool command in that nested run hangs, and the person's own prefix is lost.
Proved by hand: two copies of `tool-shell.sh`, one as the user prefix of the
other, never return.

## Done when (automated)

- [x] A run nested inside another run's tool shell, where the inner run's hook
  path differs from the outer's, runs each tool command exactly once and
  returns; the command's group lands in both runs' records, and the outer
  run's cleanup stops a `/bin/sleep` the inner command left behind
  (`bash docs/tests/test-work-landing.sh`, Test 6 "tool shell, nested" case).
- [x] The same nested case with the same hook path still runs each command once
  and records the group in both files (`bash docs/tests/test-work-landing.sh`).
- [x] With a person's own prefix set before the outer run, a nested run still
  runs that prefix once around the command, never a framework hook as the
  person's prefix (`bash docs/tests/test-work-landing.sh`, nested "own prefix"
  check).
- [x] Each nested check fails against the current code (a hang shows as a
  bounded timeout failure, not a stuck suite), then passes.
- [x] The original's tests still pass: `bash docs/tests/test-work-landing.sh`
  and `bash docs/tests/test-work-resume.sh`.

## Signoff (human)

None.

## Notes

- Decided: the fix keys on "already inside a run" (an outer hook is in
  place), not on the hook's exact path, because two framework copies have
  different paths and both are ours, never the person's prefix.
- Decided: the person's prefix stays whatever the outermost run saved, because
  that is the only value that came from the person.
- Decided: the nested test bounds each case with a short timeout, because the
  failure mode is a hang and the suite must end clean.
- Decided: `test-work-landing.sh` is the test, because Tests 6-9 (the #639
  tool-shell cases) moved there from `test-work-resume.sh` (#666 points open
  tasks at it).
- Bash 3.2 stays the floor for `tool-shell.sh` and `lib.sh` (no `BASHPID`,
  no `declare -n`).

## References

- docs/tasks/review/639-a-worker-s-leftover-apple-binary-process-on-macos.md
- docs/sprintbias/lib.sh (`sprintbias_mark_env`, `_sprintbias_groups_file`, `_sprintbias_group_pids`)
- docs/sprintbias/scripts/tool-shell.sh
- docs/tests/test-work-landing.sh (Test 6, `tool_left`, "own prefix" case)
- docs/guides/provider-reality.md (KK-19c)

## Grounding

**Sources:** `docs/guides/provider-reality.md` (Claude shell-prefix behavior, KK-19c), `docs/guides/running-tests.md` (test ladder, unit-script contract), `CONTRIBUTING.md` (change steps).
**Standards:** `docs/sprintbias/guides/test.md` → Edge cases (again and after: a nested run; neighbors that read the same data: both runs' group files); `CONTRIBUTING.md` → Making a change, step 3.
**Terms:**
- None.
**Conflicts:**
- The generated Done when named only `test-work-landing.sh` as "the original's tests", while #639 lists `test-work-resume.sh` → both are run; the #639 cases now live in `test-work-landing.sh`.
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/tool-shell.sh, docs/tests/test-work-landing.sh, CHANGELOG.md

## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place: lib.sh cut under its line cap (dead interpreter fallback removed), test-work-parallel.sh timing checks made load-safe; no fix task needed.
- 2026-11-25 · sent back from review (#639):

```
Decided: a nested run adds its record to the outer run's — fail (`docs/sprintbias/lib.sh:294-297` with `scripts/tool-shell.sh:16-19`).
```

- 2026-11-25 · `bash docs/tests/test-work-landing.sh` (nested cases, before the fix):

```
FAIL: tool shell, nested (other): the run returns (expected '0', got '124')
FAIL: tool shell, nested (own): the run returns (expected '0', got '124')
FAIL: tool shell, nested (own): the person's prefix ran once around the inner command (expected '1', got '0')
```

- 2026-11-25 · after the fix, the "own" case failed when the suite itself ran
  inside a live `work` run (this session): the outer case inherited the live
  run's `SPRINTBIAS_USER_SHELL_PREFIX=` and so kept an empty person's prefix.
  `setup()` now unsets it, so each case is an outermost run.



## Questions

**Status: READY**

### Already complete
- `sprintbias_mark_env` (`lib.sh:296-305`) appends the inner run's file to `SPRINTBIAS_RUN_GROUPS`, and `tool-shell.sh:11-15` writes the group to every listed file, so with one hook path a nested run already records in both.
- `test-work-landing.sh` Test 6 covers `--jobs 1`, `--jobs 2` and a person's own prefix for a single run; no nested case.
- Defect: with two hook paths, the inner run stores the outer hook as the person's prefix and `tool-shell.sh:16-19` re-execs it endlessly (reproduced with two copies of the script).

### Remaining work
- `sprintbias_mark_env` and/or `tool-shell.sh` treat an outer framework hook as "inside a run", keep the outermost person's prefix, and never chain a hook into a hook.
- Nested cases in Test 6 (different path, same path, own prefix), bounded by a timeout, failing first then passing.
- One Fixed bullet in `CHANGELOG.md` under Unreleased.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A run nested inside another run's tool command keeps the person's prefix the outermost run saved instead of saving the outer framework hook as it, so each tool command runs once and lands in both runs' records.

Tests run: `bash docs/tests/test-work-landing.sh` (170 passed, 0 failed), `bash docs/tests/test-work-resume.sh` (140 passed, 0 failed), `./sprint.sh validate --commands`, `bash -n` on both scripts, and a hand check that `tool-shell.sh` with itself as the person's prefix returns.

### Decided
- Decided: "inside a run" is `SPRINTBIAS_USER_SHELL_PREFIX` being set (even empty), because every run, this version or older, exports it beside its hook, so it marks an outer run from any framework copy without comparing paths.
- Decided: a nested run still points `CLAUDE_CODE_SHELL_PREFIX` at its own hook, because either hook writes to every file in `SPRINTBIAS_RUN_GROUPS` and the inner copy is the one that run ships with.
- Decided: `tool-shell.sh` skips a person's prefix whose first word is a `*/scripts/tool-shell.sh`, because a run nested in an older-version run (which still saves the outer hook) would otherwise loop forever; the hook then runs the command through the shell.
- Decided: the nested cases drive `sprintbias_mark_env` and the hook directly (a `tool` helper that starts the prefix as a session leader, as Claude Code does), not a full nested `work`, because the defect lives in those two pieces and a direct case is fast and bounded (15 s).

### Edges found
- again and after: a test suite run inside a live run inherits that run's saved prefix; tests that model an outermost run unset `SPRINTBIAS_USER_SHELL_PREFIX` in `setup()`.
- mixed versions: an outer run from an older copy left a hook saved as the person's prefix; the hook guard covers it.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/tool-shell.sh
docs/tests/test-work-landing.sh
CHANGELOG.md

**Proof**: 2026-11-25 · bash docs/tests/test-work-landing.sh · pass
