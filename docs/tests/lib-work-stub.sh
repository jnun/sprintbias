#!/usr/bin/env bash
# lib-work-stub.sh — setup for the parallel work pool test
# (test-work-parallel.sh): pass/fail counters, a stub CLI, a throwaway board in
# $TMP and the helpers its sections use. Each sourcing builds a fresh board, so
# the test sources it once per concurrent group, after set -euo pipefail.
# Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL, WORK and $B are read by the caller

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$ROOT/docs/sprintbias/scripts/work.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# The stub logs "<event> <id> <epoch> <SPRINTBIAS_SLOT>" to $STUB_EVENTS. As a
# worker it sleeps STUB_PAUSE_<id> (default STUB_PAUSE, else 1), writes
# ## Completed with a proof line (none when STUB_NOPROOF_<id> is set), and
# moves the task to review/ itself when its id is in STUB_SELF_MOVE, then keeps
# running STUB_LINGER_<id> seconds (default 0). As the breaker it sleeps
# STUB_BREAK_PAUSE_<id> (default 0), then waits (60 s at most) until the events
# log has the line STUB_BREAK_UNTIL_<id> names ("work-start 103") and 1 s more,
# and adds a **Breaker**: line. A worker prompt naming several Task files (a
# batch) works each in turn and logs "session <ids>" once.
STUB="$TMP/stub"
cat > "$STUB" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
id="${f##*/}"; id="${id%%-*}"
# As the gate it stamps STUB_GATE (READY by default) and ends with that verdict;
# NOSTAMP ends with neither.
g="$(printf '%s\n' "$prompt" | sed -n 's/^The task file is at: \(.*\) — read it first\.$/\1/p' | head -1)"
if [ -n "$g" ] && [ -f "$g" ]; then
  gid="${g##*/}"; echo "gate $gid $(date +%s)" >> "$STUB_EVENTS"
  v="${STUB_GATE:-READY}"
  # STUB_GATE=NOSTAMP: the session ends with no JSON result and no stamp.
  if [ "$v" = NOSTAMP ]; then
    printf '{"type":"result","subtype":"success","result":"Read the task."}\n'; exit 0
  fi
  sed -i.b '/^\*\*Status: [A-Z ]*\*\*$/d' "$g" && rm -f "$g.b"
  printf '\n**Status: %s**\n\n### Questions for the developer\nNone — task is fully defined.\n' "$v" >> "$g"
  printf '{"type":"result","subtype":"success","result":"```json\\n{\\"verdict\\": \\"%s\\"}\\n```"}\n' "$v"
  exit 0
fi
case "$prompt" in
  *"You are the breaker"*)
    echo "break-start $id $(date +%s) ${SPRINTBIAS_SLOT:-}" >> "$STUB_EVENTS"
    eval "sleep \${STUB_BREAK_PAUSE_$id:-0}"
    u="$(eval "printf '%s' \"\${STUB_BREAK_UNTIL_$id:-}\"")"
    if [ -n "$u" ]; then
      for _ in $(seq 1 600); do grep -q "^$u " "$STUB_EVENTS" && break; sleep 0.1; done
      sleep 1   # ends a clock second after it, so a seconds compare sees the order
    fi
    printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' >> "$f"
    echo "break-end $id $(date +%s)" >> "$STUB_EVENTS"
    printf '{"type":"result","subtype":"success","result":"```json\\n{\\\"verdict\\\": \\\"CLEAN\\\", \\\"cases\\\": 1, \\\"fixed\\\": 0, \\\"filed\\\": 0}\\n```"}\n'; exit 0
    ;;
  *)
    fs="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p')"
    echo "session $(for f in $fs; do b="${f##*/}"; printf '%s ' "${b%%-*}"; done)" >> "$STUB_EVENTS"
    one() {
    id="${f##*/}"; id="${id%%-*}"
    echo "work-start $id $(date +%s) ${SPRINTBIAS_SLOT:-}" >> "$STUB_EVENTS"
    eval "sleep \${STUB_PAUSE_$id:-${STUB_PAUSE:-1}}"
    # A failing worker (STUB_FAIL_<id>) writes no ## Completed: one that did
    # lands whatever its exit (#630).
    if [ -n "$(eval "printf '%s' \"\${STUB_FAIL_$id:-}\"")" ]; then
      :
    elif [ -n "$(eval "printf '%s' \"\${STUB_SKIP_$id:-}\"")" ]; then
      :   # ends clean with no ## Completed (STUB_SKIP_<id>), so work resumes it
    elif [ -n "$(eval "printf '%s' \"\${STUB_NOPROOF_$id:-}\"")" ]; then
      printf '\n## Completed\n\n**Summary**: did it\n' >> "$f"
    else
      if [ -n "${STUB_FILES:-}" ]; then
        mkdir -p src; echo "w$id" > "src/w-$id.sh"
        printf '\n## Completed\n\n**Summary**: did it\n\n### Files changed\n- src/w-%s.sh\n\n**Proof**: 2026-10-24 · true · pass\n' "$id" >> "$f"
      else
        printf '\n## Completed\n\n**Summary**: did it\n\n**Proof**: 2026-10-24 · true · pass\n' >> "$f"
      fi
    fi
    # STUB_SPLIT_<id>="M:PLAN:FOLDER …" files follow-on M (Parent and
    # Depends on: id) in FOLDER, as a worker past half its context does;
    # STUB_FAIL_<id> then ends the run with an error, no ## Completed written.
    for sp in $(eval "printf '%s' \"\${STUB_SPLIT_$id:-}\""); do
      m="${sp%%:*}"; r="${sp#*:}"; pl="${r%%:*}"; fo="${r#*:}"
      own=""; [ -n "${STUB_OWNER_HUMAN:-}" ] && own="**Owner**: human\n"
      printf "# Task %s: Rest of %s\n\n${own}**Plan**: %s\n**Depends on**: %s\n**Parent**: %s\n\n## Done when (automated)\n\n- [ ] \`true\`\n\n## Questions\n\n**Status: READY**\n" \
        "$m" "$id" "$pl" "$id" "$id" > "docs/tasks/$fo/$m-rest-$m.md"
      [ -n "${STUB_UNREADY:-}" ] && sed -i.b 's/^\*\*Status: READY\*\*$/**Status: NEEDS INPUT**/' "docs/tasks/$fo/$m-rest-$m.md" && rm -f "docs/tasks/$fo/$m-rest-$m.md.b"
    done
    if [ -n "$(eval "printf '%s' \"\${STUB_FAIL_$id:-}\"")" ]; then
      echo "work-end $id $(date +%s)" >> "$STUB_EVENTS"
      return 1
    fi
    case " ${STUB_SELF_MOVE:-} " in
      *" $id "*) mv "$f" "docs/tasks/review/${f##*/}"; eval "sleep \${STUB_LINGER_$id:-0}" ;;
    esac
    echo "work-end $id $(date +%s)" >> "$STUB_EVENTS"
    }
    rc=0
    for f in $fs; do one || rc=1; done
    if [ "$rc" -ne 0 ]; then
      printf '{"type":"result","subtype":"error_during_execution","is_error":true,"num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'
      exit 1
    fi
    ;;
esac
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'
STUB
chmod +x "$STUB"

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp"
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_BREAK SPRINTBIAS_RUN_LOCK
export NO_COLOR=1 STUB_EVENTS="$TMP/events"

# task ID [DEPENDS] [TOUCHING] → a READY task in next/
task() {
    {
        printf '# Task %s: Thing %s\n\n**Depends on**: %s\n\n## Problem\n\nX\n\n' "$1" "$1" "${2:-none}"
        printf '## Done when (automated)\n\n- [ ] `true`\n\n## Grounding\n\n'
        [ -n "${3:-}" ] && printf '**Touching:** %s\n\n' "$3"
        printf '## Questions\n\n**Status: READY**\n'
    } > "$B/docs/tasks/next/$1-thing-$1.md"
}
work() {
    (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 \
        bash docs/sprintbias/scripts/work.sh "$@" </dev/null 2>&1 || true)
}
at() { awk -v e="$1" -v i="$2" '$1 == e && $2 == i { print $3; exit }' "$STUB_EVENTS"; }
# slot_at EVENT ID -> the SPRINTBIAS_SLOT that run saw (empty when unset)
slot_at() { awk -v e="$1" -v i="$2" '$1 == e && $2 == i { print $4; exit }' "$STUB_EVENTS"; }
line_of() { printf '%s\n' "$out" | grep -nF -- "$1" | head -1 | cut -d: -f1; }
