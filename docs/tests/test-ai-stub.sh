#!/usr/bin/env bash
# test-ai-stub.sh — the one shared AI stub (lib-work-stub.sh, #778).
# Guards that every session result line a test fakes comes from the shared
# stub, so a change to the result contract (build.md ## Session result) is a
# one-file edit; proves the stub loads without a board; and reads each step's
# result through sprintbias_session_result as the verdict and fields build.md
# documents.
# Dev-only (does not ship).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
T="$ROOT/docs/tests"
PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
eq()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', want '$3')"; fi; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

echo "=== the guard: one file writes session result lines ==="
# A result line opens with {"type":"result" (escaped quotes and spaces count).
# The shared stub writes them; the two reader tests build them as reader input.
pat='\{ *\\?["'"'"']type\\?["'"'"'] *: *\\?["'"'"']result\\?["'"'"']'
others="$(grep -rlE "$pat" "$T" | sed "s|^$T/||" | sort \
    | grep -vxE 'lib-work-stub\.sh|test-run-interpret\.sh|test-session-result\.sh|test-ai-stub\.sh' || true)"
if [ -z "$others" ]; then ok "no other file under docs/tests/ writes a result line"
else bad "these files write their own result line; print it with stub_result from lib-work-stub.sh:"
    printf '%s\n' "$others" | sed 's/^/      /'; fi
grep -qE "$pat" "$T/lib-work-stub.sh" && ok "the shared stub writes the result line" || bad "the shared stub writes the result line"
# The guard's pattern sees each way a result line was written before (#778).
for s in '{"type":"result","subtype":"success"}' '{\"type\":\"result\"}' '{"type": "result"}' "json.dumps({'type': 'result'})"; do
    printf '%s\n' "$s" | grep -qE "$pat" && ok "the guard catches: $s" || bad "the guard catches: $s"
done
printf '%s\n' '"$mid" != *"\"type\":\"result\""*' | grep -qE "$pat" && bad "a reader's assert is not a writer" || ok "a reader's assert is not a writer"
# Each test that fakes an AI step loads the shared stub.
for t in test-checks test-consequences test-dep-work test-edge-cases test-fast test-files-only \
         test-finish-rule lib-live-progress test-next-action test-person-only test-plan-lifecycle \
         test-policy test-proof test-proof-route lib-work-landing lib-work-resume \
         test-help-resolve test-run-journal lib-session-handoff lib-work-pipeline; do
    grep -q 'lib-work-stub\.sh' "$T/$t.sh" && ok "$t loads the shared stub" || bad "$t loads the shared stub"
done

echo "=== the stub loads without a board ==="
out="$( (cd "$TMP" && . "$T/lib-work-stub.sh" --stub && declare -F stub_result stub_end stub_cli \
    && printf 'lib=%s B=%s PASS=%s\n' "$STUB_LIB" "${B:-}" "${PASS:-}") )"
case "$out" in *"lib=$T/lib-work-stub.sh B= PASS="*) ok "--stub loads stub_result, stub_end, stub_cli and STUB_LIB" ;;
    *) bad "--stub loads the helpers alone (got: $out)" ;; esac
eq "--stub builds nothing in the folder" "$(ls -A "$TMP")" ""
. "$T/lib-work-stub.sh" --stub
eq "STUB_LIB is exported to a fake CLI" "$(bash -c 'printf %s "$STUB_LIB"')" "$T/lib-work-stub.sh"
eq "stub_result defaults to a bare success" "$(stub_result)" \
    '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}'
eq "stub_result --error marks the subtype and is_error" \
    "$(stub_result --error error_max_turns --set num_turns=9 --drop duration_ms)" \
    '{"type":"result","subtype":"error_max_turns","num_turns":9,"total_cost_usd":0,"is_error":true}'

echo "=== each step's result reads as build.md documents ==="
S="$TMP/sb"
mkdir -p "$S/docs/tasks"/{doing,review} "$S/src" && cd "$S"
printf '# Task 5: Thing\n\n## Questions\n\n**Status: NEEDS INPUT**\n' > docs/tasks/doing/5-thing.md
stub_cli "$TMP/cli"
# step PROMPT TOKENS FIELD... -> "verdict|summary|fields" as the reader sees the
# stub's output for PROMPT.
step() {
    local p="$1"; shift
    "$TMP/cli" -p "$p" > "$TMP/log" 2>/dev/null || true
    (SPRINTBIAS_CLI=claude bash -c '
        source "$0/docs/sprintbias/lib.sh"
        sprintbias_interpret_run "$1"; shift
        sprintbias_session_result "$@"
        printf "%s|%s|%s" "$SPRINTBIAS_RESULT_VERDICT" "$SPRINTBIAS_RESULT_SUMMARY" "${SPRINTBIAS_RESULT_FIELDS[*]:-}"' \
        "$ROOT" "$TMP/log" "$@")
}
eq "gate: READY" "$(step 'The task file is at: docs/tasks/doing/5-thing.md — read it first.' 'READY|BLOCKED|COMPLETE')" "READY||"
grep -q '^\*\*Status: READY\*\*$' docs/tasks/doing/5-thing.md && ok "gate: stamps the task READY" || bad "gate: stamps the task READY"
eq "gate: COMPLETE" "$(STUB_GATE=COMPLETE step 'The task file is at: docs/tasks/doing/5-thing.md — read it first.' 'READY|BLOCKED|COMPLETE')" "COMPLETE||"
eq "worker: REVIEW once ## Completed is written" "$(step 'Task file: docs/tasks/doing/5-thing.md' 'REVIEW|DECISION')" "REVIEW|did it|"
grep -q '^## Completed' docs/tasks/doing/5-thing.md && ok "worker: writes ## Completed" || bad "worker: writes ## Completed"
eq "worker: DECISION through a hook" "$(printf 'stub_end DECISION "Which vendor, A or B?"\n' > "$TMP/hook"
    STUB_HOOK="$TMP/hook" step 'Task file: docs/tasks/doing/5-thing.md' 'REVIEW|DECISION')" "DECISION|Which vendor, A or B?|"
eq "worker: a failed run is no verdict" "$(STUB_FAIL_6=1 step 'Task file: docs/tasks/doing/6-other.md' 'REVIEW|DECISION')" "||"
eq "breaker: CLEAN with cases, fixed, filed" \
    "$(step $'You are the breaker\nTask file: docs/tasks/doing/5-thing.md' 'CLEAN|FIXED|FILED' cases fixed filed)" "CLEAN||1 0 0"
eq "done check: DONE with unmet" "$(STUB_UNMET='#3' step 'Answer with "unmet" listing open items' 'DONE|OPEN' unmet)" "DONE||#3"
cd "$ROOT"

echo "=== exec: the child CLI starts as a fresh session (#852) ==="
# Guards that SPRINTBIAS_MODE=exec is the one setting an agent needs: the
# launch point strips every agent-session marker from the child CLI, the
# calling shell keeps them, and the provider's globals reach the caller.
MARKERS="CLAUDECODE CLAUDE_CODE_SESSION_ID CLAUDE_CODE_ENTRYPOINT CURSOR_TRACE_ID CURSOR_SESSION_ID GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT"
marked=(); for v in $MARKERS; do marked+=("$v=parent value"); done
# leaked FILE -> the markers FILE (a recorded env) still holds
leaked() { local v l=""; for v in $MARKERS; do grep -q "^$v=" "$1" 2>/dev/null && l="$l $v"; done; printf '%s' "${l# }"; }
printf '#!/usr/bin/env bash\nenv > "%s"\n. "$STUB_LIB" --stub\nstub_result --error error_max_turns --set session_id=\\"s-1\\"\n' \
    "$TMP/child.env" > "$TMP/envcli"
chmod +x "$TMP/envcli"
# launch FN -> "rc|stop|session|leaked|kept": FN run with every marker set
launch() {
    rm -f "$TMP/child.env"
    env "${marked[@]}" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_STREAM=0 bash -c '
        source "$0/docs/sprintbias/lib.sh"; SPRINTBIAS_CLI="$1"
        sprintbias_interactive_ok() { return 0; }
        rc=0; "$2" -p hi >/dev/null 2>&1 || rc=$?
        kept=1; for v in $3; do [ "${!v:-}" = "parent value" ] || kept=0; done
        sprintbias_in_agent_session && agent=1 || agent=0
        printf "%s|%s|%s|%s|%s" "$rc" "$SPRINTBIAS_EXEC_STOP" "$SPRINTBIAS_EXEC_SESSION" "$kept" "$agent"' \
        "$ROOT" "$TMP/envcli" "$1" "$MARKERS"
}
r="$(launch sprintbias_run)"
[ -s "$TMP/child.env" ] && ok "sprintbias_run: the stub CLI ran" || bad "sprintbias_run: the stub CLI ran"
eq "sprintbias_run: no marker reaches the child" "$(leaked "$TMP/child.env")" ""
eq "sprintbias_run: rc, stop and session reach the caller; the caller keeps its markers" "$r" "1|max_turns|s-1|1|1"
r="$(launch sprintbias_run_interactive)"
[ -s "$TMP/child.env" ] && ok "sprintbias_run_interactive: the stub CLI ran" || bad "sprintbias_run_interactive: the stub CLI ran"
eq "sprintbias_run_interactive: no marker reaches the child" "$(leaked "$TMP/child.env")" ""
eq "sprintbias_run_interactive: rc returns; the caller keeps its markers" "${r%%|*}|${r#*|*|*|}" "0|1|1"

echo "=== exec: ./sprint.sh work from an agent session (#852) ==="
# Guards the real path: one READY task, the three Claude Code markers set, and
# SPRINTBIAS_MODE=exec alone runs the CLI headless.
W="$TMP/w"
mkdir -p "$W/docs/sprintbias" "$W/docs/tasks"/{backlog,next,doing,review,done,blocked} "$W/docs/tmp"
cp -R "$SB_SRC/docs/sprintbias/." "$W/docs/sprintbias/"; cp "$SB_SRC/sprint.sh" "$W/"
rm -f "$W/docs/sprintbias.local.conf"; (cd "$W" && git init -q)
printf '# Task 1: Thing\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' > "$W/docs/tasks/next/1-thing.md"
printf 'env > "%s"\n' "$TMP/work.env" > "$TMP/envhook"
stub_cli "$TMP/wcli" "$TMP/envhook"
out="$(cd "$W" && env -u CURSOR_TRACE_ID -u CURSOR_SESSION_ID -u GROK_AGENT -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    CLAUDECODE=1 CLAUDE_CODE_SESSION_ID=s-0 CLAUDE_CODE_ENTRYPOINT=cli NO_COLOR=1 \
    SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/wcli" SPRINTBIAS_ATTEMPT_TIMEOUT=0 SPRINTBIAS_RETRIES=0 \
    SPRINTBIAS_PROGRESS_SECS=0 ./sprint.sh work </dev/null 2>&1 || true)"
[ -s "$TMP/work.env" ] && ok "work: the stub CLI ran" || bad "work: the stub CLI ran (output: ${out:0:300})"
case "$out" in *"Emit mode"*) bad "work: no emit banner" ;; *) ok "work: no emit banner" ;; esac
eq "work: no marker reaches the CLI" "$(leaked "$TMP/work.env")" ""

echo "=== the guard: every AI launch goes through the provider profiles ==="
# A "$SPRINTBIAS_CLI" in command position outside docs/sprintbias/cli/ would
# start a CLI with the parent's markers. `command -v` checks, messages and the grok
# models listing (no AI session) are the allowed uses.
launches="$(grep -rnE '(^|[;&|({]|then|do|else|&&|\|\|)[[:space:]]*"?\$\{?SPRINTBIAS_CLI\}?"?[[:space:]]' \
    "$SB_SRC/docs/sprintbias/scripts" "$SB_SRC/docs/sprintbias/lib.sh" | grep -vE 'command -v|"\$SPRINTBIAS_CLI" models|^[^:]*:[0-9]+:[[:space:]]*(echo|printf) ' || true)"
if [ -z "$launches" ]; then ok "no direct CLI launch in scripts/ or lib.sh"
else bad "these lines launch the CLI outside _sprintbias_session:"; printf '%s\n' "$launches" | sed 's/^/      /'; fi
printf '  "$SPRINTBIAS_CLI" -p hi\n' | grep -qE '(^|[;&|({]|then|do|else|&&|\|\|)[[:space:]]*"?\$\{?SPRINTBIAS_CLI\}?"?[[:space:]]' \
    && ok "the guard catches a direct launch" || bad "the guard catches a direct launch"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
