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
#   4. work (the whole run) leaves doing/ to work.sh: no startup re-queue to
#      next/, and a task that stops short stays in doing/, never blocked/.
#
# Mid-run stalls (Test 5): test-work-resume-stall.sh. Run cleanup,
# WORK_TIMEOUT, the landing path and the attempt limit (Tests 6–9) live in
# test-work-landing*.sh; the shared setup in lib-work-resume.sh.
#
# Sandboxed in a temp dir with a stub CLI; no live AI.
# Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-resume.sh"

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

echo "Test 2b: a session that ends early after writing ## Completed lands (#630)"
for c in "3|crashed (exit 3)" "124|timed out (WORK_TIMEOUT 7200s)" "137|stopped (signal)" "143|stopped (signal)"; do
    rc="${c%%|*}" kind="${c#*|}"
    setup
    task next 200
    task next 300
    out="$(STUB_200="wrote:$rc" run_work)"
    f="$SANDBOX/docs/tasks/review/200-item.md"
    is  "exit $rc: lands in review/" "$(where 200)" "review"
    has "exit $rc: counted completed" "$out" "▸ Done: 2 completed, 0 failed"
    has "exit $rc: Outcome names how it ended" "$(cat "$f" 2>/dev/null)" "**Reason**: session ended $kind"
    has "exit $rc: Outcome reads review" "$(cat "$f" 2>/dev/null)" "**Result**: review"
    is  "exit $rc: one Outcome" "$(grep -c '^## Outcome' "$f" 2>/dev/null)" "1"
    lacks "exit $rc: no resume hint" "$out" "./sprint.sh work 200"
    is  "exit $rc: the queue goes on" "$(where 300)" "review"
done
mktests() {  # a passing and a failing test script under the sandbox test root
    mkdir -p "$SANDBOX/docs/tests"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t-pass.sh"
    printf '#!/usr/bin/env bash\necho "boom: case 2 broke"\nexit 1\n' > "$SANDBOX/docs/tests/t-fail.sh"
}
setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-pass.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
out="$(STUB_200="bare:124" SPRINTBIAS_WORK_TIMEOUT=60 run_work)"
is  "no worker proof, Tests pass: lands" "$(where 200)" "review"
has "…work wrote the proof line" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Proof**: "
has "…the time limit is named" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "session ended timed out (WORK_TIMEOUT 60s)"

echo "Test 2c: an early end whose **Tests** fail stays in doing/, failed (#630)"
setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-fail.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
task next 300
out="$(STUB_200="bare:3" SPRINTBIAS_PROOF_RERUNS=0 run_work)"
f="$SANDBOX/docs/tasks/doing/200-item.md"
is  "stays in doing/" "$(where 200)" "doing"
has "stamped failed" "$(cat "$f")" "**Result**: failed"
has "names the failing script and the end" "$(cat "$f")" "session ended crashed (exit 3); its **Tests** failed: bash docs/tests/t-fail.sh"
has "counted failed" "$out" "0 completed, 1 failed"
has "next step resumes it" "$out" "Next: ./sprint.sh work 200"
is  "the queue stops" "$(where 300)" "next"
# Again-and-after: the next run resumes it (never sweeps it to review/), and a
# clean finish with passing Tests lands it with the failed stamp gone.
printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t-fail.sh"
out="$(STUB_200=silent run_work)"
lacks "resume: not swept as already complete" "$out" "200-item.md already has ## Completed"
is  "resume: the worker runs again" "$(ncalls 200)" "2"
is  "resume: lands" "$(where 200)" "review"
lacks "resume: failed stamp gone" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Result**: failed"

echo "Test 2d: an early end with no ## Completed stays failed, with the resume hint"
setup
task next 200
out="$(STUB_200=crash run_work)"
is  "stays in doing/" "$(where 200)" "doing"
has "stamped failed" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "**Result**: failed"
has "resume hint" "$out" "Resume: ./sprint.sh work 200"

echo "Test 2e: the parallel pool lands an early end the same way (#630)"
setup; mktests
task next 200
task next 201
printf '\n**Tests**: docs/tests/t-pass.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
out="$(STUB_200="bare:137" run_work --jobs 2)"
is  "pool: lands" "$(where 200)" "review"
has "pool: note" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "session ended stopped (signal)"
setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-fail.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
task next 201
out="$(STUB_200="bare:3" SPRINTBIAS_PROOF_RERUNS=0 run_work --jobs 2)"
is  "pool, Tests fail: stays in doing/" "$(where 200)" "doing"
has "pool, Tests fail: names the script" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "its **Tests** failed: bash docs/tests/t-fail.sh"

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

echo "Test 4: work (the whole run) leaves doing/ to work.sh"
setup
task doing 200 failed
task next 100
out="$(run_pipe)"
lacks "no startup re-queue to next/" "$out" "re-queue interrupted work"
has "work.sh resumes it first" "$out" "Resuming 1 task(s) left in docs/tasks/doing/"
is  "resumed task lands" "$(where 200)" "review"
is  "next/ task lands" "$(where 100)" "review"
setup
task next 100
out="$(STUB_100=silent run_pipe)"
is  "stopped short: still in doing/ after the run" "$(where 100)" "doing"
lacks "never swept to blocked/" "$out" "→ blocked/"
is  "blocked/ is empty" "$(ls "$SANDBOX"/docs/tasks/blocked/ | wc -l | tr -d ' ')" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
