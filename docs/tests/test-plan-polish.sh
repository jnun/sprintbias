#!/usr/bin/env bash
# Test: plan-polish.sh exec summary — the warm-route over-cap line.
# Drives `plan polish` over a temp plan with a stub CLI that files a chosen
# number of tasks into docs/tasks/next/ per member — no real AI provider.

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/plan-polish.sh"

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}

assert_absent() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (did not expect '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

assert_exit_code() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected exit $expected, got $actual)"; FAIL=$((FAIL + 1))
    fi
}

# setup ID:N_NEXT[:N_BACKLOG] ... — one plan (#1) whose members sit in review/,
# each with a scopable change set. The stub files N_NEXT tasks into next/ and
# N_BACKLOG (default 0) into backlog/ for that member.
setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT
    mkdir -p "$TMPDIR/docs/tmp" "$TMPDIR/docs/plans" "$TMPDIR/docs/sprintbias/ai" \
        "$TMPDIR/docs/tasks/"{backlog,next,doing,blocked,review,done}
    printf 'Excellence protocol stub.\n' > "$TMPDIR/docs/sprintbias/ai/audit-excellence.md"
    printf 'x = 1\n' > "$TMPDIR/sample.py"
    printf '# Plan 1: Demo\n\n## Member tasks\n\n' > "$TMPDIR/docs/plans/1-demo.md"
    : > "$TMPDIR/counts"
    local spec id n b rest
    for spec in "$@"; do
        id="${spec%%:*}"; rest="${spec#*:}"; n="${rest%%:*}"; b=0
        [ "$rest" != "$n" ] && b="${rest#*:}"
        printf -- '- #%s — member\n' "$id" >> "$TMPDIR/docs/plans/1-demo.md"
        printf '# Task %s: Member\n\n## Completed\n\n### Files changed\nsample.py\n' "$id" \
            > "$TMPDIR/docs/tasks/review/$id-member.md"
        printf '%s %s %s\n' "$id" "$n" "$b" >> "$TMPDIR/counts"
    done

    STUB="$TMPDIR/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
id=$(printf '%s\n' "$@" | grep -oE 'TASK FILE: docs/tasks/review/[0-9]+' | grep -oE '[0-9]+$' | head -1)
n=$(awk -v id="$id" '$1 == id { print $2 }' counts); n=${n:-0}
b=$(awk -v id="$id" '$1 == id { print $3 }' counts); b=${b:-0}
# A while loop, not seq: BSD `seq 1 0` counts down and would file 2, not 0.
i=0; while [ "$i" -lt "$n" ]; do i=$((i + 1)); printf "# Task\n" > "docs/tasks/next/${id}0${i}-warm.md"; done
i=0; while [ "$i" -lt "$b" ]; do i=$((i + 1)); printf "# Task\n" > "docs/tasks/backlog/${id}1${i}-cold.md"; done
cat <<JSON
{"result": "## Summary\nFiled.\n\nVERDICT: FILED — $((n + b)) ($n → next/, $b → backlog/)"}
JSON
STUBEOF
    chmod +x "$STUB"
}

run_plan_polish() {
    rc=0
    output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
        bash "$SCRIPT_UNDER_TEST" 1 2>/dev/null) || rc=$?
}

echo "=== test-plan-polish.sh (plan polish warm-route cap) ==="

echo "Test 1: members over the cap get one summary line naming count, cap, and ids"
setup 900:3 901:1 902:4
run_plan_polish
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Done summary still prints" "$output" "▸ Done: 0 excellent, 3 filed"
assert_contains "Over-cap line names count, cap, ids" "$output" \
    "Warning: 2 member(s) warm-routed over the cap of 2: 900, 902"
assert_contains "Over-cap line sits right under ▸ Done:" \
    "$(grep -A1 '▸ Done:' <<<"$output" | tail -1)" "Warning: 2 member(s)"
assert_contains "Over-cap tasks still land" \
    "$(find "$TMPDIR/docs/tasks/next" -name '*.md' | wc -l | tr -d ' ')" "8"

echo "Test 2: no member over the cap prints no over-cap line"
setup 900:2 901:0
run_plan_polish
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Done summary still prints" "$output" "▸ Done:"
assert_absent "No over-cap line" "$output" "over the cap"

echo "Test 3: a member that files nothing (Routing —) neither crashes nor warns"
setup 900:0 901:0
run_plan_polish
assert_contains "Done summary still prints" "$output" "▸ Done:"
assert_absent "No over-cap line" "$output" "over the cap"
assert_contains "Nothing landed in next/" \
    "$(find "$TMPDIR/docs/tasks/next" -name '*.md' | wc -l | tr -d ' ')" "0"

echo "Test 4: the cap counts next/ only; backlog/ and two-digit counts parse right"
setup 900:0:7 901:2:9 902:12:3
run_plan_polish
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Only the next/ count trips the cap" "$output" \
    "Warning: 1 member(s) warm-routed over the cap of 2: 902"
assert_contains "Totals keep the split" "$output" "33 enhancement task(s) — 14 → next/, 19 → backlog/"

echo "Test 5: a plan run with no over-cap member after one with prints no stale line"
setup 900:3
run_plan_polish
assert_contains "First run warns" "$output" "Warning: 1 member(s)"
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" 1 2>/dev/null) || true
assert_absent "Second run (already judged) has no over-cap line" "$output" "over the cap"

echo "Test 6: the emit prompts state the rendered cap number"
setup 900:0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" 1 2>&1) || true
assert_contains "Prompt says up to 2 per member" "$output" "up to 2 per member"
assert_absent "Prompt has no unexpanded variable" "$output" 'SPRINTBIAS_WARM_ROUTE_CAP'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
