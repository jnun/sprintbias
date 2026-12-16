#!/usr/bin/env bash
# pipeline.sh — ./sprint.sh work: run everything forward until only the
# person's sign-off is left. See: ./sprint.sh help work
#
#   1. resume doing/  2. work all of next/ (work.sh)  3. look again: work what
#   became workable (at most 3 more rounds); a plan's test task runs in these
#   rounds once every member lands, and its fix tasks join them  4. the sign-off
#   list: each plan's test task result and the fix tasks it filed, what is ready,
#   what needs the person and why, the commands, and one cost line for the whole
#   run (lib.sh sprintbias_cost_report).
# `work N`, `work N M …` and `work plan N` run the same stages on that scope. Bounds: 3
# look-again rounds, a second CLI crash stops the run, --hours N caps the wall
# clock (checked between rounds). --no-break skips the breaker. --dry-run, `count N`
# and emit mode go straight to work.sh.

# Bash reads a script as it runs; the braces make it parse the whole script first.
{
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib.sh"
source "$SCRIPT_DIR/gate-lib.sh"
source "$SCRIPT_DIR/signoff-lib.sh"

# ── Arguments ───────────────────────────────────────────────────────
sprintbias_plan_args --bare --cmd work "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
HOURS=0; DIRECT=0; SCOPE_PLAN=""; SCOPE_TASK=""
# PASS: what each round's work.sh gets but the ids (a round names the ids
# still short of review/); ALL: every argument in order, for the checks.
PASS=(); ALL=()
while [ $# -gt 0 ]; do
  case "$1" in
    --hours)
      [[ "${2:-}" =~ ^[0-9]+$ ]] || { echo "✗ --hours needs a whole number: ./sprint.sh work --hours 4" >&2; exit 1; }
      HOURS="$2"; shift 2; continue ;;
    --dry-run|count) DIRECT=1 ;;
    plan:[0-9]*) SCOPE_PLAN="${1#plan:}" ;;
    [0-9]*)
      # work.sh's check below stops a malformed id.
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        SCOPE_TASK="${SCOPE_TASK:+$SCOPE_TASK }$1"; ALL+=("$1"); shift; continue
      fi ;;
    --jobs) [ $# -ge 2 ] && { PASS+=("$1" "$2"); ALL+=("$1" "$2"); shift 2; continue; } ;;
  esac
  PASS+=("$1"); ALL+=("$1"); shift
done
# work.sh checks the flags once, with its own messages, before any stage runs.
_SPRINTBIAS_ARGS_ONLY=1 bash "$SCRIPT_DIR/work.sh" ${ALL[@]+"${ALL[@]}"} < /dev/null > /dev/null || exit 1
if [ "$DIRECT" -eq 1 ] || [ "$(sprintbias_ai_mode)" = emit ]; then
  exec bash "$SCRIPT_DIR/work.sh" ${ALL[@]+"${ALL[@]}"}
fi

NEXT_DIR="docs/tasks/next"; DOING_DIR="docs/tasks/doing"
REVIEW_DIR="docs/tasks/review"
START=$SECONDS
mkdir -p docs/tmp
# The run's own journal: plan start writes its sessions here, each
# round's work.sh its own file; the run's cost sums every one (JOURNALS).
_SB_JOURNAL="$PWD/docs/tmp/run-work-$(date +%Y%m%d-%H%M%S)-pipeline$$.jsonl"
export SPRINTBIAS_RUN_JOURNAL="$_SB_JOURNAL"
JOURNALS=("$_SB_JOURNAL")
# A queue run owns the checkout from its first round through the sign-off list,
# so status shows it and a second run stops; each round's work.sh runs under this lock.
if [ -z "$SCOPE_TASK" ]; then
  sprintbias_run_lock work "${SCOPE_PLAN:+plan $SCOPE_PLAN}"
  trap '[ "$(cut -d" " -f1 docs/tmp/run.lock 2>/dev/null)" = "$$" ] && rm -f docs/tmp/run.lock || true' EXIT
fi

# ── Scope ───────────────────────────────────────────────────────────
# _in_scope NAME -> 0 when the task file NAME belongs to this run's scope.
# _scope_plan_read -> _SCOPE_IDS from the plan's members, read again after each
# round: plan start and fix passes add members (the test task, a fix task).
_SCOPE_IDS=""
_scope_plan_read() {
  local pf
  pf="$(sprintbias_find_plan "$SCOPE_PLAN")" || return 1
  _SCOPE_IDS=" $(sprintbias_plan_member_ids "$pf" | tr '\n' ' ') "
}
if [ -n "$SCOPE_PLAN" ]; then
  _scope_plan_read || { echo "✗ No plan $SCOPE_PLAN in $SPRINTBIAS_PLANS_DIR/" >&2; exit 1; }
elif [ -n "$SCOPE_TASK" ]; then
  # A repeat (12 after 012) runs once; each id keeps its spelling for lookups,
  # and _SCOPE_IDS holds the keys _in_scope compares.
  # shellcheck disable=SC2086
  sprintbias_ids $SCOPE_TASK; SCOPE_TASK="${_sb_ids[*]}"
  for _id in $SCOPE_TASK; do sprintbias_id "$_id"; _SCOPE_IDS="$_SCOPE_IDS $_sb_tid"; done
  _SCOPE_IDS="$_SCOPE_IDS "; unset _id
fi
# _ids_short -> the named ids not yet in review/ or done/: the ids a look-again
# round works (round 1 takes every id, so a named review/ task re-runs).
_ids_short() {
  local id out=""
  for id in $SCOPE_TASK; do
    case "$(sprintbias_task_stage "$id" 2>/dev/null || true)" in review|done) ;; *) out="$out $id" ;; esac
  done
  printf '%s' "${out# }"
}
_in_scope() {
  local id; id="$(task_id "$1")"
  [ -z "$_SCOPE_IDS" ] && return 0
  sprintbias_id "$id" || return 1
  case "$_SCOPE_IDS" in *" $_sb_tid "*) return 0 ;; esac
  return 1
}

time_up() { [ "$HOURS" -gt 0 ] && [ $((SECONDS - START)) -ge $((HOURS * 3600)) ]; }

# _workable -> how many tasks a work run would take now: in scope, agent work,
# in next/ with every prerequisite landed, or in doing/ with no live run and
# not held by this run. backlog/ is never work's: plan start commits to next/.
_HOLD=""
_workable() {
  local f n=0
  for f in "$NEXT_DIR"/*.md "$DOING_DIR"/*.md; do
    [ -f "$f" ] && sprintbias_is_task_name "${f##*/}" && _in_scope "${f##*/}" || continue
    sprintbias_is_human_task "$f" && continue
    case "$f" in
      "$NEXT_DIR"/*) [ -z "$(sprintbias_unmet_deps "$f")" ] || continue ;;
      *) case " $_HOLD " in *" ${f##*/} "*) continue ;; esac
         sprintbias_task_held_live "$f" && continue ;;
    esac
    n=$((n + 1))
  done
  printf '%s' "$n"
}

# _jval LINE KEY -> a string value from one journal line.
_jval() { printf '%s' "$1" | sed -n "s/.*\"$2\":\"\([^\"]*\)\".*/\1/p"; }

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
case "$SCOPE_TASK" in *" "*) _scope_words="tasks #${SCOPE_TASK// /, #}" ;; *) _scope_words="${SCOPE_TASK:+task #$SCOPE_TASK}" ;; esac
echo "▸ Work: ${SCOPE_PLAN:+plan $SCOPE_PLAN}${_scope_words}$([ -n "$_SCOPE_IDS" ] || echo everything) → sign-off$([ "$HOURS" -gt 0 ] && echo " (at most ${HOURS}h)")"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
# The project map check runs once per run, here; each stage this run starts
# (plan start, every round's work.sh) is told it ran (_SPRINTBIAS_MAP_CHECKED).
_map_lines="$(sprintbias_profile_check || true)"
[ -z "$_map_lines" ] || printf '%s\n\n' "$_map_lines" >&2
unset _map_lines

# ── Stages 1–3: resume, work, look again ──────────────────────────
# Ctrl-C/TERM ends the run: the stage running finishes its own stop (work.sh
# leaves its tasks in doing/ and exits 130), then no later round or stage starts.
INTERRUPTED="interrupted (Ctrl-C)"
_INT=0; trap '_INT=1' INT TERM
ROUND=0; CRASHES=0; STOP=""; _STRIKES=""; HELD_LINES=()
while :; do
  ROUND=$((ROUND + 1))
  if time_up; then STOP="time limit reached (${HOURS}h)"; break; fi
  if [ "$_INT" -eq 1 ]; then STOP="$INTERRUPTED"; break; fi
  [ "$ROUND" -eq 1 ] || echo "▸ Look again (round $ROUND of 4): $(_workable) task(s) became workable"
  _journal="docs/tmp/run-work-$(date +%Y%m%d-%H%M%S)-pipeline$$-$ROUND.jsonl"
  JOURNALS+=("$_journal")
  _rc=0
  _ids="$SCOPE_TASK"
  if [ "$ROUND" -gt 1 ]; then
    # Look again: the ids still short of review/ that this run does not hold.
    _ids=""
    for _id in $(_ids_short); do
      _tp="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
      case " $_HOLD " in *" ${_tp##*/} "*) ;; *) _ids="$_ids $_id" ;; esac
    done
  fi
  if [ -n "$SCOPE_TASK" ] && [ -z "$_ids" ]; then break; fi
  _SPRINTBIAS_RUN_JOURNAL="$_journal" _SPRINTBIAS_RUN_HOLD="$_HOLD" _SPRINTBIAS_PIPELINE=1 _SPRINTBIAS_MAP_CHECKED=1 \
    bash "$SCRIPT_DIR/work.sh" $_ids ${PASS[@]+"${PASS[@]}"} || _rc=$?
  echo ""
  if [ "$_INT" -eq 1 ] || [ "$_rc" -eq 130 ] || [ "$_rc" -eq 143 ]; then STOP="$INTERRUPTED"; break; fi
  # Score the round: a crash counts toward the stop; a task that stopped
  # short twice is held in doing/ for the person.
  _ran=0
  while IFS= read -r _line; do
    _name="$(_jval "$_line" task)"; _strike=""
    case "$(_jval "$_line" event)" in
      task_started) _ran=$((_ran + 1)) ;;
      crashed) CRASHES=$((CRASHES + 1)); _strike=failed ;;
      routed) [ "$(_jval "$_line" dest)" = doing ] && _strike=incomplete ;;
    esac
    [ -n "$_strike" ] && [ -f "$DOING_DIR/$_name" ] || continue
    case " $_STRIKES " in
      *" $_name "*)
        _HOLD="$_HOLD $_name"
        HELD_LINES+=("#$(task_id "$_name") stopped short twice ($_strike) — read its log, then: ./sprint.sh work $(task_id "$_name")") ;;
      *) _STRIKES="$_STRIKES $_name" ;;
    esac
  done < <(cat "$_journal" 2>/dev/null || true)
  if [ "$CRASHES" -ge 2 ]; then STOP="the AI CLI crashed twice (is it installed, signed in and online?)"; break; fi
  [ "$_ran" -gt 0 ] || break
  [ -z "$SCOPE_PLAN" ] || _scope_plan_read || true
  [ "$(_workable)" -gt 0 ] || break
  if [ "$ROUND" -ge 4 ]; then
    echo "▸ Still workable after 3 look-again rounds; the next ./sprint.sh work carries on."
    break
  fi
done

# ── Stage 4: the sign-off list ──────────────────────────────────────
if [ -z "$STOP" ] && time_up; then STOP="time limit reached (${HOURS}h)"; fi
# The plans this run speaks for: the plan, each named id's plan, or every plan.
_scope_plans=" $SCOPE_PLAN "
for _id in $SCOPE_TASK; do
  _tp="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
  [ -n "$_tp" ] || continue
  _p="$( { sprintbias_meta_value "$_tp" Plan 2>/dev/null || true; } | tr -dc '0-9')"
  [ -z "$_p" ] || _scope_plans="$_scope_plans$_p "
done
# Each red round of a plan's test task this run (work-lib.sh _plan_test_joined), last one kept.
_TT_RED="$({ cat "${JOURNALS[@]}" 2>/dev/null || true; } | { grep '"event":"plan_tests_failed"' || true; })"
READY=(); NEEDS=(); TT_LINES=()
while IFS= read -r _pf; do
  [ -n "$_pf" ] || continue
  _pid="$(sprintbias_plan_file_id "$_pf")"
  [ -z "$SCOPE_PLAN$SCOPE_TASK" ] || case "$_scope_plans" in *" $_pid "*) ;; *) false ;; esac || continue
  _tt="$(sprintbias_plan_test_task "$_pf" 2>/dev/null || true)"
  if [ -n "$_tt" ]; then
    _tid="$(task_id "$_tt")"
    _red="$(printf '%s\n' "$_TT_RED" | { grep "\"task\":\"${_tt##*/}\"" || true; } | tail -n 1)"
    if sprintbias_plan_test_fresh "$_tt"; then
      TT_LINES+=("plan $_pid: test task #$_tid passed${_red:+ after fix tasks $(_jval "$_red" fixes)}")
    elif [ -n "$_red" ]; then
      _res="$(_jval "$_red" research)"
      TT_LINES+=("plan $_pid: test task #$_tid failed $(_jval "$_red" failed) command(s); fix tasks: $(_jval "$_red" fixes)${_res:+; research #${_res// /, #}}")
    fi
  fi
  [ "$(sprintbias_plan_state "$_pf")" = review ] || continue
  # The run's close: the human test is made here once the test task is green, after all automated work.
  _ht="$(sprintbias_plan_ensure_human_test "$_pf" 2>/dev/null || true)"
  if [ -z "$_tt" ]; then
    READY+=("plan $_pid: every member in review, no test task${_ht:+ — run the human test $_ht} → ./sprint.sh ship plan:$_pid")
  elif sprintbias_plan_test_fresh "$_tt"; then
    READY+=("plan $_pid: test task #$_tid passed${_ht:+ — run the human test $_ht} → ./sprint.sh ship plan:$_pid")
  else
    READY+=("plan $_pid: in review, test task #$_tid has not passed on these files; ship runs it first → ./sprint.sh ship plan:$_pid")
  fi
done <<EOF
$(sprintbias_plan_files 2>/dev/null)
EOF
for _f in "$REVIEW_DIR"/*.md; do
  [ -f "$_f" ] && sprintbias_is_task_name "${_f##*/}" && _in_scope "${_f##*/}" || continue
  sprintbias_in_open_plan "$_f" && continue
  if sprintbias_is_human_task "$_f"; then
    NEEDS+=("#$(task_id "$_f") is a person's step: $(task_title "$_f") → $(sprintbias_human_close "$_f")")
  elif sprintbias_has_proof "$_f"; then
    READY+=("#$(task_id "$_f") $(task_title "$_f") → ./sprint.sh ship $(task_id "$_f")")
  fi
done
for _f in "$NEXT_DIR"/*.md; do
  [ -f "$_f" ] && sprintbias_is_task_name "${_f##*/}" && _in_scope "${_f##*/}" || continue
  if sprintbias_is_human_task "$_f"; then
    NEEDS+=("#$(task_id "$_f") is a person's step: $(task_title "$_f") → $(sprintbias_human_close "$_f")")
    continue
  fi
  # A next/ task held on the person's decision names the question and the close.
  while IFS='|' read -r _did _q; do
    [ -n "$_did" ] || continue
    NEEDS+=("#$(task_id "$_f") is held on #$_did, a decision only you can make: $_q → answer it, then ./sprint.sh ship --accept $_did")
  done <<EOF_HOLDS
$(sprintbias_decision_holds "$_f")
EOF_HOLDS
done
for _h in ${HELD_LINES[@]+"${HELD_LINES[@]}"}; do NEEDS+=("$_h"); done

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
_el=$((SECONDS - START))
echo "▸ Sign-off${STOP:+ (stopped: $STOP)} — $((_el / 60))m $((_el % 60))s, $ROUND work round(s)"
sprintbias_cost_report "$_el" "$SCOPE_PLAN" "${JOURNALS[@]}"
# Each task this run added to a plan, with its reason (lib.sh sprintbias_plan_add_member).
_joined="$({ cat "${JOURNALS[@]}" 2>/dev/null || true; } | { grep '"event":"plan_joined"' || true; } \
  | while IFS= read -r _l; do echo "    #$(_jval "$_l" task) → plan $(_jval "$_l" plan) ($(_jval "$_l" reason))"; done)"
[ -z "$_joined" ] || printf '  Added to plans this run:\n%s\n' "$_joined"
if [ ${#TT_LINES[@]} -gt 0 ]; then
  echo "  Plan tests:"
  for _l in "${TT_LINES[@]}"; do echo "    $_l"; done
fi
echo "  Ready for you:"
[ ${#READY[@]} -gt 0 ] || echo "    (nothing yet)"
for _l in ${READY[@]+"${READY[@]}"}; do echo "    $_l"; done
echo "  Needs you:"
[ ${#NEEDS[@]} -gt 0 ] || echo "    (nothing)"
for _l in ${NEEDS[@]+"${NEEDS[@]}"}; do echo "    $_l"; done
if [ -n "$STOP" ]; then _next="./sprint.sh work${SCOPE_PLAN:+ plan $SCOPE_PLAN}${SCOPE_TASK:+ $SCOPE_TASK}   # carry on"
elif [ ${#READY[@]} -gt 0 ]; then _next="${READY[0]##*→ }"
elif [ ${#NEEDS[@]} -gt 0 ]; then _next="${NEEDS[0]##*→ }"
else _next="./sprint.sh status"; fi
# Several ids: one tally line; the run exits non-zero while any is short of review/.
_short=""
case "$SCOPE_TASK" in
  *" "*)
    _short="$(_ids_short)"
    _in=""; for _id in $SCOPE_TASK; do case " $_short " in *" $_id "*) ;; *) _in="$_in $_id" ;; esac; done
    echo "▸ In review: ${_in# }$([ -n "$_in" ] || echo none) · Not in review: ${_short:-none}" ;;
esac
echo "Next: $_next"
[ "$STOP" != "$INTERRUPTED" ] || exit 130
if [ -n "$_short" ]; then echo "✗ Not in review/: $_short" >&2; exit 1; fi
exit 0
}
