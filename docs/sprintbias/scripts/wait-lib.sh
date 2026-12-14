# shellcheck shell=bash
# wait-lib.sh — the wait (task 920), sourced by sprintbias_run_bounded when its caller sets
# SPRINTBIAS_WAIT_JOBS. In a headless session, ending the turn ends the session; a session that
# ends with no JSON result while a tool command it started still runs (its tool shell,
# scripts/tool-shell.sh, recorded it in the run mark's group record and wrote no exit code yet)
# is waiting on that command. The run stops the CLI alone, lets the command finish within the
# session's time limit, and hands its exit code and output tail to the resume.

# _sprintbias_open_jobs MARK -> one pgid per line: each tool command MARK's tool shells recorded
# (scripts/tool-shell.sh) that still runs, its shell alive with the recorded start time and no exit
# code written yet. Leaves the record in place.
_sprintbias_open_jobs() {
    local f g t now _sb_gfile
    case "${1:-}" in SPRINTBIAS_RUN_*) ;; *) return 0 ;; esac
    case "$1" in *[!A-Za-z0-9_]*) return 0 ;; esac
    _sprintbias_groups_file "$1"; f="$_sb_gfile"
    [ -s "$f" ] || return 0
    awk '/^#[0-9]+ / { k = substr($1, 2); $1 = ""; st[k] = substr($0, 2); next }
         /^![0-9]+ / { done[substr($1, 2)] = 1 }
         END { for (k in st) if (!(k in done)) print k, st[k] }' "$f" 2>/dev/null \
    | while read -r g t; do
        now="$(LC_ALL=C ps -o lstart= -p "$g" 2>/dev/null)" || continue
        now="$(echo $now)"
        [ -n "$now" ] && [ "$now" = "$t" ] && printf '%s\n' "$g"
    done
    return 0
}

# _sprintbias_job_out PGID -> the regular file a tool command's output goes to (its shell's
# stdout, else the newest process in its group with one), read while it runs: /proc on Linux,
# lsof on macOS. Nothing when none is a file (a pipe, a terminal) or neither tool can tell.
_sprintbias_job_out() {
    local p o pids
    pids="$(LC_ALL=C ps -A -o pid=,pgid= 2>/dev/null | awk -v g="$1" '$2 == g && $1 != g {print $1}' | sort -rn)"
    for p in "$1" $pids; do
        o=""
        if [ -d "/proc/$p/fd" ]; then
            o="$(readlink "/proc/$p/fd/1" 2>/dev/null)" || o=""
        elif command -v lsof >/dev/null 2>&1; then
            o="$(lsof -a -p "$p" -d 1 -Fn 2>/dev/null | sed -n 's/^n//p' | head -1)" || o=""
        fi
        [ -n "$o" ] && [ -f "$o" ] && { printf '%s' "$o"; return 0; }
    done
    return 0
}

# _sprintbias_has_verdict LOG -> 0 when the session in LOG ended with a JSON result (any verdict).
_sprintbias_has_verdict() {
    [ -s "$1" ] || return 1
    sprintbias_interpret_run "$1" 0 >/dev/null 2>&1 || true
    sprintbias_session_result ""
    [ -n "${SPRINTBIAS_RESULT_VERDICT:-}" ]
}

# _sprintbias_stop_cli PID KEEP — stop PID and its tree except the processes in a process group
# KEEP (space-separated pgids) names: the CLI goes, the tool commands it is waiting on run on.
_sprintbias_stop_cli() {
    local pid="$1" keep=" $2 " todo all="" kids p list="" n=0 grace
    todo="$pid"
    while [ -n "$todo" ]; do
        all="$all $todo"; kids=""
        for p in $todo; do kids="$kids $(pgrep -P "$p" 2>/dev/null || true)"; done
        _sprintbias_squeeze "$kids"; todo="$_sb_sq"
    done
    for p in $all; do
        case "$keep" in *" $(LC_ALL=C ps -o pgid= -p "$p" 2>/dev/null | tr -d ' ') "*) continue ;; esac
        list="$list $p"
    done
    [ -n "${list// /}" ] || return 0
    # shellcheck disable=SC2086
    kill -TERM $list 2>/dev/null || true
    grace="${SPRINTBIAS_KILL_GRACE:-2}"
    case "$grace" in ''|*[!0-9]*) grace=2 ;; esac
    while kill -0 "$pid" 2>/dev/null && [ "$n" -lt $((grace * 5)) ]; do sleep 0.2; n=$((n + 1)); done
    # shellcheck disable=SC2086
    kill -KILL $list 2>/dev/null || true
    return 0
}

# _sprintbias_job_wait MARK LOG OUT DEADLINE — the wait (task 920): a session that ended with no
# JSON result in LOG while a tool command it started still runs leaves that command running until
# it exits, then writes OUT: a "#wait SECONDS EXITS" line, then each command, its exit code and
# the tail of its output for the resume. 0 when it waited, 1 when there was nothing to wait on,
# 124 when DEADLINE (epoch; 0 = none) passed first.
_sprintbias_job_wait() {
    local mark="$1" log="$2" out="$3" deadline="${4:-0}" jobs g f t0 open rc rcs="" body="" cmd o _sb_now _sb_gfile
    jobs="$(_sprintbias_open_jobs "$mark")"
    [ -n "$jobs" ] || return 1
    _sprintbias_has_verdict "$log" && return 1
    jobs="$(echo $jobs)"
    for g in $jobs; do o="$(_sprintbias_job_out "$g")"; eval "_sb_out_$g=\$o"; done
    sprintbias_now; t0="$_sb_now"
    while :; do
        open="$(_sprintbias_open_jobs "$mark")"
        [ -n "$open" ] || break
        sprintbias_now
        [ "$deadline" -gt 0 ] && [ "$_sb_now" -ge "$deadline" ] && return 124
        sleep 1
    done
    sprintbias_now
    _sprintbias_groups_file "$mark"; f="$_sb_gfile"
    for g in $jobs; do
        cmd="$(sed -n "s/^>$g //p" "$f" 2>/dev/null | tail -1)"
        rc="$(sed -n "s/^!$g //p" "$f" 2>/dev/null | tail -1)"
        eval "o=\${_sb_out_$g:-}"
        rcs="${rcs:+$rcs,}${rc:-?}"
        body="$body- Command: ${cmd:-unreadable (its shell recorded none)}
  Exit code: ${rc:-unreadable (the command ended without its shell recording one)}
"
        if [ -n "$o" ] && [ -r "$o" ]; then
            body="$body  Output, last 40 lines ($o):
\`\`\`
$(tail -n 40 "$o" 2>/dev/null)
\`\`\`
"
        else
            body="$body  Output: unreadable (it went to a pipe or a terminal, not a file)
"
        fi
    done
    printf '#wait %s %s\n%s' "$((_sb_now - t0))" "$rcs" "$body" > "$out"
    return 0
}

