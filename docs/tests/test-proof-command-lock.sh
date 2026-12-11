#!/usr/bin/env bash
# Test: ./sprint.sh proof's flaky-bug lock (task 585, task 793): a stale lock
# with no owner pid is taken, not waited on forever; a lock whose owner is
# still alive is waited on past the old ~10-15s steal; a dead owner's lock is
# taken at once and released after. The stale case runs on its own board copy
# while the live-owner case waits. Split from test-proof-command.sh; shares
# lib-proof-command.sh. No AI. Discovered by run-all.sh.

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PASS=0; FAIL=0
echo "=== test-proof-command-lock.sh ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set +e -uo pipefail
# shellcheck source=lib-proof-command.sh
. "$REPO/docs/tests/lib-proof-command.sh"

# The stale lock (no pid) is taken after ~10s: wait on it on a board copy while
# the live-owner case below runs on $B.
mkdir -p "$B/docs/tmp"
B2="$TMP/board2"; cp -R "$B" "$B2"
mkdir -p "$B2/docs/tmp/.sprint-flaky.lock"
( B="$B2"; task doing 75 none; rm -f "$B/docs/tmp/m"
  out="$(proof 75 "bash docs/tests/flaky.sh m 1")"; echo "$?" > "$TMP/stale.rc"; printf '%s' "$out" > "$TMP/stale.out" ) &
STALE=$!

# Loaded suite run (task 793): a holder slowed past ~10s had its lock taken,
# and its late write wiped the waiter's note. A live holder is waited on
# (released at 20s, past the old ~10-15s steal).
echo "▸ a flaky lock whose owner is still alive is waited on, a dead owner's is taken"
LK="$B/docs/tmp/.sprint-flaky.lock"; REL="$B/docs/tmp/lock-released"
mkdir "$LK"; HOLDER="$( (sleep 60 >/dev/null 2>&1 & echo $!) )"; echo "$HOLDER" > "$LK/pid"
( sleep 20; touch "$REL"; rm -rf "$LK"; kill "$HOLDER" ) >/dev/null 2>&1 &
task doing 76 none; rm -f "$B/docs/tmp/n" "$REL"
proof 76 "bash docs/tests/flaky.sh n 1" >/dev/null
[ -f "$REL" ] && ok "live owner: proof waited for the release" || bad "live owner: lock taken before its release"
wait 2>/dev/null
mkdir "$LK"; ( exit 0 ) & DEAD=$!; wait "$DEAD"; echo "$DEAD" > "$LK/pid"; rm -f "$REL"
( trap 'kill $s; exit' TERM; sleep 25 & s=$!; wait $s; touch "$REL"; rm -rf "$LK" ) >/dev/null 2>&1 & RELEASER=$!
task doing 77 none; rm -f "$B/docs/tmp/o"
proof 77 "bash docs/tests/flaky.sh o 1" >/dev/null
[ -f "$REL" ] && bad "dead owner: proof waited for a release" || ok "dead owner: lock taken without waiting"
kill "$RELEASER" 2>/dev/null; wait 2>/dev/null
has "dead owner: bug filed" "$(cat "$B"/docs/bugs/[0-9]*.md)" "Flaky test: bash docs/tests/flaky.sh o 1 (#77)"
[ -d "$LK" ] && bad "dead owner: lock released after" || ok "dead owner: lock released after"

echo "▸ breaker #585: a stale flaky lock is taken, not waited on forever"
wait "$STALE" 2>/dev/null
rc="$(cat "$TMP/stale.rc" 2>/dev/null || echo none)"
eq "exit 0" "$rc" 0
has "bug filed" "$(cat "$B2"/docs/bugs/[0-9]*.md)" "Flaky test: bash docs/tests/flaky.sh m 1 (#75)"
[ -d "$B2/docs/tmp/.sprint-flaky.lock" ] && bad "stale lock cleared" || ok "stale lock cleared"
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
