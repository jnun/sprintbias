# shellcheck shell=bash
# flaky-lib.sh — flaky-test bugs, sourced by proof.sh and polish-lib.sh after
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
    local cmd="$1" who="$2" tail="${3:-}" f note how key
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
    _sprintbias_flaky_file "Flaky test: $cmd ($who)" \
"\`$cmd\` failed, then passed on a rerun ($who): $SB_FAILS of $SB_RUNS runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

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
