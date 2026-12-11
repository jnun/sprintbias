#!/usr/bin/env bash
# Test: Check: lines in the policy docs (task 541), part 3 — work (exec) runs
# them as a task lands: pass, repaired on round one, still failing (fix task
# filed, reused for the same rule, once in a parallel run), a timeout, a
# worker that moved the task to review/ itself, and no checks at all. Split
# from test-checks.sh; shares lib-checks.sh. Stub CLI; no live AI.

set -euo pipefail
# shellcheck source=lib-checks.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-checks.sh"  # loads the shared AI stub, lib-work-stub.sh

echo "=== test-checks-work.sh ==="

echo "Test 3: work (exec) runs the checks as a task lands"
# Pass.
setup; add_task 100
guide build.md '- Builds.
  Check: `true`
'
out="$(run_exec)"
assert_contains "All pass: one line" "$out" "✓ Checks: pass — 1 passed"
assert_true "All pass: lands in review/" test -f "$SANDBOX/docs/tasks/review/100-work.md"
assert_eq "All pass: one AI call" "$(calls)" "1"

# Repaired on round one.
setup; add_task 100
guide build.md '- Fixed file exists.
  Check: `test -f fixed.txt`
'
out="$(STUB_FIX=1 run_exec)"
assert_contains "Fail: resumes the worker" "$out" "repair round 1 of 2"
assert_contains "Repair prompt names the command" "$(cat "$SANDBOX/docs/tmp/stub-prompt.txt")" '`test -f fixed.txt`'
assert_contains "Repair prompt keeps the Check: line fixed" "$(cat "$SANDBOX/docs/tmp/stub-prompt.txt")" "Never change"
assert_contains "Repaired: passes" "$out" "✓ Checks: pass — 1 passed"
assert_eq "Repaired: two AI calls" "$(calls)" "2"
assert_missing "Repaired: no failing line" "$(cat "$SANDBOX/docs/tasks/review/100-work.md")" "**Checks:**"

# Still failing after two rounds, then a second task on the same rule.
setup; add_task 100; add_task 101
guide build.md '- Fixed file exists.
  Check: `test -f fixed.txt`
'
out="$(run_exec --steady)"
assert_contains "Two rounds" "$out" "repair round 2 of 2"
assert_contains "Still failing: said so" "$out" "still failing after 2 repair rounds"
assert_eq "Two tasks, three calls each" "$(calls)" "6"
assert_true "Still failing: lands in review/" test -f "$SANDBOX/docs/tasks/review/100-work.md"
assert_true "Run goes on to the next task" test -f "$SANDBOX/docs/tasks/review/101-work.md"
fixes="$(grep -l '^# Task [0-9]*: Fix check: Fixed file exists\.$' "$SANDBOX"/docs/tasks/backlog/*.md 2>/dev/null || true)"
assert_eq "One fix task for the rule" "$(printf '%s' "$fixes" | grep -c . || true)" "1"
fid="$(basename "$fixes" | grep -oE '^[0-9]+' || true)"
assert_contains "Fix task carries the command" "$(cat "$fixes" 2>/dev/null)" "test -f fixed.txt"
assert_contains "Task 100 carries the failing line" "$(cat "$SANDBOX/docs/tasks/review/100-work.md")" "**Checks:** failing — #$fid"
assert_contains "Task 101 reuses the same fix task" "$(cat "$SANDBOX/docs/tasks/review/101-work.md")" "**Checks:** failing — #$fid"
assert_missing "The fix task does not hold dependents" "$(cat "$SANDBOX/docs/tasks/review/100-work.md")" "**Held**: fix"
assert_true "State files cleaned up" test -z "$(ls "$SANDBOX"/docs/tmp/checks-fail-* 2>/dev/null)"

# Parallel run: fix task filed once, in the parent.
setup; add_task 100; add_task 101
guide build.md '- Fixed file exists.
  Check: `test -f fixed.txt`
'
out="$(run_exec)"
fixes="$(grep -l 'Fix check: Fixed file exists' "$SANDBOX"/docs/tasks/backlog/*.md 2>/dev/null || true)"
assert_eq "Parallel: one fix task for the rule" "$(printf '%s' "$fixes" | grep -c . || true)" "1"
assert_contains "Parallel: both tasks carry the line" \
    "$(cat "$SANDBOX"/docs/tasks/review/10[01]-work.md | grep -c '^\*\*Checks:\*\* failing')" "2"

# A timeout counts as a failure.
setup; add_task 100
guide build.md '- Quick.
  Check: `sleep 5`
'
out="$(_SPRINTBIAS_CHECK_TIMEOUT=1 run_exec)"
assert_contains "Timeout: reported as a timeout" "$out" "timed out after 1s"
assert_contains "Timeout: filed as a failure" "$(cat "$SANDBOX/docs/tasks/review/100-work.md")" "**Checks:** failing"

# The worker moved the task to review/ itself; CRLF doc.
setup; add_task 100
printf -- '- Fixed file exists.\r\n  Check: `test -f fixed.txt`\r\n' > "$SANDBOX/docs/sprintbias/guides/build.md"
out="$(STUB_MOVE=1 STUB_FIX=1 run_exec)"
assert_contains "Moved by worker: checked there" "$out" "✓ Checks: pass — 1 passed"
assert_contains "Moved by worker: repair prompt read the review/ file" "$(cat "$SANDBOX/docs/tmp/stub-prompt.txt")" "docs/tasks/review/100-work.md"
assert_true "Moved by worker: still in review/" test -f "$SANDBOX/docs/tasks/review/100-work.md"

# No checks: no output, no extra call.
setup; add_task 100
out="$(run_exec)"
assert_contains "No checks: the step says why it skipped" "$out" "· Checks: skipped — no Check: lines in the policy docs"
assert_eq "No checks: one AI call" "$(calls)" "1"


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
