#!/usr/bin/env bash
# lib-work-resume.sh — shared setup for test-work-resume.sh,
# test-work-resume-stall.sh and test-work-resume-stall-config.sh: counters and
# asserts, a sandbox board with its own stub CLI (setup), task / journal /
# run_work / run_pipe / calls / ncalls / where, and the mid-run stall fixtures
# (stall / mid / mkstall_lib). Source it after set -euo pipefail. Dev-only
# (does not ship).
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$SB_SRC/docs/sprintbias/scripts/work.sh"
PIPE="$SB_SRC/docs/sprintbias/scripts/pipeline.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

SANDBOX=""
LIVE=""
cleanup() {
    [ -n "$LIVE" ] && kill "$LIVE" 2>/dev/null || true
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    return 0
}
trap cleanup EXIT

# setup — an empty board and a stub CLI. The stub logs each task id it is
# asked to work (in order) and finishes it per STUB_<id> (default done):
#   done   — ## Completed with a proof line
#   silent — ends clean, writes nothing
#   crash  — exits 3
#   slow   — backdates its own file, then takes 3 s (a task this run holds)
# The wait cases (task 920) start a tool command the way Claude Code does
# (stub_tool) and save each prompt to docs/tmp/stub-prompt-<id>-<call>:
#   wait:SECS:RC — backgrounds a tool command that runs SECS s once this CLI
#            has exited, prints a tail line and exits RC, then ends with no
#            JSON result; a resume prompt that
#            names an exit code finishes the task (## Completed, no proof line)
#   waitall:SECS — the same, and every resume ends that way too; with
#            STUB_STAY=1 the CLI stays up after its result
#   waitonce:SECS — the first session waits; each later one ends with no JSON
#            result and nothing running
#   job:END — backgrounds a 60 s tool command, then ends END: done, crash or
#            hang (60 s in the foreground, after it writes docs/tmp/stub-hang)
#   fgjob  — one tool command in the foreground, then an end with no JSON result
# Each tool command carries $SBT in its text, so pgrep -f finds what is left.
SBT="sbt920-$$"
export SBT
setup() {
    cleanup
    SANDBOX=$(mktemp -d)
    # This machine's config.local (FAST, model pins) must not reach work.sh.
    unset SPRINTBIAS_FAST
    export SPRINTBIAS_CONFIG_LOCAL_FILE="$SANDBOX/no-config.local"
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp"
    cat > "$SANDBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
f="${f#Task file: }"
id="$(basename "$f")"; id="${id%%-*}"
echo "$id $f" >> docs/tmp/stub-calls
printf '%s' "$prompt" > "docs/tmp/stub-prompt-$id-$(wc -l < docs/tmp/stub-calls | tr -d ' ')"
# stub_tool CMD — one tool command as Claude Code runs it: through
# CLAUDE_CODE_SHELL_PREFIX, in a shell that leads its own session.
stub_tool() { python3 -c 'import os, sys; os.setsid(); os.execvp(sys.argv[1], sys.argv[1:])' "$CLAUDE_CODE_SHELL_PREFIX" "$1"; }
# tool_up — wait (5 s at most) until tool-shell.sh has written the command's
# group record, the event the run reads to find a command still running.
tool_up() {
  local _ f
  for _ in $(seq 1 50); do
    for f in ${SPRINTBIAS_RUN_GROUPS//:/ }; do grep -qsF ": $SBT" "$f" && return 0; done
    sleep 0.1
  done
}
mode="$(eval "printf '%s' \"\${STUB_$id:-done}\"")"
case "$mode" in
  wait:*|waitall:*|waitonce:*)
    a="${mode#*:}"; secs="${a%%:*}"; jrc="${a#*:}"; [ "$jrc" = "$a" ] && jrc=0
    if [ "${mode%%:*}" = wait ] && grep -q 'Exit code: ' <<<"$prompt"; then
      printf '\n## Completed\n\n**Summary**: built it after the wait.\n' >> "$f"
      . "$STUB_LIB" --stub; stub_end REVIEW
    fi
    # waitonce: after the wait, every session ends with no result and nothing running.
    if [ "${mode%%:*}" = waitonce ] && [ -f docs/tmp/stub-bg-ready ]; then . "$STUB_LIB" --stub; stub_end; fi
    # The command outlasts the session on an event: its SECS start once this CLI has exited.
    stub_tool ": $SBT; while kill -0 $$ 2>/dev/null; do sleep 0.1; done; sleep $secs; echo 'tests: 1 passed'; echo 'job tail $SBT'; exit $jrc" \
      </dev/null > "docs/tmp/job-out-$id" 2>&1 &
    tool_up; : > docs/tmp/stub-bg-ready
    . "$STUB_LIB" --stub; stub_result
    # STUB_STAY: the CLI stays up after its result (the run's result watch ends it).
    [ -z "${STUB_STAY:-}" ] || sleep 30
    exit 0 ;;
  job:*)
    stub_tool ": $SBT; sleep 60" </dev/null > "docs/tmp/job-out-$id" 2>&1 &
    tool_up; : > docs/tmp/stub-bg-ready
    case "${mode#job:}" in
      done)  printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"; . "$STUB_LIB" --stub; stub_end REVIEW ;;
      crash) exit 3 ;;
      hang)  : > docs/tmp/stub-hang; sleep 60; exit 0 ;;
    esac ;;
  fgjob)
    stub_tool ": $SBT; echo quick" </dev/null > "docs/tmp/job-out-$id" 2>&1
    . "$STUB_LIB" --stub; stub_end ;;
esac
case "$mode" in
  done)   printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  crash)  exit 3 ;;
  slow)   touch -t 202601010000 "$f"; sleep 3; printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  silent) ;;
  # wrote:N — ## Completed with a proof line, then exit N; bare:N — ## Completed
  # with no proof line (work's proof runs its **Tests**), then exit N.
  wrote:*) printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"; brc="${STUB_200#*:}" ;;
  bare:*)  printf '\n## Completed\n\n**Summary**: built it.\n' >> "$f"; brc="${STUB_200#*:}" ;;
esac
# The JSON result: REVIEW once ## Completed is written (#694).
r=""; grep -qs '^## Completed' "$f" && r=REVIEW
# STUB_AFTER="ID:CMD" runs CMD once task ID's run is done (mid-run scenery).
if [ -n "${STUB_AFTER:-}" ] && [ "$id" = "${STUB_AFTER%%:*}" ]; then eval "${STUB_AFTER#*:}"; fi
[ "${brc:-0}" = 0 ] || exit "$brc"
. "$STUB_LIB" --stub; stub_end ${r:-}
STUBEOF
    chmod +x "$SANDBOX/stub-cli"
}
task() {  # DIR ID [OUTCOME_RESULT]
    local f="$SANDBOX/docs/tasks/$1/$2-item.md"
    printf '# Task %s: Item %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$2" "$2" > "$f"
    [ -z "${3:-}" ] || printf '\n## Outcome\n**Result**: %s\n**Reason**: earlier run\n**At**: 2026-10-01\n' "$3" >> "$f"
}
# journal NAME PID [end] — a run journal that started NAME under PID.
journal() {
    {
        printf '{"ts":"2026-10-01T00:00:00Z","event":"run","pid":"%s","count":"1"}\n' "$2"
        printf '{"ts":"2026-10-01T00:00:01Z","event":"task_started","task":"%s","mode":"sequential"}\n' "$1"
        if [ "${3:-}" = end ]; then printf '{"ts":"2026-10-01T00:00:02Z","event":"run_end"}\n'; fi
    } > "$SANDBOX/docs/tmp/run-work-20261001-000000.jsonl"
}
run_work() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_BREAK="${T_BREAK:-off}" bash "$WORK" "$@" 2>&1) || true
}
run_pipe() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$SANDBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 bash "$PIPE" --no-break "$@" 2>&1) || true
}
calls() { cat "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
ncalls() { grep -c "^$1 " "$SANDBOX/docs/tmp/stub-calls" 2>/dev/null || true; }
where() {  # ID -> the folder its file sits in
    local d
    for d in next doing review blocked backlog done; do
        [ -f "$SANDBOX/docs/tasks/$d/$1-item.md" ] && { printf '%s' "$d"; return; }
    done
}

# stall ID [MIN_AGO] [EXTRA_META] — a doing/ task, unchanged for MIN_AGO
# minutes (default: since 2026-01-01), as a dead claim leaves it.
stall() {
    local f="$SANDBOX/docs/tasks/doing/$1-item.md" ts
    printf '# Task %s: Item %s\n\n%s\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$1" "$1" "${3:-}" > "$f"
    if [ -n "${2:-}" ]; then
        ts="$(date -v-"$2"M +%Y%m%d%H%M 2>/dev/null || date -d "-$2 min" +%Y%m%d%H%M)"
    else
        ts=202601010000
    fi
    touch -t "$ts" "$f"
}
# A stall that appears mid-run: task 100's run leaves the claim behind.
mid() { printf '100:SANDBOX="%s"; source "%s/stall.sh" && %s' "$SANDBOX" "$SANDBOX" "$1"; }
mkstall_lib() { declare -f stall > "$SANDBOX/stall.sh"; }
