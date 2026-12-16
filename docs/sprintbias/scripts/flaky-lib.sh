# shellcheck shell=bash
# flaky-lib.sh — test reruns and failure lines, sourced by signoff-lib.sh after lib.sh. Not a
# command: a test that failed and then passed on a rerun is a flaky test, and proof.sh and the
# plan's close send it to the fix pass (sprintbias_fix_pass in signoff-lib.sh).

# ── Reruns ───────────────────────────────────────────────────────────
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

# sprintbias_setup_line FILE -> the first of FILE's failure lines (as _step_proof writes them)
# that names missing local setup, trimmed to 200 characters: an unset variable (`X is not set`,
# X in capitals), a required one (`X is required`, X shaped like an environment name: `$X`, an
# underscore, or the word env on the line), `command not found`, a refused connection, no
# simulator or device. Prints nothing for any other failure, a line that asserts or expects or
# a test's own title (a test about such a message), or a missing or empty FILE.
sprintbias_setup_line() {
    [ -s "${1:-}" ] || return 0
    LC_ALL=C tr -d '\r' < "$1" | LC_ALL=C awk '
        /^Failing command: / { next }
        { l = tolower($0) }
        index(l, "assert") || index(l, "expected") { next }
        /^[[:space:]]*(●|✕|✗|✘|×|not ok|FAIL|--- FAIL|[0-9]+\) )/ { next }
        /(^|[^A-Za-z0-9_])\$?[A-Z][A-Z0-9_]+ (is not set|is unset|must be set|not set)/ \
          || /(^|[^A-Za-z0-9_])(\$[A-Z][A-Z0-9_]*|[A-Z][A-Z0-9]*_[A-Z0-9_]+) is required/ \
          || (l ~ /env/ && /(^|[^A-Za-z0-9_])[A-Z][A-Z0-9_]+ is required/) \
          || index(l, "command not found") || index(l, "connection refused") || index(l, "econnrefused") \
          || l ~ /(^|[^a-z])no (available |connected |matching )?(simulator|device)s?( |\.|:|!|\/|$)/ \
          || l ~ /unable to find (a|any) (available |connected |matching )?(simulator|device|destination)s?( |\.|:|$)/ \
          || l ~ /(simulator|device)s? (not found|unavailable)/ {
            sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, "")
            print substr($0, 1, 200); exit
        }'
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
# by TEST_TIMEOUT; sets SB_RUNS SB_FAILS SB_RC SB_HUNG SB_SAME SB_OWNER, and SB_FAIL_RC SB_FAIL_TAIL after a
# fail. A hang (SB_HUNG = 'test hung: CMD (Nm)', SB_RC 124) never reruns. A rerun that fails with the
# same failure lines (sprintbias_tail_block) as the run before it stops the reruns (SB_SAME=1): the
# failure is deterministic. When the caller sets SB_RERUN_OWNER to a function, it is called once
# after the first failure with CMD and the failure lines; a non-empty answer (who is changing the
# failing file) stops the reruns and lands in SB_OWNER. Returns 0; read SB_RC.
# shellcheck disable=SC2034  # the SB_* results are read by the callers (proof.sh, signoff-lib.sh)
sprintbias_run_reruns() {
    local cmd="$1" log="$2" max="$3" mode="${4:-}" had_e=0 t0 secs
    case "$-" in *e*) had_e=1; set +e ;; esac
    secs="${SB_TEST_TIMEOUT:=$(sprintbias_test_timeout)}"   # read once per process: one warning
    local prev=""
    SB_RUNS=0 SB_FAILS=0 SB_RC=0 SB_FAIL_RC="" SB_FAIL_TAIL="" SB_HUNG="" SB_SAME="" SB_OWNER=""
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
        if [ "$SB_FAILS" -eq 1 ] && [ -n "${SB_RERUN_OWNER:-}" ]; then
            SB_OWNER="$("$SB_RERUN_OWNER" "$cmd" "$SB_FAIL_TAIL" 2>/dev/null)" || SB_OWNER=""
            [ -n "$SB_OWNER" ] && { echo "  ■ fails in $SB_OWNER; stopped, no rerun"; break; }
        fi
        if [ "$SB_FAILS" -gt 1 ] && [ "$SB_FAIL_TAIL" = "$prev" ]; then
            SB_SAME=1; echo "  ■ same failure as the run before: deterministic; stopped, no rerun"; break
        fi
        prev="$SB_FAIL_TAIL"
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
