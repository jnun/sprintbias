#!/usr/bin/env bash
# Test: work's run cleanup, one run at a time (the parallel slots:
# test-work-landing-parallel.sh; tool shells and the forced KILL:
# test-work-landing-tools.sh; time limits: test-work-landing-limits.sh; the
# landing route: test-work-landing-route.sh).
#
#   6. Nothing a run started outlives it (task 629): a stub CLI starts long
#      background children (plain, TERM-ignoring, in its own session) and
#      none is left once work ends, for a clean exit, a crash exit and Ctrl-C
#      to work, and in the breaker. Each step's cleanup is cheap (#648): a
#      one-task run reads the user's whole process list's environment at most
#      twice on macOS (a ps shim counts it), a step's leftover is gone before
#      the next step, and empty, one, many and malformed marks each read right.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing.sh ==="

echo "Test 6: nothing a run started outlives it (#629)"
export SPRINTBIAS_KILL_GRACE=1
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
    mkmark() { bash -c 'source "$1/docs/sprintbias/lib.sh"; sprintbias_run_mark; printf "%s" "$_sb_mark"' _ "$REPO"; }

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
unset SPRINTBIAS_KILL_GRACE

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
