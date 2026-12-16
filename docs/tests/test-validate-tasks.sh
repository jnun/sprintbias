#!/usr/bin/env bash
# Test: validate-tasks.sh
# Integrity checks: IDs, title match, duplicates, Depends on / Blocks tokens

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$SB_SRC/docs/sprintbias/scripts/validate-tasks.sh"
SPRINTBIAS_SRC="$SB_SRC/docs/sprintbias"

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
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"
        FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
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
printf 'TEST_ROOTS=scripts/\n' > "$TMPDIR/docs/sprintbias.local.conf"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/validate-tasks.sh" 2>&1) || true
assert_not_contains "TEST_ROOTS admits scripts/" "$output" "pytest.sh →"
assert_not_contains "Its arguments are not checked as scripts" "$output" "tests/x.py"
rm -f "$TMPDIR/docs/sprintbias.local.conf"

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

# --- Duplicate task IDs: --fix renumbers every copy but the older one ---
V="docs/sprintbias/scripts/validate-tasks.sh"
tree_sum() { (cd "$TMPDIR" && find docs -type f ! -path 'docs/sprintbias/*' -o -name sprintbias.state | sort | xargs cat | cksum); }

echo "Test: contactcmd shape — a 5daydocs-era review/ task and a current doing/ task share 68 (fail: one of each pair never gets a GitHub issue)"
setup
mkdir -p "$TMPDIR/docs/plans"
printf 'TASK_ID=85\n' > "$TMPDIR/docs/sprintbias.state"
cat > "$TMPDIR/docs/tasks/review/68-old-import.md" <<'EOF'
# Task 68: Old import

**Status**: done

## Problem

Imported from 5daydocs.
EOF
cat > "$TMPDIR/docs/tasks/doing/68-current-sync.md" <<'EOF'
# Task 68: Current sync

**Created**: 2026-11-01
**Plan**: 9
**Depends on**: 70
**Dependents**: none

## Problem

Current work.
EOF
good_task 70 "Dep target" none 68 > "$TMPDIR/docs/tasks/backlog/70-dep-target.md"
good_task 71 "Names 68" 68 > "$TMPDIR/docs/tasks/backlog/71-names-68.md"
printf '# Plan 9: Sync\n\n## Member tasks\n\n- #68 — Current sync\n' > "$TMPDIR/docs/plans/9-sync.md"
# Second duplicate pair: the doing/ copy is CRLF.
good_task 79 "Old review" > "$TMPDIR/docs/tasks/review/79-old-review.md"
good_task 79 "Crlf current" | sed 's/$/\r/' > "$TMPDIR/docs/tasks/doing/79-crlf-current.md"

before=$(tree_sum)
out=$(cd "$TMPDIR" && bash "$V" --fix --dry-run 2>&1) || true
assert_contains "dry run names the keeper" "$out" "#68 keeps: docs/tasks/review/68-old-import.md"
assert_contains "dry run names the move and new ID" "$out" "[DRY RUN] Would renumber #68 → #86: docs/tasks/doing/68-current-sync.md → docs/tasks/doing/86-current-sync.md"
assert_contains "dry run gives the next ID to the next copy" "$out" "Would renumber #79 → #87"
assert_contains "dry run names the reciprocal rewrite" "$out" "Would rewrite docs/tasks/backlog/70-dep-target.md **Blocks**: 68 → 86"
assert_contains "dry run names the plan rewrite" "$out" "Would rewrite docs/plans/9-sync.md member #68 → #86"
assert_contains "dry run lists the ambiguous reference" "$out" "check: docs/tasks/backlog/71-names-68.md **Depends on** names #68"
[ "$(tree_sum)" = "$before" ] && { echo "  PASS: --dry-run changes no file"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: --dry-run changed a file"; FAIL=$((FAIL + 1)); }

rc=0; out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || rc=$?
assert_exit_code "one --fix run repairs both pairs" "0" "$rc"
f86="$TMPDIR/docs/tasks/doing/86-current-sync.md"
[ -f "$f86" ] && [ ! -e "$TMPDIR/docs/tasks/doing/68-current-sync.md" ] && [ -f "$TMPDIR/docs/tasks/review/68-old-import.md" ] \
    && { echo "  PASS: the newer doing/ copy moves to 86; the older review/ task keeps 68"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: wrong files after --fix"; FAIL=$((FAIL + 1)); }
assert_contains "title line follows the new ID" "$(head -n1 "$f86")" "# Task 86: Current sync"
assert_exit_code "one Renumbered from header line" "1" "$(grep -c '^\*\*Renumbered from\*\*: 68 (duplicate ID)$' "$f86")"
assert_contains "counter raised to the last new ID" "$(cat "$TMPDIR/docs/sprintbias.state")" "TASK_ID=87"
assert_contains "reciprocal edge follows the renumbered task" "$(cat "$TMPDIR/docs/tasks/backlog/70-dep-target.md")" "**Blocks**: 86"
assert_contains "ambiguous reference left as written" "$(cat "$TMPDIR/docs/tasks/backlog/71-names-68.md")" "**Depends on**: 68"
assert_contains "plan member follows the renumbered task" "$(cat "$TMPDIR/docs/plans/9-sync.md")" "- #86 — Current sync"
f87="$TMPDIR/docs/tasks/doing/87-crlf-current.md"
[ "$(head -n1 "$f87")" = $'# Task 87: Crlf current\r' ] && grep -q $'^\\*\\*Renumbered from\\*\\*: 79 (duplicate ID)\r$' "$f87" \
    && [ "$(grep -c $'\r$' "$f87")" = "$(wc -l < "$f87" | tr -d ' ')" ] \
    && { echo "  PASS: a CRLF task repairs and keeps CRLF on every line"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: CRLF task lost its endings or was not repaired"; FAIL=$((FAIL + 1)); }
rc=0; out=$(cd "$TMPDIR" && bash "$V" 2>&1) || rc=$?
assert_not_contains "validate reports no duplicate after the repair" "$out" "Duplicate task ID"
after=$(tree_sum)
(cd "$TMPDIR" && bash "$V" --fix >/dev/null 2>&1) || true
[ "$(tree_sum)" = "$after" ] && { echo "  PASS: a second --fix changes nothing"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: a second --fix changed files"; FAIL=$((FAIL + 1)); }

echo "Test: keeper order — same folder: the earlier Created keeps; no Created never reads older; three copies all repair through git mv"
setup
printf 'TASK_ID=12\n' > "$TMPDIR/docs/sprintbias.state"
good_task 12 "Newer" | sed 's/2026-01-01/2026-03-01/' > "$TMPDIR/docs/tasks/backlog/12-a-newer.md"
good_task 12 "Older" | sed 's/2026-01-01/2026-02-01/' > "$TMPDIR/docs/tasks/backlog/12-b-older.md"
good_task 12 "Undated" | grep -v '^\*\*Created' > "$TMPDIR/docs/tasks/backlog/12-c-undated.md"
(cd "$TMPDIR" && git init -q && git add -A) || true
rc=0; out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || rc=$?
assert_exit_code "three copies repair in one run" "0" "$rc"
[ -f "$TMPDIR/docs/tasks/backlog/12-b-older.md" ] && [ -f "$TMPDIR/docs/tasks/backlog/13-a-newer.md" ] && [ -f "$TMPDIR/docs/tasks/backlog/14-c-undated.md" ] \
    && { echo "  PASS: earlier Created keeps 12; the others take 13 and 14 in keeper order"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: keeper order wrong: $(ls "$TMPDIR/docs/tasks/backlog")"; FAIL=$((FAIL + 1)); }
idx=$(cd "$TMPDIR" && git ls-files docs/tasks/backlog 2>/dev/null)
assert_contains "the move goes through git mv: the index holds the new name" "$idx" "docs/tasks/backlog/13-a-newer.md"
assert_not_contains "the move goes through git mv: the old name leaves the index" "$idx" "docs/tasks/backlog/12-a-newer.md"

echo "Test: a doing/ copy a live run holds is named and left; the other duplicate in the same run repairs (fail: renumbering a file a live worker writes)"
setup
printf 'TASK_ID=40\n' > "$TMPDIR/docs/sprintbias.state"
good_task 30 "Kept" > "$TMPDIR/docs/tasks/review/30-kept.md"
good_task 30 "Live" > "$TMPDIR/docs/tasks/doing/30-live.md"
good_task 31 "Kept too" > "$TMPDIR/docs/tasks/review/31-kept-too.md"
good_task 31 "Stale claim" > "$TMPDIR/docs/tasks/doing/31-stale-claim.md"
printf 'sleep 30\n' > "$TMPDIR/work.sh"
bash "$TMPDIR/work.sh" & live_pid=$!
mkdir -p "$TMPDIR/docs/tmp"
printf '{"ts":"2026-12-07T00:00:00","event":"run","pid":"%s"}\n{"ts":"2026-12-07T00:00:01","event":"task_started","task":"30-live.md"}\n' "$live_pid" > "$TMPDIR/docs/tmp/run-work-1.jsonl"
rc=0; out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || rc=$?
kill "$live_pid" 2>/dev/null; wait "$live_pid" 2>/dev/null || true
assert_contains "held copy is named with the re-run step" "$out" "docs/tasks/doing/30-live.md is held by a live run; re-run validate --fix after the run ends"
[ -f "$TMPDIR/docs/tasks/doing/30-live.md" ] && ! grep -q 'Renumbered' "$TMPDIR/docs/tasks/doing/30-live.md" \
    && { echo "  PASS: held copy unchanged"; PASS=$((PASS + 1)); } || { echo "  FAIL: held copy was changed"; FAIL=$((FAIL + 1)); }
[ -f "$TMPDIR/docs/tasks/doing/41-stale-claim.md" ] && { echo "  PASS: the unheld duplicate repairs in the same run"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: unheld duplicate not repaired"; FAIL=$((FAIL + 1)); }
assert_exit_code "a held duplicate keeps validate non-clean" "1" "$rc"

echo "Test: the forms help/validate.md promises — flag order, '#N' ids, a checklist plan line, a run from a subfolder (fail: a documented form skips the repair)"
setup
mkdir -p "$TMPDIR/docs/plans"
printf 'TASK_ID=90\n' > "$TMPDIR/docs/sprintbias.state"
good_task 5 "Old" > "$TMPDIR/docs/tasks/review/5-old.md"
good_task 5 "New" '#8' | sed 's/2026-01-01/2026-02-01/; s/^\*\*Feature\*\*: none/**Plan**: 3/' > "$TMPDIR/docs/tasks/doing/5-new.md"
good_task 8 "Target" none '#5' > "$TMPDIR/docs/tasks/backlog/8-target.md"
printf '# Plan 3: P\n\n## Member tasks\n\n- [ ] #5 New\n' > "$TMPDIR/docs/plans/3-p.md"
before=$(tree_sum)
out=$(cd "$TMPDIR" && bash "$V" --dry-run --fix 2>&1) || true
assert_contains "--dry-run --fix (either order) prints the plan" "$out" "[DRY RUN] Would renumber #5 → #91"
[ "$(tree_sum)" = "$before" ] && { echo "  PASS: --dry-run --fix changes no file"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: --dry-run --fix changed a file"; FAIL=$((FAIL + 1)); }
(cd "$TMPDIR/docs/tasks" && bash ../sprintbias/scripts/validate-tasks.sh --fix >/dev/null 2>&1) || true
[ -f "$TMPDIR/docs/tasks/doing/91-new.md" ] && { echo "  PASS: --fix from a subfolder repairs at the project root"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: --fix from a subfolder did not repair"; FAIL=$((FAIL + 1)); }
assert_contains "a '#5' reciprocal edge follows the renumbered task" "$(cat "$TMPDIR/docs/tasks/backlog/8-target.md")" "**Blocks**: 91"
assert_contains "a '- [ ] #5' plan line follows the renumbered task" "$(cat "$TMPDIR/docs/plans/3-p.md")" "- [ ] #91 New"

echo "Test: a mention the keeper mirrors back stays silent and unchanged, as help/validate.md says (fail: noise a person must clear, or a link re-pointed)"
setup
printf 'TASK_ID=90\n' > "$TMPDIR/docs/sprintbias.state"
good_task 5 "Old" none 7 > "$TMPDIR/docs/tasks/review/5-old.md"
good_task 5 "New" | sed 's/2026-01-01/2026-02-01/' > "$TMPDIR/docs/tasks/doing/5-new.md"
good_task 7 "Dep" 5 > "$TMPDIR/docs/tasks/backlog/7-dep.md"
out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || true
assert_not_contains "a keeper-mirrored mention is not listed" "$out" "check: docs/tasks/backlog/7-dep.md"
assert_contains "a keeper-mirrored mention stays as written" "$(cat "$TMPDIR/docs/tasks/backlog/7-dep.md")" "**Depends on**: 5"

echo "Test: help/validate.md names the step the held-copy line prints (fail: the help and the output drift apart)"
HELP="$SPRINTBIAS_SRC/help/validate.md"
assert_contains "help names the duplicate repair" "$(tr '\n' ' ' < "$HELP")" "--fix renumbers duplicate task IDs"
assert_contains "help names the held-copy step" "$(tr '\n' ' ' < "$HELP")" "re-run validate --fix after the run ends"
assert_contains "help names the header line" "$(cat "$HELP")" '`**Renumbered from**: N (duplicate ID)`'

echo "Test: the plan rewrite stays inside ## Member tasks (guards: a '- #68' bullet under ## Notes was renumbered too)"
setup
mkdir -p "$TMPDIR/docs/plans"
printf 'TASK_ID=85\n' > "$TMPDIR/docs/sprintbias.state"
good_task 68 "Old" > "$TMPDIR/docs/tasks/review/68-old.md"
good_task 68 "New" | sed 's/2026-01-01/2026-02-01/; s/^\*\*Feature\*\*: none/**Plan**: 9/' > "$TMPDIR/docs/tasks/doing/68-new.md"
printf '# Plan 9: P\n\n## Member tasks\n\n- #68 — New\n\n## Notes\n\n- #68 shipped the first cut\n' > "$TMPDIR/docs/plans/9-p.md"
(cd "$TMPDIR" && bash "$V" --fix >/dev/null 2>&1) || true
assert_contains "the member line follows the renumbered task" "$(cat "$TMPDIR/docs/plans/9-p.md")" "- #86 — New"
assert_contains "the ## Notes bullet stays as written" "$(cat "$TMPDIR/docs/plans/9-p.md")" "- #68 shipped the first cut"

echo "Test: a run cut short around the move finishes on the next --fix (guards: a kill right after the move lost the Renumbered from line and left the reciprocal edge on the old ID)"
FAKEBIN=$(mktemp -d)
# A git that does the move, then kills the validate run (its parent) before or after it.
cat > "$FAKEBIN/git" <<'EOF'
#!/bin/bash
[ "$1" = mv ] || exit 1
case "$2" in *.tmp) /bin/mv "$2" "$3"; exit 0 ;; esac
[ "$KILL_AT" = before ] && kill -9 "$PPID"
/bin/mv "$2" "$3"; kill -9 "$PPID"
EOF
chmod +x "$FAKEBIN/git"
for at in after before; do
    setup
    printf 'TASK_ID=85\n' > "$TMPDIR/docs/sprintbias.state"
    good_task 68 "Old" > "$TMPDIR/docs/tasks/review/68-old.md"
    good_task 68 "New" 70 | sed 's/2026-01-01/2026-02-01/' > "$TMPDIR/docs/tasks/doing/68-new.md"
    good_task 70 "Target" none 68 > "$TMPDIR/docs/tasks/backlog/70-target.md"
    (cd "$TMPDIR"; KILL_AT=$at PATH="$FAKEBIN:$PATH" bash "$V" --fix >/dev/null 2>&1 || true) 2>/dev/null
    rm -rf "$TMPDIR/docs/tmp/.sprint-alloc.lock"
    (cd "$TMPDIR" && bash "$V" --fix >/dev/null 2>&1) || true
    f86="$TMPDIR/docs/tasks/doing/86-new.md"
    [ -f "$f86" ] && [ ! -e "$TMPDIR/docs/tasks/doing/68-new.md" ] && [ -z "$(ls "$TMPDIR/docs/tasks/doing" | grep -v '^86-new.md$')" ] \
        && { echo "  PASS: killed $at the move: the copy ends at 86"; PASS=$((PASS + 1)); } \
        || { echo "  FAIL: killed $at the move: doing/ holds $(ls "$TMPDIR/docs/tasks/doing" | tr '\n' ' ')"; FAIL=$((FAIL + 1)); }
    assert_contains "killed $at the move: Renumbered from is written" "$(cat "$f86" 2>/dev/null)" "**Renumbered from**: 68 (duplicate ID)"
    assert_contains "killed $at the move: the reciprocal edge follows" "$(cat "$TMPDIR/docs/tasks/backlog/70-target.md")" "**Blocks**: 86"
done
rm -rf "$FAKEBIN"

echo "Test: --fix --dry-run plans a duplicate whose copy sits in blocked/ (guards: the dry run hid it while --fix moved and renumbered it)"
setup
mkdir -p "$TMPDIR/docs/tasks/blocked"
printf 'TASK_ID=85\n' > "$TMPDIR/docs/sprintbias.state"
good_task 68 "Old" > "$TMPDIR/docs/tasks/review/68-old.md"
good_task 68 "Parked" > "$TMPDIR/docs/tasks/blocked/68-parked.md"
out=$(cd "$TMPDIR" && bash "$V" --fix --dry-run 2>&1) || true
assert_contains "dry run renumbers the blocked/ copy into backlog/" "$out" "Would renumber #68 → #86: docs/tasks/blocked/68-parked.md → docs/tasks/backlog/86-parked.md"
out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || true
assert_contains "--fix does what the dry run planned" "$out" "Renumbered #68 → #86: docs/tasks/backlog/68-parked.md → docs/tasks/backlog/86-parked.md"

echo "Test: the reference scan reads each task file once (guards: it re-read every file per duplicate ID — 600 tasks with 3 duplicates took 65s against 19s plain)"
setup
printf 'TASK_ID=40\n' > "$TMPDIR/docs/sprintbias.state"
for n in 1 2 3; do
    good_task "$n" "Old" > "$TMPDIR/docs/tasks/review/$n-old.md"
    good_task "$n" "New" | sed 's/2026-01-01/2026-02-01/' > "$TMPDIR/docs/tasks/backlog/$n-new.md"
done
for n in $(seq 10 30); do good_task "$n" "T" "$((n - 1))" "$((n + 1))" > "$TMPDIR/docs/tasks/backlog/$n-t.md"; done
# Count calls to the id-list core: the repair's own parses (dry run minus plain
# validate) stay at or under plain validate's, and both are above zero.
cat >> "$TMPDIR/docs/sprintbias/lib.sh" <<'EOF'
eval "$(declare -f sprintbias_id_list | sed '1s/sprintbias_id_list/_sb_id_list_counted/')"
sprintbias_id_list() { echo x >> "$COUNT_FILE"; _sb_id_list_counted "$@"; }
EOF
: > "$TMPDIR/plain.count"; : > "$TMPDIR/dry.count"
(cd "$TMPDIR" && COUNT_FILE="$TMPDIR/plain.count" bash "$V" >/dev/null 2>&1) || true
(cd "$TMPDIR" && COUNT_FILE="$TMPDIR/dry.count" bash "$V" --fix --dry-run >/dev/null 2>&1) || true
plain_n=$(wc -l < "$TMPDIR/plain.count" | tr -d ' '); dry_n=$(wc -l < "$TMPDIR/dry.count" | tr -d ' ')
repair_n=$((dry_n - plain_n))
echo "  (core calls: plain $plain_n, repair $repair_n)"
assert_exit_code "plain validate parses through the core" "1" "$([ "$plain_n" -gt 0 ] && echo 1 || echo 0)"
assert_exit_code "the repair parses through the core" "1" "$([ "$repair_n" -gt 0 ] && echo 1 || echo 0)"
assert_exit_code "the repair parses id lists no more often than plain validate" "1" "$([ "$repair_n" -le "$plain_n" ] && echo 1 || echo 0)"

echo "Test: _sprintbias_write_field inserts under the title without **Depends on**, and keeps CRLF on overwrite (guards: it returned 1 with no anchor, and dropped the \\r when it overwrote a CRLF field)"
setup
printf '# Task 5: Bare\n\n## Problem\n\nx\n' > "$TMPDIR/bare.md"
printf '# Task 6: Crlf\r\n\r\n**Depends on**: none\r\n**Held**: old\r\n' > "$TMPDIR/crlf.md"
rc=0; (cd "$TMPDIR" && source docs/sprintbias/lib.sh && _sprintbias_write_field bare.md Held "x" && _sprintbias_write_field crlf.md Held "new") || rc=$?
assert_exit_code "write_field succeeds on both files" "0" "$rc"
assert_contains "no anchor: the field goes under the title" "$(head -n3 "$TMPDIR/bare.md" | tr '\n' '|')" "# Task 5: Bare||**Held**: x|"
grep -q $'^\\*\\*Held\\*\\*: new\r$' "$TMPDIR/crlf.md" && { echo "  PASS: CRLF overwrite keeps the \\r"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: CRLF overwrite dropped the \\r"; FAIL=$((FAIL + 1)); }

echo "Test: a dry run with only a malformed dependency token says --fix leaves it (guards: it said 'run with --fix alone to apply', which changes nothing)"
setup
good_task 5 "Bad dep" "abc" > "$TMPDIR/docs/tasks/backlog/5-bad.md"
out=$(cd "$TMPDIR" && bash "$V" --fix --dry-run 2>&1) || true
assert_not_contains "no promise --fix applies anything" "$out" "run with --fix alone"
assert_contains "names the hand edit" "$out" "need a hand edit"

echo "Test: 012-x.md and 12-y.md are one duplicate ID 12, in two folders or one, and --fix repairs it (guards: the index compared prefixes as text, so the twin read unique)"
for where in "backlog next" "backlog backlog"; do
    setup
    set -- $where
    mkdir -p "$TMPDIR/docs/plans"; printf 'TASK_ID=40\n' > "$TMPDIR/docs/sprintbias.state"
    good_task 12 "Padded" > "$TMPDIR/docs/tasks/$1/012-x.md"
    sed 's/^\*\*Created\*\*: .*/**Created**: 2026-02-01/' <(good_task 12 "Plain") > "$TMPDIR/docs/tasks/$2/12-y.md"
    rc=0; out=$(cd "$TMPDIR" && bash "$V" 2>&1) || rc=$?
    assert_exit_code "$1+$2: validate exits 1" "1" "$rc"
    assert_contains "$1+$2: one duplicate ID 12" "$out" "Duplicate task IDs detected: 12"
    assert_not_contains "$1+$2: the padded title reads as its own ID" "$out" "does not match filename ID"
    if [ "$1" = "$2" ]; then keep="$1/012-x.md" from="$2/12-y.md" to="$2/41-y.md" title="Plain"
    else keep="$2/12-y.md" from="$1/012-x.md" to="$1/41-x.md" title="Padded"; fi
    rc=0; out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || rc=$?
    # The keeper rules stand: the later folder, then the older **Created**.
    assert_contains "$1+$2: one copy keeps 12" "$out" "#12 keeps: docs/tasks/$keep"
    # guards: dest kept the padded prefix behind the new id (41-012-x.md)
    assert_contains "$1+$2: the other gets a fresh ID, its whole prefix replaced" "$out" "#12 → #41: docs/tasks/$from → docs/tasks/$to"
    [ -f "$TMPDIR/docs/tasks/$keep" ] && [ -f "$TMPDIR/docs/tasks/$to" ] && [ "$(head -n1 "$TMPDIR/docs/tasks/$to")" = "# Task 41: $title" ] \
        && { echo "  PASS: $1+$2: files and title follow the repair"; PASS=$((PASS + 1)); } \
        || { echo "  FAIL: $1+$2: files after the repair: $(cd "$TMPDIR" && ls docs/tasks/*/)"; FAIL=$((FAIL + 1)); }
    rc=0; out=$(cd "$TMPDIR" && bash "$V" 2>&1) || rc=$?
    assert_exit_code "$1+$2: clean after the repair" "0" "$rc"
done

echo "Test: sprintbias_task_path reads 12 and 012 as one id, indexed or not (guards: the lookup globbed ID-*.md as typed)"
setup
good_task 12 "Padded" > "$TMPDIR/docs/tasks/next/012-x.md"
good_task 7 "Plain" > "$TMPDIR/docs/tasks/done/7-p.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && for i in 12 012 0012 7 07; do printf '%s ' "$(sprintbias_task_path "$i")"; done \
    && sprintbias_task_index_build && for i in 12 012 0012 7 07; do printf '%s ' "$(sprintbias_task_path "$i")"; done)
assert_contains "scan and index both find 012-x.md and 7-p.md by every spelling" "$out" \
    "$(for k in 1 2; do printf 'docs/tasks/next/012-x.md %.0s' 1 2 3; printf 'docs/tasks/done/7-p.md %.0s' 1 2; done)"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && { sprintbias_task_path 112 || echo none; } && { sprintbias_task_path 2 || echo none; })
assert_exit_code "a longer id (112) or a suffix (2) never matches 012-x.md" "0" "$([ "$out" = "none
none" ] && echo 0 || echo 1)"

echo "Test: 012-x.md and 12-y.md on disk: the lookup returns no path and names both files and validate --fix (guards: it quietly picked one)"
good_task 12 "Plain" > "$TMPDIR/docs/tasks/done/12-y.md"
for mode in scan index; do
    rc=0; err=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && { [ "$mode" = scan ] || sprintbias_task_index_build; } \
        && { p=$(sprintbias_task_path 12) && printf 'PATH:%s' "$p"; } 2>&1) || rc=$?
    assert_exit_code "$mode: no path" "1" "$rc"
    assert_exit_code "$mode: one line" "1" "$(printf '%s\n' "$err" | grep -c .)"
    assert_contains "$mode: names both files and the repair" "$err" \
        "Task id 12 is on more than one file (docs/tasks/next/012-x.md, docs/tasks/done/12-y.md): run ./sprint.sh validate --fix"
done

echo "Test: the id-list core reads every accepted form (guards: two parsers drifted on zeros and reversed ranges)"
LIB="$SPRINTBIAS_SRC/lib.sh"
iter() { (source "$LIB" && sprintbias_iter_id_list "$1" | paste -sd'|' -); }
assert_exit_code "none, n/a, -, empty print nothing" "||||" "$(iter none)|$(iter 'N/A')|$(iter -)|$(iter '')|$(iter 'None — x')"
assert_exit_code "commas, spaces, #, CR, a range" "id 5|id 6|id 7|id 8|id 9" "$(iter $'#5, 6 7-9\r')"
assert_exit_code "#012 and 012 read as 12" "id 12|id 12" "$(iter '#012, 012')"
assert_exit_code "a zero-padded range reads stripped" "id 8|id 9|id 10" "$(iter '08-010')"
assert_exit_code "a reversed range and a word are bad tokens" "id 3|bad 9-5|bad abc" "$(iter '9-5, 3, abc')"
assert_exit_code "a glob token stays a bad token" "bad *" "$(cd "$TMPDIR" && iter '*')"
# Polish (plan 58): a typo'd range end past 18 digits wrapped the loop count and
# spun validate forever, with a `[` error on stderr; it is one bad token.
assert_exit_code "a range end past 18 digits is a bad token, no stderr" "id 4|bad 5-99999999999999999999" \
    "$(iter '5-99999999999999999999, 4' 2>&1)"
# Polish (plan 58): a range built its list by string appends, quadratic in bash
# 3.2 (1-20000 took 14s); it reads every id once, in order.
assert_exit_code "a wide range keeps every id in order" "20000|1|20000" \
    "$(source "$LIB" && sprintbias_id_list '1-20000' && set -- $_sb_list_ids && echo "$#|$1|${20000}")"
# Polish (plan 58): a caller's IFS (IFS=, in a read loop) must not change the split.
assert_exit_code "a caller's IFS leaves the split alone" " 7 12 |9-5" \
    "$(source "$LIB" && IFS=, && sprintbias_id_list '9-5 7, 012' && IFS=' ' && printf '%s|%s' "$_sb_list_ids" "${_sb_list_bad[*]}")"
(source "$LIB" && sprintbias_id_list '1, 3-4, x' && printf '%s|%s' "$_sb_list_ids" "${_sb_list_bad[*]}") > "$TMPDIR/core.out"
assert_exit_code "the core sets its variables" " 1 3 4 |x" "$(cat "$TMPDIR/core.out")"

echo "Test: the id-list core and check_id_list_field run no subprocess (guards: a \$( capture, pipe or tr per field per file)"
body=$(awk '/^sprintbias_id_list\(\) \{/,/^\}/' "$LIB"; awk '/^check_id_list_field\(\) \{/,/^\}/' "$SCRIPT_UNDER_TEST")
assert_exit_code "both bodies found" "2" "$(printf '%s\n' "$body" | grep -c '() {$')"
hits=$(printf '%s\n' "$body" | grep -nE '\$\(|(^|[^|])\|([^|]|$)|(^|[^A-Za-z0-9_])tr([^A-Za-z0-9_]|$)' || true)
assert_exit_code "no \$(, pipe or tr${hits:+: $hits}" "" "$hits"

echo "Test: a done/ task gets the duplicate-ID check only (guards: validate re-checking every finished task's fields)"
setup
broken_task() {
    cat <<EOF
# Task 99: Wrong title

**Depends on**: abc
**Tests**: docs/tests/missing-check.sh
EOF
}
broken_task > "$TMPDIR/docs/tasks/done/30-finished.md"
rc=0; out=$(cd "$TMPDIR" && bash "$V" 2>&1) || rc=$?
assert_exit_code "a broken done/ task leaves validate clean" "0" "$rc"
assert_not_contains "done/: no title line" "$out" "Title ID"
assert_not_contains "done/: no Depends on line" "$out" "Malformed **Depends on**"
assert_not_contains "done/: no Tests line" "$out" "#30  Tests"
assert_contains "done/: still counted in Total files" "$out" "Total files:    1"
mv "$TMPDIR/docs/tasks/done/30-finished.md" "$TMPDIR/docs/tasks/review/30-finished.md"
rc=0; out=$(cd "$TMPDIR" && bash "$V" 2>&1) || rc=$?
assert_exit_code "the same file in review/ fails validate" "1" "$rc"
assert_contains "review/: title line" "$out" "Title ID (99) does not match filename ID (30)"
assert_contains "review/: Depends on line" "$out" "Malformed **Depends on** token (not a task ID or none): abc"
assert_contains "review/: Tests line" "$out" "#30  Tests: docs/tests/missing-check.sh → file not found"

echo "Test: a done/ task and an open task sharing an ID are reported and repaired (guards: the done/ skip dropping the uniqueness check)"
setup
printf 'TASK_ID=40\n' > "$TMPDIR/docs/sprintbias.state"
broken_task > "$TMPDIR/docs/tasks/done/30-finished.md"
good_task 30 "Open copy" > "$TMPDIR/docs/tasks/backlog/30-open-copy.md"
rc=0; out=$(cd "$TMPDIR" && bash "$V" 2>&1) || rc=$?
assert_exit_code "the duplicate fails validate" "1" "$rc"
assert_contains "the done/ copy names the open one" "$out" "Duplicate task ID 30 (also at: $TMPDIR/docs/tasks/backlog/30-open-copy.md)"
assert_contains "the open copy names the done/ one" "$out" "Duplicate task ID 30 (also at: $TMPDIR/docs/tasks/done/30-finished.md)"
rc=0; out=$(cd "$TMPDIR" && bash "$V" --fix 2>&1) || rc=$?
assert_exit_code "--fix repairs it" "0" "$rc"
[ -f "$TMPDIR/docs/tasks/done/30-finished.md" ] && [ -f "$TMPDIR/docs/tasks/backlog/41-open-copy.md" ] \
    && { echo "  PASS: the done/ task keeps 30; the open copy moves to 41"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: wrong files after --fix"; FAIL=$((FAIL + 1)); }

echo "Test: 160 done/ tasks cost validate under 60% of the same tasks in review/ (guards: per-file checks creeping back onto done/)"
setup
mkdir -p "$TMPDIR/docs/tests"; : > "$TMPDIR/docs/tests/check.sh"
for i in $(seq 1 200); do
    d=backlog; [ "$i" -le 160 ] && d=done
    { good_task "$i" "Load $i" "$((i + 300)), $((i + 400))"; printf '**Tests**: docs/tests/check.sh\n'; } > "$TMPDIR/docs/tasks/$d/$i-load.md"
done
vtime() { local TIMEFORMAT=%R; { time (cd "$TMPDIR" && bash "$V" >/dev/null 2>&1); } 2>&1; }
t_done=$(vtime)
mv "$TMPDIR"/docs/tasks/done/*.md "$TMPDIR/docs/tasks/review/"
t_review=$(vtime)
if awk -v a="$t_done" -v b="$t_review" 'BEGIN { exit !(a < 0.6 * b) }'; then
    echo "  PASS: done/ ${t_done}s vs review/ ${t_review}s"; PASS=$((PASS + 1))
else
    echo "  FAIL: done/ ${t_done}s is not under 60% of review/ ${t_review}s"; FAIL=$((FAIL + 1))
fi

# Test (#889): each Done when line and **Tests** entry cites a targeted test; the
# whole-codebase suite (TEST_SUITE, else the map's **Test:**) runs on its own.
echo "Test 889: whole-suite citations warn, report only"
# fail: task writers copied the template hint and cited the whole suite on every line.
TPL="$(cat "$(dirname "$0")/../tasks/.TEMPLATE-task.md")"
assert_contains "template hint: each line names its targeted test" "$TPL" "the targeted test that proves it: the test file, class or case, with its"
assert_contains "template hint: the narrow form carries filter arguments" "$TPL" "docs/tests/ios_test.sh --only RetryAfterTests"
assert_contains "template hint: the suite runs on its own" "$TPL" "suite runs on its own, outside the task"
setup
mkdir -p "$TMPDIR/docs/tests"
printf '#!/usr/bin/env bash\n' > "$TMPDIR/docs/tests/suite.sh"; printf '#!/usr/bin/env bash\n' > "$TMPDIR/docs/tests/ok.sh"
printf 'TEST_SUITE=bash docs/tests/suite.sh\n' > "$TMPDIR/docs/sprintbias.conf"
st() {  # st ID TESTS DONE_WHEN [OWNER]
    printf '# Task %s: t\n\n**Depends on**: none\n%s**Tests**: %s\n\n## Done when (automated)\n\n- [ ] %s\n- [ ] The full suite stays green. `bash docs/tests/suite.sh`\n' \
        "$1" "${4:+**Owner**: $4\n}" "$2" "$3" > "$TMPDIR/docs/tasks/backlog/$1-t.md"
}
st 40 "docs/tests/suite.sh, docs/tests/ok.sh" 'It works. `bash docs/tests/ok.sh`'
st 41 "docs/tests/ok.sh --only Retry" 'It works. `bash docs/tests/ok.sh --only Retry`'
sed -i.bak '/full suite stays green/d' "$TMPDIR/docs/tasks/backlog/41-t.md"; rm -f "$TMPDIR"/docs/tasks/backlog/*.bak
st 42 "docs/tests/ok.sh" 'Testers sign off.' human
st 43 "docs/tests/suite.sh" 'The suite meets its budget. `bash docs/tests/suite.sh`'
st 44 "docs/tests/suite.sh --emit, docs/tests/ok.sh" 'It works. `bash docs/tests/suite.sh --emit`'
sed -i.bak '/full suite stays green/d' "$TMPDIR/docs/tasks/backlog/44-t.md"; rm -f "$TMPDIR"/docs/tasks/backlog/*.bak
rc=0; output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || rc=$?
assert_exit_code "suite citations are report only" "0" "$rc"
assert_contains "suite beside a narrow check: Tests warned, with the fix" "$output" "#40  Tests: docs/tests/suite.sh is the whole suite → name the targeted tests that prove the task; the platform suite runs on its own"
assert_contains "suite beside a narrow check: the Done when line warned by number" "$output" "#40  Done when line 9 cites the whole suite \`bash docs/tests/suite.sh\` → cite the targeted test that proves the line; the platform suite runs on its own"
assert_not_contains "a narrow check: clean" "$output" "#41  "
assert_not_contains "a human test: clean" "$output" "#42  "
# fail (#958): a task whose only **Tests** entry was the whole suite passed clean, so its proof ran the suite.
assert_contains "a suite-only Tests line: warned, with the fix" "$output" "#43  names only the whole suite on its **Tests** line → name the targeted test that proves it"
assert_contains "…its Done when citation too" "$output" "#43  Done when line 8 cites the whole suite"
assert_not_contains "the suite with filter arguments: clean" "$output" "#44  "
assert_contains "the summary counts each citation" "$output" "Suite cites:    5 (report only)"
# sprintbias_suite_only, the one rule plan start, the gate and validate share (#958).
so() { (cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_suite_only "docs/tasks/backlog/$1-t.md"); }
assert_contains "suite_only: the suite by path" "$(so 43)" "names only the whole suite on its **Tests** line"
assert_not_contains "suite_only: no Test one form without a map" "$(so 43)" "Test one"
assert_exit_code "suite_only: the suite beside a targeted check prints nothing" "" "$(so 40)"
assert_exit_code "suite_only: a targeted check prints nothing" "" "$(so 41)"
assert_exit_code "suite_only: the suite with filter arguments prints nothing" "" "$(so 44)"
st 45 "docs/tests/suite.sh" 'Testers sign off.' human
assert_exit_code "suite_only: a human test prints nothing" "" "$(so 45)"
st 46 "bash docs/tests/suite.sh" 'It works.'
assert_contains "suite_only: the suite as a command" "$(so 46)" "names only the whole suite"
printf '# Map\n\n## Commands\n\n**Test one:** `bash docs/tests/test-<name>.sh` — one script\n' > "$TMPDIR/docs/project.md"
assert_contains "suite_only: the map's Test one form joins the finding" "$(so 43)" "(the map's **Test one:** form: bash docs/tests/test-<name>.sh)"
rm -f "$TMPDIR/docs/tasks/backlog/45-t.md" "$TMPDIR/docs/tasks/backlog/46-t.md"
# fail: a .py **Tests** path runs through pytest, so the suite matches by its command, not its path.
printf 'TEST_SUITE=python3 -m pytest -q tests/suite.py\n' > "$TMPDIR/docs/sprintbias.conf"
st 47 "tests/suite.py" 'It works.'
assert_contains "suite_only: the suite by sprintbias_test_cmd" "$(so 47)" "names only the whole suite"
# fail (breaker #958): validate's quick filter looked for the whole pytest command, so it skipped this task.
output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || true
assert_contains "validate: a .py suite-only Tests line warned" "$output" "#47  names only the whole suite"
rm -f "$TMPDIR/docs/tasks/backlog/47-t.md"
# fail (breaker #958): a suite configured with its own arguments never matched a Tests entry.
printf 'TEST_SUITE=bash docs/tests/suite.sh --all\n' > "$TMPDIR/docs/sprintbias.conf"
st 48 "docs/tests/suite.sh --all" 'It works.'
assert_contains "suite_only: a suite with its own arguments" "$(so 48)" "names only the whole suite"
assert_exit_code "suite_only: other arguments are a targeted run" "" "$(so 44)"
rm -f "$TMPDIR/docs/tasks/backlog/48-t.md"
printf 'TEST_SUITE=bash docs/tests/suite.sh\n' > "$TMPDIR/docs/sprintbias.conf"
rm -f "$TMPDIR/docs/project.md"
# Test (#965): a wrapper suite's parts. suite.sh runs api.sh through its own folder and ios.sh by path;
# it mentions skip.sh only in a comment, and continues its one run line with a trailing \.
# fail: a task naming only ios.sh (13 minutes, half the suite) passed as targeted.
# fail: a line ending in \ hid that line's parts and every part after it.
printf '#!/usr/bin/env bash\n# not skip.sh\nDIR="$(dirname "$0")"\nbash "$DIR/api.sh" \\\n  && bash docs/tests/ios.sh\n' > "$TMPDIR/docs/tests/suite.sh"
for s in api ios skip; do : > "$TMPDIR/docs/tests/$s.sh"; done
assert_exit_code "suite_parts: the scripts the suite runs, in order" \
    "$(printf 'docs/tests/api.sh\ndocs/tests/ios.sh')" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_suite_parts)"
st 50 "docs/tests/ios.sh" 'It works. `bash docs/tests/ios.sh`'
sed -i.bak '/full suite stays green/d' "$TMPDIR/docs/tasks/backlog/50-t.md"; rm -f "$TMPDIR"/docs/tasks/backlog/*.bak
st 51 "docs/tests/api.sh, ./docs/tests/ios.sh" 'It works.'
st 52 "docs/tests/ios.sh --only Login" 'It works.'
st 53 "docs/tests/ios.sh, docs/tests/ok.sh" 'It works.'
st 54 "docs/tests/skip.sh" 'It works.'
assert_contains "suite_only: a suite part alone" "$(so 50)" "names only the whole suite on its **Tests** line"
assert_contains "suite_only: every part, one with ./" "$(so 51)" "names only the whole suite"
assert_exit_code "suite_only: a part with a filter prints nothing" "" "$(so 52)"
assert_exit_code "suite_only: a part beside a targeted check prints nothing" "" "$(so 53)"
assert_exit_code "suite_only: a script named only in a comment prints nothing" "" "$(so 54)"
output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || true
assert_contains "validate: a part-only Tests line warned, though it never spells the suite" "$output" "#50  names only the whole suite"
assert_not_contains "validate: a part beside a targeted check is no whole-suite citation" "$output" "#53  Tests:"
# fail: a suite command with no readable script, or one naming no script, finds parts that are not there.
printf '#!/usr/bin/env bash\necho all\n' > "$TMPDIR/docs/tests/suite.sh"
assert_exit_code "suite_parts: a script that names no script lists nothing" "" "$(so 50)"
for cmd in 'npm test' 'bash docs/tests/missing.sh'; do
    printf 'TEST_SUITE=%s\n' "$cmd" > "$TMPDIR/docs/sprintbias.conf"
    assert_exit_code "suite_parts: $cmd lists nothing" "" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_suite_parts)"
    assert_exit_code "suite_only: with $cmd, a would-be part prints nothing" "" "$(so 50)"
done
printf '#!/usr/bin/env bash\n' > "$TMPDIR/docs/tests/suite.sh"
printf 'TEST_SUITE=bash docs/tests/suite.sh\n' > "$TMPDIR/docs/sprintbias.conf"
rm -f "$TMPDIR"/docs/tasks/backlog/5[0-4]-t.md "$TMPDIR"/docs/tests/{api,ios,skip}.sh
# fail: a project with no TEST_SUITE but a map **Test:** line got no warning.
rm -f "$TMPDIR/docs/sprintbias.conf"
printf '# Map\n\n## Commands\n\n**Test:** `bash docs/tests/suite.sh` — the full suite\n' > "$TMPDIR/docs/project.md"
output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || true
assert_contains "TEST_SUITE unset: the map's **Test:** command is the suite" "$output" "#40  Tests: docs/tests/suite.sh is the whole suite"
rm -f "$TMPDIR/docs/project.md"
output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || true
assert_not_contains "no suite named anywhere: no warning" "$output" "whole suite"
assert_exit_code "suite_only: no suite configured prints nothing" "" "$(so 43)"

# Test (#918): a **Tests** file not written yet is new work on open work; the plan's test
# task names the whole suite as its own last command.
echo "Test 918: a Tests file the task will write reads as new work; the test task may cite the suite"
setup
mkdir -p "$TMPDIR/docs/tests"
printf '#!/usr/bin/env bash\n' > "$TMPDIR/docs/tests/suite.sh"; printf '#!/usr/bin/env bash\n' > "$TMPDIR/docs/tests/ok.sh"
printf 'TEST_SUITE=bash docs/tests/suite.sh\n' > "$TMPDIR/docs/sprintbias.conf"
# fail: a worker's new test file, named on **Tests** before it was written, warned on every validate.
for d in backlog next doing; do
    good_task 5$(printf '%s' "$d" | wc -c | tr -d ' ') "New $d" > "$TMPDIR/docs/tasks/$d/5$(printf '%s' "$d" | wc -c | tr -d ' ')-new.md"
done
for f in "$TMPDIR"/docs/tasks/{backlog,next,doing}/*-new.md; do printf '**Tests**: docs/tests/test-new.sh\n' >> "$f"; done
good_task 60 "Landed" > "$TMPDIR/docs/tasks/review/60-landed.md"; printf '**Tests**: docs/tests/test-gone.sh\n' >> "$TMPDIR/docs/tasks/review/60-landed.md"
rc=0; output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || rc=$?
for n in 57 54 55; do
    assert_contains "#$n: an unwritten Tests file is new work" "$output" "#$n  Tests: docs/tests/test-new.sh → new: the task writes it"
done
assert_not_contains "…with no warning" "$output" "test-new.sh → file not found"
assert_contains "review/ keeps file not found" "$output" "#60  Tests: docs/tests/test-gone.sh → file not found"
assert_contains "…counted once: new work changes no count" "$output" "Tests issues:   1 (report only)"
rm -f "$TMPDIR/docs/tasks/review/60-landed.md"
rc=0; output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || rc=$?
assert_exit_code "new work leaves the exit code as it was" "0" "$rc"
# fail: the plan's test task, which runs the full suite last, warned as a whole-suite citation.
printf '# Task 70: Tests for plan 3: Three\n\n**Plan**: 3\n**From plan**: 3\n**Depends on**: none\n**Tests**: bash docs/tests/ok.sh, bash docs/tests/suite.sh\n\n## Done when (automated)\n\n- [ ] The full suite passes: `bash docs/tests/suite.sh`.\n' \
    > "$TMPDIR/docs/tasks/next/70-tests-for-plan-3-three.md"
cp "$TMPDIR/docs/tasks/next/70-tests-for-plan-3-three.md" "$TMPDIR/docs/tasks/next/71-x.md"
sed -i.bak '1s/.*/# Task 71: Tests for nothing/' "$TMPDIR/docs/tasks/next/71-x.md"; rm -f "$TMPDIR"/docs/tasks/next/*.bak
output=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/validate-tasks.sh 2>&1) || true
assert_not_contains "the plan's test task: no whole-suite line for its Tests" "$output" "#70  Tests"
assert_not_contains "…nor for its Done when" "$output" "#70  Done when"
assert_contains "…a task with another title still gets it" "$output" "#71  Tests: docs/tests/suite.sh is the whole suite"

echo "Test 934: task_title drops the Task N: prefix from a heading with invalid UTF-8"
# Breaker case (task 934): a bash =~ regex failed on the bad bytes and kept "Task 8:".
printf '# Task 8: bad \xff bytes\n' > "$TMPDIR/bad-utf8.md"
output="$(LC_ALL=en_US.UTF-8 bash -c 'source "$1" >/dev/null 2>&1; task_title "$2"' _ "$TMPDIR/docs/sprintbias/lib.sh" "$TMPDIR/bad-utf8.md" 2>&1)"
if [ "$output" = $'bad \xff bytes' ]; then echo "  PASS: the title is the text after Task 8:"; PASS=$((PASS + 1))
else echo "  FAIL: the title is the text after Task 8: (got: $output)"; FAIL=$((FAIL + 1)); fi

# --- Summary ---
echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
