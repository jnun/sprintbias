#!/usr/bin/env bash
# sync.sh — Push task changes to GitHub. See: ./sprint.sh help sync

set -euo pipefail

# Resolve project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
cd "$PROJECT_ROOT"

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# Exit codes (documented in help/sync.md):
#   0  success, or nothing to sync
#   1  not ready (no git repo, wrong branch, no remote, sync not installed,
#      gh not ready for --all), or the push was rejected

# One red line naming the problem and the command that fixes it.
fail() { echo -e "${RED}ERROR: $1${NC} $2"; exit 1; }

FORCE_ALL=false
if [ "${1:-}" = "--all" ]; then
    FORCE_ALL=true
    shift
fi

# Preflight: every precondition is checked before anything is staged, so a
# run either completes or changes nothing.
git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || fail "Not a git repository." "Run: git init"
BRANCH=$(git branch --show-current)
[ "$BRANCH" = "main" ] \
    || fail "Must be on main branch (currently on '$BRANCH')." "Switch with: git checkout main"
git remote get-url origin >/dev/null 2>&1 \
    || fail "No 'origin' remote configured." "Add one with: git remote add origin <url>"
# Read as setup reads it: a hand edit may drop or swap the quotes.
PLATFORM=$(sed -n 's/^PLATFORM=//p' docs/.platform-config 2>/dev/null | head -n 1 | tr -d "\"' \r" || true)
[ "$PLATFORM" = "github-issues" ] \
    || fail "GitHub sync is not installed." "Install it with: ./setup.sh (choose More options)"
if [ "$FORCE_ALL" = "true" ]; then
    command -v gh >/dev/null 2>&1 \
        || fail "gh CLI is required for --all." "Install from https://cli.github.com"
    gh auth status >/dev/null 2>&1 \
        || fail "gh is not logged in." "Run: gh auth login"
    gh workflow view sync-tasks-to-issues.yml >/dev/null 2>&1 \
        || fail "Workflow sync-tasks-to-issues.yml is not on GitHub." "Push it first: git push origin main"
fi

echo -e "${CYAN}=== SprintBias GitHub Sync ===${NC}"
echo ""

# The index as the person left it, restored if the commit is stopped.
INDEX_BEFORE=$(git write-tree 2>/dev/null || true)

# Stage task files from all pipeline folders
STAGED=0
for folder in "${SPRINTBIAS_STAGES[@]}"; do
    DIR="docs/tasks/$folder"
    [ -d "$DIR" ] || continue
    if [ -n "$(git status --porcelain "$DIR" 2>/dev/null || true)" ]; then
        # -A stages a task moved out of this folder (its old path) as well
        git add -A -- "$DIR" 2>/dev/null || true
    fi
    # Count distinct staged task files in this folder (accurate for
    # renames/deletes, which raw porcelain line-counting miscounts).
    COUNT=$(git diff --cached --name-only -- "$DIR" 2>/dev/null | grep -c '\.md$' || true)
    if [ "$COUNT" -gt 0 ]; then
        echo -e "  ${GREEN}+${NC} $folder: $COUNT file(s)"
        STAGED=$((STAGED + COUNT))
    fi
done

# Also stage the project state file (id counters) if changed
if git status --porcelain docs/sprintbias.state 2>/dev/null | grep -q .; then
    git add docs/sprintbias.state 2>/dev/null || true
    echo -e "  ${GREEN}+${NC} docs/sprintbias.state"
    STAGED=$((STAGED + 1))
fi

# The exact paths this run commits, both sides of every move. A pathspec
# commit leaves the person's other staged work staged and out of it.
SYNC_PATHS=()
STAGE_DIRS=()
for folder in "${SPRINTBIAS_STAGES[@]}"; do STAGE_DIRS+=("docs/tasks/$folder"); done
# -z keeps a non-ASCII or quoted file name as the literal path.
while IFS= read -r -d '' path; do
    [ -n "$path" ] && SYNC_PATHS+=("$path")
done < <(git diff --cached --name-only -z --no-renames -- "${STAGE_DIRS[@]}" docs/sprintbias.state 2>/dev/null || true)

# Commits on main that origin has not received (a push rejected last run).
AHEAD=$(git rev-list --count main --not --remotes=origin 2>/dev/null || echo 0)

if [ "${#SYNC_PATHS[@]}" -eq 0 ] && [ "$AHEAD" -eq 0 ] && [ "$FORCE_ALL" != "true" ]; then
    echo -e "${YELLOW}No task changes to sync.${NC}"
    echo "Use --all to force a full resync of all tasks."
    exit 0
fi

echo ""

if [ "${#SYNC_PATHS[@]}" -gt 0 ]; then
    if ! git commit -q -m "sync: update task files for GitHub issue sync" -- "${SYNC_PATHS[@]}"; then
        [ -n "$INDEX_BEFORE" ] && git read-tree "$INDEX_BEFORE" 2>/dev/null
        fail "The commit was stopped (git's reason is above); nothing changed." "Fix that, then run: ./sprint.sh sync"
    fi
    AHEAD=$((AHEAD + 1))
elif [ "$AHEAD" -gt 0 ]; then
    echo -e "  ${GREEN}+${NC} $AHEAD commit(s) waiting for origin"
fi

if [ "$AHEAD" -gt 0 ]; then
    echo -e "${CYAN}Pushing $AHEAD commit(s) to origin/main...${NC}"
    git push -q origin main \
        || fail "Push rejected; the commit waits on main." "Run: git pull --rebase --autostash origin main && ./sprint.sh sync"
    echo ""
    echo -e "${GREEN}Synced $STAGED file(s) in $AHEAD commit(s). GitHub Actions will update issues shortly.${NC}"
fi

# --all triggers a full resync via workflow_dispatch; gh and the workflow
# were verified in the preflight, before any commit or push.
if [ "$FORCE_ALL" = "true" ]; then
    echo -e "${YELLOW}Triggering full resync via workflow_dispatch...${NC}"
    gh workflow run sync-tasks-to-issues.yml -f force_sync_all=true
    echo -e "${GREEN}Full resync triggered. All tasks will be synced to GitHub Issues.${NC}"
fi

echo "Check workflow status: gh run list --workflow=sync-tasks-to-issues.yml --limit 1"
