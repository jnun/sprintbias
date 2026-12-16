#!/usr/bin/env bash
# Test: the plan views — the plan listing tolerates odd files, the plan board
# reads one word per plan with its causes, bare plan check ranks Next, and
# open work a live session holds is never sent to work plan. The golden
# output is test-plan-board-golden.sh; the task index, the call bounds and
# the budget stop are test-plan-board-index.sh; plan start and done are
# test-plan-lifecycle.sh. All share lib-plan-lifecycle.sh.

set -euo pipefail
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A worker's session runs with SPRINTBIAS_FAST set; the golden reads config.
unset SPRINTBIAS_FAST
# shellcheck source=lib-plan-lifecycle.sh
. "$(dirname "$0")/lib-plan-lifecycle.sh"

echo "=== test-plan-board.sh ==="

# --- Task 506: the one plan listing tolerates odd files ---
echo "Test: plan listing — numeric order, non-plan files skipped, duplicate ids shown"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 2 READY "- [ ] #902 — two" >/dev/null
make_plan 10 READY "- [ ] #910 — ten" >/dev/null
mv "$TMPDIR/docs/plans/10-throwaway.md" "$TMPDIR/docs/plans/10-ten.md"
printf '# Plan 10: Dupe\n\n**Status:** DRAFT\n\n- [ ] #911 — dupe\n' > "$TMPDIR/docs/plans/10-dupe.md"
printf '# Scratch notes\n\n- #902 — not a plan\n' > "$TMPDIR/docs/plans/notes.md"
make_task 902 next; make_task 910 next; make_task 911 backlog
out_check=$(plan_check "")
out_status=$(plan_status)
for view in check status; do
    if [ "$view" = check ]; then out="$out_check"; else out="$out_status"; fi
    first2=$(grep -v "^Plan id" <<<"$out" | grep -n -m1 -E "plan 2 |2-throwaway" | cut -d: -f1)
    first10=$(grep -v "^Plan id" <<<"$out" | grep -n -m1 -E "plan 10 |10-dupe|10-ten" | cut -d: -f1)
    if [ -n "$first2" ] && [ -n "$first10" ] && [ "$first2" -lt "$first10" ]; then
        echo "  PASS: $view lists plan 2 before plan 10"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $view lists plan 2 before plan 10 (2 at '$first2', 10 at '$first10')"; FAIL=$((FAIL + 1))
    fi
    assert_not_contains "$view skips notes.md" "$out" "notes"
    assert_eq "$view shows no plan without an id" "0" "$(grep -cE "chat plan *$" <<<"$out" || true)"
    assert_contains "$view warns on the duplicate id" "$out" "Plan id 10 is on more than one file"
    assert_contains "$view warning names 10-ten.md" "$(grep 'Plan id 10' <<<"$out")" "10-ten.md"
    assert_contains "$view warning names 10-dupe.md" "$(grep 'Plan id 10' <<<"$out")" "10-dupe.md"
    assert_eq "$view warns once" "1" "$(grep -c 'Plan id 10 is on more than one file' <<<"$out")"
done
assert_contains "plan check lists the first dup file" "$out_check" "Throwaway"
assert_contains "plan check lists the second dup file" "$out_check" "Dupe"
assert_contains "status lists 10-ten" "$out_status" "10-ten"
assert_contains "status lists 10-dupe" "$out_status" "10-dupe"
assert_eq "status has no blank chat plan line" "0" "$(grep -cE 'chat plan *$' <<<"$out_status" || true)"
out=$(plan_check 10)
assert_contains "plan check 10 reports 10-dupe.md" "$out" "Plan 10 health — Plan 10: Dupe"
assert_contains "plan check 10 reports 10-ten.md" "$out" "Plan 10 health — Plan 10: Throwaway"
assert_eq "plan check 10 warns once" "1" "$(grep -c 'Plan id 10 is on more than one file' <<<"$out")"
rc=0; out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-start.sh 10 --commit-only </dev/null 2>&1) || rc=$?
assert_contains "breaker: plan start on a duplicated id warns" "$out" "Plan id 10 is on more than one file"
assert_contains "breaker: plan start names the file it uses" "$out" "Using docs/plans/10-dupe.md for plan 10."
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-start.sh 2 --commit-only </dev/null 2>&1) || true
assert_not_contains "breaker: a unique id names no file choice" "$out" "Using docs/plans"

echo "Test: breaker — newplan backlog binds only <id>-<slug>.md files"
setup
cp "$SPRINTBIAS_SRC/../plans/.TEMPLATE-plan.md" "$TMPDIR/docs/plans/"
printf 'TASK_ID=12\nPLAN_ID=4\n' \
  > "$TMPDIR/docs/sprintbias.state"
printf '# Task 7: thing\n\n**Plan**: none\n' > "$TMPDIR/docs/tasks/backlog/7-thing.md"
printf '# About backlog\n' > "$TMPDIR/docs/tasks/backlog/README.md"
printf '# Task 3\n' > "$TMPDIR/docs/tasks/backlog/3.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Odd backlog" backlog </dev/null 2>&1) || true
assert_contains "breaker: backlog token binds the real task only" "$out" "Members: 7"
_pf=$(ls "$TMPDIR"/docs/plans/5-*.md 2>/dev/null | head -1)
assert_eq "breaker: no README.md or 3.md member line" "0" "$(grep -cE '^- #(README|3\.md)' "$_pf" || true)"

echo "Test: plan listing — CRLF plan reads clean"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
printf '# Plan 4: Carriage\r\n\r\n**Status:** READY\r\n\r\n## Members\r\n- [ ] #940 — a\r\n- [ ] #941 — b\r\n' \
    > "$TMPDIR/docs/plans/4-crlf.md"
printf '# Task 940: member\r\n\r\n**Depends on**: none\r\n' > "$TMPDIR/docs/tasks/next/940-member.md"
printf '# Task 941: member\r\n\r\n**Depends on**: 940\r\n' > "$TMPDIR/docs/tasks/next/941-member.md"
for view in check status; do
    if [ "$view" = check ]; then out=$(plan_check ""); else out=$(plan_status); fi
    assert_not_contains "$view prints no CR for a CRLF plan" "$out" $'\r'
    assert_contains "$view reads the CRLF title" "$out" "Carriage"
done
out=$(plan_check 4)
assert_not_contains "plan check 4 prints no CR" "$out" $'\r'
assert_contains "plan check 4 reads both CRLF members" "$out" "of 2"
assert_eq "CRLF member ids" "940 941" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/4-crlf.md | tr '\n' ' ' | sed 's/ $//')"

echo "Test: padded member ids and ghost members"
setup
make_plan 5 READY "- [ ] #007 — padded" >/dev/null
make_task 7 next
assert_eq "#007 resolves to task 7" "7" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/5-throwaway.md)"
assert_eq "#0 stays 0" "0" "$(cd "$TMPDIR" && printf -- '- #0 — z\n' > docs/plans/zero.md && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/zero.md)"
out=$(plan_check "")
assert_not_contains "padded member is not missing" "$out" "missing"
setup
make_plan 6 READY "- [ ] #007 — ghost" >/dev/null
out=$(plan_check "")
assert_not_contains "ghost-only READY plan does not read backlog" "$out" "backlog"
assert_not_contains "ghost-only READY plan does not say plan start" "$out" "plan start"
assert_contains "ghost-only READY plan names the ghost" "$out" "plan 6    next     Throwaway  (#7 no task file)"
out=$(plan_check 6)
assert_not_contains "ghost-only report does not say plan start" "$out" "plan start"
assert_contains "ghost-only report counts it missing" "$out" "missing 1"
setup
make_plan 8 DRAFT "- [ ] #981 — ghost" >/dev/null
assert_contains "DRAFT plan with a ghost names it" "$(plan_check "")" "(#981 no task file)"
setup
make_plan 9 STARTED "- [ ] #990 — open" "- [ ] #991 — ghost" >/dev/null
make_task 990 next
out=$(plan_check "")
assert_contains "STARTED plan with open work still names the ghost" "$out" "(#991 no task file)"

echo "Test: zero plans is an empty state"
setup
rc=0; out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || rc=$?
assert_eq "bare plan check with no plans exits 0" "0" "$rc"
assert_contains "no plans says so" "$out" "No plans yet."
assert_contains "no plans names newplan" "$out" 'Next: ./sprint.sh newplan "<name>"'
printf '# notes\n' > "$TMPDIR/docs/plans/notes.md"
rc=0; out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || rc=$?
assert_eq "only notes.md is still zero plans (exit 0)" "0" "$rc"
assert_contains "only notes.md is still zero plans" "$out" "No plans yet."
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 5 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "breaker: plan check <id> with no plans exits 1" "1" "$rc"
assert_contains "breaker: help names no plans yet as exit 0, not misuse" \
    "$(tr '\n' ' ' < "$SPRINTBIAS_SRC/help/plan.md")" '`0` nothing needs you, or no plans yet'

echo "Test: breaker — plan help says passive, never read-only"
assert_not_contains "help/plan.md drops read-only for plan check" \
    "$(grep -n 'plan check' "$SPRINTBIAS_SRC/help/plan.md")" "read-only"

# --- Task 507: one plan line in the folder words, shared by status and check ---
echo "Test: the plan board — one plan per word and per cause that needs you"
FIXTURE="$(cd "$(dirname "$0")" && pwd)/fixtures/plan-board"
GOLDEN="$FIXTURE/clean.golden"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
rm -f "$TMPDIR/docs/sprintbias.local.conf"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
board() { (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 "$@" </dev/null 2>&1) || true; }
bare=$(board bash docs/sprintbias/scripts/plan-check.sh)
line_of() { grep -E "^plan $1 " <<<"$bare"; }
assert_eq "backlog: an old **Status:** DRAFT line reads as no line" "plan 1    backlog  Draft plan" "$(line_of 1)"
assert_eq "backlog: every member in backlog/" "plan 2    backlog  Scoped plan" "$(line_of 2)"
assert_eq "next: started, nothing worked yet" "plan 3    next     Started plan" "$(line_of 3)"
assert_eq "doing (running): a live session holds a member" "plan 4    doing    Running plan  (2 of 2 open, running)" "$(line_of 4)"
assert_eq "a budget stop reads doing (paused)" "plan 5    doing    Budget stop  (1 of 2 open, paused)" "$(line_of 5)"
assert_eq "a dependency wait reads doing" "plan 6    doing    Dependency wait  (1 of 2 open, paused)" "$(line_of 6)"
assert_eq "a held fix reads doing" "plan 7    doing    Held fix  (1 of 1 open, 1 open fix, paused)" "$(line_of 7)"
assert_eq "review: every member landed" "plan 8    review   Landed plan  (ready to close)" "$(line_of 8)"
assert_eq "done: every member signed off" "plan 9    done     Signed-off plan" "$(line_of 9)"
assert_eq "cause: a failed run keeps doing" "plan 10   doing    Failed run  (#100 run failed)" "$(line_of 10)"
assert_eq "cause: a doing/ claim with no session and no record" "plan 11   doing    Stalled claim  (#110 claim stalled)" "$(line_of 11)"
assert_eq "cause: sent back twice or more keeps next" "plan 12   next     Sent back twice  (#120 sent back twice or more)" "$(line_of 12)"
assert_eq "cause: held on the person's decision" "plan 13   next     Held task  (held on #131: Which port does the server use?)" "$(line_of 13)"
assert_eq "cause: a member with no task file" "plan 14   doing    Missing member  (#141 no task file)" "$(line_of 14)"
assert_eq "cause: review/ with no proof" "plan 15   doing    No proof  (#150 in review/ with no proof)" "$(line_of 15)"
assert_eq "no state word blocked on the board" "" "$(grep -E '^plan [0-9]+ +blocked ' <<<"$bare" || true)"
# Without the live session, the running plan's claim is no longer held.
out=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/none" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true)
assert_contains "no live session: the old claim reads stalled" "$out" "plan 4    doing    Running plan  (#40 claim stalled)"
# Breaker: a crashed session's registry file whose pid a newer process took is
# stale (sprintbias_crew_live skips it), so the claim reads stalled.
mkdir -p "$TMPDIR/stale/sessions"
sleep 300 & reused=$!
printf '{"pid":%s,"cwd":"%s","kind":"interactive","name":"runner","status":"busy"}\n' \
    "$reused" "$(cd "$TMPDIR" && pwd -P)" > "$TMPDIR/stale/sessions/$reused.json"
touch -t 202601010000 "$TMPDIR/stale/sessions/$reused.json"
out=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/stale" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true)
kill "$reused" 2>/dev/null || true; wait "$reused" 2>/dev/null || true
assert_contains "breaker: a reused pid in a stale registry file reads stalled" "$out" "plan 4    doing    Running plan  (#40 claim stalled)"
rm -rf "$TMPDIR/stale"
# KU-19b (provider-reality.md): a Grok Build member's session lives under
# ~/.grok, which plan check never reads, so its claim reads stalled; each
# documented workaround clears it.
mkdir -p "$TMPDIR/grok-home/.grok/sessions/x/s1"
echo '{"contextTokensUsed":1,"contextWindowTokens":2}' > "$TMPDIR/grok-home/.grok/sessions/x/s1/signals.json"
grok() { (cd "$TMPDIR" && HOME="$TMPDIR/grok-home" CLAUDE_CONFIG_DIR="$TMPDIR/none" NO_COLOR=1 "$@" </dev/null 2>&1) || true; }
assert_contains "KU-19b: plan check 4 names the crew member" "$(grok bash docs/sprintbias/scripts/plan-check.sh 4)" "(crew: runner)"
assert_contains "KU-19b: falls back to ~/.claude/sessions when CLAUDE_CONFIG_DIR is unset" \
    "$(grok bash -c 'unset CLAUDE_CONFIG_DIR; bash docs/sprintbias/scripts/plan-check.sh')" "#40 claim stalled"
assert_not_contains "KU-19b: a raised SPRINTBIAS_STALL_MIN clears it" \
    "$(grok env SPRINTBIAS_STALL_MIN=10000000 bash docs/sprintbias/scripts/plan-check.sh)" "#40 claim stalled"
assert_not_contains "KU-19b: the raised window passes through ./sprint.sh plan check" \
    "$(grok env SPRINTBIAS_STALL_MIN=10000000 ./sprint.sh plan check)" "#40 claim stalled"
assert_not_contains "KU-19b: the raised window passes through ./sprint.sh status" \
    "$(grok env SPRINTBIAS_STALL_MIN=10000000 ./sprint.sh status)" "#40 claim stalled"
assert_contains "KU-19b: a malformed window falls back to 15 (still stalled)" \
    "$(grok env SPRINTBIAS_STALL_MIN=1d bash docs/sprintbias/scripts/plan-check.sh)" "#40 claim stalled"
f40=$(ls "$TMPDIR"/docs/tasks/doing/40-*.md); cp -p "$f40" "$TMPDIR/40.keep"
echo "- working (Grok member)" >> "$f40"
assert_not_contains "KU-19b: the member saving its task file clears it" \
    "$(grok bash docs/sprintbias/scripts/plan-check.sh)" "#40 claim stalled"
cp -p "$TMPDIR/40.keep" "$f40"; rm -f "$TMPDIR/40.keep"

echo "Test: a cause takes the note over every other reading, and counts the rest"
printf -- '- #50 — landed member\n- #130 — held member\n' >> "$TMPDIR/docs/plans/8-board.md"
assert_contains "a landed plan with one held member names the decision" \
    "$(board bash docs/sprintbias/scripts/plan-check.sh)" "plan 8    doing    Landed plan  (held on #131: Which port does the server use?)"
printf -- '- #150 — unproven member\n' >> "$TMPDIR/docs/plans/8-board.md"
assert_contains "more causes are counted in the note" \
    "$(board bash docs/sprintbias/scripts/plan-check.sh)" "plan 8    doing    Landed plan  (held on #131: Which port does the server use?, +1 more)"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"

echo "Test: one lib function emits the cause records; plan check <id> prints them"
causes() { (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" && source docs/sprintbias/lib.sh \
    && sprintbias_plan_causes "docs/plans/$1-board.md"); }
assert_eq "failed record" "10|100|failed|CLI exited 1" "$(causes 10)"
assert_contains "stalled record" "$(causes 11)" "11|110|stalled|no live run, no stamp, untouched for "
assert_eq "sent-back record keeps its reason last" \
    "12|120|sent-back|sent back 2 times; last: The login test still fails on an empty password." "$(causes 12)"
assert_eq "held record" "13|130|held|#131: Which port does the server use?" "$(causes 13)"
assert_eq "missing record" "14|141|missing|listed in the plan, no task file on disk" "$(causes 14)"
assert_eq "unproven record" "15|150|unproven|in review/ with no **Proof**: line" "$(causes 15)"
assert_eq "no record for a doing plan" "" "$(causes 5)"
for p in 10 11 12 13 14 15; do
    rec="$(causes "$p")"
    IFS='|' read -r _p _id _cause _ev <<<"$rec"
    printed="$(board bash docs/sprintbias/scripts/plan-check.sh "$p" | sed -n '/^  Needs you:/,/^$/p' | grep -E '^  #')"
    assert_eq "plan check $p prints its record" "$(printf '  #%-5s %s: %s' "$_id" "$_cause" "$_ev")" "$printed"
done
assert_eq "plan-check.sh computes no cause itself" "" \
    "$(grep -nE 'Reworked|STALL_MIN|sprintbias_has_proof|\|(failed|stalled|unproven)\|' "$SPRINTBIAS_SRC/scripts/plan-check.sh" || true)"
assert_eq "summary_line is gone" "" "$(grep -n 'summary_line' "$SPRINTBIAS_SRC/scripts/plan-check.sh" || true)"
assert_eq "nobody wraps the summary in \$(...)" "" \
    "$(grep -nE '\$\(sprintbias_plan_summary' "$SPRINTBIAS_SRC/scripts/"*.sh "$SPRINTBIAS_SRC/../../sprint.sh" || true)"

echo "Test: status prints the same plan lines, one per plan, no member rows"
st=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash sprint.sh status </dev/null 2>&1) || true)
st_plain=$(printf '%s\n' "$st" | sed $'s/\033\\[[0-9;]*m//g')
assert_eq "status plan lines equal bare plan check's" "$(grep '^plan ' <<<"$bare")" "$(grep '^plan ' <<<"$st_plain")"
assert_contains "the Plans heading names plan check <id>" "$st_plain" "Plans:  (one line each; why: ./sprint.sh plan check <id>)"
assert_not_contains "no per-plan next: line" "$st_plain" "      next: ./sprint.sh"
assert_not_contains "no member rows" "$st_plain" "#40   "

echo "Test: bare plan check's Next ranks a cause, doing (paused), review, next, backlog"
rank_next() { board bash docs/sprintbias/scripts/plan-check.sh | tail -1; }
assert_eq "a cause wins" "Next: ./sprint.sh plan check 10" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/1[0-5]-board.md
assert_eq "then doing (paused)" "Next: ./sprint.sh work plan 5" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/[567]-board.md
assert_eq "then review (a running plan waits)" "Next: ./sprint.sh ship plan:8" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/8-board.md
assert_eq "then next" "Next: ./sprint.sh work plan 3" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/3-board.md
assert_eq "then backlog (all members in backlog/: work plan, lowest id)" "Next: ./sprint.sh work plan 1" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/[12]-board.md
printf '# Plan 1: Empty\n\n## Member tasks\n\n' > "$TMPDIR/docs/plans/1-board.md"
assert_eq "an empty plan is chatted through" "Next: ./sprint.sh chat plan 1" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/1-board.md
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 0 when no plan needs you" "0" "$rc"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 3 when one does" "3" "$rc"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh 13 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 3 for a held plan by id" "3" "$rc"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh 8 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 0 for a review plan by id" "0" "$rc"
# Breaker: a duplicated id where one copy is held exits 3 and its Next
# is the held copy's command, in either file order.
sed 's/^# Plan 13:/# Plan 8:/' "$TMPDIR/docs/plans/13-board.md" > "$TMPDIR/docs/plans/8-dup.md"
rc=0; dup=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 bash docs/sprintbias/scripts/plan-check.sh 8 </dev/null 2>&1) ) || rc=$?
assert_eq "breaker: duplicated id with one held copy exits 3" "3" "$rc"
assert_eq "breaker: the held copy's command wins Next" "Next: ./sprint.sh ship --accept 131" "$(tail -1 <<<"$dup")"
mv "$TMPDIR/docs/plans/8-dup.md" "$TMPDIR/docs/plans/08-dup.md"
dup=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 bash docs/sprintbias/scripts/plan-check.sh 8 </dev/null 2>&1) || true)
assert_eq "breaker: held copy listed first still wins Next" "Next: ./sprint.sh ship --accept 131" "$(tail -1 <<<"$dup")"
rm -f "$TMPDIR/docs/plans/08-dup.md"

echo "Test: breaker — open work a live session holds is never sent to work plan"
# Plan 4 alone, its one open member in doing/ held by the live "runner"
# session: work plan 4 would start it a second time.
rm -f "$TMPDIR"/docs/plans/{1,2,3,5,6,7,8,9,10,11,12,13,14,15}-board.md
sed -i.bak '/#41/d' "$TMPDIR/docs/plans/4-board.md"; rm -f "$TMPDIR/docs/plans/4-board.md.bak"
find "$TMPDIR/docs/tasks" -name '*.md' ! -name '40-member.md' -delete
st=$(board bash sprint.sh status)
assert_contains "breaker: the plan still reads running" "$st" "plan 4    doing    Running plan  (1 of 1 open, running)"
assert_not_contains "breaker: status never says work plan for held work" "$st" "Next: ./sprint.sh work plan 4"
assert_eq "breaker: plan check <id> points at the crew" "Next: ./sprint.sh crew" \
    "$(board bash docs/sprintbias/scripts/plan-check.sh 4 | tail -1)"
out=$(board bash sprint.sh work plan 4 --dry-run)
assert_contains "breaker: work plan leaves a task a live session holds" "$out" "#40 is in flight in another work run or session"
assert_not_contains "breaker: work plan does not resume it" "$out" "resum"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
assert_contains "breaker: a running plan with backlog work still gives work plan" \
    "$(cd "$TMPDIR" && rm -f docs/plans/{1,2,3,5,6,7,8,9,10,11,12,13,14,15}-board.md \
        docs/tasks/next/* docs/tasks/backlog/* docs/tasks/review/* \
        docs/tasks/doing/1[01]0-member.md \
        && printf '# Task 41: member\n\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] works `bash t.sh`\n' > docs/tasks/backlog/41-member.md \
        && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 bash sprint.sh status </dev/null 2>&1 | tail -1)" \
    "Next: ./sprint.sh work plan 4"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"


# --- Task 918: plan start adds one test task; plan check keeps it in step ---
echo "Test: the plan's test task follows its members (plan start re-run, plan check)"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
printf 'TASK_ID=60\n' > "$TMPDIR/docs/sprintbias.state"
mkdir -p "$TMPDIR/docs/tests"
make_plan 7 READY "- [ ] #51 — a" "- [ ] #52 — b" >/dev/null
tt_member() {  # tt_member ID FOLDER DEPS TESTS
    printf '# Task %s: member\n\n**Plan**: 7\n**Depends on**: %s\n**Tests**: %s\n\n## Done when (automated)\n\n- [ ] works\n\n## Questions\n\n**Status: READY**\n' \
        "$1" "$3" "$4" > "$TMPDIR/docs/tasks/$2/$1-member.md"
}
tt_member 51 next none "docs/tests/test-a.sh"
tt_member 52 next 51 "docs/tests/test-b.sh"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-start.sh 7 --commit-only </dev/null >/dev/null 2>&1) || true
ttf() { ls "$TMPDIR"/docs/tasks/*/*-tests-for-plan-7-*.md 2>/dev/null | head -1 || true; }
f=$(ttf)
assert_contains "plan start adds the test task" "$(head -1 "$f")" "Tests for plan 7: Throwaway"
assert_contains "its Depends on names every other member" "$(cat "$f")" "**Depends on**: 51, 52"
assert_contains "its Tests lists each member's Tests in dependency order" "$(cat "$f")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-b.sh"
# fail: a member added after plan start was never retested at the close.
tt_member 53 next 52 "docs/tests/test-c.sh"
printf -- '- [ ] #53 — c\n' >> "$TMPDIR/docs/plans/7-throwaway.md"
plan_check 7 >/dev/null
assert_contains "plan check: an added member joins Depends on" "$(cat "$(ttf)")" "**Depends on**: 51, 52, 53"
assert_contains "plan check: …and its Tests joins the list" "$(cat "$(ttf)")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-b.sh, bash docs/tests/test-c.sh"
assert_eq "plan check: the test task stays listed last" "#$(basename "$(ttf)" | cut -d- -f1)" \
    "$(grep -E '^- (\[[ xX]\] )?#' "$TMPDIR/docs/plans/7-throwaway.md" | tail -1 | grep -oE '#[0-9]+')"
# fail: a member that changed its Tests was proven at the close on the old command.
sed -i.b 's|^\*\*Tests\*\*: docs/tests/test-b.sh$|**Tests**: docs/tests/test-b.sh --only B|' "$TMPDIR/docs/tasks/next/52-member.md"
sed -i.b '/#53 — c/d' "$TMPDIR/docs/plans/7-throwaway.md"; rm -f "$TMPDIR"/docs/plans/*.b "$TMPDIR"/docs/tasks/next/*.b
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-start.sh 7 --commit-only </dev/null 2>&1) || true
assert_contains "plan start re-run: a dropped member leaves Depends on" "$(cat "$(ttf)")" "**Depends on**: 51, 52
"
assert_contains "plan start re-run: a retested member's new command" "$(cat "$(ttf)")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-b.sh --only B"
assert_eq "plan start and plan check never make a second test task" "1" "$(ls "$TMPDIR"/docs/tasks/*/ | grep -c 'tests-for-plan-7-')"
# fail: a landed test task kept its old pass after the members changed.
f=$(ttf); mv "$f" "$TMPDIR/docs/tasks/review/"; f="$TMPDIR/docs/tasks/review/${f##*/}"
printf '\n## Completed\n\n**Proof**: 2026-12-13 · bash docs/tests/test-a.sh · pass\n' >> "$f"
sed -i.b 's|--only B|--only C|' "$TMPDIR/docs/tasks/next/52-member.md"; rm -f "$TMPDIR"/docs/tasks/next/*.b
plan_check 7 >/dev/null
assert_contains "a landed test task whose members changed goes back to next/" "$(ttf)" "/docs/tasks/next/"
assert_not_contains "…with its Proof line cleared" "$(cat "$(ttf)")" "**Proof**:"
# fail: a fix task landing moved its command in dependency order, and plan check sent the
# green test task back to next/ though the same commands had passed (plan 71's close).
f=$(ttf); mv "$f" "$TMPDIR/docs/tasks/review/"; f="$TMPDIR/docs/tasks/review/${f##*/}"
printf '\n**Proof**: 2026-12-13 · bash docs/tests/test-a.sh · pass\n' >> "$f"
sed -i.b 's|^\*\*Tests\*\*: .*|**Tests**: bash docs/tests/test-b.sh --only C, bash docs/tests/test-a.sh|' "$f"; rm -f "$f.b"
plan_check 7 >/dev/null
assert_contains "a reorder alone leaves the landed test task in review/" "$(ttf)" "/docs/tasks/review/"
assert_contains "…keeps its Proof line" "$(cat "$(ttf)")" "**Proof**:"
assert_contains "…and writes the dependency order" "$(cat "$(ttf)")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-b.sh --only C"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
