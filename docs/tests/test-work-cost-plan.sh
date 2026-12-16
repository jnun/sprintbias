#!/usr/bin/env bash
# Test: what a plan's ./sprint.sh work run costs, and work plan N (split from
# test-work-cost.sh so each runs under a minute). Stub CLI, no live AI; a
# throwaway board per section (lib-work-pipeline.sh).
#
#   6b. (#738) The run counts only the sessions it launched: a journaled
#      command a session runs (nested) journals apart; a plan run's line and
#      run_cost carry its fix-task count, status shows it.
#   7. (#686) Small tasks that share a file: the cost line's sessions drop.
#   8. (#685) One review per plan: a plan member lands on proof and checks
#      with no Audit step, `--audit` stops as unknown, and the plan's AI
#      sessions are its workers plus each member's landing breaker (the old
#      --audit run on this same board measured 8; now 4).
#   9. work plan N narrows the queue to plan N's members in next/.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-cost-plan.sh ==="
# cost END JOURNAL... -> the reader's numbers; costline WALL NUMBERS -> the line body.
cost() { bash -c 'source "$1/docs/sprintbias/lib.sh"; shift; sprintbias_run_cost "$@"' _ "$ROOT" "$@" 2>/dev/null; }
costline() { bash -c 'source "$1/docs/sprintbias/lib.sh"; shift; sprintbias_cost_line "$@"' _ "$ROOT" "$@" 2>/dev/null; }
jsessions() { cat "$B"/docs/tmp/run-*.jsonl 2>/dev/null | grep -c '"event":"session_started"' || true; }
runcost() { grep -h '"event":"run_cost"' "$B"/docs/tmp/run-*.jsonl 2>/dev/null || true; }
rcval() { runcost | tail -n 1 | sed -n "s/.*\"$1\":\"\([0-9]*\)\".*/\1/p"; }

echo "Test 6b: only the run's own sessions count; a plan run counts its fix tasks (task 738)"
# A worker session runs a nested command that journals a 10-hour AI session,
# the way a test suite on a stub CLI or a nested chat did.
cat > "$TMP/nested.sh" <<'NESTED'
source docs/sprintbias/lib.sh
sprintbias_journal session_started command nested step worker task 9-nested.md pid 99
sprintbias_journal session_ended command nested step worker task 9-nested.md pid 99 exit 0 seconds 36000
NESTED
printf '[ "$step" = worker ] && bash %q\n' "$TMP/nested.sh" > "$TMP/nest-hook"
own() { cat "$B"/docs/tmp/run-work-*.jsonl 2>/dev/null | grep -c '"event":"session_started"' || true; }
nested() { cat "$B"/docs/tmp/run-nested-*.jsonl 2>/dev/null | grep -c '"event":"session_started"' || true; }
# fixes ID FOLDER PLAN TARGET -> a task with **Fixes**: #TARGET
fixes() { mk "$1" "$2" "$3"; sed -i.b "s/^\*\*Depends on\*\*: none/&\n**Fixes**: #$4/" "$B/docs/tasks/$2/$1-thing-$1.md"; rm -f "$B/docs/tasks/$2/$1-thing-$1.md.b"; }
board
echo "STUB_HOOK=$TMP/nest-hook" >> "$TMP_ENV"
out="$(run work 201 --no-break)"
[ "$(nested)" -ge 1 ] && ok "queue: the nested command journaled on its own" || bad "queue: the nested command journaled on its own (got $(nested))"
eq  "queue: run_cost sessions are the run's own" "$(rcval sessions)" "$(own)"
[ "$(rcval ai_s)" -lt 36000 ] && ok "queue: the nested 10 hours stay out of ai_s" || bad "queue: nested hours counted (ai_s $(rcval ai_s))"
[ "$(own)" -ge 1 ] && ok "queue: the worker still counts" || bad "queue: the worker still counts"
hasnt "queue: a run with no plan prints no fix-task count" "$(grep '▸ Cost:' <<<"$out")" "fix task"
hasnt "queue: run_cost holds no fix_tasks" "$(runcost)" "fix_tasks"
board
echo "STUB_HOOK=$TMP/nest-hook" >> "$TMP_ENV"
fixes 401 done 1 101; fixes 402 done 1 102; fixes 403 backlog 2 301
printf '**Fixes**: none\n' >> "$B/docs/tasks/next/101-thing-101.md"
out="$(run work plan 1)"
[ "$(nested)" -ge 1 ] && ok "plan: the nested command journaled on its own" || bad "plan: the nested command journaled on its own"
eq  "plan: run_cost sessions are the pipeline's own (worker, breaker, gate)" "$(rcval sessions)" "$(own)"
[ "$(rcval ai_s)" -lt 36000 ] && ok "plan: the nested 10 hours stay out of ai_s" || bad "plan: nested hours counted (ai_s $(rcval ai_s))"
has "plan: each member's breaker counts" "$(cat "$B"/docs/tmp/run-work-*.jsonl)" '"step":"breaker"'
has "plan: the Cost line ends with the fix-task count (done/ counts, plan 2's does not)" \
  "$(grep '▸ Cost:' <<<"$out")" "waiting · 2 fix tasks"
eq  "plan: run_cost carries fix_tasks" "$(rcval fix_tasks)" "2"
st="$(cd "$B" && bash sprint.sh status 2>&1 || true)"
has "plan: status's Last run line shows it" "$st" "· 2 fix tasks"
eq  "one fix task reads singular" "$(costline 60 0 0 0 0 0 0 1 | sed 's/.*· //')" "1 fix task"
board
rm -f "$B"/docs/tasks/review/*.md
out="$(run work plan 1 --no-break)"
has "plan with none: · 0 fix tasks" "$(grep '▸ Cost:' <<<"$out")" "· 0 fix tasks"

echo "Test 7: small tasks that share a file cost fewer sessions (task 686)"
# small_board [SIZE] -> four tasks on src/same.sh in plan 1, with **Size**: SIZE
small_board() {
  board; rm -f "$B"/docs/tasks/*/[0-9]*.md
  printf '# Plan 1: One\n\n**Status:** STARTED\n\n## Goal\n\nG\n\n## Member tasks\n\n' > "$B/docs/plans/1-one.md"
  for i in 501 502 503 504; do
    mk "$i" next 1; f="$B/docs/tasks/next/$i-thing-$i.md"
    awk -v s="${1:-}" 'NR == 2 && s != "" { print ""; print "**Size**: " s } { print }' "$f" > "$f.t" && mv "$f.t" "$f"
    printf '\n## Grounding\n\n**Touching:** src/same.sh\n' >> "$f"; echo "- #$i — t" >> "$B/docs/plans/1-one.md"
  done
}
sessions_in() { grep '▸ Cost:' <<<"$1" | sed -n 's/.* AI in \([0-9]*\) session.*/\1/p'; }
small_board
out="$(run work plan 1 --no-break)"; before="$(sessions_in "$out")"
small_board small
out="$(run work plan 1 --no-break)"; after="$(sessions_in "$out")"
eq  "before: four tasks, four worker sessions (cost line)" "$before" "4"
eq  "after: **Size**: small on one file, one session (cost line)" "$after" "1"
eq  "after: all four land in review/" "$(ls "$B/docs/tasks/review" | grep -c '^50[1-4]-')" "4"

echo "Test 8: one review pass per plan, no per-task audit (task 685)"
board
out="$(run work plan 1)"
eq  "both members land" "$(ls "$B/docs/tasks/review" | grep -c '^10[12]-')" "2"
hasnt "no Audit step line for any member" "$out" "Audit:"
# guards (#911): plan members skipped the landing breaker once polish retired.
eq  "each member gets its own breaker at landing" "$(grep -c '✓ Breaker: pass' <<<"$out")" "2"
hasnt "no polish pass" "$out" "Polish plan"
# Before #685 the same run with --audit cost 8 sessions (2 workers, 2 audit
# sessions per member, the polish pass); now: 2 workers + 2 breakers.
eq  "sessions: the workers plus one breaker each (cost line)" "$(sessions_in "$out")" "4"
eq  "the cost line counts every session the run started" "$(sessions_in "$out")" "$(jsessions)"
board
out="$(run work plan 1 --audit)"
has "--audit stops as an unknown flag" "$out" "Unknown argument: --audit"
eq  "--audit starts no session" "$(jsessions)" "0"

# ══════════════════════════════════════════════════════════════════════
# Test: `work plan N` narrows the queue to plan N's members in next/; every
# other next/ task stays put, ungated and unworked. Pre-AI paths only.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.
# ══════════════════════════════════════════════════════════════════════
echo "=== work-plan ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -euo pipefail

PASS=0
FAIL=0
REPO="$ROOT"
WORK="$SB_SRC/docs/sprintbias/scripts/work.sh"

BOARD=$(mktemp -d)
trap 'rm -rf "$BOARD"' EXIT
mkdir -p "$BOARD/docs/tasks/"{backlog,next,doing,blocked,review,done} "$BOARD/docs/plans" \
  "$BOARD/docs/sprintbias" "$BOARD/docs/tmp"
cd "$BOARD"

for id in 7101 7102; do
  printf '# Task %s: probe\n\n**Status: READY**\n\nBody.\n' "$id" > "docs/tasks/next/$id-probe.md"
done
printf '# Plan 71: probe\n\n- #7102 — probe\n' > docs/plans/71-probe.md
printf '# Plan 72: empty\n\n- #7199 — not in next\n' > docs/plans/72-empty.md

assert_eq() {
  if [ "$2" = "$3" ]; then echo "  PASS: $1"; PASS=$((PASS + 1))
  else echo "  FAIL: $1 (expected '$2', got '$3')"; FAIL=$((FAIL + 1)); fi
}
assert_contains() {
  if grep -qF "$3" <<<"$2"; then echo "  PASS: $1"; PASS=$((PASS + 1))
  else echo "  FAIL: $1 (expected '$3' in '$2')"; FAIL=$((FAIL + 1)); fi
}
run() { set +e; out="$(bash "$WORK" "$@" 2>&1 </dev/null)"; rc=$?; set -e; }

echo "=== work plan N ==="

# The queue helper, pulled verbatim from work.sh (and _routed_to from work-lib.sh): only plan 71's member queues.
# shellcheck source=/dev/null
source "$SB_SRC/docs/sprintbias/lib.sh"
eval "$(awk '/^_queue_files\(\) \{/{g=1} g{print} g&&/^\}/{exit}' "$WORK")"
eval "$(awk '/^_routed_to\(\) \{/{g=1} g{print} g&&/^\}/{exit}' "$(dirname "$WORK")/work-lib.sh")"
NEXT_DIR=docs/tasks/next PLAN_ID=71 _PLAN_MEMBERS=" 7102 "
assert_eq "plan 71 queues only its member" "docs/tasks/next/7102-probe.md" "$(_queue_files)"
PLAN_ID=""
assert_eq "no plan queues all of next/" "2" "$(_queue_files | wc -l | tr -d ' ')"

run plan 72
assert_eq "a plan with nothing in next/ exits 0" "0" "$rc"
assert_contains "…and points at plan check" "$out" "plan check 72"
assert_eq "other next/ tasks stay put" "2" "$(ls docs/tasks/next | wc -l | tr -d ' ')"

run plan 79
assert_eq "an unknown plan exits 1" "1" "$rc"
run plan
assert_eq "plan without a number exits 1" "1" "$rc"
run plan 71 7101
assert_eq "a plan and a task id together exit 1" "1" "$rc"

# A member in backlog/ brings plan start in first (emit mode: no live AI).
printf '# Task 7301: probe\n\n**Depends on**: none\n\nBody.\n' > docs/tasks/backlog/7301-probe.md
printf '# Plan 73: backlog\n\n**Status:** READY\n\n- #7301 — probe\n' > docs/plans/73-backlog.md
SPRINTBIAS_MODE=emit run plan 73
assert_eq "a backlog member exits 0 after the emitted start" "0" "$rc"
assert_contains "…says it starts the plan first" "$out" "starting it first"
assert_contains "…and hands back the re-run" "$out" "work plan 73"
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
