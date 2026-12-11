#!/usr/bin/env bash
# Test: the half-context handoff note's off switches and fallbacks (split
# from test-session-handoff.sh so each runs under a minute).
#   3. CREW_HANDOFF_TOKENS=0, Grok Build, emit mode and a missing python3
#      start the session with no hook and no error. Unset (or junk), the mark
#      is half the window of the session's model; a number wins.
#
# The stub claude writes a transcript in the shape Claude Code writes (the
# shape test-crew.sh 6g uses), then plays the --settings hook the way Claude
# Code fires it: a PostToolUse event carrying transcript_path.
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-session-handoff.sh"
# Each work run is one session: the stub lands its task (STUB_LAND).
export STUB_LAND=1

echo "=== test-session-handoff-off.sh ==="

# ── 3. Off and fallbacks ──────────────────────────────────────────────
echo "CREW_HANDOFF_TOKENS=0 sends no note"
reset; task 61 next
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=0 -- work 61 --no-break
has "off: the session starts with no hook" "$(logs 61)" "no hook"

echo "The mark comes from config"
reset; task 62 next
printf 'CREW_HANDOFF_TOKENS=4000\n' > "$B/docs/sprintbias.local.conf"
sb STUB_TOKENS=5000 -- work 62 --no-break
has "config: the note names the configured mark" "$(logs 62)" "past the handoff mark of 4000"
rm -f "$B/docs/sprintbias.local.conf"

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
    printf 'CREW_HANDOFF_TOKENS=%s\n' "$v" > "$B/docs/sprintbias.local.conf"
    got="$(cd "$B" && /bin/bash -c 'source docs/sprintbias/lib.sh; sprintbias_handoff_mark sonnet' 2>&1)"
    if [ "$got" = "100000${tab}half the 200000-token context window of sonnet" ]; then ok "config.local junk [$v] follows the window"
    else bad "config.local junk [$v] follows the window ($got)"; fi
done
printf 'CREW_HANDOFF_TOKENS=4000  # small\r\n' > "$B/docs/sprintbias.local.conf"
got="$(cd "$B" && /bin/bash -c 'source docs/sprintbias/lib.sh; sprintbias_handoff_mark opus' 2>&1)"
if [ "$got" = "4000${tab}CREW_HANDOFF_TOKENS" ]; then ok "config.local number (comment, CRLF) wins"; else bad "config.local number wins ($got)"; fi
rm -f "$B/docs/sprintbias.local.conf"
if grep -qx 'CREW_HANDOFF_TOKENS=' "$B/docs/sprintbias/default.conf"; then ok "the shipped config carries the empty default"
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
printf 'CREW_HANDOFF_TOKENS=0   # off for now\r\n' > "$B/docs/sprintbias.local.conf"
sb STUB_TOKENS=150000 -- work 72 --no-break
has "config '0 # off' (CRLF): no hook" "$(logs 72)" "no hook"
printf 'CREW_HANDOFF_TOKENS=4000  # small\n' > "$B/docs/sprintbias.local.conf"
reset; task 73 next
sb STUB_TOKENS=5000 -- work 73 --no-break
has "config '4000 # small': the note names 4000" "$(logs 73)" "past the handoff mark of 4000"
rm -f "$B/docs/sprintbias.local.conf"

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
