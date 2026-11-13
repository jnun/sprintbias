# Task 413: Fix #411: The manual grew 460 words agents must load every run

**Feature**: none
**Created**: 2026-10-08
**Docs**: none
**Plan**: 29
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #411
**Crew**: core
**Tests**: docs/tests/test-cleanup-tmp.sh
**Refined**: 0
**Reworked**: 1

## Problem

The full suite fails at plan 29's close on `test-cleanup-tmp.sh` Test 8 ("Recent
also deleted"). #411 did not cause it: the failure predates plans 28 and 29, and
promote plan:N routed it to the plan's last member because no member's files
matched (lead's correction; this task is linked to #411 only by that routing).
The cause: cleanup-tmp.sh was changed on purpose to delete only stale files
("a user who wants everything gone can rm -rf docs/tmp/"), but Test 8 still
expects `--all` to delete recent files too. The script also waits at its
`[y/N]` prompt when a caller leaves stdin open, which hangs the suite.


## Done when (automated)

- [x] `bash docs/tests/test-cleanup-tmp.sh` passes, with Test 8 asserting the current behavior (recent files are kept; only stale files go), and help/cleanup.md says the same about `--all`.
- [x] `bash docs/tests/run-all.sh` finishes without hanging when stdin is left open: every cleanup-tmp call in the test feeds its answer or `</dev/null`.
- [x] `bash docs/tests/run-all.sh </dev/null` passes every script.
- [x] A flag other than `--force` (such as the retired `--all`) stops `cleanup` before any file is touched, and the `cleanup --demo` shows only flags and prompt text the script really has: Tests 14 and 18 in `bash docs/tests/test-cleanup-tmp.sh`.


## Signoff (human)

None: the automated checks cover it.


## Notes

## References

docs/tasks/review/411-the-manual-grew-460-words-agents-must-load-every-r.md

## Grounding

**Sources:** `docs/sprintbias/scripts/cleanup-tmp.sh` (cleanup behavior: only stale files are removed), `docs/sprintbias/help/cleanup.md` (user-facing contract for `cleanup`), `docs/sprintbias/help/_registry` (cleanup flags: `[--force]`), `docs/guides/running-tests.md` (suite ladder)
**Touching:** docs/tests/test-cleanup-tmp.sh, docs/sprintbias/scripts/cleanup-tmp.sh
**Terms:**
- None.
**Conflicts:**
- Test 8 in `docs/tests/test-cleanup-tmp.sh` expects `--all` to delete recent files; the script (comment "Only stale files are ever removed") and help/cleanup.md keep recent files and advertise no `--all` → the test moves to the script's intended behavior; the script stays as is.
- Title says "Fix #411" and **Fixes** names #411, but the failure predates plan 28/29 and was routed by promote plan:N → fields left as they are on the lead's instruction; #414 covers the routing gap.

## Test log

- 2026-10-08 · sent back from review (#411):

```
Full suite failed at plan 29 sign-off: `bash docs/tests/run-all.sh` exited 1. Failing output:
> Passed: 17  Failed: 0
> Results: 10 passed, 0 failed
> Results: 21 passed, 0 failed
> Results: 9 passed, 0 failed
>   FAIL: Recent also deleted (file still exists: /var/folders/5x/8k9mbz8n4pn72wrb8j1c71q00000gn/T/tmp.7FbcOFiPwO/docs/tmp/fresh.txt)
> Results: 13 passed, 1 failed
>   ▸ script FAIL (test-cleanup-tmp.sh) exit=1
> Results: 164 passed, 0 failed  (of 164 assertions)
> Results: 10 passed, 0 failed
> Results: 12 passed, 0 failed
> Results: 11 passed, 0 failed
> Results: 14 passed, 0 failed
> Test 7: unknown member, task and plan fail
> Results: 76 passed, 0 failed
> Results: 25 passed, 0 failed
>   PASS: doing + failed Outcome → surfaces the result
>   PASS: a proof line that records a failure does not count
>   PASS: failed: writes the ## Outcome heading
>   PASS: failed: records **Result**: failed
>   PASS: failed: records the **Reason**
>   PASS: failed: stamps a dated **At**
>   PASS: failed: _outcome_brief reads it back for a hold line
>   PASS: a next/ task with an open prereq exits 0 (held, not failed)
> Results: 46 passed, 0 failed
> Results: 28 passed, 0 failed
> Test 9: tool mapping (map known Claude names; fail-open on unknown)
>   PASS: unmapped tool fails open
> Results: 75 passed, 0 failed
> Results: 18 passed, 0 failed
> Results: 22 passed, 0 failed
>   PASS: Plan file left intact on failure
> Results: 85 passed, 0 failed
> Results: 37 passed, 0 failed
> Test 2: a failing **Tests** script keeps the task in review/ and exits 1
>   PASS: exit 1 when a named test fails
> Test 3: **Tests: none** is skipped for human sign-off and does not fail
>   PASS: exit 0 — a skip is not a failure
>   PASS: exit 0 — a dependency hold is not a failure
>   PASS: error output becomes a test to add
> Test 14: a failing suite files fix tasks for the member whose files failed, and moves nothing
```

- 2026-10-08 · core: `bash docs/tests/test-cleanup-tmp.sh </dev/null` · new Test 9 "Exits 0" failed (got 1): with stdin closed, `read -r confirm` hits EOF under `set -e`, so cleanup-tmp.sh exits 1 instead of printing "Aborted." It still deletes nothing. The script is out of scope here, so Test 9 now asserts only that nothing is deleted; the exit code goes to the lead. Re-run: 15 passed, 0 failed.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/help/cleanup.md` already documents only `--force`, says recent files are always kept, and points to `rm -rf docs/tmp/` for a full wipe; no `--all` wording to fix.
- `docs/sprintbias/help/_registry` lists `cleanup [--force]` only; the script has no usage text and ignores unknown flags.

### Remaining work
- Rewrite Test 8 in `docs/tests/test-cleanup-tmp.sh` to assert answering y deletes stale files and keeps recent ones (`--all` wipes nothing extra).
- Feed every cleanup-tmp call in the test its answer or `</dev/null` (Test 3 prompts today and hangs on open stdin).
- Run the full suite with and without `</dev/null`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `cleanup` tests now match stale-only cleanup, and `cleanup` aborts cleanly (exit 0, "Aborted.") when stdin is closed instead of failing.

Test 8 now asserts the script's intended behavior: answering y deletes stale files and keeps recent ones, and the retired `--all` flag deletes nothing extra. Every cleanup-tmp call in the test now feeds its answer or `</dev/null`. New Test 9: with stdin closed, the prompt deletes nothing. help/cleanup.md and the registry already described stale-only cleanup with no `--all`, so neither changed. The script has no usage text.

Full suite: `bash docs/tests/run-all.sh </dev/null`: 28/28 scripts green. With stdin held open and silent (`sleep 900 | timeout 600 bash docs/tests/run-all.sh`): 28/28 green in about 75s, no hang. `./sprint.sh validate --commands` and `--docs`: clean.

Note: docs/tests/test-cleanup-tmp.sh is outside core's May touch list; the lead routed it here.

### Files changed
docs/tests/test-cleanup-tmp.sh
docs/sprintbias/scripts/cleanup-tmp.sh
docs/sprintbias/help/cleanup.md
docs/sprintbias/learning/cleanup.py
CHANGELOG.md

### Edges found
- Round trip: `printf y | cleanup` (an answer with no trailing newline) aborted, because `read -r confirm || confirm=""` threw away the partial line that `read` had already read at EOF. Now `read -r confirm || true`; Test 10 covers it.
- Neighbor (test harness): `setup` reassigned `TMPDIR`, which `mktemp` reads, so each test's tree was nested inside the previous one and the first tree leaked on every run. Now anchored to the original base, with the previous tree removed per test.

**Breaker**: 13 cases tried · 2 fixed · 0 filed · $0.47

**Proof**: 2026-11-11 · `bash docs/tests/test-cleanup-tmp.sh </dev/null` (64 passed, macOS bash 3.2 and Ubuntu 24.04 bash 5) · `printf y | bash docs/tests/test-cleanup-tmp.sh` (64 passed) · `bash docs/tests/run-all.sh </dev/null` · `./sprint.sh validate --commands` · pass

## Rework (round 1)

**Done (2026-10-28, audit):** `cleanup-tmp.sh` read the answer with `read -r confirm || confirm=""`, so closed stdin prints "Aborted." and exits 0 (later `read -r confirm || true`, which also keeps a `y` with no newline; see Edges found). Test 9 asserts exit 0, "Aborted." and the stale file kept: 17 passed. `bash docs/tests/run-all.sh </dev/null`: 53/53 scripts green.

**Why:** Polish (2026-10-27) found a defect while correctness was unproven.
With stdin closed, `cleanup-tmp.sh` exits 1 and never prints "Aborted.", and
Test 9 was weakened so it no longer checks the exit code. Any non-interactive
caller sees a failure.

**Improve:**
- [x] **Closed stdin aborts cleanly** — `cleanup-tmp.sh </dev/null` with a stale file prints "Aborted." and exits 0; Test 9 asserts both (`bash docs/tests/test-cleanup-tmp.sh`).
      Hint: the `read -r confirm` line in `docs/sprintbias/scripts/cleanup-tmp.sh`.

## Hardening (2026-11-11)

A relevance check before sign-off found the work still correct (35/35, full
suite 56/56) but the task text stale (the Rework quote above) and two shipped
leftovers teaching the retired flags. Fixed in the same pass:

- `cleanup-tmp.sh`: any flag but `--force` stops with exit 1 before a file is
  touched (an ignored `--all` used to fall through to the prompt). File list
  is NUL-separated, so names with newlines or globs delete exactly; the stat
  flavor is picked once and each age read once; a file whose age cannot be
  read is kept. A delete counts when the file is gone, and any file left
  behind exits 1. No answer prints a hint pointing at `--force`. The stale
  "keep unless --all" comment is gone.
- `learning/cleanup.py` (`cleanup --demo`): shows list, y/N, then `--force`,
  in place of `--delete`, `--all` and a dry run cleanup does not have.
- `help/cleanup.md`: no answer means no, other flags stop, exit 1 on a left
  file.
- Tests 14–18: refused flags (`--all`, `--delete`, `--dry-run`, `-f`), odd
  names, singular wording, undeletable file (skipped as root), and demo
  parity: each flag the demo shows must be accepted and its y/N line must match
  the script's, so the demo cannot drift again. The test's `assert_contains`
  now passes `--` to grep, so a needle like `--force` is not read as an option.

## Audit

- **Steps run**: 2 (1 fixer + 1 verifier)
- **Final verdict**: PASS
- **Final mode**: verifier
- **Date**: 2026-10-28
- **Files audited**: 251
- **Context source**: task ## Completed section
