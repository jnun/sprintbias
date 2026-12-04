#!/usr/bin/env bash
# Test: work's run cleanup, time limits and landing path.
#
#   6. Nothing a run started outlives it (task 629): a stub CLI starts long
#      background children (plain, TERM-ignoring, in its own session) and
#      none is left once work ends, for a clean exit, a crash exit and Ctrl-C
#      to work, in the breaker, and in each parallel slot. Each step's cleanup
#      is cheap (#648): a one-task run reads the user's whole process list's
#      environment at most twice on macOS (a ps shim counts it), a step's
#      leftover is gone before the next step, and empty, one, many and
#      malformed marks each read right. A tool shell in its own session that
#      leaves /bin/sleep behind (hidden on macOS) is stopped through the shell
#      prefix's group record, sequential and parallel; another session's
#      look-alike survives, and a prefix the person set still runs (#639).
#      A run nested in another run's tool shell, from the same framework copy
#      or another, runs each tool command once, records it in both runs and
#      keeps the person's prefix (#665).
#      The forced KILL (#658) reaches only a pid whose start time still
#      matches (a ps shim fakes a reused pid, which survives), reads start
#      times in one ps call before TERM and one before KILL, and returns 0
#      for no, one, many and gone pids under set -euo pipefail.
#   7. WORK_TIMEOUT (task 636): a session past the limit is stopped with its
#      whole tree, work prints one line naming the limit, and the task lands by
#      what it wrote (review/ with passing Tests, else doing/ failed, timed
#      out); an empty value reads 7200, 0 turns the limit off, a malformed
#      value reads 7200.
#   8. One landing path (task 634): a finished task's steps run in a fixed
#      order (proof, checks, breaker), each printing one
#      pass / findings / skipped line in one format, sequential and parallel;
#      a step that hangs is stopped at BREAK_TIMEOUT with what it started and
#      one that crashes reads skipped, and the task lands in review/ either way.
#      No per-task audit (#685): no Audit step line prints, and `work --audit`
#      stops as an unknown flag.
#   9. The attempt limit is silence on the stream (task 649, Claude profile, a
#      stub `claude` on PATH): an attempt that keeps sending events runs past
#      SPRINTBIAS_ATTEMPT_TIMEOUT and lands in one attempt; one that goes
#      silent is stopped near the limit with nothing left behind, the retry
#      line names the silence, and the --resume attempt finishes; a gap under
#      the limit is never stopped (each event resets the clock); 0 is off.
#  10. C-locale mark matches (#687 breaker): under LC_ALL=C, STEPRE finds each
#      step mark and the old multibyte bracket misses; the Linux guide names
#      the C/POSIX locale class; product code holds no live multibyte mark
#      bracket.
#  11. Retired blocked/ (task 715): a decision, a budget stop, a new problem.
#  12. The worker's JSON result routes its landing (#694): REVIEW with no
#      ## Completed writes one from the summary; DECISION with no decision
#      ## Outcome writes one and holds the task on the person's decision task;
#      a missing or malformed result (no fence, a fence that is not JSON, no
#      verdict, an unknown word, two fences with the last not a result) gets
#      one resume asking for it, then doing/ stamped incomplete, even after
#      ## Completed; a task proven into review/ lands with no result, and the
#      journal records the missing result.
#  13. The Files landing step (#774): between Proof and Checks, one line
#      compares ### Files changed with Touching, Uses and Tests (a folder or
#      partial path covers what it holds); extras read findings and the task
#      still lands; shared files and the task's own file never count; no
#      list, or nothing declared, prints no Files line.
#
# Resume and stall (Tests 1–5) live in test-work-resume.sh.
#
# Sandboxed in a temp dir with a stub CLI (the default profile, Test 9 the
# Claude profile); no live AI.
# Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$REPO/docs/sprintbias/scripts/work.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

SANDBOX=""
BG="sbt629-$$"   # marker in every background child the stub starts (test 6)
cleanup() {
    pkill -KILL -f "$BG" 2>/dev/null || true
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    return 0
}
trap cleanup EXIT

# setup — an empty board and a stub CLI. The stub logs each task id it is
# asked to work (in order) and finishes it per STUB_<id> (default done):
#   done   — ## Completed with a proof line
#   silent — ends clean, writes nothing
#   proven — ## Completed with a proof line, then moves itself to review/
# STUB_RES is the raw result text (default: REVIEW once ## Completed is written,
# DECISION once a decision ## Outcome is, else none).
#   crash  — exits 3
#   slow   — backdates its own file, then takes 3 s (a task this run holds)
#   hang   — waits 60 s in the foreground (a session Ctrl-C stops)
# STUB_TOOL=SECS runs a tool command that leaves `/bin/sleep SECS` behind (test 6).
# STUB_BG=MARK first starts three 120 s background children whose arguments
# carry MARK: one plain, one that ignores TERM, one in its own session (the
# way a CLI's tool shell detaches), in the worker's call or, with
# STUB_BG_IN=break, in the breaker's. A breaker call writes a **Breaker**:
# line and ends clean; STUB_BREAK=crash makes it exit 3 instead, exit:N exit N.
setup() {
    cleanup
    SANDBOX=$(mktemp -d)
    # This machine's config.local (FAST, model pins) must not reach work.sh.
    unset SPRINTBIAS_FAST
    # Each case is an outermost run: a run this suite itself runs inside
    # (a worker's proof) must not hand it its saved prefix.
    unset SPRINTBIAS_USER_SHELL_PREFIX
    export SPRINTBIAS_CONFIG_LOCAL_FILE="$SANDBOX/no-config.local"
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,backlog,done} "$SANDBOX/docs/tmp"
    cat > "$SANDBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
f="${f#Task file: }"
id="$(basename "$f")"; id="${id%%-*}"
case "$prompt" in
  *"You are the breaker"*) call=break ;;
  *) call=work ;;
esac
if [ -n "${STUB_BG:-}" ] && [ "$call" = "${STUB_BG_IN:-work}" ]; then
  python3 -c 'import time; time.sleep(120)' "$STUB_BG-plain" </dev/null >/dev/null 2>&1 &
  python3 -c 'import signal, time; signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(120)' \
    "$STUB_BG-noterm" </dev/null >/dev/null 2>&1 &
  python3 -c 'import os, time
if os.fork() == 0:
    os.setsid(); time.sleep(120)' "$STUB_BG-session" </dev/null >/dev/null 2>&1
  : > docs/tmp/stub-bg-ready
fi
# STUB_TOOL=SECS runs one tool command the way Claude Code does: a shell that
# leads its own session, started through CLAUDE_CODE_SHELL_PREFIX when set,
# backgrounds `/bin/sleep SECS` (an Apple binary on macOS) and exits.
if [ -n "${STUB_TOOL:-}" ] && [ "$call" = work ]; then
  # shellcheck disable=SC2086
  python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' \
    ${CLAUDE_CODE_SHELL_PREFIX:-/bin/bash -c} "/bin/sleep $STUB_TOOL </dev/null >/dev/null 2>&1 &" \
    </dev/null >/dev/null 2>&1
fi
if [ "$call" = break ]; then
  case "${STUB_BREAK:-}" in crash) exit 3 ;; exit:*) exit "${STUB_BREAK#exit:}" ;; esac
  [ -f "$f" ] && printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed · 2026-10-10 · nothing broke\n' >> "$f"
  . "$STUB_LIB" --stub; stub_end CLEAN "" cases=1 fixed=0 filed=0
  exit 0
fi
echo "$id $f" >> docs/tmp/stub-calls
case "$(eval "printf '%s' \"\${STUB_$id:-done}\"")" in
  done)   printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  crash)  exit 3 ;;
  hang)   python3 -c 'import time; time.sleep(60)' "${STUB_BG:-sbt629}-fg" ;;
  # barehang — ## Completed with no proof line, then hangs (a WORK_TIMEOUT stop).
  barehang) printf '\n## Completed\n\n**Summary**: built it.\n' >> "$f"
            python3 -c 'import time; time.sleep(60)' "${STUB_BG:-sbt629}-fg" ;;
  slow)   touch -t 202601010000 "$f"; sleep 3; printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  # files — ## Completed with a Files changed list and a proof line.
  files)  : > t.sh; printf '\n## Completed\n\n### Files changed\nt.sh\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  # list — ## Completed with a ### Files changed list naming STUB_LIST (#774).
  list)   printf '\n## Completed\n\n### Files changed\n' >> "$f"
          for p in $STUB_LIST; do printf -- '- %s\n' "$p" >> "$f"; done
          printf '\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  silent) ;;
  proven) printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"; mv "$f" docs/tasks/review/ ;;
  # decision — the worker meets a call only the person can make (task 715).
  decision) printf '\n## Outcome\n**Result**: decision\n**Reason**: Which vendor, A or B?\n' >> "$f" ;;
  # newproblem — files a new problem to backlog/ while working, then lands.
  newproblem) printf '# Task 801: Login times out on slow links\n\n**From plan**: 3\n\n## Problem\n\nX\n' > docs/tasks/backlog/801-login-times-out.md
              printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  # bare:N — ## Completed with no proof line (work's proof runs its **Tests**),
  # then exit N.
  bare:*)  printf '\n## Completed\n\n**Summary**: built it.\n' >> "$f"; brc="${STUB_200#*:}" ;;
esac
# The JSON result: STUB_RES (the raw result text) when set; else REVIEW once
# ## Completed is written, DECISION once a decision ## Outcome is.
if [ -z "${STUB_RES+x}" ]; then
  STUB_RES=""
  if grep -qs '^## Completed' "$f"; then STUB_RES=$'```json\n{"verdict": "REVIEW", "summary": "did it"}\n```'
  elif grep -qs '^\*\*Result\*\*: decision' "$f"; then STUB_RES=$'```json\n{"verdict": "DECISION", "summary": "Which vendor, A or B?"}\n```'; fi
fi
. "$STUB_LIB" --stub; stub_result --raw "$STUB_RES"
exit "${brc:-0}"
STUBEOF
    chmod +x "$SANDBOX/stub-cli"
}
task() {  # DIR ID [OUTCOME_RESULT]
    local f="$SANDBOX/docs/tasks/$1/$2-item.md"
    printf '# Task %s: Item %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$2" "$2" > "$f"
    [ -z "${3:-}" ] || printf '\n## Outcome\n**Result**: %s\n**Reason**: earlier run\n**At**: 2026-10-01\n' "$3" >> "$f"
}
run_work() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_BREAK="${T_BREAK:-off}" bash "$WORK" "$@" 2>&1) || true
}
calls() { cat "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
where() {  # ID -> the folder its file sits in
    local d
    for d in next doing review backlog done; do
        [ -f "$SANDBOX/docs/tasks/$d/$1-item.md" ] && { printf '%s' "$d"; return; }
    done
}

mktests() {  # a passing and a failing test script under the sandbox test root
    mkdir -p "$SANDBOX/docs/tests"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t-pass.sh"
    printf '#!/usr/bin/env bash\necho "boom: case 2 broke"\nexit 1\n' > "$SANDBOX/docs/tests/t-fail.sh"
}

echo "=== test-work-landing.sh ==="

echo "Test 6: nothing a run started outlives it (#629)"
export SPRINTBIAS_KILL_GRACE=1
left() { pgrep -fl "$BG" 2>/dev/null | grep -v pgrep || true; }
# macOS shows a process's environment (the run mark) for every program but
# Apple's own; the stub's children are python3, so check that one is shown.
bg_seen() {
    [ -r /proc/self/environ ] && return 0
    SBT629_PROBE=1 python3 -c 'import time; time.sleep(5)' & local p=$!
    sleep 0.3
    local seen=1
    ps -E -ww -o command= -p "$p" 2>/dev/null | grep -q 'SBT629_PROBE=1' && seen=0
    { kill "$p"; wait "$p"; } 2>/dev/null || true
    return "$seen"
}
if ! bg_seen; then
    echo "  SKIP: this system hides python3's environment from ps, so the stub's children carry no visible mark"
else
    for c in done crash; do
        setup
        task next 200
        out="$(STUB_BG="$BG" STUB_200=$c run_work)"
        has "$c exit: work printed its summary" "$out" "▸ Done:"
        is  "$c exit: no background child left" "$(left)" ""
    done
    pkill -KILL -f "$BG" 2>/dev/null || true

    # Ctrl-C: the terminal sends INT to work's whole foreground group.
    setup
    task next 200
    set -m
    (cd "$SANDBOX" && exec env SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_BREAK=off STUB_BG="$BG" STUB_200=hang bash "$WORK" </dev/null > "$SANDBOX/ctrl-c.out" 2>&1) &
    wp=$!
    set +m
    for _i in $(seq 1 100); do [ -f "$SANDBOX/docs/tmp/stub-bg-ready" ] && break; sleep 0.1; done
    sleep 0.3
    t0=$SECONDS
    kill -INT -- -"$wp" 2>/dev/null || true
    wait "$wp" 2>/dev/null || true
    out="$(cat "$SANDBOX/ctrl-c.out")"
    has "Ctrl-C: work says it was interrupted" "$out" "▸ Interrupted"
    is  "Ctrl-C: no background child left, the session's own command included" "$(left)" ""
    is  "Ctrl-C: the stub CLI is gone" "$(pgrep -f "$SANDBOX/stub-cli" || true)" ""
    [ $((SECONDS - t0)) -lt 20 ] && ok "Ctrl-C: work ends at once, not when the session would" \
        || bad "Ctrl-C: work took $((SECONDS - t0))s to end"
    is  "Ctrl-C: the task stays in doing/" "$(where 200)" "doing"
    pkill -KILL -f "$BG" 2>/dev/null || true

    setup
    task next 200
    out="$(T_BREAK=on STUB_BG="$BG" STUB_BG_IN=break run_work)"
    has "breaker: it ran" "$(cat "$SANDBOX/docs/tasks/review/200-item.md" 2>/dev/null)" "**Breaker**: 1 cases tried · 0 fixed · 0 filed · 2026-10-10"
    is  "breaker: no background child left" "$(left)" ""
    pkill -KILL -f "$BG" 2>/dev/null || true

    for c in done crash; do
        setup
        task next 200; task next 300
        out="$(STUB_BG="$BG" STUB_200=$c SPRINTBIAS_PROGRESS_SECS=0 run_work --jobs 2)"
        has "parallel, $c exit: both slots ran" "$(calls | cut -d' ' -f1 | sort | tr '\n' ' ')" "200 300"
        is  "parallel, $c exit: no background child left" "$(left)" ""
        pkill -KILL -f "$BG" 2>/dev/null || true
    done
    setup
    task next 200; task next 300
    out="$(T_BREAK=on STUB_BG="$BG" STUB_BG_IN=break SPRINTBIAS_PROGRESS_SECS=0 run_work --jobs 2)"
    has "parallel breaker: it ran" "$(cat "$SANDBOX/docs/tasks/review/300-item.md" 2>/dev/null)" "**Breaker**: 1 cases tried · 0 fixed · 0 filed · 2026-10-10"
    is  "parallel breaker: no background child left" "$(left)" ""
    pkill -KILL -f "$BG" 2>/dev/null || true

    # Ctrl-C and TERM to `work --jobs 2`, both slots hanging with children
    # that ignore TERM: SIG to the group (a terminal) or to work's pid alone.
    for how in "INT group" "INT pid" "TERM pid"; do
        sig="${how% *}"; to="${how#* }"
        setup
        task next 200; task next 300
        set -m
        (cd "$SANDBOX" && exec env SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
            SPRINTBIAS_BREAK=off SPRINTBIAS_PROGRESS_SECS=0 STUB_BG="$BG" STUB_200=hang STUB_300=hang \
            bash "$WORK" --jobs 2 </dev/null > "$SANDBOX/ctrl-c.out" 2>&1) &
        wp=$!
        set +m
        for _i in $(seq 1 150); do
            [ "$(pgrep -f "$BG-noterm" 2>/dev/null | wc -l | tr -d ' ')" -ge 2 ] && break; sleep 0.1
        done
        sleep 0.5
        t0=$SECONDS
        if [ "$to" = group ]; then kill -"$sig" -- -"$wp" 2>/dev/null || true
        else kill -"$sig" "$wp" 2>/dev/null || true; fi
        rc=0; wait "$wp" 2>/dev/null || rc=$?
        out="$(cat "$SANDBOX/ctrl-c.out")"
        is  "parallel $how: work exits 130" "$rc" "130"
        has "parallel $how: work says it was interrupted" "$out" "▸ Interrupted"
        has "parallel $how: work prints its closing line" "$out" "In-progress tasks left"
        is  "parallel $how: no background child left" "$(left)" ""
        is  "parallel $how: no stub CLI left" "$(pgrep -f "$SANDBOX/stub-cli" || true)" ""
        [ $((SECONDS - t0)) -lt 20 ] && ok "parallel $how: work ends at once" \
            || bad "parallel $how: work took $((SECONDS - t0))s to end"
        is  "parallel $how: both tasks stay in doing/" "$(where 200) $(where 300)" "doing doing"
        pkill -KILL -f "$BG" 2>/dev/null || true
    done

    # The cleanup after each step is cheap (#648): a mark carries its start
    # time, so a scan reads the environment of the processes started since
    # (ps -E -p LIST), never the user's whole list (ps -E without -p). A ps
    # shim on PATH logs each environment read: "full" or "part".
    REAL_PS="$(command -v ps)"
    psshim() {
        mkdir -p "$SANDBOX/shim"; : > "$SANDBOX/ps-log"
        cat > "$SANDBOX/shim/ps" <<SHIMEOF
#!/usr/bin/env bash
e=0 p=0
for a in "\$@"; do case "\$a" in -E) e=1 ;; -p) p=1 ;; esac; done
[ \$e = 1 ] && { [ \$p = 1 ] && echo part || echo full; } >> "$SANDBOX/ps-log"
exec "$REAL_PS" "\$@"
SHIMEOF
        chmod +x "$SANDBOX/shim/ps"
    }
    nps() { grep -c "^$1\$" "$SANDBOX/ps-log" || true; }
    # marked MARK — _sprintbias_marked_pids under the shim, pids space-joined.
    marked() {
        PATH="$SANDBOX/shim:$PATH" bash -c 'source "$1/docs/sprintbias/lib.sh"
            _sprintbias_marked_pids "$2" | sort -n | tr "\n" " "' _ "$REPO" "$1"
    }
    # spawn MARK N — N marked sleepers, each in its own session (left the
    # step's group and session); prints their pids, space-joined.
    spawn() {
        ( export "$1=1"
          for _k in $(seq 1 "$2"); do
              python3 -c 'import os, sys, time
pid = os.fork()
if pid:
    print(pid)
else:
    os.dup2(os.open(os.devnull, os.O_WRONLY), 1); os.setsid(); time.sleep(60)' "$BG-left"
          done ) </dev/null | sort -n | tr '\n' ' '
    }
    mkmark() { bash -c 'source "$1/docs/sprintbias/lib.sh"; sprintbias_run_mark' _ "$REPO"; }

    if [ ! -r /proc/self/environ ]; then
        setup; psshim
        task next 200
        out="$(PATH="$SANDBOX/shim:$PATH" STUB_BG="$BG" run_work)"
        is  "one-task run: the task lands" "$(where 200)" "review"
        [ "$(nps full)" -le 2 ] && ok "one-task run: at most 2 whole-list environment reads ($(nps full))" \
            || bad "one-task run: $(nps full) whole-list environment reads, at most 2"
        [ "$(nps part)" -ge 1 ] && ok "…the shim saw the step scans ($(nps part) narrowed)" \
            || bad "…the shim saw no ps -E call (is it on PATH?)"
        is  "…and still nothing is left" "$(left)" ""
        pkill -KILL -f "$BG" 2>/dev/null || true

        setup; psshim
        m="$(mkmark)"
        is  "empty: a step that starts nothing finds nothing" "$(marked "$m")" ""
        is  "…with no whole-list read" "$(nps full)" "0"
        m="$(mkmark)"; want="$(spawn "$m" 1)"
        is  "one: the one leftover is found" "$(marked "$m")" "$want"
        m="$(mkmark)"; want="$(spawn "$m" 6)"
        is  "many: all six leftovers from one step are found" "$(marked "$m")" "$want"
        is  "…still with no whole-list read" "$(nps full)" "0"
        pkill -KILL -f "$BG" 2>/dev/null || true
        : > "$SANDBOX/ps-log"
        is  "malformed: a mark with a '-' is ignored" "$(marked "SPRINTBIAS_RUN_$(date +%s)_a-b")" ""
        is  "…with no ps read at all" "$(grep -c . "$SANDBOX/ps-log" || true)" "0"
        is  "malformed: a mark with a space is ignored" "$(marked "SPRINTBIAS_RUN_1 2")" ""
        is  "…with no ps read at all" "$(grep -c . "$SANDBOX/ps-log" || true)" "0"
        m="SPRINTBIAS_RUN_old$$x"; want="$(spawn "$m" 1)"
        is  "neighbor: a mark with no start time still finds its process" "$(marked "$m")" "$want"
        is  "…by the whole-list read" "$(nps full)" "1"
        pkill -KILL -f "$BG" 2>/dev/null || true
    else
        echo "  SKIP: the ps -E count is macOS-only (Linux reads /proc)"
    fi

    # A step's leftover is stopped before the next step starts: the proof
    # step runs the task's **Tests**, which records what of the worker's is
    # still running.
    setup
    mkdir -p "$SANDBOX/docs/tests"
    printf '#!/usr/bin/env bash\npgrep -f "%s" | grep -c . > docs/tmp/at-proof || true\nexit 0\n' "$BG" \
        > "$SANDBOX/docs/tests/t-left.sh"
    task next 200
    printf '\n**Tests**: docs/tests/t-left.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
    out="$(STUB_BG="$BG" STUB_200="bare:0" run_work)"
    is  "between steps: the proof step ran" "$(test -f "$SANDBOX/docs/tmp/at-proof" && echo ran)" "ran"
    is  "…and the worker's leftovers (own session too) were gone before it" \
        "$(cat "$SANDBOX/docs/tmp/at-proof" 2>/dev/null)" "0"
    is  "…the task lands" "$(where 200)" "review"
    pkill -KILL -f "$BG" 2>/dev/null || true
fi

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
    bash "$REPO/docs/sprintbias/scripts/tool-shell.sh" 'echo "a  b"; exit 4' 2>&1)" || rc=$?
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
    inner="$REPO/docs/sprintbias"
    if [ "$how" != same ]; then
        inner="$SANDBOX/copy/docs/sprintbias"
        mkdir -p "$inner/scripts"
        cp "$REPO/docs/sprintbias/lib.sh" "$inner/"
        cp "$REPO/docs/sprintbias/scripts/tool-shell.sh" "$inner/scripts/"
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
    printf 'source "%s/lib.sh"\nm="$(sprintbias_run_mark)"; echo "$m" > "%s/inner-mark"\nsprintbias_mark_env "$m"\nsource "%s/tool" "bash %s/inner-tool.sh"\n' \
        "$inner" "$SANDBOX" "$SANDBOX" "$SANDBOX" > "$SANDBOX/inner-run.sh"
    rc=0
    bounded 15 env TMPDIR="$SANDBOX/tmp" CLAUDE_CODE_SHELL_PREFIX="$pfx" bash -c '
        source "$1/docs/sprintbias/lib.sh"; S="$2"
        m="$(sprintbias_run_mark)"
        ( sprintbias_mark_env "$m"; source "$S/tool" "bash $S/inner-run.sh" )
        cp "$(_sprintbias_groups_file "$m")" "$S/outer-groups" 2>/dev/null
        cp "$(_sprintbias_groups_file "$(cat "$S/inner-mark")")" "$S/inner-groups" 2>/dev/null
        sprintbias_kill_marked "$m"
        rm -f "$(_sprintbias_groups_file "$(cat "$S/inner-mark")")"' _ "$REPO" "$SANDBOX" \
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
    source "$1/docs/sprintbias/lib.sh"; m="$(sprintbias_run_mark)"
    ( sprintbias_mark_env "$m"; python3 -c "import os, sys; os.setsid(); os.execv(sys.argv[1], sys.argv[1:])" \
        "$CLAUDE_CODE_SHELL_PREFIX" true </dev/null )
    f="$(_sprintbias_groups_file "$m")"; old="$(grep -E "^[0-9]+\$" "$f" | head -1)"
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

echo "Test 7: a session past WORK_TIMEOUT is stopped and lands by what it wrote (#636)"
export SPRINTBIAS_KILL_GRACE=1
TO="sbt636-$$"
setup
task next 200; task next 300
t0=$SECONDS
out="$(STUB_BG="$TO" STUB_200=hang SPRINTBIAS_WORK_TIMEOUT=2 run_work)"
f="$SANDBOX/docs/tasks/doing/200-item.md"
[ $((SECONDS - t0)) -lt 30 ] && ok "timeout: work ends at the limit, not when the session would" \
    || bad "timeout: work took $((SECONDS - t0))s"
is  "timeout: the session's tree is gone" "$(pgrep -f "$TO" || true)" ""
is  "timeout: the stub CLI is gone" "$(pgrep -f "$SANDBOX/stub-cli" || true)" ""
is  "timeout: one line names the limit" \
    "$(grep -c '#200 timed out (WORK_TIMEOUT 2s) and was stopped' <<<"$out")" "1"
is  "timeout, no ## Completed: stays in doing/" "$(where 200)" "doing"
has "…stamped failed" "$(cat "$f")" "**Result**: failed"
has "…Outcome names the limit" "$(cat "$f")" "**Reason**: timed out (WORK_TIMEOUT 2s)"
has "…next step resumes it" "$out" "./sprint.sh work 200"
is  "…the queue stops" "$(where 300)" "next"
pkill -KILL -f "$TO" 2>/dev/null || true

setup; mktests
task next 200
printf '\n**Tests**: docs/tests/t-pass.sh\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
out="$(STUB_BG="$TO" STUB_200=barehang SPRINTBIAS_WORK_TIMEOUT=2 run_work)"
is  "timeout after ## Completed, Tests pass: lands in review/" "$(where 200)" "review"
has "…the note names the limit" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" \
    "session ended timed out (WORK_TIMEOUT 2s)"
is  "…the session's tree is gone" "$(pgrep -f "$TO" || true)" ""
pkill -KILL -f "$TO" 2>/dev/null || true

# The value: empty reads 7200, 0 is off, anything else not a number reads 7200.
wt() {  # CONFIG_VALUE -> SPRINTBIAS_WORK_TIMEOUT as lib.sh reads it
    printf 'WORK_TIMEOUT=%s\n' "$1" > "$SANDBOX/cfg"
    (cd "$SANDBOX" && env -u SPRINTBIAS_WORK_TIMEOUT SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" \
        bash -c 'source "$1/docs/sprintbias/lib.sh"; printf "%s" "$SPRINTBIAS_WORK_TIMEOUT"' _ "$REPO" 2>&1)
}
setup
is  "WORK_TIMEOUT empty reads 7200" "$(wt '')" "7200"
is  "WORK_TIMEOUT=0 reads 0 (off)" "$(wt 0)" "0"
is  "WORK_TIMEOUT=2h reads 7200, no error" "$(wt 2h)" "7200"
is  "WORK_TIMEOUT=-5 reads 7200, no error" "$(wt -5)" "7200"
task next 200
out="$(STUB_200=slow SPRINTBIAS_WORK_TIMEOUT=0 run_work)"
is  "WORK_TIMEOUT=0: a 3 s session runs to its end" "$(where 200)" "review"
lacks "…and is never stopped" "$out" "timed out"
setup
task next 200
out="$(STUB_200=slow SPRINTBIAS_WORK_TIMEOUT=abc run_work)"
is  "WORK_TIMEOUT=abc: the default applies, the session lands" "$(where 200)" "review"
lacks "…with no shell error" "$out" "integer expression expected"
unset SPRINTBIAS_KILL_GRACE

echo "Test 8: one landing path — fixed order, one format, a hang and a crash land the task"
# Alternation, not a multibyte bracket: a C/POSIX locale matches bytes, so
# [✓⚠·] would eat one byte of a 3-byte mark and miss every step line.
STEPRE='^  (✓|⚠|·) (Proof|Checks|Breaker): (pass|findings|skipped) — '
steps() { grep -E "$STEPRE" <<<"$1" | sed -E 's/^  [^ ]+ ([A-Za-z]+):.*/\1/' | tr '\n' ' ' | sed 's/ $//'; }
guide() {  # CHECK_COMMAND -> one policy rule with that Check: line
    mkdir -p "$SANDBOX/docs/sprintbias/guides"
    printf '# Build\n\n- The change builds.\n  Check: `%s`\n' "$1" > "$SANDBOX/docs/sprintbias/guides/build.md"
}
setup
guide true
task next 200
out="$(T_BREAK=on run_work)"
is  "order: proof, checks, breaker" "$(steps "$out")" "Proof Checks Breaker"
is  "format: every step line reads <mark> <Step>: <result> — <detail>" \
    "$(grep -cE "$STEPRE" <<<"$out")" "3"
has "proof: the worker's proof line is kept" "$out" "· Proof: skipped — the worker proved it"
has "checks: pass with what it found" "$out" "✓ Checks: pass — 1 passed"
has "breaker: pass with its line" "$out" "✓ Breaker: pass — 1 cases tried · 0 fixed · 0 filed · 2026-10-10 · nothing broke"
lacks "no per-task audit step" "$out" "Audit:"
lacks "no excellence step" "$out" "Excellence"
is  "lands in review/" "$(where 200)" "review"
ls "$SANDBOX"/docs/tmp/log-checks-200-item-*.json >/dev/null 2>&1 && ok "checks: its own log" || bad "checks: its own log"
is  "no landing report left behind" "$(ls -a "$SANDBOX/docs/tmp" | grep -c '^\.land-' || true)" "0"

setup
guide true
task next 200; task next 201
out="$(T_BREAK=on SPRINTBIAS_PROGRESS_SECS=0 run_work --jobs 2)"
is  "parallel: the same order for each task" "$(steps "$out")" \
    "Proof Checks Breaker Proof Checks Breaker"
is  "parallel: both land" "$(where 200) $(where 201)" "review review"

setup
HANG="sbt634-$$"
guide "python3 -c 'import time; time.sleep(40)' $HANG"
task next 200
t0=$SECONDS
out="$(SPRINTBIAS_BREAK_TIMEOUT=2 run_work)"
has "hang: the step is stopped at the limit" "$out" "· Checks: skipped — timed out after 2s and was stopped"
if [ $((SECONDS - t0)) -lt 30 ]; then ok "hang: the run does not wait it out"; else bad "hang: the run does not wait it out ($((SECONDS - t0))s)"; fi
is  "hang: nothing it started is left" "$(pgrep -f "$HANG" || true)" ""
is  "hang: the task still lands" "$(where 200)" "review"
has "hang: the later steps still report" "$out" "· Breaker: skipped — off (--no-break or BREAK=off)"
pkill -KILL -f "$HANG" 2>/dev/null || true

setup
task next 200
out="$(T_BREAK=on STUB_BREAK=crash run_work)"
has "crash: the step reads skipped with its exit" "$out" "· Breaker: skipped — did not finish (exit 3) (log:"
is  "crash: the task still lands" "$(where 200)" "review"
lacks "crash: the queue does not read it failed" "$out" "Needs your attention"

# A plan member (BREAK=plan) lands on proof and checks: no breaker, no AI
# audit while the plan runs; the plan's one polish pass reviews every member
# once they land (#668, #685).
setup
guide true
task next 200
awk 'NR == 2 { print ""; print "**Plan**: 7" } { print }' "$SANDBOX/docs/tasks/next/200-item.md" > "$SANDBOX/t.md" \
    && mv "$SANDBOX/t.md" "$SANDBOX/docs/tasks/next/200-item.md"
mkdir -p "$SANDBOX/docs/plans"; printf '# Plan 7: P\n\n## Member tasks\n\n- #200\n' > "$SANDBOX/docs/plans/7-p.md"
out="$(T_BREAK=plan run_work)"
has "plan member: checks run" "$out" "✓ Checks: pass — 1 passed"
has "plan member: no breaker, polish breaks the plan" "$out" "· Breaker: skipped — a plan member: polish breaks the plan once every member lands"
lacks "plan member: no AI audit step" "$out" "Audit:"
lacks "plan member: no read-only audit" "$out" "Read-only audit"
is  "plan member: lands in review/" "$(where 200)" "review"

# A breaker CLI that exits 1 (no start, an auth error) found nothing (#645).
setup
task next 200
out="$(T_BREAK=on STUB_BREAK=exit:1 SPRINTBIAS_RETRIES=0 run_work)"
has "exit 1: the breaker reads skipped" "$out" "· Breaker: skipped — did not finish (exit 1) (log:"
lacks "exit 1: never findings" "$out" "Breaker: findings"

# work --audit is gone (#685): it stops as an unknown flag and starts nothing.
setup
task next 200
out="$(run_work --audit)"
has  "work --audit: stops as an unknown flag" "$out" "✗ Unknown argument: --audit"
is   "work --audit: no task started" "$(where 200)" "next"
is   "work --audit: no AI session" "$(calls)" ""

echo "Test 9: the attempt limit is silence on the stream, not wall clock (#649)"
QM="sbt649-$$"
# claude_stub — a stub named `claude` on PATH (so cli/claude.sh runs) that
# sends a session event, then per STUB_W: beat — one event a second for 6 s;
# gap — one event every 2 s for 6 s; quiet:N — silent for N s. A --resume
# call sends one event and finishes. Each call is logged to stub-calls.
claude_stub() {
    mkdir -p "$SANDBOX/bin"
    cat > "$SANDBOX/bin/claude" <<'STUBEOF'
#!/usr/bin/env bash
prompt="" resume=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; --resume) resume="$2"; shift 2 ;; *) shift ;; esac; done
ev() { printf '{"type":"%s","session_id":"5e55a0c1-0000","n":%s}\n' "$1" "$2"; }
if [ -n "$resume" ]; then
  echo "resume $resume" >> docs/tmp/stub-calls
  f="$(cat docs/tmp/stub-task)"
else
  f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
  f="${f#Task file: }"; printf '%s' "$f" > docs/tmp/stub-task
  echo "work $f" >> docs/tmp/stub-calls
  ev system 0
  case "${STUB_W:-beat}" in
    beat) for i in 1 2 3 4 5 6; do sleep 1; ev tool_progress "$i"; done ;;
    gap)  for i in 1 2 3; do sleep 2; ev tool_progress "$i"; done ;;
    quiet:*) python3 -c 'import sys, time; time.sleep(float(sys.argv[1]))' "${STUB_W#quiet:}" "$STUB_MARK" ;;
    # budget — the session spends its cap (task 715).
    budget) . "$STUB_LIB" --stub; STUB_RC=1 stub_end --error error_max_budget_usd --set total_cost_usd=1 --set 'session_id="5e55a0c1-0000"' ;;
  esac
fi
printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
. "$STUB_LIB" --stub; stub_end --set is_error=false --set 'session_id="5e55a0c1-0000"' REVIEW
STUBEOF
    chmod +x "$SANDBOX/bin/claude"
}
run_claude() {  # ENV… — work under the Claude profile with the stub
    (cd "$SANDBOX" && env PATH="$SANDBOX/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude \
        SPRINTBIAS_STREAM=0 SPRINTBIAS_RETRY_WAIT=0 SPRINTBIAS_PROGRESS_SECS=0 NO_COLOR=1 \
        SPRINTBIAS_BREAK=off STUB_MARK="$QM" "$@" bash "$WORK" 2>&1) || true
}
export SPRINTBIAS_KILL_GRACE=1

setup; claude_stub; task next 200
out="$(run_claude STUB_W=beat SPRINTBIAS_ATTEMPT_TIMEOUT=3)"
is  "events past the limit: the task lands" "$(where 200)" "review"
is  "…in one attempt" "$(grep -c . "$SANDBOX/docs/tmp/stub-calls")" "1"
lacks "…with no retry line" "$out" "Attempt stopped"

setup; claude_stub; task next 200
t0=$SECONDS
out="$(run_claude STUB_W=quiet:30 SPRINTBIAS_ATTEMPT_TIMEOUT=3)"
[ $((SECONDS - t0)) -lt 20 ] && ok "silence: the attempt is stopped near the limit" \
    || bad "silence: work took $((SECONDS - t0))s"
has "…the retry line names the silence" "$out" "no stream event for 3s"
has "…and resumes the session" "$out" "resuming session 5e55a0c1"
is  "…the --resume attempt runs" "$(grep -c '^resume 5e55a0c1-0000' "$SANDBOX/docs/tmp/stub-calls")" "1"
is  "…and the task lands" "$(where 200)" "review"
is  "…the stopped attempt leaves nothing behind" "$(pgrep -f "$QM" || true)" ""
is  "…no CLI process is left" "$(pgrep -f "$SANDBOX/bin/claude" || true)" ""

# The stopped attempt reads 124, a transient failure: with no retries left the
# provider call returns it.
setup; claude_stub
rc=0
(cd "$SANDBOX" && PATH="$SANDBOX/bin:$PATH" SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 \
    SPRINTBIAS_ATTEMPT_TIMEOUT=2 STUB_W=quiet:30 STUB_MARK="$QM" bash -c '
    source "$1/docs/sprintbias/lib.sh"
    sprintbias_provider_exec -p "Task file: docs/tasks/next/1-item.md" --output-format json' _ "$REPO" \
    >/dev/null 2>&1) || rc=$?
is  "silence: the stopped attempt exits 124" "$rc" "124"
is  "…and leaves nothing behind" "$(pgrep -f "$QM" || true)" ""

setup; claude_stub; task next 200
out="$(run_claude STUB_W=gap SPRINTBIAS_ATTEMPT_TIMEOUT=3)"
is  "a 2 s gap under a 3 s limit: never stopped" "$(grep -c . "$SANDBOX/docs/tmp/stub-calls")" "1"
lacks "…no retry line" "$out" "Attempt stopped"
is  "…the task lands" "$(where 200)" "review"

setup; claude_stub; task next 200
out="$(run_claude STUB_W=quiet:4 SPRINTBIAS_ATTEMPT_TIMEOUT=0)"
is  "SPRINTBIAS_ATTEMPT_TIMEOUT=0: a silent attempt runs to its end" "$(grep -c . "$SANDBOX/docs/tmp/stub-calls")" "1"
lacks "…never stopped" "$out" "Attempt stopped"
is  "…the task lands" "$(where 200)" "review"
pkill -KILL -f "$QM" 2>/dev/null || true
unset SPRINTBIAS_KILL_GRACE

echo "Test 10: C-locale mark matches (#687 breaker)"
# Round trips (locales): the step-line pattern under
# LC_ALL=C, the byte-wise matching Debian's default POSIX locale gives. The old
# multibyte bracket is pinned as a miss so a regression back to it fails here.
STEPRE='^  (✓|⚠|·) (Proof|Checks|Breaker): (pass|findings|skipped) — '
OLD_STEPRE='^  [✓⚠·] (Proof|Checks|Breaker): (pass|findings|skipped) — '
for m in ✓ ⚠ ·; do
  if printf '  %s Breaker: pass — x\n' "$m" | LC_ALL=C grep -E "$STEPRE" >/dev/null; then
    ok "C: STEPRE matches $m"
  else
    bad "C: STEPRE matches $m"
  fi
done
if printf '  ✓ Breaker: pass — x\n' | LC_ALL=C grep -E "$OLD_STEPRE" >/dev/null; then
  bad "C: old multibyte bracket misses (regression)"
else
  ok "C: old multibyte bracket misses"
fi

# Round trips (docs): the Linux recipe names the C/POSIX locale class that
# made the step lines fail on Debian; a guide that only mentions set -u
# leaves the next person to rediscover it.
if grep -qE 'C(/| or )POSIX locale|POSIX locale' "$REPO/docs/guides/running-tests.md"; then
  ok "guide names the C/POSIX locale class"
else
  bad "guide names the C/POSIX locale class"
fi
# Break: a live multibyte mark bracket in product code fails under C the same
# way the old STEPRE did. Comments may name the bad form; patterns may not.
if grep -RInF --include='*.sh' -e '[✓⚠·]' -e '[✓⚠?]' -e '[✗⚠?]' \
    "$REPO/docs/sprintbias/scripts" "$REPO/docs/sprintbias/lib.sh" 2>/dev/null \
    | grep -vE ':[0-9]+:[[:space:]]*#' >/dev/null; then
  bad "C: product has no live multibyte mark bracket"
else
  ok "C: product has no live multibyte mark bracket"
fi

echo ""
echo "11. Retired blocked/ (task 715): a decision, a budget stop and a new problem"
board715() {
    setup
    mkdir -p "$SANDBOX/docs/sprintbias" "$SANDBOX/docs/plans"
    cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/"
    printf 'TASK_ID=900\nPLAN_ID=3\n' > "$SANDBOX/docs/sprintbias.state"
    printf '# Plan 3: P\n\n**Status:** STARTED\n\n## Member tasks\n\n- #200 — Item 200\n' > "$SANDBOX/docs/plans/3-p.md"
    task next 200
    printf '\n**Plan**: 3\n**Depends on**: none\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
}
board715
out="$(STUB_200=decision run_work)"
is "decision: the task returns to next/" "$(where 200)" "next"
is "decision: no blocked/ folder" "$([ -d "$SANDBOX/docs/tasks/blocked" ] && echo yes || echo no)" "no"
dec="$(ls "$SANDBOX"/docs/tasks/backlog/901-*.md 2>/dev/null | head -1)"
has "decision: filed as the person's task" "$(cat "$dec" 2>/dev/null)" "**Owner**: human"
has "decision: the question is its Safety hold" "$(cat "$dec" 2>/dev/null)" "**Safety hold**: Which vendor, A or B?"
has "decision: filed in the same plan" "$(cat "$SANDBOX/docs/plans/3-p.md")" "#901"
has "decision: the task Depends on it" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Depends on**: 901"
has "decision: the end report names it" "$out" "▸ Needs your attention"
has "decision: one next step for the person" "$out" "./sprint.sh ship --accept 901"
: > "$SANDBOX/docs/tmp/stub-calls"
out="$(run_work)"
is "decision: work skips the held task" "$(calls)" ""
pc="$( (cd "$SANDBOX" && bash "$REPO/docs/sprintbias/scripts/plan-check.sh" 3 </dev/null 2>&1); echo "rc=$?")"
has "decision: plan check reads the plan held" "$pc" "Plan state:  next (held on #901: Which vendor, A or B?)"
has "decision: plan check exits 3" "$pc" "rc=3"
board715; claude_stub
out="$(run_claude STUB_W=budget SPRINTBIAS_RETRIES=0)"
is "budget: the task returns to next/" "$(where 200)" "next"
has "budget: stamped budget" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Result**: budget"
has "budget: the report resumes it" "$out" "./sprint.sh work 200"
: > "$SANDBOX/docs/tmp/stub-calls"
STUB_200=done run_work >/dev/null
is "budget: the next work resumes it" "$(where 200)" "review"
board715
out="$(STUB_200=newproblem run_work)"
is "new problem: the task lands" "$(where 200)" "review"
has "new problem: listed for the person" "$out" "New problems filed to backlog/ this run:"
has "new problem: named by id and title" "$out" "#801 Login times out on slow links"

echo ""
echo "12. The worker's JSON result routes its landing (#694)"
setup; task next 200
out="$(STUB_200=silent STUB_RES=$'Built it.\n```json\n{"verdict": "REVIEW", "summary": "Built the importer."}\n```' run_work)"
is  "REVIEW, no ## Completed: lands in review/" "$(where 200)" "review"
has "…its ## Completed is written from the summary" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Summary**: Built the importer."
is  "…in one session" "$(calls | wc -l | tr -d ' ')" "1"
board715
out="$(STUB_200=silent STUB_RES=$'```json\n{"verdict": "DECISION", "summary": "Which region, EU or US?"}\n```' run_work)"
is  "DECISION, no ## Outcome: back to next/" "$(where 200)" "next"
has "…its decision ## Outcome is written" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Result**: decision"
has "…the summary is its Reason" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Reason**: Which region, EU or US?"
has "…held on the person's decision task" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Depends on**: 901"
bad_results=(
    "no fence|VERDICT: REVIEW"
    $'a fence that is not JSON|```\nverdict: REVIEW\n```'
    $'no verdict|```json\n{"summary": "done"}\n```'
    $'an unknown word|```json\n{"verdict": "LANDED", "summary": "done"}\n```'
    $'two fences, the last not a result|```json\n{"verdict": "REVIEW"}\n```\nthen\n```sh\nbash t.sh\n```'
)
for c in "${bad_results[@]}"; do
    label="${c%%|*}"
    setup; task next 200
    out="$(STUB_RES="${c#*|}" run_work)"
    is  "$label: one resume (2 sessions)" "$(calls | wc -l | tr -d ' ')" "2"
    is  "$label: stays in doing/ though it wrote ## Completed" "$(where 200)" "doing"
    has "$label: stamped incomplete, no JSON result" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "run ended with no JSON result, after one resume"
done
has "the run says it resumes for the JSON result" "$out" "ended without its JSON result"
: > "$SANDBOX/docs/tmp/stub-calls"
out="$(run_work)"
is  "the next work resumes it (a session, not the doing/ sweep)" "$(calls | wc -l | tr -d ' ')" "1"
is  "…and its REVIEW result lands it" "$(where 200)" "review"
lacks "…with the incomplete stamp dropped" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Result**: incomplete"
setup; task next 200
out="$(STUB_200=proven STUB_RES="" run_work)"
is  "proven into review/, no result: lands" "$(where 200)" "review"
is  "…with no resume" "$(calls | wc -l | tr -d ' ')" "1"
has "…the journal records the missing result" "$(cat "$SANDBOX"/docs/tmp/run-work-*.jsonl)" '"event":"result_missing","task":"200-item.md","folder":"review"'

echo "Test 13: the Files landing step checks changed files against declared ones (#774)"
declare_lines() {  # ID TOUCHING USES TESTS -> those lines on next/ task ID (empty skips one)
    local f="$SANDBOX/docs/tasks/next/$1-item.md"
    { [ -z "$2" ] || printf '\n**Touching:** %s\n' "$2"
      [ -z "$3" ] || printf '**Uses:** %s\n' "$3"
      [ -z "$4" ] || printf '**Tests**: %s\n' "$4"; } >> "$f"
}
FILESRE='^  (✓|⚠|·) Files: '
files_lines() { grep -cE "$FILESRE" <<<"$1" || true; }
setup; guide true; task next 200
declare_lines 200 "src/a.sh, scripts/run.sh" "lib/" "docs/tests/t-x.sh"
out="$(STUB_200=list STUB_LIST="src/a.sh tools/scripts/run.sh lib/b.sh docs/tests/t-x.sh CHANGELOG.md" run_work)"
is  "all declared: one Files line" "$(files_lines "$out")" "1"
has "…it passes (a folder and a partial path cover their files)" "$out" "✓ Files: pass — every changed file is declared"
is  "…between Proof and Checks" "$(grep -E '^  (✓|⚠|·) (Proof|Files|Checks):' <<<"$out" | sed -E 's/^  [^ ]+ ([A-Za-z]+):.*/\1/' | tr '\n' ' ')" "Proof Files Checks "
setup; guide true; task next 200
declare_lines 200 "src/a.sh" "" ""
out="$(STUB_200=list STUB_LIST="src/a.sh src/x.sh docs/y.md" run_work)"
is  "extras: one Files line" "$(files_lines "$out")" "1"
has "…naming every extra path" "$out" "⚠ Files: findings — not declared: src/x.sh, docs/y.md"
is  "…and the task still lands" "$(where 200)" "review"
lacks "…no repair round with no other task" "$out" "repair round 1 of 1"
setup; task next 200
declare_lines 200 "src/a.sh" "" ""
out="$(STUB_200=list STUB_LIST="CHANGELOG.md docs/tasks/doing/200-item.md" run_work)"
has "shared files and the task's own file: pass" "$out" "✓ Files: pass — every changed file is declared"
setup; task next 200
declare_lines 200 "src/a.sh" "" ""
out="$(run_work)"
is  "no ### Files changed list: no Files line" "$(files_lines "$out")" "0"
is  "…lands as before" "$(where 200)" "review"
setup; task next 200
out="$(STUB_200=list STUB_LIST="src/x.sh" run_work)"
is  "nothing declared: no Files line" "$(files_lines "$out")" "0"
is  "…lands as before" "$(where 200)" "review"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
