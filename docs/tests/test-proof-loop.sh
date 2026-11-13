#!/usr/bin/env bash
# Test: the worker test-and-proof loop (task 400, plan 28 Policy).
#
#   1. sprintbias_proof_rule states the loop, and a proof line written in its
#      format passes sprintbias_has_proof (one format, two readers).
#   2. Every work prompt carries it: exec _task_prompt (captured by a stub CLI)
#      and both emit prompts (orchestrated and sequential).
#   3. The exec router lands a completed task without proof in review/ and says
#      it is in review, unproven; with proof it says nothing extra; a worker's
#      own **Result**: blocked Outcome routes to blocked/ with its Reason kept.
#   4. (task 382) Routing reads the run's structured outcome, sequential and
#      parallel: a crash, no_start or max_turns stays in doing/ stamped failed;
#      a spent budget goes to blocked/ stamped budget; a clean run without
#      ## Completed is nudged once, then stays in doing/ stamped incomplete.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Discovered by run-all.sh.

set -euo pipefail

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
#   blocked           — ## Test log + ## Outcome **Result**: blocked
setup() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp"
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
    blocked) printf '\n## Test log\n\n- bash t.sh — test 2 — expected 1, got 2\n\n## Outcome\n**Result**: blocked\n**Reason**: needs the production API key\n' >> "$f" ;;
    *)       printf '\n## Completed\n\n- Edited sample.txt\n' >> "$f" ;;
  esac
done
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":10,"total_cost_usd":0}\n'
STUBEOF
    chmod +x "$STUB"
}

run_exec() {
    # The breaker has its own test (test-edge-cases.sh); here the stub's last
    # prompt must be the worker's.
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 SPRINTBIAS_BREAK=off \
        bash "$WORK" "$@" 2>&1) || true
}

echo "=== test-proof-loop.sh ==="

echo "Test 1: the rule states the loop and its proof format passes has_proof"
rule="$(sprintbias_proof_rule)"
testmd="$(cat "$REPO/docs/sprintbias/guides/test.md")"
# Task 570: the loop's judgment lives in test.md; the rule names the steps and
# the output contract, and points at test.md through the test policy line.
assert_contains "Rule carries the test policy line" "$rule" "$(sprintbias_policy test)"
assert_contains "test.md: smallest testable outcome first" "$testmd" "smallest testable outcome first"
assert_contains "test.md: targeted tests for changed files" "$testmd" "Run the targeted tests for the files you changed"
assert_contains "test.md: full suite at plan close only" "$testmd" "full suite runs once, at plan close"
assert_contains "Test log with its fields" "$rule" "## Test log (command, failing test, error excerpt)"
assert_contains "Cannot start → blocked Outcome" "$rule" "**Result**: blocked"
assert_contains "test.md: audits a failing test first" "$testmd" "Audit a failing test before the code"
assert_contains "test.md: unexplained failure still lands" "$testmd" "Only a failure still unexplained lands without **Proof**"
assert_contains "test.md: environment-bound test is wrong" "$testmd" "leans on the local .env"
assert_contains "test.md: explained failure is fixed in this task" "$testmd" "this task's or not"
assert_contains "Proof ends in pass, no caveat" "$rule" "ends in pass, nothing after"
assert_contains "Decisions are assumed, not blocked" "$(sprintbias_assume_rule)" '- Decided: X, because Y'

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
chmod +x "$BRK_TMP/cli"
brk() { (cd "$BRK_TMP" && SPRINTBIAS_MODE=exec NO_COLOR=1 SPRINTBIAS_CLI="$BRK_TMP/cli" SPRINTBIAS_TODAY=2026-11-12 SPRINTBIAS_BREAK_TIMEOUT=0 \
    bash -c 'source "$1/docs/sprintbias/lib.sh"; sprintbias_break_run "$2" "$3/log"' _ "$REPO" "$BRK_F" "$BRK_TMP") >/dev/null 2>&1 || true; }
brk
assert_eq "silent breaker: not-run line once" "1" "$(grep -c '^\*\*Breaker\*\*: not run (no line written, 2026-11-12) — re-run: ./sprint.sh polish --break 77$' "$BRK_F")"
brk
assert_eq "silent breaker run twice: still one line" "1" "$(grep -c '^\*\*Breaker\*\*:' "$BRK_F")"
printf '# Task 77: Thing\n\n## Completed\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' > "$BRK_F"
BRK_WRITE=1 brk
assert_eq "breaker that writes its line: left unchanged" "1" "$(grep -c '^\*\*Breaker\*\*: 2 cases tried' "$BRK_F")"
assert_eq "breaker that writes its line: no not-run line" "0" "$(grep -c 'no line written' "$BRK_F")"
# Breaker (#544): a timed-out line already there is the one line; a clean re-run adds none.
printf '# Task 77: Thing\n\n## Completed\n\n**Breaker**: not run (timed out after 5s, 2026-11-11) — re-run: ./sprint.sh polish --break 77\n' > "$BRK_F"
brk
assert_eq "after a timeout line: still one Breaker line" "1" "$(grep -c '^\*\*Breaker\*\*:' "$BRK_F")"
# A CRLF task file (hand edit on Windows) with its line keeps one line.
printf '# Task 77: Thing\r\n\r\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\r\n' > "$BRK_F"
brk
assert_eq "CRLF file with its line: no not-run line" "0" "$(grep -c 'no line written' "$BRK_F")"
# A breaker that crashes (non-zero) is the sign-off path's to stamp, not this one.
printf '# Task 77: Thing\n' > "$BRK_F"
printf '#!/usr/bin/env bash\nexit 3\n' > "$BRK_TMP/cli"
brk
assert_eq "crashed breaker: no no-line-written stamp" "0" "$(grep -c 'no line written' "$BRK_F")"
rm -rf "$BRK_TMP"
assert_contains "Proof line format" "$rule" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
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
# Breaker (task 472): the manual's prose names the six steps in order.
steps_in_order() {  # $1 text, rest: patterns that must match lines in this order
    local text="$1" last=0 n; shift
    for pat in "$@"; do
        n=$(grep -nE -- "$pat" <<<"$text" | head -1 | cut -d: -f1)
        [ -n "$n" ] && [ "$n" -gt "$last" ] || return 1
        last=$n
    done
}
manual_loop="$(sed -n '/^\*\*Test loop\*\* (every worker)/,/^$/p' "$REPO/DOCUMENTATION.md" | tr '\n' ' ' | sed 's/; /;\n/g')"
assert_true "Manual prose walks the steps in the same order" steps_in_order "$manual_loop" \
    '^.*Build the smallest' '^test it with' '^adjust what' '^resolve known conflicts' \
    '^fix every known bug' '^submit to'
lines=$(printf '%s\n' "$rule" | wc -l | tr -d ' ')
# 10: task 570 moved the loop's judgment and the edge-case classes to test.md.
assert_true "Rule stays short (<= 10 lines, got $lines)" [ "$lines" -le 10 ]
fmt="$(printf '%s\n' "$rule" | grep -m1 '^ *\*\*Proof\*\*:' | sed 's/^ *//')"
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
rm -rf "$idxd"
rm -f "$tmpf"

echo "Test 2: exec prompt carries the loop; an unproven task lands, flagged"
setup
out="$(run_exec)"
prompt="$(cat "$SANDBOX/docs/tmp/stub-prompt.txt" 2>/dev/null || true)"
assert_contains "Exec prompt has the test loop" "$prompt" "Test loop:"
assert_contains "Exec prompt has the submit step" "$prompt" "Submit for review:"
assert_contains "Exec prompt has the proof format" "$prompt" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "Exec prompt still has the parallel rule" "$prompt" "Parallel work:"
assert_file "Unproven task still lands in review/" "$SANDBOX/docs/tasks/review/100-original.md"
assert_contains "Router says it is unproven" "$out" "No **Proof**: line — $SPRINTBIAS_UNPROVEN_LABEL"

echo "Test 3: a proven task lands without the unproven note"
setup
out="$(STUB_END=proof run_exec)"
assert_file "Proven task lands in review/" "$SANDBOX/docs/tasks/review/100-original.md"
assert_true "It carries proof" sprintbias_has_proof "$SANDBOX/docs/tasks/review/100-original.md"
assert_missing "No unproven note" "$out" "$SPRINTBIAS_UNPROVEN_LABEL"

echo "Test 4: a worker's blocked Outcome routes to blocked/ with its Reason kept"
setup
out="$(STUB_END=blocked run_exec)"
f="$SANDBOX/docs/tasks/blocked/100-original.md"
assert_file "Blocked task in blocked/" "$f"
body="$(cat "$f" 2>/dev/null || true)"
assert_contains "Worker's Reason kept" "$body" "**Reason**: needs the production API key"
assert_contains "Test log kept" "$body" "## Test log"
assert_missing "Not restamped as incomplete" "$body" "run ended without"
assert_contains "Run names the reason" "$out" "needs the production API key"

echo "Test 5: both emit prompts carry the loop"
setup
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 \
    bash "$WORK" 2>&1 || true)"
assert_contains "Orchestrated emit: fresh subagents" "$out" "OWN fresh subagent"
assert_contains "Orchestrated emit: test loop" "$out" "Test loop:"
assert_contains "Orchestrated emit: submit step" "$out" "Submit for review:"
assert_contains "Orchestrated emit: proof format" "$out" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "Orchestrated emit: keeps a worker's blocked Outcome" "$out" "**Result**: blocked (the task cannot
      start) → keep that Outcome"
assert_missing "Orchestrated emit: no person's-decision stop" "$(printf '%s' "$out" | tr -s ' \n' '  ')" "needs a person's decision"
assert_contains "Orchestrated emit: a stopped-short task stays in doing/" "$out" "leave it in docs/tasks/doing/"
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 \
    bash "$WORK" 2>&1 || true)"
assert_contains "Sequential emit: one at a time" "$out" "ONE AT A TIME"
assert_contains "Sequential emit: test loop" "$out" "Test loop:"
assert_contains "Sequential emit: submit step" "$out" "Submit for review:"
assert_contains "Sequential emit: proof format" "$out" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_missing "Sequential emit: no person's-decision stop" "$(printf '%s' "$out" | tr -s ' \n' '  ')" "needs a person's decision"


echo "Test 6: the checklist counts only tasks still in review/; emit spec names every call source"
setup
out="$(STUB_END=proof run_exec)"
assert_contains "Header counts the landed task" "$out" "▸ Your turn — 1 task(s) built and waiting for you"
# A name in TO_REVIEW whose file has gone (moved by another agent) is not counted.
fn="$(awk '/^_task_tests_value\(\) \{/{f=1} f; f&&/^_report_human_review\(\) \{/{g=1} g&&/^}$/{exit}' "$WORK")"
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
assert_contains "No Tests: close with promote --accept" "$out" "→ ./sprint.sh promote --accept 100"
assert_missing "No hand move" "$out" "git mv docs/tasks/review/"
setup
printf '# Task 100: Original work\n\n**Tests**: docs/tests/t.sh\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' \
    > "$SANDBOX/docs/tasks/next/100-original.md"
out="$(STUB_END=proof run_exec)"
assert_contains "With Tests: close with promote <id>" "$out" "→ ./sprint.sh promote 100"
out="$(cd "$SANDBOX" && rm -f docs/tasks/*/*.md && printf '# Task 100: x\n\n## Questions\n\n**Status: READY**\n' > docs/tasks/next/100-x.md \
    && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 bash "$WORK" 2>&1 || true)"
assert_contains "Emit spec: close with promote --accept" "$out" "→ ./sprint.sh promote --accept <id>"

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
#   blocked  — worker's own ## Outcome **Result**: blocked, clean result
setup_claude() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp" "$SANDBOX/bin"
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
ok='{"type":"result","subtype":"success","is_error":false,"num_turns":1,"total_cost_usd":0,"result":"done"}'
[ "$mode" = nostart ] && exit 1
printf '%s\n' '{"type":"system","subtype":"init","session_id":"s1"}'
case "$mode" in
  done)    printf '\n## Completed\n\n- Edited sample.txt\n' >> "$f"; printf '%s\n' "$ok" ;;
  crash)   printf '%s\n' '{"type":"result","subtype":"error_during_execution","is_error":true,"num_turns":2}' ;;
  turns)   printf '%s\n' '{"type":"result","subtype":"error_max_turns","is_error":true,"num_turns":9}'; exit 1 ;;
  budget)  printf '%s\n' '{"type":"result","subtype":"error_max_budget_usd","is_error":true,"result":null,"errors":["Reached maximum budget ($5)"]}'; exit 1 ;;
  silent)  printf '%s\n' "$ok" ;;
  late)    [ "$n" -ge 2 ] && printf '\n## Completed\n\n- Finished on the nudge\n' >> "$f"; printf '%s\n' "$ok" ;;
  blocked) printf '\n## Outcome\n**Result**: blocked\n**Reason**: needs the production API key\n' >> "$f"; printf '%s\n' "$ok" ;;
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
    assert_true "crash never lands in blocked/" eval '! in_dir blocked 100'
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

    echo "Test 10 ($mode): a spent budget goes to blocked/ stamped budget, not resumed"
    setup_claude $ids
    out="$(STUB_100=budget run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "budget → blocked/" in_dir blocked 100
    body="$(cat "$SANDBOX/docs/tasks/blocked/100-item.md" 2>/dev/null || true)"
    assert_contains "stamped budget" "$body" "**Result**: budget"
    assert_contains "names the cap and the levers" "$body" 'hit the $5 cap: raise BUDGET_WORK or split the task'
    assert_true "budget run is not resumed" [ "$(calls_for 100)" = "1" ]
    assert_contains "journal: budget" "$(journal)" '"dest":"blocked","outcome":"budget","reason":"budget"'

    echo "Test 11 ($mode): finished without ## Completed gets one nudge, then stays stamped incomplete"
    setup_claude $ids
    out="$(STUB_100=silent run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "resumed exactly once inline (2 calls)" [ "$(calls_for 100)" = "2" ]
    assert_contains "the resume carries the nudge" "$(cat "$SANDBOX/docs/tmp/stub-prompt-100-2.txt" 2>/dev/null)" "ended without a '## Completed' section"
    assert_true "incomplete stays in doing/" in_dir doing 100
    assert_true "incomplete never lands in blocked/" eval '! in_dir blocked 100'
    assert_contains "stamped incomplete" "$(cat "$SANDBOX/docs/tasks/doing/100-item.md" 2>/dev/null)" "**Result**: incomplete"
    assert_contains "recap names the resume command" "$out" "→ ./sprint.sh work 100"
    assert_contains "journal: routed to doing" "$(journal)" '"dest":"doing","outcome":"finished","reason":"incomplete"'

    echo "Test 12 ($mode): the nudge that finishes lands in review/"
    setup_claude $ids
    out="$(STUB_100=late run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "late finisher lands in review/" in_dir review 100
    assert_missing "no incomplete stamp" "$(cat "$SANDBOX/docs/tasks/review/100-item.md" 2>/dev/null)" "**Result**: incomplete"

    echo "Test 13 ($mode): a worker's blocked Outcome → blocked/ with its Reason, no nudge"
    setup_claude $ids
    out="$(STUB_100=blocked run_claude ${extra[@]+"${extra[@]}"})"
    assert_true "worker-blocked → blocked/" in_dir blocked 100
    assert_contains "Reason kept" "$(cat "$SANDBOX/docs/tasks/blocked/100-item.md" 2>/dev/null)" "needs the production API key"
    assert_true "no nudge for a blocked worker" [ "$(calls_for 100)" = "1" ]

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

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
