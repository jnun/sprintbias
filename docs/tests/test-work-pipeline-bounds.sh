#!/usr/bin/env bash
# Test: ./sprint.sh work stays in its bounds, and a batch routes each member
# (split from test-work-pipeline.sh so each runs under a minute). Stub CLI,
# no live AI; a throwaway board per section (lib-work-pipeline.sh).
#
#   5. Bounds: at most 3 look-again rounds; a second CLI crash stops the run;
#      --hours takes a whole number; work N runs the same stages on one task.
#   6. (#694) A batch session ends with one result for the batch; a member it
#      left in doing/ gets its own solo resume, and that resume's JSON result
#      routes it (REVIEW writes its ## Completed).
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline-bounds.sh ==="

echo "Test 5: bounds"
board
echo "STUB_NEWTASK_201=500" >> "$TMP_ENV"
out="$(run work)"
eq  "at most 3 look-again rounds (4 work rounds)" "$(grep -c 'Look again (round' <<<"$out")" "3"
has "the run says the next work carries on" "$out" "Still workable after 3 look-again rounds"
board
echo "STUB_FAIL_101=1" >> "$TMP_ENV"; echo "STUB_FAIL_102=1" >> "$TMP_ENV"
out="$(run work --steady)"
has "a second CLI crash stops the run" "$out" "stopped: the AI CLI crashed twice"
hasnt "no plan close after the stop" "$out" "Plan tests:"
board
# work.sh exits 130 when Ctrl-C stops it; the run ends there.
printf '#!/usr/bin/env bash\n[ -n "${_SPRINTBIAS_ARGS_ONLY:-}" ] && exit 0\necho "work round" >> "$STUB_EVENTS"\nexit 130\n' > "$B/docs/sprintbias/scripts/work.sh"
out="$(run work --steady)"
eq  "Ctrl-C in a work round ends the run: one round" "$(grep -c '^work round' "$STUB_EVENTS")" "1"
has "…named as the stop" "$out" "stopped: interrupted (Ctrl-C)"
hasnt "…with no look-again round" "$out" "Look again (round"
hasnt "…and no plan close" "$out" "Plan tests:"
out="$(run work --hours x)"
has "--hours takes a whole number" "$out" "--hours needs a whole number"
out="$(run work --hours 2 --dry-run)"
hasnt "--hours N is not read as task N when plan N exists" "$out" "No task 2"
board
out="$(run work 201)"
eq  "work N lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "work N runs the breaker on that task" "$out" "✓ Breaker: pass"
has "work N ends with the sign-off list" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
board
out="$(run work 201 --no-break)"
eq  "work N --no-break lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "…with its Proof line" "$(cat "$B/docs/tasks/review/201-thing-201.md")" "**Proof**:"
hasnt "…and no breaker" "$out" "Breaker: pass"
eq  "…and no AI step after the worker" "$(grep -vEc '^(work|session)' "$STUB_EVENTS" || true)" "0"

echo "Test 6: a batch ends with one result; a member left in doing/ is routed by its solo resume's result"
board
rm -f "$B"/docs/tasks/next/*.md "$B"/docs/tasks/backlog/*.md "$B"/docs/plans/*.md
for i in 501 502; do
  printf '# Task %s: Small %s\n\n**Size**: small\n**Plan**: none\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Grounding\n\n**Touching:** src/one.sh\n\n## Questions\n\n**Status: READY**\n' \
    "$i" "$i" > "$B/docs/tasks/next/$i-small-$i.md"
done
printf 'STUB_RESUME_502=1\nSTUB_JSONONLY_502=1\n' >> "$TMP_ENV"
out="$(run work --no-break)"
eq  "the batch prompt asks for one result" "$(grep -c 'verdict is one of: REVIEW, DECISION' "$STUB_EVENTS.batch" 2>/dev/null)" "1"
has "…for the whole batch" "$(cat "$STUB_EVENTS.batch" 2>/dev/null)" "one result for the whole batch"
eq  "one batch session, then 502's solo resume" "$(grep -c '^work-start 502 ' "$STUB_EVENTS")/$(grep -c '^work-start 501 ' "$STUB_EVENTS")" "2/1"
eq  "both land in review/" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "501-small-501.md 502-small-502.md "
has "502's ## Completed is written from its resume's result" "$(cat "$B/docs/tasks/review/502-small-502.md" 2>/dev/null)" "**Summary**: resumed alone"
hasnt "501 keeps its own record" "$(cat "$B/docs/tasks/review/501-small-501.md" 2>/dev/null)" "resumed alone"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
