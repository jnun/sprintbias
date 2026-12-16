#!/usr/bin/env bash
# Test: the progress heartbeat never outlives its run.
#   1. Under an outer ticker, a skipped start/stop pair leaves the line owned,
#      so a retry's start starts no second ticker.
#   2. An inner skipped pair leaves the outer ticker running; the outer stop ends it.
#   3. A run stopped by sprintbias_run_bounded's watchdog (never reaching stop) takes
#      its ticker with it: no orphan prints dots over the next prompt.
#   4. 25 captures in a row, out=$(start; CMD; stop), each end within 1 s of CMD.
#   5. A capture whose start is not redirected and whose ticker is killed
#      mid-sleep (left past its stop) still ends within 1 s of CMD.
# The ticker needs a terminal, so the checks run under script(1) (this script
# runs itself with --inner there); skips without one.
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

set +e -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
while IFS= read -r v; do unset "$v"; done < <(compgen -e | grep '^SPRINTBIAS_' || true)

if [ "${1:-}" != "--inner" ]; then
    command -v script >/dev/null 2>&1 || { echo "  SKIP: no script(1)"; echo "Results: 0 passed, 0 failed"; exit 0; }
    source "$ROOT/docs/tests/lib-pty.sh"
    out="$(pty_run "bash '$0' --inner" 2>&1 | tr -d '\r')"; rm -f "$PTY_TIMEOUTS"
    printf '%s\n' "$out" | grep -E '^ *(PASS|FAIL|SKIP)|^Test '
    res="$(printf '%s\n' "$out" | grep -E '^Results: [0-9]+ passed, [0-9]+ failed' | tail -1)"
    [ -n "$res" ] || { echo "  FAIL: the inner run ended with no Results line"; printf '%s\n' "$out" | tail -5; res="Results: 0 passed, 1 failed"; }
    echo ""
    echo "$res"
    case "$res" in *" 0 failed") exit 0 ;; *) exit 1 ;; esac
fi

PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
alive() { kill -0 "$1" 2>/dev/null; }

{ true >/dev/tty; } 2>/dev/null || { echo "  SKIP: no terminal"; echo "Results: 0 passed, 0 failed"; exit 0; }
# shellcheck source=/dev/null
source "$SB_SRC/docs/sprintbias/lib.sh"
export SPRINTBIAS_HEARTBEAT_SECS=1
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

echo "Test 1: a retry under an outer ticker starts no second one"
(
    _SPRINTBIAS_HEARTBEAT_ON=1          # what an outer ticker claims
    _sprintbias_heartbeat_start; _sprintbias_heartbeat_stop   # first attempt
    _sprintbias_heartbeat_start                               # the retry
    [ -z "$_SPRINTBIAS_HEARTBEAT_PID" ] && [ -n "${_SPRINTBIAS_HEARTBEAT_ON:-}" ]
) && ok "retry: line still owned, no ticker" || bad "retry: line still owned, no ticker"

echo "Test 2: an inner skipped pair leaves the outer ticker alone"
_sprintbias_heartbeat_start; outer="$_SPRINTBIAS_HEARTBEAT_PID"
_sprintbias_heartbeat_start; _sprintbias_heartbeat_stop
alive "$outer" && ok "nested: outer ticker still running" || bad "nested: outer ticker still running"
_sprintbias_heartbeat_stop; sleep 2
alive "$outer" && bad "nested: outer stop ends it" || ok "nested: outer stop ends it"

echo "Test 3: a timed-out run leaves no orphan ticker"
run_body() { _sprintbias_heartbeat_start; echo "$_SPRINTBIAS_HEARTBEAT_PID" > "$TMP/pid"; sleep 30; _sprintbias_heartbeat_stop; }
sprintbias_run_bounded 2 - run_body
sleep 3
t="$(cat "$TMP/pid" 2>/dev/null)"
[ -n "$t" ] && ok "timeout: the run started a ticker" || bad "timeout: the run started a ticker"
[ -n "$t" ] && alive "$t" && { bad "timeout: ticker gone after the kill"; kill "$t" 2>/dev/null; } || ok "timeout: ticker gone after the kill"

now_ms() { python3 -c 'import time; print(int(time.time() * 1000))'; }
# A 2 s interval: a ticker that held the capture would add a whole interval.
CMD_MS=300; BUDGET_MS=1000; export SPRINTBIAS_HEARTBEAT_SECS=2

echo "Test 4: 25 captures in a row each end within 1 s of CMD"
slow=0; worst=0
for i in $(seq 1 25); do
    t0="$(now_ms)"
    out="$( _sprintbias_heartbeat_start >/dev/null 2>&1; sleep 0.3; echo "run $i"; _sprintbias_heartbeat_stop )"
    ms=$(( $(now_ms) - t0 - CMD_MS ))
    [ "$ms" -gt "$worst" ] && worst="$ms"
    { [ "$out" = "run $i" ] && [ "$ms" -le "$BUDGET_MS" ]; } || slow=$((slow + 1))
done
[ "$slow" -eq 0 ] && ok "repeat: 25 captures, worst ${worst} ms past CMD" \
    || bad "repeat: $slow of 25 captures slow or wrong (worst ${worst} ms past CMD)"

echo "Test 5: a ticker left past its stop holds no fd of the capture"
t0="$(now_ms)"
out="$( _sprintbias_heartbeat_start; echo "$_SPRINTBIAS_HEARTBEAT_PID" > "$TMP/tick"
        sleep 0.3; kill -KILL "$_SPRINTBIAS_HEARTBEAT_PID" 2>/dev/null; echo done )"
ms=$(( $(now_ms) - t0 - CMD_MS ))
[ "$out" = "done" ] && [ "$ms" -le "$BUDGET_MS" ] && ok "unredirected, ticker killed mid-sleep: ${ms} ms past CMD" \
    || bad "unredirected, ticker killed mid-sleep: ${ms} ms past CMD (output '$out')"
printf '\n' >/dev/tty

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
