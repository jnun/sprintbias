#!/usr/bin/env bash
# Test: handoff.py (the context-handoff helpers crew and every counted session use)
# Builds a fake Claude config dir (a session registry plus a transcript) for a
# live stand-in process and a dead one, then checks --contexts, --hook-note and
# --hook-handoff, and that bad input exits 0 with no output. No AI.

set -euo pipefail

PASS=0
FAIL=0
SCRIPTS="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)"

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
sleep 300 &
LIVE=$!
trap 'kill "$LIVE" 2>/dev/null || true; rm -rf "$TMP"' EXIT

PROJECT="$TMP/work/demo-proj"
mkdir -p "$TMP/claude/sessions" "$PROJECT"
SLUG=$(printf '%s' "$PROJECT" | sed 's/[^A-Za-z0-9]/-/g')
mkdir -p "$TMP/claude/projects/$SLUG"

NOW_MS=$(( $(date +%s) * 1000 ))
cat > "$TMP/claude/sessions/$LIVE.json" <<EOJ
{"pid": $LIVE, "sessionId": "sess-live", "cwd": "$PROJECT", "startedAt": $((NOW_MS - 7200000)),
 "kind": "interactive", "name": "fixer", "status": "busy", "statusUpdatedAt": $NOW_MS, "version": "9.9.9"}
EOJ
# A registry file whose process has ended never counts.
cat > "$TMP/claude/sessions/999999.json" <<EOJ
{"pid": 999999, "sessionId": "sess-dead", "cwd": "$PROJECT", "startedAt": $NOW_MS, "name": "ghost", "status": "idle"}
EOJ
TRANSCRIPT="$TMP/claude/projects/$SLUG/sess-live.jsonl"
cat > "$TRANSCRIPT" <<'EOJ'
{"type":"summary"}
{"type":"user","message":{"role":"user","content":"fix the login bug"}}
{"type":"assistant","message":{"model":"claude-opus-5-5","usage":{"input_tokens":1000,"cache_read_input_tokens":40000,"cache_creation_input_tokens":2000,"output_tokens":500}}}
{"type":"last-prompt","lastPrompt":"fix the login bug"}
EOJ

handoff() { python3 "$SCRIPTS/handoff.py" "$@" 2>&1; }

echo "-- contexts (crew's handoff watcher)"
ctx() { local d="$1"; shift; (cd "$d" && CLAUDE_CONFIG_DIR="$TMP/claude" python3 "$SCRIPTS/handoff.py" --contexts "$@" 2>&1); }
assert_contains "the named live session in this folder, every input bucket and output summed" "[$(ctx "$PROJECT" fixer)]" "[main 43500]"
assert_contains "no session by that name prints nothing" "[$(ctx "$PROJECT" nobody)]" "[]"
assert_contains "a session started in another folder prints nothing" "[$(ctx "$TMP" fixer)]" "[]"
assert_contains "a session whose process ended prints nothing" "[$(ctx "$PROJECT" ghost)]" "[]"
printf 'not json' > "$TMP/claude/sessions/12345.json"
assert_contains "a corrupt registry file is skipped" "[$(ctx "$PROJECT" fixer)]" "[main 43500]"
rm -f "$TMP/claude/sessions/12345.json"
assert_contains "a missing config dir prints nothing, exit 0" \
    "[$(cd "$PROJECT" && CLAUDE_CONFIG_DIR="$TMP/none" python3 "$SCRIPTS/handoff.py" --contexts fixer; echo "rc=$?")]" "[rc=0]"
assert_contains "a non-numeric --parent prints nothing, exit 0" "[$(ctx "$PROJECT" fixer --parent x; echo "rc=$?")]" "[rc=0]"

echo "-- contexts by parent (two terminals running one member)"
# Two live sessions named "twin" in one folder, each under its own parent (a
# crew.sh stand-in). The newer one is B; --parent picks each one's own.
(sleep 300 & wait) >/dev/null 2>&1 & PA=$!
(sleep 300 & wait) >/dev/null 2>&1 & PB=$!
trap 'pkill -P "$PA" 2>/dev/null; pkill -P "$PB" 2>/dev/null; kill "$LIVE" "$PA" "$PB" 2>/dev/null; rm -rf "$TMP"' EXIT
for _ in 1 2 3 4 5 6 7 8 9 10; do
    CA=$(pgrep -P "$PA" | head -1 || true); CB=$(pgrep -P "$PB" | head -1 || true)
    [ -n "$CA" ] && [ -n "$CB" ] && break; sleep 0.2
done
twin() {  # twin PID SESSION STARTED TOKENS
    printf '{"pid": %s, "sessionId": "%s", "cwd": "%s", "startedAt": %s, "name": "twin"}\n' "$1" "$2" "$PROJECT" "$3" \
        > "$TMP/claude/sessions/$1.json"
    printf '{"type":"summary"}\n{"type":"assistant","message":{"model":"m","usage":{"input_tokens":%s}}}\n' "$4" \
        > "$TMP/claude/projects/$SLUG/$2.jsonl"
}
twin "$CA" twin-a 1 1111; twin "$CB" twin-b 2 2222
assert_contains "--parent A reads A's session" "[$(ctx "$PROJECT" twin --parent "$PA")]" "[main 1111]"
assert_contains "--parent B reads B's session" "[$(ctx "$PROJECT" twin --parent "$PB")]" "[main 2222]"
assert_contains "no session under the parent prints nothing, never another terminal's" "[$(ctx "$PROJECT" twin --parent "$LIVE")]" "[]"
assert_contains "no --parent: the newest by name" "[$(ctx "$PROJECT" twin)]" "[main 2222]"
rm -f "$TMP/claude/sessions/$CA.json" "$TMP/claude/sessions/$CB.json"
# A registry file older than its pid's process: the session ended and the pid
# went to an unrelated process.
twin "$CA" twin-a 1 1111
touch -t 202001010000 "$TMP/claude/sessions/$CA.json"
assert_contains "a pid reused after the session ended prints nothing" "[$(ctx "$PROJECT" twin)]" "[]"
rm -f "$TMP/claude/sessions/$CA.json"

echo "-- subagent contexts (provider-reality KK-46)"
mkdir -p "$TMP/claude/projects/$SLUG/sess-live/subagents"
printf '{"type":"user","isSidechain":true}\n{"type":"assistant","isSidechain":true,"message":{"model":"m","usage":{"input_tokens":100,"cache_read_input_tokens":14000,"output_tokens":331}}}\n' \
    > "$TMP/claude/projects/$SLUG/sess-live/subagents/agent-abc123.jsonl"
printf '{"agentType":"general-purpose"}\n' > "$TMP/claude/projects/$SLUG/sess-live/subagents/agent-abc123.meta.json"
printf '{"type":"assistant","isSidechain":true,"message":{"usage":{"input_tokens":9}}}\n' \
    > "$TMP/claude/projects/$SLUG/sess-live/subagents/agent-old1.jsonl"
touch -t 202001010000 "$TMP/claude/projects/$SLUG/sess-live/subagents/agent-old1.jsonl"
cs="$(ctx "$PROJECT" fixer)"
assert_contains "contexts lists the session first" "$(head -1 <<<"$cs")" "main 43500"
assert_contains "contexts reads a live subagent's own transcript" "$cs" "abc123 14431"
assert_not_contains "contexts skips a subagent that ended long ago" "$cs" "old1"
assert_not_contains "contexts skips the meta file" "$cs" "meta"
echo "-- hook note (crew's handoff delivery)"
note="$TMP/handoff"
hook() { printf '%s' "$1" | python3 "$SCRIPTS/handoff.py" --hook-note "$note" 2>&1; }
assert_contains "no note file, nothing to say" "[$(hook '{"hook_event_name":"PostToolUse"}')]" "[]"
: > "$note"
assert_contains "an empty note prints nothing" "[$(hook '{"hook_event_name":"PostToolUse"}')]" "[]"
if [ -e "$note.sent" ]; then
    echo "  FAIL: an empty note leaves no .sent marker"; FAIL=$((FAIL + 1))
else
    echo "  PASS: an empty note leaves no .sent marker"; PASS=$((PASS + 1))
fi
echo "Hand off now." > "$note"
assert_contains "a subagent with no note of its own gets nothing" "[$(hook '{"hook_event_name":"PostToolUse","agent_id":"a1"}')]" "[]"
assert_contains "unreadable hook input gets nothing" "[$(hook 'garbage')]" "[]"
out=$(hook '{"hook_event_name":"UserPromptSubmit"}')
assert_contains "the main session gets the note as added context" "$out" '"additionalContext": "Hand off now."'
assert_contains "the note names the event that carried it" "$out" '"hookEventName": "UserPromptSubmit"'
assert_contains "the note is delivered once" "[$(hook '{"hook_event_name":"PostToolUse"}')]" "[]"
# Parallel tool calls fire hooks at the same moment: one of them delivers.
dup=0
for _ in 1 2 3 4 5 6 7 8 9 10; do
    rm -f "$note.sent" "$TMP"/race.*
    rp=""
    for i in 1 2 3 4; do hook '{"hook_event_name":"PostToolUse"}' > "$TMP/race.$i" & rp="$rp $!"; done
    wait $rp
    [ "$(cat "$TMP"/race.* | grep -c additionalContext)" -eq 1 ] || dup=$((dup + 1))
done
assert_contains "four hooks at once deliver the note exactly once (10 rounds)" "bad=$dup" "bad=0"
mkdir -p "$note.sub"; echo "Subagent, hand off." > "$note.sub/a1"
out=$(hook '{"hook_event_name":"PostToolUse","agent_id":"a1","agent_type":"general-purpose"}')
assert_contains "a subagent gets its own note" "$out" '"additionalContext": "Subagent, hand off."'
assert_contains "a subagent's note is delivered once" "[$(hook '{"hook_event_name":"PostToolUse","agent_id":"a1"}')]" "[]"
assert_contains "another subagent gets nothing" "[$(hook '{"hook_event_name":"PostToolUse","agent_id":"a2"}')]" "[]"
echo "x" > "$TMP/escape"
assert_contains "an agent id cannot leave the note folder" "[$(hook '{"hook_event_name":"PostToolUse","agent_id":"../../escape"}')]" "[]"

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
    o="$(printf '%s' "$input" | python3 "$SCRIPTS/handoff.py" --hook-note "$note"; echo "rc=$?")"
    assert_contains "hook-note on '${input}': no output, exit 0" "[$o]" "[rc=0]"
done
o="$(printf '%s' "$ev" | python3 "$SCRIPTS/handoff.py" --hook-handoff "$mark" notanumber x; echo "rc=$?")"
assert_contains "a non-numeric limit: no output, exit 0" "[$o]" "[rc=0]"
assert_contains "an unknown mode names the usage" "$(handoff --list || true)" "Usage: handoff.py"

echo ""
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
