#!/usr/bin/env bash
# Test: docs/tests/run-all.sh — the parallel pool (-j N, RUN_ALL_JOBS),
# per-script elapsed and CPU times, --slowest, RUN_ALL_BUDGET (CPU seconds,
# by a stubbed reader) and the run-alone list.
# Covers: each result line carries its time and --slowest lists the slowest
# after the totals; a script over RUN_ALL_BUDGET gets a slow: line after the
# totals and a fast one none, and a bad budget exits 2; -j 4 prints the same
# blocks, totals and exit as -j 1 and runs two scripts at once, while -j 1
# does not; RUN_ALL_JOBS and the CPU count set the job count; bad job counts
# exit 2, a big one runs and --list is unchanged; a run-alone script starts
# after the batch and every list entry is real. Shares lib-run-all.sh with
# test-run-all.sh (caps, signals, --fail-fast) and test-run-all-summary.sh.
# Fixtures: docs/tests/fixtures/run-all/.

set -euo pipefail
# shellcheck source=lib-run-all.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-run-all.sh"

echo "▸ test-run-all-pool.sh"

# ── 8. Per-script times and --slowest ─────────────────────────────────────
echo "Test 8: each result line carries its elapsed and CPU time; --slowest lists the slowest"
ra="$(suite t8 pass sleep2)"
# A sleep costs no CPU, so a stubbed reader gives sleep2 a CPU figure over
# the budget and the quick script none.
stub_reader "$ra" slot_cpu 'case "$s" in *sleep2*) echo 9 ;; *) echo 0 ;; esac'
run_suite "$ra" RUN_ALL_TIMEOUT=30 RUN_ALL_BUDGET=5 -- -j 1 --slowest
if printf '%s\n' "$OUT" | grep -qE "script OK \(test-02-sleep2\.sh\) · [2-9]s · 9s CPU$" \
   && printf '%s\n' "$OUT" | grep -qE "script OK \(test-01-pass\.sh\) · [0-9]+s · 0s CPU$"; then
    pass "OK lines end with the script's elapsed and CPU time (sleep2 took 2s or more)"
else fail "OK lines end with the script's elapsed and CPU time" "$OUT"; fi
slow="$(printf '%s\n' "$OUT" | sed -n '/^  Slowest:/,$p')"
if [ "$(printf '%s\n' "$slow" | sed -n 2p | awk '{print $2}')" = "test-02-sleep2.sh" ] \
   && printf '%s\n' "$slow" | grep -qF "test-01-pass.sh" \
   && [ "$(printf '%s\n' "$OUT" | grep -n 'Slowest:' | cut -d: -f1)" -gt "$(printf '%s\n' "$OUT" | grep -n 'Suite:' | cut -d: -f1)" ]; then
    pass "--slowest lists the slowest first, after the totals"
else fail "--slowest lists the slowest first, after the totals" "$OUT"; fi
# Guards: a script over the CPU budget is named after the totals, so the
# suite's costly scripts show in every run; the warning leaves the exit code.
slowl="$(printf '%s\n' "$OUT" | grep '^  slow: ' || true)"
if [ "$RC" -eq 0 ] && printf '%s\n' "$slowl" | grep -qxF '  slow: test-02-sleep2.sh 9s CPU (budget 5s)' \
   && ! printf '%s\n' "$slowl" | grep -qF "test-01-pass.sh" \
   && [ "$(printf '%s\n' "$OUT" | grep -n '^  slow:' | cut -d: -f1)" -gt "$(printf '%s\n' "$OUT" | grep -n 'Suite:' | cut -d: -f1)" ]; then
    pass "RUN_ALL_BUDGET=5: the costly script gets its CPU slow line after the totals, the cheap one none, exit 0"
else fail "RUN_ALL_BUDGET=5: the costly script gets its CPU slow line after the totals, the cheap one none, exit 0 (rc=$RC)" "$OUT"; fi
ra8b="$(suite t8b pass sleep2)"
stub_reader "$ra8b" slot_cpu 'case "$s" in *pass*) echo 3 ;; *) echo 0 ;; esac'
run_suite "$ra8b" RUN_ALL_TIMEOUT=30 RUN_ALL_BUDGET=1 -- -j 1
if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qxF '  slow: test-01-pass.sh 3s CPU (budget 1s)' \
   && ! printf '%s\n' "$OUT" | grep -qF "slow: test-02-sleep2.sh"; then
    pass "the budget reads CPU seconds: a 2s sleep at 0s CPU is under a 1s budget, a quick 3s-CPU script over it"
else fail "the budget reads CPU seconds, not elapsed (rc=$RC)" "$OUT"; fi
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 1
if ! printf '%s\n' "$OUT" | grep -qF "Slowest:"; then pass "no Slowest list without --slowest"
else fail "no Slowest list without --slowest" "$OUT"; fi
if ! printf '%s\n' "$OUT" | grep -qF "slow:"; then pass "the default budget (60s): no slow line for a quick suite"
else fail "the default budget (60s): no slow line for a quick suite" "$OUT"; fi
run_suite "$ra" RUN_ALL_BUDGET=x -- -j 2
if [ "$RC" -eq 2 ] && printf '%s\n' "$OUT" | grep -qF "RUN_ALL_BUDGET must be whole seconds"; then
    pass "RUN_ALL_BUDGET=x is refused with exit 2"
else fail "RUN_ALL_BUDGET=x is refused with exit 2 (rc=$RC)" "$OUT"; fi

# ── 9. -j 4 matches -j 1, apart from times ────────────────────────────────
echo "Test 9: a pass, a fail and a time-out at -j 1 and -j 4"
ra="$(suite t9 hang-tree pass fail sleep2)"
strip() { sed -E 's/ · [0-9]+s · ([0-9]+s|unknown) CPU( · load .*)?$//; s/  jobs=[0-9]+$//' | grep -v '^  Busy machine:'; }
run_suite "$ra" RUN_ALL_TIMEOUT=3 -- -j 1
one="$(printf '%s\n' "$OUT" | strip)"; rc1=$RC
run_suite "$ra" RUN_ALL_TIMEOUT=3 -- -j 4
four="$(printf '%s\n' "$OUT" | strip)"; rc4=$RC
if [ "$one" = "$four" ] && [ "$rc1" -eq 1 ] && [ "$rc4" -eq 1 ]; then
    pass "same blocks, order, totals, failed list and exit (1) at -j 1 and -j 4"
else fail "same output at -j 1 and -j 4 (rc $rc1 / $rc4)" "$(diff <(printf '%s\n' "$one") <(printf '%s\n' "$four"))"; fi
if printf '%s\n' "$four" | grep -qF "script FAIL (test-01-hang-tree.sh) timed out after 3s" \
   && printf '%s\n' "$four" | grep -qF "script OK (test-02-pass.sh)" && marker_gone; then
    pass "-j 4: the hang times out by name, the others finish, nothing left behind"
else fail "-j 4: the hang times out by name, the others finish" "$OUT"; fi
# Two scripts that each wait for the other to start: both pass only when
# their run windows overlap, however busy the machine is.
rm -rf "$WORK/meet"; mkdir -p "$WORK/meet"
run_suite "$(suite t9m meet meet)" RUN_ALL_TIMEOUT=40 RA_MEET="$WORK/meet" -- -j 4
if [ "$RC" -eq 0 ] && [ "$(printf '%s\n' "$OUT" | grep -c 'script OK (test-0[12]-meet\.sh)')" -eq 2 ]; then
    pass "-j 4 runs at once (two scripts' run windows overlap)"
else fail "-j 4 runs at once (rc=$RC)" "$OUT"; fi
# The same pair one at a time must fail the check: the first gives up before
# the second starts (only the alone retry passes), so a serial pool is caught.
rm -rf "$WORK/meet"; mkdir -p "$WORK/meet"
run_suite "$(suite t9s meet meet)" RUN_ALL_TIMEOUT=40 RA_MEET="$WORK/meet" RA_MEET_TRIES=10 -- -j 1
if [ "$(printf '%s\n' "$OUT" | grep -c 'script OK (test-0[12]-meet\.sh)')" -lt 2 ] \
   && printf '%s\n' "$OUT" | grep -qF "script FAIL (test-01-meet.sh)"; then
    pass "-j 1: the meet pair does not both pass (the overlap check has teeth)"
else fail "-j 1: the meet pair does not both pass (rc=$RC)" "$OUT"; fi
ra="$(suite t9j pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=3 RUN_ALL_JOBS=1 --
if printf '%s\n' "$OUT" | grep -qE "jobs=1$"; then pass "RUN_ALL_JOBS sets the job count"
else fail "RUN_ALL_JOBS sets the job count" "$OUT"; fi
n="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"
run_suite "$ra" RUN_ALL_TIMEOUT=3 --
if printf '%s\n' "$OUT" | grep -qE "jobs=$n$"; then pass "the default job count is the CPU count ($n)"
else fail "the default job count is the CPU count ($n)" "$OUT"; fi

# ── 10. Job counts and --list ─────────────────────────────────────────────
echo "Test 10: bad job counts exit 2; a big one runs; --list unchanged"
ra="$(suite t10 pass)"
for bad in "-j 0" "-j x" "-j" "-j -1"; do
    # shellcheck disable=SC2086
    run_suite "$ra" -- $bad
    if [ "$RC" -eq 2 ] && printf '%s\n' "$OUT" | grep -qF "Usage: run-all.sh"; then
        pass "'$bad' is refused with exit 2 and a usage line"
    else fail "'$bad' is refused with exit 2 and a usage line (rc=$RC)" "$OUT"; fi
done
run_suite "$ra" RUN_ALL_JOBS=0 --
if [ "$RC" -eq 2 ]; then pass "RUN_ALL_JOBS=0 is refused with exit 2"
else fail "RUN_ALL_JOBS=0 is refused with exit 2 (rc=$RC)" "$OUT"; fi
run_suite "$ra" -- -j 64
if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "Suite: 1 passed, 0 failed"; then
    pass "a count above the script count runs fine"
else fail "a count above the script count runs fine (rc=$RC)" "$OUT"; fi
run_suite "$ra" -- --list -j 3
if [ "$RC" -eq 0 ] && [ "$OUT" = "Mode: unit
  docs/tests/test-01-pass.sh" ]; then pass "--list prints the mode and the scripts, as before"
else fail "--list prints the mode and the scripts, as before" "$OUT"; fi

# ── 12. The run-alone list ────────────────────────────────────────────────
echo "Test 12: run-alone scripts run after the batch; every entry is real"
ra="$(suite t12 alone batch-end batch-end pass)"
awk '{ print } /^RUN_ALONE=/ { print "test-01-alone.sh  fixture: must start after the batch" }' "$ra" > "$ra.t" && mv "$ra.t" "$ra"
mkdir -p "$WORK/t12/ra"
run_suite "$ra" RA_DIR="$WORK/t12/ra" -- -j 4
if printf '%s\n' "$OUT" | grep -qF "ALONE_AFTER_BATCH=1" \
   && [ "$(printf '%s\n' "$OUT" | grep '^── ' | tail -1)" = "── docs/tests/test-01-alone.sh ──" ] && [ "$RC" -eq 0 ]; then
    pass "a listed script starts once the batch has finished and prints last"
else fail "a listed script starts once the batch has finished and prints last (rc=$RC)" "$OUT"; fi
entries="$(awk '/^RUN_ALONE=/{g=1; next} g && /^'\''/{exit} g' "$ROOT/docs/tests/run-all.sh")"
bad=""
while read -r name reason; do
    [ -n "$name" ] || continue
    [ -f "$ROOT/docs/tests/$name" ] || bad="$bad $name(no such script)"
    [ -n "$reason" ] || bad="$bad $name(no reason)"
done <<< "$entries"
if [ -z "$bad" ]; then pass "every run-alone entry names a script that exists and carries a reason"
else fail "every run-alone entry names a script that exists and carries a reason" "$bad"; fi


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
