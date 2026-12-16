#!/usr/bin/env bash
# Test: a headless AI pass that stops at its turn limit continues and finishes
# (task 737). Guards lib.sh _sprintbias_continue and the profiles' stop report
# (SPRINTBIAS_EXEC_STOP, SPRINTBIAS_EXEC_SESSION):
#   - Claude resumes the same session; Grok starts a fresh pass told its
#     earlier edits stand, carrying the original prompt.
#   - At most two continuations, then one ⚠ line naming the work left.
#   - A spent budget, a pass that finishes, a transient crash (the profile's
#     own retry), emit mode, and a pass with no --max-turns stay as they were.
#   - The journal names a continuation step `continue`: no rerun, no extra
#     session, its seconds in AI time.
#   - Every command that sets a turn limit reaches the AI through sprintbias_run.
# Fake CLIs on PATH, built on the shared stub (lib-work-stub.sh); no network.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$SB_SRC/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
assert_eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1"; printf '    expected: %q\n    actual:   %q\n' "$2" "$3"; fi; }
assert_has() { if printf '%s' "$3" | grep -qF -- "$2"; then ok "$1"; else bad "$1"; printf '    missing: %s\n    in: %s\n' "$2" "$3"; fi; }
assert_not() { if printf '%s' "$3" | grep -qF -- "$2"; then bad "$1"; printf '    unexpected: %s\n' "$2"; else ok "$1"; fi; }

echo "=== test-turn-limit.sh ==="

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/proj/docs/tmp"
. "$ROOT/docs/tests/lib-work-stub.sh" --stub

# The fake CLI plays $STUB_SEQ, one word per call: turns | budget | ok | crash.
# It logs "<call> resume=<id|-> <first prompt line> | sys=<system prompt|->" to $CALLS.
cat > "$T/bin/fake" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB" --stub
me="${0##*/}" prompt="" resume=- fmt="" sys=-
while [ $# -gt 0 ]; do
    case "$1" in
        -p) prompt="$2"; shift 2 ;;
        --resume) resume="$2"; shift 2 ;;
        --output-format) fmt="$2"; shift 2 ;;
        --append-system-prompt) sys="$2"; shift 2 ;;
        *) shift ;;
    esac
done
n=$(( $(cat "$CNT" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$CNT"
echo "$n resume=$resume $(printf '%s\n' "$prompt" | head -1) | sys=$sys" >> "$CALLS"
printf '%s\n' "$prompt" >> "$CALLS.prompts"
step="$(printf '%s\n' $STUB_SEQ | sed -n "${n}p")"; step="${step:-ok}"
[ -z "${STUB_SLEEP:-}" ] || sleep "$STUB_SLEEP"
if [ "$me" = grok ]; then
    case "$step" in
        turns) printf '{"text":"half","stopReason":"cancelled","num_turns":5}\n' ;;
        *)     printf '{"text":"```json\\n{\\"verdict\\": \\"DONE\\"}\\n```","stopReason":"end_turn","num_turns":2}\n' ;;
    esac
    exit 0
fi
[ "$fmt" = stream-json ] && printf '{"type":"system","subtype":"init","session_id":"S1"}\n'
case "$step" in
    turns)  stub_result --error error_max_turns --set session_id='"S1"'; exit 1 ;;
    budget) stub_result --error error_max_budget_usd --set session_id='"S1"'; exit 1 ;;
    crash)  echo "API Error: 500 overloaded" >&2; exit 1 ;;
    *)      stub_result --set session_id='"S1"' DONE "finished" ;;
esac
EOF
chmod +x "$T/bin/fake"
ln -s fake "$T/bin/claude"
ln -s fake "$T/bin/grok"

# The runner is named for a real command, so its lines name it.
printf 'set -euo pipefail\n. %q/lib.sh\nsprintbias_run "$@"\n' "$SB" > "$T/plan-start.sh"

# run CLI SEQ [ARGS...] -> one sprintbias_run in a fresh shell; sets OUT (stdout),
# ERR (stderr), RC, CALLN (calls made), CALL2 (the second call's log line).
run() {
    local cli="$1" seq="$2"
    shift 2
    rm -f "$T/cnt" "$T/calls" "$T/calls.prompts" "$T/proj/docs/tmp/journal"
    RC=0
    (cd "$T/proj" && PATH="$T/bin:$PATH" CNT="$T/cnt" CALLS="$T/calls" STUB_SEQ="$seq" \
        SPRINTBIAS_CLI="$cli" SPRINTBIAS_MODE="${MODE:-exec}" SPRINTBIAS_RETRY_WAIT=0 \
        SPRINTBIAS_ATTEMPT_TIMEOUT=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_RUN_JOURNAL="$T/proj/docs/tmp/journal" \
        SPRINTBIAS_SESSION_TASK=42-the-task.md bash "$T/plan-start.sh" "$@" > "$T/out" 2> "$T/err") || RC=$?
    OUT="$(cat "$T/out")"; ERR="$(cat "$T/err")"
    CALLN="$(cat "$T/cnt" 2>/dev/null || echo 0)"
    CALL2="$(sed -n 2p "$T/calls" 2>/dev/null || true)"
}
# outcome -> the profile's reading of $T/out (the caller's log).
outcome() {
    (cd "$T/proj" && SPRINTBIAS_CLI="$1" bash -c '. "$0/lib.sh"; sprintbias_interpret_run "$1"; echo "$SPRINTBIAS_RUN_OUTCOME"' "$SB" "$T/out")
}
steps() { sed -n 's/.*"event":"session_started".*"step":"\([^"]*\)".*/[\1]/p' "$T/proj/docs/tmp/journal" 2>/dev/null | tr -d '\n'; }

A=(-p "Gate the task." --max-turns 5 --output-format json)

echo "Test 1: Claude stops at its turn limit, resumes the same session, finishes"
run claude "turns ok" "${A[@]}"
assert_eq "two calls" 2 "$CALLN"
assert_has "the continuation resumes session S1" "resume=S1 You reached your turn limit" "$CALL2"
assert_eq "exit 0 after the continuation" 0 "$RC"
assert_eq "the log reads finished" finished "$(outcome claude)"
assert_eq "journal: the pass, then a continue step" "[][continue]" "$(steps)"
assert_has "names the work while continuing" "42-the-task.md hit its turn limit; continuing (1/2)" "$ERR"
assert_not "no turn-limit warning once finished" "after 2 continuations" "$ERR"

echo "Test 2: still at the turn limit after two continuations → one line, work left"
run claude "turns turns turns ok" "${A[@]}"
assert_eq "three calls, never a fourth" 3 "$CALLN"
assert_has "the one line names the command and the work" \
    "⚠ plan-start stopped at its turn limit after 2 continuations: 42-the-task.md; the next run picks it up" "$ERR"
assert_eq "one warning line" 1 "$(printf '%s\n' "$ERR" | grep -c 'after 2 continuations')"
[ "$RC" -ne 0 ] && ok "non-zero exit, so the caller leaves the work in place" || bad "non-zero exit"
assert_eq "journal: pass + two continues" "[][continue][continue]" "$(steps)"

echo "Test 3: a spent budget never continues"
run claude "budget ok" "${A[@]}"
assert_eq "one call" 1 "$CALLN"
assert_not "no continuation" "continuing" "$ERR"

echo "Test 4: a pass that finishes in its turns runs once"
run claude "ok" "${A[@]}"
assert_eq "one call" 1 "$CALLN"
assert_eq "journal: one session" "[]" "$(steps)"

echo "Test 5: a transient crash keeps the profile's own retry"
run claude "crash ok" "${A[@]}"
assert_eq "two calls" 2 "$CALLN"
assert_not "the retry is not a continuation" "You reached your turn limit" "$CALL2"
assert_eq "journal: one session" "[]" "$(steps)"
assert_eq "exit 0" 0 "$RC"

echo "Test 6: emit mode starts no pass"
MODE=emit run claude "turns ok" "${A[@]}"
assert_eq "no calls" 0 "$CALLN"
assert_has "prints the prompt" "Gate the task." "$OUT"

echo "Test 7: a pass with no turn limit is never continued"
run claude "turns ok" -p "Work." --output-format json
assert_eq "one call" 1 "$CALLN"

echo "Test 8: Grok (no proven resume) starts a fresh pass told its edits stand"
run grok "turns ok" "${A[@]}"
assert_eq "two calls" 2 "$CALLN"
# fail: the #798 non-zero exit must not leak onto a Grok continuation that finished.
assert_eq "exit 0 after the continuation" 0 "$RC"
assert_has "fresh pass, no resume" "resume=- An earlier pass at this job stopped at its turn limit" "$CALL2"
assert_eq "the fresh pass carries the original prompt" 2 "$(grep -c 'Gate the task' "$T/calls.prompts")"
assert_eq "the log reads finished" finished "$(outcome grok)"
assert_eq "journal: the pass, then a continue step" "[][continue]" "$(steps)"

echo "Test 9: Grok still at the limit after two continuations"
run grok "turns turns turns" "${A[@]}"
assert_eq "three calls" 3 "$CALLN"
assert_has "the one line" "after 2 continuations: 42-the-task.md" "$ERR"
# fail: Grok exits 0 at its turn limit, so callers read unfinished work as a finished pass (#798).
[ "$RC" -ne 0 ] && ok "unfinished work exits non-zero (got $RC)" || bad "unfinished work exits non-zero (got $RC)"

echo "Test 10: the Cost line counts a continuation as part of its pass"
STUB_SLEEP=1 run claude "turns ok" "${A[@]}"
read -r ai n re rp wf wd <<< "$(cd "$T/proj" && bash -c '. "$0/lib.sh"; sprintbias_run_cost "$(date +%s)" "$1"' "$SB" "$T/proj/docs/tmp/journal")"
assert_eq "one session" 1 "$n"
assert_eq "no rerun" 0 "$re"
[ "$ai" -ge 2 ] && ok "both passes' seconds in AI time ($ai s)" || bad "AI time counts the continuation (got $ai)"

echo "Test 11: every command that sets a turn limit runs through sprintbias_run"
for f in scripts/gate-lib.sh scripts/plan-think.sh scripts/chat-folder.sh scripts/chat-bugs.sh lib.sh; do
    grep -q -- '--max-turns' "$SB/$f" && ok "$f sets a turn limit" || bad "$f sets a turn limit"
done
direct="$(grep -l 'sprintbias_provider_exec ' "$SB"/scripts/*.sh 2>/dev/null || true)"
assert_eq "no script calls the provider directly" "" "$direct"

echo "Test 12: a fresh Claude pass with a system prompt keeps its opening message (#799)"
# Guards the no-TTY fallback of sprintbias_run_interactive: --append-system-prompt
# and -p <message> land on one call, and a continuation still resumes.
run claude "ok" -p "Open the chat." --append-system-prompt "Be the guide." --output-format json
assert_eq "one call" 1 "$CALLN"
assert_has "the call carries -p and --append-system-prompt" \
    "1 resume=- Open the chat. | sys=Be the guide." "$(cat "$T/calls")"
run claude "turns ok" -p "Open the chat." --append-system-prompt "Be the guide." --max-turns 5 --output-format json
assert_has "the continuation still resumes session S1" "resume=S1 You reached your turn limit" "$CALL2"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ]
