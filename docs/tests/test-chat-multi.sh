#!/usr/bin/env bash
# Test: chat <id> <id> … — several tasks talked through in turn, one fresh
# chat.sh child per id. The stub CLI logs the task id (and the pinned model) it
# was handed, so the log shows order, skips and stops.
# The prompt between tasks needs a pseudo-terminal (script(1)); those cases skip without one.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
same()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (want '$3', got '$(tr '\n' ' ' <<<"$2")')"; fi; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
source "$ROOT/docs/tests/lib-pty.sh"
export NO_COLOR=1

board() {
    local b="$TMP/$1" id
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done,blocked} "$b/docs/bugs" "$b/docs/plans" "$b/docs/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
    rm -f "$b/docs/sprintbias/config.local"
    git -C "$b" init -q
    for id in 11 12 13; do
        printf '# Task %s: thing %s\n\n## Problem\n\nSomething.\n' "$id" "$id" > "$b/docs/tasks/backlog/$id-thing-$id.md"
    done
    printf '%s' "$b"
}

# Stub CLI: log the task id from the chat prompt, plus the model the run pinned.
cat > "$TMP/stub" <<'STUB'
#!/usr/bin/env bash
for a in "$@"; do
  id="$(printf '%s\n' "$a" | sed -n 's/^Read the task file at docs\/tasks\/[a-z]*\/\([0-9]*\)-.*/\1/p' | head -1)"
  [ -n "$id" ] && echo "$id${SPRINTBIAS_MODEL_DEFAULT:+ model=$SPRINTBIAS_MODEL_DEFAULT}" >> docs/tmp/chat-log
done
exit 0
STUB
chmod +x "$TMP/stub"

ENVS="env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT SPRINTBIAS_CLI=$TMP/stub"

plain() {  # plain BOARD MODE ARGS… → output, no terminal; exits with chat's rc
    local b="$1" mode="$2"; shift 2
    (cd "$b" && $ENVS SPRINTBIAS_MODE="$mode" bash docs/sprintbias/scripts/chat.sh "$@" </dev/null 2>&1)
}

tty_run() {  # tty_run BOARD ANSWERS ARGS… → output through a pseudo-terminal
    local b="$1" answers="$2"; shift 2
    local cmd="cd '$b' && $ENVS ${TTY_ENV:-} SPRINTBIAS_MODE=exec bash docs/sprintbias/scripts/chat.sh $*; echo rc=\$?"
    # Answers wait in the terminal until chat reads them; with none, the input
    # ends at once and each prompt reads q. The run's rc= line ends the wait.
    ANSWERS="$answers" pty_run "$cmd" 'pty_quiet; printf "%b" "$ANSWERS"; if [ -n "$ANSWERS" ]; then pty_wait "rc=" 20; pty_quiet 5; fi'
}

log() { cat "$1/docs/tmp/chat-log" 2>/dev/null; }

if command -v script >/dev/null 2>&1; then
    echo "Test 1: three ids run in order, a prompt between each"
    B="$(board one)"
    out="$(tty_run "$B" '\n\n' 11 12 13)"
    same "order: 11, 12, 13" "$(log "$B")" "$(printf '11\n12\n13')"
    has "progress: first"      "$out" "[1/3] chat 11"
    has "prompt names next id" "$out" "Next: [2/3] 12 — Enter to continue, q to stop:"
    has "prompt before third"  "$out" "Next: [3/3] 13"
    has "tally: all done"      "$out" "▸ Done: 11 12 13 · Left: none"

    echo "Test 2: q at the prompt stops and lists the ids left"
    B="$(board two)"
    out="$(tty_run "$B" 'q\n' 11 12 13 --model pinned-x)"
    same "only 11 ran" "$(log "$B")" "11 model=pinned-x"
    has "tally: copyable left line" "$out" "▸ Done: 11 · Left: 12 13 → ./sprint.sh chat 12 13 --model pinned-x"
    lacks "12 never started" "$out" "[2/3] chat 12"
else
    echo "  SKIP: no script(1) — terminal prompt cases"
fi

echo "Test 3: a missing id is reported and skipped; off a terminal no prompt"
B="$(board three)"
out="$(plain "$B" exec 11 99 12)"
same "11 and 12 ran" "$(log "$B")" "$(printf '11\n12')"
has "missing: one line" "$out" "✗ No task 99 in blocked/, backlog/, next/, or doing/ — skipped."
has "tally: skipped" "$out" "▸ Done: 11 12 · Skipped: 99 · Left: none"
lacks "no tty: no prompt" "$out" "Enter to continue"

echo "Test 4: a repeated id runs once, first-seen order"
B="$(board four)"
plain "$B" exec 11 12 11 >/dev/null
same "11 then 12, once each" "$(log "$B")" "$(printf '11\n12')"

echo "Test 5: an id-first list is ids only"
B="$(board five)"
for args in "12 bugs" "12 x" "11-13" "11-13 12" "12 11-13"; do
    # shellcheck disable=SC2086
    out="$(plain "$B" exec $args)"; rc=$?
    [ "$rc" -ne 0 ] && ok "rejects: chat $args" || bad "rejects: chat $args (rc 0)"
    has "usage line: chat $args" "$out" "Usage: ./sprint.sh chat <id> [<id> …]"
done
same "nothing ran" "$(log "$B")" ""

echo "Test 6: single id and word-first forms behave as before"
B="$(board six)"
out="$(plain "$B" exec 12)"
same "single id: one run" "$(log "$B")" "12"
lacks "single id: no tally" "$out" "▸ Done:"
out="$(plain "$B" exec newtask "a name")"
has "newtask with a name: creates and chats it" "$out" "-a-name.md"
has "newtask with a name: one chat"            "$(log "$B" | tail -1)" "$(basename "$(ls "$B"/docs/tasks/backlog/*-a-name.md)" | cut -d- -f1)"
out="$(plain "$B" emit plan 12)"; lacks "plan 12: not an id list" "$out" "ids only"
out="$(plain "$B" emit bugs)";    lacks "bugs: not an id list"    "$out" "ids only"
out="$(plain "$B" emit backlog)"; lacks "folder: not an id list"  "$out" "ids only"
out="$(plain "$B" emit)";         lacks "no arg: not an id list"  "$out" "ids only"

echo "Test 7: --model anywhere applies to every task"
B="$(board seven)"
plain "$B" exec --model m-1 11 12 >/dev/null
same "both pinned (leading)" "$(log "$B")" "$(printf '11 model=m-1\n12 model=m-1')"
B="$(board seven-b)"
plain "$B" exec 11 --model m-2 12 >/dev/null
same "both pinned (middle)" "$(log "$B")" "$(printf '11 model=m-2\n12 model=m-2')"

echo "Test 8: emit mode hands the agent one prompt, no child per id"
B="$(board eight)"
out="$(plain "$B" emit 11 12)"
has "one prompt naming both ids" "$out" "one at a time, in this order: 11 12."
[ "$(grep -c 'SprintBias: run the following' <<<"$out")" -eq 1 ] && ok "exactly one prompt" || bad "exactly one prompt"
lacks "no per-task chat prompt" "$out" "Read the task file at"
same "no child ran" "$(log "$B")" ""

echo "Test 9: the leave-session cue names a multi-id run"
grep -qF 'or a multi-id run (\`chat <id> <id> …\`)' "$SB/scripts/chat.sh" \
    && ok "_EXIT_INSTR names multi-id runs" || bad "_EXIT_INSTR names multi-id runs"

echo "Test 10: every id missing → reported, nothing done, non-zero like a single id"
B="$(board ten)"
out="$(plain "$B" exec 98 99)"; rc=$?
[ "$rc" -ne 0 ] && ok "all missing: rc non-zero" || bad "all missing: rc non-zero (rc 0)"
has "all missing: tally" "$out" "▸ Done: none · Skipped: 98 99 · Left: none"
same "all missing: nothing ran" "$(log "$B")" ""

echo "Test 11: a chat that fails is not counted done and is offered again"
B="$(board eleven)"
sed 's/^exit 0$/case " $* " in *"backlog\/12-"*) exit 3 ;; esac; exit 0/' "$TMP/stub" > "$TMP/stub-fail12"
chmod +x "$TMP/stub-fail12"
out="$(cd "$B" && $ENVS SPRINTBIAS_CLI="$TMP/stub-fail12" SPRINTBIAS_MODE=exec \
      bash docs/sprintbias/scripts/chat.sh 11 12 13 --model m-3 </dev/null 2>&1)"; rc=$?
same "all three attempted" "$(log "$B" | cut -d' ' -f1)" "$(printf '11\n12\n13')"
has "tally: failed named, offered again" "$out" "▸ Done: 11 13 · Failed: 12 · Left: none → ./sprint.sh chat 12 --model m-3"
[ "$rc" -ne 0 ] && ok "a failed chat: rc non-zero" || bad "a failed chat: rc non-zero (rc 0)"

echo "Test 12: run twice — the same list works again on the same board"
B="$(board twelve)"
plain "$B" exec 11 12 >/dev/null; out="$(plain "$B" exec 11 12)"; rc=$?
same "second run: same order" "$(log "$B")" "$(printf '11\n12\n11\n12')"
[ "$rc" -eq 0 ] && ok "second run: rc 0" || bad "second run: rc 0 (rc $rc)"

echo "Test 13: the chat bugs all-ids line pastes back as a multi-id run"
B="$(board thirteen)"
line="./sprint.sh chat 11 12 13    # all of them, in order"
# shellcheck disable=SC2086
out="$(eval "plain \"\$B\" exec ${line#./sprint.sh chat }")"
same "pasted line: 11, 12, 13" "$(log "$B")" "$(printf '11\n12\n13')"

echo "Test 14: Ctrl-C during a chat keeps that id in the ids left"
B="$(board fourteen)"
sed 's/^exit 0$/case " $* " in *"backlog\/12-"*) touch docs\/tmp\/in-12; sleep 30 ;; esac; exit 0/' "$TMP/stub" > "$TMP/stub-hang12"
chmod +x "$TMP/stub-hang12"
# Job control gives the run its own process group, so a group SIGINT acts like Ctrl-C.
set -m
(cd "$B" && exec $ENVS SPRINTBIAS_CLI="$TMP/stub-hang12" SPRINTBIAS_MODE=exec \
      bash docs/sprintbias/scripts/chat.sh 11 12 13 --model m-4 </dev/null >"$TMP/int.out" 2>&1) &
pid=$!
set +m
for _ in $(seq 1 50); do [ -e "$B/docs/tmp/in-12" ] && break; sleep 0.2; done
kill -INT -- "-$pid" 2>/dev/null; wait "$pid"; rc=$?
out="$(cat "$TMP/int.out")"
has "interrupted: 12 left and offered again" "$out" "▸ Done: 11 · Left: 12 13 → ./sprint.sh chat 12 13 --model m-4"
[ "$rc" -eq 130 ] && ok "interrupted: rc 130" || bad "interrupted: rc 130 (rc $rc)"

if command -v script >/dev/null 2>&1; then
    echo "Test 15: 'quit' at the prompt stops, like q"
    B="$(board fifteen)"
    out="$(tty_run "$B" 'quit\n' 11 12)"
    same "quit: only 11 ran" "$(log "$B")" "11"
    has "quit: tally" "$out" "▸ Done: 11 · Left: 12 → ./sprint.sh chat 12"

    echo "Test 16: end of input (Ctrl-D) at the prompt stops, opening no session"
    B="$(board sixteen)"
    out="$(tty_run "$B" '' 11 12)"
    same "Ctrl-D: only 11 ran" "$(log "$B")" "11"
    has "Ctrl-D: tally" "$out" "▸ Done: 11 · Left: 12 → ./sprint.sh chat 12"

    echo "Test 17: a missing id is skipped without asking to continue to it"
    B="$(board seventeen)"
    out="$(tty_run "$B" '\n' 11 99 12)"
    same "missing mid-list: 11 and 12 ran" "$(log "$B")" "$(printf '11\n12')"
    lacks "no prompt for the missing id" "$out" "Next: [2/3] 99"
    has "prompt for the next real id" "$out" "Next: [3/3] 12"
    has "tally" "$out" "▸ Done: 11 12 · Skipped: 99 · Left: none"

    echo "Test 18: q after a failed chat still exits non-zero"
    B="$(board eighteen)"
    out="$(TTY_ENV="SPRINTBIAS_CLI=$TMP/stub-fail12" tty_run "$B" 'q\n' 12 11)"
    has "q after failure: tally" "$out" "Failed: 12 · Left: 11 → ./sprint.sh chat 12 11"
    has "q after failure: rc 1" "$out" "rc=1"
fi

echo ""
pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
