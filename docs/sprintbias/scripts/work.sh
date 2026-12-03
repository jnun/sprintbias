#!/usr/bin/env bash
# work.sh — Execute tasks from next/. See: ./sprint.sh help work

# The braces make bash parse the whole script first, so edits mid-run are safe.
{
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
# The shared gate (gate-lib.sh, also run by `plan start`); work N screens a task through it.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

# ── Argument parsing ────────────────────────────────────────────────
# One plan-target reader (lib.sh): plan N / plan:N is a plan; a bare number is
# a task. A bare N with no task but a plan N stops with "Did you mean".
sprintbias_plan_args --bare "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
MAX_TASKS=999
PARALLEL=0
MAX_JOBS=2
# BREAK (plan | on | off) picks when the breaker runs; --no-break (or
# BREAK=off) skips it.
NO_BREAK=0
FORCE=0
# --dry-run prints the queue this run would work (and the person-only tasks it
# leaves alone), then stops: no gate, no moves, no AI.
DRY_RUN=0
_NO_LIMITS=0
_next_is_jobs=0
_next_is_count=0
_next_is_plan=0
_STEADY=0
# A bare number is a task id (work N); `count N` caps the run. _SINGLE marks work N.
TASK_ID=""
_SINGLE=0
# `plan N` narrows the queue to plan N's members; the rest of next/ waits.
PLAN_ID=""
_JOBS=""
for arg in "$@"; do
  if [ "$_next_is_jobs" -eq 1 ]; then
    case "$arg" in
      ''|*[!0-9]*) echo "✗ --jobs needs a number: ./sprint.sh work --jobs N" >&2; exit 1 ;;
      0)           echo "✗ --jobs needs a number 1 or greater" >&2; exit 1 ;;
      *)           PARALLEL=1; _JOBS="$arg" ;;
    esac
    _next_is_jobs=0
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
    --no-break)   NO_BREAK=1 ;;
    --parallel) PARALLEL=1 ;;
    --fast)     PARALLEL=1; MAX_JOBS=4; export SPRINTBIAS_FAST=on ;;
    --steady)   export SPRINTBIAS_FAST=off; _STEADY=1 ;;
    --max)      _NO_LIMITS=1 ;;
    --force)    FORCE=1 ;;
    --dry-run)  DRY_RUN=1 ;;
    --jobs)     _next_is_jobs=1 ;;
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
[ "$_next_is_count" -eq 1 ] && { echo "✗ count needs a number: ./sprint.sh work count N" >&2; exit 1; }
[ "$_next_is_plan" -eq 1 ] && { echo "✗ plan needs a number: ./sprint.sh work plan N" >&2; exit 1; }
[ -n "$PLAN_ID" ] && [ -n "$TASK_ID" ] && { echo "✗ work takes a task id or plan N, not both" >&2; exit 1; }
# The pipeline (pipeline.sh) checks the flags it forwards before its first pass: parse, then stop.
[ -n "${_SPRINTBIAS_ARGS_ONLY:-}" ] && exit 0
unset _next_is_jobs _next_is_count _next_is_plan
# The run's own arguments, for the emit line's copy-paste exec command.
_RUN_ARGS="${*:+ $*}"

NEXT_DIR="docs/tasks/next"
WORKING_DIR="docs/tasks/doing"
REVIEW_DIR="docs/tasks/review"
BACKLOG_DIR="docs/tasks/backlog"
LOG_DIR="docs/tmp"
# SPRINTBIAS_SLOT is set only per parallel job (_free_slot), so every other
# run uses the project's default test setup.
unset SPRINTBIAS_SLOT
# Basenames that land in review/ this run (human sign-off or ship).
TO_REVIEW=()
# Tasks that did NOT complete this run (hard fail, incomplete, budget, or
# held on the person's decision).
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

# Breaker: BREAK=plan (the default) runs it per task only on a task in no plan
# (_break_this; plan members land on proof and checks, and polish breaks the
# plan once they all land); on runs it after every task; off or --no-break neither.
BREAK_MODE="$(sprintbias_break_mode)"
RUN_BREAK=0
[ "$NO_BREAK" -eq 0 ] && [ "$BREAK_MODE" != off ] && RUN_BREAK=1

# Checks: the Check: lines in the policy docs, read once per run. They run as
# each task lands (_post_land) and again at ship.
_CHECKS_LIST="$(sprintbias_policy_checks)"

# Strip the task template's authoring scaffolding (its <!-- … --> guidance
# comments, the after-work how-to block, the "AI:" footer) from a task file:
# dead weight on every later read. An author's own HTML notes survive.
# Idempotent.
sprintbias_scrub_template_scaffold() {
    local file="$1"
    [ -f "$file" ] || return 0
    command -v awk >/dev/null 2>&1 || return 0
    local tmp
    tmp="$(mktemp 2>/dev/null)" || return 0
    # A hint carries the "sb:hint" marker (docs/tasks/.TEMPLATE-task.md); the
    # frozen phrases match tasks minted before it. Only the blanks right after
    # a removed hint go, so fenced code keeps its blank lines.
    if awk '
        function is_scaffold(s) {
            return (s ~ /sb:hint/ ||
                    s ~ /Full task-writing guidance is in/ ||
                    s ~ /audit trail of what was touched/ ||
                    s ~ /Concisely define the problem at a high level/ ||
                    s ~ /What done looks like\. When these/ ||
                    s ~ /Optional helpful hints that assist the developer/ ||
                    s ~ /Direct paths to docs or files known to be related/)
        }
        BEGIN { inc = 0; buf = ""; eat = 0 }
        {
            if (inc) {                          # accumulating a multi-line comment
                buf = buf $0 "\n"
                if ($0 ~ /-->/) {
                    inc = 0
                    if (is_scaffold(buf)) { eat = 1 }
                    else { printf "%s", buf; eat = 0 }
                    buf = ""
                }
                next
            }
            if ($0 ~ /<!--/ && $0 !~ /-->/) { inc = 1; buf = $0 "\n"; next }
            if ($0 ~ /<!--/ && $0 ~ /-->/) {    # single-line comment
                if (is_scaffold($0)) { eat = 1 }
                else { print; eat = 0 }
                next
            }
            if (eat && $0 ~ /^[ \t]*$/) { next } # drop only the blanks a hint left
            eat = 0
            print
        }
        END { if (inc) printf "%s", buf }        # unterminated comment: emit as-is, never lose data
    ' "$file" > "$tmp" && [ -s "$tmp" ]; then
        cat "$tmp" > "$file"
    fi
    rm -f "$tmp" 2>/dev/null
    return 0
}

# The write side of the same policy: orient points at build.md ## Docs in step
# (the rule's one home); this adds the governing list and the Doc follow-ups
# format. Used by
# work (exec + emit). Follow-ups are collected into one backlog task by
# sprintbias_file_doc_followups, so no gap is lost in a done/ file.
sprintbias_doc_sync_rule() {
    local ph d list="\`docs/sprintbias/guides/build.md\`, \`test.md\`, \`audit.md\`"
    for ph in build test audit; do
        d="$(sprintbias_policy_doc "$ph")" && list="$list, $d"
    done
    [ -f "$SPRINTBIAS_PROJECT_MAP" ] || printf '%s\n' "build.md ## Docs in step says which sources you update and which go under ### Doc follow-ups."
    cat <<'EOF'
Governing sources, the instruction files (CLAUDE.md, AGENTS.md) and the
policy docs:
EOF
    printf '%s\n' "$list"
    cat <<'EOF'
stay as written, each rule and its Check: line; a change one needs is a Doc
follow-up, because only a person changes a rule. The format:

### Doc follow-ups
- `path` — what needs to change and why

A standard you wrote or improved under **Standards:** is part of this task.
Leave it out when there is none.
EOF
}

# _pulse_read LOG OFFSET OFFFILE — the whole lines LOG gained since byte OFFSET,
# on stdout; the offset past the last goes to OFFFILE. A half-written last line
# waits; a log shorter than OFFSET (rewritten by a retry) is read from 0.
_pulse_read() {
    python3 - "$1" "$2" "$3" <<'PY' 2>/dev/null || true
import os, sys
path, off, out = sys.argv[1], int(sys.argv[2] or 0), sys.argv[3]
size = os.path.getsize(path) if os.path.isfile(path) else off
off, data = (0 if size < off else off), b""
if size > off:
    with open(path, "rb") as f:
        f.seek(off); data = f.read(size - off)
cut = data.rfind(b"\n") + 1
open(out, "w").write(str(off + cut)); sys.stdout.buffer.write(data[:cut])
PY
}

# _pulse_cut — each stdin line cut to 100 characters (97 and "..."), counting
# characters, not bytes, so an em dash survives a C locale.
_pulse_cut() {
  [ "${_pulse_py:-0}" -eq 1 ] || { cat; return 0; }
  python3 -c 'import sys
for l in sys.stdin.buffer.read().decode("utf-8", "replace").splitlines():
    sys.stdout.buffer.write(((l[:97] + "...") if len(l) > 100 else l).encode("utf-8") + b"\n")' 2>/dev/null || true
}

# Record a basename that moved to review/ this run.
_note_review() {
  TO_REVIEW+=("$1")
}

# Record a task that did not complete this run, for the closing recap.
#   _note_fail NAME RESULT DIR REASON   RESULT ∈ failed|incomplete|budget|decision
_note_fail() {
  TO_FAIL+=("$1${FAIL_DELIM}$2${FAIL_DELIM}$3${FAIL_DELIM}$4")
}

MODEL="$(sprintbias_tier_model WORK)"

TOOLS="Read,Edit,Write,Bash,Grep,Glob,Agent"
PERMISSIONS="auto"

# No turn cap: the gate vets entry and the budget, where a tier enforces one,
# is the backstop. --max clears the budget caps (exported empty, so the polish
# passes run uncapped too).
if [ "$_NO_LIMITS" -eq 1 ]; then
  export SPRINTBIAS_BUDGET_WORK="" SPRINTBIAS_BUDGET_AUDIT="" SPRINTBIAS_BUDGET_BREAK=""
fi
unset _NO_LIMITS

# ── Preflight ───────────────────────────────────────────────────────
AI_MODE="$(sprintbias_ai_mode)"
# Emit mode says so first, with the way to run the pipeline yourself; a dry
# run prints no prompts, so it gets no line.
if [ "$AI_MODE" = emit ] && [ "$DRY_RUN" -eq 0 ]; then
  if command -v "$SPRINTBIAS_CLI" >/dev/null 2>&1; then
    echo "▸ Emit mode: the prompts below are for the agent running this session. To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh work$_RUN_ARGS"
  else
    echo "▸ Emit mode: no AI CLI found ($SPRINTBIAS_CLI is not on PATH), so the prompts below are for an agent to run. To run the pipeline yourself, install $SPRINTBIAS_CLI or pick another CLI: ./sprint.sh config"
  fi
fi
unset _RUN_ARGS

mkdir -p "$LOG_DIR"

for dir in "$NEXT_DIR" "$WORKING_DIR" "$REVIEW_DIR"; do
  if [ ! -d "$dir" ]; then
    echo "✗ Missing directory: $dir"
    exit 1
  fi
done

# _strip_section FILE HEADING — drop FILE's '## HEADING' block, to the next
# '## ' heading or EOF (a re-run's ## Completed, a stale ## Outcome).
_strip_section() {
  [ -f "$1" ] || return 0
  awk -v h="## $2" '
    $0 ~ "^" h "[[:space:]]*$" { skip=1; next }
    skip && /^## / { skip=0 }
    !skip { print }
  ' "$1" > "$1.strip.$$" && mv "$1.strip.$$" "$1"
}
_strip_outcome() { _strip_section "$1" Outcome; }

# _unproven_note [ID…] — the note for held-on prerequisites in review/ without
# a **Proof**: line. Silent with no ids.
_unproven_note() {
  [ "$#" -gt 0 ] || return 0
  local ids
  ids="$(printf '%s\n' "$@" | sort -un | tr '\n' ' ' | sed 's/ *$//')"
  echo "   Note: review/ work releases its dependents only with a proof line ($ids)."
  echo "   Sign it off with ./sprint.sh ship <id> (or move it to done/), or prove"
  echo "   it with ./sprint.sh proof <id> \"<targeted test command>\"."
}

# Stamp a durable '## Outcome' block (replacing any prior one) so the next run
# and every dependent's hold line can name the reason.
#   _stamp_outcome FILE RESULT REASON     RESULT ∈ incomplete|failed|budget|review
# review marks a task that landed after its session ended early; readers treat
# it as a note, never a pause.
_stamp_outcome() {
  local file="$1" result="$2" reason="$3" today
  [ -f "$file" ] || return 0
  today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  _strip_outcome "$file"
  printf '\n## Outcome\n**Result**: %s\n**Reason**: %s\n**At**: %s\n' \
    "$result" "$reason" "$today" >> "$file"
}

# The Reason words that mark a task held in doing/ because its **Tests** failed
# after an early end; the doing/ sweeps resume such a task instead of routing it.
_UNPROVEN_WHY="its **Tests** failed"

# True when FILE carries the _fail_unproven stamp.
_held_for_tests() {
  [ "$(sprintbias_outcome_result "$1")" = failed ] \
    && sprintbias_outcome_field "$1" Reason | grep -qF "$_UNPROVEN_WHY"
}

# A doing/ task an earlier run completed needs only _route_done FILE LINE (to review/,
# ## Outcome dropped); one held for failing **Tests** or no JSON result resumes.
_done_in_doing() { grep -q '^## Completed' "$1" 2>/dev/null && ! _held_for_tests "$1" \
  && ! sprintbias_outcome_field "$1" Reason | grep -qF "no JSON result"; }
_route_done() {
  _strip_outcome "$1"
  move_file "$1" "$REVIEW_DIR/${1##*/}"
  _PREREQ_ROUTED=$((_PREREQ_ROUTED + 1))
  _note_review "${1##*/}"
  echo "$2"
}

# A task's '## Outcome' stamp as a short "result: reason" phrase for hold
# lines (empty when unstamped).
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
# `work N` resolves task N wherever it lives, gates and promotes it (and its
# prerequisite chain) as a person would by hand, then narrows the run to that
# queue before the emit/exec branch, so both modes behave alike.
if [ -n "$TASK_ID" ]; then
  _stage="$(sprintbias_task_stage "$TASK_ID" 2>/dev/null || true)"
  _path="$(sprintbias_task_path "$TASK_ID" 2>/dev/null || true)"
  if [ -z "$_stage" ] || [ -z "$_path" ]; then
    echo "✗ No task $TASK_ID found in any lifecycle folder."
    echo "  Checked backlog/, next/, doing/, review/, done/."
    exit 1
  fi
  _name="${_path##*/}"

  # Person work is refused with the command that closes it.
  if sprintbias_is_person_task "$_path"; then
    echo "⊘ #$TASK_ID is yours: **Owner**: human marks work only a person can do, so agents leave it."
    echo "  Done it? Close it:  ./sprint.sh ship --accept $TASK_ID"
    echo "Next: ./sprint.sh ship --accept $TASK_ID"
    exit 0
  fi
  if sprintbias_is_human_task "$_path"; then
    _hp=$(sprintbias_meta_value "$_path" "Plan" | tr -dc '0-9')
    echo "⊘ #$TASK_ID is the human test for plan ${_hp:-?}: its checks are yours, agents leave it."
    echo "Next: ./sprint.sh ship plan:${_hp:-N}"
    exit 0
  fi
  # The prerequisite chain, walked through each one's own prerequisites:
  # backlog/ and next/ come in ahead of N (_CHAIN), doing/ resumes; one only
  # the person can move holds N (_CHAIN_HOLD).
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
      _CHAIN_HOLD+=("$_id (yours, held for safety by its **Safety hold**; done it? ./sprint.sh ship --accept $_id)")
      continue
    fi
    case "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" in
      review)  _CHAIN_HOLD+=("$_id ($SPRINTBIAS_UNPROVEN_LABEL)"); _CHAIN_UNPROVEN="$_CHAIN_UNPROVEN $_id"; continue ;;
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

  # doing/: resume a task whose run is over; a live one needs --force.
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

  # Check dependencies BEFORE any move into next/. A prerequisite only the person can
  # move holds the task and changes nothing: no move up, no move back, no work.
  if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
    _held_bits="$(printf '%s, ' "${_CHAIN_HOLD[@]}")"
    echo "⏳ held: waiting on ${_held_bits%, }"
    echo "   $TASK_ID depends on work only you can move forward. Left in $_stage/ untouched."
    _unproven_note $_CHAIN_UNPROVEN
    exit 0
  fi

  # The chain comes in through the gate and runs in dependency order, N last;
  # a prerequisite that does not grade READY stops the run.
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
    echo "▸ Readiness check emitted for the prerequisites — run the prompt(s) above."
    echo "  When they land READY in next/, run: ./sprint.sh work $TASK_ID"
    exit 0
  fi
  [ -n "$_CHAIN" ] && echo ""
  unset _id _ppath _pname _emitted

  # _gate_route — after the shared gate reviews task N: READY goes on to be
  # worked; any other verdict ends the run with its next step.
  _gate_route() {
    sprintbias_promote_summary "$_name"
    case "${SPRINTBIAS_GATE_VERDICT:-}" in
      READY)  echo ""; return 0 ;;
      PERSON) echo "Next: ./sprint.sh ship --accept $TASK_ID" ;;
      EMIT)   echo "  When it lands READY in next/, run: ./sprint.sh work $TASK_ID" ;;
      *)      echo ""; echo "  Not worked — resolve the above, then re-run: ./sprint.sh work $TASK_ID" ;;
    esac
    exit 0
  }
  case "$_stage" in
    next)
      # In the sprint: worked as the queue would, unless open (no --force). An
      # unvetted task goes through the shared gate first, as a prerequisite
      # and plan start do; READY stays in next/.
      if [ "$FORCE" -ne 1 ]; then
        if [ "$(sprintbias_review_verdict "$_path")" != "READY" ]; then
          echo "▸ $TASK_ID is in next/ with no READY stamp — screening it through the readiness check first…"
          echo ""
          sprintbias_gate_init gate "$NEXT_DIR"
          sprintbias_gate_review "$_path"
          _gate_route
        fi
        # Suggested answers are taken; a question with none is the person's
        # decision: filed as their task, which this one waits on in next/.
        if sprintbias_has_open_questions "$_path" \
             && sprintbias_hold_open_questions "$_path"; then
          echo ""
          echo "  Not worked — it waits on your decision; answer it, then:"
          echo "    ./sprint.sh ship --accept $(sprintbias_decision_holds "$_path" | head -1 | cut -d'|' -f1)"
          echo "    ./sprint.sh work $TASK_ID"
          exit 0
        fi
      fi
      TASK_FILES=("$_path")
      ;;
    backlog)
      # Through the shared gate: READY → worked, COMPLETE → review/, a Done
      # when with no test stays in backlog/.
      echo "▸ $TASK_ID is in $_stage/ — screening it through the readiness check before working…"
      echo ""
      sprintbias_promote_to_sprint "$_path" work
      _gate_route
      TASK_FILES=("$NEXT_DIR/$_name")
      ;;
    review|done)
      # Re-run: pull it back to doing/, reset the old ## Completed audit block
      # so the router doesn't short-circuit, rework it, and re-route to review/.
      echo "▸ $TASK_ID is in $_stage/ — re-running it (reset audit block + rework)."
      echo ""
      move_file "$_path" "$WORKING_DIR/$_name"
      _strip_section "$WORKING_DIR/$_name" Completed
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
      echo "▸ Run the readiness check above, then re-run: ./sprint.sh work plan $PLAN_ID"
      exit 0
    fi
    break
  done
  unset _plan_file _id
fi
fi
# The one queue builder: next/ in id order, narrowed to plan N's members when
# set. An **Owner**: human task is never agent work: it stays in next/ and
# `_queue_files person` lists it for the end of the run.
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

# _declared_files FILE -> its **Touching:** paths, one per line; _uses_files, its
# **Uses:** paths (shared files such as CHANGELOG.md hold nothing apart).
sprintbias_shared_files_init
_declared_files() { sprintbias_declared_files "$1"; }
_uses_files() { sprintbias_declared_files "$1" uses; }

# Launch order, set once per run in TASK_FILES: doing/ resumes first, then the
# task with the most transitive dependents in this run, then the one whose
# **Touching:** files more queued tasks use, then more **Touching:** paths, then the lowest ID. _CHAIN holds " id:chain " for --dry-run.
# - Decided: computed once per run, after the queue is built and gated, because
#   the edges inside the run do not change while it runs.
_CHAIN=" "
_rank_tasks() {
  local f id deps size doing i=0 k used kind dep rows="" _t=() _u=()
  [ ${#TASK_FILES[@]} -gt 1 ] || { _CHAIN=" "; return 0; }
  for f in "${TASK_FILES[@]}"; do _t+=("$(_declared_files "$f")"); _u+=("$(_uses_files "$f")"); done
  for f in "${TASK_FILES[@]}"; do
    id="$(task_id "$f")"; id=$((10#${id:-0}))
    deps=""
    while read -r kind dep; do
      if [ "$kind" = "id" ]; then deps="$deps $((10#$dep))"; fi
    done <<REOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$f" "Depends on")")
REOF
    size="$(printf '%s' "${_t[$i]}" | grep -c . || true)"; used=0
    for ((k = 0; k < ${#TASK_FILES[@]}; k++)); do
      if [ "$k" -ne "$i" ] && sprintbias_files_overlap "${_u[$k]}" "${_t[$i]}" >/dev/null; then used=$((used + 1)); fi
    done
    if [[ "$f" == "$WORKING_DIR"/* ]]; then doing=0; else doing=1; fi
    rows="$rows$i	$id	${size:-0}	$doing	$deps	$f	$used
"
    i=$((i + 1))
  done
  local _ranked=()
  while IFS= read -r f; do
    [ -n "$f" ] && _ranked+=("$f")
  done < <(
    printf '%s' "$rows" | awk -F'\t' '
      { idx[NR] = $1; id[NR] = $2; size[NR] = $3; grp[NR] = $4; path[NR] = $6; used[NR] = $7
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
          if (grp[r] == 0) printf "0\t0\t0\t0\t%d\t%d\t%s\t%s\n", idx[r], c, id[r], path[r]
          else printf "1\t%d\t%d\t%d\t%d\t%d\t%s\t%s\n", c, used[r], size[r], id[r], c, id[r], path[r]
        }
      }' | sort -t"$(printf '\t')" -k1,1n -k2,2nr -k3,3nr -k4,4nr -k5,5n \
         | awk -F'\t' '{ print "#" $7 ":" $6; print $8 }'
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
# A doing/ task whose run is over is resumed in place, once, ahead of next/;
# one a live run holds is left to it; one with ## Completed moves on to
# review/. Scope follows plan N / work N. The pipeline's holds (_SPRINTBIAS_RUN_HOLD)
# wait for the person.
_DOING_RESUME=()
_PREREQ_ROUTED=0
_RUN_HOLD=" ${_SPRINTBIAS_RUN_HOLD:-} "
unset _SPRINTBIAS_RUN_HOLD
if [ "$_SINGLE" -eq 0 ]; then
  for f in "$WORKING_DIR"/*.md; do
    [ -f "$f" ] || continue
    _n="${f##*/}"
    sprintbias_is_task_name "$_n" || continue
    if [ -n "$PLAN_ID" ]; then
      case "$_PLAN_MEMBERS" in *" ${_n%%-*} "*) ;; *) continue ;; esac
    fi
    case "$_RUN_HOLD" in *" $_n "*) continue ;; esac
    sprintbias_is_human_task "$f" && continue
    # A live work run or a live session of its **Crew** member holds it.
    if sprintbias_task_held_live "$f"; then
      echo "▸ #$(task_id "$_n") is in flight in another work run or session — left to it in $WORKING_DIR/."
      continue
    fi
    # One held for failing **Tests** after an early end resumes instead.
    if _done_in_doing "$f"; then
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "▸ Dry run: #$(task_id "$_n") in $WORKING_DIR/ has ## Completed — would move to $REVIEW_DIR/."
      else
        _route_done "$f" "  ✓ $_n already has ## Completed → $REVIEW_DIR/"
      fi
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
  # --force skips the gate, so it brings in no backlog/ prerequisite.
  _pulled=""
  [ "$FORCE" -eq 1 ] || _pulled="$(sprintbias_backlog_prereqs ${TASK_FILES[@]+"${TASK_FILES[@]}"} ${_DOING_RESUME[@]+"${_DOING_RESUME[@]}"})"
  [ -n "$_pulled" ] && echo "▸ Dry run: would gate backlog/ prerequisite(s) ${_pulled// /, } first (READY joins this run)."
  _report_person
  echo "Next: ./sprint.sh work${PLAN_ID:+ plan $PLAN_ID}"
  exit 0
fi
fi

# ── Readiness gate ──────────────────────────────────────────────────
# Only tasks stamped '**Status: READY**' run; an unvetted next/ task goes
# through the same gate plan start runs and routes by verdict (READY stays,
# COMPLETE → review/, no testable Done when → backlog/). A task with an open
# question is held on the person's decision first. --force skips this; work N
# gates its one task above.
if [ "$FORCE" -ne 1 ] && [ "$_SINGLE" -eq 0 ] && [ ${#TASK_FILES[@]} -gt 0 ]; then
  # Hygiene first: hold any next/ file that still has an open question on the
  # person's decision, so the queue never works a guess.
  sprintbias_sweep_ready_open_questions "$NEXT_DIR"

  # Rebuild the candidate list after the sweep.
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
      # Emit mode hands the gate to the agent and stops; re-run work after.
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
      echo "▸ Run the readiness check above, then re-run ./sprint.sh work:"
      echo "    READY    → worked on the next run"
      echo "    A question only you can answer → filed as your decision task; the task waits on it"
      echo "    COMPLETE → routed to review/ (already in the codebase)"
      exit 0
    fi

    # Exec mode: gate each unvetted task synchronously and route it now.
    echo "▸ ${#_unvetted[@]} task(s) in $NEXT_DIR not yet gated — gating before work…"
    echo ""
    sprintbias_gate_init gate "$NEXT_DIR"
    for _f in "${_unvetted[@]}"; do
      _name="${_f##*/}"
      echo "  ▸ Gating ${_name}…"
      sprintbias_gate_review "$_f"
      case "$SPRINTBIAS_GATE_VERDICT" in
        READY)
          if [ -n "$SPRINTBIAS_GATE_HELD" ]; then
            echo "    ⊘ READY — held on #$SPRINTBIAS_GATE_HELD, a decision only you can make"
          else
            echo "    ✓ READY — queued for work"
          fi ;;
        BACKLOG)  echo "    ⊘ Done when names no test → $BACKLOG_DIR/ (./sprint.sh chat ${_name%%-*})" ;;
        COMPLETE) echo "    ✓ COMPLETE → $REVIEW_DIR/ (already in the codebase)" ;;
        *)        echo "    ✗ ${SPRINTBIAS_GATE_VERDICT} — left in $NEXT_DIR/${SPRINTBIAS_GATE_LOG:+ (log: $SPRINTBIAS_GATE_LOG)}" ;;
      esac
    done
    echo ""
  fi

  # Rebuild the ready set from next/ (ID order) — originally-READY tasks plus any
  # just gated READY; BACKLOG/COMPLETE have moved out.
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

# ── Backlog prerequisites come in (gate-lib.sh); --force skips the gate, so this too; emit stops after the check ──
[ "$_SINGLE" -eq 1 ] || [ "$FORCE" -eq 1 ] || [ "$DRY_RUN" -eq 1 ] || {
  sprintbias_pull_backlog_prereqs ${TASK_FILES[@]+"${TASK_FILES[@]}"} ${_DOING_RESUME[@]+"${_DOING_RESUME[@]}"}
  TASK_FILES+=(${SPRINTBIAS_PULLED[@]+"${SPRINTBIAS_PULLED[@]}"}); [ "$SPRINTBIAS_PULL_EMITTED" -eq 0 ] || exit 0; }

# doing/ resumes run first, ahead of next/.
if [ ${#_DOING_RESUME[@]} -gt 0 ]; then
  TASK_FILES=("${_DOING_RESUME[@]}" ${TASK_FILES[@]+"${TASK_FILES[@]}"})
fi

# ── Prerequisite resolution (stage-aware) ─────────────────────────────
# Each unmet Depends-on id, by stage: doing/ resumes this run (or moves on to
# review/ with ## Completed); next/ runs first; review/ without proof and
# backlog/ hold the dependent with advice. _format_dep says one
# id's stage and next action.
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
        printf '%s (next/ — not READY; ./sprint.sh chat %s, or ./sprint.sh work %s to check it)' "$id" "$id" "$id"
      fi
      ;;
    backlog)
      path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
      if [ -n "$path" ] && sprintbias_is_person_task "$path"; then
        printf '%s (backlog/ — your decision; answer it, then ./sprint.sh ship --accept %s)' "$id" "$id"
      else
        printf '%s (backlog/ — not vetted for work; ./sprint.sh chat %s)' "$id" "$id"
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
      # No file anywhere: a folded id or a broken reference.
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

# Prereqs in doing/ resume first (prepended to TASK_FILES); others get advice.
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

# Name every missing or folded Depends-on id (the gate skips them so a stale
# ref never wedges the queue; this keeps it from reading as a silent green).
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

# _advise_dep ID STAGE PATH -> 0 when ID is a prerequisite only the person can
# move on (person work with a **Safety hold**, backlog/), adding its
# advice line to _PREREQ_ADVICE once.
_advise_dep() {
  local id="$1" why
  if [ -n "$3" ] && sprintbias_is_person_task "$3"; then
    why="only you can do and which holds for safety (**Safety hold**). Done it? ./sprint.sh ship --accept $id"
  else
    case "$2" in
      backlog) why="is still in backlog/. Consider: ./sprint.sh chat $id" ;;
      *) return 1 ;;
    esac
  fi
  case "$_seen_advice" in *" $id "*) return 0 ;; esac
  _seen_advice="$_seen_advice$id "
  _PREREQ_ADVICE+=("This task depends on $id, which $why")
}

# Print the advice lines, once.
_print_advice() {
  [ ${#_PREREQ_ADVICE[@]} -gt 0 ] || return 0
  echo "⚠ Prerequisite(s) outside next/ (not auto-lifted):"
  printf '    %s\n' "${_PREREQ_ADVICE[@]}"
  echo "  Backlog tasks are assumed not fully vetted — chat them to define and start them."
  echo ""
}

_collect_prereqs_from() {
  local file="$1" id stage path name
  for id in $(sprintbias_unmet_deps "$file"); do
    stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    _advise_dep "$id" "$stage" "$path" && continue
    case "$stage" in
      doing)
        path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
        [ -n "$path" ] || continue
        name="${path##*/}"
        # A live run owns it; its dependents wait for that run to land it.
        sprintbias_run_live "$name" && continue
        if _done_in_doing "$path"; then
          _route_done "$path" "  ✓ Prerequisite $name already has ## Completed → $REVIEW_DIR/"
        else
          case "$_seen_resume" in *" $id "*) continue ;; esac
          _seen_resume="$_seen_resume$id "
          _PREREQ_RESUME+=("$path")
          echo "  ↻ Will resume unfinished prerequisite: $name (in doing/)"
        fi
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

# Broken or folded prereq references, for every queued task.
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
_print_advice
unset _waiting _f _w _a _clause _seen_resume _seen_advice

# COUNT caps how many tasks this pass launches (work count N).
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
# queue runs on stale pointers (no AI; silent when current). A run (pipeline.sh)
# checks once at its start and sets _SPRINTBIAS_MAP_CHECKED for its rounds.
[ -n "${_SPRINTBIAS_MAP_CHECKED:-}" ] || sprintbias_profile_check >&2 || true
unset _SPRINTBIAS_MAP_CHECKED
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

# Strip the template's authoring scaffolding from every task about to be
# worked; it has done its job and only costs later readers context.
for ((_i = 0; _i < COUNT; _i++)); do
  sprintbias_scrub_template_scaffold "${TASK_FILES[$_i]}" || true
done
unset _i

# ── Runner ──────────────────────────────────────────────────────────

COMPLETED=0
FAILED=0
INCOMPLETE=0
HARD_FAIL=0
TOTAL_START=$SECONDS
# Quality chain lives in polish.sh (audit lanes and the breaker).
PROOF_SCRIPT="$(dirname "${BASH_SOURCE[0]}")/proof.sh"

# The command that closes a review/ task: ship runs its Tests, --accept
# closes one whose Tests is none.
_close_cmd() {
  local id tests
  id=$(basename "$1" | grep -oE '^[0-9]+' || true)
  id="${id:-$(basename "$1")}"
  tests="$(sprintbias_task_tests "$1")"
  if grep -q '^check' <<<"$(sprintbias_tests_entries "$tests")"; then printf './sprint.sh ship %s' "$id"
  else printf './sprint.sh ship --accept %s' "$id"; fi
}

# Every call made for the person in FILE, one "- " line each: Grounding
# conflicts, Decided:/Consequence: lines, and the gate's taken suggestions.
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

# Scope-outs ('- Decided: … out of scope') that name no filed task, as bare gaps.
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
    tests="$(sprintbias_task_tests "$path")"
    [ "$(printf '%s' "$tests" | tr '[:upper:]' '[:lower:]')" = "none" ] && tests=""
    step=1
    echo ""
    echo "  #${id:-?}  $(task_title "$path")"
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
    echo "       → ./sprint.sh ship --reject ${id:-$name} \"what is wrong\""
    step=$((step + 1))
    if [ -n "$tests" ]; then
      echo "    $step. Happy with it? Sign it off (the breaker checks it, then its tests):"
      echo "       → ./sprint.sh ship ${id:-$name}"
    else
      echo "    $step. Happy with it? Sign it off (the breaker checks it first):"
      echo "       → ./sprint.sh ship --accept ${id:-$name}"
    fi
  done
  echo ""
}

# After the queue: each task landed unproven, with the command that proves it.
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

# After the queue: recap every task that did not complete, with its reason,
# place and next command, since a long run scrolls the inline lines away.
_report_failures() {
  local rec name result dir reason id filed
  filed="$(sprintbias_backlog_filed "$_BACKLOG_AT_START")"
  [ ${#TO_FAIL[@]} -eq 0 ] && [ -z "$filed" ] && return 0
  echo ""
  if [ ${#TO_FAIL[@]} -gt 0 ]; then
    echo "▸ Needs your attention (${#TO_FAIL[@]} did not complete this run):"
  else
    echo "▸ Needs your attention:"
  fi
  for rec in ${TO_FAIL[@]+"${TO_FAIL[@]}"}; do
    IFS="$FAIL_DELIM" read -r name result dir reason <<< "$rec"
    id=$(printf '%s' "$name" | grep -oE '^[0-9]+' || true)
    echo "    $name  [$result]"
    [ -n "$reason" ] && echo "      Why:   $reason"
    echo "      Where: $dir/$name"
    [ "$result" = "failed" ] && echo "      Log:   $LOG_DIR/log-work-${name%.md}-*.json"
    _print_decisions "$dir/$name" "      "
    case "$result" in
      failed|incomplete) echo "      → ./sprint.sh work ${id:-$name}   # resume it where it stopped" ;;
      budget) echo "      → ./sprint.sh work ${id:-$name}   # resume it (raise BUDGET_WORK, or split it with ./sprint.sh chat ${id:-$name})" ;;
      decision) echo "      → answer it under ## Decision, then ./sprint.sh ship --accept $(printf '%s' "$reason" | sed -nE 's/^held on #([0-9]+).*/\1/p')" ;;
      *) echo "      → ./sprint.sh chat ${id:-$name}   # rework or redefine with AI assistance" ;;
    esac
  done
  if [ -n "$filed" ]; then
    echo "    New problems filed to backlog/ this run:"
    printf '%s\n' "$filed" | sed 's/^/      /'
    echo "      → ./sprint.sh chat backlog   # look them over; plan or work them when ready"
  fi
  echo ""
}

_BACKLOG_AT_START="$(sprintbias_backlog_names)"

_model_args=();  [ -n "$MODEL" ] && _model_args=(--model "$MODEL")
# Budget rides only on a tier that can enforce a cap (sprintbias_budget_capable).
_budget_args=()
if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_WORK:-}" ]; then
  _budget_args=(--budget "$SPRINTBIAS_BUDGET_WORK")
fi

# The worker rules, one string for exec and emit (grounding first).
_TASK_RULES="$(sprintbias_policy build)

$(sprintbias_grounding_rule)

$(sprintbias_doc_sync_rule)

- Implement ## Done when (automated);
  prerequisites in done/, or proven in review/, are complete.

$(sprintbias_assume_rule)

- Done: check off items; ## Completed with '### Files changed' (one repo-relative
  path per product file changed)."

# The worker's session result (build.md ## Session result): REVIEW or DECISION.
_RESULT_RULE="$(sprintbias_result_contract 'REVIEW|DECISION')
DECISION: the summary is the question."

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

$_RESULT_RULE
PROMPT
}

# The prompt for a batch (_batch_from): the rules once, then each task's own
# Task file block, worked in order.
_batch_prompt() {
  local p
  printf 'You are executing %s small tasks from the project queue in this one session, one after another, in the order below.\nFinish each task (## Completed, its own proof line, review/) before you start the next; each task file is its own record. All of them are yours, though they sit in doing/.\n%s\n' "$#" "$(sprintbias_orient work)"
  for p; do printf '\nTask file: %s\n\nTASK:\n---\n%s\n---\n' "$p" "$(<"$p")"; done
  printf '\nRules:\n%s\n\n%s\n\n%s\n\n%s\n\nEnd the session with one result for the whole batch; each task file stays its own record.\n%s\n' \
    "$_TASK_RULES" "$(sprintbias_parallel_rule "$1")" "$(sprintbias_proof_rule)" "$(sprintbias_fast_rules)" "$_RESULT_RULE"
}

# ── Emit mode: hand the queue to the surrounding agent (work-emit.sh) ──
if [ "$AI_MODE" = "emit" ]; then
  source "$(dirname "${BASH_SOURCE[0]}")/work-emit.sh"
  _report_person
  exit 0
fi

# ── Run journal (exec only) ──────────────────────────────────────────
# One JSONL record of the queue; "run" (this pid) and "run_end" let sprintbias_run_live tell
# a live doing/ task from an abandoned one. Writing it never fails a run.
RUN_JOURNAL="${_SPRINTBIAS_RUN_JOURNAL:-$LOG_DIR/run-work-$(date +%Y%m%d-%H%M%S)-$$.jsonl}"
unset _SPRINTBIAS_RUN_JOURNAL
case "$RUN_JOURNAL" in /*) ;; *) RUN_JOURNAL="$PWD/$RUN_JOURNAL" ;; esac
_IN_PIPELINE="${_SPRINTBIAS_PIPELINE:-}"; unset _SPRINTBIAS_PIPELINE
if { : > "$RUN_JOURNAL"; } 2>/dev/null; then
  _SB_JOURNAL="$RUN_JOURNAL"; export SPRINTBIAS_RUN_JOURNAL="$RUN_JOURNAL"
else
  _SB_JOURNAL="-"; unset SPRINTBIAS_RUN_JOURNAL
fi

# Open the journal with the plan for this run (basenames, in launch order).
_journal_plan=""
for ((_ji = 0; _ji < COUNT; _ji++)); do
  _journal_plan="$_journal_plan ${TASK_FILES[$_ji]##*/}"
done
# Without --jobs, or with one task, the pool runs one job at a time and shows each step live.
_LIVE=0; _MODE=parallel; _RULE="━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ "$PARALLEL" -eq 0 ] || [ "$COUNT" -le 1 ]; then PARALLEL=0; _LIVE=1; _MODE=sequential; MAX_JOBS=1; fi

sprintbias_journal run pid "$$" count "$COUNT" parallel "$PARALLEL" jobs "$MAX_JOBS" \
  plan "${_journal_plan# }"
unset _journal_plan _ji
trap 'sprintbias_journal run_end; rm -f "$LOG_DIR"/.batch-*-$$ "$LOG_DIR"/.result-*-$$ "$LOG_DIR"/.post-land-*-$$.out
  [ "$(cut -d" " -f1 docs/tmp/run.lock 2>/dev/null)" = "$$" ] && rm -f docs/tmp/run.lock || true' EXIT

# _note_wait NAME REASON -> journal task_waiting (reason files or deps) the
# first time this run holds task NAME back; its task_started, or the run's
# end, ends the wait (sprintbias_run_cost).
_WAIT_NOTED=" "
_note_wait() {
  case "$_WAIT_NOTED" in *" $1 "*) return 0 ;; esac
  _WAIT_NOTED="$_WAIT_NOTED$1 "
  sprintbias_journal task_waiting task "$1" reason "$2"
}

# ── exec helpers (shared by sequential and parallel) ─────────────────

# _run_task NAME [DISPLAY] [LOG] [NUDGE] [STEP] -> the AI on a doing/ task into LOG (stream-json);
# DISPLAY=1 renders it live; past WORK_TIMEOUT it stops all it started and returns 124. The
# session ends at its first success result event (SPRINTBIAS_END_AT_RESULT). STEP names the session in the journal: worker (default), resume or repair.
_run_task() {
  local name="$1" display="${2:-0}" log="${3:-}" nudge="${4:-}" prompt
  [ -n "$log" ] || log="$(sprintbias_log_path work "$name")"
  local SPRINTBIAS_SESSION_STEP="${5:-worker}" SPRINTBIAS_SESSION_TASK="$name" SPRINTBIAS_SESSION_LOG="$log"
  local _SPRINTBIAS_HEARTBEAT_ON=1 SPRINTBIAS_END_AT_RESULT="$log" where
  where="$(_task_where "$name")"
  prompt="$(_task_prompt "${where:-$WORKING_DIR/$name}")"
  [ -n "$nudge" ] && prompt="$prompt

$nudge"
  local handoff
  handoff="$(sprintbias_handoff_steps work "${where:-$WORKING_DIR/$name}" "./sprint.sh work $(task_id "$name")")"
  local rc=0
  sprintbias_run_bounded "$SPRINTBIAS_WORK_TIMEOUT" "$(sprintbias_run_mark)" \
    _run_cli "$prompt" "$handoff" "$display" "$log" || rc=$?
  if [ "$rc" -eq 124 ] && [ "$SPRINTBIAS_WORK_TIMEOUT" -gt 0 ]; then
    echo "  ⚠ #$(task_id "$name") timed out (WORK_TIMEOUT ${SPRINTBIAS_WORK_TIMEOUT}s) and was stopped (log: $log)"
  fi
  return "$rc"
}

# One worker CLI call for _run_task: display=1 renders live progress through
# sprintbias_stream_filter; else the stream goes to LOG only.
_run_cli() {
  local prompt="$1" handoff="$2" display="$3" log="$4"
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

# The run's outcome from LOG (sprintbias_interpret_run): finished | max_turns
# | budget | no_start | error. A non-zero exit never reads as finished.
_run_outcome() {
  local rc="$1" log="$2" oc
  sprintbias_interpret_run "$log" "$rc" >/dev/null 2>&1 || true
  oc="${SPRINTBIAS_RUN_OUTCOME:-error}"
  [ "$rc" -ne 0 ] && [ "$oc" = "finished" ] && oc="error"
  printf '%s' "$oc"
}

# True when the worker's ## Outcome reads **Result**: decision (or an older `blocked`).
_worker_decision() {
  case "$(sprintbias_meta_value "$1" Result | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')" in
    decision|blocked) return 0 ;;
  esac
  return 1
}

_NUDGE="Your last run on this task ended without ## Completed or its JSON result. Finish it as
the rules above say; only a decision the person alone can make gets ## Outcome
**Result**: decision. End with the JSON result the rules above ask for."

# _result_of NAME -> NAME's last worker verdict this run (_take_result): REVIEW,
# DECISION, none; empty (an early end, a batch member) routes by its file.
_result_file() { printf '%s/.result-%s-%s' "$LOG_DIR" "${1%.md}" "$$"; }
_result_of() { cat "$(_result_file "$1")" 2>/dev/null || true; }

# _take_result NAME RC LOG — read NAME's solo session result in LOG with the
# shared reader, note it, and write the Markdown it implies when missing:
# REVIEW → ## Completed **Summary**, DECISION → the decision ## Outcome.
_take_result() {
  local name="$1" note cur v
  note="$(_result_file "$name")"; rm -f "$note"
  cur="$(_task_where "$name")"
  [ "$(_run_outcome "$2" "$3")" = finished ] && [ -n "$cur" ] && [ "$cur" != "$NEXT_DIR/$name" ] || return 0
  sprintbias_interpret_run "$3" >/dev/null 2>&1 || true
  sprintbias_session_result 'REVIEW|DECISION'
  v="${SPRINTBIAS_RESULT_VERDICT:-none}"; printf '%s\n' "$v" > "$note"
  [ "$v" = none ] && sprintbias_journal result_missing task "$name" folder "$(basename "$(dirname "$cur")")"
  [ "$cur" = "$WORKING_DIR/$name" ] || return 0
  if [ "$v" = REVIEW ] && ! grep -q '^## Completed' "$cur"; then
    printf '\n## Completed\n\n**Summary**: %s\n' "${SPRINTBIAS_RESULT_SUMMARY:-finished (no summary given)}" >> "$cur"
  elif [ "$v" = DECISION ] && ! _worker_decision "$cur"; then
    _stamp_outcome "$cur" decision "${SPRINTBIAS_RESULT_SUMMARY:-a decision only you can make (no question given)}"
  fi
}

# Work NAME (already in doing/) into LOG. A run that finished clean but left
# NAME in doing/ with no JSON result gets one inline resume with _NUDGE, in the
# same log. Returns the last run's exit code; the router reads its outcome.
_work_task() {
  local name="$1" display="$2" log="$3" rc=0
  _run_task "$name" "$display" "$log" || rc=$?
  _take_result "$name" "$rc" "$log"
  [ "$(_result_of "$name")" = none ] && [ -f "$WORKING_DIR/$name" ] || return "$rc"
  echo "  ↻ #$(task_id "$name") ended without its JSON result — resuming it once to finish."
  rc=0
  _run_task "$name" "$display" "$log" "$_NUDGE" resume || rc=$?
  _take_result "$name" "$rc" "$log"
  return "$rc"
}

# _member_needs_resume NAME RC LOG -> 0 when a batch member's session finished
# clean but left it in doing/ with no ## Completed and no decision Outcome (the
# batch's one result cannot route a member; its file does).
_member_needs_resume() {
  [ -f "$WORKING_DIR/$1" ] && ! grep -q '^## Completed' "$WORKING_DIR/$1" \
    && ! _worker_decision "$WORKING_DIR/$1" && [ "$(_run_outcome "$2" "$3")" = finished ]
}

# _work_batch DISPLAY LOG NAME... — one NAME is _work_task; more (a batch, in
# doing/) share one session into LOG, then a member that _member_needs_resume gets
# its one resume alone, in its own log, and its "RC LOG" goes to a scratch
# file (_batch_result). _BATCH_LAND=1 (the pool) runs each completed member's
# landing steps in the same job, so a batch holds one --jobs slot.
_work_batch() {
  local display="$1" log="$2" rc=0 n p mrc mlog
  shift 2
  [ $# -gt 1 ] || { _work_task "$1" "$display" "$log"; return; }
  local -a paths=()
  for n; do paths+=("$WORKING_DIR/$n"); done
  local SPRINTBIAS_SESSION_STEP=worker SPRINTBIAS_SESSION_TASK="$1" SPRINTBIAS_SESSION_LOG="$log"
  local _SPRINTBIAS_HEARTBEAT_ON=1 SPRINTBIAS_END_AT_RESULT="$log"
  sprintbias_run_bounded "$SPRINTBIAS_WORK_TIMEOUT" "$(sprintbias_run_mark)" _run_cli \
    "$(_batch_prompt "${paths[@]}")" "$(sprintbias_handoff_steps batch "${paths[*]}" "./sprint.sh work")" \
    "$display" "$log" || rc=$?
  for n; do
    mrc=$rc; mlog=$log; rm -f "$(_result_file "$n")"
    if _member_needs_resume "$n" "$rc" "$log"; then
      echo "  ↻ #$(task_id "$n") ended without '## Completed' — resuming it once, alone."
      mrc=0; mlog="$(sprintbias_log_path work "$n")"
      _run_task "$n" "$display" "$mlog" "$_NUDGE" resume || mrc=$?
      _take_result "$n" "$mrc" "$mlog"
    fi
    printf '%s %s\n' "$mrc" "$mlog" > "$LOG_DIR/.batch-${n%.md}-$$"
  done
  [ "${_BATCH_LAND:-0}" = 1 ] || return "$rc"
  for n; do
    _batch_result "$n" "$rc" "$log" keep
    _run_completed "$n" || continue
    p="$LOG_DIR/.post-land-${n%.md}-$$.out"
    if [ "${_LIVE:-0}" -eq 1 ]; then _post_land "$n" "$(_run_outcome "$_BRC" "$_BLOG")" "$_BLOG" || true
    else _post_land "$n" "$(_run_outcome "$_BRC" "$_BLOG")" "$_BLOG" > "$p" 2>&1 || true; fi
  done
  return "$rc"
}

# _batch_result NAME RC LOG [keep] -> _BRC, _BLOG: NAME's exit code and log
# from _work_batch, else RC and LOG; keep leaves the scratch file.
_batch_result() {
  local f="$LOG_DIR/.batch-${1%.md}-$$"
  _BRC="$2"; _BLOG="$3"
  [ -f "$f" ] && read -r _BRC _BLOG < "$f"
  [ -n "${4:-}" ] || rm -f "$f"
}

# ── Landing steps ───────────────────────────────────────────────────
# _post_land runs proof, checks, breaker (checks first, so the breaker attacks rule-clean code).
# _step: a time limit (BREAK_TIMEOUT), a log, one result line; returns 0 pass, 1 findings,
# 2 skipped (last line says why); no step moves the file or fails the queue.
_step() {
  local label="$1" name="$2" fn="$3" why="${4:-}" log out rc=0 limit secs detail
  _STEP_RESULT=skipped
  if [ -z "$fn" ]; then
    _step_line "·" "$label" skipped "$why"
    return 0
  fi
  log="$(sprintbias_log_path "$(printf '%s' "$label" | tr '[:upper:]' '[:lower:]')" "$name")"
  out="$log.result"
  local SPRINTBIAS_SESSION_STEP SPRINTBIAS_SESSION_TASK="$name" SPRINTBIAS_SESSION_LOG="$log"
  SPRINTBIAS_SESSION_STEP="$(printf '%s' "$label" | tr '[:upper:]' '[:lower:]')"
  secs="${SPRINTBIAS_BREAK_TIMEOUT:-2400}"; limit="$secs"
  # The breaker bounds itself at the same limit and writes its not-run line
  # then; the margin lets it.
  [ "$label" = Breaker ] && [ "$limit" -gt 0 ] && limit=$((limit + 30))
  echo "  ▸ $label: running (log: $log)"
  sprintbias_run_bounded "$limit" - "$fn" "$name" "$log" > "$out" 2>> "$log" || rc=$?
  detail="$(grep -v '^[[:space:]]*$' "$out" 2>/dev/null | tail -n 1 | sed 's/^[[:space:]]*//' || true)"
  case "$rc" in
    0) _STEP_RESULT=pass; _step_line "✓" "$label" pass "${detail:-done}" ;;
    1) _STEP_RESULT=findings; _step_line "⚠" "$label" findings "${detail:-see $log}" ;;
    2) _step_line "·" "$label" skipped "${detail:-did not finish} (log: $log)" ;;
    124) _step_line "·" "$label" skipped "timed out after ${secs}s and was stopped (log: $log)" ;;
    *) _step_line "·" "$label" skipped "did not finish (exit $rc; log: $log)" ;;
  esac
  # A step's notes (every line before its last) follow its result line.
  grep -v '^[[:space:]]*$' "$out" 2>/dev/null | sed '$d' | sed 's/^[[:space:]]*/    /' || true
  rm -f "$out"
  return 0
}

# One result line, on stdout and in the landing report when one is open.
_step_line() {
  local line="  $1 $2: $3 — $4"
  echo "$line"
}

# The steps. Each takes NAME LOG, sends its tool's output to LOG, prints what
# it found as its last line (any notes before it), and returns 0 (pass), 1
# (findings) or 2 (did not finish).
_step_proof() {
  bash "$PROOF_SCRIPT" "$(task_id "$1")" < /dev/null >> "$2" 2>&1 || true
  grep -v '^[[:space:]]*$' "$2" | tail -n 1
  sprintbias_has_proof "$(_task_where "$1")"
}
_step_checks() {
  local st="$LOG_DIR/checks-fail-$1"
  rm -f "$st" "$st.report"
  if sprintbias_run_checks "$_CHECKS_LIST" >> "$2" 2>&1; then
    echo "$SPRINTBIAS_CHECKS_N passed"
    return 0
  fi
  printf '%s' "$SPRINTBIAS_CHECKS_FAILED" > "$st"
  printf '%s' "$SPRINTBIAS_CHECKS_REPORT" > "$st.report"
  printf '%s\n' "$SPRINTBIAS_CHECKS_REPORT" >> "$2"
  echo "$(printf '%s' "$SPRINTBIAS_CHECKS_FAILED" | grep -c .) of $SPRINTBIAS_CHECKS_N failing"
  return 1
}
_step_breaker() {
  local file b rc=0
  file="$(_task_where "$1")"
  sprintbias_break_run "$file" "$2" || rc=$?
  case "$rc" in
    0) ;;
    124) return 124 ;;
    *) echo "did not finish (exit $rc)"; return 2 ;;
  esac
  b="$(sprintbias_break_line "$file")"
  echo "${b:-no **Breaker**: line written}"
  case "$b" in *" 0 filed"*|*"nothing broke"*|"") return 0 ;; *filed*) return 1 ;; esac
}
_checks_nudge() {
  printf "The project's checks fail on your finished change:
%s
Fix the code so each check passes, and keep ## Completed current. Never change
a Check: line: policy docs are governing sources, so a check you believe is
wrong goes under ### Doc follow-ups." "$(cat "$LOG_DIR/checks-fail-$1.report" 2>/dev/null)"
}

# _post_land NAME OUTCOME LOG — the landing steps, run as a job (it sets no
# counters). A failing check resumes the worker (LOG) for up to two repair
# rounds; an early end with no proof runs nothing after the proof.
_post_land() {
  local name="$1" outcome="${2:-finished}" log="${3:-}" file round=0
  [ -f "$log" ] || log="$(sprintbias_log_path work "$name")"
  file="$(_task_where "$name")"
  if sprintbias_has_proof "$file"; then _step Proof "$name" "" "the worker proved it"
  elif [ -f "$PROOF_SCRIPT" ]; then _step Proof "$name" _step_proof
  else _step Proof "$name" "" "proof.sh not found"; fi
  _early_unproven "$name" "$outcome" && return 0
  if [ -z "$_CHECKS_LIST" ]; then
    _step Checks "$name" "" "no Check: lines in the policy docs"
  else
    while _step Checks "$name" _step_checks; [ "$_STEP_RESULT" = findings ] && [ "$round" -lt 2 ]; do
      round=$((round + 1))
      echo "  ↻ Checks: repair round $round of 2:"
      head -n 12 "$LOG_DIR/checks-fail-$name.report" 2>/dev/null | sed 's/^/    /' || true
      _run_task "$name" 0 "$log" "$(_checks_nudge "$name")" repair || true
    done
    [ "$_STEP_RESULT" = findings ] && [ "$round" -ge 2 ] \
      && echo "    still failing after 2 repair rounds: a fix task is filed as it lands"
  fi
  file="$(_task_where "$name")"
  if [ "$RUN_BREAK" -eq 0 ]; then _step Breaker "$name" "" "off (--no-break or BREAK=off)"
  elif _break_this "$file"; then _step Breaker "$name" _step_breaker
  else _step Breaker "$name" "" "a plan member: polish breaks the plan once every member lands"; fi
  return 0
}

# True when the per-task breaker runs on FILE this session: BREAK=on, or
# BREAK=plan and FILE is in no open plan (no plan-wide pass will reach it).
_break_this() {
  [ "$RUN_BREAK" -eq 1 ] && sprintbias_break_task "$1"
}

# File what the checks left for NAME, now in review/: per failing rule, reuse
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
    for f in docs/tasks/backlog/*.md "$NEXT_DIR"/*.md "$WORKING_DIR"/*.md "$REVIEW_DIR"/*.md; do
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
  echo "  ✗ **Checks:** failing — $nums (ship holds #$(task_id "$name") until they pass)"
  return 0
}

# Where NAME sits now: its doing/, review/ or next/ path, or nothing.
_task_where() {
  if   [ -f "$WORKING_DIR/$1" ]; then printf '%s' "$WORKING_DIR/$1"
  elif [ -f "$REVIEW_DIR/$1" ];  then printf '%s' "$REVIEW_DIR/$1"
  elif [ -f "$NEXT_DIR/$1" ];    then printf '%s' "$NEXT_DIR/$1"
  fi
}

# ── Follow-ons ──────────────────────────────────────────────────────
# A follow-on is a task filed this run with **Parent**: the worker's id; work names it, and
# in a plan run a **Status: READY** one in the run's plan joins the run (backlog/ → next/).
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

# _take_follow_ons NAME -> say each follow-on NAME's run filed; fill _JOIN with
# those that join this run (added to the plan's members when missing).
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
      # A follow-on is gated here, as every path into next/ is, so it joins
      # this run instead of waiting for the next one. A person's step stays.
      if [ "$(sprintbias_meta_value "$f" Owner | tr -d '[:space:]')" = "human" ]; then
        echo "  ↳ #$id continued as #$m (a person's step: left in ${f%/*}/)"
        sprintbias_journal follow_on task "$n" parent "$id" joined no reason person
        continue
      fi
      echo "  ↳ #$id continued as #$m — gating it to join this run…"
      sprintbias_promote_to_sprint "$f" work || true
      sprintbias_promote_summary "$n"
      if [ "${SPRINTBIAS_GATE_VERDICT:-}" != "READY" ]; then
        sprintbias_journal follow_on task "$n" parent "$id" joined no \
          reason "gate-${SPRINTBIAS_GATE_VERDICT:-failed}"
        continue
      fi
      f="$NEXT_DIR/$n"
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
      sprintbias_journal follow_on task "$n" parent "$id" joined yes
    else
      where="waits in next/ for the next ./sprint.sh work"
      [ -n "$PLAN_ID" ] && where="plan ${plan:-none}, not this run's: $where"
      echo "  ↳ #$id continued as #$m ($where)"
      sprintbias_journal follow_on task "$n" parent "$id" joined no
    fi
  done <<FEOF
$(_follow_ons "$1")
FEOF
  return 0
}

# True when the run finished NAME: ## Completed, in doing/ or in review/ (the
# worker moved it), however its session ended. In doing/, a solo session's
# JSON result decides (_result_of): only REVIEW lands. A session that did not
# end clean (_clean_end) lands only once proven (_early_unproven).
_run_completed() {
  local cur v
  cur="$(_task_where "$1")"
  [ -n "$cur" ] && [ "$cur" != "$NEXT_DIR/$1" ] \
    && grep -q '^## Completed' "$cur" || return 1
  [ "$cur" = "$WORKING_DIR/$1" ] || return 0
  v="$(_result_of "$1")"
  [ -z "$v" ] || [ "$v" = REVIEW ]
}

# True when OUTCOME (_run_outcome) is a clean end of the session: finished, or
# budget when the cap hit after the write-up.
_clean_end() { case "$1" in finished|budget) return 0 ;; esac; return 1; }

# How a session that did not end clean ended, in words a person reads:
# exit 124 is the time limit, 130/137/143 a signal, any other code a crash.
_ended_kind() {
  case "$1" in
    124) if [ "${SPRINTBIAS_WORK_TIMEOUT:-0}" -gt 0 ]; then
           printf 'timed out (WORK_TIMEOUT %ss)' "$SPRINTBIAS_WORK_TIMEOUT"
         else printf 'timed out'; fi ;;
    130|137|143) printf 'stopped (signal)' ;;
    0) printf 'ended %s' "${2:-early}" ;;
    *) printf 'crashed (exit %s)' "$1" ;;
  esac
}

# True when NAME's session did not end clean (OUTCOME) and it sits in doing/
# with no Proof line: it stays out of review/ (_fail_unproven).
_early_unproven() {
  _clean_end "$2" && return 1
  [ -f "$WORKING_DIR/$1" ] && ! sprintbias_has_proof "$WORKING_DIR/$1"
}

# Hold NAME in doing/ after an early end whose **Tests** failed: stamp failed,
# stop the queue, point at the resume.
_fail_unproven() {
  local name="$1" rc="$2" outcome="$3" log="${4:-}" cur id kind cmd why
  cur="$WORKING_DIR/$name"; id="$(task_id "$name")"
  kind="$(_ended_kind "$rc" "$outcome")"
  cmd="$(grep -E '· proof failed: .* · exit [0-9]+' "$cur" | tail -n 1 \
    | sed -E 's/.*· proof failed: (.*) · exit [0-9]+.*/\1/')"
  why="session ended $kind; $_UNPROVEN_WHY: ${cmd:-none ran}"
  _stamp_outcome "$cur" failed "$why${log:+ — see $log}"
  FAILED=$((FAILED + 1))
  _note_fail "$name" failed "$WORKING_DIR" "$why"
  HARD_FAIL=1
  sprintbias_journal crashed task "$name" outcome "$outcome" rc "$rc" reason unproven
  echo "  ✗ Stopped: session ended $kind and #$id's **Tests** failed: ${cmd:-none ran}."
  echo "    Left in $WORKING_DIR/$name (## Outcome stamped: failed; output in its ## Test log)."
  echo "    Resume: ./sprint.sh work $id"
}

# Land a task once _post_land has run: doing/ → review/ (one already in
# review/ stays), count it and read its landing report. Anything else goes
# back through _route_result. An early end lands with a **Result**: review
# note, or, unproven in doing/, stays there failed (_fail_unproven).
_land_completed() {
  local name="$1" outcome="${2:-finished}" rc="${3:-0}" log="${4:-}" cur note="" jn=""
  cur="$(_task_where "$name")"
  if _early_unproven "$name" "$outcome"; then
    _fail_unproven "$name" "$rc" "$outcome" "$log"; return 0
  elif [ "$cur" = "$REVIEW_DIR/$name" ]; then
    note=" (moved there during the run)"; jn=already-promoted
  elif [ "$cur" = "$WORKING_DIR/$name" ]; then
    # A stale failure stamp from a prior attempt must not ride into review/.
    _strip_outcome "$cur"
    move_file "$cur" "$REVIEW_DIR/$name"
  else
    _route_result "$name" "$rc" "$outcome" "$log"; return 0
  fi
  cur="$REVIEW_DIR/$name"
  COMPLETED=$((COMPLETED + 1))
  _note_review "$name"
  sprintbias_journal routed task "$name" dest review outcome "$outcome" ${jn:+note "$jn"}
  echo "  ✓ Complete → $cur$note"
  sprintbias_tidy_task "$cur"
  # Landed means review/ plus a proof line; without one it releases nothing.
  if sprintbias_has_proof "$cur"; then
    sprintbias_journal task_landed task "$name" folder review \
      proof "$(sprintbias_meta_value "$cur" Proof | head -n 1)"
  else
    echo "    No **Proof**: line — $SPRINTBIAS_UNPROVEN_LABEL; its dependents wait."
  fi
  echo "    Requires human review → $(_close_cmd "$cur")"
  _land_check_fail "$name"
  _note_early_end "$name" "$rc" "$outcome"
  return 0
}

# On a task that landed in review/ after its session ended early: one
# ## Outcome note naming how it ended.
_note_early_end() {
  _clean_end "$3" && return 0
  _stamp_outcome "$REVIEW_DIR/$1" review "session ended $(_ended_kind "$2" "$3")"
  echo "    Note: session ended $(_ended_kind "$2" "$3") after writing ## Completed (## Outcome: review)."
}

# Route a finished task by its run's OUTCOME (_run_outcome), its JSON result
# (_take_result wrote the Markdown it implies) and its file.
# Args: name  exit_code  outcome  [log]
#   REVIEW, or ## Completed (or in review/) → _land_completed
#   finished + DECISION (decision Outcome)  → next/, held on the person's
#                                        decision task (its Reason is the question)
#   finished, no result after one resume → doing/, stamped incomplete
#   budget                             → next/, stamped budget; the next run resumes it
#   error | no_start | max_turns       → doing/, stamped failed; queue stops
# Every branch returns 0 and reads the file's current place first.
_route_result() {
  local name="$1" rc="$2" outcome="${3:-error}" cur="" id why did
  local log="${4:-docs/tmp/log-work-${name%.md}-*.json}"
  id="$(task_id "$name")"
  cur="$(_task_where "$name")"

  # Completed this run (its landing steps ran first), or landed in review/ by
  # the worker or a resumed run: trust that state and never re-move it.
  if _run_completed "$name" || [ "$cur" = "$REVIEW_DIR/$name" ]; then
    _land_completed "$name" "$outcome" "$rc" "$log"
    return 0
  fi

  # Already back in next/ (the worker or a prior pass returned it): leave it.
  if [ "$cur" = "$NEXT_DIR/$name" ]; then
    INCOMPLETE=$((INCOMPLETE + 1))
    _note_fail "$name" incomplete "$NEXT_DIR" "returned to next/ during the run (see ## Outcome)"
    sprintbias_journal routed task "$name" dest next outcome "$outcome" note already-returned
    echo "  ⚠ Already in $NEXT_DIR/$name — left in place."
    return 0
  fi

  # Gone from every lifecycle folder we track. Never fabricate a move onto a
  # missing path (that is what crashed the queue) — state it and move on.
  if [ -z "$cur" ]; then
    FAILED=$((FAILED + 1))
    _note_fail "$name" failed "$WORKING_DIR" \
      "task file not found in doing/, review/, or next/ after the run"
    sprintbias_journal routed task "$name" dest missing outcome "$outcome" rc "$rc"
    echo "  ✗ $name not found in doing/, review/, or next/ after the run — cannot route."
    echo "    Log: $log"
    return 0
  fi

  # Normal case: the file is still in doing/ and the run did not complete it.
  case "$outcome" in
    finished)
      if [ "$(_result_of "$name")" != none ] && _worker_decision "$cur"; then
        # The worker met a decision only the person can make and wrote its
        # own ## Outcome (sprintbias_proof_rule): file the question as their
        # decision task, hold this one on it, and return it to next/.
        why="$(sprintbias_meta_value "$cur" Reason | head -1)"
        did="$(sprintbias_hold_on_decision "$cur" "$why")" || did=""
        move_file "$cur" "$NEXT_DIR/$name"
        INCOMPLETE=$((INCOMPLETE + 1))
        _note_fail "$name" decision "$NEXT_DIR" "held on #${did:-?}: ${why:-a decision only you can make (see ## Outcome)}"
        sprintbias_journal routed task "$name" dest next outcome "$outcome" reason decision decision "$did"
        echo "  ⊘ Held on your decision — ${why:-see ## Outcome}"
        echo "    → Returned to $NEXT_DIR/$name; your decision task is #${did:-?} (answer it, then ./sprint.sh ship --accept ${did:-<id>})"
      else
        # Ran clean twice (the run, then one nudge) and still ended with no
        # JSON result (or, a batch member, no ## Completed). Stamp only what
        # we observed and keep it resumable.
        did="no '## Completed' section"; [ "$(_result_of "$name")" = none ] && did="no JSON result"
        why="run ended with $did, after one resume"
        _stamp_outcome "$cur" incomplete "$why"
        INCOMPLETE=$((INCOMPLETE + 1))
        _note_fail "$name" incomplete "$WORKING_DIR" "$why"
        sprintbias_journal routed task "$name" dest doing outcome "$outcome" reason incomplete
        echo "  ⚠ Incomplete — $did, even after one resume."
        echo "    Left in $WORKING_DIR/$name (## Outcome stamped: incomplete)."
        echo "    Resume: ./sprint.sh work $id"
      fi
      ;;
    budget)
      # The run spent its cap: back to next/, stamped budget, so the next
      # work resumes it (a bigger cap, or a smaller task, finishes it sooner).
      if [ -n "${SPRINTBIAS_BUDGET_WORK:-}" ]; then
        why="hit the \$${SPRINTBIAS_BUDGET_WORK} cap: raise BUDGET_WORK or split the task"
      else
        why="hit its budget cap: raise BUDGET_WORK or split the task"
      fi
      _stamp_outcome "$cur" budget "$why"
      move_file "$cur" "$NEXT_DIR/$name"
      INCOMPLETE=$((INCOMPLETE + 1))
      _note_fail "$name" budget "$NEXT_DIR" "$why"
      sprintbias_journal routed task "$name" dest next outcome "$outcome" reason budget
      echo "  ⚠ Budget spent — $why"
      echo "    → Returned to $NEXT_DIR/$name (## Outcome stamped: budget); the next work resumes it"
      ;;
    *)
      # A tool stop (crash, no start, turn cap, WORK_TIMEOUT): leave it in
      # doing/ stamped failed, stop the queue; the next run resumes it.
      why="run ended $outcome (exit $rc)"
      [ "$rc" -eq 124 ] && why="$(_ended_kind "$rc" "$outcome")"
      _stamp_outcome "$cur" failed "$why — see $log"
      FAILED=$((FAILED + 1))
      _note_fail "$name" failed "$WORKING_DIR" "$why"
      HARD_FAIL=1
      sprintbias_journal crashed task "$name" outcome "$outcome" rc "$rc" log "$log"
      echo "  ✗ Stopped: $why — a tool failure, not a bad task."
      echo "    Left in $WORKING_DIR/$name (## Outcome stamped: failed)."
      echo "    Resume: ./sprint.sh work $id"
      echo "    Log: $log"
      ;;
  esac
  return 0
}

# _is_runnable FILE -> 0 when every dependency has landed (review/ + proof),
# is in done/, or was never a real task. Read from disk each call, so a
# dependent releases the moment its prerequisite lands.
_is_runnable() { [ -z "$(sprintbias_unmet_deps "$1")" ]; }

# Batches: small tasks that share a file run in one worker session
# (_work_batch); landing and routing stay per task. At most 4 (BATCH_MAX), so
# a session never needs a handoff; formed at launch from runnable tasks, so a
# member's prerequisite is never a fellow member.
BATCH_MAX=4
# _batchable FILE -> 0 for **Size**: small, still queued (a resume in doing/
# runs alone), runnable now, with a **Touching:** line.
_batchable() {
  [ -f "$1" ] && [ "${1%/*}" != "$WORKING_DIR" ] || return 1
  [ "$(sprintbias_meta_value "$1" Size | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')" = small ] \
    && _is_runnable "$1" && [ -n "$(_declared_files "$1")" ]
}
# _batch_from IDX OPEN_FN -> _BATCH: up to BATCH_MAX-1 later indexes, free to
# start (OPEN_FN J) and _batchable, sharing a file with _batchable task IDX.
_batch_from() {
  local i="$1" open="$2" j lf
  _BATCH=()
  _batchable "${TASK_FILES[$i]}" || return 0
  lf="$(_declared_files "${TASK_FILES[$i]}")"
  for ((j = i + 1; j < ${#TASK_FILES[@]}; j++)); do
    [ $((${#_BATCH[@]} + 1)) -lt "$BATCH_MAX" ] && [ $((LAUNCHED + ${#_BATCH[@]} + 1)) -lt "$COUNT" ] || break
    "$open" "$j" && _batchable "${TASK_FILES[$j]}" \
      && sprintbias_files_overlap "$lf" "$(_declared_files "${TASK_FILES[$j]}")" >/dev/null && _BATCH+=("$j")
  done
  return 0
}
# _batch_key IDX... -> the batch's journal key, its ids joined by +.
_batch_key() {
  local k out=""
  for k; do out="${out:+$out+}$(task_id "${TASK_FILES[$k]}")"; done
  printf '%s' "$out"
}

# _left_queue FILE -> 0 (and says so) when a queued file left next/ mid-run.
_left_queue() {
  [ -f "$1" ] && return 1
  local name="${1##*/}" now
  now="$(ls docs/tasks/*/"$name" 2>/dev/null | head -1)"
  echo "  ↷ #$(task_id "$name") left the queue${now:+ (now in ${now%/*}/)}; skipped"
  sprintbias_journal skipped task "$name" reason left-queue
  return 0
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

# A task starting a new pass may carry its earlier pass's Proof line, which
# proves old code: drop it (outside fences, after ## Completed). Notes on stderr.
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

# Print the never-launched tasks given: dependency holds (with each prereq's
# stage and action) apart from those left by the launch cap.
_report_held() {
  local f unmet _held_dep=() _held_cap=() _held_unproven=() id stage clause
  _PREREQ_ADVICE=(); _seen_advice=" "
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
        _advise_dep "$id" "$stage" "$(sprintbias_task_path "$id" 2>/dev/null || true)" && continue
        [ "$stage" = review ] && _held_unproven+=("$id")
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
  _print_advice
  if [ ${#_held_cap[@]} -gt 0 ]; then
    echo "▸ ${#_held_cap[@]} runnable task(s) not started — launch cap reached. Run again to continue."
    echo ""
  fi
}

# ── Stalled doing/ recovery (mid-run) ──────────────────────────────
# Once a minute, a doing/ task in this run's scope (plan N, work N's chain,
# else all) that reads stalled is resumed in place once; one with ## Completed
# moves on to review/; one that stalls again is stamped failed; a **Crew**
# claim is named, never resumed. _SPRINTBIAS_STALL_EVERY is for the tests.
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

# _stall_check " NAME … " -> handle stalled doing/ tasks other than NAMES;
# fills _STALL_NEW with the paths to resume.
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
    case "$_RUN_HOLD" in *" $n "*) continue ;; esac
    sprintbias_is_human_task "$f" && continue
    sprintbias_task_stalled "$f" "" "$$" || continue
    crew="$(sprintbias_meta_value "$f" Crew | tr -d '[:space:]')"
    if [ -n "$crew" ] && [ "$crew" != "none" ]; then
      case "$_STALL_NOTED" in *" $n "*) continue ;; esac
      _STALL_NOTED="$_STALL_NOTED$n "
      plan="$(sprintbias_meta_value "$f" Plan | tr -d '[:space:]')"
      case "$plan" in ""|none|*[!0-9]*) plan="${PLAN_ID:-}" ;; esac
      if [ -n "$plan" ]; then
        echo "  ▸ #$id stalled (crew: $crew) — left to the crew; ./sprint.sh plan check $plan"
      else
        echo "  ▸ #$id stalled (crew: $crew) — left to the crew; ./sprint.sh status $id"
      fi
      continue
    fi
    if _done_in_doing "$f"; then
      _route_done "$f" "  ✓ #$id stalled with ## Completed → $REVIEW_DIR/"
      sprintbias_journal routed task "$n" dest review reason stalled-complete
      sprintbias_has_proof "$REVIEW_DIR/$n" && sprintbias_journal task_landed task "$n" \
        folder review proof "$(sprintbias_meta_value "$REVIEW_DIR/$n" Proof | head -n 1)"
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
        sprintbias_journal routed task "$n" dest doing reason stalled-twice
        echo "  ✗ #$id stalled twice — left in $WORKING_DIR/ (## Outcome stamped: failed)"
        continue ;;
    esac
    _STALL_RESUMED="$_STALL_RESUMED$n "
    sprintbias_journal stall_resumed task "$n" age "$_sb_stall_age"
    echo "  ↻ #$id stalled (no live run, untouched ${_sb_stall_age}m) — resuming"
    _STALL_NEW+=("$f")
  done
  COUNT=$((COUNT + ${#_STALL_NEW[@]}))
}

# ── Queue runner ───────────────────────────────────────────────────
# One dependency-aware job pool runs every queue (_LIVE: one job, each step shown live).
# A task launches once its prerequisites land, in _rank_tasks order; its landing steps
# run as a job holding the slot; tasks sharing **Touching:** files never run at once.
NTASK=${#TASK_FILES[@]}
STATE=(); PIDS=()                       # STATE[i]: 0 pending, 1 running, 3 post-landing, 2 done
LOGS=(); STARTS=(); OUTCOMES=(); RCS=()  # each task's live log, launch time, run outcome, exit code
POST_OUT=(); WAIT_NOTE=()               # post-landing output file; last shared path noted
SLOTS=()                                # each job's SPRINTBIAS_SLOT (_free_slot)
MARKS=()                                # each live job's run mark (sprintbias_run_mark)
BATCHOF=()                              # a batch member's lead index (_work_batch), else -1
# _pool_add FILE -> a pending pool entry (a follow-on or a stalled resume).
_pool_add() {
  TASK_FILES+=("$1"); STATE+=(0); PIDS+=(0); LOGS+=(""); STARTS+=(0); SLOTS+=(0)
  OUTCOMES+=(""); RCS+=(0); POST_OUT+=(""); WAIT_NOTE+=(""); BATCHOF+=(-1); NTASK=$((NTASK + 1))
}
for ((i=0; i<NTASK; i++)); do
  STATE+=(0); PIDS+=(0); LOGS+=(""); STARTS+=(0); OUTCOMES+=(""); RCS+=(0); POST_OUT+=(""); WAIT_NOTE+=(""); SLOTS+=(0); BATCHOF+=(-1)
done

# _free_slot -> the lowest SPRINTBIAS_SLOT no live job holds (worker, landing
# job and audit share one), so a --jobs N run uses only 1 to N.
# - Decided: slots count per run, in memory, because a pool shared across
#   runs and crew members' slots are #597's.
_free_slot() {
  local s k used
  for ((s=1; ; s++)); do
    used=0
    for ((k=0; k<NTASK; k++)); do
      case "${STATE[$k]}" in 1|3) [ "${SLOTS[$k]}" -eq "$s" ] && { used=1; break; } ;; esac
    done
    [ "$used" -eq 0 ] && { echo "$s"; return 0; }
  done
}
# Every SPRINTBIAS_PROGRESS_SECS (default 60; 0 = off) the pulse prints each
# session's new log lines in plain words (sprintbias_stream_filter); five
# quiet pulses print "working", and landing steps say so once.
_PROGRESS_SECS="${SPRINTBIAS_PROGRESS_SECS:-60}"; [ "$_LIVE" -eq 0 ] || _PROGRESS_SECS=0
_next_progress=$((SECONDS + _PROGRESS_SECS))
_QUIET_SECS=$((_PROGRESS_SECS * 5))
_PULSE_OFF="$LOG_DIR/.work-pulse-$$"
_pulse_py=0; command -v python3 >/dev/null 2>&1 && _pulse_py=1
OFFS=(); SAID_AT=(); SHOWN_AT=(); LAND_SAID=()

# Wake pipe: each job writes a line on fd 9 as it exits (an EXIT trap in a
# ( ) subshell); without mkfifo the poll sleeps 1 s.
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
  local n=0 k
  if [ "$_wake_on" -eq 1 ]; then
    _in_read=1; read -r -t "$1" -u 9 _ 2>/dev/null || n=1; _in_read=0
    [ "$_interrupted" -eq 1 ] && _par_interrupt
    [ "$n" = 1 ] && return 0
    for ((n=0; n<40; n++)); do
      for ((k=0; k<NTASK; k++)); do
        case "${STATE[$k]}" in 1|3) kill -0 "${PIDS[$k]}" 2>/dev/null || return 0 ;; esac
      done
      sleep 0.05
    done
  else
    sleep 1
  fi
}

# Ctrl-C/TERM: stop every job and audit with what it started; running tasks
# stay in doing/, pending ones in next/. While the loop waits in _wait_wake's
# `read -t`, the trap only sets a flag and the read's return runs the stop:
# bash 3.2's read timeout would otherwise cut the stop off partway, before
# its KILL pass.
_in_read=0; _interrupted=0
# shellcheck disable=SC2154
_par_interrupt() {
  local i _stop=""
  trap '' INT TERM
  echo ""; echo "▸ Interrupted — killing background tasks..."
  for ((i=0; i<NTASK; i++)); do
    case "${STATE[$i]}" in 1|3) [ "${PIDS[$i]}" -ne 0 ] && _stop="$_stop ${PIDS[$i]} ${MARKS[$i]:-}" ;; esac
  done
  # shellcheck disable=SC2086
  sprintbias_kill_marked $_stop || true
  wait 2>/dev/null || true
  for ((i=0; i<NTASK; i++)); do [ -n "${POST_OUT[$i]}" ] && rm -f "${POST_OUT[$i]}"; done
  rm -f "$_WAKE"
  echo "▸ In-progress tasks left in $WORKING_DIR/ (the next ./sprint.sh work resumes them); pending tasks remain in $NEXT_DIR/"
  exit 130
}
trap 'if [ "$_in_read" -eq 1 ]; then _interrupted=1; else _par_interrupt; fi' INT TERM

LAUNCHED=0; RUNNING=0

# _waits_on_post_land FILE -> 0 while a dependency still runs or lands in
# this pool (a worker may move its own file to review/ while it runs).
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

# _overlaps_running IDX -> 0 when task IDX and a running or post-landing task
# change the same file, or one changes a file the other uses; prints "<shares|
# uses|changes> <id> <path>". Read fresh: a worker adds its lines once it starts.
_overlaps_running() {
  local mt mu k cur ct id hit
  mt="$(_declared_files "${TASK_FILES[$1]}")"; mu="$(_uses_files "${TASK_FILES[$1]}")"
  [ -n "$mt$mu" ] || return 1
  for ((k=0; k<NTASK; k++)); do
    case "${STATE[$k]}" in 1|3) ;; *) continue ;; esac
    cur="$(_task_where "${TASK_FILES[$k]##*/}")"
    [ -n "$cur" ] || continue
    ct="$(_declared_files "$cur")"; id="$(task_id "$cur")"
    if hit="$(sprintbias_files_overlap "$mt" "$ct")"; then printf 'shares %s %s' "$id" "$hit"; return 0; fi
    if hit="$(sprintbias_files_overlap "$mu" "$ct")"; then printf 'uses %s %s' "$id" "$hit"; return 0; fi
    if hit="$(sprintbias_files_overlap "$mt" "$(_uses_files "$cur")")"; then printf 'changes %s %s' "$id" "$hit"; return 0; fi
  done
  return 1
}

# Launch runnable tasks in launch order while a slot and the cap remain; one
# sharing files with a running task, or changing or using a file it uses or
# changes, waits (said once per file and reason).
_try_launch() {
  local idx j name hit why rid rpath
  while [ "$RUNNING" -lt "$MAX_JOBS" ] && [ "$LAUNCHED" -lt "$COUNT" ] && [ "$HARD_FAIL" -eq 0 ]; do
    idx=-1
    for ((j=0; j<NTASK; j++)); do
      [ "${STATE[$j]}" -eq 0 ] || continue
      if _left_queue "${TASK_FILES[$j]}"; then
        STATE[$j]=2; LAUNCHED=$((LAUNCHED + 1)); continue
      fi
      _is_runnable "${TASK_FILES[$j]}" || { _note_wait "${TASK_FILES[$j]##*/}" deps; continue; }
      _waits_on_post_land "${TASK_FILES[$j]}" && { _note_wait "${TASK_FILES[$j]##*/}" deps; continue; }
      if hit="$(_overlaps_running "$j")"; then
        _note_wait "${TASK_FILES[$j]##*/}" files
        read -r why rid rpath <<<"$hit"
        if [ "${WAIT_NOTE[$j]}" != "$why $rpath" ]; then
          WAIT_NOTE[$j]="$why $rpath"
          case "$why" in shares) why="shares $rpath with running #$rid" ;; uses) why="uses $rpath, which running #$rid changes" ;;
            *) why="changes $rpath, which running #$rid uses" ;; esac
          echo "  ⏸ #$(task_id "${TASK_FILES[$j]}") waits: $why"
        fi
        continue
      fi
      idx=$j; break
    done
    [ "$idx" -lt 0 ] && break          # nothing runnable right now
    _batch_from "$idx" _pool_open
    local -a mem=("$idx" ${_BATCH[@]+"${_BATCH[@]}"}) names=()
    local bkey="" k slot mark log=""
    [ ${#mem[@]} -gt 1 ] && bkey="$(_batch_key "${mem[@]}")"
    slot="$(_free_slot)"; mark="$(sprintbias_run_mark)"
    for k in "${mem[@]}"; do
      name="$(_ensure_in_doing "${TASK_FILES[$k]}")"; names+=("$name")
      TASK_FILES[$k]="$WORKING_DIR/$name"
      [ -n "${log:-}" ] || log="$(sprintbias_log_path work "$name")"
      LOGS[$k]="$log"; STARTS[$k]=$SECONDS; SLOTS[$k]="$slot"; MARKS[$k]="$mark"
      OFFS[$k]=0; SAID_AT[$k]=$SECONDS; SHOWN_AT[$k]=$SECONDS; LAND_SAID[$k]=0
      [ -n "$bkey" ] && BATCHOF[$k]=$idx
      sprintbias_journal task_started task "$name" mode "$_MODE" ${bkey:+batch "$bkey"}
    done
    k=$((LAUNCHED + 1)); RUNNING=$((RUNNING + 1)); LAUNCHED=$((LAUNCHED + ${#mem[@]}))
    if [ "$_LIVE" -eq 1 ]; then
      printf '%s\n▸ Task%s %s/%s%s: %s\n%s\n' "$_RULE" "${bkey:+s}" "$k${bkey:+-$LAUNCHED}" "$COUNT" \
        "${bkey:+ in one session (small, sharing files)}" "${names[*]}" "$_RULE"
    else
      echo "  ▸ Launched $LAUNCHED/$COUNT${bkey:+ in one session (small, sharing files)}: ${names[*]}"
    fi
    ( trap 'echo >&9' EXIT; [ "$_LIVE" -eq 1 ] || export SPRINTBIAS_SLOT="$slot"; sprintbias_mark_env "$mark"
      _BATCH_LAND=1 _work_batch "$_LIVE" "$log" "${names[@]}" 9>&- || exit $? ) &
    for k in "${mem[@]}"; do PIDS[$k]=$!; STATE[$k]=1; done
  done
}
# A pending entry free to join a batch now (_batch_from).
_pool_open() {
  [ "${STATE[$1]}" -eq 0 ] && ! _waits_on_post_land "${TASK_FILES[$1]}" && ! _overlaps_running "$1" >/dev/null
}
# _pool_batch_done IDX — a batch's job (member IDX's) exited: each member
# prints its landing steps (run in that job) and routes, in order; the batch
# frees its one slot.
_pool_batch_done() {
  local b="${BATCHOF[$1]}" k n rc=0 f sf
  wait "${PIDS[$b]}" 2>/dev/null || rc=$?
  sprintbias_kill_marked "${MARKS[$b]:-}"
  RUNNING=$((RUNNING - 1))
  for ((k=0; k<NTASK; k++)); do
    [ "${BATCHOF[$k]}" = "$b" ] && [ "${STATE[$k]}" -eq 1 ] || continue
    n="${TASK_FILES[$k]##*/}"; STATE[$k]=2; MARKS[$k]=""
    _batch_result "$n" "$rc" "${LOGS[$k]}"; RCS[$k]=$_BRC; LOGS[$k]="$_BLOG"
    OUTCOMES[$k]="$(_run_outcome "$_BRC" "$_BLOG")"
    echo "$_RULE"
    echo "▸ Finished $n ($((SECONDS - TOTAL_START))s, one session)"
    _run_completed "$n" && { _take_follow_ons "$n"; for sf in ${_JOIN[@]+"${_JOIN[@]}"}; do _pool_add "$sf"; done; }
    f="$LOG_DIR/.post-land-${n%.md}-$$.out"
    [ -f "$f" ] && cat "$f"; rm -f "$f"
    _route_result "$n" "${RCS[$k]}" "${OUTCOMES[$k]}" "${LOGS[$k]}" || true
    echo ""
  done
}

# One provider banner for the run; the jobs inherit its once-guard.
sprintbias_announce_provider ${_model_args[@]+"${_model_args[@]}"} 2>&1
[ "$_LIVE" -eq 1 ] || printf '▸ Running up to %s task(s), --jobs %s (dependency-aware)...\n\n' "$COUNT" "$MAX_JOBS"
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
    if [ "${STATE[$i]}" -eq 1 ] && [ "${BATCHOF[$i]}" -ge 0 ] && ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
      _pool_batch_done "$i"; _progressed=1
    elif [ "${STATE[$i]}" -eq 1 ] && ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
      _rc=0
      wait "${PIDS[$i]}" 2>/dev/null && _rc=0 || _rc=$?
      # Whatever the worker started in the background stops with it.
      sprintbias_kill_marked "${MARKS[$i]:-}"; MARKS[$i]=""
      _name="${TASK_FILES[$i]##*/}"
      OUTCOMES[$i]="$(_run_outcome "$_rc" "${LOGS[$i]}")"; RCS[$i]=$_rc
      _elapsed=$((SECONDS - TOTAL_START))
      echo "$_RULE"
      echo "▸ Finished $_name (${_elapsed}s)"
      _progressed=1
      # A split task's follow-on joins the pool as a pending entry; it
      # depends on this task, so it launches once this one lands.
      if _run_completed "$_name"; then
        _take_follow_ons "$_name"
        for _sf in ${_JOIN[@]+"${_JOIN[@]}"}; do _pool_add "$_sf"; done
        # Completed: the landing steps run as a job that keeps the slot, so
        # a slow suite never stalls other launches; the parent lands the
        # task when it exits, below.
        [ "$_LIVE" -eq 1 ] || POST_OUT[$i]="$LOG_DIR/.post-land-${_name%.md}-$$.out"
        MARKS[$i]="$(sprintbias_run_mark)"
        ( trap 'echo >&9' EXIT; [ "$_LIVE" -eq 1 ] || { export SPRINTBIAS_SLOT="${SLOTS[$i]}"; exec > "${POST_OUT[$i]}" 2>&1; }
          sprintbias_mark_env "${MARKS[$i]}"; _post_land "$_name" "${OUTCOMES[$i]}" "${LOGS[$i]}" 9>&- ) &
        PIDS[$i]=$!
        STATE[$i]=3
        sprintbias_journal post_land_started task "$_name"
        [ "$_LIVE" -eq 1 ] || printf '  ▸ Landing steps running in the background (proof, checks, breaker)\n\n'
        continue
      fi
      STATE[$i]=2
      RUNNING=$((RUNNING - 1))
      # `|| true`: _route_result is internally crash-safe, but the guard keeps
      # any unforeseen non-zero from it out of the poll loop's `set -e`.
      _route_result "$_name" "$_rc" "${OUTCOMES[$i]}" "${LOGS[$i]}" || true
      echo ""
    elif [ "${STATE[$i]}" -eq 3 ] && ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
      wait "${PIDS[$i]}" 2>/dev/null || true
      sprintbias_kill_marked "${MARKS[$i]:-}"; MARKS[$i]=""
      _name="${TASK_FILES[$i]##*/}"
      STATE[$i]=2
      RUNNING=$((RUNNING - 1))
      _elapsed=$((SECONDS - TOTAL_START))
      echo "$_RULE"
      echo "▸ Landing steps done: $_name (${_elapsed}s)"
      [ -f "${POST_OUT[$i]}" ] && cat "${POST_OUT[$i]}"
      rm -f "${POST_OUT[$i]}"; POST_OUT[$i]=""
      _land_completed "$_name" "${OUTCOMES[$i]}" "${RCS[$i]}" "${LOGS[$i]}" || true
      echo ""
      _progressed=1
    fi
  done
  # A stalled doing/ task joins the pool as a pending entry (once a minute).
  _busy=" "
  for ((i=0; i<NTASK; i++)); do
    [ "${STATE[$i]}" -eq 2 ] || _busy="$_busy${TASK_FILES[$i]##*/} "
  done
  _stall_check "$_busy"
  for _sf in ${_STALL_NEW[@]+"${_STALL_NEW[@]}"}; do _pool_add "$_sf"; _progressed=1; done
  [ "$_progressed" -eq 1 ] && _try_launch
  if [ "$RUNNING" -gt 0 ] && [ "$_PROGRESS_SECS" -gt 0 ] && [ "$SECONDS" -ge "$_next_progress" ]; then
    _pulse=""
    for ((i=0; i<NTASK; i++)); do
      case "${STATE[$i]}" in 1|3) ;; *) continue ;; esac
      # A batch shares one session and log: its first task speaks for it.
      [ "${BATCHOF[$i]}" -lt 0 ] || [ "${BATCHOF[$i]}" -eq "$i" ] || continue
      _new=""
      if [ "${STATE[$i]}" -eq 3 ]; then
        [ "${LAND_SAID[$i]}" -eq 1 ] || { _new="landing"; LAND_SAID[$i]=1; }
      elif [ "$_pulse_py" -eq 1 ]; then
        rm -f "$_PULSE_OFF"
        _new="$(_pulse_read "${LOGS[$i]}" "${OFFS[$i]}" "$_PULSE_OFF" \
          | sprintbias_stream_filter | sed 's/^ *//' | grep -v '^$' | tail -n 3 || true)"
        OFFS[$i]="$(cat "$_PULSE_OFF" 2>/dev/null || echo "${OFFS[$i]}")"
      fi
      if [ -n "$_new" ]; then
        SAID_AT[$i]=$SECONDS; SHOWN_AT[$i]=$SECONDS
      elif [ $((SECONDS - SHOWN_AT[i])) -ge "$_QUIET_SECS" ]; then
        _q=$((SECONDS - SAID_AT[i]))
        if [ "$_q" -ge 60 ]; then _q="$((_q / 60))m"; else _q="${_q}s"; fi
        _new="working (quiet $_q)"; SHOWN_AT[$i]=$SECONDS
      fi
      _tid="$(task_id "${TASK_FILES[$i]}")"
      while IFS= read -r _l; do
        [ -n "$_l" ] && _pulse="$_pulse    #$_tid $_l"$'\n'
      done <<< "$_new"
    done
    if [ -n "$_pulse" ]; then
      _el=$((SECONDS - TOTAL_START))
      printf '  · %dm%02ds\n' $((_el / 60)) $((_el % 60))
      printf '%s' "$_pulse" | _pulse_cut
    fi
    _next_progress=$((SECONDS + _PROGRESS_SECS))
  fi
  [ "$RUNNING" -gt 0 ] && _wait_wake 3
done
exec 9>&-; rm -f "$_WAKE" "$_PULSE_OFF"

# Report anything never launched (dependency-held, or cap reached).
_undone=()
for ((i=0; i<NTASK; i++)); do
  [ "${STATE[$i]}" -eq 2 ] || _undone+=("${TASK_FILES[$i]}")
done
[ ${#_undone[@]} -gt 0 ] && _report_held "${_undone[@]}"


TOTAL_ELAPSED=$((SECONDS - TOTAL_START))
echo "$_RULE"
# Inside the pipeline (work), its sign-off list says what is the person's.
[ -n "$_IN_PIPELINE" ] || _report_human_review
_report_unproven
_report_failures
_report_person
sprintbias_file_doc_followups
# One plain result line, then the one next command. "skipped" = tasks left in
# next/ this pass (held on deps, or beyond the launch cap) = defined tasks minus
# those that executed. Uses the full defined set, not COUNT, so held dependents
# are counted even when the cap was not the limiter.
_done_extra=""
[ "${_PREREQ_ROUTED:-0}" -gt 0 ] && _done_extra=" (${_PREREQ_ROUTED} finished task(s) routed from doing/)"
echo "▸ Done: $COMPLETED completed, $FAILED failed, $INCOMPLETE incomplete, $(( ${#TASK_FILES[@]} - COMPLETED - FAILED - INCOMPLETE )) skipped — total $((TOTAL_ELAPSED / 60))m $((TOTAL_ELAPSED % 60))s${_done_extra}"
unset _done_extra
# Inside the pipeline, it prints and journals the cost of the whole run.
[ -n "$_IN_PIPELINE" ] || [ "$_SB_JOURNAL" = "-" ] || sprintbias_cost_report "$TOTAL_ELAPSED" "$RUN_JOURNAL"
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
    printf '%s   # sign off what is in review, after the checklist above' "$(_close_cmd "$REVIEW_DIR/$first")"
  elif [ "$n" -gt 1 ]; then
    if [ -n "$PLAN_ID" ]; then
      printf './sprint.sh plan check %s   # then sign off the plan' "$PLAN_ID"
    else
      printf './sprint.sh ship   # sign off what is in review, after the checklist above'
    fi
  elif [ ${#PERSON_FILES[@]} -gt 0 ]; then
    printf './sprint.sh ship --accept %s   # close what only you can do' "$(task_id "${PERSON_FILES[0]}")"
  else
    printf './sprint.sh status   # see what is left'
  fi
}
[ -n "$_IN_PIPELINE" ] || echo "Next: $(_next_cmd)"
exit
}
