#!/usr/bin/env bash
# Test: work's cleanup of tool shells and its forced KILL (split from
# test-work-landing.sh so each runs under a minute).
#
#   6. A tool shell in its own session that leaves /bin/sleep behind (hidden
#      on macOS) is stopped through the shell prefix's group record,
#      sequential and parallel; another session's look-alike survives, and a
#      prefix the person set still runs (#639). A run nested in another run's
#      tool shell, from the same framework copy or another, runs each tool
#      command once, records it in both runs and keeps the person's prefix
#      (#665). The forced KILL (#658) reaches only a pid whose start time
#      still matches (a ps shim fakes a reused pid, which survives), reads
#      start times in one ps call before TERM and one before KILL, and
#      returns 0 for no, one, many and gone pids under set -euo pipefail.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-tools.sh ==="

echo "Test 6: tool shells and the forced KILL leave nothing behind (#639, #665, #658)"
export SPRINTBIAS_KILL_GRACE=1
# A tool command's leftover with nothing visible tying it to the run (#639):
# the stub's tool shell leads its own session and backgrounds /bin/sleep,
# whose environment macOS hides. The shell prefix records the shell's process
# group, and the cleanup stops that group. A look-alike sleep another session
# started just before the run (so as young as the run's own) survives.
TOOL="600.639$$"; OUTSIDE="600.6390$$"
tool_left() { pgrep -f "sleep $1\$" 2>/dev/null || true; }
# "own" is --jobs 1 with a shell prefix the person set: it still runs, inside.
for jobs in 1 2 own; do
    setup
    task next 200; [ "$jobs" = 2 ] && task next 300
    pfx=""; lbl="--jobs $jobs"
    if [ "$jobs" = own ]; then
        lbl="own prefix"
        pfx="$SANDBOX/my-prefix"
        printf '#!/bin/bash\necho ran >> "%s/prefix-ran"\nexec /bin/bash -c "$@"\n' "$SANDBOX" > "$pfx"
        chmod +x "$pfx"
    fi
    python3 -c 'import os, sys
if os.fork() == 0:
    os.setsid(); os.execv("/bin/sleep", ["/bin/sleep", sys.argv[1]])' "$OUTSIDE" </dev/null >/dev/null 2>&1
    mkdir -p "$SANDBOX/tmp"
    out="$(TMPDIR="$SANDBOX/tmp" STUB_TOOL="$TOOL" SPRINTBIAS_PROGRESS_SECS=0 \
        CLAUDE_CODE_SHELL_PREFIX="$pfx" run_work --jobs "${jobs/own/1}")"
    [ "$jobs" = own ] && is "tool shell, own prefix: the person's prefix ran the command" \
        "$(cat "$SANDBOX/prefix-ran" 2>/dev/null)" "ran"
    has "tool shell, $lbl: work printed its summary" "$out" "▸ Done:"
    is  "tool shell, $lbl: the stub's tool command ran" "$(test -f "$SANDBOX/docs/tmp/stub-calls" && echo ran)" "ran"
    is  "tool shell, $lbl: no /bin/sleep left from the run" "$(tool_left "$TOOL")" ""
    [ -n "$(tool_left "$OUTSIDE")" ] && ok "tool shell, $lbl: another session's look-alike sleep survives" \
        || bad "tool shell, $lbl: another session's look-alike sleep was stopped"
    is  "tool shell, $lbl: no group record left behind" \
        "$(find "$SANDBOX/tmp" -name 'sbgroups.*' 2>/dev/null | grep -c . || true)" "0"
    pkill -KILL -f "sleep $TOOL\$" 2>/dev/null || true
    pkill -KILL -f "sleep $OUTSIDE\$" 2>/dev/null || true
done

# The person's own prefix at a path with a space runs as one program, as
# Claude Code runs it outside a run; command quoting and exit code pass through.
spc="$(mktemp -d)/my dir"; mkdir -p "$spc"
printf '#!/bin/bash\necho "pfx:$#"\nexec /bin/bash -c "$1"\n' > "$spc/pfx"
chmod +x "$spc/pfx"
rc=0; out="$(SPRINTBIAS_USER_SHELL_PREFIX="$spc/pfx" SPRINTBIAS_RUN_GROUPS="" \
    bash "$SB_SRC/docs/sprintbias/scripts/tool-shell.sh" 'echo "a  b"; exit 4' 2>&1)" || rc=$?
is "tool shell, own prefix at a path with a space runs the command" "$out" "pfx:1
a  b"
is "tool shell, own prefix at a path with a space keeps the exit code" "$rc" "4"
rm -rf "$(dirname "$spc")"

# A run nested inside another run's tool shell (#665): the outer run marks
# its shell (sprintbias_mark_env) and runs one tool command, which starts an
# inner run from the same framework copy ("same") or another one ("other":
# a separate clone, a test project), and the inner run's tool command leaves
# /bin/sleep behind. Each tool command runs once, the inner group lands in
# both runs' records, and the outer cleanup stops the sleep. "own" is "other"
# with a prefix the person set before the outer run: it runs once around each
# tool command, never a framework hook in its place. A broken chain hangs, so
# each case is bounded.
# bounded SECS CMD… — CMD, stopped (with everything under the sandbox) after
# SECS; returns 124 then.
bounded() {
    local s="$1" p i; shift
    "$@" & p=$!
    for i in $(seq 1 $((s * 10))); do
        kill -0 "$p" 2>/dev/null || { wait "$p"; return; }
        sleep 0.1
    done
    pkill -KILL -f "$SANDBOX" 2>/dev/null || true
    kill -KILL "$p" 2>/dev/null || true
    wait "$p" 2>/dev/null || true
    return 124
}
NEST="600.665$$"
for how in same other own; do
    setup
    lbl="tool shell, nested ($how)"
    inner="$SB_SRC/docs/sprintbias"
    if [ "$how" != same ]; then
        inner="$SANDBOX/copy/docs/sprintbias"
        mkdir -p "$inner/scripts"
        cp "$SB_SRC/docs/sprintbias/lib.sh" "$inner/"
        cp "$SB_SRC/docs/sprintbias/scripts/tool-shell.sh" "$inner/scripts/"
    fi
    pfx=""
    if [ "$how" = own ]; then
        pfx="$SANDBOX/my-prefix"
        printf '#!/bin/bash\necho "$1" >> "%s/prefix-ran"\nexec /bin/bash -c "$@"\n' "$SANDBOX" > "$pfx"
        chmod +x "$pfx"
    fi
    mkdir -p "$SANDBOX/tmp"
    # tool CMD — one tool command the way Claude Code runs it: the prefix as
    # the leader of a new session, the command as one argument.
    cat > "$SANDBOX/tool" <<'EOF'
# shellcheck disable=SC2086
python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' \
    ${CLAUDE_CODE_SHELL_PREFIX:-/bin/bash -c} "$1" </dev/null >/dev/null 2>&1
EOF
    # The inner tool command: count the run, note its group, leave a sleep.
    printf 'echo ran >> "%s/ran"\nps -o pgid= -p $$ | tr -d " " > "%s/inner-group"\n/bin/sleep %s </dev/null >/dev/null 2>&1 &\n' \
        "$SANDBOX" "$SANDBOX" "$NEST" > "$SANDBOX/inner-tool.sh"
    # The inner run, started by the outer run's tool command.
    printf 'source "%s/lib.sh"\nsprintbias_run_mark; m="$_sb_mark"; echo "$m" > "%s/inner-mark"\nsprintbias_mark_env "$m"\nsource "%s/tool" "bash %s/inner-tool.sh"\n' \
        "$inner" "$SANDBOX" "$SANDBOX" "$SANDBOX" > "$SANDBOX/inner-run.sh"
    rc=0
    bounded 15 env TMPDIR="$SANDBOX/tmp" CLAUDE_CODE_SHELL_PREFIX="$pfx" bash -c '
        source "$1/docs/sprintbias/lib.sh"; S="$2"
        sprintbias_run_mark; m="$_sb_mark"
        ( sprintbias_mark_env "$m"; source "$S/tool" "bash $S/inner-run.sh" )
        _sprintbias_groups_file "$m"; cp "$_sb_gfile" "$S/outer-groups" 2>/dev/null
        _sprintbias_groups_file "$(cat "$S/inner-mark")"; cp "$_sb_gfile" "$S/inner-groups" 2>/dev/null
        sprintbias_kill_marked "$m"
        rm -f "$_sb_gfile"' _ "$REPO" "$SANDBOX" \
        </dev/null >/dev/null 2>&1 || rc=$?
    is  "$lbl: the run returns" "$rc" "0"
    is  "$lbl: the inner tool command ran exactly once" "$(cat "$SANDBOX/ran" 2>/dev/null)" "ran"
    g="$(cat "$SANDBOX/inner-group" 2>/dev/null || true)"
    [ -n "$g" ] && grep -qx "$g" "$SANDBOX/inner-groups" 2>/dev/null \
        && ok "$lbl: the inner group is in the inner run's record" \
        || bad "$lbl: the inner group is missing from the inner run's record"
    [ -n "$g" ] && grep -qx "$g" "$SANDBOX/outer-groups" 2>/dev/null \
        && ok "$lbl: the inner group is in the outer run's record" \
        || bad "$lbl: the inner group is missing from the outer run's record"
    is  "$lbl: the outer cleanup stopped the inner command's /bin/sleep" "$(tool_left "$NEST")" ""
    if [ "$how" = own ]; then
        is "$lbl: the person's prefix ran once around the inner command" \
            "$(grep -c 'inner-tool.sh' "$SANDBOX/prefix-ran" 2>/dev/null || true)" "1"
        is "$lbl: the person's prefix ran once around the outer command" \
            "$(grep -c 'inner-run.sh' "$SANDBOX/prefix-ran" 2>/dev/null || true)" "1"
    fi
    pkill -KILL -f "sleep $NEST\$" 2>/dev/null || true
done

# A recorded group whose pgid another program took after the tool command
# ended (a long run wraps the pid space): the hook records the leader's start
# time, and the cleanup leaves a group whose live leader started later alone.
setup; mkdir -p "$SANDBOX/tmp"; REUSE="600.6391$$"
rc=0
env -u SPRINTBIAS_USER_SHELL_PREFIX -u SPRINTBIAS_RUN_GROUPS TMPDIR="$SANDBOX/tmp" bash -c '
    source "$1/docs/sprintbias/lib.sh"; sprintbias_run_mark; m="$_sb_mark"
    ( sprintbias_mark_env "$m"; python3 -c "import os, sys; os.setsid(); os.execv(sys.argv[1], sys.argv[1:])" \
        "$CLAUDE_CODE_SHELL_PREFIX" true </dev/null )
    _sprintbias_groups_file "$m"; f="$_sb_gfile"; old="$(grep -E "^[0-9]+\$" "$f" | head -1)"
    [ -n "$old" ] && grep -q "^#$old [A-Z]" "$f" || exit 3
    sleep 1.1
    python3 -c "import os, sys
if os.fork() == 0: os.setsid(); os.execv(\"/bin/sleep\", [\"/bin/sleep\", sys.argv[1]])" "$2" </dev/null
    sleep 0.3; o="$(pgrep -f "sleep $2\$")"
    sed -i.bak "s/^$old\$/$o/; s/^#$old /#$o /" "$f"
    sprintbias_kill_marked "$m"' _ "$REPO" "$REUSE" </dev/null >/dev/null 2>&1 || rc=$?
is "tool shell, reused pgid: the hook recorded the group with its start time" "$rc" "0"
[ -n "$(tool_left "$REUSE")" ] && ok "tool shell, reused pgid: a program that took a recorded pgid survives" \
    || bad "tool shell, reused pgid: a program that took a recorded pgid was stopped"
pkill -KILL -f "sleep $REUSE\$" 2>/dev/null || true

# The forced KILL reaches only what is still the run's (#658): start times are
# read once before TERM and once before KILL, one ps call each for the whole
# set; a pid whose start time changed (reused) is left alone. A ps shim logs
# each call and, for KILLREUSE_PID, shows a later start time on its second
# lstart read.
KT="sbt658-$$"
setup
KREAL_PS="$(command -v ps)"
mkdir -p "$SANDBOX/kshim"
cat > "$SANDBOX/kshim/ps" <<SHIMEOF
#!/usr/bin/env bash
log="$SANDBOX/kps-log"
case "\$*" in
  *lstart*) echo lstart >> "\$log"
            n="\$(grep -c '^lstart\$' "\$log")"
            "$KREAL_PS" "\$@" | awk -v n="\$n" -v r="\${KILLREUSE_PID:-}" \
                '\$1 == r && n > 1 {sub(/[0-9]+[ \t]*\$/, "1999")} {print}' ;;
  *) echo other >> "\$log"; exec "$KREAL_PS" "\$@" ;;
esac
SHIMEOF
chmod +x "$SANDBOX/kshim/ps"
# ktree N — a bash parent with N TERM-ignoring children; prints the parent pid.
ktree() {
    KT="$KT" bash -c 'for _i in $(seq 1 "$1"); do
        python3 -c "import signal, time; signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(60)" "$KT" &
    done; wait' _ "$1" </dev/null >/dev/null 2>&1 &
    local p=$!
    for _i in $(seq 1 50); do [ "$(pgrep -f "$KT" | wc -l | tr -d ' ')" -ge "$1" ] && break; sleep 0.1; done
    echo "$p"
}
# kt PID… — sprintbias_kill_tree under set -euo pipefail and the shim.
kt() {
    : > "$SANDBOX/kps-log"
    PATH="$SANDBOX/kshim:$PATH" bash -c 'set -euo pipefail
        source "$0/docs/sprintbias/lib.sh"; sprintbias_kill_tree "$@"; echo rc=$?' "$REPO" "$@"
}
is  "kill, empty: no pid returns 0" "$(kt)" "rc=0"
is  "…with no ps call" "$(grep -c . "$SANDBOX/kps-log" || true)" "0"
p="$(ktree 1)"; kid="$(pgrep -f "$KT")"
is  "kill, one: a TERM-ignoring pid returns 0" "$(kt "$kid")" "rc=0"
is  "…and is stopped by the KILL" "$(pgrep -f "$KT" || true)" ""
wait "$p" 2>/dev/null || true
p="$(ktree 4)"
is  "kill, many: a tree of a parent and four TERM-ignoring children returns 0" "$(kt "$p")" "rc=0"
is  "…and every one is stopped" "$(pgrep -f "$KT" || true)" ""
is  "…start times read twice in all, one ps call each for five pids" "$(grep -c '^lstart$' "$SANDBOX/kps-log")" "2"
n="$(grep -c '^other$' "$SANDBOX/kps-log" || true)"
[ "$n" -le $((SPRINTBIAS_KILL_GRACE * 5 + 1)) ] && ok "…liveness read once per tick, not per pid ($n calls)" \
    || bad "…liveness read $n times, more than one per tick"
wait "$p" 2>/dev/null || true
p="$(ktree 2)"; reuse="$(pgrep -f "$KT" | head -1)"
is  "kill, reused pid: returns 0" "$(KILLREUSE_PID="$reuse" kt "$p")" "rc=0"
is  "…the pid whose start time changed survives the KILL" "$(pgrep -f "$KT" | tr '\n' ' ')" "$reuse "
pkill -KILL -f "$KT" 2>/dev/null || true
wait "$p" 2>/dev/null || true
gone="$(bash -c 'echo $$')"
is  "kill, gone pid: a pid with no process returns 0" "$(kt "$gone")" "rc=0"
unset SPRINTBIAS_KILL_GRACE

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
