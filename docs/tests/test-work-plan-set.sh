#!/usr/bin/env bash
# test-work-plan-set.sh: (#845) work plan N names its whole set up front, and a
# plan grows only by tasks its run files, each named; on a stub CLI with a
# throwaway board (split from test-work-plan-close-stop.sh so each runs under a
# minute in a full run).
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-plan-set.sh ==="

# guards (task 845): a plan run grew from 1 member to 12 tasks from other plans, silently.
echo "Test 12: (#845) work plan N names its whole set up front; a plan grows only by tasks its run files, each named"
board
mk 140 next 10; mk 25 backlog 3; mk 167 backlog 4
sed -i.b 's/^\*\*Depends on\*\*: none$/**Depends on**: 25, 167/' "$B/docs/tasks/next/140-thing-140.md" && rm -f "$B/docs/tasks/next/140-thing-140.md.b"
printf '# Plan 10: Ten\n\n**Status:** STARTED\n\n## Goal\n\nG\n\n## Member tasks\n\n- #140 — Thing 140\n' > "$B/docs/plans/10-ten.md"
printf '# Plan 3: Three\n\n## Goal\n\nG\n\n## Member tasks\n\n- #25 — Thing 25\n' > "$B/docs/plans/3-three.md"
printf '# Plan 4: Four\n\n## Goal\n\nG\n\n## Member tasks\n\n- #167 — Thing 167\n' > "$B/docs/plans/4-four.md"
# Past runs: worker time per task 10m, 15m, 20m (a task resumed once sums) → median 15m.
for t in a:600 b:500 b:400 c:1200; do
  printf '{"ts":"2026-11-01T00:00:00Z","event":"session_ended","step":"worker","task":"%s.md","seconds":"%s"}\n' "${t%%:*}" "${t#*:}"
done > "$B/docs/tmp/run-work-20261101-000000-1.jsonl"
echo "STUB_SPLIT_140='150:10:next 151:3:next'" >> "$TMP_ENV"
out="$(run work plan 10)"
has   "the whole set prints up front, grouped by each task's plan" "$out" "▸ This run builds 3 task(s): plan 10: #140 · prerequisites from other plans: plan 3: #25 · plan 4: #167"
has   "…with a rough time from past run journals" "$out" "rough time ~45m one at a time (past runs: ~15m a task)"
[ "$(grep -n 'This run builds' <<<"$out" | head -1 | cut -d: -f1)" -lt "$(grep -nE 'Launched|▸ Task 1/' <<<"$out" | head -1 | cut -d: -f1)" ] \
  && ok "…before any task launches" || bad "…before any task launches"
has   "a pulled prerequisite is named with its plan and the task that needs it" "$out" "#25 (plan 3), needed by #140"
has   "a follow-on this run filed for this plan joins, named with its reason" "$out" "+ #150 joins plan 10 (follow-on of #140): Rest of 140"
has   "…and its member line carries the reason" "$(cat "$B/docs/plans/10-ten.md")" "- #150 — Rest of 140 (follow-on of #140)"
has   "a follow-on for another plan is named once as left out" "$out" "↳ #140 continued as #151 (plan 3, not this run's: left out of plan 10"
hasnt "…and joins no plan" "$(cat "$B"/docs/plans/*.md)" "#151"
hasnt "prerequisites from other plans stay out of plan 10" "$(cat "$B/docs/plans/10-ten.md")" "#25"
has   "…and stay members of their own plan" "$(cat "$B/docs/plans/3-three.md")" "- #25 — Thing 25"
eq    "…and run in this run" "$(ls "$B/docs/tasks/review" | grep -cE '^(25|167|140|150)-' || true)" "4"
has   "the closing summary lists what the run added" "$out" "  Added to plans this run:
    #150 → plan 10 (follow-on of #140)"
board
out="$(run work plan 1)"
hasnt "no past journal: no rough time" "$out" "rough time"
has   "a plan with no outside prerequisite lists its own members only" "$out" "▸ This run builds 2 task(s): plan 1: #"
hasnt "…and no Added list when the run adds nothing" "$out" "Added to plans this run"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
