#!/usr/bin/env bash
# Test: ./sprint.sh work runs everything to sign-off (task 668, 911). Stub CLI,
# no live AI; a throwaway board per section.
#
#   1. Bare work: works next/ only (plan 1 and a task in no plan) and leaves
#      plan 2, all in backlog/, for plan start; each landed task gets its own
#      breaker, plan members too; no polish stage runs; the run ends with the
#      sign-off list.
#   2. --safe is retired: it names --no-break and works nothing.
#
# The plan's test task at close: test-work-plan-close.sh. Bounds and batches:
# test-work-pipeline-bounds.sh; the map check: test-work-pipeline-map.sh; run
# lock, keep-awake and emit banners: test-work-pipeline-lock.sh.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline.sh ==="

echo "Test 1: bare work runs to sign-off; each landed task gets its breaker, no polish stage"
board
out="$(run work)"
hasnt "plan 2 (all members in backlog/) waits for plan start" "$out" "Starting plan"
eq  "next/ landed in review/; backlog/ stays" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')|$(ls "$B/docs/tasks/backlog" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md 201-thing-201.md |301-thing-301.md "
# guards (#911): plan members landed with no adversarial pass once polish retired.
eq  "every landed task, plan members too, gets its breaker" "$(grep -c '✓ Breaker: pass' <<<"$out")" "3"
# guards (#911): the retired polish stage still ran a second suite and its lanes.
hasnt "no polish stage" "$out" "Polish plan"
hasnt "no run-wide suite stage" "$out" "Full suite, once for the run"
[ -z "$(ls "$B"/docs/tmp/polish-*.pass 2>/dev/null)" ] && ok "no polish stamp" || bad "no polish stamp"
eq  "no task filed" "$(tasks_now)" "4"
has "sign-off: plan 1 is ready (no test task: nothing to run)" "$out" "plan 1: every member in review, no test task → ./sprint.sh ship plan:1"
has "sign-off: the task in no plan is ready" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
has "sign-off: one Next command" "$out" "Next: ./sprint.sh ship plan:1"
hasnt "work's own checklist stays quiet inside the run" "$out" "Your turn"
hasnt "plan members get no audit while the plan runs" "$out" "Read-only audit"
hasnt "no per-task Audit step line prints" "$out" "Audit:"
out="$(cd "$B" && bash sprint.sh ship plan:1 --dry-run 2>&1 || true)"
hasnt "ship plan:1 names no polish" "$out" "olish"
hasnt "ship plan:1 runs no suite" "$out" "Suite:"

echo "Test 2: --safe is retired: it names --no-break and works nothing"
board
out="$(run work --safe)"
# guards: --safe meant "polish reports, never fixes"; with polish gone it would silently mean nothing.
has "names the replacement" "$out" "work --safe is retired: use ./sprint.sh work --no-break"
eq  "nothing landed" "$(ls "$B/docs/tasks/review" | grep -c . || true)" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
