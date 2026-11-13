#!/usr/bin/env bash
# Test: agents.sh / agents.py
# Builds a fake Claude config dir (a session registry plus a transcript) for a
# live stand-in process and a dead one, then checks the listing, the JSON
# facts, and flag handling. No ssh, no AI.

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

echo "=== test-agents.sh ==="

if ! command -v python3 >/dev/null 2>&1; then
    echo "  SKIP: python3 not found"
    exit 0
fi

TMP=$(mktemp -d)
sleep 300 &
LIVE=$!
trap 'kill "$LIVE" 2>/dev/null || true; rm -rf "$TMP"' EXIT

PROJECT="$TMP/work/demo-proj"
mkdir -p "$TMP/claude/sessions" "$PROJECT/docs/crew"
printf '# Crew: fixer\n\n**Role**: Finds and fixes bugs\n**Lead**: no\n' > "$PROJECT/docs/crew/fixer.md"
SLUG=$(printf '%s' "$PROJECT" | sed 's/[^A-Za-z0-9]/-/g')
mkdir -p "$TMP/claude/projects/$SLUG"

NOW_MS=$(( $(date +%s) * 1000 ))
cat > "$TMP/claude/sessions/$LIVE.json" <<EOF
{"pid": $LIVE, "sessionId": "sess-live", "cwd": "$PROJECT", "startedAt": $((NOW_MS - 7200000)),
 "kind": "interactive", "name": "fixer", "status": "busy", "statusUpdatedAt": $NOW_MS, "version": "9.9.9"}
EOF
# A registry file whose process has ended must not be listed.
cat > "$TMP/claude/sessions/999999.json" <<EOF
{"pid": 999999, "sessionId": "sess-dead", "cwd": "$PROJECT", "startedAt": $NOW_MS, "name": "ghost", "status": "idle"}
EOF
cat > "$TMP/claude/projects/$SLUG/sess-live.jsonl" <<'EOF'
{"type":"summary"}
{"type":"user","message":{"role":"user","content":"fix the login bug"}}
{"type":"assistant","isSidechain":true,"message":{"model":"claude-haiku-4-5-20251001","usage":{"input_tokens":5}}}
{"type":"assistant","message":{"model":"claude-opus-5-5","usage":{"input_tokens":1000,"cache_read_input_tokens":40000,"cache_creation_input_tokens":2000,"output_tokens":500}}}
{"type":"last-prompt","lastPrompt":"fix the login bug"}
{"type":"ai-title","aiTitle":"Login bug fix"}
EOF

agents() { CLAUDE_CONFIG_DIR="$TMP/claude" NO_COLOR=1 python3 "$SCRIPTS/agents.py" "$@" 2>&1; }

echo "-- listing"
out=$(agents --local)
assert_contains "lists the live session by name" "$out" "fixer"
assert_contains "shows its state" "$out" "busy"
assert_contains "shows the project folder" "$out" "demo-proj"
assert_contains "shows uptime from the registry" "$out" "up 2h00m"
assert_contains "shows the main thread's model, not a subagent's" "$out" "opus-5-5"
assert_contains "context sums every input bucket and output" "$out" "ctx 44k"
assert_contains "shows the transcript topic" "$out" "Login bug fix"
assert_contains "shows the last prompt" "$out" '"fix the login bug"'
assert_contains "shows the crew role" "$out" "[Finds and fixes bugs]"
assert_not_contains "skips a registry file whose process ended" "$out" "ghost"
assert_contains "summary counts the running sessions" "$out" "1 agent running"

echo "-- json"
json=$(agents --local --json)
facts=$(printf '%s' "$json" | python3 -c '
import json, sys
s = json.load(sys.stdin)[0]
print(s["name"], s["pid"], s["model"], s["context_tokens"], s["project"])')
assert_contains "json carries the facts" "$facts" "fixer $LIVE claude-opus-5-5 43500 demo-proj"

echo "-- context (crew's handoff watcher)"
ctx() { local d="$1"; shift; (cd "$d" && CLAUDE_CONFIG_DIR="$TMP/claude" python3 "$SCRIPTS/agents.py" --context "$@" 2>&1); }
assert_contains "context of the named live session in this folder" "[$(ctx "$PROJECT" fixer)]" "[43500]"
assert_contains "no session by that name prints nothing" "[$(ctx "$PROJECT" nobody)]" "[]"
assert_contains "a session started in another folder prints nothing" "[$(ctx "$TMP" fixer)]" "[]"
assert_contains "a session whose process ended prints nothing" "[$(ctx "$PROJECT" ghost)]" "[]"
printf 'not json' > "$TMP/claude/sessions/12345.json"
assert_contains "a corrupt registry file is skipped" "[$(ctx "$PROJECT" fixer)]" "[43500]"
rm -f "$TMP/claude/sessions/12345.json"
assert_contains "a missing config dir prints nothing, exit 0" \
    "[$(cd "$PROJECT" && CLAUDE_CONFIG_DIR="$TMP/none" python3 "$SCRIPTS/agents.py" --context fixer; echo "rc=$?")]" "[rc=0]"

echo "-- context by parent (two terminals running one member)"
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
assert_contains "--parent A reads A's session" "[$(ctx "$PROJECT" twin --parent "$PA")]" "[1111]"
assert_contains "--parent B reads B's session" "[$(ctx "$PROJECT" twin --parent "$PB")]" "[2222]"
assert_contains "no session under the parent prints nothing, never another terminal's" "[$(ctx "$PROJECT" twin --parent "$LIVE")]" "[]"
assert_contains "no --parent: the newest by name" "[$(ctx "$PROJECT" twin)]" "[2222]"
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
cs="$(cd "$PROJECT" && CLAUDE_CONFIG_DIR="$TMP/claude" python3 "$SCRIPTS/agents.py" --contexts fixer 2>&1)"
assert_contains "contexts lists the session first" "$cs" "main 43500"
assert_contains "contexts reads a live subagent's own transcript" "$cs" "abc123 14431"
assert_not_contains "contexts skips a subagent that ended long ago" "$cs" "old1"
assert_not_contains "contexts skips the meta file" "$cs" "meta"
assert_contains "contexts for no session prints nothing" "[$(cd "$PROJECT" && CLAUDE_CONFIG_DIR="$TMP/claude" python3 "$SCRIPTS/agents.py" --contexts nobody; echo "rc=$?")]" "[rc=0]"

echo "-- hook note (crew's handoff delivery)"
note="$TMP/handoff"
hook() { printf '%s' "$1" | python3 "$SCRIPTS/agents.py" --hook-note "$note" 2>&1; }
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

echo "-- flags"
assert_contains "python rejects an unknown option" "$(agents --bogus || true)" "unknown option --bogus"
wrapped=$(bash "$SCRIPTS/agents.sh" --bogus 2>&1 || true)
assert_contains "wrapper prints usage on an unknown flag" "$wrapped" "Usage: ./sprint.sh agents"
wrapped=$(bash "$SCRIPTS/agents.sh" --host 2>&1 || true)
assert_contains "wrapper wants a value after --host" "$wrapped" "Usage: ./sprint.sh agents"
wrapped_bare=$(/bin/bash "$SCRIPTS/agents.sh" 2>&1 || true)
assert_not_contains "bare agents runs under bash 3.2 (no unbound args)" "$wrapped_bare" "unbound variable"

echo "-- unreachable host"
out=$(agents --host "no-such-host.invalid")
assert_contains "an unreachable host is reported, not fatal" "$out" "unreachable"
assert_contains "local sessions still list beside it" "$out" "fixer"

echo "-- breaker: edges"
# A short transcript whose only reply is its first line still shows its model.
sleep 300 & SHORT=$!
trap 'pkill -P "$PA" 2>/dev/null; pkill -P "$PB" 2>/dev/null; kill "$LIVE" "$PA" "$PB" "$SHORT" 2>/dev/null; rm -rf "$TMP"' EXIT
printf '{"pid": %s, "sessionId": "sess-short", "cwd": "%s", "startedAt": %s, "name": "shorty", "status": "idle"}\n' \
    "$SHORT" "$PROJECT" "$NOW_MS" > "$TMP/claude/sessions/$SHORT.json"
printf '{"type":"assistant","message":{"model":"claude-sonnet-5-5","usage":{"input_tokens":7000}}}\n' \
    > "$TMP/claude/projects/$SLUG/sess-short.jsonl"
out=$(agents --local)
assert_contains "a one-line transcript keeps its only reply" "$out" "sonnet-5-5"
assert_contains "context of a one-line transcript" "[$(ctx "$PROJECT" shorty)]" "[7000]"

# A hand-edited or half-written registry with nulls must not crash the listing.
printf '{"pid": %s, "sessionId": null, "cwd": null, "startedAt": null, "statusUpdatedAt": "x", "name": null}\n' \
    "$SHORT" > "$TMP/claude/sessions/$SHORT.json"
out=$(agents --local)
assert_not_contains "nulls in a registry file do not crash" "$out" "Traceback"
assert_contains "the session with nulls still lists" "$out" "pid $SHORT"
rm -f "$TMP/claude/sessions/$SHORT.json"

# A registry file left by a crash whose pid now belongs to an unrelated process.
printf '{"pid": %s, "sessionId": "sess-gone", "cwd": "%s", "startedAt": 1, "name": "reused", "status": "busy"}\n' \
    "$SHORT" "$PROJECT" > "$TMP/claude/sessions/$SHORT.json"
touch -t 202001010000 "$TMP/claude/sessions/$SHORT.json"
assert_not_contains "a pid reused after the session ended is not listed" "$(agents --local)" "reused"
rm -f "$TMP/claude/sessions/$SHORT.json"

# A prompt carrying terminal escapes prints them inert.
printf '{"type":"summary"}\n{"type":"last-prompt","lastPrompt":"hi\\u001b]2;pwned\\u0007 there\\r"}\n' \
    >> "$TMP/claude/projects/$SLUG/sess-live.jsonl"
out=$(agents --local)
assert_not_contains "control characters in a prompt are not printed raw" "$out" $'\033'
assert_contains "the readable part of the prompt still shows" "$out" "there"

# Remote hosts through a fake ssh: shell-rc noise on stdout, duplicate hosts,
# and a host name that looks like an ssh option.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/ssh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$TMP/ssh.log"
echo "Welcome to dev-box (from .bashrc)"
cat >/dev/null
echo '[{"name":"remote-one","host":"x","pid":42,"tty":"?","where":"","tmux":"","status":"idle","kind":"","status_since":0,"started":0,"cwd":"/srv/app","project":"app","branch":"","cpu":0,"mem_mb":0,"children":0,"version":"","role":"","session_id":"","topic":"","last_prompt":"","model":"","context_tokens":0,"last_write":0}]'
EOF
chmod +x "$TMP/bin/ssh"
: > "$TMP/ssh.log"
out=$(PATH="$TMP/bin:$PATH" agents --host dev-box --host dev-box)
assert_contains "a host whose shell prints a banner still lists" "$out" "remote-one"
assert_contains "a host named twice is asked once" "$(wc -l < "$TMP/ssh.log" | tr -d ' ')" "1"
: > "$TMP/ssh.log"
PATH="$TMP/bin:$PATH" agents --host "-oProxyCommand=touch $TMP/owned" >/dev/null || true
assert_contains "a host is passed after --, never as an ssh option" "$(cat "$TMP/ssh.log")" "-- -oProxyCommand"

# AGENT_HOSTS written the way shell configs usually are: quoted, with a comment.
printf 'AGENT_HOSTS="dev-box build-1"  # my servers\n' > "$TMP/config"
wrap() { PATH="$TMP/bin:$PATH" CLAUDE_CONFIG_DIR="$TMP/claude" NO_COLOR=1 SPRINTBIAS_CONFIG_FILE="$TMP/config" \
    SPRINTBIAS_CONFIG_LOCAL_FILE="$TMP/no-local" bash "$SCRIPTS/agents.sh" "$@" 2>&1; }
: > "$TMP/ssh.log"
wrap >/dev/null || true
hosts_asked=$(sed 's/.* -- \([^ ]*\) python3.*/\1/' "$TMP/ssh.log" | tr '\n' ' ')
assert_contains "quoted AGENT_HOSTS with a comment reaches each host by name" "[$hosts_asked]" "[dev-box build-1 ]"
wrapped=$(wrap --local label || true)
assert_not_contains "label after a flag is still the label command" "$wrapped" "Usage:"

# A server's per-session sshd is sshd-session on OpenSSH 9.8+.
term=$(PYTHONDONTWRITEBYTECODE=1 python3 - "$SCRIPTS" <<'PYEOF' 2>&1
import sys
sys.path.insert(0, sys.argv[1])
import agents
table = {3: (2, 0, 0, "pts/0", "claude", 0), 2: (1, 0, 0, "?", "sshd-session", 0)}
print("[%s]" % agents.terminal_app(3, table))
PYEOF
)
assert_contains "sshd-session counts as an ssh terminal" "$term" "[ssh]"

echo ""
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
