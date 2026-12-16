#!/usr/bin/env bash
# Test: a stubbed work run stays cheap in process starts (task 879).
#
# One work run on one READY task (lib-work-stub.sh's board, STUB_PAUSE=0)
# runs twice: once plain, to check its outcomes (review/ landing, the Proof
# line, the sign-off list), and once counted.
#
# The count: BASH_ENV loads a DEBUG trap (set -T, so functions, command
# substitutions and subshells inherit it) into every bash the run starts
# except the stub CLI. Before each simple command the trap records the pid of
# the shell running it and the command's first word. Each distinct pid is one
# bash process (a fork or a script); each word `type -t` reads as `file` is one
# external command start; the count is their sum. A forked pipeline member
# that is a builtin is not seen, so the count reads low by a constant few.
# Bash 3.2 has neither BASHPID nor BASH_XTRACEFD, so the pid comes from a
# child sh's PPID, and a trace on stderr would lose the lines a script sends to
# /dev/null. The counted run is slow (three process starts per command).
# The count is the code's fixed path, so it reads the same under any load
# (#987). Starts whose number depends on how fast another process moves are
# left out: `sleep` (work.sh's _wait_wake polls in 0.05 s steps until a job
# is gone), the `ps` in _sprintbias_marked_pids (a sweep looks a mark up only
# while a marked process is still alive) and every start in
# sprintbias_kill_tree (it polls until what it stopped has exited). The
# result watch's grace is pinned past the run (SPRINTBIAS_KILL_GRACE=600), so
# its after-grace stop never runs because a loaded machine was slow to let a
# session exit.
#
# Baseline: 637 process starts (2026-12-11: 371 bash processes, 266
# external commands). The check fails above half of it.
set -euo pipefail
STUB_PAUSE=0
# shellcheck source=docs/tests/lib-work-stub.sh
. "$(dirname "$0")/lib-work-stub.sh"
BASELINE=637
LIMIT=$((BASELINE / 2))

echo "Test: a stubbed work run starts at most $LIMIT processes"

# --- Outcomes ---------------------------------------------------------------
task 901
out="$(work)"
check "the task lands in review/" '[ -f "$B/docs/tasks/review/901-thing-901.md" ]'
check "it keeps its Proof line" 'grep -q "^\*\*Proof\*\*: " "$B/docs/tasks/review/901-thing-901.md"'
check "the sign-off list prints" 'printf "%s\n" "$out" | grep -qF "Your turn — 1 task(s) built and waiting for you in docs/tasks/review/" && printf "%s\n" "$out" | grep -qF "./sprint.sh ship --accept 901"'
check "the run ends with its tally" 'printf "%s\n" "$out" | grep -qF "Done: 1 completed, 0 failed, 0 incomplete, 0 skipped"'

# --- Count ------------------------------------------------------------------
task 902
FK_OUT="$TMP/count"
: > "$FK_OUT"
cat > "$TMP/count.rc" <<'RC'
# $0 reads "bash" while BASH_ENV loads, so the stub is known by its command line.
case "$(ps -o args= -p $$)" in *"$FK_SKIP"*) ;; *)
    set -T
    trap '_fk_c=$BASH_COMMAND; [ -n "${_fk_p[BASH_SUBSHELL]:-}" ] || _fk_p[BASH_SUBSHELL]=$(exec /usr/bin/env -i /bin/sh -c "echo \$PPID"); printf "%s %s %s\n" "${_fk_p[BASH_SUBSHELL]}" "${_fk_c%%[[:space:]]*}" "${FUNCNAME[0]:-}" >> "$FK_OUT"' DEBUG ;;
esac
RC
out2="$(SPRINTBIAS_KILL_GRACE=600 FK_OUT="$FK_OUT" FK_SKIP="$STUB" BASH_ENV="$TMP/count.rc" work)"
check "the counted run lands its task too" '[ -f "$B/docs/tasks/review/902-thing-902.md" ]'

# One bash process per distinct pid; one whose first command runs in
# sprintbias_kill_tree is that sweep's poll (see the header).
forks=$(awk '!seen[$1]++ && $3 != "sprintbias_kill_tree" { n++ } END { print n + 0 }' "$FK_OUT")
# Words that read as a program on PATH, in a shell with no functions defined;
# the timing-bound starts (see the header) are left out.
words="$(awk '$2 ~ /^[A-Za-z0-9_.\/+-]+$/ && $2 != "sleep" && $3 != "sprintbias_kill_tree" &&
    !($2 == "ps" && $3 == "_sprintbias_marked_pids") { print $2 }' "$FK_OUT" | sort | uniq -c)"
ext=$(printf '%s\n' "$words" | env -i PATH="$PATH" /bin/bash -c '
    n=0
    while read -r c w; do
        [ -n "$w" ] || continue
        [ "$(type -t -- "$w" 2>/dev/null)" = file ] && n=$((n + c))
    done
    echo "$n"')
total=$((forks + ext))
echo "  count: $total ($forks bash processes, $ext external commands; limit $LIMIT)"
if [ -n "${FK_SHOW:-}" ]; then
    printf '%s\n' "$words" | sort -rn | head -40
fi
check "the run starts at most half the baseline ($total ≤ $LIMIT)" '[ "$total" -le "$LIMIT" ]'
check "the count saw the run (more than 50 starts)" '[ "$total" -gt 50 ]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
