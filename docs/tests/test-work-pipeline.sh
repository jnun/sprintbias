#!/usr/bin/env bash
# Test: ./sprint.sh work runs everything to sign-off, and polish fixes what it
# finds (task 668). Stub CLI, no live AI; a throwaway board per section.
#
#   1. Bare work: starts the READY plan, works next/ (two plans and a task in
#      no plan), polishes each plan whose members landed and the task in no
#      plan, and ends with the sign-off list; the seeded bug is fixed in place
#      with a Decided line, no task is filed, and the plan is stamped green.
#   2. --safe: the same bug is reported and filed as one task; code unchanged.
#   3. A fix that still fails after 2 repair rounds is reverted and filed as
#      one task (never one per member); promote plan:N then refuses.
#   4. A person's step is filed as the person's task and listed for them.
#   5. Bounds: at most 3 look-again rounds; a second CLI crash stops the run;
#      --hours takes a whole number; work N runs the same stages on one task.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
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
# ## Completed. Breaker: a Breaker line. Polish lane: fixes the seeded bug
# when the suite failure is in its prompt (STUB_STUCK: half a fix, reported
# open; --safe: reported open), STUB_PERSON adds a person line. Repair: never
# fixes.
STUB="$TMP/stub"
cat > "$STUB" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
[ -f "${TMP_ENV:-}" ] && . "$TMP_ENV"
done_json() { printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'; exit 0; }
rep="$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)"
case "$prompt" in
  *"You are polishing one area"*)
    echo "lane" >> "$STUB_EVENTS"
    id="$(printf '%s\n' "$prompt" | sed -n 's|^  docs/tasks/[a-z]*/\([0-9]*\)-.*|\1|p' | head -1)"
    : > "$rep"; echo "cases: 3" >> "$rep"
    case "$prompt" in *"The full suite fails"*)
      if grep -q BUG src/bug.sh; then
        line="#$id: the seeded bug in src/bug.sh | test: bash t/bug.sh | files: src/bug.sh"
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
    printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' >> "$f"; done_json ;;
esac
f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
[ -n "$f" ] && [ -f "$f" ] || done_json
id="${f##*/}"; id="${id%%-*}"
echo "work $id" >> "$STUB_EVENTS"
if [ -n "$(eval "printf '%s' \"\${STUB_CRASH_$id:-}\"")" ]; then
  printf '{"type":"result","subtype":"error_during_execution","is_error":true,"num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'; exit 1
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

echo "=== test-work-pipeline.sh ==="

echo "Test 1: bare work runs to sign-off; polish fixes the seeded bug, files nothing"
board
out="$(run work)"
has "plan 2 (READY) is started" "$out" "Starting plan 2 (READY)"
eq  "every task landed in review/" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md 201-thing-201.md 301-thing-301.md "
has "plan 1 is polished" "$out" "Polish plan 1:"
has "plan 2 is polished" "$out" "Polish plan 2:"
has "the task in no plan is polished" "$out" "Polish the tasks in no plan:"
eq  "the seeded bug is fixed in the code" "$(cat "$B/src/bug.sh")" "echo ok"
eq  "no task filed" "$(tasks_now)" "4"
has "the fix is a Decided line in its task" "$(cat "$B"/docs/tasks/review/10[12]-*.md)" "- Decided: fixed the seeded bug in src/bug.sh, because it printed BUG"
[ -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "plan 1 is stamped green" || bad "plan 1 is stamped green"
has "the plan records its polish" "$(cat "$B/docs/plans/1-one.md")" "## Polish"
has "sign-off: plan 1 is ready" "$out" "plan 1: polished, suite green → ./sprint.sh promote plan:1"
has "sign-off: the task in no plan is ready" "$out" "#201 Thing 201 → ./sprint.sh promote 201"
has "sign-off: one Next command" "$out" "Next: ./sprint.sh promote plan:1"
hasnt "work's own checklist stays quiet inside the run" "$out" "Your turn"
hasnt "plan members get no audit while the plan runs" "$out" "Read-only audit"
out="$(cd "$B" && bash sprint.sh promote plan:1 --dry-run 2>&1 || true)"
has "promote plan:1 reads the polish stamp" "$out" "Polished"
hasnt "promote plan:1 runs no suite" "$out" "Suite:"

echo "Test 2: --safe reports and files the bug as one task; the code is unchanged"
board
out="$(run work --safe)"
eq  "the code is unchanged" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "one task filed" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
hasnt "no Decided line" "$(cat "$B"/docs/tasks/review/*.md)" "- Decided: fixed"
has "the plan reads polish left work open" "$out" "Needs you:"

echo "Test 3: a fix still failing after 2 repair rounds is reverted and filed once"
board
out="$(STUB_STUCK=1 run work)"
eq  "the half fix is reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "two repair rounds" "$(grep -c '^repair' "$STUB_EVENTS")" "2"
eq  "one task for the finding, none per member" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
has "the run names it" "$out" "still failing after 2 repair rounds (reverted)"
out="$(cd "$B" && printf 'y\n' | bash sprint.sh promote plan:1 2>&1 || true)"
has "promote plan:1 waits for the filed fix" "$out" "Plan 1 reads doing, not review"

echo "Test 4: a person's step is filed as the person's task"
board
out="$(STUB_PERSON=1 run work plan 1)"
f="$(ls "$B"/docs/tasks/backlog/*person-step* 2>/dev/null | head -1)"
[ -n "$f" ] && ok "a person-step task is filed" || bad "a person-step task is filed"
has "it is the person's (**Owner**: human)" "$(cat "$f" 2>/dev/null)" "**Owner**: human"
has "the sign-off list names it" "$out" "a person's step"
eq  "work plan 1 leaves plan 2 alone" "$(ls "$B/docs/tasks/backlog" | grep -c '^301-' || true)" "1"

echo "Test 5: bounds"
board
echo "STUB_NEWTASK_201=500" >> "$TMP_ENV"
out="$(run work)"
eq  "at most 3 look-again rounds (4 work rounds)" "$(grep -c 'Look again (round' <<<"$out")" "3"
has "the run says the next work carries on" "$out" "Still workable after 3 look-again rounds"
board
echo "STUB_CRASH_101=1" >> "$TMP_ENV"; echo "STUB_CRASH_102=1" >> "$TMP_ENV"
out="$(run work --steady)"
has "a second CLI crash stops the run" "$out" "stopped: the AI CLI crashed twice"
hasnt "no polish after the stop" "$out" "Polish plan"
out="$(run work --hours x)"
has "--hours takes a whole number" "$out" "--hours needs a whole number"
board
out="$(run work 201)"
eq  "work N lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "work N polishes that task" "$out" "Polish task #201"
has "work N ends with the sign-off list" "$out" "#201 Thing 201 → ./sprint.sh promote 201"
board
out="$(run work 201 --no-break)"
eq  "work N --no-break lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "…with its Proof line" "$(cat "$B/docs/tasks/review/201-thing-201.md")" "**Proof**:"
hasnt "…and no breaker or polish" "$out" "Polish task"
eq  "…and no AI step after the worker" "$(grep -vc '^work' "$STUB_EVENTS" || true)" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
