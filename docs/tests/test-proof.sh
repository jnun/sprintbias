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
# Sandboxed in a temp dir with a stub CLI; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$REPO/docs/sprintbias/scripts/work.sh"
# shellcheck source=/dev/null
source "$REPO/docs/sprintbias/lib.sh"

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
    cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/.TEMPLATE-task.md"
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
testmd="$(cat "$REPO/docs/sprintbias/guides/test.md")"
# Task 570: the loop's judgment lives in test.md; the rule names the steps and
# the output contract, and points at test.md through the test policy line.
assert_contains "Rule carries the test policy line" "$rule" "$(sprintbias_policy test)"
assert_contains "test.md: smallest testable outcome first" "$testmd" "smallest testable outcome first"
assert_contains "test.md: a task's Tests while it is built" "$testmd" "While a task is built, run its **Tests** until they pass"
assert_contains "test.md: full suite at plan close and before a release" "$testmd" "the full suite runs at plan close and before a release"
assert_contains "Rule: the worker runs the task's Tests" "$rule" "Run the task's **Tests** until they pass"
assert_missing "Rule: no open-ended targeted tests" "$rule" "and targeted tests"
assert_contains "Test log with its fields" "$rule" "## Test log (command, failing test, error excerpt)"
assert_contains "A person-only call → decision Outcome" "$rule" "**Result**: decision, **Reason**: <the question>"
assert_contains "A new problem → a backlog task" "$rule" './sprint.sh newtask "<problem>" --from-plan <its Plan>'
assert_missing "The rule names no blocked Outcome" "$rule" "**Result**: blocked"
assert_contains "test.md: audits a failing test first" "$testmd" "Audit a failing test before the code"
assert_contains "test.md: unexplained failure still lands" "$testmd" "Only a failure still unexplained lands without **Proof**"
assert_contains "test.md: environment-bound test is wrong" "$testmd" "leans on the local .env"
assert_contains "test.md: explained failure is fixed in this task" "$testmd" "this task's or not"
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
assert_eq "silent breaker: not-run line once" "1" "$(grep -c '^\*\*Breaker\*\*: not run (no result, 2026-11-12) — re-run: ./sprint.sh polish --break 77$' "$BRK_F")"
brk
assert_eq "silent breaker run twice: still one line" "1" "$(grep -c '^\*\*Breaker\*\*:' "$BRK_F")"
printf '# Task 77: Thing\n\n## Completed\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' > "$BRK_F"
BRK_WRITE=1 brk
assert_eq "breaker that writes its line: left unchanged" "1" "$(grep -c '^\*\*Breaker\*\*: 2 cases tried' "$BRK_F")"
assert_eq "breaker that writes its line: no not-run line" "0" "$(grep -c 'no result' "$BRK_F")"
# Breaker (#544): a timed-out line already there is the one line; a clean re-run adds none.
printf '# Task 77: Thing\n\n## Completed\n\n**Breaker**: not run (timed out after 5s, 2026-11-11) — re-run: ./sprint.sh polish --break 77\n' > "$BRK_F"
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
assert_contains "breaker notes go on the Breaker line (#451)" "$brule" "Your notes go on the **Breaker**: line"
assert_contains "breaker files a flake as a bug, never drops the proof (#585)" "$brule" "A failure that does not reproduce on rerun is a flaky test: file it with ./sprint.sh newbug \"Flaky test: <cmd> (#<id>)\", never by removing **Proof**:."
assert_contains "Unproven label" "$rule" "$SPRINTBIAS_UNPROVEN_LABEL"
assert_contains "Asks for the history summary" "$rule" "open ## Completed with **Summary**:"
assert_contains "test.md: a test per named case and its class" "$testmd" "Test each case the task names"
assert_contains "Rule points at test.md ## Edge cases" "$rule" "## Edge cases say how"
assert_missing "Rule carries no edge-case class list" "$rule" "Empty, one, many, malformed"
# One wording on all three surfaces, so one grep keeps prompt, manual and help in step.
loop_phrase="build, test, adjust, resolve, fix, submit, in that order"
assert_contains "Rule names the six steps in order" "$rule" "$loop_phrase"
assert_contains "Manual names the six steps in order" "$(cat "$REPO/DOCUMENTATION.md")" "$loop_phrase"
assert_contains "work help names the six steps in order" "$(cat "$REPO/docs/sprintbias/help/work.md")" "$loop_phrase"
# Task 713: the manual's Test loop is one line that names the steps and
# points at test.md, the one home of how each step runs.
manual_loop="$(sed -n '/^\*\*Test loop\*\* (every worker)/,/^$/p' "$REPO/DOCUMENTATION.md" | tr '\n' ' ')"
assert_contains "Manual Test loop points at test.md" "$manual_loop" "docs/sprintbias/guides/test.md"
assert_missing "Manual restates no loop step" "$manual_loop" "Build the smallest"
lines=$(printf '%s\n' "$rule" | wc -l | tr -d ' ')
# 10: task 570 moved the loop's judgment and the edge-case classes to test.md.
assert_true "Rule stays short (<= 10 lines, got $lines)" [ "$lines" -le 10 ]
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
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n~~~ `x`\n%s\n~~~\n' "$filled" > "$tmpf"
assert_true "A tilde fence's info string may hold a backtick (#554)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$tmpf"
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
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n~~~\n%s\n%s\n~~~\n' "$bt" "$filled" > "$tmpf"
assert_true "A backtick line inside a tilde fence does not close it (#554 breaker)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\n\n## Completed\n\n%s\n%sbash\n%s\n%s\n' "$bt" "$bt" "$filled" "$bt" > "$tmpf"
assert_true "An info-string line inside a fence does not close it (#554 breaker)" \
    bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$tmpf"
printf '# Task 1: x\r\n\r\n## Completed\r\n\r\n%s\r\nx\r\n%s  \r\n%s\r\n' "$bt" "$bt" "$filled" > "$tmpf"
assert_true "A CRLF closing fence with trailing spaces closes (#554 breaker)" sprintbias_has_proof "$tmpf"
# The task index reads proof the same way.
idxd="$(mktemp -d)"; mkdir -p "$idxd/docs/tasks/review"
printf '# Task 9: x\n\n## Notes\n\n%s` %s `%s about fences\n\n## Completed\n\n%s\n' \
    "$bt" "$bt" "$bt" "$filled" > "$idxd/docs/tasks/review/9-x.md"
idx_proof="$(cd "$idxd" && bash -c 'source "$1" 2>/dev/null; sprintbias_task_index_build; echo "${SPRINTBIAS_IDX_PROOF[9]:-0}"' _ "$REPO/docs/sprintbias/lib.sh")"
assert_true "The task index counts that proof too (#554)" [ "$idx_proof" = 1 ]
printf '# Task 9: x\r\n\r\n## Test log\r\n\r\n%s\r\n%s\r\n%s\r\n\r\n## Completed\r\n\r\n%s\r\n' \
    "$bt4" "$bt" "$bt4" "$filled" > "$idxd/docs/tasks/review/9-x.md"
idx_proof="$(cd "$idxd" && bash -c 'source "$1" 2>/dev/null; sprintbias_task_index_build; echo "${SPRINTBIAS_IDX_PROOF[9]:-0}"' _ "$REPO/docs/sprintbias/lib.sh")"
assert_true "The task index reads a CRLF report fence holding an unclosed fence (#554 breaker)" [ "$idx_proof" = 1 ]
cp -R "$REPO/docs/sprintbias" "$idxd/docs/sprintbias"
st_out="$(bash "$idxd/docs/sprintbias/scripts/status-task.sh" 9 2>&1 || true)"
assert_contains "status <id> shows that proof (#554 breaker)" "$st_out" "2026-10-08"
# Task 451: the result field (after the last ' · ') starts with the word
# pass, and the line counts anywhere after ## Completed — through the live
# reader, the task index and status <id> alike.
no_proof() { bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$1"; }
idx_of() { (cd "$idxd" && bash -c 'source "$1" 2>/dev/null; sprintbias_task_index_build; echo "${SPRINTBIAS_IDX_PROOF[9]:-0}"' _ "$REPO/docs/sprintbias/lib.sh"); }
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
assert_contains "Exec prompt has the test loop" "$prompt" "Test loop:"
assert_contains "Exec prompt has the submit step" "$prompt" "Submit for review:"
assert_contains "Exec prompt has the proof command" "$prompt" './sprint.sh proof <id> "<targeted test'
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
assert_true "Tests none: unproven" bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$SANDBOX/$R100"
assert_contains "Tests none: recap names the proof command with <cmd>" "$out" "#100 $SPRINTBIAS_UNPROVEN_LABEL → ./sprint.sh proof 100 \"<cmd>\""

with_tests docs/tests/bad.sh
out="$(run_exec)"
assert_file "failing proof: lands in review/" "$SANDBOX/$R100"
assert_true "failing proof: unproven" bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$SANDBOX/$R100"
assert_contains "failing proof: the failure is in ## Test log" "$(cat "$SANDBOX/$R100")" "proof failed: bash docs/tests/bad.sh · exit 1"
assert_contains "failing proof: recap names the rerun" "$out" "#100 $SPRINTBIAS_UNPROVEN_LABEL → ./sprint.sh proof 100"
assert_missing "failing proof: no <cmd> placeholder when Tests names checks" "$out" "proof 100 \"<cmd>\""

with_tests docs/tests/ok.sh
out="$(STUB_END=proof run_exec)"
assert_contains "already proven: not re-proved" "$out" "· Proof: skipped — the worker proved it"
assert_true "already proven: the suite never ran" [ ! -f "$SANDBOX/docs/tmp/ok-runs" ]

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
assert_true "sent back, failing Tests: lands unproven" bash -c 'source "$1"; ! sprintbias_has_proof "$2"' _ "$REPO/docs/sprintbias/lib.sh" "$SANDBOX/$R100"
assert_contains "sent back: the recap names it" "$out" "#100 $SPRINTBIAS_UNPROVEN_LABEL → ./sprint.sh proof 100"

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
out="$(STUB_END=proof run_exec)"
assert_contains "With Tests: close with ship <id>" "$out" "→ ./sprint.sh ship 100"
out="$(cd "$SANDBOX" && rm -f docs/tasks/*/*.md && printf '# Task 100: x\n\n## Questions\n\n**Status: READY**\n' > docs/tasks/next/100-x.md \
    && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 bash "$WORK" 2>&1 || true)"
assert_contains "Emit spec: close with ship --accept" "$out" "→ ./sprint.sh ship --accept <id>"

# ── Routing off the structured run outcome (task 382) ──────────────────
# A stub named `claude` on PATH runs under the real Claude profile, so the
# router reads SPRINTBIAS_RUN_OUTCOME from a real stream-json log. Each call
# finishes the task named in its prompt per STUB_<id> (default: done):
#   done     — ## Completed, clean result
#   crash    — error_during_execution result, exit 0 (the mid-response drop)
#   nostart  — no output, exit 1
#   turns    — error_max_turns result, exit 1
#   budget   — error_max_budget_usd result (live shape), exit 1
#   silent   — clean result, no ## Completed, every call
#   late     — clean result, no ## Completed; ## Completed on the next call
#   decision — worker's own ## Outcome **Result**: decision, clean result
setup_claude() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,backlog,done} "$SANDBOX/docs/tmp" "$SANDBOX/bin"
    decision_inputs
    local id
    for id in "$@"; do
        printf '# Task %s: Work %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$id" "$id" \
            > "$SANDBOX/docs/tasks/next/$id-item.md"
    done
    cat > "$SANDBOX/bin/claude" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
f="$(grep -oE 'docs/tasks/doing/[0-9]+-item\.md' <<<"$prompt" | head -1)"
id="$(basename "$f")"; id="${id%%-*}"
echo "$id" >> docs/tmp/stub-calls
n="$(grep -c "^$id\$" docs/tmp/stub-calls)"
printf '%s' "$prompt" > "docs/tmp/stub-prompt-$id-$n.txt"
mode="$(eval "printf '%s' \"\${STUB_$id:-done}\"")"
. "$STUB_LIB" --stub; ok="$(stub_result --set is_error=false --raw done)"
# okv WORD -> the success line ending with WORD's JSON result.
okv() { stub_result --set is_error=false "$1"; }
[ "$mode" = nostart ] && exit 1
printf '%s\n' '{"type":"system","subtype":"init","session_id":"s1"}'
case "$mode" in
  done)    printf '\n## Completed\n\n- Edited sample.txt\n' >> "$f"; okv REVIEW ;;
  crash)   stub_result --error error_during_execution --set num_turns=2 ;;
  turns)   STUB_RC=1 stub_end --error error_max_turns --set num_turns=9 ;;
  budget)  STUB_RC=1 stub_end --error error_max_budget_usd --drop num_turns --drop duration_ms --drop total_cost_usd --set result=null --set 'errors=["Reached maximum budget ($5)"]' ;;
  silent)  printf '%s\n' "$ok" ;;
  late)    if [ "$n" -ge 2 ]; then printf '\n## Completed\n\n- Finished on the nudge\n' >> "$f"; okv REVIEW; else printf '%s\n' "$ok"; fi ;;
  decision) printf '\n## Outcome\n**Result**: decision\n**Reason**: needs the production API key\n' >> "$f"; okv DECISION ;;
esac
STUBEOF
    chmod +x "$SANDBOX/bin/claude"
}
run_claude() {
    (cd "$SANDBOX" && PATH="$SANDBOX/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude \
        SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_BUDGET_WORK=5 NO_COLOR=1 SPRINTBIAS_BREAK=off bash "$WORK" "$@" 2>&1) || true
}
in_dir() { [ -f "$SANDBOX/docs/tasks/$1/$2-item.md" ]; }
calls_for() { grep -c "^$1\$" "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
journal() { cat "$SANDBOX"/docs/tmp/run-work-*.jsonl 2>/dev/null || true; }

# route_matrix MODE: task 100 runs the scenario; under parallel a clean task
# 101 runs beside it so the pool (not the one-task sequential path) routes it.
route_matrix() {
    local mode="$1" extra=() ids="100" body out
    if [ "$mode" = parallel ]; then extra=(--jobs 2); ids="100 101"; fi

    echo "Test 8 ($mode): error_during_execution stays in doing/ stamped failed"
    setup_claude $ids
    out="$(STUB_100=crash run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "crash stays in doing/" in_dir doing 100
    assert_true "crash never returns to next/" eval '! in_dir next 100'
    body="$(cat "$SANDBOX/docs/tasks/doing/100-item.md" 2>/dev/null || true)"
    assert_contains "stamped failed" "$body" "**Result**: failed"
    assert_contains "stamp names the outcome" "$body" "run ended error"
    assert_contains "resume needs no --force" "$out" "Resume: ./sprint.sh work 100"
    assert_missing "no --force in the resume line" "$out" "work 100 --force"
    assert_contains "journal crashed event carries the outcome" "$(journal)" '"event":"crashed","task":"100-item.md","outcome":"error"'
    if [ "$mode" = parallel ]; then
        assert_true "the clean task beside it lands" in_dir review 101
        assert_contains "journal routed event carries the outcome" "$(journal)" '"event":"routed","task":"101-item.md","dest":"review","outcome":"finished"'
    fi

    echo "Test 9 ($mode): a CLI that never streams, and max_turns, route like a crash"
    setup_claude $ids
    out="$(STUB_100=nostart run_claude ${extra[@]+"${extra[@]}"})"
    # The log still holds the provider banner, so this reads error (no_start
    # needs an empty log); both take the crash route.
    assert_true "a CLI that never streamed stays in doing/" in_dir doing 100
    assert_contains "journal: crashed" "$(journal)" '"event":"crashed","task":"100-item.md"'
    setup_claude $ids
    out="$(STUB_100=turns run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "max_turns stays in doing/" in_dir doing 100
    assert_contains "journal: max_turns" "$(journal)" '"outcome":"max_turns"'

    echo "Test 10 ($mode): a spent budget returns to next/ stamped budget, not resumed this run"
    setup_claude $ids
    out="$(STUB_100=budget run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "budget → next/" in_dir next 100
    body="$(cat "$SANDBOX/docs/tasks/next/100-item.md" 2>/dev/null || true)"
    assert_contains "stamped budget" "$body" "**Result**: budget"
    assert_contains "names the cap and the levers" "$body" 'hit the $5 cap: raise BUDGET_WORK or split the task'
    assert_true "budget run is not resumed" [ "$(calls_for 100)" = "1" ]
    assert_contains "journal: budget" "$(journal)" '"dest":"next","outcome":"budget","reason":"budget"'

    echo "Test 11 ($mode): finished without ## Completed gets one nudge, then stays stamped incomplete"
    setup_claude $ids
    out="$(STUB_100=silent run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "resumed exactly once inline (2 calls)" [ "$(calls_for 100)" = "2" ]
    assert_contains "the resume carries the nudge" "$(cat "$SANDBOX/docs/tmp/stub-prompt-100-2.txt" 2>/dev/null)" "ended without ## Completed or its JSON result"
    assert_true "incomplete stays in doing/" in_dir doing 100
    assert_true "incomplete never returns to next/" eval '! in_dir next 100'
    assert_contains "stamped incomplete" "$(cat "$SANDBOX/docs/tasks/doing/100-item.md" 2>/dev/null)" "**Result**: incomplete"
    assert_contains "recap names the resume command" "$out" "→ ./sprint.sh work 100"
    assert_contains "journal: routed to doing" "$(journal)" '"dest":"doing","outcome":"finished","reason":"incomplete"'

    echo "Test 12 ($mode): the nudge that finishes lands in review/"
    setup_claude $ids
    out="$(STUB_100=late run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "late finisher lands in review/" in_dir review 100
    assert_missing "no incomplete stamp" "$(cat "$SANDBOX/docs/tasks/review/100-item.md" 2>/dev/null)" "**Result**: incomplete"

    echo "Test 13 ($mode): a worker's decision Outcome → next/, held on a decision task, no nudge"
    setup_claude $ids
    out="$(STUB_100=decision run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "worker-decision → next/" in_dir next 100
    body="$(cat "$SANDBOX/docs/tasks/next/100-item.md" 2>/dev/null || true)"
    assert_contains "Reason kept" "$body" "needs the production API key"
    assert_contains "held on the filed decision" "$body" "**Depends on**: 201"
    assert_contains "decision task carries the question" \
        "$(cat "$SANDBOX"/docs/tasks/backlog/201-*.md 2>/dev/null)" "**Safety hold**: needs the production API key"
    assert_true "no nudge for a worker that stopped on a decision" [ "$(calls_for 100)" = "1" ]

    echo "Test 14 ($mode): a clean finish lands in review/ and keeps the no-proof warning"
    setup_claude $ids
    out="$(run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "finished → review/" in_dir review 100
    assert_contains "no-proof warning stays" "$out" "No **Proof**: line — $SPRINTBIAS_UNPROVEN_LABEL"
    assert_contains "journal run event carries the pid" "$(journal)" '"event":"run","pid":"'
    assert_contains "journal ends with run_end" "$(journal | tail -1)" '"event":"run_end"'
}
route_matrix sequential
route_matrix parallel

# ══════════════════════════════════════════════════════════════════════
# Test: ./sprint.sh proof <id> ["<cmd>" …] [--dry-run] (task 583).
#
#   Pass writes one Proof line last in ## Completed (replacing any earlier one,
#   opening the section when missing); no command runs the **Tests** checks;
#   several commands all must pass and join with '; '; a failure removes every
#   Proof line (also one below a later ## Test log), logs the tail (failure lines and
#   summary first, task 655) and passes the exit code through; usage errors exit 2; --dry-run changes nothing;
#   sprintbias_has_proof and status <id> agree with what was written.
#
# Sandboxed install-shaped board; no AI. Discovered by run-all.sh.
# ══════════════════════════════════════════════════════════════════════
echo "=== proof-command ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set +e -uo pipefail

ROOT="$REPO"
PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()  { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3' in: $2)"; fi; }
lacks(){ if grep -qF -- "$3" <<<"$2"; then bad "$1 (did not expect '$3')"; else ok "$1"; fi; }
# note NAME BUG ID — BUG's ## Notes holds proof's line for #ID: date and time, no run count (#790).
note() { if sed -n '/^## Notes/,$p' "$2" | grep -qE "^- $TODAY [0-9]{2}:[0-9]{2} · #$3 · 1 of 2 runs failed\$"; then ok "$1"; else bad "$1 (no timed #$3 note in: $(sed -n '/^## Notes/,$p' "$2"))"; fi; }
eq()   { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', want '$3')"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
B="$TMP/board"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done} "$B/docs/plans" "$B/docs/tests" "$B/sub/dir"
cp -R "$ROOT/docs/sprintbias" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias.local.conf"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
git -C "$B" init -q
printf '#!/usr/bin/env bash\necho green "$@"\n' > "$B/docs/tests/ok.sh"
printf '#!/usr/bin/env bash\nfor i in $(seq 1 30); do echo line$i; done\necho "\\`\\`\\`"\nexit 7\n' > "$B/docs/tests/bad.sh"
TODAY="$(date +%Y-%m-%d)"
mkdir -p "$B/docs/bugs"; cp "$ROOT/docs/bugs/.TEMPLATE-bug.md" "$B/docs/bugs/"
# flaky.sh NAME N: fails (exit 4) its first N runs, counted in docs/tmp/NAME.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp; n=$(cat docs/tmp/$1 2>/dev/null || echo 0); echo $((n+1)) > docs/tmp/$1\nif [ "$n" -lt "$2" ]; then for i in $(seq 1 25); do echo "flake$i"; done; exit 4; fi\necho steady\n' > "$B/docs/tests/flaky.sh"
runs() { cat "$B/docs/tmp/$1" 2>/dev/null || echo 0; }
bugs() { ls "$B"/docs/bugs/[0-9]*.md 2>/dev/null | grep -c . || true; }
setcfg() { printf '%s\n' "$1" > "$B/docs/sprintbias.local.conf"; }

task() {  # task FOLDER ID TESTS [BODY]
    printf '# Task %s: t\n\n**Depends on**: none\n**Tests**: %s\n\n## Done when (automated)\n\n- [ ] x\n%s' \
        "$2" "$3" "${4:-}" > "$B/docs/tasks/$1/$2-t.md"
}
f() { printf '%s' "$B/docs/tasks/$1/$2-t.md"; }
proof() { (cd "$B/sub/dir" && bash ../../sprint.sh proof "$@" </dev/null 2>&1); }
proven() { (cd "$B" && source docs/sprintbias/lib.sh && sprintbias_has_proof "$1"); }
nproof() { grep -c '^\*\*Proof\*\*:' "$1" || true; }

echo "▸ pass: given command, no ## Completed yet, run from a subfolder"
task doing 10 none
out="$(proof 10 "pwd")"; rc=$?
eq "exit 0" "$rc" 0
has "command ran from the project root" "$out" "$B"
eq "one Proof line" "$(nproof "$(f doing 10)")" 1
eq "opened a column-0 ## Completed" "$(grep -c '^## Completed$' "$(f doing 10)")" 1
eq "line is the last line" "$(tail -1 "$(f doing 10)")" "**Proof**: $TODAY · pwd · pass"
proven "$(f doing 10)" && ok "has_proof reads it proven" || bad "has_proof reads it proven"
[ -f "$(f doing 10)" ] && ok "file not moved" || bad "file not moved"
st="$(cd "$B" && bash sprint.sh status 10 </dev/null 2>&1)"
has "status <id> prints the line" "$st" "$TODAY · pwd · pass"

echo "▸ pass: replaces an earlier line, goes last in ## Completed, before ## Test log"
task review 11 none $'\n## Completed\n\n**Summary**: s\n\n**Proof**: 2020-01-01 · old · pass\n\n### Files changed\na.sh\n\n## Test log\n\n- old entry\n**Proof**: 2020-01-02 · older · pass\n'
proof 11 "true" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "exactly one Proof line" "$(nproof "$(f review 11)")" 1
lacks "old lines gone" "$(cat "$(f review 11)")" "2020-01-0"
prev="$(grep -B2 '^## Test log' "$(f review 11)" | head -1)"
eq "Proof sits just before ## Test log" "$prev" "**Proof**: $TODAY · true · pass"
has "Files changed kept" "$(cat "$(f review 11)")" "a.sh"

echo "▸ pass: fenced and hint Proof-shaped text stays untouched"
task doing 12 none $'\n## Completed\n\n```\n**Proof**: 2020-01-01 · fenced · pass\n```\n'
proof 12 "true" >/dev/null
has "fenced line kept" "$(cat "$(f doing 12)")" "2020-01-01 · fenced · pass"
eq "one new line outside the fence" "$(tail -1 "$(f doing 12)")" "**Proof**: $TODAY · true · pass"

echo "▸ no command: runs the **Tests** checks, with arguments"
task doing 13 '`docs/tests/ok.sh --fast`, docs/tests/ok.sh'
out="$(proof 13)"; rc=$?
eq "exit 0" "$rc" 0
has "argument passed" "$out" "green --fast"
eq "line names the built commands" "$(tail -1 "$(f doing 13)")" "**Proof**: $TODAY · bash docs/tests/ok.sh --fast; bash docs/tests/ok.sh · pass"

echo "▸ neither a command nor checks: exit 2, one line naming both ways"
task doing 14 'run it by hand'
out="$(proof 14)"; rc=$?
eq "exit 2" "$rc" 2
eq "one line" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" 1
has "names a given command" "$out" "proof 14 \"<cmd>\""
has "names the Tests line" "$out" "**Tests**"
task doing 15 none
out="$(proof 15)"; eq "Tests none exits 2" "$?" 2

echo "▸ several commands: all must pass, joined with '; '"
task doing 16 none
proof 16 "true" "echo b" >/dev/null
eq "joined" "$(tail -1 "$(f doing 16)")" "**Proof**: $TODAY · true; echo b · pass"
task doing 17 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
proof 17 "true" "exit 5" "echo never" >/dev/null; rc=$?
eq "second fails → its code" "$rc" 5
eq "no Proof line left" "$(nproof "$(f doing 17)")" 0

echo "▸ failure: removes the line (also below ## Test log), logs the tail, passes the code"
task review 18 none $'\n## Completed\n\n**Summary**: s\n\n## Test log\n\n- earlier\n\n**Proof**: 2020-01-01 · x · pass\n'
proven "$(f review 18)" && ok "starts proven" || bad "starts proven"
out="$(proof 18 "bash docs/tests/bad.sh")"; rc=$?
eq "exit 7 passed through" "$rc" 7
eq "no Proof line" "$(nproof "$(f review 18)")" 0
proven "$(f review 18)" && bad "reads unproven" || ok "reads unproven"
body="$(cat "$(f review 18)")"
has "log line" "$body" "- $TODAY · proof failed: bash docs/tests/bad.sh · exit 7"
has "tail kept" "$body" "      line30"
lacks "older output trimmed to the last 20 lines" "$body" "      line11"
has "line12 is the first kept" "$body" "      line12"
eq "one ## Test log, the existing one" "$(grep -c '^## Test log$' "$(f review 18)")" 1
has "fence marker escaped" "$body" '\```'
st="$(cd "$B" && bash sprint.sh status 18 </dev/null 2>&1)"
lacks "status shows no proof" "$st" "2020-01-01 · x · pass"
# A later pass after a failure still reads proven (the log opened no fence).
proof 18 "true" >/dev/null
proven "$(f review 18)" && ok "pass after a failure reads proven" || bad "pass after a failure reads proven"
[ -f "$(f review 18)" ] && ok "never moved" || bad "never moved"

echo "▸ #655 failure lines: kept in order however early, plus the summary line"
printf '#!/usr/bin/env bash\necho start\necho "  FAIL: early one"\nprintf "\\x60\\x60\\x60 ✗ fenced\\r\\n"\necho "not ok 3 - third"\necho "Error: fourth"\necho "failover and error-free prose"\nfor i in $(seq 1 40); do echo pad$i; done\necho "Results: 1 passed, 4 failed"\necho\nexit 1\n' > "$B/docs/tests/early.sh"
task doing 19 none
proof 19 "bash docs/tests/early.sh" >/dev/null; rc=$?
eq "exit 1 passed through" "$rc" 1
lg="$(sed -n '/^## Test log/,$p' "$(f doing 19)")"
has "FAIL line kept" "$lg" "        FAIL: early one"
has "not ok line kept" "$lg" "      not ok 3 - third"
has "Error line kept" "$lg" "      Error: fourth"
has "summary line kept" "$lg" "      Results: 1 passed, 4 failed"
eq "in output order" "$(grep -o 'early one\|fenced\|third\|fourth\|Results' <<<"$lg" | tr '\n' ' ')" "early one fenced third fourth Results "
has "fence on a failure line escaped" "$lg" '      \``` ✗ fenced'
lacks "CR stripped" "$lg" $'\r'
lacks "padding left out" "$lg" "pad40"
lacks "lowercase prose not a failure" "$lg" "failover"
eq "the code fence count is even" "$(( $(grep -c '^ *```' "$(f doing 19)") % 2 ))" 0

echo "▸ #655 100 FAIL lines: bounded at 40, one line counts the cut"
printf '#!/usr/bin/env bash\nfor i in $(seq 1 100); do echo "FAIL: case$i"; done\necho "Results: 0 passed, 100 failed"\nexit 1\n' > "$B/docs/tests/many.sh"
task doing 20 none
proof 20 "bash docs/tests/many.sh" >/dev/null
blk="$(sed -n '/^## Test log/,$p' "$(f doing 20)" | grep '^      ')"
n="$(grep -c . <<<"$blk")"
[ "$n" -le 40 ] && ok "at most 40 lines ($n)" || bad "at most 40 lines ($n)"
has "first failure kept" "$blk" "      FAIL: case1"
has "30th failure kept" "$blk" "      FAIL: case30"
lacks "31st left out" "$blk" "case31"
eq "one cut line" "$(grep -c '… 70 more failure lines' <<<"$blk")" 1
eq "summary last" "$(tail -1 <<<"$blk")" "      Results: 0 passed, 100 failed"

echo "▸ a suite whose PASS lines say fail: the real failure is kept (plan 48 sign-off)"
{ for i in $(seq 1 45); do echo "  PASS: a FAIL line $i is kept, an Error named"; done
  echo "ok 3 - error path"; echo "  ▸ script FAIL (test-slow.sh) timed out after 400s · 402s"
  for i in $(seq 1 25); do echo "  PASS: after $i"; done; echo "▸ Suite: 62 passed, 1 failed"; } > "$B/suite.log"
blk="$(bash -c 'source "$1/docs/sprintbias/lib.sh"; sprintbias_tail_block "$2"' _ "$ROOT" "$B/suite.log")"
has "the timed-out script is named" "$blk" "script FAIL (test-slow.sh) timed out"
lacks "no PASS line kept" "$blk" "PASS:"
lacks "no TAP ok line kept" "$blk" "ok 3"
eq "summary last" "$(tail -1 <<<"$blk")" "      ▸ Suite: 62 passed, 1 failed"

echo "▸ wrong folder or no such id: exit 2, one line naming where"
task next 30 none
out="$(proof 30 "true")"; rc=$?
eq "next/ exits 2" "$rc" 2
has "names the folder" "$out" "next/"
eq "one line" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" 1
task done 31 none
out="$(proof 31 "true")"; eq "done/ exits 2" "$?" 2
lacks "done/ untouched" "$(cat "$(f done 31)")" "Proof"
out="$(proof 999 "true")"; rc=$?
eq "no such id exits 2" "$rc" 2
has "says no task" "$out" "No task 999"
out="$(proof abc)"; eq "bad id exits 2" "$?" 2

echo "▸ --dry-run: runs nothing, changes nothing, prints commands and line"
task doing 40 'docs/tests/ok.sh'
before="$(cat "$(f doing 40)")"
out="$(proof 40 --dry-run)"; rc=$?
eq "exit 0" "$rc" 0
has "prints the command" "$out" "bash docs/tests/ok.sh"
has "prints the line" "$out" "**Proof**: $TODAY · bash docs/tests/ok.sh · pass"
lacks "ran nothing" "$out" "green"
eq "file unchanged" "$(cat "$(f doing 40)")" "$before"
out="$(proof 40 "touch $B/made" --dry-run)"
[ -e "$B/made" ] && bad "dry-run ran the command" || ok "dry-run ran no given command"

echo "▸ breaker: legacy **Proven by** reads as promote reads it"
printf '# Task 50: t\n\n**Proven by**: docs/tests/ok.sh\n' > "$(f doing 50)"
out="$(proof 50)"; rc=$?
eq "exit 0" "$rc" 0
eq "ran the Proven by check" "$(tail -1 "$(f doing 50)")" "**Proof**: $TODAY · bash docs/tests/ok.sh · pass"

echo "▸ breaker: output that is not UTF-8 still logs and passes the code"
task doing 51 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
out="$(proof 51 "printf '\\xff\\xfe bad\\n'; exit 3")"; rc=$?
eq "exit 3 passed through" "$rc" 3
has "log line written" "$(cat "$(f doing 51)")" "proof failed:"
eq "no Proof line" "$(nproof "$(f doing 51)")" 0

echo "▸ breaker: a ## Test log quoted in a fence is not the section"
task doing 52 none $'\n## Notes\n\n```\n## Test log\n- example\n```\n\n## Completed\n\nx\n'
proof 52 "exit 1" >/dev/null
eq "a real ## Test log opened" "$(grep -c '^## Test log$' "$(f doing 52)")" 2
has "log line sits under the real one" "$(grep -A2 '^## Test log$' "$(f doing 52)" | tail -1)" "- $TODAY · proof failed: exit 1 · exit 1"
lacks "fence content untouched" "$(sed -n '/^```$/,/^```$/p' "$(f doing 52)")" "proof failed"

echo "▸ breaker: run twice after a CRLF file keeps one line, still read proven"
printf '# Task 53: t\r\n\r\n**Tests**: none\r\n\r\n## Completed\r\n\r\n**Proof**: 2020-01-01 · x · pass\r\n\r\n## Test log\r\n' > "$(f doing 53)"
proof 53 true >/dev/null; proof 53 true >/dev/null
eq "one Proof line" "$(nproof "$(f doing 53)")" 1
proven "$(f doing 53)" && ok "CRLF file reads proven" || bad "CRLF file reads proven"

echo "▸ #585 flaky: fails once, passes on a rerun → flaky line, one Test log line, one bug"
task doing 60 none
out="$(proof 60 "bash docs/tests/flaky.sh a 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "ran twice" "$(runs a)" 2
eq "flaky Proof line, real counts" "$(tail -1 "$(f doing 60)")" "**Proof**: $TODAY · bash docs/tests/flaky.sh a 1 · pass (flaky: 1 of 2 runs failed)"
proven "$(f doing 60)" && ok "flaky line reads proven" || bad "flaky line reads proven"
eq "one bug filed" "$(bugs)" 1
BUG="$(ls "$B"/docs/bugs/[0-9]*.md | head -1)"; BREL="docs/bugs/$(basename "$BUG")"
has "bug title" "$(head -1 "$BUG")" ": Flaky test: bash docs/tests/flaky.sh a 1 (#60)"
bp="$(sed -n '/^## Problem/,/^## Steps/p' "$BUG")"
has "Problem: exit code" "$bp" "exited 4"
has "Problem: last line of the failing run" "$bp" "      flake25"
has "Problem: 20 lines kept" "$bp" "      flake6"
eq "Problem: older lines trimmed" "$(grep -cx '      flake5' <<<"$bp")" 0
has "Problem: block lead-in" "$bp" "Its failing output:"
lacks "Problem: no last-20 wording" "$bp" "Its last 20 lines"
lacks "template comments gone" "$(cat "$BUG")" "<!--"
note "Notes carries the dated, timed line" "$BUG" 60
eq "one Test log line" "$(grep -c 'flaky:' <(sed -n '/^## Test log/,/^## Completed/p' "$(f doing 60)"))" 1
has "Test log names the flake and the bug" "$(cat "$(f doing 60)")" "flaky: bash docs/tests/flaky.sh a 1 · 1 of 2 runs failed (last exit 4), then passed · filed $BREL"
has "output says flaky" "$out" "Flaky:"

echo "▸ #585 flaky again: same command, another task → no new bug, one Notes line"
task doing 61 none
rm -f "$B/docs/tmp/a"
proof 61 "bash docs/tests/flaky.sh a 2" >/dev/null
eq "different args: a new bug" "$(bugs)" 2
rm -f "$B/docs/tmp/a"
out="$(proof 61 "bash docs/tests/flaky.sh a 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "same command: still two bugs" "$(bugs)" 2
eq "two Notes lines on the first bug" "$(grep -c ' runs failed$' "$BUG")" 2
note "second note names task 61" "$BUG" 61
has "Test log says noted" "$(cat "$(f doing 61)")" "noted on $BREL"
eq "one Proof line" "$(nproof "$(f doing 61)")" 1

echo "▸ #585 fails on every run → unproven, last failure logged, its code"
task doing 62 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
rm -f "$B/docs/tmp/b"
nb="$(bugs)"
out="$(proof 62 "bash docs/tests/flaky.sh b 9")"; rc=$?
eq "exit 4" "$rc" 4
eq "ran 3 times (default 2 reruns)" "$(runs b)" 3
eq "no Proof line" "$(nproof "$(f doing 62)")" 0
has "log says all runs failed" "$(cat "$(f doing 62)")" "proof failed: bash docs/tests/flaky.sh b 9 · exit 4 · failed all 3 runs"
eq "no bug for a steady failure" "$(bugs)" "$nb"

echo "▸ #585 several commands: each reruns on its own; any flake marks the line"
task doing 63 none
rm -f "$B/docs/tmp/c" "$B/docs/tmp/d"
proof 63 "true" "bash docs/tests/flaky.sh c 1" "bash docs/tests/flaky.sh d 2" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "c ran twice" "$(runs c)" 2
eq "d ran three times" "$(runs d)" 3
eq "line sums the runs" "$(tail -1 "$(f doing 63)")" "**Proof**: $TODAY · true; bash docs/tests/flaky.sh c 1; bash docs/tests/flaky.sh d 2 · pass (flaky: 3 of 6 runs failed)"
eq "a Test log line per flaky command" "$(grep -c ' · flaky: ' "$(f doing 63)")" 2
task doing 64 none
rm -f "$B/docs/tmp/e"
proof 64 "bash docs/tests/flaky.sh e 1" "exit 6" >/dev/null; rc=$?
eq "a later steady failure still fails" "$rc" 6
eq "no Proof line" "$(nproof "$(f doing 64)")" 0

echo "▸ #585 PROOF_RERUNS: 0 off, empty = 2, malformed = 2 with one warning"
setcfg "PROOF_RERUNS=0"
task doing 65 none; rm -f "$B/docs/tmp/g"
proof 65 "bash docs/tests/flaky.sh g 1" >/dev/null; rc=$?
eq "0: one failure fails" "$rc" 4
eq "0: ran once" "$(runs g)" 1
eq "0: no Proof line" "$(nproof "$(f doing 65)")" 0
setcfg "PROOF_RERUNS="
rm -f "$B/docs/tmp/g"; proof 65 "bash docs/tests/flaky.sh g 2" >/dev/null; rc=$?
eq "empty: reads 2 (3 runs, passes)" "$(runs g):$rc" "3:0"
for v in abc -1 2.5; do
  setcfg "PROOF_RERUNS=$v"
  rm -f "$B/docs/tmp/g"; out="$(proof 65 "bash docs/tests/flaky.sh g 2")"; rc=$?
  eq "$v: reads 2" "$(runs g):$rc" "3:0"
  eq "$v: one warning line" "$(grep -c 'PROOF_RERUNS' <<<"$out")" 1
done
setcfg "PROOF_RERUNS=1   # one more try"
rm -f "$B/docs/tmp/g"; proof 65 "bash docs/tests/flaky.sh g 2" >/dev/null; rc=$?
eq "1 with a comment: 2 runs, still red" "$(runs g):$rc" "2:4"
rm -f "$B/docs/sprintbias.local.conf"

echo "▸ #585 --dry-run prints the rerun count"
setcfg "PROOF_RERUNS=5"
out="$(proof 40 --dry-run)"
has "names the count" "$out" "reruns up to 5 more time(s)"
rm -f "$B/docs/sprintbias.local.conf"

echo "▸ #585 bug filing fails (no template): one warning, proof kept"
mv "$B/docs/bugs/.TEMPLATE-bug.md" "$B/docs/tmp/tpl"
task doing 66 none; rm -f "$B/docs/tmp/h"
out="$(proof 66 "bash docs/tests/flaky.sh h 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "one warning" "$(grep -c 'Could not file the flaky-test bug' <<<"$out")" 1
proven "$(f doing 66)" && ok "proof kept" || bad "proof kept"
has "Test log says no bug" "$(cat "$(f doing 66)")" "no bug filed"
mv "$B/docs/tmp/tpl" "$B/docs/bugs/.TEMPLATE-bug.md"

echo "▸ breaker #585: sed and glob characters in the command round-trip into one bug"
# race.sh NAME: the first two runs anywhere fail (exit 4), every later run passes.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp\nif mkdir docs/tmp/$1-1 2>/dev/null || mkdir docs/tmp/$1-2 2>/dev/null; then exit 4; fi\necho ok\n' > "$B/docs/tests/race.sh"
nb="$(bugs)"
SPECIAL="bash docs/tests/flaky.sh k 1 && echo 'a/b & c\\d | [x]*'"
task doing 70 none; task doing 71 none
proof 70 "$SPECIAL" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "one new bug" "$(bugs)" $((nb + 1))
KBUG="$(grep -lF 'flaky.sh k 1' "$B"/docs/bugs/[0-9]*.md | head -1)"
has "title keeps the command as typed" "$(head -1 "$KBUG")" ": Flaky test: $SPECIAL (#70)"
rm -f "$B/docs/tmp/k"; proof 71 "$SPECIAL" >/dev/null
eq "same command again: no new bug" "$(bugs)" $((nb + 1))
note "noted on the first" "$KBUG" 71
task doing 72 none; rm -f "$B/docs/tmp/k"
proof 72 "bash docs/tests/flaky.sh k 1 && echo '*'" >/dev/null
eq "a glob in another command matches no bug by pattern" "$(bugs)" $((nb + 2))

echo "▸ breaker #585: a hand-edited bug with no ## Notes gains one"
sed -i.bak '/^## Notes/,$d' "$KBUG"; rm -f "$KBUG.bak"
rm -f "$B/docs/tmp/k"; proof 71 "$SPECIAL" >/dev/null
eq "no new bug" "$(bugs)" $((nb + 2))
eq "one ## Notes section" "$(grep -c '^## Notes$' "$KBUG")" 1
note "the note landed" "$KBUG" 71

echo "▸ breaker #585: two tasks flake on the same command at once → one bug"
task doing 73 none; task doing 74 none
nb="$(bugs)"
(cd "$B" && { bash sprint.sh proof 73 "bash docs/tests/race.sh r" >/dev/null 2>&1 &
  bash sprint.sh proof 74 "bash docs/tests/race.sh r" >/dev/null 2>&1; wait; })
eq "both proven" "$(nproof "$(f doing 73)")$(nproof "$(f doing 74)")" 11
eq "one bug, not two" "$(bugs)" $((nb + 1))
RBUG="$(grep -lF 'race.sh r (' "$B"/docs/bugs/[0-9]*.md | head -1)"
eq "two notes on it" "$(grep -c ' runs failed$' "$RBUG")" 2
[ -d "$B/docs/tmp/.sprint-flaky.lock" ] && bad "lock released" || ok "lock released"

echo "▸ breaker #585: a stale flaky lock is taken, not waited on forever"
mkdir "$B/docs/tmp/.sprint-flaky.lock"
task doing 75 none; rm -f "$B/docs/tmp/m"
out="$(proof 75 "bash docs/tests/flaky.sh m 1")"; rc=$?
eq "exit 0" "$rc" 0
has "bug filed" "$(cat "$B"/docs/bugs/[0-9]*.md)" "Flaky test: bash docs/tests/flaky.sh m 1 (#75)"
[ -d "$B/docs/tmp/.sprint-flaky.lock" ] && bad "stale lock cleared" || ok "stale lock cleared"

# Loaded suite run (task 793): a holder slowed past ~10s had its lock taken,
# and its late write wiped the waiter's note. A live holder is waited on
# (released at 20s, past the old ~10-15s steal).
echo "▸ a flaky lock whose owner is still alive is waited on, a dead owner's is taken"
LK="$B/docs/tmp/.sprint-flaky.lock"; REL="$B/docs/tmp/lock-released"
mkdir "$LK"; HOLDER="$( (sleep 60 >/dev/null 2>&1 & echo $!) )"; echo "$HOLDER" > "$LK/pid"
( sleep 20; touch "$REL"; rm -rf "$LK"; kill "$HOLDER" ) >/dev/null 2>&1 &
task doing 76 none; rm -f "$B/docs/tmp/n" "$REL"
proof 76 "bash docs/tests/flaky.sh n 1" >/dev/null
[ -f "$REL" ] && ok "live owner: proof waited for the release" || bad "live owner: lock taken before its release"
wait 2>/dev/null
mkdir "$LK"; ( exit 0 ) & DEAD=$!; wait "$DEAD"; echo "$DEAD" > "$LK/pid"; rm -f "$REL"
( trap 'kill $s; exit' TERM; sleep 25 & s=$!; wait $s; touch "$REL"; rm -rf "$LK" ) >/dev/null 2>&1 & RELEASER=$!
task doing 77 none; rm -f "$B/docs/tmp/o"
proof 77 "bash docs/tests/flaky.sh o 1" >/dev/null
[ -f "$REL" ] && bad "dead owner: proof waited for a release" || ok "dead owner: lock taken without waiting"
kill "$RELEASER" 2>/dev/null; wait 2>/dev/null
has "dead owner: bug filed" "$(cat "$B"/docs/bugs/[0-9]*.md)" "Flaky test: bash docs/tests/flaky.sh o 1 (#77)"
[ -d "$LK" ] && bad "dead owner: lock released after" || ok "dead owner: lock released after"

echo "▸ help"
out="$(cd "$B" && bash sprint.sh help proof 2>&1)"
has "help page" "$out" "--dry-run"
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
