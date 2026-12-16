#!/usr/bin/env bash
# Test: the exec router reads the run's structured outcome (task 382; split
# from test-proof.sh so each runs under a minute), sequential and parallel,
# under the Claude profile with a stub `claude` on PATH: a crash, no_start or
# max_turns stays in doing/ stamped failed; a spent budget returns to next/
# stamped budget; a clean run without ## Completed is nudged once, then stays
# in doing/ stamped incomplete; a worker's decision Outcome holds the task.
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

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
