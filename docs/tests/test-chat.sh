#!/usr/bin/env bash
# Test: chat — every way a person talks work through, one section each (the
# chat <folder> sweep is in test-chat-folder.sh, -plan.sh and -end.sh):
#   stub   → chat <id> on a stub drafts the brief from project context (emit
#            prompt lists features and ideas; FILL-IN drafts, sizes, asks only
#            multiple-choice questions); a defined task keeps REFINE, SPLIT,
#            STRESS-TEST
#   multi  → chat <id> <id> …: one fresh chat.sh child per id, in order, with
#            skips, stops and the pinned model
#   sprint → bare chat and chat sprint: the next/ sweep with the structural
#            preflight first, in a pipe and on a terminal; empty next/ names plan
#   bugs   → chat bugs: TASK copies + gleans + deletes, FIXED discards, DECIDE
#            files the question as an open question; no menu
# The terminal cases drive the real scripts through a pseudo-terminal
# (script(1)) and skip without one. Stub CLI, no live AI.

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat.sh"

# ══ chat <id> on a stub task: the emitted prompt drafts the brief from project context ══
echo "=== stub ==="
TMP="$ROOT_TMP/stub"; mkdir -p "$TMP"

board() {  # board NAME → a sandbox with a stub task (11) and a defined task (12)
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/plans" "$b/docs/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
    rm -f "$b/docs/sprintbias.local.conf"
    git -C "$b" init -q
    printf '# Task 11: export invoices\n\n## Problem\n\nThis task is not defined yet.\n' \
        > "$b/docs/tasks/backlog/11-export-invoices.md"
    printf '# Task 12: login works\n\n## Problem\n\nUsers cannot log in.\n\n## Done when (automated)\n\n- [ ] Login passes `bash t.sh`\n' \
        > "$b/docs/tasks/backlog/12-login-works.md"
    printf '%s' "$b"
}

ENVS="env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT SPRINTBIAS_CLI=/bin/false"
emit() { (cd "$1" && $ENVS SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/chat.sh "$2" </dev/null 2>&1); }

echo "Test 1: CONTEXT lists features and ideas (name + title), dotfiles left out"
B="$(board ctx)"
mkdir -p "$B/docs/features" "$B/docs/ideas"
printf '# Feature: Billing\n' > "$B/docs/features/billing.md"
printf '# Idea: CSV everywhere\n' > "$B/docs/ideas/csv-everywhere.md"
printf '# Template\n' > "$B/docs/features/.TEMPLATE-feature.md"
printf '# Template\n' > "$B/docs/ideas/.TEMPLATE-idea.md"
out="$(emit "$B" 11)"
has   "features line"         "$out" "- project features in docs/features/ (1 —"
has   "feature name + title"  "$out" "  - billing.md: Feature: Billing"
has   "ideas line"            "$out" "- project ideas in docs/ideas/ (1 —"
has   "idea name + title"     "$out" "  - csv-everywhere.md: Idea: CSV everywhere"
# The task template is named on purpose (task 775); feature and idea templates stay out of CONTEXT.
lacks "feature template skipped" "$out" ".TEMPLATE-feature"
lacks "idea template skipped"    "$out" ".TEMPLATE-idea"

echo "Test 2: more than 20 files → first 20 with a count"
for i in $(seq -w 1 23); do printf '# Feature %s\n' "$i" > "$B/docs/features/f$i.md"; done
out="$(emit "$B" 11)"
has   "count shown"     "$out" "(first 20 of 24 —"
has   "20th listed"     "$out" "  - f19.md: Feature 19"
lacks "21st left out"   "$out" "  - f20.md"

echo "Test 3: a missing or empty folder adds no line"
B="$(board none)"
out="$(emit "$B" 11)"
lacks "no features line (missing)" "$out" "- project features"
lacks "no ideas line (missing)"    "$out" "- project ideas"
mkdir -p "$B/docs/features" "$B/docs/ideas"
printf '# Template\n' > "$B/docs/ideas/.TEMPLATE-idea.md"
out="$(emit "$B" 11)"
lacks "no features line (empty)"         "$out" "- project features"
lacks "no ideas line (template only)"    "$out" "- project ideas"

echo "Test 4: FILL-IN drafts first from the project's context"
has   "draft first"          "$out" "DRAFT FIRST"
has   "reads linked items"   "$out" "linked Feature / Plan / Parent, the project map, CONTEXT"
has   "reads past decisions" "$out" "- Decided: lines in review/ and done/ tasks on the same area"
has   "opens with a draft"   "$out" "Open with a proposed Problem and Done when (automated), never an open question."
lacks "old open question gone" "$out" "Open: what is the problem, and what does done look like?"

echo "Test 5: FILL-IN sizes the work"
has "pick and say"  "$out" "SIZE IT and say which:"
has "small"         "$out" "small (the Problem is enough; Done when points at the project's own standards and tests; one confirm, then finish)"
has "one job"       "$out" "one job (fill the gaps the context leaves with the REFINE loop)"
has "bigger"        "$out" "bigger (SPLIT, or ./sprint.sh newplan when the pieces form a plan)"

echo "Test 6: multiple choice, only when needed"
has "only unsettled"   "$out" "ASK ONLY what the context cannot settle"
# One question at a time, as numbered options with one (suggested): the shared
# Conversation Method says it once, and the chat prompt carries the method.
has "numbered options" "$out" "numbered list of options. Mark the option best practice supports"
has "owner altitude"   "$out" "product-owner altitude (outcome, user, scope)"
has "no-question path" "$out" "When the context settles everything, write the draft and ask one confirm."

echo "Test 7: a defined task keeps REFINE, SPLIT and STRESS-TEST"
B="$(board defined)"
before="$(emit "$B" 12)"
mkdir -p "$B/docs/features"; printf '# Feature: Auth\n' > "$B/docs/features/auth.md"
out="$(emit "$B" 12)"
has "refine"       "$out" "═══ MODE: REFINE — one rough job ═══"
has "split"        "$out" "═══ MODE: SPLIT — several pieces ═══"
has "stress-test"  "$out" "═══ MODE: STRESS-TEST — already looks defined ═══"
added="$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$out") | grep '^>' )"
removed="$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$out") | grep '^<' )"
if [ -z "$removed" ] && [ "$added" = "$(printf '> - project features in docs/features/ (1 — open the ones this task touches):\n>   - auth.md: Feature: Auth')" ]; then
    ok "features line is the only added context"
else
    bad "features line is the only added context (added: $added; removed: $removed)"
fi

echo "Test 8: odd files list safely (breaker cases)"
B="$(board odd)"
mkdir -p "$B/docs/features/dir.md" "$B/docs/ideas/sources/2026-01-01-0000"
printf '# T %%s \\n back\\slash $(touch %s/PWNED)\r\n' "$B" > "$B/docs/features/a b.md"
printf 'no heading here\n' > "$B/docs/features/noh.md"
printf '# Locked\n' > "$B/docs/features/locked.md"; chmod 000 "$B/docs/features/locked.md"
printf '# Imported source\n' > "$B/docs/ideas/sources/2026-01-01-0000/brief.md"
printf '\357\273\277# Saved on Windows\r\n\r\n```sh\r\n# not a title\r\n```\r\n' > "$B/docs/ideas/bom.md"
printf -- '---\nkind: idea\n---\n\n```sh\n# install deps\n```\n# Fenced first\n' > "$B/docs/ideas/fence.md"
out="$(emit "$B" 11)"; rc=$?
again="$(emit "$B" 11)"
chmod 644 "$B/docs/features/locked.md"
[ "$rc" -eq 0 ] && ok "unreadable file does not stop chat" || bad "unreadable file does not stop chat (rc $rc)"
has   "title kept literally"     "$out" '  - a b.md: T %s \n back\slash $(touch '
[ -e "$B/PWNED" ] && bad "title is never run" || ok "title is never run"
lacks "CR stripped"              "$out" $'back\\slash $(touch '"$B"$'/PWNED)\r'
has   "no H1 → name only"        "$out" $'  - noh.md\n'
has   "unreadable → name only"   "$out" "  - locked.md"
lacks "folder named .md skipped" "$out" "  - dir.md"
has   "count is files only"      "$out" "- project features in docs/features/ (3 —"
lacks "sources/ not listed"      "$out" "brief.md"
has   "BOM stripped from the H1"  "$out" "  - bom.md: Saved on Windows"
has   "code-fence # is no title"  "$out" "  - fence.md: Fenced first"
[ "$again" = "$out" ] && ok "second run emits the same prompt" || bad "second run emits the same prompt"

echo "Test 8b: the shell bumps **Refined** when the session changed the task file (task 712)"
# Stub CLI for exec mode: edits the task file when CHAT_EDIT=1, else touches nothing.
cat > "$TMP/edit-stub" <<'STUB'
#!/usr/bin/env bash
f="$(printf '%s\n' "$@" | sed -n 's/^Read the task file at \([^,]*\),.*/\1/p' | head -1)"
[ "${CHAT_EDIT:-0}" = 1 ] && [ -f "$f" ] && printf '\n## Notes\n\n- Decided: CSV, because spreadsheets.\n' >> "$f"
exit 0
STUB
chmod +x "$TMP/edit-stub"
run_exec() { (cd "$1" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT \
    SPRINTBIAS_CLI="$TMP/edit-stub" SPRINTBIAS_MODE=exec CHAT_EDIT="$2" bash docs/sprintbias/scripts/chat.sh "$3" </dev/null 2>&1); }
refined() { grep -m1 '^\*\*Refined\*\*:' "$1" 2>/dev/null; }
RB="$(board refined)"
T="$RB/docs/tasks/backlog/12-login-works.md"
awk 'NR==2 { print ""; print "**Created**: 2026-11-29"; print "**Refined**: 2" } { print }' "$T" > "$T.tmp" && mv "$T.tmp" "$T"
run_exec "$RB" 0 12 >/dev/null
same "unchanged file: Refined stays" "$(refined "$T")" "**Refined**: 2"
out="$(run_exec "$RB" 1 12)"
same "changed file: Refined +1" "$(refined "$T")" "**Refined**: 3"
has  "the bump is reported" "$out" "▸ Refined: 3 (12-login-works.md)"
same "one Refined line" "$(grep -c '^\*\*Refined\*\*:' "$T")" "1"
run_exec "$RB" 0 12 >/dev/null
same "run again, unchanged: stays" "$(refined "$T")" "**Refined**: 3"
T11="$RB/docs/tasks/backlog/11-export-invoices.md"
run_exec "$RB" 1 11 >/dev/null
same "no Refined field: added as 1" "$(refined "$T11")" "**Refined**: 1"
same "added after the H1, before the body" "$(sed -n 2p "$T11")" "**Refined**: 1"
out="$(emit "$RB" 12)"
has  "emit: the agent raises it (no shell after an emitted prompt)" "$out" "raise its **Refined**: header by one"
lacks "the old Refine record is gone" "$out" "## Refine (round"

echo "Test 9: real entry point — ./sprint.sh chat from a subfolder, task in next/"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"; mkdir -p "$B/sub"
mv "$B/docs/tasks/backlog/11-export-invoices.md" "$B/docs/tasks/next/"
out="$(cd "$B/sub" && $ENVS SPRINTBIAS_MODE=emit ../sprint.sh chat 11 </dev/null 2>&1)"
has "features listed from subfolder" "$out" "- project features in docs/features/ (3 —"
has "FILL-IN reached"                "$out" "DRAFT FIRST"
has "unready next/ task returns to backlog/" "$out" "mv docs/tasks/next/11-export-invoices.md docs/tasks/backlog/11-export-invoices.md"
lacks "no blocked/ route"            "$out" "blocked/"

# ══ chat <id> <id> …: several tasks in turn, one fresh chat.sh child per id ══
echo "=== multi ==="
TMP="$ROOT_TMP/multi"; mkdir -p "$TMP"

board() {
    local b="$TMP/$1" id
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/bugs" "$b/docs/plans" "$b/docs/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
    rm -f "$b/docs/sprintbias.local.conf"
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

# No terminal means no controlling one: setsid drops it, so a `read </dev/tty`
# fails at once instead of waiting on the keyboard of whoever ran the suite.
plain() {  # plain BOARD MODE ARGS… → output, no terminal; exits with chat's rc
    local b="$1" mode="$2"; shift 2
    (cd "$b" && $ENVS SPRINTBIAS_MODE="$mode" python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' \
        bash docs/sprintbias/scripts/chat.sh "$@" </dev/null 2>&1)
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
has "missing: one line" "$out" "✗ No task 99 in backlog/, next/, or doing/ — skipped."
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
for w in newtask newplan; do
    out="$(plain "$B" exec $w "a name")"; rc=$?
    same "chat $w: one retired line" "$out" "chat $w is retired: use ./sprint.sh $w"
    [ "$rc" -eq 1 ] && ok "chat $w: exit 1" || bad "chat $w: exit 1 (rc $rc)"
done
out="$(plain "$B" exec blocked)"; rc=$?
same "chat blocked: one retired line" "$out" "chat blocked is retired: undefined work lives in backlog/ → ./sprint.sh chat backlog"
[ "$rc" -eq 1 ] && ok "chat blocked: exit 1" || bad "chat blocked: exit 1 (rc $rc)"
same "chat blocked: nothing ran" "$(log "$B")" "12"
same "retired words: nothing created" "$(ls "$B"/docs/tasks/backlog/ "$B"/docs/plans/ | grep -c 'a-name')" "0"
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
# python3 restores SIGINT first: a script started with & (four copies at once)
# inherits it ignored, and bash cannot trap a signal ignored at its start.
set -m
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
(cd "$B" && exec $ENVS SPRINTBIAS_CLI="$TMP/stub-hang12" SPRINTBIAS_MODE=exec \
      python3 -c 'import os, signal, sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(sys.argv[1], sys.argv[1:])' \
      bash docs/sprintbias/scripts/chat.sh 11 12 13 --model m-4 </dev/null >"$TMP/int.out" 2>&1) &
pid=$!
set +m
for _ in $(seq 1 300); do [ -e "$B/docs/tmp/in-12" ] && break; sleep 0.2; done   # up to 60s: a loaded machine runs chat 11 slowly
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

# ══ bare chat and chat sprint: the next/ sweep, structural preflight first ══
echo "=== sprint ==="
sprint_board() {  # sprint_board NAME → a board whose next/ task 5 depends on a missing 99
    local b; b="$(board "$1")"
    printf '# Task 5: five\n\n**Depends on**: 99\n\n## Problem\n\nx\n' > "$b/docs/tasks/next/5-five.md"
    printf '%s' "$b"
}
echo "Test 1: empty next/ exits 0 and names ./sprint.sh plan"
B="$(board sprint-empty)"
out="$(plain "$B" exec)"; rc=$?
has "empty: names plan" "$out" "next/ is empty — no sprint to walk. Queue one first:  ./sprint.sh plan"
[ "$rc" -eq 0 ] && ok "empty: exit 0" || bad "empty: exit 0 (rc $rc)"

echo "Test 2: in a pipe, bare chat and chat sprint run the preflight, then the next/ sweep"
B="$(sprint_board sprint-pipe)"
for args in "" sprint; do
    # shellcheck disable=SC2086
    out="$(plain "$B" exec $args)"
    has "pipe '${args:-bare}': next/ sweep" "$out" "=== Sweep next/: 1 task(s), one at a time ==="
    has "pipe '${args:-bare}': dangling edge"  "$out" "[INTEGRITY] Task 5: declares 'Depends on: 99' but task 99 exists in no stage (broken edge)"
    lacks "pipe '${args:-bare}': no menu" "$out" "New task"
done
out="$(plain "$B" emit)"
has "emit: the walk rules carry the finding" "$out" "STRUCTURAL FINDINGS"
has "emit: dangling edge in the prompt" "$out" "Depends on: 99"

if [ "$HAVE_PTY" -eq 1 ]; then
    echo "Test 3: on a terminal, bare chat opens on the sprint walk (no menu)"
    B="$(sprint_board sprint-tty)"
    out="$(tty_run "$B" 'q\n')"
    has "tty: preflight first" "$out" "structural finding(s), most-blocking first"
    has "tty: dangling edge" "$out" "Depends on: 99"
    lacks "tty: no menu" "$out" "New task"
    has "tty: rc 0" "$out" "rc=0"
else
    echo "  SKIP: no script(1) — terminal sprint walk"
fi

# ══ chat bugs: the sort acts on each lane with no menu ══
echo "=== bugs ==="
TMP="$ROOT_TMP/bugs"; mkdir -p "$TMP"
if [ "$HAVE_PTY" -eq 0 ]; then echo "  SKIP: no script(1)"; else

BUG=docs/bugs/3-buttons-on-dashboard-are-odd.md

board() {
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/bugs" "$b/docs/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
    rm -f "$b/docs/sprintbias.local.conf"
    git -C "$b" init -q
    printf '# Bug 3: buttons on dashboard are odd\n\n**Severity:** LOW\n\n## Problem\n\nThe buttons look inconsistent.\n\n## Steps to reproduce\n\n1.\n\n## Success criteria\n\n- [ ]\n\n## Notes\n\n' \
        > "$b/$BUG"
    printf '%s' "$b"
}

# Stub CLI: the verdict prompt gets the lane in STUB_LANE (default TASK) and
# logs that it ran; the glean prompt (it names a Task file) appends a marker
# to that task, or fails when GLEAN_FAIL is set.
cat > "$TMP/stub" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
t="$(printf '%s\n' "$prompt" | sed -n 's/^Task file:  \([^ ]*\) .*/\1/p' | head -1)"
if [ -n "$t" ]; then
  [ -n "${GLEAN_FAIL:-}" ] && exit 1
  printf '\n- Decided: GLEANED, because the stub ran\n' >> "$t"; exit 0
fi
echo verdict >> docs/tmp/stub-verdicts
printf 'LANE: %s\nSUMMARY: The cards differ.\nQUESTION: %s\nSTANDARD: `docs/guides/design-system.md` → Dashboard action cards\n' \
  "${STUB_LANE:-TASK}" "$([ "${STUB_LANE:-}" = DECIDE ] && echo 'Which card layout is right?' || echo none)"
STUB
chmod +x "$TMP/stub"

sweep() {  # sweep BOARD [ENV...] → the sweep's output on a terminal
    local b="$1"; shift
    local cmd="cd '$b' && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT SPRINTBIAS_MODE=exec SPRINTBIAS_CLI='$TMP/stub' $* bash docs/sprintbias/scripts/chat-bugs.sh"
    pty_run "$cmd"   # the sort asks nothing: no keys to type
}

echo "Test 1: TASK copies, gleans, deletes — no menu"
B="$(board one)"
out="$(sweep "$B")"
lacks "task: no per-bug menu" "$out" "[c] Create task"
has "task: lane shown" "$out" "TASK → backlog"
has "task: names the standard" "$out" "Standard: \`docs/guides/design-system.md\` → Dashboard action cards"
t="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | head -1)"
[ -n "$t" ] && ok "task: fix task in backlog/" || bad "task: fix task in backlog/"
body="$(cat "$t" 2>/dev/null)"
has "task: report copied" "$body" "The buttons look inconsistent."
has "task: standard carried" "$body" "**Standard:** \`docs/guides/design-system.md\` → Dashboard action cards"
has "task: glean pass ran"   "$body" "- Decided: GLEANED"
[ -z "$(git -C "$B" diff --cached --name-only)" ] && ok "task: nothing staged, the task stays untracked" || bad "task: nothing staged ($(git -C "$B" diff --cached --name-only | tr '\n' ' '))"
[ ! -f "$B/$BUG" ] && ok "task: report deleted" || bad "task: report deleted"
has "task: tally" "$out" "Tasks (backlog/):   1"
has "task: copyable chat line" "$out" "./sprint.sh chat $(basename "$t" | cut -d- -f1)    # Fix: buttons on dashboard are odd"
lacks "task: one task, no all-ids line" "$out" "# all of them, in order"

echo "Test 2: a failed glean keeps the copy"
B="$(board two)"
out="$(sweep "$B" GLEAN_FAIL=1)"
t="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | head -1)"
body="$(cat "$t" 2>/dev/null)"
has "glean fail: copy stands" "$body" "The buttons look inconsistent."
has "glean fail: says so"     "$out" "kept the report's copy"
[ ! -f "$B/$BUG" ] && ok "glean fail: report still deleted" || bad "glean fail: report still deleted"

echo "Test 3: FIXED discards"
B="$(board three)"
out="$(sweep "$B" STUB_LANE=FIXED)"
has "fixed: lane shown" "$out" "FIXED → discarded"
[ ! -f "$B/$BUG" ] && ok "fixed: report deleted" || bad "fixed: report deleted"
[ -z "$(ls "$B"/docs/tasks/backlog/*.md 2>/dev/null)" ] && ok "fixed: no task" || bad "fixed: no task"
has "fixed: evidence listed" "$out" "3-buttons-on-dashboard-are-odd.md — The cards differ."
has "fixed: says the report is deleted" "$out" "Discarded as fixed (the report is deleted):"
lacks "fixed: no promise of git history" "$out" "git history"

echo "Test 4: DECIDE files a task that waits on the question"
B="$(board four)"
out="$(sweep "$B" STUB_LANE=DECIDE)"
lacks "decide: no prompt" "$out" "[t]"
has "decide: lane shown" "$out" "DECIDE → backlog, waiting on your answer"
t="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | head -1)"
[ -n "$t" ] && ok "decide: task in backlog/" || bad "decide: task in backlog/"
[ ! -f "$B/$BUG" ] && ok "decide: report deleted" || bad "decide: report deleted"
q="$(cd "$ROOT" && bash -c 'source src/docs/sprintbias/lib.sh; sprintbias_open_questions "$1"' _ "$t")"
has "decide: question is open on the task" "$q" "Which card layout is right?"
has "decide: summary lists it" "$out" "./sprint.sh chat $(basename "$t" | cut -d- -f1)    # waiting on you: Which card layout is right?"
has "decide: tally" "$out" "Waiting on you:     1"

echo "Test 5: several tasks get one all-ids chat line"
B="$(board five)"
sed 's/Bug 3: buttons on dashboard are odd/Bug 4: header wraps/' "$B/$BUG" > "$B/docs/bugs/4-header-wraps.md"
out="$(sweep "$B")"
ids="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | xargs -n1 basename | cut -d- -f1 | sort -n | tr '\n' ' ' | sed 's/ $//')"
[ "$(wc -w <<<"$ids")" -eq 2 ] && ok "several: two fix tasks" || bad "several: two fix tasks (got: $ids)"
has "several: all-ids line" "$out" "./sprint.sh chat $ids    # all of them, in order"
fi


echo ""
pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
