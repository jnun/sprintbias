#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016
# Test: a headless run shows its progress while it runs.
#   1. The Claude profile passes raw stream-json through live: the caller's log
#      holds the first step before the CLI exits, and the stream is not
#      replayed a second time at the end.
#   2. sprintbias_stream_filter speaks plain words for Claude and Grok streams.
#   3. The pulse read hands over whole new lines only, rereads a shrunk log,
#      keeps the last three and cuts each to 100 characters.
#   4. work with one task runs it on the live sequential path, even with --jobs.
#   (The parallel pulse is in test-live-progress-pulse.sh; the heartbeat's own
#   checks are in test-heartbeat.sh.)
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-live-progress.sh"

# ── 1. Live pass-through in the Claude profile ───────────────────────
echo "Claude profile streams stream-json live"
LOG="$TMP/live.json"
# Event order (#987, bug 23): this stub streams its first step, then holds
# until the test has read the log, so the result cannot be in the log yet and
# a pass-through that buffered to the CLI's exit shows nothing by then.
HOLD="$TMP/stub-hold"
cat > "$HOLD" <<HOLDEOF
#!/usr/bin/env bash
printf '{"type":"system","subtype":"init","model":"stub"}\n'
printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"app/src/CheckoutForm.tsx"}}]}}\n'
. "\$STUB_LIB" --stub
wait_for 120 test -f "$TMP/release" || true
stub_end
HOLDEOF
chmod +x "$HOLD"
(
    # shellcheck source=/dev/null
    source "$SB_SRC/docs/sprintbias/lib.sh"
    # shellcheck source=/dev/null
    source "$SB_SRC/docs/sprintbias/cli/claude.sh"
    SPRINTBIAS_CLI="$HOLD" SPRINTBIAS_ATTEMPT_TIMEOUT=0 SPRINTBIAS_RETRIES=0 \
        sprintbias_provider_exec -p "x" --output-format stream-json > "$LOG" 2>/dev/null
) &
pid=$!
wait_for 60 grep -qF CheckoutForm.tsx "$LOG" || true
mid="$(cat "$LOG" 2>/dev/null || true)"
: > "$TMP/release"
wait "$pid" && rc=0 || rc=$?
check "first step is in the log before the CLI exits" '[[ "$mid" == *"CheckoutForm.tsx"* && "$mid" != *"\"type\":\"result\""* ]]'
check "run exits 0"                                    '[ "$rc" -eq 0 ]'
check "stream is not replayed at the end"              '[ "$(grep -c "\"type\":\"result\"" "$LOG")" -eq 1 ]'
check "stream-json caller still gets the whole stream" '[ "$(grep -c "\"type\":" "$LOG")" -eq 3 ]'

# ── 2. Plain words from Claude and Grok streams ──────────────────────
echo "sprintbias_stream_filter"
plain() { (source "$SB_SRC/docs/sprintbias/lib.sh"; sprintbias_stream_filter) 2>/dev/null; }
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
    ev '{"type":"text","text":"after"}'; } | (source "$SB_SRC/docs/sprintbias/lib.sh"; sprintbias_stream_filter) 2>&1)"
check "odd events skip themselves, later lines still show" '[ "$odd" = "$(printf "  == success: ? turns, 0m 00s, \$0.50\n  after")" ]'
out="$(ev '{"type":"tool_use","name":"Bash","input":{"command":"ls","description":"   "}}' | plain)"
check "a blank description stays in the log"     '[ -z "$out" ]'

# ── 3. Whole new lines only ──────────────────────────────────────────
echo "pulse read (sprintbias_stream_filter LOG OFFSET PREFIX)"
# pread LOG OFFSET [PREFIX] -> the lines after the offset line; the offset to $TMP/off.
pread() { local o; o="$( (source "$SB_SRC/docs/sprintbias/lib.sh"; sprintbias_stream_filter "$1" "$2" "${3:-}") 2>/dev/null)"
    printf '%s' "${o%%$'\n'*}" > "$TMP/off"; [ "$o" = "${o#*$'\n'}" ] || printf '%s' "${o#*$'\n'}"; }
P="$TMP/pulse.json"
printf 'one\ntwo\nthr' > "$P"
out="$(pread "$P" 0)"; off="$(cat "$TMP/off")"
check "reads whole lines, holds the half line"   '[ "$out" = "$(printf "! one\n! two")" ] && [ "$off" -eq 8 ]'
printf 'ee\n' >> "$P"
out="$(pread "$P" "$off")"
check "the half line comes whole next time"      '[ "$out" = "! three" ]'
printf 'new\n' > "$P"
out="$(pread "$P" 12)"
check "a shrunk log is read from the start"      '[ "$out" = "! new" ]'
out="$(pread "$TMP/nope.json" 0)"
check "a missing log reads as nothing"           '[ -z "$out" ] && [ "$(cat "$TMP/off")" = 0 ]'
printf '%s\n' a b c d > "$P"
out="$(pread "$P" 0 "    #9 ")"
check "the last three lines, each after PREFIX"  '[ "$out" = "$(printf "    #9 ! b\n    #9 ! c\n    #9 ! d")" ]'
# Breaker (#691): a byte cut under a C locale split an em dash mid-character.
printf '%s\n' "$(printf '—%.0s' $(seq 1 120))" > "$P"
out="$(LC_ALL=C pread "$P" 0 "    #9 ")"
check "a cut counts characters in a C locale"    'printf "%s" "$out" | python3 -c "import sys; l = sys.stdin.buffer.read().decode(); sys.exit(len(l) != 100 or not l.endswith(\"...\"))"'

# ── 4. work on a temp board ──────────────────────────────────────────
echo "One task runs live, even with --jobs"
task 101
out="$(work --jobs 4 --no-break)"
check "one task takes the sequential path"     '[[ "$out" == *"Task 1/1: 101-thing-101.md"* && "$out" != *"Running up to"* ]]'
check "its step shows in plain words"          '[[ "$out" == *"  edited CheckoutForm.tsx"* ]]'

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
check "Landing steps done shows own time and labelled run clock" \
    '[ "$(grep -cE "^▸ Landing steps done: 40[12]-thing-40[12]\.md \([0-9]+s, [0-9]+s AI · at \+[0-9]+s\)$" <<< "$out")" -eq 2 ]'

# #844: a task relaunched in the run (stalled, resumed) reports its last
# attempt: own time from its last launch, AI time from sessions since its
# last task_started; a batch member counts the shared session (its lead's).
echo "A task's time is its last attempt's"
tt() { (eval "$(sed -n '/^_task_time() {/,/^}/p' "$SB_SRC/docs/sprintbias/scripts/work.sh")"
    source "$SB_SRC/docs/sprintbias/lib.sh" >/dev/null 2>&1
    RUN_JOURNAL="${RUN_JOURNAL-$TMP/j.jsonl}"; _SB_JOURNAL="${RUN_JOURNAL:--}"; TASK_FILES=(x/5-a.md x/6-b.md)
    SECONDS=1000; TOTAL_START=-18620; STARTS=(700 700); _task_time "$@"); }
ev2() { printf '{"ts":"2026-01-01T00:00:00Z","event":"%s","task":"%s"%s}\n' "$1" "$2" "${3:+,\"seconds\":\"$3\"}"; }
{ ev2 task_started 5-a.md; ev2 session_ended 5-a.md 3000; ev2 session_ended 6-b.md 50
  ev2 task_started 5-a.md; ev2 task_started 6-b.md; ev2 session_ended 5-a.md 200
  ev2 session_ended 5-a.md 40; ev2 session_ended 6-b.md 60; ev2 session_ended 55-a.md 900; } > "$TMP/j.jsonl"
check "a relaunched task shows its last attempt"  '[ "$(tt 0)" = "5m, 4m AI · at +5h 27m" ]'
check "a batch member counts the shared session"  '[ "$(tt 1 5-a.md)" = "5m, 5m AI · at +5h 27m" ]'
check "no journal: own time and run clock only"   '[ "$(RUN_JOURNAL= tt 0)" = "5m · at +5h 27m" ]'
out="$(rm -f "$B"/docs/tasks/*/4*.md; task 301; task 302; STUB_PAUSE=3 SPRINTBIAS_PROGRESS_SECS=0 work --jobs 2 --no-break)"
check "SPRINTBIAS_PROGRESS_SECS=0 turns lines off" '[[ "$out" != *"· #30"* ]]'


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
