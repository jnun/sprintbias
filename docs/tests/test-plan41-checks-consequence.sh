#!/usr/bin/env bash
# Test: plan 41's ## Decided records #541's **Checks:** line as a Consequence
# and the line agrees with the code that writes and reads it (task 555).
#
#   1. The plan (docs/plans/ or, once closed, docs/history/) holds exactly one
#      Consequence naming #541, under ## Decided.
#   2. sprintbias_consequence_list reads it as one whole line.
#   3. Every string it names is the one the code uses: work.sh writes
#      "**Checks:** failing — " and titles "Fix check: ", runs two repair
#      rounds; promote.sh rewrites to "**Checks:** pass" and moves nothing on
#      a failing check.
#
# Read-only; no live AI. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$REPO/docs/sprintbias"
# shellcheck source=/dev/null
source "$SB/lib.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3')"; fi; }

plan="$(ls "$REPO"/docs/plans/41-*.md "$REPO"/docs/history/*-plan-41-*.md 2>/dev/null | head -1 || true)"
if [ -z "$plan" ]; then bad "plan 41 found in docs/plans/ or docs/history/"; echo "Results: $PASS passed, $FAIL failed"; exit 1; fi
ok "plan 41 found (${plan#"$REPO"/})"

# 1. One Consequence for #541, inside ## Decided.
decided="$(awk '/^## /{ d = ($0 ~ /^## Decided[[:space:]]*$/) } d' "$plan")"
n="$(grep -cE '^- Consequence:.*#541' <<<"$decided" || true)"
[ "$n" = "1" ] && ok "one #541 Consequence under ## Decided" || bad "one #541 Consequence under ## Decided (found $n)"
line="$(grep -E '^- Consequence:.*#541' <<<"$decided" | head -1 || true)"

# 2. The end-report collector reads it whole.
list="$(cd "$REPO" && sprintbias_consequence_list "${plan#"$REPO"/}")"
has "collector lists it" "$list" "Consequence: a task whose change"
has "collector keeps the tail" "$list" "not a new task field. (#541, #555)"

# 3. The strings match the code.
work="$(cat "$SB/scripts/work.sh")"
promote="$(cat "$SB/scripts/promote.sh")"
for s in '**Checks:** failing — ' 'Fix check: '; do
    has "plan names '$s'" "$line" "$s"
    has "work.sh writes '$s'" "$work" "$s"
done
has "plan names two repair rounds" "$line" "two repair rounds"
has "work.sh runs two repair rounds" "$work" 'repair round $round of 2' 
has "plan names '**Checks:** pass'" "$line" '**Checks:** pass'
has "promote.sh rewrites to pass" "$promote" '**Checks:** pass'
has "plan names the hold" "$line" "promote moves nothing"
has "promote.sh moves nothing on failure" "$promote" "nothing moved"
# A task has no Check: line; rules do.
if grep -qF 'a task whose `Check:` line' <<<"$line"; then bad "names the rule's Check:, not a task's"; else ok "names the rule's Check:, not a task's"; fi

echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
