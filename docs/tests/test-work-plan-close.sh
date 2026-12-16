#!/usr/bin/env bash
# test-work-plan-close.sh: how a work run closes its plans, on a stub CLI
# with a throwaway board per section (split from test-work-pipeline.sh so
# each stays well under run-all's per-script cap).
#  11. (#922) The fix pass, called directly: a fix task per failing command on
#      its owner (Tests, then changed files), a plan-level fix and bug report
#      when no member owns it, a note on an open fix task, flaky and hung
#      commands, rounds in the plan's ## Fix pass, research after round 10.
#  12. (#918) Plan start adds the plan's test task; work runs it with no session, a
#      member that breaks another's check gets a fix task, and the rerun lands it.
#      (#911) The run ends there, with no polish stage: its sign-off names the test
#      task's result and the fix tasks it filed; ship plan:N reads the test task alone.
#  12b. (#996) The red pass writes each fix's command into the test task's Tests; a refresh
#      whose new command the Proof names keeps the test task in review/.
#  13. Every fan-out worker, the breaker's emit prompt included, carries the no-nesting rule.
#  14. A spawned chain worker reports the next id back; the top level launches it.
#  15. (#969) work plan N that starts its own plan runs the test task plan start
#      added in the same run, and queues each id once.
#  16. (#976) The test task runs after a follow-on that joined mid-run lands; a member
#      with no task file holds it, named in the run's wait line and in plan check.
#  16b. (#1004) In a plan run, a fix #102's breaker files on #101 joins the run and lands, so
#      #101's dependents run; a run with no plan leaves it in backlog/.
#  17. (#971) Emit mode hands the test task back to the harness as one command, last; the
#      command holds on unlanded members, files fixes red, and starts no AI session.
#
# Stops, no suite, and plan growth: test-work-plan-close-stop.sh.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-plan-close.sh ==="

echo "Test 11: (#922) every failure at a plan's close goes through one fix pass"
# fp ARGS… -> run sprintbias_fix_pass on the board; prints its output, then rc= and ids=.
fp() { (cd "$B" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/signoff-lib.sh \
  && { sprintbias_fix_pass --plan docs/plans/1-one.md -- "$@"; echo "rc=$?"; echo "ids=${SPRINTBIAS_FIX_IDS[*]}"; echo "research=$SPRINTBIAS_RESEARCH_IDS"; }) 2>&1 </dev/null; }
# fixof ID -> the path of the task with that id.
fixof() { ls "$B"/docs/tasks/*/"$1"-*.md 2>/dev/null | head -1; }
board
mkdir -p "$B/docs/bugs"; cp "$SB_SRC/docs/bugs/.TEMPLATE-bug.md" "$B/docs/bugs/"
for id in 101 102; do mv "$B/docs/tasks/next/$id-thing-$id.md" "$B/docs/tasks/review/"; done
sed -i.b 's/^\*\*Depends on\*\*: none/&\
**Tests**: docs\/tests\/test-a.sh/' "$B/docs/tasks/review/101-thing-101.md"
printf '\n## Completed\n\n### Files changed\nsrc/b.sh\n' >> "$B/docs/tasks/review/102-thing-102.md"
rm -f "$B"/docs/tasks/review/*.b
# guards: a member's failing test at the close was fixed in place by a polish lane with its own caps, never as a task.
out="$(fp "bash docs/tests/test-a.sh" 1 "      FAIL: a broke")"
has "a failing command: rc 0" "$out" "rc=0"
F1="$(sed -n 's/^ids=//p' <<<"$out")"; f1="$(fixof "$F1")"
has "…its fix task points at the member whose Tests runs it" "$(cat "$f1")" "**Fixes**: #101"
has "…found by an agent" "$(cat "$f1")" "**Found by**: agent"
has "…the failing command is its Tests" "$(cat "$f1")" "**Tests**: bash docs/tests/test-a.sh"
has "…on the plan" "$(cat "$f1")" "**Plan**: 1"
has "…its Done when names the command" "$(sed -n '/^## Done when/,/^## Signoff/p' "$f1")" '- [ ] `bash docs/tests/test-a.sh` passes.'
has "…its Problem carries the failure lines" "$(sed -n '/^## Problem/,/^## Done when/p' "$f1")" "FAIL: a broke"
has "…the owner is held on it" "$(cat "$B/docs/tasks/review/101-thing-101.md")" "**Held**: fix #$F1"
has "…the round is one line in the plan's ## Fix pass" "$(sed -n '/^## Fix pass/,$p' "$B/docs/plans/1-one.md")" "- Round 1 · "
has "…naming the command and its fix task" "$(cat "$B/docs/plans/1-one.md")" "\`bash docs/tests/test-a.sh\` → #$F1"
# guards: a suite failure that named a member's file was filed on the whole plan, away from the code's owner.
out="$(fp "bash t/other.sh" 1 "      FAIL: src/b.sh:3 wrong")"
has "a failure naming a member's changed file: fix on that member" "$(cat "$(fixof "$(sed -n 's/^ids=//p' <<<"$out")")")" "**Fixes**: #102"
# guards: a failure no member caused stayed red at the close with no one fixing it.
out="$(fp "bash t/bug.sh" 1 "      FAIL: nothing here")"
F3="$(sed -n 's/^ids=//p' <<<"$out")"; f3="$(fixof "$F3")"
has "no owner: a plan-level fix" "$(cat "$f3")" "**Fixes**: none"
has "…with the command as its Tests" "$(cat "$f3")" "**Tests**: bash t/bug.sh"
bug="$(grep -l "^\*\*Fix task\*\*: #$F3$" "$B"/docs/bugs/[0-9]*.md 2>/dev/null | head -1)"
[ -n "$bug" ] && ok "…and a bug report in docs/bugs/ that names the fix task" || bad "…and a bug report in docs/bugs/ that names the fix task"
has "…its steps to reproduce run the command" "$(cat "$bug")" '1. From the project root, run `bash t/bug.sh`.'
has "…with the failure lines" "$(cat "$bug")" "FAIL: nothing here"
# guards: a failure seen again filed a second task beside the open one.
n0="$(tasks_now)"
out="$(fp "bash docs/tests/test-a.sh" 1 "      FAIL: a broke again")"
eq "an open fix task runs the command: no second task" "$(tasks_now)" "$n0"
has "…a dated note on its Test log" "$(sed -n '/^## Test log/,$p' "$f1")" "\`bash docs/tests/test-a.sh\` exited 1 again:"
has "…the round names the note" "$(cat "$B/docs/plans/1-one.md")" "→ #$F1 (noted)"
# guards: a flaky test was filed as a bug and kept as it was, training everyone to ignore a red run.
out="$(fp "bash docs/tests/test-f.sh" "flaky: 1 of 2 runs failed (last exit 4), then passed" "      FAIL: race")"
has "a flaky command gets a fix task that makes it pass every run or deletes it" \
  "$(cat "$(fixof "$(sed -n 's/^ids=//p' <<<"$out")")")" 'passes on every run, or it is deleted'
out="$(fp "bash docs/tests/test-h.sh" "timed out after 900s" "      waiting")"
has "a command stopped at TEST_TIMEOUT is a failure with a fix task" \
  "$(cat "$(fixof "$(sed -n 's/^ids=//p' <<<"$out")")")" 'finishes within TEST_TIMEOUT and passes'
# guards: a failure no fix clears looped round after round with no end.
for _r in 7 8 9 10; do out="$(fp "bash docs/tests/test-a.sh" 1 "      FAIL: a broke $_r")"; done
has "round 10 still files: rc 0" "$out" "rc=0"
eq "ten rounds recorded" "$(grep -c '^- Round [0-9]* · ' "$B/docs/plans/1-one.md")" 10
n0="$(tasks_now)"
out="$(fp "bash docs/tests/test-a.sh" 1 "      FAIL: a broke at 11")"
has "after round 10: a distinct status" "$out" "rc=3"
R="$(sed -n 's/^research=//p' <<<"$out")"; rf="$(fixof "$R")"
has "…one research task in backlog/" "$rf" "/docs/tasks/backlog/$R-research-"
has "…titled for the command" "$(head -1 "$rf")" "Research: bash docs/tests/test-a.sh still fails after 10 fix rounds"
has "…names the fix tasks tried" "$(cat "$rf")" "#$F1"
has "…carries every round's failure lines" "$(cat "$rf")" "FAIL: a broke again"
has "…and this round's" "$(cat "$rf")" "FAIL: a broke at 11"
has "…names the plan" "$(cat "$rf")" "Plan 1's fix pass ran 10 rounds"
eq "…the only new task" "$(tasks_now)" "$((n0 + 1))"
hasnt "…not a plan member" "$(sed -n '/^## Member tasks/,/^## /p' "$B/docs/plans/1-one.md")" "#$R "
has "…the plan records the stop" "$(cat "$B/docs/plans/1-one.md")" "- After round 10 · "
out="$(fp "bash docs/tests/test-a.sh" 1 "      FAIL: a broke at 12")"
eq "a second stop: the open research task gets a note, no second one" "$(tasks_now)" "$((n0 + 1))"

echo "Test 12: (#918) plan start adds one test task; work runs it with no session, and its failures go to the fix pass"
# tt_board -> plan 1: #101 (A) proves src/a.txt with docs/tests/test-a.sh; #102 (B), built
# on A, proves its own src/b.txt and writes src/a.txt wrong. A fix task's worker puts it back.
tt_board() {
  board
  mkdir -p "$B/docs/tests"
  printf '[ "$(cat src/a.txt 2>/dev/null)" = good ] || { echo "FAIL: src/a.txt is not good"; exit 1; }\n' > "$B/docs/tests/test-a.sh"
  printf '[ -f src/b.txt ] || { echo "FAIL: no src/b.txt"; exit 1; }\n' > "$B/docs/tests/test-b.sh"
  printf 'echo x >> %s/runs-%s\n' "$TMP" "$N" > "$B/docs/tests/suite.sh"
  echo good > "$B/src/a.txt"; echo b > "$B/src/b.txt"
  printf 'TEST_SUITE=bash docs/tests/suite.sh\n' >> "$B/docs/sprintbias.conf"
  sed -i.b 's/^\*\*Depends on\*\*: none/&\
**Tests**: bash docs\/tests\/test-a.sh/' "$B/docs/tasks/next/101-thing-101.md"
  sed -i.b 's/^\*\*Depends on\*\*: none/**Depends on**: 101\
**Tests**: bash docs\/tests\/test-b.sh, bash docs\/tests\/suite.sh/' "$B/docs/tasks/next/102-thing-102.md"
  rm -f "$B"/docs/tasks/next/*.b
  (cd "$B" && git add -A && git -c user.email=t@t -c user.name=t commit -qm tt)
  cat > "$TMP/hook-$N.sh" <<'HOOK'
if [ "$step" = worker ]; then
  case "$id" in 101) echo good > src/a.txt ;; 102) echo bad > src/a.txt; echo b > src/b.txt ;; esac
  case "$(head -1 "$f")" in *"Fix #101"*) echo good > src/a.txt ;; esac
fi
HOOK
  stub_cli "$TMP/stubh-$N" "$TMP/hook-$N.sh"
}
runs() { grep -c . "$TMP/runs-$N" 2>/dev/null || echo 0; }
tt_board
out="$(run plan start 1 --commit-only)"
tt="$(ls "$B"/docs/tasks/next/*-tests-for-plan-1-*.md 2>/dev/null | head -1 || true)"
# guards: a later member broke an earlier member's work and the plan closed unaware.
[ -n "$tt" ] && ok "plan start adds one test task in next/" || bad "plan start adds one test task in next/ (got: $(ls "$B"/docs/tasks/*/))"
TT="$(basename "${tt:-x-}" | cut -d- -f1)"
has "…titled for the plan" "$(head -1 "$tt")" "Tests for plan 1: One"
has "…found by its From plan" "$(cat "$tt")" "**From plan**: 1"
has "…waiting on every other member" "$(cat "$tt")" "**Depends on**: 101, 102"
has "…each member's targeted Tests once, in dependency order, then the suite" "$(cat "$tt")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-b.sh, bash docs/tests/suite.sh"
eq  "…the suite once: a member's whole-suite entry is left out of the member part" "$(grep -o 'docs/tests/suite.sh' "$tt" | wc -l | tr -d ' ')" "2"
eq  "…listed last among the members" "$(sed -n '/^## Member tasks/,$p' "$B/docs/plans/1-one.md" | grep -E '^- #' | tail -1 | cut -d' ' -f2)" "#$TT"
has "plan start names it" "$out" "Test task: docs/tasks/next/$TT-"
# guards: a re-run made a second test task.
out="$(run plan start 1 --commit-only)"; (cd "$B" && bash sprint.sh plan check 1 >/dev/null 2>&1 </dev/null) || true
eq  "a re-run of plan start and plan check: still one test task" "$(ls "$B"/docs/tasks/*/ | grep -c 'tests-for-plan-1-')" "1"
STUB0="$STUB"; STUB="$TMP/stubh-$N"
out="$(run work plan 1 --no-break)"
STUB="$STUB0"
has "work runs it with no AI session" "$out" "#$TT is the plan's test task: the harness runs its tests, no AI session."
hasnt "…no worker session for it" "$(grep "^session" "$STUB_EVENTS")" "session $TT "
fix="$(ls "$B"/docs/tasks/*/*-fix-101-*.md 2>/dev/null | head -1 || true)"
[ -n "$fix" ] && ok "B broke A's check: a fix task is filed against #101" || bad "B broke A's check: a fix task is filed against #101 ($(ls "$B"/docs/tasks/*/))"
FX="$(basename "${fix:-x-}" | cut -d- -f1)"
has "…its Tests is the failing command" "$(cat "$fix")" "**Tests**: bash docs/tests/test-a.sh"
has "…the same run lands it" "$fix" "/docs/tasks/review/"
has "…and the test task waited on it" "$(cat "$B"/docs/tasks/review/$TT-*.md)" "**Depends on**: 101, 102, $FX"
has "the suite waited while a member test failed" "$(sed -n '/^## Test log/,/^## /p' "$B"/docs/tasks/review/$TT-*.md)" "1 command(s) failed: \`bash docs/tests/test-a.sh\` → #$FX"
eq  "…once, in the green rerun" "$(runs)" "1"
tf="$(ls "$B"/docs/tasks/review/$TT-*.md 2>/dev/null || true)"
[ -n "$tf" ] && ok "the rerun passes: the test task lands in review/" || bad "the rerun passes: the test task lands in review/"
has "…its Proof names every command, the suite included, with nothing left to the platform suite" \
  "$(grep '^\*\*Proof\*\*' "$tf")" "· bash docs/tests/test-a.sh; bash docs/tests/test-b.sh; bash docs/tests/suite.sh · pass"
hasnt "…no left-to-the-platform-suite part" "$(cat "$tf")" "left to the platform suite"
# guards (#911): a second close path (polish lanes, a second suite run) ran after the test task landed.
hasnt "the run ends once the test task lands: no polish stage" "$out" "olish"
has "the sign-off names the test task's result and the fix tasks it filed" "$out" "plan 1: test task #$TT passed after fix tasks #$FX"
has "…and the plan is ready to sign off" "$out" "plan 1: test task #$TT passed → ./sprint.sh ship plan:1"
# guards (#996): the Done line counted the test task's red first pass as a skipped task.
has "(#996) the Done line counts the test task once, as completed, and skips none" "$out" "▸ Done: 4 completed, 0 failed, 0 incomplete, 0 skipped"
# guards: the rerun paid for every command again before the one that failed.
(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh; sprintbias_plan_test_fresh "$1"' _ "${tf#$B/}") \
  && ok "…stamped green on the files as they are" || bad "…stamped green on the files as they are"
# guards: a plan closed on tests that passed on older code.
echo "changed" > "$B/src/a2.txt"
(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh; sprintbias_plan_test_fresh "$1"' _ "${tf#$B/}") \
  && bad "a changed file makes the pass stale" || ok "a changed file makes the pass stale"
out="$(run ship plan:1 --dry-run)"
has "ship plan:N runs a stale test task first" "$out" "Test task #$TT has not passed on these files: ship runs it first."
rm -f "$B/src/a2.txt"
out="$(run ship plan:1 --dry-run)"
has "…and reads a fresh one" "$out" "✓ Test task #$TT passed on these files"
# guards (#911): ship plan:N ran a polish pass and read its own stamp beside the test task.
hasnt "…and runs no polish pass" "$out" "olish"
has "…then goes straight to the sign-off" "$out" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:1"
# guards: the rerun paid for every command again before the one that failed.
echo "bash docs/tests/test-b.sh" > "$B/docs/tmp/plan-test-$TT.failed"
_o="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh; sprintbias_plan_test_run "$1"' _ "${tf#$B/}" 2>&1 </dev/null)"
eq  "a rerun starts with the command that failed last round" "$(grep -m1 '^  ▸ ' <<<"$_o")" "  ▸ bash docs/tests/test-b.sh"
eq  "…then the others, each once, and the suite last" "$(grep '^  ▸ ' <<<"$_o" | tr '\n' '|')" "  ▸ bash docs/tests/test-b.sh|  ▸ bash docs/tests/test-a.sh|  ▸ full suite: bash docs/tests/suite.sh|"
# guards: a test that passed only on its rerun stayed in the plan, hiding real failures.
printf '[ -f docs/tmp/b-once ] || { : > docs/tmp/b-once; echo "FAIL: b raced"; exit 1; }\n' > "$B/docs/tests/test-b.sh"
_tf="$(ls "$B"/docs/tasks/*/$TT-*.md | head -1)"
_rc=0; _o="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh; sprintbias_plan_test_run "$1"' _ "${_tf#$B/}" 2>&1 </dev/null)" || _rc=$?
has "a command that passes only on its rerun alone is flaky" "$_o" "⚠ flaky: failed, then passed its rerun alone"
eq  "…and counts as a failure: the suite does not run" "$(grep -c 'full suite:' <<<"$_o" || true)" "0"
has "…its fix task makes it pass every run" "$(cat "$(ls "$B"/docs/tasks/*/*-test-b-sh-is-flaky*.md 2>/dev/null | head -1)" 2>/dev/null)" "passes on every run, or it is deleted"
eq  "…the test task goes back to next/" "$(ls "$B"/docs/tasks/next/ | grep -c "^$TT-" || true)" "1"
# guards: a plan with nothing to test gained an empty task that never closes.
board
sed -i.b '/^TEST_SUITE=/d' "$B/docs/sprintbias.conf"; rm -f "$B/docs/sprintbias.conf.b"
run plan start 1 --commit-only >/dev/null
eq  "no targeted tests and no suite: no test task" "$(ls "$B"/docs/tasks/*/ | grep -c 'tests-for-plan-' || true)" "0"

echo "Test 12b: (#996) the test task's Tests follow its fixes; a refresh its Proof already covers keeps it in review/"
# A suite failure names test-c.sh, which no member runs: the fix pass files a plan-level fix
# whose command is new to the test task.
tt_board
printf '[ ! -f src/c-bad ] || { echo "FAIL: src/c-bad"; exit 1; }\n' > "$B/docs/tests/test-c.sh"
printf '[ ! -f src/c-bad ] || { echo "script FAIL (test-c.sh) exit=1"; exit 1; }\n' > "$B/docs/tests/suite.sh"
: > "$B/src/c-bad"
run plan start 1 --commit-only >/dev/null
tt="$(ls "$B"/docs/tasks/next/*-tests-for-plan-1-*.md | head -1)"; tt="${tt#$B/}"; TT="$(basename "$tt" | cut -d- -f1)"
# ptr FN FILE -> run signoff-lib's FN on FILE in the board.
ptr() { (cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh; "$1" "$2"' _ "$@" 2>&1 </dev/null) || true; }
ptr sprintbias_plan_test_run "$tt" >/dev/null
fix="$(ls "$B"/docs/tasks/*/*-fix-plan-1-*test-c-sh*.md 2>/dev/null | head -1 || true)"
FX="$(basename "${fix:-x-}" | cut -d- -f1)"
[ -n "$fix" ] && ok "the suite's failure is filed as a plan fix" || bad "the suite's failure is filed as a plan fix ($(ls "$B"/docs/tasks/*/))"
# guards: the red pass added the fix to Depends on but left Tests without its command.
has "the red pass writes the fix's command into Tests, with Depends on" "$(cat "$B/$tt")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-c.sh, bash docs/tests/test-b.sh, bash docs/tests/suite.sh"
has "…and the fix joins Depends on" "$(cat "$B/$tt")" "**Depends on**: 101, 102, $FX"
rm -f "$B/src/c-bad"
ptr sprintbias_plan_test_run "$tt" >/dev/null
mv "$B/$tt" "$B/docs/tasks/review/"; tt="docs/tasks/review/${tt##*/}"
has "the green pass's Proof names the fix's command" "$(grep '^\*\*Proof\*\*' "$B/$tt")" "bash docs/tests/test-c.sh"
# The incident: Tests lacks a command the green run already ran.
sed -i.b 's|^\*\*Tests\*\*: .*|**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-b.sh, bash docs/tests/suite.sh|' "$B/$tt"; rm -f "$B/$tt.b"
_tt="$(ptr sprintbias_plan_ensure_test_task docs/plans/1-one.md)"
# guards (#996): plan check sent a green test task back to next/ for a command its Proof names.
eq  "a refresh that adds a command the Proof names keeps the test task in review/" "$_tt" "$tt"
has "…with its Proof line" "$(cat "$B/$tt")" "**Proof**: "
has "…and only the field rewritten" "$(cat "$B/$tt")" "**Tests**: bash docs/tests/test-a.sh, bash docs/tests/test-c.sh, bash docs/tests/test-b.sh, bash docs/tests/suite.sh"
printf 'true\n' > "$B/docs/tests/test-d.sh"
sed -i.b 's|^\*\*Tests\*\*: bash docs/tests/test-a.sh$|&, bash docs/tests/test-d.sh|' "$B"/docs/tasks/next/101-thing-101.md; rm -f "$B"/docs/tasks/next/*.b
_tt="$(ptr sprintbias_plan_ensure_test_task docs/plans/1-one.md)"
# guards: a new command the green run never ran left the test task in review/ unproven.
eq  "a refresh that adds a command the Proof does not name moves it to next/" "$_tt" "docs/tasks/next/${tt##*/}"
hasnt "…with its Proof cleared" "$(cat "$B/$_tt")" "**Proof**: "

echo "Test 13: every fan-out worker carries the no-nesting rule (moved from test-polish-lanes.sh)"
# guards (task 800): the breaker in emit mode (now ship <id>) launched one subagent per task
# with no no-nesting line (Grok nesting depth is one), and the chat chain and
# the dependency handoff spawned through sprintbias_subagent_spawn_phrase without it.
K="$TMP/k"
mkdir -p "$K/docs/tasks"/{backlog,next,doing,review,done,blocked} "$K/docs/plans" "$K/docs/tmp"
cp -R "$SB_SRC/docs/sprintbias" "$K/docs/"; cp "$SB_SRC/sprint.sh" "$K/"; rm -f "$K/docs/sprintbias.local.conf"
mkdir -p "$K/docs/tests"; printf 'exit 0\n' > "$K/docs/tests/test-41.sh"
printf '# Task 41: Thing 41\n\n**Plan**: none\n**Tests**: bash docs/tests/test-41.sh\n\n## Done when (automated)\n\n- [ ] `true`\n\n**Proof**: 2026-12-07 · true · pass\n' > "$K/docs/tasks/review/41-thing-41.md"
(cd "$K" && git init -q)
brk() { (cd "$K" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$1" bash docs/sprintbias/scripts/ship.sh 41 </dev/null 2>&1) || true; }
nn() { (cd "$K" && SPRINTBIAS_PROVIDER="$1" bash -c '. docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_subagent_no_nest'); }
for t in claude-code grok-build; do
  out="$(brk "$t")"
  has "$t: the breaker fans out" "$out" "OWN fresh subagent"
  has "$t: the breaker worker carries the no-nesting rule" "$out" "$(nn "$t")"
done
out="$(brk generic)"
has   "one at a time: the breaker works the tasks itself" "$out" "one at a time"
hasnt "one at a time: no no-nesting line (nothing is spawned)" "$out" "You are a worker, not an orchestrator"
# The guard (task 808): each spawn site — a spawn helper call or a prose spawn
# phrase — has sprintbias_subagent_no_nest in the same prompt string (the
# outermost double-quoted string around it), so a second site in a file that
# already carries one no-nesting call fails on its own.
sites() { python3 - "$@" <<'PY'
import re, sys
SITE = re.compile(r'sprintbias_subagent_own_fresh|sprintbias_subagent_spawn_phrase|sprintbias_subagent_parallel_dispatch|subagent \(Agent tool\)|with subagents|FRESH subagent')
DEF = re.compile(r'^\s*sprintbias_subagent_\w+\(\)')
NEST = 'sprintbias_subagent_no_nest'

def strings(src):
    """Spans of outermost double-quoted strings; comments and heredocs dropped."""
    out, i, n = [], 0, len(src)
    stack = ['cmd']          # contexts: cmd, dq, sub (a $( inside dq)
    start = None; depth = []
    hd = []                  # pending heredoc delimiters
    blank = list(src)
    while i < n:
        c = src[i]; ctx = stack[-1]
        if ctx in ('cmd', 'sub'):
            if c == '\n' and hd and ctx == 'cmd':
                j = i + 1
                for d in hd:
                    while j < n:
                        e = src.find('\n', j); e = n if e < 0 else e
                        line = src[j:e]; 
                        for k in range(j, e): blank[k] = ' '
                        j = e + 1
                        if line.strip() == d: break
                hd = []; i = j; continue
            if c == '\\': i += 2; continue
            if c == '#' and (i == 0 or src[i-1] in ' \t\n;('):
                e = src.find('\n', i); e = n if e < 0 else e
                for k in range(i, e): blank[k] = ' '
                i = e; continue
            if c == "'":
                e = src.find("'", i + 1); i = (n if e < 0 else e) + 1; continue
            if src.startswith('<<', i) and ctx == 'cmd':
                m = re.match(r"<<-?\s*(['\"]?)(\w+)\1", src[i:])
                if m: hd.append(m.group(2)); i += m.end(); continue
            if c == '"':
                stack.append('dq')
                if len(stack) == 2: start = i
                i += 1; continue
            if ctx == 'sub':
                if src.startswith('$(', i): depth[-1] += 1; i += 2; continue
                if c == '(': depth[-1] += 1
                elif c == ')':
                    depth[-1] -= 1
                    if depth[-1] == 0: depth.pop(); stack.pop()
            i += 1; continue
        # dq
        if c == '\\': i += 2; continue
        if src.startswith('$(', i): stack.append('sub'); depth.append(1); i += 2; continue
        if c == '"':
            stack.pop()
            if len(stack) == 1: out.append((start, i + 1))
        i += 1
    return out, ''.join(blank)

for path in sys.argv[1:]:
    src = open(path).read()
    spans, clean = strings(src)
    for ln_no, line in enumerate(clean.split('\n'), 1):
        if DEF.match(line): continue
    off = 0
    lines = clean.split('\n')
    pos = 0
    for ln_no, line in enumerate(lines, 1):
        if not DEF.match(line):
            for m in SITE.finditer(line):
                at = pos + m.start()
                span = next(((a, b) for a, b in spans if a <= at < b), None)
                text = clean[span[0]:span[1]] if span else line
                print('%s:%d:%s:%d' % (path, ln_no, m.group(0), NEST in text))
        pos += len(line) + 1
PY
}
while IFS= read -r site; do
  case "$site" in
    *:1) ok "spawn site ${site%:*} carries the no-nesting rule" ;;
    *)   bad "spawn site ${site%:*} has no sprintbias_subagent_no_nest in its prompt string" ;;
  esac
done < <(cd "$ROOT" && sites src/docs/sprintbias/lib.sh src/docs/sprintbias/scripts/*.sh)
n="$(cd "$ROOT" && sites src/docs/sprintbias/lib.sh src/docs/sprintbias/scripts/*.sh | wc -l | tr -d ' ')"
[ "$n" -ge 8 ] && ok "the guard finds every spawn site ($n)" || bad "the guard found only $n spawn sites"
# A planted second site without the rule, in a file that already has one, fails.
cp "$SB_SRC/docs/sprintbias/scripts/chat.sh" "$TMP/planted.sh"
printf '%s\n' '_X="$(sprintbias_subagent_spawn_phrase "<x>" chain) and build it."' \
  '_Y="Split the work with subagents."' >> "$TMP/planted.sh"
out="$(sites "$TMP/planted.sh")"
has "planted spawn helper without the rule is caught" "$out" "sprintbias_subagent_spawn_phrase:0"
has "planted prose spawn without the rule is caught" "$out" "with subagents:0"
for f in docs/sprintbias/scripts/chat.sh docs/sprintbias/scripts/chat-folder.sh; do
  line="$(grep -E 'sprintbias_subagent_spawn_phrase "' "$ROOT/$f" | grep -v '^#' || true)"
  has "chain handoff in $f: the subagent carries the no-nesting rule" "$line" '$(sprintbias_subagent_no_nest)'
  has "chain handoff in $f: the subagent runs chat as a worker" "$line" "SPRINTBIAS_WORKER=1 ./sprint.sh chat <"
  has "chain handoff in $f: the subagent reports the next id" "$line" "the next id it names"
  has "chain handoff in $f: the parent launches each next link" "$line" "Launch each reported id the same way"
done

echo ""
echo "Test 14: a spawned chain worker reports the next id back; the top level launches it (moved from test-polish-lanes.sh)"
# guards (task 808): the chat prompt a chain worker runs ended with "Launch a NEW
# subagent", and fast mode told every worker "Start a subagent" — a spawn that
# fails under Grok (nesting depth one).
printf '# Task 50: Fifty\n\n**Plan**: none\n**Depends on**: 51\n\n## Problem\n\nx\n\n## Done when (automated)\n\n- [ ] `true`\n' > "$K/docs/tasks/backlog/50-fifty.md"
printf '# Task 51: Fiftyone\n\n**Plan**: none\n**Dependents**: 50\n\n## Problem\n\nx\n' > "$K/docs/tasks/backlog/51-fiftyone.md"
chatp() { (cd "$K" && env SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$1" SPRINTBIAS_FAST="$2" ${3:+SPRINTBIAS_WORKER=1} \
  bash docs/sprintbias/scripts/chat.sh 50 </dev/null 2>&1) || true; }
for t in claude-code grok-build; do
  for fast in on off; do
    out="$(chatp "$t" "$fast" worker)"
    has   "$t fast $fast worker: FINISH step 4 reports back" "$out" "4. Stop here and report the next id back to the session that spawned you"
    hasnt "$t fast $fast worker: no launch line" "$out" "Launch a NEW subagent"
    hasnt "$t fast $fast worker: no relaunch line" "$out" "Launch each reported id"
    hasnt "$t fast $fast worker: no fast spawn line" "$out" "Start a subagent"
    out="$(chatp "$t" "$fast")"
    has   "$t fast $fast top level: launches the chain" "$out" "Launch each reported id the same way"
    hasnt "$t fast $fast top level: no report-back line" "$out" "back to the session that spawned you"
  done
  out="$(chatp "$t" on worker)"
  has "$t worker: fast reach builds the piece itself" "$out" "Build a missing piece yourself"
  out="$(chatp "$t" on)"
  has "$t top level: fast reach may start a subagent" "$out" "Start a subagent"
done
printf '# Task 52: Fiftytwo\n\n**Plan**: none\n**Depends on**: none\n**Tests**: true\n\n## Problem\n\nx\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' > "$K/docs/tasks/next/52-fiftytwo.md"
for t in claude-code grok-build; do
  out="$( (cd "$K" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$t" SPRINTBIAS_FAST=on bash docs/sprintbias/scripts/work.sh 52 </dev/null 2>&1) || true)"
  has   "$t work emit: the worker gets the fast reach" "$out" "Fast mode adds reach"
  has   "$t work emit: the worker builds a missing piece itself" "$out" "Build a missing piece yourself"
  hasnt "$t work emit: no fast spawn line" "$out" "Start a subagent"
done

echo "Test 15: (#969) work plan N that starts its plan runs its test task in the same run"
# p2_board -> plan 2 (READY) with #301 and #302 in backlog/ and a suite that passes.
p2_board() {
  board
  echo 'echo ok' > "$B/src/bug.sh"
  mk 302 backlog 2
  printf -- '- #302 — d\n' >> "$B/docs/plans/2-two.md"
  (cd "$B" && git add -A && git -c user.email=t@t -c user.name=t commit -qm p2)
}
# started ID -> how many times this board's run journals started task ID.
started() { cat "$B"/docs/tmp/run-*.jsonl 2>/dev/null | grep '"event":"task_started"' | grep -c "\"task\":\"$1-" || true; }
p2_board
out="$(run work plan 2 --no-break)"
tt="$(ls "$B"/docs/tasks/*/*-tests-for-plan-2-*.md 2>/dev/null | head -1 || true)"
TT="$(basename "${tt:-x-}" | cut -d- -f1)"
# guards: the run read plan 2's members before plan start added the test task, so it ended with the test task in next/.
has "the run starts the plan itself" "$out" "Plan 2 has members in backlog/ — starting it first."
[ -n "$tt" ] && ok "…plan start adds the test task" || bad "…plan start adds the test task ($(ls "$B"/docs/tasks/*/))"
eq  "both members land in review/ in one run" "$(ls "$B"/docs/tasks/review/ | grep -cE '^30[12]-' || true)" "2"
has "…and so does the test task" "$tt" "/docs/tasks/review/"
has "…run by the harness, with no session" "$out" "#$TT is the plan's test task: the harness runs its tests, no AI session."
hasnt "…in no second run" "$out" "./sprint.sh work plan 2   # carry on"
eq  "…each member started once" "$(started 301)$(started 302)" "11"
# guards: a re-read list queued the test task twice, or a test task made before start came in again.
eq  "…the test task started once" "$(started "$TT")" "1"
p2_board
run plan start 2 --commit-only >/dev/null
tt="$(ls "$B"/docs/tasks/next/*-tests-for-plan-2-*.md 2>/dev/null | head -1 || true)"; TT="$(basename "${tt:-x-}" | cut -d- -f1)"
mv "$B/docs/tasks/next/302-thing-302.md" "$B/docs/tasks/backlog/"
out="$(run work plan 2 --no-break)"
has "a test task made before this start: plan start runs again" "$out" "Plan 2 has members in backlog/ — starting it first."
eq  "…still one test task" "$(ls "$B"/docs/tasks/*/ | grep -c 'tests-for-plan-2-')" "1"
eq  "…started once" "$(started "$TT")" "1"
has "…and it lands in the same run" "$(ls "$B"/docs/tasks/review/)" "$TT-"

echo "Test 16: (#976) the test task runs after every member, a mid-run joiner included; a missing one holds it"
# ok_board -> plan 1 (#101, #102 in next/) with a suite that passes, started: its test task in next/.
ok_board() {
  board
  echo 'echo ok' > "$B/src/bug.sh"
  (cd "$B" && git add -A && git -c user.email=t@t -c user.name=t commit -qm ok)
  run plan start 1 --commit-only >/dev/null
  tt="$(ls "$B"/docs/tasks/next/*-tests-for-plan-1-*.md 2>/dev/null | head -1 || true)"; TT="$(basename "${tt:-x-}" | cut -d- -f1)"
}
# first_start ID -> the journal line where task ID first started (0 = never).
first_start() { cat "$B"/docs/tmp/run-*.jsonl 2>/dev/null | grep -n '"event":"task_started"' | grep "\"task\":\"$1-" | head -1 | cut -d: -f1 || true; }
ok_board
# #101's worker files #450, a follow-on on plan 1 that builds on it.
cat > "$TMP/hook-$N.sh" <<'HOOK'
if [ "$step" = worker ] && [ "$id" = 101 ]; then
  printf '# Task 450: Follow on\n\n**Plan**: 1\n**Parent**: 101\n**Depends on**: 101\n\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' > docs/tasks/next/450-follow-on.md
fi
HOOK
stub_cli "$TMP/stubf-$N" "$TMP/hook-$N.sh"
STUB0="$STUB"; STUB="$TMP/stubf-$N"
out="$(run work plan 1 --no-break)"
STUB="$STUB0"
# guards: a follow-on joined while the test task waited, and the plan's tests passed with it unbuilt.
has "a follow-on joins the run" "$out" "#101 continued as #450 (joins this run"
has "…and the plan's member list" "$(cat "$B/docs/plans/1-one.md")" "- #450"
has "…it lands in review/" "$(ls "$B"/docs/tasks/review/)" "450-follow-on.md"
f450="$(first_start 450)"; ftt="$(first_start "$TT")"
[ -n "$f450" ] && [ -n "$ftt" ] && [ "$f450" -lt "$ftt" ] && ok "…and starts before the test task's pass" \
  || bad "…and starts before the test task's pass (450 at ${f450:-never}, #$TT at ${ftt:-never})"
has "…which lands in the same run" "$(ls "$B"/docs/tasks/review/)" "$TT-"
ok_board
printf -- '- #499 — gone\n' >> "$B/docs/plans/1-one.md"
out="$( (cd "$B" && bash sprint.sh plan check 1 </dev/null 2>&1) || true)"
# guards: plan check showed the test task ready while members it waits on were unbuilt or gone.
has "plan check names the unlanded members the test task waits on, a missing one as missing" \
  "$out" "waits on #101 (next/), #102 (next/), #499 (missing/)"
out="$(run work plan 1 --no-break)"
# guards: a member with no task file was read as archived and the plan's tests ran over the gap.
has "a missing member holds the test task, named in the wait line" "$out" "⏸ #$TT waits: the plan's tests run once every member lands — #499 (missing/)"
eq  "…the others land" "$(ls "$B"/docs/tasks/review/ | grep -cE '^10[12]-' || true)" "2"
has "…the test task stays in next/" "$(ls "$B"/docs/tasks/next/)" "$TT-"
eq  "…and never starts" "$(first_start "$TT")" ""
# guards: the run's close called the held test task runnable ("launch cap reached. Run again").
has "…the run's close lists it on hold, naming the missing member" "$out" "$TT-tests-for-plan-1-one.md  (needs: #499 (missing/))"
hasnt "…not as a launch-cap leftover" "$out" "launch cap reached"

echo "Test 16b: (#1004) a fix a landing step files on another member joins the plan run"
# fx_board -> plan 1: #101 (proved by test-a.sh), #102 on 101, #103 on 101 and 102. #102's
# breaker reports test-a.sh failing: the fix pass files a fix on #101 and holds it.
fx_board() {
  board
  echo 'echo ok' > "$B/src/bug.sh"; mkdir -p "$B/docs/tests"; printf 'true\n' > "$B/docs/tests/test-a.sh"
  mk 103 next 1; printf -- '- #103 — c\n' >> "$B/docs/plans/1-one.md"
  sed -i.b 's/^\*\*Depends on\*\*: none/&\
**Tests**: bash docs\/tests\/test-a.sh/' "$B/docs/tasks/next/101-thing-101.md"
  sed -i.b 's/^\*\*Depends on\*\*: none/**Depends on**: 101/' "$B/docs/tasks/next/102-thing-102.md"
  sed -i.b 's/^\*\*Depends on\*\*: none/**Depends on**: 101, 102/' "$B/docs/tasks/next/103-thing-103.md"
  rm -f "$B"/docs/tasks/next/*.b
  (cd "$B" && git add -A && git -c user.email=t@t -c user.name=t commit -qm fx)
  cat > "$TMP/hook-$N.sh" <<'HOOK'
if [ "$step" = breaker ] && [ "$id" = 102 ]; then
  printf '\n### Outside failures\n- `bash docs/tests/test-a.sh` — expected: exit 0; actual: exit 1\n' >> "$f"
fi
HOOK
  stub_cli "$TMP/stubx-$N" "$TMP/hook-$N.sh"
}
fx_board
STUB0="$STUB"; STUB="$TMP/stubx-$N"
out="$(run work plan 1)"
fix="$(ls "$B"/docs/tasks/*/*-fix-101-*.md 2>/dev/null | head -1 || true)"; FX="$(basename "${fix:-x-}" | cut -d- -f1)"
[ -n "$fix" ] && ok "#102's breaker files a fix on #101" || bad "#102's breaker files a fix on #101 ($(ls "$B"/docs/tasks/*/))"
# guards (#1004): the breaker's fix stayed in backlog/ and #101's dependents waited on it all run.
has "…the fix joins the live run" "$out" "↳ fix #$FX on #101 joins this run"
has "…and lands in review/" "$fix" "/docs/tasks/review/"
has "#101's dependent runs once the fix lands" "$(ls "$B"/docs/tasks/review/)" "103-thing-103.md"
fx_board
out="$(run work)"
STUB="$STUB0"
fix="$(ls "$B"/docs/tasks/*/*-fix-101-*.md 2>/dev/null | head -1 || true)"
# guards: a run with no plan pulled fix tasks out of backlog/ unasked.
has "a run with no plan leaves the fix in backlog/" "$fix" "/docs/tasks/backlog/"
hasnt "…and says nothing joined" "$out" "joins this run (#101"

echo "Test 17: (#971) emit mode hands the plan's test task back to the harness as one command"
# A CLI that records each call: the test task's command must start no AI session.
printf '#!/bin/sh\necho call >> "%s/calls"\nexit 1\n' "$TMP" > "$TMP/rec-cli"; chmod +x "$TMP/rec-cli"
calls() { grep -c . "$TMP/calls" 2>/dev/null || echo 0; }
emit() { (cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_CLI="$TMP/rec-cli" \
  SPRINTBIAS_PROGRESS_SECS=0 bash sprint.sh "$@" </dev/null 2>&1) || true; }
ttcmd() { (cd "$B" && SPRINTBIAS_MODE=exec _SPRINTBIAS_PLAN_TESTS=1 SPRINTBIAS_CLI="$TMP/rec-cli" \
  SPRINTBIAS_PROGRESS_SECS=0 bash sprint.sh work "$1" </dev/null 2>&1) || true; }
ok_board; rm -f "$TMP/calls"
CMD="SPRINTBIAS_MODE=exec _SPRINTBIAS_PLAN_TESTS=1 ./sprint.sh work $TT"
out="$(emit work plan 1)"
# guards: emit handed the test task to a worker subagent with the build prompt and a breaker.
has   "members to build: the emit prompt names the test task's one command" "$out" "$CMD"
eq    "…the workers count only the members" "$(grep -c 'task(s) to execute' <<<"$out" | tr -d ' ')$(grep -o '[0-9]* task(s) to execute' <<<"$out")" "12 task(s) to execute"
hasnt "…the test task is not in the worker list" "$out" "- docs/tasks/next/$TT-"
has   "…the members are" "$out" "- docs/tasks/next/102-thing-102.md"
_ln() { grep -n -F -- "$2" <<<"$1" | head -1 | cut -d: -f1; }
[ "$(_ln "$out" "$CMD")" -gt "$(_ln "$out" "- docs/tasks/next/102-thing-102.md")" ] \
  && ok "…listed last, after the members" || bad "…listed last, after the members"
has   "…run by the harness, with no subagent and no breaker" "$out" "the harness runs it, with no subagent and no breaker"
out="$(ttcmd "$TT")"
# guards: the command built the unlanded members with CLI sessions (work N's chain) or ran the tests over them.
has   "run early, the command holds the test task and names the member" "$out" "$TT-tests-for-plan-1-one.md  (needs: 101 (next/"
has   "…it stays in next/" "$(ls "$B"/docs/tasks/next/)" "$TT-"
has   "…and the members stay unbuilt" "$(ls "$B"/docs/tasks/next/)" "101-thing-101.md"
eq    "…with no AI CLI call" "$(calls)" "0"
(cd "$B" && mv docs/tasks/next/101-thing-101.md docs/tasks/next/102-thing-102.md docs/tasks/done/)
echo 'echo BUG' > "$B/src/bug.sh"
out="$(emit work plan 1)"
# guards: an emit run with only the test task left still spawned a worker and a breaker for it.
has   "only the test task queued: emit prints its one command" "$out" "$CMD"
hasnt "…and no worker prompt" "$out" "task(s) to execute"
hasnt "…and no breaker prompt" "$out" "Breaker"
out="$(ttcmd "$TT")"
FX="$(sed -n "s/.*test task #$TT failed .*fix tasks: #\([0-9]*\).*/\1/p" <<<"$out" | head -1)"
fix="$(ls "$B"/docs/tasks/*/"${FX:-x}"-*.md 2>/dev/null | head -1 || true)"
# guards: the red path built its fixes with nested CLI sessions inside the agent's own.
[ -n "$fix" ] && ok "red: the fix pass files a fix task" || bad "red: the fix pass files a fix task ($(ls "$B"/docs/tasks/*/))"
hasnt "…and the command builds none of them" "$out" "launch cap reached"
has   "…the test task stays in next/" "$(ls "$B"/docs/tasks/next/)" "$TT-"
eq    "…with no AI CLI call" "$(calls)" "0"
has   "…and the command names the plan run that builds the fixes" "$out" "./sprint.sh work plan 1"
out="$(emit work plan 1)"
has   "the next emit run hands the fix to a worker" "$out" "- docs/tasks/next/$FX-"
[ "$(_ln "$out" "$CMD")" -gt "$(_ln "$out" "- docs/tasks/next/$FX-")" ] \
  && ok "…and lists the test task's command after it" || bad "…and lists the test task's command after it"
(cd "$B" && mv docs/tasks/*/$FX-*.md docs/tasks/done/)
echo 'echo ok' > "$B/src/bug.sh"
out="$(ttcmd "$TT")"
has   "green: the command lands the test task in review/" "$(ls "$B"/docs/tasks/review/)" "$TT-"
eq    "…with no AI CLI call" "$(calls)" "0"
out="$(ttcmd 201)"
has   "the command runs only a plan's test task" "$out" "#201 is not a plan's test task"
# guards (breaker): pasted into interactive zsh (no comments), a trailing "# plan 1's …" note hung at quote> or
# reached sprint.sh work as arguments; the command line ends at the id.
ok_board; out="$(emit work plan 1)"
eq    "the emitted command line ends at the test task's id" "$(grep -F -- "$CMD" <<<"$out" | sed 's/^ *//' | sort -u)" "$CMD"
# guards (breaker): the command took over a test task another live work run held in doing/, running its tests twice.
(cd "$B" && mv docs/tasks/next/101-thing-101.md docs/tasks/next/102-thing-102.md docs/tasks/done/ && mv docs/tasks/next/$TT-*.md docs/tasks/doing/)
bash -c 'exec -a work.sh sleep 30' & LIVE=$!
wait_for 5 sh -c "ps -p $LIVE -o command= | grep -q work.sh" || true
printf '{"ts":"2026-12-15T00:00:00Z","event":"run","pid":"%s"}\n{"ts":"2026-12-15T00:00:01Z","event":"task_started","task":"%s"}\n' \
  "$LIVE" "$(basename "$B"/docs/tasks/doing/$TT-*.md)" > "$B/docs/tmp/run-work-live.jsonl"
out="$(ttcmd "$TT")"; kill "$LIVE" 2>/dev/null || true; wait "$LIVE" 2>/dev/null || true
has   "a test task another live run holds: the command leaves it to that run" "$out" "#$TT is in flight"
hasnt "…and runs no tests" "$out" "full suite:"
# guards (breaker): a test task moved back to backlog/ read "the plan's tests already passed".
(cd "$B" && mv docs/tasks/doing/$TT-*.md docs/tasks/backlog/)
out="$(ttcmd "$TT")"
has   "in backlog/: the command says the tests have not run and names the plan run" "$out" "have not run. Bring it in: ./sprint.sh work plan 1"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
