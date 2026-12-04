#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016
# Test: a headless run shows its progress while it runs.
#   1. The Claude profile passes raw stream-json through live: the caller's log
#      holds the first step before the CLI exits, and the stream is not
#      replayed a second time at the end.
#   2. sprintbias_stream_filter speaks plain words for Claude and Grok streams.
#   3. _pulse_read hands over whole new lines only, and rereads a shrunk log.
#   4. work with one task runs it on the live sequential path, even with --jobs.
#   5. work with several tasks in parallel prints, on each pulse, the plain
#      lines each task's log gained, a quiet line for a silent task, and one
#      provider banner for the run.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# A stub CLI: one tool step, a pause, then the result.
STUB="$TMP/stub"
cat > "$STUB" <<'STUB'
#!/usr/bin/env bash
printf '{"type":"system","subtype":"init","model":"stub"}\n'
printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"app/src/CheckoutForm.tsx"}}]}}\n'
[ -n "${STUB_TEXT:-}" ] && printf '{"type":"assistant","message":{"content":[{"type":"text","text":"%s"}]}}\n' "$STUB_TEXT"
sleep "${STUB_PAUSE:-3}"
# STUB_COMPLETE: finish the task with ## Completed and no Proof line, so
# work's landing steps prove it (the task's Done when runs there).
if [ -n "${STUB_COMPLETE:-}" ]; then
  prompt=""; while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
  f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
  [ -n "$f" ] && printf '\n## Completed\n\n**Summary**: did it\n' >> "$f" && r=REVIEW
fi
. "$STUB_LIB" --stub; stub_end ${r:-}
STUB
chmod +x "$STUB"

# ── 1. Live pass-through in the Claude profile ───────────────────────
echo "Claude profile streams stream-json live"
LOG="$TMP/live.json"
(
    # shellcheck source=/dev/null
    source "$ROOT/docs/sprintbias/lib.sh"
    # shellcheck source=/dev/null
    source "$ROOT/docs/sprintbias/cli/claude.sh"
    SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 SPRINTBIAS_RETRIES=0 \
        sprintbias_provider_exec -p "x" --output-format stream-json > "$LOG" 2>/dev/null
) &
pid=$!
sleep 1.5
mid="$(cat "$LOG" 2>/dev/null || true)"
wait "$pid" && rc=0 || rc=$?
check "first step is in the log before the CLI exits" '[[ "$mid" == *"CheckoutForm.tsx"* && "$mid" != *"\"type\":\"result\""* ]]'
check "run exits 0"                                    '[ "$rc" -eq 0 ]'
check "stream is not replayed at the end"              '[ "$(grep -c "\"type\":\"result\"" "$LOG")" -eq 1 ]'
check "stream-json caller still gets the whole stream" '[ "$(grep -c "\"type\":" "$LOG")" -eq 3 ]'

# ── 2. Plain words from Claude and Grok streams ──────────────────────
echo "sprintbias_stream_filter"
plain() { (source "$ROOT/docs/sprintbias/lib.sh"; sprintbias_stream_filter) 2>/dev/null; }
ev() { printf '{"type":"assistant","message":{"content":[%s]}}\n' "$1"; }
out="$(ev '{"type":"tool_use","name":"Edit","input":{"file_path":"app/src/CheckoutForm.tsx"}}' | plain)"
check "Claude edit reads as edited <basename>"   '[ "$out" = "  edited CheckoutForm.tsx" ]'
out="$(ev '{"type":"tool_use","name":"Bash","input":{"command":"cd /r; bash run-all.sh","description":"Run the  full suite"}}' | plain)"
check "described command reads as ran: <words>"  '[ "$out" = "  ran: Run the full suite" ]'
out="$(ev '{"type":"tool_use","name":"Bash","input":{"command":"cd /r; sed -n 1,9p x"}}' | plain)"
check "undescribed command stays in the log"     '[ -z "$out" ]'
out="$(ev '{"type":"tool_use","name":"Read","input":{"file_path":"x"}},{"type":"tool_use","name":"Grep","input":{"pattern":"y"}}' | plain)"
check "reads and searches stay in the log"       '[ -z "$out" ]'
out="$(ev '{"type":"text","text":"Writer is correct.\n\nNow  the reader."}' | plain)"
check "agent words collapse to one line"         '[ "$out" = "  Writer is correct. Now the reader." ]'
out="$(ev '{"type":"tool_use","name":"search_replace","input":{"path":"src/app.py"}},{"type":"tool_use","name":"write","input":{"file_path":"src/new.py"}}' | plain)"
check "Grok edit and write read the same"        '[ "$out" = "$(printf "  edited app.py\n  edited new.py")" ]'
out="$(ev '{"type":"tool_use","name":"bash","input":{"command":"pytest","description":"Run the tests"}}' | plain)"
check "Grok described command reads the same"    '[ "$out" = "  ran: Run the tests" ]'
# Breaker (#691): an event with a field of an odd type once crashed the
# filter, dropped every later line, and printed a traceback on the pulse.
odd="$( { printf '%s\n' '{"type":"assistant","message":"x"}' \
    '{"type":"assistant","message":{"content":[{"type":"text","text":null}]}}' \
    '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":"ls"}]}}' \
    "$(stub_result --drop num_turns --set duration_ms=null --set 'total_cost_usd="0.5"')"
    ev '{"type":"text","text":"after"}'; } | (source "$ROOT/docs/sprintbias/lib.sh"; sprintbias_stream_filter) 2>&1)"
check "odd events skip themselves, later lines still show" '[ "$odd" = "$(printf "  == success: ? turns, 0m 00s, \$0.50\n  after")" ]'
out="$(ev '{"type":"tool_use","name":"Bash","input":{"command":"ls","description":"   "}}' | plain)"
check "a blank description stays in the log"     '[ -z "$out" ]'

# ── 3. Whole new lines only ──────────────────────────────────────────
echo "_pulse_read"
pread() { (eval "$(sed -n '/^_pulse_read() {/,/^}/p' "$ROOT/docs/sprintbias/scripts/work.sh")"
    _pulse_read "$1" "$2" "$TMP/off"); }
P="$TMP/pulse.json"
printf 'one\ntwo\nthr' > "$P"
out="$(pread "$P" 0)"; off="$(cat "$TMP/off")"
check "reads whole lines, holds the half line"   '[ "$out" = "$(printf "one\ntwo")" ] && [ "$off" -eq 8 ]'
printf 'ee\n' >> "$P"
out="$(pread "$P" "$off")"
check "the half line comes whole next time"      '[ "$out" = "three" ]'
printf 'new\n' > "$P"
out="$(pread "$P" 12)"
check "a shrunk log is read from the start"      '[ "$out" = "new" ]'
out="$(pread "$TMP/nope.json" 0)"
check "a missing log reads as nothing"           '[ -z "$out" ]'
# Breaker (#691): a byte cut under a C locale split an em dash mid-character.
pcut() { (_pulse_py=1; eval "$(sed -n '/^_pulse_cut() {/,/^}/p' "$ROOT/docs/sprintbias/scripts/work.sh")"; LC_ALL=C _pulse_cut); }
out="$(printf '%s\n' "    #9 $(printf '—%.0s' $(seq 1 120))" | pcut)"
check "a cut counts characters in a C locale"    'printf "%s" "$out" | python3 -c "import sys; l = sys.stdin.buffer.read().decode(); sys.exit(len(l) != 100 or not l.endswith(\"...\"))"'

# ── 4 & 5. work on a temp board ──────────────────────────────────────
B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp"
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE
export NO_COLOR=1
task() {  # task ID [TEST] → a READY task in next/; TEST (a board script) is its Tests line
    printf '# Task %s: Thing %s\n\n**Tests**: %s\n\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] `%s`\n\n## Questions\n\n**Status: READY**\n' \
        "$1" "$1" "${2:-none}" "${2:+bash $2}" > "$B/docs/tasks/next/$1-thing-$1.md"
    sed -i.b 's/^- \[ \] ``$/- [ ] `true`/' "$B/docs/tasks/next/$1-thing-$1.md" && rm -f "$B/docs/tasks/next/$1-thing-$1.md.b"
}
work() {
    (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" STUB_PAUSE="${STUB_PAUSE:-1}" \
        SPRINTBIAS_ATTEMPT_TIMEOUT=0 BREAK=off \
        bash docs/sprintbias/scripts/work.sh "$@" </dev/null 2>&1 || true)
}

echo "One task runs live, even with --jobs"
task 101
out="$(work --jobs 4 --no-break)"
check "one task takes the sequential path"     '[[ "$out" == *"Task 1/1: 101-thing-101.md"* && "$out" != *"Running up to"* ]]'
check "its step shows in plain words"          '[[ "$out" == *"  edited CheckoutForm.tsx"* ]]'

echo "Parallel tasks print their new lines on a pulse"
rm -f "$B"/docs/tasks/*/1*.md
task 201; task 202
LONG="$(printf 'Long words %.0s' $(seq 1 20))"
# 12 s of silence per session leaves the 5 s quiet mark room under load (the
# poll wakes every 3 s).
out="$(STUB_PAUSE=12 STUB_TEXT="$LONG" SPRINTBIAS_PROGRESS_SECS=1 work --jobs 2 --no-break)"
check "parallel path runs both"                '[[ "$out" == *"Running up to 2 task(s)"* ]]'
check "a pulse has a run-time header"          '[ -n "$(grep -A1 "^  · 0m0[0-9]s$" <<< "$out" | grep "^    #20")" ]'
# The stub never writes ## Completed, so work resumes each task once: two
# sessions, two edits, each printed once by the pulse after it lands.
check "each session's edit shows once, in plain words" \
    '[ "$(grep -c "^    #201 edited CheckoutForm.tsx$" <<< "$out")" -eq 2 ] && [ "$(grep -c "^    #202 edited CheckoutForm.tsx$" <<< "$out")" -eq 2 ]'
check "a quiet task reads as working"          '[[ "$out" =~ "#201 working (quiet "[0-9]+"s)" ]]'
check "every pulse line fits 100 columns"      '! grep "^    #20" <<< "$out" | awk "length > 100 { bad=1 } END { exit !bad }"'
check "a long line is cut with ..."            '[[ "$out" == *"#201 Long words"*"..."* ]]'
check "no raw command or step guess shows"     '[[ "$out" != *"· #20"* && "$out" != *"starting..."* ]]'
check "one provider banner, above the run"     '[ "$(grep -c "▸ Provider:" <<< "$out")" -eq 1 ] && [[ "${out%%Running up to*}" == *"▸ Provider:"* ]]'
echo "A landing task says so once"
rm -f "$B"/docs/tasks/*/2*.md
# The landing proof runs a 4 s test, so a 1 s pulse lands inside it.
mkdir -p "$B/docs/tests"; printf '#!/usr/bin/env bash\nsleep 4\n' > "$B/docs/tests/test-slow.sh"
task 401 docs/tests/test-slow.sh; task 402 docs/tests/test-slow.sh
out="$(STUB_PAUSE=1 STUB_COMPLETE=1 SPRINTBIAS_PROGRESS_SECS=1 work --jobs 2 --no-break)"
check "landing steps show as #ID landing"      '[ "$(grep -c "^    #401 landing$" <<< "$out")" -eq 1 ]'
check "the line shows once while it lands"     '[ "$(grep -c "^    #402 landing$" <<< "$out")" -eq 1 ]'
check "landing ran the 4 s test"               '[ "$(grep -c "^\*\*Proof\*\*: .*test-slow.sh · pass" "$B"/docs/tasks/review/40[12]-*.md | awk -F: "{ n += \$NF } END { print n }")" -eq 2 ]'
check "both tasks land"                        '[ -f "$B/docs/tasks/review/401-thing-401.md" ] || [ -f "$B/docs/tasks/done/401-thing-401.md" ]'
out="$(rm -f "$B"/docs/tasks/*/4*.md; task 301; task 302; STUB_PAUSE=3 SPRINTBIAS_PROGRESS_SECS=0 work --jobs 2 --no-break)"
check "SPRINTBIAS_PROGRESS_SECS=0 turns lines off" '[[ "$out" != *"· #30"* ]]'

# ══════════════════════════════════════════════════════════════════════
# Test: the progress heartbeat never outlives its run.
#   1. Under an outer ticker, a skipped start/stop pair leaves the line owned,
#      so a retry's start starts no second ticker.
#   2. An inner skipped pair leaves the outer ticker running; the outer stop ends it.
#   3. A run stopped by sprintbias_run_bounded's watchdog (never reaching stop) takes
#      its ticker with it: no orphan prints dots over the next prompt.
#   4. 25 captures in a row, out=$(start; CMD; stop), each end within 1 s of CMD.
#   5. A capture whose start is not redirected and whose ticker is killed
#      mid-sleep (left past its stop) still ends within 1 s of CMD.
# The ticker needs a terminal, so the checks run under script(1); skips without one.
# ══════════════════════════════════════════════════════════════════════
echo "=== heartbeat ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set +e -uo pipefail
# ROOT comes from the top of the file.

if [ "${1:-}" != "--inner" ]; then
    command -v script >/dev/null 2>&1 || { echo "  SKIP: no script(1)"; echo "Results: 0 passed, 0 failed"; exit 0; }
    cmd="bash '$0' --inner"
    source "$ROOT/docs/tests/lib-pty.sh"
    out="$(pty_run "$cmd" 2>&1)"; rm -f "$PTY_TIMEOUTS"
    printf '%s\n' "$out" | tr -d '\r' | grep -E 'PASS|FAIL|SKIP|Results'
    printf '%s\n' "$out" | grep -q 'Results: [0-9]* passed, 0 failed'
    exit $?
fi

PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
alive() { kill -0 "$1" 2>/dev/null; }

{ true >/dev/tty; } 2>/dev/null || { echo "  SKIP: no terminal"; echo "Results: 0 passed, 0 failed"; exit 0; }
# shellcheck source=/dev/null
source "$ROOT/docs/sprintbias/lib.sh"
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
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
