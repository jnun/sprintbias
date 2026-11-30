#!/usr/bin/env bash
# Test: the plan views — the plan listing tolerates odd files, the plan board
# reads one word per plan with its causes, bare plan check ranks Next, the
# golden output stays byte for byte, the task index reads every field like
# the per-file readers, and plan check and status run a bounded number of
# finds, greps and seds. Plan start and done are test-plan-lifecycle.sh;
# both share lib-plan-lifecycle.sh.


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
printf '# State\n**sprint_TASK_ID**: 12\n**sprint_PLAN_ID**: 4\n**Last Updated**: 2026-01-01\n' \
  > "$TMPDIR/docs/sprintbias/DOC_STATE.md"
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
FIXTURE="$SPRINTBIAS_SRC/../tests/fixtures/plan-board"
GOLDEN="$FIXTURE/clean.golden"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
rm -f "$TMPDIR/docs/sprintbias/config.local"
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
assert_eq "then backlog (all members in backlog/: plan start, lowest id)" "Next: ./sprint.sh plan start 1" "$(rank_next)"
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

echo "Test: clean.golden — status, bare plan check and plan check <id>, byte for byte"
# Dates and ages are masked; the board's mtimes are pinned, so no sleep.
snapshot() {
    local p
    {
        echo "=== status"
        (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash sprint.sh status </dev/null 2>&1) || true
        echo "=== plan check"
        (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true
        for p in $(seq 1 15); do
            echo "=== plan check $p"
            (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh "$p" </dev/null 2>&1) || true
        done
    } | sed -E $'s/\033\\[[0-9;]*m//g; s/[0-9]{4}-[0-9]{2}-[0-9]{2}/<date>/g; s/(untouched for |last change )[0-9]+m/\\1<age>m/g'
}
if [ "${UPDATE_GOLDEN:-}" = "1" ]; then
    TZ=UTC snapshot > "$GOLDEN"
    echo "  (rewrote $GOLDEN)"
fi
for tz in UTC Asia/Tokyo; do
    if [ "$(TZ="$tz" snapshot)" = "$(cat "$GOLDEN" 2>/dev/null)" ]; then
        echo "  PASS: golden matches under TZ=$tz"; PASS=$((PASS + 1))
    else
        echo "  FAIL: golden differs under TZ=$tz (UPDATE_GOLDEN=1 rewrites it):"; FAIL=$((FAIL + 1))
        diff <(TZ="$tz" snapshot) "$GOLDEN" | head -20 || true
    fi
done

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

# --- Task 510: a budget stop is the plan paused (P3) ---
echo "Test: a budget-stamped next/ member reads doing (paused); held on a decision, it names it"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 160 STARTED "- [ ] #960 — a" "- [ ] #961 — b" >/dev/null
make_task 960 next
make_task 961 next
printf '\n## Outcome\n**Result**: budget\n**Reason**: hit its budget cap: raise BUDGET_WORK or split the task\n' \
    >> "$TMPDIR/docs/tasks/next/961-member.md"
out=$(plan_check 160)
assert_contains "budget stop reads doing, paused" "$out" "Plan state:  doing (2 of 2 open, paused)"
assert_not_contains "budget stop is no cause" "$out" "Needs you:"
assert_contains "budget stop names its stop" "$out" "paused: budget stop: hit its budget cap"
assert_contains "budget stop resumes with work" "$out" "→ ./sprint.sh work 961"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 160 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "budget stop exits 0" "0" "$rc"
assert_contains "status agrees" "$(plan_status)" "plan 160  doing    Throwaway  (2 of 2 open, paused)"
sed -i.bak 's/^\*\*Depends on\*\*: none/**Depends on**: 964/' "$TMPDIR/docs/tasks/next/961-member.md"
rm -f "$TMPDIR/docs/tasks/next/961-member.md.bak"
printf '# Task 964: Decide for #961\n\n**Depends on**: none\n**Owner**: human\n**Safety hold**: Split it or raise the cap?\n' \
    > "$TMPDIR/docs/tasks/backlog/964-decide.md"
out=$(plan_check 160)
assert_contains "a budget stop held on a decision names it" "$out" "Plan state:  doing (held on #964: Split it or raise the cap?)"
assert_contains "the held plan's Next answers the decision" "$(tail -1 <<<"$out")" "Next: ./sprint.sh ship --accept 964"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 160 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "a held plan exits 3" "3" "$rc"
# Breaker (510): a hand-edited stamp, a plan never started, and a stale gate
# BLOCKED stamp on a budget-stopped task.
make_plan 161 DRAFT "- [ ] #962 — a" >/dev/null
make_task 962 next
printf '\n## Outcome\n**Result**:  Budget \n**Reason**: cap\n' >> "$TMPDIR/docs/tasks/next/962-member.md"
assert_contains "a hand-cased budget stamp on an unstarted plan reads doing, paused" \
    "$(plan_check 161)" "Plan state:  doing (1 of 1 open, paused)"
assert_contains "status agrees on the unstarted budget stop" "$(plan_status)" "plan 161  doing"
make_plan 162 STARTED "- [ ] #963 — a" >/dev/null
make_task 963 next
printf '\n## Questions\n\n**Status: BLOCKED**\n\n## Outcome\n**Result**: budget\n**Reason**: cap\n' \
    >> "$TMPDIR/docs/tasks/next/963-member.md"
assert_contains "a stale BLOCKED stamp on a budget stop still reads doing, paused" \
    "$(plan_check 162)" "Plan state:  doing (1 of 1 open, paused)"
assert_contains "status agrees on the stale stamp" "$(plan_status)" "plan 162  doing"
for f in "$SPRINTBIAS_SRC/scripts/plan-check.sh" "$SPRINTBIAS_SRC/lib.sh"; do
    assert_not_contains "$(basename "$f") names no old count variable" \
        "$(grep -nE '\b(LANDED|SIGNED)\b' "$f" || true)" "LANDED"
done

# --- Task 508: the plan rollup reads the task folders and fix tasks once ---
echo "Test: the task index reads every field the way the per-file readers do"
setup
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
# Odd forms beside the board: hand-written labels, CRLF, indented, fenced
# proof, a Result outside ## Outcome, an empty file, a padded id.
printf '# Task 801: odd\n\n**Owner:** Human (store)\n  **Held**: fix #3, fix #12\n**Fixes**: #70 and #9\n**Reworked**: 3x\n**Crew**: core\n\n## Outcome\n**Result**: Failed\n**Reason**: x\n' \
    > "$TMPDIR/docs/tasks/next/801-odd.md"
printf '# Task 802: crlf\r\n\r\n**Owner**: `human`\r\n**Crew**:\r\n\r\n## Completed\r\n\r\n**Proof**: 2026-01-01 · bash t.sh · PASS\r\n' \
    > "$TMPDIR/docs/tasks/review/802-crlf.md"
printf '# Task 803: fenced\n\n**Result**: budget\n\n## Completed\n\n```\n**Proof**: 2026-01-01 · bash t.sh · pass\n```\n\n## Outcome\n\n**Result**:  Incomplete \n' \
    > "$TMPDIR/docs/tasks/review/803-fenced.md"
: > "$TMPDIR/docs/tasks/backlog/804-empty.md"
printf '# Task 7: padded\n' > "$TMPDIR/docs/tasks/backlog/007-padded.md"
fields() {
    local f
    for f in docs/tasks/*/*.md; do
        printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$f" "$(sprintbias_meta_value "$f" Owner)" \
            "$(sprintbias_meta_value "$f" Held)" "$(sprintbias_meta_value "$f" Fixes)" \
            "$(sprintbias_meta_value "$f" Reworked)" "$(sprintbias_meta_value "$f" Crew)" \
            "$(sprintbias_has_proof "$f" && echo proof)" "$(sprintbias_outcome_result "$f")" \
            "$(sprintbias_is_human_task "$f" && echo human)" "$(sprintbias_held_fixes "$f" | tr '\n' ,)"
    done
}
live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && eval "$(sed -n '/^sprintbias_held_fixes() {/,/^}/p' docs/sprintbias/scripts/ship.sh)" && fields)
cached=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && eval "$(sed -n '/^sprintbias_held_fixes() {/,/^}/p' docs/sprintbias/scripts/ship.sh)" && sprintbias_task_index_build && fields)
assert_eq "cached fields equal the per-file readers" "$live" "$cached"
assert_contains "a hand-written Owner label reads" "$cached" "801-odd.md|Human (store)|"
assert_contains "Result is read only inside ## Outcome, lowercased" "$cached" "803-fenced.md|||||||incomplete||"
assert_contains "a CRLF proof line counts" "$cached" "802-crlf.md|\`human\`|||||proof||human|"
summaries() { local f; for f in docs/plans/*.md; do sprintbias_plan_summary "$f"; echo "$SPRINTBIAS_PLAN_WORD|$SPRINTBIAS_PLAN_HOLD|$SPRINTBIAS_PLAN_OPEN"; done; }
board_live=$(cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" && source docs/sprintbias/lib.sh && summaries)
board_cached=$(cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && summaries)
assert_eq "every plan line reads the same with the index" "$board_live" "$board_cached"
assert_eq "plan member ids: padded, duplicated, checkbox forms" "7 12 3" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# P\n- #007 — a\n- [x] #12 — b\n- #7 — dup\n  - #99 — nested\n- [ ] #3' > p.md && sprintbias_plan_member_ids p.md | tr '\n' ' ' | sed 's/ $//')"

echo "Test: members come from ## Member tasks only"
assert_eq "a '- #5 is decided' note under ## Notes is not a member" "1 2" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 9: P\n\n## Member tasks\n\n- #1 — a\n- [x] #2 — b\n\n## Notes\n\n- #5 is decided\n\n## Crew\n\n- #6 lead\n' > m.md && sprintbias_plan_member_ids m.md | tr '\n' ' ' | sed 's/ $//')"
assert_eq "a CRLF plan ends the section at its next heading too" "1" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# P\r\n## Member tasks\r\n- #1 — a\r\n## Decisions\r\n- #5 is decided\r\n' > m.md && sprintbias_plan_member_ids m.md | tr '\n' ' ' | sed 's/ $//')"

# Breaker (task 557): the writers agree with the reader.
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/.TEMPLATE-task.md"
for _i in 571 572 573 576; do printf '# Task %s: t%s\n\n**Plan**: none\n' $_i $_i > "$TMPDIR/docs/tasks/next/$_i-t.md"; done
assert_eq "add to a plan with no ## Member tasks heading keeps its members" "571 572 573" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 57: P\n\n## Members\n\n- #571 — a\n- #572 — b\n\n## Notes\n\ntext\n' > docs/plans/57-p.md \
       && sprintbias_plan_add_member docs/plans/57-p.md 573 && sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//'; rm -f docs/plans/57-p.md)"
assert_eq "add to a CRLF plan with no heading keeps CRLF and its members" "571 573|4" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 57: P\r\n\r\n- #571 — a\r\n' > docs/plans/57-p.md \
       && sprintbias_plan_add_member docs/plans/57-p.md 573 && echo "$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')|$(grep -c $'\r$' docs/plans/57-p.md)"; rm -f docs/plans/57-p.md)"
printf '# Task 575: orig\n\n**Plan**: 57\n\n**Proof**: 2026-01-01 · x · pass\n' > "$TMPDIR/docs/tasks/review/575-orig.md"
printf '# Task 576: other\n\n**Plan**: 57\n' > "$TMPDIR/docs/tasks/next/576-t.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh \
    && printf '# Plan 57: P\n\n## Why\n\n- #575 is the root cause\n\n## Member tasks\n\n- #575 — orig\n- #576 — other\n\n## Notes\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- it breaks" >/dev/null 2>&1 && echo "$SPRINTBIAS_FIX_ID:$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')")
assert_eq "a fix lands under the original's member line, not a note above the section" "575 ${out%%:*} 576" "${out#*:}"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sed -i.bak '/Held/d' docs/tasks/review/575-orig.md \
    && printf '# Plan 57: P\n\n## Member tasks\n\n- #576 — other\n\n## Notes\n\n- #575 was split\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- again" >/dev/null 2>&1 && echo "$SPRINTBIAS_FIX_ID:$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')")
assert_eq "an original named only in a note: the fix still joins ## Member tasks" "576 ${out%%:*}" "${out#*:}"
rm -f "$TMPDIR/docs/plans/57-p.md"
rm -f "$TMPDIR"/docs/tasks/*/57[0-9]-*.md "$TMPDIR"/docs/tasks/*/57[0-9]-*.md.bak

echo "Test: stage precedence — the first SPRINTBIAS_STAGES folder wins, indexed or not"
printf '# Task 805: twin\n' > "$TMPDIR/docs/tasks/backlog/805-twin.md"
printf '# Task 805: twin\n' > "$TMPDIR/docs/tasks/done/805-twin.md"
assert_eq "scan reads backlog over done" "backlog" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_stage 805)"
assert_eq "index reads backlog over done" "backlog" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_task_stage 805)"

echo "Test: a task moved after the index is built reads its new folder"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build \
    && mv docs/tasks/next/30-member.md docs/tasks/review/30-member.md \
    && printf '%s %s ' "$(sprintbias_task_stage 30)" "$(sprintbias_task_path 30)" \
    && { sprintbias_has_proof docs/tasks/review/30-member.md && echo proof || echo noproof; } \
    && sprintbias_task_stage 99999 || echo "missing")
assert_eq "stage, path and fields follow the move" "review docs/tasks/review/30-member.md noproof
missing" "$out"
mv "$TMPDIR/docs/tasks/review/30-member.md" "$TMPDIR/docs/tasks/next/30-member.md"

echo "Test: an index inherited from the environment changes nothing"
out=$(cd "$TMPDIR" && SPRINTBIAS_TASK_INDEXED=1 SPRINTBIAS_IDX_PATH=docs/tasks/done/805-twin.md \
    SPRINTBIAS_IDX_FIX_PAIRS="805 30" SPRINTBIAS_IDX_PROOF=1 bash -c \
    'source docs/sprintbias/lib.sh; printf "[%s] " "${SPRINTBIAS_TASK_INDEXED:-}" "${SPRINTBIAS_IDX_FIX_PAIRS:-}"; sprintbias_task_stage 805; echo; sprintbias_task_index_build; export -p | grep -c "SPRINTBIAS_IDX\|SPRINTBIAS_TASK_INDEXED" || true')
assert_eq "lib.sh clears it when sourced, and never exports it" "[] [] backlog
0" "$out"
rm -f "$TMPDIR/docs/tasks/backlog/805-twin.md" "$TMPDIR/docs/tasks/done/805-twin.md"

echo "Test: race — a task flipping between next/ and review/ never reads missing"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
(
    cd "$TMPDIR" || exit 0
    for i in $(seq 1 15); do
        mv docs/tasks/next/30-member.md docs/tasks/review/30-member.md; sleep 0.02
        mv docs/tasks/review/30-member.md docs/tasks/next/30-member.md; sleep 0.02
    done
    : > flips.done
) &
flipper=$!
missing=0 runs=0
while [ ! -f "$TMPDIR/flips.done" ] || [ "$runs" -eq 0 ]; do
    out=$(cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh 3 </dev/null 2>&1 || true)
    runs=$((runs + 1))
    case "$out" in *"no task file"*) missing=$((missing + 1)) ;; esac
done
wait "$flipper" 2>/dev/null || true
assert_eq "no run of $runs read #30 missing" "0" "$missing"

echo "Test: plan check and status run find, grep and sed a fixed number of times"
# 30 plans x 20 members = 600 tasks, every folder used, open fixes, one doing
# claim and one task held on a decision. Counting PATH wrappers prove the bound: the old
# per-plan scans ran these about 12,000 + 27,000 + 15,000 times here.
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
rm -f "$TMPDIR/docs/sprintbias/config.local"
stages=(backlog next review done review done)
for p in $(seq 1 30); do
    {
        printf '# Plan %s: big %s\n\n**Status:** STARTED\n\n## Member tasks\n\n' "$p" "$p"
        for k in $(seq 1 20); do printf -- '- #%s — m\n' $((p * 100 + k)); done
    } > "$TMPDIR/docs/plans/$p-big.md"
    for k in $(seq 1 20); do
        id=$((p * 100 + k)); st=${stages[$((k % 6))]}
        [ "$id" -eq 101 ] && st=doing
        [ "$id" -eq 102 ] && st=next
        {
            if [ "$id" -eq 102 ]; then printf '# Task %s: m\n\n**Depends on**: 3101\n' "$id"
            else printf '# Task %s: m\n\n**Depends on**: none\n' "$id"; fi
            [ "$k" -eq 7 ] && printf '**Fixes**: #%s\n' $((p * 100 + 1))
            printf '\n## Done when (automated)\n\n- [ ] x `bash t.sh`\n'
            [ "$st" = review ] && printf '\n## Completed\n\n**Proof**: 2026-01-01 · bash t.sh · pass\n'
        } > "$TMPDIR/docs/tasks/$st/$id-m.md"
    done
done
printf '# Task 3101: Decide for #102\n\n**Depends on**: none\n**Owner**: human\n**Safety hold**: Which port?\n' \
    > "$TMPDIR/docs/tasks/backlog/3101-decide.md"
mkdir -p "$TMPDIR/bin" "$TMPDIR/calls"
for c in find grep sed; do
    printf '#!/bin/sh\necho x >> "%s/calls/%s"\nexec %s "$@"\n' "$TMPDIR" "$c" "$(command -v "$c")" > "$TMPDIR/bin/$c"
    chmod +x "$TMPDIR/bin/$c"
done
calls() { if [ -f "$TMPDIR/calls/$1" ]; then wc -l < "$TMPDIR/calls/$1" | tr -d ' '; else echo 0; fi; }
for view in "plan check:bash docs/sprintbias/scripts/plan-check.sh" "status:bash sprint.sh status"; do
    name="${view%%:*}"; cmd="${view#*:}"
    rm -f "$TMPDIR"/calls/find "$TMPDIR"/calls/grep "$TMPDIR"/calls/sed
    out=$(cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" CLAUDE_CONFIG_DIR="$TMPDIR/none" NO_COLOR=1 $cmd </dev/null 2>&1 || true)
    assert_contains "$name prints all 30 plans" "$out" "plan 30   "
    n_find=$(calls find); n_grep=$(calls grep); n_sed=$(calls sed)
    if [ "$n_find" -le 5 ] && [ "$n_grep" -le 40 ] && [ "$n_sed" -le 20 ]; then
        echo "  PASS: $name: find=$n_find grep=$n_grep sed=$n_sed (bound 5/40/20)"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $name: find=$n_find grep=$n_grep sed=$n_sed exceeds the bound 5/40/20"; FAIL=$((FAIL + 1))
    fi
done
assert_contains "the held member still reads held" "$out" "held on #3101: Which port?"
assert_contains "an open fix still counts" "$out" "1 open fix"

echo "Test: one outcome reader — plan-check.sh and lib.sh's"
assert_eq "pipeline.sh has no reader of its own" "" "$(grep -n '_outcome_result()\|meta_value "$1" Result\|meta_value "$f" Result' "$SPRINTBIAS_SRC/scripts/pipeline.sh" || true)"
printf '# Task 1: x\n\n> **Result**: budget\n\n## Outcome\n**Result**: Failed\n' > "$TMPDIR/one.md"
assert_eq "Failed reads failed, scoped to ## Outcome" "failed" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_outcome_result one.md)"

# --- Breaker (task 508): the index must never answer for a file it did not read ---
echo "Test: a file awk cannot read mid-build leaves later files reading live"
setup
printf '# Task 850: early\n\n**Owner**: agent\n' > "$TMPDIR/docs/tasks/backlog/850-early.md"
printf '# Task 851: proven\n\n**Owner**: human\n\n## Completed\n\n**Proof**: 2026-01-01 · bash t.sh · pass\n' \
    > "$TMPDIR/docs/tasks/review/851-proven.md"
probe() { printf '%s|%s' "$(sprintbias_has_proof docs/tasks/review/851-proven.md && echo proof)" \
    "$(sprintbias_meta_value docs/tasks/review/851-proven.md Owner)"; }
live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && probe)
# An awk wrapper that removes 850 first: the task moved between the glob and the read.
mkdir -p "$TMPDIR/bin"
printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = docs/tasks/backlog/850-early.md ] && rm -f "$a"; done\nexec %s "$@"\n' "$(command -v awk)" > "$TMPDIR/bin/awk"
chmod +x "$TMPDIR/bin/awk"
moved=$(cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && PATH="${PATH#*:}" && probe)
assert_eq "a task vanishing mid-build: 851 still reads its proof and Owner" "$live" "$moved"
rm -f "$TMPDIR/bin/awk"
printf '# Task 850: early\n' > "$TMPDIR/docs/tasks/backlog/850-early.md"; chmod 000 "$TMPDIR/docs/tasks/backlog/850-early.md"
locked=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && probe)
chmod 644 "$TMPDIR/docs/tasks/backlog/850-early.md"
assert_eq "an unreadable task file: 851 still reads its proof and Owner" "$live" "$locked"

echo "Test: open fix pairs with the index match the scan for odd file names"
setup
printf '# Task 860: target\n' > "$TMPDIR/docs/tasks/next/860-target.md"
printf '# Task 7: padded fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/backlog/007-padded-fix.md"
printf '# Task 861: twin fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/backlog/861-twin.md"
printf '# Task 861: twin fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/next/861-twin.md"
printf '# Task 862: done fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/done/862-done.md"
printf '# P\n\n- #860 — t\n' > "$TMPDIR/docs/plans/170-p.md"
pairs_live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_open_fixes docs/plans/170-p.md)
pairs_idx=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_plan_open_fixes docs/plans/170-p.md)
assert_eq "padded and twin fix tasks count the same with the index" "$pairs_live" "$pairs_idx"
assert_eq "the same index built twice reads the same" "$pairs_idx" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_task_index_build && sprintbias_plan_open_fixes docs/plans/170-p.md)"

echo "Test: an empty task folder set and a board with no tasks"
setup
printf '# P\n\n**Status:** STARTED\n\n- #870 — t\n' > "$TMPDIR/docs/plans/171-p.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && echo "built:${SPRINTBIAS_TASK_INDEXED}" && { sprintbias_task_stage 870 || echo missing; })
assert_eq "no task files: build succeeds, lookups read missing" "built:1
missing" "$out"
rm -rf "$TMPDIR/docs/tasks"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && { sprintbias_task_stage 870 || echo missing; })
assert_eq "no docs/tasks at all: build succeeds" "missing" "$out"

echo "Test (breaker): a non-UTF-8 byte in one task file loses nothing after it"
setup
# A Latin-1 title (0xE9) made a UTF-8 awk abort on tolower, dropping every
# later file's fix pair and cached fields from the index.
printf '# Task 880: caf\xe9 \xff\n\n**Owner**: agent\n' > "$TMPDIR/docs/tasks/backlog/880-latin1.md"
printf '# Task 881: target\n' > "$TMPDIR/docs/tasks/next/881-target.md"
printf '# Task 882: fix\n\n**Fixes**: #881\n**Owner**: human\n' > "$TMPDIR/docs/tasks/next/882-fix.md"
# The proof keeps its written ' · ' fields (#451 reads the last as the result).
printf '# Task 883: proven\n\n## Completed\n\n**Proof**: 2026-11-10 · \xe9 x \xb7 · pass\n' > "$TMPDIR/docs/tasks/review/883-proven.md"
printf '# P\n\n- #881 — t\n' > "$TMPDIR/docs/plans/180-p.md"
pairs_live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_open_fixes docs/plans/180-p.md)
pairs_idx=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_plan_open_fixes docs/plans/180-p.md)
assert_eq "an open fix after a Latin-1 file still counts" "882 881" "$pairs_idx"
assert_eq "the same pairs as the scan" "$pairs_live" "$pairs_idx"
live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && fields 2>&1)
cached=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && fields 2>&1)
assert_eq "cached fields equal the per-file readers with a stray byte" "$live" "$cached"
assert_contains "a proof line holding a stray byte still counts" "$cached" "883-proven.md||||||proof|"
assert_not_contains "no awk byte-sequence error leaks" "$cached" "illegal byte"
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
printf '# Task 884: a\n\n**Tests**: t\n' > "$TMPDIR/docs/tasks/review/884-a.md"
printf '# Task 879: b \xe9\n\n**Tests**: t\n' > "$TMPDIR/docs/tasks/review/879-b.md"
out=$(plan_status)
assert_contains "status lists a review/ task after a Latin-1 one" "$out" "884-a  (Tests set"

echo "Test (breaker): a long-lived board past ARG_MAX keeps its open fixes"
setup
# done/ grows forever; one awk given every file path failed with E2BIG and
# left the index empty, so every open fix vanished from the plan counts.
python3 - "$TMPDIR/docs/tasks/done" <<'PY'
import sys
slug = "x" * 200
for i in range(2000, 8000):
    open(f"{sys.argv[1]}/{i}-{slug}.md", "w").write("# T\n")
PY
printf '# Task 890: target\n' > "$TMPDIR/docs/tasks/next/890-target.md"
printf '# Task 891: fix\n\n**Fixes**: #890\n**Owner**: human\n' > "$TMPDIR/docs/tasks/backlog/891-fix.md"
printf '# P\n\n- #890 — t\n' > "$TMPDIR/docs/plans/181-p.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build \
    && sprintbias_plan_open_fixes docs/plans/181-p.md && echo "owner=${SPRINTBIAS_IDX_OWNER[891]:-none}")
assert_eq "6,000 done/ files: the open fix and cached Owner survive" "891 890
owner==human" "$out"

# --- Task 591: plan start warns on oversized members and starts anyway ---
echo "Test 591: plan start prints the shape flags as warnings and still starts"
cat > "$TMPDIR/docs/tasks/backlog/895-member.md" <<'TASK'
# Task 895: New signup flow with stricter sign-in

**Depends on**: none

## Problem

Add a consent column, change the sign-in rule, ship a signup screen and update about 88 existing test suites.

## Done when (automated)

- [ ] A migration adds the consent column (`bash t.sh`)
- [ ] Update the 88 existing test suites to the new sign-in flow (`bash t.sh`)
TASK
make_plan 190 READY "- [ ] #895 — member" >/dev/null
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 190 --commit-only 2>&1) || {
    echo "  FAIL: plan start with an oversized member should exit 0"; FAIL=$((FAIL + 1)); }
assert_contains "the flag prints as a warning" "$out" "⚠ #895   split, sweep: migration + rule change + UI + suite sweep (88 suites)"
assert_contains "it says the plan starts anyway" "$out" "Starting anyway; ./sprint.sh plan think 190 splits them."
assert_eq "the member still moves to next/" "yes" "$([ -f "$TMPDIR/docs/tasks/next/895-member.md" ] && echo yes || echo no)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
