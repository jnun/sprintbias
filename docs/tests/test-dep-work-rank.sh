#!/usr/bin/env bash
# Test: _rank_tasks, sourced by name from work.sh (task 589): cycle partners
# and out-of-run ids count no chain, a doing/ resume stays first, a 24-task
# chain ranks in a bounded number of commands with no fd leak (also with a
# Tests script on each), the "used" key reads Uses and Tests words, Touching
# reads the way the shared-file rule does, and Depends on reads #id, padded
# and noted forms. Also: a pulled backlog prerequisite is named with its plan
# and the task that needs it (task 845). Split from test-dep-work.sh; shares
# lib-dep-work.sh. No live AI.

# shellcheck source=lib-dep-work.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-dep-work.sh"  # loads the shared AI stub, lib-work-stub.sh

echo "=== dep-graph: ranking ==="

echo "_rank_tasks orders by chain, then use, then id"
# Cycle and out-of-run ids, straight through _rank_tasks (sourced by name).
SPRINTBIAS_SHARED_SET=1 SPRINTBIAS_SHARED_FILES=CHANGELOG.md
eval "$(extract_fn _declared_files "$WORK")"
eval "$(extract_fn _rank_tasks "$WORK")"
eval "$(extract_fn _chain_of "$WORK")"
order_setup
otask 20 21; otask 21 20; otask 22 20; otask 23 9999; otask 24 "23, 7777"; otask 25
cd "$ORDERBOX"
WORKING_DIR=docs/tasks/doing
TASK_FILES=(docs/tasks/next/2*-item.md)
_rank_tasks
assert_eq "cycle partners count no chain; out-of-run ids count nothing" \
    "20:1 21:1 22:0 23:1 24:0 25:0" \
    "$(for n in 20 21 22 23 24 25; do printf '%s:%s ' "$n" "$(_chain_of "$n")"; done | sed 's/ *$//')"
assert_eq "…and the order is chain, then id" \
    "20 21 23 22 24 25" "$(for f in "${TASK_FILES[@]}"; do basename "$f" | cut -d- -f1; done | tr '\n' ' ' | sed 's/ *$//')"
TASK_FILES=(docs/tasks/doing/50-item.md docs/tasks/next/20-item.md docs/tasks/next/22-item.md)
_rank_tasks
assert_eq "a doing/ resume stays first" "docs/tasks/doing/50-item.md" "${TASK_FILES[0]}"

cd "$BOARD"; order_setup; cd "$ORDERBOX"
for n in $(seq 100 123); do
    if [ "$n" -eq 100 ]; then otask "$n"; else otask "$n" "$((n - 1))" "f$n.sh, g$n.sh"; fi
done
# Speed counts work, not seconds: every external command _rank_tasks starts goes
# through a PATH shim that logs it. One pass reads each task a fixed number of
# times, so the count stays linear (10 per task); a process per pair is ~552+.
SHIM="$ORDERBOX/.shim"; mkdir -p "$SHIM"
for c in awk sed grep tr sort cut head tail wc cat ls basename dirname find date mktemp uniq tee xargs env python3 perl git stat readlink; do
    real="$(command -v "$c")" || continue
    printf '#!/bin/sh\necho %s >> "%s/.calls"\nexec "%s" "$@"\n' "$c" "$ORDERBOX" "$real" > "$SHIM/$c"; chmod +x "$SHIM/$c"
done
rank_calls() {  # -> external commands one _rank_tasks run starts
    : > "$ORDERBOX/.calls"
    PATH="$SHIM:$PATH" _rank_tasks
    wc -l < "$ORDERBOX/.calls" | tr -d ' '
}
TASK_FILES=(docs/tasks/next/1*-item.md)
calls="$(rank_calls)"; echo "  (rank_tasks commands: $calls)"
assert_eq "a 24-task chain ranks in at most 10 commands per task (240)" "yes" \
    "$([ "$calls" -le 240 ] && echo yes || echo "no ($calls)")"
TASK_FILES=(docs/tasks/next/1*-item.md)
_rank_tasks
assert_eq "…with the chain head first, carrying all 23 behind it" "100:23" \
    "$(basename "${TASK_FILES[0]}" | cut -d- -f1):$(_chain_of 100)"
# fail: under bash 3.2 each sprintbias_tests_use leaked one fd per task pair, so past
# ~11 tasks every **Depends on** read came back empty and the chain count was cut short.
assert_eq "…and ranking leaks no file descriptors" "$(ls /dev/fd | wc -l)" \
    "$(_rank_tasks; ls /dev/fd | wc -l)"
# fail: with a **Tests** script on every task, each pair re-read Tests and took ~7 s.
# A path with a folder reads as a check script, so each task's script is searched.
mkdir -p tests
for n in $(seq 100 123); do
    printf '**Tests**: tests/t%s.sh\n' "$n" >> "docs/tasks/next/$n-item.md"; echo "covers f$n.sh" > "tests/t$n.sh"
done
TASK_FILES=(docs/tasks/next/1*-item.md)
calls="$(rank_calls)"; echo "  (rank_tasks commands: $calls)"
assert_eq "…and with a Tests script on each, still at most 240" "yes" \
    "$([ "$calls" -le 240 ] && echo yes || echo "no ($calls)")"
TASK_FILES=(docs/tasks/next/1*-item.md)
_rank_tasks
assert_eq "…and still carries all 23 behind the head" "100:23" \
    "$(basename "${TASK_FILES[0]}" | cut -d- -f1):$(_chain_of 100)"
# The one-pass "used" key keeps the pair rules: a **Uses:** path overlaps through
# ./, // and a partial path; a Tests script names a file as a whole word only.
order_setup; cd "$ORDERBOX"; mkdir -p tests
utask() { printf '# Task %s: Item %s\n\n**Depends on**: none\n%s\n## Grounding\n\n**Touching:** %s\n%s\n' "$1" "$1" "$4" "$2" "$3" > "docs/tasks/next/$1-item.md"; }
utask 60 "a/x.sh" "" ""
utask 61 "q1.sh" "**Uses:** x.sh" ""
utask 62 "q2.sh" "" "**Tests**: tests/t62.sh"; echo "runs x.sh" > tests/t62.sh
utask 63 "y.sh, zz.sh" "" "**Tests**: tests/t63.sh"; echo "my_y.sh" > tests/t63.sh
utask 64 "./b//c.sh" "" ""
utask 65 "q5.sh" "**Uses:** b/c.sh" "**Tests**: tests/t65.sh"; echo "zz.sh-x" > tests/t65.sh
TASK_FILES=(docs/tasks/next/6*-item.md)
_rank_tasks
assert_eq "used by more tasks first: Uses and Tests words count, my_y.sh is not y.sh" \
    "60 63 64 61 62 65" "$(for f in "${TASK_FILES[@]}"; do basename "$f" | cut -d- -f1; done | tr '\n' ' ' | sed 's/ *$//')"
cd "$BOARD"

# Breaker (589): the size key reads **Touching:** the way the shared-file rule
# does (_declared_files), so every form an agent writes counts the same.
order_ids() { for f in "${TASK_FILES[@]}"; do basename "$f" | cut -d- -f1; done | tr '\n' ' ' | sed 's/ *$//'; }
order_setup; cd "$ORDERBOX"
otask 30 none "a.sh"
printf '# Task 31: Item 31\n\n**Depends on**: none\n\n## Grounding\n\n**Touching:**\n- b.sh\n- c.sh\n\n## Questions\n\n**Status: READY**\n' \
    > docs/tasks/next/31-item.md
otask 32 none "none"
otask 33 none "help/ (work, plan, promote, chat)"
printf '# Task 34: Item 34\n\n**Depends on**: none\n\n## Grounding\n\n- **Touching:** d.sh, e.sh, f.sh\n\n## Questions\n\n**Status: READY**\n' \
    > docs/tasks/next/34-item.md
otask 35 none "docs/{g.sh,h.sh,i.sh,j.sh}"
TASK_FILES=(docs/tasks/next/3*-item.md)
_rank_tasks
assert_eq "Touching as the shared-file rule reads it: braces, bullet label, list; none and notes count no paths" \
    "35 34 31 30 33 32" "$(order_ids)"
_rank_tasks
assert_eq "…and ranking again gives the same order" "35 34 31 30 33 32" "$(order_ids)"

# Depends on as people write it: #id, a leading zero, a trailing note.
order_setup; cd "$ORDERBOX"
otask 40; otask 41; otask 42; otask 43 "#42"; otask 44 "042 (needs the api)"; otask 45 "#43, 41"
TASK_FILES=(docs/tasks/next/4*-item.md)
_rank_tasks
assert_eq "#id, 042 and a noted id all count as edges" "42:3 43:1 41:1" \
    "$(printf '42:%s 43:%s 41:%s' "$(_chain_of 42)" "$(_chain_of 43)" "$(_chain_of 41)")"
assert_eq "…order: 42, then 41 and 43 (chain 1, lowest id), then the rest" "42 41 43 40 44 45" "$(order_ids)"
cd "$BOARD"

echo "a pulled backlog prerequisite is named with its plan and the task that needs it"
order_setup; otask 140 "25, 167"; otask 25 24; otask 167; otask 24
mv "$ORDERBOX"/docs/tasks/next/{25,167,24}-item.md "$ORDERBOX/docs/tasks/backlog/"
for n in 25 167 24; do printf '\n## Done when (automated)\n\n- [ ] `true`\n' >> "$ORDERBOX/docs/tasks/backlog/$n-item.md"; done
mkdir -p "$ORDERBOX/docs/plans"
printf '# Plan 3: three\n\n## Member tasks\n\n- #25 — Item 25\n' > "$ORDERBOX/docs/plans/3-three.md"
sed -i.b 's/^\*\*Depends on\*\*: none$/**Depends on**: none\n**Plan**: 4/' "$ORDERBOX/docs/tasks/backlog/167-item.md"; rm -f "$ORDERBOX"/docs/tasks/backlog/*.b
out="$(cd "$ORDERBOX" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/gate-lib.sh \
    && sprintbias_promote_to_sprint() { mv "$1" docs/tasks/next/; SPRINTBIAS_GATE_VERDICT=READY; } \
    && sprintbias_pull_backlog_prereqs docs/tasks/next/140-item.md 2>&1)"
assert_contains "a plan member: its plan file names the plan" "$out" "  #25 (plan 3), needed by #140"
assert_contains "no plan file lists it: its **Plan** names the plan" "$out" "  #167 (plan 4), needed by #140"
assert_contains "a prerequisite of a prerequisite: in no plan, needed by the pulled task" "$out" "  #24 (no plan), needed by #25"
assert_contains "the pulled set still comes in" "$(ls "$ORDERBOX/docs/tasks/next" | tr '\n' ' ')" "167-item.md 24-item.md 25-item.md"


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
