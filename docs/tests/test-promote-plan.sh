#!/usr/bin/env bash
# Test: ship plan:N signs off a plan (split from test-promote.sh so each runs
# under a minute). Throwaway fixtures under a temp board, no live AI.
#
#   - a plan that does not read review names what is open and runs nothing
#   - a plan with no test task runs no suite and no polish pass: the combined
#     Signoff (human) checklist, the human test, one question; no answer moves
#     nothing, y moves every member to done/ and retires the plan
#   - --dry-run names the sign-off and moves nothing
#   - the help names the order; a failing Check stops ship plan:N first
# The plan's test task at close is test-work-plan-close.sh; held originals,
# the human test's results and the member edges are
# test-promote-plan-members.sh; both promote scripts share lib-promote.sh.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail
# The breaker before sign-off has its own test (test-edge-cases.sh); these
# fixtures check the shell gates, so it stays off here.
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote-plan.sh ==="

# --- Test 11-15: ship plan:N — the sign-off batch ------------------------

echo "Test 11: ship plan:N on a plan that is not review names what is open and runs nothing"
plan_board
set_suite 0 "all green"
mv "$BOARD/docs/tasks/review/743-ui.md" "$BOARD/docs/tasks/doing/743-ui.md"
run_promote plan:90 </dev/null
assert_eq "not-review exits 0" "0" "$RC"
assert_contains "says the plan is not review" "$OUT" "Plan 90 reads doing, not review"
assert_contains "names the open member and its folder" "$OUT" "#743  open — doing/"
assert_eq "suite did not run" "0" "$(suite_runs)"
# guards: ship plan:N told the person to re-run ship plan:N without naming work plan N, the step that lands open agent work.
assert_eq "last line names work plan N, then ship plan:N" \
    "  Next: ./sprint.sh work plan 90, then ./sprint.sh ship plan:90" "$(printf '%s\n' "$OUT" | tail -1)"
assert_not_contains "agent work drops the plain rerun line" "$OUT" "Re-run once they land"

echo "Test 11b: only an unproven member open keeps the ship plan:N rerun and names no work plan"
plan_board
set_suite 0 "all green"
sed -i.bak '/^\*\*Proof\*\*:/d' "$BOARD/docs/tasks/review/743-ui.md" && rm -f "$BOARD/docs/tasks/review/743-ui.md.bak"
run_promote plan:90 </dev/null
assert_eq "exit 0" "0" "$RC"
assert_contains "names the Proof line step" "$OUT" "add its **Proof**: line"
# guards: a member only a Proof line lands got pointed at work plan N, which cannot land it.
assert_contains "keeps the rerun line" "$OUT" "Re-run once they land:  ./sprint.sh ship plan:90"
assert_not_contains "names no work plan" "$OUT" "work plan"

echo "Test 11c: a member in blocked/ is not agent work work plan N lands"
plan_board
set_suite 0 "all green"
mkdir -p "$BOARD/docs/tasks/blocked"
mv "$BOARD/docs/tasks/review/743-ui.md" "$BOARD/docs/tasks/blocked/743-ui.md"
run_promote plan:90 </dev/null
# guards: a blocked member (which work skips) got the work plan N next step.
assert_contains "keeps the rerun line" "$OUT" "Re-run once they land:  ./sprint.sh ship plan:90"
assert_not_contains "names no work plan" "$OUT" "work plan"

echo "Test 12: a plan with no test task runs no suite, shows the combined checklist, and moves nothing without an answer"
plan_board
set_suite 0 "all green"
run_promote plan:90 </dev/null
assert_eq "exit 0" "0" "$RC"
# guards: ship plan:N ran a second full suite (the retired polish pass) on a plan the test task does not cover.
assert_eq "promote runs no suite" "0" "$(suite_runs)"
assert_not_contains "no polish pass and no stamp line" "$OUT" "olish"
ORDER=$(printf '%s\n' "$OUT" | grep -oE '^    #74[0-9]' | head -3 | tr -d ' #' | tr '\n' ' ')
assert_eq "landed tasks listed in dependency order" "742 741 743 " "$ORDER"
HT=$(ls "$BOARD"/docs/tasks/review/*-human-test-for-plan-90-*.md 2>/dev/null | head -1)
HTID=$(basename "${HT:-0-x}" | cut -d- -f1)
assert_eq "an older plan gets its human test in review/" "true" "$([ -n "$HT" ] && echo true || echo false)"
assert_contains "the human test is the person's" "$(cat "${HT:-/dev/null}")" "**Owner**: human"
assert_contains "it is listed last in the plan" "$(tail -n +1 "$BOARD/docs/plans/90-batch.md")" "- #$HTID — Human test for plan 90"
assert_contains "plan's own human checks" "$OUT" "- [ ] Walk the whole flow once"
assert_contains "member checks tagged by task" "$OUT" "- [ ] #741: Call the API from a browser"
assert_contains "names the human test" "$OUT" "Human test #$HTID — run these, then approve once:"
assert_contains "asks once, the human test closing with the batch" "$OUT" "Close plan 90: move 4 task(s) to done/ and retire the plan? [y/N]"
assert_contains "says how to report a failure" "$OUT" "Write '- fail: <what you saw>' under ## Results"
assert_contains "asks whether the plan is ready to close" "$OUT" "Is plan 90 ready to close? Before you answer y:"
assert_contains "…and names the human test as step 1" "$OUT" "1. Run the human test #$HTID"
assert_contains "no answer moves nothing" "$OUT" "Not closed — nothing moved"
assert_eq "every member still in review/" "true" "$(all_review)"

echo "Test 13: answering y moves every member to done/ and retires the plan"
run_promote plan:90 <<< "y"
assert_eq "exit 0" "0" "$RC"
assert_eq "still no suite run" "0" "$(suite_runs)"
assert_eq "741 in done/" "true" "$(in_done 741-api.md)"
assert_eq "742 in done/" "true" "$(in_done 742-store.md)"
assert_eq "743 in done/" "true" "$(in_done 743-ui.md)"
assert_eq "the human test in done/" "true" "$(in_done "$(basename "$HT")")"
assert_contains "the y retires the plan" "$OUT" "✓ Plan 90 complete — every member in done/. Retired"
assert_eq "the plan file is gone" "false" "$([ -f "$BOARD/docs/plans/90-batch.md" ] && echo true || echo false)"

echo "Test 14: --dry-run names the sign-off, runs nothing and moves nothing"
plan_board
set_suite 0 "all green"
run_promote plan:90 --dry-run </dev/null
assert_eq "--dry-run: exit 0" "0" "$RC"
assert_contains "--dry-run names the sign-off" "$OUT" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:90"
assert_eq "--dry-run: no suite" "0" "$(suite_runs)"
assert_eq "--dry-run: nothing moved" "true" "$(all_review)"
# fail: a person types the documented `ship plan 90` form.
run_promote plan 90 --dry-run </dev/null
assert_contains "plan N form: the same sign-off line" "$OUT" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:90"

echo "Test 14d: the help a person reads names the step ship takes"
SHIP_HELP=$(cat "$SPRINTBIAS_SRC/help/ship.md")
assert_contains "help ship names the next command" "$SHIP_HELP" "./sprint.sh work"

echo "Test 14e: a failing Check stops ship plan:N first, and the help names that order"
# fail: help ship's plan steps left out the outside hold and the Checks, which run before the test task.
assert_contains "help ship plan steps name the Checks" "$SHIP_HELP" "then the Checks run; a failing one exits 1"
assert_contains "help ship plan steps name the outside hold" "$SHIP_HELP" "a prerequisite outside the plan"
# fail: a person signs off a plan whose code breaks a policy Check.
plan_board
set_suite 0 "all green"
printf '\n- Code stays green.\n  Check: `false`\n' >> "$BOARD/docs/sprintbias/guides/build.md"
run_promote plan:90 <<< "y"
assert_eq "failing Check: exit 1" "1" "$RC"
assert_eq "failing Check: no suite" "0" "$(suite_runs)"
assert_eq "failing Check: nothing moved" "true" "$(all_review)"
assert_contains "failing Check: names the plan's own re-run" "$OUT" "./sprint.sh ship plan:90"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
