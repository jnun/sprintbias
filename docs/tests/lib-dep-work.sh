#!/usr/bin/env bash
# lib-dep-work.sh — shared setup for test-dep-work.sh, test-dep-work-order.sh
# and test-dep-work-rank.sh: counters and asserts, one temp root holding BOARD
# (seed_board fills it with the dep-glitch-matrix fixture), LOOPBOX and
# ORDERBOX, the repo lib.sh, extract_fn (one function verbatim from a script),
# and the launch-order sandbox: order_setup (framework + a stub CLI that logs
# each worked id), otask, run_order, order_of, chain_queue. Source it first.
# Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL and the box paths are read by the caller

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SEED="$REPO/docs/tests/fixtures/dep-glitch-matrix/seed.sh"
WORK="$SB_SRC/docs/sprintbias/scripts/work.sh"

export SPRINTBIAS_TODAY=2026-08-01

DW_TMP=$(mktemp -d)
trap 'rm -rf "$DW_TMP"' EXIT
BOARD="$DW_TMP/board"; LOOPBOX="$DW_TMP/loop"; ORDERBOX="$DW_TMP/order"
mkdir -p "$BOARD"
seed_board() { bash "$SEED" "$BOARD" >/dev/null 2>&1; }
# shellcheck source=/dev/null
source "$SB_SRC/docs/sprintbias/lib.sh"
eval "$(sed -n '/^sprintbias_held_fixes() {/,/^}/p' "$SB_SRC/docs/sprintbias/scripts/ship.sh")"

# Pull one function verbatim from a script: its `name() {` line to the first
# column-0 `}`. Keeps the assert bound to the real source instead of a paste —
# if work.sh's body drifts, this test re-reads the new one on every run.
extract_fn() {  # NAME FILE
    awk -v fn="$1" '
        $0 ~ "^"fn"\\(\\) \\{" { grab = 1 }
        grab { print }
        grab && /^\}/ { exit }
    ' "$2"
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle'; got '$haystack')"; FAIL=$((FAIL + 1))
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

# The launch-order sandbox (task 589): the stub appends each worked id to
# stub-calls, so the file is the launch order. otask ID [DEPENDS] [TOUCHING].
order_setup() {
    rm -rf "$ORDERBOX"; mkdir -p "$ORDERBOX"/docs/tasks/{next,doing,review,backlog,done} "$ORDERBOX/docs/tmp"
    cp -R "$SB_SRC/docs/sprintbias" "$ORDERBOX/docs/sprintbias"
    rm -f "$ORDERBOX/docs/sprintbias.local.conf" "$ORDERBOX/docs/project.md"
    cat > "$ORDERBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'docs/tasks/doing/[0-9]+-item\.md' <<<"$prompt" | head -1)"
id="$(basename "$f")"; id="${id%%-*}"
echo "$id" >> docs/tmp/stub-calls
printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
. "$STUB_LIB" --stub; stub_end REVIEW
STUBEOF
    chmod +x "$ORDERBOX/stub-cli"
}
otask() {
    {
        printf '# Task %s: Item %s\n\n**Depends on**: %s\n\nDo the thing.\n\n## Grounding\n\n' "$1" "$1" "${2:-none}"
        [ -n "${3:-}" ] && printf '**Touching:** %s\n\n' "$3"
        printf '## Questions\n\n**Status: READY**\n'
    } > "$ORDERBOX/docs/tasks/next/$1-item.md"
}
run_order() {
    (cd "$ORDERBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$ORDERBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        env -u SPRINTBIAS_FAST bash docs/sprintbias/scripts/work.sh --no-break "$@" </dev/null 2>&1) || true
}
order_of() { tr '\n' ' ' < "$ORDERBOX/docs/tmp/stub-calls" | sed 's/ *$//'; }
chain_queue() { order_setup; otask 10; otask 11; otask 12; otask 13 12; otask 14 13; }
