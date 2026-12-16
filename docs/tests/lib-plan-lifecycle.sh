#!/usr/bin/env bash
# lib-plan-lifecycle.sh — shared setup for the plan tests (test-plan-lifecycle.sh,
# test-plan-lifecycle-states.sh, test-plan-board.sh, test-plan-board-golden.sh,
# test-plan-board-index.sh): counters, a throwaway board, plan and task fixtures,
# the plan check and status views, and the asserts. Source it after
# set -euo pipefail. Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL and the fixture paths are read by the caller
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SPRINTBIAS_SRC="$SB_SRC/docs/sprintbias"

# Fresh throwaway project with the whole sprintbias tree (plan-start.sh sources
# lib.sh + gate-lib.sh; lib.sh loads a cli/ provider profile). Copying the tree
# gives every runtime dependency without hand-picking files.
setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT
    mkdir -p "$TMPDIR/docs/plans"
    mkdir -p "$TMPDIR/docs/tasks"/{backlog,next,doing,review,done}
    cp -R "$SPRINTBIAS_SRC" "$TMPDIR/docs/sprintbias"
    git -C "$TMPDIR" init -q
}

# Write a plan file with the given id, status, and member bullet lines (each a
# full "- [ ] #ID — title" string passed as a trailing arg).
make_plan() {
    local id="$1" status="$2"; shift 2
    local f="$TMPDIR/docs/plans/${id}-throwaway.md"
    {
        echo "# Plan ${id}: Throwaway"
        echo ""
        echo "**Status:** ${status}"
        echo ""
        echo "## Goal"
        echo "Exercise the plan lifecycle."
        echo ""
        echo "## Members"
        local line
        for line in "$@"; do echo "$line"; done
    } > "$f"
    printf '%s' "$f"
}

# Create a task file for member ID in the given lifecycle folder.
# Optional $3 = Depends-on value (default none). Optional $4 = READY stamp.
make_task() {
    local id="$1" folder="$2" deps="${3:-none}" ready="${4:-}"
    {
        printf '# Task %s: member\n\n' "$id"
        printf '**Depends on**: %s\n' "$deps"
        if [ "$ready" = "READY" ]; then
            printf '\n## Questions\n\n**Status: READY**\n'
        fi
    } > "$TMPDIR/docs/tasks/$folder/${id}-member.md"
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    # -- so needles that start with '-' (e.g. "--model needs…") are not flags.
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (must not contain '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected '$expected', got '$actual')"; FAIL=$((FAIL + 1))
    fi
}

# land_task ID: a review/ member with a passing proof line under ## Completed.
land_task() {
    printf '# Task %s: member\n\n**Depends on**: none\n\n## Completed\n\n### Files changed\nx.sh\n\n**Proof**: 2026-10-08 · bash t.sh · pass\n' \
        "$1" > "$TMPDIR/docs/tasks/review/${1}-member.md"
}
plan_check() { (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh "$1" </dev/null 2>&1) || true; }
plan_status() { (cd "$TMPDIR" && NO_COLOR=1 bash sprint.sh status </dev/null 2>&1) || true; }
latch_of() { grep -m1 '^\*\*Status:\*\*' "$1" | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]'; }
