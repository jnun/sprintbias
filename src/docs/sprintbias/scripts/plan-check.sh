#!/usr/bin/env bash
# plan-check.sh — Passive plan health report. See: ./sprint.sh help plan
#
# Invoked as: ./sprint.sh plan check [id]
#
# Bare `plan check` prints one line per plan in the folder words (backlog,
# next, doing, review, done) from lib.sh's sprintbias_plan_summary, the
# line status prints too. `plan check <id>` is one plan's full report.
#
# Passive: shell only. Reads a plan and its members and prints one glance at
# where the plan stands. Changes NOTHING — no task or plan file is created,
# edited, moved, or deleted — and calls no AI. This is the passive inverse of
# `plan start` (gates + moves) and `plan done` (retires on a full pass).
#
# Exit: 0 nothing needs you · 1 misuse (bad id, no plan) · 3 a plan has a
# cause. The causes come from lib.sh's sprintbias_plan_causes alone: held on
# the person's decision, a failed run, a stalled doing/ claim, sent back twice
# or more, no task file, or in review/ with no proof. A plan with a cause keeps
# its folder word and names the cause: "next (held on #N: <question>)". `plan check <id>` prints each as one line.
#
# The full report answers four questions:
#   1. Plan state — computed from the folders, never stamped, with three
#      counts behind it — open, landed, signed off — and flags for review/
#      members without proof and open fix tasks (**Fixes**: #N).
#   2. Lifecycle — which folder each member sits in, with a count rollup.
#   3. Needs you and why — each cause record, then one line per other member not
#      landed naming the reason from the files (open question, unmet
#      dependency, Rework item, Outcome stamp, live run, open fix), each with
#      the command that clears it.
#   4. Definition — undefined / defined / in process / abandoned, derived from
#      the task body (never a stored stamp).
#   5. Shape — member count, critical path, widest set, shared paths and
#      oversized members (lib.sh sprintbias_plan_shape); advice, never a cause.

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/signoff-lib.sh"
PLAN_NEXT=""

PLANS_DIR="docs/plans"

usage() {
  echo "Usage: ./sprint.sh plan check [id]   # plan id, not a task id"
}

# ── Args: one optional plan id ───────────────────────────────────────
if [ "$#" -gt 1 ]; then usage; exit 1; fi
PLAN_ID="${1:-}"
# Set to 1 once any reported plan has a cause; the run then exits 3.
ATTN=0
list_plans() { sprintbias_list_plans; }

# def_state FILE STAGE -> undefined | defined | in-process | abandoned
# The well-formedness question (undefined vs defined) only applies to work not
# yet finished. A member in doing/ is a live or stale claim; a member in
# review/done was necessarily defined enough to be worked, so it reads defined
# (its folder already shows it is finished). Unworkable backlog/next members
# read undefined.
def_state() {
  local file="$1" stage="$2"
  case "$stage" in
    doing)
      # Finished and proven, held only by an older stamp: the next work lands it.
      if sprintbias_proven_complete "$file"; then printf 'defined'; return 0; fi
      case "$(sprintbias_outcome_result "$file")" in
        failed|incomplete) printf 'abandoned' ;;
        *) printf 'in-process' ;;
      esac
      return 0 ;;
    review|done)
      printf 'defined'; return 0 ;;
  esac
  # backlog / next: defined only when it has real success criteria and no open
  # questions holding it out of work.
  if sprintbias_has_open_questions "$file" || ! sprintbias_has_success_criteria "$file"; then
    printf 'undefined'
  else
    printf 'defined'
  fi
}

# count_field N VALUE -> sets _cf to how many records have VALUE in space-separated field N
# (2|3); parameter expansion only, so the rollups start no process.
count_field() {
  local n="$1" val="$2" rec f
  _cf=0
  for rec in "${RECORDS[@]}"; do
    f="${rec#* }"; [ "$n" -eq 2 ] || f="${f#* }"
    [ "${f%% *}" = "$val" ] && _cf=$((_cf + 1))
  done
  return 0
}

# report_plan ID [FILE] -> print one plan's health report (the plan file must
# exist). FILE picks one of several files that share the id.
report_plan() {
  local PLAN_ID="$1" PLAN_FILE="${2:-}" PLAN_TITLE MEMBER_IDS PLAN_STATE
  local UNPROVEN_IDS="" HELD_LINES="" id stage file dstate standing rec
  local OPEN N_REVIEW N_DONE UNPROVEN MISSING TOTAL FIXES _moved HELD _human
  local _counts _roll _def _ht c d WHY_LINES _wid _wtext _wcmd _countline CAUSES _cause_ids
  local _cp _cid _ccause _cev _shape _steps
  [ -n "$PLAN_FILE" ] || PLAN_FILE="$(sprintbias_find_plan "$PLAN_ID")" || return 1

  PLAN_TITLE=$(grep -m1 '^# ' "$PLAN_FILE" 2>/dev/null | tr -d '\r' | sed 's/^# *//')

  # ── Collect members and tally ────────────────────────────────────────

  MEMBER_IDS=$(sprintbias_plan_member_ids "$PLAN_FILE")

  echo "▸ Plan $PLAN_ID health — ${PLAN_TITLE:-$(basename "$PLAN_FILE")}"
  echo ""

  if [ -z "$MEMBER_IDS" ]; then
    echo "  Plan state:  backlog (no members yet)   (computed from the members' folders)"
    echo ""
    echo "Plan $PLAN_ID has no member tasks yet."
    echo "Next: ./sprint.sh chat plan $PLAN_ID"
    return 0
  fi

  # Old bash (3.2, macOS default) has no associative arrays. Collect one
  # "id stage dstate standing" record per member into an indexed array; derive
  # every count by filtering that list, so no `declare -A` is needed.
  RECORDS=()
  UNPROVEN_IDS=""
  HELD_LINES=""
  WHY_LINES=""

  # The counts once, then the causes from them: the one cause computation
  # (lib.sh sprintbias_plan_causes), never re-derived here.
  _countline="$(sprintbias_plan_counts "$PLAN_FILE")"
  CAUSES="$(sprintbias_plan_causes "$PLAN_FILE" "$_countline")"
  _cause_ids=" $(printf '%s\n' "$CAUSES" | cut -d'|' -f2 | tr '\n' ' ') "
  [ -n "$CAUSES" ] && ATTN=1

  for id in $MEMBER_IDS; do
    if ! stage="$(sprintbias_task_stage "$id")"; then
      RECORDS+=("$id missing missing missing")
      continue
    fi
    file="$(sprintbias_task_path "$id")"
    dstate="$(def_state "$file" "$stage")"
    standing="$(sprintbias_member_standing "$id")"
    case "$_cause_ids" in
      *" $id "*) ;;
      *)
        sprintbias_member_why "$id" "$stage" "$file" "$standing" "$PLAN_ID"
        # Free text goes last: read hands the rest of the line, '|' and all,
        # to the last field.
        [ -n "$SPRINTBIAS_WHY_TEXT" ] && WHY_LINES="${WHY_LINES}$id|$SPRINTBIAS_WHY_CMD|$SPRINTBIAS_WHY_TEXT
" ;;
    esac
    [ "$standing" = "unproven" ] && UNPROVEN_IDS="$UNPROVEN_IDS #$id"
    [ "$standing" = "held" ] && HELD_LINES="$HELD_LINES    #$id $(sprintbias_held_label "$id")
"
    RECORDS+=("$id $stage $dstate $standing")
  done

  # ── Plan state ───────────────────────────────────────────────────────
  # Computed from the folders by lib.sh, never stamped. The line shows the
  # word and note bare plan check prints (sprintbias_plan_summary: backlog,
  # next, doing, review, done); PLAN_STATE is the coarse word
  # (sprintbias_plan_state: backlog, open, review, done) the Result switches
  # on. The **Status:** line is plan start's record, not a state.
  read -r OPEN N_REVIEW N_DONE UNPROVEN MISSING TOTAL FIXES _moved HELD _human <<EOF
$_countline
EOF
  PLAN_STATE="$(sprintbias_plan_state "$PLAN_FILE" "$_countline")"
  # Called directly, never in $(...): its globals carry the word and note.
  sprintbias_plan_summary "$PLAN_FILE" >/dev/null

  echo "  Plan state:  $SPRINTBIAS_PLAN_WORD${SPRINTBIAS_PLAN_NOTE:+ ($SPRINTBIAS_PLAN_NOTE)}   (computed from the members' folders)"
  _counts="open $OPEN · in review $N_REVIEW · signed off $N_DONE  (of $TOTAL)"
  [ "$HELD" -gt 0 ] && _counts="$_counts · held $HELD"
  [ "$UNPROVEN" -gt 0 ] && _counts="$_counts · $SPRINTBIAS_UNPROVEN_LABEL $UNPROVEN"
  [ "$MISSING" -gt 0 ] && _counts="$_counts · missing $MISSING"
  echo "  Counts:      $_counts"
  # A run-added member line ends "(fix for #N)", "(decision for #N)" or "(follow-on of #N)".
  awk '{ sub(/\r$/, "") } /^## Member tasks[[:space:]]*$/ { sec = 1; seen = 1; next } sec && /^## / { sec = 0 }
       /^- (\[[ xX]\] )?#[0-9]+/ { k = (sec ? "s" : "a"); match($0, /#[0-9]+/); id = substr($0, RSTART, RLENGTH)
         if (match($0, /\((fix for|decision for|follow-on of) [^()]*\)$/)) add[k] = add[k] (add[k] ? ", " : "") id " " substr($0, RSTART, RLENGTH)
         else own[k] = own[k] (own[k] ? ", " : "") id }
       END { k = seen ? "s" : "a"; if (add[k] != "") printf "  Members:     planned %s · added by runs %s\n", (own[k] != "" ? own[k] : "none"), add[k] }' "$PLAN_FILE"
  echo ""

  # ── Lifecycle rollup ─────────────────────────────────────────────────
  _roll=""
  for stage in "${SPRINTBIAS_STAGES[@]}" missing; do
    count_field 2 "$stage"; c=$_cf
    [ "$c" -gt 0 ] && _roll="$_roll  $stage:$c"
  done
  echo "  Lifecycle: $_roll"

  # ── Definition rollup ────────────────────────────────────────────────
  _def=""
  for d in undefined defined in-process abandoned; do
    count_field 3 "$d"; c=$_cf
    [ "$c" -gt 0 ] && _def="$_def  $d:$c"
  done
  echo "  Definition:$_def"
  echo ""

  # ── Shape: the plan before its members (lib.sh sprintbias_plan_shape) ─
  # Advice only: it moves no exit code and no Next line.
  _shape="$(sprintbias_plan_shape "$PLAN_FILE")"
  [ -n "$_shape" ] && printf '%s\n\n' "$_shape"

  # ── Per-member table ─────────────────────────────────────────────────
  echo "  Member Folder    Definition  Standing"
  for rec in "${RECORDS[@]}"; do
    set -- $rec
    if [ "$2" = "missing" ]; then
      printf '  #%-5s %-8s  %s\n' "$1" "missing" "no task file found"
    elif [ "$4" = "held" ]; then
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "$(sprintbias_held_label "$1")"
    elif [ "$4" = "human" ] && sprintbias_is_safety_hold "$(sprintbias_task_path "$1")"; then
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "your decision — it holds its dependents"
    elif [ "$4" = "human" ] && sprintbias_is_person_task "$(sprintbias_task_path "$1")"; then
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "yours to do — named below"
    elif [ "$4" = "human" ]; then
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "human test — yours to run"
    elif [ "$4" = "landed" ]; then
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "in review"
    elif [ "$4" = "unproven" ]; then
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "$SPRINTBIAS_UNPROVEN_LABEL"
    else
      printf '  #%-5s %-8s  %-10s  %s\n' "$1" "$2" "$3" "${4/-/ }"
    fi
  done

  # ── Each open person-only step, named; agents build past it ──────────
  _steps="$(sprintbias_plan_person_steps "$PLAN_FILE")"
  [ -z "$_steps" ] || { echo ""; printf '%s\n' "$_steps" | sed 's/^/  /'; }

  # ── Flags: what keeps the plan from review ───────────────────────────
  if [ -n "$HELD_LINES" ]; then
    echo ""
    echo "  ⚠ Held (review/ with proof, waiting on its fix task):"
    printf '%s' "$HELD_LINES"
    echo "    Work the fix task; the original lands when every fix it names lands."
  fi
  if [ -n "$UNPROVEN_IDS" ]; then
    echo ""
    echo "  ⚠ $SPRINTBIAS_UNPROVEN_LABEL (review/, no **Proof**: line):$UNPROVEN_IDS"
    echo "    Add the proof line under ## Completed once the targeted tests pass."
  fi
  if [ "$FIXES" -gt 0 ]; then
    echo ""
    echo "  ⚠ Open fix tasks (**Fixes**: field):"
    sprintbias_plan_open_fixes "$PLAN_FILE" | while read -r _fid _tid; do
      echo "    #$_fid fixes #$_tid — in $(sprintbias_task_stage "$_fid")/"
    done
  fi
  if [ "$MISSING" -gt 0 ]; then
    echo ""
    echo "  ⚠ $MISSING member(s) have no task file — listed in the plan but not on disk."
  fi

  # ── Needs you: one line per cause record ────────────────────────────
  if [ -n "$CAUSES" ]; then
    echo ""
    echo "  Needs you:"
    while IFS='|' read -r _cp _cid _ccause _cev; do
      [ -n "$_cid" ] || continue
      printf '  #%-5s %s: %s\n' "$_cid" "$_ccause" "$_cev"
      printf '         → ./sprint.sh %s\n' "$(sprintbias_cause_cmd "$_ccause" "$_cid" "$PLAN_ID")"
    done <<EOF
$CAUSES
EOF
  fi

  # ── Why: one line per other member not landed, from the files ──────
  if [ -n "$WHY_LINES" ]; then
    echo ""
    echo "  Why it is not in review:"
    while IFS='|' read -r _wid _wcmd _wtext; do
      [ -n "$_wid" ] || continue
      printf '  #%-5s %s\n' "$_wid" "$_wtext"
      [ -n "$_wcmd" ] && printf '         → ./sprint.sh %s\n' "$_wcmd"
    done <<EOF
$WHY_LINES
EOF
  fi

  # ── Result, then the one next command ────────────────────────────────
  local _next _first
  echo ""
  if [ -n "$CAUSES" ]; then
    IFS='|' read -r _cp _cid _ccause _cev <<EOF
$CAUSES
EOF
    if [ "$_ccause" = "held" ]; then
      echo "Plan $PLAN_ID reads $SPRINTBIAS_PLAN_WORD (held on $_cev): $(printf '%s\n' "$CAUSES" | grep -c .) cause(s); answer the decision to release it."
    else
      echo "Plan $PLAN_ID reads $SPRINTBIAS_PLAN_WORD (#$_cid $(sprintbias_cause_label "$_ccause")): $(printf '%s\n' "$CAUSES" | grep -c .) cause(s)."
    fi
    _next="$(sprintbias_cause_cmd "$_ccause" "$_cid" "$PLAN_ID")"
    PLAN_NEXT="$_next"
    return 0
  fi
  case "$PLAN_STATE" in
    review)
      echo "Plan $PLAN_ID reads review: every member in review. To close it:"
      sprintbias_plan_close_steps "$PLAN_FILE"
      _next="ship plan:$PLAN_ID" ;;
    done)
      echo "Every member signed off. Retiring writes its history record."
      _next="plan done $PLAN_ID" ;;
    *)
      if [ "$OPEN" -gt 0 ] && [ "$OPEN" -eq "$SPRINTBIAS_PLAN_LIVE" ]; then
        echo "Plan $PLAN_ID's open member(s) are all in progress in a live run or session."
        _next="crew"
      elif [ "$OPEN" -gt 0 ]; then
        echo "Plan $PLAN_ID has $OPEN open member(s); work plan starts any still in backlog/."
        _next="work plan $PLAN_ID"
      elif [ "$FIXES" -gt 0 ]; then
        _first="$(sprintbias_plan_open_fixes "$PLAN_FILE" | awk 'NF {print $1; exit}')"
        echo "An open fix task keeps plan $PLAN_ID from landing."
        _next="work $_first"
      elif [ -n "$UNPROVEN_IDS" ]; then
        _first="$(printf '%s' "$UNPROVEN_IDS" | awk '{sub(/^#/, "", $1); print $1}')"
        echo "A member in review/ has no proof; proof runs its tests and writes the proof line."
        _next="$(sprintbias_proof_cmd "$_first")"
      elif [ "$MISSING" -gt 0 ]; then
        echo "Plan $PLAN_ID lists $MISSING member(s) with no task file; restore them or drop them from the plan."
        _next="chat plan $PLAN_ID"
      elif [ "$HELD" -gt 0 ]; then
        echo "Plan $PLAN_ID is waiting on a held member's fix."
        _next="plan check $PLAN_ID"
      else
        echo "Plan $PLAN_ID has no agent work yet, only its human test."
        _next="chat plan $PLAN_ID"
      fi ;;
  esac
  # A report above (a duplicated id) keeps its command.
  [ -n "$PLAN_NEXT" ] || PLAN_NEXT="$_next"
}

# finish -> end with the one next command, then exit 3 when a plan has a
# cause (a finding, not a crash), else 0.
finish() {
  if [ -n "$PLAN_NEXT" ]; then echo "Next: ./sprint.sh $PLAN_NEXT"; fi
  [ "$ATTN" -eq 1 ] && exit 3
  exit 0
}

# rank_plan -> keep this plan's step as the bare run's Next when it outranks
# the one held (1 first): a cause, doing (paused), review, next, backlog (a
# plan with members before an empty one), then doing (running) and done. Reads the globals
# sprintbias_plan_summary just set.
NEXT_RANK=99
rank_plan() {
  local id="$SPRINTBIAS_PLAN_ID" r cmd
  if [ -n "$SPRINTBIAS_PLAN_CAUSES" ]; then r=1; cmd="plan check $id"; ATTN=1
  else case "$SPRINTBIAS_PLAN_WORD" in
    doing)
      if [ "$SPRINTBIAS_PLAN_HOLD" = "running" ]; then r=7; cmd="plan check $id"
      else r=2; cmd="work plan $id"; fi ;;
    review)  r=3; cmd="ship plan:$id" ;;
    next)    r=4; cmd="work plan $id" ;;
    backlog)
      if [ "$SPRINTBIAS_PLAN_OPEN" -gt 0 ]; then
        r=5; cmd="work plan $id"
      else r=6; cmd="chat plan $id"; fi ;;
    *)       r=8; cmd="plan done $id" ;;
  esac; fi
  if [ "$r" -lt "$NEXT_RANK" ]; then NEXT_RANK="$r"; PLAN_NEXT="$cmd"; fi
}

# ── Pick / resolve plan ──────────────────────────────────────────────
# Bare: one line per plan. An id: that plan's full report.

# Passive view: read the task folders and fields once for the whole run
# (lib.sh sprintbias_task_index_build), here in the parent shell.
sprintbias_task_index_build

if [ -z "$PLAN_ID" ]; then
  ALL_FILES="$(sprintbias_plan_files)"
  if [ -z "$ALL_FILES" ]; then
    echo "No plans yet."
    echo "Next: ./sprint.sh newplan \"<name>\""
    exit 0
  fi
  while IFS= read -r _f; do
    [ -n "$_f" ] || continue
    # Called directly, never in $(...): the line's globals feed rank_plan.
    sprintbias_plan_summary "$_f"
    rank_plan
  done <<EOF
$ALL_FILES
EOF
  echo ""
  echo "One plan's report and why: ./sprint.sh plan check <id>"
  finish
fi

if ! [[ "$PLAN_ID" =~ ^[0-9]+$ ]]; then
  echo "Error: '$PLAN_ID' is not a plan id."
  usage
  exit 1
fi

# Strip leading zeros as a string, never $((10#...)): an oversized id would
# wrap to another number and the error would name a plan nobody typed.
PLAN_ID="${PLAN_ID#"${PLAN_ID%%[!0]*}"}"; PLAN_ID="${PLAN_ID:-0}"
if [ -z "$(sprintbias_plan_files "$PLAN_ID" 2>/dev/null)" ]; then
  echo "Error: No plan found with ID $PLAN_ID in $PLANS_DIR/"
  echo "Existing plans:"
  list_plans
  exit 1
fi

# A started plan's human test takes any check added to a member since the
# last refresh, and is made only once the plan has landed with its test task
# green (signoff-lib.sh sprintbias_plan_ensure_human_test); its test task
# follows the members' **Tests** and **Depends on**; then the index reloads.
while IFS= read -r _f; do
  [ -n "$_f" ] || continue
  _st="$(sprintbias_plan_state "$_f")"
  case "$_st" in backlog|empty) continue ;; esac
  sprintbias_plan_ensure_human_test "$_f" >/dev/null 2>&1 || true
  [ "$_st" = done ] || sprintbias_plan_ensure_test_task "$_f" >/dev/null 2>&1 || true
done <<EOF
$(sprintbias_plan_files "$PLAN_ID" 2>/dev/null)
EOF
sprintbias_task_index_build

# Every file that carries the id reports in turn (after the one duplicate
# warning), so a duplicated id hides neither plan.
_first=1
while IFS= read -r _f; do
  [ -n "$_f" ] || continue
  [ "$_first" -eq 1 ] || echo ""
  _first=0
  report_plan "$PLAN_ID" "$_f"
done <<EOF
$(sprintbias_plan_files "$PLAN_ID")
EOF
finish
