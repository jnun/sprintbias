#!/usr/bin/env bash
# Test: one landing path for a finished task (split from
# test-work-landing-limits.sh so each runs under a minute).
#
#   8. One landing path (task 634): a finished task's steps run in a fixed
#      order (proof, checks, breaker), each printing one
#      pass / findings / skipped line in one format, sequential and parallel;
#      a step that hangs is stopped at BREAK_TIMEOUT with what it started and
#      one that crashes reads skipped, and the task lands in review/ either way.
#      No per-task audit (#685): no Audit step line prints, and `work --audit`
#      stops as an unknown flag.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-path.sh ==="

echo "Test 8: one landing path — fixed order, one format, a hang and a crash land the task"
# Alternation, not a multibyte bracket: a C/POSIX locale matches bytes, so
# [✓⚠·] would eat one byte of a 3-byte mark and miss every step line.
STEPRE='^  (✓|⚠|·) (Proof|Checks|Breaker): (pass|findings|skipped) — '
steps() { grep -E "$STEPRE" <<<"$1" | sed -E 's/^  [^ ]+ ([A-Za-z]+):.*/\1/' | tr '\n' ' ' | sed 's/ $//'; }
setup
guide true
task next 200
out="$(T_BREAK=on run_work)"
is  "order: proof, checks, breaker" "$(steps "$out")" "Proof Checks Breaker"
is  "format: every step line reads <mark> <Step>: <result> — <detail>" \
    "$(grep -cE "$STEPRE" <<<"$out")" "3"
has "proof: no **Tests** checks, so the step says so (#888)" "$out" "· Proof: skipped — no **Tests** checks to run"
has "checks: pass with what it found" "$out" "✓ Checks: pass — 1 passed"
has "breaker: pass with its line" "$out" "✓ Breaker: pass — 1 cases tried · 0 fixed · 0 filed · 2026-10-10 · nothing broke"
lacks "no per-task audit step" "$out" "Audit:"
lacks "no excellence step" "$out" "Excellence"
is  "lands in review/" "$(where 200)" "review"
ls "$SANDBOX"/docs/tmp/log-checks-200-item-*.json >/dev/null 2>&1 && ok "checks: its own log" || bad "checks: its own log"
is  "no landing report left behind" "$(ls -a "$SANDBOX/docs/tmp" | grep -c '^\.land-' || true)" "0"

setup
guide true
task next 200; task next 201
out="$(T_BREAK=on SPRINTBIAS_PROGRESS_SECS=0 run_work --jobs 2)"
is  "parallel: the same order for each task" "$(steps "$out")" \
    "Proof Checks Breaker Proof Checks Breaker"
is  "parallel: both land" "$(where 200) $(where 201)" "review review"

setup
HANG="sbt634-$$"
guide "python3 -c 'import time; time.sleep(40)' $HANG"
task next 200
t0=$SECONDS
out="$(SPRINTBIAS_BREAK_TIMEOUT=2 run_work)"
has "hang: the step is stopped at the limit" "$out" "· Checks: skipped — timed out after 2s and was stopped"
if [ $((SECONDS - t0)) -lt 30 ]; then ok "hang: the run does not wait it out"; else bad "hang: the run does not wait it out ($((SECONDS - t0))s)"; fi
is  "hang: nothing it started is left" "$(pgrep -f "$HANG" || true)" ""
is  "hang: the task still lands" "$(where 200)" "review"
has "hang: the later steps still report" "$out" "· Breaker: skipped — off (--no-break or BREAK=off)"
pkill -KILL -f "$HANG" 2>/dev/null || true

setup
task next 200
out="$(T_BREAK=on STUB_BREAK=crash run_work)"
has "crash: the step reads skipped with its exit" "$out" "· Breaker: skipped — did not finish (exit 3) (log:"
is  "crash: the task still lands" "$(where 200)" "review"
lacks "crash: the queue does not read it failed" "$out" "Needs your attention"

# A plan member lands on proof and checks, then gets its own breaker like any
# task; an old BREAK=plan reads as on (#911). No AI audit step (#685).
setup
guide true
task next 200
awk 'NR == 2 { print ""; print "**Plan**: 7" } { print }' "$SANDBOX/docs/tasks/next/200-item.md" > "$SANDBOX/t.md" \
    && mv "$SANDBOX/t.md" "$SANDBOX/docs/tasks/next/200-item.md"
mkdir -p "$SANDBOX/docs/plans"; printf '# Plan 7: P\n\n## Member tasks\n\n- #200\n' > "$SANDBOX/docs/plans/7-p.md"
out="$(T_BREAK=plan run_work)"
has "plan member: checks run" "$out" "✓ Checks: pass — 1 passed"
# guards (#911): with polish retired, a plan member landed with no adversarial pass at all.
has "plan member: the breaker runs (BREAK=plan reads as on)" "$out" "✓ Breaker: pass"
lacks "plan member: never skipped as a plan member" "$out" "polish breaks the plan"
lacks "plan member: no AI audit step" "$out" "Audit:"
lacks "plan member: no read-only audit" "$out" "Read-only audit"
is  "plan member: lands in review/" "$(where 200)" "review"

# A breaker CLI that exits 1 (no start, an auth error) found nothing (#645).
setup
task next 200
out="$(T_BREAK=on STUB_BREAK=exit:1 SPRINTBIAS_RETRIES=0 run_work)"
has "exit 1: the breaker reads skipped" "$out" "· Breaker: skipped — did not finish (exit 1) (log:"
lacks "exit 1: never findings" "$out" "Breaker: findings"

# work --audit is gone (#685): it stops as an unknown flag and starts nothing.
setup
task next 200
out="$(run_work --audit)"
has  "work --audit: stops as an unknown flag" "$out" "✗ Unknown argument: --audit"
is   "work --audit: no task started" "$(where 200)" "next"
is   "work --audit: no AI session" "$(calls)" ""

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
