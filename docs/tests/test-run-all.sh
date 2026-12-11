#!/usr/bin/env bash
# Test: docs/tests/run-all.sh — the per-script cap (RUN_ALL_TIMEOUT), the
# signals and --fail-fast: how a run stops.
# Covers: a hang with a child tree (subshell sleep, script's pseudo-terminal)
# stops at the cap with nothing left behind; the suite runs on with the right
# totals and exit 1; the cap needs no timeout/gtimeout; INT and TERM stop the
# running script's tree; the caller's terminal read works after a pty run; an
# in-cap script keeps its exit code; no watchdog sleep lingers; RUN_ALL_TIMEOUT=0
# runs no watchdog; a script can trap SIGINT; SIGINT to a -j 4 run stops every
# slot; --fail-fast stops at the first failure with nothing left, keeps the
# last run's time for each script it did not finish, and runs a green suite
# whole. The pool, job counts and run-alone list are test-run-all-pool.sh; the
# summary, flaky retry, heavy limit, --help and the release stamp are
# test-run-all-summary.sh; all three share lib-run-all.sh.
# Fixtures: docs/tests/fixtures/run-all/. Each case runs a copy of run-all.sh
# in a mktemp sandbox suite; a sleep linked under a unique name is the marker
# pgrep looks for.

set -euo pipefail
# shellcheck source=lib-run-all.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-run-all.sh"

echo "▸ test-run-all.sh"

# ── 1. Tree hang stops at the cap; the suite runs on ───────────────────────
echo "Test 1: hang under a subshell, then pass and fail"
ra="$(suite t1 hang-tree pass fail)"
run_suite "$ra" RUN_ALL_TIMEOUT=3
if printf '%s\n' "$OUT" | grep -qF "script FAIL (test-01-hang-tree.sh) timed out after 3s"; then
    pass "hang reported as timed out after 3s"
else fail "hang reported as timed out after 3s" "$OUT"; fi
if marker_gone; then pass "no process left behind (subshell sleep)"
else fail "no process left behind (subshell sleep)" "$(pgrep -fl "$MARK")"; fi
if printf '%s\n' "$OUT" | grep -qF "script OK (test-02-pass.sh)" \
   && printf '%s\n' "$OUT" | grep -qF "script FAIL (test-03-fail.sh) exit=3"; then
    pass "the rest ran after the timeout, keeping their exit codes (0 and 3)"
else fail "the rest ran after the timeout, keeping their exit codes (0 and 3)" "$OUT"; fi
if printf '%s\n' "$OUT" | grep -qF "Suite: 1 passed, 2 failed (of 3 scripts)" && [ "$RC" -eq 1 ]; then
    pass "totals right, exit 1"
else fail "totals right, exit 1 (rc=$RC)" "$OUT"; fi

# ── 2. Pseudo-terminal hang ───────────────────────────────────────────────
echo "Test 2: hang under script's pseudo-terminal"
ra="$(suite t2 hang-pty)"
run_suite "$ra" RUN_ALL_TIMEOUT=3
if printf '%s\n' "$OUT" | grep -qF "script FAIL (test-01-hang-pty.sh) timed out after 3s" && [ "$RC" -eq 1 ]; then
    pass "pty hang reported as timed out, exit 1"
else fail "pty hang reported as timed out, exit 1 (rc=$RC)" "$OUT"; fi
if marker_gone; then pass "no process left behind (pty)"
else fail "no process left behind (pty)" "$(pgrep -fl "$MARK")"; fi

# ── 3. No coreutils timeout on PATH ───────────────────────────────────────
echo "Test 3: the cap without timeout or gtimeout"
nopath=""
IFS=: read -r -a dirs <<< "$PATH"
i=0
for d in "${dirs[@]}"; do
    [ -d "$d" ] || continue
    if [ -e "$d/timeout" ] || [ -e "$d/gtimeout" ]; then
        i=$((i + 1)); shim="$WORK/path$i"; mkdir -p "$shim"
        ln -s "$d"/* "$shim"/ 2>/dev/null || true
        rm -f "$shim/timeout" "$shim/gtimeout"
        d="$shim"
    fi
    nopath="${nopath:+$nopath:}$d"
done
if PATH="$nopath" command -v timeout >/dev/null 2>&1 || PATH="$nopath" command -v gtimeout >/dev/null 2>&1; then
    fail "timeout and gtimeout off PATH" "$(PATH="$nopath" command -v timeout gtimeout)"
else
    ra="$(suite t3 hang-tree)"
    run_suite "$ra" PATH="$nopath" RUN_ALL_TIMEOUT=3
    if printf '%s\n' "$OUT" | grep -qF "timed out after 3s" && [ "$RC" -eq 1 ] && marker_gone; then
        pass "hang stopped at the cap with no coreutils, nothing left behind"
    else fail "hang stopped at the cap with no coreutils (rc=$RC)" "$OUT"; fi
fi

# ── 4. INT and TERM stop the running script's tree ────────────────────────
# A background job starts with SIGINT ignored, and bash cannot trap a signal
# ignored at entry, so python resets SIGINT to default before exec, as a
# terminal's Ctrl-C would find it.
for sig in INT TERM; do
    echo "Test 4 ($sig): signal mid-script"
    want=130; [ "$sig" = TERM ] && want=143
    ra="$(suite "t4$sig" hang-tree pass)"
    python3 -c 'import os, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])' env RUN_ALL_TIMEOUT=0 bash "$ra" </dev/null > "$WORK/out" 2>&1 &
    pid=$!
    g="$(guard 60 "$pid")"
    if wait_marker; then
        kill -"$sig" "$pid"
        set +e; wait "$pid"; RC=$?; set -e
    else
        RC=-1
    fi
    unguard "$g"
    OUT="$(cat "$WORK/out")"
    if [ "$RC" -eq "$want" ] && marker_gone && ! printf '%s\n' "$OUT" | grep -qF "test-02-pass.sh"; then
        pass "$sig stops the script's tree and the suite (exit $want)"
    else fail "$sig stops the script's tree and the suite (rc=$RC, want $want)" "$OUT
$(pgrep -fl "$MARK" || true)"; fi
done

# ── 5. The caller keeps its terminal ──────────────────────────────────────
echo "Test 5: a terminal read after a run under a pseudo-terminal"
ra="$(suite t5 pty-ok)"
python3 -c 'import pty, sys; pty.spawn(sys.argv[1:])' bash -c \
    'RUN_ALL_TIMEOUT=8 bash "$1" >/dev/null 2>&1; echo "SUITE rc=$?"; read -r -t 1 x; echo "READ_DONE rc=$?"' \
    _ "$ra" </dev/null > "$WORK/out" 2>&1 &
pid=$!
g="$(guard 30 "$pid")"
set +e; wait "$pid"; set -e
unguard "$g"
OUT="$(cat "$WORK/out")"
if printf '%s\n' "$OUT" | grep -q "SUITE rc=0" && printf '%s\n' "$OUT" | grep -q "READ_DONE"; then
    pass "read from the terminal right after the run is not stopped"
else fail "read from the terminal right after the run is not stopped" "$OUT"; fi

# ── 6. In-cap scripts leave no watchdog sleep; cap 0 has no watchdog ──────
echo "Test 6: watchdog cleanup and RUN_ALL_TIMEOUT=0"
ra="$(suite t6 pass fail siblings)"
run_suite "$ra" RUN_ALL_TIMEOUT=987
if [ "$RC" -eq 1 ] && printf '%s\n' "$OUT" | grep -qF "script OK (test-01-pass.sh)" \
   && printf '%s\n' "$OUT" | grep -qF "script FAIL (test-02-fail.sh) exit=3" \
   && printf '%s\n' "$OUT" | grep -qF "WATCHDOGS=1"; then
    pass "in-cap scripts keep exit codes 0 and 3, a watchdog runs beside each"
else fail "in-cap scripts keep exit codes 0 and 3, a watchdog runs beside each (rc=$RC)" "$OUT"; fi
if ! pgrep -f "sleep 987" >/dev/null 2>&1; then pass "no watchdog sleep left behind"
else fail "no watchdog sleep left behind" "$(pgrep -fl 'sleep 987')"; fi
run_suite "$ra" RUN_ALL_TIMEOUT=0
if printf '%s\n' "$OUT" | grep -qF "WATCHDOGS=0" && [ "$RC" -eq 1 ]; then
    pass "RUN_ALL_TIMEOUT=0 runs no watchdog"
else fail "RUN_ALL_TIMEOUT=0 runs no watchdog (rc=$RC)" "$OUT"; fi

# ── 7. Scripts can trap Ctrl-C ────────────────────────────────────────────
echo "Test 7: a script can trap SIGINT (it starts at default, not ignored)"
ra="$(suite t7 sigint)"
run_suite "$ra" RUN_ALL_TIMEOUT=30
if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "INT trapped"; then
    pass "SIGINT reaches the script's trap"
else fail "SIGINT reaches the script's trap (rc=$RC)" "$OUT"; fi

# ── 11. SIGINT stops every slot ───────────────────────────────────────────
echo "Test 11: SIGINT to a -j 4 run stops every slot's tree"
ra="$(suite t11 hang-tree hang-tree pass)"
python3 -c 'import os, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])' env RUN_ALL_TIMEOUT=0 bash "$ra" -j 4 </dev/null > "$WORK/out" 2>&1 &
pid=$!
g="$(guard 60 "$pid")"
i=0; while [ $i -lt 50 ] && [ "$(pgrep -f "$MARK" | wc -l)" -lt 2 ]; do sleep 0.2; i=$((i + 1)); done
kill -INT "$pid"
set +e; wait "$pid"; RC=$?; set -e
unguard "$g"
if [ "$RC" -eq 130 ] && marker_gone; then pass "both hung slots stopped, exit 130, no marker left"
else fail "both hung slots stopped (rc=$RC)" "$(cat "$WORK/out")
$(pgrep -fl "$MARK" || true)"; fi

# ── 16. --fail-fast ───────────────────────────────────────────────────────
echo "Test 16: --fail-fast stops at the first failing script"
ra="$(suite t16 hang-tree fail-after-mark pass)"
t0=$SECONDS
run_suite "$ra" RUN_ALL_TIMEOUT=40 -- -j 2 --fail-fast
took=$((SECONDS - t0))
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
if [ "$RC" -eq 1 ] && [ "$took" -lt 30 ] && marker_gone; then
    pass "exits 1 well before the cap, the running hang's tree stopped (${took}s)"
else fail "exits 1 well before the cap, the running hang's tree stopped (rc=$RC, ${took}s)" "$OUT
$(pgrep -fl "$MARK" || true)"; fi
if ! printf '%s\n' "$OUT" | grep -qF "test-03-pass.sh" && ! printf '%s\n' "$OUT" | grep -qF "Re-running"; then
    pass "no more scripts launched, no alone retry"
else fail "no more scripts launched, no alone retry" "$OUT"; fi
if printf '%s\n' "$sum" | grep -qF "Stopped at the first failure (test-02-fail-after-mark.sh, --fail-fast)" \
   && printf '%s\n' "$sum" | grep -qF "FAIL: fails beside a running hang" \
   && printf '%s\n' "$sum" | grep -qF "rerun: bash docs/tests/test-02-fail-after-mark.sh" \
   && printf '%s\n' "$OUT" | grep -qF "script FAIL (test-02-fail-after-mark.sh)"; then
    pass "the summary names the stop and carries that failure's cause"
else fail "the summary names the stop and carries that failure's cause" "$sum"; fi
# fail: a --fail-fast stop rewrote run-all-times with only the scripts it finished,
# so the next full run lost its slowest-first start order
ra="$(suite t16c pass fail-case pass)"
mkdir -p "$WORK/t16c/docs/tmp"
printf '5 test-01-pass.sh\n7 test-02-fail-case.sh\n9 test-03-pass.sh\n' > "$WORK/t16c/docs/tmp/run-all-times"
run_suite "$ra" -- -j 1 --fail-fast
tf="$(cat "$WORK/t16c/docs/tmp/run-all-times")"
if [ "$RC" -eq 1 ] && ! printf '%s\n' "$OUT" | grep -qF "── docs/tests/test-01-pass.sh" \
   && printf '%s\n' "$tf" | grep -qxF "5 test-01-pass.sh" && [ "$(printf '%s\n' "$tf" | grep -c .)" -eq 3 ]; then
    pass "--fail-fast keeps the last run's time for each script it did not finish"
else fail "--fail-fast keeps the last run's time for each script it did not finish (rc=$RC)" "$tf
$OUT"; fi
run_suite "$(suite t16b pass pass)" -- -j 2 --fail-fast
if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "Suite: 2 passed, 0 failed" && ! printf '%s\n' "$OUT" | grep -qF "Stopped"; then
    pass "--fail-fast on a green suite runs it all, exit 0"
else fail "--fail-fast on a green suite runs it all (rc=$RC)" "$OUT"; fi


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
