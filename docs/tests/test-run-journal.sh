#!/usr/bin/env bash
# Test: the run journal (sprintbias_journal in lib.sh and its event list; was DOCUMENTATION.md "The
# run journal"). A stub CLI stands in for claude and grok; no AI, no network.
# Section 4b covers the landing steps' `step` events (#968).
# Covers the writer and its escaping, the session events both launchers write
# for each provider, emit writing none, a command's own journal against a work
# run's, task_landed, and the edge cases (malformed, unwritable, many, again,
# round trip).

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'chmod -R u+w "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

echo "=== test-run-journal.sh ==="

if ! command -v python3 >/dev/null 2>&1; then
    echo "  SKIP: python3 not found (the checks parse JSON)"
    echo "Results: 0 passed, 0 failed"
    exit 0
fi

# jq-free reader: jl FILE EXPR -> one python expression per event (e), printed.
jl() {
    python3 - "$1" "$2" <<'PY'
import json, sys
for line in open(sys.argv[1]):
    e = json.loads(line)
    print(eval(sys.argv[2]))
PY
}
# valid FILE -> 0 when every line of FILE is one JSON object.
valid() {
    python3 - "$1" <<'PY'
import json, sys
n = 0
for line in open(sys.argv[1]):
    e = json.loads(line)
    assert isinstance(e, dict) and list(e)[:2] == ["ts", "event"]
    assert all(isinstance(v, str) for v in e.values())
    n += 1
assert n > 0
PY
}

# One stub for both providers. A worker prompt (Task file: X.md) writes
# ## Completed and a proof line and ends with the worker's JSON result (REVIEW);
# STUB_RC sets the exit; it prints one result.
BIN="$TMP/bin"
mkdir -p "$BIN"
cat > "$BIN/claude" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
if [ -n "$f" ] && [ -f "$f" ] && ! grep -q '^## Completed' "$f"; then
    printf '\n## Completed\n\n**Summary**: did it\n\n**Proof**: 2026-11-27 · true · pass\n' >> "$f"
    [ -z "${STUB_FILES:-}" ] || printf '\n### Files changed\n- %s\n' "$STUB_FILES" >> "$f"
fi
# A proof repair round fixes docs/tests/flip.sh; STUB_FILES names a path under
# ### Files changed; STUB_RO_JOURNAL makes the run's journals read-only, so
# every later write fails.
case "$prompt" in *"The harness ran this task's"*) : > docs/tmp/fixed ;; esac
[ -z "${STUB_RO_JOURNAL:-}" ] || chmod 444 docs/tmp/run-*.jsonl 2>/dev/null || true
echo "stub said hello"
. "$STUB_LIB" --stub; [ -n "$f" ] && stub_end REVIEW "did it"; stub_end --raw "VERDICT: PASS"
exit "${STUB_RC:-0}"
STUB
chmod +x "$BIN/claude"
cp "$BIN/claude" "$BIN/grok"

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp" "$B/docs/plans"
cp -R "$SB_SRC/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q && echo 'echo hi' > app.sh)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_BREAK SPRINTBIAS_PROVIDER \
    CLAUDECODE CLAUDE_CODE_SESSION_ID CURSOR_TRACE_ID CURSOR_SESSION_ID GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_RUN_JOURNAL CREW_HANDOFF_TOKENS SPRINTBIAS_MODE SPRINTBIAS_CLI
export NO_COLOR=1

# lib CLI MODE SNIPPET -> run SNIPPET in a fresh shell in the board with lib.sh
# loaded, as a script named cmd.sh (so its own journal is run-cmd-*).
lib() {
    local cli="$1" mode="$2" tier
    shift 2
    case "$cli" in grok) tier=grok-build ;; *) tier=claude-code ;; esac
    printf 'source docs/sprintbias/lib.sh\n%s\n' "$1" > "$TMP/cmd.sh"
    (cd "$B" && env PATH="$BIN:$PATH" SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER="$tier" \
        SPRINTBIAS_MODE="$mode" SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 bash "$TMP/cmd.sh" </dev/null 2>/dev/null)
}
journals() { ls "$B"/docs/tmp/run-"$1"-*.jsonl 2>/dev/null || true; }
clean() { rm -f "$B"/docs/tmp/run-*.jsonl "$B"/docs/tasks/*/*.md; }

# ── 1. Session events, one shape per provider ───────────────────────
KEYS="ts event command step task provider model mode pid log"
for cli in claude grok; do
    echo "-- $cli: one session_started and one session_ended"
    clean
    lib "$cli" exec 'SPRINTBIAS_SESSION_STEP=worker SPRINTBIAS_SESSION_TASK=7-x.md SPRINTBIAS_SESSION_LOG=docs/tmp/log-x.json
sprintbias_run -p hi --model opus >/dev/null' || true
    j="$(journals cmd)"
    check "$cli: the command opens its own journal run-cmd-<time>-<pid>.jsonl" \
        '[ "$(printf "%s\n" "$j" | grep -c .)" = 1 ] && [[ "$j" =~ run-cmd-[0-9]{8}-[0-9]{6}-[0-9]+\.jsonl$ ]]'
    check "$cli: every line is one JSON object of string values" 'valid "$j"'
    check "$cli: started then ended" '[ "$(jl "$j" "e[\"event\"]" | tr "\n" " ")" = "session_started session_ended " ]'
    check "$cli: started carries every key, in order" \
        '[ "$(jl "$j" "\" \".join(e) if e[\"event\"]==\"session_started\" else \"\"" | grep .)" = "$KEYS" ]'
    check "$cli: ended adds exit and seconds" \
        '[ "$(jl "$j" "\" \".join(e) if e[\"event\"]==\"session_ended\" else \"\"" | grep .)" = "$KEYS exit seconds result summary" ]'
    check "$cli: the caller's step, task and log" \
        '[ "$(jl "$j" "e[\"step\"]+\"|\"+e[\"task\"]+\"|\"+e[\"log\"]" | sort -u)" = "worker|7-x.md|docs/tmp/log-x.json" ]'
    want_model=opus; [ "$cli" = grok ] && want_model=grok-4.5
    check "$cli: provider $cli, model $want_model, mode exec, command cmd" \
        '[ "$(jl "$j" "e[\"provider\"]+\"|\"+e[\"model\"]+\"|\"+e[\"mode\"]+\"|\"+e[\"command\"]" | sort -u)" = "$cli|$want_model|exec|cmd" ]'
    check "$cli: pid is a number, the same on both events" \
        '[ "$(jl "$j" "e[\"pid\"]" | sort -u | grep -cE "^[0-9]+$")" = 1 ]'
done

# Guards: on bash 3.2 (macOS) a pid read through a command substitution is
# the substitution's own short-lived subshell, so the journal named a dead pid.
echo "-- pid is the shell running the session, in the main shell and a subshell"
clean
out="$(lib claude exec 'sprintbias_run -p hi >/dev/null; echo "main=$$"; ( sprintbias_run -p hi >/dev/null; echo "sub=$(exec sh -c "echo \$PPID")" )' || true)"
j="$(journals cmd)"
pids="$(jl "$j" "e[\"pid\"] if e[\"event\"]==\"session_started\" else \"\"" | grep . | tr "\n" " ")"
check "pid of each session is its own shell ($pids vs ${out//$'\n'/ })" \
    '[ "$pids" = "$(printf "%s %s " "$(sed -n "s/^main=//p" <<<"$out")" "$(sed -n "s/^sub=//p" <<<"$out")")" ]'

echo "-- a session's exit code is kept and journaled"
clean
out="$(lib claude exec 'STUB_RC=3 sprintbias_run -p hi; echo "rc=$?"' || true)"
j="$(journals cmd)"
check "the command still sees exit 3" '[[ "$out" == *"rc=3"* ]]'
check "session_ended exit 3" '[ "$(jl "$j" "e.get(\"exit\",\"\")" | grep .)" = 3 ]'

echo "-- no --model: claude writes \"\", grok the model its profile pins"
clean; lib claude exec 'sprintbias_run -p hi >/dev/null' || true
check "claude, no --model: model \"\"" '[ -z "$(jl "$(journals cmd)" "e[\"model\"]" | sort -u)" ]'
clean; lib grok exec 'sprintbias_run -p hi >/dev/null' || true
check "grok, no --model: model grok-4.5" '[ "$(jl "$(journals cmd)" "e[\"model\"]" | sort -u)" = grok-4.5 ]'

echo "-- the interactive launcher (no terminal: one exec pass) journals the same"
clean; lib grok exec 'SPRINTBIAS_SESSION_STEP=chat sprintbias_run_interactive -p hi >/dev/null' || true
check "run_interactive writes started and ended" \
    '[ "$(jl "$(journals cmd)" "e[\"event\"]+\":\"+e[\"step\"]" | tr "\n" " ")" = "session_started:chat session_ended:chat " ]'

echo "-- emit writes none"
clean
lib claude emit 'sprintbias_run -p hi >/dev/null; sprintbias_run_interactive -p hi >/dev/null' || true
check "emit mode opens no journal" '[ -z "$(journals cmd)" ]'

# ── 2. One run reads as one file ────────────────────────────────────
echo "-- inside a work run: SPRINTBIAS_RUN_JOURNAL is the file"
clean
lib claude exec 'export SPRINTBIAS_RUN_JOURNAL="$PWD/docs/tmp/run-work-x.jsonl"; sprintbias_run -p hi >/dev/null' || true
check "the session goes to the run's journal" '[ -z "$(journals cmd)" ] && [ "$(grep -c session_ "$B/docs/tmp/run-work-x.jsonl")" = 2 ]'

# fail: a test the run started in its own sandbox project (bash docs/tests/...,
# cd "$TMP/board") inherited the run's absolute journal, so its stub sessions
# counted in the run's cost (1720 sessions in one 7h plan run).
echo "-- a run journal from another project: the command journals in its own"
clean
OTHER="$TMP/other-project/docs/tmp"; mkdir -p "$OTHER"
lib claude exec "export SPRINTBIAS_RUN_JOURNAL='$OTHER/run-work-x.jsonl'; sprintbias_run -p hi >/dev/null" || true
check "nothing written to the other project's run journal" '[ ! -s "$OTHER/run-work-x.jsonl" ]'
check "the command opens its own journal here" '[ "$(grep -c session_ "$(journals cmd)")" = 2 ]'
clean
lib claude exec 'export SPRINTBIAS_RUN_JOURNAL="docs/tmp/run-work-rel.jsonl"; sprintbias_run -p hi >/dev/null' || true
check "a relative docs/tmp/ run journal is still the run's file" '[ -z "$(journals cmd)" ] && [ "$(grep -c session_ "$B/docs/tmp/run-work-rel.jsonl")" = 2 ]'

echo "-- a session in a subshell names the parent's file"
clean
lib claude exec 'sleep 1; v="$(sprintbias_run -p hi)"; ( sprintbias_run -p hi >/dev/null ); sprintbias_journal mark' || true
check "one journal for the command" '[ "$(journals cmd | grep -c .)" = 1 ]'
check "both sessions and the mark in it" '[ "$(grep -c "" "$(journals cmd)")" = 5 ]'

echo "-- again: a command run twice opens two journals"
clean
lib claude exec 'sprintbias_journal one' || true
lib claude exec 'sprintbias_journal two' || true
check "two runs, two files" '[ "$(journals cmd | grep -c .)" = 2 ]'

# ── 3. Edge cases ───────────────────────────────────────────────────
echo "-- malformed: quotes, backslashes, a newline, a tab, a CR, a control byte"
clean
lib claude exec 'sprintbias_journal odd v "say \"hi\" C:\\dir\\ two
lines	tab$(printf "\r\001")end" "k\"ey" x' || true
j="$(journals cmd)"
check "one line" '[ "$(grep -c "" "$j")" = 1 ]'
check "valid JSON" 'valid "$j"'
want='say "hi" C:\dir\ two
lines	tab'$'\r''end'
check "the value reads back, the control byte dropped" '[ "$(jl "$j" "e[\"v\"]")" = "$want" ]'
check "a key is escaped too" '[ "$(jl "$j" "e[\"k\\\"ey\"]")" = x ]'

echo "-- unwritable docs/tmp: output and exit code unchanged"
clean
both() { (cd "$B" && env PATH="$BIN:$PATH" SPRINTBIAS_CLI=claude SPRINTBIAS_PROVIDER=claude-code \
    SPRINTBIAS_MODE=exec SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 STUB_RC=4 bash -c 'source docs/sprintbias/lib.sh; sprintbias_run -p hi; echo "rc=$?"' </dev/null 2>&1) || true; }
base="$(both)"
rm -rf "$B/docs/tmp"; echo "not a folder" > "$B/docs/tmp"
blocked_out="$(both)"
check "stdout and stderr match a writable run" '[ "$blocked_out" = "$base" ]'
check "exit code 4 still reaches the caller" '[[ "$blocked_out" == *"rc=4"* ]]'
rm -f "$B/docs/tmp"; mkdir -p "$B/docs/tmp"

echo "-- many: two sessions and 200 events at once leave whole lines"
clean
lib claude exec 'export SPRINTBIAS_RUN_JOURNAL="$PWD/docs/tmp/run-work-many.jsonl"
long="$(printf "%0300d" 0)"
for p in 1 2; do ( sprintbias_run -p hi >/dev/null; for i in $(seq 1 100); do sprintbias_journal tick n "$p-$i" pad "$long"; done ) & done
wait' || true
j="$B/docs/tmp/run-work-many.jsonl"
check "every line is whole JSON" 'valid "$j"'
check "204 lines: 200 ticks and 4 session events" '[ "$(grep -c "" "$j")" = 204 ]'

# ── 4. Commands write to the journal through sprintbias_run ──────────
task() { # task ID FOLDER
    {
        printf '# Task %s: Thing %s\n\n**Depends on**: none\n**Tests**: none\n\n## Problem\n\nX\n\n' "$1" "$1"
        printf '## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n'
        if [ "$2" = review ]; then printf '\n## Completed\n\n### Files changed\n- app.sh\n\n**Proof**: 2026-11-27 · true · pass\n'; fi
    } > "$B/docs/tasks/$2/$1-thing-$1.md"
}
sb() { # sb CLI COMMAND ARGS -> ./sprint.sh in the board on the stub
    local cli="$1" tier=claude-code; shift
    [ "$cli" = grok ] && tier=grok-build
    (cd "$B" && env PATH="$BIN:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER="$tier" \
        SPRINTBIAS_ATTEMPT_TIMEOUT=0 SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_STREAM=0 \
        bash ./sprint.sh "$@" </dev/null >"$TMP/run.out" 2>&1 || true)
}

for cli in claude grok; do
    echo "-- $cli: work writes worker sessions and task_landed to its own journal"
    clean; task 11 next
    sb "$cli" work 11 --no-break
    # The round's journal opens with "run"; the pipeline keeps its own beside
    # it (plan start, run_cost).
    j="$(grep -l '"event":"run",' $(journals work) 2>/dev/null | tail -n 1)"
    check "$cli: the work journal is valid" '[ -n "$j" ] && valid "$j"'
    check "$cli: a worker session for the task, with its log" \
        'jl "$j" "e[\"event\"]+\"|\"+e.get(\"step\",\"\")+\"|\"+e.get(\"task\",\"\")+\"|\"+e.get(\"provider\",\"\")+\"|\"+str(e.get(\"log\",\"\").startswith(\"docs/tmp/log-work-\"))" | grep -qx "session_started|worker|11-thing-11.md|$cli|True"'
    check "$cli: task_landed with folder review and its Proof line" \
        'jl "$j" "e[\"event\"]+\"|\"+e.get(\"folder\",\"\")+\"|\"+e.get(\"proof\",\"\")" | grep -qx "task_landed|review|2026-11-27 · true · pass"'
    check "$cli: commands work starts write to the run's files (no other journal)" \
        '[ "$(ls "$B"/docs/tmp/run-*.jsonl | grep -vc /run-work-)" = 0 ]'
    check "$cli: the run's cost is journaled once" \
        '[ "$(cat "$B"/docs/tmp/run-work-*.jsonl | grep -c "\"event\":\"run_cost\"")" = 1 ]'
    check "$cli: the run still opens with run and ends with run_end" \
        '[ "$(jl "$j" "e[\"event\"]" | head -n 1)" = run ] && [ "$(jl "$j" "e[\"event\"]" | tail -n 1)" = run_end ]'
done

echo "-- ship's breaker and chat each open their own journal"
clean; task 22 review
mkdir -p "$B/docs/tests"; printf '#!/usr/bin/env bash\nexit 0\n' > "$B/docs/tests/ok.sh"
sed -i.b 's|^\*\*Tests\*\*: none$|**Tests**: docs/tests/ok.sh|' "$B/docs/tasks/review/22-thing-22.md" && rm -f "$B/docs/tasks/review/22-thing-22.md.b"
sb claude ship 22
# guards: the breaker ship runs by hand (it replaced polish --break) left no journal record.
check "ship: a session_started from ship's breaker for task 22" \
    'jl "$(journals ship | tail -n 1)" "e[\"event\"]+\"|\"+e.get(\"command\",\"\")+\"|\"+e.get(\"task\",\"\")" | grep -q "^session_started|ship|22-thing-22.md"'
clean; task 24 backlog
sb claude chat 24
check "chat: a chat session for task 24" \
    'jl "$(journals chat | tail -n 1)" "e[\"event\"]+\"|\"+e.get(\"step\",\"\")+\"|\"+e.get(\"task\",\"\")" | grep -q "^session_started|chat|24-thing-24.md"'

# ── 4b. Landing steps: one `step` event per result line (#968) ───────
echo "-- each landing step journals its step, result and seconds"
# flip_task ID -> a next/ task whose **Tests** (docs/tests/flip.sh) fails until
# the proof repair round writes docs/tmp/fixed; guides/build.md holds one Check:
# that outlasts BREAK_TIMEOUT=1, so Checks times out.
flip_task() {
    mkdir -p "$B/docs/tests"; rm -f "$B/docs/tmp/fixed"
    printf '#!/usr/bin/env bash\n[ -f docs/tmp/fixed ] && exit 0\necho "FAIL: not fixed yet"\nexit 1\n' > "$B/docs/tests/flip.sh"
    printf '# Task %s: Thing %s\n\n**Depends on**: none\n**Tests**: bash docs/tests/flip.sh\n\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' \
        "$1" "$1" > "$B/docs/tasks/next/$1-thing-$1.md"
}
cp "$B/docs/sprintbias/guides/build.md" "$TMP/build.md.keep"
printf '# Build\n\n- The change builds.\n  Check: `sleep 4`\n' > "$B/docs/sprintbias/guides/build.md"
clean; flip_task 31
SPRINTBIAS_BREAK_TIMEOUT=1 STUB_FILES=docs/tests/flip.sh sb claude work 31 --no-break
out1="$(cat "$TMP/run.out")"
j="$(grep -l '"event":"run",' $(journals work) 2>/dev/null | tail -n 1)"
steps="$(jl "$j" "e[\"event\"]+\"|\"+e.get(\"task\",\"\")+\"|\"+e.get(\"step\",\"\")+\"|\"+e.get(\"result\",\"\") if e[\"event\"] in (\"step\",\"session_ended\") else \"\"" | grep .)"
# guards: a 13-minute proof, a repair round that changed nothing and a duplicate proof were readable only from worker logs.
check "the journal stays valid JSON" 'valid "$j"'
check "proof findings, the repair session, then proof pass, in order" \
    'grep -E "\|(proof|repair)\|" <<<"$steps" | tr "\n" " " | grep -q "^step|31-thing-31.md|proof|findings session_ended|31-thing-31.md|repair|[^ ]* step|31-thing-31.md|proof|pass $"'
check "files and new files journal their result with seconds 0" \
    '[ "$(jl "$j" "e[\"step\"]+\"|\"+e[\"seconds\"] if e[\"event\"]==\"step\" and e[\"step\"] in (\"files\",\"new files\") else \"\"" | grep . | tr "\n" " ")" = "files|0 new files|0 " ]'
# guards: a step stopped at its time limit read as an ordinary skip with no time.
check "a timed-out Checks step journals timed out with its seconds" \
    '[ "$(jl "$j" "e[\"result\"]+\"|\"+str(int(e[\"seconds\"])>=1) if e[\"event\"]==\"step\" and e[\"step\"]==\"checks\" else \"\"" | grep .)" = "timed out|True" ]'
check "…while its result line still reads skipped" '[[ "$out1" == *"· Checks: skipped — timed out after 1s"* ]]'
check "a step that did not run (Breaker off) journals skipped with seconds 0" \
    '[ "$(jl "$j" "e[\"result\"]+\"|\"+e[\"seconds\"] if e[\"event\"]==\"step\" and e[\"step\"]==\"breaker\" else \"\"" | grep .)" = "skipped|0" ]'
check "every step event has task, step, result and seconds, in order" \
    '[ "$(jl "$j" "\" \".join(e) if e[\"event\"]==\"step\" else \"\"" | grep . | sort -u)" = "ts event task step result seconds" ]'
check "the task lands in review/" '[ -f "$B/docs/tasks/review/31-thing-31.md" ]'
# guards: the Last run line read the new events as cost.
last="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_cost_last' 2>/dev/null || true)"
for f in "$B"/docs/tmp/run-*.jsonl; do grep -v '"event":"step"' "$f" > "$f.t" || true; mv "$f.t" "$f"; done
check "status's Last run line is the same with the step events removed" \
    '[ -n "$last" ] && [ "$last" = "$(cd "$B" && bash -c "source docs/sprintbias/lib.sh; sprintbias_cost_last" 2>/dev/null || true)" ]'
echo "-- a journal that cannot be written leaves the step lines and the landing unchanged"
clean; flip_task 31
SPRINTBIAS_BREAK_TIMEOUT=1 STUB_FILES=docs/tests/flip.sh STUB_RO_JOURNAL=1 sb claude work 31 --no-break
out2="$(cat "$TMP/run.out")"
marks() { grep -E '^  [✓⚠·✗] (Proof|Files|New files|Checks|Breaker): ' <<<"$1" | sed 's/ — .*//'; }
check "the run's journal took no step event" '! grep -q "\"event\":\"step\"" $(journals work)'
check "the same step result lines" '[ -n "$(marks "$out1")" ] && [ "$(marks "$out2")" = "$(marks "$out1")" ]'
check "…and the task still lands in review/" '[ -f "$B/docs/tasks/review/31-thing-31.md" ]'
chmod u+w "$B"/docs/tmp/run-*.jsonl 2>/dev/null || true
cp "$TMP/build.md.keep" "$B/docs/sprintbias/guides/build.md"
echo "-- a breaker that left no result journals skipped, not pass"
# guards: the stub breaker ends with no JSON result (its line reads "not run"), which read ✓ pass.
clean; task 32 next
sb claude work 32
j="$(grep -l '"event":"run",' $(journals work) 2>/dev/null | tail -n 1)"
check "the not-run breaker's line reads skipped" 'grep -q "· Breaker: skipped — not run (no result" "$TMP/run.out"'
check "…and journals skipped" \
    '[ "$(jl "$j" "e[\"result\"] if e[\"event\"]==\"step\" and e[\"step\"]==\"breaker\" else \"\"" | grep .)" = "skipped" ]'

# ── 5. Round trip: every event the code writes is in the manual ──────
echo "-- round trip: the event list beside sprintbias_journal names every event"
# The schema lives beside the writer (task 713); the manual points at it.
section="$(sed -n "/^: <<'EVENTS'/,/^_SB_JOURNAL=/p" "$SB_SRC/docs/sprintbias/lib.sh")"
check "the manual points at the event list" 'grep -q "listed beside \`sprintbias_journal\`" "$SB_SRC/DOCUMENTATION.md"'
events="$(grep -rhE 'sprintbias_journal [a-z_]+' "$SB_SRC/docs/sprintbias" | grep -vE '^[[:space:]]*#' \
    | grep -oE 'sprintbias_journal [a-z_]+' | awk '{print $2}' | sort -u)
session_started
session_ended"
check "lib.sh has the event list" '[ -n "$section" ]'
for ev in $events; do
    check "the event list names $ev" 'grep -q "\`$ev\`" <<<"$section"'
done
for key in wall_s ai_s sessions reruns repairs wait_files_s wait_deps_s; do
    check "the event list names run_cost's $key" 'grep -q "$key" <<<"$section"'
done
check "the event list names task_waiting's reasons" 'grep -q "files" <<<"$section" && grep -q "deps" <<<"$section"'
check "the event list names the resume and repair steps" 'grep -q "resume" <<<"$section" && grep -q "repair" <<<"$section"'
# Polish (#686, #694): every key a call writes is named too, not only the event.
keys="$(grep -rhE 'sprintbias_journal [a-z_]+ ' "$SB_SRC/docs/sprintbias" | grep -vE '^[[:space:]]*#' \
    | grep -oE '(^|[ {:+])(task|mode|reason|batch|dest|outcome|rc|note|decision|folder|proof|log|parent|joined|age|question|pid|count|parallel|jobs|plan|step|result|seconds) ' \
    | tr -d ' {:+' | sort -u)"
for key in $keys; do
    check "the event list names the key $key" 'grep -qw "$key" <<<"$section"'
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
