#!/usr/bin/env bash
# Test: the plan's breaker under BREAK=plan (tasks 587, 588, 618, 668):
# ship <id> leaves a plan member's breaker to the plan's polish pass; that
# pass (polish plan:N, polish-lib.sh) runs one fixing run per area, --jobs at
# once with their own SPRINTBIAS_SLOT (one at a time under --steady), writes
# the plan's ## Polish, and never runs beside a live work run (nor does ship
# plan:N); BREAK=off runs the lanes with no Breaker line. What the pass files
# or fixes, a crashed lane, done/ members and the areas are
# test-promote-break-fix.sh. The other promote gates are test-promote.sh; all
# share lib-promote.sh, the polish pass helpers lib-promote-break.sh. The
# pipeline end to end is test-work-pipeline.sh.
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
# shellcheck source=lib-promote-break.sh
. "$(dirname "$0")/lib-promote-break.sh"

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


# --- Never beside a live run (task 588) ------------------------------------
echo "Test 25: polish and ship plan:N wait for a live work run"
plan_board; pass_stub; set_suite 0 "all green"
printf '#!/usr/bin/env bash\nsleep 30\n' > "$BOARD/work.sh"
# Its output goes to /dev/null and its sleep is stopped with it, so no
# orphan holds this script's output open after the case.
bash "$BOARD/work.sh" >/dev/null 2>&1 & LIVE_PID=$!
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
pkill -P "$LIVE_PID" 2>/dev/null || true; kill "$LIVE_PID" 2>/dev/null || true; wait "$LIVE_PID" 2>/dev/null || true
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
