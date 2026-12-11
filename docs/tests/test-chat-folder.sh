#!/usr/bin/env bash
# Test: chat <folder> — the per-task card, fallbacks, the suggested key, the
# one-ahead prefetch and both prompts (Tests 1-7). [p] to a plan is in
# test-chat-folder-plan.sh, the sweep's ends in test-chat-folder-end.sh.
# Drives chat-folder.sh through a pseudo-terminal; skips without one.

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat.sh"

echo "=== folder ==="
if [ "$HAVE_PTY" -eq 0 ]; then echo "  SKIP: no script(1)"; else
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat-folder.sh"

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
    wait_key="pty_wait '[q] Quit' 30; $PREFETCHED; pty_wait '  > ' 5"
    if [ "$how" = quit ]; then keys="$wait_key"'; printf "q\n"; pty_quiet 5'; else keys="$wait_key"'; printf "\003"; pty_quiet 5'; fi
    out="$(sweep "$B" "$keys")"
    # Order, not seconds: the sweep has ended before the stub's slow sleep could.
    woke_none "$B" "$how: sweep ends without waiting on the prefetch"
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

typist_tally
fi

echo ""
pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
