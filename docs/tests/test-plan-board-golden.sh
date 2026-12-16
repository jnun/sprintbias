#!/usr/bin/env bash
# Test: clean.golden — status, bare plan check and plan check <id> on the
# seeded plan board (fixtures/plan-board) match the golden byte for byte,
# under UTC and Asia/Tokyo. UPDATE_GOLDEN=1 rewrites it. Split from
# test-plan-board.sh; shares lib-plan-lifecycle.sh.

set -euo pipefail
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A worker's session runs with SPRINTBIAS_FAST set; the golden reads config.
unset SPRINTBIAS_FAST
# shellcheck source=lib-plan-lifecycle.sh
. "$(dirname "$0")/lib-plan-lifecycle.sh"


echo "=== test-plan-board-golden.sh ==="

FIXTURE="$(cd "$(dirname "$0")" && pwd)/fixtures/plan-board"
GOLDEN="$FIXTURE/clean.golden"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
rm -f "$TMPDIR/docs/sprintbias.local.conf"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"

echo "Test: clean.golden — status, bare plan check and plan check <id>, byte for byte"
# Dates and ages are masked; the board's mtimes are pinned, so no sleep.
snapshot() {
    local p
    {
        echo "=== status"
        (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash sprint.sh status </dev/null 2>&1) || true
        echo "=== plan check"
        (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true
        for p in $(seq 1 15); do
            echo "=== plan check $p"
            (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh "$p" </dev/null 2>&1) || true
        done
    } | sed -E $'s/\033\\[[0-9;]*m//g; s/[0-9]{4}-[0-9]{2}-[0-9]{2}/<date>/g; s/(untouched for |last change )[0-9]+m/\\1<age>m/g'
}
if [ "${UPDATE_GOLDEN:-}" = "1" ]; then
    TZ=UTC snapshot > "$GOLDEN"
    echo "  (rewrote $GOLDEN)"
fi
# Both zones snapshot at once (plan check and status are passive), each to its own file.
SNAP="$(mktemp -d /tmp/plan-golden.XXXXXX)"
trap 'rm -rf "$TMPDIR" "$SNAP"' EXIT
for tz in UTC Asia/Tokyo; do
    TZ="$tz" snapshot > "$SNAP/${tz%%/*}" &
done
wait
for tz in UTC Asia/Tokyo; do
    if [ "$(cat "$SNAP/${tz%%/*}")" = "$(cat "$GOLDEN" 2>/dev/null)" ]; then
        echo "  PASS: golden matches under TZ=$tz"; PASS=$((PASS + 1))
    else
        echo "  FAIL: golden differs under TZ=$tz (UPDATE_GOLDEN=1 rewrites it):"; FAIL=$((FAIL + 1))
        diff "$SNAP/${tz%%/*}" "$GOLDEN" | head -20 || true
    fi
done


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
