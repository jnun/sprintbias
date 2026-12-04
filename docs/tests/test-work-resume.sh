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
#   5. Mid-run (task 586): a doing/ task that stalls while the run goes is
#      resumed once (sequential and parallel); one that stalls again is
#      stamped failed "stalled twice"; a crew claim is named, not resumed; a
#      task outside the scope, a person task, a run hold, a fresh file and a
#      task this run is running are left alone; STALL_MIN comes from config
#      (default 15, a malformed value reads 15); the check waits a minute; a
#      hand claim moved in mid-run reads fresh (#602: the claim clock).
#
# Run cleanup, WORK_TIMEOUT, the landing path and the attempt limit
# (Tests 6–9) live in test-work-landing.sh.
#
# Sandboxed in a temp dir with a stub CLI; no live AI.
# Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$REPO/docs/sprintbias/scripts/work.sh"
PIPE="$REPO/docs/sprintbias/scripts/pipeline.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

SANDBOX=""
LIVE=""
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
#   slow   — backdates its own file, then takes 3 s (a task this run holds)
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
  slow)   touch -t 202601010000 "$f"; sleep 3; printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  silent) ;;
  # wrote:N — ## Completed with a proof line, then exit N; bare:N — ## Completed
  # with no proof line (work's proof runs its **Tests**), then exit N.
  wrote:*) printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"; brc="${STUB_200#*:}" ;;
  bare:*)  printf '\n## Completed\n\n**Summary**: built it.\n' >> "$f"; brc="${STUB_200#*:}" ;;
esac
# The JSON result: REVIEW once ## Completed is written (#694).
r=""; grep -qs '^## Completed' "$f" && r=REVIEW
# STUB_AFTER="ID:CMD" runs CMD once task ID's run is done (mid-run scenery).
if [ -n "${STUB_AFTER:-}" ] && [ "$id" = "${STUB_AFTER%%:*}" ]; then eval "${STUB_AFTER#*:}"; fi
[ "${brc:-0}" = 0 ] || exit "$brc"
. "$STUB_LIB" --stub; stub_end ${r:-}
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
        SPRINTBIAS_BREAK="${T_BREAK:-off}" bash "$WORK" "$@" 2>&1) || true
}
run_pipe() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 bash "$PIPE" --no-break "$@" 2>&1) || true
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

# stall ID [MIN_AGO] [EXTRA_META] — a doing/ task, unchanged for MIN_AGO
# minutes (default: since 2026-01-01), as a dead claim leaves it.
stall() {
    local f="$SANDBOX/docs/tasks/doing/$1-item.md" ts
    printf '# Task %s: Item %s\n\n%s\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$1" "$1" "${3:-}" > "$f"
    if [ -n "${2:-}" ]; then
        ts="$(date -v-"$2"M +%Y%m%d%H%M 2>/dev/null || date -d "-$2 min" +%Y%m%d%H%M)"
    else
        ts=202601010000
    fi
    touch -t "$ts" "$f"
}
# A stall that appears mid-run: task 100's run leaves the claim behind.
mid() { printf '100:SANDBOX="%s"; source "%s/stall.sh" && %s' "$SANDBOX" "$SANDBOX" "$1"; }
mkstall_lib() { declare -f stall > "$SANDBOX/stall.sh"; }
export _SPRINTBIAS_STALL_EVERY=0
# touch -t backdates the modified time only; the claim clock also reads the
# changed time (now), so the stall fixtures read the modified time alone.
export _SPRINTBIAS_CLAIM_MTIME=1

echo "Test 5: work resumes a doing/ task that stalls mid-run, once"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" run_work)"
has "sequential: one stall line" "$out" "↻ #300 stalled (no live run, untouched"
has "…names the resume" "$out" "— resuming"
is  "sequential: run once" "$(ncalls 300)" "1"
is  "sequential: lands in review/" "$(where 300)" "review"
is  "next/ still runs" "$(where 101)" "review"
setup; mkstall_lib
task next 100
out="$(STUB_AFTER="$(mid 'stall 300')" run_work --jobs 2)"
has "parallel: stall line" "$out" "↻ #300 stalled (no live run, untouched"
is  "parallel: run once" "$(ncalls 300)" "1"
is  "parallel: lands in review/" "$(where 300)" "review"

echo "Test 5b: many stalled at once each resume once; ## Completed moves on"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300; stall 301; stall 302; printf "\n## Completed\n\n- done\n" >> docs/tasks/doing/302-item.md; touch -t 202601010000 docs/tasks/doing/302-item.md')" run_work)"
is  "300 run once" "$(ncalls 300)" "1"
is  "301 run once" "$(ncalls 301)" "1"
is  "both land" "$(where 300)$(where 301)" "reviewreview"
is  "302 with ## Completed: never run" "$(ncalls 302)" "0"
is  "302 moves on to review/" "$(where 302)" "review"
has "302 named" "$out" "#302 stalled with ## Completed → docs/tasks/review/"

echo "Test 5c: a task that stalls again is stamped failed, not resumed a third time"
setup; mkstall_lib
task next 100; task next 101
printf '**Depends on**: 300\n' >> "$SANDBOX/docs/tasks/next/101-item.md"
stall 300
# 300 is resumed at the start and stops short (incomplete); 100's run then
# leaves it unstamped and unchanged again, as an abandoned claim would.
strip='awk "/^## Outcome/{s=1;next} s&&/^## /{s=0} !s" docs/tasks/doing/300-item.md > t.tmp && mv t.tmp docs/tasks/doing/300-item.md && touch -t 202601010000 docs/tasks/doing/300-item.md'
out="$(STUB_300=silent STUB_AFTER="100:$strip" run_work)"
is  "run plus its nudge, then never again" "$(ncalls 300)" "2"
has "stalled twice named" "$out" "#300 stalled twice"
has "stamped failed" "$(cat "$SANDBOX/docs/tasks/doing/300-item.md")" "**Result**: failed"
has "…with the reason" "$(cat "$SANDBOX/docs/tasks/doing/300-item.md")" "**Reason**: stalled twice"
has "run summary names it" "$out" "Why:   stalled twice"
is  "one recap entry for it" "$(grep -c '300-item.md  \[' <<<"$out")" "1"
has "its dependent names it as the hold" "$out" "failed: stalled twice"
is  "dependent waits in next/" "$(where 101)" "next"

echo "Test 5d: a crew claim is reported, not resumed"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid "stall 300 '' '**Crew**: nobody586
**Plan**: 7'")" run_work)"
has "crew line" "$out" "▸ #300 stalled (crew: nobody586) — left to the crew; ./sprint.sh plan check 7"
is  "crew line once" "$(grep -c '#300 stalled (crew' <<<"$out")" "1"
is  "never run" "$(ncalls 300)" "0"
is  "left in doing/" "$(where 300)" "doing"

echo "Test 5e: left alone — out of scope, person task, run hold, fresh file, empty"
setup; mkstall_lib
task next 100; task next 101
: > "$SANDBOX/docs/tasks/doing/README.md"
out="$(run_work)"
lacks "empty doing/ (a README): no stall line" "$out" "stalled"
setup; mkstall_lib
task next 100
out="$(STUB_AFTER="$(mid 'stall 300')" run_work 100)"
is  "work N: a task outside its chain is left" "$(ncalls 300)" "0"
lacks "…silently" "$out" "#300 stalled"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid "stall 300 '' '**Owner**: human'")" run_work)"
is  "person task left" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" _SPRINTBIAS_RUN_HOLD="300-item.md" run_work)"
is  "run hold left" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300 5')" run_work)"
is  "untouched 5m (< 15): left" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_100=slow run_work --jobs 2)"
is  "a task this run is running is never resumed" "$(ncalls 100)" "1"
lacks "…and never reads stalled" "$out" "#100 stalled"

echo "Test 5f: STALL_MIN — config key, env override, malformed reads 15"
setup; mkstall_lib
task next 100; task next 101
printf 'STALL_MIN=30\n' > "$SANDBOX/cfg"
out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" run_work)"
is  "config STALL_MIN=30: 20m is not stalled" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" SPRINTBIAS_STALL_MIN=10 run_work)"
is  "env SPRINTBIAS_STALL_MIN=10 wins: resumed" "$(ncalls 300)" "1"
# Round trips: a config line as people write it still reads 30 (#586 breaker).
for cfg_min in '30 # minutes' $'30\r' '"30"'; do
    setup; mkstall_lib
    task next 100; task next 101
    printf 'STALL_MIN=%s\n' "$cfg_min" > "$SANDBOX/cfg"
    out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" run_work)"
    is  "config STALL_MIN=$(printf '%q' "$cfg_min") reads 30: 20m is not stalled" "$(ncalls 300)" "0"
done
for bad_min in 1d ""; do
    setup; mkstall_lib
    task next 100; task next 101
    printf 'STALL_MIN=%s\n' "$bad_min" > "$SANDBOX/cfg"
    out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" run_work)"
    is  "STALL_MIN='$bad_min' reads 15: 20m resumed" "$(ncalls 300)" "1"
done

echo "Test 5g: the check runs at most once a minute"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" _SPRINTBIAS_STALL_EVERY=60 run_work)"
is  "a run under a minute never checks" "$(ncalls 300)" "0"
unset _SPRINTBIAS_STALL_EVERY

echo "Test 5h: breaker (#586) — huge STALL_MIN, a second run, a hand claim"
export _SPRINTBIAS_STALL_EVERY=0
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" SPRINTBIAS_STALL_MIN=99999999999999999999 run_work)"
lacks "STALL_MIN past 9 digits: no shell error" "$out" "integer expression expected"
is  "…and reads never: left" "$(ncalls 300)" "0"
# Again: the next run gives a stalled-twice task one fresh start-of-run try.
setup; mkstall_lib
task next 100
stall 300
strip='awk "/^## Outcome/{s=1;next} s&&/^## /{s=0} !s" docs/tasks/doing/300-item.md > t.tmp && mv t.tmp docs/tasks/doing/300-item.md && touch -t 202601010000 docs/tasks/doing/300-item.md'
STUB_300=silent STUB_AFTER="100:$strip" run_work >/dev/null
out="$(run_work)"
has "second run resumes it at the start" "$out" "(failed: stalled twice"
is  "…and lands it" "$(where 300)" "review"
lacks "…with no stale stamp" "$(cat "$SANDBOX/docs/tasks/review/300-item.md")" "**Result**: failed"
# A hand claim: an old task moved into doing/ mid-run (mv keeps its mtime,
# the move sets its ctime), read on the real claim clock (#602).
setup; mkstall_lib
task next 100; task next 101
task backlog 300; touch -t 202601010000 "$SANDBOX/docs/tasks/backlog/300-item.md"
out="$(STUB_AFTER="100:mv docs/tasks/backlog/300-item.md docs/tasks/doing/" _SPRINTBIAS_CLAIM_MTIME= run_work)"
is  "hand claim moved in mid-run is not resumed" "$(ncalls 300)" "0"
lacks "…and never reads stalled" "$out" "#300 stalled"
is  "…left in doing/ for its claimer" "$(where 300)" "doing"
unset _SPRINTBIAS_CLAIM_MTIME
unset _SPRINTBIAS_STALL_EVERY
echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
