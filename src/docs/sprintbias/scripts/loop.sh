#!/usr/bin/env bash
# loop.sh — Continuous task runner. See: ./sprint.sh help loop

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Defaults ────────────────────────────────────────────────────────
MAX_HOURS=0
MAX_ATTEMPTS=0
# No pause between passes by default: a sleep only slows the drain. --cooldown N
# adds one back for anyone pacing API usage by hand.
COOLDOWN=0
REFILL=0
RETRY=0
PASSTHROUGH=()
# Active plan goal (set by plan start during --refill); cheap run context only.
ACTIVE_PLAN_GOAL=""
ACTIVE_PLAN_ID=""

# ── Argument parsing ────────────────────────────────────────────────
# --hours/--max/--cooldown take a numeric value. Validate it here: unlike
# work.sh's boolean --max, loop's --max expects a count, so a bare
# `loop --max --audit` would otherwise capture "--audit" as the limit, and
# every later `[ "$MAX_ATTEMPTS" -gt 0 ]` test would error to stderr and never
# trip — a silent runaway. Reject a missing or non-integer value up front.
_require_int() {  # _require_int FLAG VALUE
  if [ -z "$2" ] || ! [[ "$2" =~ ^[0-9]+$ ]]; then
    echo "✗ $1 needs a whole number, got '${2:-}'" >&2
    echo "  e.g. ./sprint.sh loop $1 10" >&2
    exit 1
  fi
}
while [ $# -gt 0 ]; do
  case "$1" in
    --model)
      # Pin the model for this whole loop via the resolver's per-run lever
      # (SPRINTBIAS_MODEL_DEFAULT). Parsed here — not left in PASSTHROUGH — so it
      # reaches every AI leg uniformly: the refill gate (plan-start), the retry
      # gate (sprintbias_promote_to_sprint, in-process), and the work drain all
      # inherit it. Forwarding to work alone would pin the drain but silently run
      # the gates at the default. See ./sprint.sh model.
      [ $# -ge 2 ] && [ -n "$2" ] || { echo "✗ --model needs a model id" >&2; exit 1; }
      export SPRINTBIAS_MODEL_DEFAULT="$2"; shift 2 ;;
    --hours)     _require_int --hours "${2:-}";    MAX_HOURS="$2"; shift 2 ;;
    --max)       _require_int --max "${2:-}";       MAX_ATTEMPTS="$2"; shift 2 ;;
    --cooldown)  _require_int --cooldown "${2:-}";  COOLDOWN="$2"; shift 2 ;;
    --refill)    REFILL=1
                 # Optional numeric arg was the old auto-planner size; ignore if
                 # present so existing `loop --refill 3` invocations still work.
                 if [ $# -gt 1 ] && [[ "$2" =~ ^[0-9]+$ ]]; then
                   shift
                 fi
                 shift ;;
    --retry)     RETRY=1; shift ;;
    *)           PASSTHROUGH+=("$1"); shift ;;
  esac
done

# ── Directories ─────────────────────────────────────────────────────
NEXT_DIR="docs/tasks/next"
DOING_DIR="docs/tasks/doing"
BLOCKED_DIR="docs/tasks/blocked"
REVIEW_DIR="docs/tasks/review"
BACKLOG_DIR="docs/tasks/backlog"
DONE_DIR="docs/tasks/done"

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

# ── State ───────────────────────────────────────────────────────────
COMPLETED=0
FAILED=0
CRASHED=0
RETRIED=0
REFILLS=0
TOTAL_START=$SECONDS
_RETRY_USED=0

# Snapshot pre-existing blocked/ tasks so retry only touches ones that landed
# this run (a worker found it cannot start)
_INITIAL_BLOCKED=$(mktemp)
# One line per run of this loop that stopped short in doing/: "<name> failed"
# or "<name> incomplete". work resumes such a task on the next pass; a second
# strike holds it in doing/ for the person (_HOLD), and a second `failed` also
# stops the loop, since repeat tool failures usually mean the CLI is down.
_STRIKES=$(mktemp)
_HOLD=""
_HELD_LINES=()
trap 'rm -f "$_INITIAL_BLOCKED" "$_STRIKES"' EXIT
ls "$BLOCKED_DIR"/*.md 2>/dev/null | while read -r f; do sprintbias_is_task_name "${f##*/}" && basename "$f"; done > "$_INITIAL_BLOCKED" 2>/dev/null || true

# ── Helpers ─────────────────────────────────────────────────────────
count_tasks() { sprintbias_count_tasks "$1"; }

# next/ as agents see it: an **Owner**: human task (person-only work, or a plan's
# human test moved here by hand) is the person's,
# so it never counts as queued work, never keeps next/ "non-empty" against
# --refill, and is never the pass's task.
agent_next_names() {
  local f
  ls -1 "$NEXT_DIR"/*.md 2>/dev/null | sed 's|.*/||' | sort -t- -k1,1n \
    | while IFS= read -r f; do
        sprintbias_is_task_name "$f" || continue
        sprintbias_is_human_task "$NEXT_DIR/$f" || printf '%s\n' "$f"
      done
}
count_agent_next() { agent_next_names | grep -c . || true; }

# doing/ tasks the next work pass resumes first: their run is over
# (sprintbias_run_live) and this loop is not holding them.
resumable_doing_names() {
  local f n
  for f in "$DOING_DIR"/*.md; do
    [ -f "$f" ] || continue
    n="${f##*/}"
    sprintbias_is_task_name "$n" || continue
    case " $_HOLD " in *" $n "*) continue ;; esac
    sprintbias_is_human_task "$f" && continue
    sprintbias_run_live "$n" && continue
    printf '%s\n' "$n"
  done
}
count_resumable() { resumable_doing_names | grep -c . || true; }

# _jval LINE KEY -> a string value from one journal line (work writes flat
# {"key":"value",…} objects with escaped quotes only).
_jval() { printf '%s' "$1" | sed -n "s/.*\"$2\":\"\([^\"]*\)\".*/\1/p"; }

# The limit is checked between iterations, not mid-task. A task that starts at
# 3h59m of a 4h cap runs to completion — deliberate: killing a task mid-flight
# would strand a half-edited tree. On a tier that supports spending caps (today
# Claude Code) the CLI's own --budget also bounds a single run; other tiers run
# uncapped. Treat --hours as "stop starting new work after N hours".
time_up() {
  [ "$MAX_HOURS" -gt 0 ] || return 1
  local elapsed=$(( SECONDS - TOTAL_START ))
  local limit=$(( MAX_HOURS * 3600 ))
  [ "$elapsed" -ge "$limit" ]
}

# A crash spends an attempt too: it ran, it just never finished.
attempts_up() {
  [ "$MAX_ATTEMPTS" -gt 0 ] && [ $(( COMPLETED + FAILED + CRASHED )) -ge "$MAX_ATTEMPTS" ]
}


# ── Batch size ──────────────────────────────────────────────────────
# - Decided: a parallel loop (--parallel, --fast, --jobs N, or FAST=on in
#   config without --steady — the same switches work honors) runs each pass as
#   one work run over ALL of next/, not `count <jobs>`. work's pool keeps every
#   slot busy and starts a dependent the moment its prerequisite lands, so one
#   drain beats fixed-size batches that idle on their slowest task. --max caps
#   the batch at the attempts left, so the limit holds even mid-batch.
# - Decided: with --hours, a batch is capped at 2x work's job count, so the time
#   limit is checked every couple of rounds instead of once per drain.
# LOOP_JOBS is that job count, resolved the way work.sh does: --jobs N, else 4
# for --fast (or FAST=on with no parallel flag), else 2.
PARALLEL_LOOP=0
LOOP_JOBS=2
_steady=0; _fast=0; _jobs=""; _want_jobs=0
for _a in "${PASSTHROUGH[@]+"${PASSTHROUGH[@]}"}"; do
  if [ "$_want_jobs" -eq 1 ]; then _jobs="$_a"; _want_jobs=0; continue; fi
  case "$_a" in
    --parallel) PARALLEL_LOOP=1 ;;
    --fast)     PARALLEL_LOOP=1; _fast=1 ;;
    --jobs)     PARALLEL_LOOP=1; _want_jobs=1 ;;
    --steady)   _steady=1 ;;
  esac
done
if [ "$_steady" -eq 1 ]; then
  PARALLEL_LOOP=0
elif [ "$PARALLEL_LOOP" -eq 0 ] && sprintbias_fast_on; then
  PARALLEL_LOOP=1; _fast=1
fi
[ "$_fast" -eq 1 ] && LOOP_JOBS=4
case "$_jobs" in ''|*[!0-9]*|0) ;; *) LOOP_JOBS="$_jobs" ;; esac
unset _a _steady _fast _jobs _want_jobs

status_line() {
  local next_n blocked_n review_n doing_n elapsed
  next_n=$(count_tasks "$NEXT_DIR")
  blocked_n=$(count_tasks "$BLOCKED_DIR")
  review_n=$(count_tasks "$REVIEW_DIR")
  doing_n=$(count_tasks "$DOING_DIR")
  elapsed=$(( SECONDS - TOTAL_START ))
  echo ""
  echo "  ┌─ Loop ─────────────────────────────────"
  echo "  │  ✓ $COMPLETED completed  ✗ $FAILED failed  ⚠ $CRASHED crashed"
  echo "  │  ↻ $RETRIED retried  ⟳ $REFILLS refills"
  echo "  │  Queue: $next_n next, $doing_n doing, $blocked_n blocked, $review_n review"
  printf '  │  Elapsed: %dh %dm %ds\n' "$((elapsed/3600))" "$(((elapsed%3600)/60))" "$((elapsed%60))"
  echo "  └────────────────────────────────────────"
  echo ""
}

cleanup_and_exit() {
  echo ""
  status_line
  echo "▸ Loop interrupted."
  rm -f "$_INITIAL_BLOCKED" "$_STRIKES"
  exit 130
}
trap cleanup_and_exit INT TERM

# ── Preflight ───────────────────────────────────────────────────────
for dir in "$NEXT_DIR" "$DOING_DIR" "$BLOCKED_DIR" "$REVIEW_DIR"; do
  [ -d "$dir" ] || { echo "✗ Missing: $dir"; exit 1; }
done

# doing/ needs no recovery step here: each work pass resumes, in place and
# first, every doing/ task whose run is over (see work.sh).

# ── Banner ──────────────────────────────────────────────────────────
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ SprintBias Loop Runner"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Queue:      $(count_tasks "$NEXT_DIR") tasks in next/"
_resume_n=$(count_resumable)
[ "$_resume_n" -gt 0 ] && echo "  Resume:     $_resume_n left in doing/ by an earlier run (worked first)"
unset _resume_n
echo "  Blocked:    $(count_tasks "$BLOCKED_DIR") in blocked/"
echo "  Backlog:    $(count_tasks "$BACKLOG_DIR") in backlog/"
[ "$MAX_HOURS" -gt 0 ]    && echo "  Time limit: ${MAX_HOURS}h"
[ "$MAX_ATTEMPTS" -gt 0 ] && echo "  Task limit: $MAX_ATTEMPTS"
if [ "$PARALLEL_LOOP" -eq 1 ] && [ "$MAX_HOURS" -gt 0 ]; then
  echo "  Batches:    parallel — up to $(( LOOP_JOBS * 2 )) tasks per pass (2x $LOOP_JOBS jobs), so the time limit is checked often"
elif [ "$PARALLEL_LOOP" -eq 1 ]; then
  echo "  Batches:    parallel — each pass drains next/ through work's pool"
fi
[ "$COOLDOWN" -gt 0 ]      && echo "  Cooldown:   ${COOLDOWN}s"
[ "$REFILL" -eq 1 ]       && echo "  Refill:     plan start (next READY plan) when empty"
[ "$RETRY" -eq 1 ]        && echo "  Retry:      re-queue tasks that landed in blocked/ this run (once)"
[ ${#PASSTHROUGH[@]} -gt 0 ] && echo "  Flags:      ${PASSTHROUGH[*]}"
echo ""

# ── Active plan goal helper (cheap context for this loop process) ───
# Find the lowest-id plan marked READY. Used by --refill and for banner context.
next_ready_plan() {
  # The one plan listing (numeric order, non-plan files skipped), so the
  # first READY file read is the lowest id.
  local f status
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    status=$(grep -m1 -E '^\*\*Status:\*\*' "$f" 2>/dev/null \
      | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')
    [ "$status" = "READY" ] && { printf '%s' "$f"; return 0; }
  done <<EOF
$(sprintbias_plan_files 2>/dev/null)
EOF
  return 1
}

plan_goal_oneline() {
  awk 'BEGIN{g=0} /^## Goal/{g=1; next} g && /^## /{exit} g && NF{print}' "$1" \
    | head -3 | tr '\n' ' ' | sed 's/[[:space:]]\{1,\}/ /g; s/^ //; s/ $//'
}

# ── Main loop ───────────────────────────────────────────────────────
ITERATION=0
# Why the loop stopped and the one command to run next; the summary prints them.
_STOP=""; _NEXT=""

while true; do
  ITERATION=$((ITERATION + 1))

  # ── Check limits ────────────────────────────────────────────────
  if time_up; then
    echo "▸ Time limit reached (${MAX_HOURS}h)"
    _STOP="time limit reached (${MAX_HOURS}h)"; _NEXT="./sprint.sh loop   # carry on"
    break
  fi
  if attempts_up; then
    echo "▸ Task limit reached ($MAX_ATTEMPTS)"
    _STOP="task limit reached ($MAX_ATTEMPTS)"; _NEXT="./sprint.sh loop   # carry on"
    break
  fi

  NEXT_COUNT=$(( $(count_agent_next) + $(count_resumable) ))

  # ── Retry: re-gate tasks that landed in blocked/ during this run ──
  # Still must pass workability before re-entering next/ (no raw promote).
  if [ "$NEXT_COUNT" -eq 0 ] && [ "$RETRY" -eq 1 ] && [ "$_RETRY_USED" -eq 0 ]; then
    _RETRY_USED=1
    _retried_any=0
    for f in "$BLOCKED_DIR"/*.md; do
      [ -f "$f" ] || continue
      name="${f##*/}"
      sprintbias_is_task_name "$name" || continue
      # Only retry tasks that weren't already in blocked/ before this run. A
      # spent budget waits for the person: a retry would spend the same cap.
      [ "$(sprintbias_outcome_result "$f")" = "budget" ] && continue
      if ! grep -qxF "$name" "$_INITIAL_BLOCKED" 2>/dev/null; then
        echo "  ↻ Retrying (gate): $name"
        sprintbias_promote_to_sprint "$f" loop-retry
        echo "    $(sprintbias_promote_summary "$name")"
        if [ "${SPRINTBIAS_GATE_VERDICT:-}" = "READY" ] || [ "${SPRINTBIAS_GATE_VERDICT:-}" = "EMIT" ]; then
          RETRIED=$((RETRIED + 1))
          _retried_any=1
        fi
      fi
    done
    [ "$_retried_any" -eq 1 ] && echo ""
    NEXT_COUNT=$(( $(count_agent_next) + $(count_resumable) ))
  fi

  # ── Refill: plan start on next READY plan (human-authored only) ─
  if [ "$NEXT_COUNT" -eq 0 ] && [ "$REFILL" -eq 1 ]; then
    _ready_plan="$(next_ready_plan || true)"
    if [ -n "$_ready_plan" ]; then
      _ready_id=$(basename "$_ready_plan" | grep -oE '^[0-9]+')
      echo "▸ Refilling via plan start $_ready_id ($(basename "$_ready_plan"))..."
      if bash "$SCRIPT_DIR/plan-start.sh" "$_ready_id" < /dev/null; then
        ACTIVE_PLAN_ID="$_ready_id"
        ACTIVE_PLAN_GOAL="$(plan_goal_oneline "$_ready_plan")"
        export SPRINTBIAS_ACTIVE_PLAN_ID="$ACTIVE_PLAN_ID"
        export SPRINTBIAS_ACTIVE_PLAN_FILE="$_ready_plan"
        export SPRINTBIAS_ACTIVE_PLAN_GOAL="$ACTIVE_PLAN_GOAL"
        if [ -n "$ACTIVE_PLAN_GOAL" ]; then
          echo "  Active plan goal: $ACTIVE_PLAN_GOAL"
        fi
        # plan start already gated members before promoting them into next/ —
        # no separate define step. SPRINTBIAS_ACTIVE_PLAN_* stays exported as
        # cheap run context that tasks may read.
        REFILLS=$((REFILLS + 1))
      else
        echo "  ⚠ plan start $_ready_id failed — fix blocked/dangling members or status"
      fi
      NEXT_COUNT=$(( $(count_agent_next) + $(count_resumable) ))
      echo ""
    else
      echo "▸ Refill requested but no READY plan in docs/plans/"
      echo "  Author one: ./sprint.sh newplan \"…\" && ./sprint.sh chat plan <id>"
      echo "  Mark READY, then re-run loop --refill."
    fi
  fi

  # ── Nothing left ────────────────────────────────────────────────
  if [ "$NEXT_COUNT" -eq 0 ]; then
    _person=$(sprintbias_person_tasks "$NEXT_DIR" all)
    if [ -n "$_person" ]; then
      echo "▸ next/ holds only person-only tasks (**Owner**: human) — nothing for an agent to work:"
      _close=""
      while IFS= read -r f; do
        echo "    #$(task_id "$f")  $(sed -n '1s/^# Task [0-9]*: *//p' "$f")"
        echo "      Done it? → $(sprintbias_human_close "$f")"
        _close="${_close:+$_close, }$(task_id "$f")"
      done <<< "$_person"
      _STOP="next/ holds only person-only tasks"
      _NEXT="$(sprintbias_human_close "$(printf '%s\n' "$_person" | sed -n 1p)")   # yours to close: $_close"
    else
      echo "▸ No tasks remaining in next/"
      _STOP="next/ is empty"
    fi
    break
  fi

  # ── Identify this pass's work ───────────────────────────────────
  # work resumes doing/ first, then takes next/ in id order.
  CURRENT_TASK=$( { resumable_doing_names; agent_next_names; } | sed -n 1p) || CURRENT_TASK=""

  # `count N` caps the pass. A bare `1` means "work task id 1", so the cap
  # always goes through the count sub-word.
  if [ "$PARALLEL_LOOP" -eq 1 ]; then
    BATCH_N=$NEXT_COUNT
    [ "$MAX_HOURS" -gt 0 ] && [ "$BATCH_N" -gt $(( LOOP_JOBS * 2 )) ] && BATCH_N=$(( LOOP_JOBS * 2 ))
    if [ "$MAX_ATTEMPTS" -gt 0 ]; then
      _left=$(( MAX_ATTEMPTS - COMPLETED - FAILED - CRASHED ))
      [ "$_left" -lt "$BATCH_N" ] && BATCH_N=$_left
    fi
    _label="batch of up to $BATCH_N"
  else
    BATCH_N=1
    _label="$CURRENT_TASK"
  fi

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ Iteration $ITERATION: $_label ($NEXT_COUNT in queue)"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  # ── Run the pass ────────────────────────────────────────────────
  # work writes its run journal where loop says, and skips the tasks loop
  # holds; the journal is how this pass is scored.
  _JOURNAL="docs/tmp/run-work-$(date +%Y%m%d-%H%M%S)-loop$$-$ITERATION.jsonl"
  _SPRINTBIAS_LOOP_JOURNAL="$_JOURNAL" _SPRINTBIAS_LOOP_HOLD="$_HOLD" \
    bash "$SCRIPT_DIR/work.sh" count "$BATCH_N" "${PASSTHROUGH[@]+"${PASSTHROUGH[@]}"}" || true

  # ── Score the pass from its journal ─────────────────────────────
  # review/ → completed; blocked/ (a person decides) → failed; a run that
  # stopped short stays in doing/ (crashed → failed stamp, or incomplete) and
  # takes a strike. work resumes it on the next pass; a second strike holds it.
  _crash_stop=0
  _ran=0
  while IFS= read -r _line; do
    _ev="$(_jval "$_line" event)"
    name="$(_jval "$_line" task)"
    _strike=""
    case "$_ev" in
      task_started) _ran=$((_ran + 1)) ;;
      crashed)
        CRASHED=$((CRASHED + 1)); _strike=failed ;;
      routed)
        case "$(_jval "$_line" dest)" in
          review) COMPLETED=$((COMPLETED + 1)) ;;
          blocked) FAILED=$((FAILED + 1)) ;;
          doing) FAILED=$((FAILED + 1)); _strike=incomplete ;;
          *)
            # The worker moved its own file: done/ counts as completed; one
            # moved to backlog/ or deleted counts as failed, and the loop goes on.
            if [ -f "$DONE_DIR/$name" ]; then
              COMPLETED=$((COMPLETED + 1))
            elif [ -f "$BACKLOG_DIR/$name" ]; then
              FAILED=$((FAILED + 1))
              echo "  ⚠ $name left the sprint → backlog/"
            else
              FAILED=$((FAILED + 1))
              echo "  ⚠ $name is gone from docs/tasks/ (removed during its run)"
            fi
            ;;
        esac
        ;;
    esac
    [ -n "$_strike" ] && [ -f "$DOING_DIR/$name" ] || continue
    echo "$name $_strike" >> "$_STRIKES"
    if [ "$(grep -c "^$name " "$_STRIKES")" -lt 2 ]; then
      echo "  ↻ $name stopped short ($_strike) — left in doing/; the next pass resumes it"
      continue
    fi
    # Second strike this loop run: hold it in doing/ for the person.
    _HOLD="$_HOLD $name"
    _log="$(_jval "$_line" log)"
    [ -n "$_log" ] || _log="$(ls -1t "docs/tmp/log-work-${name%.md}-"*.json 2>/dev/null | head -1 || true)"
    echo "  ✗ $name stopped short twice ($_strike) — left in doing/ for you"
    echo "    Resume: ./sprint.sh work $(task_id "$name")"
    echo "    Log: ${_log:-docs/tmp/log-work-${name%.md}-*.json}"
    _HELD_LINES+=("$name [$_strike] → ./sprint.sh work $(task_id "$name")  (log: ${_log:-docs/tmp/log-work-${name%.md}-*.json})")
    if [ "$_strike" = failed ]; then
      _crash_stop=1
      _NEXT="./sprint.sh work $(task_id "$name")   # once the AI CLI works again"
    fi
  done < <(cat "$_JOURNAL" 2>/dev/null || true)

  # Nothing ran → the runner's readiness gate declined every task. Iterating
  # again would spin forever on the same undefined queue. A run that stopped
  # short cannot loop forever either: its second strike holds it.
  if [ "$_ran" -eq 0 ]; then
    echo "▸ No progress — $(count_agent_next) task(s) in next/ but none are ready to execute."
    echo "  Vet them with ./sprint.sh gate, or loop with --force."
    _STOP="no task in next/ was ready to run"; _NEXT="./sprint.sh gate"
    break
  fi

  if [ "$_crash_stop" -eq 1 ]; then
    status_line
    echo "▸ Stopping: a task crashed twice — the AI CLI or provider is likely down."
    _STOP="a task crashed twice"
    break
  fi

  status_line

  # ── Cooldown ────────────────────────────────────────────────────
  NEXT_COUNT=$(( $(count_agent_next) + $(count_resumable) ))
  if [ "$COOLDOWN" -gt 0 ] && [ "$NEXT_COUNT" -gt 0 ]; then
    echo "  ⏳ ${COOLDOWN}s cooldown"
    sleep "$COOLDOWN"
  fi
done

# ── Summary ─────────────────────────────────────────────────────────
TOTAL_ELAPSED=$(( SECONDS - TOTAL_START ))
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Completed: $COMPLETED"
echo "  Failed:    $FAILED"
echo "  Crashed:   $CRASHED"
echo "  Retried:   $RETRIED"
echo "  Refills:   $REFILLS"
printf '  Duration:  %dh %dm %ds\n' "$((TOTAL_ELAPSED/3600))" "$(((TOTAL_ELAPSED%3600)/60))" "$((TOTAL_ELAPSED%60))"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ ${#_HELD_LINES[@]} -gt 0 ]; then
  echo "▸ Held in doing/ (stopped short twice this loop run):"
  for _h in "${_HELD_LINES[@]}"; do echo "    $_h"; done
  [ -n "$_NEXT" ] || _NEXT="./sprint.sh work $(task_id "${_HELD_LINES[0]%% *}")   # see why it stops short"
fi
# One plain result line, then the one next command: the stop's own command
# first, then sign-off for what landed, else status.
if [ -z "$_NEXT" ]; then
  if [ "$COMPLETED" -gt 0 ]; then
    _NEXT="./sprint.sh promote   # sign off what landed in review/"
  else
    _NEXT="./sprint.sh status   # see what is left"
  fi
fi
echo "▸ Loop stopped: ${_STOP:-done}. $COMPLETED completed, $FAILED failed, $CRASHED crashed."
echo "Next: $_NEXT"
exit
}
