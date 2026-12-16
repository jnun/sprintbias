#!/usr/bin/env bash
# Test: ship plan:N with held originals, the human test and member edges
# (split from test-promote-plan.sh). Throwaway fixtures under a temp board,
# no live AI.
#
#   - a held original and its open fix read once each; plan:N takes no
#     other arguments
#   - the human test gathers assumptions, skips Decided calls, and each
#     - fail: line comes back as one fix task
#   - members closed one by one leave the plan in review until the human
#     test closes; the 'plan 90' form signs off the same plan
#   - a plan with no members is not signed off by a y
#   - a member's landed fix and its held original sign off together, fix first
#   - create-task.sh printing no path warns once and the caller goes on (#705)
# Shares lib-promote.sh with test-promote-plan.sh.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail
# The breaker before sign-off has its own test (test-edge-cases.sh); these
# fixtures check the shell gates, so it stays off here.
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote-plan-members.sh ==="

echo "Test 15: a held original and its open fix read once each; plan:N takes no other arguments"
plan_board
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
run_promote --reject 742 "save drops the last row"
FIX=$(ls "$BOARD"/docs/tasks/backlog/*-fix-742-*.md 2>/dev/null | head -1)
FIXID=$(basename "${FIX:-0-x}" | cut -d- -f1)
run_promote plan:90 </dev/null
assert_contains "the open fix keeps the plan from review" "$OUT" "fix #$FIXID for #742  open — backlog/"
assert_contains "the held original reads held: fix #N" "$OUT" "#742  held: fix #$FIXID"
assert_eq "the held original is listed once" "1" "$(printf '%s\n' "$OUT" | grep -c '^    #742 ' || true)"
assert_eq "the open fix is listed once, not also as a plain member" "1" "$(printf '%s\n' "$OUT" | grep -c "#$FIXID " || true)"
# guards: an open fix task counts as agent work, so ship plan:N names work plan N to land it.
assert_contains "the open fix names work plan N" "$OUT" "Next: ./sprint.sh work plan 90, then ./sprint.sh ship plan:90"
# guards (breaker #970): a person's open fix got the work plan N step, but work skips **Owner**: human tasks.
perl -0pi -e 's/(\*\*Fixes\*\*)/**Owner**: human\n$1/' "$FIX"
run_promote plan:90 </dev/null
assert_contains "a person's open fix keeps the rerun line" "$OUT" "Re-run once they land:  ./sprint.sh ship plan:90"
assert_not_contains "a person's open fix names no work plan" "$OUT" "work plan"
run_promote plan:90 742
assert_eq "plan:N refuses other arguments" "2" "$RC"
run_promote plan:90 --fresh
assert_eq "--fresh is refused (plan:N takes no flag but --dry-run and --test-later)" "2" "$RC"

echo "Test 17: the human test gathers Signoff items (never assumptions), skips the agents' paths, and its failures come back as fix tasks"
plan_board
set_suite 0 "all green"
printf '\n### Assumptions\n- The reader holds the phone upright\n- Decided: cache for a minute, because it is simpler\n' >> "$BOARD/docs/tasks/review/742-store.md"
run_promote plan:90 </dev/null
HT=$(ls "$BOARD"/docs/tasks/review/*-human-test-for-plan-90-*.md 2>/dev/null | head -1)
HTID=$(basename "${HT:-0-x}" | cut -d- -f1)
# guards #921: an assumption is the worker's call, printed with its Decided lines, never a check.
assert_contains "a Signoff item becomes a check" "$(cat "${HT:-/dev/null}")" "- [ ] #741: Call the API from a browser"
assert_not_contains "an assumption is no check" "$(cat "${HT:-/dev/null}")" "phone upright"
assert_not_contains "a Decided: call is not a check" "$(cat "${HT:-/dev/null}")" "cache for a minute"
run_promote plan:90 </dev/null
assert_eq "a refresh with nothing new adds no line" "1" "$(grep -c 'Call the API from a browser' "${HT:-/dev/null}")"
run_promote --dry-run </dev/null
assert_not_contains "promote leaves the human test alone" "$OUT" "#$HTID "
run_promote "$HTID" </dev/null
assert_contains "ship <id> on the human test points at the plan batch" "$OUT" "ship plan:90"
printf -- '- fail: the save button does nothing on the tablet\n' >> "$HT"
run_promote plan:90 <<< "y"
assert_eq "a reported failure exits 1" "1" "$RC"
assert_eq "nothing moved, even with y" "true" "$(all_review)"
HFIX=$(ls "$BOARD"/docs/tasks/backlog/*-fix-"$HTID"-the-save-button*.md 2>/dev/null | head -1)
assert_eq "the failure is a fix task named for it" "true" "$([ -n "$HFIX" ] && echo true || echo false)"
assert_contains "the fix task carries the report" "$(cat "${HFIX:-/dev/null}")" "the save button does nothing on the tablet"
assert_contains "the result line is marked filed" "$(cat "$HT")" "- filed #$(basename "${HFIX:-0-x}" | cut -d- -f1): the save button"
run_promote plan:90 </dev/null
assert_eq "no second fix task for the same line" "1" "$(ls "$BOARD"/docs/tasks/backlog/*-fix-"$HTID"-*.md | wc -l | tr -d ' ')"
assert_contains "the open fix keeps the plan from review" "$OUT" "Plan 90 reads doing, not review"

echo "Test 18: members closed one by one leave the plan in review, not done, until the human test closes"
plan_board
run_promote plan:90 </dev/null
HT=$(ls "$BOARD"/docs/tasks/review/*-human-test-for-plan-90-*.md 2>/dev/null | head -1)
run_promote </dev/null
assert_eq "bare ship leaves a started plan's members in review/" "true" "$(in_review 741-api.md)"
assert_contains "bare ship names the plan close" "$OUT" "#741  plan 90:  ./sprint.sh ship plan:90"
run_promote 742 </dev/null; run_promote 741 </dev/null; run_promote 743 </dev/null
assert_eq "the members closed on their tests" "true" "$(in_done 741-api.md)"
run_promote plan:90 <<< "y"
assert_contains "the plan still asks for the human test" "$OUT" "Close plan 90: move 1 task(s) to done/ and retire the plan? [y/N]"
assert_eq "the human test closes with the y" "true" "$(in_done "$(basename "${HT:-x}")")"
assert_contains "then the plan retires" "$OUT" "✓ Plan 90 complete"


echo "Test 21: the 'plan 90' form signs off the same plan"
plan_board
run_promote plan 90 </dev/null
assert_contains "plan 90 reaches the close question" "$OUT" "Close plan 90:"

echo "Test 22: a plan with no members is not signed off by a y"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
printf '# Plan 91: Empty\n\n**Status:** STARTED\n\n## Member tasks\n\n' > "$BOARD/docs/plans/91-empty.md"
run_promote plan:91 <<< "y"
assert_not_contains "an empty plan asks no approval" "$OUT" "Approve plan 91"
assert_eq "and moves nothing" "" "$(ls "$BOARD/docs/tasks/done/" 2>/dev/null)"

echo "Test 23: a member's landed fix and its held original sign off together, fix first"
plan_board
set_suite 0 "all green"
make_member 744 fix-742 review none "src/store.js" ""
printf '**Fixes**: 742\n' >> "$BOARD/docs/tasks/review/744-fix-742.md"
sed -i.bak 's/^\*\*Crew\*\*: bob$/**Crew**: bob\n**Held**: fix #744/' "$BOARD/docs/tasks/review/742-store.md" && rm -f "$BOARD/docs/tasks/review/742-store.md.bak"
sed -i.bak 's/^- #743 — ui$/&\
- #744 — fix-742/' "$BOARD/docs/plans/90-batch.md"
run_promote plan:90 <<< "y"
assert_contains "the plan with a landed fix reads review" "$OUT" "Plan 90 reads review"
ORDER=$(printf '%s\n' "$OUT" | grep -oE '^    #74[0-9]' | tr -d ' #' | tr '\n' ' ')
assert_contains "the fix orders before its original" "$ORDER" "744 742"
assert_eq "the original reaches done/" "true" "$(in_done 742-store.md)"
assert_eq "its fix reaches done/" "true" "$(in_done 744-fix-742.md)"

echo "Test 24: create-task.sh printing no path warns once and the caller goes on (#705)"
setup
printf '#!/usr/bin/env bash\necho "no task for you"\n' > "$BOARD/docs/sprintbias/scripts/create-task.sh"
make_review 745 noted "**Tests**: none"
printf '\n## Completed\n\n### Doc follow-ups\n- `README.md` — say the new thing\n' >> "$BOARD/docs/tasks/review/745-noted.md"
touch "$BOARD/README.md"
OUT=$(cd "$BOARD" && bash -c 'set -euo pipefail; source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh
    sprintbias_file_doc_followups; echo "after doc tracker"
    sprintbias_file_fix_task 745 "- it broke" || echo "fix task warned"; echo "after fix task"' 2>&1) || true
assert_contains "doc tracker goes on" "$OUT" "after doc tracker"
assert_contains "doc tracker: one-line warning" "$OUT" "Could not file 1 doc follow-up(s): task creation failed"
assert_contains "fix task: create-task output shown" "$OUT" "no task for you"
assert_contains "fix task caller goes on" "$OUT" "after fix task"
assert_eq "no task file made" "0" "$(find "$BOARD/docs/tasks/backlog" -name '*.md' | wc -l | tr -d ' ')"


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
