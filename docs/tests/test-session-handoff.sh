#!/usr/bin/env bash
# Test: every Claude Code session SprintBias starts gets the half-context
# handoff note (DOCUMENTATION.md rule 9), not only crew.
#   1. work, chat and plan think: past CREW_HANDOFF_TOKENS the hook
#      hands the session one note naming where its handoff goes and the
#      command that starts the fresh session; below it, nothing.
#      A work session's note names the split (#593): open Done when items go
#      to a follow-on task; ## Notes stays for a task with nothing finished.
#   2. Once per session; a subagent's event gets nothing; two parallel work
#      sessions each get only their own.
#   (3. Off and fallbacks: test-session-handoff-off.sh.)
#
# The stub claude writes a transcript in the shape Claude Code writes (the
# shape test-crew.sh 6g uses), then plays the --settings hook the way Claude
# Code fires it: a PostToolUse event carrying transcript_path.
# Work runs set STUB_LAND=1, so each is one session: the first holds every
# note and resume command these cases read.
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-session-handoff.sh"

# ── 1. Each command: note past the mark, none below ───────────────────
echo "work: past the mark the session gets its note"
reset; task 11 next
sb STUB_LAND=1 STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- work 11 --no-break
w="$(logs 11)"
has "work: the session's hook delivers the note" "$w" 'main hook: [{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "SprintBias context handoff'
has "work: the note carries the count and the mark" "$w" "carries 150000 tokens of context, past the handoff mark of 120000 (CREW_HANDOFF_TOKENS)"
has "work: the handoff goes to the task's ## Notes" "$w" "under ## Notes in docs/tasks/doing/11-thing-11.md"
has "work: the note names the resume command" "$w" "the command that starts the fresh session: ./sprint.sh work 11"
has "work: open Done when items split off as a follow-on" "$w" "With ## Done when items still open, split the task"
has "work: the split proves the finished items" "$w" "keep **Tests** to what proves the finished items (the harness runs them as the proof when the task lands)"
has "work: the follow-on carries Parent and Depends on" "$w" "give it **Parent**: 11, **Depends on**: 11, this task's **Plan**, the open Done when items word for word"
has "work: the follow-on goes to next/ and the task lands" "$w" "move it to next/, write this task's ## Completed and end with the JSON result"
has "work: notes-and-resume stays for nothing finished" "$w" "With nothing finished yet, write what is done"
has "work: delivered once" "$w" "again hook: []"
has "work: a subagent's event gets nothing" "$w" "sub hook: []"
has_not "work: --handoff never reaches the CLI" "$w" "flag: handoff"
mark="$(sed -n 's/^mark: //p' <<<"$w" | head -1)"
if [ -n "$mark" ] && [ ! -e "$mark" ]; then ok "work: the launch's sent mark is removed"
else bad "work: the launch's sent mark is removed ($mark)"; fi

echo "work: below the mark, nothing"
reset; task 12 next
sb STUB_LAND=1 STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- work 12 --no-break
w="$(logs 12)"
has "work below: the hook is installed" "$w" "main hook: []"
has_not "work below: no note" "$w" "SprintBias context handoff"
mark="$(sed -n 's/^mark: //p' <<<"$w" | head -1)"
if [ -n "$mark" ] && [ ! -e "$mark" ]; then ok "work below: no mark is left"; else bad "work below: no mark is left ($mark)"; fi

echo "chat: the note writes the Context from chat note, resumed with chat"
reset; task 31 backlog
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- chat 31
c="$(logs 31)"
has "chat: the session gets the note" "$c" '"additionalContext": "SprintBias context handoff'
has "chat: the handoff is the Context from chat note" "$c" "Context from chat (task 31):"
has "chat: it goes in the task's ## Notes" "$c" "under ## Notes in docs/tasks/backlog/31-thing-31.md"
has "chat: the note names the resume command" "$c" "to run ./sprint.sh chat 31 in a fresh window"
has "chat: delivered once" "$c" "again hook: []"
reset; task 32 backlog
sb STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- chat 32
has_not "chat below: no note" "$(logs 32)" "SprintBias context handoff"

echo "plan think: the note hands off into the plan file"
reset; task 41 backlog
printf '# Plan 7: Thing\n\n**Status**: draft\n\n## Goal\n\nX\n\n## Tasks\n\n- [ ] #41 Thing 41\n' > "$B/docs/plans/7-thing.md"
sb STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 -- plan think 7
t="$(cat "$STUB_OUT"/*-* 2>/dev/null | grep -v '^{' || true)"
has "plan think: the session gets the note" "$t" '"additionalContext": "SprintBias context handoff'
has "plan think: the handoff goes into the plan file" "$t" "into the plan file docs/plans/7-thing.md"
has "plan think: the note names the resume command" "$t" "the command that starts the fresh session: ./sprint.sh plan think 7"
has "plan think: delivered once" "$t" "again hook: []"
rm -f "$STUB_OUT"/*
sb STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 -- plan think 7
has_not "plan think below: no note" "$(cat "$STUB_OUT"/* 2>/dev/null)" "SprintBias context handoff"
rm -f "$B"/docs/plans/*.md

# ── 2. Parallel sessions each get only their own ──────────────────────
echo "Two parallel work sessions each count their own"
reset; task 51 next; task 52 next
sb STUB_LAND=1 STUB_TOKENS_51=150000 STUB_TOKENS_52=5000 STUB_PAUSE=1 CREW_HANDOFF_TOKENS=120000 -- work --jobs 2 --no-break
a="$(logs 51)"; b="$(logs 52)"
has "parallel: the session past the mark gets its note" "$a" "./sprint.sh work 51"
has "parallel: it is delivered once" "$a" "again hook: []"
has "parallel: the session below the mark has a hook" "$b" "main hook: []"
has_not "parallel: the session below the mark gets no note" "$b" "SprintBias context handoff"
ma="$(sed -n 's/^mark: //p' <<<"$a" | head -1)"
mb="$(sed -n 's/^mark: //p' <<<"$b" | head -1)"
if [ -n "$ma" ] && [ -n "$mb" ] && [ "$ma" != "$mb" ]; then ok "parallel: each session has its own mark"
else bad "parallel: each session has its own mark ($ma vs $mb)"; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
