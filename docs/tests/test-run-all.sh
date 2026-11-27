#!/usr/bin/env bash
# Test: docs/tests/run-all.sh — the per-script cap (RUN_ALL_TIMEOUT), the
# parallel pool (-j N, RUN_ALL_JOBS), per-script times, --slowest and the
# run-alone list.
# Covers: a hang with a child tree (subshell sleep, script's pseudo-terminal)
# stops at the cap with nothing left behind; the suite runs on with the right
# totals and exit 1; the cap needs no timeout/gtimeout; INT and TERM stop the
# running script's tree; the caller's terminal read works after a pty run; an
# in-cap script keeps its exit code; no watchdog sleep lingers; RUN_ALL_TIMEOUT=0
# runs no watchdog; a script can trap SIGINT; each result line carries its
# time and --slowest lists the slowest after the totals; -j 4 prints the same
# blocks, totals and exit as -j 1; bad job counts exit 2; SIGINT stops every
# slot; a run-alone script starts after the batch and every list entry is
# real; --help names the default cap. Fixtures: docs/tests/fixtures/run-all/. Each case runs a
# copy of run-all.sh in a mktemp sandbox suite; a sleep linked under a unique
# name is the marker pgrep looks for.

set -euo pipefail

PASS=0
FAIL=0
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
FIX="$HERE/fixtures/run-all"
WORK="$(mktemp -d)"
MARK="ra-mark-$$-$RANDOM"
RA_SLEEP="$WORK/bin/sleep-$MARK"
mkdir -p "$WORK/bin"
ln -s "$(command -v sleep)" "$RA_SLEEP"
export RA_SLEEP

cleanup() {
    pkill -f "$MARK" 2>/dev/null || true
    rm -rf "$WORK"
}
trap cleanup EXIT

pass() { PASS=$((PASS + 1)); echo "  PASS: $1"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'; return 0; }

# suite NAME FIXTURE... — a sandbox project whose suite is the given fixtures,
# copied in order as test-01-<fixture>, test-02-…; prints its run-all.sh path.
suite() {
    local dir="$WORK/$1" n=0 f; shift
    mkdir -p "$dir/docs/tests" "$dir/docs/sprintbias"
    cp "$ROOT/docs/tests/run-all.sh" "$dir/docs/tests/run-all.sh"
    cp -R "$ROOT/docs/sprintbias/." "$dir/docs/sprintbias/"
    for f in "$@"; do
        n=$((n + 1))
        cp "$FIX/$f.sh" "$dir/docs/tests/test-0$n-$f.sh"
    done
    echo "$dir/docs/tests/run-all.sh"
}

marker_gone() { ! pgrep -f "$MARK" >/dev/null 2>&1; }

# wait_marker — wait (up to 10s) until a marker process is running.
wait_marker() {
    local i=0
    while [ $i -lt 50 ]; do pgrep -f "$MARK" >/dev/null 2>&1 && return 0; sleep 0.2; i=$((i + 1)); done
    return 1
}

# guard SECS PID — kill PID if it outlives SECS, so a broken cap fails this
# test instead of hanging it.
guard() { ( sleep "$1"; kill -9 "$2" 2>/dev/null ) </dev/null >/dev/null 2>&1 & echo $!; }
unguard() { pkill -P "$1" 2>/dev/null || true; kill "$1" 2>/dev/null || true; wait "$1" 2>/dev/null || true; }

# run_suite RUNALL [ENV…] [-- ARG…] — run it (stdin /dev/null, 60s guard,
# none of the caller's RUN_ALL_JOBS); sets OUT, RC.
run_suite() {
    local ra="$1" g pid envs=() args=(); shift
    while [ $# -gt 0 ] && [ "$1" != -- ]; do envs+=("$1"); shift; done
    [ $# -gt 0 ] && { shift; args=("$@"); }
    env -u RUN_ALL_JOBS ${envs[@]+"${envs[@]}"} bash "$ra" ${args[@]+"${args[@]}"} </dev/null > "$WORK/out" 2>&1 &
    pid=$!
    g="$(guard 60 "$pid")"
    set +e; wait "$pid"; RC=$?; set -e
    unguard "$g"
    OUT="$(cat "$WORK/out")"
}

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
        for f in "$d"/*; do
            case "${f##*/}" in timeout|gtimeout) ;; *) ln -s "$f" "$shim/${f##*/}" 2>/dev/null || true ;; esac
        done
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

# ── 8. Per-script times and --slowest ─────────────────────────────────────
echo "Test 8: each result line carries its time; --slowest lists the slowest"
ra="$(suite t8 pass sleep2)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 1 --slowest
if printf '%s\n' "$OUT" | grep -qE "script OK \(test-02-sleep2\.sh\) · [2-9]s$" \
   && printf '%s\n' "$OUT" | grep -qE "script OK \(test-01-pass\.sh\) · [0-9]+s$"; then
    pass "OK lines end with the script's time (sleep2 took 2s or more)"
else fail "OK lines end with the script's time" "$OUT"; fi
slow="$(printf '%s\n' "$OUT" | sed -n '/^  Slowest:/,$p')"
if [ "$(printf '%s\n' "$slow" | sed -n 2p | awk '{print $2}')" = "test-02-sleep2.sh" ] \
   && printf '%s\n' "$slow" | grep -qF "test-01-pass.sh" \
   && [ "$(printf '%s\n' "$OUT" | grep -n 'Slowest:' | cut -d: -f1)" -gt "$(printf '%s\n' "$OUT" | grep -n 'Suite:' | cut -d: -f1)" ]; then
    pass "--slowest lists the slowest first, after the totals"
else fail "--slowest lists the slowest first, after the totals" "$OUT"; fi
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 1
if ! printf '%s\n' "$OUT" | grep -qF "Slowest:"; then pass "no Slowest list without --slowest"
else fail "no Slowest list without --slowest" "$OUT"; fi

# ── 9. -j 4 matches -j 1, apart from times ────────────────────────────────
echo "Test 9: a pass, a fail and a time-out at -j 1 and -j 4"
ra="$(suite t9 hang-tree pass fail sleep2)"
strip() { sed -E 's/ · [0-9]+s$//; s/  jobs=[0-9]+$//'; }
run_suite "$ra" RUN_ALL_TIMEOUT=3 -- -j 1
one="$(printf '%s\n' "$OUT" | strip)"; rc1=$RC
t0=$SECONDS
run_suite "$ra" RUN_ALL_TIMEOUT=3 -- -j 4
dt=$((SECONDS - t0))
four="$(printf '%s\n' "$OUT" | strip)"; rc4=$RC
if [ "$one" = "$four" ] && [ "$rc1" -eq 1 ] && [ "$rc4" -eq 1 ]; then
    pass "same blocks, order, totals, failed list and exit (1) at -j 1 and -j 4"
else fail "same output at -j 1 and -j 4 (rc $rc1 / $rc4)" "$(diff <(printf '%s\n' "$one") <(printf '%s\n' "$four"))"; fi
if printf '%s\n' "$four" | grep -qF "script FAIL (test-01-hang-tree.sh) timed out after 3s" \
   && printf '%s\n' "$four" | grep -qF "script OK (test-02-pass.sh)" && marker_gone; then
    pass "-j 4: the hang times out by name, the others finish, nothing left behind"
else fail "-j 4: the hang times out by name, the others finish" "$OUT"; fi
if [ "$dt" -lt 8 ]; then pass "-j 4 runs at once (${dt}s, under the 3s cap plus 2s sleep in a row)"
else fail "-j 4 runs at once (${dt}s)" "$OUT"; fi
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

# ── 14. A failed script gets one run alone ───────────────────────────────
echo "Test 14: a script that fails beside the others and passes alone is flaky, not failed"
ra="$(suite t14 flaky pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 2
if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "script OK alone (test-01-flaky.sh)" \
   && printf '%s\n' "$OUT" | grep -qF "Flaky (failed beside the others, passed alone):" \
   && printf '%s\n' "$OUT" | grep -qF "Suite: 2 passed, 0 failed"; then
    pass "flaky: re-run alone, passes, listed as flaky, exit 0"
else fail "flaky: re-run alone, passes, listed as flaky, exit 0 (rc $RC)" "$OUT"; fi
ra="$(suite t14b fail pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 2
if [ "$RC" -eq 1 ] && printf '%s\n' "$OUT" | grep -qF "script FAIL alone (test-01-fail.sh)" \
   && printf '%s\n' "$OUT" | grep -qE "^    - test-01-fail.sh$"; then
    pass "a real failure fails alone too: still failed, exit 1"
else fail "a real failure fails alone too (rc $RC)" "$OUT"; fi
run_suite "$ra" RUN_ALL_TIMEOUT=30 RUN_ALL_RETRY_MAX=0 -- -j 2
if [ "$RC" -eq 1 ] && ! printf '%s\n' "$OUT" | grep -qF "alone (test-01-fail.sh)"; then
    pass "RUN_ALL_RETRY_MAX=0: no re-run"
else fail "RUN_ALL_RETRY_MAX=0: no re-run (rc $RC)" "$OUT"; fi

# ── 13. The cap default ───────────────────────────────────────────────────
echo "Test 13: --help and running-tests.md show the default cap"
def="$(sed -n 's/^CAP_DEFAULT=\([0-9]*\)$/\1/p' "$ROOT/docs/tests/run-all.sh")"
if [ -n "$def" ] && bash "$ROOT/docs/tests/run-all.sh" --help | grep -qF "RUN_ALL_TIMEOUT seconds (default $def;"; then
    pass "--help names the default cap ($def s)"
else fail "--help names the default cap (${def:-none})"; fi
if grep -qF "\`RUN_ALL_TIMEOUT\` seconds (${def:-none};" "$ROOT/docs/guides/running-tests.md"; then
    pass "running-tests.md states the same cap ($def s)"
else fail "running-tests.md states the same cap (${def:-none})"; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
