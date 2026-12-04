#!/usr/bin/env bash
# Test: chat — every way a person talks work through, one section each:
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
#   folder → chat <folder>: the per-task card, fallbacks, the suggested key,
#            the one-ahead prefetch, both prompts, and [p] to a plan
# The terminal cases drive the real scripts through a pseudo-terminal
# (script(1)) and skip without one. Stub CLI, no live AI.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
same()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (want '$3', got '$(tr '\n' ' ' <<<"$2")')"; fi; }

ROOT_TMP="$(mktemp -d)"
SLOW="29.$$7"   # the folder stub's slow sleep, unique to this run so copies can share a machine
trap 'pkill -f "sleep $SLOW\$" 2>/dev/null; rm -rf "$ROOT_TMP"' EXIT
source "$ROOT/docs/tests/lib-pty.sh"
export NO_COLOR=1
HAVE_PTY=0; command -v script >/dev/null 2>&1 && HAVE_PTY=1

# ══ chat <id> on a stub task: the emitted prompt drafts the brief from project context ══
echo "=== stub ==="
TMP="$ROOT_TMP/stub"; mkdir -p "$TMP"

board() {  # board NAME → a sandbox with a stub task (11) and a defined task (12)
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/plans" "$b/docs/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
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
has   "reads linked items"   "$out" "the linked Feature / Plan / Parent, the project map, the features and ideas in CONTEXT"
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
has "owner altitude"   "$out" "product-owner altitude (outcome, user, scope; never how to build it)"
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
cp "$ROOT/sprint.sh" "$B/sprint.sh"; mkdir -p "$B/sub"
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
    cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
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
set -m
(cd "$B" && exec $ENVS SPRINTBIAS_CLI="$TMP/stub-hang12" SPRINTBIAS_MODE=exec \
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
    cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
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

sweep() {  # sweep BOARD ANSWER [ENV...] → the sweep's output, answering one prompt
    local b="$1" choice="$2"; shift 2
    local cmd="cd '$b' && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT SPRINTBIAS_MODE=exec SPRINTBIAS_CLI='$TMP/stub' $* bash docs/sprintbias/scripts/chat-bugs.sh"
    pty_run "$cmd" "sleep 4; printf '%s\\n' '$choice'; sleep 2"
}

echo "Test 1: TASK copies, gleans, deletes — no menu"
B="$(board one)"
out="$(sweep "$B" s)"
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
out="$(sweep "$B" s GLEAN_FAIL=1)"
t="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | head -1)"
body="$(cat "$t" 2>/dev/null)"
has "glean fail: copy stands" "$body" "The buttons look inconsistent."
has "glean fail: says so"     "$out" "kept the report's copy"
[ ! -f "$B/$BUG" ] && ok "glean fail: report still deleted" || bad "glean fail: report still deleted"

echo "Test 3: FIXED discards"
B="$(board three)"
out="$(sweep "$B" s STUB_LANE=FIXED)"
has "fixed: lane shown" "$out" "FIXED → discarded"
[ ! -f "$B/$BUG" ] && ok "fixed: report deleted" || bad "fixed: report deleted"
[ -z "$(ls "$B"/docs/tasks/backlog/*.md 2>/dev/null)" ] && ok "fixed: no task" || bad "fixed: no task"
has "fixed: evidence listed" "$out" "3-buttons-on-dashboard-are-odd.md — The cards differ."
has "fixed: says the report is deleted" "$out" "Discarded as fixed (the report is deleted):"
lacks "fixed: no promise of git history" "$out" "git history"

echo "Test 4: DECIDE files a task that waits on the question"
B="$(board four)"
out="$(sweep "$B" s STUB_LANE=DECIDE)"
lacks "decide: no prompt" "$out" "[t]"
has "decide: lane shown" "$out" "DECIDE → backlog, waiting on your answer"
t="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | head -1)"
[ -n "$t" ] && ok "decide: task in backlog/" || bad "decide: task in backlog/"
[ ! -f "$B/$BUG" ] && ok "decide: report deleted" || bad "decide: report deleted"
q="$(cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_open_questions "$1"' _ "$t")"
has "decide: question is open on the task" "$q" "Which card layout is right?"
has "decide: summary lists it" "$out" "./sprint.sh chat $(basename "$t" | cut -d- -f1)    # waiting on you: Which card layout is right?"
has "decide: tally" "$out" "Waiting on you:     1"

echo "Test 5: several tasks get one all-ids chat line"
B="$(board five)"
sed 's/Bug 3: buttons on dashboard are odd/Bug 4: header wraps/' "$B/$BUG" > "$B/docs/bugs/4-header-wraps.md"
out="$(sweep "$B" s)"
ids="$(ls "$B"/docs/tasks/backlog/*-fix-*.md 2>/dev/null | xargs -n1 basename | cut -d- -f1 | sort -n | tr '\n' ' ' | sed 's/ $//')"
[ "$(wc -w <<<"$ids")" -eq 2 ] && ok "several: two fix tasks" || bad "several: two fix tasks (got: $ids)"
has "several: all-ids line" "$out" "./sprint.sh chat $ids    # all of them, in order"
fi

# ══ chat <folder>: the per-task card and the one-ahead prefetch ══
echo "=== folder ==="
TMP="$ROOT_TMP/folder"; mkdir -p "$TMP"
if [ "$HAVE_PTY" -eq 0 ]; then echo "  SKIP: no script(1)"; else

ago() { python3 -c 'import datetime,sys; print(datetime.date.today() - datetime.timedelta(days=int(sys.argv[1])))' "$1"; }

board() {  # board NAME -> a scratch project with an empty backlog/
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/tmp" "$b/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    rm -f "$b/docs/sprintbias.local.conf" "$b/docs/project.md"
    git -C "$b" init -q
    printf '%s' "$b"
}

task() {  # task BOARD ID CREATED [REPLY] -> backlog task whose stub reply is REPLY
    local f="$1/docs/tasks/backlog/$2-task-$2.md"
    printf '# Task %s: task %s\n\n**Created**: %s\n**Depends on**: none\n\n## Problem\n\nX.\n' "$2" "$2" "$3" > "$f"
    [ $# -ge 4 ] && printf '%s\n' "$4" > "$1/docs/tmp/reply-$2-task-$2.md"
}

FULL='STATUS: READY
ALIGNMENT: 8
RELEVANCE: RELEVANT
SOLVES: Adds the export button.
IMPACT: Touches app/export.ts and the toolbar.
WORKABLE: WORKABLE
RECOMMENDATION: Commit it to the sprint.'

# Stub CLI: logs each verdict prompt's task file, keeps the last prompt, sleeps
# when docs/tmp/slow-<task> exists, and replies with docs/tmp/reply-<task>
# (else the FULL card).
cat > "$TMP/stub" <<STUB
#!/usr/bin/env bash
prompt=""
while [ \$# -gt 0 ]; do case "\$1" in -p) prompt="\$2"; shift 2 ;; *) shift ;; esac; done
f="\$(printf '%s\n' "\$prompt" | sed -n 's/^Read the task file at: //p' | head -1)"
n="\$(basename "\$f")"
echo "\$f" >> docs/tmp/stub-log
printf '%s\n' "\$prompt" > docs/tmp/last-prompt
[ -f "docs/tmp/slow-\$n" ] && sleep $SLOW
if [ -f "docs/tmp/reply-\$n" ]; then cat "docs/tmp/reply-\$n"; else cat <<'EOF'
$FULL
EOF
fi
STUB
chmod +x "$TMP/stub"

# sweep BOARD SCRIPT [ENV...] -> sweep output; SCRIPT is shell run as the
# terminal's typist (sleep, printf keys, edit files) with BOARD as cwd.
sweep() {
    local b="$1" typist="$2"; shift 2
    local cmd="cd '$b' && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT SPRINTBIAS_MODE=exec SPRINTBIAS_CLI='$TMP/stub' TMPDIR='$b/tmp' $* bash docs/sprintbias/scripts/chat-folder.sh backlog"
    pty_run "$cmd" "cd '$b' && { $typist
}" | tr -d '\r'
}

# A typist step that times out writes one line here; typist_tally prints each as
# a FAIL and counts it (the typist's own output goes into the terminal).
TYPIST_FAILS="$TMP/typist-fails"; export TYPIST_FAILS
typist_tally() {
    local l
    while IFS= read -r l; do bad "typist: $l"; done < <(cat "$TYPIST_FAILS" 2>/dev/null)
}

# left_in DIR -> pids of processes still open on DIR (their cwd): this run's
# sandbox only, never a machine-wide match.
left_in() {
    local d; d="$(cd "$1" && pwd -P)" || return 0
    if command -v lsof >/dev/null 2>&1; then lsof -t -- "$d" 2>/dev/null || true
    else for p in /proc/[0-9]*; do [ "$(readlink "$p/cwd" 2>/dev/null)" = "$d" ] && echo "${p#/proc/}"; done; fi
}

# Typist steps, no fixed sleeps: CARD waits for the first card's key row and
# the screen to settle, KEY for the screen to settle again (keys typed early
# wait in the terminal), PREFETCHED for card 2's prefetch to have started, and
# END for the sweep to finish and its summary to print (the typist ending
# closes the terminal's input).
CARD='pty_wait "[q] Quit" 30; pty_quiet'
KEY='pty_quiet'
PREFETCHED='for _ in $(seq 1 200); do grep -qF 2-task-2.md docs/tmp/stub-log 2>/dev/null && break; sleep 0.1; done
grep -qF 2-task-2.md docs/tmp/stub-log 2>/dev/null || echo "card 2 prefetch never started in 20 s ($PWD)" >> "$TYPIST_FAILS"'
END='pty_wait "Sweep complete" 20; pty_quiet 5'

card() {  # card OUT N TOTAL -> the lines of card N (header through key row)
    awk -v h="[$2/$3] " 'index($0, h) == 1 && $0 !~ /thinking/ {f=1} f {print} f && /\[q\] Quit/ {exit}' <<<"$1"
}

order() {  # order NAME TEXT NEEDLE... -> each needle on a later line than the last
    local name="$1" text="$2" last=0 n line; shift 2
    for n in "$@"; do
        line="$(grep -nF -- "$n" <<<"$text" | head -1 | cut -d: -f1)"
        if [ -z "$line" ] || [ "$line" -le "$last" ]; then bad "$name (out of order or missing: $n)"; return; fi
        last="$line"
    done
    ok "$name"
}

echo "Test 1: the card, in order, and the prefetch"
B="$(board one)"
task "$B" 1 "$(ago 47)"
task "$B" 2 "$(ago 1)"
out="$(sweep "$B" "$CARD; $PREFETCHED; cp docs/tmp/stub-log docs/tmp/log-at-key1; printf 's\n'; $KEY; printf 's\n'; $END")"
c1="$(card "$out" 1 2)"
order "card: fields in order" "$c1" "Created $(ago 47) (47 days), alignment 8/10, RELEVANT" \
    "Solves: Adds the export button." "Impact: Touches app/export.ts and the toolbar." \
    "WORKABLE" "Status: READY" "Commit it to the sprint." "[w] Commit to sprint (readiness check) (suggested)"
has "card: one day reads singular" "$(card "$out" 2 2)" "Created $(ago 1) (1 day), alignment 8/10"
has "prefetch: card 2 asked before card 1's key" "$(cat "$B/docs/tmp/log-at-key1" 2>/dev/null)" "2-task-2.md"
[ "$(grep -c '2-task-2.md' "$B/docs/tmp/stub-log")" -eq 1 ] && ok "prefetch: card 2 fetched once" || bad "prefetch: card 2 fetched once"
lacks "prefetch: no wait line for card 2" "$out" "[2/2] 2-task-2.md — thinking"
has "sweep: completes" "$out" "Sweep complete"
[ -z "$(ls -A "$B/tmp")" ] && ok "end: no temp file left" || bad "end: no temp file left ($(ls "$B/tmp"))"

echo "Test 2: missing and malformed fields fall back, the sweep carries on"
B="$(board two)"
task "$B" 1 "not-a-date" "STATUS: READY
RECOMMENDATION: Look again."
task "$B" 2 "$(ago -3)" "STATUS: READY
ALIGNMENT: 15
RELEVANCE: maybe
SOLVES: Fixes the header.
IMPACT: Touches header.css.
WORKABLE: NEEDS UPDATE: name the breakpoint."
sed -i.bak '/Created/d' "$B/docs/tasks/backlog/1-task-1.md" && rm -f "$B"/docs/tasks/backlog/*.bak
out="$(sweep "$B" "$CARD; printf 's\n'; $KEY; printf 's\n'; $END")"
c1="$(card "$out" 1 2)"; c2="$(card "$out" 2 2)"
has "fallback: missing Created"   "$c1" "Created ?, alignment ?/10, ?"
has "fallback: Solves"            "$c1" "Solves: ?"
has "fallback: Impact"            "$c1" "Impact: ?"
has "fallback: Workable"          "$c1" "Workable: ?"
lacks "fallback: no suggestion"   "$c1" "(suggested)"
has "fallback: future Created"    "$c2" "Created ?, alignment ?/10, ?"
has "fallback: out-of-range score" "$c2" "alignment ?/10"
has "fallback: carries on to card 2" "$c2" "Solves: Fixes the header."
has "fallback: NEEDS UPDATE names the change" "$c2" "NEEDS UPDATE: name the breakpoint."
has "fallback: sweep completes"   "$out" "Sweep complete"
eval "$(sed -n '/^read_created()/,/^}/p' "$SB/scripts/chat-folder.sh")"
for d in not-a-date 2026-13-40 "2026-09-10 later"; do
    printf '# Task 9: x\n\n**Created**: %s\n' "$d" > "$TMP/created.md"
    has "fallback: malformed Created '$d'" "$(read_created "$TMP/created.md")" "Created ?"
done
printf '# Task 9: x\n\n**Created:** %s\n' "$(ago 2)" > "$TMP/created.md"
has "created: bold-colon form reads" "$(read_created "$TMP/created.md")" "Created $(ago 2) (2 days)"

echo "Test 3: the suggested key"
B="$(board three)"
task "$B" 1 "$(ago 5)" "$(sed 's/^STATUS: READY/STATUS: COMPLETE/; s/RELEVANT$/OUTDATED/' <<<"$FULL")"
task "$B" 2 "$(ago 5)" "$(sed 's/RELEVANT$/OUTDATED/' <<<"$FULL")"
task "$B" 3 "$(ago 5)" "$(sed 's/^WORKABLE: WORKABLE/WORKABLE: NEEDS UPDATE: split it in two/' <<<"$FULL")"
task "$B" 4 "$(ago 5)"
task "$B" 5 "$(ago 5)" "STATUS: STALE"
out="$(sweep "$B" "$CARD; for k in s s s s s; do printf 's\n'; $KEY; done; $END")"
has "suggest: COMPLETE on backlog → [w]" "$(card "$out" 1 5)" "[w] Commit to sprint (readiness check) (suggested)"
has "suggest: OUTDATED → [k]"            "$(card "$out" 2 5)" "[k] Kill it (suggested)"
has "suggest: NEEDS UPDATE → [d]"        "$(card "$out" 3 5)" "[d] Define it (go deep) (suggested)"
has "suggest: WORKABLE → [w]"            "$(card "$out" 4 5)" "[w] Commit to sprint (readiness check) (suggested)"
lacks "suggest: no field → no mark"      "$(card "$out" 5 5)" "(suggested)"
[ "$(grep -c '(suggested)' <<<"$out")" -eq 4 ] && ok "suggest: one mark per card" || bad "suggest: one mark per card"

echo "Test 4: a file changed during card 1 is fetched again"
B="$(board four)"
task "$B" 1 "$(ago 5)"
task "$B" 2 "$(ago 5)"
out="$(sweep "$B" "$CARD; $PREFETCHED; $KEY; echo '- edited' >> docs/tasks/backlog/2-task-2.md; printf 's\n'; $KEY; printf 's\n'; $END")"
[ "$(grep -c '2-task-2.md' "$B/docs/tmp/stub-log")" -eq 2 ] && ok "invalidate: card 2 fetched again" || bad "invalidate: card 2 fetched again ($(cat "$B/docs/tmp/stub-log"))"
has "invalidate: card 2 shown" "$(card "$out" 2 2)" "Solves: Adds the export button."

echo "Test 5: [q] and Ctrl-C stop a running prefetch"
for how in quit ctrl-c; do
    B="$(board "five-$how")"
    task "$B" 1 "$(ago 5)"
    task "$B" 2 "$(ago 5)"
    touch "$B/docs/tmp/slow-2-task-2.md"
    # The key goes in once card 1 waits for it and card 2's prefetch runs.
    # The clock starts at the key, so a slow first card under load is not counted.
    wait_key="pty_wait '[q] Quit' 30; $PREFETCHED; pty_wait '  > ' 5; date +%s > '$TMP/t0-five-$how'"
    if [ "$how" = quit ]; then keys="$wait_key"'; printf "q\n"; pty_quiet 5'; else keys="$wait_key"'; printf "\003"; pty_quiet 5'; fi
    out="$(sweep "$B" "$keys")"
    # The stub sleeps 29s: a sweep that waits it out instead of stopping it is slow.
    t=$(( $(date +%s) - $(cat "$TMP/t0-five-$how" 2>/dev/null || echo 0) ))
    [ "$t" -lt 15 ] && ok "$how: sweep ends without waiting on the prefetch" \
        || bad "$how: sweep ends without waiting on the prefetch (${t}s)"
    for _ in $(seq 1 30); do pgrep -f "sleep $SLOW\$" >/dev/null || break; sleep 0.1; done
    has "$how: card 2 prefetch had started" "$(cat "$B/docs/tmp/stub-log")" "2-task-2.md"
    pgrep -f "sleep $SLOW\$" >/dev/null && bad "$how: no prefetch process left" || ok "$how: no prefetch process left"
    [ -z "$(ls -A "$B/tmp")" ] && ok "$how: no temp file left" || bad "$how: no temp file left ($(ls "$B/tmp"))"
    pkill -f "sleep $SLOW\$" 2>/dev/null
done

echo "Test 6: both prompts name every field and source"
B="$(board six)"
task "$B" 1 "$(ago 5)"
sweep "$B" "$CARD; printf 'q\n'; $KEY" >/dev/null
# shellcheck disable=SC2034  # read below through ${!name}
EXEC="$(cat "$B/docs/tmp/last-prompt")"
EMIT="$(cd "$B" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/chat-folder.sh backlog 2>&1)"
for name in EXEC EMIT; do
    p="${!name}"
    for needle in ALIGNMENT RELEVANCE SOLVES IMPACT WORKABLE "NEEDS UPDATE" OUTDATED \
        "docs/project.md when present" "'- Decided:' lines in docs/tasks/review/ and docs/tasks/done/" \
        "do not load those folders whole" "the code the task names"; do
        has "prompt $name: $needle" "$p" "$needle"
    done
done
has "prompt EMIT: card order"     "$EMIT" "Created YYYY-MM-DD (N days), alignment N/10, RELEVANT or OUTDATED"
has "prompt EMIT: suggested rule" "$EMIT" "STATUS COMPLETE on backlog/ suggests [w]"
# The prompt is one -p argument: an inner double quote once split it.
has "prompt EMIT: not in done/ stays quoted" "$EMIT" "(not 'file is in done/')"

echo "Test 6b: 20 sweeps quit with [q], five at a time, each end within 10 s"
B="$(board sixb)"
task "$B" 1 "$(ago 5)"
for wave in 1 2 3 4; do
    for n in 1 2 3 4 5; do
        ( t0=$SECONDS; o="$(PTY_TIMEOUT=30 sweep "$B" 'pty_wait "  > " 30; printf "q\n"' 2>/dev/null)"
          grep -qF "Sweep complete" <<<"$o" && echo "$((SECONDS - t0))" || echo "never" ) > "$TMP/quit-$wave-$n" &
    done
    wait
done
slow="$(cat "$TMP"/quit-* | awk '$1 == "never" || $1 > 10' | grep -c . || true)"
[ "$(cat "$TMP"/quit-* | grep -c .)" -eq 20 ] && [ "$slow" -eq 0 ] && ok "quit: 20 of 20 sweeps end within 10 s" \
    || bad "quit: 20 of 20 sweeps end within 10 s ($slow slow or unfinished: $(cat "$TMP"/quit-* | tr '\n' ' '))"

echo "Test 7: replies in the shapes models really send"
B="$(board seven)"
# Bulleted fields, as a model formatting a list sends them.
task "$B" 1 "$(ago 5)" "- STATUS: READY
- ALIGNMENT: 7
- RELEVANCE: RELEVANT
- SOLVES: Adds the bulleted export.
- IMPACT: Touches app/list.ts.
- WORKABLE: WORKABLE
- RECOMMENDATION: Work the bulleted one."
# No STATUS line, and a status word inside free text: no status is guessed.
task "$B" 2 "$(ago 5)" "ALIGNMENT: 6
RELEVANCE: RELEVANT
SOLVES: Marks a task COMPLETE when its tests pass.
IMPACT: Touches promote.sh.
WORKABLE: NEEDS UPDATE: name the C:\new folder
RECOMMENDATION: Define the C:\temp path first."
out="$(sweep "$B" "$CARD; printf 's\n'; $KEY; printf 's\n'; $END")"
c1="$(card "$out" 1 2)"; c2="$(card "$out" 2 2)"
has "shape: bulleted alignment"      "$c1" "alignment 7/10, RELEVANT"
has "shape: bulleted Solves"         "$c1" "Solves: Adds the bulleted export."
has "shape: bulleted WORKABLE"       "$c1" "WORKABLE"
has "shape: bulleted recommendation" "$c1" "Work the bulleted one."
has "shape: bulleted status"         "$c1" "Status: READY"
lacks "shape: status not read from Solves" "$c2" "Status: COMPLETE"
has "shape: NEEDS UPDATE suggests [d], not COMPLETE's [w]" "$c2" "[d] Define it (go deep) (suggested)"
has "shape: backslash kept in NEEDS UPDATE"   "$c2" 'name the C:\new folder'
has "shape: backslash kept in recommendation" "$c2" 'Define the C:\temp path first.'

plan() {  # plan BOARD ID NAME STATUS [MEMBER...] -> docs/plans/ID-plan-ID.md
    local b="$1" id="$2" name="$3" st="$4" m; shift 4
    {
        printf '# Plan %s: %s\n\n**Created**: 2026-10-01\n**Status:** %s\n**Crew**: none\n\n## Goal\n\nG.\n\n## Member tasks\n\n<!-- One line per task. -->\n\n' "$id" "$name" "$st"
        for m in "$@"; do printf -- '- #%s — task %s\n' "$m" "$m"; done
        printf '\n## Signoff (human)\n\nNone.\n'
    } > "$b/docs/plans/$id-plan-$id.md"
}
planboard() {  # planboard NAME -> a board that can run ./sprint.sh newplan
    local b; b="$(board "$1")"
    mkdir -p "$b/docs/plans" "$b/docs/crew"
    cp "$ROOT/sprint.sh" "$b/"
    cp "$ROOT/docs/plans/.TEMPLATE-plan.md" "$b/docs/plans/"
    printf '%s' "$b"
}
inlib() { (cd "$1" && shift && source docs/sprintbias/lib.sh >/dev/null 2>&1 && "$@"); }
plan_of() { sed -n 's/^\*\*Plan\*\*: //p' "$1"; }

echo "Test 8: sprintbias_plan_add_member"
B="$(planboard eight)"
task "$B" 1 "$(ago 5)"; task "$B" 2 "$(ago 5)"; task "$B" 3 "$(ago 5)"; task "$B" 4 "$(ago 5)"
plan "$B" 5 "Ship export" READY 1
plan "$B" 6 "Empty" DRAFT
cp "$B/docs/plans/.TEMPLATE-plan.md" "$B/docs/plans/7-placeholder.md"
inlib "$B" sprintbias_reconcile_task_plan 1 >/dev/null
st5="$(grep '^\*\*Status:\*\*' "$B/docs/plans/5-plan-5.md")"
inlib "$B" sprintbias_plan_add_member docs/plans/5-plan-5.md 2 && ok "add: returns 0" || bad "add: returns 0"
has "add: line is last in Member tasks" "$(sed -n '/^## Member tasks/,/^## Signoff/p' "$B/docs/plans/5-plan-5.md" | grep '^- ' | tail -1)" "- #2 — task 2"
[ "$(plan_of "$B/docs/tasks/backlog/2-task-2.md")" = 5 ] && ok "add: Plan field is 5" || bad "add: Plan field is 5 ($(plan_of "$B/docs/tasks/backlog/2-task-2.md"))"
[ "$(grep '^\*\*Status:\*\*' "$B/docs/plans/5-plan-5.md")" = "$st5" ] && ok "add: Status line unchanged" || bad "add: Status line unchanged"
cp "$B/docs/plans/6-plan-6.md" "$TMP/p6"
err="$(inlib "$B" sprintbias_plan_add_member docs/plans/6-plan-6.md 2 2>&1)" && bad "refuse: second plan" || ok "refuse: second plan"
has "refuse: names the plan" "$err" "already in plan 5"
cmp -s "$TMP/p6" "$B/docs/plans/6-plan-6.md" && ok "refuse: plan file unchanged" || bad "refuse: plan file unchanged"
inlib "$B" sprintbias_plan_add_member docs/plans/6-plan-6.md 99 2>/dev/null && bad "refuse: no such task" || ok "refuse: no such task"
cmp -s "$TMP/p6" "$B/docs/plans/6-plan-6.md" && ok "refuse: no task, plan unchanged" || bad "refuse: no task, plan unchanged"
inlib "$B" sprintbias_plan_add_member docs/plans/6-plan-6.md 3
has "add: empty plan gets the line" "$(sed -n '/^## Member tasks/,/^## Signoff/p' "$B/docs/plans/6-plan-6.md")" "- #3 — task 3"
has "add: heading kept before Signoff" "$(cat "$B/docs/plans/6-plan-6.md")" "## Signoff (human)"
inlib "$B" sprintbias_plan_add_member docs/plans/7-placeholder.md 4
lacks "add: template placeholder replaced" "$(grep '^- ' "$B/docs/plans/7-placeholder.md")" "- #ID — short title"
has "add: placeholder plan lists #4" "$(cat "$B/docs/plans/7-placeholder.md")" "- #4 — task 4"
[ "$(inlib "$B" sprintbias_plan_member_ids docs/plans/6-plan-6.md)" = 3 ] && ok "add: member reader sees #3" || bad "add: member reader sees #3"
[ -z "$(inlib "$B" sprintbias_plan_index_drift)" ] && ok "add: no plan-index drift" || bad "add: no plan-index drift ($(inlib "$B" sprintbias_plan_index_drift))"

echo "Test 9: [p] on the card — existing, new, STARTED, cancel and refusal paths"
B="$(planboard nine)"
for n in 1 2 3 4 5 6 7 8 9; do task "$B" "$n" "$(ago 5)"; done
plan "$B" 15 "Ship export" READY 6 99
plan "$B" 16 "Old work" READY 98
printf '# Task 98: old\n\n**Created**: 2026-01-01\n' > "$B/docs/tasks/done/98-old.md"
plan "$B" 17 "Running" STARTED 97
printf '# Task 97: running\n\n**Created**: 2026-01-01\n**Plan**: 17\n' > "$B/docs/tasks/next/97-running.md"
inlib "$B" sprintbias_reconcile_task_plan 6 >/dev/null
st15="$(grep '^\*\*Status:\*\*' "$B/docs/plans/15-plan-15.md")"; st17="$(grep '^\*\*Status:\*\*' "$B/docs/plans/17-plan-17.md")"
keys="$CARD"'
for k in "p" "15" "p" "n" "New lane" "p" "" "p" "x" "p" "17" "p" "n" "p" "n" "" "p" "n" "!!!" "p" "15"; do printf "%s\n" "$k"; pty_quiet; done'"; $END"
out="$(sweep "$B" "$keys")"
[ -n "${DEBUG_SWEEP:-}" ] && printf '%s\n' "$out" >&2
has "p: key on the row" "$(card "$out" 1 9)" "[p] Add to plan"
has "p: lists an all-backlog plan as backlog (old READY line ignored)"  "$out" "15  Ship export  backlog"
has "p: lists a plan with a member in next/ as started" "$out" "17  Running  started"
lacks "p: a finished plan is not listed" "$out" "16  Old work"
has "p: offers a new plan"   "$out" "n  new plan"
has "p: member line written" "$(cat "$B/docs/plans/15-plan-15.md")" "- #1 — task 1"
[ "$(plan_of "$B/docs/tasks/backlog/1-task-1.md")" = 15 ] && ok "p: Plan field set" || bad "p: Plan field set"
[ -f "$B/docs/tasks/backlog/1-task-1.md" ] && ok "p: task stays in backlog/" || bad "p: task stays in backlog/"
np="$(plan_of "$B/docs/tasks/backlog/2-task-2.md")"
[ -n "$np" ] && [ -f "$(ls "$B"/docs/plans/"$np"-new-lane.md 2>/dev/null)" ] && ok "n: new plan created with the task" || bad "n: new plan created with the task (Plan: $np)"
[ "$(plan_of "$B/docs/tasks/backlog/3-task-3.md")" = "" ] && ok "cancel: nothing written" || bad "cancel: nothing written"
has "cancel: says so" "$out" "Cancelled, nothing written"
has "non-number: nothing written" "$out" "x is not a plan in the list; nothing written"
[ "$(plan_of "$B/docs/tasks/backlog/4-task-4.md")" = "" ] && ok "non-number: task untouched" || bad "non-number: task untouched"
has "STARTED: added" "$(cat "$B/docs/plans/17-plan-17.md")" "- #5 — task 5"
has "n: refuses a task already in a plan" "$out" "Task 6 is already in plan 15"
[ "$(plan_of "$B/docs/tasks/backlog/7-task-7.md")" = "" ] && ok "n: empty name cancels" || bad "n: empty name cancels"
has "n: failed newplan shows its error" "$out" "newplan failed"
has "n: sweep goes on after a failure" "$(cat "$B/docs/plans/15-plan-15.md")" "- #9 — task 9"
[ "$(grep '^\*\*Status:\*\*' "$B/docs/plans/15-plan-15.md")" = "$st15" ] && ok "status: plan 15 Status unchanged" || bad "status: plan 15 Status unchanged"
[ "$(grep '^\*\*Status:\*\*' "$B/docs/plans/17-plan-17.md")" = "$st17" ] && ok "status: STARTED plan Status unchanged" || bad "status: STARTED plan Status unchanged"
[ -z "$(inlib "$B" sprintbias_plan_index_drift)" ] && ok "p: no plan-index drift" || bad "p: no plan-index drift ($(inlib "$B" sprintbias_plan_index_drift))"
summary="$(sed -n '/Sweep complete/,$p' <<<"$out")"
has "summary: planned count" "$summary" "Planned:  4"
[ "$(grep -c '^  Plan 15 ' <<<"$summary")" -eq 1 ] && ok "summary: plan touched twice listed once" || bad "summary: plan touched twice listed once"
has "summary: member count" "$summary" "Plan 15  Ship export  backlog, 4 tasks"
has "summary: no lead → plan start" "$summary" "Next: ./sprint.sh plan think 15, then ./sprint.sh plan start 15"
has "summary: started → plan start" "$summary" "Next: ./sprint.sh plan start 17"
has "summary: new plan listed" "$summary" "Plan $np  New lane"

echo "Test 10: no open plans, a lead on the crew, and [d] then [p]"
B="$(planboard ten)"
task "$B" 1 "$(ago 5)"; task "$B" 2 "$(ago 5)"
printf '# lead\n\n**Role**: orchestrates\n**Lead**: yes\n' > "$B/docs/crew/lead.md"
printf '#!/usr/bin/env bash\necho "stub chat on $1"\n' > "$B/docs/sprintbias/scripts/chat.sh"
# The last key is the new plan's id, read from task 1 once the plan exists.
keys="$CARD"'; for k in p n Solo d p; do printf "%s\n" "$k"; pty_quiet; done
sed -n "s/^\*\*Plan\*\*: //p" docs/tasks/backlog/1-task-1.md'"; $END"
out="$(sweep "$B" "$keys")"
[ -n "${DEBUG_SWEEP:-}" ] && printf '%s\n' "$out" >&2
list1="$(sed -n '/Add #1 to plan:/,/Plan (Enter cancels)/p' <<<"$out")"
[ "$(grep -c '^    ' <<<"$list1")" -eq 1 ] && has "empty list: only n" "$list1" "n  new plan" || bad "empty list: only n ($list1)"
p1="$(plan_of "$B/docs/tasks/backlog/1-task-1.md")"
has "d: stub chat ran" "$out" "stub chat on 2"
has "d: offers [p] after define" "$out" "[p] Add to plan  [s] Move on"
[ "$(plan_of "$B/docs/tasks/backlog/2-task-2.md")" = "$p1" ] && ok "d then p: task 2 joins plan $p1" || bad "d then p: task 2 joins plan $p1 ($(plan_of "$B/docs/tasks/backlog/2-task-2.md"))"
summary="$(sed -n '/Sweep complete/,$p' <<<"$out")"
has "summary: lead → crew up" "$summary" "Next: ./sprint.sh plan think $p1, then ./sprint.sh crew up plan:$p1"
[ "$(grep -c "^  Plan $p1 " <<<"$summary")" -eq 1 ] && ok "summary: listed once" || bad "summary: listed once"

echo "Test 11: the emit prompt offers [p] through the one helper"
B="$(planboard eleven)"
task "$B" 1 "$(ago 5)"
plan "$B" 15 "Ship export" READY 99
EMIT="$(cd "$B" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/chat-folder.sh backlog 2>&1)"
has "emit: [p] key"         "$EMIT" "[p] add to plan"
has "emit: helper line"     "$EMIT" "bash -c 'source docs/sprintbias/lib.sh && sprintbias_plan_add_member \"\$(sprintbias_find_plan <N>)\" <id>'"
has "emit: open plan listed" "$EMIT" "15  Ship export  backlog"
has "emit: newplan path"    "$EMIT" "./sprint.sh newplan \"<name>\" <id>"
has "emit: never starts"    "$EMIT" "Never run plan start"
has "emit: summary rule"    "$EMIT" "a started plan (a member past backlog/) reads ./sprint.sh plan start <N>"

echo "Test 12: titles and plan files as people really write them"
B="$(planboard twelve)"
printf '# Task 1: Fix C:\\new path & \\t tabs\n\n**Created**: 2026-10-01\n**Plan**: none\n' > "$B/docs/tasks/backlog/1-task-1.md"
task "$B" 2 "$(ago 5)"; task "$B" 3 "$(ago 5)"
plan "$B" 5 "Paths" READY
inlib "$B" sprintbias_plan_add_member docs/plans/5-plan-5.md 1
has "backslash: title kept on one line" "$(cat "$B/docs/plans/5-plan-5.md")" '- #1 — Fix C:\new path & \t tabs'
[ "$(inlib "$B" sprintbias_plan_member_ids docs/plans/5-plan-5.md)" = 1 ] && ok "backslash: member reader sees #1" || bad "backslash: member reader sees #1"
printf '# Plan 6: Windows\r\n\r\n**Status:** READY\r\n\r\n## Member tasks\r\n\r\n- #99 — gone\r\n\r\n## Signoff (human)\r\n' > "$B/docs/plans/6-crlf.md"
printf '# Plan 7: Bare\r\n\r\n**Status:** DRAFT\r\n' > "$B/docs/plans/7-bare.md"
inlib "$B" sprintbias_plan_add_member docs/plans/6-crlf.md 2
inlib "$B" sprintbias_plan_add_member docs/plans/7-bare.md 3
[ "$(grep -c $'\r$' "$B/docs/plans/6-crlf.md")" -eq "$(wc -l < "$B/docs/plans/6-crlf.md" | tr -d ' ')" ] \
    && ok "crlf: every line keeps CRLF" || bad "crlf: every line keeps CRLF ($(cat -v "$B/docs/plans/6-crlf.md"))"
[ "$(grep -c $'\r$' "$B/docs/plans/7-bare.md")" -eq "$(wc -l < "$B/docs/plans/7-bare.md" | tr -d ' ')" ] \
    && ok "crlf: an added section keeps CRLF" || bad "crlf: an added section keeps CRLF ($(cat -v "$B/docs/plans/7-bare.md"))"
[ -z "$(inlib "$B" sprintbias_plan_index_drift)" ] && ok "titles: no plan-index drift" || bad "titles: no plan-index drift ($(inlib "$B" sprintbias_plan_index_drift))"
inlib "$B" sprintbias_plan_add_member docs/plans/5-plan-5.md 1 2>/dev/null && bad "again: second add refused" || ok "again: second add refused"
[ "$(grep -c '^- #1 ' "$B/docs/plans/5-plan-5.md")" -eq 1 ] && ok "again: listed once" || bad "again: listed once"

echo "Test 13: end of input ends the sweep; a lost terminal leaves nothing behind"
for how in eof gone; do
    B="$(board "thirteen-$how")"
    for n in 1 2 3; do task "$B" "$n" "$(ago 5)"; done
    touch "$B/docs/tmp/slow-2-task-2.md"
    # Ctrl-D on an empty line is end of input; killing script(1) is the window closing.
    # The clock starts at the key, not at launch: a loaded machine slows the
    # first card, and only the shutdown is under test.
    keys="pty_wait '[q] Quit' 30; $PREFETCHED; pty_wait '  > ' 5; date +%s > '$TMP/t0-$how'"
    if [ "$how" = eof ]; then keys="$keys; printf '\\004'; $END"; else keys="$keys; pkill -f '^script .*$B'"; fi
    out="$(PTY_TIMEOUT=60 sweep "$B" "$keys")"; [ "$how" = eof ] && out_eof="$out"
    t=$(( $(date +%s) - $(cat "$TMP/t0-$how" 2>/dev/null || echo 0) ))
    [ "$t" -lt 15 ] && ok "$how: sweep ends within seconds" || bad "$how: sweep ends within seconds (${t}s)"
    for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && [ -z "$(ls -A "$B/tmp")" ] && break; sleep 0.1; done
    [ -z "$(left_in "$B")" ] && ok "$how: no sweep process left" || bad "$how: no sweep process left ($(ps -o pid=,command= -p "$(left_in "$B" | paste -sd, -)" 2>/dev/null))"
    pgrep -f "sleep $SLOW\$" >/dev/null && bad "$how: no prefetch process left" || ok "$how: no prefetch process left"
    [ -z "$(ls -A "$B/tmp")" ] && ok "$how: no temp file left" || bad "$how: no temp file left ($(ls "$B/tmp"))"
    lacks "$how: card 2 never shown" "$out" "[2/3] "
    pkill -f "sleep $SLOW\$" 2>/dev/null
done
has "eof: names why it ended" "$out_eof" "Input closed, ending the sweep"
has "eof: prints the summary" "$out_eof" "Sweep complete"
has "eof: no card skipped" "$out_eof" "Skipped:  0"

echo "Test 13b: a window closed while a card's own verdict runs leaves nothing behind"
B="$(board thirteen-verdict)"
for n in 1 2; do task "$B" "$n" "$(ago 5)"; done
touch "$B/docs/tmp/slow-1-task-1.md"
PTY_TIMEOUT=60 sweep "$B" "pty_wait 'thinking' 30; $KEY; date +%s > '$TMP/t0-verdict'; pkill -f '^script .*$B'" >/dev/null
t=$(( $(date +%s) - $(cat "$TMP/t0-verdict" 2>/dev/null || echo 0) ))
[ "$t" -lt 15 ] && ok "verdict: sweep ends within seconds" || bad "verdict: sweep ends within seconds (${t}s)"
for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && break; sleep 0.1; done
[ -z "$(left_in "$B")" ] && ok "verdict: no sweep process left" || bad "verdict: no sweep process left"
pgrep -f "sleep $SLOW\$" >/dev/null && bad "verdict: no verdict process left" || ok "verdict: no verdict process left"
[ -z "$(ls -A "$B/tmp")" ] && ok "verdict: no temp file left" || bad "verdict: no temp file left ($(ls "$B/tmp"))"
pkill -f "sleep $SLOW\$" 2>/dev/null

echo "Test 13c: a window closed at the [k] confirm leaves nothing; a partial key before EOF counts"
# The "Kept" line fails to write to the lost terminal first; bash 3.2 then
# replays that text into the cleanup's $(…) captures unless the cleanup drains it.
B="$(board thirteen-confirm)"
for n in 1 2 3; do task "$B" "$n" "$(ago 5)"; done
touch "$B/docs/tmp/slow-2-task-2.md"
PTY_TIMEOUT=60 sweep "$B" "$CARD; $PREFETCHED; printf 'k\n'; pty_wait 'Delete' 10; pkill -f '^script .*$B'" >/dev/null
for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && break; sleep 0.1; done
[ -z "$(left_in "$B")" ] && ok "confirm: no sweep process left" || bad "confirm: no sweep process left"
[ -z "$(ls -A "$B/tmp")" ] && ok "confirm: no temp file left" || bad "confirm: no temp file left ($(ls "$B/tmp"))"
[ -f "$B/docs/tasks/backlog/1-task-1.md" ] && ok "confirm: the task is kept" || bad "confirm: the task is kept"
for p in $(left_in "$B"); do kill -9 "$p" 2>/dev/null; done
pkill -f "sleep $SLOW\$" 2>/dev/null
B="$(board thirteen-partial)"
for n in 1 2; do task "$B" "$n" "$(ago 5)"; done
out="$(PTY_TIMEOUT=40 sweep "$B" "$CARD; printf 's\\004\\004'; $KEY; printf 'q\n'; $END")"
has "partial: card 2 shown" "$out" "[2/2] "
lacks "partial: not read as input closed" "$out" "Input closed"
typist_tally
fi

echo ""
pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
