#!/usr/bin/env bash
# Test: provider-reality.md KU-19b holds as written (task 523).
#   - A crew member's doing/ claim with no Claude Code session (a Grok Build
#     member: its session lives under ~/.grok, which plan check never reads)
#     reads stalled past STALL_MIN (15; env SPRINTBIAS_STALL_MIN), and its
#     plan blocked.
#   - Each documented workaround clears it: raising SPRINTBIAS_STALL_MIN for
#     plan check (through ./sprint.sh too), or the member saving its task file.
#   - A Claude Code session of the same name, cwd and live pid holds the claim.

set -uo pipefail
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixture reads the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1

PASS=0
FAIL=0
SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
FIXTURE="$SRC/../tests/fixtures/plan-board"

assert_contains() {
    if printf '%s' "$2" | grep -qF -- "$3"; then PASS=$((PASS + 1)); echo "  PASS: $1"
    else FAIL=$((FAIL + 1)); echo "  FAIL: $1"; echo "    wanted: $3"; echo "    got: $2"; fi
}
assert_lacks() {
    if printf '%s' "$2" | grep -qF -- "$3"; then FAIL=$((FAIL + 1)); echo "  FAIL: $1"; echo "    unwanted: $3"; echo "    got: $2"
    else PASS=$((PASS + 1)); echo "  PASS: $1"; fi
}

T=$(mktemp -d)
trap 'kill "${holder:-}" 2>/dev/null; rm -rf "$T"' EXIT
mkdir -p "$T/docs/plans" "$T/docs/tasks"/{backlog,next,doing,review,done,blocked}
cp -R "$SRC" "$T/docs/sprintbias"
cp "$SRC/../../sprint.sh" "$T/sprint.sh"
rm -f "$T/docs/sprintbias/config.local"
git -C "$T" init -q
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$T" >/dev/null

# Plan 4: task 40 in doing/, **Crew**: runner, file untouched since 2026-01-01.
# A Grok Build member: a Grok session record, no Claude Code registry entry.
mkdir -p "$T/home/.grok/sessions/x/s1" "$T/home/.claude/sessions"
echo '{"contextTokensUsed":1,"contextWindowTokens":2}' > "$T/home/.grok/sessions/x/s1/signals.json"
check() { (cd "$T" && HOME="$T/home" CLAUDE_CONFIG_DIR="$T/home/.claude" NO_COLOR=1 "$@" </dev/null 2>&1) || true; }

echo "Test: KU-19b — a Grok Build crew claim reads stalled, its plan blocked"
out=$(check bash docs/sprintbias/scripts/plan-check.sh)
assert_contains "Grok member's claim reads stalled" "$out" "plan 4    blocked  Running plan  (#40 claim stalled)"
out=$(check bash docs/sprintbias/scripts/plan-check.sh 4)
assert_contains "plan check 4 names the crew member" "$out" "(crew: runner)"
out=$(check bash -c 'unset CLAUDE_CONFIG_DIR; bash docs/sprintbias/scripts/plan-check.sh')
assert_contains "falls back to ~/.claude/sessions when CLAUDE_CONFIG_DIR is unset" "$out" "#40 claim stalled"

echo "Test: KU-19b workaround — raise SPRINTBIAS_STALL_MIN for plan check"
out=$(check env SPRINTBIAS_STALL_MIN=10000000 bash docs/sprintbias/scripts/plan-check.sh)
assert_lacks "raised stall window: no stalled claim" "$out" "#40 claim stalled"
out=$(check env SPRINTBIAS_STALL_MIN=10000000 ./sprint.sh plan check)
assert_lacks "raised window passes through ./sprint.sh plan check" "$out" "#40 claim stalled"
out=$(check env SPRINTBIAS_STALL_MIN=10000000 ./sprint.sh status)
assert_lacks "raised window passes through ./sprint.sh status" "$out" "#40 claim stalled"
out=$(check env SPRINTBIAS_STALL_MIN=1d bash docs/sprintbias/scripts/plan-check.sh)
assert_contains "malformed window falls back to 15 (still stalled)" "$out" "#40 claim stalled"

echo "Test: KU-19b workaround — the member saves its task file"
f=$(ls "$T"/docs/tasks/doing/40-*.md)
echo "- working (Grok member)" >> "$f"
out=$(check bash docs/sprintbias/scripts/plan-check.sh)
assert_lacks "fresh save: no stalled claim" "$out" "#40 claim stalled"
touch -t 202601010000 "$f"

echo "Test: a Claude Code session of the same name holds the claim"
sleep 300 & holder=$!
printf '{"pid":%s,"cwd":"%s","kind":"interactive","name":"runner","status":"busy"}\n' \
    "$holder" "$(cd "$T" && pwd -P)" > "$T/home/.claude/sessions/$holder.json"
out=$(check bash docs/sprintbias/scripts/plan-check.sh)
assert_lacks "live Claude session: not stalled" "$out" "#40 claim stalled"

echo ""
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
