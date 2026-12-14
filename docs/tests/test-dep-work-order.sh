#!/usr/bin/env bash
# Test: work launches the ready task with the longest chain behind it first
# (task 589), end to end through work.sh with a stub CLI: sequential and
# --jobs 1 give the same order, no edges run lowest id first, equal chains run
# more Touching paths first, a chain head already done/ lets the next link
# lead, work N runs its chain first, and under BREAK=plan a plan member lands
# on proof (no breaker, no audit) and its dependent launches at once. Split
# from test-dep-work.sh; shares lib-dep-work.sh. No live AI.

# shellcheck source=lib-dep-work.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-dep-work.sh"  # loads the shared AI stub, lib-work-stub.sh

echo "=== dep-graph: launch order ==="

# ── Launch order: longest chain first (task 589) ──────────────────────
# Its own sandbox and stub: the stub appends each worked id to stub-calls, so
# the file is the launch order. task ID [DEPENDS] [TOUCHING].
echo "work launches the ready task with the longest chain behind it first"

chain_queue; run_order --steady >/dev/null
assert_eq "sequential (--steady): 12 (two waiting behind it) first, then 13 (one), then lowest ID" \
    "12 13 10 11 14" "$(order_of)"
chain_queue; run_order --jobs 1 >/dev/null
assert_eq "--jobs 1 pool: the same order" "12 13 10 11 14" "$(order_of)"

order_setup; otask 10; otask 11; otask 12
run_order --steady >/dev/null
assert_eq "no edges, no Touching: lowest ID first, as before" "10 11 12" "$(order_of)"
order_setup; otask 10; otask 11; otask 12
run_order --jobs 1 >/dev/null
assert_eq "no edges at --jobs 1: lowest ID first" "10 11 12" "$(order_of)"

order_setup; otask 10; otask 11 none "a.sh, b.sh"; otask 12 none "c.sh"
run_order --steady >/dev/null
assert_eq "equal chains: more Touching paths first, then lowest ID" "11 12 10" "$(order_of)"

# After an earlier run: the chain head already done/, the next link leads.
chain_queue; mv "$ORDERBOX"/docs/tasks/next/12-item.md "$ORDERBOX"/docs/tasks/done/
run_order --steady >/dev/null
assert_eq "12 done by an earlier run: 13 (one behind it) leads" "13 10 11 14" "$(order_of)"
# work N: its chain runs first in chain order.
chain_queue; run_order 14 >/dev/null
assert_eq "work 14 runs 12, 13, then 14" "12 13 14" "$(order_of)"

# A plan chain end to end (task 911): each member gets its own breaker and no
# audit, and the dependent launches once its prerequisite lands.
echo "A plan member gets its breaker at landing, and its dependent launches after it lands"
order_setup; otask 20; otask 21 20
mkdir -p "$ORDERBOX/docs/plans"
printf '# Plan 7: probe\n\n## Member tasks\n\n- #20\n- #21\n' > "$ORDERBOX/docs/plans/7-probe.md"
for n in 20 21; do
    f="$ORDERBOX/docs/tasks/next/$n-item.md"
    awk 'NR == 2 { print ""; print "**Plan**: 7" } { print }' "$f" > "$f.t" && mv "$f.t" "$f"
done
out="$( (cd "$ORDERBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$ORDERBOX/stub-cli" NO_COLOR=1 \
    SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
    env -u SPRINTBIAS_FAST -u SPRINTBIAS_BREAK bash docs/sprintbias/scripts/work.sh --jobs 2 </dev/null 2>&1) || true)"
lno() { printf '%s\n' "$out" | grep -nF -- "$1" | head -1 | cut -d: -f1; }
# guards (#911): plan members landed with no adversarial pass once polish retired.
assert_eq "the breaker runs on each plan member" "2" "$(printf '%s\n' "$out" | grep -c 'Breaker: running' || true)"
assert_eq "no AI audit on a plan member" "0" "$(printf '%s\n' "$out" | grep -c 'Audit: running\|Read-only audit' || true)"
assert_eq "20 lands, then 21 launches" "yes" \
    "$([ -n "$(lno 'Launched 2/2: 21-item.md')" ] && [ "$(lno 'Complete → docs/tasks/review/20-item.md')" -lt "$(lno 'Launched 2/2: 21-item.md')" ] && echo yes || echo no)"
assert_eq "both land in review/" "2" "$(ls "$ORDERBOX/docs/tasks/review" | grep -c '^2[01]-item' || true)"

# guards (task 845): pulled backlog prerequisites were named without their plan or the task needing them.

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
