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
# blocks, totals and exit as -j 1 and runs two scripts at once; bad job counts exit 2; SIGINT stops every
# slot; a run-alone script starts after the batch and every list entry is
# real; the summary leads with each failure's cause (FAIL line, last output,
# time-out) and rerun command; --fail-fast stops at the first failure with
# nothing left; --help names the default cap; at most RUN_ALL_HEAVY_JOBS heavy
# scripts run at once, light ones fill the free slots even behind a waiting
# heavy one, -j still bounds them all, bad values exit 2, and every heavy entry
# is real. Fixtures: docs/tests/fixtures/run-all/. Each case runs a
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

# ── 17. The heavy limit ───────────────────────────────────────────────────
echo "Test 17: at most RUN_ALL_HEAVY_JOBS heavy scripts at once; light ones run beside"
# mark_heavy RUNALL NAME… — list the sandbox copies as heavy, as Test 12 does
# for RUN_ALONE, so the real list holds no test-only entries.
mark_heavy() {
    local ra="$1" n; shift
    for n in "$@"; do
        awk -v n="$n" '{ print } /^RUN_ALL_HEAVY=/ { print n "  fixture: counts heavy overlap" }' "$ra" > "$ra.t" && mv "$ra.t" "$ra"
    done
}
# heavy_max DIR — the most heavy stubs any one saw running at once.
heavy_max() { cat "$1"/max/* 2>/dev/null | sort -n | tail -1; }
ra="$(suite t17 heavy heavy heavy heavy heavy light light)"
mark_heavy "$ra" test-01-heavy.sh test-02-heavy.sh test-03-heavy.sh test-04-heavy.sh test-05-heavy.sh
rm -rf "$WORK/t17h"; mkdir -p "$WORK/t17h"
run_suite "$ra" RUN_ALL_HEAVY_JOBS=2 RA_HEAVY="$WORK/t17h" -- -j 7
max="$(heavy_max "$WORK/t17h")"
if [ "$RC" -eq 0 ] && [ "$max" = 2 ] && printf '%s\n' "$OUT" | grep -qF "heavy=2"; then
    pass "RUN_ALL_HEAVY_JOBS=2 at -j 7: five heavy stubs, never more than 2 at once, 2 side by side"
else fail "RUN_ALL_HEAVY_JOBS=2 at -j 7: heavy overlap $max, want 2 (rc=$RC)" "$OUT"; fi
lights="$(printf '%s\n' "$OUT" | grep -c '^LIGHT_START running=[0-2] done=0$' || true)"
if [ "$lights" -eq 2 ]; then
    pass "the light stubs queued after waiting heavy ones start beside the first heavy pair"
else fail "the light stubs queued after waiting heavy ones start beside the first heavy pair" "$(printf '%s\n' "$OUT" | grep LIGHT_START)"; fi
if [ "$(printf '%s\n' "$OUT" | grep '^── ' | sed 's/.*test-0\([0-9]\).*/\1/' | tr -d '\n')" = 1234567 ]; then
    pass "output keeps discovery order"
else fail "output keeps discovery order" "$OUT"; fi
rm -rf "$WORK/t17h"; mkdir -p "$WORK/t17h"
run_suite "$ra" RUN_ALL_HEAVY_JOBS=5 RA_HEAVY="$WORK/t17h" -- -j 1
max="$(heavy_max "$WORK/t17h")"
if [ "$RC" -eq 0 ] && [ "$max" = 1 ]; then pass "the heavy limit never raises the job count: -j 1 runs one at a time"
else fail "-j 1 with RUN_ALL_HEAVY_JOBS=5: heavy overlap $max, want 1 (rc=$RC)" "$OUT"; fi
ra="$(suite t17b pass)"
for bad in 0 x "" -1 03; do
    run_suite "$ra" RUN_ALL_HEAVY_JOBS="$bad" --
    if [ "$RC" -eq 2 ] && printf '%s\n' "$OUT" | grep -qF "Usage: run-all.sh"; then
        pass "RUN_ALL_HEAVY_JOBS='$bad' is refused with exit 2 and a usage line"
    else fail "RUN_ALL_HEAVY_JOBS='$bad' is refused with exit 2 and a usage line (rc=$RC)" "$OUT"; fi
done
# fail: a count past the shell's integer range broke [ -lt ] and the launch loop spun forever
ra="$(suite t17c pass pass)"
sed -i.bak 's/^test-work-cost.sh /test-01-pass.sh /' "$ra" && rm -f "$ra.bak"
huge=99999999999999999999
for form in "RUN_ALL_HEAVY_JOBS=$huge --" "-- -j $huge"; do
    # shellcheck disable=SC2086
    run_suite "$ra" $form
    if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "Suite: 2 passed, 0 failed"; then
        pass "a huge count ($form) runs the suite instead of hanging"
    else fail "a huge count ($form) runs the suite instead of hanging (rc=$RC)" "$OUT"; fi
done
entries="$(awk '/^RUN_ALL_HEAVY=/{g=1; next} g && /^'\''/{exit} g' "$ROOT/docs/tests/run-all.sh")"
bad=""; count=0
while read -r name reason; do
    [ -n "$name" ] || continue
    count=$((count + 1))
    [ -f "$ROOT/docs/tests/$name" ] || bad="$bad $name(no such script)"
    [ -n "$reason" ] || bad="$bad $name(no reason)"
done <<< "$entries"
if [ -z "$bad" ] && [ "$count" -gt 0 ]; then pass "every heavy entry ($count) names a script that exists and carries a reason"
else fail "every heavy entry names a script that exists and carries a reason ($count entries)" "$bad"; fi
help="$(bash "$ROOT/docs/tests/run-all.sh" --help)"
if printf '%s\n' "$help" | grep -qF "RUN_ALL_HEAVY_JOBS (default 3)" \
   && grep -qF "\`RUN_ALL_HEAVY_JOBS\`" "$ROOT/docs/guides/running-tests.md" \
   && grep -qF "RUN_ALL_HEAVY" "$ROOT/docs/guides/running-tests.md"; then
    pass "--help and running-tests.md describe the heavy limit and its setting"
else fail "--help and running-tests.md describe the heavy limit and its setting" "$help"; fi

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

# ── 15. The summary leads with each failure's cause ───────────────────────
echo "Test 15: each failure kind gets its cause and rerun command in the summary"
ra="$(suite t15 hang-tree fail fail-case silent pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=3 -- -j 4 --slowest
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
block() { printf '%s\n' "$sum" | awk -v n="    - $1" 'index($0, n) == 1 { on = 1; print; next } on && /^    - / { exit } on && /^  [^ ]/ { exit } on'; }
b="$(block test-03-fail-case.sh)"
if printf '%s\n' "$b" | grep -qxF "        FAIL: sum of 2 and 2" && printf '%s\n' "$b" | grep -qF "expected: 4" \
   && printf '%s\n' "$b" | grep -qF "got: 5" && ! printf '%s\n' "$b" | grep -qF "a second case" \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-03-fail-case.sh"; then
    pass "FAIL line: the first failing case with expected and actual, and its rerun command"
else fail "FAIL line: the first failing case with expected and actual, and its rerun command" "$sum"; fi
b="$(block test-02-fail.sh)"
if printf '%s\n' "$b" | grep -qF "exit 3 with no FAIL line; its last output:" && printf '%s\n' "$b" | grep -qF "fail fixture" \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-02-fail.sh"; then
    pass "non-zero exit with no FAIL line: its last output lines"
else fail "non-zero exit with no FAIL line: its last output lines" "$sum"; fi
b="$(block test-04-silent.sh)"
if printf '%s\n' "$b" | grep -qF "exit 4 with no output"; then pass "non-zero exit with no output says so"
else fail "non-zero exit with no output says so" "$sum"; fi
b="$(block "test-01-hang-tree.sh (timed out)")"
if printf '%s\n' "$b" | grep -qxF "        timed out after 3s" \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-01-hang-tree.sh"; then
    pass "time-out: timed out after Ns"
else fail "time-out: timed out after Ns" "$sum"; fi
if [ "$RC" -eq 1 ] && [ "$(printf '%s\n' "$sum" | grep -n '^  Failed:' | cut -d: -f1)" -lt "$(printf '%s\n' "$sum" | grep -n '^  Slowest:' | cut -d: -f1)" ] \
   && ! printf '%s\n' "$sum" | sed -n '/^  Failed:/,/^  Slowest:/p' | grep -qF "test-05-pass.sh"; then
    pass "the failures come first after the totals, the passing script is not listed, exit 1"
else fail "the failures come first after the totals (rc=$RC)" "$sum"; fi
printf '%s\n' "$OUT" > "$WORK/t15/suite.log"
names="$(cd "$WORK/t15" && bash -c 'source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/polish-lib.sh && sprintbias_failing_tests "" suite.log')"
if [ "$names" = "docs/tests/test-01-hang-tree.sh, docs/tests/test-02-fail.sh, docs/tests/test-03-fail-case.sh, docs/tests/test-04-silent.sh" ]; then
    pass "sprintbias_failing_tests reads the same script FAIL names"
else fail "sprintbias_failing_tests reads the same script FAIL names" "$names"; fi
ra="$(suite t15c fail-long pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 2
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
b="$(block test-01-fail-long.sh)"
# fail: a FAIL line over a long dump ended the suite (exit 141) before its summary
if [ "$RC" -eq 1 ] && printf '%s\n' "$b" | grep -qxF "        ✗ long dump" \
   && [ "$(printf '%s\n' "$b" | grep -c 'dump line')" -eq 5 ] \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-01-fail-long.sh"; then
    pass "a ✗ line over a long dump: summary printed, cause capped at 6 lines, exit 1"
else fail "a ✗ line over a long dump: summary printed, cause capped at 6 lines, exit 1 (rc=$RC)" "$(printf '%s\n' "$OUT" | tail -15)"; fi
run_suite "$(suite "t15d [a] b" fail)"
# fail: a repo path with brackets or spaces left the rerun command absolute and unpasteable
if printf '%s\n' "$OUT" | grep -qxF "        rerun: bash docs/tests/test-01-fail.sh"; then
    pass "a repo path with brackets and a space still gives a relative rerun command"
else fail "a repo path with brackets and a space still gives a relative rerun command" "$OUT"; fi
# fail: under a repo path with brackets the block header and --list printed absolute paths
if printf '%s\n' "$OUT" | grep -qxF "── docs/tests/test-01-fail.sh ──" \
   && bash "$WORK/t15d [a] b/docs/tests/run-all.sh" --list | grep -qxF "  docs/tests/test-01-fail.sh"; then
    pass "a repo path with brackets: block header and --list are relative too"
else fail "a repo path with brackets: block header and --list are relative too" "$OUT"; fi
ra="$(suite t15b twice flaky pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 3
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
if printf '%s\n' "$sum" | grep -qF "FAIL: alone run" && ! printf '%s\n' "$sum" | grep -qF "FAIL: batch run" \
   && ! printf '%s\n' "$sum" | grep -qF "lost its race" && printf '%s\n' "$sum" | grep -qxF "    - test-02-flaky.sh"; then
    pass "a script failing again alone shows the alone run's cause; a flaky one has no cause block"
else fail "a script failing again alone shows the alone run's cause; a flaky one has no cause block" "$OUT"; fi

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

# ── 13. The cap default ───────────────────────────────────────────────────
echo "Test 13: --help and running-tests.md show the default cap, the cause summary and --fail-fast"
def="$(sed -n 's/^CAP_DEFAULT=\([0-9]*\)$/\1/p' "$ROOT/docs/tests/run-all.sh")"
if [ -n "$def" ] && bash "$ROOT/docs/tests/run-all.sh" --help | grep -qF "RUN_ALL_TIMEOUT seconds (default $def;"; then
    pass "--help names the default cap ($def s)"
else fail "--help names the default cap (${def:-none})"; fi
if grep -qF "\`RUN_ALL_TIMEOUT\` seconds (${def:-none};" "$ROOT/docs/guides/running-tests.md"; then
    pass "running-tests.md states the same cap ($def s)"
else fail "running-tests.md states the same cap (${def:-none})"; fi
help="$(bash "$ROOT/docs/tests/run-all.sh" --help)"
if printf '%s\n' "$help" | grep -qF -- "--fail-fast" && printf '%s\n' "$help" | grep -qF "rerun command" \
   && grep -qF -- "--fail-fast" "$ROOT/docs/guides/running-tests.md" && grep -qF "rerun" "$ROOT/docs/guides/running-tests.md"; then
    pass "--help and running-tests.md describe the cause summary and --fail-fast"
else fail "--help and running-tests.md describe the cause summary and --fail-fast" "$help"; fi

# ══════════════════════════════════════════════════════════════════════
# Test: docs/tests/lib-pty.sh — the one pseudo-terminal runner the tests share.
#   limit  → a command waiting on a key that never comes is stopped at
#            PTY_TIMEOUT: status 124, a line naming the timeout, no process left,
#            and pty_tally counts it as a fail
#   pass   → a command that ends keeps its status and output; a typist's keys
#            reach it; pty_wait sees the terminal's output
#   ctrl-c → a typed \003 is a SIGINT the command can trap
#   grep   → no `script -q` in docs/tests/*.sh outside lib-pty.sh
#   leftover → past the limit, a $(pty_run … | tr) capture ends within 5 s and
#            nothing is left: a command that never ends, a child that left its
#            parent, one that left its parent and its session, a typist that
#            never ends
# Skips without script(1).
# ══════════════════════════════════════════════════════════════════════
echo "=== lib-pty ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set +e -uo pipefail
ROOT="$(cd "$HERE/../.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }

if ! command -v script >/dev/null 2>&1; then echo "  SKIP: no script(1)"; echo "Results: 0 passed, 0 failed"; exit 0; fi

TMP="$(mktemp -d)"
MARK="41.$$7"   # a sleep argument only this run uses
LEFT="43.$$9"   # Test 4's leftovers: sleep $LEFT, sleep 9$LEFT
trap 'pkill -f "sleep 3?$MARK\$" 2>/dev/null; pkill -f "sleep 9?$LEFT\$" 2>/dev/null; rm -rf "$TMP"' EXIT
export TMPDIR="$TMP"
# shellcheck source=docs/tests/lib-pty.sh
source "$ROOT/docs/tests/lib-pty.sh"

echo "Test 1: a typist that sends no key is stopped at the limit"
t0=$SECONDS
out="$(PTY_TIMEOUT=3 pty_run "sleep $MARK & read -r k; echo got=\$k" "sleep 3$MARK" 2>"$TMP/err")"; rc=$?
took=$((SECONDS - t0))
[ "$rc" -eq 124 ] && ok "limit: status 124" || bad "limit: status 124 (got $rc)"
[ "$took" -lt 30 ] && ok "limit: ends in under 30 s (${took}s)" || bad "limit: ends in under 30 s (${took}s)"
has "limit: output names the timeout" "$out" "pty_run: timed out after 3s"
has "limit: FAIL line names the timeout" "$(cat "$TMP/err")" "FAIL: pty_run timed out after 3s"
sleep 0.5
pgrep -f "sleep $MARK\$" >/dev/null && bad "limit: no process left" || ok "limit: no process left"
pgrep -f "sleep 3$MARK\$" >/dev/null && bad "limit: typist stopped" || ok "limit: typist stopped"
F0=$FAIL; pty_tally
[ $((FAIL - F0)) -eq 1 ] && { FAIL=$F0; ok "tally: one timeout counts one fail"; } || { FAIL=$F0; bad "tally: one timeout counts one fail"; }
PTY_TIMEOUTS="$(mktemp)"; export PTY_TIMEOUTS

echo "Test 2: a command that ends keeps its status, output and keys"
out="$(pty_run 'read -r k; echo got=$k; [ -t 0 ] && echo tty=yes; exit 3' 'sleep 1; printf "hello\n"; sleep 1')"; rc=$?
[ "$rc" -eq 3 ] && ok "pass: status kept" || bad "pass: status kept (got $rc)"
has "pass: the key arrives" "$out" "got=hello"
has "pass: stdin is a terminal" "$out" "tty=yes"
out="$(pty_run 'echo ready; read -r k; echo got=$k' 'pty_wait ready 10 && printf "after\n"; sleep 1')"
has "pty_wait: key sent once the prompt shows" "$out" "got=after"
t0=$SECONDS
out="$(PTY_TIMEOUT=20 pty_run 'echo never; read -r k; echo got=$k' 'pty_wait nope 1 || printf "gaveup\n"; sleep 1')"
has "pty_wait: gives up at its own limit" "$out" "got=gaveup"
[ $((SECONDS - t0)) -lt 10 ] && ok "pty_wait: limit is short" || bad "pty_wait: limit is short"
out="$(pty_run 'trap "echo caught; exit 5" INT; echo ready; read -r k; echo no-signal' 'pty_wait ready 10; printf "\003"; sleep 1')"
has "ctrl-c: the typed byte is a SIGINT the command can trap" "$out" "caught"
out="$(pty_run 'echo none')"; rc=$?
[ "$rc" -eq 0 ] && has "pass: no typist runs" "$out" "none" || bad "pass: no typist runs (rc $rc)"
pty_tally
[ "$FAIL" -eq 0 ] && ok "tally: no timeouts, no fails" || bad "tally: no timeouts, no fails"

echo "Test 3: every script -q in the tests goes through lib-pty.sh"
stray="$(grep -nE 'script -q' "$ROOT"/docs/tests/*.sh | grep -v "^$ROOT/docs/tests/lib-pty.sh:" \
    | grep -v "^$ROOT/docs/tests/test-run-all.sh:" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*#' || true)"
[ -z "$stray" ] && ok "grep: no script -q outside the helper" || bad "grep: no script -q outside the helper:
$stray"

echo "Test 4: past the limit, the capture ends and nothing the run started is left"
SETSID="python3 -c 'import os,sys; os.setsid(); os.execvp(\"sleep\", [\"sleep\", sys.argv[1]])' $LEFT"
leftover() {  # leftover NAME CMD [TYPIST] — CMD outlives a 3 s limit
    local t0=$SECONDS took
    out="$(PTY_TIMEOUT=3 pty_run "$2" "${3:-}" 2>/dev/null | tr -d '\r')"
    took=$((SECONDS - t0))
    [ "$took" -le 8 ] && ok "leftover $1: capture ends within 5 s of the limit (${took}s)" \
        || bad "leftover $1: capture ends within 5 s of the limit (${took}s)"
    has "leftover $1: output names the timeout" "$out" "pty_run: timed out after 3s"
    if pgrep -f "sleep 9?$LEFT\$" >/dev/null; then bad "leftover $1: no process left"; else ok "leftover $1: no process left"; fi
    pkill -f "sleep 9?$LEFT\$" 2>/dev/null
}
leftover "never ends" "sleep 9$LEFT"
# The subshell ignores HUP and exits at once: its sleep is reparented to init
# and outlives the terminal's hangup.
leftover "reparented" "( trap '' HUP; sleep $LEFT </dev/null >/dev/null 2>&1 & ); sleep 9$LEFT"
leftover "own session" "( $SETSID </dev/null >/dev/null 2>&1 & ); sleep 9$LEFT"
leftover "typist never ends" "echo ended" "sleep 9$LEFT"
PTY_TIMEOUTS="$(mktemp)"; export PTY_TIMEOUTS
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
