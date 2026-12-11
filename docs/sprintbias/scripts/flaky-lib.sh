# shellcheck shell=bash
# flaky-lib.sh — test reruns and flaky-test bugs, sourced by proof.sh and polish-lib.sh after
# lib.sh. Not a command: a test that failed and then passed on a rerun becomes
# one open bug per script (or one per loaded suite run) that later runs note.

# sprintbias_flaky_bug CMD WHO TAIL -> add a timed note to the open 'Flaky test: CMD (' bug, or
# file one; sets SB_FLAKY_BUG (path) and SB_FLAKY_NEW (1 = filed now). Reads SB_RUNS, SB_FAILS,
# SB_FAIL_RC (an exit code, or "timed out after Ns") and, when the caller sets it,
# SB_RUN_FAILED (scripts that failed in the run). A failed filing warns once and never stops
# the caller.
sprintbias_flaky_bug() { _sprintbias_flaky_lock _sprintbias_flaky_bug_locked "$@"; }

# sprintbias_flaky_run_bug WHO LIST -> one bug for a suite run where several scripts failed
# together and passed alone: a timed note on the open 'Flaky suite run:' bug, else a new one.
# LIST holds one line per script: "`<cmd>` · <how it failed> · <first failing line>".
# Reads the same variables as sprintbias_flaky_bug; sets SB_FLAKY_BUG and SB_FLAKY_NEW.
sprintbias_flaky_run_bug() { _sprintbias_flaky_lock _sprintbias_flaky_run_bug_locked "$@"; }

# _sprintbias_flaky_lock FN ARGS… — FN under the flaky-bug lock, which holds its owner's pid.
# A dead owner's lock is taken at once, a pid-less one after ~10s; a live owner is waited on
# (it may be slow on a busy machine) for up to ~60s, then FN runs anyway.
_sprintbias_flaky_lock() {
    local lock tries=0 held=0 pid
    mkdir -p docs/tmp 2>/dev/null
    lock="docs/tmp/.sprint-flaky.lock"
    while [ "$tries" -lt 600 ]; do
        if mkdir "$lock" 2>/dev/null; then echo "$$" > "$lock/pid"; held=1; break; fi
        tries=$((tries + 1))
        pid="$(cat "$lock/pid" 2>/dev/null)" || pid=""
        if { [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; } || { [ -z "$pid" ] && [ "$tries" -ge 100 ]; }; then
            rm -rf "$lock"; continue
        fi
        sleep 0.1
    done
    "$@"
    [ "$held" -eq 1 ] && rm -rf "$lock"
    return 0
}

# _sprintbias_flaky_note WHO — one note line: date and time, WHO, the run counts, and the
# run's failed-script count when SB_RUN_FAILED is set.
_sprintbias_flaky_note() {
    local n="${SB_RUN_FAILED:-}" w=scripts
    [ "$n" = 1 ] && w=script
    printf -- '- %s · %s · %s of %s runs failed%s' "$(date '+%Y-%m-%d %H:%M')" "$1" "$SB_FAILS" "$SB_RUNS" "${n:+ · $n $w failed in the run}"
}

# _sprintbias_flaky_find PREFIX — the first open bug whose title starts with PREFIX.
_sprintbias_flaky_find() {
    local f first t
    for f in docs/bugs/[0-9]*.md; do
        [ -f "$f" ] || continue
        IFS= read -r first < "$f" || true
        t="${first#\# Bug }"; t="${t#*: }"
        [[ "$t" == "$1"* ]] && { printf '%s' "$f"; return 0; }
    done
    return 1
}

# _sprintbias_flaky_file TITLE PROBLEM STEPS DONE NOTE — a new bug, its sections filled;
# sets SB_FLAKY_BUG and SB_FLAKY_NEW=1, else warns once.
_sprintbias_flaky_file() {
    local out path tmp
    out="$(bash "$_SPRINTBIAS_LIB_DIR/scripts/create-bug.sh" "$1" 2>&1 </dev/null)" || true
    path="$(printf '%s\n' "$out" | LC_ALL=C tr -d '\033' | grep -o 'docs/bugs/[^[:space:]]*\.md' | tail -1)" || true
    if [ -z "$path" ] || [ ! -f "$path" ]; then
        echo "⚠ Could not file the flaky-test bug \`$1\` (./sprint.sh newbug: $(printf '%s' "$out" | LC_ALL=C tr -d '\033' | sed 's/\[[0-9;]*m//g' | head -1)); file it by hand." >&2
        return 0
    fi
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-flaky.XXXXXX") || return 0
    SB_PROBLEM="$2" SB_STEPS="$3" SB_DONE="$4" SB_NOTE="$5" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        BEGIN {
            body["## Problem"] = ENVIRON["SB_PROBLEM"]
            body["## Steps to reproduce"] = ENVIRON["SB_STEPS"]
            body["## Success criteria"] = ENVIRON["SB_DONE"]
            body["## Notes"] = ENVIRON["SB_NOTE"]
        }
        sb_fence($0, fence) { fence = !fence }
        !fence && incom { if (index($0, "-->")) incom = 0; next }
        !fence && /^<!--/ { if (!index($0, "-->")) incom = 1; next }
        !fence && /^## / { skip = 0 }
        !fence && ($0 in body) { print; print ""; print body[$0]; print ""; skip = 1; next }
        skip { next }
        { sub(/\[CRITICAL [|] HIGH [|] MEDIUM [|] LOW\]/, "LOW"); print }
    ' "$path" > "$tmp" && cat "$tmp" > "$path"
    rm -f "$tmp"
    SB_FLAKY_BUG="$path" SB_FLAKY_NEW=1
    return 0
}

_sprintbias_flaky_bug_locked() {
    local cmd="$1" who="$2" tail="${3:-}" f note how key lead
    [ -n "$tail" ] || tail="      (output not kept)"
    cmd="$(printf '%s' "$cmd" | LC_ALL=C tr '\r\n' '  ')"
    note="$(_sprintbias_flaky_note "$who")"
    SB_FLAKY_BUG="" SB_FLAKY_NEW=0
    key="Flaky test: $cmd ("   # set apart: a "(" inside $(...) misleads the shell-check scan
    if f="$(_sprintbias_flaky_find "$key")"; then
        _sprintbias_section_append "$f" Notes "$note" && SB_FLAKY_BUG="$f"
        return 0
    fi
    case "$SB_FAIL_RC" in ''|*[!0-9]*) how="${SB_FAIL_RC:-failed}" ;; *) how="exited $SB_FAIL_RC" ;; esac
    lead="failed, then passed on a rerun ($who): $SB_FAILS of $SB_RUNS runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it."
    case "$how" in "timed out"*) lead="hung and was stopped ($who) by TEST_TIMEOUT. A hang holds the whole run; find what it waits on (a port, a prompt, a watcher) and fix it." ;; esac
    _sprintbias_flaky_file "Flaky test: $cmd ($who)" \
"\`$cmd\` $lead

The failing run $how. Its failing output:

$tail" \
"1. From the project root, run \`$cmd\` several times.
2. Compare a failing run's output with a passing one." \
"- [ ] \`$cmd\` passes on every run." "$note"
}

_sprintbias_flaky_run_bug_locked() {
    local who="$1" list="$2" f note n
    n="$(printf '%s\n' "$list" | grep -c .)"
    note="$(_sprintbias_flaky_note "$who") · $(printf '%s\n' "$list" | sed -nE 's/^`([^`]*)`.*/\1/p' | paste -sd ',' - | sed 's/,/, /g')"
    SB_FLAKY_BUG="" SB_FLAKY_NEW=0
    if f="$(_sprintbias_flaky_find "Flaky suite run:")"; then
        _sprintbias_section_append "$f" Notes "$note" && SB_FLAKY_BUG="$f"
        return 0
    fi
    _sprintbias_flaky_file "Flaky suite run: $n scripts failed together and passed alone ($who)" \
"$n scripts failed together in one suite run ($who), then each passed alone. Several scripts failing at once and passing alone points at the run, not each script: a busy machine, a shared port, file or clock. Find what they share and fix it once.

$(printf '%s\n' "$list" | sed 's/^/- /')" \
"1. From the project root, run the full suite on a busy machine (several runs at once).
2. Run each script above alone and compare its output with the suite's." \
"- [ ] The full suite passes on every run with these scripts in it." "$note"
}

# ── Reruns and flaky tests ───────────────────────────────────────────
# A failure that passes on a rerun is a flaky test, filed as a bug; the work keeps its pass.

# _sprintbias_cfg_whole KEY DEF -> config KEY as a whole number; absent reads DEF, invalid reads DEF
# with one warning on stderr. sprintbias_proof_reruns (default 2), sprintbias_test_timeout (900 s, 0 = none).
_sprintbias_cfg_whole() {
    local raw v
    raw="$(sprintbias_cfg "$1")"
    v="${raw%%#*}"
    v="$(printf '%s' "$v" | tr -d "\"' \t\r")"
    [ -n "$v" ] || { printf '%s' "$2"; return 0; }
    case "$v" in
        *[!0-9]*) ;;
        *) v="$(printf '%s' "$v" | sed 's/^0*//')"; v="${v:-0}"
           [ "${#v}" -le 9 ] && { printf '%s' "$v"; return 0; } ;;
    esac
    echo "⚠ $1=$raw is not a whole number; using $2." >&2
    printf '%s' "$2"
}
sprintbias_proof_reruns() { _sprintbias_cfg_whole PROOF_RERUNS 2; }
sprintbias_test_timeout() { _sprintbias_cfg_whole TEST_TIMEOUT 900; }

# sprintbias_tail_block FILE -> FILE's failure lines (first 30 + count; a PASS or ok line
# never counts, even when its name says fail) and last line, else its
# last 20 lines, as an indented markdown code block with fence markers escaped.
sprintbias_tail_block() {
    LC_ALL=C tr -d '\r' < "$1" | LC_ALL=C awk '
        { tail[NR % 20] = $0 }
        /[^[:space:]]/ { last = $0; lastkept = 0 }
        /^[[:space:]]*(PASS|ok)([: ]|$)/ { next }
        index($0, "FAIL") || index($0, "✗") || index($0, "not ok") || index($0, "Error") {
            n++
            if (n <= 30) { kept[n] = $0; lastkept = 1 }
        }
        END {
            if (!n) { for (i = (NR > 20 ? NR - 19 : 1); i <= NR; i++) print tail[i % 20]; exit }
            for (i = 1; i <= n && i <= 30; i++) print kept[i]
            if (n > 30) print "… " (n - 30) " more failure lines"
            if (!lastkept) print last
        }' | LC_ALL=C sed -E 's/^([[:space:]]*)(```|~~~)/\1\\\2/; s/^/      /'
}

# _sprintbias_sig_default CMD… -> run CMD with SIGINT/SIGQUIT/SIGPIPE at their defaults
# (an agent's shell or a background step can start with them ignored).
_sprintbias_sig_default() {
    command -v python3 >/dev/null 2>&1 || { "$@"; return; }
    python3 -c 'import os, signal, sys
for s in (signal.SIGINT, signal.SIGQUIT, signal.SIGPIPE): signal.signal(s, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])' "$@"
}

# sprintbias_run_reruns CMD LOG RERUNS [tee] -> run CMD until it passes (at most 1+RERUNS), each run bounded
# by TEST_TIMEOUT; sets SB_RUNS SB_FAILS SB_RC SB_HUNG, and SB_FAIL_RC SB_FAIL_TAIL after a fail. A hang
# (SB_HUNG = 'test hung: CMD (Nm)', SB_RC 124) never reruns. Returns 0; read SB_RC.
sprintbias_run_reruns() {
    local cmd="$1" log="$2" max="$3" mode="${4:-}" had_e=0 t0 secs
    case "$-" in *e*) had_e=1; set +e ;; esac
    secs="${SB_TEST_TIMEOUT:=$(sprintbias_test_timeout)}"   # read once per process: one warning
    SB_RUNS=0 SB_FAILS=0 SB_RC=0 SB_FAIL_RC="" SB_FAIL_TAIL="" SB_HUNG=""
    while :; do
        SB_RUNS=$((SB_RUNS + 1)) t0=$SECONDS
        if [ "$mode" = tee ]; then
            sprintbias_run_bounded "$secs" - _sprintbias_sig_default bash -c "$cmd" 2>&1 | tee "$log"
            SB_RC=${PIPESTATUS[0]}
        else
            sprintbias_run_bounded "$secs" - _sprintbias_sig_default bash -c "$cmd" >"$log" 2>&1
            SB_RC=$?
        fi
        [ "$SB_RC" -eq 0 ] && break
        SB_FAILS=$((SB_FAILS + 1)) SB_FAIL_RC="$SB_RC"
        SB_FAIL_TAIL="$(sprintbias_tail_block "$log")"
        if [ "$SB_RC" -eq 124 ] && [ "$secs" -gt 0 ] && [ $((SECONDS - t0)) -ge "$secs" ]; then
            SB_FAIL_RC="timed out after ${secs}s"
            SB_HUNG="test hung: $(printf '%s' "$cmd" | LC_ALL=C tr '\r\n' '  ') ($([ "$secs" -ge 60 ] && echo "$((secs / 60))m" || echo "${secs}s"))"
            echo "  ⏱ $SB_HUNG; stopped, no rerun"; break
        fi
        [ "$SB_FAILS" -gt "$max" ] && break
        echo "  ↻ exit $SB_RC; rerun $SB_FAILS of $max: $cmd"
    done
    [ "$had_e" -eq 1 ] && set -e
    return 0
}

# _sprintbias_section_append FILE HEADING LINE — LINE goes last in FILE's
# column-0 '## HEADING' section (outside fences), before its trailing blank
# lines; no such section: one is added at the end of the file.
_sprintbias_section_append() {
    local tmp
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-section.XXXXXX") || return 1
    SB_H="## $2" SB_LINE="$3" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        BEGIN { h = ENVIRON["SB_H"]; l = ENVIRON["SB_LINE"] }
        function flush() { printf "%s", pend; pend = "" }
        sb_fence($0, fence) { fence = !fence; flush(); print; next }
        fence { print; next }
        $0 == h && !done { ins = 1; print; next }
        ins && /^## / { print l; print ""; pend = ""; ins = 0; done = 1; print; next }
        ins && /^[[:space:]]*$/ { pend = pend $0 "\n"; next }
        { flush(); print }
        END {
            if (ins) print l
            else if (!done) { print ""; print h; print ""; print l }
        }
    ' "$1" > "$tmp" && cat "$tmp" > "$1"
    rm -f "$tmp"
}
