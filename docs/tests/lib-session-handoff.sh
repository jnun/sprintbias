#!/usr/bin/env bash
# lib-session-handoff.sh — shared setup for test-session-handoff.sh and
# test-session-handoff-off.sh: counters and asserts, a board with the stub
# claude (a transcript in Claude Code's shape, then the --settings hook as a
# PostToolUse event), task / reset / sb / logs. Source it after
# set -euo pipefail. Dev-only (does not ship).
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()     { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3')"; fi; }
has_not() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (did not expect '$3')"; else ok "$1"; fi; }

if ! command -v python3 >/dev/null 2>&1; then
    echo "  SKIP: python3 not installed"
    echo ""; echo "Results: 0 passed, 0 failed"; exit 0
fi

# ── Stub claude ──────────────────────────────────────────────────────
# Tokens: STUB_TOKENS_<task id> (the id from "docs/tasks/.../<id>-" in the
# prompt), else STUB_TOKENS. Logs to $STUB_OUT/<id or "run">-<pid>.
BIN="$TMP/bin"; mkdir -p "$BIN"
cat > "$BIN/claude" <<'STUB'
#!/usr/bin/env bash
all="$*"
id="$(printf '%s' "$all" | grep -oE 'docs/tasks/[a-z]+/[0-9]+-' | head -1 | grep -oE '[0-9]+' || true)"
eval "tokens=\${STUB_TOKENS_${id:-x}:-\${STUB_TOKENS:-0}}"
log="$STUB_OUT/${id:-run}-$$"
t="$STUB_OUT/transcript-$$.jsonl"
printf '{"type":"summary"}\n{"type":"assistant","message":{"model":"m","usage":{"input_tokens":%s,"cache_read_input_tokens":0}}}\n' "$tokens" > "$t"
cmd=$(python3 -c 'import json,sys;a=sys.argv[1:];print(json.loads(a[a.index("--settings")+1])["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "$@" 2>/dev/null || true)
{
  echo "started"
  for a in "$@"; do case "$a" in --settings) echo "flag: settings" ;; --handoff) echo "flag: handoff" ;; esac; done
  if [ -z "$cmd" ]; then echo "no hook"; else
    echo "mark: $(python3 -c 'import shlex,sys;print(shlex.split(sys.argv[1])[2])' "$cmd")"
    ev() { printf '{"hook_event_name":"PostToolUse","session_id":"s%s","transcript_path":"%s"%s}' "$$" "$t" "$1"; }
    sleep "${STUB_PAUSE:-0}"
    echo "sub hook: [$(ev ',"agent_id":"a1"' | sh -c "$cmd")]"
    echo "main hook: [$(ev '' | sh -c "$cmd")]"
    echo "again hook: [$(ev '' | sh -c "$cmd")]"
  fi
} > "$log" 2>&1
# STUB_LAND=1: the worker finishes its task (## Completed with a proof line, a
# REVIEW result), so a work run is one session, not a resume and a second round.
f="$(printf '%s' "$all" | grep -oE 'docs/tasks/[a-z]+/[0-9]+-[A-Za-z0-9-]+\.md' | head -1 || true)"
if [ -n "${STUB_LAND:-}" ] && [ -n "$f" ] && [ -f "$f" ]; then
  printf '\n## Completed\n\n**Proof**: 2026-11-16 · true · pass\n' >> "$f"
  . "$STUB_LIB" --stub; stub_result REVIEW "did it"; exit 0
fi
. "$STUB_LIB" --stub; stub_result --raw "VERDICT: PASS"
STUB
chmod +x "$BIN/claude"

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp" "$B/docs/plans"
cp -R "$SB_SRC/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q && echo 'echo hi' > app.sh)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_BREAK SPRINTBIAS_PROVIDER \
    CLAUDECODE CLAUDE_CODE_SESSION_ID CURSOR_TRACE_ID CURSOR_SESSION_ID GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT \
    CREW_HANDOFF_TOKENS
export NO_COLOR=1 STUB_OUT="$TMP/out"
mkdir -p "$STUB_OUT"

task() { # task ID FOLDER
    {
        printf '# Task %s: Thing %s\n\n**Depends on**: none\n**Tests**: none\n\n## Problem\n\nX\n\n' "$1" "$1"
        printf '## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n'
        # A review/ task carries what it changed, so the breaker has a scope.
        if [ "$2" = review ]; then printf '\n## Completed\n\n### Files changed\n- app.sh\n\n**Proof**: 2026-11-16 · true · pass\n'; fi
    } > "$B/docs/tasks/$2/$1-thing-$1.md"
}
reset() { rm -f "$B"/docs/tasks/*/*.md "$STUB_OUT"/*; }
sb() { # sb ENV... -- COMMAND ARGS: run ./sprint.sh in the board with the stub
    local -a env=()
    while [ "$1" != "--" ]; do env+=("$1"); shift; done; shift
    (cd "$B" && env PATH="$BIN:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_STREAM=0 ${env[@]+"${env[@]}"} \
        bash ./sprint.sh "$@" </dev/null >"$TMP/run.out" 2>&1 || true)
}
logs() { cat "$STUB_OUT"/"$1"-* 2>/dev/null || true; }
