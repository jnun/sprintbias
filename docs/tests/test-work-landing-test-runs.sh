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

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
