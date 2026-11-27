#!/usr/bin/env bash
# polish.sh — the post-work fixing pass. See: ./sprint.sh help polish
#
#   polish [plan:N | <id>] [--safe] [--jobs N | --fast | --steady]
#       The polish pass (polish-lib.sh): the full suite, one fixing run per
#       lane (audit, breaker, the suite failures it owns), the suite again.
#       Bare: every plan whose members all landed, and the landed tasks in no
#       plan that polish has not seen. --safe reports and files, changes no code.
#
#   polish --code <id|file|task.md> [file...] [-- max-passes]
#       Code-diff audit: fixer/verifier loop that may fix issues inline.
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

# sprintbias_currency_block TASK_FILE CHANGED_FILES -> stdout, a CURRENCY block
# that tells a judge or fixer whether the task still describes today's code:
#   - its plan: the state, and whether the plan still lists the task;
#   - later tasks (landed after it, in any open or done folder) whose
#     ### Files changed overlap its own, with their - Decided: and
#     - Consequence: lines. These
#     are the decision record, committed or not;
#   - commits since it landed that touched its files.
# Shared files every task edits (CHANGELOG.md, task files) never count as
# overlap. Prints a block even when nothing is known, so a prompt always reads
# the same way.
sprintbias_currency_block() {
    local task_file="$1" changed="$2" id plan pfile since files log
    id="$(task_id "$task_file")"
    plan="$(sprintbias_meta_value "$task_file" Plan | tr -d '`*#[:space:]')"
    echo "CURRENCY:"
    if [ -z "$plan" ] || [ "$plan" = "none" ]; then
        echo "- Plan: none"
    elif pfile="$(sprintbias_find_plan "$plan" 2>/dev/null)"; then
        # The folder word status and plan check print (never the coarse
        # "open"); called directly so its globals survive.
        sprintbias_plan_summary "$pfile" >/dev/null
        if sprintbias_plan_member_ids "$pfile" | grep -qx -- "$id"; then
            echo "- Plan: $plan (reads $SPRINTBIAS_PLAN_WORD), lists this task — $pfile"
        else
            echo "- Plan: $plan (reads $SPRINTBIAS_PLAN_WORD), NO LONGER lists this task — $pfile"
        fi
    else
        echo "- Plan: $plan (plan file not found)"
    fi
    since="$(grep -m1 -oiE '^(- )?\*\*proof(\*\*:|:\*\*)[[:space:]]*[0-9]{4}-[0-9]{2}-[0-9]{2}' "$task_file" | grep -oE '[0-9-]{10}' || true)"
    [ -z "$since" ] && since="$(sprintbias_meta_value "$task_file" Created | grep -oE '[0-9-]{10}' || true)"
    files="$(printf '%s\n' "$changed" | grep -vE '^$|^docs/tasks/|(^|/)CHANGELOG\.md$' || true)"
    python3 - "$task_file" "$id" "$since" "$files" <<'PY' || true
import glob, os, re, sys
me, my_id, since, files = sys.argv[1], sys.argv[2], sys.argv[3], set(sys.argv[4].split())
if not files:
    print("- Later tasks on its files: unknown (no file list)"); sys.exit(0)
def changed(text):
    m = re.search(r"(?ms)^### Files changed\s*\n(.*?)(?=^#{2,3} |^\*\*Proof\*\*|\Z)", text)
    out = set()
    for line in (m.group(1).splitlines() if m else []):
        line = re.sub(r"^[-*]\s*", "", line.strip()).strip("`")
        line = re.split(r"\s+[(—-]", line)[0].strip("`")
        if line: out.add(line)
    return out
hits = []
for path in glob.glob("docs/tasks/*/*.md"):
    if os.path.samefile(path, me) or "/.TEMPLATE" in path: continue
    text = open(path, encoding="utf-8", errors="replace").read()
    pm = re.search(r"(?mi)^(?:- )?\*\*proof(?:\*\*:|:\*\*)[ \t]*(\d{4}-\d{2}-\d{2})", text)
    tid = re.match(r"\d+", os.path.basename(path))
    if not tid: continue
    tid = tid.group(0)
    when = pm.group(1) if pm else ""
    later = (when and since and when > since) or (when == since and int(tid) > int(my_id or 0)) \
        or (not when and int(tid) > int(my_id or 0) and "/doing/" in path)
    if not later: continue
    both = sorted(files & changed(text))
    if not both: continue
    title = re.search(r"(?m)^# (?:Task \d+: )?(.*)$", text)
    # A Decided or Consequence bullet may wrap; join its continuation lines.
    decided = [k + ": " + re.sub(r"\s+", " ", d).strip() for k, d in
               re.findall(r"(?m)^\s*-\s*(Decided|Consequence):\s*(.+(?:\n[ \t]+\S.*)*)", text)]
    hits.append((when or "in progress", tid, path.split("/")[2], title.group(1) if title else path, both, decided[:3]))
# A hub file (the manual, a command catalog) is touched by most later tasks;
# overlap there says little. Files 4+ later tasks touched count as hubs.
count = {}
for h in hits:
    for f in h[4]: count[f] = count.get(f, 0) + 1
hubs = {f for f, n in count.items() if n >= 4}
real = [h for h in hits if set(h[4]) - hubs]
if not real:
    print("- Later tasks on its own files: none — no later task changed the code it built.")
else:
    real.sort(reverse=True)
    print("- Later tasks that changed its files (newest first; their decisions are current):")
    for when, tid, folder, title, both, decided in real[:6]:
        print(f"  #{tid} ({folder}, {when}) {title} — {', '.join(f for f in both if f not in hubs)}")
        for d in decided: print(f"    - {d[:240]}")
if hubs:
    print(f"- Shared files many later tasks edited (normal churn, not a reversal): {', '.join(sorted(hubs))}")
PY
    if [ -n "$since" ] && [ -n "$files" ]; then
        # shellcheck disable=SC2086
        log="$(git log --since="$since" --date=short --format='  %h %ad %s' -- $files 2>/dev/null | head -10 || true)"
        if [ -n "$log" ]; then
            echo "- Commits since $since that touched its files (newest first):"
            echo "$log"
        fi
    fi
}

# ── Mode selection ───────────────────────────────────────────────────
CODE_FLAG=0
BREAK_FLAG=0
SAFE=0
_NO_LIMITS=0
MAX_JOBS=2
_JOBS=""
_STEADY=0
MAX_PASSES="${SPRINTBIAS_AUDIT_MAX_PASSES:-3}"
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
      Bare: every plan whose members all landed, and landed tasks in no plan.
      --safe reports and files tasks, and changes no code.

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
    --safe)  SAFE=1; shift ;;
    --max)   _NO_LIMITS=1; shift ;;
    --parallel) shift ;;
    --fast)     MAX_JOBS=4; export SPRINTBIAS_FAST=on; shift ;;
    --steady)   export SPRINTBIAS_FAST=off; _STEADY=1; shift ;;
    --jobs)
      [ $# -lt 2 ] && { echo "✗ --jobs needs a number" >&2; exit 1; }
      _JOBS="$2"; shift 2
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

# Lanes at once: --jobs N, else 4 in fast mode, else 2; --steady one.
if [ -n "$_JOBS" ]; then MAX_JOBS="$_JOBS"
elif [ "$_STEADY" -eq 1 ]; then MAX_JOBS=1
elif sprintbias_fast_on; then MAX_JOBS=4; fi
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

# ═════════════════════════════════════════════════════════════════════
# MODE: pass — the polish pass (polish-lib.sh) on a plan, a task, or every
# ready scope.
# ═════════════════════════════════════════════════════════════════════
if [ "$CODE_FLAG" -eq 0 ]; then
  [ ${#POSITIONAL[@]} -le 1 ] || _usage
  _target="${POSITIONAL[0]:-}"
  # _plan_files PLAN_FILE — the members the pass covers: landed, no human task.
  _plan_files() {
    local mid p
    for mid in $(sprintbias_plan_member_ids "$1"); do
      p="$(sprintbias_task_path "$mid" 2>/dev/null || true)"
      case "$p" in docs/tasks/review/*|docs/tasks/done/*) ;; *) continue ;; esac
      sprintbias_is_human_task "$p" && continue
      sprintbias_has_proof "$p" && printf '%s\n' "$p"
    done
  }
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
        echo "▸ Plan ${_target#plan:} reads $(sprintbias_plan_state "$_pf"), not review: polish runs once every member has landed."
        echo "  next: ./sprint.sh work plan ${_target#plan:}"
        exit 0
      fi
      while IFS= read -r _p; do [ -n "$_p" ] && _files+=("$_p"); done < <(_plan_files "$_pf")
      _pass "plan ${_target#plan:}" "$_pf" ${_files[@]+"${_files[@]}"}
      ;;
    "")
      # Every plan that reads review and is not polished on this code.
      while IFS= read -r _pf; do
        [ -n "$_pf" ] && [ "$(sprintbias_plan_state "$_pf")" = review ] || continue
        sprintbias_polish_fresh "$(sprintbias_polish_key "$_pf")" && continue
        _files=()
        while IFS= read -r _p; do [ -n "$_p" ] && _files+=("$_p"); done < <(_plan_files "$_pf")
        [ ${#_files[@]} -gt 0 ] && _pass "plan $(sprintbias_plan_file_id "$_pf")" "$_pf" "${_files[@]}"
      done < <(sprintbias_plan_files 2>/dev/null)
      # Landed tasks in no open plan that polish has not seen.
      _files=()
      for _p in docs/tasks/review/*.md; do
        [ -f "$_p" ] && sprintbias_is_task_name "${_p##*/}" || continue
        sprintbias_in_open_plan "$_p" && continue
        sprintbias_is_human_task "$_p" && continue
        sprintbias_has_proof "$_p" || continue
        grep -q '^\*\*Polished\*\*:' "$_p" && continue
        _files+=("$_p")
      done
      [ ${#_files[@]} -gt 0 ] && _pass "the tasks in no plan" "" "${_files[@]}"
      ;;
    *)
      _p="$_target"; [ -f "$_p" ] || _p="$(sprintbias_task_path "$_target" 2>/dev/null || true)"
      case "$_p" in
        docs/tasks/review/*|docs/tasks/done/*|./docs/tasks/review/*|./docs/tasks/done/*) ;;
        "") echo "✗ No task $_target found." >&2; exit 1 ;;
        *) echo "✗ $_p has not landed; polish checks review/ or done/ work. Land it first: ./sprint.sh work $_target" >&2; exit 1 ;;
      esac
      _pass "task #$(task_id "$_p")" "" "$_p"
      ;;
  esac
  if [ "$_scopes" -eq 0 ]; then
    echo "▸ Nothing to polish: no plan reads review unpolished, and no landed task in no plan is new."
    echo "next: ./sprint.sh status"
  elif [ "$_rc" -eq 0 ]; then
    echo "next: ./sprint.sh promote   # sign off (plans: ./sprint.sh promote plan:N)"
  else
    echo "next: ./sprint.sh work   # build what polish filed, then polish again"
  fi
  exit "$_rc"
fi

# --code: classify positionals into TASK_FILE / EXPLICIT_FILES.
TASK_FILE=""
EXPLICIT_FILES=()
_resolved=""
RESOLVED_ID=""   # the id typed for the target task, for copy-pasteable guidance

for p in "${POSITIONAL[@]+"${POSITIONAL[@]}"}"; do
  if [ -f "$p" ]; then
    if [[ "$p" == *.md ]] && [ -z "$TASK_FILE" ] && [ ${#EXPLICIT_FILES[@]} -eq 0 ]; then
      TASK_FILE="$p"
    else
      EXPLICIT_FILES+=("$p")
    fi
  elif [[ "$p" =~ ^[0-9]+$ ]]; then
    # A bare number names a task; once a target is set, a trailing number is
    # the max-passes count, never a second target.
    if [ "$CODE_FLAG" -eq 1 ] && { [ -n "$TASK_FILE" ] || [ ${#EXPLICIT_FILES[@]} -gt 0 ]; }; then
      MAX_PASSES="$p"
    elif _resolved=$(sprintbias_task_path "$p") && [ -n "$_resolved" ]; then
      if [[ "$_resolved" == *.md ]] && [ -z "$TASK_FILE" ] && [ ${#EXPLICIT_FILES[@]} -eq 0 ]; then
        TASK_FILE="$_resolved"
        [ -z "$RESOLVED_ID" ] && RESOLVED_ID="$p"
      else
        EXPLICIT_FILES+=("$_resolved")
      fi
      echo "▸ Task $p → $_resolved" >&2
    else
      echo "✗ No task $p found." >&2
      exit 1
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

MODE="code"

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
  [ -n "${TASK_FILE:-}" ] && _handoff_args=(--handoff "$(sprintbias_handoff_steps task "$TASK_FILE" "./sprint.sh polish --code $(task_id "$TASK_FILE")")")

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

exit
}
