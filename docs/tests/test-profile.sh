#!/usr/bin/env bash
# Test: profile.sh
# Non-AI paths: show, --help, unknown arg. (Interactive create/update needs a TTY + provider.)

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$SB_SRC/docs/sprintbias/scripts/profile.sh"
SPRINTBIAS_SRC="$SB_SRC/docs/sprintbias"
# The map method (scan, format, rules) lives in lib.sh, shared with crew setup.
MAP_SRC="$SPRINTBIAS_SRC/lib.sh"

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    # profile.sh: SCRIPT_DIR/../../.. is PROJECT_ROOT
    mkdir -p "$TMPDIR/docs/sprintbias/scripts"
    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/profile.sh"
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp "$SPRINTBIAS_SRC/scripts/result_pick.py" "$SPRINTBIAS_SRC/scripts/baseline-lib.sh" "$TMPDIR/docs/sprintbias/scripts/"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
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
        echo "  FAIL: $desc (expected not to contain '$needle')"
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

echo "=== test-profile.sh ==="

# Test 1: show with no profile — exits 0, helpful message
echo "Test 1: show with no profile"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" show 2>&1) || rc=$?
assert_exit_code "show no-profile exits 0" "0" "$rc"
assert_contains "Says no profile yet" "$output" "No project profile yet"
assert_contains "Hints at create command" "$output" "./sprint.sh profile"
assert_contains "Map lives at docs/project.md, outside the framework" "$output" "to create one at docs/project.md"

# Test 2: show with profile — prints file contents
echo "Test 2: show with profile"
setup
cat > "$TMPDIR/docs/project.md" << 'EOF'
# Project Profile
**Language:** Bash
**Framework:** SprintBias
**Tests:** docs/tests
**Style:** shellcheck
**Error handling:** set -euo pipefail
**Structure:** docs/ + src/
**Patterns:** dual tree
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" show 2>&1) || rc=$?
assert_exit_code "show with profile exits 0" "0" "$rc"
assert_contains "Prints Language" "$output" "**Language:** Bash"
assert_contains "Prints Patterns" "$output" "**Patterns:** dual tree"
_ck=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '%s' "$SPRINTBIAS_PROJECT_MAP")
assert_contains "Readers resolve the map at docs/project.md" "$_ck" "docs/project.md"
_old_hits=$(grep -rln "sprintbias/project\.md" "$SPRINTBIAS_SRC" "$SPRINTBIAS_SRC/../../sprint.sh" "$SPRINTBIAS_SRC/../../DOCUMENTATION.md" "$SPRINTBIAS_SRC/../../GETSTARTED.md" 2>/dev/null || true)
if [ -z "$_old_hits" ]; then echo "  PASS: No framework file names the old map path"; PASS=$((PASS + 1))
else echo "  FAIL: old map path still named in: $_old_hits"; FAIL=$((FAIL + 1)); fi

# Test 3: --help exits 0
echo "Test 3: --help"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" --help 2>&1) || rc=$?
assert_exit_code "help exits 0" "0" "$rc"
assert_contains "Usage mentions show" "$output" "profile show"

# Test 4: unknown arg exits 1
echo "Test 4: unknown arg"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" foobar 2>&1) || rc=$?
assert_exit_code "unknown exits 1" "1" "$rc"
assert_contains "Reports unknown" "$output" "Unknown argument"

# Test 5: one orientation line — no script hand-writes its own preamble
echo "Test 5: every prompt orients through sprintbias_orient"
_hand=$(grep -ln 'is auto-loaded\|sprintbias_profile_line\|Also read docs/project.md' \
    "$SPRINTBIAS_SRC"/scripts/*.sh 2>/dev/null || true)
if [ -z "$_hand" ]; then
    echo "  PASS: no hand-written orientation preambles"
    PASS=$((PASS + 1))
else
    echo "  FAIL: hand-written preamble in: $_hand"
    FAIL=$((FAIL + 1))
fi
for _s in create-idea create-feature work gate-lib chat chat-plan; do
    if grep -q 'sprintbias_orient' "$SPRINTBIAS_SRC/scripts/$_s.sh"; then
        echo "  PASS: $_s uses sprintbias_orient"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $_s does not use sprintbias_orient"
        FAIL=$((FAIL + 1))
    fi
done

# Test 6: update-mode prompt re-scans (source check)
echo "Test 6: update mode re-scans and surfaces drift"
if grep -q 'surface drift proactively' "$SCRIPT_UNDER_TEST" \
    && grep -q 'sprintbias_run_interactive' "$SCRIPT_UNDER_TEST"; then
    echo "  PASS: update re-scan + interactive path present"
    PASS=$((PASS + 1))
else
    echo "  FAIL: profile.sh missing re-scan or interactive path"
    FAIL=$((FAIL + 1))
fi

# Test 6b: the map's **Test:** line points at TEST_SUITE, which config defines
echo "Test 6b: map Test line ties to TEST_SUITE"
_test_line=$(grep -F '**Test:**' "$MAP_SRC" || true)
assert_contains "Test line names TEST_SUITE" "$_test_line" "TEST_SUITE"
assert_contains "Test line names the config file" "$_test_line" 'docs/sprintbias.conf'
assert_contains "Scan looks at TEST_SUITE" "$(grep -F 'TEST_SUITE' "$MAP_SRC" | grep -v '\*\*Test:\*\*' || true)" "TEST_SUITE"
assert_contains "config defines TEST_SUITE" "$(grep -E '^TEST_SUITE=' "$SPRINTBIAS_SRC/default.conf" || true)" "TEST_SUITE="
# Task 890: the map records how to run one test, and the gap when nothing can.
_fmt=$(bash -c 'source "$1" >/dev/null 2>&1; sprintbias_map_scan; sprintbias_map_format "**Checked:** x"' _ "$MAP_SRC" 2>&1)
assert_contains "Format carries a Test one: line under Commands" "$(sed -n '/^## Commands/,/^## Sources/p' <<<"$_fmt")" '**Test one:** `...` — one test file, class or case (e.g. `pytest api/tests/test_x.py::test_y`)'
assert_contains "Scan asks how to run one test" "$_fmt" "Find how to run one test file, class or case"
assert_contains "Rule: no filter writes Test one: none" "$_fmt" 'write `**Test one:** none`'
assert_contains "Rule: the gap goes under Known edges naming the script" "$_fmt" "add one ## Known edges line naming the script and the gap"

# Breaker: the template lines are inside a double-quoted prompt, so every
# backtick on them must be escaped or bash runs it as a command.
_raw=$(grep -nE '^\*\*Test:\*\*|TEST_SUITE in$|docs/sprintbias.conf \(run once' "$MAP_SRC" || true)
if [ -n "$_raw" ] && ! sed 's/\\`//g' <<<"$_raw" | grep -q '`'; then
    echo "  PASS: Breaker: TEST_SUITE template lines escape every backtick"
    PASS=$((PASS + 1))
else
    echo "  FAIL: Breaker: unescaped backtick on a TEST_SUITE template line ($_raw)"
    FAIL=$((FAIL + 1))
fi
# Breaker: the rendered prompt (the string bash builds) reads the plain form.
_rendered=$(bash -c 'eval "printf %s \"$(sed -n "/^\*\*Test:\*\*/p" "$1")\""' _ "$MAP_SRC" 2>&1)
assert_contains "Breaker: rendered Test line reads plain backticks" "$_rendered" '**Test:** `...` — the full suite; set the same command as TEST_SUITE in `docs/sprintbias.conf`'
# Breaker: the config the hint names really reads TEST_SUITE (set, then read back).
_cfgdir=$(mktemp -d); mkdir -p "$_cfgdir/docs/sprintbias"
sed 's/^TEST_SUITE=.*/TEST_SUITE=make test/' "$SPRINTBIAS_SRC/default.conf" > "$_cfgdir/docs/sprintbias.conf"
cp "$SPRINTBIAS_SRC/lib.sh" "$_cfgdir/docs/sprintbias/lib.sh"
_val=$(cd "$_cfgdir" && bash -c "source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_cfg TEST_SUITE" 2>/dev/null || true)
rm -rf "$_cfgdir"
assert_contains "Breaker: TEST_SUITE set as the hint says reads back" "$_val" "make test"

# Test 7: profile check (no AI)
echo "Test 7: profile check"
setup
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "check with no map exits 1" "1" "$rc"
assert_contains "Says no map yet" "$output" "No project map yet"

mkdir -p "$TMPDIR/src"
touch "$TMPDIR/GLOSSARY.md"
cat > "$TMPDIR/docs/project.md" << 'EOF'
# Project Profile
**Language:** Bash

## Code
**Structure:** `src/` app code

## Commands
**Test:** `make`

## Sources of truth
**Glossary:** `GLOSSARY.md` — terms
**API:** `openapi.yaml` — the contract

**Checked:** 2026-09-29
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "check with a missing path exits 1" "1" "$rc"
assert_contains "Names the missing path" "$output" "openapi.yaml"
if grep -q 'make' <<<"$output"; then
    echo "  FAIL: a ## Commands entry was treated as a path"
    FAIL=$((FAIL + 1))
else
    echo "  PASS: ## Commands entries are not path-checked"
    PASS=$((PASS + 1))
fi

# Breaker: a map written from the template's **Test:** line (a config path after
# the command) still checks clean; the Commands path is never path-checked,
# even when docs/sprintbias.conf is absent.
_map_ok=$(sed 's|^\*\*Test:\*\* `make`$|**Test:** `make test` — the full suite; set the same command as TEST_SUITE in `docs/sprintbias.conf`|' "$TMPDIR/docs/project.md")
assert_contains "Breaker: fixture carries the template Test line" "$_map_ok" 'TEST_SUITE in `docs/sprintbias.conf`'
printf '%s\n' "$_map_ok" > "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
if grep -q 'sprintbias.conf' <<<"$output"; then
    echo "  FAIL: Breaker: the Test line's config path was path-checked ($output)"
    FAIL=$((FAIL + 1))
else
    echo "  PASS: Breaker: the Test line's config path is not path-checked"
    PASS=$((PASS + 1))
fi
touch "$TMPDIR/openapi.yaml"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "check with every path present exits 0" "0" "$rc"
assert_contains "Reports current" "$output" "Project map is current"
# Task 890: a map with a **Test one:** line (a :: filter, a path that does not
# exist) checks clean like one without it, so existing maps stay valid.
_map_one=$(sed 's|^\*\*Test:\*\* .*|&\
**Test one:** `pytest api/tests/test_x.py::test_y` — one test|' "$TMPDIR/docs/project.md")
assert_contains "Breaker: fixture carries a Test one: line" "$_map_one" '**Test one:** `pytest api/tests/test_x.py::test_y`'
cp "$TMPDIR/docs/project.md" "$TMPDIR/project.md.noone"
printf '%s\n' "$_map_one" > "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "check with a Test one: :: filter exits 0" "0" "$rc"
assert_not_contains "Test one: command is not path-checked" "$output" "test_x.py"
cp "$TMPDIR/project.md.noone" "$TMPDIR/docs/project.md"

sed -i.bak '/Checked/d' "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "check without a stamp exits 1" "1" "$rc"
assert_contains "Asks for a stamp" "$output" "no **Checked:** stamp"

# Test 8: grounding conflicts are parsed from ## Grounding only
echo "Test 8: grounding conflicts"
cat > "$TMPDIR/task.md" << 'EOF'
# Task 1: Example

## Grounding

**Sources:** `GLOSSARY.md` (terms)
**Terms:**
- **Plan** — a named list of tasks.
**Conflicts:**
- Task says "epic"; glossary says "plan" → using "plan"

## Questions
- not a conflict
EOF
output=$(bash -c "source '$TMPDIR/docs/sprintbias/lib.sh'; source '$SPRINTBIAS_SRC/scripts/gate-lib.sh'; sprintbias_grounding_conflicts '$TMPDIR/task.md'")
assert_contains "Reads the conflict line" "$output" 'glossary says "plan"'
if grep -q 'not a conflict\|a named list' <<<"$output"; then
    echo "  FAIL: picked up lines outside **Conflicts:**"
    FAIL=$((FAIL + 1))
else
    echo "  PASS: only **Conflicts:** bullets"
    PASS=$((PASS + 1))
fi
sed -i.bak 's/^- Task says.*/- None found./' "$TMPDIR/task.md"
output=$(bash -c "source '$TMPDIR/docs/sprintbias/lib.sh'; source '$SPRINTBIAS_SRC/scripts/gate-lib.sh'; sprintbias_grounding_conflicts '$TMPDIR/task.md'")
if [ -z "$output" ]; then
    echo "  PASS: 'None found.' yields nothing"
    PASS=$((PASS + 1))
else
    echo "  FAIL: 'None found.' reported as a conflict"
    FAIL=$((FAIL + 1))
fi
# Breaker (#544): a fenced example of the format is not a recorded conflict.
printf '# T\n\n## Notes\n\n```\n## Grounding\n**Conflicts:**\n- example → example\n```\n' > "$TMPDIR/task.md"
output=$(bash -c "source '$TMPDIR/docs/sprintbias/lib.sh'; source '$SPRINTBIAS_SRC/scripts/gate-lib.sh'; sprintbias_grounding_conflicts '$TMPDIR/task.md'")
assert_contains "Fenced example yields no conflict" "[$output]" "[]"

# Test 9: doc follow-ups become one backlog task, each line filed once
echo "Test 9: doc follow-ups"
setup
cp "$SPRINTBIAS_SRC/scripts/create-task.sh" "$TMPDIR/docs/sprintbias/scripts/"
mkdir -p "$TMPDIR/docs/tasks/"{backlog,next,doing,review,done,blocked}
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
printf 'TASK_ID=10\n' > "$TMPDIR/docs/sprintbias.state"
touch "$TMPDIR/GLOSSARY.md"
cat > "$TMPDIR/docs/tasks/review/7-add-plans.md" << 'EOF'
# Task 7: Add plans

## Completed

### Files changed
src/plan.sh

### Doc follow-ups
- `GLOSSARY.md` — add "plan"
EOF
_collect() { ( cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_file_doc_followups' 2>&1 ); }
output=$(_collect)
assert_contains "Files the follow-up" "$output" "Filed 1 doc follow-up(s)"
_tracker=$(ls "$TMPDIR"/docs/tasks/backlog/*.md 2>/dev/null | head -1)
assert_contains "Tracker carries the item and its source" "$(cat "$_tracker")" '`GLOSSARY.md` — add "plan" (from #7)'
output=$(_collect)
if [ -z "$output" ] && [ "$(grep -c 'from #7' "$_tracker")" = "1" ]; then
    echo "  PASS: re-run files nothing new"
    PASS=$((PASS + 1))
else
    echo "  FAIL: re-run duplicated follow-ups ($output)"
    FAIL=$((FAIL + 1))
fi
# A resolved item stays filed: checked, with a note before the original text.
sed -i.bak 's/^- \[ \] `GLOSSARY.md`/- [x] Already true: GLOSSARY.md has it. `GLOSSARY.md`/' "$_tracker" && rm -f "$_tracker.bak"
output=$(_collect)
if [ -z "$output" ] && [ "$(grep -c 'from #7' "$_tracker")" = "1" ]; then
    echo "  PASS: a checked item is not filed again"
    PASS=$((PASS + 1))
else
    echo "  FAIL: checked item re-filed ($output)"
    FAIL=$((FAIL + 1))
fi
# A struck item stays filed: `- [x] ~~text~~ reason (from #N)`.
SB_STRUCK='- [x] ~~`GLOSSARY.md` — add "plan"~~ dropped: no glossary yet (from #7)' \
    awk '/from #7\)/ { print ENVIRON["SB_STRUCK"]; next } { print }' "$_tracker" > "$_tracker.tmp" && mv "$_tracker.tmp" "$_tracker"
assert_contains "Tracker line is struck" "$(cat "$_tracker")" '[x] ~~`GLOSSARY.md` — add "plan"~~ dropped'
output=$(_collect)
if [ -z "$output" ] && [ "$(grep -c 'from #7' "$_tracker")" = "1" ]; then
    echo "  PASS: a struck item is not filed again"
    PASS=$((PASS + 1))
else
    echo "  FAIL: struck item re-filed ($output)"
    FAIL=$((FAIL + 1))
fi
# The same text from #77 is a different follow-up: #7's line must not hide it.
sed 's/^# Task 7:/# Task 77:/' "$TMPDIR/docs/tasks/review/7-add-plans.md" > "$TMPDIR/docs/tasks/review/77-add-plans.md"
output=$(_collect)
assert_contains "Same text from #77 is filed (not matched by #7)" "$output" "Filed 1 doc follow-up(s)"
rm -f "$TMPDIR/docs/tasks/review/77-add-plans.md"
_files=$(( $(awk '/^### Files changed/{f=1;next} /^#/{f=0} f && NF' "$TMPDIR/docs/tasks/review/7-add-plans.md" | wc -l) ))
assert_exit_code "Files changed list stays separate" "1" "$_files"

# Test 10: the map points at policy docs; Known edges stays the breakage record
echo "Test 10: policy pointers"
_src=$(cat "$SCRIPT_UNDER_TEST" "$MAP_SRC")
assert_contains "Map format has a Policy section" "$_src" '## Policy'
assert_contains "Map format has a Build pointer" "$_src" '**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps'
assert_contains "Map format has a Test pointer" "$_src" '**Test:** \`docs/guides/test.md\`'
assert_contains "Map format has an Audit pointer" "$_src" '**Audit:** \`docs/guides/audit.md\`'
assert_not_contains "Map format drops the Invariants line" "$_src" '**Invariants:** \`...\`'
assert_contains "Scan looks for the rules documents" "$_src" "hold the project's rules: how it builds"
assert_contains "Rules stay out of Known edges" "$_src" "Rules never go under ## Known edges."

# Breaker: a Policy map round-trips through its neighbors — profile check
# path-checks the pointers, Known edges writers and counters leave them alone.
echo "Test 10b: Breaker: Policy lines in a real map"
setup
mkdir -p "$TMPDIR/docs/guides"
touch "$TMPDIR/docs/guides/build.md" "$TMPDIR/docs/guides/test.md"
cat > "$TMPDIR/docs/project.md" << 'EOF'
# Project Profile
**Language:** Bash

## Commands
**Build:** `make` — not a policy line

## Sources of truth
- not an edge: a stray list line under Sources of truth

## Policy
**Build:** `docs/guides/build.md` — how we build: rules every change keeps
**Test:** `docs/guides/test.md` — how we prove work

**Checked:** 2026-10-11
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Breaker: map with existing Policy docs checks clean" "0" "$rc"
rm "$TMPDIR/docs/guides/build.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Breaker: a missing Build document fails check" "1" "$rc"
assert_contains "Breaker: names the missing Build document" "$output" "docs/guides/build.md"
assert_not_contains "Breaker: a Policy map gets no refresh nudge" "$output" "uses **Invariants:**"
touch "$TMPDIR/docs/guides/build.md"

# Two edges, added before and after a Known edges section exists.
( cd "$TMPDIR" && source docs/sprintbias/lib.sh && SPRINTBIAS_PROJECT_MAP=docs/project.md \
    && eval "$(sed -n '/^sprintbias_edge_text() {/,/^}/p; /^sprintbias_add_known_edge() {/,/^}/p' "$SPRINTBIAS_SRC/scripts/ship.sh")" \
    && sprintbias_add_known_edge 5 "empty ledger posts a zero entry" \
    && sprintbias_add_known_edge 6 "tenant id dropped on export" )
_map=$(cat "$TMPDIR/docs/project.md")
assert_contains "Breaker: Build line survives add_known_edge" "$_map" '**Build:** `docs/guides/build.md` — how we build: rules every change keeps'
_b_count=$(grep -c '^\*\*Build:\*\* `docs/guides' <<<"$_map")
assert_exit_code "Breaker: Build line stays single after two edges" "1" "$_b_count"
_edges=$(awk '/^## / { in_k = ($0 ~ /^## Known edges/); next } in_k && /^- / { n++ } END { print n + 0 }' "$TMPDIR/docs/project.md")
assert_exit_code "Breaker: Known edges counts only the two edges" "2" "$_edges"
_b_sec=$(awk '/^## / { sec = $0 } /^\*\*Build:\*\* `docs/ { print sec }' "$TMPDIR/docs/project.md")
assert_contains "Breaker: Build stays under ## Policy" "$_b_sec" "## Policy"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Breaker: map with Policy and edges still checks clean" "0" "$rc"

# Breaker: rules kept in one section of a larger file. The format names the
# section after the backticked path, so profile check sees a real file.
_src=$(cat "$SCRIPT_UNDER_TEST" "$MAP_SRC")
assert_contains "Breaker: format shows the section form" "$_src" '\`CLAUDE.md\` (## Rules), never \`CLAUDE.md#rules\`'
touch "$TMPDIR/CLAUDE.md"
sed -i.bak 's|^\*\*Build:\*\* `docs.*|**Build:** `CLAUDE.md` (## Rules) — rules every change keeps|' "$TMPDIR/docs/project.md"
rm -f "$TMPDIR/docs/project.md.bak"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Breaker: section-form Build pointer checks clean" "0" "$rc"

# Task 540: an old map with **Invariants:** and no Policy **Build:** still
# path-checks and gets one refresh nudge; a map with neither gets none; CRLF
# reads the same; two runs print the same thing.
echo "Test 10c: old Invariants map, neither, CRLF, twice"
cat > "$TMPDIR/docs/project.md" << 'EOF'
# Project Profile

## Commands
**Build:** `make`

## Sources of truth
**Invariants:** `CLAUDE.md` (## Rules) — rules every change keeps

**Checked:** 2026-10-11
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Old Invariants map: check asks for a refresh" "1" "$rc"
assert_contains "Old Invariants map: refresh nudge" "$output" "Project map uses **Invariants:** — it now reads as ## Policy **Build:**"
assert_not_contains "Old Invariants map: the Commands Build line is not Policy" "$output" "no longer exist"
output2=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || true
assert_contains "Old Invariants map: check twice gives the same output" "same=$([ "$output" = "$output2" ] && echo yes)" "same=yes"
sed 's/$/\r/' "$TMPDIR/docs/project.md" > "$TMPDIR/crlf" && mv "$TMPDIR/crlf" "$TMPDIR/docs/project.md"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || true
assert_contains "CRLF old map: same refresh nudge" "$output" "Project map uses **Invariants:**"
printf '# Project Profile\r\n\r\n## Policy\r\n**Build:** `CLAUDE.md` (## Rules)\r\n\r\n**Checked:** 2026-10-11\r\n' > "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "CRLF Policy map checks clean" "0" "$rc"
printf '# Project Profile\n**Language:** Bash\n\n**Checked:** 2026-10-11\n' > "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Map with neither Policy nor Invariants checks clean" "0" "$rc"
assert_not_contains "Map with neither: no refresh nudge" "$output" "Invariants"

# Task 542: profile check flags dead pointers in crew files and Policy docs.
echo "Test 10d: dead pointers in crew files and Policy docs"
DP=$(mktemp -d)
mkdir -p "$DP/docs/crew" "$DP/docs/tests" "$DP/docs/plans" "$DP/docs/sprintbias"
cp "$SPRINTBIAS_SRC/lib.sh" "$DP/docs/sprintbias/lib.sh"
_dp() { (cd "$DP" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1) || true; }
printf '# M\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
output=$(_dp)
assert_not_contains "No crew folder adds nothing" "$output" "lead nowhere"
mkdir -p "$DP/docs/crew"
output=$(_dp)
assert_not_contains "Empty crew folder adds nothing" "$output" "lead nowhere"
printf '# M\n\n## Policy\n**Build:** `docs/build.md`\n**Test:** `docs/gone-policy.md`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
printf 'Check: `bash docs/tests/test-gone.sh`\nRun `docs/tests/test-ok.sh`.\n' > "$DP/docs/build.md"
touch "$DP/docs/tests/test-ok.sh" "$DP/docs/plans/38-x.md" "$DP/CLAUDE.md" "$DP/docs/untracked-new.md"
cat > "$DP/docs/crew/a.md" <<'EOF'
## Reads first
docs/sprintbias/project.md
docs/plans/38-x.md (## Decided)
CLAUDE.md#rules docs/build.md:1374, `docs/build.md`. (docs/tests/) docs/plans/38-x.md: docs/build.md#top
docs/untracked-new.md docs/tests/
help/ship.md test-crew.sh lib.sh:1374
<path> [name] docs/{id}.md docs/... path/to/x docs/*.md https://x.io/docs/a.md
```
docs/fenced/gone.md
```
- docs/newone.md (new)
See [build](../build.md) and [gone](../rel-gone.md).
EOF
printf 'docs/template/gone.md\n' > "$DP/docs/crew/.TEMPLATE-crew.md"
rc=0; output=$(cd "$DP" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1) || rc=$?
assert_exit_code "Dead pointer: check returns 1" "1" "$rc"
assert_contains "Dead pointer: crew file path flagged with its file" "$output" "docs/sprintbias/project.md (docs/crew/a.md)"
assert_contains "Dead pointer: Policy doc Check: script flagged" "$output" "docs/tests/test-gone.sh (docs/build.md)"
assert_contains "Dead pointer: line shape and fix command" "$output" "▸ 3 pointer(s) lead nowhere: "
assert_contains "Dead pointer: ends with the fix" "$output" "— fix the file or refresh: ./sprint.sh profile"
assert_contains "Missing Policy doc: the listed-path line reports it" "$output" "docs/gone-policy.md"
_n=$(grep -o 'docs/gone-policy.md' <<<"$output" | wc -l | tr -d ' ')
assert_contains "A ../ link resolves from its file: dead one flagged" "$output" "../rel-gone.md (docs/crew/a.md)"
assert_not_contains "A ../ link resolves from its file: live one silent" "$output" "../build.md ("
assert_exit_code "Missing Policy doc: reported once" "1" "$_n"
for _x in docs/plans/38-x.md docs/build.md docs/tests docs/untracked-new.md CLAUDE.md help/ship.md test-crew.sh lib.sh "<path>" "[name]" "{id}" "docs/..." path/to/x "docs/*.md" x.io docs/fenced/gone.md docs/newone.md docs/template/gone.md; do
    assert_not_contains "Silent: $_x" "$output" "$_x ("
done
output2=$(_dp)
assert_exit_code "Run twice: same output" "$output" "$output2"
# CRLF crew file
printf 'docs/crlf/gone.md\r\ndocs/build.md\r\n' > "$DP/docs/crew/b.md"
output=$(_dp)
assert_contains "CRLF crew file: dead path flagged without \\r" "$output" "docs/crlf/gone.md (docs/crew/b.md)"
assert_not_contains "CRLF crew file: live path silent" "$output" "docs/build.md (docs/crew/b.md)"
# more than four: first 4 then …
printf 'docs/g1.md docs/g2.md docs/g3.md docs/g4.md docs/g5.md\n' > "$DP/docs/crew/c.md"
output=$(_dp)
assert_contains "Many: first 4 then …" "$output" ", …"
# a map with no Policy section adds nothing from Policy docs
rm -f "$DP/docs/crew/"*.md
printf '# M\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
output=$(_dp)
assert_not_contains "No Policy section: nothing added" "$output" "lead nowhere"
# Breaker (#542): forms people type and the files a Policy line can name.
printf '# M\n\n## Policy\n**Build:** `CLAUDE.md` (## Rules)\n**Test:** `docs/build.md`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
_sib="$DP/../sib-$$"; mkdir -p "$_sib"; touch "$_sib/ok.md"
printf 'See [sib](../sib-%s/ok.md) and [gone](../sib-%s/gone.md).\n' $$ $$ > "$DP/CLAUDE.md"
cat > "$DP/docs/crew/d.md" <<'EOF'
docs/build.md:12:5 and docs/plans/38-x.md:1374,1380
docs/build.md,docs/plans/38-x.md
@docs/at-gone.md
<!-- sb:hint  Add the docs, e.g. docs/hint-gone.md -->
<!-- sb:hint  spans lines:
     docs/hint-multi-gone.md
-->
After a comment: docs/after-cmt-gone.md
  ~~~
  docs/tilde-gone.md
  ~~~
EOF
output=$(_dp)
assert_contains "Breaker: a ../ link in a root Policy doc resolves from the root" "$output" "../sib-$$/gone.md (CLAUDE.md)"
assert_not_contains "Breaker: a live ../ link in a root Policy doc stays silent" "$output" "../sib-$$/ok.md ("
assert_not_contains "Breaker: path:line:col stays silent" "$output" "docs/build.md:"
assert_not_contains "Breaker: path:line,line stays silent" "$output" "38-x.md:"
assert_not_contains "Breaker: comma-joined live paths stay silent" "$output" "docs/build.md,"
assert_contains "Breaker: an @path (Claude import) is checked" "$output" "docs/at-gone.md (docs/crew/d.md)"
assert_not_contains "Breaker: an sb:hint example is skipped" "$output" "docs/hint-gone.md"
assert_not_contains "Breaker: a multi-line comment is skipped" "$output" "docs/hint-multi-gone.md"
assert_contains "Breaker: text after a closed comment is checked" "$output" "docs/after-cmt-gone.md (docs/crew/d.md)"
assert_not_contains "Breaker: an indented ~~~ fence is skipped" "$output" "docs/tilde-gone.md"
rm -rf "$_sib"
# Breaker (#542): callers run under set -euo pipefail on /bin/bash.
rc=0; (cd "$DP" && /bin/bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; set -euo pipefail; x="$(sprintbias_dead_pointers)"; [ -n "$x" ]') || rc=$?
assert_exit_code "Breaker: scan survives set -euo pipefail" "0" "$rc"
# Task 855: another repo's paths, and globs, are never checked; plain dead paths still are.
mkdir -p "$DP/api" "$DP/ios"
cat > "$DP/docs/crew/e.md" <<'EOF'
api:docs/guides/auth.md and web:src/gone.ts
ios/.env.* ios/.env.? docs/*.md. `ios/.env.*`, docs/{id}/gone.md
**docs/bold-gone.md** docs/e-plain-gone.md
Read [see docs/bracket-gone.md] first.
EOF
printf '# Register\n\nPaths are relative to the api repo.\ndocs/register-gone.md\n' > "$DP/docs/crew/f.md"
{ printf '# Late\n'; for _i in 1 2 3 4 5 6 7 8 9 10; do echo .; done
  printf 'Paths are relative to api.\ndocs/late-gone.md\n'; } > "$DP/docs/crew/g.md"
printf '# Audit\nPATHS ARE RELATIVE TO API (mounted at ../api)\ndocs/audit-gone.md\n' > "$DP/docs/audit-x.md"
printf '# M\n\n## Policy\n**Build:** `CLAUDE.md` (## Rules)\n**Test:** `docs/build.md`\n**Audit:** `docs/audit-x.md`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
# The full list: the check line names only the first four.
output=$(cd "$DP" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_dead_pointers' 2>&1)
assert_not_contains "#855: repo:path is another repo's, even with a local api/" "$output" "auth.md"
assert_not_contains "#855: repo:path with no local folder" "$output" "gone.ts"
for _x in "ios/.env" "docs/*.md" "docs/{id}"; do
    assert_not_contains "#855: a glob or placeholder stays silent: $_x" "$output" "$_x"
done
assert_contains "#855: a **bold** dead path still flags" "$output" "docs/bold-gone.md (docs/crew/e.md)"
assert_contains "#855: a dead path before a closing ] still flags ([see docs/x.md])" "$output" "docs/bracket-gone.md (docs/crew/e.md)"
assert_contains "#855: a plain dead path in the same file still flags" "$output" "docs/e-plain-gone.md (docs/crew/e.md)"
assert_not_contains "#855: a 'Paths are relative to' crew file is skipped" "$output" "docs/register-gone.md"
assert_not_contains "#855: the marker reads in any case, in a Policy doc" "$output" "docs/audit-gone.md"
assert_contains "#855: a marker past line 10 skips nothing" "$output" "docs/late-gone.md (docs/crew/g.md)"
assert_contains "#855: other files' dead paths still flag" "$output" "docs/at-gone.md (docs/crew/d.md)"
rm -rf "$DP"
# Task 450 (fixed by the #542 breaker): a map path with a #anchor names the file.
DP=$(mktemp -d); mkdir -p "$DP/docs/sprintbias"; cp "$SPRINTBIAS_SRC/lib.sh" "$DP/docs/sprintbias/lib.sh"
_stamp() { (cd "$1" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_map_stamp docs/project.md'); }
echo "# Rules" > "$DP/CLAUDE.md"
printf '# M\n\n## Sources of truth\n**Instructions:** `CLAUDE.md#invariants`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
rc=0; (cd "$DP" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' >/dev/null 2>&1) || rc=$?
assert_exit_code "#450: CLAUDE.md#invariants with CLAUDE.md present checks clean" "0" "$rc"
rm "$DP/CLAUDE.md"; output=$(_dp)
assert_contains "#450: CLAUDE.md absent names the missing file" "$output" "no longer exist: CLAUDE.md "
echo "# Rules" > "$DP/CLAUDE.md"
echo "- new rule" >> "$DP/CLAUDE.md"
output=$(_dp)
assert_not_contains "Task 747: a date-only stamp gets no staleness check" "$output" "may be out of date"
_stamp "$DP"
assert_contains "Task 747: the stamp carries date @ fingerprint" "$(grep '^\*\*Checked:' "$DP/docs/project.md")" "**Checked:** $(date +%Y-%m-%d) @ "
rc=0; output=$(_dp) || rc=$?
assert_exit_code "Task 747: a fresh stamp checks clean" "" "$output"
echo "- newer rule" >> "$DP/CLAUDE.md"
output=$(_dp)
assert_contains "#450: a change to CLAUDE.md flags a map listing CLAUDE.md#invariants" "$output" "Project map may be out of date — files it tracks changed since"
# The same verdict in a fresh copy of the folder (file times reset) and with a .git folder.
_stamp "$DP"; _cp=$(mktemp -d); cp -R "$DP/." "$_cp/"; touch "$_cp/CLAUDE.md"
output=$(cd "$_cp" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1 || true)
assert_exit_code "Task 747: a fresh copy of the folder checks clean" "" "$output"
mkdir -p "$_cp/.git"
output=$(cd "$_cp" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1 || true)
assert_exit_code "Task 747: a .git folder gives the same clean verdict" "" "$output"
echo "- x" >> "$_cp/CLAUDE.md"
output=$(cd "$_cp" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1 || true)
assert_contains "Task 747: with .git, a change still reads stale" "$output" "may be out of date"
rm -rf "$_cp"
# An old stamp carrying a commit reads stale once; a refresh restamps it clean.
sed -i.bak 's|^\*\*Checked:\*\*.*|**Checked:** 2026-01-01 @ 591fc0e|' "$DP/docs/project.md"; rm -f "$DP"/docs/*.bak
output=$(_dp)
assert_contains "Task 747: an old commit stamp reads stale" "$output" "may be out of date"
_stamp "$DP"; output=$(_dp)
assert_exit_code "Task 747: restamped, it checks clean" "" "$output"
# Manifests at the root and in a listed folder, and CI files, are watched.
echo '{}' > "$DP/package.json"; output=$(_dp)
assert_contains "Task 747: a new root manifest reads stale" "$output" "may be out of date"
mkdir -p "$DP/web"; printf '# M\n\n## Code\n**Structure:** `web/` app\n\n## Sources of truth\n**Instructions:** `CLAUDE.md`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
_stamp "$DP"; echo '{}' > "$DP/web/package.json"; output=$(_dp)
assert_contains "Task 747: a manifest in a listed code folder reads stale" "$output" "may be out of date"
_stamp "$DP"; echo 'x' > "$DP/web/app.js"; output=$(_dp)
assert_exit_code "Task 747: code under ## Code is not tracked" "" "$output"
# Task 841: the stack header (above ## Code) names code too, and a code path named again
# under ## Environments stays code; ## Sources of truth still tracks what it names.
mkdir -p "$DP/tests" "$DP/dist"; echo 'a' > "$DP/tests/t.sh"; echo 'a' > "$DP/lib.sh"; echo 'a' > "$DP/dist/out.js"
printf '# M\n\n**Tests:** `tests/`\n**Patterns:** helpers in `lib.sh`\n\n## Code\n**Structure:** `dist/` build\n\n## Sources of truth\n**Helpers:** `lib.sh`\n\n## Environments\n**Deploy:** fills `dist/`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
_stamp "$DP"; echo 'b' >> "$DP/tests/t.sh"; echo 'b' >> "$DP/dist/out.js"; output=$(_dp)
assert_exit_code "Task 841: stack-header and Environments code paths are not tracked" "" "$output"
echo 'b' >> "$DP/lib.sh"; output=$(_dp)
assert_contains "Task 841: a code path under ## Sources of truth is still tracked" "$output" "may be out of date"
printf '# M\n\n## Code\n**Structure:** `web/` app\n\n## Sources of truth\n**Instructions:** `CLAUDE.md`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
_stamp "$DP"
mkdir -p "$DP/.github/workflows"; echo 'on: push' > "$DP/.github/workflows/ci.yml"; output=$(_dp)
assert_contains "Task 747: a CI workflow reads stale" "$output" "may be out of date"
# Polish: Finder or an editor touching the CI folder (unlisted) stays silent too.
_stamp "$DP"; touch "$DP/.github/workflows/.DS_Store"; echo x > "$DP/.github/workflows/.ci.yml.swp"; output=$(_dp)
assert_exit_code "Polish 747: dot files in .github/workflows stay silent" "" "$output"
mkdir -p "$DP/.circleci"; echo 'version: 2' > "$DP/.circleci/config.yml"; output=$(_dp)
assert_contains "Polish 747: a .circleci config reads stale" "$output" "may be out of date"
# Breaker: per-machine dot files (Finder's .DS_Store, an editor swap file) inside a listed
# folder never read stale; a real file there does, and a listed dot folder is still walked.
mkdir -p "$DP/docs/guides"; echo '# Style' > "$DP/docs/guides/style.md"
printf '# M\n\n## Sources of truth\n**Standards:** `docs/guides/`, `.github/`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
_stamp "$DP"; touch "$DP/docs/guides/.DS_Store"; echo x > "$DP/docs/guides/.style.md.swp"; output=$(_dp)
assert_exit_code "Breaker 747: dot files in a listed folder stay silent" "" "$output"
echo '- rule' >> "$DP/docs/guides/style.md"; output=$(_dp)
assert_contains "Breaker 747: a change in a listed folder reads stale" "$output" "may be out of date"
_stamp "$DP"; echo 'x: 1' > "$DP/.github/dependabot.yml"; output=$(_dp)
assert_contains "Breaker 747: a listed dot folder (.github/) is still watched" "$output" "may be out of date"
# Task 877: a listed glob exists when it matches; a zero-match glob still reads missing.
mkdir -p "$DP/docs/lib"; echo a > "$DP/docs/lib/a-lib.sh"; echo a > "$DP/docs/lib/b.sh"
printf '# M\n\n## Code\n**Libs:** `docs/lib/*-lib.sh`\n\n## Sources of truth\n**Scripts:** `docs/lib/*.sh`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
rc=0; output=$(cd "$DP" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; set -euo pipefail; sprintbias_profile_check' 2>&1) || rc=$?
assert_exit_code "#877: globs with a match check clean (returns 0, under set -euo pipefail)" "0" "$rc"
assert_not_contains "#877: a matching glob is not named missing" "$output" "no longer exist"
printf '# M\n\n## Code\n**Libs:** `docs/none/*-x.sh`, `docs/gone.sh`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
rc=0; output=$(cd "$DP" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1) || rc=$?
assert_exit_code "#877: a zero-match glob returns 1" "1" "$rc"
assert_contains "#877: a zero-match glob is named beside a plain missing path" "$output" "lists 2 path(s) that no longer exist: docs/gone.sh docs/none/*-x.sh "
# ? and [ab] globs, a literal name holding glob characters, a trailing /, and ** as *.
mkdir -p "$DP/docs/sub"; touch "$DP/docs/lib/c1.sh" "$DP/docs/lib/[x].sh"
printf '# M\n\n## Code\n`docs/lib/c?.sh` `docs/lib/[ab]-lib.sh` `docs/lib/[x].sh` `docs/sub/` `docs/**/b.sh` `docs/lib/z?.sh` `docs/lib/[q].sh` `docs/nosub/`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
output=$(_dp)
assert_contains "#877: only the non-matching ?, [ab] and missing folder read missing" "$output" "lists 3 path(s) that no longer exist: docs/lib/[q].sh docs/lib/z?.sh docs/nosub/ "
# A ## Sources of truth or ## Policy glob tracks the files it matches; a ## Code glob does not.
printf '# M\n\n## Code\n**Libs:** `docs/lib/*-lib.sh`\n\n## Policy\n**Build:** `docs/sub/*.md`\n\n## Sources of truth\n**Scripts:** `docs/lib/b*.sh`\n\n**Checked:** 2026-01-01\n' > "$DP/docs/project.md"
echo r > "$DP/docs/sub/rules.md"
_stamp "$DP"; output=$(_dp)
assert_exit_code "#877: a fresh stamp over listed globs checks clean" "" "$output"
echo b >> "$DP/docs/lib/a-lib.sh"; output=$(_dp)
assert_exit_code "#877: a ## Code glob stays untracked" "" "$output"
echo b >> "$DP/docs/lib/b.sh"; output=$(_dp)
assert_contains "#877: editing a file a Sources of truth glob matches reads stale" "$output" "may be out of date"
_stamp "$DP"; echo s >> "$DP/docs/sub/rules.md"; output=$(_dp)
assert_contains "#877: editing a file a Policy glob matches reads stale" "$output" "may be out of date"
rm -rf "$DP"
# This repo's own crew files and Policy docs: silent, and fast (under 1s).
_REPO="$(cd "$(dirname "$0")/../.." && pwd)"
TIMEFORMAT=%R
_t=$( { time (cd "$_REPO" && bash -c 'source src/docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_dead_pointers' > "$TMPDIR/dp.out" 2>&1); } 2>&1 )
assert_exit_code "This repo: no dead pointers" "" "$(cat "$TMPDIR/dp.out")"
if awk -v t="$_t" 'BEGIN { exit !(t < 1) }'; then echo "  PASS: pointer scan under 1s (${_t}s)"; PASS=$((PASS + 1)); else echo "  FAIL: pointer scan took ${_t}s"; FAIL=$((FAIL + 1)); fi
rm -f "$TMPDIR/dp.out"

# Breaker (task 535): the map now sits at docs/project.md, a top-level docs .md,
# which the staleness check treats as "new docs the map should know". The map
# itself must never count, and the check reads the files alone (no git).
echo "Test 11: Breaker: the map never flags itself as a new top-level doc"
rm -f "$TMPDIR"/docs/*.bak
(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_map_stamp docs/project.md')
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Breaker: freshly stamped map checks clean" "0" "$rc"
echo "<!-- edited -->" >> "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Breaker: an edit to the map itself checks clean" "0" "$rc"
# the neighbor still works: a real new top-level doc is flagged
echo "# Ops" > "$TMPDIR/docs/OPS.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_contains "Breaker: a new top-level doc is still flagged" "$output" "Project map may be out of date"
rm -f "$TMPDIR/docs/OPS.md"

# Task 546: profile check prints one rule coverage line from the project's
# policy docs. Information only: the exit code and the work/plan nudge stay as
# they were.
echo "Test 12: rule coverage line"
rm -rf "$TMPDIR"; setup
mkdir -p "$TMPDIR/docs/guides"
_pc() { rc=0; output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?; }
_map() {
    printf '# Project Profile\n**Language:** Bash\n\n' > "$TMPDIR/docs/project.md"
    [ "$#" -eq 0 ] || { printf '## Policy\n'; printf '%s\n' "$@"; printf '\n'; } >> "$TMPDIR/docs/project.md"
    printf '**Checked:** 2026-10-11\n' >> "$TMPDIR/docs/project.md"
}
cat > "$TMPDIR/docs/guides/build.md" << 'EOF'
# Build

- Every query names its tenant.
  Check: `grep -rn tenant src`
  Break: drop the tenant from one query
- Money is integer cents.
  Break: post 0.1 + 0.2
- Errors name the field that failed.
- Check: `true` — its own bullet, belongs to the rule above
- Logs never hold secrets.

```
- a fenced example bullet, not a rule
Check: `false`
```
EOF
printf '# Rules\n\n## Data\n- Rows are soft-deleted.\n  Check: `true`\n- Ids are UUIDs.\n\n## Style\n- Names are plain words.\n' > "$TMPDIR/docs/guides/rules.md"
printf '# Empty\n\nNo bullets here, only prose.\n' > "$TMPDIR/docs/guides/empty.md"

_map
_pc
assert_exit_code "Coverage: no Policy checks clean" "0" "$rc"
assert_not_contains "Coverage: no Policy, no line" "$output" "Rules:"

_map '**Build:** `docs/guides/empty.md`'
_pc
assert_exit_code "Coverage: zero-rule doc checks clean" "0" "$rc"
assert_not_contains "Coverage: zero rules, no line" "$output" "Rules:"

_map '**Build:** `docs/guides/build.md`'
_pc
assert_exit_code "Coverage: current map exits 0" "0" "$rc"
assert_contains "Coverage: current map keeps the green line" "$output" "Project map is current"
# 4 rules: tenant (Check+Break → checked), cents (attacked), field (own-bullet
# Check → checked, not a rule itself), secrets (judged); fenced bullet skipped.
assert_contains "Coverage: mixed counts, Check+Break once, own-bullet Check, fence skipped" "$output" "▸ Rules: 4 · 2 checked · 1 attacked · 1 judged"
_first="$output"
_pc
assert_contains "Coverage: run twice, same output" "same=$([ "$output" = "$_first" ] && echo yes)" "same=yes"

_map '**Build:** `docs/guides/rules.md` (## Data)'
_pc
assert_contains "Coverage: section pointer counts only that section" "$output" "▸ Rules: 2 · 1 checked · 0 attacked · 1 judged"

_map '**Build:** `docs/guides/build.md`' '**Test:** `docs/guides/build.md`'
_pc
assert_contains "Coverage: same doc on two lines counted once" "$output" "▸ Rules: 4 · 2 checked · 1 attacked · 1 judged"

_map '**Build:** `docs/guides/build.md`' '**Test:** `docs/guides/gone.md`'
_pc
assert_exit_code "Coverage: missing doc fails check as today" "1" "$rc"
assert_contains "Coverage: missing doc still reported" "$output" "docs/guides/gone.md"
assert_contains "Coverage: missing doc skipped, others counted" "$output" "▸ Rules: 4 · 2 checked · 1 attacked · 1 judged"
_first="$output"
_pc
assert_contains "Coverage: stale map twice, same output" "same=$([ "$output" = "$_first" ] && echo yes)" "same=yes"

sed 's/$/\r/' "$TMPDIR/docs/guides/build.md" > "$TMPDIR/crlf" && mv "$TMPDIR/crlf" "$TMPDIR/docs/guides/build.md"
_map '**Build:** `docs/guides/build.md`'
_pc
assert_exit_code "Coverage: CRLF doc checks clean" "0" "$rc"
assert_contains "Coverage: CRLF doc, same counts" "$output" "▸ Rules: 4 · 2 checked · 1 attacked · 1 judged"

_nudge=$( (cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_profile_check' 2>&1) || true)
assert_not_contains "Coverage: work/plan nudge stays silent about rules" "$_nudge" "Rules:"

# Task 701: setup's text has scrolled away under the profile session, so
# profile's closing message names start as the next step.
echo "Test: closing message names start"
_close=$(grep -F "After writing the file, tell the user it's done" "$SCRIPT_UNDER_TEST" || true)
assert_contains "Closing names start as the next step" "$_close" 'Then name the next step: \`./sprint.sh start \"what you want\"\`'

# Task 702: the rendered prompt, as a stub AI CLI receives it.
_render() {
    mkdir -p "$TMPDIR/bin"
    printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" > "$PWD/docs/prompt-log"\n' > "$TMPDIR/bin/claude"
    chmod +x "$TMPDIR/bin/claude"
    rm -f "$TMPDIR/docs/prompt-log"
    rc=0
    output=$(cd "$TMPDIR" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT \
        PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec NO_COLOR=1 \
        bash docs/sprintbias/scripts/profile.sh </dev/null 2>&1) || rc=$?
    prompt=$(cat "$TMPDIR/docs/prompt-log" 2>/dev/null || true)
}

echo "Test 13: new-project mode records the stack in docs/guides/build.md"
setup
_render
assert_exit_code "Create run exits 0" "0" "$rc"
assert_contains "Choices go to the build guide" "$prompt" 'Record the framework,
dependencies, tooling and commands in `docs/guides/build.md` (create it when
absent)'
assert_contains "Each choice is a rule with its reason" "$prompt" "each a top-level bullet in rule form with its reason"
assert_contains "An existing guide keeps the person's rules" "$prompt" "When that file exists, add
yours after the person's existing rules and keep theirs as written."
assert_contains "Map holds the architecture fact" "$prompt" "a one-line architecture fact under **Patterns:**"
assert_contains "Map holds the stack lines" "$prompt" "stack on the **Language:** and **Framework:** lines"
assert_contains "Map points at the guide" "$prompt" '**Build:** `docs/guides/build.md` — how we build: rules every change keeps.'
assert_contains "Write rule allows the guide in a new project" "$prompt" 'You may only write to docs/project.md, and in a NEW PROJECT to `docs/guides/build.md`'
assert_contains "A project with code writes only the map" "$prompt" "On a project with code, write only docs/project.md."
assert_contains "Code projects keep scanning" "$prompt" "auto-detect"
assert_not_contains "No skeleton newtask step" "$prompt" "project skeleton"
assert_contains "New project ends with start" "$prompt" 'Then name the next step: `./sprint.sh start "what you want"`'
assert_not_contains "Rendered prompt carries no stray backslash" "$prompt" '\`'

echo "Test 14: update mode writes only the map"
cat > "$TMPDIR/docs/project.md" << 'EOF'
# Project Profile
**Language:** Go

## Code
**Structure:** app code will live in src/

**Checked:** 2026-09-29
EOF
_render
assert_contains "Existing map updates" "$output" "Updating existing profile"
assert_contains "Update rule: the map only" "$prompt" "You may only write to docs/project.md. Do not modify any other files."
assert_not_contains "Update rule names no guide" "$prompt" 'NEW PROJECT to `docs/guides/build.md`'
assert_not_contains "Update is not told about own text" "$prompt" "the person's own text"
assert_not_contains "A plain map gets no keep-above note" "$prompt" "The text above the map"

echo "Test 14b: profile writes TEST_SUITE once the person confirms it"
# guards: the confirmed full test command reaches TEST_SUITE, so the plan's test task runs it;
# a value already set is kept and compared, never overwritten.
_conf_saved=""; [ -f "$TMPDIR/docs/sprintbias.conf" ] && _conf_saved="$(cat "$TMPDIR/docs/sprintbias.conf")"
printf '# team\n' > "$TMPDIR/docs/sprintbias.conf"
_render
assert_contains "Unset: told to set it once confirmed" "$prompt" 'Once the person
  confirms the full test command, run `./sprint.sh config set TEST_SUITE "<command>"`'
assert_contains "Unset: says so in one line" "$prompt" "and say so in one line."
assert_not_contains "Unset: no keep rule" "$prompt" "Keep it."
printf 'TEST_SUITE=make check\n' > "$TMPDIR/docs/sprintbias.conf"
_render
assert_contains "Set: the value is in the prompt" "$prompt" 'TEST_SUITE (the full test command each plan'"'"'s test task runs) is set to `make check`. Keep it.'
assert_contains "Set: names any difference" "$prompt" "name the difference in one line"
assert_not_contains "Set: no config set call" "$prompt" "config set TEST_SUITE"
if [ -n "$_conf_saved" ]; then printf '%s\n' "$_conf_saved" > "$TMPDIR/docs/sprintbias.conf"; else rm -f "$TMPDIR/docs/sprintbias.conf"; fi

echo "Test 14c: profile offers a Check: line for each fast check the project has"
# guards (task 964): a project's fast rule checks become Check: lines that work runs on
# every task; only a person adds one, and the full suite never becomes one.
_CHK_FIND="find the project's fast checks (a lint, a grep guard, a registry or contract
  test, a compile that runs in about a minute or less)"
_CHK_WRITE='add each `Check:` line the person confirmed, with the one-line rule
  it needs, under its rule in a policy doc the map'"'"'s ## Policy names outside docs/sprintbias/
  (setup.sh replaces that folder), inside the section its line names when it names one,
  and nothing else.'
_CHK_ONESHOT='This pass has no live person: list the offers in your
  reply and write no `Check:` line.'
_CHK_NOPOLICY="When the map's ## Policy names no policy doc outside docs/sprintbias/,
  list the offers with one line that no policy doc holds them yet, and write none."
_emit() { prompt=$(cd "$TMPDIR" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_MODE=emit NO_COLOR=1 bash docs/sprintbias/scripts/profile.sh </dev/null 2>&1 || true); }
_render
assert_contains "One-shot: finds the fast checks" "$prompt" "$_CHK_FIND"
assert_contains "One-shot: offer goes under the rule it enforces" "$prompt" 'Offer each as a `Check:` line
  indented under the policy rule it enforces'
assert_contains "One-shot: a check with no rule gets one" "$prompt" "give a check that enforces no written rule a one-line rule of its own."
assert_contains "One-shot: suite and device runs stay with TEST_SUITE" "$prompt" "The full suite
  and simulator or device runs stay with TEST_SUITE, so every \`Check:\` line stays fast."
assert_contains "One-shot: lists the offers, writes none" "$prompt" "$_CHK_ONESHOT"
assert_not_contains "One-shot: no Check: write clause" "$prompt" "$_CHK_WRITE"
assert_not_contains "One-shot: no confirm-then-write" "$prompt" "write each one once the person"
assert_contains "One-shot: no ## Policy doc lists, writes none" "$prompt" "$_CHK_NOPOLICY"
assert_contains "One-shot: the map write rule stays" "$prompt" "Do not modify any other files."
_emit
assert_contains "Live: finds the fast checks" "$prompt" "$_CHK_FIND"
assert_contains "Live: writes once the person confirms" "$prompt" "Only a person changes a rule: write each one once the person
  confirms it."
assert_contains "Live: write rule allows the confirmed Check: line" "$prompt" "$_CHK_WRITE"
assert_contains "Live: no ## Policy doc lists, writes none" "$prompt" "$_CHK_NOPOLICY"
assert_not_contains "Live: not told it is one-shot" "$prompt" "$_CHK_ONESHOT"
assert_not_contains "Live: rendered prompt carries no stray backslash" "$prompt" '\`'
# Breaker: the TEST_SUITE line no longer claims to be the one write outside the map.
assert_not_contains "TEST_SUITE no longer the only outside write" "$prompt" "the one write outside the map"
# Update mode (an existing map with ## Policy) carries the same rule and clause.
printf '# Project Profile\n**Language:** Go\n\n## Policy\n**Build:** `docs/guides/build.md`\n\n**Checked:** 2026-09-29\n' > "$TMPDIR/docs/project.md"
_emit
assert_contains "Live update: map-only rule, then the Check: clause" "$prompt" "You may only write to docs/project.md. Do not modify any other files.
- Beyond that rule, add each \`Check:\` line"
_render
assert_contains "One-shot update: lists, writes none" "$prompt" "$_CHK_ONESHOT"
# Breaker (task 964): a ## Policy line may name a framework guide (setup.sh replaces it) or
# one section of a doc (sprintbias_policy_checks reads only that section); a Check: line
# written there is lost or never runs, so the write clause names both limits.
printf '# Project Profile\n**Language:** Go\n\n## Policy\n**Build:** `docs/sprintbias/guides/build.md`\n**Test:** `docs/guides/rules.md` (## Testing)\n\n**Checked:** 2026-09-29\n' > "$TMPDIR/docs/project.md"
_emit
assert_contains "Breaker: Check: lines go outside the framework folder" "$prompt" "names outside docs/sprintbias/
  (setup.sh replaces that folder)"
assert_contains "Breaker: Check: lines stay inside the named section" "$prompt" "inside the section its line names when it names one"
assert_contains "Breaker: only framework guides counts as no policy doc" "$prompt" "names no policy doc outside docs/sprintbias/"
rm -f "$TMPDIR/docs/project.md"

echo "Test 15: a docs/project.md the person wrote keeps its text"
printf '# Cake shop\n\nWe sell cakes to neighbours.\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Own text runs as a create" "$output" "Creating project profile"
assert_contains "Own text is named" "$prompt" "holds the person's own text (no heading,
field or Checked stamp of the map)"
assert_contains "Own text stays as written, map after it" "$prompt" "Keep its text as written and add the map's sections after
it"
assert_contains "Own text: said in one line" "$prompt" "Your docs/project.md stays as written; the map goes
after it."
assert_contains "Own text keeps the new-project path" "$prompt" "NEW PROJECT:"
assert_contains "Own text left untouched by the script" "$(cat "$TMPDIR/docs/project.md")" "We sell cakes to neighbours."
_first="$prompt"; _render
assert_contains "Own text: twice, same prompt" "same=$([ "$prompt" = "$_first" ] && echo yes)" "same=yes"
# Neighbor: one map heading is enough to read the file as the map.
printf '# Cake shop\r\n\r\n## Policy\r\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "One map heading (CRLF) reads as the map" "$output" "Updating existing profile"
assert_contains "Breaker: text above the map's heading is kept on update" "$prompt" "The text above the map in docs/project.md is the person's own: keep it as written."
# Breaker (polish), again and after: a second profile run on own text + the
# map the first run appended keeps the person's text above the map.
printf '# Cake shop\n\nWe sell cakes.\n\n# Project Profile\n\n**Language:** HTML\n\n## Policy\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Again: own text + map updates in place" "$output" "Updating existing profile"
assert_contains "Again: the person's text above the map is kept" "$prompt" "The text above the map in docs/project.md is the person's own"
# Breaker (polish 2): the person's text opens with its own ## heading, which
# is no map heading, so it is still their text above the map.
printf '## About us\nWe sell cakes.\n\n# Project Profile\n\n**Language:** HTML\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Again: own text under its own ## heading is kept" "$prompt" "The text above the map in docs/project.md is the person's own"
printf '## Code review\r\nWe pair.\r\n\r\n## Code\r\n**Structure:** src/\r\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Look-alike ## heading above a map heading (CRLF) is kept" "$prompt" "The text above the map in docs/project.md is the person's own"
printf '## Code\n**Structure:** src/\n' > "$TMPDIR/docs/project.md"
_render
assert_not_contains "A map that opens on ## Code gets no keep-above note" "$prompt" "The text above the map"
printf '\n# Project Profile\r\n\n**Language:** HTML\n' > "$TMPDIR/docs/project.md"
_render
assert_not_contains "Title first (CRLF, blank line before): no keep-above note" "$prompt" "The text above the map"
# Breaker: a stub map with the title and one field, no section yet, is the
# map (crew and an earlier profile run write this), so it updates in place.
printf '# Project Profile\n\n**Language:** bash\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Stub map (title + field) reads as the map" "$output" "Updating existing profile"
printf '**Checked:** 2020-01-01\r\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Checked stamp alone (CRLF) reads as the map" "$output" "Updating existing profile"
printf '# Notes\n\n## Code review\nWe pair on every change.\n\n**Language** is English.\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Look-alike headings stay the person's text" "$output" "Creating project profile"
printf '' > "$TMPDIR/docs/project.md"
_render
assert_contains "Empty file: create, no own-text note" "$output" "Creating project profile"
assert_not_contains "Empty file is not the person's text" "$prompt" "the person's own text"
printf '\n  \n' > "$TMPDIR/docs/project.md"
_render
assert_not_contains "Whitespace-only file is not the person's text" "$prompt" "the person's own text"

echo "Test 16: a new-project map and guide pass profile check"
setup
mkdir -p "$TMPDIR/docs/guides"
cat > "$TMPDIR/docs/guides/build.md" << 'EOF'
# How we build

- Keep pages accessible.
- Use plain HTML and CSS for pages, because they open in any browser.
- Use Python's http.server to run it locally (`python3 -m http.server`), because it needs no install.
EOF
cat > "$TMPDIR/docs/project.md" << 'EOF'
# Cake shop

We sell cakes to neighbours.

# Project Profile

**Language:** HTML and CSS
**Framework:** none
**Patterns:** one static page, no server code

## Code
**Structure:** app code will live in site/
**New code goes:** site/ once it exists

## Policy
**Build:** `docs/guides/build.md` — how we build: rules every change keeps

**Checked:** 2026-12-01
EOF
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "New-project map checks clean" "0" "$rc"
assert_contains "Reports current" "$output" "Project map is current"
assert_contains "Stack choices count as rules" "$output" "▸ Rules: 3 · 0 checked · 0 attacked · 3 judged"
# Breaker (polish): the short map start writes (no title, no ## Code) passes
# with the Checked stamp start.md now asks for, and nudges without it.
printf '%s\n' '**Language:** HTML' '**Framework:** none' '**Patterns:** one static page; app code will live in site/' '' '## Policy' \
  '**Build:** `docs/guides/build.md` — how we build: rules every change keeps' '' '**Checked:** 2026-12-01' > "$TMPDIR/docs/project.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "Start's short map with the stamp checks clean" "0" "$rc"
sed -i.bak '/^\*\*Checked:/d' "$TMPDIR/docs/project.md" && rm -f "$TMPDIR/docs/project.md.bak"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_contains "Start's short map without the stamp nudges" "$output" "no **Checked:** stamp"
rm "$TMPDIR/docs/guides/build.md"
rc=0
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1) || rc=$?
assert_exit_code "A map pointing at a missing guide fails" "1" "$rc"
assert_contains "Names the missing guide" "$output" "docs/guides/build.md"

# Task 747: the session writes the map with a date-only stamp; profile adds the
# fingerprint after, over the paths the finished map lists, so it checks clean.
echo "Test 17: a profile run's map is stamped after the session and checks clean"
echo "# Read me" > "$TMPDIR/README.md"; mkdir -p "$TMPDIR/bin"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "# Project Profile" "" "## Sources of truth" "**Readme:** \\`README.md\\`" "" "**Checked:** 2026-12-01" > "$PWD/docs/project.md"\n' > "$TMPDIR/bin/claude"
chmod +x "$TMPDIR/bin/claude"
rc=0
output=$(cd "$TMPDIR" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT \
    PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec NO_COLOR=1 \
    bash docs/sprintbias/scripts/profile.sh </dev/null 2>&1) || rc=$?
assert_contains "Profile stamps date @ fingerprint" "$(grep '^\*\*Checked:' "$TMPDIR/docs/project.md")" "**Checked:** $(date +%Y-%m-%d) @ "
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1 || true)
assert_not_contains "A fresh profile run checks clean" "$output" "may be out of date"
echo "more" >> "$TMPDIR/README.md"
output=$(bash "$TMPDIR/docs/sprintbias/scripts/profile.sh" check 2>&1 || true)
assert_contains "A change to a listed source reads stale" "$output" "may be out of date"

# Task 829: profile offers the matching standards, from _index.md ## Stacks.
echo "Test 18: every layer the Stacks table names has a folder"
_idx="$SPRINTBIAS_SRC/standards/_index.md"
_layers=$(awk '/^## /{on=($0=="## Stacks")} on && /\t/ && !/^Stack\t/' "$_idx" \
    | awk -F'\t+' '{print $2}' | tr ',' '\n' | tr -d ' ' | sort -u)
assert_contains "Stacks: FastAPI API row" "$(grep '^FastAPI API' "$_idx")" "fastapi"
assert_contains "Stacks: Next.js web row" "$(grep '^Next.js web' "$_idx")" "nextjs"
assert_contains "Stacks: native clients row" "$(grep '^API with native iOS and Android clients' "$_idx")" "ios, android"
for _l in $_layers; do
    if [ -d "$SPRINTBIAS_SRC/standards/$_l" ]; then echo "  PASS: layer $_l has a folder"; PASS=$((PASS + 1))
    else echo "  FAIL: layer $_l named in ## Stacks has no folder"; FAIL=$((FAIL + 1)); fi
done
[ -n "$_layers" ] || { echo "  FAIL: ## Stacks names no layers"; FAIL=$((FAIL + 1)); }
assert_contains "Adopt routine: From line per file" "$(cat "$_idx")" 'From: docs/sprintbias/standards/<layer>/<file>.md, Updated <date>'
assert_contains "Adopt routine: existing guide is skipped" "$(cat "$_idx")" "When it exists, the layer is already adopted: leave it as written and stop."
assert_contains "Adopt routine: records a Sources of truth line" "$(cat "$_idx")" "Add one line under ## Sources of truth in \`docs/project.md\`"

echo "Test 19: the prompt offers standards in create and update mode"
setup
mkdir -p "$TMPDIR/docs/sprintbias/standards"
cp "$_idx" "$TMPDIR/docs/sprintbias/standards/_index.md"
_render
assert_contains "Create: runs as create" "$output" "Creating project profile"
assert_contains "Create: points at ## Stacks" "$prompt" 'match it to a row of the ## Stacks table in
`docs/sprintbias/standards/_index.md`'
assert_contains "Create: adopt, own document, or later" "$prompt" "adopt it, point at the team's own document for it, or later."
# Task 856: every layer on the row gets a line; skipped is later; refresh re-offers.
assert_contains "Create: one line per layer on the row" "$prompt" "Write one
## Sources of truth line for every layer on the stack's row"
assert_contains "Create: skipped is written as later" "$prompt" "A layer the person skips is written as later."
assert_contains "Create: refresh re-offers missing or later" "$prompt" "A refresh
re-offers each layer that is missing or later."
assert_contains "Create: one round" "$prompt" "In your one round of questions, offer each layer"
assert_contains "Create: follows ## Adopt" "$prompt" "follow ## Adopt"
assert_contains "Create: write rule widens to absent adopted guides" "$prompt" 'Beyond that rule, create `docs/guides/<layer>.md` for each layer the person
  adopted, only when that file is absent.'
assert_not_contains "Create: no stray backslash" "$prompt" '\`'
printf '# Project Profile\n**Language:** Go\n\n**Checked:** 2026-09-29\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Update: runs as update" "$output" "Updating existing profile"
assert_contains "Update: points at ## Stacks" "$prompt" "## Stacks table in"
assert_contains "Update: re-offers layers the map does not name" "$prompt" "does not name yet or marks later"
assert_contains "Update: one line per layer on the row" "$prompt" "## Sources of truth line for every layer on the stack's row"
assert_contains "Update: skipped is written as later" "$prompt" "A layer the person skips is written as later."
assert_contains "Update: map-only rule stays" "$prompt" "You may only write to docs/project.md. Do not modify any other files."
assert_contains "Update: write rule widens to absent adopted guides" "$prompt" 'create `docs/guides/<layer>.md` for each layer the person'

echo "Test 20: without the library, no offer and the plain write rule"
setup
_render
assert_not_contains "Create: no standards offer" "$prompt" "STANDARDS:"
assert_not_contains "Create: no adopt write rule" "$prompt" "docs/guides/<layer>.md"
printf '# Project Profile\n**Language:** Go\n\n**Checked:** 2026-09-29\n' > "$TMPDIR/docs/project.md"
_render
assert_not_contains "Update: no standards offer" "$prompt" "STANDARDS:"
assert_contains "Update: plain write rule" "$prompt" "You may only write to docs/project.md. Do not modify any other files."
assert_not_contains "Update: no adopt write rule" "$prompt" "docs/guides/<layer>.md"

# Task 830: profile check names each adopted guide whose standard moved on.
# Fixture standards and guides live in the temp project, so the shipped
# standards' dates never matter here.
echo "Test 21: an adopted guide older than its standard"
setup
_S="$TMPDIR/docs/sprintbias/standards"; _G="$TMPDIR/docs/guides"
mkdir -p "$_S/auth" "$_S/db" "$_S/api" "$_S/ui" "$_G" "$TMPDIR/src"
printf '# Auth\n\nWho.\n\nUpdated: 2026-12-10\n\n## Rules\n' > "$_S/auth/README.md"
printf '# Db\n\nData.\n\nUpdated: 2026-11-01\n' > "$_S/db/README.md"
printf '# Api\r\n\r\nUpdated: 2026-12-01\r\n' > "$_S/api/README.md"
printf '# Ui\n\nUpdated: someday\n' > "$_S/ui/README.md"
printf '# Auth\nFrom: docs/sprintbias/standards/auth/README.md, Updated 2026-11-01\n\n## Rules\n' > "$_G/auth.md"
printf '# Db\n- From: docs/sprintbias/standards/db/README.md, Updated 2026-11-01\n' > "$_G/db.md"
printf '# Gone\nFrom: docs/sprintbias/standards/gone/README.md, Updated 2026-11-01\n' > "$_G/gone.md"
printf '# Team\n\n- Use tabs.\n' > "$_G/team.md"
printf '# Bad\nFrom: docs/sprintbias/standards/auth/README.md, Updated last week\n' > "$_G/bad.md"
printf '# Api\r\nFrom: docs/sprintbias/standards/api/README.md, Updated 2026-11-15\r\n' > "$_G/api.md"
printf '# Ui\nFrom: docs/sprintbias/standards/ui/README.md, Updated 2026-11-15\n' > "$_G/ui.md"
cat > "$TMPDIR/docs/project.md" << 'EOF2'
# Project Profile
**Language:** Bash

## Code
**Structure:** `src/` app code

**Checked:** 2026-09-29
EOF2
( cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_map_stamp ) >/dev/null 2>&1 || true
rc=0
output=$(cd "$TMPDIR" && NO_COLOR=1 bash docs/sprintbias/scripts/profile.sh check 2>&1) || rc=$?
assert_exit_code "Stale standard: a current map still exits 0" "0" "$rc"
assert_contains "Stale standard: map reported current" "$output" "Project map is current"
assert_contains "Newer standard: names guide and standard" "$output" "▸ Standard updated: docs/guides/auth.md copied docs/sprintbias/standards/auth/README.md from 2026-11-01; it is now 2026-12-10"
assert_not_contains "Equal standard: no line" "$output" "docs/guides/db.md"
assert_contains "Missing standard: one line says so" "$output" "▸ Standard gone: docs/guides/gone.md names docs/sprintbias/standards/gone/README.md, which no longer ships"
assert_not_contains "No From: line: the team's guide is left alone" "$output" "team.md"
assert_not_contains "Malformed guide date: skipped" "$output" "docs/guides/bad.md"
assert_not_contains "Malformed standard date: skipped" "$output" "docs/guides/ui.md"
assert_contains "CRLF: dates read clean" "$output" "docs/guides/api.md copied docs/sprintbias/standards/api/README.md from 2026-11-15; it is now 2026-12-01 —"
_n=$(grep -c '^▸ Standard' <<<"$output" || true)
assert_exit_code "One line per stale or gone From: line (auth, gone, api)" "3" "$_n"
# Polish: an agent copies ## Adopt's backticked From: form as written, or
# dresses it as markdown; each still reads, and prose that merely mentions
# a From: never does.
mkdir -p "$TMPDIR/dressed"; mv "$_G"/*.md "$TMPDIR/dressed/"
_F='docs/sprintbias/standards/auth/README.md'
printf '# A\n`From: %s, Updated 2026-11-01`\n' "$_F" > "$_G/tick.md"
printf '# A\n> From: %s, Updated 2026-11-01\n' "$_F" > "$_G/quote.md"
printf '# A\n*From: %s, Updated 2026-11-01*\n' "$_F" > "$_G/em.md"
printf '# A\nFrom: %s, updated 2026-11-01.\n' "$_F" > "$_G/lower.md"
printf '# A\nCopied From: %s, Updated 2026-11-01\n' "$_F" > "$_G/prose.md"
output=$(cd "$TMPDIR" && NO_COLOR=1 bash docs/sprintbias/scripts/profile.sh check 2>&1 || true)
for _d in tick quote em lower; do
    assert_contains "Dressed From: ($_d) reads as stale" "$output" "▸ Standard updated: docs/guides/$_d.md copied"
done
assert_not_contains "Prose that mentions From: is no From: line" "$output" "docs/guides/prose.md"
rm -f "$_G"/*.md; mv "$TMPDIR/dressed/"*.md "$_G/"
rm -f "$TMPDIR/docs/project.md"
rc=0
output=$(cd "$TMPDIR" && NO_COLOR=1 bash docs/sprintbias/scripts/profile.sh check 2>&1) || rc=$?
assert_exit_code "Stale standard: a failing map still exits 1" "1" "$rc"
assert_contains "Failing map: stale lines still print" "$output" "▸ Standard updated: docs/guides/auth.md"

echo "Test 22: a refresh offers the changed rules"
printf '# Project Profile\n**Language:** Go\n\n**Checked:** 2026-09-29\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "Refresh: drift block carries the stale line" "$prompt" "The no-AI check already found:"
assert_contains "Refresh: stale line in the prompt" "$prompt" "▸ Standard updated: docs/guides/auth.md copied docs/sprintbias/standards/auth/README.md from 2026-11-01; it is now 2026-12-10"
assert_contains "Refresh: gone line in the prompt" "$prompt" "▸ Standard gone: docs/guides/gone.md"
assert_contains "Refresh: offers merge or keep" "$prompt" "offer to merge the new rules into the guide or keep"
assert_contains "Refresh: may edit the named guide" "$prompt" 'edit an adopted guide a "Standard updated" line names'
rm -f "$_G"/*.md
_render
assert_not_contains "Refresh: nothing stale, no merge offer" "$prompt" "offer to merge the new rules"
assert_not_contains "Refresh: nothing stale, no guide edits" "$prompt" "edit an adopted guide"

# Task 856: the later line, and the filled baseline audit task.
echo "Test 23: ## Adopt gives the later form; profile check stays green on it"
assert_contains "Adopt: later line form" "$(cat "$_idx")" "**<Layer>:** later — not adopted yet"
assert_contains "Adopt: adopted form beside it" "$(cat "$_idx")" "— adopted from the <layer> standard."
assert_contains "Adopt: team's own form beside it" "$(cat "$_idx")" "— the team's own standard."
setup
mkdir -p "$TMPDIR/docs/guides" "$TMPDIR/docs/tasks/backlog" "$TMPDIR/docs/tasks/done"
printf '# Auth\n' > "$TMPDIR/docs/guides/auth.md"
printf '# Db\n' > "$TMPDIR/docs/team-db.md"
_layered_map() {
cat > "$TMPDIR/docs/project.md" << 'EOF2'
# Project Profile
**Language:** Python

## Sources of truth
**Auth:** `docs/guides/auth.md` — adopted from the auth standard.
**Db:** `docs/team-db.md` — the team's own standard.
**Mobile:** later — not adopted yet

## Policy
**Build:** `docs/guides/auth.md`

**Checked:** 2026-09-29
EOF2
( cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_map_stamp ) >/dev/null 2>&1 || true
}
_layered_map
rc=0
output=$(cd "$TMPDIR" && NO_COLOR=1 bash docs/sprintbias/scripts/profile.sh check 2>&1) || rc=$?
assert_exit_code "Later line: profile check exits 0" "0" "$rc"
assert_contains "Later line: map reported current" "$output" "Project map is current"

echo "Test 24: the audit offer covers adopted and pointed layers, once; newtask files it filled in"
_OFFER='./sprint.sh newtask "Audit the code against our policy docs"'
cp "$SPRINTBIAS_SRC/scripts/create-task.sh" "$TMPDIR/docs/sprintbias/scripts/"
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
# _newtask: run the offer's newtask in the fixture, print the file it creates
# (removed after, so the next render still offers; _BASELINE_KEEP=1 keeps it).
_newtask() {
    local f
    ( cd "$TMPDIR" && NO_COLOR=1 /bin/bash docs/sprintbias/scripts/create-task.sh "Audit the code against our policy docs" ) >/dev/null 2>&1 || true
    for f in "$TMPDIR"/docs/tasks/backlog/*-audit-the-code-against-our-policy-docs.md; do
        [ -f "$f" ] || continue
        cat "$f"
        [ -n "${_BASELINE_KEEP:-}" ] || rm -f "$f"
    done
}
_render
assert_contains "Policy + layers: offer prints" "$prompt" "$_OFFER"
assert_contains "Offer: newtask files the task filled in" "$prompt" "it files the task filled in"
assert_not_contains "The prompt carries no body" "$prompt" "Adopted layers:"
assert_not_contains "The prompt carries no replace-the-body rule" "$prompt" "replace the new task file"
assert_not_contains "No task-file write rule" "$prompt" "write the body of the one task file"
_task="$(_newtask)"
assert_contains "Task names adopted layers" "$_task" 'Adopted layers: Auth (`docs/guides/auth.md`).'
assert_contains "Task names pointed layers" "$_task" 'Layers pointed at the team'"'"'s own document: Db (`docs/team-db.md`).'
assert_not_contains "A later layer is not audited" "$_task" "Mobile (\`"
printf '# Project Profile\n**Language:** Go\n\n## Sources of truth\n**Mobile:** later — not adopted yet\n\n## Policy\n**Build:** `docs/team-db.md`\n\n**Checked:** 2026-09-29\n' > "$TMPDIR/docs/project.md"
_render
assert_not_contains "Policy, no adopted or pointed layer: no offer" "$prompt" "$_OFFER"
printf '# Project Profile\r\n**Language:** Go\r\n\r\n## Sources of truth\r\n**Db:** `docs/team-db.md` — the team'"'"'s own standard.\r\n\r\n## Policy\r\n**Build:** `docs/team-db.md`\r\n\r\n**Checked:** 2026-09-29\r\n' > "$TMPDIR/docs/project.md"
_render
assert_contains "CRLF map, pointed layer only: offer prints" "$prompt" "$_OFFER"
_task="$(_newtask)"
assert_contains "CRLF map: task names the pointed layer" "$_task" 'own document: Db (`docs/team-db.md`).'
assert_contains "Pointed only: adopted reads none" "$_task" "Adopted layers: none."
# An AI often writes the curly apostrophe (team’s); a C locale reads it byte by byte.
printf '# P\n\n## Sources of truth\n**Db:** `docs/team-db.md` — the team\342\200\231s own standard.\n\n## Policy\n**Build:** `docs/team-db.md`\n' > "$TMPDIR/docs/project.md"
_task="$(LC_ALL=C _newtask)"
assert_contains "Curly team’s own line under LC_ALL=C: task names the layer" "$_task" 'own document: Db (`docs/team-db.md`).'
_layered_map
printf '# Task 7: Audit the code against our policy docs\n' > "$TMPDIR/docs/tasks/done/7-audit.md"
_render
assert_not_contains "Task exists in done/: no offer" "$prompt" "$_OFFER"
rm -f "$TMPDIR/docs/tasks/done/7-audit.md"

echo "Test 25: the filed task passes the readiness check's brief rule"
_layered_map
_BASELINE_KEEP=1 _newtask >/dev/null
_file=$(ls "$TMPDIR"/docs/tasks/backlog/*-audit-the-code-against-our-policy-docs.md)
_body="$(cat "$_file")"
assert_contains "Body: Done when names the ## Baseline routine" "$_body" '`docs/sprintbias/guides/audit.md` ## Baseline'
assert_contains "Body: Done when names the ## Standards routine" "$_body" '`docs/sprintbias/guides/audit.md` ## Standards routine'
assert_contains "Body: report path" "$_body" '`docs/history/<YYYY-MM-DD>-standards-audit.md`'
assert_contains "Body: backticked check" "$_body" '`./sprint.sh profile check`'
assert_contains "Body: the project guide wins" "$_body" "the project's own guide wins"
assert_contains "Template sections stay: Signoff" "$_body" "## Signoff (human)"
assert_contains "Template sections stay: References" "$_body" "## References"
assert_not_contains "Template's empty Done when items are gone" "$_body" "- [ ]
- [ ]"
rc=0
( cd "$TMPDIR" && source "$SPRINTBIAS_SRC/lib.sh" && source "$SPRINTBIAS_SRC/scripts/gate-lib.sh" \
    && sprintbias_done_when_testable "$_file" ) >/dev/null 2>&1 || rc=$?
assert_exit_code "Body: Done when names a backticked test or command" "0" "$rc"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
