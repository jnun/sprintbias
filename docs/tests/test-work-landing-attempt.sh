#!/usr/bin/env bash
# Test: work's attempt limit is silence on the stream (split from
# test-work-landing-limits.sh so each runs under a minute).
#
#   9. Task 649, Claude profile, a stub `claude` on PATH: an attempt that
#      keeps sending events runs past SPRINTBIAS_ATTEMPT_TIMEOUT and lands in
#      one attempt; one that goes silent is stopped near the limit with
#      nothing left behind, the retry line names the silence, and the
#      --resume attempt finishes; with no retries left the stopped attempt
#      exits 124.
#
# A gap under the limit, 0 is off, and C-locale mark matches:
# test-work-landing-silence.sh.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-attempt.sh ==="

echo "Test 9: the attempt limit is silence on the stream, not wall clock (#649)"
QM="sbt649-$$"
export SPRINTBIAS_KILL_GRACE=1

setup; claude_stub; task next 200
out="$(run_claude STUB_W=beat SPRINTBIAS_ATTEMPT_TIMEOUT=3)"
is  "events past the limit: the task lands" "$(where 200)" "review"
is  "…in one attempt" "$(grep -c . "$SANDBOX/docs/tmp/stub-calls")" "1"
lacks "…with no retry line" "$out" "Attempt stopped"

setup; claude_stub; task next 200
t0=$SECONDS
out="$(run_claude STUB_W=quiet:30 SPRINTBIAS_ATTEMPT_TIMEOUT=3)"
[ $((SECONDS - t0)) -lt 20 ] && ok "silence: the attempt is stopped near the limit" \
    || bad "silence: work took $((SECONDS - t0))s"
has "…the retry line names the silence" "$out" "no stream event for 3s"
has "…and resumes the session" "$out" "resuming session 5e55a0c1"
is  "…the --resume attempt runs" "$(grep -c '^resume 5e55a0c1-0000' "$SANDBOX/docs/tmp/stub-calls")" "1"
is  "…and the task lands" "$(where 200)" "review"
is  "…the stopped attempt leaves nothing behind" "$(pgrep -f "$QM" || true)" ""
is  "…no CLI process is left" "$(pgrep -f "$SANDBOX/bin/claude" || true)" ""

# The stopped attempt reads 124, a transient failure: with no retries left the
# provider call returns it.
setup; claude_stub
rc=0
(cd "$SANDBOX" && PATH="$SANDBOX/bin:$PATH" SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 \
    SPRINTBIAS_ATTEMPT_TIMEOUT=2 STUB_W=quiet:30 STUB_MARK="$QM" bash -c '
    source "$1/docs/sprintbias/lib.sh"
    sprintbias_provider_exec -p "Task file: docs/tasks/next/1-item.md" --output-format json' _ "$REPO" \
    >/dev/null 2>&1) || rc=$?
is  "silence: the stopped attempt exits 124" "$rc" "124"
is  "…and leaves nothing behind" "$(pgrep -f "$QM" || true)" ""
pkill -KILL -f "$QM" 2>/dev/null || true
unset SPRINTBIAS_KILL_GRACE

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
