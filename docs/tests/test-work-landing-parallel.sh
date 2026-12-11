#!/usr/bin/env bash
# Test: work's run cleanup in parallel slots (split from test-work-landing.sh
# so each runs under a minute).
#
#   6. Nothing a run started outlives it (task 629), with --jobs 2: a stub CLI
#      starts long background children (plain, TERM-ignoring, in its own
#      session) and none is left once work ends, for a clean exit, a crash
#      exit, the breaker, and Ctrl-C or TERM to the group or to work's pid:
#      work exits 130, says it was interrupted, ends at once and leaves both
#      tasks in doing/.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-parallel.sh ==="

echo "Test 6: nothing a run started outlives it, in each parallel slot (#629)"
export SPRINTBIAS_KILL_GRACE=1
if ! bg_seen; then
    echo "  SKIP: this system hides python3's environment from ps, so the stub's children carry no visible mark"
else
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
fi
unset SPRINTBIAS_KILL_GRACE

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
