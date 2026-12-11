#!/usr/bin/env bash
# Test: ship plan:N signs off a plan (split from test-promote.sh so each runs
# under a minute). Throwaway fixtures under a temp board, no live AI.
#
#   - a plan that does not read review names what is open and runs nothing
#   - a polished plan (a fresh stamp) runs no suite: the combined Signoff
#     (human) checklist, the human test, one question; no answer moves
#     nothing, y moves every member to done/ and retires the plan
#   - no stamp, or code changed since: ship polishes first, then asks; red
#     polish moves nothing and names what it filed; --dry-run runs nothing
#   - the help and manual name the step ship takes; a failing Check stops
#     ship plan:N before polish
#   - no suite anywhere: polish says no full suite ran, still asks
# Held originals, the human test's results and the member edges are
# test-promote-plan-members.sh; both share lib-promote.sh.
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

echo "Test 12: a polished plan runs no suite, shows the combined checklist, and moves nothing without an answer"
plan_board
set_suite 0 "all green"
polish_stamp 90
run_promote plan:90 </dev/null
assert_eq "exit 0" "0" "$RC"
assert_eq "promote runs no suite" "0" "$(suite_runs)"
assert_contains "says polish left it green" "$OUT" "✓ Polished 2026-11-27 10:00"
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

echo "Test 14: no stamp, or code changed since: ship polishes first, then asks the close question"
# The polish lanes run on the suite's one AI stub (lib-work-stub.sh).
. "$(dirname "$0")/lib-work-stub.sh" --stub
POLISH_STUB_DIR="$(mktemp -d)"; POLISH_STUB="$POLISH_STUB_DIR/stub"; stub_cli "$POLISH_STUB"
run_polish_ship() { SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$POLISH_STUB" SPRINTBIAS_RETRIES=0 run_promote "$@"; }
plan_board
set_suite 0 "all green"
run_polish_ship plan:90 </dev/null
assert_eq "missing stamp: exit 0" "0" "$RC"
assert_contains "missing stamp: says it polishes first" "$OUT" "Not polished on this code yet: polishing first"
assert_contains "missing stamp: the plan's polish pass runs" "$OUT" "Polish plan 90: 3 task(s)"
assert_eq "missing stamp: the suite ran" "1" "$(suite_runs)"
assert_contains "missing stamp: green polish reaches the close question" "$OUT" "Close plan 90: move 4 task(s) to done/ and retire the plan? [y/N]"
assert_eq "missing stamp: the pass left its stamp" "true" "$([ -f "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"
assert_eq "missing stamp: nothing moved without a y" "true" "$(all_review)"
echo "// edit" > "$BOARD/src-edit.js"
run_polish_ship plan:90 <<< "y"
assert_eq "stale stamp: exit 0" "0" "$RC"
assert_contains "stale stamp: polishes first" "$OUT" "Polish plan 90: 3 task(s)"
assert_eq "stale stamp: the suite ran again" "2" "$(suite_runs)"
assert_contains "stale stamp: then the y closes the plan" "$OUT" "✓ Plan 90 complete"
assert_eq "stale stamp: 741 in done/" "true" "$(in_done 741-api.md)"

echo "Test 14b: polish that stays red moves nothing, exits 1, names what it filed and ./sprint.sh work"
plan_board
set_suite 1 "FAIL: totals are off"
run_polish_ship plan:90 <<< "y"
assert_eq "red polish: exit 1" "1" "$RC"
assert_contains "red polish: says nothing moved" "$OUT" "Polish did not end green, so nothing moved. It filed:"
FIXID=$(printf '%s\n' "$OUT" | sed -nE 's/^    #([0-9]+)  Fix plan 90: full suite fails after polish.*/\1/p' | head -1)
assert_eq "red polish: names the task it filed" "true" "$([ -n "$FIXID" ] && echo true || echo false)"
assert_contains "red polish: names the next command" "$OUT" "./sprint.sh work"
assert_not_contains "red polish: never asks the close question" "$OUT" "Close plan 90:"
assert_eq "red polish: nothing moved, even with y" "true" "$(all_review)"
assert_eq "red polish: no stamp" "false" "$([ -f "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"

echo "Test 14c: a fresh stamp skips polish; --dry-run on a missing or stale stamp runs nothing"
plan_board
set_suite 0 "all green"
polish_stamp 90
printf -- '- Decided: a later note\n' >> "$BOARD/docs/tasks/review/741-api.md"
run_polish_ship plan:90 --dry-run </dev/null
assert_contains "a task-file edit keeps the stamp" "$OUT" "✓ Polished"
assert_not_contains "fresh stamp: no polish pass" "$OUT" "Polish plan 90"
assert_eq "fresh stamp: no suite" "0" "$(suite_runs)"
assert_contains "--dry-run names the sign-off" "$OUT" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:90"
echo "// edit" > "$BOARD/src-edit.js"
run_polish_ship plan:90 --dry-run </dev/null
assert_eq "stale --dry-run: exit 0" "0" "$RC"
assert_contains "stale --dry-run: says ship polishes first" "$OUT" "ship polishes first"
assert_not_contains "stale --dry-run: no polish pass" "$OUT" "Polish plan 90"
assert_eq "stale --dry-run: no suite" "0" "$(suite_runs)"
rm -f "$BOARD/docs/tmp/polish-plan-90.pass"
run_polish_ship plan:90 --dry-run </dev/null
assert_contains "missing --dry-run: says ship polishes first" "$OUT" "ship polishes first"
assert_eq "missing --dry-run: no suite" "0" "$(suite_runs)"
assert_eq "--dry-run: nothing moved" "true" "$(all_review)"
# fail: a person types the documented `ship plan 90` form on a stale stamp.
run_polish_ship plan 90 --dry-run </dev/null
assert_contains "plan N form: says ship polishes first" "$OUT" "ship polishes first"

echo "Test 14d: the help a person reads names the step ship takes"
# fail: help told the person to run polish by hand before ship (plan 36).
SHIP_HELP=$(cat "$SPRINTBIAS_SRC/help/ship.md")
POLISH_HELP=$(cat "$SPRINTBIAS_SRC/help/polish.md")
assert_contains "help ship quotes ship's own line" "$SHIP_HELP" "Not polished on this code"
assert_contains "help ship names ship polishes first" "$SHIP_HELP" "ship polishes"
assert_contains "help ship names the next command" "$SHIP_HELP" "./sprint.sh work"
assert_contains "help polish says ship runs the pass itself" "$POLISH_HELP" "runs this pass itself"
assert_not_contains "help polish sends no one back to polish" "$POLISH_HELP" "asks for polish again"
# fail: the docs named only a stale stamp; a plan whose only polish ended red (no stamp) is polished by ship too (plan 36).
assert_contains "help polish names the missing stamp" "$POLISH_HELP" "the stamp is
missing"
assert_contains "help ship names the missing stamp" "$SHIP_HELP" "With the stamp missing or stale"
MANUAL=$(cat "$SPRINTBIAS_SRC/../../DOCUMENTATION.md")
assert_contains "manual: ship polishes unless a green pass covers this code" "$MANUAL" "again unless that suite left this code green"

echo "Test 14e: a failing Check stops ship plan:N before polish, and the help names that order"
# fail: help ship's plan steps left out the outside hold and the Checks, which run before polish (polish spends AI only on a plan that can close).
assert_contains "help ship plan steps name the Checks before polish" "$SHIP_HELP" "then the Checks run; a failing one exits 1"
assert_contains "help ship plan steps name the outside hold" "$SHIP_HELP" "a prerequisite outside the plan"
# fail: a person signs off a plan whose code breaks a policy Check, with no polish stamp yet.
plan_board
set_suite 0 "all green"
printf '\n- Code stays green.\n  Check: `false`\n' >> "$BOARD/docs/sprintbias/guides/build.md"
run_polish_ship plan:90 <<< "y"
assert_eq "failing Check: exit 1" "1" "$RC"
assert_not_contains "failing Check: no polish pass" "$OUT" "Polish plan 90"
assert_eq "failing Check: no suite" "0" "$(suite_runs)"
assert_eq "failing Check: nothing moved" "true" "$(all_review)"
assert_contains "failing Check: names the plan's own re-run" "$OUT" "./sprint.sh ship plan:90"

rm -rf "$POLISH_STUB_DIR"

# guards (task 849): a plan polished with no suite read "✓ Polished: suite green" at sign-off.
echo "Test 14c: no suite anywhere — ship polishes, says no full suite ran, and still asks to close"
plan_board
run_polish_ship plan:90 </dev/null
assert_eq "no suite: exit 0" "0" "$RC"
assert_contains "no suite: polish says none ran" "$OUT" "Suite: none — no full suite ran (set TEST_SUITE in docs/sprintbias.conf)"
assert_contains "no suite: the polish line reads no full suite ran" "$OUT" "✓ Polished: no full suite ran (set TEST_SUITE in docs/sprintbias.conf), nothing left to fix."
assert_not_contains "no suite: never suite green" "$OUT" "suite green"
assert_contains "no suite: the plan still reaches the close question" "$OUT" "Close plan 90: move 4 task(s) to done/ and retire the plan? [y/N]"
run_polish_ship plan:90 </dev/null
assert_contains "no suite: the fresh stamp reads the same" "$OUT" ": no full suite ran (set TEST_SUITE in docs/sprintbias.conf), nothing left to fix."
assert_not_contains "no suite: the fresh stamp keeps the date clean" "$OUT" "nosuite"



echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
