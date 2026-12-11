#!/usr/bin/env bash
# Test: chat <folder> — the emit prompt's [p] helper, real titles and plan
# files, and the sweep's ends: end of input, a lost terminal, a window closed
# mid-verdict or at the [k] confirm leave nothing behind (Tests 11-13c).
# Pseudo-terminal; skips without one.

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat.sh"

echo "=== folder ==="
if [ "$HAVE_PTY" -eq 0 ]; then echo "  SKIP: no script(1)"; else
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat-folder.sh"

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
    keys="pty_wait '[q] Quit' 30; $PREFETCHED; pty_wait '  > ' 5"
    if [ "$how" = eof ]; then keys="$keys; printf '\\004'; $END"; else keys="$keys; pkill -f '^script .*$B'"; fi
    out="$(PTY_TIMEOUT=60 sweep "$B" "$keys")"; [ "$how" = eof ] && out_eof="$out"
    for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && [ -z "$(ls -A "$B/tmp")" ] && break; sleep 0.1; done
    woke_none "$B" "$how: sweep ends before the prefetch's sleep would"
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
PTY_TIMEOUT=60 sweep "$B" "pty_wait 'thinking' 30; $KEY; pkill -f '^script .*$B'" >/dev/null
for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && break; sleep 0.1; done
woke_none "$B" "verdict: sweep ends before the verdict's sleep would"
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
