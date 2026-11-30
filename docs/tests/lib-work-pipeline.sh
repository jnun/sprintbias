#!/usr/bin/env bash
# Shared setup for test-work-pipeline.sh and test-work-cost.sh: counters and
# asserts, a scrubbed env, the stub CLI that plays every AI step, and board /
# mk / run (a throwaway board per section). Source it after set -euo pipefail.
# Dev-only (does not ship).

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PASS=0; FAIL=0
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (missing: $3)"; printf '%s\n' "$2" | tail -25 | sed 's/^/      /' ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1 (found: $3)" ;; *) ok "$1" ;; esac; }
eq()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', want '$3')"; fi; }
while IFS= read -r v; do unset "$v"; done < <(compgen -e | grep '^SPRINTBIAS_' || true)
export NO_COLOR=1 STUB_EVENTS="$TMP/events"

# The stub plays every AI step. Gate: no task named, it says READY. Worker:
# writes ## Completed (Files changed, Proof); STUB_NEWTASK_<id> also drops a
# new READY task in next/ (look-again work); STUB_CRASH_<id> errors with no
# ## Completed; STUB_RESUME_<id> ends its first run with no ## Completed, so
# work resumes it. Breaker: a Breaker line. Polish lane: fixes the seeded bug
# when the suite failure is in its prompt (STUB_STUCK: half a fix, reported
# open; --safe: reported open), STUB_PERSON adds a person line. Repair: never
# fixes.
STUB="$TMP/stub"
cat > "$STUB" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
[ -f "${TMP_ENV:-}" ] && . "$TMP_ENV"
# A gate review ends with its JSON result (#684).
done_json() {
  case "$prompt" in *"verdict is one of: READY, COMPLETE"*) r=',"result":"```json\n{\"verdict\": \"READY\"}\n```"' ;; *) r="" ;; esac
  printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0%s}\n' "$r"; exit 0; }
rep="$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)"
case "$prompt" in
  *"You are polishing one area"*)
    echo "lane" >> "$STUB_EVENTS"
    id="$(printf '%s\n' "$prompt" | sed -n 's|^  docs/tasks/[a-z]*/\([0-9]*\)-.*|\1|p' | head -1)"
    : > "$rep"; echo "cases: 3" >> "$rep"
    case "$prompt" in *"The full suite fails"*)
      if grep -q BUG src/bug.sh; then
        line="#$id: the seeded bug in src/bug.sh | test: bash t/bug.sh | files: ${STUB_FILES:-src/bug.sh}"
        case "$prompt" in
          *"Change no file except the report"*) echo "open $line" >> "$rep" ;;
          *) if [ -n "${STUB_STUCK:-}" ]; then echo "half" >> src/bug.sh; echo "open $line" >> "$rep"
             else echo 'echo ok' > src/bug.sh
               echo "fixed #$id: the seeded bug in src/bug.sh because it printed BUG | test: bash t/bug.sh | files: src/bug.sh" >> "$rep"; fi ;;
        esac
      fi ;;
    esac
    [ -n "${STUB_PERSON:-}" ] && echo "person #$id: sign in to the store console — only the account owner holds the login" >> "$rep"
    done_json ;;
  *"from the polish pass"*|*"The full suite fails after the polish"*)
    echo "repair" >> "$STUB_EVENTS"; echo "open: still" > "$rep"; done_json ;;
  *"You are the breaker"*)
    f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
    printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' >> "$f"
    printf '{"type":"result","subtype":"success","result":"```json\\n{\\\"verdict\\\": \\\"CLEAN\\\", \\\"cases\\\": 1, \\\"fixed\\\": 0, \\\"filed\\\": 0}\\n```"}\n'; exit 0 ;;
esac
# A batch prompt (several Task files) is worked one task at a time.
fs="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p')"
if [ "$(printf '%s\n' "$fs" | grep -c .)" -gt 1 ]; then
  for f in $fs; do "$0" -p "Task file: $f" >/dev/null; done; done_json
fi
f="$(printf '%s\n' "$fs" | head -1)"
[ -n "$f" ] && [ -f "$f" ] || done_json
id="${f##*/}"; id="${id%%-*}"
echo "work $id" >> "$STUB_EVENTS"
if [ -n "$(eval "printf '%s' \"\${STUB_CRASH_$id:-}\"")" ]; then
  printf '{"type":"result","subtype":"error_during_execution","is_error":true,"num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'; exit 1
fi
if [ -n "$(eval "printf '%s' \"\${STUB_RESUME_$id:-}\"")" ]; then
  case "$prompt" in *"ended without a '## Completed' section"*) ;; *) done_json ;; esac
fi
mkdir -p src; echo "w$id" > "src/w-$id.sh"
printf '\n## Completed\n\n**Summary**: did it\n\n### Files changed\n- src/w-%s.sh\n\n**Proof**: 2026-11-27 · true · pass\n' "$id" >> "$f"
n="$(eval "printf '%s' \"\${STUB_NEWTASK_$id:-}\"")"
if [ -n "$n" ]; then
  k=$(( $(cat "$TMP_COUNTER" 2>/dev/null || echo 0) + 1 )); echo "$k" > "$TMP_COUNTER"
  m=$((n + k))
  printf '# Task %s: More %s\n\n**Plan**: none\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' "$m" "$m" > "docs/tasks/next/$m-more-$m.md"
  echo "STUB_NEWTASK_$m=$n" >> "$TMP_ENV"
fi
done_json
STUB
chmod +x "$STUB"

# board -> a fresh board in $B: the framework, a suite that fails while
# src/bug.sh prints BUG, plan 1 (started, #101 #102 in next/), plan 2 (READY,
# #301 in backlog/), and #201 in no plan.
N=0
board() {
  N=$((N + 1)); B="$TMP/b$N"
  mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tmp" "$B/src" "$B/t"
  cp -R "$ROOT/docs/sprintbias" "$B/docs/"
  cp "$ROOT/sprint.sh" "$B/"; cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
  rm -f "$B/docs/sprintbias/config.local"
  printf '**sprint_TASK_ID**: 400\n**sprint_BUG_ID**: 1\n' > "$B/docs/sprintbias/DOC_STATE.md"
  echo 'echo BUG' > "$B/src/bug.sh"
  printf '[ "$(bash src/bug.sh)" = ok ] || { echo "FAIL: src/bug.sh prints BUG"; exit 1; }\n' > "$B/t/bug.sh"
  printf 'TEST_SUITE=bash t/bug.sh\nPROOF_RERUNS=0\n' >> "$B/docs/sprintbias/config"
  mk 101 next 1; mk 102 next 1; mk 201 next none; mk 301 backlog 2
  printf '# Plan 1: One\n\n**Status:** STARTED\n\n## Goal\n\nG\n\n## Member tasks\n\n- #101 — a\n- #102 — b\n' > "$B/docs/plans/1-one.md"
  printf '# Plan 2: Two\n\n**Status:** READY\n\n## Goal\n\nG\n\n## Member tasks\n\n- #301 — c\n' > "$B/docs/plans/2-two.md"
  (cd "$B" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
  : > "$STUB_EVENTS"; TMP_ENV="$TMP/env$N"; : > "$TMP_ENV"
}
# mk ID FOLDER PLAN -> a READY task
mk() {
  printf '# Task %s: Thing %s\n\n**Plan**: %s\n**Depends on**: none\n\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' \
    "$1" "$1" "$3" > "$B/docs/tasks/$2/$1-thing-$1.md"
}
run() {
  (cd "$B" && set -a && . "$TMP_ENV" && set +a && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
    SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 TMP_COUNTER="$TMP/count$N" TMP_ENV="$TMP_ENV" \
    bash sprint.sh "$@" </dev/null 2>&1) || true
}
tasks_now() { ls "$B"/docs/tasks/*/ 2>/dev/null | grep -c '^[0-9].*\.md$' || true; }
