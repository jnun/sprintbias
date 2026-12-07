#!/usr/bin/env bash
# Test: what a ./sprint.sh work run costs, and work plan N. Stub CLI, no live
# AI; a throwaway board per section (lib-work-pipeline.sh, shared with
# test-work-pipeline.sh, split from it so the two run in parallel).
#
#   6. Cost (task 683): the reader's numbers from known session seconds, the
#      ▸ Cost: line under ▸ Sign-off and ▸ Done:, one run_cost per run, the
#      task_waiting / resume / repair records, and the edge cases.
#   6b. (#738) The run counts only the sessions it launched: a journaled
#      command a session runs (nested) journals apart; a plan run's line and
#      run_cost carry its fix-task count, status shows it.
#   7. (#686) Small tasks that share a file: the cost line's sessions drop.
#   8. (#685) One review per plan: a plan member lands on proof and checks
#      with no Audit step, `--audit` stops as unknown, and the plan's AI
#      sessions are its workers plus its one polish pass (the old --audit run
#      on this same board measured 8; without it, 4).
#   9. work plan N narrows the queue to plan N's members in next/.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-cost.sh ==="

echo "Test 6: every run ends with one cost line"
# cost END JOURNAL... -> the reader's numbers; costline WALL NUMBERS -> the line body.
cost() { bash -c 'source "$1/docs/sprintbias/lib.sh"; shift; sprintbias_run_cost "$@"' _ "$ROOT" "$@" 2>/dev/null; }
costline() { bash -c 'source "$1/docs/sprintbias/lib.sh"; shift; sprintbias_cost_line "$@"' _ "$ROOT" "$@" 2>/dev/null; }
jsessions() { cat "$B"/docs/tmp/run-*.jsonl 2>/dev/null | grep -c '"event":"session_started"' || true; }
runcost() { grep -h '"event":"run_cost"' "$B"/docs/tmp/run-*.jsonl 2>/dev/null || true; }
rcval() { runcost | tail -n 1 | sed -n "s/.*\"$1\":\"\([0-9]*\)\".*/\1/p"; }
J="$TMP/journals"; mkdir -p "$J"
# Round 1: a 600s worker; #2 waits 5m on a shared file; #3 waits on a
# dependency to the run's end (14m; its second hold is not a new wait); a
# 120s resume; one line is not JSON.
cat > "$J/r1.jsonl" <<'JSONL'
{"ts":"2026-11-27T10:00:00Z","event":"run","pid":"1"}
{"ts":"2026-11-27T10:00:00Z","event":"session_started","command":"work","step":"worker","task":"1-a.md","pid":"11"}
{"ts":"2026-11-27T10:00:00Z","event":"task_waiting","task":"2-b.md","reason":"files"}
{"ts":"2026-11-27T10:01:00Z","event":"task_waiting","task":"3-c.md","reason":"deps"}
{"ts":"2026-11-27T10:02:00Z","event":"task_waiting","task":"3-c.md","reason":"files"}
this line is not JSON
{"ts":"2026-11-27T10:05:00Z","event":"session_ended","command":"work","step":"worker","task":"1-a.md","pid":"11","exit":"0","seconds":"600"}
{"ts":"2026-11-27T10:05:00Z","event":"task_started","task":"2-b.md","mode":"parallel"}
{"ts":"2026-11-27T10:05:00Z","event":"session_started","command":"work","step":"resume","task":"2-b.md","pid":"12"}
{"ts":"2026-11-27T10:07:00Z","event":"session_ended","command":"work","step":"resume","task":"2-b.md","pid":"12","exit":"0","seconds":"120"}
{"ts":"2026-11-27T10:15:00Z","event":"run_end"}
JSONL
# Round 2: a repair session killed with no session_ended (start to run_end:
# 10m) and a 30s worker.
cat > "$J/r2.jsonl" <<'JSONL'
{"ts":"2026-11-27T10:20:00Z","event":"session_started","command":"work","step":"repair","task":"2-b.md","pid":"13"}
{"ts":"2026-11-27T10:21:00Z","event":"session_started","command":"work","step":"worker","task":"4-d.md","pid":"14"}
{"ts":"2026-11-27T10:21:30Z","event":"session_ended","command":"work","step":"worker","task":"4-d.md","pid":"14","exit":"0","seconds":"30"}
{"ts":"2026-11-27T10:30:00Z","event":"run_end"}
JSONL
# An older journal: no session or wait events.
printf '%s\n' '{"ts":"2026-11-01T10:00:00Z","event":"run","pid":"1"}' \
  '{"ts":"2026-11-01T10:00:00Z","event":"task_started","task":"1-a.md","mode":"sequential"}' > "$J/old.jsonl"
# Still open: a session with no end and no run_end counts to END (10:02 UTC).
printf '%s\n' '{"ts":"2026-11-27T10:00:00Z","event":"session_started","step":"worker","task":"5-e.md","pid":"15"}' > "$J/open.jsonl"
eq  "known seconds: each number" "$(cost 0 "$J/r1.jsonl" "$J/r2.jsonl")" "1350 4 1 1 300 840"
eq  "the line from them" "$(costline 4620 1350 4 1 1 300 840)" \
  "1h 17m wall · 22m AI in 4 sessions · 1 rerun · 1 repair round · 19m waiting (5m shared files, 14m dependencies)"
eq  "malformed: a session with no end counts to the run's end" "$(cost 1795773720 "$J/open.jsonl")" "120 1 0 0 0 0"
eq  "after: an older journal reads as zero" "$(cost 0 "$J/old.jsonl")" "0 0 0 0 0 0"
eq  "empty: no journal reads as zero" "$(cost 0 "$J/none.jsonl")" "0 0 0 0 0 0"
eq  "empty: the line" "$(costline 0 0 0 0 0 0 0)" "0m wall · 0m AI in 0 sessions · 0 reruns · 0 repair rounds · 0m waiting"
eq  "under a minute prints seconds" "$(costline 45 0 0 0 0 0 0 | cut -d' ' -f1)" "45s"

board
echo "STUB_RESUME_201=1" >> "$TMP_ENV"
out="$(run work)"
has "the cost line sits right under the sign-off line" "$(grep -A1 '▸ Sign-off' <<<"$out" | tail -n 1)" "▸ Cost: "
eq  "one cost line per run" "$(grep -c '▸ Cost:' <<<"$out")" "1"
eq  "one run_cost per run" "$(runcost | grep -c .)" "1"
eq  "sessions: every session the run started" "$(rcval sessions)" "$(jsessions)"
has "the cost line names the sessions" "$out" "AI in $(jsessions) sessions"
eq  "a resumed worker is journaled with step resume" \
  "$(cat "$B"/docs/tmp/run-*.jsonl | grep '"event":"session_started"' | grep -c '"step":"resume","task":"201-' || true)" "1"
eq  "reruns: the resume" "$(rcval reruns)" "1"
eq  "run_cost holds the reader's AI seconds" "$(rcval ai_s)" "$(cost 0 "$B"/docs/tmp/run-*.jsonl | cut -d' ' -f1)"
for _k in wall_s ai_s sessions reruns repairs wait_files_s wait_deps_s; do
  has "run_cost holds $_k" "$(runcost)" "\"$_k\":\""
done
first="$(grep '▸ Cost:' <<<"$out")"
st="$(cd "$B" && bash sprint.sh status 2>&1 || true)"
has "status shows it as Last run" "$st" "Last run: $(date -u +%Y-%m-%d) · ${first#▸ Cost: }"
sleep 1   # the second run_cost gets a later timestamp
out="$(run work)"
second="$(grep '▸ Cost:' <<<"$out")"
has "again: nothing left, no session" "$second" "0m AI in 0 sessions"
st="$(cd "$B" && bash sprint.sh status 2>&1 || true)"
has "again: status shows the second run's" "$st" "Last run: $(date -u +%Y-%m-%d) · ${second#▸ Cost: }"

# work plan N starts its backlog/ members inside the run (plan start's gate).
board
out="$(run work plan 2)"
eq  "the gate's grounding resume is journaled with step resume too" \
  "$(cat "$B"/docs/tmp/run-*.jsonl | grep '"event":"session_started"' | grep -c '"command":"plan-start","step":"resume"' || true)" "1"
eq  "reruns: the gate's resume" "$(rcval reruns)" "1"
cp "$J/old.jsonl" "$B/docs/tmp/run-work-20261101-100000-9.jsonl"
has "after: status still runs beside an older journal" "$(cd "$B" && bash sprint.sh status 2>&1 || true)" "Next: ./sprint.sh"

echo "  many: look-again rounds sum into one line"
board
echo "STUB_NEWTASK_201=500" >> "$TMP_ENV"
out="$(run work)"
eq  "many: one cost line over 4 rounds" "$(grep -c '▸ Cost:' <<<"$out")" "1"
eq  "many: one run_cost" "$(runcost | grep -c .)" "1"
eq  "many: its sessions sum every round" "$(rcval sessions)" "$(jsessions)"

echo "  repair rounds"
board
out="$(STUB_STUCK=1 run work)"
eq  "polish repair rounds start with step repair" \
  "$(cat "$B"/docs/tmp/run-*.jsonl | grep '"event":"session_started"' | grep -c '"step":"repair"' || true)" "2"
eq  "repairs: 2" "$(rcval repairs)" "2"
has "the line says 2 repair rounds" "$out" "· 2 repair rounds ·"

echo "  queue-only run, waits"
board
printf '\n**Touching:** src/same.sh\n' >> "$B/docs/tasks/next/101-thing-101.md"
printf '\n**Touching:** src/same.sh\n' >> "$B/docs/tasks/next/102-thing-102.md"
sed 's/^\*\*Depends on\*\*: none/**Depends on**: 101/' "$B/docs/tasks/next/201-thing-201.md" > "$TMP/dep.md"
mv "$TMP/dep.md" "$B/docs/tasks/next/201-thing-201.md"
out="$(run work count 3 --jobs 3 --no-break)"
has "the cost line sits right under ▸ Done:" "$(grep -A1 '▸ Done:' <<<"$out" | tail -n 1)" "▸ Cost: "
eq  "one run_cost" "$(runcost | grep -c .)" "1"
eq  "a task sharing a file is journaled waiting on files" \
  "$(cat "$B"/docs/tmp/run-*.jsonl | grep -c '"event":"task_waiting","task":"102-thing-102.md","reason":"files"' || true)" "1"
eq  "a dependent is journaled waiting on deps" \
  "$(cat "$B"/docs/tmp/run-*.jsonl | grep -c '"event":"task_waiting","task":"201-thing-201.md","reason":"deps"' || true)" "1"
eq  "run_cost waits are the reader's" "$(rcval wait_files_s) $(rcval wait_deps_s)" \
  "$(cost 0 "$B"/docs/tmp/run-*.jsonl | cut -d' ' -f5,6)"
board
out="$(run work --dry-run)"
hasnt "--dry-run prints no cost line" "$out" "▸ Cost:"
eq  "--dry-run writes no run_cost" "$(runcost | grep -c . || true)" "0"
out="$(cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" bash sprint.sh work </dev/null 2>&1 || true)"
hasnt "emit mode prints no cost line" "$out" "▸ Cost:"
eq  "emit mode writes no run_cost" "$(runcost | grep -c . || true)" "0"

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
eq  "plan: run_cost sessions are the pipeline's own (worker, polish, gate)" "$(rcval sessions)" "$(own)"
[ "$(rcval ai_s)" -lt 36000 ] && ok "plan: the nested 10 hours stay out of ai_s" || bad "plan: nested hours counted (ai_s $(rcval ai_s))"
has "plan: the polish pass still counts" "$(cat "$B"/docs/tmp/run-work-*.jsonl)" '"command":"polish"'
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
has "the plan's one polish pass reviews both members" "$out" "Polish plan 1:"
# Before #685 the same run with --audit cost 8 sessions (2 workers, 2 audit
# sessions per member, the polish pass); now: 2 workers + the polish pass.
eq  "sessions: the workers plus the one polish pass (cost line)" "$(sessions_in "$out")" "4"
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
WORK="$REPO/docs/sprintbias/scripts/work.sh"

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
source "$REPO/docs/sprintbias/lib.sh"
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
