#!/usr/bin/env bash
# Test: a ./sprint.sh work run's cost over many rounds (split from
# test-work-cost.sh so each runs under a minute). Stub CLI, no live AI; a
# throwaway board per section (lib-work-pipeline.sh).
#
#   6. Cost (task 683): look-again rounds sum into one ▸ Cost: line and one
#      run_cost; a landing's proof repair round is journaled with step repair
#      and counted on the line.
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
# #201's **Tests** fails while src/bug.sh prints BUG, so its landing proof gets its one repair round.
mkdir -p "$B/docs/tests"; printf 'bash t/bug.sh\n' > "$B/docs/tests/bug.sh"
sed -i.b 's/^\*\*Depends on\*\*: none$/&\
**Tests**: docs\/tests\/bug.sh/' "$B/docs/tasks/next/201-thing-201.md" && rm -f "$B/docs/tasks/next/201-thing-201.md.b"
out="$(run work 201 --no-break)"
# guards: a landing's repair rounds cost AI time the cost line never showed.
# Each round of the run that meets #201 gives it one proof repair round.
RP="$(cat "$B"/docs/tmp/run-*.jsonl | grep '"event":"session_started"' | grep -c '"step":"repair"' || true)"
[ "$RP" -ge 1 ] && ok "the proof repair round starts with step repair ($RP)" || bad "the proof repair round starts with step repair (none)"
eq  "run_cost repairs counts each repair session" "$(rcval repairs)" "$RP"
has "the line counts them" "$out" "· $RP repair round"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
