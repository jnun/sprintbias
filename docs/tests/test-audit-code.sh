#!/usr/bin/env bash
# Test: polish.sh --code mode (formerly audit-code.sh)
# Exercises the shared change-manifest helper and the emit/exec paths with a
# stub CLI — no real AI provider is invoked.

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/polish.sh"

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    mkdir -p "$TMPDIR/docs/tmp"
    # A file to audit
    printf 'x = 1\n' > "$TMPDIR/sample.py"

    # Stub CLI: ignores args, emits a JSON result with a clean PASS verdict.
    STUB="$TMPDIR/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
cat <<'JSON'
{"result": "## Summary\nStub audit — nothing to fix.\n\nVERDICT: PASS — no issues"}
JSON
STUBEOF
    chmod +x "$STUB"
}

# A stateful stub for the abort/salvage path: call N plays line N of the
# sequence file ("silent" prints nothing: a run that never started). "edit" appends to sample.py first; "fixed"/"fail"/"pass" end
# with that verdict; "maxturns" returns a Claude-shaped max-turns result. The
# stub runs as `claude` on PATH, so the real Claude profile reads each result.
# sample.py is staged (no commit), so polish's step deltas see each edit.
setup_sequence() {
    setup
    (cd "$TMPDIR" && git init -q && git add sample.py)
    printf '%s\n' "$@" > "$TMPDIR/seq"
    printf '# Task 1: Sample\n\n## Completed\n\n### Files changed\n- sample.py\n' \
        > "$TMPDIR/1-sample.md"
    mkdir -p "$TMPDIR/bin"
    cat > "$TMPDIR/bin/claude" <<'STUBEOF'
#!/usr/bin/env bash
dir="$(cd "$(dirname "$0")/.." && pwd)"
n=$(( $(cat "$dir/count" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$dir/count"
for word in $(sed -n "${n}p" "$dir/seq"); do
    case "$word" in
        edit)     echo "y$n = $n" >> "$dir/sample.py" ;;
        fixed)    echo '{"result": "## Summary\nFixed.\n\nVERDICT: FIXED"}' ;;
        fail)     echo '{"result": "## Summary\nOpen issue.\n\nVERDICT: FAIL"}' ;;
        pass)     echo '{"result": "## Summary\nHolds up.\n\nVERDICT: PASS"}' ;;
        maxturns) echo '{"is_error":true,"subtype":"error_max_turns","num_turns":7,"total_cost_usd":0.3,"result":"ran"}' ;;
        silent)   : ;;
    esac
done
STUBEOF
    chmod +x "$TMPDIR/bin/claude"
}

# Run polish --code on the sample task through the sequence stub.
run_sequence() {
    (cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_MODE=exec \
        SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 \
        bash "$SCRIPT_UNDER_TEST" --code 1-sample.md 2>&1)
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

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (expected NOT to contain '$needle')"
        FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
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

echo "=== test-audit-code.sh (polish --code) ==="

# Test 1: exec mode, explicit file list -> clean PASS, exit 0
echo "Test 1: exec mode with explicit file passes"
setup
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" --code sample.py 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Context source is explicit list" "$output" "explicit file list"
assert_contains "Reports a passed audit" "$output" "Code audit passed"

# Test 2: emit mode builds the manifest and runs, exit 0
echo "Test 2: emit mode builds the manifest"
setup
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" --code sample.py 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Announces the audited file count" "$output" "Auditing 1 changed file"
assert_contains "Lists the audited file" "$output" "sample.py"

# Test 3: AUDIT_MANIFEST env wins the priority chain (paired with a task arg,
# as work.sh always invokes it — the bare no-arg form hits the usage guard).
echo "Test 3: AUDIT_MANIFEST env is the manifest source"
setup
printf '# Task 1: Sample\n' > "$TMPDIR/1-sample.md"
printf 'sample.py\n' > "$TMPDIR/manifest.txt"
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    AUDIT_MANIFEST="manifest.txt" bash "$SCRIPT_UNDER_TEST" --code 1-sample.md 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Context source is the manifest" "$output" "manifest from work.sh"

# Test 4: --code with no file args -> usage error, exit 1
echo "Test 4: --code with no files prints usage and exits 1"
setup
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_CLI="$STUB" bash "$SCRIPT_UNDER_TEST" --code 2>&1) || rc=$?
assert_exit_code "Exits 1" "1" "$rc"
assert_contains "Shows usage" "$output" "Usage:"

# Test 5: verifier abort after a fixer landed edits — the note and the report
# name step 1's banked patch and step 2's log (no salvage verifier runs).
echo "Test 5: verifier abort names the banked patch and the step log"
setup_sequence "edit fixed" "maxturns"
rc=0
output=$(run_sequence) || rc=$?
note=$(sed -n '/^## Audit (aborted/,$p' "$TMPDIR/1-sample.md")
p1=$(cd "$TMPDIR" && ls docs/tmp/diff-polish-code-1-sample-step1-*.patch 2>/dev/null || true)
l2=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-step2-verifier-*.json 2>/dev/null || true)
assert_exit_code "Exits 1" "1" "$rc"
assert_contains "Report says aborted" "$output" "Code audit aborted"
assert_contains "Step 1 patch was written" "$p1" "diff-polish-code-1-sample-step1-"
assert_contains "Step 2 log was written" "$l2" "step2-verifier-"
assert_contains "Report banks step 1's patch" "$output" "Banked delta: $p1"
assert_contains "Report names step 2's log" "$output" "Log: $l2"
assert_not_contains "No salvage log on a verifier abort" "$output" "salvage-"
assert_contains "Note says edits landed" "$note" "**Edits landed**: yes"
assert_contains "Note banks step 1's patch" "$note" "**Delta banked**: $p1"
assert_contains "Note names step 2's log" "$note" "**Log**: $l2"

# Test 6: fixer abort after an earlier fixer — the salvage verifier runs; the
# note and the report name both patches (steps 1 and 3), step 3's log, and the
# salvage log.
echo "Test 6: fixer abort names every patch, the step log and the salvage log"
setup_sequence "edit fixed" "fail" "edit maxturns" "pass"
rc=0
output=$(run_sequence) || rc=$?
note=$(sed -n '/^## Audit (aborted/,$p' "$TMPDIR/1-sample.md")
p1=$(cd "$TMPDIR" && ls docs/tmp/diff-polish-code-1-sample-step1-*.patch 2>/dev/null || true)
p3=$(cd "$TMPDIR" && ls docs/tmp/diff-polish-code-1-sample-step3-*.patch 2>/dev/null || true)
l3=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-step3-fixer-*.json 2>/dev/null || true)
ls=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-salvage-*.json 2>/dev/null || true)
assert_exit_code "Exits 1" "1" "$rc"
assert_contains "Salvage verifier passed" "$output" "Salvage verify: PASS"
assert_contains "Step 3 patch was written" "$p3" "diff-polish-code-1-sample-step3-"
assert_contains "Step 3 log was written" "$l3" "step3-fixer-"
assert_contains "Salvage log was written" "$ls" "salvage-"
assert_contains "Report banks both patches in step order" "$output" "Banked delta: $p1, $p3"
assert_contains "Report names step 3's log" "$output" "Log: $l3"
assert_contains "Report names the salvage log" "$output" "Log: $ls"
assert_contains "Note banks both patches in step order" "$note" "**Delta banked**: $p1, $p3"
assert_contains "Note names step 3's log" "$note" "**Log**: $l3"
assert_contains "Note names the salvage log" "$note" "**Log**: $ls"
assert_contains "Note records the salvage verdict" "$note" "landed edits hold up (PASS)"

# Breaker cases: the abort record in the shapes the two tests above skip.
echo "Test 7: first-step abort with no edits names the step log, no patch, no salvage"
setup_sequence "maxturns"
rc=0
output=$(run_sequence) || rc=$?
note=$(sed -n '/^## Audit (aborted/,$p' "$TMPDIR/1-sample.md")
l1=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-step1-fixer-*.json 2>/dev/null || true)
assert_exit_code "Exits 1" "1" "$rc"
assert_contains "Step 1 log was written" "$l1" "step1-fixer-"
assert_contains "Report names step 1's log" "$output" "Log: $l1"
assert_contains "Note names step 1's log" "$note" "**Log**: $l1"
assert_contains "Note says no edits landed" "$note" "**Edits landed**: no"
assert_not_contains "No banked delta in the note" "$note" "Delta banked"
assert_not_contains "No banked delta in the report" "$output" "Banked delta"
assert_not_contains "No salvage log" "$output" "salvage-"

echo "Test 8: double abort (salvage verifier also stalls) still names the salvage log"
setup_sequence "edit maxturns" "maxturns"
rc=0
output=$(run_sequence) || rc=$?
note=$(sed -n '/^## Audit (aborted/,$p' "$TMPDIR/1-sample.md")
p1=$(cd "$TMPDIR" && ls docs/tmp/diff-polish-code-1-sample-step1-*.patch 2>/dev/null || true)
l1=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-step1-fixer-*.json 2>/dev/null || true)
ls=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-salvage-*.json 2>/dev/null || true)
assert_contains "Salvage log was written" "$ls" "salvage-"
assert_contains "Report banks step 1's patch" "$output" "Banked delta: $p1"
assert_contains "Report names the step log" "$output" "Log: $l1"
assert_contains "Report names the salvage log" "$output" "Log: $ls"
assert_contains "Note names the salvage log" "$note" "**Log**: $ls"
assert_contains "Note records the double abort" "$note" "salvage verifier also"
[ "$(grep -c '^## Audit' "$TMPDIR/1-sample.md")" = "1" ] \
    && { echo "  PASS: One audit note"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: One audit note"; FAIL=$((FAIL + 1)); }

echo "Test 9: fixer abort with no new delta after an earlier fixer banks only step 1"
setup_sequence "edit fixed" "fail" "maxturns" "pass"
rc=0
output=$(run_sequence) || rc=$?
note=$(sed -n '/^## Audit (aborted/,$p' "$TMPDIR/1-sample.md")
p1=$(cd "$TMPDIR" && ls docs/tmp/diff-polish-code-1-sample-step1-*.patch 2>/dev/null || true)
l3=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-step3-fixer-*.json 2>/dev/null || true)
assert_contains "Step 3 log was written" "$l3" "step3-fixer-"
assert_contains "Note banks only step 1's patch" "$note" "**Delta banked**: $p1"
assert_not_contains "No step 3 patch" "$note" "diff-polish-code-1-sample-step3-"
assert_not_contains "No empty patch entry" "$note" "$p1, "
assert_contains "Report names step 3's log" "$output" "Log: $l3"
assert_contains "Salvage still verifies earlier edits" "$output" "Salvage verify: PASS"

echo "Test 10: a run that never started names its (empty) step log"
setup_sequence "silent"
rc=0
output=$(run_sequence) || rc=$?
note=$(sed -n '/^## Audit (aborted/,$p' "$TMPDIR/1-sample.md")
l1=$(cd "$TMPDIR" && ls docs/tmp/log-polish-code-1-sample-step1-fixer-*.json 2>/dev/null || true)
assert_exit_code "Exits 1" "1" "$rc"
assert_contains "Report names step 1's log" "$output" "Log: $l1"
assert_contains "Note names step 1's log" "$note" "**Log**: $l1"

echo "Test 11: re-run after an abort records only the second run's trail"
setup_sequence "edit maxturns" "pass" "edit maxturns" "pass"
run_sequence >/dev/null || true
sleep 1
rc=0
output=$(run_sequence) || rc=$?
note2=$(awk '/^## Audit \(aborted/{n++} n==2' "$TMPDIR/1-sample.md")
banked=$(grep -F "Banked delta:" <<<"$output" || true)
assert_contains "Second note exists" "$note2" "## Audit (aborted"
[ "$(grep -o 'diff-polish-code-' <<<"$banked" | wc -l | tr -d ' ')" = "1" ] \
    && { echo "  PASS: Second report banks one patch"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: Second report banks one patch ($banked)"; FAIL=$((FAIL + 1)); }
[ "$(grep -c '^- \*\*Log\*\*' <<<"$note2")" = "2" ] \
    && { echo "  PASS: Second note names two logs"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: Second note names two logs"; FAIL=$((FAIL + 1)); }

# Parallel work runs polish --code per task in background jobs, often in the
# same second; patch names carry the task name like the logs do, so one task's
# record never points at another task's patch.
echo "Test 12: patch names carry the task, so same-second runs on two tasks don't collide"
setup_sequence "edit maxturns" "pass"
run_sequence >/dev/null || true
p_a=$(cd "$TMPDIR" && ls docs/tmp/diff-polish-code-*.patch 2>/dev/null || true)
assert_contains "Patch name carries the task name" "$p_a" "diff-polish-code-1-sample-step1-"

echo "Test 10: the fixer sees later tasks that changed its files, and keeps their decisions"
setup
mkdir -p "$TMPDIR/docs/tasks/review" "$TMPDIR/docs/tasks/done"
printf '# Task 900: Set x\n\n**Plan**: none\n\n## Completed\n\n### Files changed\nsample.py\n\n**Proof**: 2026-10-01 · bash t.sh · pass\n' \
    > "$TMPDIR/docs/tasks/review/900-set-x.md"
printf '# Task 901: Keep x small\n\n## Completed\n\n### Decided\n- Decided: x stays at 1, because callers index by it.\n\n### Files changed\nsample.py\n\n**Proof**: 2026-10-05 · bash t.sh · pass\n' \
    > "$TMPDIR/docs/tasks/done/901-keep-x-small.md"
printf '# Task 899: Older\n\n## Completed\n\n### Files changed\nsample.py\n\n**Proof**: 2026-09-01 · bash t.sh · pass\n' \
    > "$TMPDIR/docs/tasks/done/899-older.md"
rc=0
output=$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/900-set-x.md 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Names the later task" "$output" "#901 (done, 2026-10-05) Keep x small — sample.py"
assert_contains "Quotes its decision" "$output" "Decided: x stays at 1, because callers index by it."
assert_contains "Later decisions win rule" "$output" "LATER DECISIONS WIN"
if grep -qF "#899" <<<"$output"; then
    echo "  FAIL: an older task is not a later decision"; FAIL=$((FAIL + 1))
else
    echo "  PASS: an older task is not listed"; PASS=$((PASS + 1))
fi

echo "Test 13: the read-only audit (BREAK=plan, task 587) edits only the task file"
# A landed plan member; the stub records its args, edits the product file
# (it must be put back) and reports one fail and one pass.
setup
R="$TMPDIR"
mkdir -p "$R/docs/tasks"/{backlog,next,doing,review,done,blocked} "$R/docs/plans"
cp "$(dirname "$SCRIPT_UNDER_TEST")/../../tasks/.TEMPLATE-task.md" "$R/docs/tasks/"
cp -R "$(dirname "$SCRIPT_UNDER_TEST")/.." "$R/docs/sprintbias"; rm -f "$R/docs/sprintbias/config.local"
printf '# Plan 12: probe\n\n## Member tasks\n\n- #950\n' > "$R/docs/plans/12-probe.md"
printf '# Task 950: Store rows\n\n**Plan**: 12\n**Held**: none\n**Tests**: true\n\n## Done when (automated)\n\n- [ ] rows store\n\n## Completed\n\n**Summary**: did it\n\n### Files changed\n- sample.py\n\n**Proof**: 2026-10-01 · true · pass\n' \
    > "$R/docs/tasks/review/950-store-rows.md"
printf 'x = 1\n' > "$R/sample.py"; printf 'keep\n' > "$R/other.py"
# It runs as `claude` on PATH, so the Claude profile passes --tools and
# --model and reads the JSON result.
mkdir -p "$R/bin"
cat > "$R/bin/claude" <<'STUBEOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$(dirname "$0")/../ro-args"
echo "audit edit" >> sample.py
echo '{"type":"result","subtype":"success","num_turns":1,"result":"### Rules checked\n- Values pass as parameters — fail (sample.py:1): joins a string\n- Docs in step — pass (sample.py:1)\n\n## Summary\nOne fail.\n\nVERDICT: FAIL"}'
STUBEOF
chmod +x "$R/bin/claude"
rc=0
output=$(cd "$R" && PATH="$R/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_AUDIT_READONLY=1 \
    SPRINTBIAS_MODEL_CODE_AUDIT=audit-model-x NO_COLOR=1 \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/950-store-rows.md 2>&1) || rc=$?
T950="$R/docs/tasks/review/950-store-rows.md"
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Product file put back" "$(cat "$R/sample.py")" "x = 1"
assert_not_contains "…without the audit's edit" "$(cat "$R/sample.py")" "audit edit"
assert_contains "…and the put-back is reported" "$output" "changed sample.py — put back"
assert_contains "Tools are read-only (no Edit/Write)" "$(cat "$R/ro-args")" "Read,Grep,Glob,Bash"
assert_contains "Prompt says change no file, add no tests, touch no database" "$(cat "$R/ro-args")" "Change no file, add no tests, touch no database"
assert_contains "Task keeps its proof" "$(cat "$T950")" "**Proof**: 2026-10-01 · true · pass"
fix=$(grep -l '^\*\*Fixes\*\*: #950' "$R"/docs/tasks/backlog/*.md 2>/dev/null | head -1 || true)
assert_contains "The fail became a fix task with Plan 12" "$(cat "${fix:-/dev/null}")" "**Plan**: 12"
fid=$(basename "${fix:-x}" | cut -d- -f1)
assert_contains "…named under ### Rules checked as fail → #N" "$(cat "$T950")" "Values pass as parameters — fail → #$fid"
assert_contains "…the pass line kept" "$(cat "$T950")" "Docs in step — pass (sample.py:1)"
assert_not_contains "…and the task is not Held on it" "$(grep '^\*\*Held\*\*' "$T950")" "fix #"
assert_contains "One summary line" "$output" "Read-only audit: 2 rule(s) checked · 1 fail · 1 fix task(s) filed"
model_seen=$(cd "$R" && bash -c 'source "$0"; SPRINTBIAS_MODEL_CODE_AUDIT=audit-model-x sprintbias_tier_model CODE_AUDIT' "$(dirname "$SCRIPT_UNDER_TEST")/../lib.sh" 2>/dev/null || true)
[ -n "$model_seen" ] && assert_contains "Uses MODEL_CODE_AUDIT" "$(cat "$R/ro-args")" "$model_seen"
order=$(awk '/^### Rules checked/{r=NR} /^\*\*Proof\*\*/{p=NR} END{print (r && p && r < p) ? "before" : "after"}' "$T950")
assert_contains "Rules checked sits before the Proof line" "$order" "before"

output=$(cd "$R" && PATH="$R/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_AUDIT_READONLY=1 NO_COLOR=1 \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/950-store-rows.md 2>&1) || true
assert_contains "Run again: the open fix is named, not filed twice" "$output" "already has open fix task #$fid"
assert_contains "…one fix task in all" "$(grep -l '^\*\*Fixes\*\*: #950' "$R"/docs/tasks/backlog/*.md | wc -l | tr -d ' ')" "1"
assert_contains "…and each verdict line is written once (breaker, again and after)" "$(grep -c 'Docs in step — pass' "$T950" | tr -d ' ')/$(grep -c '^- Values pass as parameters — fail → #' "$T950" | tr -d ' ')" "1/1"

echo "Test 14: a product file a doing/ task is working on is reported, never reverted"
printf '# Task 951: Next\n\n## Grounding\n\n**Touching:** sample.py\n' > "$R/docs/tasks/doing/951-next.md"
printf 'x = 1\n' > "$R/sample.py"
output=$(cd "$R" && PATH="$R/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_AUDIT_READONLY=1 NO_COLOR=1 \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/950-store-rows.md 2>&1) || true
assert_contains "Left as is, naming the worker" "$output" "left as is, since #951 worked beside it"
assert_contains "…the file keeps the change" "$(cat "$R/sample.py")" "audit edit"

echo "Test 15 (breaker, Neighbors): other work during the audit is never reverted"
# The pool runs the audit beside its dependents. A dependent that edits the
# same file and lands in review/ before the audit ends is no longer in doing/;
# one whose **Touching:** uses the brace form the task template allows never
# names the path literally. Either way the edit may be the dependent's.
rm -f "$R/docs/tasks/doing/951-next.md"
cat > "$R/bin/claude" <<'STUBEOF'
#!/usr/bin/env bash
echo "dependent edit" >> sample.py
printf '# Task 952: Dep\n\n**Proof**: 2026-10-01 · true · pass\n' > docs/tasks/review/952-dep.md
echo '{"type":"result","subtype":"success","num_turns":1,"result":"### Rules checked\n- Docs in step — pass (sample.py:1)\n\n## Summary\nok\n\nVERDICT: PASS"}'
STUBEOF
chmod +x "$R/bin/claude"
printf 'x = 1\n' > "$R/sample.py"
output=$(cd "$R" && PATH="$R/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_AUDIT_READONLY=1 NO_COLOR=1 \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/950-store-rows.md 2>&1) || true
assert_contains "A dependent that landed during the audit keeps its edit" "$(cat "$R/sample.py")" "dependent edit"
assert_contains "…and the change is reported, naming it" "$output" "#952"
rm -f "$R/docs/tasks/review/952-dep.md"
mkdir -p "$R/src"; printf 'a\n' > "$R/src/a.py"
printf '# Task 950: Store rows\n\n**Plan**: 12\n**Held**: none\n**Tests**: true\n\n## Completed\n\n### Files changed\n- src/a.py\n\n**Proof**: 2026-10-01 · true · pass\n' \
    > "$R/docs/tasks/review/950-store-rows.md"
printf '# Task 953: Next\n\n## Grounding\n\n**Touching:** src/{a,b}.py\n' > "$R/docs/tasks/doing/953-next.md"
sed -i.bak 's#>> sample.py#>> src/a.py#; /952-dep/d' "$R/bin/claude" && rm -f "$R/bin/claude.bak"
output=$(cd "$R" && PATH="$R/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_AUDIT_READONLY=1 NO_COLOR=1 \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/950-store-rows.md 2>&1) || true
assert_contains "A doing/ task with a brace-form Touching keeps its edit" "$(cat "$R/src/a.py")" "dependent edit"
rm -f "$R/docs/tasks/doing/953-next.md"
printf 'a\n' > "$R/src/a.py"
output=$(cd "$R" && PATH="$R/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 SPRINTBIAS_AUDIT_READONLY=1 NO_COLOR=1 \
    bash "$SCRIPT_UNDER_TEST" --code docs/tasks/review/950-store-rows.md 2>&1) || true
assert_not_contains "With no other work running, the audit's edit is still put back" "$(cat "$R/src/a.py")" "dependent edit"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
