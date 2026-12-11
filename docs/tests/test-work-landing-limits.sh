#!/usr/bin/env bash
# Test: work's WORK_TIMEOUT (split from test-work-landing.sh so each runs
# under a minute).
#
#   7. WORK_TIMEOUT (task 636): a session past the limit is stopped with its
#      whole tree, work prints one line naming the limit, and the task lands by
#      what it wrote (review/ with passing Tests, else doing/ failed, timed
#      out); an empty value reads 7200, 0 turns the limit off, a malformed
#      value reads 7200.
#
# One landing path (Test 8): test-work-landing-path.sh. The attempt limit and
# C-locale mark matches (Tests 9–10):
# test-work-landing-attempt.sh and test-work-landing-silence.sh. Resume and
# stall (Tests 1–5) live in test-work-resume.sh; the shared setup in
# lib-work-landing.sh.
#
# Sandboxed in a temp dir with a stub CLI; no live AI.
# Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-limits.sh ==="

echo "Test 7: a session past WORK_TIMEOUT is stopped and lands by what it wrote (#636)"
export SPRINTBIAS_KILL_GRACE=1
TO="sbt636-$$"
setup
task next 200; task next 300
t0=$SECONDS
out="$(STUB_BG="$TO" STUB_200=hang SPRINTBIAS_WORK_TIMEOUT=2 run_work)"
f="$SANDBOX/docs/tasks/doing/200-item.md"
[ $((SECONDS - t0)) -lt 30 ] && ok "timeout: work ends at the limit, not when the session would" \
    || bad "timeout: work took $((SECONDS - t0))s"
is  "timeout: the session's tree is gone" "$(pgrep -f "$TO" || true)" ""
is  "timeout: the stub CLI is gone" "$(pgrep -f "$SANDBOX/stub-cli" || true)" ""
is  "timeout: one line names the limit" \
    "$(grep -c '#200 timed out (WORK_TIMEOUT 2s) and was stopped' <<<"$out")" "1"
is  "timeout, no ## Completed: stays in doing/" "$(where 200)" "doing"
has "…stamped failed" "$(cat "$f")" "**Result**: failed"
has "…Outcome names the limit" "$(cat "$f")" "**Reason**: timed out (WORK_TIMEOUT 2s)"
has "…next step resumes it" "$out" "./sprint.sh work 200"
is  "…the queue stops" "$(where 300)" "next"
pkill -KILL -f "$TO" 2>/dev/null || true

setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-pass.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
out="$(STUB_BG="$TO" STUB_200=barehang SPRINTBIAS_WORK_TIMEOUT=2 run_work)"
is  "timeout after ## Completed, Tests pass: lands in review/" "$(where 200)" "review"
has "…the note names the limit" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" \
    "session ended timed out (WORK_TIMEOUT 2s)"
is  "…the session's tree is gone" "$(pgrep -f "$TO" || true)" ""
pkill -KILL -f "$TO" 2>/dev/null || true

# The value: empty reads 7200, 0 is off, anything else not a number reads 7200.
wt() {  # CONFIG_VALUE -> SPRINTBIAS_WORK_TIMEOUT as lib.sh reads it
    printf 'WORK_TIMEOUT=%s\n' "$1" > "$SANDBOX/cfg"
    (cd "$SANDBOX" && env -u SPRINTBIAS_WORK_TIMEOUT SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" \
        bash -c 'source "$1/docs/sprintbias/lib.sh"; printf "%s" "$SPRINTBIAS_WORK_TIMEOUT"' _ "$REPO" 2>&1)
}
setup
is  "WORK_TIMEOUT empty reads 7200" "$(wt '')" "7200"
is  "WORK_TIMEOUT=0 reads 0 (off)" "$(wt 0)" "0"
is  "WORK_TIMEOUT=2h reads 7200, no error" "$(wt 2h)" "7200"
is  "WORK_TIMEOUT=-5 reads 7200, no error" "$(wt -5)" "7200"
task next 200
out="$(STUB_200=slow SPRINTBIAS_WORK_TIMEOUT=0 run_work)"
is  "WORK_TIMEOUT=0: a 3 s session runs to its end" "$(where 200)" "review"
lacks "…and is never stopped" "$out" "timed out"
setup
task next 200
out="$(STUB_200=slow SPRINTBIAS_WORK_TIMEOUT=abc run_work)"
is  "WORK_TIMEOUT=abc: the default applies, the session lands" "$(where 200)" "review"
lacks "…with no shell error" "$out" "integer expression expected"
unset SPRINTBIAS_KILL_GRACE

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
