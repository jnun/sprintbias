# shellcheck shell=bash
# docs/sprintbias/lib.sh — shared helper library for SprintBias scripts
# Sourced (not executed) — no shebang or set -euo pipefail; the caller provides those.
#
# Source this once at the top of any script that needs config or AI access:
#
#     source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
#
# Each function's own header comment says what it does; find one with
# grep -n '^NAME()' docs/sprintbias/lib.sh.

_SPRINTBIAS_LIB_DIR="${BASH_SOURCE[0]%/*}"
[ "$_SPRINTBIAS_LIB_DIR" != "${BASH_SOURCE[0]}" ] || _SPRINTBIAS_LIB_DIR=.
_SPRINTBIAS_LIB_DIR="$(cd "$_SPRINTBIAS_LIB_DIR" && pwd)"

# ── Colours ──────────────────────────────────────────────────────────
# Honour NO_COLOR by blanking the codes. Consumed by sourcing scripts.
# shellcheck disable=SC2034
if [ -n "${NO_COLOR:-}" ]; then
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' DIM='' BOLD='' NC=''
else
    RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'
    BLUE=$'\033[0;34m'; CYAN=$'\033[0;36m'; DIM=$'\033[2m'
    BOLD=$'\033[1m';   NC=$'\033[0m'
fi

# ── Fences ───────────────────────────────────────────────────────────
# SPRINTBIAS_AWK_FENCE: sb_fence(s, open) is true on a line that opens (open 0) or closes (open 1) a fence
# shellcheck disable=SC2016
SPRINTBIAS_AWK_FENCE='
function sb_fence(s, open,    c, n) {
    sub(/^[ \t]+/, "", s); sub(/[ \t\r]+$/, "", s)
    c = substr(s, 1, 1)
    if (c != "`" && c != "~") return 0
    n = 1; while (substr(s, n + 1, 1) == c) n++
    if (n < 3) return 0
    s = substr(s, n + 1)
    if (open) return (c == _sb_fc && n >= _sb_fn && s == "")
    if (c == "`" && index(s, "`")) return 0
    _sb_fc = c; _sb_fn = n
    return 1
}
'

# SPRINTBIAS_AWK_PROOF: sb_proof(s) is true for a dated **Proof**: line whose result (text after
# its last ' · ') starts with the word pass; callers track ## Completed and fences.
# shellcheck disable=SC2016
SPRINTBIAS_AWK_PROOF='
function sb_proof(s,    i, r) {
    s = tolower(s); sub(/[ \t\r]+$/, "", s)
    if (s !~ /^(- )?\*\*proof(\*\*:|:\*\*)[[:space:]]*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) return 0
    if (s ~ /[[:space:]]pass\.?$/) return 1
    r = ""
    while ((i = index(s, " · ")) > 0) { s = substr(s, i + length(" · ")); r = s }
    sub(/^[ \t*`_]+/, "", r)
    return (r ~ /^pass($|[^a-z0-9_\/-])/)
}
'

# ── Shell utilities ──────────────────────────────────────────────────

# sprintbias_now -> sets _sb_now to the epoch second, read in the shell. Bash 3.2 has no
# builtin clock, so lib.sh reads date once and adds $SECONDS (whole seconds since this
# shell started; subshells share it), and hot paths start no process for the time.
_SB_T0=$(( $(date +%s 2>/dev/null || echo 0) - SECONDS ))
sprintbias_now() {
    [ -n "${_SB_T0:-}" ] || _SB_T0=$(( $(date +%s 2>/dev/null || echo 0) - SECONDS ))
    _sb_now=$((_SB_T0 + SECONDS))
}

# _sprintbias_lower TEXT -> sets _sb_lower to TEXT with ASCII A-Z lowered, with no subshell.
_sprintbias_lower() {
    local s="$1" o="" c t i U=ABCDEFGHIJKLMNOPQRSTUVWXYZ L=abcdefghijklmnopqrstuvwxyz
    for ((i = 0; i < ${#s}; i++)); do
        c="${s:i:1}"
        case "$U" in *"$c"*) t="${U%%"$c"*}"; c="${L:${#t}:1}" ;; esac
        o="$o$c"
    done
    _sb_lower="$o"
}

# _sprintbias_squeeze WORDS -> sets _sb_sq to WORDS split on blanks and newlines and
# joined by single spaces (what $(echo $WORDS) gives, with no subshell).
_sprintbias_squeeze() {
    local IFS=$' \t\n'
    # shellcheck disable=SC2086
    set -f; set -- $1; set +f
    _sb_sq="$*"
}

# _sprintbias_iso_utc EPOCH -> sets _sb_iso to EPOCH as 2026-12-11T05:53:58Z (UTC), by
# integer arithmetic (days to civil date, proleptic Gregorian).
_sprintbias_iso_utc() {
    local s="$1" z era doe yoe y doy mp d m
    z=$((s / 86400 + 719468)); s=$((s % 86400))
    era=$((z / 146097)); doe=$((z - era * 146097))
    yoe=$(((doe - doe / 1460 + doe / 36524 - doe / 146096) / 365))
    y=$((yoe + era * 400)); doy=$((doe - (365 * yoe + yoe / 4 - yoe / 100)))
    mp=$(((5 * doy + 2) / 153)); d=$((doy - (153 * mp + 2) / 5 + 1))
    if [ "$mp" -lt 10 ]; then m=$((mp + 3)); else m=$((mp - 9)); y=$((y + 1)); fi
    printf -v _sb_iso '%04d-%02d-%02dT%02d:%02d:%02dZ' "$y" "$m" "$d" \
        $((s / 3600)) $((s % 3600 / 60)) $((s % 60))
}

sed_escape() {
    printf '%s' "$1" | sed 's;[&/\\];\\&;g'
}

# Detect GNU vs BSD sed once per invocation — `sed --version` is a subprocess
# and sed_inplace runs in hot loops (config writes, task rewrites).
_SPRINTBIAS_SED_GNU=""
sed_inplace() {
    if [ -z "$_SPRINTBIAS_SED_GNU" ]; then
        if sed --version 2>/dev/null | grep -q GNU; then
            _SPRINTBIAS_SED_GNU=1
        else
            _SPRINTBIAS_SED_GNU=0
        fi
    fi
    if [ "$_SPRINTBIAS_SED_GNU" = 1 ]; then
        sed -i "$@"
    else
        sed -i '' "$@"
    fi
}

# move_file SRC DEST — the lifecycle move: git mv SRC DEST || mv SRC DEST (untracked files too).
move_file() {
    git mv "$1" "$2" 2>/dev/null || mv "$1" "$2" || return
    local b="${2##*/}"
    case "$2" in *tasks/review/*.md|*tasks/done/*.md) sprintbias_scratch_drop "${b%%-*}" ;; esac
}

# sprintbias_scratch NAME — make docs/tmp/scratch/NAME/ and export its absolute path as
# SPRINTBIAS_SCRATCH, the session's place to try things. Declare it local first to scope it.
sprintbias_scratch() {
    [ -d "docs/tmp/scratch/$1" ] || mkdir -p "docs/tmp/scratch/$1" 2>/dev/null || return 0
    SPRINTBIAS_SCRATCH="$PWD/docs/tmp/scratch/$1"; export SPRINTBIAS_SCRATCH
}
# sprintbias_scratch_drop NAME — remove docs/tmp/scratch/NAME/ (its task landed, its lane ended).
sprintbias_scratch_drop() { [ -n "$1" ] && [ -d "docs/tmp/scratch/$1" ] || return 0; rm -rf "docs/tmp/scratch/$1" 2>/dev/null || true; }

# sprintbias_kill_tree PID… — TERM each PID and its whole tree leaves-first, then KILL survivors
# whose start time is unchanged after SPRINTBIAS_KILL_GRACE (2) s. Safe under set -e; returns 0.
sprintbias_kill_tree() {
    local all="" todo="" kids p alive n=0 grace before csv
    for p in "$@"; do
        case "$p" in ''|*[!0-9]*) ;; *) [ "$p" -gt 1 ] && todo="$todo $p" ;; esac
    done
    todo="${todo# }"
    [ -n "$todo" ] || return 0
    while [ -n "$todo" ]; do
        all="$todo $all"
        kids=""
        for p in $todo; do kids="$kids $(pgrep -P "$p" 2>/dev/null || true)"; done
        _sprintbias_squeeze "$kids"; todo="$_sb_sq"
    done
    _sprintbias_squeeze "$all"; all="$_sb_sq"
    csv="${all// /,}"
    before="$({ ps -o pid=,lstart= -p "$csv" 2>/dev/null || true; } | awk '{$1=$1; print}')"
    # shellcheck disable=SC2086
    kill -TERM $all 2>/dev/null || true
    grace="${SPRINTBIAS_KILL_GRACE:-2}"
    case "$grace" in ''|*[!0-9]*) grace=2 ;; esac
    while :; do
        alive="$({ ps -o pid=,stat= -p "$csv" 2>/dev/null || true; } | awk '$2 !~ /^Z/ {print $1}' | tr '\n' ' ')"
        alive="$(echo $alive)"
        [ -z "$alive" ] && return 0
        [ "$n" -ge $((grace * 5)) ] && break
        csv="${alive// /,}"
        sleep 0.2; n=$((n + 1))
    done
    alive="$({ printf '%s\n--\n' "$before"; ps -o pid=,lstart= -p "${alive// /,}" 2>/dev/null || true; } \
        | awk '/^--$/ {s = 1; next} {$1 = $1} !s {b[$0] = 1; next} ($0 in b) {print $1}' | tr '\n' ' ')"
    # shellcheck disable=SC2086
    [ -n "${alive// /}" ] && kill -KILL $alive 2>/dev/null || true
    return 0
}

# sprintbias_run_mark -> sets _sb_mark to a fresh SPRINTBIAS_RUN_<epoch>_<random> mark, no subshell;
# set it in the run's own subshell (sprintbias_mark_env) so sprintbias_kill_marked finds its
# processes. Bash reseeds $RANDOM per subshell, so parallel jobs' marks differ too.
sprintbias_run_mark() {
    local _sb_now
    sprintbias_now
    _sb_mark="SPRINTBIAS_RUN_${_sb_now}_$$${RANDOM}${RANDOM}${RANDOM}"
}

# _sprintbias_marked_pids MARK -> pids of this user's processes started with MARK=1 in their
# environment (/proc on Linux, ps -E on macOS). macOS reads the environment only of the young
# orphans (_sprintbias_young_procs SINCE roots); with none it starts no second ps.
_sprintbias_marked_pids() {
    local since="" pids=""
    case "${1:-}" in SPRINTBIAS_RUN_*) ;; *) return 0 ;; esac
    case "$1" in *[!A-Za-z0-9_]*) return 0 ;; esac
    if [ -r /proc/self/environ ]; then
        _SB_MARK_PAT="$1=1" python3 -c '
import os, re
pat = os.environ["_SB_MARK_PAT"].encode()
me = os.getpid()
for d in os.listdir("/proc"):
    if not d.isdigit() or int(d) == me:
        continue
    try:
        env = open("/proc/%s/environ" % d, "rb").read().split(b"\0")
    except OSError:
        continue
    if pat in env:
        print(d)
' 2>/dev/null || true
    else
        local p g young _sb_since
        _sprintbias_since "$1"; since="$_sb_since"
        if [ -n "$since" ]; then
            young="$(_sprintbias_young_procs "$since" roots)"
            while read -r p g; do [ -n "$p" ] && pids="${pids:+$pids,}$p"; done <<< "$young"
            [ -n "$pids" ] || return 0
            set -- "$1" -p "$pids"
        else
            set -- "$1" -U "$EUID"
        fi
        ps -E -ww "$2" "$3" -o pid=,command= 2>/dev/null \
            | _SB_MARK_PAT="$1=1" awk 'index($0 " ", " " ENVIRON["_SB_MARK_PAT"] " ") { print $1 }' \
            || true
    fi
}

# _sprintbias_since MARK — sets _sb_since to the epoch MARK was made (sprintbias_run_mark), with
# no subshell; empty for a mark without one or one from the future.
_sprintbias_since() {
    local since="" _sb_now
    _sb_since=""
    case "$1" in SPRINTBIAS_RUN_[0-9]*_?*) since="${1#SPRINTBIAS_RUN_}"; since="${since%%_*}" ;; esac
    case "$since" in ''|*[!0-9]*) return 0 ;; esac
    sprintbias_now
    [ "$since" -le "$_sb_now" ] && _sb_since="$since"
    return 0
}

# _sprintbias_procs -> sets _sb_procs to "pid ppid pgid etime lstart comm" for each of this user's
# processes and _sb_procs_read=1: the one process list a sweep (sprintbias_kill_marked) shares.
_sprintbias_procs() {
    _sb_procs="$(LC_ALL=C ps -U "$EUID" -o pid=,ppid=,pgid=,etime=,lstart=,comm= 2>/dev/null)" || _sb_procs=""
    _sb_procs_read=1
}

# _sprintbias_young_procs SINCE [roots] -> "pid pgid" of this user's processes started since SINCE (all when empty; 5 s slack), from
# the sweep's list when read. roots keeps orphans (a swept run's leftovers are orphans or under one), minus group leaders that are
# launchd's services (/System/, /usr/libexec/) or a run lock's caffeinate (sprintbias_run_lock): a sweep reads no environment for them.
_sprintbias_young_procs() {
    local w=-1 _sb_now procs="${_sb_procs:-}"
    if [ -n "${1:-}" ]; then sprintbias_now; w=$((_sb_now - $1 + 5)); fi
    # A here-string feeds the list to awk with no subshell.
    [ "${_sb_procs_read:-0}" = 1 ] || procs="$(LC_ALL=C ps -U "$EUID" -o pid=,ppid=,pgid=,etime=,lstart=,comm= 2>/dev/null)" || true
    awk -v w="$w" -v roots="${2:-}" '
        NF >= 4 { live[$1] = 1; t = $4; d = 0
          if (roots != "" && $2 == 1 && $3 == $1 && $10 ~ /^\/(System|usr\/libexec)\/|(^|\/)caffeinate$/) next
          if (index(t, "-")) { split(t, a, "-"); d = a[1]; t = a[2] }
          m = split(t, b, ":"); s = 0
          for (i = 1; i <= m; i++) s = s * 60 + b[i]
          if (w < 0 || s + d * 86400 <= w) { n++; p[n] = $1; pp[n] = $2; g[n] = $3 } }
        END { for (i = 1; i <= n; i++)
                if (roots == "" || pp[i] <= 1 || !(pp[i] in live)) print p[i], g[i] }' <<< "$procs" || true
}

# _sprintbias_groups_file MARK — sets _sb_gfile to the file where a run's tool shells record
# their process groups (scripts/tool-shell.sh, sprintbias_mark_env).
_sprintbias_groups_file() {
    _sb_gfile="${TMPDIR:-/tmp}/sbgroups.$1"
}

# _sprintbias_group_pids MARK -> pids still in a process group MARK's tool shells recorded,
# started since MARK and outside this shell's group; reused pgids are skipped. Clears the record.
# Reads the sweep's process list (_sprintbias_procs), so it starts no ps of its own once read.
_sprintbias_group_pids() {
    local f groups w=-1 _sb_since _sb_gfile _sb_now
    case "${1:-}" in SPRINTBIAS_RUN_*) ;; *) return 0 ;; esac
    case "$1" in *[!A-Za-z0-9_]*) return 0 ;; esac
    _sprintbias_groups_file "$1"; f="$_sb_gfile"
    [ -s "$f" ] || { [ ! -e "$f" ] || rm -f "$f"; return 0; }
    groups="$(cat "$f")"
    rm -f "$f"
    [ "${_sb_procs_read:-0}" = 1 ] || { local _sb_procs _sb_procs_read; _sprintbias_procs; }
    _sprintbias_since "$1"
    if [ -n "$_sb_since" ]; then sprintbias_now; w=$((_sb_now - _sb_since + 5)); fi
    # The record (a group per line, "#GROUP START" lines), "--", then the process list.
    { printf '%s\n--\n' "$groups"; printf '%s\n' "$_sb_procs"; } | awk -v w="$w" -v me="$$" '
        /^--$/ { s = 1; next }
        !s && /^[0-9]+$/ { g[$1] = 1; next }
        !s && /^#[0-9]+ / { k = substr($1, 2); $1 = ""; r[k] = substr($0, 2); next }
        s && NF >= 9 { n++; pid[n] = $1; pg[n] = $3; et[n] = $4
          if ($1 == me) own = $3
          st[$1] = $5 " " $6 " " $7 " " $8 " " $9 }
        END {
          for (k in g) if ((k in r) && (k in st) && r[k] != st[k]) delete g[k]
          for (i = 1; i <= n; i++) {
            if (pg[i] <= 1 || pg[i] == own || !(pg[i] in g)) continue
            t = et[i]; d = 0
            if (index(t, "-")) { split(t, a, "-"); d = a[1]; t = a[2] }
            m = split(t, b, ":"); x = 0
            for (j = 1; j <= m; j++) x = x * 60 + b[j]
            if (w < 0 || x + d * 86400 <= w) print pid[i]
          } }' || true
}

# sprintbias_mark_env MARK — export MARK=1 and the tool-shell hook (CLAUDE_CODE_SHELL_PREFIX) in
# the run's own subshell; the person's prefix runs inside it. Never call it in the cleanup shell.
sprintbias_mark_env() {
    local hook="$_SPRINTBIAS_LIB_DIR/scripts/tool-shell.sh" f _sb_gfile
    _sprintbias_groups_file "$1"; f="$_sb_gfile"
    export "$1=1"
    export SPRINTBIAS_RUN_GROUPS="${SPRINTBIAS_RUN_GROUPS:+$SPRINTBIAS_RUN_GROUPS:}$f"
    [ -n "${SPRINTBIAS_USER_SHELL_PREFIX+set}" ] \
        || export SPRINTBIAS_USER_SHELL_PREFIX="${CLAUDE_CODE_SHELL_PREFIX:-}"
    export CLAUDE_CODE_SHELL_PREFIX="$hook"
}

# sprintbias_kill_marked WORD… — stop every process carrying each mark or pid WORD and all under
# them (sprintbias_kill_tree). Run on every way a run ends. Returns 0.
sprintbias_kill_marked() {
    local w pids="" _sb_procs="" _sb_procs_read=0
    # One process list serves every mark's lookups.
    for w in "$@"; do
        case "$w" in *[!A-Za-z0-9_]*) ;; SPRINTBIAS_RUN_*) _sprintbias_procs; break ;; esac
    done
    for w in "$@"; do
        case "$w" in
            SPRINTBIAS_RUN_*) pids="$pids $(_sprintbias_marked_pids "$w"; _sprintbias_group_pids "$w")" ;;
            *) pids="$pids $w" ;;
        esac
    done
    # shellcheck disable=SC2086
    sprintbias_kill_tree $pids
}

# ── Progress heartbeat ───────────────────────────────────────────────
# _sprintbias_heartbeat_start/_stop: tick dots on /dev/tty during a silent run; no-op without a
# tty or when an outer ticker owns the line. Pair _start with _stop; it exits with its shell.
_SPRINTBIAS_HEARTBEAT_PID=""
_SPRINTBIAS_HEARTBEAT_SKIPS=0
_sprintbias_heartbeat_start() {
    local owner
    # Skip if an outer ticker already owns the line, or there is no TTY.
    if [ -n "${_SPRINTBIAS_HEARTBEAT_ON:-}" ] || ! { true >/dev/tty; } 2>/dev/null; then
        _SPRINTBIAS_HEARTBEAT_SKIPS=$((${_SPRINTBIAS_HEARTBEAT_SKIPS:-0} + 1))
        return 0
    fi
    _SPRINTBIAS_HEARTBEAT_ON=1
    # This (sub)shell's pid: $$ names the top-level script, and bash 3.2 has
    # no BASHPID, so ask a child for its parent.
    owner="$(exec sh -c 'echo $PPID')"
    # The ticker writes only to /dev/tty, so a $(…) capture ends with CMD; TERM ends it at once.
    ( s=""
      trap 'kill "$s" 2>/dev/null; exit 0' TERM
      n=0
      while kill -0 "$owner" 2>/dev/null; do
          sleep "${SPRINTBIAS_HEARTBEAT_SECS:-2}" & s=$!
          wait "$s"
          kill -0 "$owner" 2>/dev/null || exit 0
          printf '.' >/dev/tty 2>/dev/null || exit 0
          n=$((n + 1))
          [ $((n % 48)) -eq 0 ] && printf '\n' >/dev/tty 2>/dev/null
      done ) </dev/null >/dev/null 2>&1 &
    _SPRINTBIAS_HEARTBEAT_PID=$!
    # disown so bash prints no "Terminated" job notice when we kill it.
    disown "$_SPRINTBIAS_HEARTBEAT_PID" 2>/dev/null || true
}
_sprintbias_heartbeat_stop() {
    # A skipped _start's pair only uncounts; the call that started the
    # ticker stops it and frees the line.
    if [ "${_SPRINTBIAS_HEARTBEAT_SKIPS:-0}" -gt 0 ]; then
        _SPRINTBIAS_HEARTBEAT_SKIPS=$((_SPRINTBIAS_HEARTBEAT_SKIPS - 1))
        return 0
    fi
    [ -n "${_SPRINTBIAS_HEARTBEAT_PID:-}" ] || return 0
    kill "$_SPRINTBIAS_HEARTBEAT_PID" 2>/dev/null || true
    _SPRINTBIAS_HEARTBEAT_PID=""
    # Close the dotted line so the next banner/result starts clean.
    { printf '\n' >/dev/tty; } 2>/dev/null || true
    unset _SPRINTBIAS_HEARTBEAT_ON 2>/dev/null || true
}

# kebab_case "Some Title!" -> "some-title"
kebab_case() {
    printf '%s' "$1" \
        | tr '[:upper:]' '[:lower:]' \
        | sed 's/[^a-zA-Z0-9-]/-/g; s/--*/-/g; s/^-//; s/-$//'
}

# sprintbias_slug NAME [MAXLEN] -> kebab-case slug of NAME, at most MAXLEN (50) chars, on stdout;
# a truncation note goes to stderr. Returns 1 with no output when NAME has no slug characters.
sprintbias_slug() {
    local name="$1" max="${2:-50}" slug
    slug="$(kebab_case "$name")"
    if [ "${#slug}" -gt "$max" ]; then
        slug="${slug:0:$max}"
        slug="${slug%-}"
        echo -e "${YELLOW}Note: Filename truncated to $max characters${NC}" >&2
    fi
    [ -n "$slug" ] || return 1
    printf '%s' "$slug"
}

# Settings, nearest first: env and --model, docs/sprintbias.local.conf (personal,
# gitignored; KEY= clears), docs/sprintbias.conf (team), then default.conf (shipped).
SPRINTBIAS_CONFIG_FILE="${SPRINTBIAS_CONFIG_FILE:-${_SPRINTBIAS_LIB_DIR%/*}/sprintbias.conf}"
SPRINTBIAS_CONFIG_LOCAL_FILE="${SPRINTBIAS_CONFIG_LOCAL_FILE:-${_SPRINTBIAS_LIB_DIR%/*}/sprintbias.local.conf}"
SPRINTBIAS_CONFIG_DEFAULT_FILE="${SPRINTBIAS_CONFIG_DEFAULT_FILE:-${_SPRINTBIAS_LIB_DIR}/default.conf}"
# A personal file at the old path (a pull never moves it) moves on first use;
# an old team file with no new one, or an old state file, means setup.sh has
# not run since the update (beside docs/sprintbias.conf it is an older copy).
if [ -f "${_SPRINTBIAS_LIB_DIR}/config.local" ] && [ ! -e "$SPRINTBIAS_CONFIG_LOCAL_FILE" ]; then
    mv "${_SPRINTBIAS_LIB_DIR}/config.local" "$SPRINTBIAS_CONFIG_LOCAL_FILE" 2>/dev/null \
        && echo "▸ Moved docs/sprintbias/config.local → docs/sprintbias.local.conf (its new home)." >&2
fi
if { [ -f "${_SPRINTBIAS_LIB_DIR}/config" ] && [ ! -e "$SPRINTBIAS_CONFIG_FILE" ]; } \
   || [ -f "${_SPRINTBIAS_LIB_DIR}/DOC_STATE.md" ]; then
    echo "⚠ docs/sprintbias/ still holds this project's config or DOC_STATE.md: re-run setup.sh to move them to docs/sprintbias.conf and docs/sprintbias.state." >&2
fi

# ── Config reader ────────────────────────────────────────────────────
# _sprintbias_cfg_read_file KEY FILE -> prints KEY's value (maybe empty), returns 0; 1 when absent.
_sprintbias_cfg_read_file() {
    local _sb_rv
    _sprintbias_cfg_file_v "$1" "$2" || return 1
    printf '%s\n' "$_sb_rv"
}

# _sprintbias_cfg_file_v KEY FILE -> sets _sb_rv to KEY's value in FILE; 1 when absent.
_sprintbias_cfg_file_v() {
    # Read in the shell, no subprocess: loading lib.sh reads several keys, and
    # every command loads it. A line loop beats one whole-file read here (bash
    # reads -d '' a byte at a time). The last KEY= line wins.
    local key="$1" file="$2" line val found=0
    [ -f "$file" ] && [ -r "$file" ] || return 1
    while IFS= read -r line || [ -n "$line" ]; do
        # A file saved with Windows line ends (a config moved whole) reads the same.
        case "$line" in "$key="*) val="${line#"$key="}"; val="${val%$'\r'}"; found=1 ;; esac
    done < "$file"
    [ "$found" = 1 ] || return 1
    _sb_rv="$val"
}

# sprintbias_cfg KEY -> KEY's value: sprintbias.local.conf, then sprintbias.conf, then
# default.conf; empty when absent. KEY= in a nearer file clears a farther value.
sprintbias_cfg() {
    local _sb_cfg
    sprintbias_cfg_get "$1" && printf '%s\n' "$_sb_cfg"
    return 0
}

# sprintbias_cfg_get KEY -> sets _sb_cfg to KEY's value as sprintbias_cfg reads it, with no
# subshell; returns 1 (and _sb_cfg empty) when no file sets KEY.
sprintbias_cfg_get() {
    local _sb_rv
    _sb_cfg=""
    _sprintbias_cfg_file_v "$1" "$SPRINTBIAS_CONFIG_LOCAL_FILE" \
        || _sprintbias_cfg_file_v "$1" "$SPRINTBIAS_CONFIG_FILE" \
        || _sprintbias_cfg_file_v "$1" "$SPRINTBIAS_CONFIG_DEFAULT_FILE" || return 1
    _sb_cfg="$_sb_rv"
}

# _sprintbias_cfg_preload KEY… — set _SBC_<KEY> to each value as sprintbias_cfg reads it, one
# read per file, no subshell.
_sprintbias_cfg_preload() {
    local f line k
    for k in "$@"; do printf -v "_SBC_$k" '%s' ""; done
    for f in "$SPRINTBIAS_CONFIG_DEFAULT_FILE" "$SPRINTBIAS_CONFIG_FILE" "$SPRINTBIAS_CONFIG_LOCAL_FILE"; do
        [ -f "$f" ] && [ -r "$f" ] || continue
        while IFS= read -r line || [ -n "$line" ]; do
            line="${line%$'\r'}"
            case "$line" in [A-Za-z_]*=*) ;; *) continue ;; esac
            for k in "$@"; do
                case "$line" in "$k="*) printf -v "_SBC_$k" '%s' "${line#"$k="}" ;; esac
            done
        done < "$f"
    done
}
_sprintbias_cfg_preload STALL_MIN CLI PROVIDER BUDGET_WORK BUDGET_AUDIT BUDGET_BREAK \
    BREAK_MAX_TURNS BREAK_TIMEOUT WORK_TIMEOUT

# ── Config writer ────────────────────────────────────────────────────
# Updates a key in-place, or appends it if not present. FILE defaults to the
# team's sprintbias.conf; pass "$SPRINTBIAS_CONFIG_LOCAL_FILE" for a personal pin.
sprintbias_cfg_set() {
    local key="$1" value="$2" file="${3:-$SPRINTBIAS_CONFIG_FILE}"
    if [ ! -f "$file" ]; then
        echo "${key}=${value}" > "$file"
        return
    fi
    if grep -q "^${key}=" "$file"; then
        # Escape the replacement for a |-delimited sed s-command: a literal
        # |, &, or \ in the value would otherwise corrupt the substitution.
        local esc_value
        esc_value=$(printf '%s' "$value" | sed 's/[\\&|]/\\&/g')
        sed_inplace "s|^${key}=.*|${key}=${esc_value}|" "$file"
    else
        echo "${key}=${value}" >> "$file"
    fi
}

# ── Fast mode ────────────────────────────────────────────────────────
# sprintbias_fast_on — true in fast mode. Precedence: env SPRINTBIAS_FAST (--fast/--steady),
# config.local FAST, config FAST, else off.
sprintbias_fast_on() {
    local v="${SPRINTBIAS_FAST:-}" _sb_cfg
    [ -n "$v" ] || { sprintbias_cfg_get FAST; v="$_sb_cfg"; }
    case "$v" in on|ON|On|1|true|yes) return 0 ;; esac
    return 1
}

# sprintbias_fast_state — prints "on" or "off" (for banners and status).
sprintbias_fast_state() {
    if sprintbias_fast_on; then printf 'on'; else printf 'off'; fi
}

# sprintbias_is_worker -> 0 in a spawned worker: its spawn instruction sets SPRINTBIAS_WORKER=1 (internal).
sprintbias_is_worker() { [ "${SPRINTBIAS_WORKER:-}" = 1 ]; }

# sprintbias_fast_rules [worker] — the reach fast mode adds; nothing when fast is off. A spawned
# worker (marker, or the worker arg for text spliced into a subagent's instruction) builds alone.
sprintbias_fast_rules() {
    sprintbias_fast_on || return 0
    local reach="Start a subagent to build a missing piece the goal needs"
    { [ "${1:-}" = worker ] || sprintbias_is_worker; } && reach="Build a missing piece yourself when the goal needs one"
    printf 'Fast mode adds reach:\n- %s; it lands in\n' "$reach"
    cat <<'EOF'
  review/ with a proof line like any task.
- Touching another plan's task: read that plan's Goal first, serve both goals,
  and add to that plan: Touched by plan N: #id — what and why
EOF
}

# ── Model resolver ───────────────────────────────────────────────────
# sprintbias_resolve_model <SUFFIX> -> model id: env MODEL_<SUFFIX>, env MODEL_DEFAULT (--model),
# config MODEL_<SUFFIX>, config MODEL_DEFAULT, else empty; coerced for the active provider.
sprintbias_resolve_model() {
    local suffix="$1"
    local env_var="SPRINTBIAS_MODEL_${suffix}"
    local val=""

    # Per-role env var wins outright.
    if [ "${!env_var+set}" = "set" ]; then
        val="${!env_var}"
    # A single --model <id> on a spine command exports SPRINTBIAS_MODEL_DEFAULT so
    # one invocation pins every role it touches without editing config. It beats
    # config (a per-run choice should) but yields to an explicit per-role env.
    elif [ -n "${SPRINTBIAS_MODEL_DEFAULT:-}" ]; then
        val="$SPRINTBIAS_MODEL_DEFAULT"
    else
        # Config per-script model
        local _sb_cfg
        sprintbias_cfg_get "MODEL_${suffix}"; val="$_sb_cfg"
        if [ -z "$val" ]; then
            # Config global default
            sprintbias_cfg_get MODEL_DEFAULT; val="$_sb_cfg"
        fi
    fi

    sprintbias_coerce_model "$val"
}

# sprintbias_coerce_model MODEL -> MODEL mapped onto the active provider (claude ids → grok-4.5
# on grok-build, grok ids → opus on claude-code); empty stays empty. Warns once per process,
# except for the other provider's tier default (opus / grok-4.5), which counts as no pin (KK-31).
sprintbias_coerce_model() {
    local model="$1" tier coerced="" silent=""
    if [ -z "$model" ]; then
        printf ''
        return 0
    fi
    _sprintbias_tier; tier="$_sb_tier"
    case "$tier" in
        grok-build)
            case "$model" in
                opus|OPUS)
                    coerced="grok-4.5"; silent=1
                    ;;
                sonnet|haiku|SONNET|HAIKU|claude*|Claude*|CLAUDE*)
                    coerced="grok-4.5"
                    ;;
            esac
            ;;
        claude-code)
            case "$model" in
                grok-4.5|GROK-4.5)
                    coerced="opus"; silent=1
                    ;;
                grok*|Grok*|GROK*)
                    coerced="opus"
                    ;;
            esac
            ;;
    esac
    if [ -n "$coerced" ]; then
        if [ -z "$silent" ] && [ -z "${_SPRINTBIAS_MODEL_COERCE_WARNED:-}" ]; then
            printf 'SprintBias: model %s is not a %s model — this run uses %s.\n' \
                "$model" "$tier" "$coerced" >&2
            printf '  Fine for a one-run -c/-g switch. To switch for good: ./sprint.sh config\n' >&2
            _SPRINTBIAS_MODEL_COERCE_WARNED=1
        fi
        printf '%s' "$coerced"
        return 0
    fi
    printf '%s' "$model"
}

# ── Tier-aware model resolver ────────────────────────────────────────
# sprintbias_tier_model <SUFFIX> -> sprintbias_resolve_model, or when unset the strong default:
# opus on claude-code, grok-4.5 on grok-build, empty elsewhere.
sprintbias_tier_model() {
    local suffix="$1" model
    model="$(sprintbias_resolve_model "$suffix")"
    if [ -z "$model" ]; then
        _sprintbias_tier; case "$_sb_tier" in
            claude-code) model="opus" ;;
            grok-build)  model="grok-4.5" ;;
        esac
    fi
    printf '%s' "$model"
}

# ── Task helpers ─────────────────────────────────────────────────────

# ── Knowing what you need to know ────────────────────────────────────
# docs/project.md is the one project map; every prompt orients through sprintbias_orient.
SPRINTBIAS_PROJECT_MAP="${SPRINTBIAS_PROJECT_MAP:-docs/project.md}"

# sprintbias_split_rule — rule 9's handoff line for a work worker; follow-ons file with **Parent**,
# which work.sh _follow_ons reads.
sprintbias_split_rule() {
    printf '%s\n' "Handoff: past half your context window, stop at a safe point. With Done when items open, finish the current item, keep **Tests** to what proves the finished items (the harness runs them as the proof when the task lands), file the rest with ./sprint.sh newtask \"<what is left>\" (**Parent** and **Depends on**: <id>, this **Plan**, the open items word for word) and end; with nothing finished, write what is done and the next step where the next session reads first (DOCUMENTATION.md, rule 9)."
}

# sprintbias_orient [session|work] — the orientation block every prompt carries, no outer newlines;
# session adds the handoff line, work the split rule. Returns 0.
sprintbias_orient() {
    local inst
    # The instruction file the active provider auto-loads.
    _sprintbias_tier; case "$_sb_tier" in
        claude-code) inst='CLAUDE.md' ;;
        grok-build)  inst='AGENTS.md' ;;
        *)           inst='CLAUDE.md / AGENTS.md' ;;
    esac
    printf 'Project instructions: %s (auto-loaded when present). SprintBias task workflow: DOCUMENTATION.md.\n' "$inst"
    case "${1:-}" in
        work) sprintbias_split_rule ;;
        session) printf '%s\n' "Handoff: past half your context window, stop at a safe point, write what is done, the next step, open calls and files to read where the next session reads first, start or name that session, and help it take over before you end (DOCUMENTATION.md, rule 9)." ;;
    esac
    if [ -f "$SPRINTBIAS_PROJECT_MAP" ]; then
        printf '%s' "Project map: $SPRINTBIAS_PROJECT_MAP — stack, code layout, commands, sources of truth, and environments. Start there and read the sources your work touches; check docs/history/ first for why an area is the way it is. Sources of truth are the authority: keep each one accurate, and when your work conflicts with one, name the conflict; build.md ## Docs in step says which you update and which go under ### Doc follow-ups. Deploys and secrets are human-owned."
        grep -q '^## Known edges' "$SPRINTBIAS_PROJECT_MAP" 2>/dev/null \
            && printf '%s' " Its ## Known edges lists cases that broke before: test the ones your change touches."
    else
        printf '%s' "Project map: none yet ($SPRINTBIAS_PROJECT_MAP, created with ./sprint.sh profile) — orient from the instructions file and the code; check docs/history/ first for why an area is the way it is. Deploys and secrets are human-owned."
    fi
    return 0
}

# sprintbias_policy_doc build|test|audit -> the project's policy doc from the map's ## Policy
# (`path` or `path` (## Section)); returns 1 when none, missing, or a framework guide.
sprintbias_policy_doc() {
    local _sb_pdoc
    _sprintbias_policy_doc_v "$1" || return 1
    printf '%s\n' "$_sb_pdoc"
}

# _sprintbias_policy_doc_v PHASE -> sets _sb_pdoc to what sprintbias_policy_doc prints (no
# newline), read in the shell; 1 when there is none.
_sprintbias_policy_doc_v() {
    local map="$SPRINTBIAS_PROJECT_MAP" key line l path rest inp=0 inv="" hre='^## Policy[[:space:]]*$' \
        ire='^([-*] +)?\*\*Invariants:\*\*'
    _sb_pdoc=""
    case "${1:-}" in build) key=Build ;; test) key=Test ;; audit) key=Audit ;; *) return 1 ;; esac
    [ -f "$map" ] || return 1
    line=""
    while IFS= read -r l || [ -n "$l" ]; do
        l="${l//$'\r'/}"
        [ -z "$inv" ] && [[ "$l" =~ $ire ]] && inv="$l"
        case "$l" in
            '## '*) if [[ "$l" =~ $hre ]]; then inp=1; else inp=0; fi; continue ;;
        esac
        [ "$inp" = 1 ] || continue
        case "$l" in '- '*|'* '*) l="${l#?}"; l="${l#"${l%%[! ]*}"}" ;; esac
        case "$l" in "**$key:**"*) line="$l"; break ;; esac
    done < "$map"
    # With no Build line the loop read the whole map, so inv holds its first Invariants line.
    [ -z "$line" ] && [ "$key" = Build ] && line="$inv"
    case "$line" in *'`'*'`'*) ;; *) return 1 ;; esac
    rest="${line#*\`}"; path="${rest%%\`*}"; rest="${rest#*\`}"
    path="${path#./}"
    [ -n "$path" ] && [ -e "${path%/}" ] || return 1
    # The framework guides load anyway: naming one is no project doc.
    case "$path" in docs/sprintbias/guides/*) return 1 ;; esac
    rest="${rest%% — *}"
    case "$rest" in
        ' ('*')'*) rest="${rest# }"; _sb_pdoc="\`$path\` ${rest%)*})" ;;
        *) _sb_pdoc="\`$path\`" ;;
    esac
}

# sprintbias_policy build|test|audit — the one pointer line a phase prompt carries: framework guide,
# then the project's doc when it exists. Unknown phase: prints nothing, returns 1.
sprintbias_policy() {
    local fw _sb_pdoc
    case "${1:-}" in build|test|audit) ;; *) return 1 ;; esac
    fw="docs/sprintbias/guides/$1.md"
    if _sprintbias_policy_doc_v "$1"; then
        printf "We %s by \`%s\`, then the project's %s; read both before you start, and the project's doc wins where they differ.\n" "$1" "$fw" "$_sb_pdoc"
    else
        printf 'We %s by `%s`; read it before you start.\n' "$1" "$fw"
    fi
}

# sprintbias_policy_checks -> doc<TAB>rule<TAB>command per `Check:` line in the policy docs,
# framework guides first; fenced lines skipped; a Check: with no backticks warns on stderr.
sprintbias_policy_checks() {
    local refs="" ph d ref path sec seen="|"
    for ph in build test audit; do refs="$refs\`docs/sprintbias/guides/$ph.md\`"$'\n'; done
    local _sb_pdoc
    for ph in build test audit; do
        _sprintbias_policy_doc_v "$ph" && refs="$refs$_sb_pdoc"$'\n'
    done
    while IFS= read -r ref; do
        [ -n "$ref" ] || continue
        path="${ref#\`}"; path="${path%%\`*}"; sec=""
        case "$ref" in *'` ('*')') sec="${ref#*\` (}"; sec="${sec%)}" ;; esac
        case "$seen" in *"|$path||"*|*"|$path|$sec|"*) continue ;; esac
        if [ -n "$sec" ] && printf '%s' "$refs" | grep -Fxq "\`$path\`"; then continue; fi
        seen="$seen$path|$sec|"
        [ -f "$path" ] || continue
        awk -v doc="$path" -v sec="$sec" "$SPRINTBIAS_AWK_FENCE"'
            BEGIN { on = (sec == ""); if (!on) { match(sec, /^#+/); slvl = RLENGTH } }
            { sub(/\r$/, "") }
            sb_fence($0, fence) { fence = !fence; next }
            fence { next }
            /^#+[ \t]/ {
                rule = ""
                if (sec != "") {
                    match($0, /^#+/); l = RLENGTH; t = $0; sub(/[ \t]+$/, "", t)
                    if (t == sec) on = 1; else if (on && l <= slvl) on = 0
                }
                next
            }
            !on { next }
            /^[ \t]*([-*][ \t]+)?Check:/ {
                s = $0; i = index(s, "`"); c = ""
                if (i) { s = substr(s, i + 1); j = index(s, "`"); if (j > 1) c = substr(s, 1, j - 1) }
                if (c == "") printf "⚠ %s:%d: Check: line has no backticked command, skipped\n", doc, NR > "/dev/stderr"
                else printf "%s\t%s\t%s\n", doc, rule, c
                next
            }
            /^[-*][ \t]/ { rule = $0; sub(/^[-*][ \t]+/, "", rule) }
        ' "$path"
    done <<< "$refs"
    return 0
}

# The baseline: one task that audits the existing code against new policy docs.
SPRINTBIAS_BASELINE_TITLE="Audit the code against our policy docs"

# sprintbias_run_checks [LIST] — run each check, 300 s each. Sets SPRINTBIAS_CHECKS_N, _FAILED
# and _REPORT. Returns 1 on a failure.
sprintbias_run_checks() {
    local list line doc rest rule cmd rc start out secs="${_SPRINTBIAS_CHECK_TIMEOUT:-300}"
    SPRINTBIAS_CHECKS_N=0; SPRINTBIAS_CHECKS_FAILED=""; SPRINTBIAS_CHECKS_REPORT=""
    if [ $# -gt 0 ]; then list="$1"; else list="$(sprintbias_policy_checks)"; fi
    [ -n "$list" ] || return 0
    out="$(mktemp "${TMPDIR:-/tmp}/sb-check.XXXXXX")"
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        doc="${line%%$'\t'*}"; rest="${line#*$'\t'}"; rule="${rest%%$'\t'*}"; cmd="${rest#*$'\t'}"
        SPRINTBIAS_CHECKS_N=$((SPRINTBIAS_CHECKS_N + 1))
        start=$SECONDS
        rc=0; sprintbias_run_bounded "$secs" - bash -c "$cmd" > "$out" 2>&1 < /dev/null || rc=$?
        [ "$rc" -eq 0 ] && continue
        SPRINTBIAS_CHECKS_FAILED="$SPRINTBIAS_CHECKS_FAILED$line"$'\n'
        if [ $((SECONDS - start)) -ge "$secs" ]; then rc="timed out after ${secs}s"; else rc="exited $rc"; fi
        SPRINTBIAS_CHECKS_REPORT="$SPRINTBIAS_CHECKS_REPORT- ${rule:-(no rule)} ($doc): \`$cmd\` $rc. Output:"$'\n'"$(tail -n 20 "$out" | sed 's/^/    /')"$'\n'
    done <<< "$list"
    rm -f "$out"
    [ -z "$SPRINTBIAS_CHECKS_FAILED" ]
}

# sprintbias_parallel_rule [SELF] — the parallel-work contract: lists doing/ tasks other than SELF
# and tells the agent to look again. Returns 0.
sprintbias_parallel_rule() {
    local self="${1:-}" f crew others="" n=0
    self="${self##*/}"
    for f in docs/tasks/doing/[0-9]*-*.md; do
        [ -f "$f" ] && [ "${f##*/}" != "$self" ] || continue
        n=$((n + 1))
        # A pile of abandoned doing/ files must not bloat every prompt.
        [ "$n" -le 8 ] || continue
        crew="$(sprintbias_meta_value "$f" Crew)"
        case "$crew" in ''|[Nn]one) crew="" ;; *) crew=" (crew: $crew)" ;; esac
        others="${others}
- $f$crew"
    done
    cat <<'EOF'
Parallel work: other agents may share this checkout. Each task in
docs/tasks/doing/ is one of them, and its file is its announcement.
- Announce: keep one **Touching:** line (the files you expect to change) in
  your task current: update the one it has, or add it to ## Grounding, since
  only the first counts. When your tools can message other sessions
  (Claude Code: ListAgents, SendMessage), send each running agent your task id
  and Touching list.
- See theirs with grep -H Touching docs/tasks/doing/*.md at the start and
  whenever a file changes under you. On a shared file, re-read it right before
  each edit and change only your part. Where two tasks rework the same code, the
  lower task id owns it; the other builds around it and notes the overlap under
  ## Completed.
- Changes you did not make belong to another agent: leave them, and never
  stash, reset, checkout, or revert them. A problem you spot in their files
  goes to that agent, or under your ## Completed.
EOF
    [ "$n" -gt 8 ] && others="${others}
- …and $((n - 8)) more in docs/tasks/doing/"
    [ -n "$others" ] && printf 'In doing/ when you started:%s\n' "$others"
    return 0
}

# sprintbias_wait_rule — the worker's rule for commands it starts in a harness run (work), where
# ending the turn ends the session; work's resume prompts carry it too.
sprintbias_wait_rule() {
    printf '%s\n' "Wait for every command you start before you end: run it in the foreground, or poll a background run in this turn until it exits. Ending the turn ends the session and stops every job it started."
}

# sprintbias_proof_rule [harness] — the test output contract (Test log, Edges found, Summary, proof,
# Outcome); judgment in test.md. harness (work): three steps, the landing runs the proof; no
# argument (crew, emit, no harness landing): the agent runs ./sprint.sh proof itself.
sprintbias_proof_rule() {
    sprintbias_policy test
    if [ "${1:-}" = harness ]; then
        cat <<'EOF'
Test loop: three steps on the code this task changes (test.md ## Test loop and ## Edge cases say how):
1. Build each Done when item and run its targeted check as soon as it is built.
2. Fix each failure, then rerun that check.
3. End with the JSON result; the harness then runs the task's **Tests** as its proof and sends any failure back to you for one fix.
EOF
        sprintbias_wait_rule
        cat <<'EOF'
Record as you go:
- A failing test: ## Test log (command, failing test, error excerpt).
- Each edge case or bug you find: ### Edges found: - <class>: <case>.
- Before the JSON result: ## Completed with **Summary**: <one plain sentence: what changed>, the checks you ran, and each Done when item ticked.
- Name what each new test guards (test.md ## Proving work).
Rerun one test while fixing with the **Test one:** command in docs/project.md ## Commands, when the map names one.
Run the task's **Tests** until they pass; the full suite runs at plan close (ship plan:N), which meets a Done when line naming it. In no plan, run it.
A new problem: ./sprint.sh newtask "<problem>" --from-plan <its Plan>, fill it by docs/tasks/.TEMPLATE-task.md, keep going.
A call only the person can make: ## Outcome, **Result**: decision, **Reason**: <the question>. Stop.
EOF
        return 0
    fi
    cat <<'EOF'
Test loop: build, test, adjust, resolve, fix, submit, in that order, on the code this task changes (test.md ## Test loop and ## Edge cases say how). Record as you go:
- A failing test: ## Test log (command, failing test, error excerpt).
- Each edge case or bug you find: ### Edges found: - <class>: <case>.
- Submit for review: open ## Completed with **Summary**: <one plain sentence: what changed> and the tests you ran;
  run ./sprint.sh proof <id> "<targeted test command>" and move to review/. Without it the task is "in review, unproven".
- Name what each new test guards (test.md ## Proving work).
Rerun one test while fixing with the **Test one:** command in docs/project.md ## Commands, when the map names one.
Run the task's **Tests** until they pass; the full suite runs at plan close (ship plan:N), which meets a Done when line naming it. In no plan, run it.
A new problem: ./sprint.sh newtask "<problem>" --from-plan <its Plan>, fill it by docs/tasks/.TEMPLATE-task.md, keep going.
A call only the person can make: ## Outcome, **Result**: decision, **Reason**: <the question>. Stop.
EOF
}

# sprintbias_break_mode -> on (default) | off, from SPRINTBIAS_BREAK or config BREAK. Any other
# value reads as on, so an older BREAK=plan breaks every task.
sprintbias_break_mode() {
    local v="${SPRINTBIAS_BREAK:-}" _sb_cfg
    [ -n "$v" ] || { sprintbias_cfg_get BREAK; v="$_sb_cfg"; }
    case "$v" in [Oo][Ff][Ff]|0|[Ff][Aa][Ll][Ss][Ee]|[Nn][Oo]) printf off ;; *) printf on ;; esac
}
sprintbias_break_on() {
    [ "$(sprintbias_break_mode)" != off ]
}

# sprintbias_in_open_plan FILE -> 0 when FILE's **Plan** names a plan file in
# docs/plans/ (an archived plan's ship plan:N has run, so it reads as none).
sprintbias_in_open_plan() {
    local p _sb_meta _sb_meta_found
    sprintbias_meta_get "$1" Plan; p="${_sb_meta//[[:space:]]/}"
    p="${p#\#}"
    [[ "$p" =~ ^[0-9]+$ ]] || return 1
    sprintbias_find_plan "$p" >/dev/null 2>&1
}

# sprintbias_break_task FILE -> 0 when the breaker runs on FILE (after work lands it, and
# before ship signs it off): BREAK=on, and FILE is not a plan's test task (it builds nothing).
sprintbias_break_task() {
    sprintbias_is_plan_test_task "$1" && return 1
    sprintbias_break_on
}

# sprintbias_rules_contract — the per-rule verdict contract for breaker and audit prompts;
# sprintbias_rules_checked reads it back, and a `fail → #N` line holds the task.
sprintbias_rules_contract() {
    cat <<'EOF'
Rules checked: judge the change against each policy rule it touches (the
policy docs named above; a rule is a top-level bullet). List only the rules
the change touches, one line each, citing the file:line that shows it, under
### Rules checked in the task's ## Completed:

### Rules checked
- <rule, short> — pass (<file:line>)
- <rule, short> — fail, fixed (<file:line>)
- <rule, short> — fail → #N

A rule the change breaks: fix it and mark it fail, fixed. One you cannot fix:
file it with ./sprint.sh newtask "<the rule and the case>" and name it as
fail → #N. A rule fail keeps the task's **Proof**: line (its own tests pass);
the fail → #N line holds it out of done/ until #N lands.
EOF
}

# sprintbias_rules_checked FILE -> rule<TAB>pass|fixed|fail<TAB>evidence or fix ids, one line per
# verdict under ### Rules checked, order kept; tolerant of dashes, case, bold and CRLF. Returns 0.
sprintbias_rules_checked() {
    [ -f "$1" ] || return 0
    tr -d '\r' < "$1" | awk "$SPRINTBIAS_AWK_FENCE"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^#+ / { in_r = (tolower($0) ~ /^#+ rules checked[ \t]*:?[ \t]*$/); next }
        !in_r || !/^[-*+] / { next }
        {
            # Read the forms people and agents type: an en dash for the em
            # dash, a tab for a space, a bold or backticked verdict.
            # Runs of spaces read as one, so "—  fail" keeps its verdict.
            line = substr($0, 3); gsub(/->/, "→", line); gsub(/[ \t]+/, " ", line)
            sub(/^ /, "", line)
            gsub(/ – /, " — ", line); gsub(/\*\*|__/, "", line)
            while (match(line, / `(pass|fail)/)) line = substr(line, 1, RSTART) substr(line, RSTART + 2)
            # The verdict follows the first " — " or " - " whose tail is a whole verdict; failing
            # that, the first whose tail starts with a verdict word (" — " beats " - ").
            n = 0
            for (tier = 1; tier <= 2 && n == 0; tier++)
                for (k = 1; k <= 2 && !(tier == 2 && n > 0); k++) {
                    d = (k == 1) ? " — " : " - "
                    for (off = 0; (i = index(substr(line, off + 1), d)) > 0; off += i) {
                        t = substr(line, off + i + length(d))
                        if (tier == 1) hit = (tolower(t) ~ /^(pass(ed)?[`.:,; \t-]*(\(|$)|fail(ed)?[` \t]*,[ \t]*fixed[`.:,; \t-]*(\(|$)|fail(ed)?[`.:,; \t-]*(→|\(?#[0-9]|$))/)
                        else hit = (tolower(t) ~ /^(pass|passed|fail|failed)([^a-z0-9_-]|$)/)
                        if (hit && (n == 0 || off + i < n)) { n = off + i; sep = length(d) }
                    }
                }
            if (n == 0) next
            rule = substr(line, 1, n - 1); sub(/ +$/, "", rule); rest = substr(line, n + sep); lr = tolower(rest)
            if (lr ~ /^fail(ed)?[ \t]*,[ \t]*fixed/) { v = "fixed"; sub(/^[^,]*,[ \t]*[^ \t(.,:;]*/, "", rest) }
            else if (lr ~ /^fail/) { v = "fail"; rest = substr(rest, (lr ~ /^failed/) ? 7 : 5) }
            else { v = "pass"; rest = substr(rest, (lr ~ /^passed/) ? 7 : 5) }
            ev = rest
            # Fix ids: each #N after "→", else a #N just after the verdict; other #N are prose.
            if (v == "fail") {
                ids = ""
                if (match(ev, /→[ \t]*#?[0-9]+([ \t]*(,|and|&)?[ \t]*#?[0-9]+)*/)) {
                    t = substr(ev, RSTART, RLENGTH)
                    while (match(t, /[0-9]+/)) { ids = ids (ids == "" ? "" : " ") "#" substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH) }
                }
                else if (match(ev, /^[ \t.,:;`(-]*#[0-9]+/)) { t = substr(ev, RSTART, RLENGTH); sub(/^[^#]*/, "", t); ids = t }
                ev = ids
            }
            else {
                # Evidence in parens is the balanced group right after the
                # verdict; a note after its closing paren is dropped.
                sub(/^[ \t.,:;`-]*/, "", ev)
                if (substr(ev, 1, 1) == "(") {
                    depth = 0
                    for (j = 1; j <= length(ev); j++) {
                        c = substr(ev, j, 1)
                        if (c == "(") depth++
                        else if (c == ")") { depth--; if (depth == 0) break }
                    }
                    ev = substr(ev, 2, j - 2)
                }
                sub(/[ \t.`]+$/, "", ev); sub(/^[ \t]+/, "", ev)
            }
            printf "%s\t%s\t%s\n", rule, v, ev
        }'
    return 0
}

# sprintbias_break_attack — how the breaker attacks a change, said once.
sprintbias_break_attack() {
    cat <<'EOF'
1. Start from real use: run the commands and inputs as people type or paste
   them (the project's README, docs, help and examples; shell quoting; the
   tools they come from), and each form the docs promise.
2. Then try each Break: line of the policy rules the change touches, and the
   classes in test.md ## Edge cases, by running the changed code.
- Write each probe and repro script in $SPRINTBIAS_SCRATCH (docs/tmp/scratch/break-<id>/);
  the harness removes that folder when you end.
- Add a test to the project only to lock in a real defect you fixed, sized to
  run in seconds; name what it guards (test.md ## Proving work). Run it and
  the task's targeted tests.
EOF
}

# sprintbias_break_rule TASK_FILE — the breaker's whole instruction. Bounded:
# targeted tests only. Attacks come from the Break: lines of the rules the
# change touches, then test.md ## Edge cases (named by the test policy line).
sprintbias_break_rule() {
    local id="${1##*/}"; id="${id%%-*}"
    cat <<EOF
You are the breaker: a fresh session on a task that just reached review/. Find
what its change gets wrong before a person sees it.
$(sprintbias_policy test)
$(sprintbias_policy audit)
Task file: $1 — read its ## Done when and ## Completed (### Files changed),
then the changed code (read them).
$(sprintbias_break_attack)
- A failing case in the task's own files (### Files changed): fix the code
  there, add its test, and re-prove with ./sprint.sh proof $id "<targeted test command>";
  it rewrites the **Proof**: line. When a - Decided: line caused it, re-decide
  it by best practice and replace that line (say what changed).
- A failing case outside the task's files, a flaky test (it fails, then passes
  on rerun), or a defect in its own files you cannot fix: list it under
  ### Outside failures in ## Completed, one line each, and leave that code as it is:
  - \`<test script>\` — expected: <what should happen>; actual: <what happened>
  Name the project's existing test script for that area, run from the project
  root, as the line's command. Put the probe that shows the failure, when you
  have one, in a fenced block right under its line. The harness sends each
  line to the fix pass, which files its fix task.
- For a defect in its own files you cannot fix, also run
  ./sprint.sh proof $id "<the failing test>": it logs the failure under
  ## Test log and removes **Proof**:.
- List each real defect you fixed or listed under ### Edges found in
  ## Completed: - <class>: <the case>
- Add under ## Completed: **Breaker**: <N> cases tried · <N> fixed · <N> filed
  (filed: your ### Outside failures lines).
- Change the task file, the task's own files, and their tests.
$(sprintbias_result_contract 'CLEAN|FIXED|FILED' '"cases": <N>, "fixed": <N>, "filed": <N>')
CLEAN: no defect found · FIXED: each defect fixed · FILED: one or more listed for the fix pass.

$(sprintbias_rules_contract)
EOF
}

# _sprintbias_signoff_lib -> 0 once signoff-lib.sh (the fix pass and the breaker's routing) is loaded.
_sprintbias_signoff_lib() { declare -F sprintbias_break_route >/dev/null || source "$_SPRINTBIAS_LIB_DIR/scripts/signoff-lib.sh"; }

# sprintbias_break_run FILE LOG [KIND] — run the breaker headless on a landed task, bounded by
# BREAK_MAX_TURNS (50) and BREAK_TIMEOUT (2400 s); output to LOG. Returns the CLI's exit code, or
# 124 on timeout (FILE gets a "**Breaker**: not run (timed out …)" line).
sprintbias_break_run() {
    local file="$1" log="$2" secs rc=0 kind="${3:-}" policy=""
    # Policy text for a kind; a test or audit run carries none. Set outside
    # the prompt's $(...): bash 3.2 cannot parse a case pattern's ")" there.
    # An unknown kind adds none and never fails the caller under set -e.
    case "$kind" in ""|test|audit) ;; *) policy="$(sprintbias_policy "$kind")" || policy="" ;; esac
    # The journal names the task the breaker checks.
    local SPRINTBIAS_SESSION_TASK="${SPRINTBIAS_SESSION_TASK:-${file##*/}}" SPRINTBIAS_SCRATCH
    sprintbias_scratch "break-$(task_id "$file")"
    _sprintbias_break_exec "$log" "Break the change in task file $file, by the rules in your system prompt." "$(sprintbias_orient)
$policy

$(sprintbias_break_rule "$file")" || rc=$?
    if [ "$rc" -eq 124 ] && [ -f "$file" ] && [ -z "$(sprintbias_break_line "$file")" ]; then
        secs="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_TIMEOUT:-}" 2400 0)"
        printf '\n**Breaker**: not run (timed out after %ss, %s) — re-run: ./sprint.sh ship %s\n' \
            "$secs" "${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}" "$(task_id "$file")" >> "$file"
    fi
    # A clean exit routes by the session's JSON result: the **Breaker**: line
    # is written from its counts when missing or different; no result reads as
    # not run, the form the timeout and sign-off paths write.
    [ "$rc" -eq 0 ] && [ -f "$file" ] && _sprintbias_break_result "$file" "$log"
    _sprintbias_signoff_lib && sprintbias_break_route "$file"
    sprintbias_break_stamp_cost "$file" "$log"
    sprintbias_scratch_drop "break-$(task_id "$file")"
    return "$rc"
}

# _sprintbias_break_result FILE LOG — set FILE's **Breaker**: line from the
# breaker's JSON result in LOG (cases, fixed, filed), keeping a line whose
# counts already match; with no result, the not-run line.
_sprintbias_break_result() {
    local file="$1" want have
    sprintbias_interpret_run "$2"
    sprintbias_session_result 'CLEAN|FIXED|FILED' cases fixed filed
    if [ -n "$SPRINTBIAS_RESULT_VERDICT" ]; then
        want="${SPRINTBIAS_RESULT_FIELDS[0]} cases tried · ${SPRINTBIAS_RESULT_FIELDS[1]} fixed · ${SPRINTBIAS_RESULT_FIELDS[2]} filed"
        want="$(printf '%s' "$want" | sed -E 's/(^|· ) /\10 /g')"
        have="$(sprintbias_break_line "$file")"
        case "$have" in "$want"*) return 0 ;; esac
        want="$want${SPRINTBIAS_RESULT_SUMMARY:+ — $SPRINTBIAS_RESULT_SUMMARY}"
    else
        want="not run (no result, ${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}) — re-run: ./sprint.sh ship $(task_id "$file")"
    fi
    BREAK_LINE="**Breaker**: $want" awk '
        /^\*\*Breaker\*\*:/ && !d { print ENVIRON["BREAK_LINE"]; d = 1; next }
        { print }
        END { if (!d) { print ""; print ENVIRON["BREAK_LINE"] } }' "$file" > "$file.tmp" \
        && mv "$file.tmp" "$file"
}

# A session's end on its stream: python3 -c "$_SPRINTBIAS_RESULT_END_PY" LOG OFFSET PID follows
# LOG from byte OFFSET while PID lives; exits 0 at the first top-level "type":"result" event
# that is a success (no is_error, no error_* subtype), 1 once PID is gone.
IFS= read -r -d '' _SPRINTBIAS_RESULT_END_PY <<'PY' || true
import json, os, sys, time
log, off, pid = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
part = b""
def alive():
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False
while True:
    live = alive()
    try:
        with open(log, "rb") as f:
            f.seek(off)
            data = f.read()
    except OSError:
        data = b""
    off += len(data)
    lines = (part + data).split(b"\n")
    part = lines.pop()
    for ln in lines:
        if b"result" not in ln:
            continue
        try:
            ev = json.loads(ln)
        except ValueError:
            continue
        if (isinstance(ev, dict) and ev.get("type") == "result" and not ev.get("is_error")
                and not str(ev.get("subtype") or "").startswith("error")):
            sys.exit(0)
    if not live:
        sys.exit(1)
    time.sleep(0.5)
PY

# sprintbias_run_bounded SECS MARK CMD [ARGS…] — CMD in a subshell marked MARK ("-" = fresh), stdin /dev/null, at most SECS s (0 = none);
# 124 on timeout, else CMD's code, and nothing it started is left running. Its flag files are named by MARK (no mktemp). SPRINTBIAS_END_AT_RESULT=<stream log> ends it at its first
# success result: SPRINTBIAS_KILL_GRACE s to exit on its own, then its tree is stopped and the call returns 0; SPRINTBIAS_WAIT_JOBS=<file>: scripts/wait-lib.sh.
sprintbias_run_bounded() {
    local secs="$1" mark="$2" pid watcher="" flag="" rc=0 rlog="${SPRINTBIAS_END_AT_RESULT:-}"
    local rwatch="" rflag="" off=0 grace _sb_mark wout="${SPRINTBIAS_WAIT_JOBS:-}" deadline=0 wrc=0 _sb_now
    shift 2
    if [ "$mark" = "-" ]; then sprintbias_run_mark; mark="$_sb_mark"; fi
    case "$secs" in ''|*[!0-9]*) secs=0 ;; esac
    [ -n "$rlog" ] || wout=""
    [ -z "$wout" ] || { rm -f "$wout"; . "$_SPRINTBIAS_LIB_DIR/scripts/wait-lib.sh"; }
    if [ "$secs" -gt 0 ]; then sprintbias_now; deadline=$((_sb_now + secs)); fi
    [ -n "$rlog" ] && [ -f "$rlog" ] && off=$(( $(wc -c < "$rlog") ))
    ( unset SPRINTBIAS_END_AT_RESULT SPRINTBIAS_WAIT_JOBS; sprintbias_mark_env "$mark"; "$@" ) &
    pid=$!
    if [ -n "$rlog" ]; then
        rflag="${TMPDIR:-/tmp}/sb-result.$mark"
        grace="${SPRINTBIAS_KILL_GRACE:-2}"
        case "$grace" in ''|*[!0-9]*) grace=2 ;; esac
        # Result watch: a session that reported success and stays up (a background shell, a
        # hook) is stopped after the grace, so its slot and files go to the next task. Without a
        # working python3 the session ends as before.
        ( python3 -c "$_SPRINTBIAS_RESULT_END_PY" "$rlog" "$off" "$pid" || exit 0
          sleep "$grace"
          kill -0 "$pid" 2>/dev/null || exit 0
          : > "$rflag"
          # A session waiting on its own tool command: stop the CLI alone, the wait below follows.
          if [ -n "$wout" ] && jobs="$(_sprintbias_open_jobs "$mark")" && [ -n "$jobs" ] \
             && ! _sprintbias_has_verdict "$rlog"; then
              _sprintbias_stop_cli "$pid" "$(echo $jobs)"; exit 0
          fi
          sprintbias_kill_marked "$pid" "$mark" ) </dev/null >/dev/null 2>&1 &
        rwatch=$!
    fi
    if [ "$secs" -gt 0 ]; then
        flag="${TMPDIR:-/tmp}/sb-bound.$mark"
        # Watchdog: on expiry, mark the timeout and stop the run. Its output is
        # detached so it never holds a caller's $(…) capture or pipe open.
        ( sleep "$secs"
          kill -0 "$pid" 2>/dev/null || exit 0
          : > "$flag"
          sprintbias_kill_marked "$pid" "$mark" ) </dev/null >/dev/null 2>&1 &
        watcher=$!
    fi
    wait "$pid" 2>/dev/null || rc=$?
    # The wait check runs before any sweep stops what the session started.
    if [ -n "$wout" ] && [ ! -f "${flag:-/nonexistent}" ] && { [ "$rc" -eq 0 ] || [ -f "${TMPDIR:-/tmp}/sb-result.$mark" ]; }; then
        _sprintbias_job_wait "$mark" "$rlog" "$wout" "$deadline" || wrc=$?
        if [ "$wrc" -eq 0 ]; then rc=0; elif [ "$wrc" -eq 124 ]; then : > "$flag"; fi
    fi
    if [ -n "$watcher" ]; then
        # Its sleep first: once the watcher dies the sleep is re-parented.
        pkill -P "$watcher" 2>/dev/null || true
        kill "$watcher" 2>/dev/null || true
        wait "$watcher" 2>/dev/null || true
        if [ -f "$flag" ]; then rm -f "$flag"; rc=124; fi
    fi
    if [ -n "$rwatch" ]; then
        pkill -P "$rwatch" 2>/dev/null || true
        kill "$rwatch" 2>/dev/null || true
        wait "$rwatch" 2>/dev/null || true
        if [ -f "$rflag" ]; then rm -f "$rflag"; rc=0; fi
    fi
    [ "$wrc" -ne 124 ] || rc=124
    sprintbias_kill_marked "$mark"
    return "$rc"
}

# _sprintbias_break_exec LOG PROMPT [RULES] — one bounded breaker CLI run to LOG, RULES as its system
# prompt; returns 124 on timeout, else the CLI's code. SPRINTBIAS_BREAK_MARK names its mark meanwhile.
_sprintbias_break_exec() {
    local log="$1" prompt="$2" model args secs turns rc=0 mark _sb_mark
    secs="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_TIMEOUT:-}" 2400 0)"
    turns="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_MAX_TURNS:-}" 50 1)"
    model="$(sprintbias_tier_model BREAK)"
    args=(--tools "Read,Edit,Write,Bash,Grep,Glob" --permissions auto \
        --max-turns "$turns")
    [ -n "$model" ] && args+=(--model "$model")
    [ -n "${3:-}" ] && args+=(--append-system-prompt "$3")
    if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_BREAK:-}" ]; then
        args+=(--budget "$SPRINTBIAS_BUDGET_BREAK")
    fi
    sprintbias_run_mark; mark="$_sb_mark"
    SPRINTBIAS_BREAK_MARK="$mark"
    local SPRINTBIAS_SESSION_STEP="${SPRINTBIAS_SESSION_STEP:-breaker}" SPRINTBIAS_SESSION_LOG="$log"
    sprintbias_run_bounded "$secs" "$mark" \
        sprintbias_run -p "$prompt" "${args[@]}" --output-format stream-json > "$log" 2>&1 || rc=$?
    SPRINTBIAS_BREAK_MARK=""
    return "$rc"
}

# sprintbias_log_cost LOG — the run's cost in USD (e.g. 1.37) from the last
# stream-json result event in LOG; nothing when the provider reports none.
sprintbias_log_cost() {
    [ -f "$1" ] && command -v python3 >/dev/null 2>&1 || return 0
    python3 - "$1" <<'PY' 2>/dev/null || true
import json, sys
cost = None
for line in open(sys.argv[1], errors="replace"):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if isinstance(e, dict) and e.get("type") == "result" and e.get("total_cost_usd") is not None:
        cost = e["total_cost_usd"]
if cost is not None:
    print("%.2f" % float(cost))
PY
}

# sprintbias_break_stamp_cost FILE LOG — append "· $N.NN" to FILE's **Breaker**:
# line when LOG reports a cost and the line has none yet.
sprintbias_break_stamp_cost() {
    local file="$1" cost
    [ -n "$(sprintbias_break_line "$file")" ] || return 0
    grep -qE '^\*\*Breaker\*\*:.*· \$[0-9]' "$file" && return 0
    cost="$(sprintbias_log_cost "$2")"
    case "$cost" in ""|0.00) return 0 ;; esac
    python3 - "$file" "$cost" <<'PY' || true
import sys
p, cost = sys.argv[1], sys.argv[2]
lines = open(p).read().split("\n")
for i, l in enumerate(lines):
    if l.startswith("**Breaker**:"):
        lines[i] = l.rstrip() + " · $" + cost
        break
open(p, "w").write("\n".join(lines))
PY
}

# sprintbias_test_roots -> the folders a **Tests** script may live in, one per line, ending in /:
# docs/tests/ plus config TEST_ROOTS. Read once per process.
_sb_test_roots=""
_sprintbias_test_roots_load() {
    [ -n "$_sb_test_roots" ] && return 0
    local r cfg
    cfg="${SPRINTBIAS_TEST_ROOTS-$(sprintbias_cfg TEST_ROOTS)}"
    _sb_test_roots="docs/tests/"
    for r in $cfg; do
        r="${r#./}"; r="${r%/}/"
        case "$r" in /|/*|*../*) continue ;; esac
        case " $_sb_test_roots " in *" $r "*) ;; *) _sb_test_roots="$_sb_test_roots $r" ;; esac
    done
}
sprintbias_test_roots() {
    local r
    _sprintbias_test_roots_load
    for r in $_sb_test_roots; do printf '%s\n' "$r"; done
}

# sprintbias_test_in_root PATH -> exit 0 when PATH sits under a test root.
sprintbias_test_in_root() {
    local r
    case "$1" in /*|*../*) return 1 ;; esac
    _sprintbias_test_roots_load
    for r in $_sb_test_roots; do
        case "$1" in "$r"?*) return 0 ;; esac
    done
    return 1
}

# sprintbias_task_tests FILE -> the raw **Tests** value, else the legacy
# **Proven by**; empty when neither. The one Tests reader; exits 0.
sprintbias_task_tests() {
    local _sb_tests
    sprintbias_tests_get "$1"
    printf '%s' "$_sb_tests"
}

# sprintbias_tests_get FILE -> sets _sb_tests to what sprintbias_task_tests prints, with no subshell.
sprintbias_tests_get() {
    local v _sb_meta _sb_meta_found
    sprintbias_meta_get "$1" Tests; v="$_sb_meta"
    [ -n "$v" ] || { sprintbias_meta_get "$1" "Proven by"; v="$_sb_meta"; }
    _sb_tests="${v%"${v##*[![:space:]]}"}"
}

# sprintbias_tests_entries VALUE -> "check<TAB>PATH<TAB>ARGS" per check in a **Tests** value, and
# once "prose<TAB>WORDS" for the rest; split on , and ;. none, n/a, - and empty give nothing.
# Shared by validate and ship.
sprintbias_tests_entries() {
    local abs='^/[A-Za-z0-9_./-]+$' raw="$1" low entry w pw cur args prose="" words=() pre='^[A-Za-z0-9_.][A-Za-z0-9_./-]*/[A-Za-z0-9_./-]*\.[A-Za-z0-9]+$' strip='\([^()]*\)'
    raw="${raw//\`/}"; raw="${raw//$'\r'/}"
    while [[ "$raw" =~ $strip ]]; do raw="${raw/"${BASH_REMATCH[0]}"/}"; done
    low="${raw//[[:space:]]/}"
    case "$low" in ""|[Nn][Oo][Nn][Ee]|[Nn]/[Aa]|-) return 0 ;; esac
    local nl=$'\n'
    while IFS= read -r entry; do
        cur=""; args=""; words=()
        read -r -a words <<< "$entry" || true
        for w in ${words[@]+"${words[@]}"}; do
            w="${w#./}"; pw="${w%[.:]}"
            if [ -z "$cur" ] && { [ "$w" = bash ] || [ "$w" = sh ]; }; then continue; fi
            if { [ -z "$cur" ] && { sprintbias_test_in_root "$pw" || [[ "$pw" =~ $pre ]] || [[ "$pw" =~ $abs ]]; }; } \
               || { [ -n "$cur" ] && [ "${pw%.sh}" != "$pw" ] && sprintbias_test_in_root "$pw"; }; then
                [ -n "$cur" ] && printf 'check\t%s\t%s\n' "$cur" "$args"
                cur="$pw"; args=""
            elif [ -n "$cur" ]; then
                args="${args:+$args }$w"
            else
                prose="${prose:+$prose }$w"
            fi
        done
        [ -n "$cur" ] && printf 'check\t%s\t%s\n' "$cur" "$args"
    done <<EOT
${raw//[,;]/$nl}
EOT
    [ -n "$prose" ] && printf 'prose\t%s\n' "$prose"
    return 0
}

# sprintbias_map_command_v KEY -> set _sb_mapc to the first backticked value of the **KEY:** line
# under the map's ## Commands (Test, Test one, …); a `...` placeholder or a .md path sets it empty.
sprintbias_map_command_v() {
    local map="${SPRINTBIAS_PROJECT_MAP:-docs/project.md}"
    _sb_mapc=""
    [ -f "$map" ] || return 0
    _sb_mapc="$(tr -d '\r' < "$map" | SB_KEY="**$1:**" awk '
        /^## / { on = ($0 ~ /^## Commands[ \t]*$/); next }
        on && index($0, ENVIRON["SB_KEY"]) == 1 { if (match($0, /`[^`]+`/)) print substr($0, RSTART + 1, RLENGTH - 2); exit }')"
    case "$_sb_mapc" in ''|*...*|*.md) _sb_mapc="" ;; esac
    return 0
}

# _sprintbias_cmd_key CMD -> CMD with a leading bash/sh and ./ dropped and spaces squeezed, so two
# spellings of one command compare equal.
_sprintbias_cmd_key() {
    local _sb_key
    _sprintbias_cmd_key_v "$1"
    printf '%s' "$_sb_key"
}

# _sprintbias_cmd_key_v CMD -> set _sb_key to _sprintbias_cmd_key CMD, with no subshell.
_sprintbias_cmd_key_v() {
    local IFS=$' \t\n\r\v\f'
    local -a w=()
    read -r -d '' -a w <<< "$1" || true
    _sb_key="${w[*]+${w[*]}}"
    case "$_sb_key" in 'bash '*|'sh '*) _sb_key="${_sb_key#* }" ;; esac
    _sb_key="${_sb_key#./}"
}

# sprintbias_task_checks FILE -> the targeted checks block of a work prompt: each **Tests** check as
# the harness proof runs it; one that is the whole-codebase command (TEST_SUITE or the map's
# **Test:**) gets the map's **Test one:** form beside it when the map has that line.
sprintbias_task_checks() {
    local kind p args cmd w one="" suite="" mapt="" n=0 entries="" _sb_tests _sb_mapc _sb_suite _sb_key
    local -a words
    sprintbias_tests_get "$1"
    [ -z "$_sb_tests" ] || entries="$(sprintbias_tests_entries "$_sb_tests")"
    case "$entries" in check*|*$'\n'check*)
        sprintbias_map_command_v 'Test one'; one="$_sb_mapc"
        [ -z "$one" ] || { _sb_conf_suite_v; _sprintbias_cmd_key_v "$_sb_suite"; suite="$_sb_key"
                           sprintbias_map_command_v Test; _sprintbias_cmd_key_v "$_sb_mapc"; mapt="$_sb_key"; } ;;
    esac
    printf 'Targeted checks for %s (its **Tests**, run as the harness proof runs them):\n' "${1##*/}"
    while IFS=$'\t' read -r kind p args; do
        [ "$kind" = check ] || continue
        cmd="$(sprintbias_test_cmd "$p")"; words=()
        read -r -a words <<< "$args" || true
        for w in ${words[@]+"${words[@]}"}; do cmd="$cmd $w"; done
        n=$((n + 1))
        _sprintbias_cmd_key_v "$cmd"
        if [ -n "$one" ] && { [ "$_sb_key" = "$suite" ] || [ "$_sb_key" = "$mapt" ]; }; then
            printf -- '- %s (the whole suite; for one piece, the map'"'"'s **Test one:** form: %s)\n' "$cmd" "$one"
        else
            printf -- '- %s\n' "$cmd"
        fi
    done <<< "$entries"
    [ "$n" -gt 0 ] || printf -- '- none yet: check each piece with the fastest command that proves it, and name the scripts that prove the task on its **Tests** line, since the harness proof runs them.\n'
    return 0
}

# _sb_conf_suite_v -> set _sb_suite to TEST_SUITE as a shell runs it: a CR from a Windows
# editor and one pair of quotes around the whole value dropped.
_sb_conf_suite_v() {
    local v q _sb_cfg
    sprintbias_cfg_get TEST_SUITE || true
    v="${_sb_cfg//$'\r'/}"
    v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
    for q in '"' "'"; do
        case "$v" in
            "$q"*"$q") case "${v:1:${#v}-2}" in *"$q"*) ;; *) v="${v:1:${#v}-2}"; break ;; esac ;;
        esac
    done
    _sb_suite="$v"
}

# sprintbias_suite_cmd — the full-suite command as a shell runs it: TEST_SUITE,
# else the map's ## Commands **Test:** command; empty when neither names one.
# Every suite caller (the plan's test task, validate, proof) reads this one command.
sprintbias_suite_cmd() {
    local _sb_suite
    sprintbias_suite_v
    printf '%s' "$_sb_suite"
}

# sprintbias_suite_v -> set _sb_suite to sprintbias_suite_cmd, with no subshell when the map is absent.
sprintbias_suite_v() {
    local _sb_mapc
    _sb_conf_suite_v
    [ -n "$_sb_suite" ] && return 0
    sprintbias_map_command_v Test
    _sb_suite="$_sb_mapc"
}

# sprintbias_is_suite CMD [SUITE_KEY] -> exit 0 when CMD is the whole-codebase suite (sprintbias_suite_cmd)
# with no filter arguments, by _sprintbias_cmd_key: `docs/tests/run-all.sh` matches, `… --only X` does not.
# SUITE_KEY: the suite's key, read once by a caller that asks many times.
sprintbias_is_suite() {
    local key _sb_key _sb_suite
    if [ "$#" -ge 2 ]; then key="$2"; else sprintbias_suite_v; _sprintbias_cmd_key_v "$_sb_suite"; key="$_sb_key"; fi
    [ -n "$key" ] || return 1
    _sprintbias_cmd_key_v "$1"
    [ "$_sb_key" = "$key" ]
}

# sprintbias_suite_parts_v [SUITE_CMD] -> _sb_parts set to " path path ", cached per directory and command.
_sb_parts_for=$'\x01'
_sb_parts_v=""
sprintbias_suite_parts_v() {
    local cmd _sb_suite
    if [ "$#" -ge 1 ]; then cmd="$1"; else sprintbias_suite_v; cmd="$_sb_suite"; fi
    if [ "$_sb_parts_for" != "$PWD"$'\t'"$cmd" ]; then
        _sb_parts_for="$PWD"$'\t'"$cmd"
        _sb_parts_v=" $(sprintbias_suite_parts "$cmd" | tr '\n' ' ')"
    fi
    _sb_parts="$_sb_parts_v"
}
# sprintbias_suite_parts [SUITE_CMD] -> the test scripts the suite command runs, one repo-relative path
# per line, read one level deep under a test root; a wrapper-built path matches by file name beside it.
# Nothing for a command with no readable script (`npm test`, a missing file) or one that names none.
sprintbias_suite_parts() {
    local cmd _sb_suite
    if [ "$#" -ge 1 ]; then cmd="$1"; else sprintbias_suite_v; cmd="$_sb_suite"; fi
    [ -n "$cmd" ] && command -v python3 >/dev/null 2>&1 || return 0
    _sprintbias_test_roots_load
    python3 - "$cmd" "$_sb_test_roots" <<'PY' 2>/dev/null || true
import os, re, shlex, sys
cmd, roots = sys.argv[1], sys.argv[2].split()
HEADS = {"bash", "sh", "zsh", "python", "python3", "exec", "time", "env", "command", "nohup"}
SEP = {";", "&&", "||", "|", "&", "(", ")", ";;", "{", "}", "!", "then", "do", "else", "elif", "if", "while", "until"}

def rel(p):
    p = os.path.normpath(p)
    return None if p.startswith(("/", "..")) else p

def script_word(words):
    for w in words:
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", w) or w in HEADS or w.startswith("-"):
            continue
        return w
    return None

try:
    suite = rel(script_word(shlex.split(cmd)) or "")
except ValueError:
    suite = None
if not suite or not os.path.isfile(suite):
    sys.exit(0)
here = os.path.dirname(suite)

def resolve(w):
    if not w.endswith((".sh", ".py")):
        return None
    if "$" in w:
        tail = re.sub(r"^\$\{?[A-Za-z_][A-Za-z0-9_]*\}?/", "", w)
        cands = ([tail] if "$" not in tail else []) + [os.path.join(here, w.rsplit("/", 1)[-1])]
    else:
        cands = [w, os.path.join(here, w)]
    for c in cands:
        c = rel(c)
        if c and c != suite and "$" not in c and os.path.isfile(c) and any(c.startswith(r) for r in roots):
            return c
    return None

out, skip, quote, carry = [], None, False, ""
for line in open(suite, encoding="utf-8", errors="replace"):
    s = line.strip()
    if skip is not None:
        if s == skip:
            skip = None
        continue
    s, carry = (carry + " " + s).strip(), ""
    if not s.startswith("#") and (len(s) - len(s.rstrip("\\"))) % 2:
        carry = s[:-1]
        continue
    if quote:
        try:
            shlex.split(s, comments=True)
        except ValueError:
            quote = False
        continue
    if not s or s.startswith("#"):
        continue
    m = re.search(r"<<-?\s*['\"]?([A-Za-z_][A-Za-z0-9_]*)", s)
    if m:
        skip = m.group(1)
    if re.search(r"=\(\s*$", s):
        skip = ")"
        continue
    try:
        lex = shlex.shlex(s, posix=True, punctuation_chars=";&|()")
        lex.whitespace_split = True
        lex.commenters = "#"
        toks = list(lex)
    except ValueError:
        quote = True
        continue
    state, prev = "start", ""
    for t in toks:
        if state == "array":
            state = "array" if t != ")" else "rest"
        elif t == "(" and prev.endswith("="):
            state = "array"
        elif t in SEP:
            state = "start"
        elif state == "start" and t == "for":
            state = "forvar"
        elif state == "forvar":
            state = "forname"
        elif state == "forname":
            state = "forin" if t == "in" else "rest"
        elif state == "forin":
            c = resolve(t)
            if c and c not in out:
                out.append(c)
        elif state == "start" and (t in HEADS or t.startswith("-") or re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", t)):
            pass
        elif state == "start":
            state = "rest"
            if t in ("source", "."):
                break
            c = resolve(t)
            if c and c not in out:
                out.append(c)
        prev = t
print("\n".join(out))
PY
}

# sprintbias_suite_only FILE [SUITE_KEY [PARTS]] -> one finding when every **Tests** check is the whole
# suite or, with no filter arguments, a script it runs (PARTS: a cached " path path " list); else nothing.
# Leaves _sb_sn/_sb_ss/_sb_sp set (checks, suite or part checks, an entry that is the suite itself).
sprintbias_suite_only() {
    local file="$1" key parts kind p args _sb_meta _sb_meta_found _sb_tests _sb_suite _sb_key _sb_mapc _sb_parts
    _sb_sn=0; _sb_ss=0; _sb_sp=""
    if [ "$#" -ge 2 ]; then key="$2"; else sprintbias_suite_v; _sprintbias_cmd_key_v "$_sb_suite"; key="$_sb_key"; fi
    [ -n "$key" ] && [ -f "$file" ] || return 0
    sprintbias_meta_get "$file" Owner
    case "$_sb_meta" in *[Hh][Uu][Mm][Aa][Nn]*) return 0 ;; esac
    sprintbias_is_plan_test_task "$file" && return 0
    sprintbias_tests_get "$file"
    [ -n "$_sb_tests" ] || return 0
    if [ "$#" -ge 3 ]; then parts="$3"; else sprintbias_suite_parts_v; parts="$_sb_parts"; fi
    while IFS=$'\t' read -r kind p args; do
        [ "$kind" = check ] || continue
        _sb_sn=$((_sb_sn + 1))
        if sprintbias_is_suite "$p${args:+ $args}" "$key" || sprintbias_is_suite "$(sprintbias_test_cmd "$p")${args:+ $args}" "$key"; then
            _sb_ss=$((_sb_ss + 1)); _sb_sp="$p"
        elif [ -z "$args" ]; then
            case "$parts" in *" ${p#./} "*) _sb_ss=$((_sb_ss + 1)) ;; esac
        fi
    done <<EOF
$(sprintbias_tests_entries "$_sb_tests")
EOF
    [ "$_sb_ss" -gt 0 ] && [ "$_sb_ss" -eq "$_sb_sn" ] || return 0
    sprintbias_map_command_v 'Test one'
    printf 'names only the whole suite on its **Tests** line → name the targeted test that proves it'
    [ -z "$_sb_mapc" ] || printf ' (the map%ss **Test one:** form: %s)' "'" "$_sb_mapc"
    printf '\n'
}

# sprintbias_test_cmd PATH -> the command that runs one **Tests** file: bash for .sh, else config
# TEST_RUN ({} path, {file} name), else pytest for .py, an executable directly, else bash.
sprintbias_test_cmd() {
    local p="$1" run
    case "$p" in *.sh) printf 'bash %s' "$p"; return 0 ;; esac
    run="$(sprintbias_cfg TEST_RUN)"
    if [ -n "$run" ]; then
        case "$run" in
            *"{}"*|*"{file}"*) run="${run//\{\}/$p}"; printf '%s' "${run//\{file\}/${p##*/}}" ;;
            *) printf '%s %s' "$run" "$p" ;;
        esac
    elif [ "${p%.py}" != "$p" ]; then
        printf 'python3 -m pytest -q %s' "$p"
    elif [ -x "$p" ]; then
        case "$p" in /*) printf '%s' "$p" ;; *) printf './%s' "$p" ;; esac
    else
        printf 'bash %s' "$p"
    fi
}

# sprintbias_break_line FILE — the **Breaker**: summary the breaker wrote, or nothing.
sprintbias_break_line() {
    # Read in the shell: every landing step and report asks.
    local l
    [ -f "$1" ] && [ -r "$1" ] || return 0
    while IFS= read -r l || [ -n "$l" ]; do
        case "$l" in '**Breaker**:'*) l="${l#\*\*Breaker\*\*:}"; printf '%s\n' "${l#"${l%%[![:space:]]*}"}"; return 0 ;; esac
    done < "$1"
    return 0
}

# sprintbias_task_rules — the one pointer every prompt that writes a task body carries; the rules
# themselves live once, at the top of the task template.
sprintbias_task_rules() {
    printf '%s\n' "Write each task body by the task rules at the top of docs/tasks/.TEMPLATE-task.md; read them first."
}

# sprintbias_architect_rule — the four questions every plan-wide pass asks of a member still in
# backlog/ or next/ (plan start's organize pass, plan think's architect pass), so the two never drift.
sprintbias_architect_rule() {
    sprintbias_policy build
    cat <<'EOF'
Ask each member still in backlog/ or next/ four questions against the code as it stands, and where the answer is no, change the task so it becomes yes:
1. **Elegant?** The approach is the simplest one that meets the Goal: it reuses what the code already has, puts each rule in one place, and deletes before it adds.
2. **Efficient to build?** The task fits one worker session and names the files it will edit on one **Touching:** line under its header fields. Its **Depends on** line is its build order: it names each member whose work this one builds on, and only those. Order is never traded for speed; work schedules everything else, and holds members that share a file apart on its own.
3. **Provable?** Its Done when (automated) names the test that proves the behavior, and that test fails on a wrong or sloppy build; where elegance or speed is the point, a check proves it too (one shared helper, a time or size budget).
4. **More antifragile than before?** Each way the member's own change can fail (bad input, a missing tool, a crash midway, a re-run) ends in a plain line and a safe state, and its Done when names a test on that path. A failure path that spans members goes in the **Tests** of the member that completes the flow; one only the whole suite can show goes to the plan's test task, which runs the full suite last. The code is harder to break after the change than before it.
EOF
}

# sprintbias_consequence_rule — the rule for calls that change the product for people, written as
# Consequence lines; printed by sprintbias_assume_rule and in the chat prompts.
sprintbias_consequence_rule() {
    cat <<'EOF'
- A call is a Consequence when it adds, renames or changes the meaning of a
  word people read (glossary, UI copy), a stored or public name (table,
  column, API field or path, permission, sync or config key), or what a
  person can do (an action added, removed or replaced, a role's reach).
  Write it in place of its Decided line, in the same spot:
  - Consequence: <what changes for people>, was <what it replaces, or none>, because <why>
  When the was side is a term in the glossary the project map lists under
  Sources of truth, name that term.
  Building a task, restate in ### Decided each ## Notes Consequence that holds.
EOF
}

# sprintbias_consequence_list FILE... -> "<path>: Consequence: ..." per call (deduped; built calls
# replace planned ones), then one "Change one:" line. Nothing when no file has one.
sprintbias_consequence_list() {
    local f out
    out="$(for f in "$@"; do
        [ -f "$f" ] || continue
        awk -v p="${f#"$PWD"/}" "$SPRINTBIAS_AWK_FENCE"'
            function flush() { if (cur != "" && !(cur in seen)) { seen[cur] = 1; n++; line[n] = cur; sec[n] = where; if (where == "done") built = 1 }; cur = "" }
            { sub(/\r$/, "") }
            sb_fence($0, fence) { flush(); fence = !fence; next }
            fence { next }
            /^## / { flush(); where = ($0 ~ /^## Notes[[:space:]]*$/) ? "notes" : ($0 ~ /^## Completed[[:space:]]*$/) ? "done" : (where == "done" ? "done" : "") }
            /^[[:space:]]*[-*+][[:space:]]+(\*\*)?Consequence(\*\*)?:/ {
                flush(); match($0, /^[[:space:]]*/); ind = RLENGTH
                cur = $0; sub(/^[[:space:]]*[-*+][[:space:]]+/, "", cur)
                sub(/^\*\*Consequence:\*\*|^\*\*Consequence\*\*:/, "Consequence:", cur)
                next
            }
            cur != "" && /^[[:space:]]+[^[:space:]]/ && !/^[[:space:]]*[-*+][[:space:]]/ {
                match($0, /^[[:space:]]*/)
                if (RLENGTH > ind) { l = $0; sub(/^[[:space:]]+/, "", l); cur = cur " " l; next }
            }
            { flush() }
            END { flush(); for (i = 1; i <= n; i++) if (!(built && sec[i] == "notes")) print p ": " line[i] }
        ' "$f"
    done)"
    [ -n "$out" ] || return 0
    printf '%s\n' "$out"
    printf 'Change one: ./sprint.sh newtask "<the change you want>"\n'
}

# sprintbias_consequence_show [INDENT] — stdin from sprintbias_consequence_list -> one short line
# per call ("#12  <what changes>"), wrapped at 78 columns.
sprintbias_consequence_show() {
    awk -v ind="${1:-  }" '
        /^Change one:/ { next }
        {
            path = $0; sub(/: Consequence: .*/, "", path)
            what = $0; sub(/^[^:]*: Consequence: /, "", what)
            k = index(what, ", was "); if (k > 0) what = substr(what, 1, k - 1)
            b = path; sub(/.*\//, "", b); id = b; sub(/-.*/, "", id)
            lab = (path ~ /(^|\/)plans\//) ? "plan " id : "#" id
            out = ind sprintf("%-8s", lab); col = length(out); first = 1
            nw = split(what, w, " ")
            for (i = 1; i <= nw; i++) {
                if (!first && col + 1 + length(w[i]) > 78) { print out; out = ind sprintf("%-8s", "") w[i]; col = length(out); continue }
                out = out (first ? "" : " ") w[i]; col += (first ? 0 : 1) + length(w[i]); first = 0
            }
            print out
        }'
}

# sprintbias_assume_rule — the finishing rule (decide, record, ask only goal questions live);
# spliced by work, the gate, plan think and crew. Fast mode adds sprintbias_fast_rules.
sprintbias_assume_rule() {
    cat <<'EOF'
Finish the work:
- Decide each open call by best practice, good security, elegant code and the
  best UX. Record each call as one bullet in the file you work on (a task's
  ## Notes before work, its ### Decided under ## Completed during work, a
  plan's ## Decided section):
  - Decided: X, because Y
  The person sees every call at the end and changes one with
  ./sprint.sh newtask "<the change you want>".
  Decide and build each design choice inside the example's class (a rounding
  rule, a format, a limit). A scope-out names its task: - Decided: X is out of scope, because Y; filed as #N
EOF
    sprintbias_consequence_rule
    cat <<'EOF'
- A check only a person can make (real hardware, a live device or account,
  look and feel) goes under ## Signoff (human); build to the most reasonable
  assumption, prove what a test can reach (simulate, stub, fake it), and land.
  Name that assumption under ### Assumptions in ## Completed. The Signoff item
  joins the plan's one human test, made after every automated check; the
  assumption is your call and prints with your Decided lines.
- Ask the person only in a live conversation, and only when the answer changes
  the goal or the result: yes/no, or 1/2/3 with one marked (suggested). Go on
  with the suggested option meanwhile. Without a conversation, decide.
- Within policy and permission, fix it and keep going; missing access is built to a stub,
  the person's step filed as an **Owner**: human task (build.md ## Every change).
- A tool or process idea becomes ./sprint.sh newtask "…"; then back to the goal.
- Commit, push, release, ship --accept and ship plan:N stay the person's.
EOF
}

# sprintbias_doc_followups FILE -> the bullets under ### Doc follow-ups, one per line as "- ";
# "- None" skipped. Nothing when absent.
sprintbias_doc_followups() {
    local f="$1"
    [ -f "$f" ] || return 0
    awk '
        { sub(/\r$/, "") }
        /^#+ / { in_f = ($0 ~ /^### Doc follow-ups[[:space:]]*$/); next }
        !in_f || /^[[:space:]]*$/ || /^[ \t]/ { next }
        /^[-*+] / { sub(/^[-*+] /, "- "); if ($0 !~ /^- *None([^[:alnum:]]|$)/) print; next }
        { in_f = 0 }
    ' "$f"
}

# sprintbias_doc_followup_key TEXT -> the item's document: its first backticked path (holds a "/" or
# ends in a file extension), a #anchor, :line or leading ./ dropped. Nothing when it names none.
sprintbias_doc_followup_key() {
    printf '%s\n' "$1" | awk '{ s = $0
        while (match(s, /`[^`]+`/)) {
            p = substr(s, RSTART + 1, RLENGTH - 2); s = substr(s, RSTART + RLENGTH)
            sub(/(#[^[:space:]]*|:[0-9]+(-[0-9]+)?)$/, "", p); sub(/^\.\//, "", p)
            if (p ~ /^[[:alnum:]_.\/~-]+$/ && (p ~ /\// || p ~ /\.[[:alpha:]][[:alnum:]]*$/)) { print p; exit }
        } }'
}

# _sb_fu_stale PATH -> 0 when the item's target is gone: a task whose id sits in review/ or done/
# (or in no task folder), or a path that does not exist. A pathless item is never stale.
_sb_fu_stale() {
    local p="$1" f
    [ -n "$p" ] || return 1
    if [[ "$p" =~ (^|/)tasks/[a-z]+/([0-9]+)-[^/]*$ ]]; then
        for f in docs/tasks/*/"${BASH_REMATCH[2]}"-*.md; do
            [ -e "$f" ] || continue
            case "$f" in docs/tasks/review/*|docs/tasks/done/*) return 0 ;; *) return 1 ;; esac
        done
        return 0
    fi
    [ ! -e "$p" ]
}

# _sb_fu_new_tracker KEY -> path of a new backlog tracker for document KEY ("" = the general one).
_sb_fu_new_tracker() {
    local title="Bring project docs in step with finished work" t hasmap=0
    [ -n "$1" ] && title="Bring \`$1\` in step with finished work"
    t=$(sprintbias_new_task "$title" 2>/dev/null) || return 1
    [ -f "$SPRINTBIAS_PROJECT_MAP" ] && hasmap=1
    awk -v m="$SPRINTBIAS_DOC_FOLLOWUPS_MARKER" -v hasmap="$hasmap" -v dw="## $(sprintbias_done_when_heading "$t")" '
        /^## Problem/ { print; print ""; print "Work in review changed what project documents describe, or found gaps in"; print "them (a missing term, a moved source). Each item under ## Follow-ups names"; print "the document, what must change, and the task it came from."; print ""; skip = 1; next }
        index($0, dw) == 1 { print; print ""; print "- [ ] Every item under ## Follow-ups is resolved: the named document states"; print "      the current facts, or the item is struck with a one-line reason."; if (hasmap) print "- [ ] Project-map items are settled: `./sprint.sh profile check` is clean."; print ""; skip = 1; next }
        /^## / { skip = 0 }
        skip { next }
        { print }
        END { print ""; print m; print "## Follow-ups"; print "" }
    ' "$t" > "$t.tmp" && mv "$t.tmp" "$t" && printf '%s\n' "$t"
}

# _sb_fu_items FILE -> "START<TAB>END<TAB>TEXT" per bullet under ## Follow-ups; END takes in the
# bullet's indented continuation lines. TEXT is the first line, carriage return stripped.
_sb_fu_items() {
    awk '{ sub(/\r$/, "") }
        /^## / { if (s) print s "\t" e "\t" t; s = 0; in_f = ($0 ~ /^## Follow-ups[[:space:]]*$/); next }
        !in_f || /^[[:space:]]*$/ { next }
        /^[-*+] / { if (s) print s "\t" e "\t" t; s = e = NR; t = $0; next }
        /^[ \t]/ && s { e = NR; next }
        { if (s) print s "\t" e "\t" t; s = 0; in_f = 0 }
        END { if (s) print s "\t" e "\t" t }' "$1"
}

# sprintbias_file_doc_followups — file each review/ + done/ Doc follow-up once into the open backlog
# tracker for its document (15 items each), split mixed or oversized backlog trackers, and drop
# stale items. Prints a line for each change; a run with nothing to do is silent. Never fails.
SPRINTBIAS_DOC_FOLLOWUPS_MARKER="<!-- sb:doc-followups -->"
SPRINTBIAS_DOC_FOLLOWUPS_CAP=15
sprintbias_file_doc_followups() {
    local marker="$SPRINTBIAS_DOC_FOLLOWUPS_MARKER" cap="$SPRINTBIAS_DOC_FOLLOWUPS_CAP"
    local f id line key trackers i j n s e text tid filed=0 moved=0 failed=0 badkeys="|" into=""
    local tp=() tk=() tc=() tdrop=() tadd=() pool=() pkey=() pfrom=() pspan=()
    # One grep finds a board with neither a tracker nor a follow-up, the common case, and ends.
    grep -qF -e "$marker" -e '### Doc follow-ups' docs/tasks/*/*.md 2>/dev/null || return 0
    trackers=$(grep -lF -- "$marker" docs/tasks/*/*.md 2>/dev/null || true)
    # Backlog trackers keep only their own document's items, up to the cap; the rest are re-placed.
    local bl=""
    [ -z "$trackers" ] || bl=$(printf '%s\n' "$trackers" | grep '^docs/tasks/backlog/' | sort -t/ -k4,4n || true)
    for f in $bl; do
        i=${#tp[@]}; tp+=("$f"); tc+=(0); tdrop+=(""); tadd+=("")
        tk+=("$(grep -m1 '^# ' "$f" | sed -n 's/.*Bring `\([^`]*\)` in step.*/\1/p')")
        while IFS=$'\t' read -r s e text; do
            [ -n "$s" ] || continue
            key=$(sprintbias_doc_followup_key "$text")
            if _sb_fu_stale "$key"; then
                tdrop[i]+=" $s-$e"
                echo "▸ Dropped a stale doc follow-up from task #$(task_id "$f"): ${text#- }"
            elif [ "$key" != "${tk[i]}" ] || [ "${tc[i]}" -ge "$cap" ]; then
                pool+=("$(sed -n "${s},${e}p" "$f" | tr -d '\r')"); pkey+=("$key"); pfrom+=("$i"); pspan+=("$s-$e")
            else
                tc[i]=$((tc[i] + 1))
            fi
        done <<< "$(_sb_fu_items "$f")"
    done
    # A follow-up counts as filed when any task quotes it with its "(from #N)": a tracker, or a
    # task that absorbed a tracker's items, so merging trackers never re-files them.
    local quoters; quoters=$(grep -lF -- "(from #" docs/tasks/*/*.md 2>/dev/null || true)
    for f in $(grep -l '^### Doc follow-ups' docs/tasks/review/*.md docs/tasks/done/*.md 2>/dev/null || true); do
        grep -qF -- "$marker" "$f" && continue
        id=$(basename "$f" | grep -oE '^[0-9]+' || true)
        while IFS= read -r line; do
            [ -z "$line" ] && continue
            # Filed already when a tracker bullet holds "<text>" and
            # "(from #N)", whatever its checkbox, strike (~~), or a note added
            # around the text. The closing paren keeps #7 from matching #77.
            if [ -n "$quoters" ] && printf '%s\n' "$quoters" \
                | SB_FU_TEXT="${line#- }" SB_FU_FROM="(from #${id:-?})" xargs awk '
                    BEGIN { t = ENVIRON["SB_FU_TEXT"]; gsub(/~~/, "", t); fr = ENVIRON["SB_FU_FROM"] }
                    /^- / { l = $0; gsub(/~~/, "", l)
                            if (index(l, t) && index(l, fr)) { found = 1; exit } }
                    END { exit !found }' 2>/dev/null; then
                continue
            fi
            key=$(sprintbias_doc_followup_key "${line#- }")
            _sb_fu_stale "$key" && continue
            pool+=("- [ ] ${line#- } (from #${id:-?})"); pkey+=("$key"); pfrom+=(-1); pspan+=("")
        done <<< "$(sprintbias_doc_followups "$f")"
    done
    # Place each item in the first open tracker for its document, opening one when none has room.
    for j in "${!pool[@]}"; do
        key="${pkey[j]}"; n=-1
        for i in "${!tp[@]}"; do
            if [ "${tk[i]}" = "$key" ] && [ "${tc[i]}" -lt "$cap" ]; then n=$i; break; fi
        done
        if [ "$n" -lt 0 ] && [[ "$badkeys" != *"|$key|"* ]] && f=$(_sb_fu_new_tracker "$key"); then
            n=${#tp[@]}; tp+=("$f"); tk+=("$key"); tc+=(0); tdrop+=(""); tadd+=("")
        elif [ "$n" -lt 0 ]; then
            badkeys+="$key|"; [ "${pfrom[j]}" -lt 0 ] && failed=$((failed + 1))
            continue
        fi
        tadd[n]+="${pool[j]}"$'\n'; tc[n]=$((tc[n] + 1))
        if [ "${pfrom[j]}" -ge 0 ]; then
            tdrop[pfrom[j]]+=" ${pspan[j]}"; moved=$((moved + 1))
        else
            filed=$((filed + 1)); [[ " $into " == *" #$(task_id "${tp[n]}") "* ]] || into+="${into:+ }#$(task_id "${tp[n]}")"
        fi
    done
    for i in "${!tp[@]}"; do
        f="${tp[i]}"
        if [ -n "${tdrop[i]}" ]; then
            awk -v d="${tdrop[i]}" 'BEGIN { n = split(d, a, " "); for (k = 1; k <= n; k++) { split(a[k], r, "-"); for (l = r[1]; l <= r[2]; l++) skip[l] = 1 } }
                !(FNR in skip)' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
        fi
        [ -n "${tadd[i]}" ] && printf '%s' "${tadd[i]}" >> "$f"
        if [ -n "${tdrop[i]}" ] && [ -z "$(_sb_fu_items "$f")" ]; then
            git rm -q -f -- "$f" >/dev/null 2>&1 || rm -f "$f"
            echo "▸ Removed emptied doc follow-up task #$(task_id "$f") ($f)"
        fi
    done
    [ "$moved" -gt 0 ] && echo "▸ Moved $moved doc follow-up(s) into one task per document"
    [ "$failed" -gt 0 ] && echo "▸ Could not file $failed doc follow-up(s): task creation failed" >&2
    if [ "$filed" -gt 0 ]; then
        tid="${into%% *}"; tid="${tid#\#}"
        echo "▸ Filed $filed doc follow-up(s) into task $into"
        echo "    Docs to bring in step with this work. When you're ready:"
        echo "    → ./sprint.sh work $tid"
    fi
    return 0
}

# The map method: one source of scan, format and rules for every command that writes the map.
# The line a session writes: the date only. sprintbias_map_stamp adds the fingerprint once the
# map is written, since the fingerprint covers the paths the finished map lists.
sprintbias_map_checked_line() {
    printf '**Checked:** %s\n' "$(date +%Y-%m-%d)"
}

# _sprintbias_map_listed MAP -> "code|src<TAB>path" per backticked, space-free token outside ## Commands
# and ## Known edges. The stack header and ## Code describe code; a path named there is code in other
# sections too, except ## Sources of truth and ## Policy, which always track their paths.
_sprintbias_map_listed() {
    awk '
        /^## / { sec = $0; next }
        sec ~ /^## (Commands|Known edges)/ || /^\*\*Checked:\*\*/ { next }
        { t = (sec == "" || sec ~ /^## Code/) ? "code" : "src"
          keep = (sec ~ /^## (Sources of truth|Policy)/)
          while (match($0, /`[^` ]+`/)) {
              p = substr($0, RSTART + 1, RLENGTH - 2); $0 = substr($0, RSTART + RLENGTH)
              sub(/#.*/, "", p)  # CLAUDE.md#rules names CLAUDE.md
              sub(/^\.\//, "", p)
              if (p == "") continue
              n++; tag[n] = t; path[n] = p; kept[n] = keep
              if (t == "code") { k = p; sub(/\/+$/, "", k); code[k] = 1 } } }
        END { for (i = 1; i <= n; i++) { k = path[i]; sub(/\/+$/, "", k)
                  print ((code[k] && !kept[i]) ? "code" : tag[i]) "\t" path[i] } }
    ' "$1" | grep -vE $'\t''([*<>$]|-|https?:)' || true
}

# sprintbias_map_fingerprint [MAP] -> cksum of manifests (root, listed folders), CI files, paths
# listed outside ## Code (path + content, sorted; no dot entries inside a listed folder) and top
# doc names, map left out. Run from the project root; same files, same value, with or without git.
sprintbias_map_fingerprint() {
    local map="${1:-$SPRINTBIAS_PROJECT_MAP}" self listed files p f
    self="${map#./}"
    listed=$(_sprintbias_map_listed "$map")
    files=$(
        { printf '%s\n' "$listed" | cut -f2 | sed 's#/*$##'; echo .; } | sort -u \
          | while IFS= read -r p; do
            [ -d "$p" ] || continue
            find "$p" -maxdepth 1 -type f \( -name package.json -o -name Cargo.toml -o -name go.mod \
                -o -name pyproject.toml -o -name Gemfile -o -name pom.xml -o -name 'build.gradle*' \
                -o -name composer.json -o -name 'requirements*.txt' -o -name Makefile \
                -o -name 'Dockerfile*' -o -name 'docker-compose*' -o -name 'compose.y*ml' -o -name '*.tf' \) 2>/dev/null
        done
        [ -f .gitlab-ci.yml ] && echo .gitlab-ci.yml
        find .github/workflows .circleci -mindepth 1 -name '.*' -prune -o -type f -print 2>/dev/null
        printf '%s\n' "$listed" | awk -F'\t' '$1 == "src" { print $2 }' | sed 's#/*$##' | while IFS= read -r p; do
            # A listed glob (docs/rules/*.md) tracks the files and folders it matches.
            if [ -e "$p" ]; then printf '%s\n' "$p"; else compgen -G "$p" || true; fi
        done | while IFS= read -r p; do
            if [ -f "$p" ]; then printf '%s\n' "$p"
            elif [ -d "$p" ]; then
                # Dot entries (.git, .DS_Store, editor swap files) and node_modules are
                # per-machine noise; a listed dot folder itself (.github/) is still walked.
                find "$p" -mindepth 1 \( -name '.*' -o -name node_modules \) -prune -o -type f -print 2>/dev/null
            fi
        done
    )
    {
        printf '%s\n' "$files" | sed 's#^\./##' | grep -vxF -- "$self" | sed '/^$/d' | LC_ALL=C sort -u \
          | while IFS= read -r f; do printf 'F %s\n' "$f"; cat -- "$f" 2>/dev/null; done
        { find . -maxdepth 1 -type f -name '*.md'; find docs -maxdepth 1 -type f -name '*.md' 2>/dev/null; } \
            | sed 's#^\./##' | grep -vxF -- "$self" | LC_ALL=C sort | sed 's/^/D /'
    } | cksum | cut -d' ' -f1
}

# sprintbias_map_stamp [MAP] -> rewrite the map's **Checked:** line as "<today> @ <fingerprint>";
# a file with no stamp line is left as it is. Run from the project root after a session writes
# the map.
sprintbias_map_stamp() {
    local map="${1:-$SPRINTBIAS_PROJECT_MAP}" line tmp
    grep -q '^\*\*Checked:\*\*' "$map" 2>/dev/null || return 0
    line="**Checked:** $(date +%Y-%m-%d) @ $(sprintbias_map_fingerprint "$map")"
    tmp=$(SB_L="$line" awk '!d && /^\*\*Checked:\*\*/ { print ENVIRON["SB_L"]; d = 1; next } { print }' "$map")
    printf '%s\n' "$tmp" > "$map"
}

sprintbias_map_scan() {
    cat <<'EOF'
Start by scanning the project to auto-detect what you can:
- Stack: file extensions, manifests (package.json, Cargo.toml, go.mod,
  pyproject.toml, Gemfile, pom.xml, …), linters/formatters (.eslintrc,
  .prettierrc, rustfmt.toml, .editorconfig, …), test configs and test folders,
  a few source files for error handling and patterns.
- Code: the top-level layout — what lives where, and where new code goes.
- Commands: how to run, test, lint, and build (manifest scripts, Makefile,
  justfile, README, CI steps). The full test command is also TEST_SUITE in
  docs/sprintbias.conf (run once at plan sign-off); note when the two differ.
  Find how to run one test file, class or case (a test runner filter, a
  script flag such as --only); that is the **Test one:** line.
- Sources of truth: documents that hold authority — README, CONTRIBUTING,
  architecture notes, decision records (docs/adr, decisions/), glossary /
  lexicon / taxonomy files, API specs (openapi, graphql schema, proto), design
  system docs, SECURITY.md, style guides. Include the instruction files the
  project owns (CLAUDE.md, AGENTS.md, .cursorrules, …) as sources, read-only.
  Note the documents that hold the project's rules: how it builds (the rules
  every change keeps: tenant isolation, money that must balance, records kept
  append-only), how it tests, and how it audits work before review and release.
- Environments: local setup (docker-compose, devcontainer, .env.example —
  variable NAMES only), CI (.github/workflows, .gitlab-ci.yml, …), and deploy
  (deploy workflows, Dockerfile, IaC such as *.tf, platform config such as
  vercel.json / fly.toml / Procfile) with who may deploy.
EOF
}

# The output format and the shared rules; $1 is the **Checked:** line. Ends on
# a RULES list callers may extend with their own "- …" lines.
sprintbias_map_format() {
    local checked="$1"
    cat <<EOF
OUTPUT FORMAT — one screen, these sections, one line per field. Every path in
backticks. Leave out a field the project does not have; add a line under
Sources of truth for any other authority document you confirm.
\`\`\`
# Project Profile

**Language:** ...
**Framework:** ...
**Tests:** ...
**Style:** ...
**Error handling:** ...
**Patterns:** ...

## Code
**Structure:** \`src/\` app code · \`lib/\` shared · ...
**New code goes:** ...

## Commands
**Run:** \`...\`
**Test:** \`...\` — the full suite; set the same command as TEST_SUITE in \`docs/sprintbias.conf\`
**Test one:** \`...\` — one test file, class or case (e.g. \`pytest api/tests/test_x.py::test_y\`)
**Lint:** \`...\`
**Build:** \`...\`

## Sources of truth
**Glossary:** \`docs/GLOSSARY.md\` — terms and their meanings (lexicon / taxonomy)
**Architecture:** \`...\` — ...
**Decisions:** \`...\` — ...
**API:** \`...\` — ...
**Security:** \`...\` — ...
**Instructions:** \`CLAUDE.md\` — agent instructions the project owns

## Policy
**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps
**Test:** \`docs/guides/test.md\` — how we prove work
**Audit:** \`docs/guides/audit.md\` — what is checked before review and release

## Environments
**Local:** \`...\` — ...
**CI:** \`...\` — ...
**Deploy:** \`...\` — who may deploy (default: human-owned)

## Known edges
- <class>: <the concrete case that broke> (#id)

$checked
\`\`\`

RULES:
- Pointers and one-line facts only; link each document's content where it lives.
- ## Policy: **Build:**, **Test:** and **Audit:** point at the project's own
  docs that already hold those rules (the framework's docs/sprintbias/guides/
  ones load anyway); leave a line out when no doc holds them, and the section
  when none does. Rules never go under ## Known edges. When the rules are one
  section of a larger file, name it after the path:
  \`CLAUDE.md\` (## Rules), never \`CLAUDE.md#rules\`.
- **Test one:** when no test script can run one test, write \`**Test one:** none\`
  and add one ## Known edges line naming the script and the gap, e.g.
  - test speed: \`ios_test.sh\` takes no filter, so each task runs all of it
- ## Known edges: cases that broke before (ship --reject adds them; agents
  test those their change touches). Keep its cases on update, merging lines
  of one class, at ~15 lines. Leave the section out when there are none.
- Record variable NAMES only, with secret values left out; read them from .env.example and the code, and leave .env files that hold real values unopened.
- End the file with exactly this line: $checked
EOF
}

# sprintbias_dead_pointers -> "path (citing file)" per repo path cited in docs/crew/*.md and the
# map's Policy docs that does not exist. Run from the project root; no AI.
sprintbias_dead_pointers() {
    local files=() f ph doc p src
    for f in docs/crew/*.md; do
        [ -f "$f" ] && [ "${f##*/}" != ".TEMPLATE-crew.md" ] && files+=("$f")
    done
    for ph in build test audit; do
        doc="$(sprintbias_policy_doc "$ph")" || continue
        doc="${doc#\`}"; doc="${doc%%\`*}"
        [ -f "$doc" ] && files+=("$doc")
    done
    # A file that says "Paths are relative to <name>" in its first 10 lines
    # cites another repo throughout; none of its paths are checked here.
    local -a own=()
    for f in ${files[@]+"${files[@]}"}; do
        head -n 10 "$f" | grep -qi 'paths are relative to' || own+=("$f")
    done
    files=(${own[@]+"${own[@]}"})
    [ ${#files[@]} -gt 0 ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        FNR == 1 { fence = 0; cmt = 0 }
        { sub(/\r$/, "") }
        !cmt && sb_fence($0, fence) { fence = !fence; next }
        fence || index($0, "(new)") { next }
        { line = ""; rest = $0
          while (rest != "") {
            if (cmt) { k = index(rest, "-->"); if (!k) { rest = ""; break }; cmt = 0; rest = substr(rest, k + 3) }
            else { k = index(rest, "<!--"); if (!k) { line = line rest; break }; line = line substr(rest, 1, k - 1) " "; cmt = 1; rest = substr(rest, k + 4) }
          }
          gsub(/\]\(/, " ", line); gsub(/[`,]/, " ", line)
          n = split(line, tok, /[ \t]+/)
          for (i = 1; i <= n; i++) {
            t = tok[i]; lead = ""
            if (match(t, /^[("'\''*@]+/)) { lead = substr(t, 1, RLENGTH); t = substr(t, RLENGTH + 1) }
            if (index(lead, "*")) sub(/\*+[)\],.:;!?"'\'']*$/, "", t)  # a **bold** path
            # A closing ] or ) ends the sentence, not the path; a glob or placeholder
            # (ios/.env.*, docs/{id}.md) is read before the trailing strip below.
            sub(/[)\]]+[,.:;!?"'\'']*$/, "", t)
            if (t ~ /[<>{}\[\]*?$~]/ || t ~ /:\/\//) continue
            sub(/[)\],.:;!"'\'']+$/, "", t)
            sub(/^\.\//, "", t)
            if (t !~ /\// || t ~ /^\// || index(t, "...") || index(t, "…") || t ~ /^path\/to\//) continue
            if (index(substr(t, 1, index(t, "/") - 1), ":")) continue  # repo:path, another repo
            sub(/#.*/, "", t); sub(/(:[0-9][0-9-]*)+$/, "", t); sub(/[)\],.:;]+$/, "", t)
            if (t != "" && t !~ /^-/) print t "\t" FILENAME
          } }
    ' "${files[@]}" | sort -u | while IFS=$'\t' read -r p src; do
        case "$p" in
            ../*) f="${src%/*}"; [ "$f" = "$src" ] && f=.  # a root file's folder is .
                  f="$f/$p" ;;  # a link relative to its citing file
            */*) [ -d "${p%%/*}" ] || continue; f="$p" ;;
            *) continue ;;
        esac
        [ -e "${f%/}" ] || printf '%s (%s)\n' "$p" "$src"
    done
}

# sprintbias_profile_check — map health, no AI: prints one line per problem and returns 1; prints
# nothing and returns 0 when current. Nudge-only callers: `… >&2 || true`.
sprintbias_profile_check() {
    local map="$SPRINTBIAS_PROJECT_MAP" issues=0 p missing=()
    if [ ! -f "$map" ]; then
        echo "▸ No project map yet — run ./sprint.sh profile so agents know where your sources of truth live."
        return 1
    fi

    # ## Known edges (lines appended by ship --reject) is read on every task:
    # past ~15 lines, ask for a prune.
    local edges
    edges=$(awk '/^## / { in_k = ($0 ~ /^## Known edges/); next } in_k && /^- / { n++ } END { print n + 0 }' "$map")
    if [ "$edges" -gt 15 ]; then
        echo "▸ Project map has $edges ## Known edges lines (keep ~15) — merge cases of one class, drop ones a test now covers: ./sprint.sh profile"
        issues=1
    fi

    # A map from before ## Policy: its **Invariants:** line still reads as
    # Build (sprintbias_policy_doc); ask for the refresh that moves it.
    if grep -qE '^([-*] +)?\*\*Invariants:\*\*' "$map" \
       && ! tr -d '\r' < "$map" | awk '/^## / { in_p = ($0 ~ /^## Policy[ \t]*$/); next } in_p && /^([-*] +)?\*\*Build:\*\*/ { f = 1 } END { exit !f }'; then
        echo "▸ Project map uses **Invariants:** — it now reads as ## Policy **Build:**; move it there: ./sprint.sh profile"
        issues=1
    fi

    # Listed paths: backticked tokens outside ## Commands and ## Known edges, by section. Each
    # must exist (a glob such as docs/x/*-lib.sh: one match); paths outside ## Code are tracked.
    local paths
    paths=$(_sprintbias_map_listed "$map" | cut -f2 | sed '/^$/d' | sort -u)
    while IFS= read -r p; do
        [ -z "$p" ] && continue
        [ -e "${p%/}" ] || compgen -G "${p%/}" >/dev/null || missing+=("$p")
    done <<< "$paths"
    if [ ${#missing[@]} -gt 0 ]; then
        echo "▸ Project map lists ${#missing[@]} path(s) that no longer exist: ${missing[*]} — refresh: ./sprint.sh profile"
        issues=1
    fi

    # Pointers inside the files agents are told to read (crew files, Policy
    # docs). A missing Policy doc itself is the listed-path line above.
    local dead
    dead="$(sprintbias_dead_pointers)"
    if [ -n "$dead" ]; then
        echo "▸ $(printf '%s\n' "$dead" | wc -l | tr -d ' ') pointer(s) lead nowhere: $(printf '%s\n' "$dead" | awk 'NR <= 4 { s = s (NR > 1 ? ", " : "") $0 } NR == 5 { s = s ", …" } END { print s }') — fix the file or refresh: ./sprint.sh profile"
        issues=1
    fi

    # The stamp's fingerprint (sprintbias_map_fingerprint) against the files now. A date-only
    # stamp (hand-written or older) gets no staleness check; an old commit stamp reads stale once.
    local stamp fp date
    stamp=$(grep -m1 '^\*\*Checked:\*\*' "$map" || true)
    if [ -z "$stamp" ]; then
        echo "▸ Project map has no **Checked:** stamp — refresh: ./sprint.sh profile"
        return 1
    fi
    date=$(printf '%s' "$stamp" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1 || true)
    fp=$(printf '%s' "$stamp" | sed -n 's/.*@ *\([0-9A-Za-z]\{1,\}\).*/\1/p')
    if [ -n "$fp" ] && [ "$fp" != "$(sprintbias_map_fingerprint "$map")" ]; then
        echo "▸ Project map may be out of date — files it tracks changed since ${date:-its last check} — refresh: ./sprint.sh profile"
        issues=1
    fi
    return "$issues"
}

# sprintbias_conversation_method -> ai/conversation.md on stdout; returns 1 with a stderr message
# when missing.
sprintbias_conversation_method() {
    local f="$_SPRINTBIAS_LIB_DIR/ai/conversation.md"
    if [ ! -f "$f" ]; then
        echo -e "${RED}ERROR: Conversation Method missing: $f${NC}" >&2
        echo "Expected docs/sprintbias/ai/conversation.md (shipped with SprintBias)." >&2
        return 1
    fi
    cat "$f"
}

# sprintbias_discuss_file SUBJECT -> docs/tmp/<SUBJECT>_discuss.md, the one checklist path for
# a chat subject's goal questions.
sprintbias_discuss_file() {
    printf 'docs/tmp/%s_discuss.md' "$1"
}
sprintbias_plan_discuss_file() {
    sprintbias_discuss_file "plan-$1"
}

# Count open items in a decision checklist: unchecked `- [ ]` lines, nested
# follow-ups included. Prints 0 when the file is absent.
sprintbias_discuss_open_count() {
    local f="$1" n=0
    [ -f "$f" ] && n=$(grep -cE '^[[:space:]]*- \[ \]' "$f" || true)
    printf '%s' "${n:-0}"
}

# Resolve a task file by numeric ID. Prints "path<TAB>stage-dir" on success.
# Default search order matches the task lifecycle (open stages only).
sprintbias_find_task() {
    local id="$1"; shift
    local dirs=("$@")
    if [ ${#dirs[@]} -eq 0 ]; then
        dirs=(docs/tasks/backlog docs/tasks/next docs/tasks/doing)
    fi
    local dir match
    for dir in "${dirs[@]}"; do
        match=$(find "$dir" -maxdepth 1 -name "${id}-*.md" 2>/dev/null | head -1) || true
        if [ -n "$match" ]; then
            printf '%s\t%s' "$match" "$dir"
            return 0
        fi
    done
    return 1
}

# The task lifecycle folders, in order. One source of truth for every script
# that iterates stages (search, validate, sync, chat-folder…).
# shellcheck disable=SC2034
SPRINTBIAS_STAGES=(backlog next doing review "done")

# ── The per-run task index (read-only views) ─────────────────────────
# sprintbias_task_index_build: one read of task folders and fields for read-only views; build it
# in the parent shell. A moved or unindexed id rescans. Sourcing lib.sh clears it.
unset SPRINTBIAS_TASK_INDEXED SPRINTBIAS_IDX_PATH SPRINTBIAS_IDX_OWNER \
    SPRINTBIAS_IDX_HELD SPRINTBIAS_IDX_FIXES SPRINTBIAS_IDX_REWORKED \
    SPRINTBIAS_IDX_CREW SPRINTBIAS_IDX_PROOF SPRINTBIAS_IDX_RESULT \
    SPRINTBIAS_IDX_FIX_PAIRS SPRINTBIAS_IDX_SPLIT

# sprintbias_task_index_build -> fill the index from docs/tasks/, keyed by sprintbias_id (012-x.md is 12;
# first SPRINTBIAS_STAGES folder wins; an id spelled two ways lands in SPRINTBIAS_IDX_SPLIT and rescans);
# also sets SPRINTBIAS_IDX_FIX_PAIRS, one "FIX_ID TARGET_ID" per open **Fixes** task.
sprintbias_task_index_build() {
    local stage f b id raw files=() us o h x r c p res target
    unset SPRINTBIAS_IDX_PATH SPRINTBIAS_IDX_OWNER SPRINTBIAS_IDX_HELD \
        SPRINTBIAS_IDX_FIXES SPRINTBIAS_IDX_REWORKED SPRINTBIAS_IDX_CREW \
        SPRINTBIAS_IDX_PROOF SPRINTBIAS_IDX_RESULT SPRINTBIAS_IDX_SPLIT
    SPRINTBIAS_IDX_PATH=(); SPRINTBIAS_IDX_SPLIT=(); SPRINTBIAS_IDX_FIX_PAIRS=""
    # Every file the open-fix scan reads ([0-9]*.md in the open folders) goes
    # to awk in scan order; only an id's first file is indexed. A twin still
    # yields its fix pair, as the scan does.
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
        for f in "docs/tasks/$stage"/[0-9]*.md; do
            [ -f "$f" ] || continue
            b="${f##*/}"; raw="${b%%-*}"; id=""
            [[ "$b" == *-*.md ]] && sprintbias_id "$raw" && [[ "$_sb_tid" =~ ^([1-9][0-9]{0,17}|0)$ ]] && id="$_sb_tid"
            if [ -n "$id" ] && [ -z "${SPRINTBIAS_IDX_PATH[$id]:-}" ]; then
                SPRINTBIAS_IDX_PATH[$id]="$f"
            else
                if [ -n "$id" ]; then
                    p="${SPRINTBIAS_IDX_PATH[$id]##*/}"
                    [ "${p%%-*}" = "$raw" ] || SPRINTBIAS_IDX_SPLIT[$id]=1
                fi
                case "$stage" in backlog|next|doing) ;; *) continue ;; esac
            fi
            files+=("$f")
        done
    done
    us=$'\037'
    if [ ${#files[@]} -gt 0 ]; then
        while IFS="$us" read -r f o h x r c p res; do
            [ -n "$f" ] || continue
            b="${f##*/}"; id="${b%%-*}"
            case "$f" in docs/tasks/backlog/*|docs/tasks/next/*|docs/tasks/doing/*)
                if [[ "$x" =~ [0-9]+ ]]; then
                    target="${BASH_REMATCH[0]}"
                    SPRINTBIAS_IDX_FIX_PAIRS="$SPRINTBIAS_IDX_FIX_PAIRS$id $target"$'\n'
                fi ;;
            esac
            sprintbias_id "$id" && id="$_sb_tid"
            [[ "$id" =~ ^([1-9][0-9]{0,17}|0)$ ]] && [ "${SPRINTBIAS_IDX_PATH[$id]:-}" = "$f" ] || continue
            # Fields are cached only for a file awk emitted (PROOF marks it):
            # one awk could not open (moved mid-build, unreadable) reads live.
            SPRINTBIAS_IDX_OWNER[$id]="$o"; SPRINTBIAS_IDX_HELD[$id]="$h"
            SPRINTBIAS_IDX_FIXES[$id]="$x"; SPRINTBIAS_IDX_REWORKED[$id]="$r"
            SPRINTBIAS_IDX_CREW[$id]="$c"; SPRINTBIAS_IDX_PROOF[$id]="$p"
            SPRINTBIAS_IDX_RESULT[$id]="$res"
        # LC_ALL=C: a non-UTF-8 byte would abort a UTF-8 awk and lose every later file;
        # xargs batches past ARG_MAX, since done/ grows forever.
        done < <(printf '%s\0' "${files[@]}" | LC_ALL=C xargs -0 awk -v US="$us" "$SPRINTBIAS_AWK_FENCE$SPRINTBIAS_AWK_PROOF"'
            # A file that cannot be opened (moved since the glob, unreadable)
            # is dropped up front: some awks abort on it, losing every later file.
            BEGIN { for (i = 1; i < ARGC; i++) if ((getline _l < ARGV[i]) < 0) delete ARGV[i]; else close(ARGV[i]) }
            function flush() {
                if (fn != "") print fn US m["owner"] US m["held"] US m["fixes"] US m["reworked"] US m["crew"] US proof US res
            }
            FNR == 1 { flush(); fn = FILENAME; split("", m); fence = 0; inc = 0; proof = 0; cap = 0; res = ""; gotres = 0 }
            {
                raw = $0; low = tolower(raw)
                # Header fields, as sprintbias_meta_value reads them.
                if (low ~ /^[[:space:]]*\*\*(owner|held|fixes|reworked|crew)(\*\*[[:space:]]*:|:\*\*)/) {
                    k = low; sub(/^[[:space:]]*\*\*/, "", k); sub(/[*:].*$/, "", k)
                    if (!(k in m)) { v = raw; gsub(/\r/, "", v); sub(/^[^:]*:(\*\*)?[[:space:]]*/, "", v); m[k] = "=" v }
                }
                # The ## Outcome **Result**:, as sprintbias_outcome_field reads it.
                if (raw ~ /^## Outcome[[:space:]\r]*$/) cap = 1
                else {
                    if (cap && raw ~ /^## /) cap = 0
                    if (cap && !gotres && index(raw, "**Result**:") == 1) {
                        v = substr(raw, 12); gsub(/[[:space:]]/, "", v); res = tolower(v); gotres = 1
                    }
                }
                # The proof line, as sprintbias_has_proof reads it.
                if (sb_fence(raw, fence)) fence = !fence
                else if (!fence && !proof) {
                    if (raw ~ /^## Completed[[:space:]]*$/) inc = 1
                    else if (inc && sb_proof(raw)) proof = 1
                }
            }
            END { flush() }' 2>/dev/null)
    fi
    SPRINTBIAS_TASK_INDEXED=1
}

# _sprintbias_idx_has FILE -> 0 when the index holds FILE at its indexed path
# (sets _sb_id), so its cached fields may be read.
_sprintbias_idx_has() {
    [ -n "${SPRINTBIAS_TASK_INDEXED:-}" ] || return 1
    local b="${1##*/}"
    sprintbias_id "${b%%-*}" || return 1
    _sb_id="$_sb_tid"
    [[ "$_sb_id" =~ ^([1-9][0-9]{0,17}|0)$ ]] || return 1
    [ "${SPRINTBIAS_IDX_PATH[$_sb_id]:-}" = "$1" ] && [ -n "${SPRINTBIAS_IDX_PROOF[$_sb_id]:-}" ] && [ -f "$1" ]
}

# _sprintbias_locate ID -> 0 and sets _sb_loc to the task's path (index first, else one scan in
# SPRINTBIAS_STAGES order; 012 and 12 are one id), or 1 when no folder holds it. An id spelled two
# ways (012-x.md, 12-y.md) returns 1 with one stderr line naming both files and the repair. No subshell.
_sprintbias_locate() {
    local id p="" pass rc
    _sb_loc=""
    sprintbias_id "$1" || return 1
    id="$_sb_tid"
    if [ -n "${SPRINTBIAS_TASK_INDEXED:-}" ] && [[ "$id" =~ ^([1-9][0-9]{0,17}|0)$ ]] \
        && [ -z "${SPRINTBIAS_IDX_SPLIT[$id]:-}" ]; then
        p="${SPRINTBIAS_IDX_PATH[$id]:-}"
        if [ -n "$p" ] && [ -f "$p" ]; then _sb_loc="$p"; return 0; fi
    fi
    # An indexed file that vanished is mid-move: a second pass catches it
    # landing in a folder the first had already passed.
    for pass in 1 2; do
        rc=0; _sprintbias_locate_scan "$id" || rc=$?
        [ "$rc" = 0 ] && return 0
        if [ "$rc" = 2 ]; then
            printf 'Task id %s is on more than one file (%s): run ./sprint.sh validate --fix\n' "$id" "$_sb_loc" >&2
            _sb_loc=""; return 1
        fi
        [ -n "$p" ] || break
    done
    return 1
}

# _sprintbias_locate_scan ID -> 0 and sets _sb_loc to the first docs/tasks/<stage>/*ID-*.md whose prefix
# is ID, zeros or not (SPRINTBIAS_STAGES order; a same-spelled later copy reads as the first); 2 when
# the id is also spelled another way, with _sb_loc "first, other". One glob per stage, no subprocess.
_sprintbias_locate_scan() {
    local s f b raw="" first=""
    for s in "${SPRINTBIAS_STAGES[@]}"; do
        for f in "docs/tasks/$s/"*"$1"-*.md; do
            [ -f "$f" ] || continue
            b="${f##*/}"; b="${b%%-*}"
            [[ "$b" =~ ^0*$1$ ]] || continue
            if [ -z "$first" ]; then first="$f"; raw="$b"
            elif [ "$b" != "$raw" ]; then _sb_loc="$first, $f"; return 2; fi
        done
    done
    [ -n "$first" ] || return 1
    _sb_loc="$first"
}

# sprintbias_task_stage ID -> stage folder name (backlog|next|doing|review|done)
# or empty if no file matches. Scans every lifecycle folder.
sprintbias_task_stage() {
    _sprintbias_locate "$1" || return 1
    local s="${_sb_loc#docs/tasks/}"
    printf '%s' "${s%%/*}"
}

# sprintbias_task_path ID -> absolute-or-relative path to the task file, or empty.
sprintbias_task_path() {
    _sprintbias_locate "$1" || return 1
    printf '%s' "$_sb_loc"
}

# Timestamped log path: sprintbias_log_path gate 42-fix-thing.md
sprintbias_log_path() {
    local kind="$1" name="$2"
    printf 'docs/tmp/log-%s-%s-%s.json' "$kind" "${name%.md}" "$(date +%Y%m%d-%H%M%S)"
}

# ── Run journal ──────────────────────────────────────────────────────
# One JSONL per run (docs/tmp/run-<command>-<time>-<pid>.jsonl, or SPRINTBIAS_RUN_JOURNAL inside
# a work run, when it is in this project's docs/tmp/): "ts", "event", then string values. Its events (the manual points here):
: <<'EVENTS'
  `session_started`: command, step, task, provider, model, mode, pid, log; `session_ended` adds exit, seconds, result, summary; steps `resume` (rerun), `repair` (repair round), `continue` (a turn-limit continuation, part of its pass).
  `task_waiting`: task, reason (`files`, `deps`). `run_cost`: wall_s, ai_s, sessions, reruns, repairs, wait_files_s, wait_deps_s (fix_tasks on a plan run). `run`: pid, count, parallel, jobs, plan; `run_end`.
  `task_claimed`: task (a named run holds it in doing/ before launch). `task_started`, `post_land_started`, `skipped`: task (mode, reason; batch, the batch's ids joined by +, on each member of one shared session). `task_landed`: task, folder, proof. `test_runs`: task, targeted, whole, and each test script's path with its run count. `result_missing`: task, folder (a finished session gave no JSON result). `proof_waiting`: task, exit, seconds, wait (a session ended its turn while a tool command it started ran; the run waited for the command and resumes the session with its result, at most 3 times). `routed`: task, dest, outcome, reason/note (rc, decision).
  `crashed`: task, outcome, rc, reason/log. `follow_on`: task, parent, joined, reason. `plan_joined`: task, plan, reason. `plan_tests_failed`: task, failed, fixes (research) — a plan's test task went red. `stall_resumed`: task, age. `decision_filed`: task, decision, question.
  `step`: task, step (`proof`, `checks`, `breaker`, `files`, `new files`), result (`pass`, `findings`, `held`, `skipped`, `timed out`), seconds — one per landing step result line; a step that did not run, Files and New files write 0 seconds.
EVENTS
_SB_JOURNAL="${_SB_JOURNAL:-}"
_SB_JOURNAL_T="${_SB_JOURNAL_T:-$(date +%Y%m%d-%H%M%S 2>/dev/null || echo 0)}"

# _sprintbias_json_str VALUE -> sets _sb_js to VALUE escaped for a JSON
# string: backslash, quote, newline, tab and CR escaped; other control
# characters dropped.
_sprintbias_json_str() {
    local v="$1"
    v="${v//\\/\\\\}"; v="${v//\"/\\\"}"
    v="${v//$'\n'/\\n}"; v="${v//$'\t'/\\t}"; v="${v//$'\r'/\\r}"
    case "$v" in
        *[[:cntrl:]]*) v="$(printf '%s' "$v" | LC_ALL=C tr -d '\000-\037\177')" ;;
    esac
    _sb_js="$v"
}

# sprintbias_journal EVENT [KEY VALUE]... -> append one event to the run's
# journal. Always returns 0.
sprintbias_journal() {
    local event="$1" line cmd _sb_js _sb_now _sb_iso
    shift
    if [ -z "$_SB_JOURNAL" ]; then
        # A test the run starts in its own project (cd elsewhere) journals there, not in the run's cost.
        case "${SPRINTBIAS_RUN_JOURNAL:-}" in "$PWD"/docs/tmp/*|docs/tmp/*) _SB_JOURNAL="$SPRINTBIAS_RUN_JOURNAL" ;; esac
        if [ -z "$_SB_JOURNAL" ]; then
            cmd="${0##*/}"; cmd="${cmd%.sh}"
            case "$cmd" in ''|*[!A-Za-z0-9_-]*) cmd=command ;; esac
            { mkdir -p "$PWD/docs/tmp"; } 2>/dev/null || true
            _SB_JOURNAL="$PWD/docs/tmp/run-$cmd-$_SB_JOURNAL_T-$$.jsonl"
        fi
    fi
    [ "$_SB_JOURNAL" = "-" ] && return 0
    sprintbias_now; _sprintbias_iso_utc "$_sb_now"
    _sprintbias_json_str "$event"
    line="{\"ts\":\"$_sb_iso\",\"event\":\"$_sb_js\""
    while [ $# -ge 2 ]; do
        _sprintbias_json_str "$1"; line="$line,\"$_sb_js\""
        _sprintbias_json_str "$2"; line="$line:\"$_sb_js\""
        shift 2
    done
    { printf '%s}\n' "$line" >> "$_SB_JOURNAL"; } 2>/dev/null || true
    return 0
}

# _sprintbias_session MODE FN ARGS... -> run one AI session via _sprintbias_handoff_launch FN,
# journaled session_started/session_ended (SPRINTBIAS_SESSION_STEP/_TASK/_LOG name it).
# Returns FN's status.
_sprintbias_session() {
    local mode="$1" fn="$2" rc=0 pid model="" prev="" a t0 cmd
    shift 2
    for a in "$@"; do [ "$prev" = --model ] && model="$a"; prev="$a"; done
    if [ -n "$model" ]; then
        # The profile coerces and warns; this copy stays quiet.
        model="$(_SPRINTBIAS_MODEL_COERCE_WARNED=1 sprintbias_coerce_model "$model" 2>/dev/null)" || true
    fi
    [ -z "$model" ] && [ "${SPRINTBIAS_CLI:-}" = grok ] && model="grok-4.5"
    pid="$(exec sh -c 'echo $PPID' 2>/dev/null)" || pid="$$"
    cmd="${0##*/}"; cmd="${cmd%.sh}"
    set -- "$fn" "$@"
    local -a keys=(command "$cmd" step "${SPRINTBIAS_SESSION_STEP:-}" \
        task "${SPRINTBIAS_SESSION_TASK:-}" provider "${SPRINTBIAS_CLI:-}" \
        model "$model" mode "$mode" pid "$pid" log "${SPRINTBIAS_SESSION_LOG:-}")
    sprintbias_journal session_started "${keys[@]}"
    # A new session writes its log afresh: the saved read of the last one goes.
    [ -z "${SPRINTBIAS_SESSION_LOG:-}" ] || _sprintbias_read_forget "$SPRINTBIAS_SESSION_LOG"
    t0=$SECONDS
    # The run's journal stops at the session: a command the AI runs (a test
    # suite on a stub CLI, a nested chat or crew) journals on its own.
    local rj="${SPRINTBIAS_RUN_JOURNAL-}"
    unset SPRINTBIAS_RUN_JOURNAL
    # The CLI starts as a fresh session: the agent-session markers stay with
    # this shell (create-task.sh reads them) and come back after the launch.
    # The provider runs here, not in a subshell, so its globals reach the caller.
    local v; local -a held=()
    for v in "${SPRINTBIAS_AGENT_MARKERS[@]}" CLAUDE_CODE_ENTRYPOINT; do
        [ -n "${!v+x}" ] || continue
        held+=("$v=${!v}"); unset "$v"
    done
    _sprintbias_handoff_launch "$@" || rc=$?
    for v in ${held[@]+"${held[@]}"}; do export "$v"; done
    [ -z "$rj" ] || export SPRINTBIAS_RUN_JOURNAL="$rj"
    # The session's JSON result (verdict, summary), so the journal alone says
    # what each session found; the step still judges the verdict word.
    local res="" sum=""
    if [ "$rc" -eq 0 ] && [ -s "${SPRINTBIAS_SESSION_LOG:-}" ]; then
        # Read in this shell: the caller's own read of the log then reuses it.
        sprintbias_interpret_run "$SPRINTBIAS_SESSION_LOG" || true
        sprintbias_session_result
        res="$SPRINTBIAS_RESULT_VERDICT" sum="${SPRINTBIAS_RESULT_SUMMARY//$'\t'/ }"
    fi
    sprintbias_journal session_ended "${keys[@]}" exit "$rc" seconds "$((SECONDS - t0))" result "$res" summary "$sum"
    return "$rc"
}

# sprintbias_run_cost END JOURNAL... -> "ai_s sessions reruns repairs wait_files_s wait_deps_s"
# (whole seconds) from the run journals; an open session or wait counts to run_end, else END.
# Non-journal lines are skipped; missing files read as zero.
sprintbias_run_cost() {
    local end="$1" f
    shift
    local -a have=()
    for f in "$@"; do [ -f "$f" ] && have+=("$f"); done
    [ ${#have[@]} -gt 0 ] || { echo "0 0 0 0 0 0"; return 0; }
    set -- "${have[@]}"
    awk -v END_EPOCH="$end" '
        function epoch(ts,   y, m, d, doy) {
            if (ts !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z$/) return -1
            y = substr(ts, 1, 4) + 0; m = substr(ts, 6, 2) + 0; d = substr(ts, 9, 2) + 0
            if (m <= 2) { y--; m += 12 }
            doy = int((153 * (m - 3) + 2) / 5) + d - 1
            return (365 * y + int(y / 4) - int(y / 100) + int(y / 400) + doy - 719468) * 86400 \
                + substr(ts, 12, 2) * 3600 + substr(ts, 15, 2) * 60 + substr(ts, 18, 2)
        }
        function val(line, key,   p) {
            p = "\"" key "\":\"[^\"]*\""
            if (!match(line, p)) return ""
            return substr(line, RSTART + length(key) + 4, RLENGTH - length(key) - 5)
        }
        function span(a, b) { return (a < 0 || b < a) ? 0 : b - a }
        function flush(   k, e) {
            e = (runend >= 0) ? runend : END_EPOCH + 0
            for (k in open) if (open[k] > 0) for (; open[k] > 0; open[k]--) ai += span(ots[k, open[k]], e)
            for (k in wts) { if (wwhy[k] == "files") wf += span(wts[k], e); else wd += span(wts[k], e) }
            delete open; delete ots; delete wts; delete wwhy; runend = -1
        }
        BEGIN { runend = -1 }
        FNR == 1 && NR > 1 { flush() }
        !/^\{"ts":"[^"]*","event":"[^"]*".*\}$/ { next }
        {
            ev = val($0, "event"); t = epoch(val($0, "ts"))
            if (ev == "session_started") {
                st = val($0, "step")
                if (st != "continue") sessions++
                if (st == "resume") reruns++
                else if (st == "repair") repairs++
                k = val($0, "pid") "|" st "|" val($0, "task")
                open[k]++; ots[k, open[k]] = t
            } else if (ev == "session_ended") {
                k = val($0, "pid") "|" val($0, "step") "|" val($0, "task")
                if (open[k] > 0) open[k]--
                s = val($0, "seconds"); if (s ~ /^[0-9]+$/) ai += s
            } else if (ev == "task_waiting") {
                k = val($0, "task")
                if (!(k in wts)) { wts[k] = t; wwhy[k] = val($0, "reason") }
            } else if (ev == "task_started") {
                k = val($0, "task")
                if (k in wts) {
                    if (wwhy[k] == "files") wf += span(wts[k], t); else wd += span(wts[k], t)
                    delete wts[k]; delete wwhy[k]
                }
            } else if (ev == "run_end") runend = t
        }
        END { flush(); printf "%d %d %d %d %d %d\n", ai, sessions, reruns, repairs, wf, wd }
    ' "$@" 2>/dev/null | tail -n 1
}

# sprintbias_cost_time SECONDS -> "Xh Ym", "Ym" under an hour, "Zs" under a
# minute, "0m" for none.
sprintbias_cost_time() {
    local _sb_ct
    _sprintbias_ct "${1:-0}"
    printf '%s' "$_sb_ct"
}

# _sprintbias_ct SECONDS -> sets _sb_ct to what sprintbias_cost_time prints, with no subshell.
_sprintbias_ct() {
    local s="${1:-0}"
    case "$s" in ''|*[!0-9]*) s=0 ;; esac
    if [ "$s" -eq 0 ]; then _sb_ct='0m'
    elif [ "$s" -lt 60 ]; then printf -v _sb_ct '%ds' "$s"
    elif [ "$s" -lt 3600 ]; then printf -v _sb_ct '%dm' $((s / 60))
    else printf -v _sb_ct '%dh %dm' $((s / 3600)) $((s % 3600 / 60)); fi
}

# sprintbias_cost_line WALL AI SESSIONS RERUNS REPAIRS WAIT_FILES WAIT_DEPS [FIX] -> the cost
# line's body ("1h 17m wall · 26m AI in 9 sessions · …"); the waiting split prints only when
# used, "· N fix tasks" only with FIX (a plan run).
sprintbias_cost_line() {
    local wall="$1" ai="$2" n="$3" re="$4" rp="$5" wf="$6" wd="$7" fix="${8:-}" w _sb_ct t1 t2
    w=$((wf + wd))
    # Split on whole minutes so the parts add up to the total a person reads.
    [ "$w" -lt 60 ] || { wf=$((wf / 60 * 60)); wd=$((w / 60 * 60 - wf)); }
    local sn=s sr=s sp=s
    [ "$n" = 1 ] && sn=""; [ "$re" = 1 ] && sr=""; [ "$rp" = 1 ] && sp=""
    _sprintbias_ct "$wall"; t1="$_sb_ct"; _sprintbias_ct "$ai"; t2="$_sb_ct"; _sprintbias_ct "$w"
    printf '%s wall · %s AI in %s session%s · %s rerun%s · %s repair round%s · %s waiting' \
        "$t1" "$t2" "$n" "$sn" "$re" "$sr" "$rp" "$sp" "$_sb_ct"
    if [ "$w" -ne 0 ]; then
        _sprintbias_ct "$wf"; t1="$_sb_ct"; _sprintbias_ct "$wd"
        printf ' (%s shared files, %s dependencies)' "$t1" "$_sb_ct"
    fi
    [ -z "$fix" ] || { [ "$fix" = 1 ] && printf ' · 1 fix task' || printf ' · %s fix tasks' "$fix"; }
    printf '\n'
}

# sprintbias_plan_fix_count PLAN -> how many tasks in plan PLAN, in any folder (done/ too),
# carry a **Fixes**: #M field (the rule plan check uses).
sprintbias_plan_fix_count() {
    local plan="$1" f
    local -a files=()
    for f in docs/tasks/*/[0-9]*.md; do [ -f "$f" ] && files+=("$f"); done
    [ ${#files[@]} -gt 0 ] || { echo 0; return 0; }
    printf '%s\0' "${files[@]}" | LC_ALL=C xargs -0 awk -v plan="$plan" '
        function tally() { if (p == plan && x) n++; p = ""; x = 0 }
        FNR == 1 && NR > 1 { tally() }
        /^\*\*Plan\*\*:/ && p == "" { v = $0; sub(/^\*\*Plan\*\*:[ \t]*#?/, "", v); sub(/[^0-9].*/, "", v); p = (v == "" ? "-" : v) }
        /^\*\*Fixes\*\*:/ && /#[0-9]/ { x = 1 }
        END { tally(); print n + 0 }
    ' 2>/dev/null | awk '{ s += $1 } END { print s + 0 }'
}

# sprintbias_cost_report WALL PLAN JOURNAL... -> the end of a work run: sums the journals,
# writes one run_cost event and prints "▸ Cost: …"; PLAN (empty: a queue run) adds its fix tasks.
sprintbias_cost_report() {
    local wall="$1" plan="$2" ai n re rp wf wd fix=""
    shift 2
    read -r ai n re rp wf wd <<< "$(sprintbias_run_cost "$(date +%s)" "$@")"
    [ -z "$plan" ] || fix="$(sprintbias_plan_fix_count "$plan")"
    local -a extra=()
    [ -z "$fix" ] || extra=(fix_tasks "$fix")
    sprintbias_journal run_cost wall_s "$wall" ai_s "$ai" sessions "$n" reruns "$re" \
        repairs "$rp" wait_files_s "$wf" wait_deps_s "$wd" ${extra[@]+"${extra[@]}"}
    echo "▸ Cost: $(sprintbias_cost_line "$wall" "$ai" "$n" "$re" "$rp" "$wf" "$wd" "$fix")"
}

# sprintbias_cost_last -> "YYYY-MM-DD · <cost line body>" from the newest
# run_cost event in docs/tmp/run-*.jsonl; prints nothing when none holds one.
sprintbias_cost_last() {
    local line v k
    line="$(grep -h '^{"ts":"[^"]*","event":"run_cost"' docs/tmp/run-*.jsonl 2>/dev/null | sort | tail -n 1)" || line=""
    [ -n "$line" ] || return 0
    local -a f=()
    for k in wall_s ai_s sessions reruns repairs wait_files_s wait_deps_s; do
        v="$(printf '%s' "$line" | sed -n "s/.*\"$k\":\"\([0-9]*\)\".*/\1/p")"
        f+=("${v:-0}")
    done
    # A plan run's fix-task count; a queue run has none.
    f+=("$(printf '%s' "$line" | sed -n 's/.*"fix_tasks":"\([0-9]*\)".*/\1/p')")
    printf '%s · %s\n' "$(printf '%s' "$line" | cut -c8-17)" "$(sprintbias_cost_line "${f[@]}")"
}

# sprintbias_run_live NAME [OWN_PID] -> 0 when the work run that last started or claimed doing/
# task NAME is still going (its journal has no run_end and its pid is a live work.sh). No
# journal, or the last start or claim by OWN_PID, reads as not held.
sprintbias_run_live() {
    local name="$1" own="${2:-}" last j pid cmd
    last="$(grep -HF -e "\"event\":\"task_started\",\"task\":\"$name\"" \
        -e "\"event\":\"task_claimed\",\"task\":\"$name\"" \
        docs/tmp/run-work-*.jsonl 2>/dev/null \
        | sed -n 's/^\(.*\.jsonl\):{"ts":"\([^"]*\)".*/\2 \1/p' | sort | tail -1)" || last=""
    [ -n "$last" ] || return 1
    j="${last#* }"
    grep -q '"event":"run_end"' "$j" 2>/dev/null && return 1
    pid="$(grep -m1 '"event":"run"' "$j" 2>/dev/null \
        | sed -n 's/.*"pid":"\([0-9][0-9]*\)".*/\1/p')" || pid=""
    [ -n "$pid" ] || return 1
    [ "$pid" = "$own" ] && return 1
    kill -0 "$pid" 2>/dev/null || return 1
    cmd="$(ps -o command= -p "$pid" 2>/dev/null || true)"
    case "$cmd" in ''|*work.sh*) return 0 ;; esac
    return 1
}

# sprintbias_run_holder -> 0 and prints "PID KIND START [SCOPE]" when docs/tmp/run.lock names a
# live work or ship run in this checkout (not this shell); 1 when free or stale.
sprintbias_run_holder() {
    local pid k started scope cmd
    [ -f docs/tmp/run.lock ] && read -r pid k started scope < docs/tmp/run.lock || return 1
    [ -n "${pid:-}" ] && [ "$pid" != "$$" ] && kill -0 "$pid" 2>/dev/null || return 1
    cmd="$(ps -o command= -p "$pid" 2>/dev/null || true)"
    # ship's old script name still holds; any other ship.sh reads stale.
    case "$cmd" in
        *work.sh*|*/sprintbias/scripts/pipeline.sh*|*/sprintbias/scripts/ship.sh*|*/sprintbias/scripts/promot[e].sh*)
            printf '%s %s %s%s\n' "$pid" "$k" "$started" "${scope:+ $scope}"; return 0 ;;
    esac
    return 1
}

# sprintbias_run_lock KIND [SCOPE] -> take docs/tmp/run.lock ("PID KIND START [SCOPE]"), export SPRINTBIAS_RUN_LOCK
# and keep the machine awake until this pid exits (detached caffeinate leading its own group, which sweeps
# pass over; unless KEEP_AWAKE=off); a live holder stops this run.
sprintbias_run_lock() {
    local kind="$1" scope="${2:-}" lock="docs/tmp/run.lock" pid k started rest
    if [ -n "${SPRINTBIAS_RUN_LOCK:-}" ] && kill -0 "$SPRINTBIAS_RUN_LOCK" 2>/dev/null; then
        return 0
    fi
    mkdir -p docs/tmp 2>/dev/null || return 0
    if read -r pid k started rest <<< "$(sprintbias_run_holder)" && [ -n "${pid:-}" ]; then
        echo "✗ A $k${rest:+ $rest} run (pid $pid, started $started) is live in this checkout." >&2
        echo "  Let it finish (or stop it: kill $pid), or run in a separate clone." >&2
        exit 1
    fi
    printf '%s %s %s%s\n' "$$" "$kind" "$(date +%H:%M:%S)" "${scope:+ $scope}" > "$lock" 2>/dev/null || true
    export SPRINTBIAS_RUN_LOCK="$$"
    [ "${SPRINTBIAS_KEEP_AWAKE:-$(sprintbias_cfg KEEP_AWAKE)}" = off ] || ! command -v caffeinate >/dev/null 2>&1 || (set -m; caffeinate -i -s -w "$$" </dev/null >/dev/null 2>&1 &)
}

# ── Test slots ───────────────────────────────────────────────────────
# SPRINTBIAS_SLOT keeps tests' data apart: one pid lock per slot in a per-user 0700 folder, so runs
# on one machine never share a slot; #961 ## Completed holds the calls (hard-linked locks, .reap).

# _sprintbias_slot_dir -> 0 with _sb_slot_dir set to this user's writable lock folder; else 1 and
# one ⚠ line a shell: slots then count per run, as before machine-wide locks.
_sprintbias_slot_dir() {
    _sb_slot_dir="${SPRINTBIAS_SLOT_DIR:-${TMPDIR:-/tmp}/sprintbias-slots-$(id -u 2>/dev/null || echo 0)}"
    _sb_slot_dir="${_sb_slot_dir%/}"
    { mkdir -p -m 700 "$_sb_slot_dir" && [ -O "$_sb_slot_dir" ] && [ -w "$_sb_slot_dir" ]; } 2>/dev/null && return 0
    [ -n "${_sb_slot_warned:-}" ] || echo "⚠ Test slot folder $_sb_slot_dir is not writable: slots count per run, so another run on this machine may share one (set SPRINTBIAS_SLOT_DIR)." >&2
    _sb_slot_warned=1
    return 1
}

# _sprintbias_slot_take NAME -> 0 when this shell took slot NAME's lock (free, or its holder's pid
# is dead); 1 when a live process holds it, this shell included (another of its jobs).
_sprintbias_slot_take() {
    local f="$_sb_slot_dir/$1" pid r lock n k
    for n in 1 2 3 4; do
        printf '%s\n' "$$" > "$f.new.$$" 2>/dev/null || return 1
        if ln "$f.new.$$" "$f" 2>/dev/null; then rm -f "$f.new.$$"; return 0; fi
        pid=""; { read -r pid < "$f"; } 2>/dev/null || true
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then rm -f "$f.new.$$"; return 1; fi
        # Dead holder D: only NAME.reap.D's holder removes NAME, on reading D again; a dead reaper
        # R's lock stays (NAME.reap.D.R is next), since clearing one lets two reapers each remove
        # a fresh claim. A lock gone or empty stays; after four passes the claimer moves on.
        lock="$f.reap.$pid"
        for k in 1 2 3 4; do
            [ -n "$pid" ] || break
            if ln "$f.new.$$" "$lock" 2>/dev/null; then
                r=""; { read -r r < "$f"; } 2>/dev/null || true
                [ "$r" = "$pid" ] && ! kill -0 "$r" 2>/dev/null && rm -f "$f"
                rm -f "$lock"; break
            fi
            r=""; { read -r r < "$lock"; } 2>/dev/null || true
            [ -n "$r" ] && ! kill -0 "$r" 2>/dev/null || break
            lock="$lock.$r"
        done
        rm -f "$f.new.$$"
    done
    return 1
}

# sprintbias_slot_claim default|job -> _sb_slot ("" = default), held until release or exit. default
# (sequential run, ship): the default slot if free, else the lowest free number, exported; it keeps a
# live claimer's inherited slot. job (each parallel job): the lowest free number; the job exports it.
sprintbias_slot_claim() {
    local mode="$1" s pid=""
    _sb_slot=""
    if [ "$mode" = default ] && [ -n "${SPRINTBIAS_SLOT_PID:-}" ] && kill -0 "$SPRINTBIAS_SLOT_PID" 2>/dev/null; then
        if _sprintbias_slot_dir; then { read -r pid < "$_sb_slot_dir/${SPRINTBIAS_SLOT:-default}"; } 2>/dev/null || true
        else pid="$SPRINTBIAS_SLOT_PID"; fi
        [ "$pid" = "$SPRINTBIAS_SLOT_PID" ] && { _sb_slot="${SPRINTBIAS_SLOT:-}"; return 0; }
    fi
    if _sprintbias_slot_dir; then
        if [ "$mode" = default ] && _sprintbias_slot_take default; then :
        else
            for ((s=1; s<=100; s++)); do _sprintbias_slot_take "$s" && { _sb_slot="$s"; break; }; done
        fi
    fi
    # Per-run numbering: no folder, or (never seen) 100 live slots.
    if [ -z "$_sb_slot" ] && [ "$mode" = job ]; then
        for ((s=1; ; s++)); do
            case " ${_sb_slots_mine:-} " in *" $s "*) ;; *) _sb_slot="$s"; break ;; esac
        done
    fi
    _sb_slots_mine="${_sb_slots_mine:-} ${_sb_slot:-default}"
    [ "$mode" = default ] && sprintbias_slot_env "$_sb_slot"
    return 0
}

# sprintbias_slot_env SLOT -> export SLOT as SPRINTBIAS_SLOT (unset when empty) with this run's
# pid as SPRINTBIAS_SLOT_PID, for the shell that runs on it and its children.
sprintbias_slot_env() {
    if [ -n "$1" ]; then export SPRINTBIAS_SLOT="$1"; else unset SPRINTBIAS_SLOT; fi
    export SPRINTBIAS_SLOT_PID="$$"
}

# sprintbias_slot_release [SLOT] -> free SLOT ("" = default) when this shell claimed it; with no
# argument, every slot it claimed (its EXIT trap). Call it from the claiming shell, not a subshell.
sprintbias_slot_release() {
    local s pid keep=""
    for s in ${_sb_slots_mine:-}; do
        if [ $# -eq 0 ] || [ "$s" = "${1:-default}" ]; then
            pid=""; { read -r pid < "${_sb_slot_dir:-/nonexistent}/$s"; } 2>/dev/null || true
            [ "$pid" = "$$" ] && rm -f "$_sb_slot_dir/$s"
        else
            keep="$keep $s"
        fi
    done
    _sb_slots_mine="$keep"
    return 0
}

# sprintbias_new_task TITLE -> create a backlog task via create-task.sh and print its path;
# returns 1 (create-task output on stderr) when no file comes back.
sprintbias_new_task() {
    local out path
    out=$(bash "$_SPRINTBIAS_LIB_DIR/scripts/create-task.sh" "$1" 2>&1) || true
    path=$(printf '%s\n' "$out" | grep -oE 'docs/tasks/backlog/[^ ]+\.md' | tail -1 || true)
    if [ -n "$path" ] && [ -f "$path" ]; then
        printf '%s\n' "$path"
        return 0
    fi
    printf '%s\n' "$out" >&2
    return 1
}

# task_id "12-fix-auth.md" (or a full path) -> "12"
task_id() {
    local b="${1##*/}"
    printf '%s' "${b%%-*}"
}

# sprintbias_id WORD -> 0 and sets _sb_tid to the task id WORD names, or 1 (empty
# _sb_tid) for a non-number. Leading zeros strip as text, so 012 and 12 match and a
# long id stays itself; $((10#...)) would wrap it onto another task. All zeros is 0.
sprintbias_id() {
    _sb_tid="${1:-}"
    [[ "$_sb_tid" =~ ^[0-9]+$ ]] || { _sb_tid=""; return 1; }
    _sb_tid="${_sb_tid#"${_sb_tid%%[!0]*}"}"; _sb_tid="${_sb_tid:-0}"
}

# sprintbias_ids WORD... -> sets _sb_ids (an array) to the words in order, a repeat
# id (12 after 012) dropped; each keeps its spelling, so 012-x.md resolves. 1 at the
# first non-number, which _sb_tid_bad names.
sprintbias_ids() {
    local w seen=" "
    _sb_ids=(); _sb_tid_bad=""
    for w in "$@"; do
        sprintbias_id "$w" || { _sb_tid_bad="$w"; return 1; }
        case "$seen" in *" $_sb_tid "*) continue ;; esac
        seen="$seen$_sb_tid "; _sb_ids+=("$w")
    done
}

# sprintbias_ids_by_deps ID... -> sets _sb_ids to the ids in Depends on order: each turn takes
# the first id given whose prerequisites named in the list have gone; a cycle keeps the
# order given. ship and work read an id list this one way.
sprintbias_ids_by_deps() {
    local id id_n f kind dep rest pick wait
    local -a left next
    left=("$@"); _sb_ids=()
    while [ ${#left[@]} -gt 0 ]; do
        rest=" "
        for id in "${left[@]}"; do sprintbias_id "$id" && rest="$rest$_sb_tid "; done
        pick=""
        for id in "${left[@]}"; do
            f="$(sprintbias_task_path "$id" 2>/dev/null || true)"; wait=0
            sprintbias_id "$id" || true; id_n="$_sb_tid"
            if [ -n "$f" ]; then
                while read -r kind dep; do
                    [ "$kind" = id ] && sprintbias_id "$dep" && [ "$_sb_tid" != "$id_n" ] || continue
                    case "$rest" in *" $_sb_tid "*) wait=1 ;; esac
                done <<EOT
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$f" "Depends on")")
EOT
            fi
            [ "$wait" -eq 0 ] && { pick="$id"; break; }
        done
        [ -n "$pick" ] || pick="${left[0]}"
        _sb_ids+=("$pick"); next=()
        for id in "${left[@]}"; do [ "$id" = "$pick" ] || next+=("$id"); done
        left=(${next[@]+"${next[@]}"})
    done
}

# task_title FILE -> first "# " heading, without "# " or a "Task N: " prefix.
# Guards grep so a heading-less file yields empty (not a pipefail non-zero
# that would trip set -e in `x=$(task_title f)`).
task_title() {
    # Read in the shell: every listing and run step asks for it.
    # Globs, not =~: a regex fails on a title with invalid UTF-8 and keeps the prefix.
    local line rest
    [ -f "$1" ] && [ -r "$1" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in '# '*) ;; *) continue ;; esac
        line="${line//$'\r'/}"; line="${line#\#}"; line="${line#"${line%%[! ]*}"}"
        rest="${line#Task }"
        if [ "$rest" != "$line" ]; then
            rest="${rest#"${rest%%[!0-9]*}"}"
            case "$rest" in :*) rest="${rest#:}"; line="${rest#"${rest%%[! ]*}"}" ;; esac
        fi
        printf '%s\n' "$line"
        return 0
    done < "$1"
    return 0
}

# sprintbias_plan_title FILE -> the plan's heading without "# " or "Plan N: ",
# CR stripped. Shared by every plan listing.
sprintbias_plan_title() {
    task_title "$1" | sed 's/^Plan [0-9]*: *//'
}

# sprintbias_is_task_name NAME -> exit 0 when NAME (a basename) has the task
# file shape <id>-<slug>.md. README.md, notes.md or a bare 3.md in a task
# folder is not a task and never counts as work.
sprintbias_is_task_name() {
    [[ "$1" =~ ^[0-9]+-.+\.md$ ]]
}

# sprintbias_is_folder_doc NAME -> 0 when basename NAME is a folder doc, not a work item:
# README.md, INDEX.md (any case), TEMPLATE / .TEMPLATE files. Folder walks skip these.
sprintbias_is_folder_doc() {
    case "$1" in
        [Rr][Ee][Aa][Dd][Mm][Ee].md|[Ii][Nn][Dd][Ee][Xx].md|TEMPLATE*|.TEMPLATE*) return 0 ;;
    esac
    return 1
}

# sprintbias_count_tasks DIR -> how many task files (<id>-<slug>.md) sit
# directly in DIR; 0 for a missing folder.
sprintbias_count_tasks() {
    local f n=0
    for f in "$1"/*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" && n=$((n + 1))
    done
    printf '%s\n' "$n"
}

# sprintbias_task_summary FILE -> one history sentence: ## Completed's **Summary**: line, else
# the first sentence of its opening prose, else empty.
sprintbias_task_summary() {
    # The **Summary**: line is taken whole (wrapped lines joined); only the
    # prose fallback is cut to its first sentence. CRLF files read the same.
    awk '
      { sub(/\r$/, "") }
      /^## / { if (on) exit; if ($0 ~ /^## Completed[ \t]*$/) on = 1; next }
      !on { next }
      insum {
        if ($0 ~ /^[ \t]*$/ || /^#/ || /^\*\*[^*]+\*\*:/ || /^[ \t]*([-*+]|[0-9]+\.)[ \t]/) exit
        sub(/^[ \t]+/, ""); summ = summ " " $0; next
      }
      /^\*\*Summary\*\*:/ { sub(/^\*\*Summary\*\*:[ \t]*/, ""); summ = $0; found = 1; insum = 1; next }
      stop { next }
      /^###/ || /^[ \t]*([-*+]|[0-9]+\.)[ \t]/ { stop = 1; next }
      /^[ \t]*$/ { if (prose != "") stop = 1; next }
      /^\*\*[^*]+\*\*:/ || /^<!--/ { next }
      { prose = prose (prose == "" ? "" : " ") $0 }
      END { if (found) print "S" summ; else print "P" prose }' "$1" \
      | sed -E 's/^([SP])[[:space:]]+/\1/; /^P/s/([.!?])[[:space:]].*$/\1/; s/[[:space:]]+$//; s/^[SP]//'
}

# sprintbias_review_verdict FILE -> READY | COMPLETE | BLOCKED | "": the line-anchored bold
# stamp in the LAST ## Questions section only (DONE reads COMPLETE).
sprintbias_review_verdict() {
    # Read in the shell: the gate and every work step ask for it.
    local v="" line inq=0 hre='^## Questions[[:space:]]*$' \
        sre='^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[[:space:]]*$'
    if [ -f "$1" ] && [ -r "$1" ]; then
        while IFS= read -r line || [ -n "$line" ]; do
            if [[ "$line" =~ $hre ]]; then v=""; inq=1
            elif [ "$inq" = 1 ] && [ -z "$v" ] && [[ "$line" =~ $sre ]]; then v="${BASH_REMATCH[1]}"; fi
        done < "$1"
    fi
    [ "$v" = "DONE" ] && v="COMPLETE"
    printf '%s' "$v"
}

# sprintbias_open_questions FILE -> one line per open question from ### Questions for the
# developer and a Notes "Open questions:" label; resolved/answered/decided/none items drop.
# Empty output = every question answered.
sprintbias_open_questions() {
    # One awk reads FILE twice: the developer section, then the Notes label; the
    # filters and the cleanup run in the same pass. kw() is grep's \b after a word.
    [ -r "$1" ] || return 0
    awk '
        function kw(s, words) { return s ~ ("(" words ")([^a-z0-9_]|$)") }
        FNR == 1 { pass++; cap = 0 }
        pass == 1 && /^### Questions for the developer[[:space:]]*$/ { cap = 1; next }
        pass == 1 && cap && /^(## |### )/ { cap = 0 }
        pass == 2 && /^[#>*[:space:]]*[Oo]pen [Qq]uestions?[[:space:]:*]*$/ { cap = 1; next }
        pass == 2 && cap && (/^[[:space:]]*$/ || /^(## |### )/) { cap = 0 }
        !cap || !/^([-*]|[0-9]+\.)[[:space:]]/ { next }
        { l = tolower($0) }
        kw(l, "^([-*]|[0-9]+\\.)[[:space:]]+\\**(resolved|answered|decided|settled|none)") { next }
        kw(l, "(—|–|-)[[:space:]]*\\**(resolved|answered|decided|settled)") { next }
        l ~ /\((resolved|answered|decided|settled)\)/ { next }
        { sub(/^([-*]|[0-9]+\.)[[:space:]]*/, ""); gsub(/\*\*/, ""); gsub(/[[:space:]]+/, " "); print }
    ' "$1" "$1" 2>/dev/null || true
}

# sprintbias_has_open_questions FILE -> exit 0 when a question still needs an
# answer. Open questions keep the task out of work and out of next/ until each
# answer is written as body instruction and the question is deleted.
sprintbias_has_open_questions() {
    local qs
    qs="$(sprintbias_open_questions "$1")"
    [ -n "$qs" ]
}

# ── Task done-when sections ──────────────────────────────────────────
# '## Done when (automated)' (older: '## Success criteria') and '## Signoff (human)'; every
# reader goes through these helpers.
SPRINTBIAS_DONE_WHEN_HEADING="Done when (automated)"
SPRINTBIAS_DONE_WHEN_LEGACY_HEADING="Success criteria"

# sprintbias_done_when_heading FILE -> the heading (no '## ') holding FILE's automated
# done-when; with neither heading, prints the new one and returns 1.
sprintbias_done_when_heading() {
    local f="$1"
    if grep -qE '^## Done when \(automated\)[[:space:]]*$' "$f" 2>/dev/null; then
        printf '%s' "$SPRINTBIAS_DONE_WHEN_HEADING"
    elif grep -qE '^## Success criteria[[:space:]]*$' "$f" 2>/dev/null; then
        printf '%s' "$SPRINTBIAS_DONE_WHEN_LEGACY_HEADING"
    else
        printf '%s' "$SPRINTBIAS_DONE_WHEN_HEADING"
        return 1
    fi
}

# sprintbias_done_when FILE -> body of the task's automated done-when section
# (stdout), HTML comments such as the template's sb:hint scaffold removed.
# Empty when the task has neither heading.
sprintbias_done_when() {
    local f="$1" h
    h="$(sprintbias_done_when_heading "$f")" || return 0
    awk -v h="## $h" '
        !cap {
            line = $0; sub(/[[:space:]]+$/, "", line)
            if (line == h) cap = 1
            next
        }
        /^## / { exit }
        incom { if (index($0, "-->")) incom = 0; next }
        {
            gsub(/<!--.*-->/, "")
            if (index($0, "<!--")) { sub(/<!--.*/, ""); incom = 1 }
            print
        }
    ' "$f" 2>/dev/null
}

# _sprintbias_meta_cached FILE FIELD -> 0 when the task index answers FIELD
# for FILE (Owner, Held, Fixes, Reworked, Crew), setting _sb_meta (the value)
# and _sb_meta_found (1 when the field is present). 1 = read the file.
_sprintbias_meta_cached() {
    _sprintbias_idx_has "$1" || return 1
    case "$2" in
        Owner)    _sb_meta="${SPRINTBIAS_IDX_OWNER[$_sb_id]:-}" ;;
        Held)     _sb_meta="${SPRINTBIAS_IDX_HELD[$_sb_id]:-}" ;;
        Fixes)    _sb_meta="${SPRINTBIAS_IDX_FIXES[$_sb_id]:-}" ;;
        Reworked) _sb_meta="${SPRINTBIAS_IDX_REWORKED[$_sb_id]:-}" ;;
        Crew)     _sb_meta="${SPRINTBIAS_IDX_CREW[$_sb_id]:-}" ;;
        *)        return 1 ;;
    esac
    _sb_meta_found=0
    case "$_sb_meta" in =*) _sb_meta_found=1; _sb_meta="${_sb_meta#=}" ;; esac
    return 0
}

# sprintbias_meta_value FILE FIELD -> the value of '**FIELD**:' or '**FIELD:**', empty if absent;
# guarded so a missing field never trips set -e in a command substitution.
sprintbias_meta_value() {
    local _sb_meta _sb_meta_found
    sprintbias_meta_get "$1" "$2"
    [ "$_sb_meta_found" = 1 ] && printf '%s\n' "$_sb_meta"
    return 0
}

# sprintbias_meta_get FILE FIELD -> sets _sb_meta to what sprintbias_meta_value prints (no
# newline) and _sb_meta_found to 1 when the field is present, 0 when not; with no
# subshell, so a hot caller reads a field without a fork. Returns 0.
sprintbias_meta_get() {
    local file="$1" field="$2"
    _sprintbias_meta_cached "$file" "$field" && return 0
    _sb_meta="" _sb_meta_found=0
    # Read in the shell, no subprocess: callers ask for many fields across many
    # files, and each grep/tr/sed spawn costs more than the read.
    [ -f "$file" ] && [ -r "$file" ] || return 0
    local re="^[[:space:]]*\*\*${field}(\*\*[[:space:]]*:|:\*\*)" line nc=0
    shopt -q nocasematch && nc=1
    shopt -s nocasematch
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" =~ $re ]]; then
            [ "$nc" = 1 ] || shopt -u nocasematch
            line="${line//$'\r'/}"; line="${line#*:}"; line="${line#\*\*}"
            _sb_meta="${line#"${line%%[![:space:]]*}"}" _sb_meta_found=1
            return 0
        fi
    done < "$file"
    [ "$nc" = 1 ] || shopt -u nocasematch
    return 0
}

# sprintbias_plan_followups PLAN_ID -> open task ids stamped **From plan**: PLAN_ID and bound
# to no other plan, one per line, lowest first.
sprintbias_plan_followups() {
    local pid="$1" stage f id from plan
    for stage in "${SPRINTBIAS_OPEN_STAGES[@]}"; do
        for f in "docs/tasks/$stage"/*.md; do
            [ -f "$f" ] || continue
            sprintbias_is_task_name "${f##*/}" || continue
            from=$(sprintbias_meta_value "$f" "From plan"); from="${from//[[:space:]#]/}"
            [ "$from" = "$pid" ] || continue
            plan=$(sprintbias_meta_value "$f" "Plan"); plan="${plan//[[:space:]#]/}"
            case "$plan" in ""|none|None|"$pid") ;; *) continue ;; esac
            sprintbias_is_plan_human_test "$f" && continue   # a deferred human test is no follow-up
            sprintbias_is_plan_test_task "$f" && continue    # nor is the plan's own test task
            id=$(basename "$f" | grep -oE '^[0-9]+' || true)
            [ -n "$id" ] && printf '%s\n' "$id"
        done
    done | sort -n
}

# sprintbias_id_list VALUE -> sets _sb_list_ids to an id list's ids as " 5 6 12 " (commas, spaces, #, CR;
# N-M expanded; zeros stripped by sprintbias_id) and the array _sb_list_bad to tokens that are no id, a
# reversed range among them; empty, none, n/a or - names none. No subprocess: validate reads many.
sprintbias_id_list() {
    local raw="$1" tok lo hi n toks=() ids=() IFS=$' \t\n'
    _sb_list_ids=" "; _sb_list_bad=()
    raw="${raw//,/ }"; raw="${raw//$'\r'/ }"; raw="${raw//$'\n'/ }"
    raw="${raw#"${raw%%[![:space:]]*}"}"
    [[ "$raw" == [Nn][Oo][Nn][Ee]* ]] && return 0
    [[ "$raw" == [Nn]/[Aa]* ]] && return 0
    [[ "$raw" == -* ]] && return 0
    read -ra toks <<< "$raw"
    for tok in "${toks[@]+"${toks[@]}"}"; do
        tok="${tok#\#}"
        [ -n "$tok" ] || continue
        if [[ "$tok" =~ ^([0-9]+)-([0-9]+)$ ]]; then
            hi="${BASH_REMATCH[2]}"
            sprintbias_id "${BASH_REMATCH[1]}"; lo="$_sb_tid"
            sprintbias_id "$hi"; hi="$_sb_tid"
            # An end past 18 digits would wrap the count; it names no task.
            if [ ${#hi} -gt 18 ] || [ "$lo" -gt "$hi" ]; then _sb_list_bad+=("$tok"); continue; fi
            for ((n = lo; n <= hi; n++)); do ids+=("$n"); done
        elif sprintbias_id "$tok"; then
            ids+=("$_sb_tid")
        else
            _sb_list_bad+=("$tok")
        fi
    done
    [ ${#ids[@]} -eq 0 ] || _sb_list_ids=" ${ids[*]} "
    return 0
}

# sprintbias_iter_id_list VALUE -> sprintbias_id_list as lines: "id <N>" per id in order,
# then "bad <tok>" per token that is no id; empty, none, n/a or - prints nothing.
sprintbias_iter_id_list() {
    local id tok
    sprintbias_id_list "$1"
    for id in $_sb_list_ids; do printf 'id %s\n' "$id"; done
    for tok in "${_sb_list_bad[@]+"${_sb_list_bad[@]}"}"; do printf 'bad %s\n' "$tok"; done
    return 0
}

# sprintbias_has_proof FILE -> 0 when a '**Proof**: YYYY-MM-DD · <commands> · pass…' line sits
# after column-0 ## Completed, outside fences (match: SPRINTBIAS_AWK_PROOF).
sprintbias_has_proof() {
    local file="$1"
    [ -f "$file" ] || return 1
    if _sprintbias_idx_has "$file"; then
        [ "${SPRINTBIAS_IDX_PROOF[$_sb_id]:-0}" = 1 ]
        return
    fi
    # LC_ALL=C: a non-UTF-8 byte would make a UTF-8 awk abort on tolower.
    LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE$SPRINTBIAS_AWK_PROOF"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## Completed[[:space:]]*$/ { inc = 1; next }
        inc && sb_proof($0) { found = 1; exit }
        END { exit found ? 0 : 1 }
    ' "$file"
}

# sprintbias_completed_ticked FILE -> 0 when FILE has ## Completed and its Done when has at
# least one checkbox item, every one ticked (no items gives no evidence the write-up is whole).
sprintbias_completed_ticked() {
    local _sb_body=""
    # A builtin read first: most callers ask of a task with no ## Completed yet.
    [ -f "$1" ] && { IFS= read -rd '' _sb_body < "$1" || true; }
    [[ $'\n'"$_sb_body" == *$'\n## Completed'* ]] || return 1
    sprintbias_done_when "$1" | awk '
        /^[[:space:]]*[-*] \[ \]/ { open++ }
        /^[[:space:]]*[-*] \[[xX]\]/ { done++ }
        END { exit !(done > 0 && open == 0) }'
}

# sprintbias_proven_complete FILE -> 0 when FILE's work is finished and proven: ## Completed,
# every Done when ticked, a passing Proof line, and no decision ## Outcome waiting on the person.
# One rule for work's doing/ landing, proof's hint and plan check.
sprintbias_proven_complete() {
    sprintbias_completed_ticked "$1" || return 1
    case "$(sprintbias_outcome_result "$1")" in decision|blocked) return 1 ;; esac
    sprintbias_has_proof "$1"
}

# sprintbias_tidy_task FILE [--check] -> merge a second ## Completed into the first and move a
# stray ## section out of it, printing '  Repaired: <what> (<FILE>)'; --check writes nothing.
# Idempotent; a file with nothing to repair is never rewritten.
sprintbias_tidy_task() {
    local file="$1" mode="${2:-fix}" tmp out what
    [ -f "$file" ] || return 0
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-tidy.XXXXXX") || return 0
    out="$(SB_OUT="$tmp" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        { L[++n] = $0; T[n] = ""; t = "" }
        cmt { if (index($0, "-->")) cmt = 0; next }
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^<!--/ { if (!index(substr($0, 5), "-->")) cmt = 1; next }
        /^## Completed[ \t\r]*$/ { t = "comp" }
        t == "" && /^## Completed[ \t]+[^ \t\r]/ { t = "compl" }   # "## Completed (round 2)"
        t == "" && /^## / { t = "h2" }
        t == "" && (tolower($0) ~ /^(- )?\*\*proof(\*\*:|:\*\*)/ || /^\*\*Summary\*\*:/ || \
            /^### (Files changed|Decided|Edges found|Assumptions|Doc follow-ups|Rules checked)[ \t\r]*$/) { t = "mark" }
        { T[n] = t }
        function add(i, j,    k) {   # lines i..j onto the Completed body
            if (i > j) return
            if (nb && B[nb] !~ /^[ \t\r]*$/ && L[i] !~ /^[ \t\r]*$/) B[++nb] = ""
            for (k = i; k <= j; k++) B[++nb] = L[k]
        }
        function keep(i, j,    k) {  # lines i..j after Completed
            if (i > j) return
            for (k = i; k <= j; k++) R[++nr] = L[k]
        }
        END {
            for (c = 1; c <= n && T[c] != "comp"; c++) ;
            if (c > n) exit
            # Sections after the first ## Completed: [S[k], E[k]].
            for (i = c + 1; i <= n; i++) if (T[i] == "comp" || T[i] == "compl" || T[i] == "h2") { S[++ns] = i }
            e = n; for (k = ns; k >= 1; k--) { E[k] = e; e = S[k] - 1 }
            cend = ns ? S[1] - 1 : n
            add(c + 1, cend)
            last = 0
            for (k = 1; k <= ns; k++) {
                if (T[S[k]] == "comp") { add(S[k] + 1, E[k]); last = k; dup++; continue }
                if (T[S[k]] == "compl") {   # its label stays, as a ### line
                    h = L[S[k]]; sub(/[ \t\r]+$/, "", h); lab[++nl] = h
                    L[S[k]] = "#" L[S[k]]; add(S[k], E[k]); last = k; continue
                }
                for (m = S[k] + 1; m <= E[k] && T[m] != "mark"; m++) ;
                keep(S[k], m - 1); add(m, E[k])
                if (m <= E[k]) last = k
            }
            if (!last) exit
            if (dup) print "merged a second ## Completed into the first"
            for (k = 1; k <= nl; k++) print "merged " lab[k] " into the first ## Completed"
            for (k = 1; k <= last; k++) if (T[S[k]] == "h2") {
                h = L[S[k]]; sub(/[ \t\r]+$/, "", h); print "moved " h " after ## Completed"
            }
            o = ENVIRON["SB_OUT"]
            for (i = 1; i <= c; i++) print L[i] > o
            for (i = 1; i <= nb; i++) print B[i] > o
            if (nr && nb && B[nb] !~ /^[ \t\r]*$/) print "" > o
            for (i = 1; i <= nr; i++) print R[i] > o
            close(o)
        }
    ' "$file")" || { rm -f "$tmp"; return 0; }
    if [ -n "$out" ] && [ "$mode" = fix ] && [ -s "$tmp" ]; then
        cat "$tmp" > "$file"
        while IFS= read -r what; do printf '  Repaired: %s (%s)\n' "$what" "$file"; done <<< "$out"
    elif [ -n "$out" ]; then
        printf '%s\n' "$out"
    fi
    rm -f "$tmp"
    return 0
}

# The hold reason for a review/ prerequisite with no proof line. One spelling
# so every hold line (work, ship) reads the same.
# shellcheck disable=SC2034
SPRINTBIAS_UNPROVEN_LABEL="in review, unproven"

# sprintbias_dep_landed ID -> 0 when prerequisite ID is met: done/, or review/ with proof;
# 1 otherwise, and for no file (callers apply their own missing-id policy). The one met-rule;
# a looping **Held**: chain reads as not landed.
sprintbias_dep_landed() {
    local path fix fixes seen="${2:-} "
    case " $seen" in *" $1 "*) return 1 ;; esac
    _sprintbias_locate "$1" || return 1
    path="$_sb_loc"
    case "$path" in docs/tasks/done/*) return 0 ;; esac
    # Person work (a person-only task or a human test) never holds the build:
    # dependents build on the assumption it happens at plan close. Only a
    # **Safety hold** (sprintbias_is_safety_hold) holds them.
    if sprintbias_is_human_task "$path"; then
        sprintbias_is_safety_hold "$path" && return 1
        return 0
    fi
    case "$path" in
        docs/tasks/review/*)
            sprintbias_has_proof "$path" || return 1
            # A rejected original (**Held**: fix #N) releases nothing until
            # every fix it names has landed. Under BREAK=plan a plan member's
            # `fail → #N` rules lines hold its own sign-off, never a dependent.
            _sprintbias_held_ids "$path" dep; fixes="$_sb_held"
            for fix in $fixes; do
                sprintbias_dep_landed "$fix" "$seen$1" || return 1
            done
            return 0 ;;
        *)                   return 1 ;;
    esac
}

# _sprintbias_held_ids FILE -> sets _sb_held to the '#N' ids on FILE's
# **Held**: line, space-separated, in order. No subshell when indexed.
_sprintbias_held_ids() {
    local v re='#([0-9]+)'
    _sb_held=""
    if _sprintbias_meta_cached "$1" Held; then v="$_sb_meta"
    else v="$(sprintbias_meta_value "$1" Held)"; fi
    while [[ "$v" =~ $re ]]; do
        _sb_held="$_sb_held${BASH_REMATCH[1]} "
        v="${v#*"${BASH_REMATCH[0]}"}"
    done
    # A rules fail (`fail → #N` under ### Rules checked) holds like a fix.
    local body=""
    [ -f "$1" ] && IFS= read -r -d '' body < "$1" || true
    if [[ "$body" == *[Rr]ules\ [Cc]hecked* ]]; then
        local r verdict ev id
        while IFS=$'\t' read -r r verdict ev; do
            [ "$verdict" = fail ] || continue
            for id in $ev; do
                id="${id#\#}"
                case " $_sb_held" in *" $id "*) ;; *) _sb_held="$_sb_held$id " ;; esac
            done
        done < <(sprintbias_rules_checked "$1")
    fi
}

# sprintbias_add_test_log FILE LINE -> append LINE under FILE's '## Test log', creating it
# before ## Completed (else at the end) when missing; fenced headings are text.
sprintbias_add_test_log() {
    local file="$1" line="$2" tmp
    [ -f "$file" ] || return 1
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-testlog.XXXXXX") || return 1
    # A ## Test log anywhere (also below ## Completed) takes the line, so
    # the file never gains a second one. LC_ALL=C: log text need not be UTF-8.
    local have=0
    LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        sb_fence($0, fence) { fence = !fence; next }
        !fence && /^## Test log[[:space:]]*$/ { found = 1; exit }
        END { exit !found }' "$file" && have=1
    SB_LINE="$line" LC_ALL=C awk -v have="$have" "$SPRINTBIAS_AWK_FENCE"'
        BEGIN { l = ENVIRON["SB_LINE"] }
        function flush() { if (pend != "") { printf "%s", pend; pend = "" } }
        sb_fence($0, fence) { fence = !fence; flush(); print; next }
        fence { print; next }
        /^## Test log[[:space:]]*$/ && !done { intl = 1; print; next }
        intl && /^## / { print l; print ""; flush(); intl = 0; done = 1; print; next }
        intl && /^[[:space:]]*$/ { pend = pend $0 "\n"; next }
        intl { flush(); print; next }
        !have && !done && /^## Completed[[:space:]]*$/ {
            print "## Test log"; print ""; print l; print ""; done = 1
        }
        { print }
        END {
            if (intl) { print l; done = 1 }
            else if (!done) { print ""; print "## Test log"; print ""; print l }
        }
    ' "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$tmp"
}

# ── Unmet dependencies ─────────────────────────────────────────────

# sprintbias_unmet_deps FILE -> the **Depends on** ids not yet met (sprintbias_dep_landed),
# space-separated; empty = clear to run. An id with no file reads as done; bad tokens are
# left to validate-tasks.sh.
sprintbias_unmet_deps() {
    local file="$1" raw id unmet="" _sb_meta _sb_meta_found _sb_list_ids _sb_list_bad
    sprintbias_meta_get "$file" "Depends on"; raw="$_sb_meta"
    [ -z "$raw" ] && return 0
    sprintbias_id_list "$raw"
    for id in $_sb_list_ids; do
        # Missing → archived-complete; otherwise the shared landed rule decides.
        if [ -n "$(sprintbias_task_stage "$id")" ] && ! sprintbias_dep_landed "$id"; then
            unmet="$unmet $id"
        fi
    done
    [ -n "$unmet" ] && printf '%s' "$unmet" | tr ' ' '\n' \
        | grep -E '^[0-9]+$' | sort -un | tr '\n' ' ' | sed 's/[[:space:]]*$//'
    return 0
}

# sprintbias_plan_test_waits TT_FILE [PLAN_FILE] -> the plan's other members not yet landed, in list
# order, space-separated; empty = clear. A member with no task file still waits (open plans archive none).
sprintbias_plan_test_waits() {
    local plan="${2:-}" tid id out="" _sb_meta _sb_meta_found _sb_members _sb_title _sb_tid
    if [ -z "$plan" ]; then
        sprintbias_meta_get "$1" "From plan"
        plan="$(sprintbias_find_plan "${_sb_meta//[^0-9]/}")" || return 0
    fi
    sprintbias_id "$(task_id "$1")" || true; tid="$_sb_tid"
    _sprintbias_plan_read "$plan"
    for id in $_sb_members; do
        [ "$id" = "$tid" ] || sprintbias_dep_landed "$id" || out="${out:+$out }$id"
    done
    printf '%s' "$out"
}

# sprintbias_deps_not_sprint_ready FILE -> the **Depends on** ids still in backlog/, so the
# task may not enter next/; person work never keeps a dependent out.
sprintbias_deps_not_sprint_ready() {
    local file="$1" raw id class out=""
    raw=$(sprintbias_meta_value "$file" "Depends on")
    [ -z "$raw" ] && return 0
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        id="$tok"
        # missing → done (archived-complete); folded is never open work.
        _sprintbias_locate "$id" && sprintbias_is_person_task "$_sb_loc" && continue
        class=$(sprintbias_classify_dep "$id" done)
        case "$class" in
            backlog) out="$out $id" ;;
        esac
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    [ -n "$out" ] && printf '%s' "$out" | tr ' ' '\n' \
        | grep -E '^[0-9]+$' | sort -un | tr '\n' ' ' | sed 's/[[:space:]]*$//'
    return 0
}

# ── Dependency-graph helpers ─────────────────────────────────────────
# Stage of a dep, who depends on a task, and edge rewrites on a fold; reverse edges read
# **Dependents**, then legacy **Blocks**.

# Open lifecycle stages — the folders that still hold incomplete work. review/
# and done/ are complete. One source of truth so scripts stop copying the list.
# shellcheck disable=SC2034
SPRINTBIAS_OPEN_STAGES=(backlog next doing)

# sprintbias_reverse_edge_field FILE -> the reverse-edge field FILE uses: Dependents, or its only Blocks.
sprintbias_reverse_edge_field() {
    if [ -z "$(sprintbias_meta_value "$1" Dependents)" ] && [ -n "$(sprintbias_meta_value "$1" Blocks)" ]; then
        echo Blocks
    else
        echo Dependents
    fi
}

# sprintbias_reverse_edge_value FILE -> the **Dependents** value, else legacy **Blocks**, else
# empty. The one reader of the reverse edge.
sprintbias_reverse_edge_value() {
    local v
    v=$(sprintbias_meta_value "$1" "Dependents")
    [ -n "$v" ] && { printf '%s' "$v"; return 0; }
    sprintbias_meta_value "$1" "Blocks"
}

# sprintbias_fold_target FILE -> the id FILE was folded into (`<!-- folded into #B … -->` or
# **Folded into**: B), or empty.
sprintbias_fold_target() {
    local file="$1" v
    [ -f "$file" ] || return 0
    v=$(sprintbias_meta_value "$file" "Folded into")
    if [ -z "$v" ]; then
        v=$( { grep -m1 -oE '<!-- *folded into #?[0-9]+' "$file" 2>/dev/null || true; } \
                | grep -oE '[0-9]+' | head -1 )
    fi
    v="${v#\#}"
    printf '%s' "$v"
}

# sprintbias_classify_dep ID [MISSING_AS] -> one token: review|done|doing|next|backlog, folded
# (any stage with a fold marker), or MISSING_AS (default `missing`) when no file resolves.
sprintbias_classify_dep() {
    local id="$1" missing_as="${2:-missing}"
    local stage path
    stage=$(sprintbias_task_stage "$id") || stage=""
    if [ -z "$stage" ]; then
        printf '%s' "$missing_as"
        return 0
    fi
    path=$(sprintbias_task_path "$id") || path=""
    if [ -n "$path" ] && [ -n "$(sprintbias_fold_target "$path")" ]; then
        printf 'folded'
        return 0
    fi
    printf '%s' "$stage"
    return 0
}

# sprintbias_dependents_of [--forward] ID -> ids that depend on ID, one per line, sorted, de-duped:
# every **Depends on** naming ID plus ID's own **Dependents**/**Blocks** (--forward: first only).
sprintbias_dependents_of() {
    local forward=0
    [ "${1:-}" = "--forward" ] && { forward=1; shift; }
    local id="$1" stage f raw kind tok out="" self files=() key=""
    sprintbias_id "$id" && key="$_sb_tid"
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
        for f in docs/tasks/"$stage"/*.md; do
            [ -e "$f" ] && sprintbias_is_task_name "${f##*/}" && files+=("$f")
        done
    done
    if [ ${#files[@]} -gt 0 ] && [[ "$id" =~ ^[0-9]+$ ]]; then
        while IFS= read -r f; do
            [ -n "$f" ] || continue
            raw=$(sprintbias_meta_value "$f" "Depends on")
            [ -z "$raw" ] && continue
            while read -r kind tok; do
                [ "$kind" = "id" ] || continue
                sprintbias_id "$tok" && [ "$_sb_tid" = "$key" ] && out="$out $(task_id "$f")"
            done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
        done < <(grep -liE "depends on.*((^|[^0-9])0*${id}([^0-9]|\$)|[0-9]-[0-9])" "${files[@]}" 2>/dev/null)
    fi
    self=""
    [ "$forward" -eq 1 ] || self=$(sprintbias_task_path "$id") || self=""
    if [ -n "$self" ]; then
        raw=$(sprintbias_reverse_edge_value "$self")
        while read -r kind tok; do
            [ "$kind" = "id" ] && out="$out $tok"
        done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    fi
    [ -n "$out" ] && printf '%s' "$out" | tr ' ' '\n' \
        | grep -E '^[0-9]+$' | sort -un
    return 0
}

# _sprintbias_rewrite_field FILE FIELD FROM TO -> rewrite FROM to TO in FILE's **FIELD** id list
# (de-duped, ranges expanded); prints 0 and returns 0 when it changed the file, else 1.
_sprintbias_rewrite_field() {
    local file="$1" field="$2" from="$3" to="$4"
    local raw kind tok seen=" " ids="" changed=0 new
    raw=$(sprintbias_meta_value "$file" "$field")
    [ -z "$raw" ] && return 1
    case " $(sprintbias_iter_id_list "$raw" | awk '$1=="id"{print $2}' | tr '\n' ' ') " in
        *" $from "*) : ;;
        *) return 1 ;;
    esac
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        if [ "$tok" = "$from" ]; then tok="$to"; changed=1; fi
        case "$seen" in *" $tok "*) continue ;; esac
        seen="$seen$tok "
        ids="$ids, $tok"
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    [ "$changed" = 1 ] || return 1
    new="${ids#, }"
    [ -z "$new" ] && new="none"
    # [^CR]* keeps a CRLF line's ending.
    local cr=$'\r'
    sed_inplace "s|^\([[:space:]]*\)\*\*${field}\*\*[[:space:]]*:[^${cr}]*|\1**${field}**: ${new}|" "$file"
    return 0
}

# sprintbias_rewrite_dep_id FROM TO -> fold FROM into TO in every task's Depends on / Dependents
# / Blocks line, and mark FROM's file `<!-- folded into #TO DATE -->` (SPRINTBIAS_TODAY or date).
# Prints one line per rewritten file.
sprintbias_rewrite_dep_id() {
    local from="$1" to="$2" stage f changed fromfile existing today
    [ -n "$from" ] && [ -n "$to" ] || {
        printf 'usage: sprintbias_rewrite_dep_id FROM TO\n' >&2; return 2; }
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
        for f in docs/tasks/"$stage"/*.md; do
            [ -e "$f" ] || continue
            sprintbias_is_task_name "${f##*/}" || continue
            changed=0
            _sprintbias_rewrite_field "$f" "Depends on" "$from" "$to" && changed=1
            _sprintbias_rewrite_field "$f" "Dependents" "$from" "$to" && changed=1
            _sprintbias_rewrite_field "$f" "Blocks" "$from" "$to" && changed=1
            [ "$changed" = 1 ] && printf '%s\n' "$f"
        done
    done
    fromfile=$(sprintbias_task_path "$from") || fromfile=""
    if [ -n "$fromfile" ]; then
        existing=$(sprintbias_fold_target "$fromfile")
        if [ "$existing" != "$to" ]; then
            today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
            printf '\n<!-- folded into #%s %s -->\n' "$to" "$today" >> "$fromfile"
        fi
    fi
    return 0
}

# _sprintbias_write_field FILE FIELD VALUE -> set **FIELD** in place, else insert it after
# **Depends on**, else under the "# " title line; returns 1 when the file has none of them.
# Each line keeps the file's CRLF or LF ending.
_sprintbias_write_field() {
    local file="$1" field="$2" value="$3" tmp cr=$'\r' dep=1 ev
    if grep -qiE "^[[:space:]]*\*\*${field}\*\*[[:space:]]*:" "$file" 2>/dev/null; then
        # The value is text: \, & and the | delimiter stay as written (a test command).
        ev=$(printf '%s' "$value" | sed 's/[\\&|]/\\&/g')
        sed_inplace "s|^\([[:space:]]*\)\*\*${field}\*\*[[:space:]]*:[^${cr}]*|\1**${field}**: ${ev}|" "$file"
        return 0
    fi
    grep -qiE '^[[:space:]]*\*\*Depends on\*\*[[:space:]]*:' "$file" 2>/dev/null || dep=0
    [ "$dep" = 1 ] || head -n1 "$file" 2>/dev/null | grep -q '^# ' || return 1
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-field.XXXXXX") || return 1
    SB_V="$value" awk -v f="$field" -v dep="$dep" '
        BEGIN { v = ENVIRON["SB_V"] }
        NR == 1 { eol = ($0 ~ /\r$/) ? "\r" : "" }
        { print }
        !dep && NR == 1 { print eol; print "**" f "**: " v eol }
        dep == 1 && /^[[:space:]]*\*\*Depends on\*\*[[:space:]]*:/ {
            match($0, /^[[:space:]]*/); print substr($0, 1, RLENGTH) "**" f "**: " v eol; dep = 2
        }
    ' "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$tmp"
    return 0
}

# sprintbias_ensure_reciprocal DEP DEPENDENT -> list DEPENDENT in DEP's **Dependents** (or its
# only **Blocks**) and print DEP's path when changed; no-op when DEP has no file or lists it.
sprintbias_ensure_reciprocal() {
    local dep="$1" dependent="$2" depfile field raw kind tok new seen=" "
    depfile=$(sprintbias_task_path "$dep") || depfile=""
    [ -n "$depfile" ] || return 0
    field=$(sprintbias_reverse_edge_field "$depfile")
    raw=$(sprintbias_reverse_edge_value "$depfile")
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        [ "$tok" = "$dependent" ] && return 0
        case "$seen" in *" $tok "*) continue ;; esac
        seen="$seen$tok "
        new="${new:+$new, }$tok"
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    new="${new:+$new, }$dependent"
    _sprintbias_write_field "$depfile" "$field" "$new" && printf '%s\n' "$depfile"
    return 0
}

# ── Declared files: the one path reader ──────────────────────────────
# PARALLEL_SHARED_FILES (append-only files such as a changelog) never hold tasks apart;
# sprintbias_shared_files_init sets SPRINTBIAS_SHARED_FILES once, in the parent shell.
sprintbias_shared_files_init() {
    [ -n "${SPRINTBIAS_SHARED_SET:-}" ] && return 0
    SPRINTBIAS_SHARED_FILES="$(sprintbias_cfg PARALLEL_SHARED_FILES)"
    case "$SPRINTBIAS_SHARED_FILES" in "") SPRINTBIAS_SHARED_FILES="CHANGELOG.md" ;; none) SPRINTBIAS_SHARED_FILES="" ;; esac
    SPRINTBIAS_SHARED_SET=1
}

# sprintbias_declared_files FILE [all|uses] -> the paths on the task's **Touching:** line (or the list under
# it; with uses, its **Uses:** line), one per line, normalized: a task file reads "task file #N", task folders and
# state files drop. With all, also References and Files changed (task files kept), each tagged "T|R|F<TAB>path".
sprintbias_declared_files() {
    local f="$1" mode="${2:-}" root="$PWD" fre
    [ -f "$f" ] || return 0
    sprintbias_shared_files_init
    [ "$root" = "/" ] && root=""
    fre='^[[:space:]]*([-*+][[:space:]]+)?([*][*]Touching(:[*][*]|[*][*][[:space:]]*:)|Touching:)'
    # Uses is read in its bold form only: a plain "Uses:" is prose (a ## Notes bullet sits above ## Grounding).
    [ "$mode" = uses ] && fre='^[[:space:]]*([-*+][[:space:]]+)?[*][*]Uses(:[*][*]|[*][*][[:space:]]*:)'
    awk -v root="$root" -v mode="$mode" -v shared=" ${SPRINTBIAS_SHARED_FILES:-} " \
        -v fre="$fre" "$SPRINTBIAS_AWK_FENCE"'
    function add(p,    lp) {
      if (index(p, "://")) return
      if (p ~ /^([A-Za-z]\.)+[A-Za-z]?\.$/) return            # e.g. i.e. U.S.
      sub(/#.*/, "", p)
      while (p ~ /[.:]$/) p = substr(p, 1, length(p) - 1)
      sub(/:[0-9]+(-[0-9]+)?(:[0-9]+)?$/, "", p)              # :12  :3-40  :12:5
      if (root != "" && index(p, root "/") == 1) p = substr(p, length(root) + 2)
      gsub(/\/\/+/, "/", p)
      while (sub(/\/\.\//, "/", p)) ;
      while (substr(p, 1, 2) == "./") p = substr(p, 3)
      if (p == "" || p == "/" || p == ".") return
      if (p ~ /[$`\\*?|&=!<>^%~]/) return
      if (index(p, "/")) {
        if (p !~ /[.]/ && p ~ /^[^\/]+\/[^\/]+$/) {            # one slash, no dot
          lp = tolower(p)
          if (lp ~ /^[a-z]\/[a-z]$/ || lp ~ /^[0-9]+\/[0-9]+$/) return
          if (lp ~ /^(and\/or|or\/and|read\/write|client\/server|input\/output|tcp\/ip|yes\/no|on\/off|either\/or|true\/false)$/) return
        }
      } else if (p ~ /^(e\.g|i\.e|Ph\.D|Node\.js|Next\.js|Nuxt\.js|Vue\.js|React\.js|Express\.js)$/) {
        return
      } else if (!(p ~ /^[^.][^\/]*\.[A-Za-z][A-Za-z]?[A-Za-z]?[A-Za-z]?[A-Za-z]?$/ ||
                   p ~ /^\.[A-Za-z0-9_][A-Za-z0-9_.-]*$/ ||
                   p ~ /^[A-Z][A-Za-z]*file$/ ||
                   p ~ /^(LICENSE|README|CODEOWNERS|NOTICE|COPYING|AUTHORS|VERSION)$/)) {
        return
      }
      if (p ~ /^docs\/tasks(\/[^\/.]+)?\/?$/ || p ~ /^docs\/sprintbias(\.state|\/DOC_STATE\.md)$/) return   # newtask locks
      if (mode != "all" && p ~ /^docs\/tasks\/.+\/[0-9]+-[^\/]*\.md$/) { sub(/^.*\/0*/, "", p); sub(/-.*/, "", p); p = "task file #" (p == "" ? 0 : p) }
      if (index(shared, " " p " ") || ((tag SUBSEP p) in seen)) return
      seen[tag SUBSEP p] = 1
      if (mode == "all") print tag "\t" p; else print p
    }
    # brace(W): W with its first {a,b} group expanded, recursively; NOUT caps it.
    function brace(w,    s, e, i, c, d, n, pre, inner, post, start) {
      if (NOUT >= 64) return
      s = index(w, "{")
      if (s == 0) { NOUT++; add(w); return }
      d = 0; e = 0; n = length(w)
      for (i = s; i <= n; i++) {
        c = substr(w, i, 1)
        if (c == "{") d++
        else if (c == "}" && --d == 0) { e = i; break }
      }
      if (e == 0) { NOUT++; add(w); return }
      pre = substr(w, 1, s - 1); inner = substr(w, s + 1, e - s - 1); post = substr(w, e + 1)
      d = 0; start = 1; n = length(inner)
      for (i = 1; i <= n + 1; i++) {
        c = (i <= n) ? substr(inner, i, 1) : ","
        if (c == "{") d++
        else if (c == "}") d--
        else if (c == "," && d == 0) { brace(pre substr(inner, start, i - start) post); start = i + 1 }
      }
    }
    function word(w) { if (w != "") { NOUT = 0; brace(w) } }
    function line(s,    m, t, i, c, d, w, n) {
      while (match(s, /\[[^\]]*\]\([^)]*\)/)) {                # [text](target) -> target
        m = substr(s, RSTART, RLENGTH); sub(/^\[[^\]]*\]\(/, "", m); sub(/\)$/, "", m)
        s = substr(s, 1, RSTART - 1) " " m " " substr(s, RSTART + RLENGTH)
      }
      gsub(/\([^)]*\)/, "", s)
      w = ""; d = 0; n = length(s)
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        if (c == "{") d++
        else if (c == "}" && d > 0) d--
        if (d > 0) { if (c != " " && c != "\t") w = w c; continue }
        if (c == " " || c == "\t" || index(",;`*\"\047()[]<>", c)) { word(w); w = ""; continue }
        w = w c
      }
      while (d-- > 0) w = w "}"
      word(w)
    }
    BEGIN { tag = "T" }
    { gsub(/\r/, "") }
    sb_fence($0, fence) { fence = !fence; next }
    fence { next }
    # An HTML comment (the template hints) is guidance, not a declaration.
    cmt { if (index($0, "-->")) cmt = 0; next }
    /^[[:space:]]*<!--/ { if (!index($0, "-->")) cmt = 1; next }
    list {
      if ($0 ~ /^[[:space:]]*$/ && !started) next
      if ($0 ~ /^[[:space:]]*[-*+][[:space:]]/) { started = 1; s = $0; sub(/^[[:space:]]*[-*+][[:space:]]+/, "", s); tag = "T"; line(s); next }
      if (mode != "all") exit
      list = 0
    }
    !touched && $0 ~ fre {
      s = $0; sub(/^[^:]*:(\*\*)?/, "", s)
      if (s ~ /^[[:space:]]*$/) { list = 1; touched = 1; next }
      tag = "T"; line(s)
      if (mode != "all") exit
      touched = 1; next
    }
    mode == "all" && /^#+[[:space:]]/ {
      sec = ""
      if ($0 ~ /^## References[[:space:]]*$/) sec = "R"
      else if ($0 ~ /^### Files changed[[:space:]]*$/) sec = "F"
      next
    }
    # A bold field line (**Proof**:, **Breaker**:) ends the section: its
    # paths are tests run, not files changed.
    mode == "all" && sec != "" && /^\*\*[A-Za-z][^*]*(\*\*[[:space:]]*:|:\*\*)/ { sec = ""; next }
    mode == "all" && sec != "" && $0 !~ /^[[:space:]]*$/ {
      s = $0; sub(/^[[:space:]]*([-*+][[:space:]]+)?/, "", s); tag = sec; line(s)
    }
  ' "$f" 2>/dev/null || true
  return 0
}

# sprintbias_paths_overlap A B -> 0 when two declared paths name the same file, one is a
# directory holding the other (migrations/ covers migrations/001.sql), or one is a partial
# path the other ends in or holds (work.sh names scripts/work.sh); ./ and // collapse first.
sprintbias_paths_overlap() {
  local a="$1" b="$2" s=/ d=/./
  # Variables, not escapes: bash 3.2 keeps a backslash in the replacement.
  while :; do case "$a" in *//*) a="${a//$s$s/$s}" ;; */./*) a="${a//$d/$s}" ;; ./*) a="${a#./}" ;; *) break ;; esac; done
  while :; do case "$b" in *//*) b="${b//$s$s/$s}" ;; */./*) b="${b//$d/$s}" ;; ./*) b="${b#./}" ;; *) break ;; esac; done
  a="${a%/}"; b="${b%/}"
  [ -n "$a" ] && [ -n "$b" ] || return 1
  [ "$a" = "$b" ] && return 0
  case "$b" in "$a"/*|*/"$a"|*/"$a"/*) return 0 ;; esac
  case "$a" in "$b"/*|*/"$b"|*/"$b"/*) return 0 ;; esac
  return 1
}

# sprintbias_files_overlap LIST_A LIST_B -> 0 when any path in one newline list overlaps
# any in the other; prints the first shared path.
sprintbias_files_overlap() {
  local a b
  [ -n "$1" ] && [ -n "$2" ] || return 1
  while IFS= read -r a; do
    [ -n "$a" ] || continue
    while IFS= read -r b; do
      [ -n "$b" ] || continue
      if sprintbias_paths_overlap "$a" "$b"; then printf '%s' "$a"; return 0; fi
    done <<EOF
$2
EOF
  done <<EOF
$1
EOF
  return 1
}

# sprintbias_task_overlap FILE OTHER -> 0 when the two tasks change the same file (task files by id), or one
# changes a file the other uses (its **Uses:** line or its own Tests scripts); prints
# "<shares|uses|changes> <path>" from FILE's side; MT and MU pass FILE's lines read once. The rule work and crew share.
sprintbias_task_overlap() {
  local mt="${3-$(sprintbias_declared_files "$1")}" mu="${4-$(sprintbias_declared_files "$1" uses)}" ct hit
  ! sprintbias_id "$(task_id "$1")" || mt="$mt"$'\n'"task file #$_sb_tid"
  ct="$(sprintbias_declared_files "$2"; ! sprintbias_id "$(task_id "$2")" || echo "task file #$_sb_tid")"
  if hit="$(sprintbias_files_overlap "$mt" "$ct")"; then printf 'shares %s' "$hit"; return 0; fi
  if hit="$(sprintbias_files_overlap "$mu" "$ct")" \
     || hit="$(sprintbias_tests_use "$1" "$ct")"; then printf 'uses %s' "$hit"; return 0; fi
  if hit="$(sprintbias_files_overlap "$mt" "$(sprintbias_declared_files "$2" uses)")" \
     || hit="$(sprintbias_tests_use "$2" "$mt")"; then printf 'changes %s' "$hit"; return 0; fi
  return 1
}

# sprintbias_doing_hold FILE [OWN_PID] [SKIP] -> 0 when a doing/ task (not FILE, not named in SKIP) held by a live work run
# other than OWN_PID or a live **Crew** member overlaps FILE (sprintbias_task_overlap); prints "<why> <id> <work|crew:name> <path>".
sprintbias_doing_hold() {
  local f hit crew holder mt mu
  mt="$(sprintbias_declared_files "$1")"; mu="$(sprintbias_declared_files "$1" uses)"
  for f in docs/tasks/doing/*.md; do
    [ -f "$f" ] && [ "${f##*/}" != "${1##*/}" ] || continue
    case " ${3:-} " in *" ${f##*/} "*) continue ;; esac
    hit="$(sprintbias_task_overlap "$1" "$f" "$mt" "$mu")" || continue
    if sprintbias_run_live "${f##*/}" "${2:-}"; then holder=work
    else
      crew="$(sprintbias_meta_value "$f" Crew | tr -d '[:space:]')"
      case "$crew" in ""|none) continue ;; esac
      sprintbias_crew_live "$crew" || continue
      holder="crew:$crew"
    fi
    printf '%s %s %s %s' "${hit%% *}" "$(task_id "$f")" "$holder" "${hit#* }"
    return 0
  done
  return 1
}

# sprintbias_hold_why WHY PATH BY -> the wait reason, e.g. "shares lib.sh with #9 (crew: dill)".
sprintbias_hold_why() {
  case "$1" in shares) printf 'shares %s with %s' "$2" "$3" ;; uses) printf 'uses %s, which %s changes' "$2" "$3" ;;
    *) printf 'changes %s, which %s uses' "$2" "$3" ;; esac
}

# sprintbias_tests_use FILE PATHS [ENTRIES] -> 0 when one of FILE's **Tests** scripts names a path in
# the newline list PATHS (a file by its name, a folder by its path; missing Tests paths skipped); prints
# it. ENTRIES: FILE's sprintbias_tests_entries, read once by a pair loop. Beside the AI's **Uses:** line.
sprintbias_tests_use() {
  local kind p _a c n entries="${3-}"
  [ -n "$2" ] || return 1
  [ $# -ge 3 ] || entries="$(sprintbias_tests_entries "$(sprintbias_task_tests "$1")")"
  [ -n "$entries" ] || return 1
  # A here-doc, not < <(…): bash 3.2 leaks one fd per process substitution, and
  # _rank_tasks calls this per task pair, so a long queue ran out of fds.
  while IFS=$'\t' read -r kind p _a; do
    [ "$kind" = check ] && [ -f "$p" ] || continue
    while IFS= read -r c; do
      n="${c%/}"; [ -n "$n" ] || continue
      if [ "$n" = "$c" ] && [ ! -d "$n" ]; then n="${n##*/}"; fi
      if grep -qwF -- "$n" "$p" 2>/dev/null; then printf '%s' "$c"; return 0; fi
    done <<EOF
$2
EOF
  done <<EOF
$entries
EOF
  return 1
}

# ── Plan shape: critical path, overlap, oversized members ────────────
# Kinds, split/sweep flags and size score are defined in help/plan.md (plan check); the
# thresholds are these constants.
SPRINTBIAS_SHAPE_KINDS_MAX=3
SPRINTBIAS_SHAPE_DONE_MAX=8
SPRINTBIAS_SHAPE_TOUCH_MAX=15
SPRINTBIAS_SHAPE_SWEEP_MIN=10

# _sprintbias_shape_rows "COUNTS" FILE... -> one US-split row per FILE: file kinds done touching
# score flag reason deps owner (COUNTS: each FILE's Touching path count). One awk.
_sprintbias_shape_rows() {
    local counts="$1"; shift
    [ "$#" -gt 0 ] || return 0
    LC_ALL=C awk -v counts="$counts" -v US=$'\037' \
        -v kmax="$SPRINTBIAS_SHAPE_KINDS_MAX" -v dmax="$SPRINTBIAS_SHAPE_DONE_MAX" \
        -v tmax="$SPRINTBIAS_SHAPE_TOUCH_MAX" -v smin="$SPRINTBIAS_SHAPE_SWEEP_MIN" \
        "$SPRINTBIAS_AWK_FENCE"'
    BEGIN { nc = split(counts, tcs, " ") }
    function norm(s) {
        s = tolower(s); gsub(/`[^`]*`/, " ", s); gsub(/[^a-z0-9]+/, " ", s)
        return " " s " "
    }
    function scan(raw, indone,    t, n, rest, num) {
        t = norm(raw)
        if (t ~ / (migrations?|migrates?|schemas?|columns?|tables?|backfills?) /) k["migration"] = 1
        if (t ~ / (rules?|permissions?|policy|policies|validation|sign in|signin|auth|behaviou?r) /) k["rule"] = 1
        if (t ~ / (screens?|pages?|forms?|buttons?|ui|views?) /) k["ui"] = 1
        if ((t ~ / (update|updates|updated|updating|rewrite|rewrites|rewritten|adjust|adjusts|adjusted|migrate|migrates) /) &&
            (t ~ / (suite|suites|tests|specs) /)) {
            k["suites"] = 1
            if (indone) {
                if (t ~ / (all|every) (the )?(existing )?(test )?(suite|suites|tests|specs) /) { sweep = 1; if (sweepn == "") sweepn = "all" }
                rest = t
                while (match(rest, / [0-9]+ (existing )?(test )?(suites|tests|specs) /)) {
                    num = substr(rest, RSTART + 1) + 0
                    if (num >= smin) { sweep = 1; if (sweepn == "" || (sweepn != "all" && num > sweepn + 0)) sweepn = num }
                    rest = substr(rest, RSTART + RLENGTH - 1)
                }
            }
        }
    }
    function deplist(v,    n, i, a, t, lo, hi, j) {
        gsub(/[,\r]/, " ", v); deps = ""
        if (tolower(v) ~ /^[[:space:]]*(none|n\/a|-)/) return
        n = split(v, a, /[[:space:]]+/)
        for (i = 1; i <= n; i++) {
            t = a[i]; sub(/^#/, "", t)
            if (t ~ /^[0-9]+-[0-9]+$/) {
                lo = substr(t, 1, index(t, "-") - 1) + 0; hi = substr(t, index(t, "-") + 1) + 0
                if (lo <= hi && hi - lo < 1000) for (j = lo; j <= hi; j++) deps = deps " " j
            } else if (t ~ /^[0-9]+$/) deps = deps " " (t + 0)
        }
    }
    function flush(    nk, kinds, words, reason, flag, score, tc) {
        if (fn == "") return
        tc = tcs[fi] + 0; nk = 0; kinds = ""; words = ""
        if ("migration" in k) { nk++; kinds = kinds ",migration"; words = words " + migration" }
        if ("rule" in k)      { nk++; kinds = kinds ",rule";      words = words " + rule change" }
        if ("ui" in k)        { nk++; kinds = kinds ",ui";        words = words " + UI" }
        if ("suites" in k)    { nk++; kinds = kinds ",suites"
            words = words (sweep ? " + suite sweep (" (sweepn == "all" ? "all suites" : sweepn " suites") ")" : " + suite update") }
        kinds = substr(kinds, 2); words = substr(words, 4)
        flag = ""; reason = ""
        if (nk >= kmax || done > dmax || tc > tmax) {
            flag = "split"
            if (nk >= kmax) reason = words
            if (done > dmax) reason = reason (reason == "" ? "" : "; ") done " Done when items"
            if (tc > tmax) reason = reason (reason == "" ? "" : "; ") tc " Touching paths"
        }
        if (sweep) {
            flag = flag (flag == "" ? "" : ",") "sweep"
            if (reason == "") reason = "suite sweep (" (sweepn == "all" ? "all suites" : sweepn " suites") ")"
        }
        score = done + tc + 3 * nk + (sweep ? 5 : 0)
        print fn US kinds US done US tc US score US flag US reason US substr(deps, 2) US owner
    }
    # An empty file has no FNR == 1: it still gets its (blank) row, so rows
    # stay one per FILE in order and COUNTS stays aligned.
    function blanks(upto) { while (fi + 1 < upto) { fi++; tc = tcs[fi] + 0; print ARGV[fi] US "" US 0 US tc US tc US "" US "" US "" US "" } }
    FNR == 1 { flush(); for (a = fi + 1; a < ARGC && ARGV[a] != FILENAME; a++) ; blanks(a)
               fn = FILENAME; fi++; split("", k); sweep = 0; sweepn = ""; done = 0
               fence = 0; sec = ""; deps = ""; gotdeps = 0; owner = ""; gotown = 0; title = 0 }
    { gsub(/\r/, "") }
    sb_fence($0, fence) { fence = !fence; next }
    fence { next }
    !gotdeps && tolower($0) ~ /^[[:space:]]*\*\*depends on(\*\*[[:space:]]*:|:\*\*)/ {
        v = $0; sub(/^[^:]*:(\*\*)?[[:space:]]*/, "", v); deplist(v); gotdeps = 1; next
    }
    !gotown && tolower($0) ~ /^[[:space:]]*\*\*owner(\*\*[[:space:]]*:|:\*\*)/ {
        v = tolower($0); sub(/^[^:]*:(\*\*)?[[:space:]]*/, "", v); gsub(/[`*]/, "", v)
        if (v ~ /^[[:space:]]*human/) owner = "human"; gotown = 1; next
    }
    !title && /^# / { title = 1; scan($0, 0); next }
    /^## / {
        sec = ""
        if ($0 ~ /^## Problem/) sec = "p"
        else if ($0 ~ /^## (Done when|Success criteria)/) sec = "d"
        next
    }
    sec == "p" { scan($0, 0); next }
    sec == "d" {
        if ($0 ~ /^[[:space:]]*[-*][[:space:]]*\[[ xX]\][[:space:]]*[^[:space:]]/) done++
        scan($0, 1)
    }
    END { flush(); blanks(ARGC) }
    ' "$@" 2>/dev/null || true
}

# sprintbias_plan_shape PLAN_FILE [flags] -> plan check's Shape block (Shape, Path, Cycle,
# Overlap, Flags lines; human tasks are no link in the path), or with flags only the oversized
# warnings. Advice only: changes no file, exits 0.
sprintbias_plan_shape() {
    local plan="$1" mode="${2:-}" id f st total=0 missing=0 counts="" paths="" p rows
    local files=() meta=""
    for id in $(sprintbias_plan_member_ids "$plan"); do
        total=$((total + 1))
        if ! _sprintbias_locate "$id"; then missing=$((missing + 1)); continue; fi
        f="$_sb_loc"; st="${f#docs/tasks/}"; st="${st%%/*}"
        p="$(sprintbias_declared_files "$f" all)"
        counts="$counts $(printf '%s\n' "$p" | grep -c '^T	' || true)"
        [ -n "$p" ] && paths="$paths$(printf '%s\n' "$p" | awk -v id="$id" -F'\t' '$1 != "R" {print "P\t" id "\t" $2}')"$'\n'
        files+=("$f"); meta="$meta$id $st"$'\n'
    done
    [ "$total" -gt 0 ] || return 0
    rows=""
    [ ${#files[@]} -gt 0 ] && rows="$(_sprintbias_shape_rows "$counts" "${files[@]}")"
    { printf '%s' "$meta" | awk '{print "M\t" $1 "\t" $2}'
      printf '%s\n' "$rows" | awk -F$'\037' 'NF {print "S\t" NR "\t" $2 "\t" $6 "\t" $7 "\t" $8 "\t" $9}'
      printf '%s' "$paths"
    } | awk -F'\t' -v mode="$mode" -v total="$total" -v missing="$missing" '
    $1 == "M" { n++; ids[n] = $2 + 0; stage[n] = $3; pos[$2 + 0] = n; next }
    $1 == "S" { r = $2; flag[r] = $4; reason[r] = $5; dep[r] = $6; own[r] = $7; next }
    $1 == "P" {
        i = pos[$2 + 0]; pth = $3; sub(/\/+$/, "", pth); if (pth == "") next
        if (!((pth SUBSEP i) in pm)) { pm[pth SUBSEP i] = 1; pl[pth] = pl[pth] " " i; pc[pth]++
            if (!(pth in pseen)) { pseen[pth] = 1; porder[++np] = pth } }
        next
    }
    END {
        # Graph over agent members: edges inside the plan only.
        for (i = 1; i <= n; i++) { inplan[i] = (own[i] != "human") }
        for (i = 1; i <= n; i++) {
            if (!inplan[i]) continue
            m = split(dep[i], d, " ")
            for (j = 1; j <= m; j++) {
                t = d[j] + 0
                if (!(t in pos)) continue
                x = pos[t]; if (!inplan[x] || ((x SUBSEP i) in edge)) continue
                edge[x SUBSEP i] = 1; nd[i]++; out[x] = out[x] " " i
                ins[i] = ins[i] " " x
            }
        }
        # Cycles: a member loops when its dependents lead back to it (a member
        # between two loops reaches neither itself, so it is no part of one).
        # Edges join agent members only, so the walk stays inside them.
        for (i = 1; i <= n; i++) if (inplan[i]) {
            split("", vis); qh = 1; qt = 0; m = split(out[i], d, " ")
            for (j = 1; j <= m; j++) if (!(d[j] in vis)) { vis[d[j]] = 1; q[++qt] = d[j] }
            while (qh <= qt && !(i in vis)) { x = q[qh++]; m = split(out[x], d, " ")
                for (j = 1; j <= m; j++) if (!(d[j] in vis)) { vis[d[j]] = 1; q[++qt] = d[j] } }
            if (i in vis) incyc[i] = 1
        }
        split("", q)
        cyc = ""; ncyc = 0; for (i = 1; i <= n; i++) if (incyc[i]) { ncyc++; cyc = cyc " #" ids[i] }
        # Longest-path layering over the rest (Kahn), cycle members dropped.
        qh = 1; qt = 0
        for (i = 1; i <= n; i++) if (inplan[i] && !incyc[i]) {
            m = split(ins[i], d, " "); c = 0
            for (j = 1; j <= m; j++) if (!incyc[d[j]]) c++
            indeg[i] = c; depth[i] = 1; par[i] = 0
            if (c == 0) q[++qt] = i
        }
        while (qh <= qt) {
            x = q[qh++]
            m = split(out[x], d, " ")
            for (j = 1; j <= m; j++) { y = d[j]; if (incyc[y]) continue
                if (depth[x] + 1 > depth[y] || (depth[x] + 1 == depth[y] && ids[x] < ids[par[y]])) { depth[y] = depth[x] + 1; par[y] = x }
                if (--indeg[y] == 0) q[++qt] = y }
        }
        best = 0; bi = 0
        for (k = 1; k <= qt; k++) { x = q[k]; lv[depth[x]]++
            if (depth[x] > best || (depth[x] == best && ids[x] < ids[bi])) { best = depth[x]; bi = x } }
        wide = 0; for (l in lv) if (lv[l] > wide) wide = lv[l]
        if (mode != "flags") {
            s = "  Shape:       " total " member" (total == 1 ? "" : "s") " · critical path " best " task" (best == 1 ? "" : "s") " · widest " wide " at once"
            if (missing > 0) s = s " · missing " missing
            print s
            if (best >= 2) { chain = ""; for (x = bi; x; x = par[x]) chain = "#" ids[x] (chain == "" ? "" : " → " chain); print "  Path:        " chain }
            if (cyc != "") print "  Cycle:      " cyc " — " (ncyc == 1 ? "its Depends on names itself" : "their Depends on loops") "; left out of the path"
            # Paths overlap as sprintbias_paths_overlap reads them (a folder holds its files, a
            # partial path names the longer one); the shorter folds into the longer, unlisted.
            for (a = 1; a <= np; a++) { pa = porder[a]
                for (b = 1; b <= np; b++) { pb = porder[b]
                    if (length(pa) >= length(pb)) continue
                    if (index(pb, pa "/") != 1 && substr(pb, length(pb) - length(pa)) != "/" pa && index(pb, "/" pa "/") == 0) continue
                    fold[pa] = 1
                    for (i = 1; i <= n; i++) if (((pa SUBSEP i) in pm) && !((pb SUBSEP i) in pm)) { pm[pb SUBSEP i] = 1; grew[pb] = 1 }
                } }
            for (k = 1; k <= np; k++) { p = porder[k]; if (!(p in grew)) continue
                pl[p] = ""; pc[p] = 0; for (i = 1; i <= n; i++) if ((p SUBSEP i) in pm) { pl[p] = pl[p] " " i; pc[p]++ } }
            # Overlap: one line per set of members sharing paths.
            ng = 0
            for (k = 1; k <= np; k++) { p = porder[k]; if (pc[p] < 2 || (p in fold)) continue
                key = pl[p]; if (!(key in gi)) { gi[key] = ++ng; gkey[ng] = key; gsz[ng] = pc[p] }
                g = gi[key]; gp[g] = gp[g] (gn[g]++ < 3 ? (gp[g] == "" ? "" : ", ") p : "") }
            shown = 0; pre = "  Overlap:     "
            for (want = n; want >= 2 && shown < 6; want--) for (g = 1; g <= ng && shown < 6; g++) if (gsz[g] == want) {
                m = split(gkey[g], d, " "); who = ""
                for (j = 1; j <= m; j++) who = who (who == "" ? "" : " ") "#" ids[d[j]]
                print pre who "  " gp[g] (gn[g] > 3 ? " +" (gn[g] - 3) " more" : ""); pre = "               "; shown++
            }
            if (ng > shown) print "               +" (ng - shown) " more overlap group(s)"
        }
        pre = (mode == "flags") ? "⚠ " : "  Flags:       "
        for (i = 1; i <= n; i++) {
            if (flag[i] == "" || (stage[i] != "backlog" && stage[i] != "next")) continue
            w = flag[i]; sub(/,/, ", ", w)
            tail = (flag[i] ~ /split/) ? "plan think splits it" : "plan think moves the sweep to its own task"
            if (flag[i] == "split,sweep") tail = "plan think splits it and moves the sweep out"
            printf "%s#%-5s %s: %s — %s\n", pre, ids[i], w, reason[i], tail
            if (mode != "flags") pre = "               "
        }
    }'
    return 0
}

# ── Plan-membership reverse index ────────────────────────────────────
# The plan file's member list is the authority; a task's **Plan** holds the lowest plan listing
# it and is rewritten to match. done/ is never mass-rewritten.

SPRINTBIAS_PLANS_DIR="${SPRINTBIAS_PLANS_DIR:-docs/plans}"

# sprintbias_plan_member_ids PLAN_FILE -> member ids from "- #ID — title" lines, one per line,
# de-duped in first-seen order, padding dropped (#007 is 7).
sprintbias_plan_member_ids() {
    local id
    _sprintbias_plan_read "$1"
    for id in $_sb_members; do printf '%s\n' "$id"; done
}

# _sprintbias_plan_read PLAN_FILE -> no subshell: sets _sb_members (space-separated ids from
# ## Member tasks, else the whole file) and _sb_title.
_sprintbias_plan_read() {
    local line n re='^- (\[[ xX]\] )?#([0-9]+)' tre='^Task [0-9]*: *' pre='^Plan [0-9]*: *' gott=0
    local sec=0 seen=0 all="" mre='^## Member tasks[[:space:]]*$'
    _sb_members=""; _sb_title=""
    [ -f "$1" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        if [[ "$line" =~ $mre ]]; then
            sec=1; seen=1; continue
        elif [ "$sec" = 1 ] && [ "${line#\#\# }" != "$line" ]; then
            sec=0
        fi
        if [[ "$line" =~ $re ]]; then
            sprintbias_id "${BASH_REMATCH[2]}"; n="$_sb_tid"
            case " $all " in *" $n "*) ;; *) all="${all:+$all }$n" ;; esac
            [ "$sec" = 1 ] || continue
            case " $_sb_members " in *" $n "*) ;; *) _sb_members="${_sb_members:+$_sb_members }$n" ;; esac
        elif [ "$gott" = 0 ] && [ "${line#\# }" != "$line" ]; then
            gott=1; line="${line//$'\r'/}"; line="${line#\#}"; line="${line#"${line%%[! ]*}"}"
            # task_title drops "Task N: ", then sprintbias_plan_title "Plan N: ".
            [[ "$line" =~ $tre ]] && line="${line:${#BASH_REMATCH[0]}}"
            [[ "$line" =~ $pre ]] && line="${line:${#BASH_REMATCH[0]}}"
            _sb_title="$line"
        fi
    done < "$1"
    [ "$seen" = 1 ] || _sb_members="$all"
    return 0
}

# sprintbias_plan_file_id PLAN_FILE -> the plan id from the filename, leading zeros dropped;
# a name with no numeric id returns its prefix and callers skip it.
sprintbias_plan_file_id() {
    local b="${1##*/}"
    b="${b%%-*}"
    sprintbias_id "$b" && b="$_sb_tid"
    printf '%s' "$b"
}

# sprintbias_primary_plan_of TASK_ID -> the lowest-numbered plan listing the task, or empty.
sprintbias_primary_plan_of() {
    local id="$1" f pid best="" mid
    for f in "$SPRINTBIAS_PLANS_DIR"/*.md; do
        [ -e "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        pid=$(sprintbias_plan_file_id "$f")
        [[ "$pid" =~ ^[0-9]+$ ]] || continue
        while IFS= read -r mid; do
            [ "$mid" = "$id" ] || continue
            # Lowest id by length, then digits: [ -lt ] errors past 64 bits.
            if [ -z "$best" ] || [ "${#pid}" -lt "${#best}" ] \
                || { [ "${#pid}" -eq "${#best}" ] && [[ "$pid" < "$best" ]]; }; then best="$pid"; fi
            break
        done <<EOF
$(sprintbias_plan_member_ids "$f")
EOF
    done
    printf '%s' "$best"
}

# sprintbias_set_task_plan TASK_FILE VALUE -> set **Plan** (in place, else after **Created**);
# prints the path when it changed.
sprintbias_set_task_plan() {
    local file="$1" value="$2" cur tmp
    [ -f "$file" ] || return 0
    [ -n "$value" ] || value="none"
    cur=$(sprintbias_meta_value "$file" "Plan"); [ -n "$cur" ] || cur="none"
    [ "$cur" = "$value" ] && return 0
    if grep -qiE '^[[:space:]]*\*\*Plan\*\*[[:space:]]*:' "$file" 2>/dev/null; then
        sed_inplace "s|^\([[:space:]]*\)\*\*Plan\*\*[[:space:]]*:.*|\1**Plan**: ${value}|" "$file"
        printf '%s\n' "$file"
        return 0
    fi
    # No **Plan** field (older task) — insert it after **Created**.
    local anchor="Created"
    grep -qiE '^[[:space:]]*\*\*Created\*\*[[:space:]]*:' "$file" 2>/dev/null || return 1
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-plan.XXXXXX") || return 1
    awk -v v="$value" -v a="$anchor" '
        { print }
        !ins && $0 ~ ("^[[:space:]]*\\*\\*" a "\\*\\*[[:space:]]*:") {
            match($0, /^[[:space:]]*/); ind=substr($0, 1, RLENGTH)
            print ind "**Plan**: " v; ins=1
        }
    ' "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$tmp"
    printf '%s\n' "$file"
    return 0
}

# sprintbias_reconcile_task_plan TASK_ID -> write the plan files' primary plan (or 'none') to the
# task's **Plan**: the one writer of that field. Skips done/; prints the path when changed.
sprintbias_reconcile_task_plan() {
    local id="$1" stage path primary
    stage=$(sprintbias_task_stage "$id") || stage=""
    [ -n "$stage" ] && [ "$stage" != "done" ] || return 0
    path=$(sprintbias_task_path "$id") || return 0
    [ -n "$path" ] || return 0
    primary=$(sprintbias_primary_plan_of "$id")
    sprintbias_set_task_plan "$path" "${primary:-none}"
}

# sprintbias_plan_index_drift [--fix] -> "ID<TAB>field<TAB>computed" per open or review task
# whose **Plan** disagrees with the plan files; --fix rewrites each. done/ is left alone.
sprintbias_plan_index_drift() {
    local fix=0; [ "${1:-}" = "--fix" ] && fix=1
    local stage f id cur primary
    for stage in backlog next doing review; do
        for f in docs/tasks/"$stage"/*.md; do
            [ -e "$f" ] || continue
            sprintbias_is_task_name "${f##*/}" || continue
            id=$(task_id "$f")
            [[ "$id" =~ ^[0-9]+$ ]] || continue
            cur=$(sprintbias_meta_value "$f" "Plan"); [ -n "$cur" ] || cur="none"
            primary=$(sprintbias_primary_plan_of "$id"); [ -n "$primary" ] || primary="none"
            [ "$cur" = "$primary" ] && continue
            printf '%s\t%s\t%s\n' "$id" "$cur" "$primary"
            [ "$fix" -eq 1 ] && sprintbias_set_task_plan "$f" "$primary" >/dev/null
        done
    done
    return 0
}

# sprintbias_find_plan ID -> path to the plan file with id ID, or return 1,
# quietly. 7, 07 and 007-x.md all match; a duplicated id gives its
# lowest-sorting file.
sprintbias_find_plan() {
    local match
    [[ "${1:-}" =~ ^[0-9]+$ ]] || return 1
    match=$(sprintbias_plan_files "$1" 2>/dev/null | head -1) || true
    [ -n "$match" ] && printf '%s' "$match"
}

# sprintbias_pick_plan ID -> sprintbias_find_plan for a command that acts on
# one plan (plan start/done/think, chat plan): a duplicated id warns on stderr
# and names the file it uses.
sprintbias_pick_plan() {
    local files first
    [[ "${1:-}" =~ ^[0-9]+$ ]] || return 1
    files=$(sprintbias_plan_files "$1") || true
    first="${files%%$'\n'*}"
    [ -n "$first" ] || return 1
    [ "$first" = "$files" ] || echo "Using $first for plan $1." >&2
    printf '%s' "$first"
}

# sprintbias_plan_add_member PLAN_FILE ID [REASON [AFTER]] -> append "- #ID — <title>" to ## Member tasks (a
# run's join: " (REASON)" ends it, under AFTER's line when listed, one "+ #ID joins plan P" line and a
# plan_joined event) and refresh **Plan**; refuses, changing nothing, when ID has no task or a plan lists it.
sprintbias_plan_add_member() {
    local plan="$1" id="$2" why="${3:-}" after="${4:-}" hit path in tmp title
    [ -f "$plan" ] || { echo "No plan file: $plan" >&2; return 1; }
    [[ "$id" =~ ^[0-9]+$ ]] || { echo "Not a task id: $id" >&2; return 1; }
    hit=$(sprintbias_find_task "$id" docs/tasks/backlog docs/tasks/next docs/tasks/doing \
            docs/tasks/review docs/tasks/done) \
        || { echo "No task $id." >&2; return 1; }
    path="${hit%%$'\t'*}"
    in=$(sprintbias_primary_plan_of "$id")
    if [ -n "$in" ]; then
        echo "Task $id is already in plan $in ($(sprintbias_find_plan "$in" || echo "docs/plans/$in-*.md")); move it by editing the plan files." >&2
        return 1
    fi
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-plan.XXXXXX") || return 1
    # The line rides in through ENVIRON: awk -v would expand a backslash in the
    # title (C:\new). A CRLF plan gets a CRLF line.
    title="$(task_title "$path" | tr -d '\r')"
    SPRINTBIAS_MEMBER_LINE="- #$id — $title${why:+ ($why)}" awk -v aft="$after" '
        BEGIN { line = ENVIRON["SPRINTBIAS_MEMBER_LINE"]; are = "^- (\\[[ xX]\\] )?#0*" aft "([^0-9]|$)" }
        NR == 1 && /\r$/ { line = line "\r" }
        { l[++n] = $0 }
        /^## Member tasks[[:space:]]*$/ { sec = n; next }
        sec && !end && /^## / { end = n }
        aft != "" && (!sec || !end) && $0 ~ are { if (sec) { if (!as) as = n } else if (!aa) aa = n }
        sec && !end && /^- (\[[ xX]\] )?#([0-9]+|ID)( |$)/ { last = n }
        !sec && /^- (\[[ xX]\] )?#[0-9]+/ { any = n }
        END {
            eol = (line ~ /\r$/) ? "\r" : ""
            # Under the AFTER member line: in the section, or anywhere when there is none.
            a = sec ? as : aa
            if (a) { for (i = 1; i <= n; i++) { print l[i]; if (i == a) print line }; exit }
            # No section but member lines: the plan reads members from the
            # whole file, so a new heading would drop them; add after the last.
            if (!sec && any) { for (i = 1; i <= n; i++) { print l[i]; if (i == any) print line }; exit }
            if (!sec) { while (n && (l[n] == "" || l[n] == "\r")) n--; for (i = 1; i <= n; i++) print l[i]
                        print eol; print "## Member tasks" eol; print eol; print line; exit }
            if (!last) { last = end ? end - 1 : n; while (last > sec && (l[last] == "" || l[last] == "\r")) last-- }
            for (i = 1; i <= n; i++) {
                if (i == last && l[i] ~ /^- #ID /) { print line; continue }
                print l[i]
                if (i == last) { if (l[i] !~ /^- /) print eol; print line }
            }
        }' "$plan" > "$tmp" && cat "$tmp" > "$plan"
    rm -f "$tmp"
    sprintbias_reconcile_task_plan "$id" >/dev/null || true
    [ -n "$why" ] || return 0
    in="$(sprintbias_plan_file_id "$plan")"
    echo "  + #$id joins plan $in ($why): $title"
    sprintbias_journal plan_joined task "$id" plan "$in" reason "$why"
    return 0
}

# sprintbias_is_lead FILE -> true when a crew member file marks the lead
# (**Lead**: yes, or for one release the old alias **Orcha**: yes).
sprintbias_is_lead() {
    local v
    v="$(sprintbias_meta_value "$1" Lead)"
    [ -n "$v" ] || v="$(sprintbias_meta_value "$1" Orcha)"
    [ "$(printf '%s' "$v" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')" = "yes" ]
}

# sprintbias_plan_args [--model-only] [--bare [--cmd TEXT]] ARG… -> SPRINTBIAS_ARGS (`plan N` as
# plan:N); --bare stops on a bare N naming only a plan. `--model ID` sets SPRINTBIAS_MODEL and
# exports SPRINTBIAS_MODEL_DEFAULT; a missing ID exits 1.
sprintbias_plan_args() {
    local bare=0 a skip=0 rest=0 prev_plan=0 cmd="" model_next=0 only=0
    [ "${1:-}" = "--model-only" ] && { only=1; shift; }
    [ "${1:-}" = "--bare" ] && { bare=1; shift; }
    [ "$bare" -eq 1 ] && [ "${1:-}" = "--cmd" ] && { cmd="${2:-}"; shift 2; }
    if [ -z "$cmd" ]; then
        cmd="$(basename "$0" .sh)"
        [ "$cmd" = "crew" ] && [ -n "${_name:-}" ] && cmd="crew $_name"
    fi
    SPRINTBIAS_ARGS=()
    for a in "$@"; do
        if [ "$model_next" -eq 1 ]; then
            model_next=0
            [ -n "$a" ] || { echo "✗ --model needs a model id" >&2; exit 1; }
            SPRINTBIAS_MODEL="$a"; export SPRINTBIAS_MODEL_DEFAULT="$a"; continue
        fi
        if [ "$rest" -eq 0 ] && [ "$skip" -eq 0 ] && [ "$a" = "--model" ]; then model_next=1; continue; fi
        if [ "$only" -eq 1 ]; then SPRINTBIAS_ARGS+=("$a"); continue; fi
        if [ "$prev_plan" -eq 1 ]; then
            prev_plan=0
            case "$a" in ''|*[!0-9]*) SPRINTBIAS_ARGS+=("plan") ;; *) SPRINTBIAS_ARGS+=("plan:$a"); continue ;; esac
        fi
        if [ "$rest" -eq 1 ] || [ "$skip" -eq 1 ]; then skip=0; SPRINTBIAS_ARGS+=("$a"); continue; fi
        case "$a" in
            --) rest=1 ;;
            count|--jobs|--rounds|--hours) skip=1 ;;
            plan) prev_plan=1; continue ;;
            [0-9]*)
                if [ "$bare" -eq 1 ] && [[ "$a" =~ ^[0-9]+$ ]] \
                    && ! sprintbias_task_path "$a" >/dev/null \
                    && sprintbias_find_plan "$a" >/dev/null; then
                    case "$cmd" in
                        work*) echo "No task $a. Did you mean: ./sprint.sh $cmd plan $a?" >&2 ;;
                        *)     echo "No task $a. Did you mean: ./sprint.sh $cmd plan:$a?" >&2 ;;
                    esac
                    exit 1
                fi ;;
        esac
        SPRINTBIAS_ARGS+=("$a")
    done
    [ "$model_next" -eq 1 ] && { echo "✗ --model needs a model id" >&2; exit 1; }
    [ "$prev_plan" -eq 1 ] && SPRINTBIAS_ARGS+=("plan")
    return 0
}

# sprintbias_plan_member_rollup PLAN_FILE -> "done/total" counts from live folders.
sprintbias_plan_member_rollup() {
    local f="$1" mid stage done=0 total=0
    [ -f "$f" ] || { printf '0/0'; return 0; }
    while IFS= read -r mid; do
        [ -n "$mid" ] || continue
        total=$((total + 1))
        stage=$(sprintbias_task_stage "$mid" 2>/dev/null || true)
        [ "$stage" = "done" ] && done=$((done + 1))
    done <<EOF
$(sprintbias_plan_member_ids "$f")
EOF
    printf '%s/%s' "$done" "$total"
}

# sprintbias_member_standing ID -> open | landed | held | unproven | signed-off | missing | human
# (folder plus proof, via sprintbias_dep_landed; held = proven with a fix open; human = the
# person's turn, which never keeps a plan from review). Nothing is stamped.
sprintbias_member_standing() {
    _sprintbias_standing "$1"
    printf '%s' "$_sb_standing"
}

# _sprintbias_standing ID -> sprintbias_member_standing without a subshell:
# sets _sb_standing, and _sb_spath to the task file (empty when missing).
_sprintbias_standing() {
    local path
    _sb_spath=""
    _sprintbias_locate "$1" || { _sb_standing="missing"; return 0; }
    path="$_sb_loc"; _sb_spath="$path"
    case "$path" in
        docs/tasks/done/*)   _sb_standing="signed-off"; return 0 ;;
    esac
    if sprintbias_is_human_task "$path"; then _sb_standing="human"; return 0; fi
    case "$path" in
        docs/tasks/review/*)
            if ! sprintbias_has_proof "$path"; then _sb_standing="unproven"
            elif sprintbias_dep_landed "$1"; then _sb_standing="landed"
            else _sb_standing="held"
            fi ;;
        *)                   _sb_standing="open" ;;
    esac
    return 0
}

# sprintbias_held_open_fixes ID -> the fix ids on ID's **Held**: line that
# have not landed yet, one per line. Empty when ID holds on nothing.
sprintbias_held_open_fixes() {
    local fix fixes
    _sprintbias_locate "$1" || return 0
    _sprintbias_held_ids "$_sb_loc"; fixes="$_sb_held"
    for fix in $fixes; do
        sprintbias_dep_landed "$fix" || printf '%s\n' "$fix"
    done
    return 0
}

# sprintbias_held_label ID -> how a held member reads everywhere (plan check,
# status, ship plan:N): 'held: fix #412', or 'held: fix #412, fix #415'.
sprintbias_held_label() {
    local fixes
    fixes=$(sprintbias_held_open_fixes "$1" | sed 's/^/fix #/' | paste -sd, - | sed 's/,/, /g')
    printf 'held: %s' "$fixes"
}

# sprintbias_plan_open_fixes PLAN_FILE -> "FIX_ID TARGET_ID" per open fix task:
# a task in backlog/next/doing carrying '**Fixes**: #N', where N or the
# fix task itself is a member of the plan. An open fix is open plan work.
sprintbias_plan_open_fixes() {
    _sprintbias_plan_read "$1"
    _sprintbias_open_fixes "$_sb_members"
    printf '%s' "$_sb_fixes"
}

# _sprintbias_open_fixes "MEMBER_IDS" -> sets _sb_fixes ("FIX_ID TARGET_ID" per line) and
# _sb_nfixes for the plan's open fixes; reads the task index when built, else the folders.
_sprintbias_open_fixes() {
    local members=" $1 " pairs="" stage f fid target re='[0-9]+'
    _sb_fixes=""; _sb_nfixes=0
    if [ -n "${SPRINTBIAS_TASK_INDEXED:-}" ]; then
        pairs="${SPRINTBIAS_IDX_FIX_PAIRS:-}"
    else
        for stage in "${SPRINTBIAS_OPEN_STAGES[@]}"; do
            for f in docs/tasks/"$stage"/[0-9]*.md; do
                [ -f "$f" ] || continue
                target="$(sprintbias_meta_value "$f" "Fixes")"
                [[ "$target" =~ $re ]] || continue
                pairs="$pairs$(task_id "$f") ${BASH_REMATCH[0]}"$'\n'
            done
        done
    fi
    while IFS=' ' read -r fid target; do
        [ -n "$fid" ] || continue
        case "$members" in
            *" $target "*|*" $fid "*) _sb_fixes="$_sb_fixes$fid $target"$'\n'; _sb_nfixes=$((_sb_nfixes + 1)) ;;
        esac
    done <<EOF
$pairs
EOF
    return 0
}

# sprintbias_plan_counts PLAN_FILE -> "open landed signed unproven missing total fixes moved held
# human" from live folders; the human test counts only as human. New fields go last.
# _sprintbias_budget_stop ID -> 0 when ID sits in next/ stamped budget (a run resumes it).
_sprintbias_budget_stop() {
    local path
    _sprintbias_locate "$1" || return 1
    path="$_sb_loc"
    case "$path" in docs/tasks/next/*) ;; *) return 1 ;; esac
    [ "$(sprintbias_outcome_result "$path")" = "budget" ]
}

# sprintbias_decision_holds FILE -> "ID|question" per prerequisite of FILE
# still open that is the person's decision (an **Owner**: human task with a
# **Safety hold**), one per line. Empty when FILE waits on no decision.
sprintbias_decision_holds() {
    local dep dpath
    for dep in $(sprintbias_unmet_deps "$1"); do
        _sprintbias_locate "$dep" || continue
        dpath="$_sb_loc"
        sprintbias_is_person_task "$dpath" && sprintbias_is_safety_hold "$dpath" || continue
        printf '%s|%s\n' "$dep" "$(sprintbias_meta_value "$dpath" "Safety hold" | tr -d '\r' | cut -c1-100)"
    done
    return 0
}

sprintbias_plan_counts() {
    local f="$1" mid members open=0 landed=0 signed=0 unproven=0 missing=0 total=0 moved=0 held=0 human=0
    _sprintbias_plan_read "$f"; members="$_sb_members"
    for mid in $members; do
        total=$((total + 1))
        _sprintbias_standing "$mid"
        case "$_sb_standing" in
            open)       open=$((open + 1))
                        case "$_sb_spath" in
                            docs/tasks/doing/*) moved=$((moved + 1)) ;;
                            docs/tasks/next/*) if _sprintbias_budget_stop "$mid"; then moved=$((moved + 1)); fi ;;
                        esac ;;
            landed)     landed=$((landed + 1)); moved=$((moved + 1)) ;;
            unproven)   unproven=$((unproven + 1)); moved=$((moved + 1)) ;;
            held)       held=$((held + 1)); moved=$((moved + 1)) ;;
            signed-off) signed=$((signed + 1)); moved=$((moved + 1)) ;;
            human)      total=$((total - 1)); human=$((human + 1)) ;;
            *)          missing=$((missing + 1)) ;;
        esac
    done
    _sprintbias_open_fixes "$members"
    printf '%s %s %s %s %s %s %s %s %s %s\n' "$open" "$landed" "$signed" "$unproven" \
        "$missing" "$total" "$_sb_nfixes" "$moved" "$held" "$human"
}

# sprintbias_plan_state PLAN_FILE [COUNTS] -> done | review | open | backlog | empty, computed
# from members' folders (never stamped); a member with no file counts as open.
sprintbias_plan_state() {
    local f="$1" open landed signed unproven missing total fixes moved held human
    read -r open landed signed unproven missing total fixes moved held human <<EOF
${2:-$(sprintbias_plan_counts "$f")}
EOF
    if [ "$total" -eq 0 ]; then printf 'empty'
    elif [ "$signed" -eq "$total" ] && [ "$human" -eq 0 ]; then printf 'done'
    elif [ $((landed + signed)) -eq "$total" ] && [ "$fixes" -eq 0 ]; then printf 'review'
    elif [ "$moved" -eq 0 ] && [ "$fixes" -eq 0 ] && [ "${missing:-0}" -eq 0 ] \
        && [ "$(sprintbias_plan_in_backlog "$f")" -eq "$total" ]; then printf 'backlog'
    else printf 'open'
    fi
}

# sprintbias_plan_in_backlog PLAN_FILE -> members (human tests aside) in backlog/.
sprintbias_plan_in_backlog() {
    local mid n=0
    _sprintbias_plan_read "$1"
    for mid in $_sb_members; do
        _sprintbias_standing "$mid"
        [ "$_sb_standing" = open ] && case "$_sb_spath" in docs/tasks/backlog/*) n=$((n + 1)) ;; esac
    done
    printf '%s' "$n"
}

# ── One plan line in the folder words ────────────────────────────────
# backlog | next | doing (K of T open, running|paused) | review (ready to close) | done; a cause
# keeps the word and names itself in the note. Printed via sprintbias_plan_summary.

# sprintbias_outcome_field FILE FIELD -> FIELD's value inside the task's
# ## Outcome section (the stamp work writes), CR stripped; empty when the
# task has no stamp. A **Result**: line elsewhere (a test log) is not a stamp.
sprintbias_outcome_field() {
    awk -v k="**$2**:" '/^## Outcome[[:space:]\r]*$/ { cap = 1; next }
         cap && /^## / { cap = 0 }
         cap && index($0, k) == 1 { v = substr($0, length(k) + 1); sub(/^[[:space:]]+/, "", v); print v; exit }' \
        "$1" 2>/dev/null | tr -d '\r'
}

# sprintbias_outcome_result FILE -> the ## Outcome **Result**: value
# (failed|incomplete|budget|decision|…), lowercase, or empty.
sprintbias_outcome_result() {
    if _sprintbias_idx_has "$1"; then printf '%s' "${SPRINTBIAS_IDX_RESULT[$_sb_id]:-}"; return 0; fi
    sprintbias_outcome_field "$1" Result | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]'
}

# sprintbias_file_age_min FILE -> minutes since FILE last changed.
sprintbias_file_age_min() {
    local m=0
    # Probe first: GNU stat reads -f as "file system" and prints to stdout.
    if stat -f %m "$1" >/dev/null 2>&1; then m="$(stat -f %m "$1")"
    elif stat -c %Y "$1" >/dev/null 2>&1; then m="$(stat -c %Y "$1")"
    fi
    printf '%s' $(( ($(date +%s) - m) / 60 ))
}

# sprintbias_claim_age_min FILE -> minutes since FILE's later of mtime and ctime (mv keeps
# mtime). _SPRINTBIAS_CLAIM_MTIME=1 (tests only) reads mtime alone.
sprintbias_claim_age_min() {
    local m=0 c=0
    [ "${_SPRINTBIAS_CLAIM_MTIME:-}" = 1 ] && { sprintbias_file_age_min "$1"; return; }
    # Probe first, as sprintbias_file_age_min does.
    if stat -f %m "$1" >/dev/null 2>&1; then m="$(stat -f %m "$1")"; c="$(stat -f %c "$1")"
    elif stat -c %Y "$1" >/dev/null 2>&1; then m="$(stat -c %Y "$1")"; c="$(stat -c %Z "$1")"
    fi
    [ "$c" -gt "$m" ] 2>/dev/null && m="$c"
    printf '%s' $(( ($(date +%s) - m) / 60 ))
}

# sprintbias_first_rework FILE -> the last ## Rework section's **Why:** line,
# cut short; empty when the task was never sent back.
sprintbias_first_rework() {
    awk '/^## Rework/ { cap = 1; w = ""; next }
         cap && /^## / { cap = 0 }
         cap && /^\*\*Why:\*\*/ { sub(/^\*\*Why:\*\*[[:space:]]*/, ""); w = $0 }
         END { print w }' "$1" 2>/dev/null | tr -d '\r' | cut -c1-110
}

# sprintbias_crew_live NAME -> 0 when a Claude Code session named NAME (registry under
# $CLAUDE_CONFIG_DIR or ~/.claude, sessions/*.json) is alive with this folder as cwd.
sprintbias_crew_live() {
    local name="$1" dir f pid here
    [ -n "$name" ] || return 1
    dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/sessions"
    [ -d "$dir" ] || return 1
    here="$(pwd -P)"
    for f in "$dir"/*.json; do
        [ -f "$f" ] || continue
        grep -qF "\"name\":\"$name\"" "$f" 2>/dev/null || continue
        grep -qF "\"cwd\":\"$here\"" "$f" 2>/dev/null || continue
        pid="$(sed -n 's/.*"pid":\([0-9][0-9]*\).*/\1/p' "$f" | head -1)"
        [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || continue
        # A registry file left by a crashed session whose pid a newer process
        # took is stale (handoff.py started_after reads it the same way).
        _sprintbias_pid_started_after "$pid" "$f" && continue
        return 0
    done
    return 1
}

# _sprintbias_pid_started_after PID FILE -> 0 when PID's process began after
# FILE last changed (the pid was reused). Unknown elapsed time reads 1.
_sprintbias_pid_started_after() {
    local et d=0 h=0 m=0 s=0 secs age
    et="$(ps -o etime= -p "$1" 2>/dev/null | tr -d '[:space:]')"
    [ -n "$et" ] || return 1
    case "$et" in *-*) d="${et%%-*}"; et="${et#*-}" ;; esac
    case "$et" in
        *:*:*) h="${et%%:*}"; et="${et#*:}"; m="${et%%:*}"; s="${et#*:}" ;;
        *:*)   m="${et%%:*}"; s="${et#*:}" ;;
        *)     return 1 ;;
    esac
    case "$d$h$m$s" in *[!0-9]*) return 1 ;; esac
    secs=$(( 10#$d * 86400 + 10#$h * 3600 + 10#$m * 60 + 10#$s ))
    age=$(( $(sprintbias_file_age_min "$2") * 60 ))
    # Minute-grained file age: a minute of slack before calling it reused.
    [ "$secs" -lt $((age - 60)) ]
}

# sprintbias_task_held_live FILE -> 0 when a live work run or a live session
# of its **Crew** member holds this doing/ task. OWN_PID: see sprintbias_run_live.
sprintbias_task_held_live() {
    local crew
    sprintbias_run_live "$(basename "$1")" "${2:-}" && return 0
    crew="$(sprintbias_meta_value "$1" Crew | tr -d '[:space:]')"
    case "$crew" in ""|none) return 1 ;; esac
    sprintbias_crew_live "$crew"
}

# STALL_MIN: minutes an unheld, unstamped doing/ claim waits before it reads stalled (default 15;
# SPRINTBIAS_STALL_MIN for one run; config forms like `30 # minutes` and CRLF accepted).
SPRINTBIAS_STALL_MIN="${SPRINTBIAS_STALL_MIN:-$_SBC_STALL_MIN}"
SPRINTBIAS_STALL_MIN="${SPRINTBIAS_STALL_MIN%%#*}"
SPRINTBIAS_STALL_MIN="${SPRINTBIAS_STALL_MIN//[[:space:]\"\']/}"
case "$SPRINTBIAS_STALL_MIN" in ""|*[!0-9]*) SPRINTBIAS_STALL_MIN=15 ;; esac
# Past 9 digits `[ -ge ]` overflows and errors; that many minutes is never.
[ "${#SPRINTBIAS_STALL_MIN}" -le 9 ] || SPRINTBIAS_STALL_MIN=999999999

# sprintbias_task_stalled FILE [STALL_MIN] [OWN_PID] -> 0 when no stamp, no live holder (OWN_PID
# excluded) and the claim is older than STALL_MIN; sets _sb_stall_age. The one stall test.
sprintbias_task_stalled() {
    local stall="${2:-$SPRINTBIAS_STALL_MIN}"
    _sb_stall_age=0
    [ -f "$1" ] || return 1
    [ -z "$(sprintbias_outcome_result "$1")" ] || return 1
    sprintbias_task_held_live "$1" "${3:-}" && return 1
    _sb_stall_age="$(sprintbias_claim_age_min "$1")"
    [ "$_sb_stall_age" -ge "$stall" ]
}

# sprintbias_plan_causes PLAN_FILE [COUNTS] -> "plan|id|cause|evidence" per finding, member
# order; cause: held | failed | stalled | sent-back | missing | unproven. Evidence goes last
# so IFS='|' read keeps it whole. COUNTS lets a plan with nothing open skip the walk.
sprintbias_plan_causes() {
    local f="$1" counts="${2:-}" pid id open unproven missing _x members
    [ -n "$counts" ] || counts="$(sprintbias_plan_counts "$f")"
    read -r open _x _x unproven missing _x <<EOF
$counts
EOF
    [ $((open + unproven + missing)) -gt 0 ] || return 0
    # plan_file_id strips leading zeros as a string; $((10#...)) would wrap.
    pid="$(sprintbias_plan_file_id "$f")"; pid="${pid:-0}"
    _sprintbias_plan_read "$f"; members="$_sb_members"
    for id in $members; do
        sprintbias_task_causes "$pid" "$id"
    done
    return 0
}

# sprintbias_task_causes PLAN_ID ID [STALL_MIN] -> one task's records, as sprintbias_plan_causes
# prints them; PLAN_ID is empty for a task in no plan.
sprintbias_task_causes() {
    local pid="$1" id="$2" stall="${3:-$SPRINTBIAS_STALL_MIN}" path stage standing q result reason crew rw
    _sprintbias_standing "$id"
    standing="$_sb_standing"; path="$_sb_spath"
    if [ "$standing" = "missing" ]; then
        printf '%s|%s|missing|listed in the plan, no task file on disk\n' "$pid" "$id"
        return 0
    fi
    case "$standing" in open|unproven) ;; *) return 0 ;; esac
    stage="${path#docs/tasks/}"; stage="${stage%%/*}"
    case "$stage" in
        backlog|next|doing)
            q="$(sprintbias_decision_holds "$path" | head -1)"
            [ -n "$q" ] && printf '%s|%s|held|#%s: %s\n' "$pid" "$id" "${q%%|*}" "${q#*|}" ;;
    esac
    case "$stage" in
        doing)
            result="$(sprintbias_outcome_result "$path")"
            if [ "$result" = "failed" ] && ! sprintbias_proven_complete "$path"; then
                reason="$(sprintbias_outcome_field "$path" Reason | cut -c1-90)"
                printf '%s|%s|failed|%s\n' "$pid" "$id" "${reason:-no reason recorded; see its run log}"
            elif sprintbias_task_stalled "$path" "$stall"; then
                crew="$(sprintbias_meta_value "$path" Crew | tr -d '[:space:]')"
                [ "$crew" = "none" ] && crew=""
                printf '%s|%s|stalled|no live run, no stamp, untouched for %sm%s\n' \
                    "$pid" "$id" "$_sb_stall_age" "${crew:+ (crew: $crew)}"
            fi ;;
        review)
            q="$(sprintbias_first_rework "$path")"
            printf '%s|%s|unproven|in review/ with no **Proof**: line%s\n' "$pid" "$id" "${q:+; last rework: $q}" ;;
    esac
    if _sprintbias_meta_cached "$path" Reworked; then rw="$_sb_meta"
    else rw="$(sprintbias_meta_value "$path" Reworked)"; fi
    # The leading count only: a hand note ("1 (2026-11-10)") adds no digits.
    rw="${rw#"${rw%%[0-9]*}"}"; rw="${rw%%[!0-9]*}"; rw="${rw#"${rw%%[!0]*}"}"
    if [ "${rw:-0}" -ge 2 ]; then
        q="$(sprintbias_first_rework "$path")"
        printf '%s|%s|sent-back|sent back %s times%s\n' "$pid" "$id" "$rw" "${q:+; last: $q}"
    fi
    return 0
}

# sprintbias_cause_cmd CAUSE ID [PLAN_ID] -> the command that clears one cause
# record. With no PLAN_ID (a task in no plan) the plan command falls back to
# the task form.
sprintbias_cause_cmd() {
    case "$1" in
        missing)           if [ -n "${3:-}" ]; then printf 'chat plan %s' "$3"; else printf 'chat %s' "$2"; fi ;;
        held)              printf 'ship --accept %s' "$(sprintbias_decision_holds "$(sprintbias_task_path "$2")" | head -1 | cut -d'|' -f1)" ;;
        sent-back)         printf 'chat %s' "$2" ;;
        unproven)          sprintbias_proof_cmd "$2" ;;
        *)                 printf 'work %s' "$2" ;;
    esac
}

# sprintbias_proof_cmd ID -> proof command for an unproven task: `proof ID` when **Tests** names a check;
# else `proof ID "<cmd>" …`, one per test-root check backticked in Done when (deduplicated, the suite
# left out beside a targeted one); else `proof ID "<cmd>"` as a placeholder.
sprintbias_proof_cmd() {
    local id="$1" path span kind p args cmd w out="" whole="" suite key _sb_tests
    local -a words
    path="$(sprintbias_task_path "$id")" || path=""
    if [ -z "$path" ] || [ ! -f "$path" ]; then printf 'proof %s "<cmd>"' "$id"; return 0; fi
    sprintbias_tests_get "$path"
    case "$(sprintbias_tests_entries "$_sb_tests")" in
        check*|*$'\n'check*) printf 'proof %s' "$id"; return 0 ;;
    esac
    key="$(_sprintbias_cmd_key "$(sprintbias_suite_cmd)")"
    while IFS= read -r span; do
        span="${span#\`}"; span="${span%\`}"
        while IFS=$'\t' read -r kind p args; do
            [ "$kind" = check ] && sprintbias_test_in_root "$p" || continue
            cmd="$(sprintbias_test_cmd "$p")"; words=()
            read -r -a words <<< "$args" || true
            for w in ${words[@]+"${words[@]}"}; do cmd="$cmd $w"; done
            sprintbias_is_suite "$cmd" "$key" && suite=1 || suite=""
            cmd="${cmd//\\/\\\\}"; cmd="${cmd//\"/\\\"}"; cmd="${cmd//\$/\\\$}"
            case "$out$whole" in *" \"$cmd\""*) continue ;; esac
            if [ -n "$suite" ]; then whole=" \"$cmd\""; else out="$out \"$cmd\""; fi
        done <<EOT
$(sprintbias_tests_entries "$span")
EOT
    done <<EOT
$(sprintbias_done_when "$path" | grep -oE '`[^`]+`')
EOT
    [ -n "$out" ] || out="${whole:- \"<cmd>\"}"
    printf 'proof %s%s' "$id" "$out"
}

# sprintbias_has_success_criteria FILE -> 0 when its Done when section holds a checkbox with text.
sprintbias_has_success_criteria() {
    sprintbias_done_when "$1" | grep -qE '^-[[:space:]]*\[[ xX]\][[:space:]]*[^[:space:]]'
}

# sprintbias_dep_list IDS -> "#12 (doing/), #14 (next/)" for a space-separated
# id list; an id with no task file reads (missing/).
sprintbias_dep_list() {
    local id out="" st
    for id in $1; do
        st="$(sprintbias_task_stage "$id")" || st="missing"
        out="${out:+$out, }#$id ($st/)"
    done
    printf '%s' "$out"
}

# sprintbias_member_why ID STAGE FILE STANDING [PLAN_ID] -> sets SPRINTBIAS_WHY_TEXT (why not
# landed; empty = not stuck) and SPRINTBIAS_WHY_CMD (the command that clears it, or empty).
# Call directly, never in $(...): the globals carry the answer.
sprintbias_member_why() {
    local id="$1" stage="$2" file="$3" standing="$4" plan="${5:-}" deps result reason age crew q
    SPRINTBIAS_WHY_TEXT="" SPRINTBIAS_WHY_CMD=""
    case "$standing" in
        held)
            SPRINTBIAS_WHY_TEXT="in review, but waits on $(sprintbias_held_open_fixes "$id" | sed 's/^/fix #/' | paste -sd, - | sed 's/,/, /g')"
            # A fix with no task file (a hand edit) has nothing to work: chat it out.
            deps="$(sprintbias_held_open_fixes "$id" | head -1)"
            if [ -n "$(sprintbias_task_stage "$deps")" ]; then SPRINTBIAS_WHY_CMD="work $deps"
            else SPRINTBIAS_WHY_CMD="chat $id"; fi
            return 0 ;;
        open) ;;
        *) return 0 ;;
    esac
    case "$stage" in
        backlog)
            if sprintbias_has_open_questions "$file"; then
                SPRINTBIAS_WHY_TEXT="not defined: open question: $(sprintbias_open_questions "$file" | head -1 | cut -c1-100)"; SPRINTBIAS_WHY_CMD="chat $id"
            elif ! sprintbias_has_success_criteria "$file"; then
                SPRINTBIAS_WHY_TEXT="not defined: its Done when is still the placeholder"; SPRINTBIAS_WHY_CMD="chat $id"
            elif deps="$(sprintbias_deps_not_sprint_ready "$file")" && [ -n "$deps" ]; then
                SPRINTBIAS_WHY_TEXT="waits on $(sprintbias_dep_list "$deps")"
            else
                SPRINTBIAS_WHY_TEXT="defined, not yet in next/"
                if [ -n "$plan" ]; then SPRINTBIAS_WHY_CMD="work plan $plan"; else SPRINTBIAS_WHY_CMD="work $id"; fi
            fi ;;
        next)
            deps="$(sprintbias_unmet_deps "$file")"
            # A plan's test task also waits on each member not landed, a missing one included.
            if sprintbias_is_plan_test_task "$file"; then
                for q in $(sprintbias_plan_test_waits "$file"); do
                    case " $deps " in *" $q "*) ;; *) deps="${deps:+$deps }$q" ;; esac
                done
            fi
            q="$(sprintbias_first_rework "$file")"
            if [ -n "$deps" ]; then
                SPRINTBIAS_WHY_TEXT="waits on $(sprintbias_dep_list "$deps")"
            elif [ "$(sprintbias_outcome_result "$file")" = "budget" ]; then
                reason="$(sprintbias_outcome_field "$file" Reason | cut -c1-90)"
                SPRINTBIAS_WHY_TEXT="paused: budget stop${reason:+: $reason}"; SPRINTBIAS_WHY_CMD="work $id"
            elif [ -n "$q" ]; then
                SPRINTBIAS_WHY_TEXT="sent back: $q"; SPRINTBIAS_WHY_CMD="work $id"
            else
                SPRINTBIAS_WHY_TEXT="ready; no run has taken it yet"; SPRINTBIAS_WHY_CMD="work $id"
            fi ;;
        doing)
            result="$(sprintbias_outcome_result "$file")"
            crew="$(sprintbias_meta_value "$file" Crew | tr -d '[:space:]')"
            [ "$crew" = "none" ] && crew=""
            if sprintbias_task_held_live "$file"; then
                SPRINTBIAS_WHY_TEXT="in progress: a live run or session has it now"
            elif [ -n "$result" ] && sprintbias_proven_complete "$file"; then
                SPRINTBIAS_WHY_TEXT="proven, held in doing/: the next work lands it"; SPRINTBIAS_WHY_CMD="work $id"
            elif [ -n "$result" ]; then
                reason="$(sprintbias_outcome_field "$file" Reason | cut -c1-90)"
                SPRINTBIAS_WHY_TEXT="paused: last run ended $result${reason:+: $reason}"; SPRINTBIAS_WHY_CMD="work $id"
            else
                age="$(sprintbias_claim_age_min "$file")"
                # A subagent the registry never lists may still hold it: no command.
                SPRINTBIAS_WHY_TEXT="paused${crew:+ (crew: $crew)}, last change ${age}m ago"
            fi ;;
    esac
    return 0
}

# sprintbias_cause_label CAUSE -> the few words a plan line's note uses.
sprintbias_cause_label() {
    case "$1" in
        failed)    printf 'run failed' ;;
        stalled)   printf 'claim stalled' ;;
        sent-back) printf 'sent back twice or more' ;;
        held)      printf 'held on' ;;
        missing)   printf 'no task file' ;;
        unproven)  printf 'in review/ with no proof' ;;
        *)         printf '%s' "$1" ;;
    esac
}

# sprintbias_plan_summary PLAN_FILE -> prints "plan N  <word>  <title>  (note)" and sets
# SPRINTBIAS_PLAN_{ID,WORD,HOLD,NOTE,OPEN,LIVE,CAUSES}; call directly, never in $(...).
sprintbias_plan_summary() {
    local f="$1" counts state word note="" title first c_id c_cause c_ev n k parts="" members
    local open landed signed unproven missing total fixes moved held human mid mpath
    # plan_file_id strips leading zeros as a string; $((10#...)) would wrap an
    # oversized id onto another plan's number.
    SPRINTBIAS_PLAN_ID="$(sprintbias_plan_file_id "$f")"
    SPRINTBIAS_PLAN_ID="${SPRINTBIAS_PLAN_ID:-0}"
    _sprintbias_plan_read "$f"
    title="$_sb_title"; members="$_sb_members"
    counts="$(sprintbias_plan_counts "$f")"
    read -r open landed signed unproven missing total fixes moved held human <<EOF
$counts
EOF
    state="$(sprintbias_plan_state "$f" "$counts")"
    SPRINTBIAS_PLAN_OPEN="$open"
    SPRINTBIAS_PLAN_HOLD=""
    SPRINTBIAS_PLAN_LIVE=0
    SPRINTBIAS_PLAN_CAUSES="$(sprintbias_plan_causes "$f" "$counts")"
    case "$state" in
            done)   word="done" ;;
            review) word="review"; note="ready to close" ;;
            empty)
                word="backlog"
                if [ "$human" -gt 0 ]; then note="only its human test"; else note="no members yet"; fi ;;
            backlog) word="backlog" ;;
            *)
                if [ "$moved" -eq 0 ] && [ "$fixes" -eq 0 ] && [ "$held" -eq 0 ]; then
                    word="next"
                else
                    word="doing"
                    SPRINTBIAS_PLAN_HOLD="paused"
                    # A live run or session on a member, or on one of the
                    # plan's open fix tasks, is the plan running.
                    _sprintbias_open_fixes "$members"
                    k="$members"
                    while read -r c_id _; do [ -n "$c_id" ] && k="$k $c_id"; done <<EOF
$_sb_fixes
EOF
                    for mid in $k; do
                        _sprintbias_locate "$mid" || continue
                        mpath="$_sb_loc"
                        case "$mpath" in docs/tasks/doing/*) ;; *) continue ;; esac
                        sprintbias_task_held_live "$mpath" || continue
                        SPRINTBIAS_PLAN_HOLD="running"
                        case " $members " in *" $mid "*) SPRINTBIAS_PLAN_LIVE=$((SPRINTBIAS_PLAN_LIVE + 1)) ;; esac
                    done
                    k=$((open + held))
                    [ "$k" -gt 0 ] && parts="$k of $total open"
                    [ "$fixes" -gt 0 ] && parts="${parts:+$parts, }$fixes open fix"
                    note="${parts:+$parts, }$SPRINTBIAS_PLAN_HOLD"
                fi ;;
        esac
    # A cause keeps the folder word and takes the note: the first cause, and
    # how many more. A decision reads "held on #N: <question>".
    if [ -n "$SPRINTBIAS_PLAN_CAUSES" ]; then
        first="${SPRINTBIAS_PLAN_CAUSES%%$'\n'*}"
        IFS='|' read -r _ c_id c_cause c_ev <<EOF
$first
EOF
        if [ "$c_cause" = "held" ]; then note="held on $c_ev"
        else note="#$c_id $(sprintbias_cause_label "$c_cause")"; fi
        n=0
        while IFS= read -r c_id; do [ -n "$c_id" ] && n=$((n + 1)); done <<EOF
$SPRINTBIAS_PLAN_CAUSES
EOF
        [ "$n" -gt 1 ] && note="$note, +$((n - 1)) more"
    fi
    SPRINTBIAS_PLAN_WORD="$word"
    SPRINTBIAS_PLAN_NOTE="$note"
    printf 'plan %-4s %-8s %s%s\n' "$SPRINTBIAS_PLAN_ID" "$word" "${title:-${f##*/}}" "${note:+  ($note)}"
}

# ── The human test: one per plan ─────────────────────────────────────
# One **Owner**: human task per plan in review/, made once the plan lands with its tests green:
# every Signoff (human) item moves in; each '- fail: …' becomes a fix task at ship plan:N.

# sprintbias_is_human_task FILE -> exit 0 when the task is **Owner**: human:
# any case, the value in backticks or bold, or a note after it
# ("human (store account)").
sprintbias_is_human_task() {
    local v re='^[[:space:]]*([A-Za-z]*)' _sb_meta _sb_meta_found
    sprintbias_meta_get "$1" Owner; v="$_sb_meta"
    v="${v//[\`*]/}"
    [[ "$v" =~ $re ]] || return 1
    case "${BASH_REMATCH[1]}" in [Hh][Uu][Mm][Aa][Nn]) return 0 ;; esac
    return 1
}

# sprintbias_is_plan_human_test FILE -> exit 0 when the task is a plan's human
# test: **Owner**: human with a ## Results section (what
# sprintbias_plan_ensure_human_test writes).
sprintbias_is_plan_human_test() {
    sprintbias_is_human_task "$1" && grep -q '^## Results[[:space:]]*$' "$1" 2>/dev/null
}

# sprintbias_is_plan_test_task FILE -> 0 for a plan's test task: 'Tests for plan N: …', **From plan**: N.
sprintbias_is_plan_test_task() {
    local first re='^# Task [0-9]+: Tests for plan ([0-9]+):' n _sb_meta _sb_meta_found
    [ -f "$1" ] || return 1
    IFS= read -r first < "$1" || [ -n "$first" ] || return 1
    [[ "$first" =~ $re ]] || return 1
    n="${BASH_REMATCH[1]}"
    sprintbias_meta_get "$1" "From plan"
    _sb_meta="${_sb_meta//[[:space:]#\`*]/}"
    sprintbias_id "$_sb_meta" || return 1
    local from="$_sb_tid"
    sprintbias_id "$n"; [ "$from" = "$_sb_tid" ]
}

# sprintbias_plan_test_task PLAN_FILE -> path of the plan's test task (a member), or nothing.
sprintbias_plan_test_task() {
    local mid path
    for mid in $(sprintbias_plan_member_ids "$1"); do
        path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        sprintbias_is_plan_test_task "$path" && { printf '%s' "$path"; return 0; }
    done
    return 0
}

# sprintbias_is_person_task FILE -> 0 for **Owner**: human work that is not a human test
# (no ## Results); the person closes it with ship --accept <id>.
sprintbias_is_person_task() {
    sprintbias_is_human_task "$1" && ! grep -q '^## Results[[:space:]]*$' "$1" 2>/dev/null
}

# sprintbias_is_safety_hold FILE -> 0 when person work has a '**Safety hold**: <why>' (not none);
# only such a task holds its dependents.
sprintbias_is_safety_hold() {
    local v
    v="$(sprintbias_meta_value "$1" "Safety hold")"
    v="${v//[\`*[:space:]]/}"
    case "$v" in ""|[Nn][Oo][Nn][Ee]) return 1 ;; esac
    return 0
}

# sprintbias_retire_blocked [--dry-run] -> move each file in the retired
# docs/tasks/blocked/ to backlog/ (undefined or mis-filed work belongs there)
# and remove the folder; one line per file. Run by `validate --fix`.
sprintbias_retire_blocked() {
    local dry=0 f dest
    [ "${1:-}" = "--dry-run" ] && dry=1
    [ -d docs/tasks/blocked ] || return 0
    [ "$dry" -eq 1 ] || rm -f docs/tasks/blocked/.gitkeep docs/tasks/blocked/.DS_Store  # the retired folder's leftovers
    for f in docs/tasks/blocked/*; do
        [ -f "$f" ] || continue
        dest="docs/tasks/backlog/${f##*/}"
        if [ "$dry" -eq 1 ]; then printf '  [DRY RUN] Would move %s → docs/tasks/backlog/\n' "$f"
        elif [ -e "$dest" ]; then printf '  ⚠ %s left in place: %s already exists\n' "$f" "$dest"
        else mkdir -p docs/tasks/backlog
            move_file "$f" "$dest" && printf '  ✓ Moved %s → docs/tasks/backlog/ (blocked/ is retired)\n' "$f"
        fi
    done
    [ "$dry" -eq 1 ] || rmdir docs/tasks/blocked 2>/dev/null || true
    return 0
}

# sprintbias_backlog_names -> " a.md b.md ": backlog/'s files now, for
# sprintbias_backlog_filed to compare against later.
sprintbias_backlog_names() {
    local f out=" "
    for f in docs/tasks/backlog/*.md; do if [ -f "$f" ]; then out="$out${f##*/} "; fi; done
    printf '%s' "$out"
}

# sprintbias_backlog_filed NAMES -> "#id title" for each backlog task absent
# from NAMES (sprintbias_backlog_names, taken earlier): the new problems a run
# filed. A decision task is left out; its held task's line names it.
sprintbias_backlog_filed() {
    local f
    for f in docs/tasks/backlog/*.md; do
        [ -f "$f" ] && sprintbias_is_task_name "${f##*/}" || continue
        case "$1" in *" ${f##*/} "*) continue ;; esac
        sprintbias_is_person_task "$f" && sprintbias_is_safety_hold "$f" && continue
        printf '#%s %s\n' "$(task_id "$f")" "$(task_title "$f")"
    done
    return 0
}

# sprintbias_hold_on_decision FILE QUESTION -> file an **Owner**: human decision task (Safety hold
# = QUESTION) in FILE's plan, add it to FILE's Depends on, mark FILE's open questions decided by
# it. Prints the id; returns 1 when none was made. FILE stays put.
sprintbias_hold_on_decision() {
    local file="$1" q="$2" id plan pfile dpath did deps title
    [ -f "$file" ] || return 1
    q="$(printf '%s' "$q" | tr '\r\n|' '  /' | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//')"
    [ -n "$q" ] || q="a call only you can make (see #$(task_id "$file"))"
    id="$(task_id "$file")"
    title="Decide for #$id: $q"
    [ "${#title}" -gt 72 ] && title="${title:0:69}..."
    dpath="$(sprintbias_new_task "$title")" || return 1
    did="$(task_id "$dpath")"
    plan="$(sprintbias_meta_value "$file" Plan | grep -oE '^[0-9]+' || true)"
    # No **Plan** field yet: the plan whose member list names FILE.
    [ -n "$plan" ] || plan="$(sprintbias_primary_plan_of "$id" 2>/dev/null || true)"
    python3 - "$dpath" "$id" "$q" "$(task_title "$file")" "$did" <<'PY' || return 1
import re, sys
path, tid, q, ttitle, did = sys.argv[1:6]
text = open(path, encoding="utf-8").read()
head = text.split("\n## ", 1)[0].rstrip("\n")
head = re.sub(r"(?m)^\*\*Dependents\*\*:.*$", f"**Dependents**: {tid}", head)
head = re.sub(r"(?m)^(\*\*Depends on\*\*:.*)$",
              lambda m: m.group(1) + f"\n**Owner**: human\n**Safety hold**: {q}", head, count=1)
body = f"""

## Problem

#{tid} ({ttitle}) waits on a decision only you can make:

{q}

## Done when (automated)

- [ ] Your answer is written under ## Decision; #{tid} reads it when it resumes

## Decision

<your answer>

## Notes

- Decided: person work, because the call changes the goal or the result and no reasonable default exists; its Safety hold keeps #{tid} in next/ until you answer, so nothing is built on a guess. Answered? ./sprint.sh ship --accept {did}
"""
open(path, "w", encoding="utf-8").write(head + body)
PY
    if [ -n "$plan" ] && pfile="$(sprintbias_pick_plan "$plan" 2>/dev/null)"; then
        sprintbias_plan_add_member "$pfile" "$did" "decision for #$id" >&2 || true
    fi
    deps="$(sprintbias_meta_value "$file" "Depends on" | tr -d '\r')"
    case "$deps" in ""|[Nn][Oo][Nn][Ee]) deps="$did" ;; *) deps="$deps, $did" ;; esac
    if ! _sprintbias_write_field "$file" "Depends on" "$deps"; then
        awk -v d="$did" '{ print } !ins && /^# / { print ""; print "**Depends on**: " d; ins = 1 }' \
            "$file" > "$file.dep.$$" && cat "$file.dep.$$" > "$file"
        rm -f "$file.dep.$$"
    fi
    python3 - "$file" "$did" <<'PY' || true
import re, sys
path, did = sys.argv[1:3]
text = open(path, encoding="utf-8").read()
heads = list(re.finditer(r"(?m)^### Questions for the developer[ \t]*\n", text))
if heads:
    s = heads[-1].end()
    m = re.search(r"(?m)^(## |### )", text[s:])
    e = s + m.start() if m else len(text)
    text = text[:s] + f"None — task is fully defined; the person's decision is held on #{did}.\n\n" + text[e:].lstrip("\n")
    open(path, "w", encoding="utf-8").write(text)
PY
    sprintbias_journal decision_filed task "${file##*/}" decision "$did" question "$q"
    printf '%s\n' "$did"
}

# sprintbias_person_tasks DIR [all] -> the person-only task files in DIR, in id
# order. With "all", every **Owner**: human task (a plan's human test too): what
# agents skip in a queue.
sprintbias_person_tasks() {
    local f
    [ -d "$1" ] || return 0
    while IFS= read -r f; do
        [ -n "$f" ] || continue
        if [ "${2:-}" = "all" ]; then
            sprintbias_is_human_task "$1/$f" && printf '%s\n' "$1/$f"
        else
            sprintbias_is_person_task "$1/$f" && printf '%s\n' "$1/$f"
        fi
    done <<EOF
$(ls -1 "$1" 2>/dev/null | grep -E '^[0-9]+-.+\.md$' | sort -t- -k1,1n)
EOF
    return 0
}

# sprintbias_plan_human_test PLAN_FILE -> path of the plan's human test (the
# first member that is one, see sprintbias_is_plan_human_test), or nothing. A
# person-only member is never the human test.
sprintbias_plan_human_test() {
    local mid path
    for mid in $(sprintbias_plan_member_ids "$1"); do
        path=$(sprintbias_task_path "$mid") || continue
        sprintbias_is_plan_human_test "$path" && { printf '%s' "$path"; return 0; }
    done
    return 0
}

# sprintbias_plan_person_steps PLAN_FILE -> one line per open person-only member, naming the
# step up front: 'You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID'.
# A Safety hold is a decision, named once under Needs you, so it gets no line here.
sprintbias_plan_person_steps() {
    local pid mid path
    pid=$(sprintbias_plan_file_id "$1")
    for mid in $(sprintbias_plan_member_ids "$1"); do
        path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        case "$path" in docs/tasks/done/*) continue ;; esac
        sprintbias_is_person_task "$path" && ! sprintbias_is_safety_hold "$path" || continue
        printf 'You need to do #%s %s before plan %s can close → ./sprint.sh ship --accept %s\n' \
            "$mid" "$(task_title "$path")" "${pid:-0}" "$mid"
    done
    return 0
}

# sprintbias_plan_close_steps PLAN_FILE [here] -> the numbered steps that close a review plan:
# human test, person tasks, product calls, approve. "here" ends on the prompt's answer.
sprintbias_plan_close_steps() {
    local plan="$1" pid ht n=0 mid path checks people="" files=() calls
    pid=$(basename "$plan" | grep -oE '^[0-9]+' || true)
    ht=$(sprintbias_plan_human_test "$plan")
    case "$ht" in docs/tasks/done/*) ht="" ;; esac
    files=("$plan")
    for mid in $(sprintbias_plan_member_ids "$plan"); do
        path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        # Signed-off members' calls were read at their own sign-off.
        case "$path" in docs/tasks/done/*) continue ;; esac
        files+=("$path")
        sprintbias_is_person_task "$path" \
            && people="$people       #$mid  $(task_title "$path")"$'\n'
    done
    if [ -n "$ht" ]; then
        n=$((n + 1))
        checks=$(grep -cE '^[[:space:]]*[-*] \[ \]' "$ht" 2>/dev/null || true)
        echo "  $n. Run the human test #$(task_id "$ht") (${checks:-0} open check(s)), top to bottom:"
        echo "       $ht"
        echo "     Write each failure as '- fail: <what you saw>' under its ## Results."
    fi
    if [ -n "$people" ]; then
        n=$((n + 1))
        echo "  $n. Do the step(s) only you can do; approving closes them with the plan:"
        printf '%s' "$people"
    fi
    calls=$(sprintbias_consequence_list "${files[@]}")
    if [ -n "$calls" ]; then
        n=$((n + 1))
        echo "  $n. Read what changes for people (each task's ### Decided says what it"
        echo "     replaces and why):"
        printf '%s\n' "$calls" | sprintbias_consequence_show "       "
        echo "     Change one: ./sprint.sh newtask \"<the change you want>\""
    fi
    n=$((n + 1))
    if [ "${2:-}" = "here" ]; then
        echo "  $n. Answer y below: every member moves to done/ and the plan retires into docs/history/."
    else
        echo "  $n. Approve:  ./sprint.sh ship plan:$pid"
        echo "     It asks once and, on y, closes every member"
        echo "     to done/ and retires the plan into docs/history/."
    fi
    [ -n "$ht" ] && echo "  Can't test yet? ./sprint.sh ship plan:$pid --test-later closes it now and keeps the test."
    return 0
}

# _sprintbias_items FILE signoff|assumed -> the ## Signoff (human) or ### Assumptions items, one
# per line, bullet and checkbox stripped, wrapped bullets joined.
_sprintbias_items() {
    awk -v mode="$2" '
        function flush() { if (cur != "") print cur; cur = "" }
        mode == "signoff" && /^## Signoff \(human\)[[:space:]]*$/ { cap = 1; next }
        mode == "assumed" && /^## Completed[[:space:]]*$/ { inc = 1; next }
        mode == "assumed" && inc && /^### Assumptions[[:space:]]*$/ { cap = 1; next }
        cap && /^#/ { flush(); exit }
        mode == "assumed" && /^## / { inc = 0 }
        !cap { next }
        incom { if (index($0, "-->")) incom = 0; next }
        {
            gsub(/<!--.*-->/, "")
            if (index($0, "<!--")) { sub(/<!--.*/, ""); incom = 1 }
            # Trailing spaces and a CRLF "\r" are dropped: an editor that
            # trims or converts on save must not make a check read as new.
            sub(/[[:space:]]+$/, "")
            if ($0 !~ /[^[:space:]]/) { flush(); next }
            # A bold line at the margin is a step line, never part of a check.
            if ($0 ~ /^\*\*[^*]/) { flush(); next }
            if ($0 ~ /^[[:space:]]*[-*][[:space:]]/) {
                flush(); line = $0
                sub(/^[[:space:]]*[-*][[:space:]]+(\[[ xX]\][[:space:]]*)?/, "", line)
                cur = line
            } else if (cur != "") {
                line = $0; sub(/^[[:space:]]+/, "", line); cur = cur " " line
            }
        }
        END { flush() }
    ' "$1" 2>/dev/null | { grep -E '[^[:space:]]' || true; }
}

# sprintbias_plan_files [ID] -> plan file paths in numeric id order, templates and id-less files
# skipped; a shared id lists both and names them on stderr. The one plan listing.
sprintbias_plan_files() {
    local want="${1:-}" f id list="" dups="" names tab
    tab=$(printf '\t')
    # Ids compare as sprintbias_id keys, so an oversized id never wraps onto another plan.
    if [ -n "$want" ]; then sprintbias_id "$want" || return 0; want="$_sb_tid"; fi
    for f in "$SPRINTBIAS_PLANS_DIR"/*.md; do
        [ -f "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        id=$(sprintbias_plan_file_id "$f")
        [[ "$id" =~ ^[0-9]+$ ]] || continue
        [ -z "$want" ] || [ "$id" = "$want" ] || continue
        list="$list$id$tab$f
"
    done
    [ -n "$list" ] || return 0
    list=$(printf '%s' "$list" | LC_ALL=C sort -t"$tab" -k1,1n -k2,2)
    # One warning per duplicated id, naming every file that carries it.
    dups=$(printf '%s\n' "$list" | awk -F'\t' '
        { n[$1]++; files[$1] = files[$1] (n[$1] > 1 ? " and " : "") $2; if (n[$1] == 1) order[++k] = $1 }
        END { for (i = 1; i <= k; i++) if (n[order[i]] > 1) print order[i] "\t" files[order[i]] }')
    if [ -n "$dups" ]; then
        while IFS="$tab" read -r id names; do
            echo "Plan id $id is on more than one file: $names. Give one a new id so each plan is named once." >&2
        done <<EOF
$dups
EOF
    fi
    printf '%s\n' "$list" | cut -f2-
}

# sprintbias_list_plans -> one line per plan for interactive pickers:
#   "  ID  Title  [STATUS]  done/total"
sprintbias_list_plans() {
    local f id title status rollup
    while IFS= read -r f; do
        [ -n "$f" ] || continue
        id=$(sprintbias_plan_file_id "$f")
        title=$(sprintbias_plan_title "$f")
        status=$(grep -m1 -E '^\*\*Status:\*\*' "$f" 2>/dev/null \
            | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')
        [ -n "$status" ] || status="(no status)"
        rollup=$(sprintbias_plan_member_rollup "$f")
        printf '  %s  %s  [%s]  %s done\n' "$id" "${title:-${f##*/}}" "$status" "$rollup"
    done <<EOF
$(sprintbias_plan_files)
EOF
}

# ── Project state (ID allocation) and templates ──────────────────────
# docs/sprintbias.state: KEY=value counters (TASK_ID, BUG_ID, PLAN_ID) and VERSION;
# a git conflict on it resolves to either side, as allocation reconciles with disk.

SPRINTBIAS_DOC_STATE="${SPRINTBIAS_DOC_STATE:-docs/sprintbias.state}"

# _sb_state_get KEY [STATE] -> KEY's value from the state file; 1 when absent.
_sb_state_get() {
    local line v="" found=1
    [ -f "${2:-$SPRINTBIAS_DOC_STATE}" ] || return 1
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in "$1="*) v="${line#"$1="}"; v="${v%$'\r'}"; found=0 ;; esac
    done < "${2:-$SPRINTBIAS_DOC_STATE}"
    [ "$found" = 0 ] || return 1
    printf '%s' "$v"
}

# alloc_id KEY [GLOB...] -> next id: max(the state file's KEY counter, highest GLOB
# prefix) + 1. A missing file, or a missing or non-numeric counter, heals: the
# counter is rebuilt from disk, written back, and one warning names it.
alloc_id() {
    local key="$1"; shift
    local highest disk=0 glob f base n
    highest="$(_sb_state_get "$key" 2>/dev/null || true)"
    for glob in "$@"; do
        for f in $glob; do
            [ -e "$f" ] || continue
            base=${f##*/}; n=${base%%-*}
            [[ "$n" =~ ^[0-9]+$ ]] && (( 10#$n > disk )) && disk=$((10#$n))
        done
    done
    if ! [[ "$highest" =~ ^[0-9]+$ ]]; then
        echo "⚠ $SPRINTBIAS_DOC_STATE had no valid $key; rebuilt it from the files on disk ($disk)." >&2
        bump_doc_state "$key" "$disk" || return 1
        highest=$disk
    fi
    (( disk > 10#$highest )) && highest=$disk
    printf '%s' "$((10#$highest + 1))"
}

# bump_doc_state KEY VALUE [STATE] -> set KEY=VALUE in the state file (append if missing;
# create the file when absent).
bump_doc_state() {
    local key="$1" value="$2" state="${3:-$SPRINTBIAS_DOC_STATE}"
    if [ ! -f "$state" ]; then
        mkdir -p "$(dirname "$state")" 2>/dev/null
        printf '# SprintBias project state: scripts keep these counters; the next id is the counter + 1.\n' > "$state" || return 1
    fi
    if grep -q "^${key}=" "$state" 2>/dev/null; then
        sed_inplace "s|^${key}=.*|${key}=${value}|" "$state"
    else
        printf '%s=%s\n' "$key" "$value" >> "$state"
    fi
}

# copy_template SRC DEST -> copy SRC to DEST (making its folder); on failure prints the cause
# to stderr and returns 1, so callers need only `|| exit 1`.
copy_template() {
    local src="$1" dest="$2"
    if [ ! -f "$src" ]; then
        echo -e "${RED}ERROR: Template file not found: $src${NC}" >&2
        return 1
    fi
    if ! mkdir -p "$(dirname "$dest")" 2>/dev/null; then
        echo -e "${RED}ERROR: Cannot create $(dirname "$dest") — read-only tree or permission denied${NC}" >&2
        return 1
    fi
    if ! cp "$src" "$dest" 2>/dev/null; then
        echo -e "${RED}ERROR: Cannot write $dest — read-only tree or permission denied${NC}" >&2
        return 1
    fi
}

# ── ID-allocation lock ───────────────────────────────────────────────
# mkdir mutex around alloc_id → create → bump_doc_state; an uncreatable or stale lock proceeds
# unlocked, never hangs. Released by an EXIT trap; sprintbias_unlock is idempotent.
SPRINTBIAS_LOCK_DIR=""
sprintbias_lock() {
    local lockdir tries=0 stole=0
    mkdir -p docs/tmp 2>/dev/null
    lockdir="docs/tmp/.sprint-alloc.lock"
    while ! mkdir "$lockdir" 2>/dev/null; do
        # A failed mkdir means "already held" only if the dir now exists;
        # otherwise the tree is unwritable — give up and proceed unlocked.
        [ -d "$lockdir" ] || return 0
        tries=$((tries + 1))
        if [ "$tries" -ge 50 ]; then           # ~5s held: assume a stale lock
            [ "$stole" = 1 ] && return 0        # already stole once — proceed
            rmdir "$lockdir" 2>/dev/null
            stole=1; tries=0
            continue
        fi
        sleep 0.1
    done
    SPRINTBIAS_LOCK_DIR="$lockdir"
    trap 'sprintbias_unlock' EXIT
    return 0
}

sprintbias_unlock() {
    [ -n "$SPRINTBIAS_LOCK_DIR" ] && rmdir "$SPRINTBIAS_LOCK_DIR" 2>/dev/null
    SPRINTBIAS_LOCK_DIR=""
}

# ── Provider profile loader ──────────────────────────────────────────
# Sources the provider profile that defines sprintbias_provider_exec().
# Profiles live in docs/sprintbias/cli/<provider>.sh.
sprintbias_load_profile() {
    local cli="${1:-$SPRINTBIAS_CLI}"
    SPRINTBIAS_CLI="$cli"

    local cli_dir="${_SPRINTBIAS_LIB_DIR}/cli"
    local profile="${cli_dir}/${cli}.sh"
    if [ -f "$profile" ]; then
        # shellcheck source=/dev/null
        source "$profile"
    else
        # shellcheck source=/dev/null
        source "${cli_dir}/default.sh"
    fi
}

# ── AI capability tier ───────────────────────────────────────────────
# sprintbias_ai_tier -> claude-code | grok-build | cursor | openai | generic, from PROVIDER, else
# the CLI name. Matrix: docs/sprintbias/guides/provider-capabilities.md.
sprintbias_ai_tier() {
    local _sb_tier
    _sprintbias_tier
    printf '%s' "$_sb_tier"
}

# _sprintbias_tier -> sets _sb_tier to what sprintbias_ai_tier prints, with no subshell.
_sprintbias_tier() {
    if [ -n "${SPRINTBIAS_PROVIDER:-}" ]; then
        _sb_tier="$SPRINTBIAS_PROVIDER"
        return 0
    fi
    case "$SPRINTBIAS_CLI" in
        claude)              _sb_tier='claude-code' ;;
        grok)                _sb_tier='grok-build' ;;
        cursor-agent|cursor) _sb_tier='cursor' ;;
        codex)               _sb_tier='openai' ;;
        *)                   _sb_tier='generic' ;;
    esac
}

# ── Orchestration-capable tiers ──────────────────────────────────────
# sprintbias_orchestration_capable -> true when emit mode fans out to native subagents.
sprintbias_orchestration_capable() {
    _sprintbias_tier; case "$_sb_tier" in
        claude-code|grok-build) return 0 ;;
        *) return 1 ;;
    esac
}

# ── Budget-capable tiers ─────────────────────────────────────────────
# sprintbias_budget_capable -> true when the CLI enforces a USD cap (claude: --max-budget-usd);
# callers omit --budget otherwise.
sprintbias_budget_capable() {
    _sprintbias_tier; case "$_sb_tier" in
        claude-code) return 0 ;;
        *) return 1 ;;
    esac
}

# sprintbias_subagent_type_for work|gate|chain -> the Grok subagent_type; general-purpose
# for all, since gate needs both edits and shell. Grok-only.
sprintbias_subagent_type_for() {
    printf 'general-purpose'
}

# "Launch a NEW subagent … for PURPOSE" fragment. $1 = purpose phrase (e.g. "<next-id>").
# Optional $2 = role for the Grok subagent_type (default: chain, the chat handoff).
sprintbias_subagent_spawn_phrase() {
    local purpose="$1" role="${2:-chain}"
    _sprintbias_tier; case "$_sb_tier" in
        grok-build)
            printf 'Launch a NEW subagent via spawn_subagent (subagent_type: %s) for %s' "$(sprintbias_subagent_type_for "$role")" "$purpose"
            ;;
        *)
            printf 'Launch a NEW subagent (Task tool) for %s' "$purpose"
            ;;
    esac
}

# sprintbias_subagent_own_fresh [ROLE] -> "its OWN fresh subagent (…)" for work and breaker prompts.
sprintbias_subagent_own_fresh() {
    local role="${1:-work}"
    _sprintbias_tier; case "$_sb_tier" in
        grok-build)
            printf 'its OWN fresh subagent (spawn_subagent, subagent_type: %s)' "$(sprintbias_subagent_type_for "$role")"
            ;;
        *)
            printf 'its OWN fresh subagent (Task tool)'
            ;;
    esac
}

# sprintbias_subagent_no_nest -> the tier-worded no-nesting rule for a spawned worker's own
# instruction (native nesting depth is one); never for a standalone prompt.
sprintbias_subagent_no_nest() {
    _sprintbias_tier; case "$_sb_tier" in
        grok-build)
            printf 'You are a worker, not an orchestrator: do the work yourself, in this session, with no spawn_subagent call — nesting depth is one, so a worker that re-spawns fails.'
            ;;
        *)
            printf 'You are a worker, not an orchestrator: do the work yourself, in this session, with no further subagents (Task tool).'
            ;;
    esac
}

# ── AI execution mode ────────────────────────────────────────────────
# Env vars confirmed set by real AI agent sessions. Detection reads them; _sprintbias_session
# strips them (plus CLAUDE_CODE_ENTRYPOINT) from the child CLI.
SPRINTBIAS_AGENT_MARKERS=(CLAUDECODE CLAUDE_CODE_SESSION_ID CURSOR_TRACE_ID CURSOR_SESSION_ID
    GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT)

# sprintbias_in_agent_session -> 0 inside an AI agent session (any marker set).
sprintbias_in_agent_session() {
    local v
    for v in "${SPRINTBIAS_AGENT_MARKERS[@]}"; do [ -n "${!v:-}" ] && return 0; done
    return 1
}

# sprintbias_ai_mode -> emit (print the prompt) | exec (run the CLI). SPRINTBIAS_MODE > config MODE
# > detect (agent session → emit; CLI present → exec; else emit). Cached per invocation.
_SPRINTBIAS_MODE_CACHE=""
sprintbias_ai_mode() {
    [ -n "$_SPRINTBIAS_MODE_CACHE" ] && { printf '%s' "$_SPRINTBIAS_MODE_CACHE"; return; }

    local m="${SPRINTBIAS_MODE:-$(sprintbias_cfg MODE)}"
    if [ -z "$m" ]; then
        if sprintbias_in_agent_session; then
            m="emit"
        elif command -v "$SPRINTBIAS_CLI" >/dev/null 2>&1; then
            m="exec"
        else
            m="emit"
        fi
    fi
    _SPRINTBIAS_MODE_CACHE="$m"
    printf '%s' "$m"
}

SPRINTBIAS_LAST_MODE=""

# Print the prompt (system prompt + user prompt + trailing positionals) for
# the surrounding agent to act on. Provider-only flags are consumed/ignored.
sprintbias_emit_prompt() {
    local prompt="" system_prompt=""
    local -a rest=()
    while [ $# -gt 0 ]; do
        case "$1" in
            -p)                     prompt="$2";        shift 2 ;;
            --append-system-prompt) system_prompt="$2"; shift 2 ;;
            --model|--max-turns|--tools|--permissions|--output-format|--budget|--name|--deny-commands)
                                    shift 2 ;;
            --skip-permissions)     shift ;;
            --)                     shift; rest+=("$@"); break ;;
            *)                      rest+=("$1"); shift ;;
        esac
    done

    printf '%s\n' "── SprintBias: run the following in this session ──────────────"
    [ -n "$system_prompt" ] && printf '%s\n\n' "$system_prompt"
    [ -n "$prompt" ] && printf '%s\n' "$prompt"
    [ ${#rest[@]} -gt 0 ] && printf '%s\n' "${rest[*]}"
    printf '%s\n' "─────────────────────────────────────────────────────────────"
    # work, plan start and ship (sprint.sh exports _SPRINTBIAS_TYPED) close with the step's own-process command.
    [ -n "${_SPRINTBIAS_TYPED:-}" ] || return 0
    command -v "$SPRINTBIAS_CLI" >/dev/null 2>&1 || { printf '%s\n' "▸ No AI CLI found ($SPRINTBIAS_CLI is not on PATH): install the CLI or pick another: ./sprint.sh config"; return 0; }
    printf '%s\n' "▸ Or run it as its own process and watch ./sprint.sh status: SPRINTBIAS_MODE=exec ./sprint.sh $_SPRINTBIAS_TYPED"
}

# sprintbias_announce_provider [CLI ARG…] — the one-line provider banner, once
# per process, before a long headless run: provider, tier, mode, the --model
# among ARG… and fast on|off. On stderr, and /dev/tty too when stderr is not one.
sprintbias_announce_provider() {
    [ -n "${_SPRINTBIAS_PROVIDER_ANNOUNCED:-}" ] && return 0
    _SPRINTBIAS_PROVIDER_ANNOUNCED=1
    local line model=""
    while [ $# -gt 0 ]; do [ "$1" = --model ] && { model="${2:-}"; break; }; shift; done
    line="▸ Provider: ${SPRINTBIAS_CLI:-?} ($(sprintbias_ai_tier)) · mode: $(sprintbias_ai_mode)"
    line="$line${model:+ · model: $model} · fast: $(sprintbias_fast_state)"
    printf '%s\n' "$line" >&2
    if [ ! -t 2 ] && { true >/dev/tty; } 2>/dev/null; then
        printf '%s\n' "$line" >/dev/tty 2>/dev/null || true
    fi
}

# ── Context handoff for every session ────────────────────────────────
# sprintbias_handoff_settings MARK LIMIT STEPS [SOURCE] -> inline --settings JSON whose hooks run
# handoff.py --hook-handoff, so a Claude session gets one note past its mark (rule 9).
sprintbias_handoff_settings() {
    python3 - "$1" "$2" "$3" "${4:-CREW_HANDOFF_TOKENS}" "$_SPRINTBIAS_LIB_DIR/scripts/handoff.py" <<'PY' 2>/dev/null
import json, shlex, sys
mark, limit, steps, source, helper = sys.argv[1:6]
q = shlex.quote
cmd = "[ -f %s ] && exit 0; python3 %s --hook-handoff %s %s %s %s; exit 0" % (
    q(mark), q(helper), q(mark), q(limit), q(steps), q(source))
hooks = [{"type": "command", "command": cmd}]
print(json.dumps({"hooks": {"PostToolUse": [{"matcher": "*", "hooks": hooks}],
                            "UserPromptSubmit": [{"hooks": hooks}]}}))
PY
}

# sprintbias_handoff_limit VALUE -> digits of a config token mark (0 = off, at most nine digits);
# empty or junk prints nothing, so the mark follows the window.
sprintbias_handoff_limit() {
    local v="$1"
    v="${v//$'\r'/}"; v="${v%%#*}"
    v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
    v="${v#[\"\']}"; v="${v%[\"\']}"
    case "$v" in ""|*[!0-9]*) return 0 ;; esac
    v="${v#"${v%%[!0]*}"}"
    [ "${#v}" -le 9 ] || v=999999999
    printf '%s' "${v:-0}"
}

# sprintbias_context_window MODEL -> 1000000 for [1m] or a listed 1M model, else 200000. List an
# id only with proof in docs/guides/provider-reality.md.
sprintbias_context_window() {
    case "$1" in
        *\[1m\]|*\[1M\]) printf 1000000 ;;
        opus|Opus|OPUS|claude-opus-5|claude-opus-5-*) printf 1000000 ;;
        *) printf 200000 ;;
    esac
}

# sprintbias_handoff_mark MODEL -> "LIMIT<tab>SOURCE": CREW_HANDOFF_TOKENS when a number
# (0 = off), else half of sprintbias_context_window.
sprintbias_handoff_mark() {
    local model="$1" limit win
    limit="$(sprintbias_handoff_limit "${CREW_HANDOFF_TOKENS:-$(sprintbias_cfg CREW_HANDOFF_TOKENS)}")"
    if [ -n "$limit" ]; then
        printf '%s\t%s' "$limit" "CREW_HANDOFF_TOKENS"
        return 0
    fi
    win="$(sprintbias_context_window "$model")"
    printf '%s\t%s' "$(( win / 2 ))" "half the ${win}-token context window of ${model:-the default model}"
}

# sprintbias_handoff_counted -> true for the claude-code tier on the claude profile with
# handoff.py and python3 present.
sprintbias_handoff_counted() {
    _sprintbias_tier; [ "$_sb_tier" = "claude-code" ] && [ "${SPRINTBIAS_CLI:-}" = claude ] \
        && [ -f "$_SPRINTBIAS_LIB_DIR/scripts/handoff.py" ] && command -v python3 >/dev/null 2>&1
}

# _sprintbias_handoff_prep ARGS... -> sets _SB_HANDOFF_ARGS (ARGS minus --handoff, --settings
# first when counted) and _SB_HANDOFF_MARK (a unique per-launch mark; the caller removes it).
_SB_HANDOFF_ARGS=(); _SB_HANDOFF_MARK=""
_sprintbias_handoff_prep() {
    local steps="" own=0 model="" limit src json
    _SB_HANDOFF_ARGS=(); _SB_HANDOFF_MARK=""
    while [ $# -gt 0 ]; do
        case "$1" in
            --handoff)  steps="${2:-}"; shift 2 || shift ;;
            --model)    model="${2:-}"; _SB_HANDOFF_ARGS+=("${@:1:2}"); shift 2 || shift ;;
            --settings) own=1; _SB_HANDOFF_ARGS+=("$1"); shift ;;
            --)         _SB_HANDOFF_ARGS+=("$@"); break ;;
            *)          _SB_HANDOFF_ARGS+=("$1"); shift ;;
        esac
    done
    [ "$own" -eq 0 ] && [ "$SPRINTBIAS_LAST_MODE" = "exec" ] || return 0
    sprintbias_handoff_counted || return 0
    IFS=$'\t' read -r limit src <<<"$(sprintbias_handoff_mark "$model")"
    [ "${limit:-0}" -gt 0 ] || return 0
    [ -n "$steps" ] || steps="stop at a safe point, write what is done, the next step and the open calls where the next session reads first, then name the command that starts the fresh session (DOCUMENTATION.md, rule 9)."
    _SB_HANDOFF_MARK="$(mktemp -u "${TMPDIR:-/tmp}/sprintbias-handoff.XXXXXXXX" 2>/dev/null)" || _SB_HANDOFF_MARK=""
    [ -n "$_SB_HANDOFF_MARK" ] || return 0
    json="$(sprintbias_handoff_settings "$_SB_HANDOFF_MARK" "$limit" "$steps" "$src")" || json=""
    if [ -z "$json" ]; then _SB_HANDOFF_MARK=""; return 0; fi
    _SB_HANDOFF_ARGS=(--settings "$json" ${_SB_HANDOFF_ARGS[@]+"${_SB_HANDOFF_ARGS[@]}"})
}

# sprintbias_handoff_steps work|batch|chat|plan FILE CMD -> the --handoff STEPS: where the handoff goes
# (FILE; batch: the member files) and the command that starts the fresh session. work and batch
# name the harness proof: the worker keeps **Tests** current and the landing runs them.
sprintbias_handoff_steps() {
    case "$1" in
        chat) printf "stop at a safe point and write what this conversation decided, the next step and the open calls under ## Notes in %s as a blockquote starting exactly '> **Context from chat (task %s):**' (replace an earlier one), then tell the person in one line to run %s in a fresh window." "$2" "$(task_id "$2")" "$3" ;;
        plan) printf "stop at a safe point and write what is done, the next step and the open calls into the plan file %s, where the next session reads first, then end your reply with one line naming the command that starts the fresh session: %s" "$2" "$3" ;;
        work) printf "stop at a safe point. With ## Done when items still open, split the task: finish the current item, keep **Tests** to what proves the finished items (the harness runs them as the proof when the task lands), then file the rest with ./sprint.sh newtask \"<what is left>\", give it **Parent**: %s, **Depends on**: %s, this task's **Plan**, the open Done when items word for word, this task's ## Grounding and **Status: READY** under ## Questions, move it to next/, write this task's ## Completed and end with the JSON result. With nothing finished yet, write what is done, the next step and the open calls under ## Notes in %s and leave it in doing/, then end your reply with one line naming the command that starts the fresh session: %s" "$(task_id "$2")" "$(task_id "$2")" "$2" "$3" ;;
        batch) printf "stop at a safe point. Give each finished task its ## Completed with every Done when item ticked (the harness runs its **Tests** as the proof when it lands). Of %s, write what is done, the next step and the open calls under ## Notes in each unfinished one and leave it in doing/, then end your reply with one line naming the command that starts the fresh session: %s" "$2" "$3" ;;
        *)    printf "stop at a safe point; land the task if it is done, otherwise write what is done, the next step and the open calls under ## Notes in %s and leave it in doing/, then end your reply with one line naming the command that starts the fresh session: %s" "$2" "$3" ;;
    esac
}

# _sprintbias_handoff_launch FN ARGS... -> run FN with the prepared args, then
# remove the launch's sent mark; returns FN's status.
_sprintbias_handoff_launch() {
    local fn="$1" rc=0 mark; shift
    _sprintbias_handoff_prep "$@"
    mark="$_SB_HANDOFF_MARK"
    "$fn" ${_SB_HANDOFF_ARGS[@]+"${_SB_HANDOFF_ARGS[@]}"} || rc=$?
    [ -n "$mark" ] && rm -f "$mark" 2>/dev/null
    return "$rc"
}

# sprintbias_run ARGS... -> run an AI request in emit or exec mode (profile args plus --handoff).
# Fast mode leads with --skip-permissions. Each exec session is journaled.
sprintbias_run() {
    sprintbias_announce_provider "$@"
    sprintbias_fast_on && set -- --skip-permissions "$@"
    SPRINTBIAS_LAST_MODE="$(sprintbias_ai_mode)"
    if [ "$SPRINTBIAS_LAST_MODE" = "emit" ]; then
        _sprintbias_handoff_launch sprintbias_emit_prompt "$@"
        return 0
    fi
    local rc=0
    SPRINTBIAS_EXEC_STOP="" SPRINTBIAS_EXEC_SESSION=""
    _sprintbias_session exec sprintbias_provider_exec "$@" || rc=$?
    _sprintbias_continue "$rc" "$@"
}

# _sprintbias_continue RC ARGS... -> a pass stopped at its --max-turns (SPRINTBIAS_EXEC_STOP) gets up to two
# `continue` passes (its session resumed via SPRINTBIAS_PROVIDER_RESUME, else a fresh pass told its edits stand),
# then a ⚠ line naming the work left. Returns the last pass's status; 1 if it exited 0 still at the limit.
_sprintbias_continue() {
    local rc="$1" n=0 turns=0 prompt="" have_p=0 a cmd next="" skip
    shift
    for a in "$@"; do
        [ "$next" = p ] && prompt="$a"
        next=""
        case "$a" in --max-turns) turns=1 ;; -p) have_p=1; next=p ;; esac
    done
    [ "$turns" -eq 1 ] && [ "$have_p" -eq 1 ] || return "$rc"
    cmd="${0##*/}"; cmd="${cmd%.sh}"
    while [ "${SPRINTBIAS_EXEC_STOP:-}" = max_turns ] && [ "$n" -lt 2 ]; do
        n=$((n + 1))
        local -a args=()
        if [ "${SPRINTBIAS_PROVIDER_RESUME:-0}" = 1 ] && [ -n "${SPRINTBIAS_EXEC_SESSION:-}" ]; then
            args=(--resume-session "$SPRINTBIAS_EXEC_SESSION")
            next="You reached your turn limit before finishing. Your edits so far stand in the files. Continue from where you stopped and finish the job; the original instructions and output requirements still apply."
        else
            next="An earlier pass at this job stopped at its turn limit. Its edits stand in the files: read them, keep that work, and finish the job.

$prompt"
        fi
        skip=0
        for a in "$@"; do
            if [ "$skip" -eq 1 ]; then skip=0
            elif [ "$a" = -p ]; then args+=(-p "$next"); skip=1
            else args+=("$a"); fi
        done
        echo "▸ $cmd: ${SPRINTBIAS_SESSION_TASK:-the pass} hit its turn limit; continuing ($n/2)…" >&2
        rc=0
        SPRINTBIAS_EXEC_STOP="" SPRINTBIAS_EXEC_SESSION=""
        SPRINTBIAS_SESSION_STEP=continue _sprintbias_session exec sprintbias_provider_exec "${args[@]}" || rc=$?
    done
    if [ "${SPRINTBIAS_EXEC_STOP:-}" = max_turns ]; then
        echo "⚠ $cmd stopped at its turn limit after 2 continuations: ${SPRINTBIAS_SESSION_TASK:-its remaining work}; the next run picks it up" >&2
        # Unfinished work is a failed pass on every provider (Grok exits 0 at the limit).
        [ "$rc" -ne 0 ] || rc=1
    fi
    return "$rc"
}

# The stream filter behind sprintbias_stream_filter and work's pulse (python3 -c; no single quotes).
IFS= read -r -d '' _SPRINTBIAS_STREAM_FILTER_PY <<'PY' || true
import json, os, sys
EDITS = ("Edit", "Write", "MultiEdit", "NotebookEdit", "search_replace", "write", "edit_file", "write_file")
SHELLS = ("Bash", "bash", "run_terminal_command", "run_terminal_cmd")
def step(b):
    name, inp = b.get("name", ""), b.get("input")
    inp = inp if isinstance(inp, dict) else {}
    if name in EDITS:
        f = inp.get("file_path") or inp.get("path") or inp.get("target_file") or inp.get("notebook_path")
        return "edited %s" % os.path.basename(str(f)) if f else "edited a file"
    words = " ".join(str(inp.get("description") or "").split())
    return "ran: " + words if name in SHELLS and words else ""
def show(e):
    t = e.get("type")
    if t == "assistant":
        for b in (e.get("message") or {}).get("content") or []:
            if not isinstance(b, dict):
                continue
            out = ""
            if b.get("type") == "tool_use":
                out = step(b)
            elif b.get("type") == "text":
                out = " ".join(str(b.get("text") or "").split())
                out = out[:200] + "..." if len(out) > 200 else out
            if out:
                print("  " + out)
    elif t == "result":
        secs = int(float(e.get("duration_ms") or 0) / 1000)
        print("  == %s: %s turns, %dm %02ds, $%.2f" % (
            e.get("subtype", "?"), e.get("num_turns", "?"),
            secs // 60, secs % 60, float(e.get("total_cost_usd") or 0)))
# One odd event (a field of an unexpected type) skips that event only.
def run(lines):
    for line in lines:
        line = line.rstrip("\n")
        if not line:
            continue
        try:
            e = json.loads(line)
        except ValueError:
            print("  ! " + line)
            continue
        if isinstance(e, dict):
            try:
                show(e)
            except (AttributeError, TypeError, ValueError):
                pass
if len(sys.argv) < 4:
    run(sys.stdin)
    sys.exit(0)
# Pulse: the whole lines LOG gained since OFFSET (from 0 when the log shrank; a half-written
# last line waits); prints the next offset, then the last three plain lines, each PREFIX + line
# cut to 100 characters (97 and "...").
import io
path, off, prefix = sys.argv[1], int(sys.argv[2] or 0), sys.argv[3]
size = os.path.getsize(path) if os.path.isfile(path) else off
off, data = (0 if size < off else off), b""
if size > off:
    with open(path, "rb") as f:
        f.seek(off)
        data = f.read(size - off)
cut = data.rfind(b"\n") + 1
buf = io.StringIO()
real, sys.stdout = sys.stdout, buf
run(data[:cut].decode("utf-8", "replace").splitlines())
sys.stdout = real
said = [l.lstrip(" ") for l in buf.getvalue().splitlines()]
said = [prefix + l for l in said if l][-3:]
out = [str(off + cut)] + [(l[:97] + "...") if len(l) > 100 else l for l in said]
sys.stdout.buffer.write(("\n".join(out) + "\n").encode("utf-8"))
PY

# sprintbias_stream_filter [LOG OFFSET PREFIX] -> stream-json on stdin as plain indented lines (words,
# edited <file>, ran: <description>, == result, ! non-JSON); without python3, cat. Pulse form: LOG's
# whole lines from byte OFFSET; prints the next offset, then the last three as PREFIX + line, cut to 100.
sprintbias_stream_filter() {
    if command -v python3 >/dev/null 2>&1; then
        python3 -u -c "$_SPRINTBIAS_STREAM_FILTER_PY" "$@" || { [ $# -gt 0 ] || cat; }
    else
        cat
    fi
}

# sprintbias_interactive_ok -> true when a live session is possible: exec mode, a profile with
# SPRINTBIAS_PROVIDER_INTERACTIVE=1, and stdin and stdout both TTYs. The one test for it.
sprintbias_interactive_ok() {
    [ "$(sprintbias_ai_mode)" = "exec" ]                        || return 1
    [ "${SPRINTBIAS_PROVIDER_INTERACTIVE:-0}" = 1 ]             || return 1
    declare -F sprintbias_provider_interactive >/dev/null 2>&1 || return 1
    [ -t 0 ] && [ -t 1 ]
}

# sprintbias_tty -> the real pty slave path (/dev/ttysNN, /dev/pts/N), else /dev/tty; nested
# TUIs wedge on /dev/tty, so open stdin with  … <>"$(sprintbias_tty)"
sprintbias_tty() {
    local t
    if t=$(tty 2>/dev/null) && [ -n "$t" ] && [ -c "$t" ]; then
        printf '%s' "$t"
        return 0
    fi
    # stdin may already be non-tty (redirected or drained by an earlier
    # headless CLI). Resolve via this process's controlling terminal — ps
    # reports ttysNN / pts/N without the /dev/ prefix on macOS and Linux.
    t=$(ps -p $$ -o tty= 2>/dev/null | tr -d ' ')
    case "$t" in
        ""|\?) printf '%s' /dev/tty ;;
        /*)
            if [ -c "$t" ]; then printf '%s' "$t"
            else printf '%s' /dev/tty
            fi
            ;;
        *)
            if [ -c "/dev/$t" ]; then printf '%s' "/dev/$t"
            else printf '%s' /dev/tty
            fi
            ;;
    esac
}

# sprintbias_run_interactive ARGS... -> like sprintbias_run, but a live conversation in exec mode
# when sprintbias_interactive_ok (else one-shot); emit is the same as sprintbias_run.
sprintbias_run_interactive() {
    sprintbias_announce_provider "$@"
    sprintbias_fast_on && set -- --skip-permissions "$@"
    SPRINTBIAS_LAST_MODE="$(sprintbias_ai_mode)"
    if [ "$SPRINTBIAS_LAST_MODE" = "emit" ]; then
        _sprintbias_handoff_launch sprintbias_emit_prompt "$@"
        return 0
    fi
    if sprintbias_interactive_ok; then
        _sprintbias_session interactive sprintbias_provider_interactive "$@"
    else
        _sprintbias_session exec sprintbias_provider_exec "$@"
    fi
}

# sprintbias_session_result [TOKENS] [FIELD...] -> parse the last fenced JSON object in
# SPRINTBIAS_RUN_VERDICT_TEXT; sets SPRINTBIAS_RESULT_{VERDICT,SUMMARY,FIELDS}. A missing or
# off-TOKENS verdict leaves VERDICT empty (skipped). Returns 0.
sprintbias_session_result() {
    local v k i
    SPRINTBIAS_RESULT_VERDICT="" SPRINTBIAS_RESULT_SUMMARY="" SPRINTBIAS_RESULT_FIELDS=()
    if [ "$_SB_PICK_ON" = 1 ] && [ "$_SB_PICK_SRC" == "${SPRINTBIAS_RUN_VERDICT_TEXT:-}" ]; then
        # The profile already picked this text's result in its one read.
        _sprintbias_pick_word_ok "${1:-}" || return 0
        SPRINTBIAS_RESULT_VERDICT="$_SB_PICK_WORD"
        shift || true
        for k in summary "$@"; do
            v=""
            for ((i = 0; i < ${#_SB_PICK_KEYS[@]}; i++)); do
                [ "${_SB_PICK_KEYS[$i]}" == "$k" ] && v="${_SB_PICK_VALS[$i]}"
            done
            if [ "$k" = summary ]; then SPRINTBIAS_RESULT_SUMMARY="$v"; else SPRINTBIAS_RESULT_FIELDS+=("$v"); fi
        done
        return 0
    fi
    {
        IFS= read -r -d '' SPRINTBIAS_RESULT_VERDICT
        IFS= read -r -d '' SPRINTBIAS_RESULT_SUMMARY
        while IFS= read -r -d '' v; do SPRINTBIAS_RESULT_FIELDS+=("$v"); done
    } < <(printf '%s' "${SPRINTBIAS_RUN_VERDICT_TEXT:-}" \
            | python3 "$_SPRINTBIAS_LIB_DIR/scripts/session-result.py" "$@" 2>/dev/null) || true
}

# sprintbias_result_contract TOKENS [FIELDS] -> the output contract a deciding
# step's prompt ends with: one fenced JSON result (build.md ## Session result).
sprintbias_result_contract() {
    local words="${1//|/, }"
    printf 'End your final message with one fenced JSON result as its last block:\n'
    printf '```json\n{"verdict": "%s", "summary": "<one plain sentence>"%s}\n```\n' "${1%%|*}" "${2:+, $2}"
    printf 'verdict is one of: %s.\n' "$words"
}

# The JSON result a profile picked in its one read, for sprintbias_session_result: _SB_PICK_WORD
# (empty for none), _SB_PICK_KEYS/_VALS, _SB_PICK_SRC (its final message). sprintbias_pick_start
# WORD opens it; sprintbias_pick_add KEY VALUE adds a field.
_SB_PICK_ON=0 _SB_PICK_SRC="" _SB_PICK_WORD=""; _SB_PICK_KEYS=(); _SB_PICK_VALS=()
sprintbias_pick_start() {
    _SB_PICK_ON=1 _SB_PICK_WORD="$1" _SB_PICK_SRC="${SPRINTBIAS_RUN_VERDICT_TEXT:-}"
    _SB_PICK_KEYS=() _SB_PICK_VALS=()
}
sprintbias_pick_add() { _SB_PICK_KEYS+=("$1"); _SB_PICK_VALS+=("$2"); }

# _sprintbias_read_fields -> sets SPRINTBIAS_RUN_OUTCOME, _TURNS, _COST, _VERDICT_TEXT and the
# picked JSON result from emit()'s NUL-separated read on stdin (result_pick.py).
_sprintbias_read_fields() {
    local k v
    IFS= read -r -d '' SPRINTBIAS_RUN_OUTCOME || return 0
    IFS= read -r -d '' SPRINTBIAS_RUN_TURNS || return 0
    IFS= read -r -d '' SPRINTBIAS_RUN_COST || return 0
    IFS= read -r -d '' SPRINTBIAS_RUN_VERDICT_TEXT || return 0
    IFS= read -r -d '' k || return 0
    [ "$k" != - ] || k=""
    sprintbias_pick_start "$k"
    while IFS= read -r -d '' k && IFS= read -r -d '' v; do sprintbias_pick_add "$k" "$v"; done
    return 0
}

# _sprintbias_read_run PY LOG [ARG…] -> runs PY after _SPRINTBIAS_RESULT_PICK_PY on LOG in one
# python3 start; PY ends in emit() (result_pick.py), read by _sprintbias_read_fields. A failed
# start leaves the fields empty. emit() also saves the read for sprintbias_interpret_run.
_sprintbias_read_run() {
    local py="$1"
    shift
    _sprintbias_read_fields < <(python3 -c "$_SPRINTBIAS_RESULT_PICK_PY
$py" "$@")
}

# _sprintbias_pick_word_ok WORDS -> true when _SB_PICK_WORD is set and in WORDS (|-separated,
# any case; empty accepts any word).
_sprintbias_pick_word_ok() {
    local ok=1 restore
    [ -n "$_SB_PICK_WORD" ] || return 1
    [ -n "$1" ] || return 0
    restore="$(shopt -p nocasematch)"
    shopt -s nocasematch
    case "|$1|" in *"|$_SB_PICK_WORD|"*) ok=0 ;; esac
    eval "$restore"
    return "$ok"
}

# _sprintbias_read_forget LOG — drop LOG's saved read (sprintbias_interpret_run).
_sprintbias_read_forget() {
    case "$1" in */*) rm -f "${1%/*}/.read-${1##*/}" ;; *) rm -f ".read-$1" ;; esac 2>/dev/null || true
}

# sprintbias_interpret_run LOG [rc] -> sets SPRINTBIAS_RUN_OUTCOME (finished | max_turns | budget | no_start
# | error), _VERDICT_TEXT, _TURNS, _COST via profile_interpret_run. emit() saves the read beside LOG
# (.read-<name>, keyed by size and rc); a later read, in any process, loads it without python3.

sprintbias_interpret_run() {
    local size="" key="" side rc=0 k=""
    if [ -s "$1" ]; then size="$(wc -c < "$1" 2>/dev/null)" || size=""; size="${size//[!0-9]/}"; fi
    case "$1" in */*) side="${1%/*}/.read-${1##*/}" ;; *) side=".read-$1" ;; esac
    _SB_PICK_ON=0 _SB_PICK_WORD=""; _SB_PICK_KEYS=(); _SB_PICK_VALS=()
    if [ -n "$size" ]; then
        key="$size:${2:-0}"
        if [ -s "$side" ] && ! [ "$1" -nt "$side" ]; then
            { IFS= read -r -d '' k && [ "$k" == "$key" ] && _sprintbias_read_fields; } < "$side" 2>/dev/null || true
            [ "$k" == "$key" ] && [ -n "${SPRINTBIAS_RUN_OUTCOME:-}" ] && return 0
        fi
    else
        _sprintbias_read_forget "$1"
    fi
    SB_READ_SIDE="${key:+$side}" SB_READ_KEY="$key" profile_interpret_run "$1" "${2:-}" || rc=$?
    return "$rc"
}

# _SPRINTBIAS_RESULT_PICK_PY: scripts/result_pick.py, the shared last-result pick the cli/ profiles
# embed. A lib.sh copied without scripts/ (a test fixture) loads without it.
[ ! -f "$_SPRINTBIAS_LIB_DIR/scripts/result_pick.py" ] ||
    IFS= read -r -d '' _SPRINTBIAS_RESULT_PICK_PY < "$_SPRINTBIAS_LIB_DIR/scripts/result_pick.py" || true

# ── Auto-load on source ─────────────────────────────────────────────
# Precedence: SPRINTBIAS_* env → legacy SPRINTMD_* env → config → built-in default.
SPRINTBIAS_CLI="${SPRINTBIAS_CLI:-${SPRINTMD_CLI:-$_SBC_CLI}}"
: "${SPRINTBIAS_CLI:=claude}"

# Capability tier. Empty is fine — sprintbias_ai_tier infers it from the CLI.
SPRINTBIAS_PROVIDER="${SPRINTBIAS_PROVIDER:-${SPRINTMD_PROVIDER:-$_SBC_PROVIDER}}"

# Budgets: empty or 0 = no cap. _sprintbias_budget NAME VALUE -> sets SPRINTBIAS_NAME to the USD
# amount (5, "5.00", $5, trailing comment, CRLF); anything else warns once and runs uncapped.
_sprintbias_budget() {
    local name="$1" v="$2"
    v="${v//$'\r'/}"
    v="${v%%#*}"
    v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
    v="${v#[\"\']}"; v="${v%[\"\']}"
    v="${v#\$}"; v="${v#"${v%%[![:space:]]*}"}"
    if [ -z "$v" ] || [[ "$v" =~ ^0*(\.0*)?$ ]]; then
        v=""
    elif ! [[ "$v" =~ ^([0-9]+\.?[0-9]*|\.[0-9]+)$ ]]; then
        case " ${_SPRINTBIAS_BUDGET_WARNED:-} " in
            *" $name "*) ;;
            *) echo "⚠ $name=$2 is not a dollar amount (e.g. $name=5.00); running with no cap" >&2
               export _SPRINTBIAS_BUDGET_WARNED="${_SPRINTBIAS_BUDGET_WARNED:-} $name" ;;
        esac
        v=""
    fi
    printf -v "SPRINTBIAS_$name" '%s' "$v"
}
_sprintbias_budget BUDGET_WORK "${SPRINTBIAS_BUDGET_WORK-$_SBC_BUDGET_WORK}"
_sprintbias_budget BUDGET_AUDIT "${SPRINTBIAS_BUDGET_AUDIT-$_SBC_BUDGET_AUDIT}"
_sprintbias_budget BUDGET_BREAK "${SPRINTBIAS_BUDGET_BREAK-$_SBC_BUDGET_BREAK}"

# _sprintbias_break_cap VALUE DEFAULT MIN -> VALUE when a whole number >= MIN, else DEFAULT
# (config forms: trailing comment, quotes, spaces, CRLF).
_sprintbias_break_cap() {
    local v="${1%%#*}"
    v="${v//[\"\' $'\t'$'\r']/}"
    case "$v" in ''|*[!0-9]*) printf '%s' "$2"; return 0 ;; esac
    while [ "${v#0}" != "$v" ]; do v="${v#0}"; done; v="${v:-0}"
    [ "${#v}" -le 9 ] && [ "$v" -ge "$3" ] && { printf '%s' "$v"; return 0; }
    printf '%s' "$2"
}
SPRINTBIAS_BREAK_MAX_TURNS="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_MAX_TURNS:-$_SBC_BREAK_MAX_TURNS}" 50 1)"
SPRINTBIAS_BREAK_TIMEOUT="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_TIMEOUT:-$_SBC_BREAK_TIMEOUT}" 2400 0)"
SPRINTBIAS_WORK_TIMEOUT="$(_sprintbias_break_cap "${SPRINTBIAS_WORK_TIMEOUT:-$_SBC_WORK_TIMEOUT}" 7200 0)"

# Load provider profile (defines sprintbias_provider_exec)
sprintbias_load_profile "$SPRINTBIAS_CLI"
