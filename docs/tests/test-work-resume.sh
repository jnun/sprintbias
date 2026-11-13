#!/usr/bin/env bash
# Test: work resumes doing/ first, guarded by run liveness (task 382).
#
#   1. Every work run first resumes the tasks left in doing/, in place and
#      before next/; a doing/ task that already has ## Completed only moves on
#      to review/.
#   2. A resumed task that stops short again ends stamped and is not resumed a
#      second time in that run: incomplete after its one nudge, failed after a
#      crash (which also stops the queue).
#   3. Liveness: a task whose run is live (journal pid alive, a work.sh, no
#      run_end) is left alone and named as in flight; one whose run has
#      run_end, a gone pid, or a pid reused by another program is resumed.
#   4. loop no longer moves doing/ tasks: no startup re-queue to next/, and a
#      task that stops short stays in doing/ after the iteration, never blocked/.
#
# Sandboxed in a temp dir with a stub CLI (the default profile); no live AI.
# Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$REPO/docs/sprintbias/scripts/work.sh"
LOOP="$REPO/docs/sprintbias/scripts/loop.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

SANDBOX=""
LIVE=""
cleanup() {
    [ -n "$LIVE" ] && kill "$LIVE" 2>/dev/null || true
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    return 0
}
trap cleanup EXIT

# setup — an empty board and a stub CLI. The stub logs each task id it is
# asked to work (in order) and finishes it per STUB_<id> (default done):
#   done   — ## Completed with a proof line
#   silent — ends clean, writes nothing
#   crash  — exits 3
setup() {
    cleanup
    SANDBOX=$(mktemp -d)
    # This machine's config.local (FAST, model pins) must not reach work.sh.
    unset SPRINTBIAS_FAST
    export SPRINTBIAS_CONFIG_LOCAL_FILE="$SANDBOX/no-config.local"
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp"
    cat > "$SANDBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
f="${f#Task file: }"
id="$(basename "$f")"; id="${id%%-*}"
echo "$id $f" >> docs/tmp/stub-calls
case "$(eval "printf '%s' \"\${STUB_$id:-done}\"")" in
  done)   printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  crash)  exit 3 ;;
  silent) ;;
esac
printf '{"type":"result","subtype":"success"}\n'
STUBEOF
    chmod +x "$SANDBOX/stub-cli"
}
task() {  # DIR ID [OUTCOME_RESULT]
    local f="$SANDBOX/docs/tasks/$1/$2-item.md"
    printf '# Task %s: Item %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$2" "$2" > "$f"
    [ -z "${3:-}" ] || printf '\n## Outcome\n**Result**: %s\n**Reason**: earlier run\n**At**: 2026-10-01\n' "$3" >> "$f"
}
# journal NAME PID [end] — a run journal that started NAME under PID.
journal() {
    {
        printf '{"ts":"2026-10-01T00:00:00Z","event":"run","pid":"%s","count":"1"}\n' "$2"
        printf '{"ts":"2026-10-01T00:00:01Z","event":"task_started","task":"%s","mode":"sequential"}\n' "$1"
        if [ "${3:-}" = end ]; then printf '{"ts":"2026-10-01T00:00:02Z","event":"run_end"}\n'; fi
    } > "$SANDBOX/docs/tmp/run-work-20261001-000000.jsonl"
}
run_work() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_BREAK=off bash "$WORK" "$@" 2>&1) || true
}
run_loop() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 bash "$LOOP" --no-break "$@" 2>&1) || true
}
calls() { cat "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
ncalls() { grep -c "^$1 " "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
where() {  # ID -> the folder its file sits in
    local d
    for d in next doing review blocked backlog done; do
        [ -f "$SANDBOX/docs/tasks/$d/$1-item.md" ] && { printf '%s' "$d"; return; }
    done
}

echo "=== test-work-resume.sh ==="

echo "Test 1: work resumes doing/ first, in place, before next/"
setup
task doing 200 failed
task next 100
out="$(run_work)"
has "names the resume" "$out" "Resuming 1 task(s) left in docs/tasks/doing/"
has "shows its stamp" "$out" "#200  200-item.md  (failed: earlier run)"
is  "resumed task runs first, from doing/" "$(calls | sed -n 1p)" "200 docs/tasks/doing/200-item.md"
is  "then next/" "$(calls | sed -n 2p | cut -d' ' -f1)" "100"
is  "resumed task lands in review/" "$(where 200)" "review"
lacks "no stale failure stamp in review/" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Result**: failed"
is  "next/ task lands too" "$(where 100)" "review"

echo "Test 1b: an empty next/ still resumes doing/"
setup
task doing 200 incomplete
out="$(run_work)"
lacks "not 'No tasks to work'" "$out" "No tasks to work"
is  "resumed and landed" "$(where 200)" "review"

echo "Test 1c: a doing/ task with ## Completed moves to review/ without a run"
setup
task doing 200 failed
printf '\n## Completed\n\n- done before the crash\n' >> "$SANDBOX/docs/tasks/doing/200-item.md"
task next 100
out="$(run_work)"
is  "routed to review/" "$(where 200)" "review"
is  "never run" "$(ncalls 200)" "0"
lacks "stale stamp dropped" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Result**: failed"

echo "Test 1d: --dry-run names the resume and moves nothing"
setup
task doing 200 failed
task next 100
out="$(run_work --dry-run)"
has "dry run names the resume" "$out" "would resume #200 in place from docs/tasks/doing/ first"
is  "nothing moved" "$(where 200)" "doing"
is  "nothing run" "$(calls)" ""

echo "Test 2: a resumed task that stops short again ends stamped, not resumed twice"
setup
task doing 200 incomplete
out="$(STUB_200=silent run_work)"
is  "incomplete: one run plus its one nudge" "$(ncalls 200)" "2"
is  "incomplete: stays in doing/" "$(where 200)" "doing"
has "incomplete: stamped" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "**Result**: incomplete"
is  "incomplete: one stamp, not two" "$(grep -c '^## Outcome' "$SANDBOX/docs/tasks/doing/200-item.md")" "1"
has "incomplete: recap names the resume" "$out" "→ ./sprint.sh work 200"
setup
task doing 200 failed
task next 100
out="$(STUB_200=crash run_work)"
is  "failed: run once" "$(ncalls 200)" "1"
is  "failed: stays in doing/" "$(where 200)" "doing"
has "failed: stamped" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "**Result**: failed"
is  "failed: the queue stops before next/" "$(where 100)" "next"

echo "Test 3: a live run's task is left alone; a dead run's task resumes"
setup
task doing 200
task next 100
printf 'sleep 30\n' > "$SANDBOX/fake-work.sh"
bash "$SANDBOX/fake-work.sh" & LIVE=$!
journal 200-item.md "$LIVE"
out="$(run_work)"
has "live: named as in flight" "$out" "#200 is in flight in another work run"
is  "live: not run" "$(ncalls 200)" "0"
is  "live: left in doing/" "$(where 200)" "doing"
is  "live: next/ still runs" "$(where 100)" "review"
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" bash "$WORK" 200 2>&1)" && rc=0 || rc=$?
is  "live: work <id> refuses" "$rc" "1"
has "live: and offers --force" "$out" "./sprint.sh work 200 --force"
kill "$LIVE" 2>/dev/null || true; wait "$LIVE" 2>/dev/null || true; LIVE=""
out="$(run_work)"
is  "pid gone: resumed" "$(where 200)" "review"

setup
task doing 200
journal 200-item.md "$$" end
out="$(run_work)"
is  "run_end: resumed" "$(where 200)" "review"

setup
task doing 200
sleep 30 & LIVE=$!
journal 200-item.md "$LIVE"
out="$(run_work)"
is  "pid reused by another program: resumed" "$(where 200)" "review"
kill "$LIVE" 2>/dev/null || true; wait "$LIVE" 2>/dev/null || true; LIVE=""

setup
task doing 200 failed
out="$(run_work 200)"
has "work <id> on a dead run needs no --force" "$out" "its last run is over — resuming it in place"
is  "…and lands it" "$(where 200)" "review"

echo "Test 4: loop leaves doing/ to work"
setup
task doing 200 failed
task next 100
out="$(run_loop)"
lacks "no startup re-queue to next/" "$out" "re-queue interrupted work"
has "banner counts the resume" "$out" "Resume:     1 left in doing/"
is  "resumed task lands" "$(where 200)" "review"
is  "next/ task lands" "$(where 100)" "review"
setup
task next 100
out="$(STUB_100=silent run_loop --max 1)"
is  "stopped short: still in doing/ after the iteration" "$(where 100)" "doing"
lacks "never swept to blocked/" "$out" "→ blocked/"
is  "blocked/ is empty" "$(ls "$SANDBOX"/docs/tasks/blocked/ | wc -l | tr -d ' ')" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
