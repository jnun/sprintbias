#!/usr/bin/env bash
# Test: what a ./sprint.sh work run costs. Stub CLI, no live AI; a throwaway
# board per section (lib-work-pipeline.sh, shared with test-work-pipeline.sh,
# split from it so the two run in parallel).
#
#   6. Cost (task 683): the reader's numbers from known session seconds, the
#      ▸ Cost: line under ▸ Sign-off and ▸ Done:, one run_cost per run, the
#      task_waiting / resume records, and the edge cases.
#
# Look-again rounds and repair rounds: test-work-cost-rounds.sh. Plan runs,
# nested sessions and work plan N: test-work-cost-plan.sh.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-cost.sh ==="

echo "Test 6: every run ends with one cost line"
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
# Polish (#683): each part floored alone read "12m waiting (3m shared files, 8m dependencies)".
eq  "the waiting split adds up to its total" "$(costline 60 0 0 0 0 230 520 | sed 's/.*· //')" \
  "12m waiting (3m shared files, 9m dependencies)"
eq  "under a minute the split stays in seconds" "$(costline 60 0 0 0 0 20 30 | sed 's/.*· //')" \
  "50s waiting (20s shared files, 30s dependencies)"
eq  "over an hour the split still adds up" "$(costline 60 0 0 0 0 3659 59 | sed 's/.*· //')" \
  "1h 1m waiting (1h 0m shared files, 1m dependencies)"
# Polish (plan 52): help work's sample read "… · 3m waiting · 1 fix task", a line the
# runner never prints (waiting above zero always carries its split).
eq  "help work's sample Cost line is one the runner prints" \
  "$(sed -n 's/^ *▸ Cost: //p' "$SB_SRC/docs/sprintbias/help/work.md")" \
  "$(costline 720 1080 5 1 0 60 120 1)"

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


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
