#!/usr/bin/env bash
# lib-live-progress.sh — shared setup for test-live-progress.sh and
# test-live-progress-pulse.sh: counters and check, a stub CLI that streams one
# tool step then pauses ($STUB), and a temp board with task and work. Source it
# first. Dev-only (does not ship).


set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# A stub CLI: one tool step, a pause, then the result.
STUB="$TMP/stub"
cat > "$STUB" <<'STUB'
#!/usr/bin/env bash
printf '{"type":"system","subtype":"init","model":"stub"}\n'
printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"app/src/CheckoutForm.tsx"}}]}}\n'
[ -n "${STUB_TEXT:-}" ] && printf '{"type":"assistant","message":{"content":[{"type":"text","text":"%s"}]}}\n' "$STUB_TEXT"
sleep "${STUB_PAUSE:-3}"
# STUB_COMPLETE: finish the task with ## Completed and no Proof line, so
# work's landing steps prove it (the task's Done when runs there).
if [ -n "${STUB_COMPLETE:-}" ]; then
  prompt=""; while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
  f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
  [ -n "$f" ] && printf '\n## Completed\n\n**Summary**: did it\n' >> "$f" && r=REVIEW
fi
. "$STUB_LIB" --stub; stub_end ${r:-}
STUB
chmod +x "$STUB"

# ── 4 & 5. work on a temp board ──────────────────────────────────────
B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp"
cp -R "$SB_SRC/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE
export NO_COLOR=1
task() {  # task ID [TEST] → a READY task in next/; TEST (a board script) is its Tests line
    printf '# Task %s: Thing %s\n\n**Tests**: %s\n\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] `%s`\n\n## Questions\n\n**Status: READY**\n' \
        "$1" "$1" "${2:-none}" "${2:+bash $2}" > "$B/docs/tasks/next/$1-thing-$1.md"
    sed -i.b 's/^- \[ \] ``$/- [ ] `true`/' "$B/docs/tasks/next/$1-thing-$1.md" && rm -f "$B/docs/tasks/next/$1-thing-$1.md.b"
}
work() {
    (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" STUB_PAUSE="${STUB_PAUSE:-1}" \
        SPRINTBIAS_ATTEMPT_TIMEOUT=0 BREAK=off \
        bash docs/sprintbias/scripts/work.sh "$@" </dev/null 2>&1 || true)
}
