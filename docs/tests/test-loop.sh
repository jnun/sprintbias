#!/usr/bin/env bash
# Test: loop's crash handling, parallel batches and default cooldown.
#
#   1. A crash (the CLI exits non-zero) stays in doing/ and the next pass
#      resumes it there; a second crash holds it in doing/, prints the resume
#      command and log, and stops the loop. A crash never lands in blocked/.
#   2. A crash that succeeds on its resume lands in review/, counted once each.
#   3. --parallel runs one batch through work's pool and counts every task.
#   4. No cooldown by default; --cooldown N pauses once between passes.
#   5. A crash inside a parallel batch is resumed on the next pass; the rest land.
#   6. A batch whose every task is dependency-held prints No progress and stops.
#   7. --hours caps a parallel batch at 2x the job count.
#   9. A doing/ task that stalls mid-iteration is resumed by work, once.
#   8. A worker that deletes its task or moves it to done/ or backlog/ counts
#      as a run: the loop goes on to the rest of next/.
#
# Sandboxed: real loop.sh and work.sh, stub CLI, no live AI. Discovered by
# run-all.sh.

set -euo pipefail
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A run's mode (a --fast session, or a --fast work run proving this task)
# must not reach the stubs this file drives; each case sets its own.
unset SPRINTBIAS_FAST

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$REPO/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

SANDBOX=""
trap '[ -n "$SANDBOX" ] && rm -rf "$SANDBOX"' EXIT

# A sandbox project with the framework, READY tasks in next/ (one per id
# given), and a stub CLI. As the worker the stub lands only the task its prompt
# names, with a proof line. STUB_CRASH=always exits 3 on every worker run;
# STUB_CRASH=once exits 3 on the first worker run only; STUB_CRASH_ID=N exits
# 3 on task N's first run only. STUB_GONE="N:ACT" makes task N's worker delete
# its file (ACT=delete) or move it to done/ or backlog/ (ACT=done|backlog).
# STUB_STALL=N leaves a dead doing/ claim on task N during task 100's run.
setup() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp" "$SANDBOX/docs/plans"
    cp -R "$SRC" "$SANDBOX/docs/sprintbias"
    rm -f "$SANDBOX/docs/sprintbias/config.local" "$SANDBOX/docs/project.md"
    cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/"
    local id
    for id in "$@"; do
        printf '# Task %s: Item %s\n\nDo the thing.\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Questions\n\n**Status: READY**\n' \
            "$id" "$id" > "$SANDBOX/docs/tasks/next/$id-item.md"
    done
    STUB="$SANDBOX/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
case "$prompt" in
  *"Test loop:"*)
    case "${STUB_CRASH:-}" in
      always) exit 3 ;;
      once) [ -f docs/tmp/crashed-once ] || { : > docs/tmp/crashed-once; exit 3; } ;;
    esac
    if [ -n "${STUB_CRASH_ID:-}" ] && grep -qF "Task file: docs/tasks/doing/${STUB_CRASH_ID}-" <<<"$prompt" \
       && [ ! -f "docs/tmp/crashed-$STUB_CRASH_ID" ]; then
      : > "docs/tmp/crashed-$STUB_CRASH_ID"; exit 3
    fi
    for f in docs/tasks/doing/*.md; do
      [ -f "$f" ] || continue
      grep -qF "Task file: $f" <<<"$prompt" || continue
      printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
    done
    if [ -n "${STUB_STALL:-}" ] && grep -qF "Task file: docs/tasks/doing/100-" <<<"$prompt" \
       && [ ! -f "docs/tasks/doing/$STUB_STALL-item.md" ] && [ ! -f docs/tmp/stalled-once ]; then
      : > docs/tmp/stalled-once
      printf '# Task %s: Item %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' \
        "$STUB_STALL" "$STUB_STALL" > "docs/tasks/doing/$STUB_STALL-item.md"
      touch -t 202601010000 "docs/tasks/doing/$STUB_STALL-item.md"
    fi
    if [ -n "${STUB_GONE:-}" ]; then
      g="docs/tasks/doing/${STUB_GONE%%:*}-item.md"
      if [ -f "$g" ] && grep -qF "Task file: $g" <<<"$prompt"; then
        case "${STUB_GONE#*:}" in
          delete) rm -f "$g" ;;
          *) mv "$g" "docs/tasks/${STUB_GONE#*:}/${g##*/}" ;;
        esac
      fi
    fi ;;
esac
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":10,"total_cost_usd":0}\n'
STUBEOF
    chmod +x "$STUB"
}

run_loop() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 bash docs/sprintbias/scripts/loop.sh --no-break "$@" 2>&1) || true
}
n_in() { find "$SANDBOX/docs/tasks/$1" -maxdepth 1 -name '*.md' | wc -l | tr -d ' '; }

echo "=== test-loop.sh ==="

echo "Test 1: a crash stays in doing/ and is resumed; a second crash stops the loop"
setup 100
out="$(STUB_CRASH=always run_loop)"
has   "first crash stays in doing/"     "$out" "100-item.md stopped short (failed) — left in doing/; the next pass resumes it"
has   "second pass resumes it from doing/" "$out" "Resuming 1 task(s) left in docs/tasks/doing/"
has   "second crash holds it in doing/" "$out" "100-item.md stopped short twice (failed) — left in doing/ for you"
has   "prints the resume command"       "$out" "Resume: ./sprint.sh work 100"
lacks "no --force needed"               "$out" "work 100 --force"
has   "prints the log path"             "$out" "Log: docs/tmp/log-work-100-item-"
has   "stops the loop"                  "$out" "Stopping: a task crashed twice"
lacks "a crash never lands in blocked/" "$out" "→ blocked/"
lacks "not mistaken for no progress"    "$out" "No progress"
has   "status line counts crashes apart" "$out" "✗ 0 failed  ⚠ 2 crashed"
has   "summary counts crashes"          "$out" "Crashed:   2"
is    "task left in doing/"             "$(n_in doing)" "1"
is    "nothing in blocked/"             "$(n_in blocked)" "0"
has   "doing/ copy keeps the failed stamp" "$(cat "$SANDBOX"/docs/tasks/doing/100-item.md)" "**Result**: failed"
is    "ends with the stop reason" "$(printf '%s\n' "$out" | tail -2 | head -1)" "▸ Loop stopped: a task crashed twice. 0 completed, 0 failed, 2 crashed."
is    "last line: Next resumes the task" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh work 100   # once the AI CLI works again"

echo "Test 2: a crash that succeeds on its resume lands in review/"
setup 100
out="$(STUB_CRASH=once run_loop)"
has   "first crash left in doing/"      "$out" "100-item.md stopped short (failed) — left in doing/"
lacks "no second-crash stop"            "$out" "Stopping: a task crashed twice"
has   "summary: one completed"          "$out" "Completed: 1"
has   "summary: one crash"              "$out" "Crashed:   1"
is    "task in review/"                 "$(n_in review)" "1"
is    "doing/ empty"                    "$(n_in doing)" "0"

echo "Test 3: --parallel runs one batch and counts it"
setup 100 101 102
out="$(run_loop --parallel)"
has   "banner names parallel batches"   "$out" "Batches:    parallel"
has   "one pass is a batch of the queue" "$out" "Iteration 1: batch of up to 3 (3 in queue)"
has   "work runs it on the parallel pool" "$out" "--jobs 2 (dependency-aware)"
lacks "no second iteration"             "$out" "Iteration 2:"
has   "summary: three completed"        "$out" "Completed: 3"
has   "summary: none failed"            "$out" "Failed:    0"
is    "all three in review/"            "$(n_in review)" "3"
is    "result line: next/ is empty"     "$(printf '%s\n' "$out" | tail -2 | head -1)" "▸ Loop stopped: next/ is empty. 3 completed, 0 failed, 0 crashed."
is    "last line: Next is sign-off"     "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh promote   # sign off what landed in review/"

echo "Test 3b: --max caps a parallel batch at the attempts left"
setup 100 101 102
out="$(run_loop --parallel --max 2)"
has   "batch capped at 2"               "$out" "Iteration 1: batch of up to 2 (3 in queue)"
has   "limit reached"                   "$out" "Task limit reached (2)"
is    "two in review/"                  "$(n_in review)" "2"
is    "one still in next/"              "$(n_in next)" "1"

echo "Test 4: no cooldown by default; --cooldown N pauses between passes"
setup 100 101
out="$(run_loop)"
lacks "no cooldown in the banner"       "$out" "Cooldown:"
lacks "no pause between passes"         "$out" "cooldown"
has   "serial loop runs both"           "$out" "Completed: 2"
setup 100 101
out="$(run_loop --cooldown 1)"
has   "--cooldown shows in the banner"  "$out" "Cooldown:   1s"
is    "one pause between the two passes" "$(grep -cF "⏳ 1s cooldown" <<<"$out")" "1"

echo "Test 5: one task in a parallel batch crashes while the others land"
setup 100 101 102
out="$(STUB_CRASH_ID=101 run_loop --parallel)"
is    "the crash stays in doing/ once"  "$(grep -cF "101-item.md stopped short (failed)" <<<"$out")" "1"
has   "a second pass runs the retry"    "$out" "Iteration 2:"
has   "summary: three completed"        "$out" "Completed: 3"
has   "summary: none failed"            "$out" "Failed:    0"
has   "summary: one crash"              "$out" "Crashed:   1"
is    "all three in review/"            "$(n_in review)" "3"

echo "Test 6: a parallel batch whose every task is held stops with No progress"
setup 100 101
cp "$SANDBOX/docs/tasks/next/100-item.md" "$SANDBOX/docs/tasks/backlog/50-item.md"
for id in 100 101; do
    awk 'NR==2{print "**Depends on**: 50"} {print}' "$SANDBOX/docs/tasks/next/$id-item.md" > "$SANDBOX/x" \
        && mv "$SANDBOX/x" "$SANDBOX/docs/tasks/next/$id-item.md"
done
out="$(run_loop --parallel)"
has   "prints No progress"              "$out" "No progress — 2 task(s) in next/"
lacks "stops after one pass"            "$out" "Iteration 2:"
is    "both still in next/"             "$(n_in next)" "2"

echo "Test 7: --hours caps a parallel batch at twice the job count"
setup 100 101 102 103 104
out="$(run_loop --parallel --jobs 1 --hours 1)"
has   "banner names the per-pass cap"   "$out" "up to 2 tasks per pass (2x 1 jobs)"
has   "first batch is 2 (2x 1 job)"     "$out" "Iteration 1: batch of up to 2 (5 in queue)"
has   "second batch is 2"               "$out" "Iteration 2: batch of up to 2 (3 in queue)"
has   "every task still lands"          "$out" "Completed: 5"
setup 100 101 102 103 104
out="$(run_loop --parallel --hours 1)"
has   "default 2 jobs caps at 4"        "$out" "Iteration 1: batch of up to 4 (5 in queue)"
setup 100 101 102
out="$(run_loop --parallel)"
has   "without --hours one pass drains next/" "$out" "Iteration 1: batch of up to 3 (3 in queue)"

echo "Test 8: a task the worker deletes or moves out of the sprint counts as run"
for act in delete done backlog; do
    setup 100 101 102
    out="$(STUB_GONE="100:$act" run_loop)"
    lacks "$act: no 'No progress' stop"      "$out" "No progress"
    is    "$act: the rest of next/ drains"   "$(n_in review)" "2"
    is    "$act: next/ is empty"             "$(n_in next)" "0"
done
setup 100 101
out="$(STUB_GONE="100:delete" run_loop)"
has   "says the task is gone"                "$out" "100-item.md is gone from docs/tasks/ (removed during its run)"
has   "counts it as failed"                  "$out" "Failed:    1"
setup 100 101
out="$(STUB_GONE="100:done" run_loop)"
has   "done/ counts as completed"            "$out" "Completed: 2"
setup 100 101
out="$(STUB_GONE="100:backlog" run_loop)"
has   "says it left for backlog/"            "$out" "100-item.md left the sprint → backlog/"

echo "Test 9: loop resumes a task that stalls mid-run, through work"
for mode in serial --parallel; do
    setup 100 101
    if [ "$mode" = serial ]; then
        out="$(STUB_STALL=300 _SPRINTBIAS_STALL_EVERY=0 run_loop)"
    else
        out="$(STUB_STALL=300 _SPRINTBIAS_STALL_EVERY=0 run_loop --parallel)"
    fi
    has   "$mode: stall line"               "$out" "↻ #300 stalled (no live run, untouched"
    is    "$mode: resumed once"             "$(grep -cF "↻ #300 stalled" <<<"$out")" "1"
    is    "$mode: it lands"                 "$([ -f "$SANDBOX/docs/tasks/review/300-item.md" ] && echo review)" "review"
    is    "$mode: doing/ is empty"          "$(n_in doing)" "0"
done

echo ""
echo "=== $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ]
