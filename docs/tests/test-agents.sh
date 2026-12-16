#!/usr/bin/env bash
# Test: handoff.py (the context-handoff hook every counted session uses, crew included)
# Writes a stand-in transcript, then checks --hook-handoff, that bad input exits
# 0 with no output, and that the retired --contexts and --hook-note modes (#787:
# crew's own watcher and subagent notes) are gone. No AI.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SCRIPTS="$SB_SRC/docs/sprintbias/scripts"

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (did not expect '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

echo "=== test-agents.sh (handoff.py) ==="

if ! command -v python3 >/dev/null 2>&1; then
    echo "  SKIP: python3 not found"
    exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
TRANSCRIPT="$TMP/sess-live.jsonl"
cat > "$TRANSCRIPT" <<'EOJ'
{"type":"summary"}
{"type":"user","message":{"role":"user","content":"fix the login bug"}}
{"type":"assistant","message":{"model":"claude-opus-5-5","usage":{"input_tokens":1000,"cache_read_input_tokens":40000,"cache_creation_input_tokens":2000,"output_tokens":500}}}
{"type":"last-prompt","lastPrompt":"fix the login bug"}
EOJ

handoff() { python3 "$SCRIPTS/handoff.py" "$@" 2>&1; }

echo "-- hook handoff (every counted session)"
mark="$TMP/mark"
hh() { printf '%s' "$1" | python3 "$SCRIPTS/handoff.py" --hook-handoff "$mark" "$2" "land or write Notes" 2>&1; }
ev="{\"hook_event_name\":\"PostToolUse\",\"transcript_path\":\"$TRANSCRIPT\"}"
assert_contains "below the mark, nothing" "[$(hh "$ev" 50000)]" "[]"
[ -e "$mark" ] && { echo "  FAIL: below the mark leaves no mark file"; FAIL=$((FAIL + 1)); } \
    || { echo "  PASS: below the mark leaves no mark file"; PASS=$((PASS + 1)); }
assert_contains "a subagent's event gets nothing" "[$(hh "{\"agent_id\":\"a1\",\"transcript_path\":\"$TRANSCRIPT\"}" 1000)]" "[]"
assert_contains "a limit of 0 is off" "[$(hh "$ev" 0)]" "[]"
out=$(hh "$ev" 40000)
assert_contains "past the mark the session gets the note" "$out" '"additionalContext": "SprintBias context handoff'
assert_contains "the note names the count and the mark" "$out" "It carries 43500 tokens of context, past the handoff mark of 40000 (CREW_HANDOFF_TOKENS). Hand off now: land or write Notes"
assert_contains "the mark is written by the hook that delivers" "$(ls "$TMP")" "mark"
assert_contains "the note is delivered once" "[$(hh "$ev" 40000)]" "[]"
rm -f "$mark"
out=$(printf '%s' "$ev" | python3 "$SCRIPTS/handoff.py" --hook-handoff "$mark" 40000 "go" "half the 200000-token context window of sonnet")
assert_contains "the source names where the mark came from" "$out" "(half the 200000-token context window of sonnet)"
rm -f "$mark"
assert_contains "a missing transcript gets nothing" "[$(hh '{"transcript_path":"/nonexistent.jsonl"}' 1)]" "[]"

echo "-- bad input exits 0 with no output"
for input in '' 'garbage' '[1,2]' '{"transcript_path":' 'null'; do
    o="$(printf '%s' "$input" | python3 "$SCRIPTS/handoff.py" --hook-handoff "$mark" 1 x; echo "rc=$?")"
    assert_contains "hook-handoff on '${input}': no output, exit 0" "[$o]" "[rc=0]"
done
o="$(printf '%s' "$ev" | python3 "$SCRIPTS/handoff.py" --hook-handoff "$mark" notanumber x; echo "rc=$?")"
assert_contains "a non-numeric limit: no output, exit 0" "[$o]" "[rc=0]"
assert_contains "an unknown mode names the usage" "$(handoff --list || true)" "Usage: handoff.py"
for gone in --contexts --hook-note; do
    assert_contains "the retired $gone mode names the usage" "$(handoff "$gone" x </dev/null || true)" "Usage: handoff.py --hook-handoff"
done

echo ""
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
