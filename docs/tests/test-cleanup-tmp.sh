#!/usr/bin/env bash
# Test: cleanup-tmp.sh
# Tests scratch file cleanup: listing, --force, confirm prompt, stale detection,
# refused flags, odd file names, and failed deletes.
# Every call feeds its answer or </dev/null so an open stdin never hangs the
# suite at the [y/N] prompt.

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/cleanup-tmp.sh"
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"

# TMPDIR is reassigned per test and mktemp reads it, so anchor to the base.
BASE_TMP="${TMPDIR:-/tmp}"

setup() {
    # Each test gets a fresh tree; drop the previous one so none leak.
    if [ -n "${TMPDIR_T:-}" ]; then rm -rf "$TMPDIR_T"; fi
    TMPDIR=$(mktemp -d "$BASE_TMP/test-cleanup.XXXXXX")
    TMPDIR_T="$TMPDIR"
    trap 'rm -rf "$TMPDIR_T"' EXIT

    # cleanup-tmp.sh resolves PROJECT_ROOT from SCRIPT_DIR
    # If SCRIPT_DIR/docs/sprintbias/scripts exists, PROJECT_ROOT = SCRIPT_DIR
    mkdir -p "$TMPDIR/docs/sprintbias/scripts"
    mkdir -p "$TMPDIR/docs/tmp"

    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh"
    # The script sources lib.sh (and lib.sh loads a cli/ provider profile),
    # so the temp tree must carry both or the `source` line aborts under set -e.
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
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

assert_file_exists() {
    local desc="$1" path="$2"
    if [ -f "$path" ]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (file not found: $path)"
        FAIL=$((FAIL + 1))
    fi
}

assert_file_missing() {
    local desc="$1" path="$2"
    if [ ! -f "$path" ]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (file still exists: $path)"
        FAIL=$((FAIL + 1))
    fi
}

# --- Tests ---

echo "=== test-cleanup-tmp.sh ==="

# Test 1: Empty tmp dir — clean message, exit 0
echo "Test 1: Empty tmp dir is clean"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Clean message" "$output" "clean"

# Test 2: No tmp dir at all — handled gracefully
echo "Test 2: Missing tmp dir exits 0"
setup
rm -rf "$TMPDIR/docs/tmp"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Not found message" "$output" "not found"

# Test 3: Dry run with stale files does not delete
echo "Test 3: Dry run preserves stale files"
setup
# Create a file backdated 10 days
touch -t 202601010000 "$TMPDIR/docs/tmp/old-file.txt"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || true
assert_file_exists "Stale file preserved" "$TMPDIR/docs/tmp/old-file.txt"
assert_contains "Shows stale file" "$output" "old-file.txt"

# Test 4: --force deletes stale files without confirmation
echo "Test 4: --force deletes stale files"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || true
assert_file_missing "Stale file deleted" "$TMPDIR/docs/tmp/stale.txt"
assert_contains "Deleted message" "$output" "Deleted"

# Test 5: --force keeps recent files
echo "Test 5: --force keeps recent files"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
echo "recent content" > "$TMPDIR/docs/tmp/fresh.txt"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || true
assert_file_missing "Stale deleted" "$TMPDIR/docs/tmp/stale.txt"
assert_file_exists "Recent kept" "$TMPDIR/docs/tmp/fresh.txt"

# Test 6: log-*.json always classified as stale
echo "Test 6: log-*.json always stale"
setup
echo "{}" > "$TMPDIR/docs/tmp/log-session.json"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || true
assert_file_missing "Log file deleted" "$TMPDIR/docs/tmp/log-session.json"

# Test 7: .gitkeep is never deleted
echo "Test 7: .gitkeep preserved"
setup
touch "$TMPDIR/docs/tmp/.gitkeep"
touch -t 202601010000 "$TMPDIR/docs/tmp/old.txt"
bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null > /dev/null 2>&1 || true
assert_file_exists ".gitkeep preserved" "$TMPDIR/docs/tmp/.gitkeep"

# Test 8: answering y deletes only stale files; recent files are always kept
echo "Test 8: confirm y deletes stale only"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
echo "recent" > "$TMPDIR/docs/tmp/fresh.txt"
output=$(echo "y" | bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" 2>&1) || true
assert_file_missing "Stale deleted" "$TMPDIR/docs/tmp/stale.txt"
assert_file_exists "Recent kept" "$TMPDIR/docs/tmp/fresh.txt"

# Test 9: no answer (closed stdin) aborts cleanly and deletes nothing
echo "Test 9: closed stdin aborts cleanly"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Prints Aborted." "$output" "Aborted."
assert_file_exists "Stale kept without a y" "$TMPDIR/docs/tmp/stale.txt"
assert_contains "Points at --force" "$output" "--force"

# Test 10: an answer without a trailing newline still counts (printf y |)
echo "Test 10: y without a newline deletes stale"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
rc=0
output=$(printf 'y' | bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_file_missing "Stale deleted" "$TMPDIR/docs/tmp/stale.txt"

# Test 11: n, empty and Yes answers
echo "Test 11: n and empty abort; Yes confirms"
for answer in n "" no; do
    setup
    touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
    rc=0
    output=$(printf '%s\n' "$answer" | bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" 2>&1) || rc=$?
    assert_exit_code "'$answer' exits 0" "0" "$rc"
    assert_file_exists "'$answer' keeps stale" "$TMPDIR/docs/tmp/stale.txt"
done
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
output=$(printf 'Yes\n' | bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" 2>&1) || true
assert_file_missing "'Yes' deletes stale" "$TMPDIR/docs/tmp/stale.txt"

# Test 12: only recent files — no prompt, exit 0, nothing deleted
echo "Test 12: recent-only tree needs no answer"
setup
echo "recent" > "$TMPDIR/docs/tmp/fresh.txt"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_contains "Nothing stale message" "$output" "Nothing stale"
assert_file_exists "Recent kept" "$TMPDIR/docs/tmp/fresh.txt"

# Test 13: nested and spaced names; empty dirs pruned, docs/tmp kept; second run is clean
echo "Test 13: nested files, spaces, run twice"
setup
mkdir -p "$TMPDIR/docs/tmp/run 1/sub"
echo "{}" > "$TMPDIR/docs/tmp/run 1/sub/log-a.json"
touch -t 202601010000 "$TMPDIR/docs/tmp/old file.txt"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || rc=$?
assert_exit_code "First run exits 0" "0" "$rc"
assert_file_missing "Nested log deleted" "$TMPDIR/docs/tmp/run 1/sub/log-a.json"
assert_file_missing "Spaced name deleted" "$TMPDIR/docs/tmp/old file.txt"
if [ ! -d "$TMPDIR/docs/tmp/run 1" ] && [ -d "$TMPDIR/docs/tmp" ]; then
    echo "  PASS: Empty dirs pruned, docs/tmp kept"; PASS=$((PASS + 1))
else
    echo "  FAIL: Empty dirs pruned, docs/tmp kept"; FAIL=$((FAIL + 1))
fi
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || rc=$?
assert_exit_code "Second run exits 0" "0" "$rc"
assert_contains "Second run is clean" "$output" "clean"

# Test 14: retired or mistyped flags stop before touching a file, even with a y
echo "Test 14: unknown flags refused, nothing deleted"
for flag in --all --delete --dry-run -f; do
    setup
    touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
    echo "recent" > "$TMPDIR/docs/tmp/fresh.txt"
    rc=0
    output=$(echo "y" | bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" "$flag" 2>&1) || rc=$?
    assert_exit_code "$flag exits 1" "1" "$rc"
    assert_contains "$flag names the one flag" "$output" "only --force"
    assert_file_exists "$flag keeps stale" "$TMPDIR/docs/tmp/stale.txt"
    assert_file_exists "$flag keeps recent" "$TMPDIR/docs/tmp/fresh.txt"
done

# Test 15: hostile names (newline, glob, leading dash) are listed and deleted exactly
echo "Test 15: odd file names"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/two"$'\n'"lines.txt" \
    "$TMPDIR/docs/tmp/[a]*.txt" "$TMPDIR/docs/tmp/-n.txt"
echo "recent" > "$TMPDIR/docs/tmp/a.txt"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || rc=$?
assert_exit_code "Exits 0" "0" "$rc"
assert_file_missing "Newline name deleted" "$TMPDIR/docs/tmp/two"$'\n'"lines.txt"
assert_file_missing "Glob name deleted" "$TMPDIR/docs/tmp/[a]*.txt"
assert_file_missing "Dash name deleted" "$TMPDIR/docs/tmp/-n.txt"
assert_file_exists "Glob did not match a recent file" "$TMPDIR/docs/tmp/a.txt"
assert_contains "Counts 3 files" "$output" "Cleared 3 files"

# Test 16: one stale file reads as singular
echo "Test 16: singular wording"
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/stale.txt"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || true
assert_contains "Says 1 file" "$output" "Cleared 1 file "

# Test 17: a file that cannot be deleted is reported and the run exits 1
echo "Test 17: undeletable file exits 1"
if [ "$(id -u)" -eq 0 ]; then
    echo "  SKIP: running as root, permissions do not stop rm"
else
    setup
    mkdir -p "$TMPDIR/docs/tmp/locked"
    touch -t 202601010000 "$TMPDIR/docs/tmp/locked/stale.txt" "$TMPDIR/docs/tmp/free.txt"
    chmod 555 "$TMPDIR/docs/tmp/locked"
    rc=0
    output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" --force </dev/null 2>&1) || rc=$?
    chmod 755 "$TMPDIR/docs/tmp/locked"
    assert_exit_code "Exits 1" "1" "$rc"
    assert_contains "Names the file" "$output" "Could not delete"
    assert_file_missing "Other stale file still deleted" "$TMPDIR/docs/tmp/free.txt"
fi

# Test 18: the cleanup demo teaches only what the script does. Every flag it
# shows is accepted, and its y/N line matches the real prompt word for word.
echo "Test 18: demo matches the script"
DEMO="$SPRINTBIAS_SRC/learning/cleanup.py"
flags=$(grep -oE '\./sprint\.sh cleanup( --?[a-z-]+)+' "$DEMO" | grep -oE ' --?[a-z-]+' | sort -u)
for flag in $flags; do
    setup
    rc=0
    bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" "$flag" </dev/null >/dev/null 2>&1 || rc=$?
    assert_exit_code "demo flag $flag is accepted" "0" "$rc"
done
setup
touch -t 202601010000 "$TMPDIR/docs/tmp/a.txt" "$TMPDIR/docs/tmp/b.txt"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/cleanup-tmp.sh" </dev/null 2>&1) || true
prompt=$(grep -oE 'Delete [0-9]+ stale files\? \[y/N\]' <<<"$output" | sed 's/[0-9][0-9]*/N/')
demo_prompt=$(python3 -I "$DEMO" --fast --no-color </dev/null | grep -oE 'Delete [0-9]+ stale files\? \[y/N\]' | head -1 | sed 's/[0-9][0-9]*/N/')
if [ -n "$prompt" ] && [ "$prompt" = "$demo_prompt" ]; then
    echo "  PASS: demo prompt matches ($prompt)"; PASS=$((PASS + 1))
else
    echo "  FAIL: demo prompt '$demo_prompt' vs script '$prompt'"; FAIL=$((FAIL + 1))
fi

# --- Summary ---
echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
