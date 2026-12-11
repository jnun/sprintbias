#!/usr/bin/env bash
# Test: what the plan's polish pass does with a finding (tasks 587, 618, 668;
# split from test-promote-break.sh): a finding still failing after 2 repair
# rounds is one task on its member, found by an agent; --safe files a defect
# with no member on the plan, no repair; a fix whose test passes is a Decided
# line, no task; a crashed lane is said in the plan's record; the pass covers
# done/ and review/ members; sprintbias_break_areas groups members into lanes
# by the deepest shared folder. Shares lib-promote.sh and lib-promote-break.sh
# with test-promote-break.sh.
#
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"
# shellcheck source=lib-promote-break.sh
. "$(dirname "$0")/lib-promote-break.sh"

echo "=== test-promote-break-fix.sh ==="

echo "Test 24b: a finding still failing after 2 repair rounds is one task on its member"
plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=741-api STUB_REPORT='cases: 5\nopen #741: an empty key crashes | test: bash docs/tests/nope.sh\n' pass_polish
assert_eq "exit 1" "1" "$RC"
assert_eq "two repair rounds" "2" "$(grep -c repair "$BOARD/docs/tmp/repairs" 2>/dev/null || true)"
FIX=$(ls "$BOARD"/docs/tasks/backlog/*fix-741*.md 2>/dev/null | head -1)
assert_eq "a fix task for #741" "true" "$([ -n "$FIX" ] && echo true || echo false)"
assert_contains "…that **Fixes** #741" "$(cat "${FIX:-/dev/null}")" "**Fixes**: #741"
# fail: a polish finding is agent-caught; it must not count as an escaped defect.
assert_contains "…found by an agent" "$(cat "${FIX:-/dev/null}")" "**Found by**: agent"
assert_contains "…in the plan" "$(cat "${FIX:-/dev/null}")" "**Plan**: 90"
assert_contains "…carrying the case" "$(cat "${FIX:-/dev/null}")" "an empty key crashes"
assert_eq "one task in all" "1" "$(fixes)"
assert_contains "the line counts it" "$(cat "$BOARD/docs/plans/90-batch.md")" "1 filed"
assert_eq "no stamp when a task is filed" "false" "$([ -f "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"

plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=742-store STUB_REPORT='cases: 3\nopen none: two writers race | test: bash docs/tests/nope.sh\n' pass_polish --safe
UFIX=$(grep -l '^\*\*Fixes\*\*: none' "$BOARD"/docs/tasks/backlog/*.md 2>/dev/null | head -1)
assert_eq "--safe, defect none: one task on the plan, no repair" "true" "$([ -n "$UFIX" ] && [ ! -f "$BOARD/docs/tmp/repairs" ] && echo true || echo false)"
assert_contains "…and it joins the plan" "$(cat "$BOARD/docs/plans/90-batch.md")" "#$(basename "${UFIX:-0-x}" | cut -d- -f1)"
assert_contains "…found by an agent" "$(cat "${UFIX:-/dev/null}")" "**Found by**: agent"

plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=742-store STUB_REPORT='cases: 3\nfixed #742: an off-by-one in save because the loop stopped short | test: bash docs/tests/plan-green.sh\n' pass_polish
assert_eq "a fix whose test passes: exit 0" "0" "$RC"
assert_contains "…recorded as a Decided line in its task" "$(cat "$BOARD/docs/tasks/review/742-store.md")" "- Decided: fixed an off-by-one in save, because the loop stopped short"
assert_eq "…and no task filed" "0" "$(fixes)"

plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=743-ui STUB_CRASH=1 pass_polish
assert_contains "a crashed lane: said in the plan's record" "$(cat "$BOARD/docs/plans/90-batch.md")" "- src: did not finish"
assert_eq "…the other lanes still report" "2" "$(grep -c '^- src: 0 fixed' "$BOARD/docs/plans/90-batch.md")"

# One member signed off alone (done/) and the rest in review/: the pass covers both.
plan_board; pass_stub; set_suite 0 "all green"
mv "$BOARD/docs/tasks/review/742-store.md" "$BOARD/docs/tasks/done/742-store.md"
pass_polish
assert_eq "the pass covers the done/ member and the review/ ones" "1 2" \
    "$(grep -c '^docs/tasks/done/742-' "$BOARD/docs/tmp/breaker-files" || true) $(grep -c '^docs/tasks/review/74[13]-' "$BOARD/docs/tmp/breaker-files" || true)"

# Lanes and areas: one lane, many lanes, unlisted, no shared folder.
plan_board
printf '# Task 750: a\n\n## Completed\n\n### Files changed\nlib/x/a.sh\nlib/x/y/b.sh\n' > "$BOARD/a.md"
printf '# Task 751: b\n\n## Completed\n\n### Files changed\nlib/x/a.sh\n' > "$BOARD/b.md"
printf '# Task 752: c\n\n## Completed\n\nNo list.\n' > "$BOARD/c.md"
printf '# Task 753: d\n\n## Completed\n\n### Files changed\nsetup.sh\nsrc/z.js\n' > "$BOARD/d.md"
areas() { (cd "$BOARD" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; sprintbias_break_areas "$@"' _ "$@"); }
assert_eq "one lane: tasks sharing a file, the deepest shared folder" "0 1	lib/x" "$(areas a.md b.md)"
assert_eq "a member with no ### Files changed: area unlisted" "0	unlisted" "$(areas c.md)"
assert_eq "many lanes: each its own area; no shared folder reads lane N" "0	lib/x
1	unlisted
2	lane 3" "$(areas a.md c.md d.md)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
