#!/usr/bin/env bash
# Test: the breaker that ship runs before sign-off (signoff-lib.sh
# sprintbias_break_signoff, sprintbias_break_route):
#   - BREAK on (the default, and an old BREAK=plan) checks every task, plan
#     members too; BREAK=off checks none
#   - a **Breaker**: not run line reads as unchecked, so ship <id> re-runs it,
#     and a crashed run leaves one not-run line, never a stack
#   - emit mode prints the breaker prompt itself
#   - each ### Outside failures line goes to the fix pass once, marked → #N
#   - ship plan:N waits for a live work run
# The other promote gates are test-promote.sh; all share lib-promote.sh.
#
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail
unset SPRINTBIAS_BREAK SPRINTBIAS_MODE SPRINTBIAS_CLI

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote-break.sh ==="

# break_board — plan 95 holds #790 and #792; #791 is in no plan. Each is in
# review/ with a passing test.
break_board() {
    setup
    cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
    write_pass_test ok.sh
    write_pass_test other.sh
    printf '# Plan 95: probe\n\n**Status:** STARTED\n\n## Member tasks\n\n- #790\n- #792\n' > "$BOARD/docs/plans/95-probe.md"
    make_review 790 plan-member "**Tests**: docs/tests/ok.sh
**Plan**: 95"
    make_review 791 no-plan "**Tests**: docs/tests/ok.sh
**Plan**: none"
    make_review 792 plan-other "**Tests**: docs/tests/other.sh
**Plan**: 95"
}
brk() { set +e; OUT=$(cd "$BOARD" && SPRINTBIAS_BREAK="$1" bash docs/sprintbias/scripts/ship.sh --dry-run "${@:2}" 2>&1); RC=$?; set -e; }
breaker_lines() { grep -c '^\*\*Breaker\*\*:' "$1" || true; }

echo "Test 1: BREAK on by default checks plan members too; BREAK=plan reads as on; off checks none"
break_board
set +e; OUT=$(cd "$BOARD" && bash docs/sprintbias/scripts/ship.sh --dry-run 790 2>&1); set -e
# guards: plan members skipped the sign-off breaker once polish (which broke the plan) retired.
assert_contains "default: the plan member would be checked" "$OUT" "#790  would be checked"
# guards: a project config that still holds BREAK=plan lost its breaker on upgrade.
brk plan 790
assert_contains "BREAK=plan: read as on" "$OUT" "#790  would be checked"
brk plan
assert_contains "BREAK=plan, bulk: the no-plan task is checked" "$OUT" "#791  would be checked"
# guards: BREAK=off still ran a breaker.
brk off 790
assert_not_contains "BREAK=off: none" "$OUT" "would be checked"

echo "Test 2: a not-run Breaker line reads as unchecked; a real one does not"
break_board
printf '\n## Completed\n\n**Breaker**: not run (timed out after 5s, 2026-12-01) — re-run: ./sprint.sh ship 791\n' \
    >> "$BOARD/docs/tasks/review/791-no-plan.md"
# guards: the not-run stamp names ship <id> as the re-run, so ship must run it again.
brk on 791
assert_contains "not run: ship --dry-run would check it" "$OUT" "#791  would be checked"
printf '# Task 791: no-plan\n\n**Plan**: none\n**Tests**: docs/tests/ok.sh\n\n## Completed\n\n**Breaker**: 2 cases tried · 0 fixed · 0 filed\n' \
    > "$BOARD/docs/tasks/review/791-no-plan.md"
# guards: a finished breaker ran again on every ship.
brk on 791
assert_not_contains "a real line: not checked again" "$OUT" "#791  would be checked"

echo "Test 3: a crashed breaker leaves one not-run line naming ship <id>, replaced on the next run"
break_board
CRASH="$BOARD/crash-cli"
printf '#!/usr/bin/env bash\nexit 1\n' > "$CRASH"; chmod +x "$CRASH"
F791="$BOARD/docs/tasks/review/791-no-plan.md"
crash_ship() {
    set +e
    OUT=$(cd "$BOARD" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$CRASH" SPRINTBIAS_RETRIES=0 NO_COLOR=1 \
        bash docs/sprintbias/scripts/ship.sh 791 2>&1 </dev/null)
    RC=$?
    set -e
    F=$(ls "$BOARD"/docs/tasks/*/791-no-plan.md | head -1)
}
crash_ship
# guards: a crashed breaker signed off with no record, or named the retired polish --break.
assert_eq "one Breaker line" "1" "$(breaker_lines "$F")"
assert_eq "it is the crash stamp naming ship 791" "1" \
    "$(grep -cE '^\*\*Breaker\*\*: not run \(crashed or timed out, [0-9-]+\) — re-run: \./sprint\.sh ship 791$' "$F" || true)"
[ "$F" = "$F791" ] || mv "$F" "$F791"
crash_ship
# guards: each ship run appended a second not-run line instead of replacing the old one.
assert_eq "a second run: still one Breaker line" "1" "$(breaker_lines "$F")"
assert_not_contains "never names polish" "$OUT" "polish"

echo "Test 4: emit mode prints the breaker prompt itself"
break_board
set +e
OUT=$(cd "$BOARD" && SPRINTBIAS_MODE=emit NO_COLOR=1 bash docs/sprintbias/scripts/ship.sh 791 2>&1 </dev/null)
set -e
# guards: emit mode listed the retired polish --break commands instead of the breaker prompt.
assert_contains "names the breaker run" "$OUT" "You are running the SprintBias breaker on work in review"
assert_contains "carries the breaker rule" "$OUT" "Start from real use"
assert_contains "names the task" "$OUT" "docs/tasks/review/791-no-plan.md"
assert_not_contains "never polish" "$OUT" "polish"

echo "Test 5: each ### Outside failures line goes to the fix pass once and is marked → #N"
break_board
F790="$BOARD/docs/tasks/review/790-plan-member.md"
printf '\n## Completed\n\n### Outside failures\n- `bash docs/tests/other.sh` — expected: exit 0; actual: exit 1\n\n**Breaker**: 3 cases tried · 0 fixed · 1 filed\n' >> "$F790"
route() { (cd "$BOARD" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh; sprintbias_break_route "$1"' _ "$1" 2>&1); }
fix_count() { find "$BOARD/docs/tasks" -name '*-fix-*.md' | grep -c . || true; }
OUT=$(route docs/tasks/review/790-plan-member.md)
# guards: a breaker's failure outside its task's files reached no one (the breaker leaves that code alone).
assert_eq "one fix task filed" "1" "$(fix_count)"
FID=$(basename "$(find "$BOARD/docs/tasks" -name '*-fix-*.md' | head -1)" | cut -d- -f1)
assert_contains "the line is marked with the fix task" "$(cat "$F790")" "actual: exit 1 → #$FID"
assert_contains "the fix task carries the repro" "$(cat "$(find "$BOARD/docs/tasks" -name '*-fix-*.md' | head -1)")" "found by the breaker on #790"
# guards: every ship re-filed the same outside failure.
OUT=$(route docs/tasks/review/790-plan-member.md)
assert_eq "a second call files nothing new" "1" "$(fix_count)"
assert_eq "…and marks the line once" "1" "$(grep -c ' → #' "$F790")"
# guards (breaker on #911): a fenced example of the section, or one outside ## Completed, filed a
# fix task for its sample command and was rewritten with → #N.
F791="$BOARD/docs/tasks/review/791-no-plan.md"
printf '\n```\n### Outside failures\n- `bash docs/tests/fenced.sh` — expected: a; actual: b\n```\n\n### Outside failures\n- `bash docs/tests/early.sh` — expected: a; actual: b\n\n## Completed\n\n### Outside failures\n```\n- `bash docs/tests/infence.sh` — expected: a; actual: b\n```\n' >> "$F791"
OUT=$(route docs/tasks/review/791-no-plan.md)
assert_eq "examples file no fix task" "1" "$(fix_count)"
assert_eq "…and stay as written" "0" "$(grep -c ' → #' "$F791")"

fix_file() { find "$BOARD/docs/tasks" -name '*-fix-*.md' | head -1; }
section() { awk -v h="$2" '$0 == h { on = 1; next } on && /^## / { exit } on' "$1"; }
# The probe holds backticks and a ``` run, so only a longer fence keeps it whole.
PROBE='out=$(./sprint.sh newtask "a `tick` b"); grep -n "```" <<<"$out"'

echo "Test 7: a script line with a probe holding backticks: the script is **Tests**, the probe whole in Problem"
break_board
F790="$BOARD/docs/tasks/review/790-plan-member.md"
{ printf '\n## Completed\n\n### Outside failures\n'
  printf '%s\n' '- `bash docs/tests/other.sh` — expected: the title whole; actual: cut at the tick' '  ````sh' "  $PROBE" '  ````'; } >> "$F790"
OUT=$(route docs/tasks/review/790-plan-member.md)
FX=$(fix_file)
# guards (#943): the breaker's command was cut at its first backtick and became a **Tests** that never runs.
assert_eq "one fix task filed" "1" "$(fix_count)"
assert_eq "its **Tests** is the script" "1" "$(grep -cx '\*\*Tests\*\*: bash docs/tests/other.sh' "$FX" || true)"
assert_eq "the probe is whole in Problem" "1" "$(section "$FX" '## Problem' | grep -cxF -- "$PROBE" || true)"
assert_contains "Done when asks for a case in the script" "$(section "$FX" '## Done when (automated)')" '`bash docs/tests/other.sh` passes and holds a case for this failure.'
assert_eq "the line is marked, the probe kept" "1" "$(grep -c 'cut at the tick → #' "$F790")"
assert_eq "…the probe stays in the task" "1" "$(grep -cxF -- "  $PROBE" "$F790" || true)"

echo "Test 8: a command that is no test script is filed fenced, **Tests** left for the fix worker"
break_board
F790="$BOARD/docs/tasks/review/790-plan-member.md"
INLINE='bash -c '\''grep -n "`" docs/x.md'\'''
{ printf '\n## Completed\n\n### Outside failures\n'; printf '%s\n' "- \`$INLINE\` — expected: no match; actual: a match"; } >> "$F790"
OUT=$(route docs/tasks/review/790-plan-member.md)
FX=$(fix_file)
# guards (#943): an inline probe became **Tests**, which ship reads as prose, so the plan's test task waited forever.
assert_eq "one fix task filed" "1" "$(fix_count)"
assert_eq "its **Tests** is left for the fix worker" "1" "$(grep -cx '\*\*Tests\*\*: none' "$FX" || true)"
assert_eq "the command is whole in Problem" "1" "$(section "$FX" '## Problem' | grep -cxF -- "$INLINE" || true)"
assert_contains "Done when asks for a case in an existing test script" "$(section "$FX" '## Done when (automated)')" "An existing test script holds a case for this failure"
OUT=$(route docs/tasks/review/790-plan-member.md)
assert_eq "a second route files nothing" "1" "$(fix_count)"
# guards (breaker on #946): a script piped to grep read as the script with arguments "| grep FAIL",
# so **Tests** handed the pipe to the script as words and never ran the pipeline.
break_board
F790="$BOARD/docs/tasks/review/790-plan-member.md"
{ printf '\n## Completed\n\n### Outside failures\n'; printf '%s\n' '- `bash docs/tests/other.sh | grep FAIL` — expected: no match; actual: a match'; } >> "$F790"
OUT=$(route docs/tasks/review/790-plan-member.md)
FX=$(fix_file)
assert_eq "a pipeline is no test script: **Tests** left for the fix worker" "1" "$(grep -cx '\*\*Tests\*\*: none' "$FX" || true)"
assert_eq "…and the pipeline is whole in Problem" "1" "$(section "$FX" '## Problem' | grep -cxF -- 'bash docs/tests/other.sh | grep FAIL' || true)"

echo "Test 9: a second line on the same script lands its probe on the open fix; a re-route adds nothing"
break_board
F790="$BOARD/docs/tasks/review/790-plan-member.md"
{ printf '\n## Completed\n\n### Outside failures\n'
  printf '%s\n' '- `bash docs/tests/other.sh` — expected: a; actual: b' '```' 'probe-one `x`' '```' \
      '- `bash docs/tests/other.sh` — expected: c; actual: d' '' '```' "$PROBE" '```'; } >> "$F790"
OUT=$(route docs/tasks/review/790-plan-member.md)
FX=$(fix_file)
# guards (#946): one fix task per command dropped the second line's probe.
assert_eq "one fix task for the script" "1" "$(fix_count)"
assert_eq "both lines marked with it" "2" "$(grep -c ' → #' "$F790")"
assert_eq "the second probe is whole in its ## Test log" "1" "$(section "$FX" '## Test log' | grep -cxF -- "$PROBE" || true)"
OUT=$(route docs/tasks/review/790-plan-member.md)
# guards: every ship re-noted the same probe.
assert_eq "a re-route files nothing" "1" "$(fix_count)"
assert_eq "…and adds no probe" "1" "$(grep -cxF -- "$PROBE" "$FX" || true)"

echo "Test 6: ship plan:N waits for a live work run"
plan_board
set_suite 0 "all green"
printf '#!/usr/bin/env bash\nsleep 30\n' > "$BOARD/work.sh"
# Its output goes to /dev/null and its sleep is stopped with it, so no
# orphan holds this script's output open after the case.
bash "$BOARD/work.sh" >/dev/null 2>&1 & LIVE_PID=$!
printf '{"ts":"2026-11-17T00:00:00Z","event":"run","pid":"%s","count":"1"}\n{"ts":"2026-11-17T00:00:01Z","event":"task_started","task":"742-store.md","mode":"sequential"}\n' \
    "$LIVE_PID" > "$BOARD/docs/tmp/run-work-20261117-000000.jsonl"
SPRINTBIAS_BREAK=off run_promote plan:90 </dev/null
# guards: ship plan:N signed off a member a live work run was still building.
assert_contains "live run: ship plan:N refuses" "$OUT" "Held — #742 is still in a live work run. Nothing moved."
assert_eq "live run: nothing moved" "true" "$(all_review)"
assert_eq "live run: no suite run" "0" "$(suite_runs)"
assert_eq "live run: no human test written" "0" "$(ls "$BOARD"/docs/tasks/*/ | grep -c 'human-test' || true)"
pkill -P "$LIVE_PID" 2>/dev/null || true; kill "$LIVE_PID" 2>/dev/null || true; wait "$LIVE_PID" 2>/dev/null || true
SPRINTBIAS_BREAK=off run_promote plan:90 </dev/null
assert_contains "the run over: ship reaches the close question" "$OUT" "Close plan 90:"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
