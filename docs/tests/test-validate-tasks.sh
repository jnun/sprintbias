#!/usr/bin/env bash
# Test: validate-tasks.sh
# Integrity checks: IDs, title match, duplicates, Depends on / Blocks tokens

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/validate-tasks.sh"
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    # validate-tasks.sh uses SCRIPT_DIR/../../.. as PROJECT_ROOT
    mkdir -p "$TMPDIR/docs/sprintbias/scripts"
    mkdir -p "$TMPDIR/docs/tasks/backlog"
    mkdir -p "$TMPDIR/docs/tasks/next"
    mkdir -p "$TMPDIR/docs/tasks/doing"
    mkdir -p "$TMPDIR/docs/tasks/review"
    mkdir -p "$TMPDIR/docs/tasks/done"

    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh"
    # The script sources lib.sh (task_id/task_title/move_file + id-list parsers
    # live there, and lib.sh loads a cli/ provider profile), so the temp tree
    # must carry both or the `source` line aborts under set -e.
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
}

# Minimal well-formed task body (template fields present for realism; default
# path no longer requires them).
good_task() {
    local id="$1" title="${2:-Test task}" depends="${3:-none}" blocks="${4:-none}"
    cat <<EOF
# Task ${id}: ${title}

**Feature**: none
**Created**: 2026-01-01
**Docs**: none
**Depends on**: ${depends}
**Blocks**: ${blocks}
**Parent**: none

## Problem

Something needs fixing.

## Success criteria

- [ ] It works
EOF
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
        echo "  FAIL: $desc (should not contain '$needle')"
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

# --- Tests ---

echo "=== test-validate-tasks.sh ==="

# Test 1: No task files — exits 0
echo "Test 1: No tasks exits 0"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "All valid" "$output" "All task files are valid"

# Test 2: Valid task file — exits 0
echo "Test 2: Valid task exits 0"
setup
good_task 1 > "$TMPDIR/docs/tasks/backlog/1-test-task.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Valid exits 0" "0" "$rc"

# Test 3: Title ID mismatch — exits 1
echo "Test 3: Title/filename ID mismatch exits 1"
setup
cat > "$TMPDIR/docs/tasks/backlog/2-bad-title-id.md" << 'EOF'
# Task 99: Wrong ID in title

**Feature**: none
**Depends on**: none
**Blocks**: none

## Problem

Stuff.

## Success criteria

- [ ] Done
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Mismatch exits 1" "1" "$rc"
assert_contains "Reports title ID mismatch" "$output" "does not match filename ID"

# Test 4: Bad title format (no Task N) — exits 1
echo "Test 4: Bad title format exits 1"
setup
cat > "$TMPDIR/docs/tasks/backlog/3-bad-title.md" << 'EOF'
# Bad title

**Feature**: none
**Depends on**: none

## Problem

Stuff.

## Success criteria

- [ ] Done
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Bad title exits 1" "1" "$rc"
assert_contains "Reports title format" "$output" "Title must start with"

# Test 5: Missing Feature / Problem / Success is OK (template-guaranteed, not checked)
echo "Test 5: Missing template fields still exits 0"
setup
cat > "$TMPDIR/docs/tasks/backlog/4-minimal.md" << 'EOF'
# Task 4: Minimal integrity-only task

**Depends on**: none
**Blocks**: none
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Minimal integrity-only exits 0" "0" "$rc"
assert_not_contains "Does not require Feature" "$output" "Missing required field"
assert_not_contains "Does not require Problem" "$output" "Missing required section"

# Test 6: Duplicate ID across stages — exits 1
echo "Test 6: Duplicate ID exits 1"
setup
good_task 5 "First copy" > "$TMPDIR/docs/tasks/backlog/5-first.md"
good_task 5 "Second copy" > "$TMPDIR/docs/tasks/next/5-second.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Duplicate exits 1" "1" "$rc"
assert_contains "Reports duplicate" "$output" "Duplicate task ID 5"

# Test 7: Malformed Depends on token — exits 1
echo "Test 7: Bad Depends on token exits 1"
setup
good_task 6 "Bad dep" "not-a-number, 1" > "$TMPDIR/docs/tasks/backlog/6-bad-dep.md"
# also need a target for the valid "1" or archived is fine
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Bad dep exits 1" "1" "$rc"
assert_contains "Reports malformed Depends on" "$output" "Malformed **Depends on** token"

# Test 8: Archived / gone Depends on ID (no file) is OK
echo "Test 8: Archived Depends on ID exits 0"
setup
good_task 7 "Depends on gone" "999" > "$TMPDIR/docs/tasks/backlog/7-archived-dep.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Archived dep exits 0" "0" "$rc"

# Test 9: Malformed Blocks token — exits 1
echo "Test 9: Bad Blocks token exits 1"
setup
good_task 8 "Bad blocks" "none" "xyz-junk" > "$TMPDIR/docs/tasks/backlog/8-bad-blocks.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Bad blocks exits 1" "1" "$rc"
assert_contains "Reports malformed Blocks" "$output" "Malformed **Blocks** token"

# Test 10: --fix repairs title ID mismatch only
echo "Test 10: --fix repairs title ID"
setup
cat > "$TMPDIR/docs/tasks/backlog/9-fixable.md" << 'EOF'
# Task 42: Wrong number

**Depends on**: none
**Blocks**: none

## Problem

Needs title fix.

## Success criteria

- [ ] Fixed
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" --fix 2>&1) || rc=$?
content=$(cat "$TMPDIR/docs/tasks/backlog/9-fixable.md")
assert_contains "Title fixed to filename ID" "$content" "# Task 9:"
assert_contains "Keeps title text" "$content" "Wrong number"
# --fix with only title issues should end clean (fixed all)
assert_exit_code "Fix-only-title exits 0" "0" "$rc"

# Test 11: --help exits 0
echo "Test 11: --help exits 0"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" --help 2>&1) || rc=$?
assert_exit_code "Help exits 0" "0" "$rc"
assert_contains "Shows usage" "$output" "Usage:"
assert_contains "Mentions integrity" "$output" "integrity"

# Test 12: TEMPLATE files are skipped
echo "Test 12: TEMPLATE files skipped"
setup
cat > "$TMPDIR/docs/tasks/backlog/.TEMPLATE-task.md" << 'EOF'
# Template — not a real task
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Skips template exits 0" "0" "$rc"

# Test 13: Non-numeric ID in filename — exits 1
echo "Test 13: Non-numeric ID exits 1"
setup
cat > "$TMPDIR/docs/tasks/backlog/abc-bad-id.md" << 'EOF'
# Task abc: Bad ID
**Depends on**: none
## Problem
Bad.
## Success criteria
- [ ] Fix
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Non-numeric ID exits 1" "1" "$rc"
assert_contains "Reports invalid ID" "$output" "Invalid task ID"

# Test 14: Depends on range is accepted (no cycle check)
echo "Test 14: Depends on range OK"
setup
good_task 10 "Range dep" "1-3" > "$TMPDIR/docs/tasks/backlog/10-range.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Range dep exits 0" "0" "$rc"

# Test 15: --fix on a file with a fixable title AND an unfixable issue — exits 1
# Regression: fixing the title must not mask a remaining malformed dependency
# token. The tool must not report "all valid" while an integrity issue stands.
echo "Test 15: --fix mixed fixable+unfixable exits 1"
setup
cat > "$TMPDIR/docs/tasks/backlog/11-mixed.md" << 'EOF'
# Task 99: Fixable title but bad dep

**Depends on**: junk-token
**Blocks**: none

## Problem

Title is wrong AND dependency token is malformed.

## Success criteria

- [ ] Fix
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" --fix 2>&1) || rc=$?
assert_exit_code "Mixed fix exits 1" "1" "$rc"
assert_not_contains "Does not claim all valid" "$output" "All task files are valid"
assert_contains "Still reports malformed dep" "$output" "Malformed **Depends on** token"

# Test 16: Folder docs (README.md, INDEX.md) are skipped; a misnamed task fails
echo "Test 16: README/INDEX skipped, foo.md and 12.md still flagged"
setup
printf '# Backlog\n\nWhat this folder holds.\n' > "$TMPDIR/docs/tasks/backlog/README.md"
printf '# Index\n\n- 123\n' > "$TMPDIR/docs/tasks/backlog/INDEX.md"
printf '# Doing\n' > "$TMPDIR/docs/tasks/doing/readme.md"
good_task 123 "Valid task" > "$TMPDIR/docs/tasks/backlog/123-x.md"
printf '# Task foo: Misnamed\n' > "$TMPDIR/docs/tasks/backlog/foo.md"
printf '# Task 12: No slug\n' > "$TMPDIR/docs/tasks/next/12.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Misnamed task still fails validate" "1" "$rc"
assert_contains "Flags foo.md" "$output" "must be numeric): foo.md"
assert_contains "Flags 12.md" "$output" "must be numeric): 12.md"
assert_not_contains "Skips README.md" "$output" "README.md"
assert_not_contains "Skips readme.md (any case)" "$output" "readme.md"
assert_not_contains "Skips INDEX.md" "$output" "INDEX.md"
assert_contains "Counts only the three task files" "$output" "Total files:    3"

# Test 17: A prose Tests field is reported once, not word by word
echo "Test 17: Prose Tests field reported once"
setup
good_task 124 "Prose tests" | sed 's/^\*\*Feature\*\*: none$/**Feature**: none\
**Tests**: Fixed the one failing test/' > "$TMPDIR/docs/tasks/review/124-prose.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || rc=$?
assert_exit_code "Prose Tests is report-only" "0" "$rc"
assert_contains "Reports the prose once" "$output" '"Fixed the one failing test" → prose, not a runnable check'
assert_contains "One Tests issue" "$output" "Tests issues:   1"
assert_not_contains "No per-word warning" "$output" "Fixed → not under"

# Test 17b: whole entries — a bash prefix, a (note), TEST_ROOTS, no chmod nag
echo "Test 17b: Tests entries read like promote runs them"
setup
mkdir -p "$TMPDIR/docs/tests" "$TMPDIR/scripts"
printf 'exit 0\n' > "$TMPDIR/docs/tests/a.sh"          # not executable: bash runs it
printf 'exit 0\n' > "$TMPDIR/scripts/pytest.sh"
{ good_task 125 "Entries"; printf '%s\n' '**Tests**: `bash docs/tests/a.sh`; docs/tests/a.sh (new), scripts/pytest.sh tests/x.py -k y'; } \
    > "$TMPDIR/docs/tasks/review/125-entries.md"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || true
assert_not_contains "A bash prefix is not reported" "$output" '"bash"'
assert_not_contains "A (note) is not reported" "$output" "(new)"
assert_not_contains "A .sh file run by bash needs no chmod +x" "$output" "chmod"
assert_contains "A script outside the roots is named" "$output" "scripts/pytest.sh → not under a test root (docs/tests/;"
printf 'TEST_ROOTS=scripts/\n' > "$TMPDIR/docs/sprintbias/config.local"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || true
assert_not_contains "TEST_ROOTS admits scripts/" "$output" "pytest.sh →"
assert_not_contains "Its arguments are not checked as scripts" "$output" "tests/x.py"
rm -f "$TMPDIR/docs/sprintbias/config.local"

# Test 17c (breaker, #558): the reader on forms people write
echo "Test 17c: Tests reader — a file argument under a root, a closing period, nested notes, none (note)"
_ent=$(SPRINTBIAS_TEST_ROOTS='scripts/ tests/' bash -c 'source "$1/lib.sh" >/dev/null 2>&1
  for v in "scripts/pytest.sh tests/test_api.py -k login" "docs/tests/a.sh docs/tests/b.sh" \
           "Run docs/tests/a.sh." "docs/tests/a.sh (see (#12))" "none (manual check)"; do
    printf "[%s] " "$(sprintbias_tests_entries "$v" | tr "\t\n" "|;")"
  done' _ "$SPRINTBIAS_SRC")
assert_contains "A test file under a root after a script is its argument, not a second check" "$_ent" "[check|scripts/pytest.sh|tests/test_api.py -k login;]"
assert_contains "Two .sh scripts with a space are still two checks" "$_ent" "[check|docs/tests/a.sh|;check|docs/tests/b.sh|;]"
assert_contains "A sentence's closing period leaves the path" "$_ent" "[check|docs/tests/a.sh|;prose|Run;]"
assert_contains "A nested (note) drops whole" "$_ent" "[check|docs/tests/a.sh|;]"
assert_contains "none with a (note) is none" "$_ent" "[] "

# Test 18: the two name rules every task-folder walk shares (lib.sh)
echo "Test 18: folder-doc and task-name helpers"
_names=$(bash -c 'source "$1/lib.sh" >/dev/null 2>&1
  for n in README.md readme.md INDEX.md .TEMPLATE-task.md TEMPLATE-x.md 123-x.md foo.md 12.md NOTES.md; do
    d=-; t=-
    sprintbias_is_folder_doc "$n" && d=doc
    sprintbias_is_task_name "$n" && t=task
    printf "%s:%s:%s " "$n" "$d" "$t"
  done' _ "$SPRINTBIAS_SRC")
assert_contains "README/INDEX/templates are folder docs, not tasks" "$_names" "README.md:doc:- readme.md:doc:- INDEX.md:doc:- .TEMPLATE-task.md:doc:- TEMPLATE-x.md:doc:-"
assert_contains "Only <id>-<slug>.md is a task; misnamed files are neither" "$_names" "123-x.md:-:task foo.md:-:- 12.md:-:- NOTES.md:-:-"

# Test 19 (#584): a review/ task's structure — plain validate reports, --fix
# repairs in place, a second repair changes nothing.
echo "Test 19: review/ task structure (one ## Completed, no ## section inside it)"
v() { bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" "$@" 2>&1; }
setup
bt='```'
{ good_task 30; printf '\n<!-- hint\n## Completed\n### Files changed\n-->\n\n## Completed\n\n**Summary**: did it\n\n## Test log\n\n- one failure\n\n### Files changed\na.sh\n\n**Proof**: 2026-11-17 · bash t.sh · pass\n\n## Completed\n\n### Decided\n- Decided: y\n\n%s\n## Fake\n### Files changed\n%s\n\n## Outcome\n\nkept\n' "$bt" "$bt"; } \
    > "$TMPDIR/docs/tasks/review/30-messy.md"
R30="$TMPDIR/docs/tasks/review/30-messy.md"
cp "$R30" "$TMPDIR/before.md"
rc=0; output=$(v) || rc=$?
assert_exit_code "plain validate: a structure issue exits 1" "1" "$rc"
assert_contains "plain validate: names the second ## Completed" "$output" "Structure: merged a second ## Completed into the first"
assert_contains "plain validate: names the stray section" "$output" "Structure: moved ## Test log after ## Completed"
assert_not_contains "plain validate: ## Outcome (after Completed's content) is left in place" "$output" "moved ## Outcome"
assert_contains "plain validate: writes nothing" "$(cmp "$R30" "$TMPDIR/before.md" && echo same)" "same"
output=$(v --fix --dry-run) || true
assert_contains "--fix --dry-run: shows the repair" "$output" "[DRY RUN] Would repair: moved ## Test log after ## Completed"
assert_contains "--fix --dry-run: writes nothing" "$(cmp "$R30" "$TMPDIR/before.md" && echo same)" "same"
rc=0; output=$(v --fix) || rc=$?
assert_contains "--fix: one line per repair" "$output" "Repaired: merged a second ## Completed into the first ("
assert_contains "--fix: names the moved section" "$output" "Repaired: moved ## Test log after ## Completed ("
assert_exit_code "--fix: a fully repaired file exits 0" "0" "$rc"
# Two lines read '## Completed': the hint comment's and the one real heading.
assert_contains "--fix: one ## Completed left (plus the hint comment's)" "count=$(grep -c '^## Completed' "$R30")" "count=2"
assert_contains "--fix: the hint comment's headings stay" "$(cat "$R30")" "<!-- hint
## Completed
### Files changed
-->"
assert_contains "--fix: the fenced heading stays in its fence" "$(cat "$R30")" "$bt
## Fake"
order="$(grep -nE '^(\*\*Proof\*\*|- Decided: y|## Test log|## Outcome)' "$R30" | cut -d: -f2- | cut -c1-12 | tr '\n' '|')"
assert_contains "--fix: Completed's content, then Test log, then Outcome" "$order" "**Proof**: 2|- Decided: y|## Test log|## Outcome|"
assert_contains "--fix: every line kept" "$(cat "$R30")" "one failure"
cp "$R30" "$TMPDIR/after.md"
rc=0; output=$(v --fix) || rc=$?
assert_not_contains "second --fix: nothing to repair" "$output" "Repaired:"
assert_contains "second --fix: the file is byte-identical" "$(cmp "$R30" "$TMPDIR/after.md" && echo same)" "same"
# None: a clean landed task, and a doing/ task with the same mess, are left alone.
setup
{ good_task 31; printf '\n## Completed\n\n**Summary**: ok\n\n**Proof**: 2026-11-17 · bash t.sh · pass\n\n## Test log\n\n- later note\n'; } > "$TMPDIR/docs/tasks/review/31-clean.md"
{ good_task 32; printf '\n## Completed\n\n## Test log\n\n### Files changed\na.sh\n'; } > "$TMPDIR/docs/tasks/doing/32-mid-edit.md"
cp "$TMPDIR/docs/tasks/review/31-clean.md" "$TMPDIR/c.md"; cp "$TMPDIR/docs/tasks/doing/32-mid-edit.md" "$TMPDIR/d.md"
rc=0; output=$(v --fix) || rc=$?
assert_exit_code "clean review/ task and doing/ task: exit 0" "0" "$rc"
assert_not_contains "no Structure issue" "$output" "Structure:"
assert_contains "clean review/ file untouched" "$(cmp "$TMPDIR/docs/tasks/review/31-clean.md" "$TMPDIR/c.md" && echo same)" "same"
assert_contains "doing/ file untouched" "$(cmp "$TMPDIR/docs/tasks/doing/32-mid-edit.md" "$TMPDIR/d.md" && echo same)" "same"
# Many: three ## Completed merge into one, bodies in order; CRLF headings read.
setup
{ good_task 33; printf '\n## Completed\n\nA\n\n## Completed\n\nB\n\n## Completed\n\nC\n'; } > "$TMPDIR/docs/tasks/review/33-many.md"
output=$(v --fix) || true
assert_contains "three Completed: one left" "count=$(grep -c '^## Completed' "$TMPDIR/docs/tasks/review/33-many.md")" "count=1"
assert_contains "three Completed: bodies in order" "$(grep -E '^[ABC]$' "$TMPDIR/docs/tasks/review/33-many.md" | tr -d '\n')" "ABC"
printf '# Task 34: crlf\r\n\r\n## Completed\r\n\r\nA\r\n\r\n## Completed\r\n\r\nB\r\n' > "$TMPDIR/docs/tasks/review/34-crlf.md"
output=$(v --fix) || true
assert_contains "CRLF: second Completed merged" "count=$(grep -c '^## Completed' "$TMPDIR/docs/tasks/review/34-crlf.md")" "count=1"
# Breaker (#584): a labeled second section ('## Completed (round 2)', as
# reworked tasks in done/ carry) is a second Completed. It merges whole, its
# label kept as a ### line, so its summary and its Files changed stay together.
setup
R35="$TMPDIR/docs/tasks/review/35-round.md"
{ good_task 35; printf '\n## Completed\n\nR1\n\n### Files changed\na.sh\n\n## Rework (round 1)\n\n- fix it\n\n## Completed (round 2)\n\nR2 summary\n\n### Files changed\nb.sh\n'; } > "$R35"
output=$(v --fix) || true
assert_contains "labeled Completed: named as merged" "$output" "Repaired: merged ## Completed (round 2) into the first ## Completed"
assert_contains "labeled Completed: one ## Completed left" "count=$(grep -c '^## Completed' "$R35")" "count=1"
order="$(grep -nE '^(R1|R2 summary|b\.sh|### Completed \(round 2\)|## Rework)' "$R35" | cut -d: -f2- | tr '\n' '|')"
assert_contains "labeled Completed: round 2 stays whole, Rework after" "$order" "R1|### Completed (round 2)|R2 summary|b.sh|## Rework (round 1)|"
cp "$R35" "$TMPDIR/after.md"; output=$(v --fix) || true
assert_contains "labeled Completed: second --fix is a no-op" "$(cmp "$R35" "$TMPDIR/after.md" && echo same)" "same"

# Unknown option: the retired --commands / --docs flags (task 710) stop with
# exit 1, so an old habit never reads as a pass.
echo "Test: an unknown option exits 1 with the usage line"
setup
for opt in --commands --docs --bogus; do
    rc=0
    output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" "$opt" 2>&1) || rc=$?
    assert_exit_code "$opt exits 1" "1" "$rc"
    assert_contains "$opt names itself" "$output" "Unknown option: $opt"
done

# --- The retired blocked/ folder (task 715) ---
echo "Test: validate names an old blocked/ folder; --fix moves its files to backlog/"
setup
mkdir -p "$TMPDIR/docs/tasks/blocked"
good_task 31 "Parked" > "$TMPDIR/docs/tasks/blocked/31-parked.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || true
assert_contains "plain validate names the fix" "$out" "./sprint.sh validate --fix"
[ -f "$TMPDIR/docs/tasks/blocked/31-parked.md" ] && { echo "  PASS: plain validate moves nothing"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: plain validate moved the file"; FAIL=$((FAIL + 1)); }
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh --fix --dry-run 2>&1) || true
assert_contains "--dry-run says what it would move" "$out" "Would move docs/tasks/blocked/31-parked.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh --fix 2>&1) || true
assert_contains "--fix reports the move" "$out" "Moved docs/tasks/blocked/31-parked.md"
if [ -f "$TMPDIR/docs/tasks/backlog/31-parked.md" ] && [ ! -d "$TMPDIR/docs/tasks/blocked" ]; then
    echo "  PASS: --fix moves the file to backlog/ and removes blocked/"; PASS=$((PASS + 1))
else
    echo "  FAIL: --fix left blocked/ or did not move the file"; FAIL=$((FAIL + 1))
fi
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh --fix 2>&1) || true
assert_not_contains "a second --fix has nothing to move" "$out" "blocked/"

echo "Test: --fix removes an old blocked/ that holds only .gitkeep (every earlier install shipped one)"
setup
mkdir -p "$TMPDIR/docs/tasks/blocked"; : > "$TMPDIR/docs/tasks/blocked/.gitkeep"
good_task 32 "Parked" > "$TMPDIR/docs/tasks/blocked/32-parked.md"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh --fix >/dev/null 2>&1) || true
if [ -f "$TMPDIR/docs/tasks/backlog/32-parked.md" ] && [ ! -d "$TMPDIR/docs/tasks/blocked" ]; then
    echo "  PASS: --fix moves the task and removes blocked/ with its .gitkeep"; PASS=$((PASS + 1))
else
    echo "  FAIL: --fix left blocked/ behind (.gitkeep)"; FAIL=$((FAIL + 1))
fi
setup
mkdir -p "$TMPDIR/docs/tasks/blocked"; : > "$TMPDIR/docs/tasks/blocked/.gitkeep"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh --fix >/dev/null 2>&1) || true
[ ! -d "$TMPDIR/docs/tasks/blocked" ] && { echo "  PASS: --fix removes a blocked/ holding only .gitkeep"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: --fix left an empty blocked/ with .gitkeep"; FAIL=$((FAIL + 1)); }

# --- Summary ---
echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
