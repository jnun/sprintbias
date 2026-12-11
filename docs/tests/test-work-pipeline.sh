#!/usr/bin/env bash
# Test: ./sprint.sh work runs everything to sign-off, and polish fixes what it
# finds (task 668). Stub CLI, no live AI; a throwaway board per section.
#
#   1. Bare work: works next/ only (plan 1 and a task in no plan) and leaves
#      plan 2, all in backlog/, for plan start; polishes plan 1 and the task in no
#      plan, and ends with the sign-off list; the seeded bug is fixed in place
#      with a Decided line, no task is filed, and the plan is stamped green.
#   2. --safe: the same bug is reported and filed as one task; code unchanged.
#
# A fix still failing after its repair rounds, the files: list and a person's
# step (Tests 3-4): test-work-pipeline-repair.sh. Bounds and batches:
# test-work-pipeline-bounds.sh; the map check: test-work-pipeline-map.sh; run
# lock, keep-awake and emit banners: test-work-pipeline-lock.sh.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline.sh ==="

echo "Test 1: bare work runs to sign-off; polish fixes the seeded bug, files nothing"
board
out="$(run work)"
hasnt "plan 2 (all members in backlog/) waits for plan start" "$out" "Starting plan"
eq  "next/ landed in review/; backlog/ stays" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')|$(ls "$B/docs/tasks/backlog" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md 201-thing-201.md |301-thing-301.md "
has "plan 1 is polished" "$out" "Polish plan 1:"
hasnt "plan 2 is not polished" "$out" "Polish plan 2:"
has "the task in no plan is polished" "$out" "Polish the tasks in no plan:"
eq  "the seeded bug is fixed in the code" "$(cat "$B/src/bug.sh")" "echo ok"
eq  "no task filed" "$(tasks_now)" "4"
has "the fix is a Decided line in its task" "$(cat "$B"/docs/tasks/review/10[12]-*.md)" "- Decided: fixed the seeded bug in src/bug.sh, because it printed BUG"
[ -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "plan 1 is stamped green" || bad "plan 1 is stamped green"
has "the plan records its polish" "$(cat "$B/docs/plans/1-one.md")" "## Polish"
has "sign-off: plan 1 is ready" "$out" "plan 1: polished, suite green → ./sprint.sh ship plan:1"
has "sign-off: the task in no plan is ready" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
has "sign-off: one Next command" "$out" "Next: ./sprint.sh ship plan:1"
hasnt "work's own checklist stays quiet inside the run" "$out" "Your turn"
hasnt "plan members get no audit while the plan runs" "$out" "Read-only audit"
hasnt "no per-task Audit step line prints" "$out" "Audit:"
out="$(cd "$B" && bash sprint.sh ship plan:1 --dry-run 2>&1 || true)"
has "ship plan:1 reads the polish stamp" "$out" "Polished"
hasnt "ship plan:1 runs no suite" "$out" "Suite:"

echo "Test 2: --safe reports and files the bug as one task; the code is unchanged"
board
out="$(run work --safe)"
eq  "the code is unchanged" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "one task filed" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
hasnt "no Decided line" "$(cat "$B"/docs/tasks/review/*.md)" "- Decided: fixed"
has "the plan reads polish left work open" "$out" "Needs you:"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
