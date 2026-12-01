#!/usr/bin/env bash
# lib-promote.sh — shared setup for the promote tests (test-promote.sh,
# test-promote-break.sh): counters, a throwaway board, task and plan fixtures,
# and the asserts. Source it after set -euo pipefail. Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL and the fixture paths are read by the caller

PASS=0
FAIL=0
SPRINTBIAS_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../sprintbias" && pwd)"

# Fresh throwaway project carrying the whole sprintbias tree (promote.sh sources
# lib.sh, which loads a cli/ provider profile on demand). Copying the tree gives
# every runtime dependency without hand-picking files — the temp-board pattern
# from test-plan-lifecycle.sh / dep-glitch-matrix.
setup() {
    # One board at a time: the last one goes when a new one starts.
    [ -n "${BOARD:-}" ] && rm -rf "$BOARD"
    BOARD=$(mktemp -d)
    trap 'rm -rf "$BOARD"' EXIT
    mkdir -p "$BOARD/docs/tasks"/{backlog,next,doing,review,done,blocked}
    mkdir -p "$BOARD/docs/tests" "$BOARD/docs/plans"
    cp -R "$SPRINTBIAS_SRC" "$BOARD/docs/sprintbias"
    # The sandbox starts from the shipped config; a maintainer's personal
    # config.local (e.g. TEST_SUITE) would change what the tests see.
    rm -f "$BOARD/docs/sprintbias.local.conf"
    # IDs come from the fixtures on disk: the counters start at 0.
    printf 'TASK_ID=0\nBUG_ID=0\nPLAN_ID=0\n' > "$BOARD/docs/sprintbias.state"
    git -C "$BOARD" init -q
}

# Write a review/ task. Field lines are passed verbatim so a caller can choose
# **Tests** or the legacy **Proven by** spelling, and any **Depends on** value.
#   make_review ID SLUG "**Tests**: docs/tests/x.sh" [DEPENDS_ON]
make_review() {
    local id="$1" slug="$2" field_line="$3" depends="${4:-none}"
    cat > "$BOARD/docs/tasks/review/${id}-${slug}.md" <<EOF
# Task ${id}: ${slug}

**Feature**: none
**Depends on**: ${depends}
${field_line}

## Problem

Throwaway promote fixture — do not implement product behavior from this file.

## Success criteria

- [ ] Fixture only
EOF
}

# A bare task file in an arbitrary lifecycle stage (a prerequisite target).
make_task() {
    local id="$1" slug="$2" stage="$3"
    printf '# Task %s: %s\n\n**Depends on**: none\n**Tests**: none\n' \
        "$id" "$slug" > "$BOARD/docs/tasks/$stage/${id}-${slug}.md"
}

# A green / failing throwaway suite script under the temp board's docs/tests/.
write_pass_test() { printf '#!/usr/bin/env bash\nexit 0\n' > "$BOARD/docs/tests/$1"; chmod +x "$BOARD/docs/tests/$1"; }
write_fail_test() { printf '#!/usr/bin/env bash\nexit 1\n' > "$BOARD/docs/tests/$1"; chmod +x "$BOARD/docs/tests/$1"; }

run_promote() {  # captures stdout+stderr; sets RC and OUT
    set +e
    OUT=$(cd "$BOARD" && bash docs/sprintbias/scripts/ship.sh "$@" 2>&1)
    RC=$?
    set -e
}

in_done()   { [ -f "$BOARD/docs/tasks/done/$1" ] && echo true || echo false; }
in_review() { [ -f "$BOARD/docs/tasks/review/$1" ] && echo true || echo false; }
in_next()   { [ -f "$BOARD/docs/tasks/next/$1" ] && echo true || echo false; }

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected '$expected', got '$actual')"; FAIL=$((FAIL + 1))
    fi
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected output to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}
assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (expected output not to contain '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

# ship plan:N — the sign-off batch.
#   make_member ID SLUG STAGE DEPENDS FILES SIGNOFF
# FILES lands under ### Files changed; SIGNOFF (may be empty = old task with no
# ## Signoff (human) section) becomes that section's one checkbox.
make_member() {
    local f="$BOARD/docs/tasks/$3/$1-$2.md"
    {
        printf '# Task %s: %s\n\n**Plan**: 90\n**Depends on**: %s\n**Crew**: bob\n**Tests**: docs/tests/plan-green.sh\n\n## Problem\n\nThrowaway batch fixture.\n\n' "$1" "$2" "$4"
        [ -n "$6" ] && printf '## Signoff (human)\n\n- [ ] %s\n\n' "$6"
        printf '## Completed\n\n### Files changed\n%s\n\n**Proof**: 2026-10-08 · bash docs/tests/plan-green.sh · pass\n' "$5"
    } > "$f"
}
plan_board() {
    setup
    cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
    write_pass_test plan-green.sh
    # Members listed out of dependency order: 741 needs 742.
    make_member 741 api review 742 "src/api.js" "Call the API from a browser"
    make_member 742 store review none "src/store.js" ""
    make_member 743 ui review 741 "src/ui.js
src/ui.css" "The settings screen reads clearly"
    cat > "$BOARD/docs/plans/90-batch.md" <<EOF
# Plan 90: Batch

**Status:** STARTED

## Member tasks

- #741 — api
- #742 — store
- #743 — ui

## Signoff (human)

- [ ] Walk the whole flow once
EOF
}
# The suite counts its runs in docs/tmp/suite-runs and prints $2 on exit $1.
set_suite() {
    mkdir -p "$BOARD/docs/tmp"
    printf '#!/usr/bin/env bash\necho run >> docs/tmp/suite-runs\nprintf "%%s\\n" "%s"\nexit %s\n' "$2" "$1" \
        > "$BOARD/docs/tests/full-suite.sh"
    printf 'TEST_SUITE=bash docs/tests/full-suite.sh\n' >> "$BOARD/docs/sprintbias.local.conf"
}
suite_runs() { [ -f "$BOARD/docs/tmp/suite-runs" ] && grep -c run "$BOARD/docs/tmp/suite-runs" || echo 0; }
all_review() { for f in 741-api 742-store 743-ui; do [ -f "$BOARD/docs/tasks/review/$f.md" ] || { echo false; return; }; done; echo true; }
# polish_stamp N — the green stamp polish writes for plan N on the board's
# code as it stands; ship plan:N signs off only on it.
polish_stamp() {
    (cd "$BOARD" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh
        fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code); mkdir -p docs/tmp
        printf "%s %s\n" "${fp:--}" "2026-11-27 10:00" > "docs/tmp/polish-plan-$1.pass"' _ "$1")
}
