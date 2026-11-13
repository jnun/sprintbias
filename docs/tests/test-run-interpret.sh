#!/usr/bin/env bash
# Test: per-profile run interpreters (task 368)
#
# sprintbias_interpret_run dispatches to the active profile's
# profile_interpret_run. Each shipped profile owns its own result shape:
#   claude  — Claude result JSON (is_error / subtype / result)
#   grok    — Grok's native buffered json (text / stopReason)
#   default — no result object at all (plain provider stdout)
# This locks the honest outcome vocabulary — finished | max_turns | budget |
# no_start | error — across all three, using synthetic logs only (no network, no CLI).

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SPRINTBIAS="$ROOT/docs/sprintbias"

assert_eq() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc"
    printf '    expected: %q\n' "$expected"
    printf '    actual:   %q\n' "$actual"
    FAIL=$((FAIL + 1))
  fi
}

echo "=== test-run-interpret.sh ==="

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

# interpret_run under a chosen profile; echoes the five record fields the
# audits consume, one per line, so a subshell keeps each profile's sourced
# functions isolated from the next.
interp() {
  local cli="$1" log="$2" rc="${3:-}"
  SPRINTBIAS_CLI="$cli" bash -c '
    set -euo pipefail
    export SPRINTBIAS_CLI="$1"
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_interpret_run "$2" "$3"
    printf "%s\n" "$SPRINTBIAS_RUN_OUTCOME"
    printf "%s\n" "$SPRINTBIAS_RUN_TURNS"
    printf "%s\n" "$SPRINTBIAS_RUN_COST"
  ' _ "$cli" "$log" "$rc"
}

echo "Test 1: grok end_turn → finished, carries turns/cost from Grok keys"
printf '%s' '{"text":"done\nVERDICT: PASS","stopReason":"end_turn","num_turns":4,"total_cost_usd":0.05}' > "$TMPDIR/g-fin.json"
out=$(interp grok "$TMPDIR/g-fin.json")
assert_eq "outcome finished" "finished" "$(sed -n 1p <<<"$out")"
assert_eq "turns from num_turns" "4"        "$(sed -n 2p <<<"$out")"
assert_eq "cost from total_cost_usd" "0.05" "$(sed -n 3p <<<"$out")"

echo "Test 2: grok cancelled (max-turns exhaustion) → max_turns, NOT finished"
printf '%s' '{"text":"working...","stopReason":"cancelled","num_turns":1,"total_cost_usd":0.01}' > "$TMPDIR/g-cancel.json"
assert_eq "cancelled → max_turns" "max_turns" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/g-cancel.json")")"

echo "Test 3: grok has no is_error key — a bare Claude-shaped read would call this finished"
# Regression guard: the old fallback saw no is_error and printed finished.
printf '%s' '{"text":"x","stopReason":"cancelled","num_turns":9,"total_cost_usd":0.9}' > "$TMPDIR/g-reg.json"
assert_eq "grok owns its shape (not finished)" "max_turns" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/g-reg.json")")"

echo "Test 4: grok empty log → no_start"
: > "$TMPDIR/empty.log"
assert_eq "empty → no_start" "no_start" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/empty.log")")"

echo "Test 5: default plain-text log with output → finished (verdict grep still works)"
printf 'did the work\nVERDICT: PASS\n' > "$TMPDIR/d-fin.log"
out=$(interp someunknowncli "$TMPDIR/d-fin.log")
assert_eq "default finished" "finished" "$(sed -n 1p <<<"$out")"
assert_eq "default turns unknown (empty, not faked 0)" "" "$(sed -n 2p <<<"$out")"
assert_eq "default cost unknown (empty, not faked 0)"  "" "$(sed -n 3p <<<"$out")"

echo "Test 6: default non-zero rc → error (honest failure, was silently 'finished')"
printf 'partial output before crash\n' > "$TMPDIR/d-err.log"
assert_eq "rc=1 → error" "error" "$(sed -n 1p <<<"$(interp someunknowncli "$TMPDIR/d-err.log" 1)")"

echo "Test 7: default empty log → no_start"
assert_eq "empty → no_start" "no_start" "$(sed -n 1p <<<"$(interp someunknowncli "$TMPDIR/empty.log")")"

echo "Test 8: claude result JSON still reads via its own profile (unchanged)"
printf '%s' '{"is_error":true,"subtype":"error_max_turns","num_turns":7,"total_cost_usd":0.3,"result":"ran"}' > "$TMPDIR/c-mt.json"
assert_eq "claude error_max_turns → max_turns" "max_turns" "$(sed -n 1p <<<"$(interp claude "$TMPDIR/c-mt.json")")"

# ── Multi-line stream-json logs (task 382) ─────────────────────────────
# work writes the raw NDJSON stream (system, assistant, user … result), plus
# any stderr the profile replays, so a reader must pick the LAST result event.
# The budget line is the live shape of a spent --max-budget-usd run (2026-10-27).
stream_log() {  # FILE RESULT_JSON
    {
        printf '%s\n' '{"type":"system","subtype":"init","session_id":"s1"}'
        printf '%s\n' '{"type":"assistant","message":{"content":[{"type":"text","text":"working on the budget and max turns"}]}}'
        printf '%s\n' '{"type":"user","message":{"content":[{"type":"tool_result","is_error":true,"content":"grep: no match"}]}}'
        printf '%s\n' "$2"
        printf 'some stderr line the profile replayed\n'
    } > "$1"
}
stream_log "$TMPDIR/s-fin.log"    '{"type":"result","subtype":"success","is_error":false,"num_turns":5,"total_cost_usd":0.4,"result":"done"}'
stream_log "$TMPDIR/s-exec.log"   '{"type":"result","subtype":"error_during_execution","is_error":true,"num_turns":3}'
stream_log "$TMPDIR/s-turns.log"  '{"type":"result","subtype":"error_max_turns","is_error":true,"num_turns":9}'
stream_log "$TMPDIR/s-budget.log" '{"type":"result","subtype":"error_max_budget_usd","is_error":true,"stop_reason":"end_turn","terminal_reason":"budget_exhausted","result":null,"errors":["Reached maximum budget ($0.0001)"],"num_turns":1,"total_cost_usd":0.07}'
# A retried run: the first attempt errored, the resume finished clean.
{ cat "$TMPDIR/s-exec.log"; cat "$TMPDIR/s-fin.log"; } > "$TMPDIR/s-retried.log"
# The stream stopped before any result event: the run died mid-stream.
head -3 "$TMPDIR/s-fin.log" > "$TMPDIR/s-cut.log"

# The lib.sh fallback (a profile with an exec but no reader of its own).
fallback() {
    bash -c '
        set -euo pipefail
        export SPRINTBIAS_CLI=someunknowncli
        source "'"$SPRINTBIAS"'/lib.sh"
        _sprintbias_interpret_run_fallback "$1"
        printf "%s\n" "$SPRINTBIAS_RUN_OUTCOME"
    ' _ "$1"
}

echo "Test 9: multi-line stream logs classify from the last result event"
for reader in claude fallback; do
    if [ "$reader" = claude ]; then r() { sed -n 1p <<<"$(interp claude "$1")"; }
    else r() { fallback "$1"; }; fi
    assert_eq "$reader: clean finish → finished"                  "finished"  "$(r "$TMPDIR/s-fin.log")"
    assert_eq "$reader: error_during_execution → error"            "error"     "$(r "$TMPDIR/s-exec.log")"
    assert_eq "$reader: error_max_turns → max_turns"               "max_turns" "$(r "$TMPDIR/s-turns.log")"
    assert_eq "$reader: spent budget → budget"                     "budget"    "$(r "$TMPDIR/s-budget.log")"
    assert_eq "$reader: empty log → no_start"                      "no_start"  "$(r "$TMPDIR/empty.log")"
    assert_eq "$reader: retried run reads its final attempt"       "finished"  "$(r "$TMPDIR/s-retried.log")"
    assert_eq "$reader: stream with no result event → error"       "error"     "$(r "$TMPDIR/s-cut.log")"
done
out=$(interp claude "$TMPDIR/s-fin.log")
assert_eq "claude: turns from the result event" "5"   "$(sed -n 2p <<<"$out")"
assert_eq "claude: cost from the result event"  "0.4" "$(sed -n 3p <<<"$out")"
printf 'plain answer\nVERDICT: PASS\n' > "$TMPDIR/c-text.log"
assert_eq "claude: plain text log still reads finished" "finished" "$(sed -n 1p <<<"$(interp claude "$TMPDIR/c-text.log")")"
printf '{\n  "type": "result",\n  "is_error": true,\n  "subtype": "error_max_budget_usd"\n}\n' > "$TMPDIR/c-pretty.json"
assert_eq "claude: pretty-printed buffered object still reads" "budget" "$(sed -n 1p <<<"$(interp claude "$TMPDIR/c-pretty.json")")"

echo "Test 10: grok streaming-messages-json reads its Claude-shaped result event"
assert_eq "grok stream: clean finish → finished" "finished" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/s-fin.log")")"
assert_eq "grok stream: error_during_execution → error" "error" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/s-exec.log")")"
assert_eq "grok stream: no result event → error" "error" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/s-cut.log")")"
assert_eq "grok buffered json unchanged (cancelled → max_turns)" "max_turns" "$(sed -n 1p <<<"$(interp grok "$TMPDIR/g-cancel.json")")"

# ── Retry gate decides from the subtype (task 382) ─────────────────────
# A stub CLI prints one stream ending in RESULT and exits 0 (the mid-response
# drop signature: exit 0, is_error true). The count of calls says whether the
# Claude profile retried.
echo "Test 11: retries decide from the result subtype when the CLI gives one"
cat > "$TMPDIR/stub-claude" <<'STUB'
#!/usr/bin/env bash
echo x >> "$STUB_CALLS"
printf '%s\n' '{"type":"system","subtype":"init","session_id":"abc"}'
printf '%s\n' "$STUB_RESULT"
STUB
chmod +x "$TMPDIR/stub-claude"
calls() {  # RESULT_JSON -> number of CLI calls
    : > "$TMPDIR/calls"
    STUB_CALLS="$TMPDIR/calls" STUB_RESULT="$1" bash -c '
        source "'"$SPRINTBIAS"'/lib.sh"
        source "'"$SPRINTBIAS"'/cli/claude.sh"
        SPRINTBIAS_CLI="$1" SPRINTBIAS_RETRIES=1 SPRINTBIAS_RETRY_WAIT=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
            sprintbias_provider_exec -p "x" --output-format stream-json >/dev/null 2>&1 || true
    ' _ "$TMPDIR/stub-claude"
    grep -c x "$TMPDIR/calls"
}
assert_eq "error_during_execution whose text names a budget cap is retried" "2" \
    "$(calls '{"type":"result","subtype":"error_during_execution","is_error":true,"result":"budget cap exceeded after max turns reached"}')"
assert_eq "error_max_budget_usd is not retried" "1" \
    "$(calls '{"type":"result","subtype":"error_max_budget_usd","is_error":true,"result":null,"errors":["Reached maximum budget ($1)"]}')"
assert_eq "error_max_turns is not retried" "1" \
    "$(calls '{"type":"result","subtype":"error_max_turns","is_error":true,"result":"stopped"}')"
assert_eq "a clean result is not retried" "1" \
    "$(calls '{"type":"result","subtype":"success","is_error":false,"result":"done"}')"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
