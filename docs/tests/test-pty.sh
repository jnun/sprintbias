#!/usr/bin/env bash
# Test: docs/tests/lib-pty.sh — the one pseudo-terminal runner the tests share.
#   limit  → a command waiting on a key that never comes is stopped at
#            PTY_TIMEOUT: status 124, a line naming the timeout, no process left,
#            and pty_tally counts it as a fail
#   pass   → a command that ends keeps its status and output; a typist's keys
#            reach it; pty_wait sees the terminal's output
#   ctrl-c → a typed \003 is a SIGINT the command can trap
#   grep   → no `script -q` in docs/tests/*.sh outside lib-pty.sh
#   leftover → past the limit, a $(pty_run … | tr) capture ends in under 30 s
#            (a margin a loaded machine meets; a capture held by a leftover
#            waits on its 900+ s sleep) and nothing is left: a command that
#            never ends, a child that left its parent, one that left its
#            parent and its session, a typist that never ends
# Skips without script(1).
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set +e -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
echo "=== test-pty.sh ==="
ROOT="$(cd "$HERE/../.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }

if ! command -v script >/dev/null 2>&1; then echo "  SKIP: no script(1)"; echo "Results: 0 passed, 0 failed"; exit 0; fi

TMP="$(mktemp -d)"
MARK="41.$$7"   # a sleep argument only this run uses
LEFT="43.$$9"   # Test 4's leftovers: sleep $LEFT, sleep 9$LEFT
trap 'pkill -f "sleep 3?$MARK\$" 2>/dev/null; pkill -f "sleep 9?$LEFT\$" 2>/dev/null; rm -rf "$TMP"' EXIT
export TMPDIR="$TMP"
# shellcheck source=docs/tests/lib-pty.sh
source "$ROOT/docs/tests/lib-pty.sh"

echo "Test 1: a typist that sends no key is stopped at the limit"
t0=$SECONDS
out="$(PTY_TIMEOUT=3 pty_run "sleep $MARK & read -r k; echo got=\$k" "sleep 3$MARK" 2>"$TMP/err")"; rc=$?
took=$((SECONDS - t0))
[ "$rc" -eq 124 ] && ok "limit: status 124" || bad "limit: status 124 (got $rc)"
[ "$took" -lt 30 ] && ok "limit: ends in under 30 s (${took}s)" || bad "limit: ends in under 30 s (${took}s)"
has "limit: output names the timeout" "$out" "pty_run: timed out after 3s"
has "limit: FAIL line names the timeout" "$(cat "$TMP/err")" "FAIL: pty_run timed out after 3s"
sleep 0.5
pgrep -f "sleep $MARK\$" >/dev/null && bad "limit: no process left" || ok "limit: no process left"
pgrep -f "sleep 3$MARK\$" >/dev/null && bad "limit: typist stopped" || ok "limit: typist stopped"
F0=$FAIL; pty_tally
[ $((FAIL - F0)) -eq 1 ] && { FAIL=$F0; ok "tally: one timeout counts one fail"; } || { FAIL=$F0; bad "tally: one timeout counts one fail"; }
PTY_TIMEOUTS="$(mktemp)"; export PTY_TIMEOUTS

echo "Test 2: a command that ends keeps its status, output and keys"
out="$(pty_run 'read -r k; echo got=$k; [ -t 0 ] && echo tty=yes; exit 3' 'sleep 1; printf "hello\n"; sleep 1')"; rc=$?
[ "$rc" -eq 3 ] && ok "pass: status kept" || bad "pass: status kept (got $rc)"
has "pass: the key arrives" "$out" "got=hello"
has "pass: stdin is a terminal" "$out" "tty=yes"
out="$(pty_run 'echo ready; read -r k; echo got=$k' 'pty_wait ready 10 && printf "after\n"; sleep 1')"
has "pty_wait: key sent once the prompt shows" "$out" "got=after"
t0=$SECONDS
out="$(PTY_TIMEOUT=20 pty_run 'echo never; read -r k; echo got=$k' 'pty_wait nope 1 || printf "gaveup\n"; sleep 1')"
has "pty_wait: gives up at its own limit" "$out" "got=gaveup"
[ $((SECONDS - t0)) -lt 10 ] && ok "pty_wait: limit is short" || bad "pty_wait: limit is short"
out="$(pty_run 'trap "echo caught; exit 5" INT; echo ready; read -r k; echo no-signal' 'pty_wait ready 10; printf "\003"; sleep 1')"
has "ctrl-c: the typed byte is a SIGINT the command can trap" "$out" "caught"
out="$(pty_run 'echo none')"; rc=$?
[ "$rc" -eq 0 ] && has "pass: no typist runs" "$out" "none" || bad "pass: no typist runs (rc $rc)"
pty_tally
[ "$FAIL" -eq 0 ] && ok "tally: no timeouts, no fails" || bad "tally: no timeouts, no fails"

echo "Test 3: every script -q in the tests goes through lib-pty.sh"
stray="$(grep -nE 'script -q' "$ROOT"/docs/tests/*.sh | grep -v "^$ROOT/docs/tests/lib-pty.sh:" \
    | grep -v "^$ROOT/docs/tests/test-pty.sh:" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*#' || true)"
[ -z "$stray" ] && ok "grep: no script -q outside the helper" || bad "grep: no script -q outside the helper:
$stray"

echo "Test 4: past the limit, the capture ends and nothing the run started is left"
SETSID="python3 -c 'import os,sys; os.setsid(); os.execvp(\"sleep\", [\"sleep\", sys.argv[1]])' $LEFT"
leftover() {  # leftover NAME CMD [TYPIST] — CMD outlives a 3 s limit
    local t0=$SECONDS took
    out="$(PTY_TIMEOUT=3 pty_run "$2" "${3:-}" 2>/dev/null | tr -d '\r')"
    took=$((SECONDS - t0))
    [ "$took" -lt 30 ] && ok "leftover $1: capture ends in under 30 s (${took}s)" \
        || bad "leftover $1: capture ends in under 30 s (${took}s)"
    has "leftover $1: output names the timeout" "$out" "pty_run: timed out after 3s"
    if pgrep -f "sleep 9?$LEFT\$" >/dev/null; then bad "leftover $1: no process left"; else ok "leftover $1: no process left"; fi
    pkill -f "sleep 9?$LEFT\$" 2>/dev/null
}
leftover "never ends" "sleep 9$LEFT"
# The subshell ignores HUP and exits at once: its sleep is reparented to init
# and outlives the terminal's hangup.
leftover "reparented" "( trap '' HUP; sleep $LEFT </dev/null >/dev/null 2>&1 & ); sleep 9$LEFT"
leftover "own session" "( $SETSID </dev/null >/dev/null 2>&1 & ); sleep 9$LEFT"
leftover "typist never ends" "echo ended" "sleep 9$LEFT"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
