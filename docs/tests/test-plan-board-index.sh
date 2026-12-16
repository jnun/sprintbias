#!/usr/bin/env bash
# Test: the plan rollup underneath the board — a budget stop reads the plan
# doing (paused), the task index reads every field like the per-file readers
# (odd forms, moves, races, unreadable and non-UTF-8 files, past ARG_MAX),
# members come from ## Member tasks only and run-added members carry their
# reason, plan check and status run a bounded number of finds, greps and
# seds, and plan start warns on oversized members. Split from
# test-plan-board.sh; shares lib-plan-lifecycle.sh.

set -euo pipefail
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A worker's session runs with SPRINTBIAS_FAST set; the golden reads config.
unset SPRINTBIAS_FAST
# shellcheck source=lib-plan-lifecycle.sh
. "$(dirname "$0")/lib-plan-lifecycle.sh"


echo "=== test-plan-board-index.sh ==="
FIXTURE="$(cd "$(dirname "$0")" && pwd)/fixtures/plan-board"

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
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/signoff-lib.sh \
    && printf '# Plan 57: P\n\n## Why\n\n- #575 is the root cause\n\n## Member tasks\n\n- #575 — orig\n- #576 — other\n\n## Notes\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- it breaks" >/dev/null 2>&1 && echo "$SPRINTBIAS_FIX_ID:$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')")
assert_eq "a fix lands under the original's member line, not a note above the section" "575 ${out%%:*} 576" "${out#*:}"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/signoff-lib.sh && sed -i.bak '/Held/d' docs/tasks/review/575-orig.md \
    && printf '# Plan 57: P\n\n## Member tasks\n\n- #576 — other\n\n## Notes\n\n- #575 was split\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- again" >/dev/null 2>&1 && echo "$SPRINTBIAS_FIX_ID:$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')")
assert_eq "an original named only in a note: the fix still joins ## Member tasks" "576 ${out%%:*}" "${out#*:}"
# guards (task 845): a run-added member joined silently and read like a planned one.
echo "Test: (#845) a run-added member carries its reason; readers and plan check read it"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/signoff-lib.sh && sed -i.bak '/Held/d' docs/tasks/review/575-orig.md \
    && printf '# Plan 57: P\n\n## Member tasks\n\n- #575 — orig\n- #576 — other\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- once more" 2>&1 >/dev/null; echo "id=$SPRINTBIAS_FIX_ID")
fid="${out##*id=}"
assert_contains "a fix prints one join line with its plan and reason" "$out" "+ #$fid joins plan 57 (fix for #575): Fix #575: orig"
assert_contains "…its member line ends with the reason, under the original" "$(sed -n '/^- #575/{n;p;}' "$TMPDIR/docs/plans/57-p.md")" "- #$fid — Fix #575: orig (fix for #575)"
assert_eq "…and every member reader still parses it" "575 $fid 576" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')"
assert_eq "a reasonless add (a person's plan edit) prints nothing" "" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_add_member docs/plans/57-p.md 571 2>&1)"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_hold_on_decision docs/tasks/next/576-t.md "Which store?" 2>&1 >/dev/null)
assert_contains "a decision task prints one join line with its reason" "$out" "joins plan 57 (decision for #576): Decide for #576: Which store?"
sed -i.bak '/(decision for #576)/d' "$TMPDIR/docs/plans/57-p.md"
out=$(plan_check 57)
assert_contains "plan check shows planned and added members apart" "$out" "Members:     planned #575, #576, #571 · added by runs #$fid (fix for #575)"
out=$(cd "$TMPDIR" && printf '# Plan 57: P\n\n## Member tasks\n\n- #575 — orig\n' > docs/plans/57-p.md && bash docs/sprintbias/scripts/plan-check.sh 57 2>&1 || true)
assert_not_contains "a plan with no run-added member prints no Members line" "$out" "Members:"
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
rm -f "$TMPDIR/docs/sprintbias.local.conf"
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
