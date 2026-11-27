#!/usr/bin/env bash
# Test: every Claude Code session SprintBias starts gets the half-context
# handoff note (DOCUMENTATION.md rule 9), not only crew.
#   1. work, polish, chat and plan think: past CREW_HANDOFF_TOKENS the hook
#      hands the session one note naming where its handoff goes and the
#      command that starts the fresh session; below it, nothing.
#      A work session's note names the split (#593): open Done when items go
#      to a follow-on task; ## Notes stays for a task with nothing finished.
#   2. Once per session; a subagent's event gets nothing; two parallel work
#      sessions each get only their own.
#   3. CREW_HANDOFF_TOKENS=0, Grok Build, emit mode and a missing python3
#      start the session with no hook and no error. Unset (or junk), the mark
#      is half the window of the session's model; a number wins.
#
# The stub claude writes a transcript in the shape Claude Code writes (the
# shape test-crew.sh 6g uses), then plays the --settings hook the way Claude
# Code fires it: a PostToolUse event carrying transcript_path.
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()     { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3')"; fi; }
has_not() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (did not expect '$3')"; else ok "$1"; fi; }

if ! command -v python3 >/dev/null 2>&1; then
    echo "  SKIP: python3 not installed"
    echo ""; echo "Results: 0 passed, 0 failed"; exit 0
fi

# ── Stub claude ──────────────────────────────────────────────────────
# Tokens: STUB_TOKENS_<task id> (the id from "docs/tasks/.../<id>-" in the
# prompt), else STUB_TOKENS. Logs to $STUB_OUT/<id or "run">-<pid>.
BIN="$TMP/bin"; mkdir -p "$BIN"
cat > "$BIN/claude" <<'STUB'
#!/usr/bin/env bash
all="$*"
id="$(printf '%s' "$all" | grep -oE 'docs/tasks/[a-z]+/[0-9]+-' | head -1 | grep -oE '[0-9]+' || true)"
eval "tokens=\${STUB_TOKENS_${id:-x}:-\${STUB_TOKENS:-0}}"
log="$STUB_OUT/${id:-run}-$$"
t="$STUB_OUT/transcript-$$.jsonl"
printf '{"type":"summary"}\n{"type":"assistant","message":{"model":"m","usage":{"input_tokens":%s,"cache_read_input_tokens":0}}}\n' "$tokens" > "$t"
cmd=$(python3 -c 'import json,sys;a=sys.argv[1:];print(json.loads(a[a.index("--settings")+1])["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "$@" 2>/dev/null || true)
{
  echo "started"
  for a in "$@"; do case "$a" in --settings) echo "flag: settings" ;; --handoff) echo "flag: handoff" ;; esac; done
  if [ -z "$cmd" ]; then echo "no hook"; else
    echo "mark: $(python3 -c 'import shlex,sys;print(shlex.split(sys.argv[1])[2])' "$cmd")"
    ev() { printf '{"hook_event_name":"PostToolUse","session_id":"s%s","transcript_path":"%s"%s}' "$$" "$t" "$1"; }
    sleep "${STUB_PAUSE:-0}"
    echo "sub hook: [$(ev ',"agent_id":"a1"' | sh -c "$cmd")]"
    echo "main hook: [$(ev '' | sh -c "$cmd")]"
    echo "again hook: [$(ev '' | sh -c "$cmd")]"
  fi
} > "$log" 2>&1
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0,"result":"VERDICT: PASS"}\n'
STUB
chmod +x "$BIN/claude"

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp" "$B/docs/plans"
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias/config.local"
(cd "$B" && git init -q && echo 'echo hi' > app.sh)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_BREAK SPRINTBIAS_PROVIDER \
    CLAUDECODE CLAUDE_CODE_SESSION_ID CURSOR_TRACE_ID CURSOR_SESSION_ID GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT \
    CREW_HANDOFF_TOKENS
export NO_COLOR=1 STUB_OUT="$TMP/out"
mkdir -p "$STUB_OUT"

task() { # task ID FOLDER
    {
        printf '# Task %s: Thing %s\n\n**Depends on**: none\n**Tests**: none\n\n## Problem\n\nX\n\n' "$1" "$1"
        printf '## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n'
        # A review/ task carries what it changed, so polish has a scope.
        if [ "$2" = review ]; then printf '\n## Completed\n\n### Files changed\n- app.sh\n\n**Proof**: 2026-11-16 · true · pass\n'; fi
    } > "$B/docs/tasks/$2/$1-thing-$1.md"
}
reset() { rm -f "$B"/docs/tasks/*/*.md "$STUB_OUT"/*; }
sb() { # sb ENV... -- COMMAND ARGS: run ./sprint.sh in the board with the stub
    local -a env=()
    while [ "$1" != "--" ]; do env+=("$1"); shift; done; shift
    (cd "$B" && env PATH="$BIN:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_STREAM=0 ${env[@]+"${env[@]}"} \
        bash ./sprint.sh "$@" </dev/null >"$TMP/run.out" 2>&1 || true)
}
logs() { cat "$STUB_OUT"/"$1"-* 2>/dev/null || true; }

# ── 1. Each command: note past the mark, none below ───────────────────
echo "work: past the mark the session gets its note"
reset; task 11 next
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- work 11 --no-break
w="$(logs 11)"
has "work: the session's hook delivers the note" "$w" 'main hook: [{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "SprintBias context handoff'
has "work: the note carries the count and the mark" "$w" "carries 150000 tokens of context, past the handoff mark of 120000 (CREW_HANDOFF_TOKENS)"
has "work: the handoff goes to the task's ## Notes" "$w" "under ## Notes in docs/tasks/doing/11-thing-11.md"
has "work: the note names the resume command" "$w" "the command that starts the fresh session: ./sprint.sh work 11"
has "work: open Done when items split off as a follow-on" "$w" "With ## Done when items still open, split the task"
has "work: the split proves the finished items" "$w" "run ./sprint.sh proof 11"
has "work: the follow-on carries Parent and Depends on" "$w" "give it **Parent**: 11, **Depends on**: 11, this task's **Plan**, the open Done when items word for word"
has "work: the follow-on goes to next/ and the task lands" "$w" "move it to next/, land this task in review/ and end"
has "work: notes-and-resume stays for nothing finished" "$w" "With nothing finished yet, write what is done"
has "work: delivered once" "$w" "again hook: []"
has "work: a subagent's event gets nothing" "$w" "sub hook: []"
has_not "work: --handoff never reaches the CLI" "$w" "flag: handoff"
mark="$(sed -n 's/^mark: //p' <<<"$w" | head -1)"
if [ -n "$mark" ] && [ ! -e "$mark" ]; then ok "work: the launch's sent mark is removed"
else bad "work: the launch's sent mark is removed ($mark)"; fi

echo "work: below the mark, nothing"
reset; task 12 next
sb STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- work 12 --no-break
w="$(logs 12)"
has "work below: the hook is installed" "$w" "main hook: []"
has_not "work below: no note" "$w" "SprintBias context handoff"
mark="$(sed -n 's/^mark: //p' <<<"$w" | head -1)"
if [ -n "$mark" ] && [ ! -e "$mark" ]; then ok "work below: no mark is left"; else bad "work below: no mark is left ($mark)"; fi

echo "polish --code: the note hands off into the task, resumed with polish"
reset; task 21 review
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- polish --code 21
p="$(logs 21)"
has "polish: the session gets the note" "$p" '"additionalContext": "SprintBias context handoff'
has "polish: the handoff goes to the task's ## Notes" "$p" "under ## Notes in docs/tasks/review/21-thing-21.md"
has_not "polish: no split (polish finishes a landed task)" "$p" "split the task"
has "polish: the note names the resume command" "$p" "./sprint.sh polish --code 21"
has "polish: delivered once" "$p" "again hook: []"
reset; task 22 review
sb STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- polish --code 22
has_not "polish below: no note" "$(logs 22)" "SprintBias context handoff"

echo "chat: the note writes the Context from chat note, resumed with chat"
reset; task 31 backlog
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- chat 31
c="$(logs 31)"
has "chat: the session gets the note" "$c" '"additionalContext": "SprintBias context handoff'
has "chat: the handoff is the Context from chat note" "$c" "Context from chat (task 31):"
has "chat: it goes in the task's ## Notes" "$c" "under ## Notes in docs/tasks/backlog/31-thing-31.md"
has "chat: the note names the resume command" "$c" "to run ./sprint.sh chat 31 in a fresh window"
has "chat: delivered once" "$c" "again hook: []"
reset; task 32 backlog
sb STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- chat 32
has_not "chat below: no note" "$(logs 32)" "SprintBias context handoff"

echo "plan think: the note hands off into the plan file"
reset; task 41 backlog
printf '# Plan 7: Thing\n\n**Status**: draft\n\n## Goal\n\nX\n\n## Tasks\n\n- [ ] #41 Thing 41\n' > "$B/docs/plans/7-thing.md"
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- plan think 7
t="$(cat "$STUB_OUT"/*-* 2>/dev/null | grep -v '^{' || true)"
has "plan think: the session gets the note" "$t" '"additionalContext": "SprintBias context handoff'
has "plan think: the handoff goes into the plan file" "$t" "into the plan file docs/plans/7-thing.md"
has "plan think: the note names the resume command" "$t" "the command that starts the fresh session: ./sprint.sh plan think 7"
has "plan think: delivered once" "$t" "again hook: []"
rm -f "$STUB_OUT"/*
sb STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- plan think 7
has_not "plan think below: no note" "$(cat "$STUB_OUT"/* 2>/dev/null)" "SprintBias context handoff"
rm -f "$B"/docs/plans/*.md

# ── 2. Parallel sessions each get only their own ──────────────────────
echo "Two parallel work sessions each count their own"
reset; task 51 next; task 52 next
sb STUB_TOKENS_51=150000 STUB_TOKENS_52=5000 STUB_PAUSE=1 CREW_HANDOFF_TOKENS=120000 -- work --jobs 2 --no-break
a="$(logs 51)"; b="$(logs 52)"
has "parallel: the session past the mark gets its note" "$a" "./sprint.sh work 51"
has "parallel: it is delivered once" "$a" "again hook: []"
has "parallel: the session below the mark has a hook" "$b" "main hook: []"
has_not "parallel: the session below the mark gets no note" "$b" "SprintBias context handoff"
ma="$(sed -n 's/^mark: //p' <<<"$a" | head -1)"
mb="$(sed -n 's/^mark: //p' <<<"$b" | head -1)"
if [ -n "$ma" ] && [ -n "$mb" ] && [ "$ma" != "$mb" ]; then ok "parallel: each session has its own mark"
else bad "parallel: each session has its own mark ($ma vs $mb)"; fi

# ── 3. Off and fallbacks ──────────────────────────────────────────────
echo "CREW_HANDOFF_TOKENS=0 sends no note"
reset; task 61 next
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=0 -- work 61 --no-break
has "off: the session starts with no hook" "$(logs 61)" "no hook"

echo "The mark comes from config"
reset; task 62 next
printf 'CREW_HANDOFF_TOKENS=4000\n' > "$B/docs/sprintbias/config.local"
sb STUB_TOKENS=5000 -- work 62 --no-break
has "config: the note names the configured mark" "$(logs 62)" "past the handoff mark of 4000"
rm -f "$B/docs/sprintbias/config.local"

echo "Grok Build: no hook, no error"
reset; task 63 next
cp "$BIN/claude" "$BIN/grok"
sb STUB_TOKENS=150000 SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build -- work 63 --no-break
g="$(logs 63)"
has "grok: the session starts" "$g" "started"
has_not "grok: no hook settings" "$g" "flag: settings"
has_not "grok: --handoff never reaches the CLI" "$g" "flag: handoff"
has_not "grok: no error from the handoff path" "$(cat "$TMP/run.out")" "unknown option"

echo "Emit mode: the prompt prints with no hook and no --handoff"
reset; task 64 next
sb SPRINTBIAS_MODE=emit -- work 64 --no-break
e="$(cat "$TMP/run.out")"
has "emit: the prompt prints" "$e" "run the following in this session"
has_not "emit: no --handoff text in the prompt" "$e" "--handoff"
has_not "emit: no handoff steps leak into the prompt" "$e" "the command that starts the fresh session: ./sprint.sh work 64"

echo "No python3: the session starts with no hook"
reset; task 65 next
nopy="$TMP/nopy"; mkdir -p "$nopy"
_oldifs="$IFS"; IFS=:
for d in $PATH; do
    for x in "$d"/*; do
        n="${x##*/}"
        case "$n" in python3*|python) continue ;; esac
        [ -x "$x" ] && [ ! -e "$nopy/$n" ] && ln -s "$x" "$nopy/$n" 2>/dev/null
    done
done
IFS="$_oldifs"
(cd "$B" && env PATH="$BIN:$nopy" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
    SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 STUB_TOKENS=150000 STUB_OUT="$STUB_OUT" \
    "$nopy/bash" ./sprint.sh work 65 --no-break </dev/null >"$TMP/run.out" 2>&1 || true)
n="$(logs 65)"
has "no python3: the session starts" "$n" "started"
has_not "no python3: no hook settings" "$n" "flag: settings"

# ── 3b. The mark follows the model's window when unset ────────────────
echo "Unset: the mark is half the window of the model the session runs"
marks="$(cd "$B" && /bin/bash -c 'source docs/sprintbias/lib.sh
for m in "opus" "claude-opus-5-5" "sonnet[1m]" "claude-sonnet-5-5[1m]" "sonnet" "claude-haiku-5-5" "" "mystery-9"; do
    printf "[%s]=%s\n" "$m" "$(sprintbias_handoff_mark "$m")"
done' 2>&1)"
tab=$'\t'
has "opus (table, 1M): 500000" "$marks" "[opus]=500000${tab}half the 1000000-token context window of opus"
has "claude-opus-5-5 (table, 1M): 500000" "$marks" "[claude-opus-5-5]=500000${tab}"
has "a [1m] suffix: 500000" "$marks" "[sonnet[1m]]=500000${tab}"
has "a full id with [1m]: 500000" "$marks" "[claude-sonnet-5-5[1m]]=500000${tab}"
has "sonnet (200k): 100000" "$marks" "[sonnet]=100000${tab}half the 200000-token context window of sonnet"
has "a 200k full id: 100000" "$marks" "[claude-haiku-5-5]=100000${tab}"
has "empty model: 100000" "$marks" "[]=100000${tab}half the 200000-token context window of the default model"
has "unknown model: 100000" "$marks" "[mystery-9]=100000${tab}"

echo "A number wins, 0 is off, junk reads as unset"
marks="$(cd "$B" && /bin/bash -c 'source docs/sprintbias/lib.sh
for v in 4000 0 abc $'"'"'\r'"'"' "# off later" " "; do
    printf "[%s]=%s\n" "$v" "$(CREW_HANDOFF_TOKENS="$v" sprintbias_handoff_mark opus)"
done' 2>&1)"
has "env number wins over the window" "$marks" "[4000]=4000${tab}CREW_HANDOFF_TOKENS"
has "env 0 is off" "$marks" "[0]=0${tab}CREW_HANDOFF_TOKENS"
has "env junk follows the window" "$marks" "[abc]=500000${tab}half the 1000000"
has "a lone CR follows the window" "$marks" $'[\r]=500000'
has "a bare comment follows the window" "$marks" "[# off later]=500000${tab}"
for v in 'abc' $'abc\r' '  # just a comment'; do
    printf 'CREW_HANDOFF_TOKENS=%s\n' "$v" > "$B/docs/sprintbias/config.local"
    got="$(cd "$B" && /bin/bash -c 'source docs/sprintbias/lib.sh; sprintbias_handoff_mark sonnet' 2>&1)"
    if [ "$got" = "100000${tab}half the 200000-token context window of sonnet" ]; then ok "config.local junk [$v] follows the window"
    else bad "config.local junk [$v] follows the window ($got)"; fi
done
printf 'CREW_HANDOFF_TOKENS=4000  # small\r\n' > "$B/docs/sprintbias/config.local"
got="$(cd "$B" && /bin/bash -c 'source docs/sprintbias/lib.sh; sprintbias_handoff_mark opus' 2>&1)"
if [ "$got" = "4000${tab}CREW_HANDOFF_TOKENS" ]; then ok "config.local number (comment, CRLF) wins"; else bad "config.local number wins ($got)"; fi
rm -f "$B/docs/sprintbias/config.local"
if grep -qx 'CREW_HANDOFF_TOKENS=' "$B/docs/sprintbias/config"; then ok "the shipped config carries the empty default"
else bad "the shipped config carries the empty default"; fi

echo "A work session: the note names the window mark it used"
reset; task 81 next
sb STUB_TOKENS=150000 SPRINTBIAS_MODEL_WORK=sonnet -- work 81 --no-break
has "200k model, unset: the note names 100000 and the window" "$(logs 81)" "past the handoff mark of 100000 (half the 200000-token context window of sonnet)"
reset; task 82 next
sb STUB_TOKENS=150000 -- work 82 --no-break
w="$(logs 82)"
has "opus default (1M), 150000: the hook is installed" "$w" "main hook: []"
has_not "opus default (1M), 150000: no note below 500000" "$w" "SprintBias context handoff"
reset; task 83 next
sb STUB_TOKENS=600000 -- work 83 --no-break
has "opus default (1M), 600000: the note names 500000 and the window" "$(logs 83)" "past the handoff mark of 500000 (half the 1000000-token context window of opus)"
reset; task 84 next
sb STUB_TOKENS=600000 SPRINTBIAS_MODEL_WORK=sonnet CREW_HANDOFF_TOKENS=550000 -- work 84 --no-break
has "a set number: the note names it and CREW_HANDOFF_TOKENS" "$(logs 84)" "past the handoff mark of 550000 (CREW_HANDOFF_TOKENS)"

# ── 4. Breaker: forms people write, malformed events, neighbors ────────
echo "Per-run SPRINTBIAS_CLI=grok under a pinned PROVIDER=claude-code: no hook reaches grok"
reset; task 71 next
sb STUB_TOKENS=150000 SPRINTBIAS_CLI=grok -- work 71 --no-break
g="$(logs 71)"
has "cli grok, tier claude-code: the session starts" "$g" "started"
has_not "cli grok, tier claude-code: no --settings handed to grok" "$g" "flag: settings"

echo "Config written with an inline comment: 0 # off stays off"
reset; task 72 next
printf 'CREW_HANDOFF_TOKENS=0   # off for now\r\n' > "$B/docs/sprintbias/config.local"
sb STUB_TOKENS=150000 -- work 72 --no-break
has "config '0 # off' (CRLF): no hook" "$(logs 72)" "no hook"
printf 'CREW_HANDOFF_TOKENS=4000  # small\n' > "$B/docs/sprintbias/config.local"
reset; task 73 next
sb STUB_TOKENS=5000 -- work 73 --no-break
has "config '4000 # small': the note names 4000" "$(logs 73)" "past the handoff mark of 4000"
rm -f "$B/docs/sprintbias/config.local"

echo "The hook never fails or prints on a malformed event"
(
    cd "$B" && source docs/sprintbias/lib.sh
    SPRINTBIAS_LAST_MODE=exec CREW_HANDOFF_TOKENS=10 _sprintbias_handoff_prep -p "hi"
    cmd="$(python3 -c 'import json,sys;print(json.loads(sys.argv[1])["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "${_SB_HANDOFF_ARGS[1]}")"
    for ev in '' 'not json' '[]' '{}' '{"transcript_path":"/nope/x.jsonl"}' '{"transcript_path":7}'; do
        out="$(printf '%s' "$ev" | sh -c "$cmd" 2>&1)"; rc=$?
        echo "event [$ev] rc=$rc out=[$out]"
    done
    [ -e "$_SB_HANDOFF_MARK" ] && echo "mark left" || echo "no mark"
) > "$TMP/mal.out" 2>&1 || true
m="$(cat "$TMP/mal.out")"
has_not "malformed events: every hook exits 0" "$m" "rc=1"
has_not "malformed events: nothing printed" "$m" "out=[{"
has_not "malformed events: no Traceback" "$m" "Traceback"
has "malformed events: no mark created" "$m" "no mark"

echo "Paths with spaces and quotes reach the note intact"
(
    export TMPDIR="$TMP/tmp dir"; mkdir -p "$TMPDIR"
    cd "$B" && source docs/sprintbias/lib.sh
    steps="$(sprintbias_handoff_steps task "docs/tasks/doing/9-it's a \"thing\" \$HOME.md" "./sprint.sh work 9")"
    SPRINTBIAS_LAST_MODE=exec CREW_HANDOFF_TOKENS=10 _sprintbias_handoff_prep -p "hi" --handoff "$steps"
    cmd="$(python3 -c 'import json,sys;print(json.loads(sys.argv[1])["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "${_SB_HANDOFF_ARGS[1]}")"
    t="$TMPDIR/t.jsonl"
    printf '{"type":"assistant","message":{"usage":{"input_tokens":50}}}\n' > "$t"
    printf '{"hook_event_name":"PostToolUse","transcript_path":"%s"}' "$t" | sh -c "$cmd"
    echo; printf '{"hook_event_name":"PostToolUse","transcript_path":"%s"}' "$t" | sh -c "$cmd"; echo "[again]"
    rm -f "$_SB_HANDOFF_MARK"
) > "$TMP/q.out" 2>&1 || true
q="$(cat "$TMP/q.out")"
has "quotes: the path arrives verbatim" "$q" "docs/tasks/doing/9-it's a \\\"thing\\\" \$HOME.md"
has "quotes: TMPDIR with a space still delivers once" "$q" "[again]"
if [ "$(grep -c 'SprintBias context handoff' <<<"$q")" = 1 ]; then ok "quotes: one note"; else bad "quotes: one note ($q)"; fi

echo "A caller's own --settings (crew) keeps its hook and --handoff is dropped"
(
    cd "$B" && source docs/sprintbias/lib.sh
    SPRINTBIAS_LAST_MODE=exec CREW_HANDOFF_TOKENS=10 _sprintbias_handoff_prep --settings '{"own":1}' --handoff "X" -p "hi"
    printf '[%s] ' "${_SB_HANDOFF_ARGS[@]}"; echo "mark=[$_SB_HANDOFF_MARK]"
) > "$TMP/own.out" 2>&1 || true
has "own --settings: args pass through unchanged" "$(cat "$TMP/own.out")" '[--settings] [{"own":1}] [-p] [hi] mark=[]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
