#!/usr/bin/env bash
# test-work-plan-close.sh: how a work run closes its plans, on a stub CLI
# with a throwaway board per section (split from test-work-pipeline.sh so
# each stays well under run-all's per-script cap).
#   1. (#858) A work run runs the full suite once, after every polish lane of
#      every plan; nothing built polishes nothing; a plan stamped green on
#      unchanged files is skipped with one line.
#   2. (#858) A red final suite repairs only its failing scripts (routed to the
#      task whose files they name), then runs the suite once more; still red
#      files one task and stamps nothing.
#
# Stops, no suite, and plan growth: test-work-plan-close-stop.sh.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-plan-close.sh ==="

echo "Test 9: (#858) a work run runs the full suite once, after every polish lane"
# runs N -> how many times the board's suite started (each run appends a line).
runs() { grep -c . "$TMP/runs-$N" 2>/dev/null || echo 0; }
# guards: a bare work over plans 46 and 52-61 re-ran a 5-10 minute suite per plan, for hours.
board
mk 350 next 3
printf '# Plan 3: Three\n\n**Status:** STARTED\n\n## Goal\n\nG\n\n## Member tasks\n\n- #350 — d\n' > "$B/docs/plans/3-three.md"
printf 'TEST_SUITE=echo x >> %s/runs-%s; bash t/bug.sh\n' "$TMP" "$N" >> "$B/docs/sprintbias.conf"
out="$(run work)"
has "plan 1 is polished" "$out" "Polish plan 1:"
has "plan 3 is polished" "$out" "Polish plan 3:"
eq  "one suite run for two plans and the tasks in no plan" "$(runs)" "1"
_l="$(grep -n 'Polish plan 3:' <<<"$out" | tail -1 | cut -d: -f1)"; _s="$(grep -n 'Full suite, once for the run' <<<"$out" | cut -d: -f1)"
[ -n "$_l" ] && [ -n "$_s" ] && [ "$_s" -gt "$_l" ] && ok "…after every lane" || bad "…after every lane (lane line ${_l:-none}, suite line ${_s:-none})"
for k in plan-1 plan-3 tasks; do
  (cd "$B" && bash -c "source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; sprintbias_polish_fresh $k") \
    && ok "$k is stamped green on the files as they are" || bad "$k is stamped green on the files as they are"
done
has "the plan's ## Polish names the suite green" "$(cat "$B/docs/plans/1-one.md")" "- suite: green"
has "sign-off: plan 3 is ready" "$out" "plan 3: polished, suite green → ./sprint.sh ship plan:3"
# guards: bare work re-polished every plan waiting for sign-off, built this run or not.
echo "  nothing built: nothing polished"
out="$(run work)"
has "a bare work with nothing built says so" "$out" "nothing built this run, nothing to polish"
hasnt "…and polishes nothing" "$out" "Polish plan"
eq  "…and runs no suite" "$(runs)" "1"
# guards: a fresh green stamp means a full suite passed on these files; polishing again re-checks built work.
echo "  a plan stamped green on unchanged files is skipped with one line"
mk 103 next 1; sed -i.b 's/^- #102 — b$/&\
- #103 — e/' "$B/docs/plans/1-one.md"; rm -f "$B/docs/plans/1-one.md.b"
echo "STUB_WORK_FILES=" >> "$TMP_ENV"
out="$(run work)"
has "plan 1 is skipped, one line" "$out" "Polish plan 1: skipped, its green suite stamp matches these files"
hasnt "…no polish pass for plan 1" "$out" "Polish plan 1: 1 task"
hasnt "…nor for plan 3, nothing built there" "$out" "Polish plan 3"
eq  "…and no suite run" "$(runs)" "1"

echo "Test 10: (#858) a red final suite repairs only its failing scripts, then runs the suite once more"
# suite_board -> a board whose suite runs two scripts and names a failing one
# as run-all-style 'script FAIL (<name>)'; #101's Tests name the failing one.
suite_board() {
  board
  mkdir -p "$B/docs/tests"
  printf 'echo x >> %s/ok-%s\n' "$TMP" "$N" > "$B/docs/tests/test-ok.sh"
  printf '[ "$(bash src/bug.sh)" = ok ] || { echo "FAIL: src/bug.sh prints BUG"; exit 1; }\n' > "$B/docs/tests/test-bug.sh"
  printf 'echo x >> %s/runs-%s; rc=0\nfor s in test-ok.sh test-bug.sh; do\n  if bash docs/tests/$s; then echo "▸ script ok ($s)"; else echo "▸ script FAIL ($s) exit=1"; rc=1; fi\ndone\nexit $rc\n' \
    "$TMP" "$N" > "$B/t/suite.sh"
  printf 'TEST_SUITE=bash t/suite.sh\n' >> "$B/docs/sprintbias.conf"
  sed -i.b 's/^\*\*Depends on\*\*: none/**Depends on**: none\n**Tests**: bash docs\/tests\/test-bug.sh/' "$B/docs/tasks/next/101-thing-101.md"
  rm -f "$B/docs/tasks/next/101-thing-101.md.b"
  (cd "$B" && git add -A && git -c user.email=t@t -c user.name=t commit -qm suite)
  echo "STUB_LANE_BLIND=1" >> "$TMP_ENV"
}
# guards: a red suite at plan close re-ran the whole 5-10 minute suite after each repair round.
suite_board
echo "STUB_REPAIR_FIX=1" >> "$TMP_ENV"
out="$(run work)"
has "the failing script goes to repair, routed to the task whose Tests name it" "$out" "repair: bash docs/tests/test-bug.sh (#101)"
eq  "the suite ran twice: the final run, then once after the repair" "$(runs)" "2"
eq  "the passing script ran only inside those suite runs" "$(grep -c . "$TMP/ok-$N")" "2"
has "the repair is a Decided line in the routed task" "$(cat "$B"/docs/tasks/review/101-*.md)" "- Decided: fixed the suite failure in docs/tests/test-bug.sh, because it printed BUG"
[ -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "plan 1 is stamped green after the repair" || bad "plan 1 is stamped green after the repair"
eq  "no task filed" "$(tasks_now)" "4"
# guards: a failure no repair fixes must still reach a person as one task, and stamp nothing.
suite_board
out="$(run work)"
eq  "still red: 2 repair rounds" "$(grep -c '^repair' "$STUB_EVENTS")" "2"
eq  "…no suite rerun after a failed repair" "$(runs)" "1"
eq  "…one task for the whole failure" "$(ls "$B"/docs/tasks/*/ | grep -c 'full-suite-fails-after-polish' || true)" "1"
[ ! -f "$B/docs/tmp/polish-plan-1.pass" ] && [ ! -f "$B/docs/tmp/polish-tasks.pass" ] && ok "…and no stamp" || bad "…and no stamp"
has "the plan's ## Polish names the suite red" "$(cat "$B/docs/plans/1-one.md")" "- suite: red"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
