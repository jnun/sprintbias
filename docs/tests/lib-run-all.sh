#!/usr/bin/env bash
# lib-run-all.sh — shared setup for the run-all.sh tests (test-run-all.sh,
# test-run-all-pool.sh, test-run-all-summary.sh): counters, a mktemp WORK
# folder, a sleep linked under a unique name (RA_SLEEP, the marker pgrep looks
# for), suite (a sandbox project whose suite is the given fixtures, with a copy
# of run-all.sh), stub_reader, marker checks, a kill guard and run_suite. Source it after
# set -euo pipefail. Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL, ROOT, FIX, OUT and RC are read by the caller
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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
    mkdir -p "$dir/docs/tests" "$dir/src/docs"
    cp "$ROOT/docs/tests/run-all.sh" "$ROOT/docs/tests/lib-release-src.sh" "$ROOT/docs/tests/lib-src.sh" "$dir/docs/tests/"
    cp -R "$SB_SRC/docs/sprintbias" "$dir/src/docs/"; cp "$SB_SRC/sprint.sh" "$dir/src/"
    for f in "$@"; do
        n=$((n + 1))
        cp "$FIX/$f.sh" "$dir/docs/tests/test-0$n-$f.sh"
    done
    echo "$dir/docs/tests/run-all.sh"
}

# stub_reader RUNALL NAME BODY — redefine a reader in the sandbox copy
# (slot_cpu or load_avg) right after the real one, as mark_heavy edits the
# heavy list, so a test fixes or blanks a measure with no public setting.
# slot_cpu runs inside run_slot, so BODY can read the script path as $s.
stub_reader() {
    awk -v n="$2" -v b="$3" '{ print } index($0, n "() {") == 1 { f = 1 } f && /^}$/ { print n "() { " b "; }"; f = 0 }' "$1" > "$1.t" && mv "$1.t" "$1"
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
