#!/usr/bin/env bash
# test-work-plan-close-stop.sh: how a work run closes its plans when it stops,
# or finds no suite, on a stub CLI with a throwaway board per section (split
# from test-work-plan-close.sh so each runs under a minute; #845's plan set is
# test-work-plan-set.sh).
#   3. (#858) A run stopped during polish leaves its plans unstamped.
#   4. (#849) With no suite anywhere a plan still reaches sign-off and reads
#      "no full suite ran".
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-plan-close-stop.sh ==="

echo "Test 11: (#858) a run stopped during polish leaves its plans not green"
# guards: Ctrl-C mid-polish must never leave a stamp, from this run or an earlier one.
board
printf '[ "$step" = lane ] && kill -INT "$(cut -d" " -f1 docs/tmp/run.lock)"\n:\n' > "$TMP/int-hook"
echo "STUB_HOOK=$TMP/int-hook" >> "$TMP_ENV"
echo "fp-from-an-earlier-run 2026-01-01" > "$B/docs/tmp/polish-plan-1.pass"
out="$(run work)"
has "the run stops, interrupted" "$out" "stopped: interrupted (Ctrl-C)"
hasnt "…before the final suite" "$out" "Full suite, once for the run"
[ ! -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "…plan 1 has no stamp, the earlier one removed" || bad "…plan 1 has no stamp, the earlier one removed"
hasnt "…and the sign-off list never reads it green" "$out" "plan 1: polished, suite green"

# guards (task 849): a plan polished with no suite read "polished, suite green" in the sign-off list.
echo "Test 11: (#849) no suite anywhere — the plan still reaches sign-off and reads no full suite ran"
board
grep -v '^TEST_SUITE=' "$B/docs/sprintbias.conf" > "$B/c.tmp" && mv "$B/c.tmp" "$B/docs/sprintbias.conf"
out="$(run work)"
has   "polish says no full suite ran" "$out" "Suite: none — no full suite ran (set TEST_SUITE in docs/sprintbias.conf)"
has   "sign-off: plan 1 reads no full suite ran" "$out" "plan 1: polished, no full suite ran (set TEST_SUITE in docs/sprintbias.conf) → ./sprint.sh ship plan:1"
hasnt "…never suite green" "$out" "suite green"
has   "the plan's ## Polish says so" "$(cat "$B/docs/plans/1-one.md")" "- suite: no full suite ran"
out="$(cd "$B" && bash sprint.sh ship plan:1 --dry-run 2>&1 || true)"
has   "ship plan:1 reads it the same" "$out" "Polished"
has   "…no full suite ran" "$out" "no full suite ran (set TEST_SUITE in docs/sprintbias.conf), nothing left to fix"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
