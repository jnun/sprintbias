#!/usr/bin/env bash
# Test: the create commands — newtask, newbug, newfeature, newidea
# (create-task.sh, create-bug.sh, create-feature.sh, create-idea.sh).
# Each one writes its file from the template with the next id or a kebab-case
# name, today's date and the owner headings; refuses an empty description, a
# a duplicate, a missing or broken state file heals; and with no name, feature and idea start
# their AI session (emit mode, so no AI runs).

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SPRINTBIAS_SRC="$SB_SRC/docs/sprintbias"
DOCS_SRC="$SB_SRC/docs"
TODAY=$(date +%Y-%m-%d)
ROOT_TMP=$(mktemp -d)
trap 'rm -rf "$ROOT_TMP"' EXIT

# setup KIND FOLDER TEMPLATE → a fresh project in $TMPDIR that can run create-KIND.sh
setup() {
    TMPDIR=$(mktemp -d "$ROOT_TMP/p.XXXXXX")
    mkdir -p "$TMPDIR/docs/sprintbias/scripts" "$TMPDIR/docs/$2"
    cp "$SPRINTBIAS_SRC/scripts/create-$1.sh" "$SPRINTBIAS_SRC/scripts/baseline-lib.sh" "$TMPDIR/docs/sprintbias/scripts/"
    # The script sources lib.sh (which loads a cli/ provider profile) and reads
    # its template at runtime — provide all three or it aborts.
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
    cp "$DOCS_SRC/$3" "$TMPDIR/docs/$3"
    printf 'VERSION=2.2.0\nTASK_ID=10\nBUG_ID=5\n' \
        > "$TMPDIR/docs/sprintbias.state"
    git -C "$TMPDIR" init -q
}
mk() { (cd "$TMPDIR" && bash "docs/sprintbias/scripts/create-$1.sh" "${@:2}"); }

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
assert_eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$2', got '$3')"; fi; }
assert_contains() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected to contain '$3')"; fi; }
assert_absent() { if grep -qiF -- "$3" <<<"$2"; then bad "$1 (found '$3')"; else ok "$1"; fi; }
assert_file_exists() { if [ -f "$2" ]; then ok "$1"; else bad "$1 (file not found: $2)"; fi; }
assert_fails() { if "${@:2}" >/dev/null 2>&1; then bad "$1 (expected non-zero exit)"; else ok "$1"; fi; }

echo "=== test-create.sh ==="

# ── newtask ──────────────────────────────────────────────────────────
echo "Task: happy path"
setup task tasks/backlog tasks/.TEMPLATE-task.md
mk task "Fix login bug" >/dev/null 2>&1
assert_file_exists "Task file created" "$TMPDIR/docs/tasks/backlog/11-fix-login-bug.md"
content=$(cat "$TMPDIR/docs/tasks/backlog/11-fix-login-bug.md")
assert_contains "Title has task ID" "$content" "# Task 11: Fix login bug"
assert_contains "Task ID incremented to 11" "$(cat "$TMPDIR/docs/sprintbias.state")" "TASK_ID=11"
assert_contains "Feature is none" "$content" '**Feature**: none'
assert_contains "Created date is today" "$content" "**Created**: $TODAY"

echo "Task: feature argument, long description"
setup task tasks/backlog tasks/.TEMPLATE-task.md
mk task "Add auth flow" "user-auth" >/dev/null 2>&1
assert_contains "Feature reference set" "$(cat "$TMPDIR/docs/tasks/backlog/11-add-auth-flow.md")" '**Feature**: /docs/features/user-auth.md'
mk task "This is a very long task description that exceeds the fifty character filename limit" >/dev/null 2>&1
assert_eq "Long description still creates a file" "2" "$(ls "$TMPDIR/docs/tasks/backlog/" | wc -l | tr -d ' ')"

echo "Task: refusals"
setup task tasks/backlog tasks/.TEMPLATE-task.md
assert_fails "Exits non-zero on empty description" mk task ""
rm "$TMPDIR/docs/sprintbias.state"
out=$(mk task "Some task" 2>&1) || true
assert_file_exists "No state file: the counter heals from disk" "$TMPDIR/docs/tasks/backlog/1-some-task.md"
assert_contains "…and says so once" "$out" "rebuilt it from the files on disk"
assert_contains "…and writes it back" "$(cat "$TMPDIR/docs/sprintbias.state")" "TASK_ID=1"
printf 'TASK_ID=x\n' > "$TMPDIR/docs/sprintbias.state"
mk task "Another task" >/dev/null 2>&1 || true
assert_file_exists "A broken counter heals too" "$TMPDIR/docs/tasks/backlog/2-another-task.md"

echo "Task: --from-plan marks a follow-up from a plan"
setup task tasks/backlog tasks/.TEMPLATE-task.md
mk task "Rework the login copy" --from-plan 24 >/dev/null 2>&1
_f=$(ls "$TMPDIR"/docs/tasks/backlog/*rework-the-login-copy.md 2>/dev/null | head -1)
assert_eq "From plan stamped" "**From plan**: 24" "$(grep -m1 '^\*\*From plan\*\*' "$_f")"
assert_eq "description is not swallowed by the flag" "1" "$(grep -c '^# Task .*: Rework the login copy$' "$_f")"
mk task --from-plan=7 "Retry on expiry" >/dev/null 2>&1
_f=$(ls "$TMPDIR"/docs/tasks/backlog/*retry-on-expiry.md 2>/dev/null | head -1)
assert_eq "--from-plan=N form works" "**From plan**: 7" "$(grep -m1 '^\*\*From plan\*\*' "$_f")"
rc=0
out=$(mk task "Bad" --from-plan x 2>&1) || rc=$?
assert_eq "non-numeric plan id exits 1" "1" "$rc"
assert_contains "says what is wrong" "$out" "needs a plan id"

echo "Task: --fixes links a fix task and records who found the defect"
# Guards: the field trial reads **Found by** to count a defect caught (agent)
# or escaped (person); emit mode alone is no agent signal.
AGENT_VARS="CLAUDECODE CLAUDE_CODE_SESSION_ID CURSOR_TRACE_ID CURSOR_SESSION_ID GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT"
mk_person() { (for v in $AGENT_VARS; do unset "$v"; done; SPRINTBIAS_MODE=emit; export SPRINTBIAS_MODE; mk "$@"); }
mk_agent()  { (for v in $AGENT_VARS; do unset "$v"; done; export "$1=1"; mk "${@:2}"); }
setup task tasks/backlog tasks/.TEMPLATE-task.md
mk_person task "Login form" >/dev/null 2>&1                  # task 11, the original
mk_person task "Email rejected" --fixes 11 >/dev/null 2>&1   # 12
_f=$(ls "$TMPDIR"/docs/tasks/backlog/12-*.md)
assert_eq "--fixes N writes Fixes" "**Fixes**: #11" "$(grep -m1 '^\*\*Fixes\*\*' "$_f")"
assert_eq "no agent variable (emit mode): Found by person" "**Found by**: person" "$(grep -m1 '^\*\*Found by\*\*' "$_f")"
for v in CLAUDECODE GROK_AGENT SPRINTBIAS_IN_AGENT; do
    mk_agent "$v" task "Fix by $v" --fixes=#11 >/dev/null 2>&1
    _f=$(ls "$TMPDIR"/docs/tasks/backlog/*-fix-by-*.md | tail -1)
    assert_eq "$v set, --fixes=#N: Found by agent" "**Found by**: agent" "$(grep -m1 '^\*\*Found by\*\*' "$_f")"
    assert_eq "$v set, --fixes=#N: Fixes #11" "**Fixes**: #11" "$(grep -m1 '^\*\*Fixes\*\*' "$_f")"
    rm "$_f"
done
assert_eq "no --fixes: no Found by line" "0" "$(grep -c '^\*\*Found by\*\*' "$TMPDIR"/docs/tasks/backlog/11-*.md)"
_before=$(ls "$TMPDIR/docs/tasks/backlog" | wc -l | tr -d ' ')
for bad in x 99 ""; do
    rc=0; out=$(mk task "Bad fix" --fixes "$bad" 2>&1) || rc=$?
    assert_eq "--fixes '$bad' exits 1" "1" "$rc"
    assert_eq "--fixes '$bad' prints one line" "1" "$(printf '%s\n' "$out" | grep -c .)"
done
assert_contains "names a missing task" "$(mk task "Bad fix" --fixes 99 2>&1 || true)" "no task #99"
assert_eq "a refused --fixes creates no file" "$_before" "$(ls "$TMPDIR/docs/tasks/backlog" | wc -l | tr -d ' ')"

# ── newbug ───────────────────────────────────────────────────────────
echo "Bug: happy path"
setup bug bugs bugs/.TEMPLATE-bug.md
mk bug "Login button broken" >/dev/null 2>&1
assert_file_exists "Bug file created" "$TMPDIR/docs/bugs/6-login-button-broken.md"
content=$(cat "$TMPDIR/docs/bugs/6-login-button-broken.md")
assert_contains "Title has bug ID" "$content" "# Bug 6: Login button broken"
assert_contains "Severity field present" "$content" "**Severity:**"
assert_contains "Problem section" "$content" "## Problem"
assert_contains "Steps to reproduce" "$content" "## Steps to reproduce"
assert_contains "Success criteria" "$content" "## Success criteria"
assert_contains "Bug ID incremented to 6" "$(cat "$TMPDIR/docs/sprintbias.state")" "BUG_ID=6"
assert_contains "Created date is today" "$content" "**Created**: $TODAY"

echo "Bug: refusals"
assert_fails "Exits non-zero on empty description" mk bug ""
rm "$TMPDIR/docs/sprintbias.state"
mk bug "Some bug" >/dev/null 2>&1 || true
assert_file_exists "No state file: the bug counter heals from disk" "$TMPDIR/docs/bugs/7-some-bug.md"

# ── newfeature ───────────────────────────────────────────────────────
echo "Feature: file, owner headings, date"
setup feature features features/.TEMPLATE-feature.md
mk feature "User Authentication" >/dev/null 2>&1
assert_file_exists "Feature file created" "$TMPDIR/docs/features/user-authentication.md"
content=$(cat "$TMPDIR/docs/features/user-authentication.md")
assert_contains "Title correct" "$content" "# Feature: User Authentication"
assert_contains "Status field" "$content" "**Status:** BACKLOG"
expected="## What it is
## Who uses it
## What they can do
## How we'll know it works
## Not in this version
## Tasks
## Notes"
assert_eq "Seven owner headings in order" "$expected" "$(grep -E '^## ' "$TMPDIR/docs/features/user-authentication.md")"
assert_contains "Owner wording stub" "$content" "A ___ can ___"
assert_contains "Created date" "$content" "**Created:** $TODAY"

echo "Feature: no engineer jargon in template, protocol or prompt"
prompt=$(SPRINTBIAS_MODE=emit mk feature "" 2>&1 || true)
protocol=$(cat "$SPRINTBIAS_SRC/ai/feature-creation.md")
for doc in content prompt protocol; do
    body="${!doc}"
    for word in "User Stories" "Requirements" "Acceptance Criteria" "Implementation Tasks" "Overview" "Technical Design" "Testing Strategy"; do
        assert_absent "$doc: no '$word'" "$body" "$word"
    done
done
for doc in prompt protocol; do
    body="${!doc}"
    for h in "Who uses it" "What they can do" "How we'll know it works" "Not in this version"; do
        assert_contains "$doc: names '$h'" "$body" "$h"
    done
    assert_contains "$doc: testable lines carry to tasks" "$body" "Done when"
done
next=$(mk feature "Next Line Check" 2>&1)
assert_contains "Next line in owner words" "$next" "what they can do, and how we'll know it works"
assert_absent "Next line has no acceptance criteria" "$next" "acceptance criteria"

echo "Feature: the prompt keeps the Tasks placeholder; the template's newtask hint round-trips"
assert_contains "Prompt names which checkbox to replace" "$prompt" "the blank checkbox under How we'll know it works"
assert_absent "Prompt does not say remove all blank checkboxes" "$prompt" "the blank checkboxes"
assert_contains "Template hint gives the feature argument" "$content" 'newtask "Description" <this-file-name>'
assert_contains "Protocol hint gives the feature argument" "$protocol" 'newtask "Description" <feature-name>'
# Follow the hint as written: the task's Feature line must name the file newfeature made.
cp "$SPRINTBIAS_SRC/scripts/create-task.sh" "$SPRINTBIAS_SRC/scripts/baseline-lib.sh" "$TMPDIR/docs/sprintbias/scripts/"
mkdir -p "$TMPDIR/docs/tasks/backlog"
cp "$DOCS_SRC/tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
mk task "Admin signs in" user-authentication >/dev/null 2>&1
feature_line=$(grep -m1 '^\*\*Feature\*\*:' "$TMPDIR"/docs/tasks/backlog/11-*.md | sed 's/^\*\*Feature\*\*: //')
assert_file_exists "Task Feature line points at the feature file" "$TMPDIR${feature_line}"

echo "Feature: no name starts the Q&A; duplicate refused; kebab-case name"
rc=0
output=$(SPRINTBIAS_MODE=emit mk feature "" 2>&1) || rc=$?
assert_eq "Q&A path exits 0" "0" "$rc"
assert_contains "Starts feature Q&A" "$output" "feature definition Q&A"
mk feature "Payments" >/dev/null 2>&1
assert_fails "Exits non-zero on duplicate feature" mk feature "Payments"
mk feature "My Cool Feature" >/dev/null 2>&1
assert_file_exists "Kebab-case filename" "$TMPDIR/docs/features/my-cool-feature.md"

# ── newidea ──────────────────────────────────────────────────────────
echo "Idea: file, owner headings, status, date"
setup idea ideas ideas/.TEMPLATE-idea.md
mk idea "AI Code Review" >/dev/null 2>&1
assert_file_exists "Idea file created" "$TMPDIR/docs/ideas/ai-code-review.md"
content=$(cat "$TMPDIR/docs/ideas/ai-code-review.md")
assert_contains "Title correct" "$content" "# Idea: AI Code Review"
expected="## What it is
## Who it's for
## The problem today
## What already exists
## Ways we could do it
## What we'll try first, and why
## What could go wrong
## First version / Later
## Pieces to build"
assert_eq "Nine owner headings in order" "$expected" \
    "$(grep -E '^## ' "$TMPDIR/docs/ideas/ai-code-review.md" | grep -vE '^## (Instructions|Ready to build\?)$')"
assert_contains "Sources line" "$content" "**Sources:**"
assert_contains "Status DRAFT" "$content" "**Status:** DRAFT"
assert_contains "Created date" "$content" "**Created:** $TODAY"
for word in Phase Spark Bet Landscape "Stress Test" pre-mortem divergent convergent; do
    if grep -qF -- "$word" <<<"$content"; then bad "template: no '$word'"; else ok "template: no '$word'"; fi
done

echo "Idea: session prompt points at the protocol; the protocol keeps the checks"
prompt=$(SPRINTBIAS_MODE=emit mk idea "" 2>&1 || true)
protocol=$(cat "$SPRINTBIAS_SRC/ai/feynman-method.md")
assert_contains "prompt: points at feynman-method.md" "$prompt" "docs/sprintbias/ai/feynman-method.md"
assert_contains "prompt: draft first" "$prompt" "draft all nine"
assert_absent "prompt: stages nothing" "$prompt" "git add"
assert_contains "protocol: draft first" "$protocol" "Draft first."
for doc in protocol; do
    body="${!doc}"
    assert_contains "$doc: real people, real cost" "$body" "real people with a real cost"
    assert_contains "$doc: three options" "$body" "at least three"
    assert_contains "$doc: failure with response" "$body" "one way it fails, with a response"
    assert_contains "$doc: hard first-version line" "$body" "hard first-version"
    for h in "Who it's for" "What already exists" "Ways we could do it" "What we'll try first" "What could go wrong" "First version / Later" "Pieces to build"; do
        assert_contains "$doc: names '$h'" "$body" "$h"
    done
    for word in Phase Spark Landscape "Stress Test" pre-mortem divergent convergent "eight phases"; do
        if grep -qF -- "$word" <<<"$body"; then bad "$doc: no '$word'"; else ok "$doc: no '$word'"; fi
    done
done
next=$(mk idea "Next Line Check" 2>&1)
assert_contains "Next line names sections" "$next" "Next: Fill the sections top to bottom"
if grep -qF phases <<<"$next"; then bad "Next line has no phases"; else ok "Next line has no phases"; fi

echo "Idea: no name starts the session; duplicate refused"
rc=0
output=$(SPRINTBIAS_MODE=emit mk idea "" 2>&1) || rc=$?
assert_eq "Session path exits 0" "0" "$rc"
assert_contains "Starts idea session" "$output" "idea refinement session"
mk idea "Caching" >/dev/null 2>&1
assert_fails "Exits non-zero on duplicate idea" mk idea "Caching"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
