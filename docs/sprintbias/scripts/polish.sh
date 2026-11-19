#!/usr/bin/env bash
# polish.sh — THE post-work quality pass. Three modes, one command:
#
#   polish [limit] [--rounds N] [--max] [--force]
#       Sweep review/: judge each finished task; reopen ones worth another
#       pass into next/ via the shared workability gate (never raw promote).
#       Protocol: docs/sprintbias/ai/refine.md
#
#   polish [--force] <id|file|task.md> [file...]
#       Deep-judge ONE finished piece; file enhancement tasks to backlog/.
#       Never edits product code. Delegates to polish-judge.sh — the one home
#       for excellence judgment (plan polish routes there too), which also owns
#       the skip-if-already-judged guard (--force re-judges).
#       Protocol: docs/sprintbias/ai/audit-excellence.md
#
#   polish --code <id|file|task.md> [file...] [-- max-passes]
#       Code-diff audit: fixer/verifier loop that may fix issues inline.
#
#   polish --break <id|task.md|plan:N>
#       The breaker alone on landed work (review/ or done/): tests designed to
#       fail, drawn from the edge cases. No rework, no gate.
#
# Argument shape selects the mode: a bare number that names an existing task
# targets THAT task (deep judge, or code audit with --code); a number that
# resolves to no task is a sweep limit. A bare path is the deep judge; the
# same path with --code is the code audit. See: ./sprint.sh help polish

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

# ── Mode selection ───────────────────────────────────────────────────
# Modes: sweep | judge | code
CODE_FLAG=0
BREAK_FLAG=0
MAX_TASKS=999
MAX_ROUNDS=1
_NO_LIMITS=0
FORCE=0
# Parallel fan-out — sweep only. Same surface as work: --parallel (2 jobs),
# --fast (4), --jobs N. --jobs N caps the headless judge semaphore; in emit
# mode --parallel/--fast only flip the wording to concurrent fan-out (the cap
# is a headless-only knob and is never threaded into the emit prompt).
PARALLEL=0
MAX_JOBS=2
_JOBS=""
_STEADY=0
MAX_PASSES="${SPRINTBIAS_AUDIT_MAX_PASSES:-3}"
POSITIONAL=()
# One plan-target reader (lib.sh): plan N / plan:N is a plan; a bare number is
# a task. --break is the one polish mode that takes a plan, so only there does
# a bare N with no task but a plan N stop with "Did you mean".
_bare=0; for _a in "$@"; do [ "$_a" = "--break" ] && _bare=1; done
if [ "$_bare" -eq 1 ]; then
  sprintbias_plan_args --bare --cmd "polish --break" "$@"
else
  sprintbias_plan_args "$@"
fi
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
unset _bare _a

_usage() {
  cat >&2 <<'EOF'
Usage:
  ./sprint.sh polish [limit] [--rounds N] [--parallel|--fast|--steady|--jobs N] [--max] [--force]
      Sweep review/: reopen tasks worth another execution pass.
      --parallel/--fast/--jobs N fan the independent judges out concurrently.

  ./sprint.sh polish <id|task.md|file> [file...]
      Deep-judge one finished piece (an id targets that task); file
      enhancements to backlog/.

  ./sprint.sh polish --code <id|task.md|file> [file...] [-- max-passes]
      Code-diff audit (fixer/verifier); may fix issues inline.

  ./sprint.sh polish --break <id|task.md|plan:N>
      Run the breaker on landed work (review/ or done/); plan:N = each landed member.
EOF
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --code)  CODE_FLAG=1; shift ;;
    --break) BREAK_FLAG=1; shift ;;
    --rounds)
      [ $# -lt 2 ] && { echo "✗ --rounds needs a number" >&2; exit 1; }
      MAX_ROUNDS="$2"; shift 2
      ;;
    --max)   _NO_LIMITS=1; shift ;;
    --force) FORCE=1; shift ;;
    --parallel) PARALLEL=1; shift ;;
    --fast)     PARALLEL=1; MAX_JOBS=4; export SPRINTBIAS_FAST=on; shift ;;
    --steady)   export SPRINTBIAS_FAST=off; _STEADY=1; shift ;;
    --jobs)
      [ $# -lt 2 ] && { echo "✗ --jobs needs a number" >&2; exit 1; }
      PARALLEL=1; _JOBS="$2"; shift 2
      ;;
    --model)
      # Pin the model for THIS run only via the resolver's per-run lever
      # (SPRINTBIAS_MODEL_DEFAULT) — no config edit. See ./sprint.sh model.
      [ $# -ge 2 ] && [ -n "$2" ] || { echo "✗ --model needs a model id" >&2; exit 1; }
      export SPRINTBIAS_MODEL_DEFAULT="$2"; shift 2 ;;
    --)
      shift
      [ $# -gt 0 ] && MAX_PASSES="$1"
      break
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

# --jobs N sets the count whatever its position (after --fast, too).
[ -n "$_JOBS" ] && MAX_JOBS="$_JOBS"

if ! [[ "$MAX_ROUNDS" =~ ^[0-9]+$ ]]; then
  echo "✗ --rounds needs a number (got: $MAX_ROUNDS)" >&2
  exit 1
fi
if ! [[ "$MAX_PASSES" =~ ^[0-9]+$ ]]; then
  echo "✗ max-passes needs a number (got: $MAX_PASSES)" >&2
  exit 1
fi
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
  [ "$CODE_FLAG" -eq 0 ] || { echo "✗ --break and --code are separate passes; run one at a time" >&2; exit 1; }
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
      [ ${#_files[@]} -gt 0 ] || { echo "▸ Plan $_plan has no landed members (review/ or done/) to break yet."; exit 0; }
      ;;
    *)
      if [ -f "$_target" ]; then _p="$_target"
      else _p="$(sprintbias_task_path "$_target" 2>/dev/null || true)"; fi
      [ -n "$_p" ] || { echo "✗ No task $_target found." >&2; exit 1; }
      case "$_p" in
        docs/tasks/review/*|docs/tasks/done/*|./docs/tasks/review/*|./docs/tasks/done/*) ;;
        *) echo "✗ $_p has not landed; --break checks review/ or done/ work. Land it first: ./sprint.sh work $_target" >&2; exit 1 ;;
      esac
      _files=("$_p")
      ;;
  esac
  if [ -n "$_plan" ]; then
    _next="./sprint.sh plan check $_plan   # then sign off: ./sprint.sh promote plan:$_plan"
  else
    _next="./sprint.sh promote $(task_id "${_files[0]}")"
  fi

  if [ "$(sprintbias_ai_mode)" = "emit" ]; then
    _list=""; for _p in "${_files[@]}"; do _list="$_list
- $_p"; done
    if sprintbias_orchestration_capable; then
      _how="For each task below, launch $(sprintbias_subagent_own_fresh polish) whose entire
instruction is the breaker rule, with <task file> set to that task:"
    else
      _how="Work the tasks below one at a time; reset your focus before each and
follow the breaker rule, with <task file> set to that task:"
    fi
    sprintbias_run -p "You are running the SprintBias breaker on landed work: ${#_files[@]} task(s).
$(sprintbias_orient)

$_how
---
$(sprintbias_break_rule "<task file>")
---
Tasks:$_list

When every task is done, print one line per task: #<id>  **Breaker**: <its line>,
then: ▸ Breaker: <N> task(s) checked · <N> lost its proof — next: $_next"
    exit 0
  fi

  mkdir -p docs/tmp
  # A plan: the members not yet checked, in parallel lanes (tasks sharing a code
  # file run in turn), as promote does. Re-run one checked task by its id.
  if [ -n "$_plan" ]; then
    _jobs="$MAX_JOBS"
    [ -z "$_JOBS" ] && sprintbias_fast_on && _jobs=4
    _todo=0
    for _p in "${_files[@]}"; do [ -n "$(sprintbias_break_line "$_p")" ] || _todo=$((_todo + 1)); done
    if [ "$_todo" -eq 0 ]; then
      echo "▸ Every landed member of plan $_plan has a Breaker line. Re-run one:  ./sprint.sh polish --break <id>"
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

# Classify positionals into TASK_FILE / EXPLICIT_FILES / numeric limits.
TASK_FILE=""
EXPLICIT_FILES=()
_has_path=0
_numeric_limit=""
_resolved=""
RESOLVED_ID=""   # the id typed for the target task, for copy-pasteable guidance

for p in "${POSITIONAL[@]+"${POSITIONAL[@]}"}"; do
  if [ -f "$p" ]; then
    _has_path=1
    if [[ "$p" == *.md ]] && [ -z "$TASK_FILE" ] && [ ${#EXPLICIT_FILES[@]} -eq 0 ]; then
      TASK_FILE="$p"
    else
      EXPLICIT_FILES+=("$p")
    fi
  elif [[ "$p" =~ ^[0-9]+$ ]]; then
    # Bare number, resolved ID-first (the user's chosen reading): a number that
    # names an existing task file targets THAT task — uniform with work/chat —
    # and only a number that resolves to no task falls back to the numeric
    # sweep-limit / max-passes meaning. Exception: once --code already has a
    # target, a trailing number is the max-passes count, never a second target.
    if [ "$CODE_FLAG" -eq 1 ] && { [ -n "$TASK_FILE" ] || [ ${#EXPLICIT_FILES[@]} -gt 0 ]; }; then
      MAX_PASSES="$p"
    elif _resolved=$(sprintbias_task_path "$p") && [ -n "$_resolved" ]; then
      _has_path=1
      if [[ "$_resolved" == *.md ]] && [ -z "$TASK_FILE" ] && [ ${#EXPLICIT_FILES[@]} -eq 0 ]; then
        TASK_FILE="$_resolved"
        [ -z "$RESOLVED_ID" ] && RESOLVED_ID="$p"
      else
        EXPLICIT_FILES+=("$_resolved")
      fi
      echo "▸ Task $p → $_resolved" >&2
    else
      _numeric_limit="$p"
    fi
  else
    # Non-existent path-like arg — fail early with a clear message.
    if [[ "$p" == */* ]] || [[ "$p" == *.* ]]; then
      echo "✗ File not found: $p" >&2
      exit 1
    fi
    echo "✗ Unexpected argument: $p" >&2
    _usage
  fi
done

if [ "$CODE_FLAG" -eq 1 ]; then
  MODE="code"
elif [ "$_has_path" -eq 1 ]; then
  MODE="judge"
else
  MODE="sweep"
  [ -n "$_numeric_limit" ] && MAX_TASKS="$_numeric_limit"
fi

# Parallel fan-out is a sweep-only affordance: only the review/ sweep writes
# nothing but task files, so only it is safe to overlap. Deep-judge and --code
# operate within one task file (and --code may edit product code), so they stay
# single-target — the flags are ignored there with a note rather than silently.
if [ "$PARALLEL" -eq 1 ] && [ "$MODE" != "sweep" ]; then
  echo "▸ --parallel/--fast/--jobs apply to the review/ sweep only — ignored for $MODE mode" >&2
  PARALLEL=0
fi
# Fast mode fans the sweep out at 4 jobs with no flag; --steady runs it one
# judge at a time.
[ "$MODE" = "sweep" ] && sprintbias_fast_parallel "$_STEADY"
unset _STEADY _JOBS

# Honest bail when no changed-file manifest can be built for a finished task.
# By design polish never audits an unscoped tree — when it cannot tell which
# files a task touched, it says so and shows the two ways to give it a list,
# rather than silently judging every uncommitted change. Reads TASK_FILE /
# RESOLVED_ID / CONTEXT_SOURCE from the caller; $1 is the flag to echo in the
# example ("--code " for code mode, "" for judge). Exits 0 (nothing to do).
_no_manifest_bail() {
  local flag="$1"
  local target="${RESOLVED_ID:-${TASK_FILE:-<task>}}"
  echo "✗ Can't scope this task's changes — nothing to audit."
  echo "  Context source: $CONTEXT_SOURCE"
  [ -n "$TASK_FILE" ] && echo "  Task: $TASK_FILE"
  echo ""
  echo "  Give the audit a file list one of two ways:"
  echo "    • Add a '### Files changed' block under '## Completed' in the task"
  echo "      (one repo-relative path per line), then re-run."
  echo "    • Pass the files directly:"
  echo "        ./sprint.sh polish ${flag}${target} <file>..."
  exit 0
}

# ═════════════════════════════════════════════════════════════════════
# MODE: code — fixer/verifier code-diff audit (formerly review-code)
# ═════════════════════════════════════════════════════════════════════
if [ "$MODE" = "code" ]; then
  MODEL="$(sprintbias_tier_model CODE_AUDIT)"
  TOOLS_FIXER="Read,Edit,Write,Bash,Grep,Glob,Agent"
  TOOLS_VERIFIER="Read,Bash,Grep,Glob,Agent"
  PERMISSIONS="auto"
  # Tunable so a max-turns abort has a real next step (see the per-step check).
  MAX_TURNS="${SPRINTBIAS_AUDIT_MAX_TURNS:-30}"
  LOG_DIR="docs/tmp"
  AI_MODE="$(sprintbias_ai_mode)"

  if [ -z "$TASK_FILE" ] && [ ${#EXPLICIT_FILES[@]} -eq 0 ]; then
    echo "Usage:" >&2
    echo "  ./sprint.sh polish --code <task-file.md> [max-passes]" >&2
    echo "  ./sprint.sh polish --code <file1> <file2> ... [-- max-passes]" >&2
    exit 1
  fi

  if [ "$AI_MODE" != "emit" ] && ! command -v "$SPRINTBIAS_CLI" &>/dev/null; then
    echo "✗ AI CLI '$SPRINTBIAS_CLI' not found in PATH" >&2
    echo "  Edit docs/sprintbias/config to change CLI, or install the tool." >&2
    exit 1
  fi

  mkdir -p "$LOG_DIR"

  sprintbias_change_manifest "$TASK_FILE" ${EXPLICIT_FILES[@]+"${EXPLICIT_FILES[@]}"}
  CHANGED_FILES="$SPRINTBIAS_CHANGED_FILES"
  CONTEXT_SOURCE="$SPRINTBIAS_CONTEXT_SOURCE"

  if [ -z "$CHANGED_FILES" ]; then
    _no_manifest_bail "--code "
  fi

  FILE_COUNT=$(echo "$CHANGED_FILES" | wc -l | tr -d ' ')
  TASK_NAME=""
  TASK_CONTENT=""
  if [ -n "$TASK_FILE" ]; then
    TASK_NAME=$(basename "$TASK_FILE")
    TASK_CONTENT=$(<"$TASK_FILE")
  fi

  # Later decisions win: the fixer sees which later tasks changed these files
  # and keeps what they decided, so an audit of old work never reverts new work.
  CURRENCY_RULE=""
  if [ -n "$TASK_FILE" ]; then
    CURRENCY_RULE="$(sprintbias_currency_block "$TASK_FILE" "$CHANGED_FILES")

LATER DECISIONS WIN. A line a later task above changed carries that task's
decision: keep it. Fix only real defects in today's code (a crash, a wrong
result, a broken contract). Where this task's text and a later decision
disagree, the later decision is current: never edit code back toward this
task's text. When later work replaced this task's work outright, change
nothing, say 'Overwritten by #N' in your Summary, and end VERDICT: PASS."
  fi

  # The per-rule verdicts (one contract, lib.sh): into the task's ## Completed
  # when there is a task, else into the Summary, so manual and automatic
  # audits report alike.
  RULES_BLOCK="$(sprintbias_rules_contract)"
  [ -n "$TASK_FILE" ] || RULES_BLOCK="$RULES_BLOCK
No task file: put the ### Rules checked section in your ## Summary instead."

  echo "▸ Auditing $FILE_COUNT changed file(s)${TASK_NAME:+ for: $TASK_NAME}"
  echo "  Context source: $CONTEXT_SOURCE"
  echo "  Max fixer passes: $MAX_PASSES"
  echo "  Files:"
  echo "$CHANGED_FILES" | sed 's/^/    /'
  echo ""

  # ── Read-only audit (work, BREAK=plan) ─────────────────────────────
  # An internal switch, not a public flag: work runs it on a plan member once
  # it has landed, beside its dependents. One read-only run (no Edit/Write)
  # judges the diff against the task's Done when and the policy rules; the
  # shell, not the agent, writes the verdicts into the task's ### Rules
  # checked and files each fail as a fix task (sprintbias_file_fix_task:
  # **Plan** and **Fixes** set, the original's **Held** line restored, so no
  # dependent is held). It never removes a proof. A product file the run
  # changed anyway is put back from a snapshot, unless other work ran beside
  # the audit (a task in doing/, or one that landed in review/ since it began):
  # the edit may be theirs, so it is reported and left. Exit 0 always.
  if [ "${SPRINTBIAS_AUDIT_READONLY:-0}" = 1 ] && [ -n "$TASK_FILE" ] && [ "$AI_MODE" != "emit" ]; then
    _ro_id="$(task_id "$TASK_FILE")"
    _ro_snap="$(mktemp -d "${TMPDIR:-/tmp}/sb-audit-snap.XXXXXX")"
    _ro_k=0
    while IFS= read -r _f; do
      [ -n "$_f" ] || continue
      case "$_f" in docs/tasks/*|docs/tmp/*) continue ;; esac
      _ro_k=$((_ro_k + 1))
      if [ -f "$_f" ]; then cp -p "$_f" "$_ro_snap/$_ro_k"; else : > "$_ro_snap/$_ro_k.absent"; fi
      printf '%s\t%s\n' "$_ro_k" "$_f" >> "$_ro_snap/index"
    done <<< "$CHANGED_FILES"
    ls docs/tasks/review/ > "$_ro_snap/.review" 2>/dev/null || true

    _ro_prompt="Read-only code audit.
$(sprintbias_orient)
$(sprintbias_policy audit)

TASK FILE: $TASK_FILE

ORIGINAL TASK:
---
$TASK_CONTENT
---

CHANGED FILES:
$CHANGED_FILES

The task has landed and other workers build on it now. Read its diff
(git diff -- <file>; a new file as it stands) against its Done when and the
policy rules. Change no file, add no tests, touch no database: the runner
writes your report into the task file and files each fail as a fix task.

Report the rules the change touches, one line each, under this heading:
### Rules checked
- <rule, short> — pass (<file:line>)
- <rule, short> — fail (<file:line>): <what breaks, and the case that shows it>

End with '## Summary', then a last line: VERDICT: PASS (no fail) or VERDICT: FAIL"
    _ro_log="$LOG_DIR/log-polish-code-${TASK_NAME%.md}-readonly-$(date +%Y%m%d-%H%M%S).json"
    _ro_args=()
    [ -n "$MODEL" ] && _ro_args+=(--model "$MODEL")
    if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_AUDIT:-}" ]; then
      _ro_args+=(--budget "$SPRINTBIAS_BUDGET_AUDIT")
    fi
    echo "▸ Read-only audit (BREAK=plan): judging #$_ro_id against its Done when and the policy rules..."
    sprintbias_run -p "$_ro_prompt" ${_ro_args[@]+"${_ro_args[@]}"} \
      --tools "Read,Grep,Glob,Bash" --permissions "$PERMISSIONS" \
      --max-turns "${SPRINTBIAS_AUDIT_MAX_TURNS:-30}" \
      --output-format json < /dev/null > "$_ro_log" 2>/dev/null || true
    sprintbias_interpret_run "$_ro_log"

    # Put back any product file the run changed. Under BREAK=plan dependents
    # build beside the audit, and a **Touching:** line is a plan, not a
    # guarantee (brace forms, a task that landed meanwhile), so any other work
    # in doing/ or newly in review/ means report, never revert.
    # - Decided (breaker, re-decided): was "left only when a doing/ task's
    #   Touching names the file", which reverted a landed dependent's edit.
    _ro_put=0; unset _ro_who
    while IFS=$'\t' read -r _k _f; do
      [ -n "$_k" ] || continue
      if [ -f "$_ro_snap/$_k.absent" ]; then
        [ -e "$_f" ] || continue
      elif [ -f "$_f" ] && cmp -s "$_ro_snap/$_k" "$_f"; then
        continue
      fi
      if [ -z "${_ro_who+x}" ]; then
        _ro_who=""
        for _t in docs/tasks/doing/*.md docs/tasks/review/*.md; do
          [ -f "$_t" ] && [ "$_t" != "$TASK_FILE" ] || continue
          case "$_t" in docs/tasks/review/*)
            grep -qxF -- "${_t##*/}" "$_ro_snap/.review" && continue ;; esac
          _ro_who="$_ro_who${_ro_who:+, }#$(task_id "$_t")"
        done
      fi
      if [ -n "$_ro_who" ]; then
        echo "  ⚠ $_f changed during the audit; left as is, since $_ro_who worked beside it"
        continue
      fi
      if [ -f "$_ro_snap/$_k.absent" ]; then rm -f "$_f"; else cp -p "$_ro_snap/$_k" "$_f"; fi
      _ro_put=$((_ro_put + 1))
      echo "  ⚠ The read-only audit changed $_f — put back as the task left it"
    done < "$_ro_snap/index" 2>/dev/null || true
    rm -rf "$_ro_snap"

    if [ "$SPRINTBIAS_RUN_OUTCOME" != "finished" ]; then
      echo "  ⚠ Read-only audit did not finish — $(sprintbias_run_hint "$SPRINTBIAS_RUN_OUTCOME") (log: $_ro_log); the task stays landed"
      exit 0
    fi

    # The report's ### Rules checked lines, from the run's final text.
    _ro_lines="$(printf '%s\n' "$SPRINTBIAS_RUN_VERDICT_TEXT" | tr -d '\r' | awk '
      /^#+[ \t]+[Rr]ules [Cc]hecked[ \t]*:?[ \t]*$/ { in_r = 1; next }
      in_r && /^#/ { in_r = 0 }
      in_r && /^[-*+] / { print }')"
    _ro_out="" _ro_fail=0 _ro_filed=0 _ro_n=0
    while IFS= read -r _line; do
      [ -n "$_line" ] || continue
      _ro_n=$((_ro_n + 1))
      _parsed="$(printf '### Rules checked\n%s\n' "$_line" > "$LOG_DIR/.ro-line-$$" \
        && sprintbias_rules_checked "$LOG_DIR/.ro-line-$$")"
      rm -f "$LOG_DIR/.ro-line-$$"
      IFS=$'\t' read -r _rule _v _ev <<< "$_parsed"
      # Read-only: a "fixed" verdict fixed nothing, so it reads as a fail.
      if [ "$_v" = fail ] || [ "$_v" = fixed ]; then
        _ro_fail=$((_ro_fail + 1))
        if [ "$_v" = fail ] && [ -n "$_ev" ]; then
          _ro_out="$_ro_out$_line"$'\n'; continue      # already names its fix
        fi
        # Audited again (a re-landed task): an open fix for the same rule is
        # named again, not filed twice.
        _title="Fix #$_ro_id: $(printf '%s' "$_rule" | cut -c1-70)" _open=""
        for _t in docs/tasks/backlog/*.md docs/tasks/next/*.md docs/tasks/doing/*.md docs/tasks/review/*.md; do
          [ -f "$_t" ] && [ "$(task_title "$_t")" = "$_title" ] && { _open="$(task_id "$_t")"; break; }
        done
        if [ -n "$_open" ]; then
          _ro_out="$_ro_out- $_rule — fail → #$_open"$'\n'
          echo "  ✗ $_rule — already has open fix task #$_open"
          continue
        fi
        _held="$(sprintbias_meta_value "$TASK_FILE" Held)"
        if sprintbias_file_fix_task "$_ro_id" "${_line#[-*+] }" "$_title" > /dev/null 2>&1 \
           && [ -n "$SPRINTBIAS_FIX_ID" ]; then
          # The fix carries the defect; the task's dependents are not held.
          _sprintbias_write_field "$TASK_FILE" Held "${_held:-none}" || true
          _ro_filed=$((_ro_filed + 1))
          _ro_out="$_ro_out- $_rule — fail → #$SPRINTBIAS_FIX_ID"$'\n'
          echo "  ✗ $_rule — filed fix task #$SPRINTBIAS_FIX_ID → $SPRINTBIAS_FIX_TASK"
        else
          _ro_out="$_ro_out$_line"$'\n'
          echo "  ⚠ Could not file a fix task for \"$_rule\""
        fi
      elif [ -n "$_v" ]; then
        _ro_out="$_ro_out$_line"$'\n'
      fi
    done <<< "$_ro_lines"

    # Audited again (a re-landed task): a verdict line the file already has
    # is not written twice.
    _ro_new=""
    while IFS= read -r _line; do
      [ -n "$_line" ] || continue
      grep -qxF -- "$_line" "$TASK_FILE" 2>/dev/null && continue
      case $'\n'"$_ro_new" in *$'\n'"$_line"$'\n'*) continue ;; esac
      _ro_new="$_ro_new$_line"$'\n'
    done <<< "$_ro_out"
    _ro_out="$_ro_new"

    if [ -n "$_ro_out" ]; then
      # Into the task's ### Rules checked (one section: append to the
      # worker's, else add it before the Proof line, else at the end).
      SB_ADD="${_ro_out%$'\n'}" awk '
        BEGIN { add = ENVIRON["SB_ADD"] }
        function put() { print add; done = 1 }
        inr {
          if ($0 ~ /^[ \t]*$/) { blanks = blanks $0 "\n"; next }
          if ($0 ~ /^#/ || $0 ~ /^\*\*[A-Za-z ]+\*\*:/) { put(); printf "%s", blanks; blanks = ""; inr = 0 }
          else { printf "%s", blanks; blanks = ""; print; next }
        }
        /^## Completed[ \t]*$/ { inc = 1 }
        inc && !done && /^### [Rr]ules [Cc]hecked[ \t]*$/ { inr = 1; print; next }
        inc && !done && !have && /^\*\*Proof\*\*:/ { print "### Rules checked"; put(); print "" }
        { print }
        END {
          if (inr) { put(); printf "%s", blanks }
          else if (!done) { print ""; print "### Rules checked"; print add }
        }' have="$(grep -qE '^### [Rr]ules [Cc]hecked[[:space:]]*$' "$TASK_FILE" && echo 1 || echo 0)" \
        "$TASK_FILE" > "$TASK_FILE.ro.tmp" && mv "$TASK_FILE.ro.tmp" "$TASK_FILE"
    fi
    _ro_tail=""; [ "$_ro_put" -gt 0 ] && _ro_tail=" · $_ro_put file(s) put back"
    echo "✓ Read-only audit: $_ro_n rule(s) checked · $_ro_fail fail · $_ro_filed fix task(s) filed$_ro_tail"
    exit 0
  fi

  if [ "$AI_MODE" = "emit" ]; then
    sprintbias_run -p "You are auditing the code changes below for the developer.

$(sprintbias_orient)
$(sprintbias_policy audit)

${TASK_FILE:+ORIGINAL TASK FILE: $TASK_FILE
}CHANGED FILES (context source: $CONTEXT_SOURCE):
$CHANGED_FILES

${CURRENCY_RULE:+$CURRENCY_RULE

}Do a fresh-eyes code audit with a bias toward action: when the touched lines
have a clear best-practice fix, apply it and move on; save deeper investigation
for the genuinely open calls.
1. Audit the touched lines for correctness, project conventions, style,
   build/type safety, and unsafe patterns. Apply the clear fix as you find it.
2. Before a fix that could ripple, grep for imports/references to that changed
   file to confirm no caller breaks — scope the check to the fix in hand, not
   the whole tree.
3. Re-verify your fixes with read-only checks.

Act decisively and reach a verdict without deepening open-endedly.

$RULES_BLOCK

Finish with a '## Summary' section, then a final line:
VERDICT: PASS — no issues | FIXED — fixed all | FAIL — couldn't fix all | BLOCKED — needs human"
    exit 0
  fi

  if [ -n "$TASK_CONTENT" ]; then
    TASK_BLOCK="TASK FILE: $TASK_FILE

ORIGINAL TASK:
---
$TASK_CONTENT
---"
  else
    TASK_BLOCK="No task file provided. Auditing the listed files directly."
  fi

  run_build_checks() {
    local results=""
    local py_files=()
    local ts_files=()

    while IFS= read -r f; do
      case "$f" in
        *.py)          py_files+=("$f") ;;
        *.ts|*.tsx)    ts_files+=("$f") ;;
      esac
    done <<< "$CHANGED_FILES"

    if [ ${#py_files[@]} -gt 0 ]; then
      if command -v python3 &>/dev/null; then
        local py_pass=0 py_fail=0 py_errors=""
        for f in "${py_files[@]}"; do
          if [ -f "$f" ]; then
            local err
            err=$(python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$f" 2>&1) && {
              py_pass=$((py_pass + 1))
            } || {
              py_fail=$((py_fail + 1))
              py_errors="${py_errors}\n  FAIL: $f — $err"
            }
          fi
        done
        if [ "$py_fail" -eq 0 ]; then
          results="${results}Python ast.parse: PASS ($py_pass/$((py_pass + py_fail)) files)\n"
        else
          results="${results}Python ast.parse: FAIL ($py_fail failures)${py_errors}\n"
        fi
      else
        results="${results}Python ast.parse: SKIPPED (python3 not found)\n"
      fi
    fi

    if [ ${#ts_files[@]} -gt 0 ]; then
      local ts_dir=""
      for f in "${ts_files[@]}"; do
        local dir
        dir=$(dirname "$f")
        while true; do
          if [ -f "$dir/tsconfig.json" ]; then
            ts_dir="$dir"
            break 2
          fi
          [ "$dir" = "." ] || [ "$dir" = "/" ] && break
          dir=$(dirname "$dir")
        done
      done

      local tsc_runner=""
      if [ -n "$ts_dir" ]; then
        if command -v pnpm &>/dev/null; then tsc_runner="pnpm"
        elif command -v npx &>/dev/null; then tsc_runner="npx"
        fi
      fi

      if [ -n "$tsc_runner" ]; then
        local tsc_err
        tsc_err=$(cd "$ts_dir" && "$tsc_runner" tsc --noEmit 2>&1) && {
          results="${results}TypeScript tsc: PASS (in $ts_dir)\n"
        } || {
          results="${results}TypeScript tsc: FAIL (in $ts_dir)\n$(echo "$tsc_err" | head -20 | sed 's/^/  /')\n"
        }
      else
        results="${results}TypeScript tsc: SKIPPED (pnpm/npx not found or no tsconfig.json)\n"
      fi
    fi

    printf '%b' "$results"
  }

  BUILD_CHECK_RESULTS=""
  echo "▸ Running build checks..."
  BUILD_CHECK_RESULTS=$(run_build_checks)
  if [ -n "$BUILD_CHECK_RESULTS" ]; then
    echo "$BUILD_CHECK_RESULTS" | sed 's/^/  /'
  else
    echo "  (no applicable build checks)"
  fi
  echo ""

  STEP=0
  FIXER_COUNT=0
  VERIFY_COUNT=0
  VERDICT="FAIL"
  NEXT_MODE="fixer"
  PREV_SUMMARY=""
  # Salvage state for an aborted step: whether any fixer edit ever landed, the
  # abort's honest outcome token (saved before a salvage verify overwrites it),
  # and what the salvage pass banked/verified. Recorded in ## Audit and the
  # recovery copy so a partial fix is kept, not thrown away. BANKED_PATCHES
  # lists every non-empty step patch in step order (each holds only its own
  # step's delta); ABORT_LOG and SALVAGE_LOG are the debug trail of an abort.
  ANY_EDITS_LANDED=0
  ABORT_OUTCOME=""
  ABORT_LOG=""
  SALVAGE_LOG=""
  SALVAGE_VERIFY=""
  BANKED_PATCHES=()
  TIMESTAMP_BASE=$(date +%Y%m%d-%H%M%S)
  _model_args=()
  [ -n "$MODEL" ] && _model_args=(--model "$MODEL")
  # Budget only on a cap-capable tier (today Claude Code) — see lib.sh.
  _budget_args=()
  if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_AUDIT:-}" ]; then
    _budget_args=(--budget "$SPRINTBIAS_BUDGET_AUDIT")
  fi
  _log_name="${TASK_NAME:-adhoc}"
  # A task's audit hands off into that task (rule 9); an ad-hoc audit uses the
  # default note.
  _handoff_args=()
  [ -n "${TASK_FILE:-}" ] && _handoff_args=(--handoff "$(sprintbias_handoff_steps task "$TASK_FILE" "./sprint.sh polish $(task_id "$TASK_FILE")")")

  MAX_STEPS=$((MAX_PASSES * 2))

  _cleanup_files=()
  trap 'echo ""; echo "▸ Audit interrupted"; rm -f "${_cleanup_files[@]}" 2>/dev/null; exit 130' INT TERM

  LAST_MODE=""

  # Capture a fixer step's landed edits as a delta patch. One home for the
  # pre/post diff so BOTH the normal path and an aborted step bank the same
  # delta — partial work stays visible and recoverable either way. Sets
  # STEP_DELTA (the delta text) and STEP_PATCH (the written patch path, empty
  # when nothing changed). $1 = the step's pre-diff tempfile, $2 = step number.
  _capture_step_delta() {
    local pre="$1" step="$2" post
    STEP_DELTA="" STEP_PATCH=""
    [ -n "$pre" ] || return 0
    post=$(mktemp "$LOG_DIR/post-diff-XXXXXX")
    _cleanup_files+=("$post")
    git diff HEAD > "$post" 2>/dev/null || git diff > "$post" 2>/dev/null || true
    STEP_DELTA=$(diff "$pre" "$post" 2>/dev/null || true)
    rm -f "$pre" "$post"
    _cleanup_files=()
    if [ -n "$STEP_DELTA" ]; then
      STEP_PATCH="$LOG_DIR/diff-polish-code-${_log_name%.md}-step${step}-$TIMESTAMP_BASE.patch"
      echo "$STEP_DELTA" > "$STEP_PATCH"
      BANKED_PATCHES+=("$STEP_PATCH")
    fi
  }

  while true; do
    MODE_STEP="$NEXT_MODE"

    if [ "$STEP" -ge "$MAX_STEPS" ]; then
      echo "  ✗ Max total steps ($MAX_STEPS) reached"
      break
    fi

    if [ "$MODE_STEP" = "fixer" ]; then
      if [ "$FIXER_COUNT" -ge "$MAX_PASSES" ]; then
        echo "  ✗ Max fixer passes ($MAX_PASSES) reached"
        break
      fi
      FIXER_COUNT=$((FIXER_COUNT + 1))
    else
      VERIFY_COUNT=$((VERIFY_COUNT + 1))
    fi

    STEP=$((STEP + 1))
    LAST_MODE="$MODE_STEP"

    echo "── Step $STEP ($MODE_STEP) ──────────────────────────────────"

    if [ "$MODE_STEP" = "verifier" ]; then
      ACTIVE_TOOLS="$TOOLS_VERIFIER"
    else
      ACTIVE_TOOLS="$TOOLS_FIXER"
    fi

    if [ "$STEP" -gt 1 ]; then
      NEW_CHANGES=$(git diff --name-only 2>/dev/null || true)
      NEW_STAGED=$(git diff --cached --name-only 2>/dev/null || true)
      ALL_NEW=$(printf '%s\n%s' "$NEW_CHANGES" "$NEW_STAGED" | sort -u | grep -v '^$' || true)
      if [ -n "$ALL_NEW" ]; then
        MERGED=$(printf '%s\n%s' "$CHANGED_FILES" "$ALL_NEW" | sort -u | grep -v '^$' || true)
        if [ "$MERGED" != "$CHANGED_FILES" ]; then
          CHANGED_FILES="$MERGED"
          FILE_COUNT=$(echo "$CHANGED_FILES" | wc -l | tr -d ' ')
          echo "  ▸ Updated file list ($FILE_COUNT files after rescan)"
        fi
      fi
    fi

    PRE_DIFF_FILE=""
    if [ "$MODE_STEP" = "fixer" ]; then
      PRE_DIFF_FILE=$(mktemp "$LOG_DIR/pre-diff-XXXXXX")
      _cleanup_files+=("$PRE_DIFF_FILE")
      git diff HEAD > "$PRE_DIFF_FILE" 2>/dev/null || git diff > "$PRE_DIFF_FILE" 2>/dev/null || true
    fi

    BUILD_BLOCK=""
    if [ -n "$BUILD_CHECK_RESULTS" ]; then
      BUILD_BLOCK="
PRE-AUDIT BUILD CHECK RESULTS:
$BUILD_CHECK_RESULTS
Note: These checks ran outside the AI before audit started. Review results but
do not re-run them unless you changed the relevant files during this pass."
    fi

    FEED_FORWARD=""
    if [ -n "$PREV_SUMMARY" ]; then
      FEED_FORWARD="
PREVIOUS PASS SUMMARY:
$PREV_SUMMARY"
    fi

    if [ "$MODE_STEP" = "verifier" ]; then
      PASS_CONTEXT="You are VERIFYING fixes made by a previous auditor. You have READ-ONLY tools.
$FEED_FORWARD"

      PROMPT="Code verifier (READ-ONLY).
$(sprintbias_orient)
$(sprintbias_policy audit)

$TASK_BLOCK
$PASS_CONTEXT

CHANGED FILES:
$CHANGED_FILES

1. Read changed files and trace imports/references.
2. Verify: correctness, conventions, safety.
$BUILD_BLOCK

Your response's VERY LAST line must be the verdict and nothing after it, in
exactly this form — the literal word VERDICT, a colon, a space, then ONE
uppercase token, no bold, no punctuation, no trailing text:
VERDICT: PASS    (fixes hold up)   or   VERDICT: FAIL   (issues remain)"

    else
      if [ "$STEP" -eq 1 ]; then
        PASS_CONTEXT="This is the first audit pass. Act with bias toward action:
when the touched lines have a clear best-practice fix, apply it and move on;
save deeper investigation for the genuinely open calls."
      else
        PASS_CONTEXT="This is fixer pass $FIXER_COUNT. A previous pass identified issues.
$FEED_FORWARD

Focus on the specific issues identified above. Fix them if you can."
      fi

      PROMPT="Code auditor with FRESH EYES.
$(sprintbias_orient)
$(sprintbias_policy audit)

$TASK_BLOCK
$PASS_CONTEXT

CHANGED FILES:
$CHANGED_FILES

${CURRENCY_RULE:+$CURRENCY_RULE

}1. Audit the touched lines: correctness, conventions, style, build, safety.
   Apply the clear best-practice fix as you find it — don't defer.
2. Before a fix that could ripple, grep for imports/references to that changed
   file to confirm no caller breaks. Scope this check to the fix in hand, not
   the whole tree — it serves a fix already forming, not open-ended exploration.
$BUILD_BLOCK

You have ~$MAX_TURNS turns — enough to fix the touched lines and reach a verdict.
Finish inside that budget: act decisively rather than deepening open-endedly.
Raising SPRINTBIAS_AUDIT_MAX_TURNS is a last resort, not your first move.

$RULES_BLOCK

End with a '## Summary' section. Then your VERY LAST line must be the verdict
and nothing after it, in exactly this form — the literal word VERDICT, a colon,
a space, then ONE uppercase token, no bold, no punctuation, no trailing text:
VERDICT: PASS
Choose the token by meaning — PASS: no issues · FIXED: fixed all you found ·
FAIL: couldn't fix all · BLOCKED: needs a human."
    fi

    LOG_FILE="$LOG_DIR/log-polish-code-${_log_name%.md}-step${STEP}-${MODE_STEP}-$TIMESTAMP_BASE.json"

    sprintbias_run -p "$PROMPT" ${_handoff_args[@]+"${_handoff_args[@]}"} \
      ${_model_args[@]+"${_model_args[@]}"} \
      ${_budget_args[@]+"${_budget_args[@]}"} \
      --tools "$ACTIVE_TOOLS" \
      --permissions "$PERMISSIONS" \
      --max-turns "$MAX_TURNS" \
      --output-format json >"$LOG_FILE" 2>/dev/null || true

    # One read of the run's result: outcome + the text to grep a verdict from.
    sprintbias_interpret_run "$LOG_FILE"

    # An aborted step (max-turns / CLI error) leaves the fixer's edits on disk.
    # Re-running the whole loop just hits the same wall — but the work already
    # landed is real, so salvage it: bank this step's delta, verify what landed
    # in ONE bounded pass, then report honestly. Salvage is a single recovery
    # pass, never a new retry loop.
    if [ "$SPRINTBIAS_RUN_OUTCOME" != "finished" ]; then
      ABORT_OUTCOME="$SPRINTBIAS_RUN_OUTCOME"
      ABORT_LOG="$LOG_FILE"
      echo "  ⚠ Step did not finish — $(sprintbias_run_hint "$ABORT_OUTCOME")"

      # Bank whatever the fixer landed before it aborted. The pre-diff exists
      # only for fixer steps (the verifier is read-only), so a verifier-step
      # abort has no new delta to capture.
      if [ "$MODE_STEP" = "fixer" ] && [ -n "$PRE_DIFF_FILE" ]; then
        _capture_step_delta "$PRE_DIFF_FILE" "$STEP"
        if [ -n "$STEP_DELTA" ]; then
          ANY_EDITS_LANDED=1
          echo "  ▸ Landed edits banked in $(basename "$STEP_PATCH")"
        else
          echo "  ▸ No new edits had landed when the step aborted"
        fi
      elif [ -n "$PRE_DIFF_FILE" ]; then
        rm -f "$PRE_DIFF_FILE"; _cleanup_files=()
      fi

      # Verify what actually landed before reporting out. One bounded pass:
      #  - nothing landed across the run → nothing to verify.
      #  - the verifier itself aborted → don't re-run the thing that just failed
      #    (the double-abort guard); record the edits as unverified.
      #  - a fixer aborted with edits on disk → run ONE salvage verifier.
      if [ "$ANY_EDITS_LANDED" -ne 1 ]; then
        SALVAGE_VERIFY="no edits landed — nothing to verify"
      elif [ "$MODE_STEP" != "fixer" ]; then
        SALVAGE_VERIFY="landed edits unverified — the verifier pass aborted"
        echo "  ⚠ Verifier aborted — landed edits remain unverified"
      else
        echo "── Salvage verify ──────────────────────────────────────"
        SALVAGE_LOG="$LOG_DIR/log-polish-code-${_log_name%.md}-salvage-$TIMESTAMP_BASE.json"
        SALVAGE_PROMPT="Code verifier (READ-ONLY).
$(sprintbias_orient)
$(sprintbias_policy audit)

A previous fixer pass was cut short mid-edit, so its changes landed on disk
but were never verified. Verify ONLY what actually landed.

$TASK_BLOCK

CHANGED FILES:
$CHANGED_FILES

1. Read changed files and trace imports/references.
2. Verify: correctness, conventions, safety.
$BUILD_BLOCK

Your response's VERY LAST line must be the verdict and nothing after it, in
exactly this form — the literal word VERDICT, a colon, a space, then ONE
uppercase token, no bold, no punctuation, no trailing text:
VERDICT: PASS    (landed edits hold up)   or   VERDICT: FAIL   (issues remain)"

        sprintbias_run -p "$SALVAGE_PROMPT" ${_handoff_args[@]+"${_handoff_args[@]}"} \
          ${_model_args[@]+"${_model_args[@]}"} \
          ${_budget_args[@]+"${_budget_args[@]}"} \
          --tools "$TOOLS_VERIFIER" \
          --permissions "$PERMISSIONS" \
          --max-turns "$MAX_TURNS" \
          --output-format json >"$SALVAGE_LOG" 2>/dev/null || true

        sprintbias_interpret_run "$SALVAGE_LOG"
        if [ "$SPRINTBIAS_RUN_OUTCOME" = "finished" ]; then
          _sv=$(printf '%s' "$SPRINTBIAS_RUN_VERDICT_TEXT" | sprintbias_parse_verdict 'PASS|FAIL')
          case "$_sv" in
            PASS) SALVAGE_VERIFY="verified — landed edits hold up (PASS)" ;;
            FAIL) SALVAGE_VERIFY="verified — landed edits have open issues (FAIL)" ;;
            *)    SALVAGE_VERIFY="verifier ran but wrote no clear verdict" ;;
          esac
          echo "  Salvage verify: ${_sv:-UNCLEAR}"
        else
          # Double-abort: the salvage verifier itself did not finish. Record
          # once and stop — no new retry loop.
          SALVAGE_VERIFY="landed edits unverified — the salvage verifier also $(sprintbias_run_hint "$SPRINTBIAS_RUN_OUTCOME")"
          echo "  ⚠ Salvage verifier also did not finish — landed edits remain unverified"
        fi
      fi

      VERDICT="ABORTED"
      break
    fi

    STEP_VERDICT=$(printf '%s' "$SPRINTBIAS_RUN_VERDICT_TEXT" | sprintbias_parse_verdict 'PASS|FIXED|FAIL|BLOCKED')
    [ -z "$STEP_VERDICT" ] && STEP_VERDICT="UNCLEAR"

    echo "  Result: $STEP_VERDICT"

    if [ "$MODE_STEP" = "fixer" ] && [ -n "$PRE_DIFF_FILE" ]; then
      _capture_step_delta "$PRE_DIFF_FILE" "$STEP"
      DIFF_DELTA="$STEP_DELTA"

      if [ -n "$DIFF_DELTA" ]; then
        ANY_EDITS_LANDED=1
        echo "  ▸ Changes captured in $(basename "$STEP_PATCH")"
      fi

      if [ -z "$DIFF_DELTA" ]; then
        if [ "$STEP_VERDICT" = "FAIL" ]; then
          echo "  ⚠ FAIL with no actual changes — escalating to BLOCKED"
          STEP_VERDICT="BLOCKED"
        elif [ "$STEP_VERDICT" = "FIXED" ]; then
          echo "  ⚠ FIXED with no actual changes — treating as PASS"
          STEP_VERDICT="PASS"
        fi
      fi
    fi

    PREV_SUMMARY="$SPRINTBIAS_RUN_SUMMARY"

    case "$STEP_VERDICT" in
      PASS)
        VERDICT="PASS"
        if [ "$MODE_STEP" = "verifier" ]; then
          echo "  ✓ Verified — audit complete"
        else
          echo "  ✓ Clean pass — no issues found"
        fi
        break
        ;;
      FIXED)
        VERDICT="FIXED"
        if [ "$MODE_STEP" = "verifier" ]; then
          echo "  ✓ Verified (verifier reported FIXED) — audit complete"
          VERDICT="PASS"
          break
        else
          echo "  ▸ Issues fixed — scheduling verify pass"
          NEXT_MODE="verifier"
        fi
        ;;
      FAIL)
        VERDICT="FAIL"
        if [ "$MODE_STEP" = "verifier" ]; then
          echo "  ⚠ Verification failed — scheduling fixer pass"
          NEXT_MODE="fixer"
        else
          echo "  ⚠ Issues remain — re-running fixer"
          NEXT_MODE="fixer"
        fi
        ;;
      BLOCKED)
        VERDICT="BLOCKED"
        echo "  ✗ Blocked — the fixer could not finish this pass"
        break
        ;;
      *)
        echo "  ? Could not parse verdict — treating as FAIL"
        VERDICT="UNCLEAR"
        NEXT_MODE="fixer"
        ;;
    esac
  done

  echo ""

  # Banked patches as one comma-joined list, step order (empty when none).
  _banked=""
  for _p in ${BANKED_PATCHES[@]+"${BANKED_PATCHES[@]}"}; do
    _banked="${_banked:+$_banked, }$_p"
  done

  if [ -n "$TASK_FILE" ]; then
    if [ "$VERDICT" = "ABORTED" ]; then
      # Honest partial-work record: never a clean PASS, never a silent ERROR that
      # implies nothing happened. Mirror the deep-judge's aborted-note posture —
      # name the abort, the edits that landed, and what the verifier found.
      {
        echo ""
        if [ "$ANY_EDITS_LANDED" -eq 1 ]; then
          echo "## Audit (aborted — fixes landed)"
        else
          echo "## Audit (aborted — no fixes landed)"
        fi
        echo ""
        echo "- **Outcome**: the audit $(sprintbias_run_hint "$ABORT_OUTCOME")"
        echo "- **Steps run**: $STEP ($FIXER_COUNT fixer + $VERIFY_COUNT verifier)"
        echo "- **Final mode**: ${LAST_MODE:-$MODE_STEP}"
        echo "- **Edits landed**: $([ "$ANY_EDITS_LANDED" -eq 1 ] && echo yes || echo no)"
        [ -n "$_banked" ] && echo "- **Delta banked**: $_banked"
        echo "- **Verifier**: ${SALVAGE_VERIFY:-unverified — verifier could not run}"
        [ -n "$ABORT_LOG" ] && echo "- **Log**: $ABORT_LOG"
        [ -n "$SALVAGE_LOG" ] && echo "- **Log**: $SALVAGE_LOG"
        echo "- **Date**: $(date +%Y-%m-%d)"
        echo "- **Files audited**: $FILE_COUNT"
        echo "- **Context source**: $CONTEXT_SOURCE"
      } >> "$TASK_FILE"
    else
      {
        echo ""
        echo "## Audit"
        echo ""
        echo "- **Steps run**: $STEP ($FIXER_COUNT fixer + $VERIFY_COUNT verifier)"
        echo "- **Final verdict**: $VERDICT"
        echo "- **Final mode**: ${LAST_MODE:-$MODE_STEP}"
        echo "- **Date**: $(date +%Y-%m-%d)"
        echo "- **Files audited**: $FILE_COUNT"
        echo "- **Context source**: $CONTEXT_SOURCE"
        if [ -n "$BUILD_CHECK_RESULTS" ]; then
          echo "- **Build checks**: $(echo "$BUILD_CHECK_RESULTS" | head -1 | tr -d '\n')"
        fi
      } >> "$TASK_FILE"
    fi
  fi

  # The exact re-run command: the task file, the explicit files, or none (diff).
  _code_cmd="./sprint.sh polish --code"
  if [ -n "$TASK_FILE" ]; then _code_cmd="$_code_cmd $TASK_FILE"
  elif [ ${#EXPLICIT_FILES[@]} -gt 0 ]; then _code_cmd="$_code_cmd ${EXPLICIT_FILES[*]}"; fi

  case "$VERDICT" in
    PASS)
      echo "✓ Code audit passed ($STEP step(s): $FIXER_COUNT fixer + $VERIFY_COUNT verifier)"
      _pid="$(basename "${TASK_FILE:-}" | grep -oE '^[0-9]+' || true)"
      echo "  Next: ./sprint.sh promote${_pid:+ $_pid}   # close it when its Tests pass"
      exit 0
      ;;
    ABORTED)
      # ABORT_OUTCOME is the abort kind captured before the salvage verify ran
      # (which overwrote SPRINTBIAS_RUN_OUTCOME), so the report stays honest.
      echo "⚠ Code audit aborted — $(sprintbias_run_hint "$ABORT_OUTCOME") (after $STEP step(s))"
      if [ "$ANY_EDITS_LANDED" -eq 1 ]; then
        echo "  Fixes already landed — they were kept, not thrown away."
        [ -n "$_banked" ] && echo "    Banked delta: $_banked"
        echo "    Verifier: ${SALVAGE_VERIFY:-unverified — verifier could not run}"
      else
        echo "  No edits had landed when it aborted."
      fi
      [ -n "$ABORT_LOG" ] && echo "  Log: $ABORT_LOG"
      [ -n "$SALVAGE_LOG" ] && echo "  Log: $SALVAGE_LOG"
      case "$ABORT_OUTCOME" in
        no_start)
          echo "  Confirm the '$SPRINTBIAS_CLI' CLI is installed and authenticated, then re-run:"
          echo "    $_code_cmd" ;;
        *)
          # --code IS the edit-now lever: re-run it to push the banked work
          # forward — it picks up from what already landed. Raising the turn
          # budget is the last resort, only if it keeps stalling on one step.
          echo "  Push the banked work forward — re-run to continue from what landed:"
          echo "    $_code_cmd"
          echo "  Only if it keeps hitting the wall on the same step, give it more room:"
          echo "    SPRINTBIAS_AUDIT_MAX_TURNS=60 $_code_cmd" ;;
      esac
      exit 1
      ;;
    UNCLEAR)
      echo "? Code audit finished but its final line held no VERDICT token after $STEP step(s)."
      echo "  It ran to completion — a formatting slip, not a crash."
      echo "  Inspect the log tail in $LOG_DIR/, then re-run: $_code_cmd"
      exit 1
      ;;
    *)
      echo "⚠ Code audit completed with warnings after $STEP step(s)"
      echo "  Final verdict: $VERDICT — the audit logs are in $LOG_DIR/"
      echo "  Read the last one, then push the work forward:  $_code_cmd"
      exit 1
      ;;
  esac
fi

# ═════════════════════════════════════════════════════════════════════
# MODE: judge — deep single-piece judgment → delegate to polish-judge.sh
# ═════════════════════════════════════════════════════════════════════
# The excellence deep-judge has one home: polish-judge.sh (so does `plan polish`,
# which routes there per member). This mode only classifies the CLI arguments
# (done above) and hands the resolved target off — the guard, the scoping, the
# ## Excellence append, and enhancement filing all live in that one script.
if [ "$MODE" = "judge" ]; then
  _judge_args=()
  [ "$FORCE" -eq 1 ] && _judge_args+=(--force)
  [ -n "$TASK_FILE" ] && _judge_args+=(--task "$TASK_FILE")
  # --model already exported SPRINTBIAS_MODEL_DEFAULT above; the child inherits it.
  exec bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/polish-judge.sh" \
    ${_judge_args[@]+"${_judge_args[@]}"} \
    ${EXPLICIT_FILES[@]+"${EXPLICIT_FILES[@]}"}
fi

# ═════════════════════════════════════════════════════════════════════
# MODE: sweep — serialized refine pass over review/ (original polish)
# ═════════════════════════════════════════════════════════════════════
MODEL="$(sprintbias_tier_model POLISH)"
TOOLS="Read,Edit,Grep,Glob,Bash,Agent"
PERMISSIONS="auto"
# Tunable so a max-turns abort has a real next step (see _route_refine).
MAX_TURNS="${SPRINTBIAS_AUDIT_MAX_TURNS:-30}"
PROTOCOL="docs/sprintbias/ai/refine.md"

REVIEW_DIR="docs/tasks/review"
NEXT_DIR="docs/tasks/next"
BLOCKED_DIR="docs/tasks/blocked"
LOG_DIR="docs/tmp"

if [ ! -f "$PROTOCOL" ]; then
  echo "✗ Protocol file missing: $PROTOCOL" >&2
  exit 1
fi
for dir in "$REVIEW_DIR" "$NEXT_DIR"; do
  if [ ! -d "$dir" ]; then
    echo "✗ Missing directory: $dir" >&2
    exit 1
  fi
done
mkdir -p "$LOG_DIR" "$BLOCKED_DIR"

AI_MODE="$(sprintbias_ai_mode)"

TASK_FILES=()
while IFS= read -r f; do
  sprintbias_is_task_name "${f##*/}" || continue
  # A plan's human test is the person's to run, not work to polish.
  sprintbias_is_human_task "$f" && continue
  TASK_FILES+=("$f")
done < <(
  ls -1 "$REVIEW_DIR"/*.md 2>/dev/null \
    | sed 's|.*/||' \
    | sort -t- -k1,1n \
    | sed "s|^|$REVIEW_DIR/|"
)

if [ ${#TASK_FILES[@]} -eq 0 ]; then
  echo "No tasks in $REVIEW_DIR — nothing to polish. Build some:  ./sprint.sh work"
  exit 0
fi

# The round cap keys on the **Reworked**: header integer — state that ONLY
# polish increments — never on '## Rework'/'## Refine' headings in the body
# (those can be written by a pre-work gate pass, a chat walk, or a hand edit,
# so counting them skips tasks polish never actually judged). A missing field
# reads as 0, so legacy review/ tasks become judgeable again rather than being
# back-counted from old headings.
_rework_count() {
  local n
  n=$(grep -m1 '^\*\*Reworked\*\*:' "$1" 2>/dev/null | sed 's/.*: *//' | tr -d '[:space:]')
  [[ "$n" =~ ^[0-9]+$ ]] || n=0
  echo "$n"
}

# Reopen-confirmation signal: count polish's own '## Rework' sections so the
# runner can confirm the judge actually appended one before it reopens a task.
_rework_sections() { local n; n=$(grep -c '^## Rework' "$1" 2>/dev/null) || true; echo "${n:-0}"; }

# Increment the **Reworked**: header by 1 on a confirmed reopen. The shell owns
# this state write (deterministic beats trusting the model to edit a header
# exactly). A legacy task without the field gets it seeded after **Parent**:.
_bump_reworked() {
  local f="$1" new
  new=$(( $(_rework_count "$f") + 1 ))
  if grep -q '^\*\*Reworked\*\*:' "$f" 2>/dev/null; then
    sed_inplace "s|^\*\*Reworked\*\*:.*|**Reworked**: ${new}|" "$f"
  else
    # Legacy task lacking the field: seed it at the end of the metadata block
    # (the run of '**...**:' header lines), just before the blank line that
    # closes it — so it groups with Feature/Created/… rather than floating.
    awk -v v="$new" '
      !ins && seen && /^[[:space:]]*$/ { print "**Reworked**: " v; ins=1 }
      /^\*\*[^*]+\*\*:/ { seen=1 }
      { print }
      END { if (!ins) exit 3 }
    ' "$f" > "$f.tmp" && mv "$f.tmp" "$f" || {
      rm -f "$f.tmp"
      awk -v v="$new" 'NR==1{print; print "**Reworked**: " v; next} {print}' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    }
  fi
}

ELIGIBLE=()
CAPPED=()
for f in "${TASK_FILES[@]}"; do
  if [ "$FORCE" -ne 1 ] && [ "$(_rework_count "$f")" -ge "$MAX_ROUNDS" ]; then
    CAPPED+=("$f")
  else
    ELIGIBLE+=("$f")
  fi
done

if [ ${#CAPPED[@]} -gt 0 ]; then
  echo "⊘ Skipping ${#CAPPED[@]} task(s) already at the round cap ($MAX_ROUNDS):"
  for f in "${CAPPED[@]}"; do echo "    ${f##*/}"; done
  echo "  Re-polish anyway:  ./sprint.sh polish --force"
  echo ""
fi

TASK_FILES=(${ELIGIBLE[@]+"${ELIGIBLE[@]}"})
if [ ${#TASK_FILES[@]} -eq 0 ]; then
  echo "No eligible tasks to polish in $REVIEW_DIR. Re-polish anyway:  ./sprint.sh polish --force"
  exit 0
fi

COUNT=${#TASK_FILES[@]}
[ "$COUNT" -gt "$MAX_TASKS" ] && COUNT=$MAX_TASKS

echo "▸ $COUNT task(s) queued from $REVIEW_DIR (round cap: $MAX_ROUNDS)"
echo ""

# Stamp one header-style line (**Field**: value) at the end of the task file,
# replacing an earlier stamp of the same field so re-runs never stack them.
_stamp_line() {
  local f="$1" field="$2" value="$3"
  grep -v "^\*\*$field\*\*:" "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  printf '\n**%s**: %s\n' "$field" "$value" >> "$f"
}

# A BLOCKER is a task that cannot be worked as written: write the judge's
# reason as its open question, stamp BLOCKED, and move it to blocked/ where
# chat redefines it.
_block_task() {
  local f="$1" question="$2" today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  printf '\n## Questions\n\n**Status: BLOCKED**\n\n### Questions for the developer\n- %s (polish, %s)\n' \
    "$question" "$today" >> "$f"
  move_file "$f" "$BLOCKED_DIR/${f##*/}"
}

_refine_prompt() {
  local task_file="$1" next_round="$2"
  sprintbias_change_manifest "$task_file"
  local changed="$SPRINTBIAS_CHANGED_FILES"
  local ctx="$SPRINTBIAS_CONTEXT_SOURCE"
  local orient; orient="$(sprintbias_orient)
$(sprintbias_policy audit)"

  # Audit-gated correctness posture, mirroring polish-judge.sh / refine.md:
  # presume correct ONLY when a passing '## Audit' is on file. Otherwise a defect
  # stumbled on cannot PASS — it becomes a Rework item and the task reopens.
  local correctness; correctness="$(sprintbias_correctness_state "$task_file")"
  local correctness_rule
  if [ "$correctness" = "audited" ]; then
    correctness_rule="- Correctness IS established — a code audit (polish --code) passed on this work; judge altitude, not syntax."
  else
    correctness_rule="- Correctness is NOT established (state: $correctness — no passing ## Audit marker). Do NOT presume the work correct: a genuine defect you stumble on cannot PASS — write it as a Rework item (file:line and how to reproduce it) and REOPEN, so work fixes it. Never fix it yourself."
  fi

  local currency; currency="$(sprintbias_currency_block "$task_file" "$changed")"

  local changed_block
  if [ -n "$changed" ]; then
    changed_block="CHANGED FILES (source: $ctx):
$changed"
  else
    changed_block="CHANGED FILES: none detected ($ctx). Infer the change from
the task's ## Completed section and recent git history."
  fi

  cat <<PROMPT
Refine pass on ONE finished task.
${orient}

Follow this protocol exactly. The hard rules:
- You NEVER edit product code — your only write is this task file.
$correctness_rule
- Reopen only when a second execution pass would close a real, bounded gap.
- If you reopen, title the appended section exactly: ## Rework (round $next_round)

PROTOCOL ($PROTOCOL):
---
$(<"$PROTOCOL")
---

TASK FILE: $task_file

ORIGINAL TASK:
---
$(<"$task_file")
---

$changed_block

$currency

Steps:
1. Check the task is current (protocol Method step 1) from the plan, the
   later tasks and the later commits above. If later work replaced it, end with
   VERDICT: OVERWRITTEN — <what replaced it>, and judge nothing else.
2. Read the task (header included), the changed files, and their blast radius.
   Run tests in the foreground and wait for their result.
3. Trace the end-to-end path; judge the excellence dimensions.
4. Decide: PASS, REOPEN, or BLOCKER per the protocol's reopen test. A defect
   is a REOPEN. BLOCKER is only for a task that cannot be worked as written:
   it misses its goal and no bounded Rework closes the gap. Its reason is the
   one question whose answer redefines the task.
5. If REOPEN: use Edit to APPEND a '## Rework (round $next_round)' section to
   $task_file per the protocol — a short Why plus an '**Improve:**' list where
   each unchecked '- [ ]' item is a bold short title + one-line done-look (the
   only remaining-work list; scannable outcomes, not line-specific edit recipes).
   Do not alter the task's existing Done when (automated), ## Completed section, or
   its '**Status: READY**' stamp.
6. Output the report per the protocol. Your VERY LAST line must be the verdict
   and nothing after it:
   VERDICT: PASS | VERDICT: REOPEN — <n> improvement(s) | VERDICT: BLOCKER — <question> | VERDICT: OVERWRITTEN — <what replaced it>
PROMPT
}

if [ "$AI_MODE" = "emit" ]; then
  _orient="$(sprintbias_orient)
$(sprintbias_policy audit)"

  _task_list=""
  for ((i=0; i<COUNT; i++)); do
    _f="${TASK_FILES[$i]}"
    _n=$(( $(_rework_count "$_f") + 1 ))
    _task_list="${_task_list}
- ${_f}  (next round: $_n)"
  done

  _RULES="Follow docs/sprintbias/ai/refine.md exactly. You never edit product
code — your only write is the task file. First check the task is current (its
plan still lists it; no later commit rewrote its code or reversed its Decided
calls); if later work replaced it, end VERDICT: OVERWRITTEN — <what replaced
it> and judge nothing else. Run tests in the foreground and wait for them.
Presume correctness ONLY when a passing '## Audit' is on file; otherwise a
genuine defect you stumble on is a Rework item (file:line and repro), so the
task reopens. BLOCKER is only for a task that cannot be worked as written (it
misses its goal and no bounded Rework closes the gap); its reason is the one
question whose answer redefines it. Reopen only when a
second execution pass would close a real, bounded gap; otherwise PASS. If you
reopen, APPEND a '## Rework (round N)' section (use the next-round number shown
for that task) with a short Why plus an '**Improve:**' list — each unchecked
'- [ ]' item a bold short title + one-line done-look (scannable outcomes, not
edit recipes; the only remaining-work list). Leave the task's existing Done when
(automated), ## Completed, and '**Status: READY**' stamp untouched. End with:
VERDICT: PASS | REOPEN — <n> | BLOCKER — <question> | OVERWRITTEN — <what replaced it>."

  if sprintbias_orchestration_capable; then
    # --parallel/--fast only flips the dispatch wording from sequential
    # ("one subagent, when it returns") to concurrent fan-out. The numeric
    # --jobs cap is a headless-only knob and is deliberately NOT threaded here.
    if [ "$PARALLEL" -eq 1 ]; then
      _dispatch="Fan the judge subagents out CONCURRENTLY: launch one subagent per task
file below at the same time — do not wait for one to return before starting the
next. The judges run in parallel; you serialize only the routing. Each
subagent's entire instruction is:
     \"Refine ONE finished task. Read the task file at <path> and judge it.
$(sprintbias_subagent_no_nest)
$_RULES\"
As each subagent returns, read its task file and route by its verdict:"
    else
      _dispatch="For EACH task file below:
1. Launch a subagent whose entire instruction is:
     \"Refine ONE finished task. Read the task file at <path> and judge it.
$(sprintbias_subagent_no_nest)
$_RULES\"
2. When it returns, read the task file and route by the subagent's verdict:"
    fi
    sprintbias_run -p "You are running the SprintBias polish queue: $COUNT finished
task(s) in review/ to judge.
${_orient}

Judge each task in $(sprintbias_subagent_own_fresh polish) so contexts never mix.
You are the orchestrator — the subagents judge and rewrite; you move the files.

$_dispatch
   - REOPEN (it appended a '## Rework (round N)' section) → increment the
     '**Reworked**:' header integer by 1 (seed the field as 1 if the task
     lacks it), then COMMIT TO SPRINT via the shared gate ONLY:
       bash docs/sprintbias/scripts/promote-to-sprint.sh <path>
     NEVER raw git mv into $NEXT_DIR/. Gate routes READY → next/, BLOCKED →
     blocked/, COMPLETE → review/.
   - PASS    → leave it in $REVIEW_DIR/
   - OVERWRITTEN → append '**Overwritten**: <today> · <what replaced it>' to
     the task and leave it in $REVIEW_DIR/ (promote closes it to done/)
   - BLOCKER → append '## Questions', then '**Status: BLOCKED**', then
     '### Questions for the developer' with the question as one '- ' line;
     move it to $BLOCKED_DIR/ (git mv SRC DEST || mv SRC DEST)
   - no verdict → append '**Repolish**: <today> · <why> · ./sprint.sh polish'
     and leave it in $REVIEW_DIR/

Tasks (in order):$_task_list

When every task is routed, report a one-line summary: how many reopened to
next/, passed, overwritten, blocked (each with ./sprint.sh chat <id>), and left
to repolish. End with the next command: ./sprint.sh work when any reopened,
else ./sprint.sh promote."
  else
    sprintbias_run -p "You are running the SprintBias polish queue: $COUNT finished
task(s) in review/ to judge.
${_orient}

Work the tasks ONE AT A TIME, in the listed order. You have no subagent tool,
so you are the judge, not an orchestrator — after each task, reset your focus
and start the next from a clean slate.

For EACH task file below:
1. Read the task file at <path> and judge it.
$_RULES
2. Route by your verdict:
   - REOPEN (you appended a '## Rework (round N)' section) → increment the
     '**Reworked**:' header integer by 1 (seed the field as 1 if the task
     lacks it), then COMMIT TO SPRINT via the shared gate ONLY:
       bash docs/sprintbias/scripts/promote-to-sprint.sh <path>
     NEVER raw git mv into $NEXT_DIR/. Gate routes READY → next/, BLOCKED →
     blocked/, COMPLETE → review/.
   - PASS    → leave it in $REVIEW_DIR/
   - OVERWRITTEN → append '**Overwritten**: <today> · <what replaced it>' to
     the task and leave it in $REVIEW_DIR/ (promote closes it to done/)
   - BLOCKER → append '## Questions', then '**Status: BLOCKED**', then
     '### Questions for the developer' with the question as one '- ' line;
     move it to $BLOCKED_DIR/ (git mv SRC DEST || mv SRC DEST)
   - no verdict → append '**Repolish**: <today> · <why> · ./sprint.sh polish'
     and leave it in $REVIEW_DIR/

Tasks (in order):$_task_list

When every task is routed, report a one-line summary: how many reopened to
next/, passed, overwritten, blocked (each with ./sprint.sh chat <id>), and left
to repolish. End with the next command: ./sprint.sh work when any reopened,
else ./sprint.sh promote."
  fi
  exit 0
fi

REOPENED=0
declare -a BLOCKER_IDS=()
PASSED=0
BLOCKED=0
UNCLEAR=0
OVERWRITTEN=0
declare -a REPOLISH_LINES=()
TOTAL_START=$SECONDS

_model_args=();  [ -n "$MODEL" ] && _model_args=(--model "$MODEL")
# Budget only on a cap-capable tier (today Claude Code) — see lib.sh.
_budget_args=()
if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_AUDIT:-}" ]; then
  _budget_args=(--budget "$SPRINTBIAS_BUDGET_AUDIT")
fi

# ── Per-task state captured BEFORE any judge runs ──────────────────────
# Log path, next-round number, and the pre-judge '## Rework' section count are
# read up front so a backgrounded judge changes nothing the parent relies on to
# route. Each judge writes ONLY its own task file and its own log; the parent
# parses the verdict and owns every shared mutation (the four counters, the
# **Reworked** bump, and the gate) AFTER a judge returns — exactly the division
# of labour work.sh's _run_task/_route_result give.
LOGS=(); ROUNDS=(); BEFORE=()
for ((i=0; i<COUNT; i++)); do
  LOGS+=("$(sprintbias_log_path polish "${TASK_FILES[$i]##*/}")")
  ROUNDS+=("$(( $(_rework_count "${TASK_FILES[$i]}") + 1 ))")
  BEFORE+=("$(_rework_sections "${TASK_FILES[$i]}")")
done

# Run the refine judge for task i into its OWN log. Backgroundable: it must not
# touch a shared counter or call the gate — those are the parent's job.
_run_refine() {
  local i="$1"
  sprintbias_run -p "$(_refine_prompt "${TASK_FILES[$i]}" "${ROUNDS[$i]}")" \
    --handoff "$(sprintbias_handoff_steps task "${TASK_FILES[$i]}" "./sprint.sh polish $(task_id "${TASK_FILES[$i]}")")" \
    ${_model_args[@]+"${_model_args[@]}"} \
    ${_budget_args[@]+"${_budget_args[@]}"} \
    --tools "$TOOLS" \
    --permissions "$PERMISSIONS" \
    --max-turns "$MAX_TURNS" \
    --output-format json > "${LOGS[$i]}" 2>/dev/null || true
}

# Route task i by the verdict in its log. Runs ONLY in the parent (never
# backgrounded), so REOPENED/PASSED/BLOCKED/UNCLEAR, the **Reworked** bump, and
# gate promotion all stay serialized even under --jobs N — no count is lost to a
# background job and no concurrent git mv reaches the gate.
_route_refine() {
  local i="$1"
  local TASK_FILE="${TASK_FILES[$i]}" TASK_NAME="${TASK_FILES[$i]##*/}"
  local LOG_FILE="${LOGS[$i]}" NEXT_ROUND="${ROUNDS[$i]}" BEFORE_SECTIONS="${BEFORE[$i]}"
  local VERDICT AFTER_SECTIONS
  # One read of the judge's result: outcome + the text to grep a verdict from.
  sprintbias_interpret_run "$LOG_FILE"
  VERDICT=$(printf '%s' "$SPRINTBIAS_RUN_VERDICT_TEXT" | sprintbias_parse_verdict 'PASS|REOPEN|BLOCKER|OVERWRITTEN')
  [ -z "$VERDICT" ] && VERDICT="UNCLEAR"
  # The text after the token: what replaced the work, or the blocking question.
  local REASON
  REASON=$(printf '%s' "$SPRINTBIAS_RUN_VERDICT_TEXT" | { grep -E 'VERDICT:[[:space:]]*(BLOCKER|OVERWRITTEN)' || true; } | tail -1 \
    | sed -E 's/.*VERDICT:[[:space:]]*(BLOCKER|OVERWRITTEN)[[:space:]]*(—|-|:)?[[:space:]]*//')
  local TODAY="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  AFTER_SECTIONS="$(_rework_sections "$TASK_FILE")"

  case "$VERDICT" in
    REOPEN)
      if [ "$AFTER_SECTIONS" -gt "$BEFORE_SECTIONS" ]; then
        _bump_reworked "$TASK_FILE"
        # Re-enter next/ only through the shared gate (same as plan start / chat).
        sprintbias_promote_to_sprint "$TASK_FILE" polish
        case "${SPRINTBIAS_GATE_VERDICT:-}" in
          READY|EMIT)
            REOPENED=$((REOPENED + 1))
            echo "  ↩ Reopened — $(sprintbias_promote_summary "$TASK_NAME") (round $NEXT_ROUND)"
            ;;
          BLOCKED|COMPLETE|PERSON)
            echo "  ↩ Rework written — $(sprintbias_promote_summary "$TASK_NAME") (not queued in next/)"
            ;;
          *)
            echo "  ⚠ Rework written but gate did not promote: $(sprintbias_promote_summary "$TASK_NAME")"
            [ -n "${SPRINTBIAS_GATE_LOG:-}" ] && echo "    Log: $SPRINTBIAS_GATE_LOG"
            echo "    Retry the gate and run it:  ./sprint.sh work ${TASK_NAME%%-*}"
            ;;
        esac
      else
        PASSED=$((PASSED + 1))
        echo "  ⚠ Verdict REOPEN but no '## Rework' section was written — left in review/"
        echo "    Log: $LOG_FILE — re-run the sweep:  ./sprint.sh polish"
      fi
      ;;
    PASS)
      PASSED=$((PASSED + 1))
      echo "  ✓ Meets the bar — left in review/"
      ;;
    OVERWRITTEN)
      OVERWRITTEN=$((OVERWRITTEN + 1))
      _stamp_line "$TASK_FILE" Overwritten "$TODAY · ${REASON:-later work replaced it}"
      echo "  ⤳ Overwritten — ${REASON:-later work replaced it}. Left in review/ for promote"
      ;;
    BLOCKER)
      BLOCKED=$((BLOCKED + 1))
      BLOCKER_IDS+=("${TASK_NAME%%-*}")
      _block_task "$TASK_FILE" "${REASON:-The work misses its goal and no bounded rework closes it: what should this task be? (see $LOG_FILE)}"
      echo "  ✗ Cannot be worked as written — moved to blocked/: ${REASON:-see $LOG_FILE}"
      echo "    Redefine it:  ./sprint.sh chat ${TASK_NAME%%-*}"
      ;;
    *)
      UNCLEAR=$((UNCLEAR + 1))
      local why cmd="./sprint.sh polish"
      if [ "$SPRINTBIAS_RUN_OUTCOME" != "finished" ]; then
        why="judge $(sprintbias_run_hint "$SPRINTBIAS_RUN_OUTCOME")"
        case "$SPRINTBIAS_RUN_OUTCOME" in
          max_turns) cmd="SPRINTBIAS_AUDIT_MAX_TURNS=$((MAX_TURNS * 2)) ./sprint.sh polish" ;;
          no_start)  why="judge never started: check the '$SPRINTBIAS_CLI' CLI is installed and signed in" ;;
        esac
      else
        why="judge finished without a VERDICT line"
      fi
      _stamp_line "$TASK_FILE" Repolish "$TODAY · $why · $cmd"
      REPOLISH_LINES+=("#${TASK_NAME%%-*} → $cmd   ($why; log $LOG_FILE)")
      echo "  ? Not polished — $why. Left in review/ with a **Repolish** note"
      echo "    Re-run:  $cmd"
      ;;
  esac
}

if [ "$PARALLEL" -eq 1 ] && [ "$COUNT" -gt 1 ]; then
  # ── Parallel sweep — fan the judges out, route each as it returns ─────
  # A semaphore keeps at most MAX_JOBS refine calls in flight. Each judge runs
  # backgrounded into its own log; the parent polls, and the instant one exits
  # it routes and counts it — serialized — before topping the pool back up.
  echo "▸ Judging up to $COUNT task(s) concurrently, --jobs $MAX_JOBS..."
  echo ""
  STATE=(); PIDS=()
  for ((i=0; i<COUNT; i++)); do STATE+=(0); PIDS+=(0); done

  # shellcheck disable=SC2154
  trap '
    echo ""; echo "▸ Interrupted — killing background judges..."
    for p in "${PIDS[@]}"; do [ "$p" -ne 0 ] && kill "$p" 2>/dev/null; done
    wait 2>/dev/null
    echo "▸ Tasks left in '"$REVIEW_DIR"'/ for inspection"
    exit 130' INT TERM

  LAUNCHED=0; RUNNING=0; NEXT=0
  _launch_more() {
    while [ "$RUNNING" -lt "$MAX_JOBS" ] && [ "$NEXT" -lt "$COUNT" ]; do
      _run_refine "$NEXT" &
      PIDS[$NEXT]=$!
      STATE[$NEXT]=1
      RUNNING=$((RUNNING + 1)); LAUNCHED=$((LAUNCHED + 1))
      echo "  ▸ Judging $((NEXT + 1))/$COUNT: ${TASK_FILES[$NEXT]##*/} (round ${ROUNDS[$NEXT]})"
      NEXT=$((NEXT + 1))
    done
  }
  _launch_more
  echo ""

  while [ "$RUNNING" -gt 0 ]; do
    _progressed=0
    for ((i=0; i<COUNT; i++)); do
      if [ "${STATE[$i]}" -eq 1 ] && ! kill -0 "${PIDS[$i]}" 2>/dev/null; then
        wait "${PIDS[$i]}" 2>/dev/null || true
        STATE[$i]=2
        RUNNING=$((RUNNING - 1))
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "▸ Judged ${TASK_FILES[$i]##*/} ($((SECONDS - TOTAL_START))s elapsed)"
        _route_refine "$i"
        echo ""
        _progressed=1
      fi
    done
    [ "$_progressed" -eq 1 ] && _launch_more
    [ "$RUNNING" -gt 0 ] && sleep 3
  done

else
  # ── Sequential sweep (default) ───────────────────────────────────────
  for ((i=0; i<COUNT; i++)); do
    TASK_NAME="${TASK_FILES[$i]##*/}"
    N=$((i + 1))
    TASK_START=$SECONDS

    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "▸ Polish $N/$COUNT: $TASK_NAME (round ${ROUNDS[$i]})"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    _run_refine "$i"
    _route_refine "$i"

    TASK_ELAPSED=$((SECONDS - TASK_START))
    echo "⏱ Elapsed: $((TASK_ELAPSED / 60))m $((TASK_ELAPSED % 60))s"
    echo ""
  done
fi

TOTAL_ELAPSED=$((SECONDS - TOTAL_START))
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ Done: $REOPENED reopened → next/, $PASSED passed, $OVERWRITTEN overwritten, $BLOCKED → blocked/, $UNCLEAR to repolish — total $((TOTAL_ELAPSED / 60))m $((TOTAL_ELAPSED % 60))s"
for _bid in ${BLOCKER_IDS[@]+"${BLOCKER_IDS[@]}"}; do
  echo "  ✗ #$_bid blocked, redefine it → ./sprint.sh chat $_bid"
done
for _rl in ${REPOLISH_LINES[@]+"${REPOLISH_LINES[@]}"}; do
  echo "  ? $_rl"
done
if [ "$REOPENED" -gt 0 ]; then
  echo "  ↩ Run ./sprint.sh work to re-execute the $REOPENED reopened task(s)."
else
  echo "  Next: ./sprint.sh promote   # close what passed (Tests green → done/)"
fi
exit
}
