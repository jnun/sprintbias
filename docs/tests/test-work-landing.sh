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
#  10. Missing local setup (#959): a proof failing on a setup line (an unset
#      variable, command not found, …) is held in doing/ with the line named
#      and no repair round; a re-run proves first with no session.
#  11. Proof first (#966): work on any task held for failing **Tests** with
#      ## Completed runs its proof with no session; a session starts only if
#      the proof still fails off setup, and missing proof.sh or ## Completed
#      resumes with a session as before.
#  12. Blame by files (#963): a proof failing only in files another landed
#      member of the plan changed files a fix on that member and holds the
#      task on it, with no repair round; own files, no member's files, no
#      plan, or a fix that cannot be filed keep the repair round.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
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
    # This case's hang lasts 600 s, so a work that waited the session out
    # ends minutes late and the 120 s bound below is a margin a loaded
    # machine meets (#987).
    sed 's/^  hang)   python3 -c .import time; time.sleep(60)./  hang)   python3 -c '"'"'import time; time.sleep(600)'"'"'/' \
        "$SANDBOX/stub-cli" > "$SANDBOX/stub-cli.t" && mv "$SANDBOX/stub-cli.t" "$SANDBOX/stub-cli" && chmod +x "$SANDBOX/stub-cli"
    is  "Ctrl-C: the session's hang lasts 600 s" "$(grep -c 'time.sleep(600)' "$SANDBOX/stub-cli")" "1"
    # Job control gives the run its own group; python3 restores SIGINT first:
    # a copy of this script started with & inherits SIGINT ignored, and bash
    # cannot trap a signal ignored at its start (#1005).
    set -m
    (cd "$SANDBOX" && exec env SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_BREAK=off STUB_BG="$BG" STUB_200=hang \
        python3 -c 'import os, signal, sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(sys.argv[1], sys.argv[1:])' \
        bash "$WORK" </dev/null > "$SANDBOX/ctrl-c.out" 2>&1) &
    wp=$!
    set +m
    # INT lands once the session runs its hang (the stub's -fg command), so
    # it always meets a live session, however slow the machine (#957).
    wait_for 60 eval 'pgrep -f "$BG-fg" >/dev/null 2>&1' || true
    t0=$SECONDS
    kill -INT -- -"$wp" 2>/dev/null || true
    wait "$wp" 2>/dev/null || true
    took=$((SECONDS - t0))
    out="$(cat "$SANDBOX/ctrl-c.out")"
    has "Ctrl-C: work says it was interrupted" "$out" "▸ Interrupted"
    is  "Ctrl-C: no background child left, the session's own command included" "$(left)" ""
    is  "Ctrl-C: the stub CLI is gone" "$(pgrep -f "$SANDBOX/stub-cli" || true)" ""
    # The session would hang 600 s; ending in under 120 s proves work
    # stopped it. The clock stops at work's exit, before the scans above.
    [ "$took" -lt 120 ] && ok "Ctrl-C: work ends at once, not when the session would (${took}s)" \
        || bad "Ctrl-C: work took ${took}s to end"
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

echo "Test 10: a proof failing on missing local setup is held with the setting named, no repair round (#959)"
# Guards: the detector (sprintbias_setup_line) names setup lines only; every
# other failure, a line that asserts on such a message, and a missing or
# empty file print nothing.
setup_line() {  # LINE -> what the detector prints for a failure file holding LINE
    printf 'Failing command: bash t.sh (exit 1)\n      %s\n' "$1" > "$SANDBOX/fail-lines"
    bash -c 'source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/flaky-lib.sh"
        sprintbias_setup_line "$2"' _ "$REPO" "$SANDBOX/fail-lines"
}
setup
l='Error: SEED_PASSWORD is not set. Add SEED_PASSWORD=local_seed_password to api/.env.'
is  "unset variable: named" "$(setup_line "$l")" "$l"
is  "required variable: named" "$(setup_line 'DATABASE_URL is required')" "DATABASE_URL is required"
is  "command not found: named" "$(setup_line 'bash: line 1: pytest: command not found')" "bash: line 1: pytest: command not found"
is  "refused connection: named" "$(setup_line 'Error: connect ECONNREFUSED 127.0.0.1:5432')" "Error: connect ECONNREFUSED 127.0.0.1:5432"
is  "…in words too" "$(setup_line 'psql: Connection refused')" "psql: Connection refused"
is  "no simulator: named" "$(setup_line 'No simulator available for iPhone 15')" "No simulator available for iPhone 15"
is  "no device: named" "$(setup_line 'xcodebuild: error: Unable to find a destination matching the specifier')" \
    "xcodebuild: error: Unable to find a destination matching the specifier"
is  "assertion: nothing" "$(setup_line 'FAIL: expected 3, got 4')" ""
is  "assertion quoting a setup message: nothing" "$(setup_line 'AssertionError: expected "API_KEY is not set" to equal ""')" ""
is  "compile error: nothing" "$(setup_line "src/a.ts(3,5): error TS2304: Cannot find name 'foo'.")" ""
is  "crash: nothing" "$(setup_line 'Segmentation fault (core dumped)')" ""
is  "a lower-case field is required (validation): nothing" "$(setup_line 'Error: name is required')" ""
# Guards (breaker, #959): a failing test's own title that names a setup
# message, a short capitals field, or a word ending in "no" kept its repair round.
is  "a test title naming an unset variable (jest ●): nothing" "$(setup_line '● config › throws when API_KEY is not set')" ""
is  "…(TAP not ok): nothing" "$(setup_line 'not ok 3 errors when DATABASE_URL is required')" ""
is  "…(✕ … no devices): nothing" "$(setup_line '✕ shows empty state when no devices (5 ms)')" ""
is  "a capitals field is required (validation): nothing" "$(setup_line 'Error: ID is required')" ""
is  "a word ending in no (casino devices): nothing" "$(setup_line 'Error: casino devices closed')" ""
is  "no destination outside xcodebuild: nothing" "$(setup_line 'Error: no destination for message')" ""
is  "a required variable by env name: named" "$(setup_line 'Error: env var PORT is required')" "Error: env var PORT is required"
is  "no devices/emulators: named" "$(setup_line 'error: no devices/emulators found')" "error: no devices/emulators found"
: > "$SANDBOX/empty-lines"
is  "empty file: nothing" "$(bash -c 'source "$1/docs/sprintbias/scripts/flaky-lib.sh"; sprintbias_setup_line "$2"' _ "$REPO" "$SANDBOX/empty-lines")" ""
is  "missing file: nothing" "$(bash -c 'source "$1/docs/sprintbias/scripts/flaky-lib.sh"; sprintbias_setup_line "$2"' _ "$REPO" "$SANDBOX/no-such")" ""

# Guards: client #222 spent a repair session and a second proof on a missing
# setting no code change could fix. t-setup.sh fails on setup until
# docs/tmp/seed exists (the person sets it).
setup; mkdir -p "$SANDBOX/docs/tests"
printf '#!/usr/bin/env bash\n[ -f docs/tmp/seed ] && exit 0\necho "%s"\nexit 1\n' "$l" > "$SANDBOX/docs/tests/t-setup.sh"
task next 200; tests_line 200 docs/tests/t-setup.sh
out="$(run_work)"
is  "setup: held in doing/" "$(where 200)" "doing"
lacks "…no repair round" "$out" "Proof: repair round"
is  "…the worker session only" "$(calls | grep -c '^200 ')" "1"
f200="$(cat "$SANDBOX/docs/tasks/doing/200-item.md")"
has "…stamped with the setup line" "$f200" "its **Tests** failed on local setup: $l"
has "…the result line names it" "$out" "Held: #200 its **Tests** failed on local setup: $l"
has "…the next command is proof" "$out" "Next: ./sprint.sh proof 200"
lacks "…no step runs after the failed proof" "$out" "Checks:"
out="$(run_work 200)"
is  "re-run, still unset: held again" "$(where 200)" "doing"
has "…proof first" "$out" "held for failing Tests — running its proof first, with no session"
is  "…with no session" "$(calls | grep -c '^200 ')" "1"
lacks "…and no repair round" "$out" "Proof: repair round"
has "…named again" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "its **Tests** failed on local setup: $l"
: > "$SANDBOX/docs/tmp/seed"
out="$(run_work 200)"
is  "re-run once it is set: lands in review/" "$(where 200)" "review"
is  "…with no session" "$(calls | grep -c '^200 ')" "1"
has "…proven" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "· bash docs/tests/t-setup.sh · pass"
lacks "…the hold is gone" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "on local setup"

echo "Test 11: work on a held task proves it first; a session starts only if it still fails (#966)"
# Guards: client #222's 18-minute session that only reran a proof whose cause
# (not setup) had cleared. t-flip.sh fails, not on setup, until docs/tmp/ok exists.
held200() {  # a #200 held in doing/ after its repair round, on t-flip.sh
    setup; mkdir -p "$SANDBOX/docs/tests"
    printf '#!/usr/bin/env bash\n[ -f docs/tmp/ok ] && exit 0\necho "FAIL: stack was down"\nexit 1\n' > "$SANDBOX/docs/tests/t-flip.sh"
    task next 200; tests_line 200 docs/tests/t-flip.sh
    out="$(run_work)"
}
held200
is  "held after its repair round" "$(where 200)" "doing"
is  "…worker plus repair session" "$(calls | grep -c '^200 ')" "2"
has "the resume line says the proof runs first" "$out" "Resume: ./sprint.sh work 200 (proves it first; a session starts only if it still fails)"
: > "$SANDBOX/docs/tmp/ok"
out="$(run_work 200)"
has "cause cleared: proof first" "$out" "#200 was held for failing Tests — running its proof first, with no session."
is  "…lands in review/" "$(where 200)" "review"
is  "…with no session: the call count is unchanged" "$(calls | grep -c '^200 ')" "2"
has "…proven" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "· bash docs/tests/t-flip.sh · pass"
held200
out="$(run_work 200)"
has "still failing off setup: proof first" "$out" "running its proof first, with no session"
is  "…then one resume session" "$(calls | grep -c '^200 ')" "3"
p3="$(sed -n "/The harness ran this task's/,\$p" "$SANDBOX"/docs/tmp/stub-prompt-200-3 2>/dev/null)"
has "…its nudge names the failing command" "$p3" "Failing command: bash docs/tests/t-flip.sh"
has "…and its lines" "$p3" "FAIL: stack was down"
is  "…the landing proves once after it" "$(grep -c '▸ Proof: running' <<<"$out")" "2"
is  "…still failing: held again" "$(where 200)" "doing"
held200
sed -i.b '/^## Completed/,/^## Outcome/{/^## Outcome/!d;}' "$SANDBOX/docs/tasks/doing/200-item.md"; rm -f "$SANDBOX/docs/tasks/doing/200-item.md.b"
: > "$SANDBOX/docs/tmp/ok"
out="$(run_work 200)"
lacks "no ## Completed: no proof first" "$out" "running its proof first"
is  "…a session resumes it" "$(calls | grep -c '^200 ')" "3"
# Guards (breaker): a session that ended early with ## Completed but a Done when
# box open landed in review/ unfinished once its old tests passed.
held200; : > "$SANDBOX/docs/tmp/ok"
awk '/^## Completed/ { print "## Done when (automated)\n\n- [x] a\n- [ ] b\n" } { print }' \
  "$SANDBOX/docs/tasks/doing/200-item.md" > "$SANDBOX/t.md" && mv "$SANDBOX/t.md" "$SANDBOX/docs/tasks/doing/200-item.md"
out="$(run_work 200)"
lacks "a Done when box open: no proof first" "$out" "running its proof first"
is  "…a session resumes it" "$(calls | grep -c '^200 ')" "3"
held200; : > "$SANDBOX/docs/tmp/ok"
mkdir -p "$SANDBOX/fw"; cp -R "$SB_SRC/docs/sprintbias" "$SANDBOX/fw/"; rm -f "$SANDBOX/fw/sprintbias/scripts/proof.sh"
WORK0="$WORK"; WORK="$SANDBOX/fw/sprintbias/scripts/work.sh"
out="$(run_work 200)"
WORK="$WORK0"
lacks "proof.sh missing: no proof first" "$out" "running its proof first"
is  "…a session resumes it" "$(calls | grep -c '^200 ')" "3"

echo "Test 12: a proof failing in another member's files files a fix on it, with no repair round (#963)"
# Guards: client #222's proof failed in TwoFactorModel.swift, which only #171
# (landed) changed; the repair round on #222 could not win and #171 never heard.
# t-model.sh fails naming App/TwoFactorModel.swift until docs/tmp/fixed exists.
plan76() {  # [PLAN] — plan 9 with #200 (to work) and landed #201 (changed App/TwoFactorModel.swift)
    setup; mkdir -p "$SANDBOX/docs/tests" "$SANDBOX/docs/plans"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/"
    printf '#!/usr/bin/env bash\n[ -f docs/tmp/fixed ] && exit 0\necho "App/TwoFactorModel.swift:12:5: error: no member named code"\nexit 1\n' \
        > "$SANDBOX/docs/tests/t-model.sh"
    printf '# Plan 9: Two factor\n\n## Member tasks\n\n- #200 — Item 200\n- #201 — Item 201\n- #202 — Item 202\n' \
        > "$SANDBOX/docs/plans/9-two-factor.md"
    task next 200; tests_line 200 docs/tests/t-model.sh
    [ "${1:-9}" = none ] || printf '**Plan**: %s\n' "${1:-9}" >> "$SANDBOX/docs/tasks/next/200-item.md"
    task done 201; printf '\n**Plan**: 9\n\n## Completed\n\n### Files changed\n- App/TwoFactorModel.swift\n' >> "$SANDBOX/docs/tasks/done/201-item.md"
    # #202 shares the failing **Tests** but changed other files: never blamed.
    task done 202; printf '\n**Plan**: 9\n**Tests**: docs/tests/t-model.sh\n\n## Completed\n\n### Files changed\n- App/Login.swift\n' >> "$SANDBOX/docs/tasks/done/202-item.md"
}
fixof() { grep -lE '^\*\*Fixes\*\*: #201' "$SANDBOX"/docs/tasks/*/*.md 2>/dev/null || true; }
plan76
out="$(STUB_200=list STUB_LIST=App/TwoFactorView.swift run_work)"
lacks "blame: no repair round" "$out" "Proof: repair round"
is  "…the worker session only" "$(calls | grep -c '^200 ')" "1"
is  "…one fix task on #201" "$(fixof | grep -c .)" "1"
is  "…none on #202 (same **Tests**, other files)" "$(grep -lE '^\*\*Fixes\*\*: #202' "$SANDBOX"/docs/tasks/*/*.md 2>/dev/null | grep -c .)" "0"
fx="$(fixof)"; fid="$(basename "$fx" | cut -d- -f1)"
has "…the fix runs the failing command" "$(cat "$fx")" "**Tests**: bash docs/tests/t-model.sh"
has "…its Problem names the files" "$(cat "$fx")" "the failure names files it changed"
has "…and carries the failure lines" "$(cat "$fx")" "App/TwoFactorModel.swift:12:5: error"
has "…its **Dependents** names #200" "$(cat "$fx")" "**Dependents**: 200"
has "…the plan records a fix-pass round" "$(cat "$SANDBOX/docs/plans/9-two-factor.md")" "- Round 1 ·"
is  "#200 held in doing/" "$(where 200)" "doing"
f200="$(cat "$SANDBOX/docs/tasks/doing/200-item.md")"
has "…waits on the fix" "$f200" "**Depends on**: $fid"
has "…stamped with the unproven reason" "$f200" "its **Tests** failed in #201's files: bash docs/tests/t-model.sh"
has "…the result line" "$out" "held: fix #$fid on #201"
has "…the run names the wait" "$out" "It waits on fix #$fid"
lacks "…no step runs after it" "$out" "Checks:"
out="$(run_work 200)"
is  "re-run before the fix lands: no session" "$(calls | grep -c '^200 ')" "1"
lacks "…no proof" "$out" "▸ Proof: running"
has "…names the wait" "$out" "$fid"
is  "…still in doing/" "$(where 200)" "doing"
out="$(run_work)"
lacks "queue re-run before the fix lands: no proof" "$out" "▸ Proof: running"
is  "…no session for #200" "$(calls | grep -c '^200 ')" "1"
mv "$fx" "$SANDBOX/docs/tasks/done/"; : > "$SANDBOX/docs/tmp/fixed"
out="$(run_work 200)"
has "fix landed: proof first" "$out" "running its proof first, with no session"
is  "…lands in review/" "$(where 200)" "review"
is  "…with no session" "$(calls | grep -c '^200 ')" "1"

# The failure names #200's own file too: its own code, its repair round.
plan76
out="$(STUB_200=list STUB_LIST=App/TwoFactorModel.swift run_work)"
has "own file named: repair round" "$out" "Proof: repair round 1 of 1"
is  "…no fix filed" "$(fixof | grep -c .)" "0"
# No member changed the named file.
plan76; sed -i.b 's#App/TwoFactorModel.swift$#App/Other.swift#' "$SANDBOX/docs/tasks/done/201-item.md"
out="$(STUB_200=list STUB_LIST=App/TwoFactorView.swift run_work)"
has "no member's files: repair round" "$out" "Proof: repair round 1 of 1"
is  "…no fix filed" "$(fixof | grep -c .)" "0"
# A task outside any plan.
plan76 none
out="$(STUB_200=list STUB_LIST=App/TwoFactorView.swift run_work)"
has "no plan: repair round" "$out" "Proof: repair round 1 of 1"
is  "…no fix filed" "$(fixof | grep -c .)" "0"
# The owner still in next/ (not landed) is no candidate.
plan76; mv "$SANDBOX/docs/tasks/done/201-item.md" "$SANDBOX/docs/tasks/next/"
out="$(STUB_200=list STUB_LIST=App/TwoFactorView.swift run_work 200)"
has "owner not landed: repair round" "$out" "Proof: repair round 1 of 1"
# Breaker: #200 is itself the open fix for the failing command (Found by: agent, same
# **Tests**): blaming would note the failure on #200 and make it depend on itself.
plan76; printf '**Found by**: agent\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
out="$(STUB_200=list STUB_LIST=App/TwoFactorView.swift run_work 200)"
has "the open fix itself: repair round" "$out" "Proof: repair round 1 of 1"
lacks "…never waits on itself" "$(cat "$SANDBOX"/docs/tasks/*/200-item.md)" "**Depends on**: 200"
# The fix pass cannot file (no task template to file it from): repair round, one line.
plan76; rm "$SANDBOX/docs/tasks/.TEMPLATE-task.md"
out="$(STUB_200=list STUB_LIST=App/TwoFactorView.swift run_work 200)"
has "fix not filed: one plain line" "$out" "the fix on #201 could not be filed: repair round instead"
has "…then the repair round" "$out" "Proof: repair round 1 of 1"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
