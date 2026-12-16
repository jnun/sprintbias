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
#   10. A session that ends its turn while a tool command it started still
#      runs is a wait (task 920): the run lets the command finish and resumes
#      the session with its exit code and output tail, so the task lands in
#      one run; every other end stops the session's jobs; a fourth wait holds
#      the task in doing/. These wait cases live here, beside the resumes.
#
#   0. The suite's waits: wait_for (lib-work-stub.sh) ends an event that never
#      comes at its cap with one line naming it; this script and its two libs
#      wait only through it, with no polling loop or fixed sleep of their own.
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

echo "Test 0: waits end on events, and a missing event ends at its cap"
# Guards: a wait on a file that never comes hung the script, or passed silently.
d="$(mktemp -d)"
t0=$SECONDS; rc=0
line="$(wait_for 1 test -f "$d/never" 2>&1)" || rc=$?
rmdir "$d"
is  "cap: the wait returns non-zero" "$rc" "1"
is  "cap: one line names the event" "$line" "  wait_for: no event after 1s: test -f $d/never"
# A hang never ends; 60 s past a 1 s cap is a margin a loaded machine meets (#987).
[ $((SECONDS - t0)) -lt 60 ] && ok "cap: ends at its cap, never a hang" || bad "cap: took $((SECONDS - t0))s"
rc=0; wait_for 1 true || rc=$?
is  "an event already there returns at once, 0" "$rc" "0"
# own_waits FILE -> each line of FILE that waits on its own: a sleep the shell
# runs in the foreground (a fixed sleep, or a polling loop's). Stub scripts the
# file writes (heredoc bodies, printf lines, quoted script lines), comments and
# a backgrounded sleep (a live process to test against) are left out.
own_waits() {
    awk '
        hd != "" { if ($0 ~ "^" hd "$") hd = ""; next }
        /^[[:space:]]*(#|printf |")/ { next }
        match($0, /<<-?\047?[A-Za-z_]+\047?/) { hd = substr($0, RSTART, RLENGTH); gsub(/[<\047-]/, "", hd) }
        /sleep [^;|]*[^&>]&([^&]|$)/ { next }
        /(^|[;&|({]|do|then|else)[[:space:]]*sleep [0-9$"][^;&|)#<>]*($|;|\)|&&|\|\||[0-9]*[<>]|#)/ { print FILENAME ":" FNR ": " $0 }
    ' "$@"
}
# Guards: a fixed sleep or private poll loop came back and a busy machine failed the check again.
own="$(own_waits "$REPO/docs/tests/lib-work-resume.sh" "$REPO/docs/tests/lib-work-parallel.sh" "$REPO/docs/tests/test-work-resume.sh")"
is  "the three files wait only through wait_for" "$own" ""
probe="$(mktemp)"
printf 'for i in 1 2; do sleep 0.1; done\nwhile x; do\n  sleep 1\ndone\nsleep 2\nsleep 30 & P=$!\nsleep 60 >/dev/null 2>&1 & P=$!\n# sleep 3\n' > "$probe"
is  "…the check sees a poll loop and a fixed sleep" "$(own_waits "$probe" | wc -l | tr -d ' ')" "3"
# Guards (breaker): a fixed wait written with || true, a redirect, a quoted
# count or a trailing comment slipped past the check.
printf 'sleep 1 || true\nsleep 0.5 && x\nsleep "$n"\ndo sleep 0.2 2>/dev/null; done\n  sleep 2   # settle\n' > "$probe"
is  "…and sees a fixed sleep with ||, &&, a redirect, a quoted count or a comment" "$(own_waits "$probe" | wc -l | tr -d ' ')" "5"
rm -f "$probe"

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
# Again-and-after: the next run proves it first (never sweeps it to review/
# unproven); with its Tests now passing it lands with no new session and the
# failed stamp gone (#966).
printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t-fail.sh"
out="$(STUB_200=silent run_work)"
lacks "resume: not swept as already complete" "$out" "200-item.md already has ## Completed"
is  "resume: the proof passes, so no worker runs again" "$(ncalls 200)" "1"
is  "resume: lands" "$(where 200)" "review"
has "resume: …with a fresh Proof line" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Proof**: "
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
# The journal's pid reads as work only once the child runs fake-work.sh.
wait_for 10 eval 'ps -p "$LIVE" -o args= | grep -q fake-work' || true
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

echo "Test 10: a worker waiting on its own command lands in one run (#920)"
export SPRINTBIAS_KILL_GRACE=1
jobs_left() { pgrep -f "$SBT" 2>/dev/null || true; }
events() { cat "$SANDBOX"/docs/tmp/run-work-*.jsonl 2>/dev/null | grep -F "\"event\":\"$1\"" || true; }
# Guards: a worker backgrounds its slow test and ends its turn; the run used to
# stop the test and resume with a nudge, which started the suite again.
setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-pass.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
out="$(STUB_200=wait:3:4 run_work)"
f="$SANDBOX/docs/tasks/review/200-item.md"
is  "wait: lands in review/ in one run" "$(where 200)" "review"
has "wait: with its Proof line" "$(cat "$f" 2>/dev/null)" "**Proof**: "
is  "wait: the session and one resume" "$(ncalls 200)" "2"
p2="$(cat "$SANDBOX/docs/tmp/stub-prompt-200-2" 2>/dev/null)"
has "wait: the resume gets the exit code" "$p2" "Exit code: 4"
has "wait: the resume gets the output tail" "$p2" "job tail $SBT"
has "wait: the resume names the command" "$p2" "Command: : $SBT; while kill -0"
has "wait: the resume carries the wait rule" "$p2" "poll a background run in this turn until it exits"
has "wait: the run says it waited" "$out" "ended its turn while its command ran; the run waited"
lacks "wait: no nudge resume" "$out" "resuming it once to finish"
ev="$(events proof_waiting)"
has "wait: a proof_waiting event names the task" "$ev" '"task":"200-item.md"'
has "wait: …the exit code" "$ev" '"exit":"4"'
grep -qE '"seconds":"[2-9]"' <<<"$ev" && ok "wait: …and the seconds it waited" || bad "wait: …and the seconds it waited (got: $ev)"
is  "wait: the command was left to finish, nothing outlives the run" "$(jobs_left)" ""

# Guards: a CLI that stays up after its result is stopped alone by the result
# watch; its command still finishes and the resume gets the result.
setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-pass.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
# The CLI stays up 600 s here, so a run that waited it out ends minutes late
# and 120 s is a margin a loaded machine meets (#987).
sed 's/sleep 30$/sleep 600/' "$SANDBOX/stub-cli" > "$SANDBOX/stub-cli.t" && mv "$SANDBOX/stub-cli.t" "$SANDBOX/stub-cli" && chmod +x "$SANDBOX/stub-cli"
is  "wait, CLI stays up: it stays 600 s" "$(grep -c 'STUB_STAY.*sleep 600$' "$SANDBOX/stub-cli")" "1"
t0=$SECONDS
out="$(STUB_200=wait:1:0 STUB_STAY=1 run_work)"
is  "wait, CLI stays up: lands in review/" "$(where 200)" "review"
has "wait, CLI stays up: the resume gets the exit code" "$(cat "$SANDBOX/docs/tmp/stub-prompt-200-2" 2>/dev/null)" "Exit code: 0"
[ $((SECONDS - t0)) -lt 120 ] && ok "wait, CLI stays up: the CLI was stopped, not waited out" || bad "wait, CLI stays up: took $((SECONDS - t0))s"
is  "wait, CLI stays up: nothing outlives the run" "$(jobs_left)" ""

# Guards: every other end still stops what the session started.
for c in done crash; do
    setup
    task next 200
    out="$(STUB_200="job:$c" run_work)"
    is  "job:$c: no wait" "$(events proof_waiting)" ""
    is  "job:$c: no stub job outlives the run" "$(jobs_left)" ""
done
is  "job:crash: stamped failed" "$(grep -c '\*\*Result\*\*: failed' "$SANDBOX/docs/tasks/doing/200-item.md")" "1"
setup
task next 200
t0=$SECONDS
# The job runs 600 s, so a run that waited it out ends minutes late (#987).
out="$(STUB_200=waitall:600 SPRINTBIAS_WORK_TIMEOUT=4 run_work)"
is  "WORK_TIMEOUT: a wait stops at the time limit" "$(where 200)" "doing"
has "WORK_TIMEOUT: named as timed out" "$out" "timed out (WORK_TIMEOUT 4s)"
is  "WORK_TIMEOUT: no stub job outlives the run" "$(jobs_left)" ""
[ $((SECONDS - t0)) -lt 120 ] && ok "WORK_TIMEOUT: the run did not wait out the job" || bad "WORK_TIMEOUT: took $((SECONDS - t0))s"
setup
task next 200
out="$(STUB_200=fgjob run_work)"
is  "nothing running: no wait" "$(events proof_waiting)" ""
is  "nothing running: the one nudge resume" "$(ncalls 200)" "2"
has "nothing running: the resume is the nudge" "$(cat "$SANDBOX/docs/tmp/stub-prompt-200-2")" "ended without ## Completed or its JSON result"
has "nothing running: the nudge carries the wait rule" "$(cat "$SANDBOX/docs/tmp/stub-prompt-200-2")" "Ending the turn ends the session and stops every job it started."
is  "nothing running: no stub job outlives the run" "$(jobs_left)" ""
# Ctrl-C: the terminal sends INT to work's whole foreground group. Job
# control gives the run its own group; python3 restores SIGINT first, because
# a copy of this script started with & (run beside another, #1005) inherits
# SIGINT ignored, and bash cannot trap a signal ignored at its start.
setup
task next 200
set -m
(cd "$SANDBOX" && exec env SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
    SPRINTBIAS_BREAK=off STUB_200=job:hang \
    python3 -c 'import os, signal, sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(sys.argv[1], sys.argv[1:])' \
    bash "$WORK" </dev/null > "$SANDBOX/ctrl-c.out" 2>&1) &
wp=$!
set +m
wait_for 60 test -f "$SANDBOX/docs/tmp/stub-hang" || true
kill -INT -- -"$wp" 2>/dev/null || true
wait "$wp" 2>/dev/null || true
has "Ctrl-C: work says it was interrupted" "$(cat "$SANDBOX/ctrl-c.out")" "▸ Interrupted"
is  "Ctrl-C: no stub job outlives the run" "$(jobs_left)" ""

# Guards: the waits count apart from the nudge, and a worker that keeps ending
# its turn to wait is held after 3 resumes instead of looping.
setup; mktests
task next 200
out="$(STUB_200=waitonce:1 run_work)"
is  "waits apart: one wait, then the one nudge" "$(ncalls 200)" "3"
has "waits apart: the third session is the nudge" "$(cat "$SANDBOX/docs/tmp/stub-prompt-200-3")" "ended without ## Completed or its JSON result"
has "waits apart: then incomplete, as before" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "run ended with no JSON result, after one resume"
setup
task next 200
out="$(STUB_200=waitall:1 run_work)"
f="$SANDBOX/docs/tasks/doing/200-item.md"
is  "limit: the session and 3 resumes" "$(ncalls 200)" "4"
is  "limit: held in doing/" "$(where 200)" "doing"
has "limit: stamped incomplete" "$(cat "$f")" "**Result**: incomplete"
has "limit: the reason names the waits" "$(cat "$f")" "ended their turn to wait on their own commands 4 times"
is  "limit: one proof_waiting event per wait" "$(events proof_waiting | grep -c .)" "4"
has "limit: the run says it holds it" "$out" "holding it in doing/"
is  "limit: no stub job outlives the run" "$(jobs_left)" ""
out="$(STUB_200=wait:1:0 run_work)"
is  "limit: the next run resumes it, and it lands" "$(where 200)" "review"
unset SPRINTBIAS_KILL_GRACE

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
