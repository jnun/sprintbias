#!/usr/bin/env bash
# Shared setup for test-work-pipeline*.sh, test-work-plan-close*.sh and
# test-work-cost*.sh: counters and asserts, a scrubbed env, the shared stub
# CLI, board / mk / run (a throwaway board per section), and the cost readers
# (cost / costline / jsessions / runcost / rcval). Source it after
# set -euo pipefail. Dev-only (does not ship).
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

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

# The shared stub (lib-work-stub.sh) plays every AI step; here its worker also
# writes src/w-<id>.sh and ### Files changed (STUB_WORK_FILES). Per-section
# STUB_* settings go in $TMP_ENV, which the stub reads on each call.
. "$ROOT/docs/tests/lib-work-stub.sh" --stub
STUB="$TMP/stub"
stub_cli "$STUB"
export STUB_WORK_FILES=1

# board -> a fresh board in $B: the framework, a suite that fails while
# src/bug.sh prints BUG, plan 1 (started, #101 #102 in next/), plan 2 (READY,
# #301 in backlog/), and #201 in no plan.
N=0
board() {
  N=$((N + 1)); B="$TMP/b$N"
  mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tmp" "$B/src" "$B/t"
  cp -R "$SB_SRC/docs/sprintbias" "$B/docs/"
  cp "$SB_SRC/sprint.sh" "$B/"; cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
  rm -f "$B/docs/sprintbias.local.conf"
  printf 'TASK_ID=400\nBUG_ID=1\n' > "$B/docs/sprintbias.state"
  echo 'echo BUG' > "$B/src/bug.sh"
  printf '[ "$(bash src/bug.sh)" = ok ] || { echo "FAIL: src/bug.sh prints BUG"; exit 1; }\n' > "$B/t/bug.sh"
  printf 'TEST_SUITE=bash t/bug.sh\nPROOF_RERUNS=0\n' >> "$B/docs/sprintbias.conf"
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
    SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 STUB_COUNTER="$TMP/count$N" STUB_ENV="$TMP_ENV" \
    bash sprint.sh "$@" </dev/null 2>&1) || true
}
tasks_now() { ls "$B"/docs/tasks/*/ 2>/dev/null | grep -c '^[0-9].*\.md$' || true; }
# cost END JOURNAL... -> the reader's numbers; costline WALL NUMBERS -> the line body.
cost() { bash -c 'source "$1/docs/sprintbias/lib.sh"; shift; sprintbias_run_cost "$@"' _ "$ROOT" "$@" 2>/dev/null; }
costline() { bash -c 'source "$1/docs/sprintbias/lib.sh"; shift; sprintbias_cost_line "$@"' _ "$ROOT" "$@" 2>/dev/null; }
jsessions() { cat "$B"/docs/tmp/run-*.jsonl 2>/dev/null | grep -c '"event":"session_started"' || true; }
runcost() { grep -h '"event":"run_cost"' "$B"/docs/tmp/run-*.jsonl 2>/dev/null || true; }
rcval() { runcost | tail -n 1 | sed -n "s/.*\"$1\":\"\([0-9]*\)\".*/\1/p"; }
