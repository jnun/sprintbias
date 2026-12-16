#!/usr/bin/env bash
# Test: the worker test-and-proof loop (task 400, plan 28 Policy).
#
#   1. sprintbias_proof_rule states the loop, and a proof line written in its
#      format passes sprintbias_has_proof (one format, two readers).
#   2. Every work prompt carries it: exec _task_prompt (captured by a stub CLI)
#      and both emit prompts (orchestrated and sequential).
#   3. The exec router lands a completed task without proof in review/ and says
#      it is in review, unproven; with proof it says nothing extra; a worker's
#      own **Result**: decision Outcome returns it to next/, held on a filed
#      **Owner**: human decision task that carries the question.
#   4. (task 382) Routing reads the run's structured outcome, sequential and
#      parallel: a crash, no_start or max_turns stays in doing/ stamped failed;
#      a spent budget returns to next/ stamped budget; a clean run without
#      ## Completed is nudged once, then stays in doing/ stamped incomplete.
#
#   8. (#922) A passing proof removes each open bug report whose **Fix task**
#      is the task; a failing one keeps it.
#
# The routing matrix (4): test-proof-route.sh; ./sprint.sh proof:
# test-proof-command.sh.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$SB_SRC/docs/sprintbias/scripts/work.sh"
# shellcheck source=/dev/null
source "$SB_SRC/docs/sprintbias/lib.sh"

assert_contains() {
    if grep -qF -- "$3" <<<"$2"; then
        echo "  PASS: $1"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $1 (expected to contain '$3')"; FAIL=$((FAIL + 1))
    fi
}
assert_missing() {
    if grep -qF -- "$3" <<<"$2"; then
        echo "  FAIL: $1 (did not expect '$3')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $1"; PASS=$((PASS + 1))
    fi
}
assert_true() {
    local desc="$1"; shift
    if "$@"; then echo "  PASS: $desc"; PASS=$((PASS + 1))
    else echo "  FAIL: $desc"; FAIL=$((FAIL + 1)); fi
}
assert_file() {
    if [ -f "$2" ]; then echo "  PASS: $1"; PASS=$((PASS + 1))
    else echo "  FAIL: $1 (missing: $2)"; FAIL=$((FAIL + 1)); fi
}

SANDBOX=""
trap '[ -n "$SANDBOX" ] && rm -rf "$SANDBOX"' EXIT

# A fresh sandbox with one READY task 100 in next/ and a stub CLI. The stub
# saves the prompt it was given and finishes the task the way STUB_END says:
#   noproof (default) — ## Completed only
#   proof             — ## Completed with a proof line
#   decision          — ## Test log + ## Outcome **Result**: decision
# decision_inputs: what create-task needs to file the person's decision task.
decision_inputs() {
    mkdir -p "$SANDBOX/docs/sprintbias"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/.TEMPLATE-task.md"
    printf 'TASK_ID=200\nPLAN_ID=1\n' \
        > "$SANDBOX/docs/sprintbias.state"
}
setup() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,backlog,done} "$SANDBOX/docs/tmp"
    decision_inputs
    printf '# Task 100: Original work\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' \
        > "$SANDBOX/docs/tasks/next/100-original.md"
    STUB="$SANDBOX/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
printf '%s' "$prompt" > docs/tmp/stub-prompt.txt
for f in docs/tasks/doing/*.md; do
  [ -f "$f" ] || continue
  case "${STUB_END:-noproof}" in
    proof)   printf '\n## Completed\n\n**Proof**: 2026-10-08 · bash t.sh · pass\n' >> "$f" ;;
    decision) printf '\n## Test log\n\n- bash t.sh — test 2 — expected 1, got 2\n\n## Outcome\n**Result**: decision\n**Reason**: needs the production API key\n' >> "$f" ;;
    *)       printf '\n## Completed\n\n- Edited sample.txt\n' >> "$f" ;;
  esac
done
v=REVIEW; [ "${STUB_END:-}" = decision ] && v=DECISION
. "$STUB_LIB" --stub; stub_end "$v"
STUBEOF
    chmod +x "$STUB"
}

run_exec() {
    # The breaker has its own test (test-edge-cases.sh); here the stub's last
    # prompt must be the worker's.
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 SPRINTBIAS_BREAK=off \
        bash "$WORK" "$@" 2>&1) || true
}

echo "=== test-proof.sh ==="

echo "Test 1: the rule states the loop and its proof format passes has_proof"
rule="$(sprintbias_proof_rule)"
testmd="$(cat "$SB_SRC/docs/sprintbias/guides/test.md")"
# Task 570: the loop's judgment lives in test.md; the rule names the steps and
# the output contract, and points at test.md through the test policy line.
assert_contains "Rule carries the test policy line" "$rule" "$(sprintbias_policy test)"
assert_contains "test.md: check each piece as it is built (#888)" "$testmd" "run its targeted check as soon as it is built"
assert_contains "test.md: a task's Tests while it is built" "$testmd" "While a task is built, run its **Tests** until they pass"
assert_contains "test.md: full suite at plan close and before a release" "$testmd" "the full suite runs at plan close and before a release"
assert_contains "Rule: the worker runs the task's Tests" "$rule" "Run the task's **Tests** until they pass"
assert_missing "Rule: no open-ended targeted tests" "$rule" "and targeted tests"
assert_contains "Test log with its fields" "$rule" "## Test log (command, failing test, error excerpt)"
assert_contains "A person-only call → decision Outcome" "$rule" "**Result**: decision, **Reason**: <the question>"
assert_contains "A new problem → a backlog task" "$rule" './sprint.sh newtask "<problem>" --from-plan <its Plan>'
assert_missing "The rule names no blocked Outcome" "$rule" "**Result**: blocked"
assert_contains "test.md: audits a failing test first" "$testmd" "Audit a failing test before the code"
assert_contains "test.md: the harness proof sends a failure back (#888)" "$testmd" "sends any failure back for one fix"
assert_contains "test.md: environment-bound test is wrong" "$testmd" "leans on the local .env"
assert_contains "test.md: a bug in the changed code is fixed in this task" "$testmd" "Fix each bug in the code this task changed"
# Task 584: the prompt names the proof command; proof.sh owns the line's format.
assert_contains "Rule names the proof command" "$rule" './sprint.sh proof <id> "<targeted test'
assert_missing "Rule no longer teaches the format's ending" "$rule" "ends in pass, nothing after"
assert_contains "Decisions are assumed by default" "$(sprintbias_assume_rule)" '- Decided: X, because Y'

echo "Breaker that writes no line gets the not-run line"
assert_eq() {
    if [ "$3" = "$2" ]; then echo "  PASS: $1"; PASS=$((PASS + 1))
    else echo "  FAIL: $1 (expected '$2', got '$3')"; FAIL=$((FAIL + 1)); fi
}
BRK_TMP="$(mktemp -d)"
mkdir -p "$BRK_TMP/docs/tasks/review"
BRK_F="$BRK_TMP/docs/tasks/review/77-thing.md"
printf '# Task 77: Thing\n\n## Completed\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' > "$BRK_F"
printf '#!/usr/bin/env bash\n[ -n "${BRK_WRITE:-}" ] && printf "**Breaker**: 2 cases tried · 0 fixed · 0 filed\\n" >> "%s"\nexit 0\n' "$BRK_F" > "$BRK_TMP/cli"
# A breaker that writes its line also ends with its JSON result (#684).
sed -i.b '$d' "$BRK_TMP/cli" && rm -f "$BRK_TMP/cli.b"
cat >> "$BRK_TMP/cli" <<'CLI'
. "$STUB_LIB" --stub
[ -n "${BRK_WRITE:-}" ] && stub_end CLEAN "" cases=2 fixed=0 filed=0
[ -n "${BRK_JSON:-}" ] && stub_end CLEAN "" cases=1 fixed=0 filed=0
exit 0
CLI
chmod +x "$BRK_TMP/cli"
brk() { (cd "$BRK_TMP" && SPRINTBIAS_MODE=exec NO_COLOR=1 SPRINTBIAS_CLI="$BRK_TMP/cli" SPRINTBIAS_TODAY=2026-11-12 SPRINTBIAS_BREAK_TIMEOUT=0 \
    bash -c 'source "$1/docs/sprintbias/lib.sh"; sprintbias_break_run "$2" "$3/log"' _ "$REPO" "$BRK_F" "$BRK_TMP") >/dev/null 2>&1 || true; }
brk
assert_eq "silent breaker: not-run line once" "1" "$(grep -c '^\*\*Breaker\*\*: not run (no result, 2026-11-12) — re-run: ./sprint.sh ship 77$' "$BRK_F")"
brk
assert_eq "silent breaker run twice: still one line" "1" "$(grep -c '^\*\*Breaker\*\*:' "$BRK_F")"
printf '# Task 77: Thing\n\n## Completed\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' > "$BRK_F"
BRK_WRITE=1 brk
assert_eq "breaker that writes its line: left unchanged" "1" "$(grep -c '^\*\*Breaker\*\*: 2 cases tried' "$BRK_F")"
assert_eq "breaker that writes its line: no not-run line" "0" "$(grep -c 'no result' "$BRK_F")"
# Breaker (#544): a timed-out line already there is the one line; a clean re-run adds none.
printf '# Task 77: Thing\n\n## Completed\n\n**Breaker**: not run (timed out after 5s, 2026-11-11) — re-run: ./sprint.sh ship 77\n' > "$BRK_F"
brk
assert_eq "after a timeout line: still one Breaker line" "1" "$(grep -c '^\*\*Breaker\*\*:' "$BRK_F")"
# A CRLF task file (hand edit on Windows) with its line keeps one line.
printf '# Task 77: Thing\r\n\r\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\r\n' > "$BRK_F"
BRK_JSON=1 brk
assert_eq "CRLF file with its line: no not-run line" "0" "$(grep -c 'no result' "$BRK_F")"
assert_eq "CRLF file with its line: one line" "1" "$(grep -c '^\*\*Breaker\*\*:' "$BRK_F")"
# A breaker that crashes (non-zero) is the sign-off path's to stamp, not this one.
printf '# Task 77: Thing\n' > "$BRK_F"
printf '#!/usr/bin/env bash\nexit 3\n' > "$BRK_TMP/cli"
brk
assert_eq "crashed breaker: no no-line-written stamp" "0" "$(grep -c 'no result' "$BRK_F")"
rm -rf "$BRK_TMP"
assert_missing "Rule no longer spells out the Proof format (#584)" "$rule" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
brule="$(sprintbias_break_rule docs/tasks/review/1-x.md)"
assert_contains "breaker re-proves with the proof command (#584)" "$brule" './sprint.sh proof 1 "<targeted test command>"'
assert_contains "breaker logs an unfixable failure through proof (#584)" "$brule" './sprint.sh proof 1 "<the failing test>"'
assert_missing "breaker no longer spells out the Proof format (#584)" "$brule" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "breaker writes its one Breaker line (#451)" "$brule" "Add under ## Completed: **Breaker**: <N> cases tried · <N> fixed · <N> filed"
# guards (#585, #911): a flaky test was filed by hand as a bug, or the proof dropped; it goes to the fix pass.
assert_contains "breaker lists a flaky test for the fix pass (#585)" "$brule" "a flaky test (it fails, then passes"
assert_missing "breaker files no newbug itself (#911)" "$brule" "newbug"
assert_contains "Unproven label" "$rule" "$SPRINTBIAS_UNPROVEN_LABEL"
assert_contains "Asks for the history summary" "$rule" "open ## Completed with **Summary**:"
assert_contains "test.md: a test per class the Done when names (#919)" "$testmd" "Test each class the task's Done when names"
assert_contains "Rule points at test.md ## Edge cases" "$rule" "## Edge cases say how"
assert_missing "Rule carries no edge-case class list" "$rule" "Empty, one, many, malformed"
# One wording on all three surfaces, so one grep keeps prompt, manual and help in step.
loop_phrase="build, test, adjust, resolve, fix, submit, in that order"
assert_contains "Rule names the six steps in order" "$rule" "$loop_phrase"
# Work's worker (#888): the manual and help name the harness proof instead.
assert_contains "Manual names the harness proof and its repair round" "$(tr '\n' ' ' < "$SB_SRC/DOCUMENTATION.md")" "runs the task's **Tests** as the harness proof and sends a failure back for one repair round"
assert_contains "work help: each targeted check as its piece is built" "$(tr '\n' ' ' < "$SB_SRC/docs/sprintbias/help/work.md")" "as soon as its piece is built"
# Task 713: the manual's Test loop is one line that names the steps and
# points at test.md, the one home of how each step runs.
manual_loop="$(sed -n '/^\*\*Test loop\*\* (every worker)/,/^$/p' "$SB_SRC/DOCUMENTATION.md" | tr '\n' ' ')"
assert_contains "Manual Test loop points at test.md" "$manual_loop" "docs/sprintbias/guides/test.md"
assert_missing "Manual restates no loop step" "$manual_loop" "Build the smallest"
fmt="**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
filled="${fmt/YYYY-MM-DD/2026-10-08}"
filled="${filled/<targeted test commands>/bash docs/tests/test-x.sh}"
tmpf="$(mktemp)"
printf '# Task 1: x\n\n## Completed\n\n### Files changed\na.sh\n\n%s\n' "$filled" > "$tmpf"
assert_true "A proof line in the rule's format passes sprintbias_has_proof" sprintbias_has_proof "$tmpf"
# Task 554: CommonMark fences. A backtick line whose info string holds a
# backtick is prose, so a Notes line that quotes a fence in backticks before
# ## Completed leaves the proof counted.
bt='```'
printf '# Task 1: x\n\n## Notes\n\n%s` %s `%s about fences\n\n## Completed\n\n%s\n' \
    "$bt" "$bt" "$bt" "$filled" > "$tmpf"
assert_true "Proof counts after a backticked fence quote in Notes (#554)" sprintbias_has_proof "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n%sbash\n%s\n%s\n' "$bt" "$filled" "$bt" > "$tmpf"
assert_true "Proof inside a real fence still does not count (#554)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n~~~ `x`\n%s\n~~~\n' "$filled" > "$tmpf"
assert_true "A tilde fence's info string may hold a backtick (#554)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$tmpf"
fence_kinds="$(printf '%s\n' "$bt" "  ${bt}bash" "~~~~" "${bt} \`x\`" "\`\` not" "text" \
    | awk "$SPRINTBIAS_AWK_FENCE"'{ printf "%d", sb_fence($0) }')"
assert_true "sb_fence reads fence, indented fence, tildes, backtick info, short run, text (#554)" \
    [ "$fence_kinds" = "111000" ]
# Breaker (#554): a fence closes only on the same character, at least as long,
# with no info string (CommonMark 4.5). The engine itself writes a review
# report in a fence one backtick longer than any run inside it, so a pasted
# ``` block, even an unclosed one, stays inside.
bt4='````'
printf '# Task 1: x\n\n## Test log\n\n%s\n%sbash\ncut-off output\n%s\n\n## Completed\n\n%s\n' \
    "$bt4" "$bt" "$bt4" "$filled" > "$tmpf"
assert_true "An unclosed fence inside a longer fence leaves the proof counted (#554 breaker)" sprintbias_has_proof "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n%s\n%s\n%s\n%s\n%s\n' \
    "$bt4" "$bt" "$filled" "$bt" "$bt4" > "$tmpf"
assert_true "A proof between inner fences of a longer fence does not count (#554 breaker)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n~~~\n%s\n%s\n~~~\n' "$bt" "$filled" > "$tmpf"
assert_true "A backtick line inside a tilde fence does not close it (#554 breaker)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n%s\n%sbash\n%s\n%s\n' "$bt" "$bt" "$filled" "$bt" > "$tmpf"
assert_true "An info-string line inside a fence does not close it (#554 breaker)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\r\n\r\n## Completed\r\n\r\n%s\r\nx\r\n%s  \r\n%s\r\n' "$bt" "$bt" "$filled" > "$tmpf"
assert_true "A CRLF closing fence with trailing spaces closes (#554 breaker)" sprintbias_has_proof "$tmpf"
# The task index reads proof the same way.
idxd="$(mktemp -d)"; mkdir -p "$idxd/docs/tasks/review"
printf '# Task 9: x\n\n## Notes\n\n%s` %s `%s about fences\n\n## Completed\n\n%s\n' \
    "$bt" "$bt" "$bt" "$filled" > "$idxd/docs/tasks/review/9-x.md"
idx_proof="$(cd "$idxd" && bash -c 'source "$1" 2>/dev/null; sprintbias_task_index_build; echo "${SPRINTBIAS_IDX_PROOF[9]:-0}"' _ "$SB_SRC/docs/sprintbias/lib.sh")"
assert_true "The task index counts that proof too (#554)" [ "$idx_proof" = 1 ]
printf '# Task 9: x\r\n\r\n## Test log\r\n\r\n%s\r\n%s\r\n%s\r\n\r\n## Completed\r\n\r\n%s\r\n' \
    "$bt4" "$bt" "$bt4" "$filled" > "$idxd/docs/tasks/review/9-x.md"
idx_proof="$(cd "$idxd" && bash -c 'source "$1" 2>/dev/null; sprintbias_task_index_build; echo "${SPRINTBIAS_IDX_PROOF[9]:-0}"' _ "$SB_SRC/docs/sprintbias/lib.sh")"
assert_true "The task index reads a CRLF report fence holding an unclosed fence (#554 breaker)" [ "$idx_proof" = 1 ]
cp -R "$SB_SRC/docs/sprintbias" "$idxd/docs/sprintbias"
st_out="$(bash "$idxd/docs/sprintbias/scripts/status-task.sh" 9 2>&1 || true)"
assert_contains "status <id> shows that proof (#554 breaker)" "$st_out" "2026-10-08"
# Task 451: the result field (after the last ' · ') starts with the word
# pass, and the line counts anywhere after ## Completed — through the live
# reader, the task index and status <id> alike.
no_proof() { bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$1"; }
idx_of() { (cd "$idxd" && bash -c 'source "$1" 2>/dev/null; sprintbias_task_index_build; echo "${SPRINTBIAS_IDX_PROOF[9]:-0}"' _ "$SB_SRC/docs/sprintbias/lib.sh"); }
t9="$idxd/docs/tasks/review/9-x.md"
for res in 'pass' 'pass.' 'pass (90)' 'pass (76 passed)' 'pass. Re-ran after the fix.' 'PASS (breaker re-run)'; do
    line="**Proof**: 2026-10-11 · bash docs/tests/t.sh · $res"
    printf '# Task 9: x\n\n## Completed\n\n### Files changed\na.sh\n\n## Test log\n\nran it\n\n%s\n' "$line" > "$t9"
    assert_true "accepts '$res' below a later ## Test log (#451)" sprintbias_has_proof "$t9"
    assert_true "index accepts '$res' (#451)" [ "$(idx_of)" = 1 ]
    st_out="$(bash "$idxd/docs/sprintbias/scripts/status-task.sh" 9 2>&1 || true)"
    assert_contains "status <id> prints the counted line for '$res' (#451)" "$st_out" "2026-10-11 · bash docs/tests/t.sh · $res"
done
# Breaker (#451): a line an older reader counted (ends in the word pass,
# with or without ' · ' fields) still counts, and the result field starts
# with the word pass however a note or markup follows it.
for line in '**Proof**: 2026-10-11 bash t.sh pass' '**Proof**: 2026-10-11 — bash t.sh — pass.' \
    '**Proof**: 2026-10-11 · bash t.sh · 12/12 pass' '**Proof**: 2026-10-11 · bash t.sh · pass, 90 tests' \
    '**Proof**: 2026-10-11 · bash t.sh · pass: 90' '**Proof**: 2026-10-11 · bash t.sh · **pass**' \
    '- **Proof:** 2026-10-11 · bash t.sh · `pass` (re-ran)'; do
    printf '# Task 9: x\n\n## Completed\n\n## Test log\n\n%s\n' "$line" > "$t9"
    assert_true "breaker: accepts '$line' (#451)" sprintbias_has_proof "$t9"
    assert_true "breaker: index accepts '$line' (#451)" [ "$(idx_of)" = 1 ]
    st_out="$(bash "$idxd/docs/sprintbias/scripts/status-task.sh" 9 2>&1 || true)"
    assert_contains "breaker: status <id> prints '$line' (#451)" "$st_out" "${line#*2026}"
done
for res in 'fail' 'fail (pass on rerun)' 'passes' 'passed' 'pass-through' 'pass/fail' '**fail** (pass on rerun)'; do
    printf '# Task 9: x\n\n## Completed\n\n**Proof**: 2026-10-11 · bash t.sh · %s\n' "$res" > "$t9"
    assert_true "rejects '$res' (#451)" no_proof "$t9"
    assert_true "index rejects '$res' (#451)" [ "$(idx_of)" = 0 ]
done
printf '# Task 9: x\n\n## Completed\n\n**Proof**: 2026-10-11 · bash docs/tests/pass.sh\n' > "$t9"
assert_true "rejects a line with no result field (#451)" no_proof "$t9"
assert_true "index rejects a line with no result field (#451)" [ "$(idx_of)" = 0 ]
printf '# Task 9: x\n\n## Notes\n\n**Proof**: 2026-10-11 · bash t.sh · pass\n\n## Completed\n\ndone\n' > "$t9"
assert_true "a proof before ## Completed still does not count (#451)" no_proof "$t9"
assert_true "index: a proof before ## Completed does not count (#451)" [ "$(idx_of)" = 0 ]
printf '# Task 9: x\n\n## Completed\n\n## Test log\n\n%s\n**Proof**: 2026-10-11 · bash t.sh · pass (90)\n%s\n' "$bt" "$bt" > "$t9"
assert_true "a proof in a fence below ## Test log does not count (#451)" no_proof "$t9"
assert_true "index: a fenced proof does not count (#451)" [ "$(idx_of)" = 0 ]
rm -rf "$idxd"
rm -f "$tmpf"

echo "Test 2: exec prompt carries the loop; an unproven task lands, flagged"
setup
out="$(run_exec)"
prompt="$(cat "$SANDBOX/docs/tmp/stub-prompt.txt" 2>/dev/null || true)"
assert_contains "Exec prompt has the test loop" "$prompt" "Test loop: three steps"
assert_contains "Exec prompt has the write-up step" "$prompt" "Before the JSON result: ## Completed with **Summary**:"
assert_missing "Exec prompt: the harness runs proof, not the worker (#888)" "$prompt" './sprint.sh proof'
assert_missing "Exec prompt has the proof format: no format line" "$prompt" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "Exec prompt still has the parallel rule" "$prompt" "Parallel work:"
assert_file "Unproven task still lands in review/" "$SANDBOX/docs/tasks/review/100-original.md"
assert_contains "Router says it is unproven" "$out" "No **Proof**: line — $SPRINTBIAS_UNPROVEN_LABEL"

echo "Test 3: a proven task lands without the unproven note"
setup
out="$(STUB_END=proof run_exec)"
assert_file "Proven task lands in review/" "$SANDBOX/docs/tasks/review/100-original.md"
assert_true "It carries proof" sprintbias_has_proof "$SANDBOX/docs/tasks/review/100-original.md"
assert_missing "No unproven note" "$out" "$SPRINTBIAS_UNPROVEN_LABEL"

echo "Test 3b (#584): the runner proves a completed task that has no Proof line"
# with_tests TESTS: task 100 names TESTS; docs/tests/ok.sh passes, bad.sh fails.
with_tests() {
    setup
    mkdir -p "$SANDBOX/docs/tests"
    printf '#!/usr/bin/env bash\necho ran-ok >> docs/tmp/ok-runs\nexit 0\n' > "$SANDBOX/docs/tests/ok.sh"
    printf '#!/usr/bin/env bash\necho boom\nexit 1\n' > "$SANDBOX/docs/tests/bad.sh"
    printf '# Task 100: Original work\n\n**Tests**: %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$1" \
        > "$SANDBOX/docs/tasks/next/100-original.md"
}
R100="docs/tasks/review/100-original.md"
with_tests docs/tests/ok.sh
out="$(run_exec)"
assert_file "green proof: lands in review/" "$SANDBOX/$R100"
assert_true "green proof: proven" sprintbias_has_proof "$SANDBOX/$R100"
assert_contains "green proof: the line names its Tests command" "$(cat "$SANDBOX/$R100")" "· bash docs/tests/ok.sh · pass"
assert_contains "green proof: the run says it proved it" "$out" "▸ Proof: running"
assert_missing "green proof: no unproven note" "$out" "$SPRINTBIAS_UNPROVEN_LABEL"
assert_true "green proof: the suite ran once" [ "$(grep -c ran-ok "$SANDBOX/docs/tmp/ok-runs")" = 1 ]

with_tests none
out="$(run_exec)"
assert_file "Tests none: lands in review/" "$SANDBOX/$R100"
assert_true "Tests none: unproven" bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$SANDBOX/$R100"
assert_contains "Tests none: recap names the proof command with <cmd>" "$out" "#100 $SPRINTBIAS_UNPROVEN_LABEL → ./sprint.sh proof 100 \"<cmd>\""

D100="docs/tasks/doing/100-original.md"
with_tests docs/tests/bad.sh
out="$(run_exec)"
assert_file "failing proof: held in doing/ after one repair round (#888)" "$SANDBOX/$D100"
assert_contains "failing proof: the repair round ran" "$out" "Proof: repair round 1 of 1"
assert_contains "failing proof: the failure is in ## Test log" "$(cat "$SANDBOX/$D100")" "proof failed: bash docs/tests/bad.sh · exit 1"
assert_contains "failing proof: the recap resumes it" "$out" "./sprint.sh work 100"
assert_missing "failing proof: no <cmd> placeholder when Tests names checks" "$out" "proof 100 \"<cmd>\""

with_tests docs/tests/ok.sh
out="$(STUB_END=proof run_exec)"
assert_contains "worker's own proof line: the harness still proves it (#888)" "$out" "✓ Proof: pass"
assert_true "worker's own proof line: the suite ran once" [ "$(grep -c ran-ok "$SANDBOX/docs/tmp/ok-runs")" = 1 ]

# Breaker (#584): a task sent back (promote's ## Rework) still carries its
# earlier pass's Proof line. That line proves the old code: the runner drops
# it at the start of the new pass and proves the new one, so failing Tests
# land unproven instead of riding the stale line into review/ as landed.
with_tests docs/tests/bad.sh
printf '\n## Completed\n\n- First pass.\n\n**Proof**: 2026-11-01 · bash docs/tests/bad.sh · pass\n\n## Rework (round 1)\n\n**Why:** promote ran the Tests and they failed.\n' \
    >> "$SANDBOX/docs/tasks/next/100-original.md"
out="$(run_exec)"
assert_contains "sent back: the stale proof is dropped" "$out" "dropped its earlier pass's **Proof**: line"
assert_contains "sent back: the runner re-proves it" "$out" "▸ Proof: running"
assert_file "sent back, failing Tests: held in doing/ (#888)" "$SANDBOX/$D100"
assert_true "sent back, failing Tests: unproven" bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$SB_SRC/docs/sprintbias/lib.sh" "$SANDBOX/$D100"
assert_contains "sent back: the recap names it" "$out" "Held: #100 its **Tests** failed"

echo "Test 3c (#584): landing tidies ## Completed"
setup
cat > "$SANDBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
for f in docs/tasks/doing/*.md; do
  printf '\n## Completed\n\n**Summary**: did it\n\n## Test log\n\n- one failure\n\n### Files changed\na.sh\n\n## Completed\n\n### Decided\n- Decided: y\n' >> "$f"
done
. "$STUB_LIB" --stub; stub_end REVIEW
STUBEOF
out="$(run_exec)"
body="$(cat "$SANDBOX/$R100")"
assert_contains "landing: says it merged the second ## Completed" "$out" "Repaired: merged a second ## Completed into the first ($R100)"
assert_contains "landing: says it moved the stray section" "$out" "Repaired: moved ## Test log after ## Completed ($R100)"
assert_true "landing: one ## Completed left" [ "$(grep -c '^## Completed' "$SANDBOX/$R100")" = 1 ]
assert_true "landing: ## Test log now follows Completed's content" \
    [ "$(grep -n '^## Test log' "$SANDBOX/$R100" | cut -d: -f1)" -gt "$(grep -n '^- Decided: y' "$SANDBOX/$R100" | cut -d: -f1)" ]
assert_contains "landing: every line kept" "$body" "- one failure"

echo "Test 4: a worker's decision Outcome returns to next/, held on the person's decision task"
setup
out="$(STUB_END=decision run_exec)"
f="$SANDBOX/docs/tasks/next/100-original.md"
assert_file "Held task back in next/" "$f"
body="$(cat "$f" 2>/dev/null || true)"
assert_contains "Worker's Reason kept" "$body" "**Reason**: needs the production API key"
assert_contains "Test log kept" "$body" "## Test log"
assert_missing "Not restamped as incomplete" "$body" "run ended without"
assert_contains "Run names the reason" "$out" "needs the production API key"
d="$(ls "$SANDBOX"/docs/tasks/backlog/201-*.md 2>/dev/null | head -1)"
assert_file "Decision task filed in backlog/" "${d:-$SANDBOX/docs/tasks/backlog/201-missing.md}"
dbody="$(cat "$d" 2>/dev/null || true)"
assert_contains "Decision task is the person's" "$dbody" "**Owner**: human"
assert_contains "Decision task holds on the question" "$dbody" "**Safety hold**: needs the production API key"
assert_contains "Decision task is titled for the task" "$dbody" "Decide for #100: needs the production API key"
assert_contains "The task Depends on the decision" "$body" "**Depends on**: 201"
assert_contains "Run names the accept command" "$out" "./sprint.sh ship --accept 201"
assert_contains "journal: decision_filed" "$(cat "$SANDBOX"/docs/tmp/run-work-*.jsonl 2>/dev/null)" '"event":"decision_filed","task":"100-original.md","decision":"201"'
assert_missing "No blocked/ folder made" "$(ls "$SANDBOX/docs/tasks")" "blocked"

echo "Test 5: both emit prompts carry the loop"
setup
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 \
    bash "$WORK" 2>&1 || true)"
assert_contains "Orchestrated emit: fresh subagents" "$out" "OWN fresh subagent"
assert_contains "Orchestrated emit: test loop" "$out" "Test loop:"
assert_contains "Orchestrated emit: submit step" "$out" "Submit for review:"
assert_contains "Orchestrated emit: proof command" "$out" './sprint.sh proof <id> "<targeted test'
assert_missing "Orchestrated emit: proof format: no format line" "$out" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "Orchestrated emit: a worker's decision Outcome returns to next/" "$out" "**Result**: decision (a call only the
      person can make) → keep that Outcome and git mv it to docs/tasks/next/"
assert_missing "Orchestrated emit: no person's-decision stop" "$(printf '%s' "$out" | tr -s ' \n' '  ')" "needs a person's decision"
assert_contains "Orchestrated emit: a stopped-short task stays in doing/" "$out" "leave it in docs/tasks/doing/"
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 \
    bash "$WORK" 2>&1 || true)"
assert_contains "Sequential emit: one at a time" "$out" "ONE AT A TIME"
assert_contains "Sequential emit: test loop" "$out" "Test loop:"
assert_contains "Sequential emit: submit step" "$out" "Submit for review:"
assert_contains "Sequential emit: proof command" "$out" './sprint.sh proof <id> "<targeted test'
assert_missing "Sequential emit: proof format: no format line" "$out" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_missing "Sequential emit: no person's-decision stop" "$(printf '%s' "$out" | tr -s ' \n' '  ')" "needs a person's decision"


echo "Test 6: the checklist counts only tasks still in review/; emit spec names every call source"
setup
out="$(STUB_END=proof run_exec)"
assert_contains "Header counts the landed task" "$out" "▸ Your turn — 1 task(s) built and waiting for you"
# A name in TO_REVIEW whose file has gone (moved by another agent) is not counted.
fn="$(awk '/^_close_cmd\(\) \{/{f=1} /^_report_unproven\(\) \{/{exit} f' "$WORK")
$(awk '/^_report_human_review\(\) \{/{f=1} f; f&&/^}$/{exit}' "$(dirname "$WORK")/work-lib.sh")"
out="$(cd "$SANDBOX" && bash -c "$fn"'
    sprintbias_grounding_conflicts() { :; }; sprintbias_has_proof() { return 0; }
    REVIEW_DIR=docs/tasks/review; TO_REVIEW=(100-original.md 999-gone.md); _report_human_review' 2>&1)"
assert_contains "Missing file not counted" "$out" "▸ Your turn — 1 task(s)"
assert_missing "Missing file not listed" "$out" "#999"
setup
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 bash "$WORK" 2>&1 || true)"
assert_contains "Emit spec: suggestions the gate took" "$out" "suggestion the gate took"


echo "Test 7: the checklist's last step is one line"
setup
out="$(STUB_END=proof run_exec)"
assert_contains "No Tests: close with ship --accept" "$out" "→ ./sprint.sh ship --accept 100"
assert_missing "No hand move" "$out" "git mv docs/tasks/review/"
setup
printf '# Task 100: Original work\n\n**Tests**: docs/tests/t.sh\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' \
    > "$SANDBOX/docs/tasks/next/100-original.md"
mkdir -p "$SANDBOX/docs/tests"; printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t.sh"
out="$(STUB_END=proof run_exec)"
assert_contains "With Tests: close with ship <id>" "$out" "→ ./sprint.sh ship 100"
out="$(cd "$SANDBOX" && rm -f docs/tasks/*/*.md && printf '# Task 100: x\n\n## Questions\n\n**Status: READY**\n' > docs/tasks/next/100-x.md \
    && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 bash "$WORK" 2>&1 || true)"
assert_contains "Emit spec: close with ship --accept" "$out" "→ ./sprint.sh ship --accept <id>"

echo "Test 8 (#889): the harness proof leaves the whole-codebase suite to the platform suite"
# A board whose TEST_SUITE is docs/tests/suite.sh; suite.sh and ok.sh log each run and its arguments.
PB="$(mktemp -d)"
mkdir -p "$PB/docs/tasks"/{doing,review,done} "$PB/docs/tests" "$PB/docs/tmp"
cp -R "$SB_SRC/docs/sprintbias" "$PB/docs/sprintbias"; cp "$SB_SRC/sprint.sh" "$PB/sprint.sh"
printf 'TEST_SUITE=bash docs/tests/suite.sh\n' > "$PB/docs/sprintbias.conf"
printf '#!/usr/bin/env bash\necho "suite $*" >> docs/tmp/runs\n' > "$PB/docs/tests/suite.sh"
printf '#!/usr/bin/env bash\necho "ok $*" >> docs/tmp/runs\n' > "$PB/docs/tests/ok.sh"
ptask() { rm -f "$PB"/docs/tasks/doing/*.md "$PB/docs/tmp/runs"; printf '# Task 50: t\n\n**Tests**: %s\n\n## Done when (automated)\n\n- [x] x\n' "$1" > "$PB/docs/tasks/doing/50-t.md"; }
pruns() { cat "$PB/docs/tmp/runs" 2>/dev/null; }
pline() { grep '^\*\*Proof\*\*:' "$PB/docs/tasks/doing/50-t.md"; }
pproof() { (cd "$PB" && bash sprint.sh proof 50 "$@" </dev/null 2>&1); }
# fail: a task citing the suite beside its own check ran the whole suite on every proof.
ptask "docs/tests/suite.sh, docs/tests/ok.sh --only RetryAfterTests"
pproof >/dev/null || true
assert_missing "suite beside a targeted entry: the suite does not run" "$(pruns)" "suite"
assert_contains "the targeted entry runs with its filter arguments intact" "$(pruns)" "ok --only RetryAfterTests"
assert_contains "the Proof line names the suite it left" "$(pline)" "· left to the platform suite: bash docs/tests/suite.sh · pass"
assert_true "the line still reads as proof" sprintbias_has_proof "$PB/docs/tasks/doing/50-t.md"
# fail: a task whose outcome is the suite itself (#884) was proven without running it.
ptask "docs/tests/suite.sh"
pproof >/dev/null || true
assert_contains "suite-only task: the suite runs" "$(pruns)" "suite"
assert_missing "suite-only task: nothing is left to the platform suite" "$(pline)" "left to the platform suite"
# fail: a narrowed suite entry was mistaken for the whole run and skipped.
ptask "docs/tests/suite.sh --fast, docs/tests/ok.sh"
pproof >/dev/null || true
assert_contains "the suite with filter arguments is targeted: it runs" "$(pruns)" "suite --fast"
# fail: a person asking proof for the suite by name got it skipped.
ptask "docs/tests/suite.sh, docs/tests/ok.sh"
pproof "bash docs/tests/suite.sh" >/dev/null || true
assert_contains "an explicit command runs as given" "$(pruns)" "suite"
assert_missing "an explicit command leaves nothing to the platform suite" "$(pline)" "left to the platform suite"

echo "Test 8: (#922) a fix that lands closes the bug reports that wait on it"
# fail: a failure no plan member owned stayed in docs/bugs/ after its fix landed, so status kept counting it.
mkdir -p "$PB/docs/bugs"
pbug() { printf '# Bug %s: x

**Severity:** MEDIUM
**Created**: 2026-12-13
**Fix task**: #%s

## Problem

P
' "$1" "$2" > "$PB/docs/bugs/$1-x.md"; }
pbug 1 50; pbug 2 500; pbug 3 5
ptask "docs/tests/ok.sh"
pproof "false" >/dev/null || true
assert_file "a failing proof keeps the bug report open" "$PB/docs/bugs/1-x.md"
out="$(pproof)" || true
assert_true "a passing proof removes the report whose **Fix task** is the task" [ ! -e "$PB/docs/bugs/1-x.md" ]
assert_contains "…and says so" "$out" "Bug report closed: docs/bugs/1-x.md (fixed by #50)"
assert_file "a report for #500 stays (no prefix match)" "$PB/docs/bugs/2-x.md"
assert_file "a report for #5 stays" "$PB/docs/bugs/3-x.md"
rm -rf "$PB"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
