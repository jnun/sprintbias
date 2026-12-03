#!/usr/bin/env bash
# plan-start.sh — Commit a plan's members into next/ (the sprint).
# See: ./sprint.sh help plan
#
# Invoked as: ./sprint.sh plan start [id] [--commit-only]
#
# next/ IS the sprint. Workability is decided before a member is runnable: each
# backlog member is run through the shared workability gate (gate-lib.sh — same
# code `work <id>` runs). READY → stamp + next/; COMPLETE → review/; a
# Done when that names no test stays in backlog/. --commit-only skips the gate for pure backlog→next mv.
#
# Dependency workability (structural, both gated and --commit-only): a member
# may enter next/ only when every **Depends on** prerequisite is already in the
# sprint (next/ or doing/), finished (review/ or done/), or co-promoted in this
# same start. A dep still in backlog/ that is not itself being promoted keeps
# the dependent in backlog/ (or returns it from next/); a dep that is the
# person's decision task lets it enter next/, where work holds it.
#
# Size: move EVERY listed member that is workable — no hard cap on plan size.
# A soft warning prints when the plan has more than 10 members (still promotes
# all workable ones). Plans are free to be larger; the warning is a nudge, not
# a gate.
#
# Misplaced members in next/ (no READY stamp): demote to backlog/ so a bad mv
# is self-healing. Default mode then gates them with everyone else; --commit-only
# leaves them in backlog (not re-promoted unvetted).
#
# Human test: after the start, every member's and the plan's ## Signoff (human)
# items gather into one **Owner**: human task in review/, listed last in the
# plan (sprintbias_plan_ensure_human_test). Only a plan with such items gets one.
#
# Plan state reads from the members' folders; a re-run on a started plan heals
# and gates what is left, interactive or not. Moves use move_file
# (git mv || mv); developer owns commits.

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
# Shared workability review — same implementation as `work <id>`. Every
# surface calls one library so their verdicts and rules never drift.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

PLANS_DIR="docs/plans"
BACKLOG_DIR="docs/tasks/backlog"
NEXT_DIR="docs/tasks/next"
REVIEW_DIR="docs/tasks/review"

# ── Args: plan id (any position) + optional --commit-only / --model ──
# --model <id> pins the model for this run; read before gate_init resolves
# MODEL_GATE (sprintbias_plan_args).
COMMIT_ONLY=0
PLAN_ID=""
sprintbias_plan_args --model-only "$@"
for _arg in ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}; do
  case "$_arg" in
    --commit-only) COMMIT_ONLY=1 ;;
    -*)
      echo "✗ Unknown flag: $_arg" >&2
      echo "Usage: ./sprint.sh plan start [id] [--commit-only] [--model <id>]" >&2
      exit 1
      ;;
    *)
      if [ -z "$PLAN_ID" ]; then
        PLAN_ID="$_arg"
      else
        echo "✗ Unexpected argument: $_arg" >&2
        echo "Usage: ./sprint.sh plan start [id] [--commit-only] [--model <id>]" >&2
        exit 1
      fi
      ;;
  esac
done
unset _arg

# ── Plan helpers ─────────────────────────────────────────────────────

list_plans() { sprintbias_list_plans; }

# Extract ## Goal body (until next ## heading), HTML comments stripped, first
# non-empty lines collapsed. Guidance comments in the section are ignored so
# only the author's prose is returned.
plan_goal_text() {
  local f="$1"
  awk '
    BEGIN{g=0; c=0}
    /^## Goal/{g=1; next}
    g && /^## /{exit}
    !g{next}
    {
      line=$0
      while (1) {
        if (c) {
          idx=index(line, "-->")
          if (idx==0) { line=""; break }
          line=substr(line, idx+3); c=0
        } else {
          idx=index(line, "<!--")
          if (idx==0) break
          rest=substr(line, idx+4)
          cidx=index(rest, "-->")
          if (cidx==0) { line=substr(line,1,idx-1); c=1; break }
          line=substr(line,1,idx-1) substr(rest, cidx+3)
        }
      }
      gsub(/^[ \t]+|[ \t]+$/, "", line)
      if (length(line)) print line
    }
  ' "$f" | head -5 | tr '\n' ' ' | sed 's/[[:space:]]\{1,\}/ /g; s/^ //; s/ $//'
}

# ── Pick / resolve plan ──────────────────────────────────────────────

if [ -z "$PLAN_ID" ]; then
  echo "▸ plan start — pick a plan to commit into next/"
  echo ""
  if [ -z "$(sprintbias_plan_files 2>/dev/null)" ]; then
    echo "No plans yet. Author one first:"
    echo "  ./sprint.sh newplan \"<name>\""
    echo "  ./sprint.sh chat plan <id>"
    exit 1
  fi
  echo "Plans:"
  list_plans
  echo ""
  if [ -t 0 ] && [ -t 1 ]; then
    printf "Plan id to start (or blank to cancel): "
    read -r PLAN_ID </dev/tty 2>/dev/null || PLAN_ID=""
  else
    echo "Usage: ./sprint.sh plan start <id>"
    exit 1
  fi
  [ -n "$PLAN_ID" ] || { echo "Cancelled."; exit 0; }
fi

if ! [[ "$PLAN_ID" =~ ^[0-9]+$ ]]; then
  echo "Error: '$PLAN_ID' is not a plan id."
  echo "Usage: ./sprint.sh plan start [id]   # plan id, not a task id"
  exit 1
fi

if ! PLAN_FILE="$(sprintbias_pick_plan "$PLAN_ID")"; then
  echo "Error: No plan found with ID $PLAN_ID in $PLANS_DIR/"
  echo "Existing plans:"
  list_plans
  exit 1
fi

# A plan's state reads from its members' folders (an old **Status:** line is
# ignored): every member in backlog/ is a first start; one past backlog/ is a
# re-run, which heals misplaced next/ members and gates what is left.
RERUN=0
[ "$(sprintbias_plan_state "$PLAN_FILE")" = backlog ] || RERUN=1

echo "▸ Starting plan: $(basename "$PLAN_FILE")"
# The gate grounds each member in the project map — flag drift first (no AI;
# silent when current); a run (pipeline.sh) checked once already and says so.
[ -n "${_SPRINTBIAS_MAP_CHECKED:-}" ] || sprintbias_profile_check >&2 || true
unset _SPRINTBIAS_MAP_CHECKED
echo ""
if [ "$RERUN" -eq 1 ]; then
  echo "  Plan already started — checking members."
  echo ""
fi

# ── Collect members ──────────────────────────────────────────────────
# Every listed member is in scope — no hard cap. Soft warn only when large.

MEMBER_IDS=$(sprintbias_plan_member_ids "$PLAN_FILE")
if [ -z "$MEMBER_IDS" ]; then
  echo "Plan $PLAN_ID has no member tasks."
  echo "Add members with: ./sprint.sh chat plan $PLAN_ID"
  exit 1
fi

MEMBER_COUNT=0
for _ in $MEMBER_IDS; do MEMBER_COUNT=$((MEMBER_COUNT + 1)); done
# Soft size nudge only — still promotes every member. Not a refuse threshold.
PLAN_SIZE_WARN=10
if [ "$MEMBER_COUNT" -gt "$PLAN_SIZE_WARN" ]; then
  echo "⚠ Plan $PLAN_ID has $MEMBER_COUNT members (over $PLAN_SIZE_WARN)."
  echo "  Promoting all of them — plan start has no hard member cap."
  echo "  If next/ feels unwieldy, split into smaller plans later; size alone does not block start."
  echo ""
fi

# Oversized members (lib.sh sprintbias_plan_shape, the rule plan check uses):
# a warning only; the plan starts anyway.
_shape_flags="$(sprintbias_plan_shape "$PLAN_FILE" flags)"
if [ -n "$_shape_flags" ]; then
  printf '%s\n' "$_shape_flags"
  echo "  Starting anyway; ./sprint.sh plan think $PLAN_ID splits them."
  echo ""
fi

mkdir -p "$BACKLOG_DIR" "$NEXT_DIR"

# Preflight: classify every member before any move into next/.
# next/ without a READY stamp is treated as accidental — demote to backlog/
# so the sprint only holds stamped work. Default mode then gates those files
# with the rest of the backlog; --commit-only leaves them in backlog.
declare -a MOVE_PATHS=() MOVE_NAMES=()
declare -a SKIP_NEXT=() SKIP_PAST=()
declare -a MISSING_IDS=()
DEMOTED=0

for id in $MEMBER_IDS; do
  if ! fpath=$(sprintbias_task_path "$id"); then
    MISSING_IDS+=("$id")
    continue
  fi
  stage="${fpath#docs/tasks/}"; stage="${stage%%/*}"
  name=$(basename "$fpath")
  # The plan's human test is the person's; it never enters the sprint. Nor
  # does person-only work (Owner: human): it stays where it is for the person.
  if sprintbias_is_person_task "$fpath"; then
    case "$stage" in done) ;; *)
      echo "  · yours (**Owner**: human), stays in $stage/: #$id $name → done it? ./sprint.sh ship --accept $id" ;;
    esac
    continue
  fi
  sprintbias_is_human_task "$fpath" && continue
  case "$stage" in
    backlog)
      MOVE_PATHS+=("$fpath")
      MOVE_NAMES+=("$name")
      ;;
    next)
      if [ "$(sprintbias_review_verdict "$fpath")" = "READY" ]; then
        SKIP_NEXT+=("#$id $name")
      else
        # Not stamped READY — wrong place. Park in backlog.
        dest="$BACKLOG_DIR/$name"
        if [ -e "$dest" ]; then
          echo "  ⚠ in next/ unvetted but backlog already has $name — left in next/"
        else
          move_file "$fpath" "$dest"
          echo "  · in next/ unvetted → backlog/: #$id $name"
          DEMOTED=$((DEMOTED + 1))
          # Default start will gate+move if workable; --commit-only does not
          # re-push unvetted work into next/.
          if [ "$COMMIT_ONLY" -eq 0 ]; then
            MOVE_PATHS+=("$dest")
            MOVE_NAMES+=("$name")
          fi
        fi
      fi
      ;;
    doing|review|done)
      SKIP_PAST+=("#$id $name ($stage/)")
      ;;
  esac
done

# Hard errors first: dangling members
if [ ${#MISSING_IDS[@]} -gt 0 ]; then
  echo "✗ Dangling member(s) — no task file found:"
  for id in "${MISSING_IDS[@]}"; do
    echo "    #$id"
  done
  echo "  Fix the plan member list (chat plan $PLAN_ID) and re-run."
  exit 1
fi

# ── Reconcile the Plan reverse index ─────────────────────────────────
# The plan file is the membership authority; refresh each member's **Plan**
# field to match. sprintbias_plan_index_drift --fix scans every open task, so it
# also clears a stale **Plan** on a task that was removed from this plan (its
# primary falls back to another plan or none). Migrate on touch — done/ is left
# untouched. Runs before the gate; the Plan field is independent of stage.
PLAN_SYNCED=$(sprintbias_plan_index_drift --fix | wc -l | tr -d '[:space:]')
if [ "${PLAN_SYNCED:-0}" -gt 0 ] 2>/dev/null; then
  echo "  · synced Plan on $PLAN_SYNCED task(s)"
fi

# ── Dependency workability filter ────────────────────────────────────
# Audit **Depends on** before any move into next/. Co-start candidates (backlog
# members in MOVE_*) count as sprint-ready once they themselves clear this
# filter — so A→B both in the plan can enter next/ together. A dep still in
# backlog/ that is NOT a co-start candidate holds the dependent
# out of next/. READY next/ members with the same gap are demoted to backlog/.
HELD_DEP=0

# Candidate ids being considered for next/ / stay-in-next this run.
_cand_ids=""
if [ ${#MOVE_NAMES[@]} -gt 0 ]; then
  for _n in "${MOVE_NAMES[@]}"; do
    _cand_ids="$_cand_ids ${_n%%-*}"
  done
fi
if [ ${#SKIP_NEXT[@]} -gt 0 ]; then
  for _line in "${SKIP_NEXT[@]}"; do
    _rid="$(printf '%s' "$_line" | grep -oE '[0-9]+' | head -1)"
    [ -n "$_rid" ] || continue
    _cand_ids="$_cand_ids $_rid"
  done
fi

# Fixed-point: an id is workable when every outside-sprint dep is itself a
# workable co-start candidate (or there are no such deps).
_workable=""
_changed=1
while [ "$_changed" -eq 1 ]; do
  _changed=0
  for _cid in $_cand_ids; do
    case " $_workable " in *" $_cid "*) continue ;; esac
    _cpath="$(sprintbias_task_path "$_cid" 2>/dev/null || true)"
    [ -n "$_cpath" ] || continue
    _outside="$(sprintbias_deps_not_sprint_ready "$_cpath")"
    _pending=0
    _hard=""
    for _d in $_outside; do
      case " $_workable " in
        *" $_d "*) continue ;;  # co-start already cleared
      esac
      case " $_cand_ids " in
        *" $_d "*) _pending=1 ;;  # may clear on a later pass
        *) _hard="${_hard} $_d" ;;
      esac
    done
    if [ -z "$_hard" ] && [ "$_pending" -eq 0 ]; then
      _workable="$_workable $_cid"
      _changed=1
    fi
  done
done
_workable=" ${_workable} "

# Format "depends on #N (stage/)" for hold messages; skip co-candidates.
_held_dep_bits() {
  local file="$1" outside d stage bits=""
  outside="$(sprintbias_deps_not_sprint_ready "$file")"
  for d in $outside; do
    case " $_cand_ids " in *" $d "*) continue ;; esac
    stage="$(sprintbias_task_stage "$d" 2>/dev/null || true)"
    [ -n "$stage" ] || stage="?"
    [ -n "$bits" ] && bits="$bits, "
    bits="${bits}#${d} (${stage}/)"
  done
  if [ -n "$bits" ]; then
    printf '%s' "$bits"
  else
    printf 'unresolved co-start deps'
  fi
}

# Rebuild MOVE_* keeping only workable candidates; report holds.
if [ ${#MOVE_PATHS[@]} -gt 0 ]; then
  _new_paths=()
  _new_names=()
  i=0
  while [ "$i" -lt "${#MOVE_PATHS[@]}" ]; do
    _src="${MOVE_PATHS[$i]}"
    _name="${MOVE_NAMES[$i]}"
    _id="${_name%%-*}"
    case "$_workable" in
      *" $_id "*)
        _new_paths+=("$_src")
        _new_names+=("$_name")
        ;;
      *)
        _bits="$(_held_dep_bits "$_src")"
        echo "  ⊘ held (deps not in next/): #${_id} depends on ${_bits} — left in $(basename "$(dirname "$_src")")/"
        echo "    A task is workable for next/ only when every dependency is in next/"
        echo "    (or doing/review/done), or co-promoted in this start."
        echo "    Add the dep to this plan:  ./sprint.sh chat plan $PLAN_ID"
        HELD_DEP=$((HELD_DEP + 1))
        ;;
    esac
    i=$((i + 1))
  done
  MOVE_PATHS=("${_new_paths[@]+"${_new_paths[@]}"}")
  MOVE_NAMES=("${_new_names[@]+"${_new_names[@]}"}")
fi

# Demote READY next/ members whose deps are still outside the sprint.
if [ ${#SKIP_NEXT[@]} -gt 0 ]; then
  _keep_next=()
  for _line in "${SKIP_NEXT[@]}"; do
    _rid="$(printf '%s' "$_line" | grep -oE '[0-9]+' | head -1)"
    _rname="$(printf '%s' "$_line" | sed 's/^#[0-9][0-9]*[[:space:]]*//')"
    case "$_workable" in
      *" $_rid "*)
        _keep_next+=("$_line")
        ;;
      *)
        _rpath="$(sprintbias_task_path "$_rid" 2>/dev/null || true)"
        _bits="unresolved co-start deps"
        [ -n "$_rpath" ] && _bits="$(_held_dep_bits "$_rpath")"
        dest="$BACKLOG_DIR/$_rname"
        if [ -e "$dest" ]; then
          echo "  ⚠ deps not in next/ but backlog already has $_rname — left in next/"
          _keep_next+=("$_line")
        elif [ -n "$_rpath" ]; then
          move_file "$_rpath" "$dest"
          echo "  ⊘ held (deps not in next/): #${_rid} depends on ${_bits} — demoted next/ → backlog/"
          DEMOTED=$((DEMOTED + 1))
          HELD_DEP=$((HELD_DEP + 1))
        else
          _keep_next+=("$_line")
        fi
        ;;
    esac
  done
  SKIP_NEXT=("${_keep_next[@]+"${_keep_next[@]}"}")
fi
unset -f _held_dep_bits
unset _cand_ids _workable _changed _cid _cpath _outside _pending _hard _d
unset _new_paths _new_names _src _name _id _bits _keep_next
unset _rid _rname _rpath _n _line dest i

# Notices for skips
if [ ${#SKIP_NEXT[@]} -gt 0 ]; then
  for line in "${SKIP_NEXT[@]}"; do
    echo "  · already in next/: $line"
  done
fi
if [ ${#SKIP_PAST[@]} -gt 0 ]; then
  for line in "${SKIP_PAST[@]}"; do
    echo "  · past next/ (skipped): $line"
  done
fi

# ── Gate / move backlog members ───────────────────────────────────
# Default: gate each backlog member in place; only READY is promoted into
# next/. --commit-only skips the gate for a pure filesystem move.

READY_MOVED=0   # READY members promoted into next/
BACKLOG_CT=0    # Done when names no test, stays in backlog/
declare -a HELD_LINES=()      # READY members held on a decision only the person makes
COMPLETE_CT=0  # graded COMPLETE, moved to review/
ERR_CT=0        # gate errored, member left in backlog/
EMITTED=0       # a review prompt was emitted for the surrounding agent to run
PERSON_CT=0     # graded person work (Owner: human), kept in backlog/

if [ "$COMMIT_ONLY" -eq 1 ]; then
  # Pure filesystem move — no AI, no vetting.
  if [ ${#MOVE_PATHS[@]} -gt 0 ]; then
    i=0
    while [ "$i" -lt "${#MOVE_PATHS[@]}" ]; do
      src="${MOVE_PATHS[$i]}"
      name="${MOVE_NAMES[$i]}"
      dest="$NEXT_DIR/$name"
      if [ -e "$dest" ]; then
        echo "  ⚠ destination exists, skipping: $dest"
      else
        move_file "$src" "$dest"
        echo "  → $name  backlog/ → next/"
        READY_MOVED=$((READY_MOVED + 1))
      fi
      i=$((i + 1))
    done
  fi
elif [ ${#MOVE_PATHS[@]} -gt 0 ]; then
  mkdir -p docs/tmp
  # READY_DIR = next/: only what grades READY is promoted into the sprint;
  # COMPLETE → review/, no-test Done when → backlog/ (inside the shared gate).
  sprintbias_gate_init plan "$NEXT_DIR" "$NEXT_DIR"
  # Surface the resolved gate model before the CLI session starts so a pin
  # (config MODEL_GATE / MODEL_DEFAULT, --model, or tier default) is visible
  # — not only the provider's later "session started (…)" line.
  if [ -n "${SPRINTBIAS_GATE_MODEL:-}" ]; then
    echo "  Model: $SPRINTBIAS_GATE_MODEL (readiness check)"
  fi

  # Orchestration-capable emit fast path: one subagent per member, in parallel.
  # The agent runs each review and move per folded-in instructions.
  # Only worth the orchestration for more than one member.
  if [ "$(sprintbias_ai_mode)" = "emit" ] && sprintbias_orchestration_capable \
     && [ ${#MOVE_PATHS[@]} -gt 1 ]; then
    sprintbias_gate_parallel "${MOVE_PATHS[@]}"
    EMITTED=1
  else
    for src in "${MOVE_PATHS[@]}"; do
      name="$(basename "$src")"
      echo "▸ Gating: $name"
      sprintbias_gate_review "$src"
      case "$SPRINTBIAS_GATE_VERDICT" in
        EMIT)    EMITTED=1 ;;
        READY)   READY_MOVED=$((READY_MOVED + 1)); echo "  ✓ → next/: $name"
                 if [ -n "${SPRINTBIAS_GATE_HELD:-}" ]; then
                   HELD_LINES+=("#${name%%-*} held on #$SPRINTBIAS_GATE_HELD, a decision only you can make → answer it, then ./sprint.sh ship --accept $SPRINTBIAS_GATE_HELD")
                 fi ;;
        PERSON)  PERSON_CT=$((PERSON_CT + 1))
                 echo "  ⊘ yours → stays in backlog/: $name (**Owner**: human, only you can do it)"
                 echo "    Done it? → ./sprint.sh ship --accept ${name%%-*}" ;;
        BACKLOG) BACKLOG_CT=$((BACKLOG_CT + 1))
                 echo "  ⊘ stays in backlog/: $name — Done when names no test or command → ./sprint.sh chat ${name%%-*}" ;;
        COMPLETE) COMPLETE_CT=$((COMPLETE_CT + 1)); echo "  ✓ COMPLETE → review/: $name" ;;
        NOSTAMP|FAILED)
          ERR_CT=$((ERR_CT + 1))
          echo "  ✗ readiness check $SPRINTBIAS_GATE_VERDICT: $name — left in $(basename "$(dirname "$src")")/"
          [ -n "$SPRINTBIAS_GATE_LOG" ] && echo "    log: $SPRINTBIAS_GATE_LOG"
          ;;
      esac
    done
  fi
fi

# ── Summary ──────────────────────────────────────────────────────────
echo ""
if [ "$EMITTED" -eq 1 ]; then
  echo "▸ Plan $PLAN_ID ($MEMBER_COUNT members): gating ${#MOVE_PATHS[@]} member(s) — run the review prompt(s) above."
  echo "  Check every listed member (no subset). READY → next/, COMPLETE → review/, no-test Done when → backlog/."
elif [ "$COMMIT_ONLY" -eq 1 ]; then
  echo "▸ Plan $PLAN_ID committed (--commit-only): $MEMBER_COUNT members — moved $READY_MOVED into next/ (readiness check skipped — not vetted)"
  [ "$DEMOTED" -gt 0 ] && echo "  (demoted $DEMOTED unstamped next/ → backlog/)"
else
  echo "▸ Plan $PLAN_ID started ($MEMBER_COUNT members): $READY_MOVED ready → next/, $BACKLOG_CT to define, $COMPLETE_CT complete"
  [ "$PERSON_CT" -gt 0 ] && echo "  ($PERSON_CT yours — person work kept in backlog/; close each with ./sprint.sh ship --accept <id>)"
  [ "$DEMOTED" -gt 0 ] && echo "  (demoted $DEMOTED unstamped next/ → backlog/ before the readiness check)"
  [ "$ERR_CT" -gt 0 ] && echo "  ($ERR_CT readiness check error(s), left in place; logs above) → retry: ./sprint.sh plan start $PLAN_ID"
fi
[ ${#SKIP_NEXT[@]} -gt 0 ] && echo "  (already in next/: ${#SKIP_NEXT[@]})"
[ ${#SKIP_PAST[@]} -gt 0 ] && echo "  (already past next/: ${#SKIP_PAST[@]})"
[ "${HELD_DEP:-0}" -gt 0 ] && echo "  (held — deps not in next/: $HELD_DEP) → add each dep to the plan: ./sprint.sh chat plan $PLAN_ID"
# Each member held on the person's decision, with the one command that frees it.
for _hl in ${HELD_LINES[@]+"${HELD_LINES[@]}"}; do
  echo "  ⊘ $_hl"
done
unset _hl

# One human test per plan: every member's and the plan's Signoff (human) items
# in a single task, parked in review/ for the person. Agents never wait on it.
HUMAN_TEST="$(sprintbias_plan_ensure_human_test "$PLAN_FILE" || true)"
if [ -n "$HUMAN_TEST" ]; then
  echo ""
  echo "  Human test: $HUMAN_TEST"
  echo "    Every person-only check in this plan, in one task. Agents build on"
  echo "    assumptions and keep moving. When the plan lands, run its checks, then:"
  echo "    → ./sprint.sh ship plan:$PLAN_ID"
fi

GOAL="$(plan_goal_text "$PLAN_FILE")"
if [ -n "$GOAL" ]; then
  echo ""
  echo "  Goal: $GOAL"
fi

# Export for the parent (work) and any child process in this shell tree.
# shellcheck disable=SC2034
export SPRINTBIAS_ACTIVE_PLAN_ID="$PLAN_ID"
export SPRINTBIAS_ACTIVE_PLAN_FILE="$PLAN_FILE"
export SPRINTBIAS_ACTIVE_PLAN_GOAL="${GOAL:-}"

echo ""
echo "Next: ./sprint.sh work"
exit 0
