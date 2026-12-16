# lib-pty.sh — run a command under a pseudo-terminal with a time limit.
# Sourced by the tests that drive a terminal (never run as a test itself; the
# suite discovers test-*.sh only). Every `script -q` in docs/tests/ lives here,
# so no test can wait forever on a key that never comes.
#
#   pty_run CMD [TYPIST]  — run CMD (a bash -c string) under script(1). TYPIST
#       is shell code, eval'd in a subshell, whose output is typed into the
#       terminal; no TYPIST types nothing (stdin /dev/null). CMD's output goes
#       to stdout as the terminal shows it (CRs kept). Returns CMD's status.
#       Past PTY_TIMEOUT seconds (120 by default) it stops everything the run
#       started, prints "pty_run: timed out after Ns" on stdout and a FAIL line
#       naming the timeout on stderr, counts the timeout for pty_tally, and
#       returns 124, within a few seconds of the limit. "Everything" is found
#       three ways, because a child can leave the tree: the process tree; every
#       process holding the run's lease file open (fd 19, inherited by all it
#       starts, even one reparented or in its own session; lsof); and the run's
#       mark (sprintbias_run_mark), which Linux reads for every process. The
#       run's output goes to a file, so no leftover holds the caller's $(…).
#       A run that ends by itself is left as it is: its own cleanup is tested.
#       script(1) starts with SIGINT at its default, as a real terminal has
#       it: the run is a & job, which would start with SIGINT ignored, and a
#       shell cannot trap a signal ignored at its start (Ctrl-C would be lost).
#   pty_wait TEXT [SECS]  — for a TYPIST: wait until the terminal has shown
#       TEXT (a fixed string; 20 s by default); returns 1 if it never does.
#   pty_quiet [SECS]      — for a TYPIST: wait until the terminal has shown
#       something and then nothing new for 0.3 s (a prompt waiting on a key);
#       SECS (20 by default) caps the wait. Keys typed early wait in the
#       terminal, so this paces keys without a fixed sleep.
#   pty_tally             — add the timeouts so far to the caller's FAIL count;
#       call it once, before the Results line.
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

_PTY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
for _pty_f in sprintbias_now _sprintbias_squeeze sprintbias_kill_tree sprintbias_run_mark _sprintbias_since _sprintbias_young_procs _sprintbias_marked_pids; do
    eval "$(sed -n "/^$_pty_f()/,/^}/p" "$SB_SRC/docs/sprintbias/lib.sh")"
done
PTY_TIMEOUTS="$(mktemp "${TMPDIR:-/tmp}/pty-timeouts.XXXXXX")"
export PTY_TIMEOUTS

# BSD script (macOS) takes the command after the file; util-linux takes -c.
if script -q /dev/null true </dev/null >/dev/null 2>&1; then _PTY_BSD=1; else _PTY_BSD=0; fi

_pty_script() {  # _pty_script CMD — script(1) in this platform's form
    local dfl='import os,signal,sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(sys.argv[1], sys.argv[1:])'
    if [ "$_PTY_BSD" = 1 ]; then
        python3 -c "$dfl" script -q /dev/null bash -c "$1"
    else
        python3 -c "$dfl" script -q -c "$1" /dev/null
    fi
}

pty_wait() {
    local text="$1" n=0 max=$(( ${2:-20} * 10 ))
    until grep -qF -- "$text" "$PTY_OUT" 2>/dev/null; do
        [ "$n" -ge "$max" ] && return 1
        sleep 0.1; n=$((n + 1))
    done
}

pty_quiet() {
    local n=0 max=$(( ${1:-20} * 10 )) size last=-1 still=0
    while [ "$n" -lt "$max" ]; do
        size="$(wc -c < "$PTY_OUT" 2>/dev/null | tr -d ' ')"
        if [ "${size:-0}" -gt 0 ] && [ "$size" = "$last" ]; then
            still=$((still + 1)); [ "$still" -ge 3 ] && return 0
        else
            still=0
        fi
        last="${size:-0}"; sleep 0.1; n=$((n + 1))
    done
    return 1
}

_pty_holders() {  # _pty_holders LEASE MARK — pids of the run's processes outside its tree
    if command -v lsof >/dev/null 2>&1; then lsof -t -- "$1" 2>/dev/null || true; fi
    _sprintbias_marked_pids "$2"
}

pty_run() {
    local cmd="$1" typist="${2:-}" limit="${PTY_TIMEOUT:-120}" out lease mark pid rc end
    case "$limit" in ''|*[!0-9]*) limit=120 ;; esac
    out="$(mktemp "${TMPDIR:-/tmp}/pty-out.XXXXXX")"
    lease="$(mktemp "${TMPDIR:-/tmp}/pty-lease.XXXXXX")"
    sprintbias_run_mark; mark="$_sb_mark"
    if [ -n "$typist" ]; then
        ( export "$mark=1"; ( (PTY_OUT="$out"; eval "$typist") | _pty_script "$cmd" ) ) >"$out" 2>&1 19<"$lease" &
    else
        ( export "$mark=1"; _pty_script "$cmd" ) </dev/null >"$out" 2>&1 19<"$lease" &
    fi
    pid=$!
    end=$((SECONDS + limit))
    while kill -0 "$pid" 2>/dev/null; do
        if [ "$SECONDS" -ge "$end" ]; then
            # shellcheck disable=SC2046  # one pid per word
            sprintbias_kill_tree "$pid" $(_pty_holders "$lease" "$mark")
            wait "$pid" 2>/dev/null
            cat "$out"; rm -f "$out" "$lease"
            echo "pty_run: timed out after ${limit}s"
            echo "  FAIL: pty_run timed out after ${limit}s: ${cmd:0:100}" >&2
            echo "$cmd" >> "$PTY_TIMEOUTS"
            return 124
        fi
        sleep 0.1
    done
    wait "$pid"; rc=$?
    cat "$out"; rm -f "$out" "$lease"
    return "$rc"
}

pty_tally() {
    local n
    n="$(grep -c . "$PTY_TIMEOUTS" 2>/dev/null || true)"
    FAIL=$((FAIL + ${n:-0}))
    rm -f "$PTY_TIMEOUTS"
}
