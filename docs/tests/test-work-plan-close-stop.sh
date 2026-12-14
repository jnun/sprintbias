#!/usr/bin/env bash
# test-work-plan-close-stop.sh: how a work run closes its plans when it stops,
# or finds no suite, on a stub CLI with a throwaway board per section (split
# from test-work-plan-close.sh so each runs under a minute; #845's plan set is
# test-work-plan-set.sh; the plan's test task is test-work-plan-close.sh).
#   3. (#858) A run stopped by Ctrl-C ends at once: no further round and no
#      plan-close stage after the stop.
#   4. (#849) With no suite anywhere a plan still reaches sign-off, and
#      nothing reads "suite green".
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-plan-close-stop.sh ==="

echo "Test 3: (#858) a run stopped by Ctrl-C during a landing ends there"
# guards: Ctrl-C mid-run went on to another round or a plan-close stage the person had stopped.
board
printf '[ "$step" = breaker ] && kill -INT "$(cut -d" " -f1 docs/tmp/run.lock)"\n:\n' > "$TMP/int-hook"
echo "STUB_HOOK=$TMP/int-hook" >> "$TMP_ENV"
out="$(run work)"
has   "the run stops, interrupted" "$out" "stopped: interrupted (Ctrl-C)"
has   "…after one work round" "$out" "1 work round(s)"
hasnt "…with no look-again round" "$out" "Look again (round"
hasnt "…and no polish stage" "$out" "Polish plan"
hasnt "…and no run-wide suite" "$out" "Full suite, once for the run"
has   "…and names the next command" "$out" "Next: ./sprint.sh work"

# guards (task 849): a plan closed with no suite read "suite green" in the sign-off list.
echo "Test 4: (#849) no suite anywhere — the plan still reaches sign-off"
board
grep -v '^TEST_SUITE=' "$B/docs/sprintbias.conf" > "$B/c.tmp" && mv "$B/c.tmp" "$B/docs/sprintbias.conf"
out="$(run work)"
has   "sign-off: plan 1 is ready" "$out" "plan 1: every member in review, no test task → ./sprint.sh ship plan:1"
hasnt "…never suite green" "$out" "suite green"
out="$(cd "$B" && bash sprint.sh ship plan:1 --dry-run 2>&1 || true)"
has   "ship plan:1 reaches the sign-off" "$out" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:1"
hasnt "…never suite green" "$out" "suite green"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
