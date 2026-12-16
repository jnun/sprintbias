#!/usr/bin/env bash
# Test: silence under work's attempt limit, and C-locale step marks (split
# from test-work-landing-limits.sh so each runs under a minute).
#
#   9. Task 649, Claude profile, a stub `claude` on PATH: a gap under the
#      limit is never stopped (each event resets the clock); 0 is off.
#  10. C-locale mark matches (#687 breaker): under LC_ALL=C, STEPRE finds each
#      step mark and the old multibyte bracket misses; the Linux guide names
#      the C/POSIX locale class; product code holds no live multibyte mark
#      bracket.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-silence.sh ==="

echo "Test 9: a gap under the attempt limit is never stopped; 0 is off (#649)"
QM="sbt649-$$"
export SPRINTBIAS_KILL_GRACE=1

setup; claude_stub; task next 200
out="$(run_claude STUB_W=gap SPRINTBIAS_ATTEMPT_TIMEOUT=3)"
is  "a 2 s gap under a 3 s limit: never stopped" "$(grep -c . "$SANDBOX/docs/tmp/stub-calls")" "1"
lacks "…no retry line" "$out" "Attempt stopped"
is  "…the task lands" "$(where 200)" "review"

setup; claude_stub; task next 200
out="$(run_claude STUB_W=quiet:4 SPRINTBIAS_ATTEMPT_TIMEOUT=0)"
is  "SPRINTBIAS_ATTEMPT_TIMEOUT=0: a silent attempt runs to its end" "$(grep -c . "$SANDBOX/docs/tmp/stub-calls")" "1"
lacks "…never stopped" "$out" "Attempt stopped"
is  "…the task lands" "$(where 200)" "review"
pkill -KILL -f "$QM" 2>/dev/null || true
unset SPRINTBIAS_KILL_GRACE

echo "Test 10: C-locale mark matches (#687 breaker)"
# Round trips (locales): the step-line pattern under
# LC_ALL=C, the byte-wise matching Debian's default POSIX locale gives. The old
# multibyte bracket is pinned as a miss so a regression back to it fails here.
STEPRE='^  (✓|⚠|·) (Proof|Checks|Breaker): (pass|findings|skipped) — '
OLD_STEPRE='^  [✓⚠·] (Proof|Checks|Breaker): (pass|findings|skipped) — '
for m in ✓ ⚠ ·; do
  if printf '  %s Breaker: pass — x\n' "$m" | LC_ALL=C grep -E "$STEPRE" >/dev/null; then
    ok "C: STEPRE matches $m"
  else
    bad "C: STEPRE matches $m"
  fi
done
if printf '  ✓ Breaker: pass — x\n' | LC_ALL=C grep -E "$OLD_STEPRE" >/dev/null; then
  bad "C: old multibyte bracket misses (regression)"
else
  ok "C: old multibyte bracket misses"
fi

# Round trips (docs): the Linux recipe names the C/POSIX locale class that
# made the step lines fail on Debian; a guide that only mentions set -u
# leaves the next person to rediscover it.
if grep -qE 'C(/| or )POSIX locale|POSIX locale' "$REPO/docs/guides/running-tests.md"; then
  ok "guide names the C/POSIX locale class"
else
  bad "guide names the C/POSIX locale class"
fi
# Break: a live multibyte mark bracket in product code fails under C the same
# way the old STEPRE did. Comments may name the bad form; patterns may not.
if grep -RInF --include='*.sh' -e '[✓⚠·]' -e '[✓⚠?]' -e '[✗⚠?]' \
    "$SB_SRC/docs/sprintbias/scripts" "$SB_SRC/docs/sprintbias/lib.sh" 2>/dev/null \
    | grep -vE ':[0-9]+:[[:space:]]*#' >/dev/null; then
  bad "C: product has no live multibyte mark bracket"
else
  ok "C: product has no live multibyte mark bracket"
fi


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
