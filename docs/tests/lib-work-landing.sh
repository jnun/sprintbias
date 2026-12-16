#!/usr/bin/env bash
# lib-work-landing.sh — shared setup for the test-work-landing*.sh scripts:
# counters and asserts, a sandbox board with its own stub CLI (setup), task /
# run_work / calls / where / mktests, guide (one policy rule with a Check:
# line), left / bg_seen (what a run left behind, and whether ps can see it),
# and claude_stub / run_claude (the Claude profile). Source it after
# set -euo pipefail. Dev-only (does not ship).

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$SB_SRC/docs/sprintbias/scripts/work.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

SANDBOX=""
BG="sbt629-$$"   # marker in every background child the stub starts (test 6)
cleanup() {
    pkill -KILL -f "$BG" 2>/dev/null || true
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    return 0
}
trap cleanup EXIT

# left — every process still carrying this script's background mark ($BG).
left() { pgrep -fl "$BG" 2>/dev/null | grep -v pgrep || true; }
# bg_seen — 0 when ps shows python3's environment. macOS shows a process's
# environment (the run mark) for every program but Apple's own; the stub's
# children are python3, so check that one is shown.
bg_seen() {
    [ -r /proc/self/environ ] && return 0
    SBT629_PROBE=1 python3 -c 'import time; time.sleep(5)' & local p=$!
    sleep 0.3
    local seen=1
    ps -E -ww -o command= -p "$p" 2>/dev/null | grep -q 'SBT629_PROBE=1' && seen=0
    { kill "$p"; wait "$p"; } 2>/dev/null || true
    return "$seen"
}

# setup — an empty board and a stub CLI. The stub logs each task id it is
# asked to work (in order) and finishes it per STUB_<id> (default done):
#   done   — ## Completed with a proof line
#   silent — ends clean, writes nothing
#   stray / strayfix / strayok — leaves a new scratch.sh (see the case below)
#   proven — ## Completed with a proof line, then moves itself to review/
#   fixproof — done; the proof repair round makes docs/tests/t-fail.sh pass
#   ticked / open — ## Done when all ticked (or one open) and ## Completed, no proof line
# Each worker call saves its prompt to docs/tmp/stub-prompt-<id>-<call number>.
# STUB_RES is the raw result text (default: REVIEW once ## Completed is written,
# DECISION once a decision ## Outcome is, else none).
#   crash  — exits 3
#   slow   — backdates its own file, then takes 3 s (a task this run holds)
#   hang   — waits 60 s in the foreground (a session Ctrl-C stops)
# STUB_TOOL=SECS runs a tool command that leaves `/bin/sleep SECS` behind (test 6).
# STUB_BG=MARK first starts three 120 s background children whose arguments
# carry MARK: one plain, one that ignores TERM, one in its own session (the
# way a CLI's tool shell detaches), in the worker's call or, with
# STUB_BG_IN=break, in the breaker's. A breaker call writes a **Breaker**:
# line and ends clean; STUB_BREAK=crash makes it exit 3 instead, exit:N exit N.
setup() {
    cleanup
    SANDBOX=$(mktemp -d)
    # This machine's config.local (FAST, model pins) must not reach work.sh.
    unset SPRINTBIAS_FAST
    # Each case is an outermost run: a run this suite itself runs inside
    # (a worker's proof) must not hand it its saved prefix.
    unset SPRINTBIAS_USER_SHELL_PREFIX
    export SPRINTBIAS_CONFIG_LOCAL_FILE="$SANDBOX/no-config.local"
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,backlog,done} "$SANDBOX/docs/tmp"
    cat > "$SANDBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
f="${f#Task file: }"
id="$(basename "$f")"; id="${id%%-*}"
case "$prompt" in
  *"You are the breaker"*) call=break ;;
  *) call=work ;;
esac
if [ -n "${STUB_BG:-}" ] && [ "$call" = "${STUB_BG_IN:-work}" ]; then
  python3 -c 'import time; time.sleep(120)' "$STUB_BG-plain" </dev/null >/dev/null 2>&1 &
  python3 -c 'import signal, time; signal.signal(signal.SIGTERM, signal.SIG_IGN); time.sleep(120)' \
    "$STUB_BG-noterm" </dev/null >/dev/null 2>&1 &
  python3 -c 'import os, time
if os.fork() == 0:
    os.setsid(); time.sleep(120)' "$STUB_BG-session" </dev/null >/dev/null 2>&1
  : > docs/tmp/stub-bg-ready
fi
# STUB_TOOL=SECS runs one tool command the way Claude Code does: a shell that
# leads its own session, started through CLAUDE_CODE_SHELL_PREFIX when set,
# backgrounds `/bin/sleep SECS` (an Apple binary on macOS) and exits.
if [ -n "${STUB_TOOL:-}" ] && [ "$call" = work ]; then
  # shellcheck disable=SC2086
  python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' \
    ${CLAUDE_CODE_SHELL_PREFIX:-/bin/bash -c} "/bin/sleep $STUB_TOOL </dev/null >/dev/null 2>&1 &" \
    </dev/null >/dev/null 2>&1
fi
if [ "$call" = break ]; then
  case "${STUB_BREAK:-}" in crash) exit 3 ;; exit:*) exit "${STUB_BREAK#exit:}" ;; esac
  [ -f "$f" ] && printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed · 2026-10-10 · nothing broke\n' >> "$f"
  . "$STUB_LIB" --stub; stub_end CLEAN "" cases=1 fixed=0 filed=0
  exit 0
fi
echo "$id $f" >> docs/tmp/stub-calls
# The scratch folder the harness handed this session, when it exists (#885).
[ -n "${SPRINTBIAS_SCRATCH:-}" ] && [ -d "$SPRINTBIAS_SCRATCH" ] && echo "$id $SPRINTBIAS_SCRATCH" >> docs/tmp/stub-scratch
grep -F 'Throwaway files go in' <<<"$prompt" >> docs/tmp/stub-prompt || true
printf '%s' "$prompt" > "docs/tmp/stub-prompt-$id-$(wc -l < docs/tmp/stub-calls | tr -d ' ')"
case "$(eval "printf '%s' \"\${STUB_$id:-done}\"")" in
  done)   printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  crash)  exit 3 ;;
  hang)   python3 -c 'import time; time.sleep(60)' "${STUB_BG:-sbt629}-fg" ;;
  # barehang — ## Completed with no proof line, then hangs (a WORK_TIMEOUT stop).
  barehang) printf '\n## Completed\n\n**Summary**: built it.\n' >> "$f"
            python3 -c 'import time; time.sleep(60)' "${STUB_BG:-sbt629}-fg" ;;
  slow)   touch -t 202601010000 "$f"; sleep 3; printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  # files — ## Completed with a Files changed list and a proof line.
  files)  : > t.sh; printf '\n## Completed\n\n### Files changed\nt.sh\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  # list — ## Completed with a ### Files changed list naming STUB_LIST (#774).
  list)   printf '\n## Completed\n\n### Files changed\n' >> "$f"
          for p in $STUB_LIST; do printf -- '- %s\n' "$p" >> "$f"; done
          printf '\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  silent) ;;
  # fixproof — done; on the proof repair round, makes docs/tests/t-fail.sh pass (#888).
  fixproof) case "$prompt" in
              *"The harness ran this task's **Tests**"*) printf '#!/usr/bin/env bash\nexit 0\n' > docs/tests/t-fail.sh ;;
              *) printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
            esac ;;
  # ticked / open — ## Done when (one item ticked, or one left open) and
  # ## Completed with no proof line (#888); pair with STUB_RES="" for no result.
  ticked) printf '\n## Done when (automated)\n\n- [x] it works\n\n## Completed\n\n**Summary**: built it.\n' >> "$f" ;;
  open)   printf '\n## Done when (automated)\n\n- [x] it works\n- [ ] it is fast\n\n## Completed\n\n**Summary**: built it.\n' >> "$f" ;;
  # stray — leaves an unnamed scratch.sh in the tree each call; strayfix moves
  # it to $SPRINTBIAS_SCRATCH on the repair round; strayok names it (#885).
  stray)  : > scratch.sh; printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  strayfix) case "$prompt" in
              *"You added files"*) mv scratch.sh "$SPRINTBIAS_SCRATCH/" ;;
              *) : > scratch.sh; printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
            esac ;;
  strayok) : > scratch.sh; printf '\n## Completed\n\n### Files changed\n- scratch.sh\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  proven) printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"; mv "$f" docs/tasks/review/ ;;
  # decision — the worker meets a call only the person can make (task 715).
  decision) printf '\n## Outcome\n**Result**: decision\n**Reason**: Which vendor, A or B?\n' >> "$f" ;;
  # newproblem — files a new problem to backlog/ while working, then lands.
  newproblem) printf '# Task 801: Login times out on slow links\n\n**From plan**: 3\n\n## Problem\n\nX\n' > docs/tasks/backlog/801-login-times-out.md
              printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  # bare:N — ## Completed with no proof line (work's proof runs its **Tests**),
  # then exit N.
  bare:*)  printf '\n## Completed\n\n**Summary**: built it.\n' >> "$f"; brc="${STUB_200#*:}" ;;
esac
# STUB_CMDS_<id> — the session's shell commands, one per line, written to the
# log as Claude tool_use events named Bash (#891); "plain" writes plain text
# lines with no tool events.
cmds="$(eval "printf '%s' \"\${STUB_CMDS_$id:-}\"")"
if [ "$cmds" = plain ]; then printf 'ran the tests\nall good\n'
elif [ -n "$cmds" ]; then
  python3 -c 'import json, sys
for i, c in enumerate(l for l in sys.argv[1].split("\n") if l):
    print(json.dumps({"type": "assistant", "message": {"content": [
        {"type": "tool_use", "id": "toolu_%d" % i, "name": "Bash", "input": {"command": c}}]}}))' "$cmds"
fi
# The JSON result: STUB_RES (the raw result text) when set; else REVIEW once
# ## Completed is written, DECISION once a decision ## Outcome is.
if [ -z "${STUB_RES+x}" ]; then
  STUB_RES=""
  if grep -qs '^## Completed' "$f"; then STUB_RES=$'```json\n{"verdict": "REVIEW", "summary": "did it"}\n```'
  elif grep -qs '^\*\*Result\*\*: decision' "$f"; then STUB_RES=$'```json\n{"verdict": "DECISION", "summary": "Which vendor, A or B?"}\n```'; fi
fi
. "$STUB_LIB" --stub; stub_result --raw "$STUB_RES"
exit "${brc:-0}"
STUBEOF
    chmod +x "$SANDBOX/stub-cli"
}
task() {  # DIR ID [OUTCOME_RESULT]
    local f="$SANDBOX/docs/tasks/$1/$2-item.md"
    printf '# Task %s: Item %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$2" "$2" > "$f"
    [ -z "${3:-}" ] || printf '\n## Outcome\n**Result**: %s\n**Reason**: earlier run\n**At**: 2026-10-01\n' "$3" >> "$f"
}
run_work() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_BREAK="${T_BREAK:-off}" bash "$WORK" "$@" 2>&1) || true
}
calls() { cat "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
where() {  # ID -> the folder its file sits in
    local d
    for d in next doing review backlog done; do
        [ -f "$SANDBOX/docs/tasks/$d/$1-item.md" ] && { printf '%s' "$d"; return; }
    done
}

mktests() {  # a passing and a failing test script under the sandbox test root
    mkdir -p "$SANDBOX/docs/tests"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t-pass.sh"
    printf '#!/usr/bin/env bash\necho "boom: case 2 broke"\nexit 1\n' > "$SANDBOX/docs/tests/t-fail.sh"
}
guide() {  # CHECK_COMMAND -> one policy rule with that Check: line
    mkdir -p "$SANDBOX/docs/sprintbias/guides"
    printf '# Build\n\n- The change builds.\n  Check: `%s`\n' "$1" > "$SANDBOX/docs/sprintbias/guides/build.md"
}

# claude_stub — a stub named `claude` on PATH (so cli/claude.sh runs) that
# sends a session event, then per STUB_W: beat — one event a second for 6 s;
# gap — one event every 2 s for 6 s; quiet:N — silent for N s. A --resume
# call sends one event and finishes. Each call is logged to stub-calls.
claude_stub() {
    mkdir -p "$SANDBOX/bin"
    cat > "$SANDBOX/bin/claude" <<'STUBEOF'
#!/usr/bin/env bash
prompt="" resume=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; --resume) resume="$2"; shift 2 ;; *) shift ;; esac; done
ev() { printf '{"type":"%s","session_id":"5e55a0c1-0000","n":%s}\n' "$1" "$2"; }
if [ -n "$resume" ]; then
  echo "resume $resume" >> docs/tmp/stub-calls
  f="$(cat docs/tmp/stub-task)"
else
  f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
  f="${f#Task file: }"; printf '%s' "$f" > docs/tmp/stub-task
  echo "work $f" >> docs/tmp/stub-calls
  ev system 0
  case "${STUB_W:-beat}" in
    beat) for i in 1 2 3 4 5 6; do sleep 1; ev tool_progress "$i"; done ;;
    gap)  for i in 1 2 3; do sleep 2; ev tool_progress "$i"; done ;;
    quiet:*) python3 -c 'import sys, time; time.sleep(float(sys.argv[1]))' "${STUB_W#quiet:}" "$STUB_MARK" ;;
    # budget — the session spends its cap (task 715).
    budget) . "$STUB_LIB" --stub; STUB_RC=1 stub_end --error error_max_budget_usd --set total_cost_usd=1 --set 'session_id="5e55a0c1-0000"' ;;
  esac
fi
printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
. "$STUB_LIB" --stub; stub_end --set is_error=false --set 'session_id="5e55a0c1-0000"' REVIEW
STUBEOF
    chmod +x "$SANDBOX/bin/claude"
}
run_claude() {  # ENV… — work under the Claude profile with the stub
    (cd "$SANDBOX" && env PATH="$SANDBOX/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude \
        SPRINTBIAS_STREAM=0 SPRINTBIAS_RETRY_WAIT=0 SPRINTBIAS_PROGRESS_SECS=0 NO_COLOR=1 \
        SPRINTBIAS_BREAK=off STUB_MARK="${QM:-}" "$@" bash "$WORK" 2>&1) || true
}
