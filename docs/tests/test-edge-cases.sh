#!/usr/bin/env bash
# Test: work finds and fixes edge cases a task never names (task 443).
#
#   1. The edge-case classes live once in test.md ## Edge cases: the gate
#      contract, the work prompts (exec + both emit) and a crew member prompt
#      reach them only through the test policy line, with no class list.
#   2. The breaker runs by default after a task lands in exec and both emit
#      prompts; BREAK=off and work --no-break skip it. A breaker that cannot
#      fix removes **Proof**, so the task lands unproven. A worker that moves
#      its task to review/ itself still gets the breaker; an out-of-scope call
#      with no filed task is listed as an unfiled gap.
#
# The sign-off side (ship --reject, ship's breaker, the plan
# target) is test-edge-cases-signoff.sh; the caps, lanes and the bash 3.2
# prompt are test-edge-cases-caps.sh; all three share lib-edge-cases.sh.
# Sandboxed with a stub CLI; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
# shellcheck source=lib-edge-cases.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-edge-cases.sh"

echo "=== test-edge-cases.sh ==="

echo "Test 1: the edge-case classes live in test.md; prompts carry only the policy line"
TG="$(cat "$SRC/guides/test.md")"
F="$TG"
is  "the fragment function is gone" "$(type -t sprintbias_edge_cases || true)" ""
has "names the example's class"   "$F" "the class its example stands for"
has "round trips"                 "$F" "what the real tools people use emit"
has "again and after"             "$F" "Again and after: run twice"
has "empty, one, many, malformed" "$F" "Empty, one, many, malformed."
has "neighbors"                   "$F" "Neighbors: other code that reads or writes the same data"
GC="$(cd "$REPO" && bash -c 'source src/docs/sprintbias/lib.sh; source src/docs/sprintbias/scripts/gate-lib.sh
    SPRINTBIAS_GATE_ORIENT=""; SPRINTBIAS_GATE_SPRINT_BLOCK=""; sprintbias_gate_contract T.md' 2>/dev/null)"
is  "gate: no edge-case line" "$(count_of "$GC" "$FRAG_HEAD")" "0"
is  "gate: test policy line once" "$(count_of "$GC" "$POLICY")" "1"
has "gate: cases drawn from test.md" "$GC" "test.md ## Edge cases"
has "gate: a check per listed case" "$GC" "A Done when line that lists cases names a check per case"
has "gate: other code path is filed" "$GC" "A gap you find in another code path: ./sprint.sh newtask"
R="$(sprintbias_proof_rule)"
has "proof rule: names test.md ## Edge cases" "$R" "test.md ## Test loop and ## Edge cases"
has "test.md: few fast checks per Done when line" "$TG" "Prove each Done when line with the fewest, fastest checks"
has "test.md: a test runs without .env or live keys" "$TG" "runs the same without the local .env, live keys, network or clock"
has "test.md: a bug in the changed code is fixed now" "$TG" "Fix each bug in the code this task changed"
has "test.md: a bug elsewhere is filed" "$TG" "file each bug found elsewhere with"
has "test.md: the worker tests its Done when's classes" "$TG" "Test each class the task's Done when names"
has "proof rule: lists Edges found"   "$R" "### Edges found"
lacks "test.md: the fix line ends on its path" "$TG" "Never park"
has "test.md: a person check moves into the human test" "$TG" "moves into the plan's human test"
setup
run_exec >/dev/null
P="$(prompts | awk '/^=====$/{exit} {print}')"
has "exec worker prompt: test loop"    "$P" "Test loop:"
is  "exec worker prompt: no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
is  "exec worker prompt: test policy line once" "$(count_of "$P" "$POLICY")" "1"
setup
P="$(run_emit claude-code --no-break)"
is  "orchestrated emit (--no-break): no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
has "orchestrated emit (--no-break): test policy line" "$P" "$POLICY"
P="$(run_emit generic --no-break)"
is  "sequential emit (--no-break): no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
has "sequential emit (--no-break): test policy line" "$P" "$POLICY"
mkdir -p "$SANDBOX/docs/crew"
printf '# Crew member: dill\n\n**Role**: builder\n' > "$SANDBOX/docs/crew/dill.md"
P="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh dill 100 2>&1 || true)"
is  "crew member prompt: no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
has "crew member prompt: test policy line" "$P" "$POLICY"

echo "Test 2: the breaker runs by default; BREAK=off and --no-break skip it"
setup
out="$(run_exec)"
P="$(prompts)"
is  "exec: worker then breaker (2 prompts)" "$(count_of "$P" "=====")" "2"
has "exec: breaker prompt sent" "$P" "You are the breaker"
has "exec: breaker prompt names the task" "$P" "Task file: docs/tasks/doing/100-import.md"
BP="$(prompts | awk '/You are the breaker/{f=1} f')"
is  "exec: breaker prompt carries no fragment" "$(count_of "$BP" "$FRAG_HEAD")" "0"
is  "exec: breaker prompt carries the test policy line once" "$(count_of "$BP" 'We test by `docs/sprintbias/guides/test.md`')" "1"
has "exec: breaker tries the Break: lines of touched rules" "$BP" "try each Break: line of the policy rules the change touches"
lacks "exec: breaker prompt has no class text" "$BP" "Round trips: every form"
has "exec: says the breaker ran" "$out" "✓ Breaker: pass — 4 cases tried · 1 fixed · 0 filed"
has "exec: lands in review/" "$(ls "$SANDBOX/docs/tasks/review/")" "100-import.md"
lacks "exec: proven task has no unproven note" "$out" "No **Proof**: line"
setup
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
is  "BREAK=off (env): only the worker runs" "$(count_of "$(prompts)" "=====")" "1"
setup
printf 'BREAK=off\n' >> "$SANDBOX/docs/sprintbias.conf"
run_exec >/dev/null
is  "BREAK=off (config): only the worker runs" "$(count_of "$(prompts)" "=====")" "1"
setup
out="$(run_exec --no-break)"
is  "--no-break: only the worker runs" "$(count_of "$(prompts)" "=====")" "1"
has "--no-break: the breaker reads skipped" "$out" "· Breaker: skipped — off (--no-break or BREAK=off)"
lacks "--no-break: no breaker runs" "$out" "▸ Breaker: running"
setup
out="$(cd "$SANDBOX" && STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
has "unfixed failure: lands in review/" "$(ls "$SANDBOX/docs/tasks/review/")" "100-import.md"
has "unfixed failure: lands unproven" "$out" "No **Proof**: line"
has "unfixed failure: Test log kept" "$(cat "$SANDBOX/docs/tasks/review/100-import.md")" "imports twice"
echo "Test 2b: a worker that moves its task to review/ itself still gets the breaker"
setup
out="$(cd "$SANDBOX" && STUB_MOVE=1 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
has "self-landed: breaker prompt sent for review/ path" "$(prompts)" "Task file: docs/tasks/review/100-import.md"
has "self-landed: says the breaker ran" "$out" "✓ Breaker: pass — 4 cases tried"
has "self-landed: Breaker line in the task" "$(cat "$SANDBOX/docs/tasks/review/100-import.md")" "**Breaker**: 4 cases tried"
has "self-landed: counted complete" "$out" "moved there during the run"
setup
out="$(cd "$SANDBOX" && STUB_MOVE=1 STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
has "self-landed, unfixed: reported unproven" "$out" "No **Proof**: line"

echo "Test 2c: an out-of-scope call with no filed task is listed as an unfiled gap"
setup
out="$(cd "$SANDBOX" && STUB_DECIDED=1 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh --no-break 2>&1 || true)"
has   "unfiled gap listed with its newtask" "$out" 'Unfiled gap: decimal hours (1.5h) stay out of scope → ./sprint.sh newtask "decimal hours (1.5h) stay out of scope"'
is    "only the unfiled one is listed" "$(count_of "$out" "Unfiled gap:")" "1"
lacks "filed as task N is not a gap" "$out" "Unfiled gap: duplicates"
lacks "filed as #N is not a gap" "$out" "Unfiled gap: trailing"
setup
P="$(run_emit generic --no-break)"
has   "emit report spec lists unfiled gaps" "$P" "Unfiled gap: <the gap>"

setup
P="$(run_emit claude-code)"
has "orchestrated emit: breaker step" "$P" "launch one more
   FRESH subagent"
has "orchestrated emit: breaker fires on a worker-moved task" "$P" "already moved
   to review/ by the worker"
has "orchestrated emit: breaker instruction" "$P" "You are the breaker"
is  "orchestrated emit: no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
lacks "orchestrated emit: no class text" "$P" "Round trips: every form"
P="$(run_emit generic)"
has "sequential emit: breaker step" "$P" "reset your focus and act as a"
has "sequential emit: breaker instruction" "$P" "You are the breaker"
P="$(run_emit claude-code --no-break)"
lacks "orchestrated emit --no-break: no breaker" "$P" "You are the breaker"
P="$(cd "$SANDBOX" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
lacks "sequential emit BREAK=off: no breaker" "$P" "You are the breaker"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
