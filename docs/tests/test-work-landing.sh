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
#   9. The harness proof (#888): the Proof step runs ./sprint.sh proof on the
#      task's **Tests** whether or not the session wrote a Proof line, outside
#      BREAK_TIMEOUT; a failure gets one repair round with the failing command
#      and lines, then a second proof; still failing, the task stays in doing/.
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

echo "Test 7: each session gets its own scratch folder; a new unnamed file holds the task (#885)"
setup
task next 200
out="$(run_work)"
is  "scratch: the session got SPRINTBIAS_SCRATCH, and the folder existed" \
    "$(cat "$SANDBOX/docs/tmp/stub-scratch" 2>/dev/null)" "200 $SANDBOX/docs/tmp/scratch/200"
is  "scratch: the prompt names the folder in one line" "$(cat "$SANDBOX/docs/tmp/stub-prompt" 2>/dev/null)" \
    "Throwaway files go in docs/tmp/scratch/200/ (\$SPRINTBIAS_SCRATCH)."
is  "scratch: the task lands" "$(where 200)" "review"
is  "scratch: its folder is gone once it lands in review/" "$(test -e "$SANDBOX/docs/tmp/scratch/200" && echo left)" ""
has "outside git the new-file check is skipped with one line" "$out" "New files: skipped — outside git"

# gitrepo — make the sandbox a git checkout (nothing committed: every file is
# untracked, so only what a session adds is new).
gitrepo() { git -C "$SANDBOX" init -q 2>/dev/null; }

setup; gitrepo
task next 200
out="$(STUB_200=stray run_work)"
is  "stray: a new unnamed scratch.sh holds the task in doing/" "$(where 200)" "doing"
has "stray: the step names the file" "$out" "New files: findings — not named: scratch.sh"
has "stray: one repair round ran" "$out" "New files: repair round 1 of 1"
is  "stray: worker plus one repair session" "$(calls | grep -c '^200 ')" "2"
has "stray: the hold names the file and both ways out" \
    "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" \
    "left new files it does not name: scratch.sh — name each under ### Files changed as kept work, or move it to docs/tmp/scratch/200/"
has "stray: the run says it is held" "$out" "Held: #200 left new files it does not name: scratch.sh"

setup; gitrepo
task next 200
out="$(STUB_200=strayfix run_work)"
is  "strayfix: moved to the scratch folder on the repair round, the task lands" "$(where 200)" "review"
has "strayfix: the step then passes" "$out" "New files: pass — every new file is named"
is  "strayfix: scratch.sh is out of the tree" "$(test -e "$SANDBOX/scratch.sh" && echo left)" ""

setup; gitrepo
task next 200
out="$(STUB_200=strayok run_work)"
is  "strayok: a new file named under ### Files changed lands" "$(where 200)" "review"
lacks "strayok: no repair round" "$out" "New files: repair round"

echo "Test 9: the harness runs each task's proof; a failure gets one repair round (#888)"
# Guards: workers that skipped, repeated or backgrounded ./sprint.sh proof
# (client tasks 182, 226, 246): the landing now runs it every time.
tests_line() { printf '\n**Tests**: %s\n' "$2" >> "$SANDBOX/docs/tasks/next/$1-item.md"; }
setup; mktests; task next 200; tests_line 200 docs/tests/t-pass.sh
out="$(run_work)"
has "worker wrote a Proof line: the Proof step still runs" "$out" "▸ Proof: running"
has "…and passes" "$out" "✓ Proof: pass"
has "…the harness line replaces the worker's" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "· bash docs/tests/t-pass.sh · pass"
lacks "…the worker's own line is gone" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "· bash t.sh · pass"
setup; mktests; task next 200; tests_line 200 docs/tests/t-pass.sh
out="$(STUB_200=bare:0 run_work)"
has "no Proof line from the worker: the Proof step runs" "$out" "✓ Proof: pass"
is  "…the task lands" "$(where 200)" "review"
p0="$(cat "$SANDBOX"/docs/tmp/stub-prompt-200-1 2>/dev/null)"
has "the prompt lists the targeted check by command" "$p0" "- bash docs/tests/t-pass.sh"
lacks "the prompt never asks the worker to run proof" "$p0" "./sprint.sh proof"

# Guards: a slow but healthy proof read "skipped" at BREAK_TIMEOUT.
setup; mkdir -p "$SANDBOX/docs/tests"
printf '#!/usr/bin/env bash\nsleep 3\nexit 0\n' > "$SANDBOX/docs/tests/t-slow.sh"
task next 200; tests_line 200 docs/tests/t-slow.sh
out="$(SPRINTBIAS_BREAK_TIMEOUT=1 run_work)"
has "proof outlives BREAK_TIMEOUT (bounded by TEST_TIMEOUT)" "$out" "✓ Proof: pass"
is  "…the task lands" "$(where 200)" "review"

# Guards: a failing proof landed in review/ unproven with no fix attempted.
setup; mktests; task next 200; tests_line 200 docs/tests/t-fail.sh
out="$(run_work)"
has "failing proof: one repair round" "$out" "Proof: repair round 1 of 1"
is  "…worker plus one repair session" "$(calls | grep -c '^200 ')" "2"
p1="$(sed -n "/The harness ran this task's/,\$p" "$SANDBOX"/docs/tmp/stub-prompt-200-2 2>/dev/null)"
has "…the repair names the failing command" "$p1" "Failing command: bash docs/tests/t-fail.sh"
has "…and its failure lines" "$p1" "boom: case 2 broke"
is  "…still failing: held in doing/" "$(where 200)" "doing"
f200="$(cat "$SANDBOX/docs/tasks/doing/200-item.md")"
has "…the failure is under ## Test log" "$f200" "proof failed: bash docs/tests/t-fail.sh · exit 1"
has "…stamped failed with the command" "$f200" "its **Tests** failed after one repair round: bash docs/tests/t-fail.sh"
has "…the run says it is held" "$out" "Held: #200 its **Tests** failed"
lacks "…no step runs after the failed proof" "$out" "Breaker:"
setup; mktests; task next 200; tests_line 200 docs/tests/t-fail.sh
out="$(STUB_200=fixproof run_work)"
is  "repair fixes it: lands in review/" "$(where 200)" "review"
has "…proven by the second run" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "· bash docs/tests/t-fail.sh · pass"
setup; task next 200
out="$(run_work)"
has "no **Tests** checks: the step says so" "$out" "· Proof: skipped — no **Tests** checks to run"
is  "…the task lands" "$(where 200)" "review"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
