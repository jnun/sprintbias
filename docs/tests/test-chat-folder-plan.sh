#!/usr/bin/env bash
# Test: chat <folder> — [p] adds a task to a plan from the card (Tests 8-10):
# sprintbias_plan_add_member, existing, new, STARTED, cancel and refusal paths,
# no open plans, a lead on the crew, [d] then [p]. Pseudo-terminal; skips without one.

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat.sh"

echo "=== folder ==="
if [ "$HAVE_PTY" -eq 0 ]; then echo "  SKIP: no script(1)"; else
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-chat-folder.sh"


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
has "summary: no lead → work plan" "$summary" "Next: ./sprint.sh plan think 15, then ./sprint.sh work plan 15"
has "summary: started → work plan" "$summary" "Next: ./sprint.sh work plan 17"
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

typist_tally
fi

echo ""
pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
