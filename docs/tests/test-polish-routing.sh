#!/usr/bin/env bash
# Test: polish sweep routing — every verdict leaves the task somewhere it is
# acted on. OVERWRITTEN stamps **Overwritten** (promote closes it), BLOCKER
# writes the question and moves to blocked/, no verdict stamps **Repolish**.
# A stub CLI answers per task id — no real AI provider.

set -euo pipefail

PASS=0
FAIL=0
SCRIPTS="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)"

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}

assert_file() {
    local desc="$1" path="$2"
    if [ -f "$path" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (missing $path)"; FAIL=$((FAIL + 1))
    fi
}

# setup ID:ANSWER ... — tasks in review/, each in plan 1 except ID 903, which
# plan 1 no longer lists. ANSWER is the stub's last line for that task.
setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT
    mkdir -p "$TMPDIR/docs/tmp" "$TMPDIR/docs/plans" "$TMPDIR/docs/sprintbias/ai" \
        "$TMPDIR/docs/tasks/"{backlog,next,doing,blocked,review,done}
    cp "$SCRIPTS/../ai/refine.md" "$TMPDIR/docs/sprintbias/ai/refine.md"
    printf 'x = 1\n' > "$TMPDIR/sample.py"
    printf '# Plan 1: Demo\n\n**Status:** STARTED\n\n## Member tasks\n\n' > "$TMPDIR/docs/plans/1-demo.md"
    : > "$TMPDIR/answers"
    local spec id
    for spec in "$@"; do
        id="${spec%%:*}"
        [ "$id" = 903 ] || printf -- '- #%s — member\n' "$id" >> "$TMPDIR/docs/plans/1-demo.md"
        printf '# Task %s: Member\n\n**Plan**: 1\n**Tests**: docs/tests/missing.sh\n\n## Completed\n\n### Files changed\nsample.py\n\n**Proof**: 2026-10-01 · bash docs/tests/missing.sh · pass\n' \
            "$id" > "$TMPDIR/docs/tasks/review/$id-member.md"
        printf '%s\t%s\n' "$id" "${spec#*:}" >> "$TMPDIR/answers"
    done

    STUB="$TMPDIR/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
id=$(printf '%s\n' "$@" | grep -oE 'TASK FILE: docs/tasks/review/[0-9]+' | grep -oE '[0-9]+$' | head -1)
# Keep the prompt so a test can read what the judge was told.
printf '%s\n' "$@" > "prompt-$id.txt"
answer=$(awk -F'\t' -v id="$id" '$1 == id { print $2 }' answers)
printf '## Summary\nJudged.\n\n%s\n' "$answer"
STUBEOF
    chmod +x "$STUB"
}

run_polish() {
    rc=0
    output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_TODAY=2026-10-28 \
        bash "$SCRIPTS/polish.sh" 2>/dev/null) || rc=$?
}

echo "=== test-polish-routing.sh (polish sweep routes every verdict) ==="

setup "900:VERDICT: OVERWRITTEN — task 950 replaced the loader" \
      "901:VERDICT: BLOCKER — Should chat keep one session per id or share one?" \
      "902:I ran out of things to say" \
      "903:VERDICT: PASS"
run_polish

echo "Test 1: the judge is told the task's plan and whether the plan still lists it"
assert_contains "Plan listed" "$(cat "$TMPDIR/prompt-900.txt")" "Plan: 1 ("
assert_contains "Plan lists task 900" "$(cat "$TMPDIR/prompt-900.txt")" "lists this task"
assert_contains "Plan dropped task 903" "$(cat "$TMPDIR/prompt-903.txt")" "NO LONGER lists this task"
assert_contains "Current-first step" "$(cat "$TMPDIR/prompt-900.txt")" "Check the task is current"
assert_contains "Tests run in the foreground" "$(cat "$TMPDIR/prompt-900.txt")" "Run tests in the foreground"

echo "Test 2: OVERWRITTEN stamps the task and leaves it in review/"
assert_file "900 stays in review/" "$TMPDIR/docs/tasks/review/900-member.md"
assert_contains "Overwritten stamp" "$(cat "$TMPDIR/docs/tasks/review/900-member.md")" \
    "**Overwritten**: 2026-10-28 · task 950 replaced the loader"

echo "Test 3: BLOCKER writes the question and moves the task to blocked/"
assert_file "901 moved to blocked/" "$TMPDIR/docs/tasks/blocked/901-member.md"
b=$(cat "$TMPDIR/docs/tasks/blocked/901-member.md" 2>/dev/null || true)
assert_contains "BLOCKED stamp" "$b" "**Status: BLOCKED**"
assert_contains "Question recorded" "$b" "- Should chat keep one session per id or share one? (polish, 2026-10-28)"
assert_contains "Summary names chat" "$output" "#901 blocked, redefine it → ./sprint.sh chat 901"

echo "Test 4: no verdict leaves a Repolish note in review/"
assert_file "902 stays in review/" "$TMPDIR/docs/tasks/review/902-member.md"
assert_contains "Repolish stamp" "$(cat "$TMPDIR/docs/tasks/review/902-member.md")" \
    "**Repolish**: 2026-10-28 · judge finished without a VERDICT line · ./sprint.sh polish"
assert_contains "Summary lists the repolish" "$output" "? #902 → ./sprint.sh polish"
assert_contains "Done line counts" "$output" "0 reopened → next/, 1 passed, 1 overwritten, 1 → blocked/, 1 to repolish"

echo "Test 5: a second sweep replaces the Repolish note, never stacks it"
run_polish
n=$(grep -c '^\*\*Repolish\*\*:' "$TMPDIR/docs/tasks/review/902-member.md" || true)
if [ "$n" = 1 ]; then echo "  PASS: one Repolish line"; PASS=$((PASS + 1))
else echo "  FAIL: expected one Repolish line, got $n"; FAIL=$((FAIL + 1)); fi

echo "Test 6: promote closes an overwritten task without running its Tests"
rc=0
pout=$(cd "$TMPDIR" && bash "$SCRIPTS/promote.sh" 900 2>&1) || rc=$?
assert_contains "Promote names it overwritten" "$pout" "#900  overwritten by later work → done/"
assert_file "900 in done/" "$TMPDIR/docs/tasks/done/900-member.md"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ]
