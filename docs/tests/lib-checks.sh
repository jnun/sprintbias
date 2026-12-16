#!/usr/bin/env bash
# lib-checks.sh — shared setup for test-checks.sh and test-checks-work.sh:
# counters and asserts, a sandbox with framework guides, task folders and a
# stub CLI (setup), add_task, guide, checks, run_exec and calls. Source it
# after set -euo pipefail. Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL, PROMOTE and TAB are read by the caller
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$SB_SRC/docs/sprintbias/scripts/work.sh"
PROMOTE="$SB_SRC/docs/sprintbias/scripts/ship.sh"
# shellcheck source=/dev/null
source "$SB_SRC/docs/sprintbias/lib.sh"
TAB=$'\t'

assert_eq() {
    if [ "$2" = "$3" ]; then echo "  PASS: $1"; PASS=$((PASS + 1))
    else echo "  FAIL: $1"; echo "    expected: $(printf '%q' "$3")"; echo "    got:      $(printf '%q' "$2")"; FAIL=$((FAIL + 1)); fi
}
assert_contains() {
    if grep -qF -- "$3" <<<"$2"; then echo "  PASS: $1"; PASS=$((PASS + 1))
    else echo "  FAIL: $1 (expected to contain '$3')"; FAIL=$((FAIL + 1)); fi
}
assert_missing() {
    if grep -qF -- "$3" <<<"$2"; then echo "  FAIL: $1 (did not expect '$3')"; FAIL=$((FAIL + 1))
    else echo "  PASS: $1"; PASS=$((PASS + 1)); fi
}
assert_true() {
    local desc="$1"; shift
    if "$@"; then echo "  PASS: $desc"; PASS=$((PASS + 1))
    else echo "  FAIL: $desc"; FAIL=$((FAIL + 1)); fi
}

SANDBOX=""
trap '[ -n "$SANDBOX" ] && rm -rf "$SANDBOX"' EXIT

# A fresh sandbox with framework guides, task folders and a stub CLI. The stub
# writes ## Completed (with proof) on the first call; on a repair call (its
# prompt names failing checks) it creates fixed.txt when STUB_FIX=1. It counts
# its calls in docs/tmp/stub-calls.
setup() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} \
        "$SANDBOX/docs/tmp" "$SANDBOX/docs/sprintbias/guides"
    # Fix-task filing runs create-task.sh: it needs the counter and template.
    printf 'TASK_ID=0\n' > "$SANDBOX/docs/sprintbias.state"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/.TEMPLATE-task.md"
    STUB="$SANDBOX/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
echo x >> docs/tmp/stub-calls
printf '%s' "$prompt" > docs/tmp/stub-prompt.txt
case "$prompt" in *"The project's checks fail"*)
  [ "${STUB_FIX:-0}" = 1 ] && touch fixed.txt ;; esac
for f in docs/tasks/doing/*.md; do
  [ -f "$f" ] || continue
  grep -q '^## Completed' "$f" && continue
  printf '\n## Completed\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' >> "$f"
  [ "${STUB_MOVE:-0}" = 1 ] && mv "$f" docs/tasks/review/
done
. "$STUB_LIB" --stub; case "$prompt" in *"REVIEW, DECISION"*) stub_end REVIEW ;; esac; stub_end
STUBEOF
    chmod +x "$STUB"
}

add_task() {  # id [folder]
    printf '# Task %s: Work %s\n\n**Tests**: t.sh\n\nDo it.\n\n## Questions\n\n**Status: READY**\n' "$1" "$1" \
        > "$SANDBOX/docs/tasks/${2:-next}/$1-work.md"
}

guide() {  # name content
    printf '%s' "$2" > "$SANDBOX/docs/sprintbias/guides/$1"
}

checks() { (cd "$SANDBOX" && sprintbias_policy_checks 2>"$SANDBOX/err.txt"); }

run_exec() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 SPRINTBIAS_BREAK=off \
        bash "$WORK" "$@" 2>&1) || true
}

calls() { [ -f "$SANDBOX/docs/tmp/stub-calls" ] && wc -l < "$SANDBOX/docs/tmp/stub-calls" | tr -d ' ' || echo 0; }
