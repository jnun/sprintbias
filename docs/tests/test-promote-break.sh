#!/usr/bin/env bash
# Test: the plan's breaker under BREAK=plan (tasks 587, 588, 618, 668):
# ship <id> leaves a plan member's breaker to the plan's polish pass; that
# pass (polish plan:N, polish-lib.sh) runs one fixing run per area, --jobs at
# once with their own SPRINTBIAS_SLOT, writes the plan's ## Polish, files
# what still fails as one task, and never runs beside a live work run (nor
# does ship plan:N). The other promote gates are test-promote.sh; both
# share lib-promote.sh. The pipeline end to end is test-work-pipeline.sh.
#
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote-break.sh ==="

# --- BREAK=plan (task 587): ship <id> skips a plan member's breaker -------
echo "Test 22: BREAK=plan — ship <id> leaves a plan member's breaker to the plan's polish"
setup
write_pass_test ok.sh
printf '# Plan 95: probe\n\n## Member tasks\n\n- #790\n' > "$BOARD/docs/plans/95-probe.md"
make_review 790 plan-member "**Tests**: docs/tests/ok.sh
**Plan**: 95"
make_review 791 no-plan "**Tests**: docs/tests/ok.sh
**Plan**: none"
brk() { set +e; OUT=$(cd "$BOARD" && SPRINTBIAS_BREAK="$1" bash docs/sprintbias/scripts/ship.sh --dry-run "${@:2}" 2>&1); RC=$?; set -e; }
brk plan 790
assert_not_contains "plan member: no sign-off breaker under BREAK=plan" "$OUT" "#790  would be checked"
brk plan 791
assert_contains "a task in no plan keeps the sign-off breaker" "$OUT" "#791  would be checked"
brk on 790
assert_contains "BREAK=on: the plan member gets it as before" "$OUT" "#790  would be checked"
brk off 791
assert_not_contains "BREAK=off: none" "$OUT" "would be checked"
brk plan
assert_contains "bulk promote: the no-plan task is checked" "$OUT" "#791  would be checked"
assert_not_contains "…and the plan member is not" "$OUT" "#790  would be checked"

# --- The plan's polish pass: lanes, slots, the record ----------------------
echo "Test 24: polish plan:N — one fixing run per area, --jobs at once, the plan records it"
# The stub lane: reads 'Report file: <path>' from -p, counts the lanes alive
# at once (each holds a file under docs/tmp/alive/), logs its SPRINTBIAS_SLOT
# and task files, and writes STUB_REPORT for the lane naming STUB_FOR (exits 1
# with no report when STUB_CRASH=1), else 'cases: 2'. A repair run reports
# open. A per-task breaker (no report) logs itself.
pass_stub() {
    PSTUB="$BOARD/stub-break"
    cat > "$PSTUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
rep=$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)
mkdir -p docs/tmp
[ -n "$rep" ] || { echo task >> docs/tmp/task-breaker-runs; exit 0; }
case "$prompt" in *"from the polish pass"*) echo repair >> docs/tmp/repairs; echo "open: still" > "$rep"; exit 0 ;; esac
mkdir -p docs/tmp/alive; : > "docs/tmp/alive/$$"
sl="${SPRINTBIAS_SLOT:-none}"; echo "$sl" >> docs/tmp/slots
mkdir -p docs/tmp/slot-held; [ -e "docs/tmp/slot-held/$sl" ] && echo clash >> docs/tmp/slots; : > "docs/tmp/slot-held/$sl"
echo run >> docs/tmp/breaker-runs
printf '%s\n' "$prompt" | grep -oE 'docs/tasks/[a-z]+/[0-9]+-[a-z0-9-]+\.md' >> docs/tmp/breaker-files
i=0
while [ "$i" -lt 50 ] && [ "$(ls docs/tmp/alive | wc -l)" -lt "${STUB_PEERS:-1}" ] \
      && [ "$(grep -c run docs/tmp/breaker-runs)" -lt "${STUB_LANES:-0}" ]; do sleep 0.1; i=$((i + 1)); done
ls docs/tmp/alive | wc -l | tr -d ' ' >> docs/tmp/alive-counts
rm -f "docs/tmp/alive/$$" "docs/tmp/slot-held/$sl"
if [ -n "${STUB_FOR:-}" ] && grep -qF -- "$STUB_FOR" <<<"$prompt"; then
  [ "${STUB_CRASH:-0}" = 1 ] && exit 1
  printf '%b' "$STUB_REPORT" > "$rep"
else
  printf 'cases: 2\n' > "$rep"
fi
. "$STUB_LIB" --stub; stub_end
STUBEOF
    chmod +x "$PSTUB"
    cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
}
pass_polish() {
    set +e
    OUT=$(cd "$BOARD" && SPRINTBIAS_BREAK=plan SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$PSTUB" NO_COLOR=1 \
        bash docs/sprintbias/scripts/polish.sh plan:90 "$@" 2>&1 </dev/null)
    RC=$?
    set -e
}
breaker_runs() { [ -f "$BOARD/docs/tmp/breaker-runs" ] && grep -c run "$BOARD/docs/tmp/breaker-runs" || echo 0; }
pass_lines() { awk '/^## Polish/ { on = 1; next } /^## / { on = 0 } on && /^- src: /' "$BOARD/docs/plans/90-batch.md" | grep -c . || true; }
fixes() { ls "$BOARD"/docs/tasks/backlog/ 2>/dev/null | grep -c 'fix' || true; }

plan_board; pass_stub; set_suite 0 "all green"
STUB_PEERS=2 STUB_LANES=3 pass_polish --jobs 2
assert_eq "green: exit 0 (nothing filed)" "0" "$RC"
assert_eq "green: one lane per area (3)" "3" "$(breaker_runs)"
assert_eq "--jobs 2: never more than 2 lanes alive" "2" "$(sort -n "$BOARD/docs/tmp/alive-counts" | tail -1)"
assert_eq "--jobs 2: each lane gets SPRINTBIAS_SLOT 1 or 2, never one a live lane holds" "1,2" \
    "$(sort -u "$BOARD/docs/tmp/slots" | paste -sd, -)"
assert_eq "one ## Polish line per area" "3" "$(pass_lines)"
assert_contains "the area is the shared folder" "$(cat "$BOARD/docs/plans/90-batch.md")" "- src: 0 fixed · 0 filed"
assert_contains "…and the suite result" "$(cat "$BOARD/docs/plans/90-batch.md")" "- suite: green"
assert_eq "an empty report files nothing" "0" "$(fixes)"
assert_eq "the green stamp is written" "true" "$([ -s "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"
assert_contains "each member without one gets a Breaker line" "$(cat "$BOARD/docs/tasks/review/741-api.md")" "**Breaker**: 2 cases tried · polish"
rm -f "$BOARD/docs/tmp/slots"
SPRINTBIAS_SLOT=9 pass_polish --steady
assert_eq "--steady: lanes run one at a time with SPRINTBIAS_SLOT unset, even when the caller set one" "none" \
    "$(sort -u "$BOARD/docs/tmp/slots" | paste -sd, -)"
assert_eq "a re-run leaves one ## Polish" "1" "$(grep -c '^## Polish' "$BOARD/docs/plans/90-batch.md")"
assert_eq "…with one line per area" "3" "$(pass_lines)"
assert_contains "the plan's other sections stay" "$(cat "$BOARD/docs/plans/90-batch.md")" "- [ ] Walk the whole flow once"

echo "Test 24b: a finding still failing after 2 repair rounds is one task on its member"
plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=741-api STUB_REPORT='cases: 5\nopen #741: an empty key crashes | test: bash docs/tests/nope.sh\n' pass_polish
assert_eq "exit 1" "1" "$RC"
assert_eq "two repair rounds" "2" "$(grep -c repair "$BOARD/docs/tmp/repairs" 2>/dev/null || true)"
FIX=$(ls "$BOARD"/docs/tasks/backlog/*fix-741*.md 2>/dev/null | head -1)
assert_eq "a fix task for #741" "true" "$([ -n "$FIX" ] && echo true || echo false)"
assert_contains "…that **Fixes** #741" "$(cat "${FIX:-/dev/null}")" "**Fixes**: #741"
# fail: a polish finding is agent-caught; it must not count as an escaped defect.
assert_contains "…found by an agent" "$(cat "${FIX:-/dev/null}")" "**Found by**: agent"
assert_contains "…in the plan" "$(cat "${FIX:-/dev/null}")" "**Plan**: 90"
assert_contains "…carrying the case" "$(cat "${FIX:-/dev/null}")" "an empty key crashes"
assert_eq "one task in all" "1" "$(fixes)"
assert_contains "the line counts it" "$(cat "$BOARD/docs/plans/90-batch.md")" "1 filed"
assert_eq "no stamp when a task is filed" "false" "$([ -f "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"

plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=742-store STUB_REPORT='cases: 3\nopen none: two writers race | test: bash docs/tests/nope.sh\n' pass_polish --safe
UFIX=$(grep -l '^\*\*Fixes\*\*: none' "$BOARD"/docs/tasks/backlog/*.md 2>/dev/null | head -1)
assert_eq "--safe, defect none: one task on the plan, no repair" "true" "$([ -n "$UFIX" ] && [ ! -f "$BOARD/docs/tmp/repairs" ] && echo true || echo false)"
assert_contains "…and it joins the plan" "$(cat "$BOARD/docs/plans/90-batch.md")" "#$(basename "${UFIX:-0-x}" | cut -d- -f1)"
assert_contains "…found by an agent" "$(cat "${UFIX:-/dev/null}")" "**Found by**: agent"

plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=742-store STUB_REPORT='cases: 3\nfixed #742: an off-by-one in save because the loop stopped short | test: bash docs/tests/plan-green.sh\n' pass_polish
assert_eq "a fix whose test passes: exit 0" "0" "$RC"
assert_contains "…recorded as a Decided line in its task" "$(cat "$BOARD/docs/tasks/review/742-store.md")" "- Decided: fixed an off-by-one in save, because the loop stopped short"
assert_eq "…and no task filed" "0" "$(fixes)"

plan_board; pass_stub; set_suite 0 "all green"
STUB_FOR=743-ui STUB_CRASH=1 pass_polish
assert_contains "a crashed lane: said in the plan's record" "$(cat "$BOARD/docs/plans/90-batch.md")" "- src: did not finish"
assert_eq "…the other lanes still report" "2" "$(grep -c '^- src: 0 fixed' "$BOARD/docs/plans/90-batch.md")"

# One member signed off alone (done/) and the rest in review/: the pass covers both.
plan_board; pass_stub; set_suite 0 "all green"
mv "$BOARD/docs/tasks/review/742-store.md" "$BOARD/docs/tasks/done/742-store.md"
pass_polish
assert_eq "the pass covers the done/ member and the review/ ones" "1 2" \
    "$(grep -c '^docs/tasks/done/742-' "$BOARD/docs/tmp/breaker-files" || true) $(grep -c '^docs/tasks/review/74[13]-' "$BOARD/docs/tmp/breaker-files" || true)"

# Lanes and areas: one lane, many lanes, unlisted, no shared folder.
plan_board
printf '# Task 750: a\n\n## Completed\n\n### Files changed\nlib/x/a.sh\nlib/x/y/b.sh\n' > "$BOARD/a.md"
printf '# Task 751: b\n\n## Completed\n\n### Files changed\nlib/x/a.sh\n' > "$BOARD/b.md"
printf '# Task 752: c\n\n## Completed\n\nNo list.\n' > "$BOARD/c.md"
printf '# Task 753: d\n\n## Completed\n\n### Files changed\nsetup.sh\nsrc/z.js\n' > "$BOARD/d.md"
areas() { (cd "$BOARD" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; sprintbias_break_areas "$@"' _ "$@"); }
assert_eq "one lane: tasks sharing a file, the deepest shared folder" "0 1	lib/x" "$(areas a.md b.md)"
assert_eq "a member with no ### Files changed: area unlisted" "0	unlisted" "$(areas c.md)"
assert_eq "many lanes: each its own area; no shared folder reads lane N" "0	lib/x
1	unlisted
2	lane 3" "$(areas a.md c.md d.md)"

# --- Never beside a live run (task 588) ------------------------------------
echo "Test 25: polish and ship plan:N wait for a live work run"
plan_board; pass_stub; set_suite 0 "all green"
printf '#!/usr/bin/env bash\nsleep 30\n' > "$BOARD/work.sh"
bash "$BOARD/work.sh" & LIVE_PID=$!
printf '{"ts":"2026-11-17T00:00:00Z","event":"run","pid":"%s","count":"1"}\n{"ts":"2026-11-17T00:00:01Z","event":"task_started","task":"742-store.md","mode":"sequential"}\n' \
    "$LIVE_PID" > "$BOARD/docs/tmp/run-work-20261117-000000.jsonl"
pass_polish
assert_contains "live run: polish runs nothing and says why" "$OUT" "Held — #742 is still in a live work run"
assert_eq "live run: no suite run" "0" "$(suite_runs)"
assert_eq "live run: no lane run" "0" "$(breaker_runs)"
polish_stamp 90
run_promote plan:90 </dev/null
assert_contains "live run: ship plan:N refuses too" "$OUT" "Held — #742 is still in a live work run. Nothing moved."
assert_eq "live run: nothing moved" "true" "$(all_review)"
assert_eq "live run: no human test written" "0" "$(ls "$BOARD"/docs/tasks/*/ | grep -c 'human-test' || true)"
kill "$LIVE_PID" 2>/dev/null || true; wait "$LIVE_PID" 2>/dev/null || true
pass_polish
assert_eq "the run over: the pass runs" "3" "$(breaker_runs)"

# BREAK=off: the lanes audit, the breaker attack is left out.
plan_board; pass_stub; set_suite 0 "all green"
set +e
OUT=$(cd "$BOARD" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$PSTUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/polish.sh plan:90 2>&1 </dev/null)
set -e
assert_eq "BREAK=off: the lanes still run" "3" "$(breaker_runs)"
assert_not_contains "BREAK=off: no Breaker line written" "$(cat "$BOARD/docs/tasks/review/741-api.md")" "**Breaker**:"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
