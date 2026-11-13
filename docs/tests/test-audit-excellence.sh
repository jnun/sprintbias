#!/usr/bin/env bash
# Test: polish.sh deep-judge mode (formerly audit-excellence.sh)
# Exercises the shared change-manifest and summary helpers with a stub CLI —
# no real AI provider is invoked.

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/polish.sh"

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    mkdir -p "$TMPDIR/docs/tmp"
    mkdir -p "$TMPDIR/docs/sprintbias/ai"
    printf 'Excellence protocol stub.\n' > "$TMPDIR/docs/sprintbias/ai/audit-excellence.md"
    printf 'x = 1\n' > "$TMPDIR/sample.py"

    # Stub CLI: emits a JSON result with a Summary and an EXCELLENT verdict.
    STUB="$TMPDIR/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
cat <<'JSON'
{"result": "## Summary\nMeets the bar.\n\nVERDICT: EXCELLENT"}
JSON
STUBEOF
    chmod +x "$STUB"
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"
        FAIL=$((FAIL + 1))
    fi
}

assert_exit_code() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected exit $expected, got $actual)"
        FAIL=$((FAIL + 1))
    fi
}

echo "=== test-audit-excellence.sh (polish deep-judge) ==="

# Test 1: exec mode, explicit file -> EXCELLENT verdict, exit 0
echo "Test 1: exec mode with explicit file meets the bar"
setup
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" sample.py 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Context source is explicit list" "$output" "explicit file list"
assert_contains "Reports meeting the bar" "$output" "meets the bar"

# Test 2: emit mode prints the prompt with the manifest, exit 0
echo "Test 2: emit mode prints prompt"
setup
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" sample.py 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Prompt lists changed files" "$output" "CHANGED FILES"
assert_contains "Prompt names the audited file" "$output" "sample.py"

# Test 3: AUDIT_MANIFEST env wins the priority chain (paired with a task arg,
# as work.sh always invokes it — the bare no-arg form hits the usage guard).
echo "Test 3: AUDIT_MANIFEST env is the manifest source"
setup
printf '# Task 1: Sample\n' > "$TMPDIR/1-sample.md"
printf 'sample.py\n' > "$TMPDIR/manifest.txt"
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    AUDIT_MANIFEST="manifest.txt" bash "$SCRIPT_UNDER_TEST" 1-sample.md 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Context source is the manifest" "$output" "manifest from work.sh"

# Test 4: missing protocol file -> preflight error, exit 1
echo "Test 4: missing protocol exits 1"
setup
rm -f "$TMPDIR/docs/sprintbias/ai/audit-excellence.md"
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" sample.py 2>&1) || rc=$?
assert_exit_code "Exits 1" "1" "$rc"
assert_contains "Reports missing protocol" "$output" "Protocol file missing"

# Test 5: deep-judge emit prompt teaches the UPGRADED altitude bar — the dimension
# vocabulary now references the protocol's full set (Antifragility included), tags
# every finding by dimension, and expects full Considered coverage. Guards the
# closed drift: the old hardcoded five-name step-3 list must not reappear.
echo "Test 5: deep-judge emit teaches the upgraded bar (Antifragility, coverage, tags)"
setup
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" sample.py 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Prompt names Antifragility" "$output" "Antifragility"
assert_contains "Prompt asks 'could this be better?'" "$output" "could this be better?"
assert_contains "Prompt tags findings by dimension" "$output" "Tag each finding with the dimension"
assert_contains "Prompt expects Considered coverage" "$output" "Considered block"

# Test 6: refine sweep prompt is Audit-gated and teaches the scannable Improve
# shape. A capturing stub records the exec prompt built by _refine_prompt for a
# review/ task with NO passing '## Audit' — so correctness is unverified and the
# old unconditional "presumed correct" must be gone. PASS verdict keeps routing
# trivial (task stays in review/).
echo "Test 6: refine sweep prompt is Audit-gated and teaches scannable Improve"
setup
mkdir -p "$TMPDIR/docs/tasks/review" "$TMPDIR/docs/tasks/next" "$TMPDIR/docs/tasks/blocked"
printf 'Refine protocol stub.\n' > "$TMPDIR/docs/sprintbias/ai/refine.md"
cat > "$TMPDIR/docs/tasks/review/900-demo.md" <<'TASK'
# Task 900: Demo

**Reworked**: 0

## Completed

### Files changed
sample.py
TASK
CAP="$TMPDIR/captured-prompt.txt"
CAPSTUB="$TMPDIR/capture-cli"
cat > "$CAPSTUB" <<'STUBEOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$CAPTURE"
cat <<'JSON'
{"result": "## Summary\nMeets the bar.\n\nVERDICT: PASS"}
JSON
STUBEOF
chmod +x "$CAPSTUB"
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$CAPSTUB" CAPTURE="$CAP" \
    bash "$SCRIPT_UNDER_TEST" 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
captured="$(cat "$CAP" 2>/dev/null || true)"
assert_contains "Sweep prompt drops unconditional 'presumed correct'" \
    "$(printf '%s' "$captured" | grep -c 'The work is presumed correct' || true)" "0"
assert_contains "Sweep prompt is Audit-gated (correctness not established)" \
    "$captured" "Correctness is NOT established"
assert_contains "Sweep prompt teaches the Improve list" "$captured" "**Improve:**"
assert_contains "Sweep prompt teaches one-line done-look" "$captured" "one-line done-look"
assert_contains "Sweep prompt rejects edit recipes" "$captured" "not line-specific edit recipes"

# Test 7: the warm-route cap. A stub run that files N tasks straight into
# docs/tasks/next/ makes polish-judge.sh's before/after count read N. Over the
# cap it warns on stderr; at the cap it stays silent. Either way the tasks land
# and the exit code is the verdict's.
echo "Test 7: polish-judge warns on stderr when a run warm-routes over the cap"
JUDGE="$(dirname "$SCRIPT_UNDER_TEST")/polish-judge.sh"
CAP_VALUE="$(bash -c 'source "$1" >/dev/null 2>&1; printf %s "$SPRINTBIAS_WARM_ROUTE_CAP"' _ \
    "$(dirname "$SCRIPT_UNDER_TEST")/../lib.sh")"
assert_exit_code "lib.sh names the cap as 2" "2" "$CAP_VALUE"
_next_stub() {
    cat > "$TMPDIR/next-cli" <<'STUBEOF'
#!/usr/bin/env bash
mkdir -p docs/tasks/next
i=0; while [ "$i" -lt "$N_NEXT" ]; do i=$((i + 1)); printf '# Task %s\n' "$((800 + i))" > "docs/tasks/next/$((800 + i))-warm.md"; done
cat <<JSON
{"result": "## Summary\nFiled.\n\nVERDICT: FILED — $N_NEXT ($N_NEXT → next/, 0 → backlog/)"}
JSON
STUBEOF
    chmod +x "$TMPDIR/next-cli"
}
for n in 3 2; do
    setup; _next_stub
    rc=0
    (cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMPDIR/next-cli" N_NEXT="$n" \
        bash "$JUDGE" sample.py >"$TMPDIR/out" 2>"$TMPDIR/err") || rc=$?
    err="$(cat "$TMPDIR/err")"; out="$(cat "$TMPDIR/out")"
    landed=$(find "$TMPDIR/docs/tasks/next" -name '*.md' | wc -l | tr -d ' ')
    assert_exit_code "$n into next/: exits 0 (FILED)" "0" "$rc"
    assert_exit_code "$n into next/: all $n tasks land" "$n" "$landed"
    assert_contains "$n into next/: FILED line keeps the split" "$out" "FILED — $n enhancement task(s) ($n → next/"
    if [ "$n" -gt 2 ]; then
        assert_contains "$n into next/: stderr names count and cap" "$err" \
            "⚠ Excellence audit warm-routed $n task(s) into next/, over the cap of $CAP_VALUE"
    else
        assert_contains "$n into next/: no warning" "$(grep -c 'over the cap' <<<"$err" || true)" "0"
    fi
done

# Test 7b: the count is this run's, not next/'s size. Five tasks already in
# next/ plus one filed now stays silent; a run that files nothing is silent; a
# run that files 3 and then errors still warns, and the exit stays the outcome's.
echo "Test 7b: the cap counts only what this run filed"
setup; _next_stub
mkdir -p "$TMPDIR/docs/tasks/next"; for i in 1 2 3 4 5; do printf '# Task\n' > "$TMPDIR/docs/tasks/next/70$i-old.md"; done
(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMPDIR/next-cli" N_NEXT=1 \
    bash "$JUDGE" sample.py >/dev/null 2>"$TMPDIR/err") || true
assert_exit_code "5 already in next/ + 1 filed: no warning" "0" "$(grep -c 'over the cap' "$TMPDIR/err" || true)"
setup; _next_stub
(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMPDIR/next-cli" N_NEXT=0 \
    bash "$JUDGE" sample.py >/dev/null 2>"$TMPDIR/err") || true
assert_exit_code "0 filed: no warning" "0" "$(grep -c 'over the cap' "$TMPDIR/err" || true)"
assert_exit_code "0 filed: nothing lands" "0" "$(find "$TMPDIR/docs/tasks/next" -name '*.md' | wc -l | tr -d ' ')"
setup; _next_stub
printf 'exit 1\n' >> "$TMPDIR/next-cli"
sed -i.bak '/^cat <<JSON/,/^JSON/d' "$TMPDIR/next-cli"
rc=0
(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMPDIR/next-cli" N_NEXT=3 \
    bash "$JUDGE" sample.py >/dev/null 2>"$TMPDIR/err") || rc=$?
assert_contains "3 filed then CLI error: still warns" "$(cat "$TMPDIR/err")" "warm-routed 3 task(s) into next/"
rc_nowarn=0
setup; _next_stub
printf 'exit 1\n' >> "$TMPDIR/next-cli"
sed -i.bak '/^cat <<JSON/,/^JSON/d' "$TMPDIR/next-cli"
(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMPDIR/next-cli" N_NEXT=1 \
    bash "$JUDGE" sample.py >/dev/null 2>&1) || rc_nowarn=$?
assert_exit_code "3 filed then CLI error: exit matches the no-warning run" "$rc_nowarn" "$rc"

# Test 8: every prose site that states the cap states the lib.sh value, and no
# site keeps the old hard-coded "1–2". Prompts are read rendered (the shell
# expands the variable), the static docs as written.
echo "Test 8: every prose site states the same cap as lib.sh"
SB="$(cd "$(dirname "$SCRIPT_UNDER_TEST")/.." && pwd)"
rules="$(bash -c 'source "$1" >/dev/null 2>&1; sprintbias_excellence_rules' _ "$SB/lib.sh")"
assert_contains "lib.sh excellence rules" "$rules" "move at most $CAP_VALUE that"
assert_contains "ai/audit-excellence.md" "$(cat "$SB/ai/audit-excellence.md")" "Warm-route at most $CAP_VALUE per audit"
assert_contains "help/polish.md" "$(cat "$SB/help/polish.md")" "at most $CAP_VALUE act-now findings"
setup
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" \
    bash "$JUDGE" sample.py 2>&1) || true
assert_contains "polish-judge.sh prompt" "$output" "Warm-route AT MOST $CAP_VALUE findings per audit"
assert_contains "plan-polish.sh: both prompts read the cap" \
    "$(grep -c 'up to \$SPRINTBIAS_WARM_ROUTE_CAP per member' "$SB/scripts/plan-polish.sh")" "2"
assert_contains "No site keeps a hard-coded 1–2" \
    "$(cat "$SB/lib.sh" "$SB/scripts/polish-judge.sh" "$SB/scripts/plan-polish.sh" \
        "$SB/ai/audit-excellence.md" "$SB/help/polish.md" | grep -c '1–2' || true)" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
