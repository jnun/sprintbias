#!/usr/bin/env bash
# Test: the Test runs landing step (#891). Each task's landing prints one
# **Test runs** line counting the worker session's test commands from its log
# (Claude tool_use events named Bash): targeted runs (a test script, one run
# with a filter, ./sprint.sh proof) and whole-codebase runs (the map's
# **Test:** command, run-all.sh, the **Test one:** script with no filter).
#
#   1. One run lands five tasks: a task in no plan with both kinds sees both
#      counts, plain; a plan member with a whole run gets a finding and still
#      lands; a plan member with 20 targeted runs gets none; a session with no
#      test calls prints none; a plain-text log reads skipped and still lands.
#      Reading or searching a test script counts nothing; `a && b` counts each.
#   2. Each counted task writes one test_runs event to the run journal with
#      its counts and one field per script.
#   3. A missing log reads skipped, never an error.
#   4. A script word with an unexpanded $ (a for loop, ${…}, $(…), `…`, direct,
#      bash, bash -c, pytest) counts as one (script loop) key, in neither total;
#      a $ only in the folder of a whole-codebase script still reads whole.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-landing.sh. Discovered by run-all.sh.

set -euo pipefail
for v in $(env | sed -n 's/^\(SPRINTBIAS_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-test-runs.sh ==="

echo "Test 1: one Test runs line per task, a finding only for a whole run in a plan"
setup
mktests
mkdir -p "$SANDBOX/docs/plans"
printf '# Plan 5: Speed\n\n## Goal\n\nFast.\n' > "$SANDBOX/docs/plans/5-speed.md"
printf '# Project map\n\n## Commands\n**Test:** `bash docs/tests/suite.sh`\n**Test one:** `bash docs/tests/one.sh --only <case>`\n' \
    > "$SANDBOX/docs/project.md"
for id in 200 300 400 500 600; do task next "$id"; done
for id in 300 400; do
    f="$SANDBOX/docs/tasks/next/$id-item.md"
    { head -n 1 "$f"; printf '\n**Plan**: 5\n'; tail -n +2 "$f"; } > "$f.new" && mv "$f.new" "$f"
done
# 200 (no plan): 5 targeted, 3 whole; reading a script counts nothing.
STUB_CMDS_200="$(printf '%s\n' \
    'cd /x && bash docs/tests/t-pass.sh 2>&1 | tail -5' \
    'bash docs/tests/t-pass.sh && bash docs/tests/t-fail.sh' \
    'cat docs/tests/t-pass.sh; grep -n boom docs/tests/t-fail.sh; sed -n 1,3p docs/tests/t-pass.sh' \
    'bash docs/tests/suite.sh' 'bash docs/tests/suite.sh --only A' \
    'bash docs/tests/one.sh' './sprint.sh proof 200' 'bash docs/tests/run-all.sh')"
STUB_CMDS_300='bash docs/tests/run-all.sh'
STUB_CMDS_400="$(for i in $(seq 1 20); do echo "bash docs/tests/t-pass.sh"; done)"
STUB_CMDS_500="$(printf '%s\n' 'ls docs' 'git status')"
STUB_CMDS_600=plain
export STUB_CMDS_200 STUB_CMDS_300 STUB_CMDS_400 STUB_CMDS_500 STUB_CMDS_600
out="$(run_work)"
unset STUB_CMDS_200 STUB_CMDS_300 STUB_CMDS_400 STUB_CMDS_500 STUB_CMDS_600
# - fail: a person watching a run cannot see how often a task ran the tests.
has   "no plan, both kinds: both counts, plain" "$out" \
      "  · Test runs: counted — 5 targeted · 3 whole-codebase (suite.sh ×1, one.sh ×1, run-all.sh ×1)"
# - fail: a whole-codebase run inside a plan task goes unflagged.
has   "plan member, one whole run: a finding" "$out" \
      "  ⚠ Test runs: findings — 0 targeted · 1 whole-codebase (run-all.sh ×1)"
is    "plan member, one whole run: still lands in review/" "$(where 300)" review
# - fail: cheap targeted runs get flagged as cost.
has   "plan member, 20 targeted: plain line" "$out" "  · Test runs: counted — 20 targeted · 0 whole-codebase"
lacks "plan member, 20 targeted: no finding" "$out" "⚠ Test runs: findings — 20"
lacks "no plan, whole run: no finding" "$out" "⚠ Test runs: findings — 5"
has   "no test calls: none" "$out" "  · Test runs: counted — none"
# - fail: a log the counter cannot read errors out or holds the task.
has   "plain-text log: skipped" "$out" "  · Test runs: skipped — not counted"
is    "plain-text log: still lands in review/" "$(where 600)" review
first="$(grep -nE 'Test runs:|Proof:' <<<"$out" | head -1)"
has   "Test runs prints before Proof" "$first" "Test runs:"

echo "Test 2: the test_runs journal event"
j="$(cat "$SANDBOX"/docs/tmp/run-work-*.jsonl 2>/dev/null || true)"
ev200="$(grep '"event":"test_runs","task":"200-item.md"' <<<"$j" || true)"
# - fail: a later status or report has no record of the cost.
has   "journal: counts for 200" "$ev200" '"targeted":"5","whole":"3"'
has   "journal: one field per script, && counted each" "$ev200" '"docs/tests/t-pass.sh":"2"'
has   "journal: proof counted" "$ev200" '"./sprint.sh proof":"1"'
is    "journal: one event per counted task" "$(grep -c '"event":"test_runs"' <<<"$j")" 4
has   "journal: a session with none journals zero" "$j" '"task":"500-item.md","targeted":"0","whole":"0"'

echo "Test 3: a missing log reads skipped"
out="$(cd "$SANDBOX" && bash -c '
    source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/work-lib.sh"
    _step_line() { echo "  $1 $2: $3 — $4"; }
    WORKING_DIR=docs/tasks/doing; _task_where() { :; }
    _test_runs_step 700-item.md docs/tmp/no-such-log.json; echo "rc=$?"' _ "$REPO" 2>&1)"
is    "missing log: skipped, exit 0" "$out" "$(printf '  · Test runs: skipped — not counted\nrc=0')"

echo "Test 4: a script word with an unexpanded \$ counts as one (script loop)"
setup
mktests
for id in 210 220 230; do task next "$id"; done
# 210: a for loop over two scripts, ${…}, $(…), `…`, direct and bash -c forms, one plain path.
STUB_CMDS_210="$(printf '%s\n' \
    'for t in t-pass t-fail; do bash docs/tests/$t.sh; done' \
    'bash ${dir}/x.sh' 'bash $(pwd)/docs/tests/x.sh' 'bash `pwd`/docs/tests/x.sh' \
    'docs/tests/$t.sh' "bash -c 'bash docs/tests/\$t.sh'" 'bash docs/tests/t-pass.sh')"
STUB_CMDS_220='for t in a b; do bash docs/tests/$t.sh; done'
# 230 (breaker): a pytest loop, the suite run through a $PWD folder, and a quoted '$(' and '`'.
STUB_CMDS_230="$(printf '%s\n' 'for f in a b; do pytest tests/test_$f.py; done' 'bash "$PWD/docs/tests/run-all.sh"' \
    "grep -n '\$(' x.sh; bash docs/tests/t-pass.sh" "grep -n '\`' x.md && bash docs/tests/t-fail.sh")"
export STUB_CMDS_210 STUB_CMDS_220 STUB_CMDS_230
out="$(run_work)"
unset STUB_CMDS_210 STUB_CMDS_220 STUB_CMDS_230
j="$(cat "$SANDBOX"/docs/tmp/run-work-*.jsonl 2>/dev/null || true)"
ev210="$(grep '"event":"test_runs","task":"210-item.md"' <<<"$j" || true)"
ev220="$(grep '"event":"test_runs","task":"220-item.md"' <<<"$j" || true)"
ev230="$(grep '"event":"test_runs","task":"230-item.md"' <<<"$j" || true)"
# - fail: a loop journals a script named docs/tests/$t.sh that does not exist.
has   "loop: one (script loop) key per run" "$ev210" '"(script loop)":"6"'
lacks "loop: no literal \$t script key" "$ev210" 'docs/tests/$t.sh'
# - fail: $(pwd)/x.sh splits and counts a stray /docs/tests/x.sh run.
lacks "loop: \$(…) stays one word" "$ev210" 'x.sh'
# - fail: a loop over suite scripts reads as targeted.
has   "loop: in neither total, plain path as today" "$ev210" '"targeted":"1","whole":"0"'
has   "loop: plain path key unchanged" "$ev210" '"docs/tests/t-pass.sh":"1"'
has   "loop: the line names the loop" "$out" "  · Test runs: counted — 1 targeted · 0 whole-codebase · (script loop) ×6"
# - fail: a session whose only test runs are loops reads none.
has   "loop only: the for loop journals the key" "$ev220" '"(script loop)":"1"'
lacks "loop only: no literal script key" "$ev220" '$t.sh'
has   "loop only: the line names the loop" "$out" "  · Test runs: counted — 0 targeted · 0 whole-codebase · (script loop) ×1"
# - fail (breaker): a pytest loop journals tests/test_$f.py as a targeted file.
has   "pytest loop: the loop key" "$ev230" '"(script loop)":"1"'
lacks "pytest loop: no literal \$f key" "$ev230" 'test_$f'
# - fail (breaker): bash "$PWD/docs/tests/run-all.sh" hides a whole-codebase run as a loop.
has   "suite through \$PWD: still whole" "$ev230" '"targeted":"2","whole":"1"'
has   "suite through \$PWD: keyed by its name" "$ev230" '"run-all.sh":"1"'
# - fail (breaker): a quoted, unclosed $( or ` swallows the rest of the line and its test run.
has   "quoted \$( : the run after it counts" "$ev230" '"docs/tests/t-pass.sh":"1"'
has   "quoted backtick: the run after it counts" "$ev230" '"docs/tests/t-fail.sh":"1"'

echo "Test 5: a script the suite runs, with no filter, counts as whole (#965)"
setup
mkdir -p "$SANDBOX/docs/tests" "$SANDBOX/tools"
printf '#!/usr/bin/env bash\nDIR="$(dirname "$0")"\nbash "$DIR/api_test.sh" && bash docs/tests/ios_test.sh\n' > "$SANDBOX/docs/tests/suite.sh"
for s in api_test.sh ios_test.sh t-pass.sh; do : > "$SANDBOX/docs/tests/$s"; done
printf 'TEST_SUITE=bash docs/tests/suite.sh\n' > "$SANDBOX/docs/sprintbias.conf"
counts() {  # counts CMD... -> the Test runs line for one session that ran CMD...
    local c i=0
    : > "$SANDBOX/docs/tmp/tr.jsonl"
    for c in "$@"; do
        i=$((i + 1))
        python3 -c 'import json, sys; print(json.dumps({"type": "assistant", "message": {"content": [
            {"type": "tool_use", "id": sys.argv[1], "name": "Bash", "input": {"command": sys.argv[2]}}]}}))' \
            "t$i" "$c" >> "$SANDBOX/docs/tmp/tr.jsonl"
    done
    (cd "$SANDBOX" && SPRINTBIAS_CONFIG_FILE="$SANDBOX/docs/sprintbias.conf" bash -c '
        source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/work-lib.sh"
        _step_line() { echo "  $1 $2: $3 — $4"; }
        WORKING_DIR=docs/tasks/doing; _task_where() { :; }
        _test_runs_step 700-item.md docs/tmp/tr.jsonl' _ "$REPO" 2>&1)
}
# - fail (#965): a run of the 13-minute ios_test.sh the suite wraps counted as targeted.
is    "suite parts, no filter: whole" "$(counts 'bash docs/tests/ios_test.sh' 'bash docs/tests/api_test.sh')" \
      "  · Test runs: counted — 0 targeted · 2 whole-codebase (ios_test.sh ×1, api_test.sh ×1)"
# - fail: one filtered case of a suite part reads as the whole suite.
is    "suite part with a filter, other script: targeted" \
      "$(counts 'bash docs/tests/ios_test.sh --only Login' 'bash docs/tests/t-pass.sh')" \
      "  · Test runs: counted — 2 targeted · 0 whole-codebase"
# - fail: a suite command with no readable script changes how runs count.
printf 'TEST_SUITE=npm test\n' > "$SANDBOX/docs/sprintbias.conf"
is    "npm test suite: a part counts as today" "$(counts 'bash docs/tests/ios_test.sh')" \
      "  · Test runs: counted — 1 targeted · 0 whole-codebase"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
