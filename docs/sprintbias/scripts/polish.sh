#!/usr/bin/env bash
# polish.sh — the post-work fixing pass. See: ./sprint.sh help polish
#
#   polish [plan:N | <id>] [--safe] [--jobs N | --fast | --steady]
#       The polish pass (polish-lib.sh): the full suite, one fixing run per
#       lane (audit, breaker, the suite failures it owns), the suite again.
#       Bare: every plan whose members all landed, and the landed tasks in no
#       plan that polish has not seen. --safe reports and files, changes no code.
#       Inside a work run (pipeline.sh) the lanes run with no suite; the run
#       then runs the suite once for every scope (sprintbias_polish_finish).
#
#   polish --break <id|task.md|plan:N>
#       The breaker alone on landed work (review/ or done/).

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/polish-lib.sh"

# Inside a work run (pipeline.sh): the suite waits for the run's end, listed in
# the run's file, and bare polish takes only the tasks this run built. Read
# once and kept out of the environment the lanes inherit.
SB_POLISH_DEFER="${_SPRINTBIAS_POLISH_DEFER_SUITE:-}"
_BUILT="${_SPRINTBIAS_POLISH_BUILT:-}"
unset _SPRINTBIAS_POLISH_DEFER_SUITE _SPRINTBIAS_POLISH_BUILT

# ── Mode selection ───────────────────────────────────────────────────
BREAK_FLAG=0
SAFE=0
_NO_LIMITS=0
MAX_JOBS=2
_JOBS=""
_STEADY=0
POSITIONAL=()
# One plan-target reader (lib.sh): plan N / plan:N is a plan; a bare number is
# a task, and a bare N that names no task but a plan stops with "Did you mean".
sprintbias_plan_args --bare "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}

_usage() {
  cat >&2 <<'EOF'
Usage:
  ./sprint.sh polish [plan:N | <id>] [--safe] [--jobs N | --fast | --steady]
      The polish pass: suite, one fixing run per lane, suite again.
      Bare: every plan whose members are all in review, and tasks in review in no plan.
      --safe reports and files tasks, and changes no code.

  ./sprint.sh polish --break <id|task.md|plan:N>
      Run the breaker on work in review (review/ or done/); plan:N = each member in review.
EOF
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --break) BREAK_FLAG=1; shift ;;
    --safe)  SAFE=1; shift ;;
    --max)   _NO_LIMITS=1; shift ;;
    --parallel) shift ;;
    --fast)     MAX_JOBS=4; export SPRINTBIAS_FAST=on; shift ;;
    --steady)   export SPRINTBIAS_FAST=off; _STEADY=1; shift ;;
    --jobs)
      [ $# -lt 2 ] && { echo "✗ --jobs needs a number" >&2; exit 1; }
      _JOBS="$2"; shift 2
      ;;
    -h|--help) _usage ;;
    -*)
      echo "✗ Unknown flag: $1" >&2
      _usage
      ;;
    *)
      POSITIONAL+=("$1")
      shift
      ;;
  esac
done

# Lanes at once: --jobs N, else 4 in fast mode, else 2; --steady one.
if [ -n "$_JOBS" ]; then MAX_JOBS="$_JOBS"
elif [ "$_STEADY" -eq 1 ]; then MAX_JOBS=1
elif sprintbias_fast_on; then MAX_JOBS=4; fi
if ! [[ "$MAX_JOBS" =~ ^[0-9]+$ ]] || [ "$MAX_JOBS" -lt 1 ]; then
  echo "✗ --jobs needs a positive number (got: $MAX_JOBS)" >&2
  exit 1
fi

if [ "$_NO_LIMITS" -eq 1 ]; then
  SPRINTBIAS_BUDGET_AUDIT=""
  SPRINTBIAS_BUDGET_BREAK=""
fi
unset _NO_LIMITS

# ═════════════════════════════════════════════════════════════════════
# MODE: break — the breaker alone on landed work (work runs it by default
# after each task lands; this re-runs it on review/ or done/ tasks, or on each
# landed member of a plan except its human test). No rework, no gate.
# ═════════════════════════════════════════════════════════════════════
if [ "$BREAK_FLAG" -eq 1 ]; then
  [ ${#POSITIONAL[@]} -eq 1 ] || { echo "Usage: ./sprint.sh polish --break <id|task.md|plan:N>" >&2; exit 1; }
  _target="${POSITIONAL[0]}"; _plan=""; _files=()
  case "$_target" in
    plan:*)
      _plan="${_target#plan:}"
      _pf="$(sprintbias_find_plan "$_plan")" || { echo "✗ No plan $_plan in $SPRINTBIAS_PLANS_DIR/" >&2; exit 1; }
      for _mid in $(sprintbias_plan_member_ids "$_pf"); do
        _p="$(sprintbias_task_path "$_mid" 2>/dev/null || true)"
        case "$_p" in docs/tasks/review/*|docs/tasks/done/*) ;; *) continue ;; esac
        sprintbias_is_human_task "$_p" && continue
        _files+=("$_p")
      done
      [ ${#_files[@]} -gt 0 ] || { echo "▸ Plan $_plan has no members in review (review/ or done/) to break yet."; exit 0; }
      ;;
    *)
      if [ -f "$_target" ]; then _p="$_target"
      else _p="$(sprintbias_task_path "$_target" 2>/dev/null || true)"; fi
      [ -n "$_p" ] || { echo "✗ No task $_target found." >&2; exit 1; }
      case "$_p" in
        docs/tasks/review/*|docs/tasks/done/*|./docs/tasks/review/*|./docs/tasks/done/*) ;;
        *) echo "✗ $_p is not in review; --break checks review/ or done/ work. Land it first: ./sprint.sh work $_target" >&2; exit 1 ;;
      esac
      _files=("$_p")
      ;;
  esac
  if [ -n "$_plan" ]; then
    _next="./sprint.sh plan check $_plan   # then sign off: ./sprint.sh ship plan:$_plan"
  else
    _next="./sprint.sh ship $(task_id "${_files[0]}")"
  fi

  if [ "$(sprintbias_ai_mode)" = "emit" ]; then
    _list=""; for _p in "${_files[@]}"; do _list="$_list
- $_p"; done
    if sprintbias_orchestration_capable; then
      _how="For each task below, launch $(sprintbias_subagent_own_fresh polish) whose entire
instruction is the breaker rule, with <task file> set to that task:
---
$(sprintbias_subagent_no_nest)"
    else
      _how="Work the tasks below one at a time; reset your focus before each and
follow the breaker rule, with <task file> set to that task:
---"
    fi
    sprintbias_run -p "You are running the SprintBias breaker on work in review: ${#_files[@]} task(s).
$(sprintbias_orient)

$_how
$(sprintbias_break_rule "<task file>")
---
Tasks:$_list

When every task is done, print one line per task: #<id>  **Breaker**: <its line>,
then: ▸ Breaker: <N> task(s) checked · <N> lost its proof — next: $_next"
    exit 0
  fi

  mkdir -p docs/tmp
  # A plan: the members not yet checked, in parallel lanes (tasks sharing a code
  # file run in turn), as ship does. Re-run one checked task by its id.
  if [ -n "$_plan" ]; then
    _jobs="$MAX_JOBS"
    [ -z "$_JOBS" ] && sprintbias_fast_on && _jobs=4
    _todo=0
    for _p in "${_files[@]}"; do [ -n "$(sprintbias_break_line "$_p")" ] || _todo=$((_todo + 1)); done
    if [ "$_todo" -eq 0 ]; then
      echo "▸ Every member in review of plan $_plan has a Breaker line. Re-run one:  ./sprint.sh polish --break <id>"
      echo "  next: $_next"
      exit 0
    fi
    sprintbias_break_signoff "$_jobs" 0 "${_files[@]}"
    _lost=0; for _id in $SPRINTBIAS_BREAK_LOST; do _lost=$((_lost + 1)); echo "    #$_id has no **Proof**: line — read its ## Test log"; done
    echo ""
    echo "▸ Breaker: $_todo task(s) checked · $_lost lost its proof — next: $_next"
    exit 0
  fi
  _unproven=0
  for _p in "${_files[@]}"; do
    _id="$(task_id "$_p")"
    echo "▸ Breaker on #$_id ($_p)"
    _log="$(sprintbias_log_path break "$(basename "$_p")")"
    _had=0; sprintbias_has_proof "$_p" && _had=1
    if sprintbias_break_run "$_p" "$_log"; then
      _b="$(sprintbias_break_line "$_p")"
      echo "  #$_id  **Breaker**: ${_b:-(no Breaker line written — log: $_log)}"
    else
      echo "  ⚠ #$_id  breaker did not finish (log: $_log)"
    fi
    [ "$_had" -eq 1 ] && ! sprintbias_has_proof "$_p" && { _unproven=$((_unproven + 1)); echo "    No **Proof**: line — read ## Test log in $_p"; } || true
  done
  echo ""
  echo "▸ Breaker: ${#_files[@]} task(s) checked · $_unproven lost its proof — next: $_next"
  exit 0
fi

# ═════════════════════════════════════════════════════════════════════
# MODE: pass — the polish pass (polish-lib.sh) on a plan, a task, or every
# ready scope. The braces group the pass; it always exits.
# ═════════════════════════════════════════════════════════════════════
{
  [ ${#POSITIONAL[@]} -le 1 ] || _usage
  _target="${POSITIONAL[0]:-}"
  _rc=0; _scopes=0
  # _pass LABEL PLAN_FILE FILE… — one scope; counts what is left.
  _pass() {
    local r=0
    _scopes=$((_scopes + 1))
    sprintbias_polish_pass "$1" "$2" "$MAX_JOBS" "$SAFE" "${@:3}" || r=$?
    [ "$r" -eq 0 ] || _rc=1
    echo ""
  }
  _files=()
  case "$_target" in
    plan:*)
      _pf="$(sprintbias_find_plan "${_target#plan:}")" || { echo "✗ No plan ${_target#plan:} in $SPRINTBIAS_PLANS_DIR/" >&2; exit 1; }
      if [ "$(sprintbias_plan_state "$_pf")" != review ]; then
        echo "▸ Plan ${_target#plan:} reads $(sprintbias_plan_state "$_pf"), not review: polish runs once every member is in review."
        echo "  next: ./sprint.sh work plan ${_target#plan:}"
        exit 0
      fi
      while IFS= read -r _p; do [ -n "$_p" ] && _files+=("$_p"); done < <(sprintbias_polish_members "$_pf")
      _pass "plan ${_target#plan:}" "$_pf" ${_files[@]+"${_files[@]}"}
      ;;
    "")
      # Every plan that reads review and is not polished on this code (in a
      # work run: only plans with a member this run built).
      while IFS= read -r _pf; do
        [ -n "$_pf" ] && [ "$(sprintbias_plan_state "$_pf")" = review ] || continue
        _files=()
        while IFS= read -r _p; do [ -n "$_p" ] && _files+=("$_p"); done < <(sprintbias_polish_members "$_pf")
        if [ -n "$_BUILT" ]; then
          _hit=0; for _p in ${_files[@]+"${_files[@]}"}; do case "$_BUILT" in *" ${_p##*/} "*) _hit=1 ;; esac; done
          [ "$_hit" -eq 1 ] || continue
        fi
        if sprintbias_polish_fresh "$(sprintbias_polish_key "$_pf")"; then
          echo "▸ Polish plan $(sprintbias_plan_file_id "$_pf"): skipped, its green suite stamp matches these files"
          continue
        fi
        [ ${#_files[@]} -gt 0 ] && _pass "plan $(sprintbias_plan_file_id "$_pf")" "$_pf" "${_files[@]}"
      done < <(sprintbias_plan_files 2>/dev/null)
      # Landed tasks in no open plan that polish has not seen.
      _files=()
      for _p in docs/tasks/review/*.md; do
        [ -f "$_p" ] && sprintbias_is_task_name "${_p##*/}" || continue
        sprintbias_in_open_plan "$_p" && continue
        sprintbias_is_human_task "$_p" && continue
        sprintbias_has_proof "$_p" || continue
        if [ -n "$_BUILT" ]; then case "$_BUILT" in *" ${_p##*/} "*) ;; *) continue ;; esac
        else grep -q '^\*\*Polished\*\*:' "$_p" && continue; fi
        _files+=("$_p")
      done
      [ ${#_files[@]} -gt 0 ] && _pass "the tasks in no plan" "" "${_files[@]}"
      ;;
    *)
      _p="$_target"; [ -f "$_p" ] || _p="$(sprintbias_task_path "$_target" 2>/dev/null || true)"
      case "$_p" in
        docs/tasks/review/*|docs/tasks/done/*|./docs/tasks/review/*|./docs/tasks/done/*) ;;
        "") echo "✗ No task $_target found." >&2; exit 1 ;;
        *) echo "✗ $_p is not in review; polish checks review/ or done/ work. Land it first: ./sprint.sh work $_target" >&2; exit 1 ;;
      esac
      _pass "task #$(task_id "$_p")" "" "$_p"
      ;;
  esac
  if [ -n "$SB_POLISH_DEFER" ]; then
    :   # the work run prints the suite and the next command
  elif [ "$_scopes" -eq 0 ]; then
    echo "▸ Nothing to polish: no plan reads review unpolished, and no task in review in no plan is new."
    echo "next: ./sprint.sh status"
  elif [ "$_rc" -eq 0 ]; then
    echo "next: ./sprint.sh ship   # sign off (plans: ./sprint.sh ship plan:N)"
  else
    echo "next: ./sprint.sh work   # build what polish filed, then polish again"
  fi
  exit "$_rc"
}
}
