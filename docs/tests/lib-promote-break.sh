#!/usr/bin/env bash
# lib-promote-break.sh — the plan polish pass helpers for test-promote-break.sh
# and test-promote-break-fix.sh: pass_stub (a stub lane CLI), pass_polish
# (polish plan:90 under BREAK=plan with that stub), breaker_runs, pass_lines
# and fixes. Source it after lib-promote.sh and lib-work-stub.sh --stub (the
# stub reads STUB_LIB). Dev-only (does not ship).
# shellcheck disable=SC2034  # PSTUB, OUT and RC are read by the caller

# The stub lane: reads 'Report file: <path>' from -p, counts the lanes alive
# at once (each holds a file under docs/tmp/alive/), logs its SPRINTBIAS_SLOT
# and task files, and writes STUB_REPORT for the lane naming STUB_FOR (exits 1
# with no report when STUB_CRASH=1), else 'cases: 2'. A repair run reports
# open. A per-task breaker (no report) logs itself.
pass_stub() {
    PSTUB="$BOARD/stub-break"
    cat > "$PSTUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
rep=$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)
mkdir -p docs/tmp
[ -n "$rep" ] || { echo task >> docs/tmp/task-breaker-runs; exit 0; }
case "$prompt" in *"from the polish pass"*) echo repair >> docs/tmp/repairs; echo "open: still" > "$rep"; exit 0 ;; esac
mkdir -p docs/tmp/alive; : > "docs/tmp/alive/$$"
sl="${SPRINTBIAS_SLOT:-none}"; echo "$sl" >> docs/tmp/slots
mkdir -p docs/tmp/slot-held; [ -e "docs/tmp/slot-held/$sl" ] && echo clash >> docs/tmp/slots; : > "docs/tmp/slot-held/$sl"
echo run >> docs/tmp/breaker-runs
printf '%s\n' "$prompt" | grep -oE 'docs/tasks/[a-z]+/[0-9]+-[a-z0-9-]+\.md' >> docs/tmp/breaker-files
i=0
while [ "$i" -lt 50 ] && [ "$(ls docs/tmp/alive | wc -l)" -lt "${STUB_PEERS:-1}" ] \
      && [ "$(grep -c run docs/tmp/breaker-runs)" -lt "${STUB_LANES:-0}" ]; do sleep 0.1; i=$((i + 1)); done
ls docs/tmp/alive | wc -l | tr -d ' ' >> docs/tmp/alive-counts
rm -f "docs/tmp/alive/$$" "docs/tmp/slot-held/$sl"
if [ -n "${STUB_FOR:-}" ] && grep -qF -- "$STUB_FOR" <<<"$prompt"; then
  [ "${STUB_CRASH:-0}" = 1 ] && exit 1
  printf '%b' "$STUB_REPORT" > "$rep"
else
  printf 'cases: 2\n' > "$rep"
fi
. "$STUB_LIB" --stub; stub_end
STUBEOF
    chmod +x "$PSTUB"
    cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
}
pass_polish() {
    set +e
    OUT=$(cd "$BOARD" && SPRINTBIAS_BREAK=plan SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$PSTUB" NO_COLOR=1 \
        bash docs/sprintbias/scripts/polish.sh plan:90 "$@" 2>&1 </dev/null)
    RC=$?
    set -e
}
breaker_runs() { [ -f "$BOARD/docs/tmp/breaker-runs" ] && grep -c run "$BOARD/docs/tmp/breaker-runs" || echo 0; }
pass_lines() { awk '/^## Polish/ { on = 1; next } /^## / { on = 0 } on && /^- src: /' "$BOARD/docs/plans/90-batch.md" | grep -c . || true; }
fixes() { ls "$BOARD"/docs/tasks/backlog/ 2>/dev/null | grep -c 'fix' || true; }
