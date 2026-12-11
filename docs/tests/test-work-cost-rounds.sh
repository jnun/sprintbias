#!/usr/bin/env bash
# Test: a ./sprint.sh work run's cost over many rounds (split from
# test-work-cost.sh so each runs under a minute). Stub CLI, no live AI; a
# throwaway board per section (lib-work-pipeline.sh).
#
#   6. Cost (task 683): look-again rounds sum into one ▸ Cost: line and one
#      run_cost; polish repair rounds are journaled with step repair and
#      counted on the line.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-cost-rounds.sh ==="

echo "Test 6: a run over many rounds still ends with one cost line"
echo "  many: look-again rounds sum into one line"
board
echo "STUB_NEWTASK_201=500" >> "$TMP_ENV"
out="$(run work)"
eq  "many: one cost line over 4 rounds" "$(grep -c '▸ Cost:' <<<"$out")" "1"
eq  "many: one run_cost" "$(runcost | grep -c .)" "1"
eq  "many: its sessions sum every round" "$(rcval sessions)" "$(jsessions)"

echo "  repair rounds"
board
out="$(STUB_STUCK=1 run work)"
eq  "polish repair rounds start with step repair" \
  "$(cat "$B"/docs/tmp/run-*.jsonl | grep '"event":"session_started"' | grep -c '"step":"repair"' || true)" "2"
eq  "repairs: 2" "$(rcval repairs)" "2"
has "the line says 2 repair rounds" "$out" "· 2 repair rounds ·"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
