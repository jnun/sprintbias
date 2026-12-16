#!/usr/bin/env bash
# lib-edge-cases.sh — shared setup for the edge-case and breaker tests
# (test-edge-cases.sh, test-edge-cases-signoff.sh, test-edge-cases-caps.sh):
# counters and asserts, lib.sh plus ship.sh's edge helpers, the old fragment
# and policy-line texts, and setup (a sandbox project with the framework, one
# READY task 100 in next/, and a stub CLI), run_exec, run_emit and prompts.
# Source it after set -euo pipefail and lib-work-stub.sh --stub (the stub
# reads STUB_LIB). Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL, FRAG_HEAD, POLICY and STUB are read by the caller
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$SB_SRC/docs/sprintbias"
# shellcheck source=/dev/null
source "$SRC/lib.sh"
for _fn in sprintbias_lift_edges sprintbias_add_known_edge sprintbias_edge_text; do
    _p="/^$_fn() {/,/^}/p"; eval "$(sed -n "$_p" "$SRC/scripts/ship.sh")"
done

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
count_of() { grep -cF -- "$2" <<<"$1" || true; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

# The old edge-case fragment and the test policy pointer that replaced it.
FRAG_HEAD="Edge cases to test:"
POLICY='We test by `docs/sprintbias/guides/test.md`'

SANDBOX=""
trap '[ -n "$SANDBOX" ] && rm -rf "$SANDBOX"' EXIT

# A sandbox project with the framework, one READY task 100 in next/, and a
# stub CLI. The stub appends every prompt to docs/tmp/prompts.log. As the
# worker it lands the task with a proof line (STUB_MOVE=1 also moves it to
# review/ itself, as a real worker does); as the breaker (STUB_BREAK):
#   fix (default) — adds a **Breaker** line
#   unfixed       — logs a failure and removes the **Proof** line
setup() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp" "$SANDBOX/docs/plans"
    cp -R "$SRC" "$SANDBOX/docs/sprintbias"
    rm -f "$SANDBOX/docs/sprintbias.local.conf" "$SANDBOX/docs/project.md"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/"
    printf '# Task 100: Import contacts\n\nDo the thing.\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Questions\n\n**Status: READY**\n' \
        > "$SANDBOX/docs/tasks/next/100-import.md"
    STUB="$SANDBOX/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt="" sys=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; --append-system-prompt) sys="$2"; shift 2 ;; *) shift ;; esac
done
printf '%s\n=====\n' "$prompt" >> docs/tmp/prompts.log
# The rules ride in the system prompt (#905): the step reads from both.
all="$prompt
$sys"
for f in docs/tasks/doing/*.md docs/tasks/review/*.md docs/tasks/done/*.md; do
  [ -f "$f" ] || continue
  case "$all" in
    *"You are the breaker"*)
      grep -qF "$f" <<<"$all" || continue
      [ "${STUB_BREAK:-fix}" = "crash" ] && exit 3
      if [ "${STUB_BREAK:-fix}" = "unfixed" ]; then
        grep -v '^\*\*Proof\*\*:' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
        printf '\n## Test log\n\n- bash t.sh — imports twice — duplicate rows\n' >> "$f"
      else
        printf '**Breaker**: 4 cases tried · 1 fixed · 0 filed\n' >> "$f"
res="CLEAN"
      fi ;;
    *"Test loop:"*)
      case "$f" in docs/tasks/doing/*) ;; *) continue ;; esac
      printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
      [ -n "${STUB_FILES:-}" ] && printf '\n### Files changed\n%s\n' "$STUB_FILES" >> "$f"
      if [ "${STUB_DECIDED:-0}" = "1" ]; then
        printf '\n## Notes\n\n- Decided: decimal hours (1.5h) stay out of scope, because they need a rounding rule; file a newtask if wanted.\n- Decided: duplicates on re-import are out of scope here; filed as task 2\n- Decided: trailing spaces are out of scope, because the parser trims; filed as #7\n' >> "$f"
      fi
res="REVIEW"
      # STUB_MOVE=1: land like a real worker — move to review/ itself.
      [ "${STUB_MOVE:-0}" = "1" ] && mv "$f" docs/tasks/review/ ;;
  esac
done
. "$STUB_LIB" --stub; if [ "${res:-}" = CLEAN ]; then stub_end --set "total_cost_usd=${STUB_COST:-0}" CLEAN "" cases=4 fixed=1 filed=0; fi
stub_end --set "total_cost_usd=${STUB_COST:-0}" ${res:-}
STUBEOF
    chmod +x "$STUB"
}

run_exec() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
        bash docs/sprintbias/scripts/work.sh "$@" 2>&1) || true
}
run_emit() {
    local provider="$1"; shift
    (cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$provider" NO_COLOR=1 \
        bash docs/sprintbias/scripts/work.sh "$@" 2>&1) || true
}
prompts() { cat "$SANDBOX/docs/tmp/prompts.log" 2>/dev/null || true; }
