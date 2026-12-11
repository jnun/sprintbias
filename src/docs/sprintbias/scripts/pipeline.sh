#!/usr/bin/env bash
# pipeline.sh — ./sprint.sh work: run everything forward until only the
# person's sign-off is left. See: ./sprint.sh help work
#
#   1. resume doing/  2. work all of next/ (work.sh)  3. look again: work what
#   became workable (at most 3 more rounds)  4. polish what this run built
#   (polish.sh, each scope's lanes), then the full suite once for the run
#   (polish-lib.sh sprintbias_polish_finish)  5. the sign-off list: what is ready, what needs the person and why, the commands,
#   and one cost line for the whole run (lib.sh sprintbias_cost_report).
# `work N`, `work N M …` and `work plan N` run the same stages on that scope. Bounds: 3
# look-again rounds, a second CLI crash stops the run, --hours N caps the wall
# clock (checked between stages). --safe: polish reports and files, changes no
# code. --no-break skips the breaker and the polish pass. --dry-run, `count N`
# and emit mode go straight to work.sh.

# Bash reads a script as it runs; the braces make it parse the whole script first.
{
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib.sh"
source "$SCRIPT_DIR/gate-lib.sh"
source "$SCRIPT_DIR/polish-lib.sh"

# ── Arguments ───────────────────────────────────────────────────────
sprintbias_plan_args --bare --cmd work "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
HOURS=0; SAFE=0; DIRECT=0; NOBREAK=0; SCOPE_PLAN=""; SCOPE_TASK=""
# PASS: what each round's work.sh gets but the ids (a round names the ids
# still short of review/); ALL: every argument in order, for the checks.
PASS=(); ALL=(); POLISH_ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --hours)
      [[ "${2:-}" =~ ^[0-9]+$ ]] || { echo "✗ --hours needs a whole number: ./sprint.sh work --hours 4" >&2; exit 1; }
      HOURS="$2"; shift 2; continue ;;
    --safe) SAFE=1; POLISH_ARGS+=(--safe); shift; continue ;;
    --dry-run|count) DIRECT=1 ;;
    # --no-break: no breaker, so no polish pass either (it breaks and audits).
    --no-break) NOBREAK=1 ;;
    plan:[0-9]*) SCOPE_PLAN="${1#plan:}" ;;
    [0-9]*)
      # work.sh's check below stops a malformed id.
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        SCOPE_TASK="${SCOPE_TASK:+$SCOPE_TASK }$1"; ALL+=("$1"); shift; continue
      fi ;;
    --fast|--steady) POLISH_ARGS+=("$1") ;;
    --jobs) [ $# -ge 2 ] && { POLISH_ARGS+=("$1" "$2"); PASS+=("$1" "$2"); ALL+=("$1" "$2"); shift 2; continue; } ;;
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
# The run's own journal: plan start and polish write their sessions here, each
# round's work.sh its own file; the run's cost sums every one (JOURNALS).
_SB_JOURNAL="$PWD/docs/tmp/run-work-$(date +%Y%m%d-%H%M%S)-pipeline$$.jsonl"
export SPRINTBIAS_RUN_JOURNAL="$_SB_JOURNAL"
JOURNALS=("$_SB_JOURNAL")
# Polish names each task it files here, for the sign-off list.
export SPRINTBIAS_POLISH_FILED_LIST="docs/tmp/work-filed-$$.list"
: > "$SPRINTBIAS_POLISH_FILED_LIST"
trap 'rm -f "$SPRINTBIAS_POLISH_FILED_LIST" "docs/tmp/polish-run-$$.list" "docs/tmp/polish-run-$$.list.filed"' EXIT
# A queue run owns the checkout from its first round through polish, so status
# shows it and a second run stops; each round's work.sh runs under this lock.
if [ -z "$SCOPE_TASK" ]; then
  sprintbias_run_lock work "${SCOPE_PLAN:+plan $SCOPE_PLAN}"
  trap 'rm -f "$SPRINTBIAS_POLISH_FILED_LIST" "docs/tmp/polish-run-$$.list" "docs/tmp/polish-run-$$.list.filed"
    [ "$(cut -d" " -f1 docs/tmp/run.lock 2>/dev/null)" = "$$" ] && rm -f docs/tmp/run.lock || true' EXIT
fi

# ── Scope ───────────────────────────────────────────────────────────
# _in_scope NAME -> 0 when the task file NAME belongs to this run's scope.
_SCOPE_IDS=""
if [ -n "$SCOPE_PLAN" ]; then
  _pf="$(sprintbias_find_plan "$SCOPE_PLAN")" || { echo "✗ No plan $SCOPE_PLAN in $SPRINTBIAS_PLANS_DIR/" >&2; exit 1; }
  _SCOPE_IDS=" $(sprintbias_plan_member_ids "$_pf" | tr '\n' ' ') "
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
  [ "$(_workable)" -gt 0 ] || break
  if [ "$ROUND" -ge 4 ]; then
    echo "▸ Still workable after 3 look-again rounds; the next ./sprint.sh work carries on."
    break
  fi
done

# ── Stage 4: polish what landed ─────────────────────────────────────
if [ -z "$STOP" ] && time_up; then STOP="time limit reached (${HOURS}h)"; fi
# Built this run: each task a round routed to review/. Polish takes only these:
# their plans (the plan, or per named id its open plan:P) and, in no plan, the
# tasks themselves. Nothing built, nothing to polish.
_BUILT=" $({ cat "${JOURNALS[@]}" 2>/dev/null || true; } | { grep '"event":"routed"' || true; } | { grep '"dest":"review"' || true; } \
  | sed -n 's/.*"task":"\([^"]*\)".*/\1/p' | sort -u | tr '\n' ' ')"
_built() { case "$_BUILT" in *" ${1##*/} "*) return 0 ;; esac; return 1; }
_targets=""
if [ -n "$SCOPE_PLAN" ]; then
  for _id in $(sprintbias_plan_member_ids "$(sprintbias_find_plan "$SCOPE_PLAN")"); do
    _tp="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
    [ -n "$_tp" ] && _built "$_tp" && { _targets=" plan:$SCOPE_PLAN "; break; }
  done
elif [ -n "$SCOPE_TASK" ]; then
  _targets=" "
  for _id in $SCOPE_TASK; do
    _tp="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
    [ -n "$_tp" ] && _built "$_tp" || continue
    _p="$( { sprintbias_meta_value "$_tp" Plan 2>/dev/null || true; } | tr -dc '0-9')"
    if [ -n "$_p" ] && sprintbias_in_open_plan "$_tp"; then _t="plan:$_p"
    else case "$_tp" in "$REVIEW_DIR"/*) _t="$_id" ;; *) continue ;; esac; fi
    case "$_targets" in *" $_t "*) ;; *) _targets="$_targets$_t " ;; esac
  done
fi
# Each scope's pass runs its lanes and defers its suite to this run's list; the
# full suite then runs once, here, and stamps each scope it proves green.
_POLISHED="$PWD/docs/tmp/polish-run-$$.list"
rm -f "$_POLISHED" "$_POLISHED.filed"
if [ -z "$STOP" ] && [ "$NOBREAK" -eq 0 ]; then
  if [ "$_BUILT" = " " ]; then
    echo "▸ Polish: nothing built this run, nothing to polish"; echo ""
  elif [ -z "$SCOPE_PLAN$SCOPE_TASK" ]; then
    _SPRINTBIAS_POLISH_DEFER_SUITE="$_POLISHED" _SPRINTBIAS_POLISH_BUILT="$_BUILT" \
      bash "$SCRIPT_DIR/polish.sh" ${POLISH_ARGS[@]+"${POLISH_ARGS[@]}"} < /dev/null || true
  fi
  for _t in $_targets; do
    if [ "$_INT" -eq 1 ]; then STOP="$INTERRUPTED"; break; fi
    if time_up; then STOP="time limit reached (${HOURS}h)"; break; fi
    case "$_t" in plan:*)
      if sprintbias_polish_fresh "plan-${_t#plan:}"; then
        echo "▸ Polish plan ${_t#plan:}: skipped, its green suite stamp matches these files"; echo ""; continue
      fi ;;
    esac
    _SPRINTBIAS_POLISH_DEFER_SUITE="$_POLISHED" \
      bash "$SCRIPT_DIR/polish.sh" "$_t" ${POLISH_ARGS[@]+"${POLISH_ARGS[@]}"} < /dev/null || true
  done
  [ "$_INT" -eq 0 ] || STOP="$INTERRUPTED"
  if [ -z "$STOP" ] && time_up; then STOP="time limit reached (${HOURS}h)"; fi
  # A run that stops here leaves its polished scopes unstamped (each pass
  # removed its stamp): not green until a full suite passes on these files.
  if [ -z "$STOP" ] && [ -s "$_POLISHED" ]; then
    sprintbias_polish_finish "$_POLISHED" "$SAFE" < /dev/null || true
    echo ""
  fi
fi

# ── Stage 5: the sign-off list ──────────────────────────────────────
READY=(); NEEDS=(); UNPOLISHED=()
while IFS= read -r _pf; do
  [ -n "$_pf" ] || continue
  _pid="$(sprintbias_plan_file_id "$_pf")"
  [ -z "$SCOPE_PLAN" ] || [ "$_pid" = "$SCOPE_PLAN" ] || continue
  [ -z "$SCOPE_TASK" ] || case "$_targets" in *" plan:$_pid "*) ;; *) false ;; esac || continue
  [ "$(sprintbias_plan_state "$_pf")" = review ] || continue
  if sprintbias_polish_fresh "plan-$_pid"; then
    _ht="$(sprintbias_plan_ensure_human_test "$_pf" 2>/dev/null || true)"
    READY+=("plan $_pid: polished, $(sprintbias_polish_suite_note "plan-$_pid")${_ht:+ — run the human test $_ht} → ./sprint.sh ship plan:$_pid")
  elif grep -qs "^plan-$_pid|" "$_POLISHED"; then
    NEEDS+=("plan $_pid: polish left work open (read its ## Polish) → ./sprint.sh work plan $_pid")
  else
    UNPOLISHED+=("plan $_pid: in review, no green suite on these files yet; ship polishes it first → ./sprint.sh ship plan:$_pid")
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
for _h in ${UNPOLISHED[@]+"${UNPOLISHED[@]}"}; do READY+=("$_h"); done
while IFS= read -r _f; do
  [ -n "$_f" ] && [ -f "$_f" ] || continue
  NEEDS+=("#$(task_id "$_f") filed by polish, still failing after 2 repair rounds (reverted): $(task_title "$_f") → ./sprint.sh work $(task_id "$_f")")
done < "$SPRINTBIAS_POLISH_FILED_LIST"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
_el=$((SECONDS - START))
echo "▸ Sign-off${STOP:+ (stopped: $STOP)} — $((_el / 60))m $((_el % 60))s, $ROUND work round(s)"
sprintbias_cost_report "$_el" "$SCOPE_PLAN" "${JOURNALS[@]}"
# Each task this run added to a plan, with its reason (lib.sh sprintbias_plan_add_member).
_joined="$({ cat "${JOURNALS[@]}" 2>/dev/null || true; } | { grep '"event":"plan_joined"' || true; } \
  | while IFS= read -r _l; do echo "    #$(_jval "$_l" task) → plan $(_jval "$_l" plan) ($(_jval "$_l" reason))"; done)"
[ -z "$_joined" ] || printf '  Added to plans this run:\n%s\n' "$_joined"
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
