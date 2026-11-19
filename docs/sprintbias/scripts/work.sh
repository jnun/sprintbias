#!/usr/bin/env bash
# work.sh — Execute tasks from next/. See: ./sprint.sh help work

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# ── Argument parsing ────────────────────────────────────────────────
# One plan-target reader (lib.sh): plan N / plan:N is a plan; a bare number is
# a task. A bare N with no task but a plan N stops with "Did you mean".
sprintbias_plan_args --bare "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
MAX_TASKS=999
PARALLEL=0
MAX_JOBS=2
SPRINTBIAS_SKIP_DRIFT_CHECK=1
RUN_AUDIT=0
RUN_EXCELLENCE=0
# BREAK (plan | on | off) picks when the breaker runs; --no-break (or
# BREAK=off) skips it and the plan-mode audit.
NO_BREAK=0
FORCE=0
# --dry-run prints the queue this run would work (and the person-only tasks it
# leaves alone), then stops: no gate, no moves, no AI.
DRY_RUN=0
_NO_LIMITS=0
_next_is_jobs=0
_next_is_model=0
_next_is_count=0
_next_is_plan=0
_STEADY=0
VERBOSE=0
# A bare number is now a TASK ID (work just that one task). The old
# "run at most N" cap moved behind the `count` sub-word. _SINGLE latches
# the single-named-task path so the queue scan / readiness gate / prereq
# drain are skipped for it.
TASK_ID=""
_SINGLE=0
# `plan N` narrows the queue to plan N's members; the rest of next/ waits.
PLAN_ID=""
_JOBS=""
for arg in "$@"; do
  if [ "$_next_is_jobs" -eq 1 ]; then
    # Validate like `count N`: a non-numeric --jobs would otherwise slip through
    # to the parallel launch loop, where `[ 0 -lt abc ]` fails as *false* and the
    # run silently launches nothing instead of erroring.
    case "$arg" in
      ''|*[!0-9]*) echo "✗ --jobs needs a number: ./sprint.sh work --jobs N" >&2; exit 1 ;;
      0)           echo "✗ --jobs needs a number 1 or greater" >&2; exit 1 ;;
      *)           PARALLEL=1; _JOBS="$arg" ;;
    esac
    _next_is_jobs=0
    continue
  fi
  # --model <id> pins the model for THIS run only by exporting the resolver's
  # per-run lever (SPRINTBIAS_MODEL_DEFAULT) — no config edit. See ./sprint.sh model.
  if [ "$_next_is_model" -eq 1 ]; then
    [ -n "$arg" ] || { echo "✗ --model needs a model id" >&2; exit 1; }
    export SPRINTBIAS_MODEL_DEFAULT="$arg"
    _next_is_model=0
    continue
  fi
  if [ "$_next_is_plan" -eq 1 ]; then
    case "$arg" in
      ''|*[!0-9]*) echo "✗ plan needs a number: ./sprint.sh work plan N" >&2; exit 1 ;;
      *) PLAN_ID="$arg" ;;
    esac
    _next_is_plan=0
    continue
  fi
  # `count N` restores the old "run at most N tasks" cap under a plain-language
  # sub-word, freeing the bare number to mean a task id.
  if [ "$_next_is_count" -eq 1 ]; then
    case "$arg" in
      ''|*[!0-9]*) echo "✗ count needs a number: ./sprint.sh work count N" >&2; exit 1 ;;
      *) MAX_TASKS="$arg" ;;
    esac
    _next_is_count=0
    continue
  fi
  case "$arg" in
    --drift)      SPRINTBIAS_SKIP_DRIFT_CHECK=0 ;;
    --audit)      RUN_AUDIT=1 ;;
    --excellence) RUN_EXCELLENCE=1 ;;
    --no-break)   NO_BREAK=1 ;;
    --parallel) PARALLEL=1 ;;
    --fast)     PARALLEL=1; MAX_JOBS=4; export SPRINTBIAS_FAST=on ;;
    --steady)   export SPRINTBIAS_FAST=off; _STEADY=1 ;;
    --max)      _NO_LIMITS=1 ;;
    --force)    FORCE=1 ;;
    --dry-run)  DRY_RUN=1 ;;
    --assist)   _ASSIST=1 ;;
    --jobs)     _next_is_jobs=1 ;;
    --model)    _next_is_model=1 ;;
    --verbose)  VERBOSE=1 ;;
    plan)       _next_is_plan=1 ;;
    plan:[0-9]*) PLAN_ID="${arg#plan:}" ;;
    count)      _next_is_count=1 ;;
    # A bare number is a TASK ID — work just that task. Two ids is a usage
    # error, not "work both"; the count cap now lives behind `count N`.
    [0-9]*)
      if [ -n "$TASK_ID" ]; then
        echo "✗ work takes one task id — got '$TASK_ID' and '$arg'" >&2
        echo "  For a count cap use: ./sprint.sh work count N" >&2
        exit 1
      fi
      TASK_ID="$arg"
      ;;
    # No silent ignore: an unknown flag or stray token is a mistake, not a no-op.
    *) echo "✗ Unknown argument: $arg" >&2; echo "  See: ./sprint.sh help work" >&2; exit 1 ;;
  esac
done
[ "$_next_is_jobs" -eq 1 ] && { echo "✗ --jobs needs a number" >&2; exit 1; }
[ "$_next_is_model" -eq 1 ] && { echo "✗ --model needs a model id" >&2; exit 1; }
[ "$_next_is_count" -eq 1 ] && { echo "✗ count needs a number: ./sprint.sh work count N" >&2; exit 1; }
[ "$_next_is_plan" -eq 1 ] && { echo "✗ plan needs a number: ./sprint.sh work plan N" >&2; exit 1; }
[ -n "$PLAN_ID" ] && [ -n "$TASK_ID" ] && { echo "✗ work takes a task id or plan N, not both" >&2; exit 1; }
unset _next_is_jobs _next_is_model _next_is_count _next_is_plan

# ── Interactive assist mode ─────────────────────────────────────────
if [ "${_ASSIST:-0}" -eq 1 ]; then
  echo ""
  echo "  ┌─────────────────────────────────────────┐"
  echo "  │         SprintBias Task Runner             │"
  echo "  └─────────────────────────────────────────┘"
  echo ""
  echo "  Pick a run mode:"
  echo ""
  echo "  1) Steady                --steady (one task at a time)"
  echo "  2) Fast mode             --fast (no permission prompts, 4 jobs)"
  echo "  3) Full quality          --max --audit --excellence (correctness + excellence)"
  echo "  4) Full quality + fast   --max --audit --excellence --fast"
  echo ""
  printf "  Choice [1-4]: "
  read -r _choice </dev/tty 2>/dev/null || _choice="1"
  echo ""
  case "$_choice" in
    1) set -- --steady ;;
    2) set -- --fast ;;
    3) set -- --max --audit --excellence ;;
    4) set -- --max --audit --excellence --fast ;;
    *) echo "  Invalid choice, running steady."; set -- --steady ;;
  esac

  # Re-parse the selected flags
  MAX_TASKS=999; PARALLEL=0; MAX_JOBS=2; RUN_AUDIT=0; RUN_EXCELLENCE=0
  _NO_LIMITS=0; SPRINTBIAS_SKIP_DRIFT_CHECK=1; _STEADY=0; _JOBS=""
  for arg in "$@"; do
    case "$arg" in
      --drift)      SPRINTBIAS_SKIP_DRIFT_CHECK=0 ;;
      --audit)      RUN_AUDIT=1 ;;
      --excellence) RUN_EXCELLENCE=1 ;;
      --parallel) PARALLEL=1 ;;
      --fast)     PARALLEL=1; MAX_JOBS=4; export SPRINTBIAS_FAST=on ;;
      --steady)   export SPRINTBIAS_FAST=off; _STEADY=1 ;;
      --max)      _NO_LIMITS=1 ;;
    esac
  done
fi
unset _ASSIST

NEXT_DIR="docs/tasks/next"
WORKING_DIR="docs/tasks/doing"
REVIEW_DIR="docs/tasks/review"
BLOCKED_DIR="docs/tasks/blocked"
BACKLOG_DIR="docs/tasks/backlog"
LOG_DIR="docs/tmp"
# SPRINTBIAS_SLOT: the parallel pool gives each job a number from 1 to --jobs
# (_free_slot) that the project's test setup may map to its own test database.
# Every other run (sequential, a single task, the parent pool itself) runs
# with it unset, even when the caller had one, so the project's default test
# setup runs as it always has.
unset SPRINTBIAS_SLOT
# Basenames that land in review/ this run (human sign-off or promote).
TO_REVIEW=()
# Tasks that did NOT complete this run (hard fail, incomplete, or drift-blocked).
# Each element packs "name<US>result<US>dir<US>reason" for the closing recap.
FAIL_DELIM=$'\x1f'
TO_FAIL=()

# ── Config ───────────────────────────────────────────────────────────
# (lib.sh is sourced at the top: the plan-target reader needs it.)

# Fast mode runs the queue in parallel at 4 jobs with no flag. --jobs N sets
# the count (whatever its position); --steady runs one task at a time.
[ -n "$_JOBS" ] && MAX_JOBS="$_JOBS"
sprintbias_fast_parallel "$_STEADY"
unset _STEADY _JOBS

# Breaker: a fresh-context agent tries to break landed work. BREAK=plan (the
# default) runs it per task only on a task in no plan (_break_this); a plan
# member lands on proof and gets the read-only audit beside its dependents
# (_audit_wanted), and the breaker runs once over the plan at promote plan:N.
# BREAK=on runs it after every task; BREAK=off or --no-break runs neither.
BREAK_MODE="$(sprintbias_break_mode)"
RUN_BREAK=0
[ "$NO_BREAK" -eq 0 ] && [ "$BREAK_MODE" != off ] && RUN_BREAK=1

# Checks: the Check: lines in the policy docs, read once per run. They run as
# each task lands (_land_checks) and again at promote.
_CHECKS_LIST="$(sprintbias_policy_checks)"

# Shared workability gate — same code `gate` and `plan start` run. `work N`
# reuses it to screen-and-promote a named backlog/blocked task inline instead
# of growing work's own argument surface.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

# Record a basename that moved to review/ this run.
_note_review() {
  TO_REVIEW+=("$1")
}

# Record a task that did not complete this run, for the closing recap.
#   _note_fail NAME RESULT DIR REASON   RESULT ∈ failed|incomplete|budget|blocked
_note_fail() {
  TO_FAIL+=("$1${FAIL_DELIM}$2${FAIL_DELIM}$3${FAIL_DELIM}$4")
}

# To run one invocation against a different CLI or mode, prefix the command:
#   SPRINTBIAS_CLI=codex ./sprint.sh work       (exec that CLI in a plain terminal)
#   SPRINTBIAS_MODE=emit ./sprint.sh work       (force prompt emit for any agent)

MODEL="$(sprintbias_tier_model WORK)"

TOOLS="Read,Edit,Write,Bash,Grep,Glob,Agent"
PERMISSIONS="auto"

# No turn cap: readiness (gate) gates entry, and on a tier that supports
# spending caps (today Claude Code) the budget below is the backstop. A turn cap
# decapitates normal runs mid-work and mislabels them "too complex" — a healthy
# task run is ~25-30 turns.
# --max removes the budget cap where one is armed; on a capless tier there was
# never a cap to remove, so it is silently a no-op. Exported empty, so the
# --audit / --excellence passes (polish.sh, which re-reads config) run uncapped too.
if [ "$_NO_LIMITS" -eq 1 ]; then
  export SPRINTBIAS_BUDGET_WORK="" SPRINTBIAS_BUDGET_AUDIT="" SPRINTBIAS_BUDGET_BREAK=""
fi
unset _NO_LIMITS

# ── Preflight ───────────────────────────────────────────────────────
# run_with_timeout comes from lib.sh. In emit mode no CLI binary is needed;
# in exec mode sprintbias_ai_mode already verified the binary exists.
DRIFT_TIMEOUT=120
AI_MODE="$(sprintbias_ai_mode)"

mkdir -p "$LOG_DIR"

for dir in "$NEXT_DIR" "$WORKING_DIR" "$REVIEW_DIR" "$BLOCKED_DIR"; do
  if [ ! -d "$dir" ]; then
    echo "✗ Missing directory: $dir"
    exit 1
  fi
done

# Drop a finished task's '## Completed' / '### Files changed' audit block so a
# re-run is real: the completion router keys off the presence of '## Completed'
# (see _route_result), so an un-reset review/done task would route straight back
# to review/ without ever being worked. Removes from the '## Completed' heading
# to the next '## ' heading (or EOF — the block is normally last).
_reset_completed() {
  local file="$1" tmp="$1.reset.$$"
  awk '
    /^## Completed[[:space:]]*$/ { skip=1; next }
    skip && /^## / { skip=0 }
    !skip { print }
  ' "$file" > "$tmp" && mv "$tmp" "$file"
}

# _unproven_note [ID…] — one note per hold message, printed when any held-on
# prerequisite sits in review/ without a **Proof**: line (in review, unproven).
# Covers tasks that reached review/ before proof lines existed: the human signs
# them off or records proof, and the dependents release. Silent with no ids.
_unproven_note() {
  [ "$#" -gt 0 ] || return 0
  local ids
  ids="$(printf '%s\n' "$@" | sort -un | tr '\n' ' ' | sed 's/ *$//')"
  echo "   Note: review/ work releases its dependents only with a proof line ($ids)."
  echo "   Sign it off with ./sprint.sh promote <id> (or move it to done/), or prove"
  echo "   it with ./sprint.sh proof <id> \"<targeted test command>\"."
}

# Strip any existing '## Outcome' block (heading to the next '## ' or EOF).
# Shared by the stamp (rewrite-in-place) and the success route (clear a stale
# failure stamp so a task that later completes doesn't carry a dead Outcome
# into review/).
_strip_outcome() {
  local file="$1" tmp="$1.outcome.$$"
  [ -f "$file" ] || return 0
  awk '
    /^## Outcome[[:space:]]*$/ { skip=1; next }
    skip && /^## / { skip=0 }
    !skip { print }
  ' "$file" > "$tmp" && mv "$tmp" "$file"
}

# Stamp a durable '## Outcome' block on a task file. A route to
# blocked/, an incomplete stop, or a hard fail records why here so the next run
# and every dependent's hold line can name the reason instead of reading as a
# mystery hold. Idempotent: replaces any prior Outcome block.
#   _stamp_outcome FILE RESULT REASON     RESULT ∈ incomplete|failed|budget|blocked
_stamp_outcome() {
  local file="$1" result="$2" reason="$3" today
  [ -f "$file" ] || return 0
  today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  _strip_outcome "$file"
  printf '\n## Outcome\n**Result**: %s\n**Reason**: %s\n**At**: %s\n' \
    "$result" "$reason" "$today" >> "$file"
}

# Read a task's '## Outcome' stamp as a short "result: reason" phrase for hold
# lines (empty when unstamped). Lets a dependent's needs-clause say
# `9032 (blocked/ — incomplete: run ended without a '## Completed' …)` instead
# of a bare stage. It renders whatever Reason the file carries, so honest stamp
# wording flows through unchanged.
_outcome_brief() {
  local file="$1" result reason
  [ -f "$file" ] || return 0
  result="$(sprintbias_meta_value "$file" "Result")"
  [ -n "$result" ] || return 0
  reason="$(sprintbias_meta_value "$file" "Reason" \
    | tr '\n' ' ' | cut -c1-60 | sed 's/[[:space:]]*$//')"
  if [ -n "$reason" ]; then
    printf '%s: %s' "$result" "$reason"
  else
    printf '%s' "$result"
  fi
}

# ── Single named task (work N) ───────────────────────────────────────
# `work N` resolves task N by number and runs just that one task, screening
# and promoting it into the sprint first if needed — the same screen-and-run
# steps a user would do by hand (resolve → gate/promote → dependency check),
# then handing off to the normal runner. It narrows the run to a single-task
# TASK_FILES/COUNT=1 BEFORE the emit/exec branch, so it behaves identically in
# emit mode (the repo default) and exec mode.
if [ -n "$TASK_ID" ]; then
  _stage="$(sprintbias_task_stage "$TASK_ID" 2>/dev/null || true)"
  _path="$(sprintbias_task_path "$TASK_ID" 2>/dev/null || true)"
  if [ -z "$_stage" ] || [ -z "$_path" ]; then
    echo "✗ No task $TASK_ID found in any lifecycle folder."
    echo "  Checked backlog/, next/, doing/, blocked/, review/, done/."
    exit 1
  fi
  _name="${_path##*/}"

  # Owner: human is the person's work. Naming the id does not make it agent
  # work: refuse with the command that closes it (a plan's human test closes
  # with its plan).
  if sprintbias_is_person_task "$_path"; then
    echo "⊘ #$TASK_ID is yours: **Owner**: human marks work only a person can do, so agents leave it."
    echo "  Done it? Close it:  ./sprint.sh promote --accept $TASK_ID"
    echo "Next: ./sprint.sh promote --accept $TASK_ID"
    exit 0
  fi
  if sprintbias_is_human_task "$_path"; then
    _hp=$(sprintbias_meta_value "$_path" "Plan" | tr -dc '0-9')
    echo "⊘ #$TASK_ID is the human test for plan ${_hp:-?}: its checks are yours, agents leave it."
    echo "Next: ./sprint.sh promote plan:${_hp:-N}"
    exit 0
  fi
  # The prerequisite chain: every open **Depends on** id, walked through each
  # one's own prerequisites. backlog/ and next/ ids are agent work this run
  # brings in ahead of N (_CHAIN); doing/ ids resume through the prereq pass
  # below. A prerequisite only the person can move (review/ without proof,
  # blocked/, person work with a **Safety hold**) goes to _CHAIN_HOLD and
  # holds N. Person work without one is met already (sprintbias_dep_landed).
  _CHAIN=""
  _CHAIN_HOLD=()
  _CHAIN_UNPROVEN=""
  _CHAIN_RESUME=""
  _todo="$(sprintbias_unmet_deps "$_path")"
  _seen=" $TASK_ID "
  while set -- $_todo && [ "$#" -gt 0 ]; do
    _id="$1"; shift; _todo="$*"
    case "$_seen" in *" $_id "*) continue ;; esac
    _seen="$_seen$_id "
    _ppath="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
    if [ -n "$_ppath" ] && sprintbias_is_person_task "$_ppath"; then
      _CHAIN_HOLD+=("$_id (yours, held for safety by its **Safety hold**; done it? ./sprint.sh promote --accept $_id)")
      continue
    fi
    case "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" in
      review)  _CHAIN_HOLD+=("$_id ($SPRINTBIAS_UNPROVEN_LABEL)"); _CHAIN_UNPROVEN="$_CHAIN_UNPROVEN $_id"; continue ;;
      blocked) _CHAIN_HOLD+=("$_id (blocked/, cannot start; ./sprint.sh chat $_id)"); continue ;;
      backlog|next) _CHAIN="$_CHAIN $_id" ;;
      doing) _CHAIN_RESUME="$_CHAIN_RESUME $_id" ;;
    esac
    _todo="$_todo $(sprintbias_unmet_deps "$_ppath")"
  done
  _CHAIN="$(printf '%s\n' $_CHAIN | sort -n | tr '\n' ' ' | sed 's/ *$//')"
  # A cycle (A needs B, B needs A) never drains: peel off every task whose
  # chain prerequisites are already peeled; whatever is left is the cycle.
  _left="$_CHAIN $TASK_ID"
  while :; do
    _keep=""
    for _id in $_left; do
      for _d in $(sprintbias_unmet_deps "$(sprintbias_task_path "$_id")"); do
        case " $_left " in *" $_d "*) _keep="$_keep $_id"; continue 2 ;; esac
      done
    done
    [ "$(echo $_keep)" = "$(echo $_left)" ] && break
    _left="$_keep"
  done
  # Then drop tasks that merely wait on the cycle (nothing left needs them).
  while :; do
    _keep=""
    for _id in $_left; do
      for _d in $_left; do
        case " $(sprintbias_unmet_deps "$(sprintbias_task_path "$_d")") " in
          *" $_id "*) _keep="$_keep $_id"; continue 2 ;;
        esac
      done
    done
    [ "$(echo $_keep)" = "$(echo $_left)" ] && break
    _left="$_keep"
  done
  [ -n "$(echo $_left)" ] && _CHAIN_HOLD+=("a cycle: $(echo $_left | sed 's/ / ↔ /g'); fix **Depends on** in one of them")
  unset _todo _seen _id _ppath _left _keep _d

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
      echo "▸ Dry run: #$TASK_ID would be held, waiting on: ${_CHAIN_HOLD[*]} (nothing moved)."
    elif [ -n "$_CHAIN$_CHAIN_RESUME" ]; then
      _pre="$(echo $_CHAIN_RESUME $_CHAIN | tr ' ' '\n' | sort -n | tr '\n' ' ' | sed 's/ *$//; s/ /, /g')"
      echo "▸ Dry run: would work prerequisites $_pre, then #$TASK_ID (nothing moved)."
    else
      echo "▸ Dry run: would work #$TASK_ID from $_stage/ (nothing moved)."
    fi
    echo "Next: ./sprint.sh work $TASK_ID"
    exit 0
  fi

  # doing/ is either a live run's task or one a finished run left behind
  # (crash, stop short, Ctrl-C). The run journal tells them apart
  # (sprintbias_run_live): a task whose run is over resumes in place; a live
  # one is left to its run unless --force says to take it anyway.
  if [ "$_stage" = "doing" ]; then
    if ! sprintbias_run_live "$_name"; then
      echo "▸ $TASK_ID is in doing/ and its last run is over — resuming it in place."
      echo ""
      TASK_FILES=("$_path")
    elif [ "$FORCE" -eq 1 ]; then
      echo "▸ $TASK_ID is in doing/ with a live run — resuming it in place anyway (--force)."
      echo ""
      TASK_FILES=("$_path")
    else
      echo "✗ $TASK_ID is in flight: another work run has it in doing/ right now."
      echo "  Let that run finish. To take it over anyway:"
      echo "    ./sprint.sh work $TASK_ID --force"
      exit 1
    fi
  fi

  # Check dependencies BEFORE any promote. A prerequisite only the person can
  # move holds the task and changes nothing: no promote, no demote, no work.
  if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
    _held_bits="$(printf '%s, ' "${_CHAIN_HOLD[@]}")"
    echo "⏳ held: waiting on ${_held_bits%, }"
    echo "   $TASK_ID depends on work only you can move forward. Left in $_stage/ untouched."
    _unproven_note $_CHAIN_UNPROVEN
    exit 0
  fi

  # Otherwise the chain comes in with it: each backlog/ prerequisite goes
  # through the gate (the same one work N uses), and each next/ one not yet
  # READY is gated in place. The runner then drains the chain in dependency
  # order, N last. A prerequisite that does not grade READY stops the run.
  _CHAIN_FILES=()
  _emitted=0
  if [ -n "$_CHAIN" ]; then
    echo "▸ #$TASK_ID depends on ${_CHAIN// /, } — bringing that work in first."
    echo ""
  fi
  for _id in $_CHAIN; do
    _ppath="$(sprintbias_task_path "$_id")"
    _pname="${_ppath##*/}"
    case "$(sprintbias_task_stage "$_id")" in
      next)
        if [ "$FORCE" -eq 1 ] || [ "$(sprintbias_review_verdict "$_ppath")" = "READY" ]; then
          _CHAIN_FILES+=("$_ppath")
          continue
        fi
        sprintbias_gate_init gate "$NEXT_DIR"
        sprintbias_gate_review "$_ppath"
        ;;
      *)
        sprintbias_promote_to_sprint "$_ppath" work
        ;;
    esac
    case "${SPRINTBIAS_GATE_VERDICT:-}" in
      READY)    sprintbias_promote_summary "$_pname"; _CHAIN_FILES+=("$NEXT_DIR/$_pname") ;;
      COMPLETE) sprintbias_promote_summary "$_pname" ;;
      EMIT)     _emitted=1 ;;
      *)
        sprintbias_promote_summary "$_pname"
        echo ""
        echo "  #$TASK_ID not worked: its prerequisite #$_id did not grade READY."
        echo "  Resolve #$_id, then re-run: ./sprint.sh work $TASK_ID"
        exit 0
        ;;
    esac
  done
  if [ "$_emitted" -eq 1 ]; then
    echo ""
    echo "▸ Gate review emitted for the prerequisites — run the prompt(s) above."
    echo "  When they land READY in next/, run: ./sprint.sh work $TASK_ID"
    exit 0
  fi
  [ -n "$_CHAIN" ] && echo ""
  unset _id _ppath _pname _emitted

  case "$_stage" in
    next)
      # Already in the sprint: work it exactly as the queue would, unless it
      # is not stamped READY (unvetted) or still has open decisions, and
      # --force was not passed.
      if [ "$FORCE" -ne 1 ]; then
        if [ "$(sprintbias_review_verdict "$_path")" != "READY" ]; then
          echo "⊘ $TASK_ID is in next/ but not stamped READY — held (unvetted)."
          echo "  Vet it:         ./sprint.sh gate"
          echo "  Or run anyway:  ./sprint.sh work $TASK_ID --force"
          exit 0
        fi
        # Suggested answers are taken; only a question with none demotes.
        if sprintbias_has_open_questions "$_path" \
             && sprintbias_demote_open_questions "$_path" "$BLOCKED_DIR"; then
          echo ""
          echo "  Not worked — answer the question, then run it again:"
          echo "    ./sprint.sh chat $TASK_ID"
          echo "    ./sprint.sh work $TASK_ID"
          echo "  Or run anyway (skips the check):  ./sprint.sh work $TASK_ID --force"
          exit 0
        fi
      fi
      TASK_FILES=("$_path")
      ;;
    backlog|blocked)
      # Screen-and-promote through the shared gate — the same pathway plan
      # start uses. READY → next/ (then work it); BLOCKED → blocked/ (report,
      # do NOT work); COMPLETE → review/ (work already in the codebase).
      echo "▸ $TASK_ID is in $_stage/ — screening it through the gate before working…"
      echo ""
      sprintbias_promote_to_sprint "$_path" work
      case "${SPRINTBIAS_GATE_VERDICT:-}" in
        READY)
          sprintbias_promote_summary "$_name"
          echo ""
          TASK_FILES=("$NEXT_DIR/$_name")
          ;;
        PERSON)
          sprintbias_promote_summary "$_name"
          echo "Next: ./sprint.sh promote --accept $TASK_ID"
          exit 0
          ;;
        EMIT)
          # Emit mode: the surrounding agent runs the gate + move itself, so
          # the promote can't chain into work in this process. Land it READY
          # first, then re-run work N to execute it.
          echo ""
          echo "▸ Gate review emitted for $_name — run the prompt above."
          echo "  When it lands READY in next/, run: ./sprint.sh work $TASK_ID"
          exit 0
          ;;
        *)
          sprintbias_promote_summary "$_name"
          echo ""
          echo "  Not worked — resolve the above, then re-run: ./sprint.sh work $TASK_ID"
          exit 0
          ;;
      esac
      ;;
    review|done)
      # Re-run: pull it back to doing/, reset the old ## Completed audit block
      # so the router doesn't short-circuit, rework it, and re-route to review/.
      echo "▸ $TASK_ID is in $_stage/ — re-running it (reset audit block + rework)."
      echo ""
      move_file "$_path" "$WORKING_DIR/$_name"
      _reset_completed "$WORKING_DIR/$_name"
      TASK_FILES=("$WORKING_DIR/$_name")
      ;;
  esac

  # The chain runs ahead of N; the prereq pass below adds any doing/ resumes.
  # The launch count is the queue built here, so no cap is needed.
  TASK_FILES=(${_CHAIN_FILES[@]+"${_CHAIN_FILES[@]}"} "${TASK_FILES[@]}")
  MAX_TASKS=999
  _SINGLE=1
fi

# One queue run owns the checkout. A preview moves nothing, and a single
# task (work <id>) steps around tasks other runs hold, so neither locks.
[ "$DRY_RUN" -eq 1 ] || [ "$_SINGLE" -eq 1 ] || sprintbias_run_lock work

# Doc follow-ups recorded by earlier runs (including emit runs, where the
# agent routed the files) become backlog work before this run starts.
[ "$DRY_RUN" -eq 1 ] || sprintbias_file_doc_followups

if [ "$_SINGLE" -eq 0 ]; then
# The queue: next/ in ID order. `work plan N` keeps only plan N's members
# (space-padded id list for a whole-word match); the rest of next/ waits.
_PLAN_MEMBERS=""
if [ -n "$PLAN_ID" ]; then
  _plan_file="$(sprintbias_find_plan "$PLAN_ID")" || {
    echo "✗ No plan $PLAN_ID in $SPRINTBIAS_PLANS_DIR/" >&2; exit 1; }
  _PLAN_MEMBERS=" $(sprintbias_plan_member_ids "$_plan_file" | tr '\n' ' ')"
  echo "▸ Working plan $PLAN_ID: ${_plan_file##*/} (other next/ tasks wait)"
  echo ""
  # Members still in backlog/ come in through plan start (the same gate,
  # dependency check and human test), so `work plan N` needs no start first.
  for _id in $_PLAN_MEMBERS; do
    [ "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" = "backlog" ] || continue
    sprintbias_is_human_task "$(sprintbias_task_path "$_id")" && continue
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "▸ Plan $PLAN_ID has members in backlog/ — a real run starts it first (plan start)."
      echo ""
      break
    fi
    echo "▸ Plan $PLAN_ID has members in backlog/ — starting it first."
    echo ""
    bash "$(dirname "${BASH_SOURCE[0]}")/plan-start.sh" "$PLAN_ID"
    echo ""
    if [ "$AI_MODE" = "emit" ]; then
      echo "▸ Run the gate above, then re-run: ./sprint.sh work plan $PLAN_ID"
      exit 0
    fi
    break
  done
  unset _plan_file _id
fi
fi
# The one queue builder: next/ in id order (_rank_tasks sets launch order), narrowed to plan N's members when
# set. An **Owner**: human task (person-only work, or a plan's human test moved
# here by hand) is never agent work: the queue
# leaves it in next/ and _queue_files person lists it for the end of the run, so
# serial, parallel, plan and emit runs all skip the same tasks.
_queue_files() {
  local f
  ls -1 "$NEXT_DIR"/*.md 2>/dev/null | sed 's|.*/||' | sort -t- -k1,1n \
    | while IFS= read -r f; do
        sprintbias_is_task_name "$f" || continue
        if [ -n "$PLAN_ID" ]; then
          case "$_PLAN_MEMBERS" in *" ${f%%-*} "*) ;; *) continue ;; esac
        fi
        if sprintbias_is_human_task "$NEXT_DIR/$f"; then
          [ "${1:-}" = "person" ] && printf '%s\n' "$NEXT_DIR/$f"
          continue
        fi
        [ "${1:-}" = "person" ] || printf '%s\n' "$NEXT_DIR/$f"
      done
}

# _declared_files FILE -> the files a task says it will change, one per line:
# its **Touching:** line, read by lib.sh's sprintbias_declared_files (the one
# path reader; plan check's overlap groups use it too). Files every task
# appends to (PARALLEL_SHARED_FILES, default CHANGELOG.md) hold nothing apart.
sprintbias_shared_files_init
_declared_files() { sprintbias_declared_files "$1"; }

# Launch order. _rank_tasks sorts TASK_FILES once per run, so both the parallel
# pool and the sequential pick (each takes the first runnable entry) launch in
# this order: doing/ resumes first as queued (unfinished work already claimed),
# then the task with the most transitive dependents inside this run's task set,
# then the larger task (its **Touching:** path count, read by _declared_files
# like the shared-file rule, so a bullet list counts and "none" does not), then the lowest ID. A
# Depends-on id outside the set adds nothing, and neither does a cycle partner
# (the walk ends on cycles). _CHAIN holds " id:chain " for each task, which --dry-run prints.
# - Decided: computed once per run, after the queue is built and gated, because
#   the edges inside the run do not change while it runs and the pool polls
#   every few seconds.
_CHAIN=" "
_rank_tasks() {
  local f id deps size doing i=0 kind dep rows=""
  [ ${#TASK_FILES[@]} -gt 1 ] || { _CHAIN=" "; return 0; }
  for f in "${TASK_FILES[@]}"; do
    id="$(task_id "$f")"; id=$((10#${id:-0}))
    deps=""
    while read -r kind dep; do
      if [ "$kind" = "id" ]; then deps="$deps $((10#$dep))"; fi
    done <<REOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$f" "Depends on")")
REOF
    size="$(_declared_files "$f" | grep -c . || true)"
    if [[ "$f" == "$WORKING_DIR"/* ]]; then doing=0; else doing=1; fi
    rows="$rows$i	$id	${size:-0}	$doing	$deps	$f
"
    i=$((i + 1))
  done
  local _ranked=()
  while IFS= read -r f; do
    [ -n "$f" ] && _ranked+=("$f")
  done < <(
    printf '%s' "$rows" | awk -F'\t' '
      { idx[NR] = $1; id[NR] = $2; size[NR] = $3; grp[NR] = $4; path[NR] = $6
        inset[$2] = 1; deps[NR] = $5 }
      END {
        for (r = 1; r <= NR; r++) {               # reverse edges, in-set only
          n = split(deps[r], d, " ")
          for (k = 1; k <= n; k++) if ((d[k] in inset) && d[k] != id[r]) {
            key = d[k] SUBSEP id[r]
            if (key in seenedge) continue
            seenedge[key] = 1; rev[d[k]] = rev[d[k]] " " id[r]
          }
        }
        for (r = 1; r <= NR; r++) {               # BFS over dependents; ends on cycles
          split("", seen); qh = 1; qt = 0
          q[++qt] = id[r]
          while (qh <= qt) {
            n = split(rev[q[qh++]], d, " ")
            for (k = 1; k <= n; k++) if (!(d[k] in seen)) {
              seen[d[k]] = 1; reach[id[r], d[k]] = 1; q[++qt] = d[k]
            }
          }
        }
        for (r = 1; r <= NR; r++) {               # a cycle partner is no chain
          c = 0
          for (t = 1; t <= NR; t++)
            if (t != r && ((id[r], id[t]) in reach) && !((id[t], id[r]) in reach)) c++
          if (grp[r] == 0) printf "0\t0\t0\t%d\t%d\t%s\t%s\n", idx[r], c, id[r], path[r]
          else printf "1\t%d\t%d\t%d\t%d\t%s\t%s\n", c, size[r], id[r], c, id[r], path[r]
        }
      }' | sort -t"$(printf '\t')" -k1,1n -k2,2nr -k3,3nr -k4,4n \
         | awk -F'\t' '{ print "#" $6 ":" $5; print $7 }'
  )
  # Only a complete ranking replaces the queue; anything short keeps id order.
  [ ${#_ranked[@]} -eq $((2 * ${#TASK_FILES[@]})) ] || return 0
  TASK_FILES=()
  _CHAIN=" "
  for f in "${_ranked[@]}"; do
    case "$f" in
      "#"*) f="${f#\#}"; _CHAIN="$_CHAIN${f%%:*}:${f#*:} " ;;
      *) TASK_FILES+=("$f") ;;
    esac
  done
}
# _chain_of ID -> the chain length _rank_tasks found for ID (0 when unranked).
_chain_of() {
  local id=$((10#$1)) rest
  case "$_CHAIN" in
    *" $id:"*) rest="${_CHAIN#*" $id:"}"; printf '%s' "${rest%% *}" ;;
    *) printf '0' ;;
  esac
}

# The person-only tasks this run leaves in next/ (a queue run only): read at
# the start, and again after the gate, which may mark one **Owner**: human.
_load_person() {
  PERSON_FILES=()
  [ "$_SINGLE" -eq 0 ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] && PERSON_FILES+=("$f")
  done < <(_queue_files person)
}
_load_person

# Once, at the end of the run: each person-only task left in next/, with the
# command that closes it.
_report_person() {
  local f id
  [ ${#PERSON_FILES[@]} -gt 0 ] || return 0
  echo ""
  echo "▸ Yours — ${#PERSON_FILES[@]} task(s) in $NEXT_DIR/ only a person can do (**Owner**: human), left for you:"
  for f in "${PERSON_FILES[@]}"; do
    id=$(task_id "$f")
    echo "    #$id  $(sed -n '1s/^# Task [0-9]*: *//p' "$f" 2>/dev/null)"
    echo "      Done it? → $(sprintbias_human_close "$f")"
  done
  echo ""
}

# ── Resume doing/ first ──────────────────────────────────────────────
# A task in doing/ whose run is over (crashed, stopped short, interrupted) is
# resumed in place, once, ahead of next/. One whose run is still live (another
# terminal, a crew lane: sprintbias_run_live) is left to that run. One that
# already has ## Completed only needs its move to review/. `work plan N`
# resumes plan N's members only; `work N` works N and its chain only. loop
# names the tasks it holds (stopped short twice this loop run) in
# _SPRINTBIAS_LOOP_HOLD, so they wait for the person instead.
_DOING_RESUME=()
_PREREQ_ROUTED=0
_LOOP_HOLD=" ${_SPRINTBIAS_LOOP_HOLD:-} "
unset _SPRINTBIAS_LOOP_HOLD
if [ "$_SINGLE" -eq 0 ]; then
  for f in "$WORKING_DIR"/*.md; do
    [ -f "$f" ] || continue
    _n="${f##*/}"
    sprintbias_is_task_name "$_n" || continue
    if [ -n "$PLAN_ID" ]; then
      case "$_PLAN_MEMBERS" in *" ${_n%%-*} "*) ;; *) continue ;; esac
    fi
    case "$_LOOP_HOLD" in *" $_n "*) continue ;; esac
    sprintbias_is_human_task "$f" && continue
    # A live work run or a live session of its **Crew** member holds it.
    if sprintbias_task_held_live "$f"; then
      echo "▸ #$(task_id "$_n") is in flight in another work run or session — left to it in $WORKING_DIR/."
      continue
    fi
    if grep -q '^## Completed' "$f"; then
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "▸ Dry run: #$(task_id "$_n") in $WORKING_DIR/ has ## Completed — would move to $REVIEW_DIR/."
        continue
      fi
      # Its run finished the work but never routed it: finish the move, and
      # drop any stale ## Outcome so review/ never wears a failure stamp.
      _strip_outcome "$f"
      move_file "$f" "$REVIEW_DIR/$_n"
      _PREREQ_ROUTED=$((_PREREQ_ROUTED + 1))
      _note_review "$_n"
      echo "  ✓ $_n already has ## Completed → $REVIEW_DIR/"
      continue
    fi
    _DOING_RESUME+=("$f")
  done
  if [ ${#_DOING_RESUME[@]} -gt 0 ]; then
    echo "↻ Resuming ${#_DOING_RESUME[@]} task(s) left in $WORKING_DIR/ by an earlier run, before $NEXT_DIR/:"
    for f in "${_DOING_RESUME[@]}"; do
      _oc="$(_outcome_brief "$f")"
      echo "    #$(task_id "$f")  ${f##*/}${_oc:+  ($_oc)}"
    done
    echo ""
  fi
  unset _n _oc
fi

if [ "$_SINGLE" -eq 0 ]; then

TASK_FILES=()
while IFS= read -r f; do
  TASK_FILES+=("$f")
done < <(
  _queue_files
)

if [ ${#TASK_FILES[@]} -eq 0 ] && [ ${#_DOING_RESUME[@]} -eq 0 ]; then
  if [ ${#PERSON_FILES[@]} -gt 0 ]; then
    echo "▸ $NEXT_DIR holds only person-only tasks${PLAN_ID:+ for plan $PLAN_ID} — nothing for an agent to work."
    _report_person
    echo "Next: $(sprintbias_human_close "${PERSON_FILES[0]}")   # close what only you can do"
  elif [ -n "$PLAN_ID" ]; then
    echo "▸ No plan $PLAN_ID tasks to work in $NEXT_DIR."
    echo "Next: ./sprint.sh plan check $PLAN_ID"
  else
    echo "▸ No tasks to work in $NEXT_DIR."
    echo "Next: ./sprint.sh status   # see what to start or sign off"
  fi
  exit 0
fi

if [ "$DRY_RUN" -eq 1 ]; then
  for f in ${_DOING_RESUME[@]+"${_DOING_RESUME[@]}"}; do
    echo "▸ Dry run: would resume #$(task_id "$f") in place from $WORKING_DIR/ first."
  done
  _rank_tasks
  echo "▸ Dry run: ${#TASK_FILES[@]} task(s) in $NEXT_DIR this run would work, in launch order (nothing moved):"
  for f in ${TASK_FILES[@]+"${TASK_FILES[@]}"}; do
    _how="READY"
    [ "$(sprintbias_review_verdict "$f")" = "READY" ] || _how="gated first"
    [ -n "$(sprintbias_unmet_deps "$f")" ] && _how="$_how, waits on $(sprintbias_unmet_deps "$f" | tr '\n' ' ' | sed 's/ *$//')"
    _how="$_how, chain $(_chain_of "$(task_id "$f")")"
    echo "    #$(task_id "$f")  $(sed -n '1s/^# Task [0-9]*: *//p' "$f")  ($_how)"
  done
  _report_person
  echo "Next: ./sprint.sh work${PLAN_ID:+ plan $PLAN_ID}"
  exit 0
fi
fi

# ── Readiness gate ──────────────────────────────────────────────────
# gate (and plan start) stamps '**Status: READY**' into tasks it has vetted. A
# task without that verdict hasn't been checked for clarity — and a headless run
# can't ask clarifying questions, so ambiguity turns into wandering and failure.
# So rather than skip an unvetted next/ task, work GATES it first — the same
# gate `gate` runs on next/. The verdict then routes it: READY stays in next/ and
# is worked below; BLOCKED (cannot start) goes to blocked/ with a
# chat <id> pointer; COMPLETE (already in the codebase) goes to review/.
# Invariant: READY + open questions cannot stay in next/ — demote to blocked/
# with a loud report (same path as work N). A dependency wait is separate:
# unfinished **Depends on** keeps a fully-defined READY task in next/ until
# prereqs land (review/ with a proof line) or reach done/. --force bypasses the gate entirely (work
# whatever is queued). Skipped for work N: the single-task path already resolved
# readiness (and demoted open-Q files).
if [ "$FORCE" -ne 1 ] && [ "$_SINGLE" -eq 0 ] && [ ${#TASK_FILES[@]} -gt 0 ]; then
  # Hygiene first: demote any next/ file that still has open questions so the
  # queue cannot silently re-accumulate READY+openQ integrity bugs.
  sprintbias_sweep_ready_open_questions "$NEXT_DIR" "$BLOCKED_DIR"

  # Rebuild the candidate list after demotions (paths under next/ may have moved).
  TASK_FILES=()
  while IFS= read -r f; do
    TASK_FILES+=("$f")
  done < <(
    _queue_files
  )

  # Partition: already-READY (work them) vs. not-yet-gated (gate them first).
  _unvetted=()
  for _f in "${TASK_FILES[@]}"; do
    [ "$(sprintbias_review_verdict "$_f")" = "READY" ] && continue
    _unvetted+=("$_f")
  done

  if [ ${#_unvetted[@]} -gt 0 ]; then
    if [ "$AI_MODE" = "emit" ]; then
      # Emit mode can't gate a file and then work it in the same process — the
      # surrounding agent runs the emitted gate. Hand off the gate now and stop;
      # re-running work after the verdicts land executes whatever graded READY.
      echo "▸ ${#_unvetted[@]} task(s) in $NEXT_DIR not yet gated — gating them first."
      echo "  (Emit mode gates and works in separate passes.)"
      echo ""
      sprintbias_gate_init gate "$NEXT_DIR"
      if sprintbias_orchestration_capable && [ ${#_unvetted[@]} -gt 1 ]; then
        sprintbias_gate_parallel "${_unvetted[@]}"
      else
        for _f in "${_unvetted[@]}"; do sprintbias_gate_review "$_f"; done
      fi
      echo ""
      echo "▸ Run the gate above, then re-run ./sprint.sh work:"
      echo "    READY    → worked on the next run"
      echo "    BLOCKED  → cannot start; ./sprint.sh chat <id>, then ./sprint.sh work <id>"
      echo "    COMPLETE → routed to review/ (already in the codebase)"
      exit 0
    fi

    # Exec mode: gate each unvetted task synchronously and route it now.
    echo "▸ ${#_unvetted[@]} task(s) in $NEXT_DIR not yet gated — gating before work…"
    echo ""
    sprintbias_gate_init gate "$NEXT_DIR"
    _blocked=()
    for _f in "${_unvetted[@]}"; do
      _name="${_f##*/}"
      echo "  ▸ Gating ${_name}…"
      sprintbias_gate_review "$_f"
      case "$SPRINTBIAS_GATE_VERDICT" in
        READY)    echo "    ✓ READY — queued for work" ;;
        BLOCKED)  _blocked+=("$_name"); echo "    ⊘ BLOCKED → $BLOCKED_DIR/ — cannot start" ;;
        COMPLETE) echo "    ✓ COMPLETE → $REVIEW_DIR/ (already in the codebase)" ;;
        *)        echo "    ✗ ${SPRINTBIAS_GATE_VERDICT} — left in $NEXT_DIR/${SPRINTBIAS_GATE_LOG:+ (log: $SPRINTBIAS_GATE_LOG)}" ;;
      esac
    done
    if [ ${#_blocked[@]} -gt 0 ]; then
      echo ""
      echo "⊘ ${#_blocked[@]} task(s) cannot start → $BLOCKED_DIR/ (each file's ## BLOCKED says why):"
      for _n in "${_blocked[@]}"; do echo "    $_n"; done
      echo "  Give each what it lacks, then work it:"
      echo "    ./sprint.sh chat <id>     # then: ./sprint.sh work <id>"
    fi
    echo ""
    unset _blocked _n
  fi

  # Rebuild the ready set from next/ (ID order) — originally-READY tasks plus any
  # just gated READY; BLOCKED/COMPLETE have moved out.
  TASK_FILES=()
  while IFS= read -r f; do
    [ "$(sprintbias_review_verdict "$f")" = "READY" ] && TASK_FILES+=("$f")
  done < <(
    _queue_files
  )
  _load_person
  if [ ${#TASK_FILES[@]} -eq 0 ] && [ ${#_DOING_RESUME[@]} -eq 0 ]; then
    echo "No ready tasks in $NEXT_DIR"
    _report_person
    exit 0
  fi
  unset _unvetted _f _name
fi

# doing/ resumes run first, ahead of next/.
if [ ${#_DOING_RESUME[@]} -gt 0 ]; then
  TASK_FILES=("${_DOING_RESUME[@]}" ${TASK_FILES[@]+"${TASK_FILES[@]}"})
fi

# ── Prerequisite resolution (stage-aware) ─────────────────────────────
# For every READY next/ task, walk each unmet Depends-on id by stage:
#   done/ or review/ with proof → landed (not unmet)
#   review/ without proof → "in review, unproven": hold, note promote/proof
#   doing/      → resume this run (route to review if ## Completed already;
#                 otherwise pull into the queue and re-run)
#   next/       → frontier ordering; runs when READY and its own deps clear
#   backlog/    → not auto-lifted (not fully vetted); surface chat <id>
#   blocked/    → cannot start; surface chat <id>
# Dependents stay in next/ on hold until prereqs land (review/ + proof) or reach done/.
#
# Format a single unmet dep id for human messages (stage + next action).
_format_dep() {
  local id="$1" stage path verdict oc
  stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
  case "$stage" in
    doing)
      path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
      if [ -n "$path" ] && grep -q '^## Completed' "$path" 2>/dev/null; then
        printf '%s (doing/ — ## Completed, routing to review/)' "$id"
      else
        oc="$(_outcome_brief "$path")"
        if [ -n "$oc" ]; then
          printf '%s (doing/ — %s)' "$id" "$oc"
        else
          printf '%s (doing/ — resuming unfinished work this run)' "$id"
        fi
      fi
      ;;
    next)
      path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
      verdict=""
      [ -n "$path" ] && verdict="$(sprintbias_review_verdict "$path")"
      if [ "$verdict" = "READY" ]; then
        printf '%s (next/ — runs when its own deps clear)' "$id"
      else
        printf '%s (next/ — not READY; ./sprint.sh chat %s or gate)' "$id" "$id"
      fi
      ;;
    backlog)
      printf '%s (backlog/ — not vetted for work; ./sprint.sh chat %s)' "$id" "$id"
      ;;
    blocked)
      path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
      oc="$(_outcome_brief "$path")"
      if [ -n "$oc" ]; then
        printf '%s (blocked/ — %s) — chat %s' "$id" "$oc" "$id"
      else
        printf '%s (blocked/ — cannot start; ./sprint.sh chat %s)' "$id" "$id"
      fi
      ;;
    review)
      # Unmet in review/ means no proof line: it releases nothing yet.
      printf '%s (review/ — %s)' "$id" "$SPRINTBIAS_UNPROVEN_LABEL"
      ;;
    done)
      printf '%s (done/)' "$id"
      ;;
    *)
      # No file resolves anywhere — classify via sprintbias_classify_dep rather than the old
      # "treated complete" silent green. A fold marker means the edge should
      # point at the fold target; otherwise it is a broken reference.
      case "$(sprintbias_classify_dep "$id" missing)" in
        folded)
          path="$(sprintbias_fold_target "$(sprintbias_task_path "$id" 2>/dev/null || true)")"
          printf '%s (folded into %s — update **Depends on**)' "$id" "${path:-?}"
          ;;
        *)
          printf '%s (broken ref — no such task; fix **Depends on** or ./sprint.sh chat %s)' "$id" "$id"
          ;;
      esac
      ;;
  esac
}

# Build a "needs: …" clause for one task file from its current unmet deps.
_needs_clause() {
  local file="$1" unmet id parts=""
  unmet="$(sprintbias_unmet_deps "$file")"
  [ -z "$unmet" ] && return 0
  for id in $unmet; do
    [ -n "$parts" ] && parts="$parts; "
    parts="${parts}$(_format_dep "$id")"
  done
  printf '%s' "$parts"
}

# Resume/route open prereqs that sit in doing/; collect backlog/blocked advice.
# Prepends incomplete doing/ prereqs onto TASK_FILES so the scheduler runs them
# before their dependents. Idempotent for ids already queued.
_PREREQ_RESUME=()
_PREREQ_ADVICE=()
_PREREQ_BROKEN=()
_PREREQ_FOLDED=()
_seen_resume=" "
for _f in ${_DOING_RESUME[@]+"${_DOING_RESUME[@]}"}; do
  _seen_resume="$_seen_resume$(task_id "$_f") "
done
_seen_advice=" "
_seen_broken=" "

# Classify EVERY declared Depends-on id (not just the unmet ones the gate holds
# on) so a missing or folded reference surfaces loudly instead of reading as a
# silent green. sprintbias_unmet_deps drops missing/folded ids from the gate (a
# stale ref must never wedge the queue); this pass names them for the human via
# sprintbias_classify_dep. Landed (review/ + proof) and done/ ids are met
# and stay quiet.
_scan_broken_deps_from() {
  local file="$1" raw kind id target
  raw="$(sprintbias_meta_value "$file" "Depends on")"
  [ -z "$raw" ] && return 0
  while read -r kind id; do
    [ "$kind" = "id" ] || continue
    case "$(sprintbias_classify_dep "$id" missing)" in
      missing)
        case "$_seen_broken" in *" m$id "*) continue ;; esac
        _seen_broken="$_seen_broken m$id "
        _PREREQ_BROKEN+=("$id  (referenced by ${file##*/})")
        ;;
      folded)
        case "$_seen_broken" in *" f$id "*) continue ;; esac
        _seen_broken="$_seen_broken f$id "
        target="$(sprintbias_fold_target "$(sprintbias_task_path "$id" 2>/dev/null || true)")"
        _PREREQ_FOLDED+=("$id → ${target:-?}  (referenced by ${file##*/})")
        ;;
    esac
  done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
}

_collect_prereqs_from() {
  local file="$1" id stage path name
  for id in $(sprintbias_unmet_deps "$file"); do
    stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    if [ -n "$path" ] && sprintbias_is_person_task "$path"; then
      case "$_seen_advice" in *" p$id "*) continue ;; esac
      _seen_advice="$_seen_advice p$id "
      _PREREQ_ADVICE+=("This task depends on $id, which only you can do and which holds for safety (**Safety hold**). Done it? ./sprint.sh promote --accept $id")
      continue
    fi
    case "$stage" in
      doing)
        path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
        [ -n "$path" ] || continue
        name="${path##*/}"
        # A live run owns it; its dependents wait for that run to land it.
        sprintbias_run_live "$name" && continue
        if grep -q '^## Completed' "$path" 2>/dev/null; then
          # Prior run finished the work but never routed — complete the move.
          # Drop any stale ## Outcome (e.g. re-promoted from blocked/) so
          # review/ never wears a failure stamp next to ## Completed.
          _strip_outcome "$path"
          move_file "$path" "$REVIEW_DIR/$name"
          _PREREQ_ROUTED=$((_PREREQ_ROUTED + 1))
          _note_review "$name"
          echo "  ✓ Prerequisite $name already has ## Completed → $REVIEW_DIR/"
        else
          case "$_seen_resume" in *" $id "*) continue ;; esac
          _seen_resume="$_seen_resume$id "
          _PREREQ_RESUME+=("$path")
          echo "  ↻ Will resume unfinished prerequisite: $name (in doing/)"
        fi
        ;;
      backlog)
        case "$_seen_advice" in *" b$id "*) continue ;; esac
        _seen_advice="$_seen_advice b$id "
        _PREREQ_ADVICE+=("This task depends on $id, which is still in backlog/. Consider: ./sprint.sh chat $id")
        ;;
      blocked)
        case "$_seen_advice" in *" x$id "*) continue ;; esac
        _seen_advice="$_seen_advice x$id "
        _PREREQ_ADVICE+=("This task depends on $id, which cannot start yet (in blocked/). Consider: ./sprint.sh chat $id")
        ;;
    esac
  done
}

if [ ${#TASK_FILES[@]} -gt 0 ]; then
  _had_prereq_action=0
  for _f in "${TASK_FILES[@]}"; do
    [ -n "$(sprintbias_unmet_deps "$_f")" ] || continue
    _had_prereq_action=1
    break
  done
  if [ "$_had_prereq_action" -eq 1 ]; then
    echo "▸ Resolving open prerequisites for tasks in $NEXT_DIR/..."
    for _f in "${TASK_FILES[@]}"; do
      _collect_prereqs_from "$_f"
    done
    # Re-scan: routing a completed doing/ prereq may clear several dependents;
    # also catch transitive resumes (A needs B in doing, B needs C in doing).
    _pass=0
    while [ "$_pass" -lt 8 ]; do
      _pass=$((_pass + 1))
      _before=${#_PREREQ_RESUME[@]}
      _before_routed=$_PREREQ_ROUTED
      for _p in ${_PREREQ_RESUME[@]+"${_PREREQ_RESUME[@]}"}; do
        _collect_prereqs_from "$_p"
      done
      for _f in "${TASK_FILES[@]}"; do
        _collect_prereqs_from "$_f"
      done
      [ ${#_PREREQ_RESUME[@]} -eq "$_before" ] && [ "$_PREREQ_ROUTED" -eq "$_before_routed" ] && break
    done
    if [ "$_PREREQ_ROUTED" -gt 0 ] || [ ${#_PREREQ_RESUME[@]} -gt 0 ]; then
      echo ""
    fi
  fi
  unset _had_prereq_action _f _p _pass _before _before_routed
fi

# Prepend incomplete doing/ prereqs so they launch before their dependents.
if [ ${#_PREREQ_RESUME[@]} -gt 0 ]; then
  TASK_FILES=("${_PREREQ_RESUME[@]}" "${TASK_FILES[@]}")
fi
# Launch order: resumes first, then longest chain, larger task, lowest ID.
_rank_tasks

# Broken / folded prereq references — surfaced even when no dep is "unmet" (the
# gate treats missing ids as complete so it can't wedge; this pass keeps that
# from being a silent green). Scan every queued task, including any doing/ prereq
# just prepended for resume.
for _f in "${TASK_FILES[@]}"; do
  _scan_broken_deps_from "$_f"
done
if [ ${#_PREREQ_FOLDED[@]} -gt 0 ]; then
  echo "⚠ Prerequisite(s) folded into another id — update **Depends on**:"
  for _b in "${_PREREQ_FOLDED[@]}"; do echo "    ${_b}"; done
  echo "  The edge still points at a retired id; repoint it at the fold target."
  echo ""
fi
if [ ${#_PREREQ_BROKEN[@]} -gt 0 ]; then
  echo "⚠ Broken prerequisite reference(s) — no such task (not a silent green):"
  for _b in "${_PREREQ_BROKEN[@]}"; do echo "    ${_b}"; done
  echo "  Fix the **Depends on** id, or ./sprint.sh chat the referencing task."
  echo ""
fi
unset _f _b _seen_broken

# Dependency-waiting banner (informational — scheduler still holds them).
_waiting=()
_unproven=()
for _f in "${TASK_FILES[@]}"; do
  # Skip resume paths under doing/ for the "on hold" banner — those execute.
  case "$_f" in
    "$WORKING_DIR"/*) continue ;;
  esac
  _clause="$(_needs_clause "$_f")"
  [ -n "$_clause" ] && _waiting+=("${_f##*/}  (needs: ${_clause})")
  for _id in $(sprintbias_unmet_deps "$_f"); do
    [ "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" = "review" ] && _unproven+=("$_id")
  done
done
if [ ${#_waiting[@]} -gt 0 ]; then
  echo "⏳ ${#_waiting[@]} dependent task(s) start on hold — released automatically"
  echo "   as those prerequisites land (review/ with proof) during this run:"
  for _w in "${_waiting[@]}"; do echo "    ${_w}"; done
  _unproven_note ${_unproven[@]+"${_unproven[@]}"}
  echo ""
fi
unset _unproven _id
if [ ${#_PREREQ_ADVICE[@]} -gt 0 ]; then
  echo "⚠ Prerequisite(s) outside the sprint (not auto-lifted):"
  for _a in "${_PREREQ_ADVICE[@]}"; do echo "    ${_a}"; done
  echo "  Backlog tasks are assumed not fully vetted — chat them to define/promote."
  echo ""
fi
unset _waiting _f _w _a _clause _seen_resume _seen_advice

# COUNT is the launch cap for this pass (how many tasks may execute). It bounds
# the scheduler below; a run may execute fewer if some dependents stay on hold
# for prerequisites that never land this pass. loop.sh passes MAX_TASKS=1 to
# run a single task per iteration — that still holds here.
COUNT=${#TASK_FILES[@]}
if [ "$COUNT" -gt "$MAX_TASKS" ]; then
  COUNT=$MAX_TASKS
fi

_resume_n=$(( ${#_PREREQ_RESUME[@]} + ${#_DOING_RESUME[@]} ))
if [ "$_resume_n" -gt 0 ]; then
  echo "▸ up to $COUNT task(s) queued ($((COUNT > _resume_n ? COUNT - _resume_n : 0)) from $NEXT_DIR, $_resume_n resumed from $WORKING_DIR)"
else
  echo "▸ up to $COUNT task(s) queued from $NEXT_DIR"
fi
[ "$_PREREQ_ROUTED" -gt 0 ] && echo "  ($_PREREQ_ROUTED task(s) in $WORKING_DIR/ already complete — routed to $REVIEW_DIR/)"
# The project map is what every worker orients from — flag drift before the
# queue runs on stale pointers (no AI; silent when current).
sprintbias_profile_check >&2 || true
echo ""
unset _resume_n

# Nothing to execute (empty queue, or launch cap 0 after prereq routing only).
if [ "$COUNT" -eq 0 ]; then
  if [ "${_PREREQ_ROUTED:-0}" -gt 0 ]; then
    echo "▸ No tasks launched this pass — prerequisites were resolved; run work again to continue."
  else
    echo "▸ No tasks to launch this pass."
  fi
  exit 0
fi

# Deterministic cleanup at run time: strip the task template's authoring
# scaffolding (section guidance comments, the after-work Completed how-to block,
# the AI footer) from every task about to be worked, in both emit and exec
# modes. The comments have done their authoring job by now; removing them here
# keeps them out of the worked task and off every later reader's context.
for ((_i = 0; _i < COUNT; _i++)); do
  sprintbias_scrub_template_scaffold "${TASK_FILES[$_i]}" || true
done
unset _i

if [ "$VERBOSE" -eq 1 ]; then
  for ((i=0; i<COUNT; i++)); do
    _vf="${TASK_FILES[$i]}"
    _vn="${_vf##*/}"
    echo "──────────────────────────────────────────────────────────"
    echo "  $((i + 1))/$COUNT: $_vn"
    echo "──────────────────────────────────────────────────────────"
    sed 's/^/  /' "$_vf"
    echo ""
  done
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
fi

# ── Runner ──────────────────────────────────────────────────────────

COMPLETED=0
FAILED=0
INCOMPLETE=0
BLOCKERS=0
HARD_FAIL=0
TOTAL_START=$SECONDS
# Quality chain lives in polish.sh: --code = correctness, bare path = deep-judge.
POLISH_SCRIPT="$(dirname "${BASH_SOURCE[0]}")/polish.sh"
PROOF_SCRIPT="$(dirname "${BASH_SOURCE[0]}")/proof.sh"

# Read **Tests** (legacy **Proven by**) from a task file — empty means none.
_task_tests_value() {
  local v
  v=$( { grep -m1 -iE '^\*\*Tests\*\*:' "$1" 2>/dev/null || true; } \
    | sed 's/^[^:]*://; s/^[[:space:]]*//; s/[[:space:]]*$//' )
  if [ -z "$v" ]; then
    v=$( { grep -m1 -iE '^\*\*Proven by\*\*:' "$1" 2>/dev/null || true; } \
      | sed 's/^[^:]*://; s/^[[:space:]]*//; s/[[:space:]]*$//' )
  fi
  printf '%s' "$v"
}

# The command that closes a review/ task: promote runs its Tests, --accept
# closes one whose Tests is none.
_close_cmd() {
  local id tests
  id=$(basename "$1" | grep -oE '^[0-9]+' || true)
  id="${id:-$(basename "$1")}"
  tests="$(_task_tests_value "$1")"
  if grep -q '^check' <<<"$(sprintbias_tests_entries "$tests")"; then printf './sprint.sh promote %s' "$id"
  else printf './sprint.sh promote --accept %s' "$id"; fi
}

# Task title from the "# Task N: Title" heading (falls back to the file name).
_task_title() {
  local t
  t=$(sed -n '1s/^# Task [0-9]*: *//p' "$1" 2>/dev/null)
  printf '%s' "${t:-${1##*/}}"
}

# Every call made on the person's behalf in FILE, one "- " line each:
# conflicts settled under ## Grounding, `Decided:` and `Consequence:` lines
# (gate Notes, worker
# ### Assumptions) and the suggestions the gate took (its Settled block).
_task_calls() {
  {
    sprintbias_grounding_conflicts "$1"
    grep -E '^[[:space:]]*[-*][[:space:]]+(\*\*)?(Decided|Consequence):' "$1" 2>/dev/null \
      | sed -E 's/^[[:space:]]*[-*][[:space:]]+/- /'
    awk '
      /Settled \(accept suggestions\)/ { s = 1; next }
      s && /^  +- / { sub(/^ +- /, "- Decided: "); print; next }
      { s = 0 }
    ' "$1" 2>/dev/null
  } | awk '!seen[$0]++'
}

# The calls for a task that did not finish, under INDENT. Nothing when none.
_print_decisions() {
  local path="$1" indent="$2" c
  c="$(_task_calls "$path")"
  [ -z "$c" ] && return 0
  echo "${indent}The AI made $(printf '%s\n' "$c" | grep -c .) call(s) for you — check you agree:"
  printf '%s\n' "$c" | sed "s/^/${indent}  /"
}

# Scope-outs that name no filed task: each '- Decided:' line saying "out of
# scope" without a #<id> (or "task <id>") prints as the bare gap (Decided: and the reason after
# "because" dropped), one per line. The finishing rule asks for "filed as #N".
_unfiled_gaps() {
  grep -iE '^[[:space:]]*-[[:space:]]*Decided:.*out of scope' "$1" 2>/dev/null \
    | grep -viE '#[0-9]+|task [0-9]+' \
    | sed -E 's/^[[:space:]]*-[[:space:]]*Decided:[[:space:]]*//; s/,?[[:space:]]+because .*//; s/[[:space:]]*\.?[[:space:]]*$//' \
    | cut -c1-100 || true
}

# After the queue: one numbered checklist per task waiting on the human —
# check the decisions, try the change, close it (or send it back).
_report_human_review() {
  local name path tests id step c
  local present=0
  for name in ${TO_REVIEW[@]+"${TO_REVIEW[@]}"}; do
    [ -f "$REVIEW_DIR/$name" ] && present=$((present + 1))
  done
  [ "$present" -eq 0 ] && return 0
  echo ""
  echo "▸ Your turn — $present task(s) built and waiting for you in $REVIEW_DIR/"
  # Calls that change the product for people come first: the landed tasks'
  # Consequence lines and their plans'.
  local -a cfiles=()
  local pid pf
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    cfiles+=("$path")
    pid="$(sprintbias_meta_value "$path" Plan | tr -d '`*#[:space:]')"
    case "$pid" in ''|none) continue ;; esac
    pf="$(sprintbias_find_plan "$pid" 2>/dev/null)" || continue
    case " ${cfiles[*]} " in *" $pf "*) ;; *) cfiles+=("$pf") ;; esac
  done
  c="$(sprintbias_consequence_list "${cfiles[@]}")"
  if [ -n "$c" ]; then
    echo ""
    echo "  What changes for people (each task's ### Decided says what it replaces and why):"
    printf '%s\n' "$c" | sprintbias_consequence_show "    "
    echo "    Change one: ./sprint.sh newtask \"<the change you want>\""
  fi
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    id=$(printf '%s' "$name" | grep -oE '^[0-9]+' || true)
    tests="$(_task_tests_value "$path")"
    [ "$(printf '%s' "$tests" | tr '[:upper:]' '[:lower:]')" = "none" ] && tests=""
    step=1
    echo ""
    echo "  #${id:-?}  $(_task_title "$path")"
    c="$(_task_calls "$path")"
    if [ -n "$c" ]; then
      echo "    $step. Check the $(printf '%s\n' "$c" | grep -c .) call(s) the AI made for you:"
      printf '%s\n' "$c" | sed 's/^/         /'
      echo "       Want one changed? → ./sprint.sh newtask \"<the change you want>\""
      step=$((step + 1))
    fi
    c="$(_unfiled_gaps "$path")"
    if [ -n "$c" ]; then
      echo "    $step. Out of scope but not filed — file each gap as a task:"
      while IFS= read -r g; do
        [ -n "$g" ] && echo "         Unfiled gap: $g → ./sprint.sh newtask \"$g\""
      done <<< "$c"
      step=$((step + 1))
    fi
    if ! sprintbias_has_proof "$path"; then
      echo "    $step. Its tests have not passed yet — read ## Test log in $path"
      echo "       → ./sprint.sh work ${id:-$name}   # try again once you know why"
      step=$((step + 1))
    fi
    echo "    $step. Try the change. Something wrong?"
    echo "       → ./sprint.sh promote --reject ${id:-$name} \"what is wrong\""
    step=$((step + 1))
    if [ -n "$tests" ]; then
      echo "    $step. Happy with it? Sign it off (the breaker checks it, then its tests):"
      echo "       → ./sprint.sh promote ${id:-$name}"
    else
      echo "    $step. Happy with it? Sign it off (the breaker checks it first):"
      echo "       → ./sprint.sh promote --accept ${id:-$name}"
    fi
  done
  echo ""
}

# After the queue: one line per task this run landed unproven, with the one
# command that proves it: its **Tests** rerun, or "<cmd>" when it names none
# (the person or agent knows which command proves it; the runner does not).
_report_unproven() {
  local name path id hint shown=0
  for name in ${TO_REVIEW[@]+"${TO_REVIEW[@]}"}; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    sprintbias_has_proof "$path" && continue
    id="$(task_id "$name")"
    hint="./sprint.sh proof $id"
    bash "$PROOF_SCRIPT" "$id" --dry-run > /dev/null 2>&1 || hint="$hint \"<cmd>\""
    [ "$shown" -eq 1 ] || { echo ""; shown=1; }
    echo "  #$id $SPRINTBIAS_UNPROVEN_LABEL → $hint"
  done
  return 0
}

# After the queue: recap every task that did NOT complete (fail/incomplete/
# drift-blocked). The reason and location are already stamped and printed
# inline mid-run, but a long parallel run scrolls them off-screen — this
# repeats them at the end with the AI-assisted rework command, so a bare
# "N failed" count is never the only thing the human is left holding.
_report_failures() {
  local rec name result dir reason id
  [ ${#TO_FAIL[@]} -eq 0 ] && return 0
  echo ""
  echo "▸ Needs your attention (${#TO_FAIL[@]} did not complete this run):"
  for rec in "${TO_FAIL[@]}"; do
    IFS="$FAIL_DELIM" read -r name result dir reason <<< "$rec"
    id=$(printf '%s' "$name" | grep -oE '^[0-9]+' || true)
    echo "    $name  [$result]"
    [ -n "$reason" ] && echo "      Why:   $reason"
    echo "      Where: $dir/$name"
    [ "$result" = "failed" ] && echo "      Log:   $LOG_DIR/log-work-${name%.md}-*.json"
    _print_decisions "$dir/$name" "      "
    case "$result" in
      failed|incomplete) echo "      → ./sprint.sh work ${id:-$name}   # resume it where it stopped" ;;
      budget) echo "      → ./sprint.sh chat ${id:-$name}   # split it, or raise BUDGET_WORK and work it again" ;;
      *) echo "      → ./sprint.sh chat ${id:-$name}   # rework or redefine with AI assistance" ;;
    esac
  done
  echo ""
}

_model_args=();  [ -n "$MODEL" ] && _model_args=(--model "$MODEL")
# Budget rides only on a tier that can enforce a USD cap (today Claude Code).
# Elsewhere the cap is omitted at source, so no provider is handed a spending
# limit it cannot honor. See sprintbias_budget_capable in lib.sh.
_budget_args=()
if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_WORK:-}" ]; then
  _budget_args=(--budget "$SPRINTBIAS_BUDGET_WORK")
fi

# Shared execution rules — exec + emit worker (one string). Action-bias:
# conversation.md / polish — standards decide → ## Completed. Grounding comes
# first: the gate normally wrote ## Grounding already; the worker fills gaps
# (e.g. a --force run that skipped the gate) before touching code.
_TASK_RULES="$(sprintbias_policy build)

$(sprintbias_grounding_rule)

$(sprintbias_doc_sync_rule)

- Implement ## Done when (automated) (or an older ## Success criteria);
  prerequisites in done/, or proven in review/, are complete.

$(sprintbias_assume_rule)

- Prior '## Outcome': fix its Reason, then finish.
- Done: check off items; ## Completed with '### Files changed' (one repo-relative
  path per product file changed)."

# Emit orchestrator goal (fan-out + sequential).
_WORKER_GOAL="Land each task ## Completed → review/. Workers decide, record and finish
(the finishing rule each worker carries); only work that cannot start goes to blocked/."

# Build the execution prompt for a task file at a given path (exec mode).
_task_prompt() {
  local path="$1" content
  content=$(<"$path")
  cat <<PROMPT
You are executing ONE task from the project queue.
$(sprintbias_orient work)
Task file: $path

TASK:
---
$content
---

Rules:
$_TASK_RULES

$(sprintbias_parallel_rule "$path")

$(sprintbias_proof_rule)

$(sprintbias_fast_rules)
PROMPT
}

# ── Emit mode: hand the queue to the surrounding agent ───────────────
# On orchestration-capable tiers (claude-code Task tool; grok-build
# spawn_subagent) we emit a parallel plan: one FRESH subagent per task so
# contexts never mix. Other tiers get the honest sequential fallback. Same
# routing rules either way so behavior can't drift.
if [ "$AI_MODE" = "emit" ]; then
  _orient="$(sprintbias_orient)"
  _parallel="$(sprintbias_parallel_rule)"
  _proof="$(sprintbias_proof_rule)"
  # Fast mode rides with the proof rule so every worker prompt carries it.
  _fast="$(sprintbias_fast_rules)"
  [ -n "$_fast" ] && _proof="${_proof}

${_fast}"

  _task_list=""
  for ((i=0; i<COUNT; i++)); do
    _tf="${TASK_FILES[$i]}"
    _tn="${_tf##*/}"
    case "$_tf" in
      "$WORKING_DIR"/*)
        _task_list="${_task_list}
- $_tf  (already in doing/ — RESUME unfinished work; do not re-gate)"
        ;;
      *)
        _task_list="${_task_list}
- $_tf"
        ;;
    esac
  done
  unset _tf _tn

  _jobs_hint="in parallel, a few at a time"

  # Checks: the policy docs' Check: lines, run on the finished change before
  # it moves to review/. Only when there are checks.
  _check_step=""
  if [ -n "$_CHECKS_LIST" ]; then
    _check_step="
   Checks (after the breaker, before the task moves to review/): from the
   project root run each command below. When one fails, fix the code (never
   the Check: line) and run them again, up to two repair rounds. Still
   failing: unless an open task is titled \"Fix check: <rule>\", run
   ./sprint.sh newtask \"Fix check: <rule>\", then write
   **Checks:** failing — #<that task's id> under the task's ## Completed.
$(printf '%s\n' "$_CHECKS_LIST" | awk -F'\t' '{ printf "     - %s (%s): `%s`\n", ($2 == "" ? "(no rule)" : $2), $1, $3 }')"
  fi
  [ "$PARALLEL" -eq 1 ] && _jobs_hint="in parallel, up to $MAX_JOBS at a time"

  # Breaker: a fresh context tries to break the change before it lands.
  _break_step=""
  # BREAK=plan: plan members get theirs once, at promote plan:N.
  _break_who="the task has '## Completed'"
  [ "$BREAK_MODE" = plan ] && _break_who="the task has '## Completed' and its **Plan** is none"
  if [ "$RUN_BREAK" -eq 1 ]; then
    if sprintbias_orchestration_capable; then
      _break_step="
   Breaker (whenever $_break_who, in doing/ or already moved
   to review/ by the worker; <stage> is where it is now): launch one more
   FRESH subagent whose entire instruction is:
     \"$(sprintbias_subagent_no_nest)
$(sprintbias_break_rule "docs/tasks/<stage>/<name>")\""
    else
      _break_step="
   Breaker (whenever $_break_who, in doing/ or already moved
   to review/; <stage> is where it is now): reset your focus and act as a
   fresh reviewer:
$(sprintbias_break_rule "docs/tasks/<stage>/<name>")"
    fi
  fi

  _audit_step=""
  [ "$RUN_AUDIT" -eq 1 ] && _audit_step="
   d. If it landed in review/, run: ./sprint.sh polish --code docs/tasks/review/<name>"

  # Deep-judge (polish <file>) presumes correctness, so it runs AFTER the
  # code audit. A BLOCKER verdict does not halt the queue — file stays in review/.
  _excellence_step=""
  [ "$RUN_EXCELLENCE" -eq 1 ] && _excellence_step="
   e. If it landed in review/, run: ./sprint.sh polish docs/tasks/review/<name>
      (leave it in review/ even if the verdict is BLOCKER)"

  _dep_order_note="
Dependency order: only start a task when every '**Depends on**' id is in
done/, or in review/ with a '**Proof**:' line under ## Completed (or absent
from disk). A review/ task without proof is in review, unproven and holds its
dependents. Among runnable tasks, take the first in the list below: it is in
launch order (most tasks waiting on it in this run, then most **Touching:**
files, then lowest ID).
If a listed path is already under doing/, it is a RESUME — work it in place
(do not move from next/). Prerequisites still in backlog/ or blocked/ are
NOT auto-lifted; leave their dependents in next/ and tell the user to run
./sprint.sh chat <id>."

  # Shared closing-report spec. Both emit prompts (orchestrated + sequential)
  # end with this so their summary matches, in shape, what work prints in exec
  # mode (_report_human_review + _report_failures). One source so a user gets
  # the same '▸ Needs your attention' recap whichever mode ran — emit no longer
  # drops the failure recap that exec produces.
  _EMIT_REPORT="When every task has been routed, print a final summary in exactly this
shape (it must match what work prints in exec mode, so the user sees the same
report whichever mode ran). Omit any section that has no tasks.

▸ Done: <N> completed, <N> failed, <N> incomplete, <N> skipped

For each task now in review/ (built — waiting on the human), one checklist:
▸ Your turn — <N> task(s) built and waiting for you in docs/tasks/review/

  What changes for people (each task's ### Decided says what it replaces and why):
    #<id>   <what changes: the part of each '- Consequence:' line before ', was', one per line; a task with calls under ## Completed shows only those; 'plan <N>' for a plan file's>
    Change one: ./sprint.sh newtask \"<the change you want>\"
  (leave this block out when there are none)

  #<id>  <title from the task's first heading>
    1. Check the <N> call(s) the AI made for you:
         - <each conflict line under ## Grounding, each '- Decided:' line, and each
           suggestion the gate took (its 'Settled (accept suggestions)' block), as written>
       Want one changed? → ./sprint.sh newtask \"<the change you want>\"
    2. Try the change. Something wrong?
       → ./sprint.sh promote --reject <id> \"what is wrong\"
    3. Happy with it? Sign it off (the breaker checks it first):
       → ./sprint.sh promote --accept <id>
  (for each '- Decided:' line saying out of scope with no #<id>, add after step 1:
         Unfiled gap: <the gap> → ./sprint.sh newtask \"<the gap>\"
   and when the task has no **Proof** line, add after step 1:
    2. Its tests have not passed yet — read ## Test log in docs/tasks/review/<name>
       → ./sprint.sh work <id>   # try again once you know why
   drop step 1 and renumber when there are no calls. When the
   task's Tests field names suite scripts, step 3 reads instead:)
    3. Happy with it? Sign it off (the breaker checks it, then its tests):
       → ./sprint.sh promote <id>

For each task that did NOT complete (landed in blocked/, or stopped short in doing/):
▸ Needs your attention (<N> did not complete this run):
    <name>  [failed|incomplete|blocked]
      Why:   <the one-line Reason from that task's ## Outcome stamp>
      Where: <docs/tasks/blocked/<name>, or docs/tasks/doing/<name> when it stopped short>
      → ./sprint.sh work <id>   # resume it (doing/)
      → ./sprint.sh chat <id>   # rework or redefine with AI assistance (blocked/)

When any task recorded '### Doc follow-ups', end with:
▸ Doc follow-ups recorded (<N>) — filed into one backlog task on the next
  ./sprint.sh work or promote.

Use each task's numeric id for <id>."

  if sprintbias_orchestration_capable; then
    sprintbias_run -p "You are running the SprintBias task queue: $COUNT task(s) to execute.
${_orient}

Execute each task in $(sprintbias_subagent_own_fresh work) so tasks never share
context. Dispatch them $_jobs_hint. You are the orchestrator — the subagents
do the work, you move the files.

Always move with: git mv SRC DEST || mv SRC DEST (git mv first; plain mv finishes when untracked).
$_dep_order_note
$_WORKER_GOAL

For EACH task file listed below (honor dependency order):
1. If it is not already in doing/: move it — git mv <path> docs/tasks/doing/ || mv <path> docs/tasks/doing/
   If it is already in doing/, skip the move (resume in place).
2. Launch a subagent whose entire instruction is:
     \"Execute ONE task. Read the task file at docs/tasks/doing/<name> and do the work.
$(sprintbias_subagent_no_nest)
$_TASK_RULES

$_parallel

$_proof\"$_break_step$_check_step
3. When the subagent returns, read the task (docs/tasks/doing/<name>, or
   docs/tasks/review/<name> when the worker moved it) and route it:
   a. contains a '## Completed' section → first DELETE any stale '## Outcome'
      block left by a prior failed attempt (a completed task must not carry a
      contradictory failure stamp into review/), then, unless it is already
      there, git mv it to docs/tasks/review/ || mv it to docs/tasks/review/
      Then tell the user: Requires human review; close it with ./sprint.sh promote <id> (or ./sprint.sh promote --accept <id> when its **Tests** line is none).
   b. the worker wrote ## Outcome with **Result**: blocked (the task cannot
      start) → keep that Outcome and git mv it to docs/tasks/blocked/ ||
      mv it to docs/tasks/blocked/
   c. otherwise (it stopped short) → leave it in docs/tasks/doing/, where the
      next ./sprint.sh work resumes it, ending with a durable ## Outcome stamp
      so every dependent's hold line can name the reason:
        ## Outcome
        **Result**: incomplete
        **Reason**: <one line — why it stopped short>
        **At**: <today, YYYY-MM-DD>${_audit_step}${_excellence_step}

Tasks (in order):$_task_list

$_EMIT_REPORT"
  else
    # Honest sequential fallback — no subagent tool assumed.
    sprintbias_run -p "You are running the SprintBias task queue: $COUNT task(s) to execute.
${_orient}

Work the tasks ONE AT A TIME, in dependency order (then the listed launch order). You do not
have a subagent tool, so you are the worker, not an orchestrator — after
finishing each task, reset your focus and start the next one from a clean slate.

Always move with: git mv SRC DEST || mv SRC DEST (git mv first; plain mv finishes when untracked).
$_dep_order_note
$_WORKER_GOAL

For EACH task file listed below:
1. If it is not already in doing/: move it — git mv <path> docs/tasks/doing/ || mv <path> docs/tasks/doing/
   If it is already in doing/, skip the move (resume in place).
2. Read docs/tasks/doing/<name> and do the work:
$_TASK_RULES

$_parallel

$_proof$_break_step$_check_step
3. Route it:
   a. you wrote a '## Completed' section → first DELETE any stale '## Outcome'
      block left by a prior failed attempt (a completed task must not carry a
      contradictory failure stamp into review/), then, unless it is already
      there, git mv it to docs/tasks/review/ || mv it to docs/tasks/review/
      Then tell the user: Requires human review; close it with ./sprint.sh promote <id> (or ./sprint.sh promote --accept <id> when its **Tests** line is none).
   b. the worker wrote ## Outcome with **Result**: blocked (the task cannot
      start) → keep that Outcome and git mv it to docs/tasks/blocked/ ||
      mv it to docs/tasks/blocked/
   c. otherwise (it stopped short) → leave it in docs/tasks/doing/, where the
      next ./sprint.sh work resumes it, ending with a durable ## Outcome stamp
      so every dependent's hold line can name the reason:
        ## Outcome
        **Result**: incomplete
        **Reason**: <one line — why it stopped short>
        **At**: <today, YYYY-MM-DD>${_audit_step}${_excellence_step}

Tasks (in order):$_task_list

$_EMIT_REPORT"
  fi
  _report_person
  exit 0
fi

# ── Run journal (exec only) ──────────────────────────────────────────
# A per-task JSON log already exists (docs/tmp/log-work-*.json). This is the
# missing RUN-level record: one JSONL file capturing the plan and every task
# transition (started / routed <dest> / crashed <log>, each with the run's
# outcome). The per-task logs prove what one agent did; the journal proves what
# the QUEUE did — so a run that dies mid-queue leaves a readable post-mortem.
# Its "run" event carries this run's pid and it ends with "run_end", which is
# how the next run tells an abandoned doing/ task from a live one
# (sprintbias_run_live). loop names the file (_SPRINTBIAS_LOOP_JOURNAL) so it
# can read what each pass did. Best-effort throughout: _journal never fails a run.
RUN_JOURNAL="${_SPRINTBIAS_LOOP_JOURNAL:-$LOG_DIR/run-work-$(date +%Y%m%d-%H%M%S)-$$.jsonl}"
unset _SPRINTBIAS_LOOP_JOURNAL
: > "$RUN_JOURNAL" 2>/dev/null || RUN_JOURNAL=""
_journal() {
  [ -n "$RUN_JOURNAL" ] || return 0
  local event="$1"; shift
  local ts key val out
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || true)"
  out="$(printf '{"ts":"%s","event":"%s"' "$ts" "$event")"
  # Remaining args are key value pairs; every value is JSON-string-escaped.
  while [ $# -ge 2 ]; do
    key="$1"; val="$2"; shift 2
    val="${val//\\/\\\\}"; val="${val//\"/\\\"}"
    out="$out$(printf ',"%s":"%s"' "$key" "$val")"
  done
  printf '%s}\n' "$out" >> "$RUN_JOURNAL" 2>/dev/null || true
}

# Open the journal with the plan for this run (basenames, in launch order).
_journal_plan=""
for ((_ji = 0; _ji < COUNT; _ji++)); do
  _journal_plan="$_journal_plan ${TASK_FILES[$_ji]##*/}"
done
# One task has nothing to overlap: run it on the sequential path, which shows
# each step live instead of a quiet background job.
[ "$PARALLEL" -eq 1 ] && [ "$COUNT" -le 1 ] && PARALLEL=0

_journal run pid "$$" count "$COUNT" parallel "$PARALLEL" jobs "$MAX_JOBS" \
  plan "${_journal_plan# }"
unset _journal_plan _ji
trap '_journal run_end' EXIT

# ── exec helpers (shared by sequential and parallel) ─────────────────

# Live progress rendering is sprintbias_stream_filter (lib.sh) — one readable
# line per stream-json step, shared with plan think and any future streaming
# command so the renderer stays in lockstep.

# Run the AI on a task already in doing/. Requests the provider-neutral
# stream-json contract (NDJSON progress + Claude-shaped assistant/result
# events). Profiles translate: Claude keeps stream-json (+ --verbose);
# Grok maps to streaming-messages-json and drops Claude-only flags.
# Raw event log always lands in docs/tmp/ and grows as the run goes; pass
# display=1 (sequential) to also render live progress on the terminal. The
# parallel runner passes the LOG path so it can sample each task's latest step.
# Either way work shows progress itself, so it claims the line
# (_SPRINTBIAS_HEARTBEAT_ON) and the provider ticks no dots. An optional NUDGE
# is added after the task prompt. The log is appended to, so a nudge run follows
# the first run in one log and the router reads the last result. Returns the
# CLI's exit code.
_run_task() {
  local name="$1" display="${2:-0}" log="${3:-}" nudge="${4:-}" prompt
  [ -n "$log" ] || log="$(sprintbias_log_path work "$name")"
  local _SPRINTBIAS_HEARTBEAT_ON=1 where
  where="$(_task_where "$name")"
  prompt="$(_task_prompt "${where:-$WORKING_DIR/$name}")"
  [ -n "$nudge" ] && prompt="$prompt

$nudge"
  local handoff
  handoff="$(sprintbias_handoff_steps work "${where:-$WORKING_DIR/$name}" "./sprint.sh work $(task_id "$name")")"
  if [ "$display" -eq 1 ]; then
    sprintbias_run -p "$prompt" --handoff "$handoff" \
      ${_model_args[@]+"${_model_args[@]}"} \
      ${_budget_args[@]+"${_budget_args[@]}"} \
      --tools "$TOOLS" \
      --permissions "$PERMISSIONS" \
      --output-format stream-json 2>&1 \
      | tee -a "$log" | sprintbias_stream_filter
  else
    sprintbias_run -p "$prompt" --handoff "$handoff" \
      ${_model_args[@]+"${_model_args[@]}"} \
      ${_budget_args[@]+"${_budget_args[@]}"} \
      --tools "$TOOLS" \
      --permissions "$PERMISSIONS" \
      --output-format stream-json >> "$log" 2>&1
  fi
}

# The run's outcome, read from the structured result in LOG by the CLI
# profile (sprintbias_interpret_run): finished | max_turns | budget | no_start
# | error. A non-zero exit never reads as a clean finish.
_run_outcome() {
  local rc="$1" log="$2" oc
  sprintbias_interpret_run "$log" "$rc" >/dev/null 2>&1 || true
  oc="${SPRINTBIAS_RUN_OUTCOME:-error}"
  [ "$rc" -ne 0 ] && [ "$oc" = "finished" ] && oc="error"
  printf '%s' "$oc"
}

# True when the worker wrote its own ## Outcome with **Result**: blocked (the
# task cannot start).
_worker_blocked() {
  [ "$(sprintbias_meta_value "$1" Result | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')" = "blocked" ]
}

_NUDGE="Your last run on this task ended without a '## Completed' section.
Finish the work now and write ## Completed as the rules above say. Only when
it cannot go on (no reasonable reading, or access or credentials only the
person holds), write ## Outcome with **Result**: blocked and a one-line **Reason**:."

# Work NAME (already in doing/) into LOG. A run that finished clean but left no
# ## Completed (and no blocked Outcome) gets one inline resume with _NUDGE, in
# the same log. Returns the last run's exit code; the router reads its outcome.
_work_task() {
  local name="$1" display="$2" log="$3" rc=0 cur
  _run_task "$name" "$display" "$log" || rc=$?
  cur="$(_task_where "$name")"
  [ "$cur" = "$WORKING_DIR/$name" ] || return "$rc"
  grep -q '^## Completed' "$cur" && return "$rc"
  _worker_blocked "$cur" && return "$rc"
  [ "$(_run_outcome "$rc" "$log")" = "finished" ] || return "$rc"
  echo "  ↻ #$(task_id "$name") ended without '## Completed' — resuming it once to finish."
  rc=0
  _run_task "$name" "$display" "$log" "$_NUDGE" || rc=$?
  return "$rc"
}

# Breaker (exec): a fresh agent writes tests designed to fail against the
# task's change, fixes what it can, and drops **Proof** for what it cannot.
# Bounded turns and its own budget; a breaker crash never blocks the landing.
_run_breaker() {
  local file="$1" name="$2" log b
  _break_this "$file" || return 0
  log="$(sprintbias_log_path break "$name")"
  echo "  ▸ Breaker: trying to break the change (off: --no-break or BREAK=off)..."
  local rc=0
  sprintbias_break_run "$file" "$log" || rc=$?
  if [ "$rc" -eq 0 ]; then
    b="$(sprintbias_break_line "$file")"
    echo "  ✓ Breaker done${b:+ — $b}"
  elif [ "$rc" -eq 124 ]; then
    echo "  ⚠ Breaker timed out (BREAK_TIMEOUT ${SPRINTBIAS_BREAK_TIMEOUT:-2400}s) and was stopped — landing as the worker left it (log: $log)"
  else
    echo "  ⚠ Breaker did not finish — landing as the worker left it (log: $log)"
  fi
  return 0
}

# True when the per-task breaker runs on FILE this session: BREAK=on, or
# BREAK=plan and FILE is in no open plan (no plan-wide pass will reach it).
_break_this() {
  [ "$RUN_BREAK" -eq 1 ] && sprintbias_break_task "$1"
}

# Post-landing steps for a task this run completed, wherever it sits (doing/,
# or review/ when the worker moved it itself): the breaker (_break_this), then
# the opt-in code audit and excellence judge. Each step edits the file in
# place and never moves it; none can fail the queue. It sets no counters, so
# the parallel runner can run it in a background job (_count_blocker reads its
# verdict afterwards, in the parent).
_post_land() {
  local file="$1" name="$2" log="${3:-}"
  _run_breaker "$file" "$name"
  if [ "$RUN_AUDIT" -eq 1 ] && [ -f "$POLISH_SCRIPT" ]; then
    echo "  ▸ Running code audit..."
    if bash "$POLISH_SCRIPT" --code "$file"; then
      echo "  ✓ Audit passed"
    else
      echo "  ⚠ Audit completed with warnings (see task file)"
    fi
  fi
  # Deep-judge (polish <file>) presumes correctness, so it runs AFTER the
  # code audit. It appends its own '## Excellence' section to the task file.
  # A BLOCKER verdict does NOT halt the queue — the task still routes to
  # review/; the blocker is only counted (_count_blocker) in the end-of-run
  # summary.
  if [ "$RUN_EXCELLENCE" -eq 1 ] && [ -f "$POLISH_SCRIPT" ]; then
    echo "  ▸ Running excellence audit..."
    if bash "$POLISH_SCRIPT" "$file"; then
      echo "  ✓ Excellence audit passed"
    else
      echo "  ⚠ Excellence audit completed with findings (see task file)"
    fi
  fi
  _land_checks "$name" "$log"
  return 0
}

# Checks (exec): run the policy docs' Check: lines on the finished change. A
# failure resumes the same worker with the report, up to two repair rounds.
# Still failing: the failing lines and report go to docs/tmp/checks-fail-NAME,
# and the parent files the fix task when it lands the task (_land_check_fail).
_land_checks() {
  local name="$1" log="${2:-}" round=0 st="$LOG_DIR/checks-fail-$1"
  [ -n "$_CHECKS_LIST" ] || return 0
  [ -f "$log" ] || log="$(sprintbias_log_path work "$name")"
  rm -f "$st" "$st.report"
  echo "  ▸ Checks: running the policy docs' Check: lines..."
  while ! sprintbias_run_checks "$_CHECKS_LIST"; do
    if [ "$round" -ge 2 ]; then
      mkdir -p "$LOG_DIR"
      printf '%s' "$SPRINTBIAS_CHECKS_FAILED" > "$st"
      printf '%s' "$SPRINTBIAS_CHECKS_REPORT" > "$st.report"
      echo "  ✗ Checks: still failing after 2 repair rounds — a fix task is filed as it lands"
      return 0
    fi
    round=$((round + 1))
    echo "  ↻ Checks failed — repair round $round of 2:"
    printf '%s' "$SPRINTBIAS_CHECKS_REPORT" | head -n 12 | sed 's/^/    /'
    _run_task "$name" 0 "$log" "The project's checks fail on your finished change:
$SPRINTBIAS_CHECKS_REPORT
Fix the code so each check passes, and keep ## Completed current. Never change
a Check: line: policy docs are governing sources, so a check you believe is
wrong goes under ### Doc follow-ups." || true
  done
  echo "  ✓ Checks: $SPRINTBIAS_CHECKS_N passed"
  return 0
}

# File what _land_checks left for NAME, now in review/: per failing rule, reuse
# an open task titled "Fix check: <rule>" or file one, then write
# **Checks:** failing — #N under ## Completed. Runs in the parent, one at a time.
_land_check_fail() {
  local name="$1" file="$REVIEW_DIR/$1" st="$LOG_DIR/checks-fail-$1"
  local line rest rule title n nums="" k=0 body held f
  [ -f "$st" ] || return 0
  # Left by an earlier, interrupted run: only this run's checks file a task.
  if [ ! -f "$file" ] || [ -z "$_CHECKS_LIST" ]; then rm -f "$st" "$st.report"; return 0; fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    k=$((k + 1))
    rest="${line#*$'\t'}"; rule="${rest%%$'\t'*}"; [ -n "$rule" ] || rule="${rest#*$'\t'}"
    title="Fix check: $(printf '%s' "$rule" | cut -c1-70)"
    n=""
    for f in docs/tasks/backlog/*.md "$NEXT_DIR"/*.md "$WORKING_DIR"/*.md "$BLOCKED_DIR"/*.md "$REVIEW_DIR"/*.md; do
      [ -f "$f" ] || continue
      [ "$(task_title "$f")" = "$title" ] && { n="$(task_id "$f")"; break; }
    done
    if [ -n "$n" ]; then
      echo "    Checks: \"$rule\" already has open fix task #$n"
    else
      body="$(awk -v k="$k" '/^- / { i++ } i == k' "$st.report")"
      held="$(sprintbias_meta_value "$file" Held)"
      if sprintbias_file_fix_task "$(task_id "$name")" "$body" "$title" > /dev/null 2>&1 \
         && [ -n "$SPRINTBIAS_FIX_ID" ]; then
        n="$SPRINTBIAS_FIX_ID"
        # The fix task carries the failure; dependents are not held by it.
        _sprintbias_write_field "$file" Held "${held:-none}" || true
        echo "    Checks: filed fix task #$n → $SPRINTBIAS_FIX_TASK"
      else
        echo "    ⚠ Checks: could not file a fix task for \"$rule\""
        continue
      fi
    fi
    case ", $nums, " in *", #$n, "*) ;; *) nums="${nums:+$nums, }#$n" ;; esac
  done < "$st"
  rm -f "$st" "$st.report"
  [ -n "$nums" ] || return 0
  # One line: a re-landed task's earlier **Checks:** line (and the blank after
  # it) gives way to this one. CRLF headings match.
  awk -v l="**Checks:** failing — $nums" '
    drop && /^[ \t]*\r?$/ { drop = 0; next }
    { drop = 0 }
    /^\*\*Checks:\*\* / { drop = 1; next }
    { print }
    !d && /^## Completed[ \t\r]*$/ { print ""; print l; d = 1 }' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
  echo "  ✗ **Checks:** failing — $nums (promote holds #$(task_id "$name") until they pass)"
  return 0
}

# Prove a task its worker completed with no Proof line: proof.sh runs the
# task's **Tests** (it alone builds those commands) and writes the line on a
# pass, or logs the failure under ## Test log. The file never moves. A task
# with **Tests**: none, or whose tests fail, lands unproven and the closing
# recap names its proof command (_report_unproven). Runs before _post_land,
# so the breaker works on a proven task.
_land_proof() {
  local cur id out rc=0
  cur="$(_task_where "$1")"
  case "$cur" in "$WORKING_DIR/"*|"$REVIEW_DIR/"*) ;; *) return 0 ;; esac
  sprintbias_has_proof "$cur" && return 0
  [ -f "$PROOF_SCRIPT" ] || return 0
  id="$(task_id "$1")"
  mkdir -p "$LOG_DIR"
  out="$LOG_DIR/.proof-${1%.md}-$$.out"
  echo "  ▸ Proof: running #$id's **Tests**..."
  bash "$PROOF_SCRIPT" "$id" < /dev/null > "$out" 2>&1 || rc=$?
  [ "$rc" -eq 0 ] || echo "    (exit $rc)"
  grep -v '^[[:space:]]*$' "$out" | tail -n 1 | sed 's/^/  /' || true
  rm -f "$out"
  return 0
}

# ── Plan-mode audit (BREAK=plan) ──────────────────────────────────
# A plan member, once landed in review/, gets the read-only code audit
# (polish --code, SPRINTBIAS_AUDIT_READONLY=1) as a background job. It holds
# no dependent: the task already reads landed, and each finding becomes a fix
# task in the same plan (polish.sh). In the parallel pool the job holds a
# --jobs slot, since it is an AI run; the sequential runner runs it beside the
# next task. The run waits for every audit before its summary.
# - Decided: landing never waits on the audit; it starts after the parent has
#   moved the task to review/, because landing must not wait on an AI step.
AUDIT_PIDS=(); AUDIT_NAMES=(); AUDIT_OUTS=(); AUDIT_SLOTS=()
# The pool sets _AUDIT_SLOT to the landed job's slot before _audit_launch, so
# its audit tests against the job's own data; the sequential runner leaves it
# empty.
_AUDIT_SLOT=""

# True when NAME, landed in review/ this run, gets the plan-mode audit: BREAK
# is plan, the per-task breaker skips it (a plan member), and --audit has not
# already run the fixing audit on it.
_audit_wanted() {
  [ "$RUN_BREAK" -eq 1 ] && [ "$BREAK_MODE" = plan ] && [ "$RUN_AUDIT" -eq 0 ] || return 1
  [ -f "$POLISH_SCRIPT" ] && [ -f "$REVIEW_DIR/$1" ] || return 1
  ! _break_this "$REVIEW_DIR/$1"
}

# Start NAME's audit in the background. Returns 1 when it gets none.
_audit_launch() {
  local name="$1" out
  _audit_wanted "$name" || return 1
  mkdir -p "$LOG_DIR"
  out="$LOG_DIR/.audit-${name%.md}-$$.out"
  ( trap '{ echo >&9; } 2>/dev/null' EXIT
    [ -n "$_AUDIT_SLOT" ] && export SPRINTBIAS_SLOT="$_AUDIT_SLOT"
    SPRINTBIAS_AUDIT_READONLY=1 bash "$POLISH_SCRIPT" --code "$REVIEW_DIR/$name" < /dev/null 9>&- ) > "$out" 2>&1 &
  AUDIT_PIDS+=("$!"); AUDIT_NAMES+=("$name"); AUDIT_OUTS+=("$out"); AUDIT_SLOTS+=("$_AUDIT_SLOT")
  _journal audit_started task "$name"
  echo "  ▸ Audit: #$(task_id "$name") runs in the background (read-only); its dependents start now"
  return 0
}

# Print each finished audit's report (with `wait`, wait for all first). In
# the parallel pool each one frees its slot. Returns 0 when one was reaped.
_audit_reap() {
  local k n=0
  [ "${1:-}" = wait ] && [ "$(_audit_running)" -gt 0 ] \
    && echo "▸ Waiting for $(_audit_running) read-only audit(s) to finish..."
  for ((k=0; k<${#AUDIT_PIDS[@]}; k++)); do
    [ "${AUDIT_PIDS[$k]}" -ne 0 ] || continue
    if [ "${1:-}" != wait ] && kill -0 "${AUDIT_PIDS[$k]}" 2>/dev/null; then continue; fi
    wait "${AUDIT_PIDS[$k]}" 2>/dev/null || true
    AUDIT_PIDS[$k]=0
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "▸ Audit done: ${AUDIT_NAMES[$k]} ($((SECONDS - TOTAL_START))s)"
    [ -f "${AUDIT_OUTS[$k]}" ] && cat "${AUDIT_OUTS[$k]}"
    rm -f "${AUDIT_OUTS[$k]}"
    _journal audit_done task "${AUDIT_NAMES[$k]}"
    [ "$PARALLEL" -eq 1 ] && RUNNING=$((RUNNING - 1))
    echo ""
    n=$((n + 1))
  done
  [ "$n" -gt 0 ]
}

# How many audits are still running.
_audit_running() {
  local k n=0
  for ((k=0; k<${#AUDIT_PIDS[@]}; k++)); do
    [ "${AUDIT_PIDS[$k]}" -ne 0 ] && kill -0 "${AUDIT_PIDS[$k]}" 2>/dev/null && n=$((n + 1))
  done
  printf '%s' "$n"
}

# True when a completed task has a landing step to run in a job: the proof
# (no Proof line yet) or any _post_land step.
_landing_job() {
  _post_land_on "$1" && return 0
  local cur
  cur="$(_task_where "$1")"
  [ -n "$cur" ] && ! sprintbias_has_proof "$cur"
}

# True when _post_land has any step to run this session (on NAME, when given:
# a plan member under BREAK=plan has no breaker step).
_post_land_on() {
  if [ "$RUN_BREAK" -eq 1 ]; then
    if [ -n "${1:-}" ]; then
      _break_this "$(_task_where "$1")" && return 0
    else
      return 0
    fi
  fi
  [ -n "$_CHECKS_LIST" ] && return 0
  [ -f "$POLISH_SCRIPT" ] || return 1
  [ "$RUN_AUDIT" -eq 1 ] || [ "$RUN_EXCELLENCE" -eq 1 ]
}

# Count an excellence BLOCKER once _post_land has run on NAME. Detect it by the
# appended verdict line, not the exit code: exit 1 also covers the
# UNCLEAR/parse-failure case, which is not a blocker.
_count_blocker() {
  local cur
  [ "$RUN_EXCELLENCE" -eq 1 ] && [ -f "$POLISH_SCRIPT" ] || return 0
  cur="$(_task_where "$1")"
  if [ -n "$cur" ] && grep -q '^- \*\*Verdict\*\*: BLOCKER' "$cur"; then
    BLOCKERS=$((BLOCKERS + 1))
    echo "  ⚠ Excellence: BLOCKER recorded — routing to review/ for human attention"
  fi
  return 0
}

# Where NAME sits now: its doing/, review/ or blocked/ path, or nothing.
_task_where() {
  if   [ -f "$WORKING_DIR/$1" ]; then printf '%s' "$WORKING_DIR/$1"
  elif [ -f "$REVIEW_DIR/$1" ];  then printf '%s' "$REVIEW_DIR/$1"
  elif [ -f "$BLOCKED_DIR/$1" ]; then printf '%s' "$BLOCKED_DIR/$1"
  fi
}

# ── Follow-ons ──────────────────────────────────────────────────────
# A worker past half its context lands what is done and files the rest as its
# own task, **Parent** and **Depends on**: its id (sprintbias_split_rule). After
# a completed run, work finds that follow-on by **Parent** and says so; in a
# plan run one in the run's plan joins the run and launches once its parent
# lands (it depends on it). Outside a plan run, or in another plan, it waits in
# next/ for the next work.
# - Decided: a follow-on joins only when it reads **Status: READY**, because
#   the run has no gate pass mid-run; one without it stays where it is.
# - Decided: a READY follow-on the worker left in backlog/ is moved to next/,
#   because newtask creates it there and next/ is where work picks it up.
# - Decided: a failed run's follow-on gets no line and no join, because the
#   failure routes as today and the follow-on waits on its parent anyway.
# - Decided: a follow-on is a task filed during this run; next/ and backlog/
#   tasks present at the start are never one, because **Parent** also groups
#   chat and split children, which must stay where the person filed them.
_FOLLOW_SEEN=" "
for _ff in "$NEXT_DIR"/*.md "$BACKLOG_DIR"/*.md; do
  [ -f "$_ff" ] && _FOLLOW_SEEN="$_FOLLOW_SEEN${_ff##*/} "
done

# _follow_ons NAME -> the next/ or backlog/ tasks whose **Parent** is NAME's
# id and that this run neither holds nor already reported, one path per line.
_follow_ons() {
  local id f n p held=" "
  id="$(task_id "$1")"
  case "$id" in ""|*[!0-9]*) return 0 ;; esac
  for f in ${TASK_FILES[@]+"${TASK_FILES[@]}"}; do held="$held${f##*/} "; done
  for f in "$NEXT_DIR"/*.md "$BACKLOG_DIR"/*.md; do
    [ -f "$f" ] || continue
    n="${f##*/}"
    sprintbias_is_task_name "$n" || continue
    case "$held$_FOLLOW_SEEN" in *" $n "*) continue ;; esac
    p="$(sprintbias_meta_value "$f" Parent | tr -d '[:space:]')"
    p="${p#\#}"; p="${p%%[!0-9]*}"
    [ -n "$p" ] && [ "$((10#$p))" -eq "$((10#$id))" ] || continue
    printf '%s\n' "$f"
  done
  return 0
}

# _take_follow_ons NAME -> print "↳ #N continued as #M" for each follow-on
# NAME's run filed; fill _JOIN with the next/ paths that join this run (a plan
# run, the follow-on's **Plan** the run's, READY). A joining task is added to
# the plan's members when the plan file does not list it yet.
_JOIN=()
_take_follow_ons() {
  local f n id m plan where pf
  _JOIN=()
  id="$(task_id "$1")"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    n="${f##*/}"; m="$(task_id "$n")"
    _FOLLOW_SEEN="$_FOLLOW_SEEN$n "
    if ! grep -q '^\*\*Status: READY\*\*' "$f"; then
      echo "  ↳ #$id continued as #$m (not READY: left in ${f%/*}/)"
      _journal follow_on task "$n" parent "$id" joined no reason not-ready
      continue
    fi
    if [ "$f" != "$NEXT_DIR/$n" ]; then move_file "$f" "$NEXT_DIR/$n"; f="$NEXT_DIR/$n"; fi
    plan="$(sprintbias_meta_value "$f" Plan | tr -d '[:space:]')"
    plan="${plan#\#}"; plan="${plan%%[!0-9]*}"
    if [ -n "$PLAN_ID" ] && [ -n "$plan" ] && [ "$((10#$plan))" -eq "$((10#$PLAN_ID))" ]; then
      case "$_PLAN_MEMBERS" in *" $((10#$m)) "*|*" $m "*) ;; *)
        pf="$(sprintbias_find_plan "$PLAN_ID" 2>/dev/null)" \
          && sprintbias_plan_add_member "$pf" "$m" >/dev/null 2>&1 || true
        _PLAN_MEMBERS="$_PLAN_MEMBERS$m "
        _STALL_SCOPE="${_STALL_SCOPE:- }$m " ;;
      esac
      _JOIN+=("$f")
      COUNT=$((COUNT + 1))
      echo "  ↳ #$id continued as #$m (joins this run; starts once #$id lands)"
      _journal follow_on task "$n" parent "$id" joined yes
    else
      where="waits in next/ for the next ./sprint.sh work"
      [ -n "$PLAN_ID" ] && where="plan ${plan:-none}, not this run's: $where"
      echo "  ↳ #$id continued as #$m ($where)"
      _journal follow_on task "$n" parent "$id" joined no
    fi
  done <<FEOF
$(_follow_ons "$1")
FEOF
  return 0
}

# True when the run finished NAME (OUTCOME finished, or budget when the cap hit
# after the write-up): ## Completed, in doing/ or in review/ (the worker moved
# it). These are the tasks _post_land runs on.
_run_completed() {
  local cur
  case "$2" in finished|budget) ;; *) return 1 ;; esac
  cur="$(_task_where "$1")"
  [ -n "$cur" ] && [ "$cur" != "$BLOCKED_DIR/$1" ] \
    && grep -q '^## Completed' "$cur"
}

# Land a task whose run is over (post-landing steps already done): from doing/
# it moves to review/; one already in review/ stays. Counts and prints it.
# Anything else (gone, or moved to blocked/ meanwhile) goes through
# _route_result's other branches. OUTCOME (default finished) rides into the
# journal.
_land_completed() {
  local name="$1" outcome="${2:-finished}" cur
  cur="$(_task_where "$name")"
  if [ "$cur" = "$REVIEW_DIR/$name" ]; then
    COMPLETED=$((COMPLETED + 1))
    _note_review "$name"
    _journal routed task "$name" dest review outcome "$outcome" note already-promoted
    echo "  ✓ Complete → $REVIEW_DIR/$name (moved there during the run)"
    sprintbias_tidy_task "$cur"
    sprintbias_has_proof "$cur" \
      || echo "    No **Proof**: line — $SPRINTBIAS_UNPROVEN_LABEL; its dependents wait."
    echo "    Requires human review → $(_close_cmd "$cur")"
    _land_check_fail "$name"
  elif [ "$cur" = "$WORKING_DIR/$name" ]; then
    # Completed cleanly — drop any stale failure stamp from a prior attempt so
    # it doesn't ride into review/ contradicting the ## Completed section.
    _strip_outcome "$cur"
    move_file "$cur" "$REVIEW_DIR/$name"
    COMPLETED=$((COMPLETED + 1))
    _note_review "$name"
    _journal routed task "$name" dest review outcome "$outcome"
    echo "  ✓ Complete → $REVIEW_DIR/$name"
    sprintbias_tidy_task "$REVIEW_DIR/$name"
    # Landed means review/ plus a proof line. Without one the task
    # still lands here, but it releases nothing: say so instead of refusing it.
    sprintbias_has_proof "$REVIEW_DIR/$name" \
      || echo "    No **Proof**: line — $SPRINTBIAS_UNPROVEN_LABEL; its dependents wait."
    echo "    Requires human review → $(_close_cmd "$REVIEW_DIR/$name")"
    _land_check_fail "$name"
  else
    _route_result "$name" 0 "$outcome"
  fi
  return 0
}

# Route a finished task by its run's OUTCOME (_run_outcome) and its file.
# Args: name  exit_code  outcome  [log]
#   finished + ## Completed            → review/ (post-landing steps first)
#   finished + worker's blocked Outcome → blocked/, its Reason kept
#   finished, no ## Completed          → stays in doing/ stamped incomplete
#                                        (_work_task already resumed it once)
#   budget                             → blocked/ stamped budget: a person
#                                        raises BUDGET_WORK or splits the task
#   error | no_start | max_turns       → stays in doing/ stamped failed; the
#                                        queue stops
# blocked/ holds tasks that cannot start (sprintbias_proof_rule) and spent
# budgets. A run that started and stopped short stays in doing/ with its stamp,
# and the next work run resumes it (once its run is over: sprintbias_run_live).
#
# Location-aware and crash-safe. The file is USUALLY in doing/, but a resumed
# session can finish the move to review/ itself before we route, and a routing
# step that assumes doing/ and calls move_file on a path that has moved aborts
# the whole run under `set -e` — that is what once took out six tasks. So we
# resolve where the file actually is first, trust a terminal folder the run
# already reached, and never invent a move onto a missing path. Every branch
# ends by returning 0; the call sites also guard with `|| true` as a backstop.
_route_result() {
  local name="$1" rc="$2" outcome="${3:-error}" cur="" id why
  local log="${4:-docs/tmp/log-work-${name%.md}-*.json}"
  id="$(task_id "$name")"
  cur="$(_task_where "$name")"

  # Completed this run (doing/, or review/ when the worker moved it itself):
  # the post-landing steps run on the file where it is, then it lands.
  if _run_completed "$name" "$outcome"; then
    _land_proof "$name"
    _post_land "$cur" "$name" "$log"
    _count_blocker "$name"
    _land_completed "$name" "$outcome"
    return 0
  fi

  # Landed in review/ by the worker itself (the proof rule says "move to
  # review/"), or by a resumed run: trust that terminal state — count it
  # complete and never re-move it.
  if [ "$cur" = "$REVIEW_DIR/$name" ]; then
    _land_completed "$name" "$outcome"
    return 0
  fi

  # Already parked in blocked/ (a prior pass stamped and filed it): leave it.
  if [ "$cur" = "$BLOCKED_DIR/$name" ]; then
    INCOMPLETE=$((INCOMPLETE + 1))
    _note_fail "$name" blocked "$BLOCKED_DIR" "already in blocked/ (see ## Outcome)"
    _journal routed task "$name" dest blocked outcome "$outcome" note already-parked
    echo "  ⚠ Already in $BLOCKED_DIR/$name — left in place."
    return 0
  fi

  # Gone from every lifecycle folder we track. Never fabricate a move onto a
  # missing path (that is what crashed the queue) — state it and move on.
  if [ -z "$cur" ]; then
    FAILED=$((FAILED + 1))
    _note_fail "$name" failed "$WORKING_DIR" \
      "task file not found in doing/, review/, or blocked/ after the run"
    _journal routed task "$name" dest missing outcome "$outcome" rc "$rc"
    echo "  ✗ $name not found in doing/, review/, or blocked/ after the run — cannot route."
    echo "    Log: $log"
    return 0
  fi

  # Normal case: the file is still in doing/ and the run did not complete it.
  case "$outcome" in
    finished)
      if _worker_blocked "$cur"; then
        # The worker found the task cannot start and wrote its
        # own ## Outcome (sprintbias_proof_rule). Keep that Reason.
        why="$(sprintbias_meta_value "$cur" Reason | head -1)"
        move_file "$cur" "$BLOCKED_DIR/$name"
        INCOMPLETE=$((INCOMPLETE + 1))
        _note_fail "$name" blocked "$BLOCKED_DIR" "${why:-cannot start (see ## Outcome)}"
        _journal routed task "$name" dest blocked outcome "$outcome" reason worker-blocked
        echo "  ⚠ Blocked — ${why:-cannot start (see ## Outcome)}"
        echo "    → Moved to $BLOCKED_DIR/$name (## Outcome kept, with its ## Test log)"
      else
        # Ran clean twice (the run, then one nudge) and still wrote no
        # ## Completed. Stamp only what we observed and keep it resumable.
        why="run ended without a '## Completed' section, after one resume"
        _stamp_outcome "$cur" incomplete "$why"
        INCOMPLETE=$((INCOMPLETE + 1))
        _note_fail "$name" incomplete "$WORKING_DIR" "$why"
        _journal routed task "$name" dest doing outcome "$outcome" reason incomplete
        echo "  ⚠ Incomplete — no '## Completed' section, even after one resume."
        echo "    Left in $WORKING_DIR/$name (## Outcome stamped: incomplete)."
        echo "    Resume: ./sprint.sh work $id"
      fi
      ;;
    budget)
      # The run spent its cap. A resume would spend the same cap again, so a
      # person decides first: a bigger cap, or a smaller task.
      if [ -n "${SPRINTBIAS_BUDGET_WORK:-}" ]; then
        why="hit the \$${SPRINTBIAS_BUDGET_WORK} cap: raise BUDGET_WORK or split the task"
      else
        why="hit its budget cap: raise BUDGET_WORK or split the task"
      fi
      _stamp_outcome "$cur" budget "$why"
      move_file "$cur" "$BLOCKED_DIR/$name"
      INCOMPLETE=$((INCOMPLETE + 1))
      _note_fail "$name" budget "$BLOCKED_DIR" "$why"
      _journal routed task "$name" dest blocked outcome "$outcome" reason budget
      echo "  ⚠ Budget spent — $why"
      echo "    → Moved to $BLOCKED_DIR/$name (## Outcome stamped: budget)"
      ;;
    *)
      # A crash (error), a CLI that never started (no_start) or a turn cap
      # (max_turns): a TOOL stop, not a task that needs a person. Leave it in
      # doing/, the resumable state, stamp 'failed' naming the log, and stop
      # the queue; the next work run resumes it.
      _stamp_outcome "$cur" failed \
        "task run ended $outcome (exit $rc) — see $log"
      FAILED=$((FAILED + 1))
      _note_fail "$name" failed "$WORKING_DIR" "run ended $outcome (exit $rc)"
      HARD_FAIL=1
      _journal crashed task "$name" outcome "$outcome" rc "$rc" log "$log"
      echo "  ✗ Stopped: run ended $outcome (exit $rc) — a tool failure, not a bad task."
      echo "    Left in $WORKING_DIR/$name (## Outcome stamped: failed)."
      echo "    Resume: ./sprint.sh work $id"
      echo "    Log: $log"
      ;;
  esac
  return 0
}

trap 'echo ""; [ -n "${TASK_NAME:-}" ] && echo "▸ Interrupted — current task left in $WORKING_DIR/$TASK_NAME (the next ./sprint.sh work resumes it)" || echo "▸ Interrupted"; exit 130' INT TERM

# Recursively kill a process and all of its descendants. `_run_task` runs in a
# wrapper subshell whose PID we track, but the actual CLI child (and whatever it
# spawns) is a grandchild — killing only the tracked PID would orphan the CLI,
# leaving a zombie burning tokens. Walk the tree leaves-first so parents don't
# reap-and-replace before we reach the children.
_kill_tree() {
  local pid="$1" child
  for child in $(pgrep -P "$pid" 2>/dev/null || true); do
    _kill_tree "$child"
  done
  kill "$pid" 2>/dev/null || true
}

# _is_runnable FILE -> 0 if every declared dependency has landed (review/ with a
# proof line), is in done/, or was never a real task; 1 if it still waits on one.
# The check is filesystem-based (sprintbias_unmet_deps → sprintbias_dep_landed),
# so it is always current: re-calling it after a task routes to review/ is how a
# dependent releases mid-run. A task in doing/ (actively running) still reads as
# incomplete, so a dependent correctly waits until its prerequisite finishes.
# Resume paths already under doing/ are runnable w.r.t. their own file location
# (their Depends on still applies).
_is_runnable() { [ -z "$(sprintbias_unmet_deps "$1")" ]; }

# _left_queue FILE -> 0 (and says so) when a queued task's file is gone: a
# person or agent moved it out of next/ mid-run (to backlog/, say). The run
# counts it as skipped rather than launching a worker on a missing file.
_left_queue() {
  [ -f "$1" ] && return 1
  local name="${1##*/}" now
  now="$(ls docs/tasks/*/"$name" 2>/dev/null | head -1)"
  echo "  ↷ #$(task_id "$name") left the queue${now:+ (now in ${now%/*}/)}; skipped"
  _journal skipped task "$name" reason left-queue
  return 0
}

# _paths_overlap A B -> 0 when two declared paths name the same file, one is
# a directory holding the other (migrations/ covers migrations/001.sql), or one
# is a partial path the other ends in or holds (work.sh names scripts/work.sh,
# help/chat.md names docs/sprintbias/help/chat.md). ./ and // collapse first.
_paths_overlap() {
  local a="$1" b="$2" s=/ d=/./
  # Variables, not escapes: bash 3.2 keeps a backslash in the replacement.
  while :; do case "$a" in *//*) a="${a//$s$s/$s}" ;; */./*) a="${a//$d/$s}" ;; ./*) a="${a#./}" ;; *) break ;; esac; done
  while :; do case "$b" in *//*) b="${b//$s$s/$s}" ;; */./*) b="${b//$d/$s}" ;; ./*) b="${b#./}" ;; *) break ;; esac; done
  a="${a%/}"; b="${b%/}"
  [ -n "$a" ] && [ -n "$b" ] || return 1
  [ "$a" = "$b" ] && return 0
  case "$b" in "$a"/*|*/"$a"|*/"$a"/*) return 0 ;; esac
  case "$a" in "$b"/*|*/"$b"|*/"$b"/*) return 0 ;; esac
  return 1
}

# _files_overlap LIST_A LIST_B -> 0 when any path in one newline list overlaps
# any in the other; prints the first shared path.
_files_overlap() {
  local a b
  [ -n "$1" ] && [ -n "$2" ] || return 1
  while IFS= read -r a; do
    [ -n "$a" ] || continue
    while IFS= read -r b; do
      [ -n "$b" ] || continue
      if _paths_overlap "$a" "$b"; then printf '%s' "$a"; return 0; fi
    done <<EOF
$2
EOF
  done <<EOF
$1
EOF
  return 1
}

# Ensure the task is in doing/ for execution. Resume paths already live there;
# next/ (or other) paths are moved in. Always prints the working path basename.
_ensure_in_doing() {
  local src="$1" name="${1##*/}"
  if [ "$src" != "$WORKING_DIR/$name" ]; then
    move_file "$src" "$WORKING_DIR/$name"
    _clear_stale_proof "$WORKING_DIR/$name"
  fi
  printf '%s' "$name"
}

# A task starting a new pass (from next/: a promote or polish send-back, or a
# hand move) may still carry the Proof line of its earlier pass. That line
# proves the old code, so it goes: the Proof line a task lands with is then
# always this pass's, written by the worker or by _land_proof. Lines in fences
# and before ## Completed are text and stay. Notes on stderr (stdout is the name).
_clear_stale_proof() {
  local file="$1" tmp
  sprintbias_has_proof "$file" || return 0
  tmp="$file.proof.$$"
  LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
    sb_fence($0, fence) { fence = !fence; print; next }
    fence { print; next }
    /^## Completed[[:space:]\r]*$/ { inc = 1 }
    inc && tolower($0) ~ /^(- )?\*\*proof(\*\*:|:\*\*)/ { next }
    { print }' "$file" > "$tmp" && cat "$tmp" > "$file"
  rm -f "$tmp"
  echo "  ▸ #$(task_id "${file##*/}"): dropped its earlier pass's **Proof**: line; this pass proves itself." >&2
}

# Print any never-launched tasks passed as arguments (their next/ paths),
# splitting genuine dependency holds from tasks left only because the launch cap
# was hit. Positional-arg based — no bash-4 namerefs (the scripts target bash 3.2).
# Hold lines name each prereq's stage and the action (chat / wait / resume).
_report_held() {
  local f unmet _held_dep=() _held_cap=() _held_advice=() _held_unproven=() id stage clause
  local _adv_seen=" "
  for f in "$@"; do
    # Resume entries under doing/ that never launched are still open work, not
    # "left in next/" — report them separately via unmet on dependents.
    case "$f" in
      "$WORKING_DIR"/*)
        if [ -n "$(sprintbias_unmet_deps "$f")" ]; then
          _held_dep+=("${f##*/}  (needs: $(_needs_clause "$f"))  [resume still held]")
        else
          _held_cap+=("${f##*/}  [resume in doing/ — not started]")
        fi
        continue
        ;;
    esac
    unmet="$(sprintbias_unmet_deps "$f")"
    if [ -n "$unmet" ]; then
      clause="$(_needs_clause "$f")"
      _held_dep+=("${f##*/}  (needs: ${clause})")
      for id in $unmet; do
        stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
        if sprintbias_is_person_task "$(sprintbias_task_path "$id" 2>/dev/null || echo /dev/null)"; then
          case "$_adv_seen" in *" p$id "*) continue ;; esac
          _adv_seen="$_adv_seen p$id "
          _held_advice+=("This task depends on $id, which only you can do and which holds for safety (**Safety hold**). Done it? ./sprint.sh promote --accept $id")
          continue
        fi
        case "$stage" in
          backlog)
            case "$_adv_seen" in *" b$id "*) continue ;; esac
            _adv_seen="$_adv_seen b$id "
            _held_advice+=("This task depends on $id, which is still in backlog/. Consider: ./sprint.sh chat $id")
            ;;
          blocked)
            case "$_adv_seen" in *" x$id "*) continue ;; esac
            _adv_seen="$_adv_seen x$id "
            _held_advice+=("This task depends on $id, which cannot start yet (in blocked/). Consider: ./sprint.sh chat $id")
            ;;
          review)
            _held_unproven+=("$id")
            ;;
        esac
      done
    else
      _held_cap+=("${f##*/}")
    fi
  done
  if [ ${#_held_dep[@]} -gt 0 ]; then
    echo "⏳ ${#_held_dep[@]} dependent task(s) on hold (unfinished prerequisites) — left in $NEXT_DIR/:"
    for f in "${_held_dep[@]}"; do echo "    ${f}"; done
    echo "  They run automatically once those dependencies land (review/ with proof) or reach done/."
    _unproven_note ${_held_unproven[@]+"${_held_unproven[@]}"}
    echo ""
  fi
  if [ ${#_held_advice[@]} -gt 0 ]; then
    echo "⚠ Prerequisite(s) outside the sprint (not auto-lifted):"
    for f in "${_held_advice[@]}"; do echo "    ${f}"; done
    echo "  Backlog tasks are assumed not fully vetted — chat them to define/promote."
    echo ""
  fi
  if [ ${#_held_cap[@]} -gt 0 ]; then
    echo "▸ ${#_held_cap[@]} runnable task(s) not started — launch cap reached. Run again to continue."
    echo ""
  fi
}

# ── Stalled doing/ recovery (mid-run) ──────────────────────────────
# At most once a minute (the pool's wake loop, and between sequential tasks)
# work looks at doing/ for a task in this run's scope that reads stalled
# (sprintbias_task_stalled, this run's own journal not counting: the runner's
# own job state says what it still holds). A stalled task is resumed in place
# once, added to the run's count; one already with ## Completed moves on to
# review/; one that stalls again is stamped failed ("stalled twice") and left
# for the person; one a **Crew** member claims is named, never resumed (KU-19b:
# a live Grok Build member reads unheld). Scope: plan N's members, the chain
# for work N, else every task. Each runner appends _STALL_NEW to its queue.
# _SPRINTBIAS_STALL_EVERY (seconds) exists for the tests.
_STALL_EVERY="${_SPRINTBIAS_STALL_EVERY:-60}"
case "$_STALL_EVERY" in ""|*[!0-9]*) _STALL_EVERY=60 ;; esac
_stall_next=$((SECONDS + _STALL_EVERY))
_STALL_SCOPE=""
if [ "$_SINGLE" -eq 1 ]; then
  for f in ${TASK_FILES[@]+"${TASK_FILES[@]}"}; do _STALL_SCOPE="$_STALL_SCOPE $(task_id "$f")"; done
  _STALL_SCOPE="$_STALL_SCOPE "
elif [ -n "$PLAN_ID" ]; then
  _STALL_SCOPE="$_PLAN_MEMBERS "
fi
# Every task this run resumed (at its start or mid-run) has had its one resume.
_STALL_RESUMED=" "
for f in ${_DOING_RESUME[@]+"${_DOING_RESUME[@]}"}; do _STALL_RESUMED="$_STALL_RESUMED${f##*/} "; done
_STALL_NOTED=" "
_STALL_NEW=()

# _stall_check " NAME … " -> resumes or reports each stalled doing/ task;
# NAMES (space-padded basenames) are the tasks this run is running or has
# queued, never touched here. Fills _STALL_NEW with the paths to resume.
_stall_check() {
  local busy="$1" f n id crew plan why
  _STALL_NEW=()
  [ "$SECONDS" -ge "$_stall_next" ] || return 0
  _stall_next=$((SECONDS + _STALL_EVERY))
  for f in "$WORKING_DIR"/*.md; do
    [ -f "$f" ] || continue
    n="${f##*/}"; id="$(task_id "$n")"
    sprintbias_is_task_name "$n" || continue
    case "$busy" in *" $n "*) continue ;; esac
    if [ -n "$_STALL_SCOPE" ]; then
      case "$_STALL_SCOPE" in *" $((10#$id)) "*|*" $id "*) ;; *) continue ;; esac
    fi
    case "$_LOOP_HOLD" in *" $n "*) continue ;; esac
    sprintbias_is_human_task "$f" && continue
    sprintbias_task_stalled "$f" "" "$$" || continue
    crew="$(sprintbias_meta_value "$f" Crew | tr -d '[:space:]')"
    if [ -n "$crew" ] && [ "$crew" != "none" ]; then
      case "$_STALL_NOTED" in *" $n "*) continue ;; esac
      _STALL_NOTED="$_STALL_NOTED$n "
      plan="$(sprintbias_meta_value "$f" Plan | tr -d '[:space:]')"
      case "$plan" in ""|none|*[!0-9]*) plan="${PLAN_ID:-}" ;; esac
      if [ -n "$plan" ]; then
        echo "  ▸ #$id stalled (crew: $crew) — left to the crew; ./sprint.sh plan why $plan"
      else
        echo "  ▸ #$id stalled (crew: $crew) — left to the crew; ./sprint.sh status $id"
      fi
      continue
    fi
    if grep -q '^## Completed' "$f"; then
      _strip_outcome "$f"
      move_file "$f" "$REVIEW_DIR/$n"
      _PREREQ_ROUTED=$((_PREREQ_ROUTED + 1))
      _note_review "$n"
      _journal routed task "$n" dest review reason stalled-complete
      echo "  ✓ #$id stalled with ## Completed → $REVIEW_DIR/"
      continue
    fi
    case "$_STALL_RESUMED" in
      *" $n "*)
        why="stalled twice (no live run, untouched ${_sb_stall_age}m after its resume)"
        _stamp_outcome "$f" failed "$why"
        # Its resume was already routed and counted: the recap keeps one
        # entry per task, now this one.
        local rec keep=()
        for rec in ${TO_FAIL[@]+"${TO_FAIL[@]}"}; do
          [ "${rec%%"$FAIL_DELIM"*}" = "$n" ] || keep+=("$rec")
        done
        TO_FAIL=(${keep[@]+"${keep[@]}"})
        _note_fail "$n" failed "$WORKING_DIR" "stalled twice"
        _journal routed task "$n" dest doing reason stalled-twice
        echo "  ✗ #$id stalled twice — left in $WORKING_DIR/ (## Outcome stamped: failed)"
        continue ;;
    esac
    _STALL_RESUMED="$_STALL_RESUMED$n "
    _journal stall_resumed task "$n" age "$_sb_stall_age"
    echo "  ↻ #$id stalled (no live run, untouched ${_sb_stall_age}m) — resuming"
    _STALL_NEW+=("$f")
  done
  COUNT=$((COUNT + ${#_STALL_NEW[@]}))
}

# ── Parallel runner ────────────────────────────────────────────────
# Dependency-aware job pool. Unlike a fixed index sweep, this only launches a
# task whose prerequisites are already complete, moves it to doing/ AT launch
# time (a task still waiting stays in next/, where dependents correctly read it
# as incomplete), and routes each finished task IMMEDIATELY — so a dependent
# becomes launchable the moment its prerequisite lands in review/, all within
# this one run. Ready tasks launch in _rank_tasks order (longest chain first).
#
# A completed task's post-landing steps (_post_land: breaker, audit, judge) run
# as a background job, so the pool keeps routing and launching while a breaker
# works. The parent still owns every move and counter: it lands the task in
# review/ (_count_blocker, _land_completed) only once that job exits, so a
# dependent never starts on code the breaker is still changing. Under
# BREAK=plan a plan member has no breaker step: it lands once proven, and its
# read-only audit (_audit_launch) then runs in its slot beside its dependents.
# - Decided: a post-landing job holds its --jobs slot until it exits. It is an
#   AI run, and --jobs caps concurrent AI runs.
# - Decided: every job ends by writing one line to a wake pipe, and the pool
#   waits on that pipe (3 s at most, for progress lines) instead of sleeping a
#   fixed 3 s. Bash 3.2 has no `wait -n`; measured on a stub run, the fixed
#   sleep cost up to 3 s per finish and per post-landing step (6 one-second
#   tasks at --jobs 2: 19.3 s before, see test-work-parallel.sh).
# - Decided: a task that waits on a shared file says so once per file, not once
#   per blocker, so the lines grow with the waiting tasks, not their square.
#
# Two tasks whose **Touching:** files overlap (_declared_files) never run at
# once: the later one waits in next/ until the other lands. With nothing running there is nothing to overlap, so the first
# runnable task in launch order always launches and the pool cannot stall on overlap alone.
if [ "$PARALLEL" -eq 1 ]; then

  NTASK=${#TASK_FILES[@]}
  STATE=(); PIDS=()                       # STATE[i]: 0 pending, 1 running, 3 post-landing, 2 done
  LOGS=(); STARTS=(); OUTCOMES=()         # each task's live log, launch time, run outcome
  POST_OUT=(); WAIT_NOTE=()               # post-landing output file; last shared path noted
  SLOTS=()                                # each job's SPRINTBIAS_SLOT (_free_slot)
  for ((i=0; i<NTASK; i++)); do
    STATE+=(0); PIDS+=(0); LOGS+=(""); STARTS+=(0); OUTCOMES+=(""); POST_OUT+=(""); WAIT_NOTE+=(""); SLOTS+=(0)
  done

  # _free_slot -> the lowest SPRINTBIAS_SLOT from 1 that no live job holds. A
  # job holds its slot from launch through its post-landing job and its
  # read-only audit, so the worker, its proof run and its audit see one
  # number. Every holder also counts in RUNNING, capped at MAX_JOBS, so a
  # --jobs N run uses only 1 to N.
  # - Decided: slots count per run, in memory, because a pool shared across
  #   runs and crew members' slots are #597's.
  _free_slot() {
    local s k used
    for ((s=1; ; s++)); do
      used=0
      for ((k=0; k<NTASK; k++)); do
        case "${STATE[$k]}" in 1|3) [ "${SLOTS[$k]}" -eq "$s" ] && { used=1; break; } ;; esac
      done
      for ((k=0; k<${#AUDIT_PIDS[@]}; k++)); do
        [ "${AUDIT_PIDS[$k]}" -ne 0 ] && [ "${AUDIT_SLOTS[$k]}" = "$s" ] && { used=1; break; }
      done
      [ "$used" -eq 0 ] && { echo "$s"; return 0; }
    done
  }
  # Every SPRINTBIAS_PROGRESS_SECS (default 30; 0 = off) print one line per
  # running task: its elapsed time and latest step, read from its live log.
  _PROGRESS_SECS="${SPRINTBIAS_PROGRESS_SECS:-30}"
  _next_progress=$((SECONDS + _PROGRESS_SECS))

  # Wake pipe: each job writes one line on fd 9 when it exits (an EXIT trap in
  # a ( ) subshell; bash 3.2 skips it in a { } group), so the poll
  # below returns the moment a job ends. Opened read-write so neither side
  # blocks; with no pipe (mkfifo failed) the poll falls back to a 1 s sleep.
  _WAKE="$LOG_DIR/.work-wake-$$"
  rm -f "$_WAKE"
  if mkdir -p "$LOG_DIR" 2>/dev/null && mkfifo "$_WAKE" 2>/dev/null && exec 9<>"$_WAKE"; then
    _wake_on=1
  else
    _wake_on=0; rm -f "$_WAKE"; exec 9>/dev/null
  fi
  # _wait_wake SECS -> return once a job has exited after writing to the wake
  # pipe, or after SECS. The EXIT trap writes just before the job is gone, so
  # it waits in short steps (2 s at most) for one tracked job to end.
  _wait_wake() {
    local n k
    if [ "$_wake_on" -eq 1 ]; then
      read -r -t "$1" -u 9 _ 2>/dev/null || return 0
      for ((n=0; n<40; n++)); do
        for ((k=0; k<NTASK; k++)); do
          case "${STATE[$k]}" in 1|3) kill -0 "${PIDS[$k]}" 2>/dev/null || return 0 ;; esac
        done
        for ((k=0; k<${#AUDIT_PIDS[@]}; k++)); do
          [ "${AUDIT_PIDS[$k]}" -ne 0 ] && ! kill -0 "${AUDIT_PIDS[$k]}" 2>/dev/null && return 0
        done
        sleep 0.05
      done
    else
      sleep 1
    fi
  }

  # Interrupt handling. Kill the whole process tree of every running task and
  # post-landing job (the CLI child is a grandchild of the tracked wrapper PID
  # and would otherwise orphan). Running tasks stay in doing/, where the next
  # work run resumes them; pending tasks were never moved, so they remain in
  # next/.
  # shellcheck disable=SC2154
  trap '
    echo ""; echo "▸ Interrupted — killing background tasks..."
    for ((i=0; i<NTASK; i++)); do
      case "${STATE[$i]}" in 1|3) [ "${PIDS[$i]}" -ne 0 ] && _kill_tree "${PIDS[$i]}" ;; esac
    done
    for ((i=0; i<${#AUDIT_PIDS[@]}; i++)); do
      [ "${AUDIT_PIDS[$i]}" -ne 0 ] && _kill_tree "${AUDIT_PIDS[$i]}"
    done
    wait 2>/dev/null
    for ((i=0; i<NTASK; i++)); do [ -n "${POST_OUT[$i]}" ] && rm -f "${POST_OUT[$i]}"; done
    for ((i=0; i<${#AUDIT_OUTS[@]}; i++)); do rm -f "${AUDIT_OUTS[$i]}"; done
    rm -f "$_WAKE"
    echo "▸ In-progress tasks left in $WORKING_DIR/ (the next ./sprint.sh work resumes them); pending tasks remain in $NEXT_DIR/"
    exit 130' INT TERM

  LAUNCHED=0; RUNNING=0

  # _waits_on_post_land FILE -> 0 when one of FILE's dependencies is still
  # running or in its post-landing job in this pool. A worker that moved its own
  # file to review/ with proof reads as landed on disk while it keeps running;
  # this keeps its dependents waiting for its run and its breaker to end.
  _waits_on_post_land() {
    local kind id k busy=" "
    for ((k=0; k<NTASK; k++)); do
      case "${STATE[$k]}" in 1|3) busy="$busy$(task_id "${TASK_FILES[$k]}") " ;; esac
    done
    [ "$busy" != " " ] || return 1
    while read -r kind id; do
      [ "$kind" = "id" ] || continue
      case "$busy" in *" $id "*) return 0 ;; esac
    done <<WEOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$1" "Depends on")")
WEOF
    return 1
  }

  # _overlaps_running IDX -> 0 when task IDX's declared files overlap a running
  # or post-landing task's; prints "<id> <shared path>". Read fresh each call:
  # a worker adds its **Touching:** line once it starts.
  _overlaps_running() {
    local mine k cur hit
    mine="$(_declared_files "${TASK_FILES[$1]}")"
    [ -n "$mine" ] || return 1
    for ((k=0; k<NTASK; k++)); do
      case "${STATE[$k]}" in 1|3) ;; *) continue ;; esac
      cur="$(_task_where "${TASK_FILES[$k]##*/}")"
      [ -n "$cur" ] || continue
      if hit="$(_files_overlap "$mine" "$(_declared_files "$cur")")"; then
        printf '%s %s' "$(task_id "$cur")" "$hit"
        return 0
      fi
    done
    return 1
  }

  # Launch pending+runnable tasks in launch order (_rank_tasks) while a slot
  # and the cap remain.
  # A runnable task that shares files with a running one is passed over (one
  # line, printed once per blocker) and picked up on a later poll.
  _try_launch() {
    local idx j name hit
    while [ "$RUNNING" -lt "$MAX_JOBS" ] && [ "$LAUNCHED" -lt "$COUNT" ]; do
      idx=-1
      for ((j=0; j<NTASK; j++)); do
        [ "${STATE[$j]}" -eq 0 ] || continue
        if _left_queue "${TASK_FILES[$j]}"; then
          STATE[$j]=2; LAUNCHED=$((LAUNCHED + 1)); continue
        fi
        _is_runnable "${TASK_FILES[$j]}" || continue
        _waits_on_post_land "${TASK_FILES[$j]}" && continue
        if hit="$(_overlaps_running "$j")"; then
          if [ "${WAIT_NOTE[$j]}" != "${hit#* }" ]; then
            WAIT_NOTE[$j]="${hit#* }"
            echo "  ⏸ #$(task_id "${TASK_FILES[$j]}") waits: shares ${hit#* } with running #${hit%% *}"
          fi
          continue
        fi
        idx=$j; break
      done
      [ "$idx" -lt 0 ] && break          # nothing runnable right now
      name="$(_ensure_in_doing "${TASK_FILES[$idx]}")"
      TASK_FILES[$idx]="$WORKING_DIR/$name"
      LOGS[$idx]="$(sprintbias_log_path work "$name")"
      STARTS[$idx]=$SECONDS
      SLOTS[$idx]="$(_free_slot)"
      ( trap 'echo >&9' EXIT; export SPRINTBIAS_SLOT="${SLOTS[$idx]}"; _work_task "$name" 0 "${LOGS[$idx]}" 9>&- ) &
      PIDS[$idx]=$!
      STATE[$idx]=1
      RUNNING=$((RUNNING + 1)); LAUNCHED=$((LAUNCHED + 1))
      echo "  ▸ Launched $LAUNCHED/$COUNT: $name"
      _journal task_started task "$name" mode parallel
    done
  }

  echo "▸ Running up to $COUNT task(s), --jobs $MAX_JOBS (dependency-aware)..."
  echo ""
  _try_launch
  if [ "$RUNNING" -eq 0 ]; then
    echo "  (no tasks are currently runnable — all remaining wait on unfinished dependencies)"
  fi
  echo ""

  # Poll for completions; route each immediately, then try to launch more so
  # dependents released from hold start without waiting for the whole batch.
  while [ "$RUNNING" -gt 0 ]; do
    _progressed=0
    for ((i=0; i<NTASK; i++)); do
      if [ "${STATE[$i]}" -eq 1 ] && ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
        _rc=0
        wait "${PIDS[$i]}" 2>/dev/null && _rc=0 || _rc=$?
        _name="${TASK_FILES[$i]##*/}"
        OUTCOMES[$i]="$(_run_outcome "$_rc" "${LOGS[$i]}")"
        _elapsed=$((SECONDS - TOTAL_START))
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "▸ Finished $_name (${_elapsed}s)"
        _progressed=1
        # A split task's follow-on joins the pool as a pending entry; it
        # depends on this task, so it launches once this one lands.
        if _run_completed "$_name" "${OUTCOMES[$i]}"; then
          _take_follow_ons "$_name"
          for _sf in ${_JOIN[@]+"${_JOIN[@]}"}; do
            TASK_FILES+=("$_sf"); STATE+=(0); PIDS+=(0); LOGS+=(""); STARTS+=(0); SLOTS+=(0)
            OUTCOMES+=(""); POST_OUT+=(""); WAIT_NOTE+=("")
            NTASK=$((NTASK + 1))
          done
        fi
        if _run_completed "$_name" "${OUTCOMES[$i]}" && _landing_job "$_name"; then
          # Completed: hand the proof and the AI steps to a background job (it
          # keeps the slot, so a slow suite never stalls the other launches);
          # the parent lands it when that job exits, below.
          POST_OUT[$i]="$LOG_DIR/.post-land-${_name%.md}-$$.out"
          ( trap 'echo >&9' EXIT; export SPRINTBIAS_SLOT="${SLOTS[$i]}"
            { _land_proof "$_name"
              _post_land_on "$_name" && _post_land "$(_task_where "$_name")" "$_name" "${LOGS[$i]}"; } 9>&- ) > "${POST_OUT[$i]}" 2>&1 &
          PIDS[$i]=$!
          STATE[$i]=3
          _journal post_land_started task "$_name"
          echo "  ▸ Post-landing steps running in the background (proof / breaker / audits)"
          echo ""
          continue
        fi
        STATE[$i]=2
        RUNNING=$((RUNNING - 1))
        # `|| true`: _route_result is internally crash-safe, but the guard keeps
        # any unforeseen non-zero from it out of the poll loop's `set -e`.
        _route_result "$_name" "$_rc" "${OUTCOMES[$i]}" "${LOGS[$i]}" || true
        _AUDIT_SLOT="${SLOTS[$i]}"
        _audit_launch "$_name" && RUNNING=$((RUNNING + 1))
        _AUDIT_SLOT=""
        echo ""
      elif [ "${STATE[$i]}" -eq 3 ] && ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
        wait "${PIDS[$i]}" 2>/dev/null || true
        _name="${TASK_FILES[$i]##*/}"
        STATE[$i]=2
        RUNNING=$((RUNNING - 1))
        _elapsed=$((SECONDS - TOTAL_START))
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "▸ Post-landing done: $_name (${_elapsed}s)"
        [ -f "${POST_OUT[$i]}" ] && cat "${POST_OUT[$i]}"
        rm -f "${POST_OUT[$i]}"; POST_OUT[$i]=""
        _count_blocker "$_name" || true
        _land_completed "$_name" "${OUTCOMES[$i]}" || true
        _AUDIT_SLOT="${SLOTS[$i]}"
        _audit_launch "$_name" && RUNNING=$((RUNNING + 1))
        _AUDIT_SLOT=""
        echo ""
        _progressed=1
      fi
    done
    _audit_reap && _progressed=1
    # A stalled doing/ task joins the pool as a pending entry (once a minute).
    _busy=" "
    for ((i=0; i<NTASK; i++)); do
      [ "${STATE[$i]}" -eq 2 ] || _busy="$_busy${TASK_FILES[$i]##*/} "
    done
    _stall_check "$_busy"
    for _sf in ${_STALL_NEW[@]+"${_STALL_NEW[@]}"}; do
      TASK_FILES+=("$_sf"); STATE+=(0); PIDS+=(0); LOGS+=(""); STARTS+=(0); SLOTS+=(0)
      OUTCOMES+=(""); POST_OUT+=(""); WAIT_NOTE+=("")
      NTASK=$((NTASK + 1)); _progressed=1
    done
    [ "$_progressed" -eq 1 ] && _try_launch
    if [ "$RUNNING" -gt 0 ] && [ "$_PROGRESS_SECS" -gt 0 ] && [ "$SECONDS" -ge "$_next_progress" ]; then
      for ((i=0; i<NTASK; i++)); do
        case "${STATE[$i]}" in 1|3) ;; *) continue ;; esac
        _el=$((SECONDS - STARTS[i]))
        if [ "${STATE[$i]}" -eq 3 ]; then
          _step="post-landing (proof / breaker / audits)"
        else
          _step="$(sprintbias_stream_last_step "${LOGS[$i]}")"
        fi
        printf '  · #%s  %dm%02ds  %s\n' "$(task_id "${TASK_FILES[$i]}")" \
          $((_el / 60)) $((_el % 60)) "${_step:-starting...}"
      done
      for ((k=0; k<${#AUDIT_PIDS[@]}; k++)); do
        [ "${AUDIT_PIDS[$k]}" -ne 0 ] || continue
        printf '  · #%s  audit (read-only) running\n' "$(task_id "${AUDIT_NAMES[$k]}")"
      done
      _next_progress=$((SECONDS + _PROGRESS_SECS))
    fi
    [ "$RUNNING" -gt 0 ] && _wait_wake 3
  done
  exec 9>&-; rm -f "$_WAKE"

  # Report anything never launched (dependency-held, or cap reached).
  _undone=()
  for ((i=0; i<NTASK; i++)); do
    [ "${STATE[$i]}" -eq 2 ] || _undone+=("${TASK_FILES[$i]}")
  done
  [ ${#_undone[@]} -gt 0 ] && _report_held "${_undone[@]}"

# ── Sequential runner (default) ───────────────────────────────────
# Dependency-aware, one task at a time. Each pass picks the first task in launch
# order (_rank_tasks) that is not yet done and whose prerequisites are complete, so a chain queued in the
# same run drains here too: A runs and lands in review/, then B becomes runnable
# on the very next pick. Undefined/blocked-dependency tasks are simply never
# picked and reported at the end. --fast (above) is what overlaps independents.
else

DONE_FLAG=()
for ((i=0; i<${#TASK_FILES[@]}; i++)); do DONE_FLAG+=(0); done
LAUNCHED=0

while :; do
  _audit_reap || true
  # Between tasks: a stalled doing/ task joins the queue (once a minute).
  _busy=" "
  for ((i=0; i<${#TASK_FILES[@]}; i++)); do
    [ "${DONE_FLAG[$i]}" -eq 1 ] || _busy="$_busy${TASK_FILES[$i]##*/} "
  done
  _stall_check "$_busy"
  for _sf in ${_STALL_NEW[@]+"${_STALL_NEW[@]}"}; do
    TASK_FILES+=("$_sf"); DONE_FLAG+=(0)
  done
  [ "$LAUNCHED" -lt "$COUNT" ] || break
  # Pick the first pending, runnable task in launch order.
  _pick=-1
  for ((i=0; i<${#TASK_FILES[@]}; i++)); do
    [ "${DONE_FLAG[$i]}" -eq 0 ] || continue
    if _left_queue "${TASK_FILES[$i]}"; then
      DONE_FLAG[$i]=1; LAUNCHED=$((LAUNCHED + 1)); continue
    fi
    if _is_runnable "${TASK_FILES[$i]}"; then _pick=$i; break; fi
  done
  [ "$_pick" -lt 0 ] && break             # nothing runnable remains

  i=$_pick
  TASK_FILE="${TASK_FILES[$i]}"
  TASK_NAME="$(_ensure_in_doing "$TASK_FILE")"
  TASK_FILES[$i]="$WORKING_DIR/$TASK_NAME"
  DONE_FLAG[$i]=1
  LAUNCHED=$((LAUNCHED + 1))
  N=$LAUNCHED
  TASK_START=$SECONDS
  _journal task_started task "$TASK_NAME" mode sequential

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ Task $N/$COUNT: $TASK_NAME"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  TASK_CONTENT=$(<"$WORKING_DIR/$TASK_NAME")

  # ── Pre-work drift check (opt-in via --drift) ──────────────────────
  if [ "${SPRINTBIAS_SKIP_DRIFT_CHECK:-}" != "1" ]; then
    echo "  ▸ Drift check..."

    _drift_model="$(sprintbias_tier_model DRIFT)"
    _drift_model_args=()
    [ -n "$_drift_model" ] && _drift_model_args=(--model "$_drift_model")

    DRIFT_PROMPT="You are checking whether a task is still relevant before it gets worked.

$(sprintbias_orient)

Read the task file at: $WORKING_DIR/$TASK_NAME

Then check the current codebase to determine:
- Has this work ALREADY been completed? (the features/fixes described exist)
- Does the task reference files, patterns, or APIs that no longer exist?

If the task is OUTDATED, try to fix it:
- Identify what changed (renamed files, moved APIs, refactored code)
- Update the task file with corrected references and adjusted action items
- After editing the file, list the fixes you made as bullet points

Output EXACTLY ONE of these verdicts on the LAST line of your response:

COMPLETE - The work is already present in the codebase (nothing left to implement; not the done/ folder)
FIXED - The task was outdated but you updated the file with corrections
OUTDATED - The task is outdated and you cannot resolve the drift
PROCEED - The task is still relevant and ready to work

Rules:
- Be conservative: if in doubt, say PROCEED
- COMPLETE means the specific work is clearly already present in the codebase (not docs/tasks/done/)
- FIXED means you edited the task file to account for codebase drift
- OUTDATED means the drift leaves no reasonable reading you can fix, so the task cannot start
- Before your verdict, list any fixes you made as bullet points (for FIXED)"

    DRIFT_VERDICT=$(run_with_timeout "$DRIFT_TIMEOUT" sprintbias_run -p "$DRIFT_PROMPT" \
      "${_drift_model_args[@]}" \
      --tools "Read,Edit,Write,Grep,Glob,Bash" \
      --skip-permissions \
      --max-turns 20 2>/dev/null) || true

    _drift_action=$(echo "$DRIFT_VERDICT" | grep -oE '\b(COMPLETE|DONE|FIXED|OUTDATED|PROCEED)\b' | tail -1 || true)
    [ "$_drift_action" = "DONE" ] && _drift_action="COMPLETE"
    [ -z "$_drift_action" ] && _drift_action="PROCEED"

    case "$_drift_action" in
      COMPLETE)
        _drift_reason=$(echo "$DRIFT_VERDICT" | grep -iE 'complete|done' | head -1)
        echo "  ✓ Drift check: COMPLETE (work already in codebase) — $_drift_reason"
        echo "    → Moving to review/"
        # Same invariant as the success route in _route_result: a task that
        # lands in review/ must not carry a stale failure ## Outcome.
        _strip_outcome "$WORKING_DIR/$TASK_NAME"
        move_file "$WORKING_DIR/$TASK_NAME" "$REVIEW_DIR/$TASK_NAME"
        COMPLETED=$((COMPLETED + 1))
        _note_review "$TASK_NAME"
        _journal routed task "$TASK_NAME" dest review reason drift-complete
        echo "    Requires human review → $(_close_cmd "$REVIEW_DIR/$TASK_NAME")"
        echo ""
        continue
        ;;
      FIXED)
        echo "  ⚠ Drift check: task was outdated — fixes applied."
        echo ""
        _updated_content=$(<"$WORKING_DIR/$TASK_NAME")
        _diff_output=$(diff --unified=2 <(echo "$TASK_CONTENT") <(echo "$_updated_content") || true)
        if [ -n "$_diff_output" ]; then
          echo "  Changes made to task file:"
          echo "$_diff_output" | head -40 | sed 's/^/    /'
          echo ""
        fi
        _drift_explanation=$(echo "$DRIFT_VERDICT" | sed '/^[[:space:]]*FIXED[[:space:]]*$/d' | tail -20)
        if [ -n "$_drift_explanation" ]; then
          echo "  AI reasoning:"
          echo "$_drift_explanation" | sed 's/^/    /'
          echo ""
        fi
        echo "  Updated task: $WORKING_DIR/$TASK_NAME"
        echo ""
        echo "  1) Looks good, work the task"
        echo "  2) Move to blocked for manual review"
        echo ""
        printf "  Choice [1/2] (auto-proceeds in 15s): "
        if read -r -t 15 _drift_choice </dev/tty 2>/dev/null; then :; else _drift_choice="1"; echo "1"; fi
        case "$_drift_choice" in
          2)
            echo "    → Moving to $BLOCKED_DIR/$TASK_NAME"
            _stamp_outcome "$WORKING_DIR/$TASK_NAME" blocked \
              "drift check flagged codebase drift; sent to manual review"
            move_file "$WORKING_DIR/$TASK_NAME" "$BLOCKED_DIR/$TASK_NAME"
            _note_fail "$TASK_NAME" blocked "$BLOCKED_DIR" \
              "drift check flagged codebase drift; sent to manual review"
            _journal routed task "$TASK_NAME" dest blocked reason drift-manual-review
            echo ""
            continue
            ;;
          *)
            echo "    → Proceeding with updated task"
            ;;
        esac
        ;;
      OUTDATED)
        _drift_reason=$(echo "$DRIFT_VERDICT" | grep -i 'outdated' | head -1)
        echo "  ✗ Drift check: outdated — $_drift_reason"
        echo "    → Moving to $BLOCKED_DIR/$TASK_NAME (drift: outdated)"
        echo "    ./sprint.sh chat $(task_id "$TASK_NAME")"
        _stamp_outcome "$WORKING_DIR/$TASK_NAME" blocked \
          "drift check: outdated — ${_drift_reason:-references stale codebase}"
        move_file "$WORKING_DIR/$TASK_NAME" "$BLOCKED_DIR/$TASK_NAME"
        _note_fail "$TASK_NAME" blocked "$BLOCKED_DIR" \
          "drift check: outdated — ${_drift_reason:-references stale codebase}"
        _journal routed task "$TASK_NAME" dest blocked reason drift-outdated
        echo ""
        continue
        ;;
      *)
        echo "  ✓ Drift check: proceed"
        ;;
    esac
  fi

  # Both calls are guarded from `set -e`: `|| _rc=$?` lets a CLI crash reach
  # _route_result (so the task is routed and reported instead of the queue dying
  # on the exit code), and `|| true` does the same for the routing step — a
  # resumed session may have moved the file out from under it, and an unguarded
  # non-zero there is exactly what once killed the rest of the queue.
  _rc=0
  _log="$(sprintbias_log_path work "$TASK_NAME")"
  _work_task "$TASK_NAME" 1 "$_log" || _rc=$?
  _outcome="$(_run_outcome "$_rc" "$_log")"
  # A split task's follow-on joins the queue; the next pick runs it once this
  # task lands (it depends on it).
  if _run_completed "$TASK_NAME" "$_outcome"; then
    _take_follow_ons "$TASK_NAME"
    for _sf in ${_JOIN[@]+"${_JOIN[@]}"}; do
      TASK_FILES+=("$_sf"); DONE_FLAG+=(0)
    done
  fi
  _route_result "$TASK_NAME" "$_rc" "$_outcome" "$_log" || true
  _audit_launch "$TASK_NAME" || true

  TASK_ELAPSED=$((SECONDS - TASK_START))
  echo "⏱ Elapsed: $((TASK_ELAPSED / 60))m $((TASK_ELAPSED % 60))s"
  echo ""

  # Stop the queue when a run stopped on a tool failure (stamped failed).
  [ "$HARD_FAIL" -eq 1 ] && break
done

# Report anything never picked (dependency-held, or cap reached).
_undone=()
for ((i=0; i<${#TASK_FILES[@]}; i++)); do
  [ "${DONE_FLAG[$i]}" -eq 1 ] || _undone+=("${TASK_FILES[$i]}")
done
[ ${#_undone[@]} -gt 0 ] && _report_held "${_undone[@]}"

fi # end parallel/sequential branch
_audit_reap wait || true

TOTAL_ELAPSED=$((SECONDS - TOTAL_START))
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
_report_human_review
_report_unproven
_report_failures
_report_person
sprintbias_file_doc_followups
if [ "$BLOCKERS" -gt 0 ]; then
  echo "  ⚠ $BLOCKERS excellence blocker(s) recorded — inspect the '## Excellence' section in review/ before merging"
fi
# One plain result line, then the one next command. "skipped" = tasks left in
# next/ this pass (held on deps, or beyond the launch cap) = defined tasks minus
# those that executed. Uses the full defined set, not COUNT, so held dependents
# are counted even when the cap was not the limiter.
_done_extra=""
[ "${_PREREQ_ROUTED:-0}" -gt 0 ] && _done_extra=" (${_PREREQ_ROUTED} finished task(s) routed from doing/)"
echo "▸ Done: $COMPLETED completed, $FAILED failed, $INCOMPLETE incomplete, $(( ${#TASK_FILES[@]} - COMPLETED - FAILED - INCOMPLETE )) skipped — total $((TOTAL_ELAPSED / 60))m $((TOTAL_ELAPSED % 60))s${_done_extra}"
unset _done_extra
_next_cmd() {
  local rec name id n=0 first=""
  if [ ${#TO_FAIL[@]} -gt 0 ]; then
    IFS="$FAIL_DELIM" read -r name rec _ _ <<< "${TO_FAIL[0]}"
    id=$(printf '%s' "$name" | grep -oE '^[0-9]+' || true)
    case "$rec" in
      failed|incomplete) printf './sprint.sh work %s   # resume what did not finish' "${id:-$name}" ;;
      *) printf './sprint.sh chat %s   # rework what did not finish' "${id:-$name}" ;;
    esac
    return 0
  fi
  for name in ${TO_REVIEW[@]+"${TO_REVIEW[@]}"}; do
    [ -f "$REVIEW_DIR/$name" ] || continue
    n=$((n + 1)); [ -n "$first" ] || first="$name"
  done
  if [ "$n" -eq 1 ]; then
    printf '%s   # sign off what landed, after the checklist above' "$(_close_cmd "$REVIEW_DIR/$first")"
  elif [ "$n" -gt 1 ]; then
    if [ -n "$PLAN_ID" ]; then
      printf './sprint.sh plan check %s   # then sign off the plan' "$PLAN_ID"
    else
      printf './sprint.sh promote   # sign off what landed, after the checklist above'
    fi
  elif [ ${#PERSON_FILES[@]} -gt 0 ]; then
    printf './sprint.sh promote --accept %s   # close what only you can do' "$(task_id "${PERSON_FILES[0]}")"
  else
    printf './sprint.sh status   # see what is left'
  fi
}
echo "Next: $(_next_cmd)"
exit
}