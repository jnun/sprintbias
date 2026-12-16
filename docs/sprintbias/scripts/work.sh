#!/usr/bin/env bash
# work.sh — Execute tasks from next/. See: ./sprint.sh help work

# The braces make bash parse the whole script first, so edits mid-run are safe.
{
set -euo pipefail

_sb_here="${BASH_SOURCE[0]%/*}"; [ "$_sb_here" != "${BASH_SOURCE[0]}" ] || _sb_here=.
source "$_sb_here/../lib.sh"
PROOF_SCRIPT="$_sb_here/proof.sh"
# The shared gate (gate-lib.sh, also run by `plan start`); work N screens a task through it.
source "$_SPRINTBIAS_LIB_DIR/scripts/gate-lib.sh"
source "$_SPRINTBIAS_LIB_DIR/scripts/work-lib.sh"

# ── Argument parsing ────────────────────────────────────────────────
# One plan-target reader (lib.sh): plan N / plan:N is a plan; a bare number is
# a task. A bare N with no task but a plan N stops with "Did you mean".
sprintbias_plan_args --bare "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
MAX_TASKS=999 PARALLEL=0 MAX_JOBS=2 NO_BREAK=0 FORCE=0 DRY_RUN=0 _NO_LIMITS=0 _STEADY=0
_next_is_jobs=0 _next_is_count=0 _next_is_plan=0
# Bare numbers are task ids (work N, work N M …: _SINGLE); `count N` caps the
# run; `plan N` narrows the queue to plan N's members while the rest of next/ waits.
TASK_IDS=() _SINGLE=0 PLAN_ID="" _JOBS=""
# _ids_only TOKEN — the matrix's Several ids rule: an id list takes ids and flags only.
_ids_only() {
  echo "Usage: ./sprint.sh work <id> [<id> …]   (ids only — '$1' is not a task id)" >&2
  exit 1
}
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
    count)      [ ${#TASK_IDS[@]} -eq 0 ] || _ids_only "$arg"; _next_is_count=1 _counted=1 ;;
    # Bare numbers are TASK IDS — work just those tasks; a repeat runs once.
    [0-9]*)
      [[ "$arg" =~ ^[0-9]+$ ]] || _ids_only "$arg"
      TASK_IDS+=("$arg")
      ;;
    # No silent ignore: an unknown flag or stray token is a mistake, not a no-op.
    -*|"") echo "✗ Unknown argument: $arg" >&2; echo "  See: ./sprint.sh help work" >&2; exit 1 ;;
    *) [ ${#TASK_IDS[@]} -eq 0 ] || _ids_only "$arg"
       echo "✗ Unknown argument: $arg" >&2; echo "  See: ./sprint.sh help work" >&2; exit 1 ;;
  esac
done
[ "$_next_is_jobs" -eq 1 ] && { echo "✗ --jobs needs a number" >&2; exit 1; }
# 012 and 12 repeat one id: it runs once, kept as typed so 012-x.md resolves.
if [ ${#TASK_IDS[@]} -gt 1 ]; then sprintbias_ids "${TASK_IDS[@]}"; TASK_IDS=("${_sb_ids[@]}"); fi
[ "$_next_is_count" -eq 1 ] && { echo "✗ count needs a number: ./sprint.sh work count N" >&2; exit 1; }
[ "$_next_is_plan" -eq 1 ] && { echo "✗ plan needs a number: ./sprint.sh work plan N" >&2; exit 1; }
[ -n "$PLAN_ID" ] && [ ${#TASK_IDS[@]} -gt 0 ] && { echo "✗ work takes task ids or plan N, not both" >&2; exit 1; }
# An id list takes ids and flags only, before or after `count N`.
[ -n "${_counted:-}" ] && [ ${#TASK_IDS[@]} -gt 0 ] && _ids_only count
# The pipeline (pipeline.sh) checks the flags it forwards before its first pass: parse, then stop.
[ -n "${_SPRINTBIAS_ARGS_ONLY:-}" ] && exit 0
unset _next_is_jobs _next_is_count _next_is_plan

NEXT_DIR="docs/tasks/next"
WORKING_DIR="docs/tasks/doing"
REVIEW_DIR="docs/tasks/review"
BACKLOG_DIR="docs/tasks/backlog"
LOG_DIR="docs/tmp"
# Basenames that land in review/ this run (human sign-off or ship).
TO_REVIEW=()
# Tasks that did NOT complete this run (hard fail, incomplete, budget, or
# held on the person's decision).
# Each element packs "name<US>result<US>dir<US>reason" for the closing recap.
FAIL_DELIM=$'\x1f'
TO_FAIL=()

# ── Config ───────────────────────────────────────────────────────────

# Fast mode runs the queue in parallel at 4 jobs with no flag, and a plan run at 2.
# --jobs N sets the count (whatever its position); --steady runs one task at a time.
[ -n "$_JOBS" ] && MAX_JOBS="$_JOBS"
sprintbias_fast_parallel "$_STEADY" "$PLAN_ID"
unset _STEADY _JOBS

# Breaker: BREAK=on (the default) runs it after every task lands, plan members
# included (_break_this; a plan's test task builds nothing and gets none);
# off or --no-break skips it.
BREAK_MODE="$(sprintbias_break_mode)"
RUN_BREAK=0
[ "$NO_BREAK" -eq 0 ] && [ "$BREAK_MODE" != off ] && RUN_BREAK=1

# Checks: the Check: lines in the policy docs, read once per run. They run as
# each task lands (_post_land) and again at ship.
_CHECKS_LIST="$(sprintbias_policy_checks)"

# Strip the task template's authoring scaffolding (its <!-- … --> guidance
# comments, the after-work how-to block, the "AI:" footer) from a task file:
# dead weight on every later read. An author's own HTML notes survive. Idempotent.
sprintbias_scrub_template_scaffold() {
    local file="$1" tmp
    [ -f "$file" ] || return 0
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

# The write side of build.md ## Docs in step: the governing list and the Doc
# follow-ups format, for work (exec + emit). sprintbias_file_doc_followups
# files follow-ups into one backlog task per document, so no gap is lost in done/.
sprintbias_doc_sync_rule() {
    local ph _sb_pdoc text list="\`docs/sprintbias/guides/build.md\`, \`test.md\`, \`audit.md\`"
    for ph in build test audit; do
        _sprintbias_policy_doc_v "$ph" && list="$list, $_sb_pdoc"
    done
    [ -f "$SPRINTBIAS_PROJECT_MAP" ] || printf '%s\n' "build.md ## Docs in step says which sources you update and which go under ### Doc follow-ups."
    printf '%s\n' "Governing sources, the instruction files (CLAUDE.md, AGENTS.md) and the" "policy docs:" "$list"
    # read, not cat: the text prints with no process.
    IFS= read -r -d '' text <<'EOF' || true
stay as written, each rule and its Check: line; a change one needs is a Doc
follow-up, because only a person changes a rule. The format:

### Doc follow-ups
- `path` — what needs to change and why

A standard you wrote or improved under **Standards:** is part of this task.
Leave it out when there is none.
EOF
    printf '%s' "$text"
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
# is the backstop. --max clears the budget caps (exported empty, so the breaker
# runs uncapped too).
if [ "$_NO_LIMITS" -eq 1 ]; then
  export SPRINTBIAS_BUDGET_WORK="" SPRINTBIAS_BUDGET_AUDIT="" SPRINTBIAS_BUDGET_BREAK=""
fi
unset _NO_LIMITS

# ── Preflight ───────────────────────────────────────────────────────
AI_MODE="$(sprintbias_ai_mode)"
# Emit mode says so first (each prompt's banner closes with the exec command);
# a dry run prints no prompts, so it gets no line.
if [ "$AI_MODE" = emit ] && [ "$DRY_RUN" -eq 0 ]; then
  if command -v "$SPRINTBIAS_CLI" >/dev/null 2>&1; then
    echo "▸ Emit mode: the prompts below are for the agent running this session."
  else
    echo "▸ Emit mode: no AI CLI found ($SPRINTBIAS_CLI is not on PATH), so the prompts below are for an agent to run. To run the pipeline yourself, install $SPRINTBIAS_CLI or pick another CLI: ./sprint.sh config"
  fi
fi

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
# … and the words of one held because its proof failed on missing local setup
# (sprintbias_setup_line): the person sets it, then ./sprint.sh proof ID.
_SETUP_WHY="$_UNPROVEN_WHY on local setup"
# _proof_first FILE -> 0 when FILE was held for failing **Tests** with its
# ## Completed written, no Done when box left open, and proof.sh present: a
# re-run proves it first, with no session, and starts one only if the proof
# still fails (_work_task). An open box (a session that ended early mid-task)
# resumes with a session, since a passing proof would land unfinished work.
_proof_first() {
  _held_for_tests "$1" && grep -q '^## Completed' "$1" && [ -f "$PROOF_SCRIPT" ] \
    && ! sprintbias_done_when "$1" | grep -qE '^[[:space:]]*[-*] \[ \]'
}
# … and the words of a task held for new files it left unnamed (_hold_strays); it resumes too.
_STRAY_WHY="left new files it does not name"

# True when FILE carries the _fail_unproven stamp.
_held_for_tests() {
  [ "$(sprintbias_outcome_result "$1")" = failed ] \
    && sprintbias_outcome_field "$1" Reason | grep -qF "$_UNPROVEN_WHY"
}

# A doing/ task an earlier run completed needs only _route_done FILE LINE (to review/,
# ## Outcome dropped); one held for failing **Tests**, no JSON result or new files
# resumes, and lands with no session once proven (_work_task).
_done_in_doing() { grep -q '^## Completed' "$1" 2>/dev/null && ! _held_for_tests "$1" \
  && ! sprintbias_outcome_field "$1" Reason | grep -qF -e "no JSON result" -e "$_STRAY_WHY"; }
_route_done() {
  _strip_outcome "$1"; rm -f "$LOG_DIR/.untracked-$(basename "$1" .md)" "$LOG_DIR/.untracked-$(basename "$1" .md).now"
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

# ── Named tasks (work N, work N M …) ─────────────────────────────────
# `work N` resolves task N wherever it lives, gates and promotes it (and its
# prerequisite chain) as a person would by hand, then narrows the run to that
# queue before the emit/exec branch, so both modes behave alike. Several ids
# resolve one at a time and their files join one queue, so the scheduler
# below orders them (Depends on, then Touching / Uses / Tests overlap).
# The named-task helpers (_named_resolve, _named_recap …) live in work-lib.sh.
_NAMED_FILES=() _NAMED_LEFT=0
_NAMED_NOTES=()   # "id<US>why" for an id this run leaves where it is

# _journal_open -> open this run's journal once (later calls keep it): one
# JSONL record of the run; "run" (this pid), each task_claimed/task_started
# and "run_end" (written on any exit) let sprintbias_run_live tell a live
# doing/ task from an abandoned one. Writing it never fails a run.
RUN_JOURNAL=""
_journal_open() {
  [ -z "$RUN_JOURNAL" ] || return 0
  RUN_JOURNAL="${_SPRINTBIAS_RUN_JOURNAL:-$LOG_DIR/run-work-$(date +%Y%m%d-%H%M%S)-$$.jsonl}"
  unset _SPRINTBIAS_RUN_JOURNAL
  case "$RUN_JOURNAL" in /*) ;; *) RUN_JOURNAL="$PWD/$RUN_JOURNAL" ;; esac
  if { mkdir -p "$LOG_DIR" && : > "$RUN_JOURNAL"; } 2>/dev/null; then _SB_JOURNAL="$RUN_JOURNAL"
  else _SB_JOURNAL="-"; fi
  sprintbias_journal run pid "$$"
  trap 'sprintbias_journal run_end' EXIT
}

if [ ${#TASK_IDS[@]} -gt 0 ]; then
  # A prerequisite named in the list resolves before its dependent, so the
  # typed order never changes the result (ship reads a list the same way).
  [ ${#TASK_IDS[@]} -eq 1 ] || { sprintbias_ids_by_deps "${TASK_IDS[@]}"; TASK_IDS=("${_sb_ids[@]}"); }
  # Exec claims each task as it moves into doing/, before any readiness
  # check, so no other run takes it meanwhile; emit's run ends at its prompt.
  [ "$DRY_RUN" -eq 1 ] || [ "$AI_MODE" = emit ] || _journal_open
  for _nid in "${TASK_IDS[@]}"; do
    [ ${#TASK_IDS[@]} -eq 1 ] || echo "▸ #$_nid"
    _named_resolve "$_nid"
    # One id keeps the one-task run's endings; in a list each id stands alone.
    if [ ${#TASK_IDS[@]} -eq 1 ]; then
      case "$_ONE_RC" in
        1) exit 1 ;;
        2) [ "$DRY_RUN" -eq 1 ] && echo "Next: ./sprint.sh work $_nid"; exit 0 ;;
      esac
    else
      [ "$_ONE_RC" -eq 0 ] || _named_note "$_nid" "$_ONE_WHY"
      echo ""
    fi
  done
  unset _nid
  if [ "$DRY_RUN" -eq 1 ]; then
    if [ ${#TASK_IDS[@]} -eq 1 ]; then echo "Next: ./sprint.sh work ${TASK_IDS[0]}"; exit 0; fi
    _NAMED_DRY=1
  fi
  TASK_FILES=(${_NAMED_FILES[@]+"${_NAMED_FILES[@]}"})
  # The launch count is the queue built here, so no cap is needed.
  MAX_TASKS=999
  _SINGLE=1
  if [ ${#TASK_FILES[@]} -eq 0 ]; then
    _named_recap
    [ "$DRY_RUN" -eq 1 ] && exit 0
    exit 1
  fi
fi

# One queue run owns the checkout. A preview moves nothing, and a single
# task (work <id>) steps around tasks other runs hold, so neither locks.
[ "$DRY_RUN" -eq 1 ] || [ "$_SINGLE" -eq 1 ] || sprintbias_run_lock work "${PLAN_ID:+plan $PLAN_ID}"

# Doc follow-ups recorded by earlier runs (including emit runs, where the
# agent routed the files) file into one backlog task per document before this run starts.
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
    # Plan start adds members (its test task last): read the list again so
    # this run's queue and stall watch hold them.
    _PLAN_MEMBERS=" $(sprintbias_plan_member_ids "$_plan_file" | tr '\n' ' ')"
    break
  done
  unset _plan_file _id
fi
fi
# The one queue builder: next/ in id order, narrowed to plan N's members when
# set. An **Owner**: human task is never agent work: it stays in next/ and
# `_queue_files person` lists it for the end of the run. A task routed to a
# crew member stays in next/ for that member; `_queue_files routed` lists it.
_queue_files() {
  local f kind i nl=$'\n' _sb_tid
  local -a by_id=()
  # Id order read in the shell: names group by numeric id, glob order within one.
  for f in "$NEXT_DIR"/*.md; do
    f="${f##*/}"
    sprintbias_is_task_name "$f" || continue
    sprintbias_id "${f%%-*}"; i="$_sb_tid"
    by_id[$i]="${by_id[$i]:-}$f$nl"
  done
  for i in ${by_id[@]+"${!by_id[@]}"}; do
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      if [ -n "$PLAN_ID" ]; then
        case "$_PLAN_MEMBERS" in *" ${f%%-*} "*) ;; *) continue ;; esac
      fi
      kind=agent
      if sprintbias_is_human_task "$NEXT_DIR/$f"; then kind=person
      elif _routed_to "$NEXT_DIR/$f" >/dev/null; then kind=routed; fi
      [ "$kind" = "${1:-agent}" ] && printf '%s\n' "$NEXT_DIR/$f"
    done <<< "${by_id[$i]}"
  done
  return 0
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
# - Decided: each task's Touching, Uses and Tests scripts are read once and one awk
#   decides every pair (sprintbias_paths_overlap and sprintbias_tests_use rules), because
#   a process per pair made a long queue slow to launch.
_CHAIN=" "
_rank_tasks() {
  local f id deps doing i=0 kind dep p n _a rows=""
  [ ${#TASK_FILES[@]} -gt 1 ] || { _CHAIN=" "; return 0; }
  for f in "${TASK_FILES[@]}"; do
    sprintbias_id "$(task_id "$f")" || true; id="${_sb_tid:-0}"; deps=""
    while read -r kind dep; do [ "$kind" = id ] && sprintbias_id "$dep" && deps="$deps $_sb_tid"; done <<REOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$f" "Depends on")")
REOF
    if [[ "$f" == "$WORKING_DIR"/* ]]; then doing=0; else doing=1; fi
    rows="${rows}R	$i	$id	$doing	$deps	$f"$'\n'
    # T: a Touching path and the word a Tests script names it by (a file, its name).
    while IFS= read -r p; do
      n="${p%/}"; if [ "$n" = "$p" ] && [ ! -d "$n" ]; then n="${n##*/}"; fi
      [ -z "$p" ] || rows="${rows}T	$i	$p	$n"$'\n'
    done <<REOF
$(_declared_files "$f")
REOF
    while IFS= read -r p; do [ -z "$p" ] || rows="${rows}U	$i	$p"$'\n'; done <<REOF
$(_uses_files "$f")
REOF
    while IFS=$'\t' read -r kind p _a; do
      [ "$kind" != check ] || [ ! -f "$p" ] || rows="${rows}S	$i	$p"$'\n'
    done <<REOF
$(sprintbias_tests_entries "$(sprintbias_task_tests "$f")")
REOF
    i=$((i + 1))
  done
  local _ranked=()
  while IFS= read -r f; do
    [ -n "$f" ] && _ranked+=("$f")
  done < <(
    printf '%s' "$rows" | LC_ALL=C awk -F'\t' '
      function norm(a) {
        while (index(a, "//") || index(a, "/./") || substr(a, 1, 2) == "./") {
          gsub(/\/\/+/, "/", a); gsub(/\/\.\//, "/", a); sub(/^\.\//, "", a)
        }
        sub(/\/$/, "", a); return a
      }
      function inside(a, b) {                    # b is a, under a, or ends in a
        return a == b || index(b, a "/") == 1 || index(b, "/" a "/") || \
          (length(b) > length(a) && substr(b, length(b) - length(a)) == "/" a)
      }
      function overlap(a, b) { a = norm(a); b = norm(b); return a != "" && b != "" && (inside(a, b) || inside(b, a)) }
      function wordin(w, s,    p, pre) {          # grep -wF
        while ((p = index(s, w)) > 0) {
          if ((p == 1 ? pre : substr(s, p - 1, 1)) !~ /[A-Za-z0-9_]/ && substr(s, p + length(w), 1) !~ /[A-Za-z0-9_]/) return 1
          pre = substr(s, p, 1); s = substr(s, p + 1)
        }
        return 0
      }
      function body(p,    l, s) {
        if (!(p in text)) { while ((getline l < p) > 0) s = s "\n" l; close(p); text[p] = s "\n" }
        return text[p]
      }
      $1 == "R" { idx[++rn] = $2; id[rn] = $3; grp[rn] = $4; deps[rn] = $5; path[rn] = $6; inset[$3] = 1; next }
      $1 == "T" { tp[$2, ++tn[$2]] = $3; tw[$2, tn[$2]] = $4; next }
      $1 == "U" { up[$2, ++un[$2]] = $3; next }
      $1 == "S" { sp[$2, ++sn[$2]] = $3; next }
      END {
        for (r = 1; r <= rn; r++) {               # how many other tasks use r'"'"'s files
          i = idx[r]; used[r] = 0
          for (o = 1; o <= rn; o++) {
            k = idx[o]; hit = 0
            for (a = 1; k != i && a <= tn[i] && !hit; a++) {
              for (b = 1; b <= un[k] && !hit; b++) if (overlap(up[k, b], tp[i, a])) hit = 1
              for (b = 1; b <= sn[k] && !hit && tw[i, a] != ""; b++) if (wordin(tw[i, a], body(sp[k, b]))) hit = 1
            }
            used[r] += hit
          }
        }
        for (r = 1; r <= rn; r++) {               # reverse edges, in-set only
          n = split(deps[r], d, " ")
          for (k = 1; k <= n; k++) if ((d[k] in inset) && d[k] != id[r]) {
            key = d[k] SUBSEP id[r]
            if (key in seenedge) continue
            seenedge[key] = 1; rev[d[k]] = rev[d[k]] " " id[r]
          }
        }
        for (r = 1; r <= rn; r++) {               # BFS over dependents; ends on cycles
          split("", seen); qh = 1; qt = 0
          q[++qt] = id[r]
          while (qh <= qt) {
            n = split(rev[q[qh++]], d, " ")
            for (k = 1; k <= n; k++) if (!(d[k] in seen)) {
              seen[d[k]] = 1; reach[id[r], d[k]] = 1; q[++qt] = d[k]
            }
          }
        }
        for (r = 1; r <= rn; r++) {               # a cycle partner is no chain
          c = 0
          for (t = 1; t <= rn; t++)
            if (t != r && ((id[r], id[t]) in reach) && !((id[t], id[r]) in reach)) c++
          if (grp[r] == 0) printf "0\t0\t0\t0\t%d\t%d\t%s\t%s\n", idx[r], c, id[r], path[r]
          else printf "1\t%d\t%d\t%d\t%d\t%d\t%s\t%s\n", c, used[r], tn[idx[r]] + 0, id[r], c, id[r], path[r]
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
  local id rest
  sprintbias_id "$1" || true; id="$_sb_tid"
  case "$_CHAIN" in
    *" $id:"*) rest="${_CHAIN#*" $id:"}"; printf '%s' "${rest%% *}" ;;
    *) printf '0' ;;
  esac
}

# Several ids, --dry-run: each id's preview printed above; now the launch order.
if [ -n "${_NAMED_DRY:-}" ]; then
  _rank_tasks
  echo "▸ Dry run: ${#TASK_FILES[@]} task(s) would work, in launch order (nothing moved):"
  for f in "${TASK_FILES[@]}"; do
    echo "    #$(task_id "$f")  $(sed -n '1s/^# Task [0-9]*: *//p' "$f")  ($(basename "${f%/*}")/, chain $(_chain_of "$(task_id "$f")"))"
  done
  _named_recap
  echo "Next: ./sprint.sh work ${TASK_IDS[*]}"
  exit 0
fi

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
    # One routed to a crew member stays with that member, live or not.
    if _crew="$(_routed_to "$f")"; then
      echo "▸ #$(task_id "$_n") is routed to a crew member (crew: $_crew) — left to it in $WORKING_DIR/."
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
      sprintbias_proven_complete "$f" && _oc="complete and proven: lands with no session"
      _proof_first "$f" && _oc="held for failing Tests: its proof runs first, with no session"
      echo "    #$(task_id "$f")  ${f##*/}${_oc:+  ($_oc)}"
    done
    echo ""
  fi
  unset _n _oc _crew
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
    _report_routed
    echo "Next: ./sprint.sh plan check $PLAN_ID"
  else
    echo "▸ No tasks to work in $NEXT_DIR."
    _report_routed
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
  local id="$1" stage path verdict oc crew
  stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
  case "$stage" in next|doing)
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    if [ -n "$path" ] && crew="$(_routed_to "$path")"; then
      printf '%s (%s/ — routed to crew: %s)' "$id" "$stage" "$crew"; return 0
    fi ;;
  esac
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
for _f in ${_DOING_RESUME[@]+"${_DOING_RESUME[@]}"} ${TASK_FILES[@]+"${TASK_FILES[@]}"}; do
  [[ "$_f" == "$WORKING_DIR"/* ]] && _seen_resume="$_seen_resume$(task_id "$_f") "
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
        sprintbias_run_live "$name" "$$" && continue
        # So does the crew member it is routed to.
        _routed_to "$path" >/dev/null && continue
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

# _task_secs -> the median seconds a worker spent on one task in past run journals; nothing when none.
_task_secs() {
  awk '/"event":"session_ended"/ && /"step":"worker"/ && match($0, /"seconds":"[0-9]+"/) {
         s = substr($0, RSTART + 11, RLENGTH - 12) + 0
         if (s > 0 && match($0, /"task":"[^"]+"/)) t[FILENAME substr($0, RSTART, RLENGTH)] += s }
       END { for (k in t) print t[k] }' "$LOG_DIR"/run-work-*.jsonl 2>/dev/null \
    | sort -n | awk '{ a[NR] = $1 } END { if (NR) print a[int((NR + 1) / 2)] }' || true
}

# _dur SECONDS -> "~25m", or "~5.5h" from 90 minutes on.
_dur() { awk -v s="$1" 'BEGIN { m = int((s + 59) / 60); if (m < 90) printf "~%dm", m; else printf "~%.1fh", m / 60 }'; }

# A plan run names its whole set before any task launches: the plan's own
# members, then prerequisites under their own plan, and a rough time from past runs.
if [ -n "$PLAN_ID" ] && [ "$_SINGLE" -eq 0 ] && [ ${#TASK_FILES[@]} -gt 0 ]; then
  _own=""; _order=""; _other=""
  for _f in "${TASK_FILES[@]}"; do
    _id="$(task_id "$_f")"; _pw="$(sprintbias_plan_word "$_id")"
    if [ "$_pw" = "plan $PLAN_ID" ]; then _own="${_own:+$_own, }#$_id"; continue; fi
    case $'\n'"$_order" in *$'\n'"$_pw"$'\n'*) ;; *) _order="$_order$_pw"$'\n' ;; esac
    _other="$_other$_pw|#$_id"$'\n'
  done
  _line="plan $PLAN_ID: ${_own:-none}"; _sep=" · prerequisites from other plans: "
  while IFS= read -r _pw; do
    [ -n "$_pw" ] || continue
    _line="$_line$_sep$_pw: $(printf '%s' "$_other" | awk -F'|' -v p="$_pw" '$1 == p { printf "%s%s", (n++ ? ", " : ""), $2 }')"; _sep=" · "
  done <<< "$_order"
  _secs="$(_task_secs)"
  [ -z "$_secs" ] || _line="$_line · rough time $(_dur $((_secs * ${#TASK_FILES[@]}))) one at a time (past runs: $(_dur "$_secs") a task)"
  echo "▸ This run builds ${#TASK_FILES[@]} task(s): $_line"
  unset _own _order _other _f _id _pw _line _sep _secs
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

# The command that closes a review/ task: ship runs its Tests, --accept
# closes one whose Tests is none.
_close_cmd() {
  local id b="${1##*/}" _sb_tests
  id="${b%%[!0-9]*}"; id="${id:-$b}"
  sprintbias_tests_get "$1"
  case "$(sprintbias_tests_entries "$_sb_tests")" in check*|*$'\n'check*) printf './sprint.sh ship %s' "$id" ;;
  *) printf './sprint.sh ship --accept %s' "$id" ;; esac
}

# Every call made for the person in FILE, one "- " line each: Grounding
# conflicts, Decided:/Consequence: lines, the worker's ### Assumptions, and the
# gate's taken suggestions.
_task_calls() {
  {
    sprintbias_grounding_conflicts "$1"
    # One awk, three passes in order: FILE's Decided:/Consequence: lines, the
    # worker's assumptions on stdin, then FILE's taken suggestions.
    _sprintbias_items "$1" assumed | awk '
      { if (FILENAME == "-") p = 2; else if (FNR == 1) p = (p ? 3 : 1) }
      p == 1 { if ($0 ~ /^[[:space:]]*[-*][[:space:]]+(\*\*)?(Decided|Consequence):/) { sub(/^[[:space:]]*[-*][[:space:]]+/, "- "); print }; next }
      p == 2 { print "- Assumed: " $0; next }
      /Settled \(accept suggestions\)/ { s = 1; next }
      s && /^  +- / { sub(/^ +- /, "- Decided: "); print; next }
      { s = 0 }
    ' "$1" - "$1" 2>/dev/null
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
  local gap
  [ -r "$1" ] || return 0
  # One awk filters and trims; the shell cuts each gap to 100 characters.
  while IFS= read -r gap; do printf '%s\n' "${gap:0:100}"; done < <(awk '
    { l = tolower($0) }
    l !~ /^[[:space:]]*-[[:space:]]*decided:.*out of scope/ || l ~ /#[0-9]+|task [0-9]+/ { next }
    { sub(/^[[:space:]]*-[[:space:]]*Decided:[[:space:]]*/, ""); sub(/,?[[:space:]]+because .*/, "")
      sub(/[[:space:]]*\.?[[:space:]]*$/, ""); print }' "$1" 2>/dev/null)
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
    case "$result:$reason" in
      "failed:$_SETUP_WHY"*) echo "      → ./sprint.sh proof ${id:-$name}   # once the setting is in place; then work ${id:-$name} lands it" ;;
      failed:*|incomplete:*) echo "      → ./sprint.sh work ${id:-$name}   # resume it where it stopped" ;;
      budget:*) echo "      → ./sprint.sh work ${id:-$name}   # resume it (raise BUDGET_WORK, or split it with ./sprint.sh chat ${id:-$name})" ;;
      decision:*) echo "      → answer it under ## Decision, then ./sprint.sh ship --accept $(printf '%s' "$reason" | sed -nE 's/^held on #([0-9]+).*/\1/p')" ;;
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

# _task_rules PATH -> the worker's system prompt (exec): orientation and every
# standing rule; _task_prompt PATH -> its opening message, the task itself.
_task_rules() {
  local r=""
  IFS= read -r -d '' r <<PROMPT || true
Execute the one task in the opening message, by these rules.
$(sprintbias_orient work)

Rules:
$_TASK_RULES

$(sprintbias_parallel_rule "$1")

$(sprintbias_proof_rule harness)

$(sprintbias_fast_rules)

$_RESULT_RULE
PROMPT
  printf '%s' "$r"
}
_task_prompt() {
  local id="${1##*/}"
  printf 'Task file: %s\nThrowaway files go in docs/tmp/scratch/%s/ ($SPRINTBIAS_SCRATCH).\n\nTASK:\n---\n%s\n---\n\n%s\n%s\n' \
    "$1" "${id%%-*}" "$(<"$1")" "$(sprintbias_task_checks "$1")" "$(_work_runs_line "$1")"
}

# A batch (_batch_from): _batch_rules PATH... -> the rules once, as the system
# prompt; _batch_prompt PATH... -> each task's own block, worked in order.
_batch_rules() {
  printf 'Execute the %s tasks in the opening message in this one session, one after another, in their order.\nFinish each task (## Completed, each Done when item ticked) before you start the next; the harness proves and lands each one. Each task file is its own record, and all of them are yours, though they sit in doing/.\n%s\n' "$#" "$(sprintbias_orient work)"
  printf '\nRules:\n%s\n\n%s\n\n%s\n\n%s\n\nEnd the session with one result for the whole batch; each task file stays its own record.\n%s\n' \
    "$_TASK_RULES" "$(sprintbias_parallel_rule "$1")" "$(sprintbias_proof_rule harness)" "$(sprintbias_fast_rules)" "$_RESULT_RULE"
}
_batch_prompt() {
  local p
  local id="${1##*/}"
  printf 'Throwaway files go in docs/tmp/scratch/%s/ ($SPRINTBIAS_SCRATCH).\n' "${id%%-*}"
  for p; do printf '\nTask file: %s\n\nTASK:\n---\n%s\n---\n\n%s\n%s\n' "$p" "$(<"$p")" "$(sprintbias_task_checks "$p")" "$(_work_runs_line "$p")"; done
}

# ── Emit mode: hand the queue to the surrounding agent (work-emit.sh) ──
if [ "$AI_MODE" = "emit" ]; then
  source "$(dirname "${BASH_SOURCE[0]}")/work-emit.sh"
  _report_person
  exit 0
fi

# ── Run journal (exec only) ──────────────────────────────────────────
# A named run opened it before its first move (_journal_open); this keeps
# what it wrote and exports it to the sessions.
_journal_open
_IN_PIPELINE="${_SPRINTBIAS_PIPELINE:-}"; unset _SPRINTBIAS_PIPELINE
[ "$_SB_JOURNAL" = "-" ] || export SPRINTBIAS_RUN_JOURNAL="$RUN_JOURNAL"

# Open the journal with the plan for this run (basenames, in launch order).
_journal_plan=""
for ((_ji = 0; _ji < COUNT; _ji++)); do
  _journal_plan="$_journal_plan ${TASK_FILES[$_ji]##*/}"
done
# Without --jobs, or with one task, the pool runs one job at a time and shows each step live.
_LIVE=0; _MODE=parallel; _RULE="━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ "$PARALLEL" -eq 0 ] || [ "$COUNT" -le 1 ]; then PARALLEL=0; _LIVE=1; _MODE=sequential; MAX_JOBS=1; fi
# Test slots (sprintbias_slot_claim): a sequential run asks for the default; a
# parallel run's jobs each claim a number, and the run itself tests nothing.
if [ "$_LIVE" -eq 1 ]; then sprintbias_slot_claim default; else unset SPRINTBIAS_SLOT SPRINTBIAS_SLOT_PID; fi

sprintbias_journal run pid "$$" count "$COUNT" parallel "$PARALLEL" jobs "$MAX_JOBS" \
  plan "${_journal_plan# }"
unset _journal_plan _ji
trap 'sprintbias_journal run_end; rm -f "$LOG_DIR"/.batch-*-$$ "$LOG_DIR"/.result-*-$$ "$LOG_DIR"/.post-land-*-$$.out "$LOG_DIR"/.unproven-*-$$ "$LOG_DIR"/.wait-*-$$* "$LOG_DIR"/.waits-*-$$
  sprintbias_slot_release; [ "$(cut -d" " -f1 docs/tmp/run.lock 2>/dev/null)" = "$$" ] && rm -f docs/tmp/run.lock || true' EXIT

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
# A session that ends its turn while a tool command it started still runs is a wait: the run lets the
# command finish and leaves its result in _wait_file NAME (SPRINTBIAS_WAIT_JOBS, sprintbias_run_bounded).
_run_task() {
  local name="$1" display="${2:-0}" log="${3:-}" nudge="${4:-}" prompt rules
  [ -n "$log" ] || log="$(sprintbias_log_path work "$name")"
  local SPRINTBIAS_SESSION_STEP="${5:-worker}" SPRINTBIAS_SESSION_TASK="$name" SPRINTBIAS_SESSION_LOG="$log"
  local _SPRINTBIAS_HEARTBEAT_ON=1 SPRINTBIAS_END_AT_RESULT="$log" where SPRINTBIAS_SCRATCH
  local SPRINTBIAS_WAIT_JOBS; SPRINTBIAS_WAIT_JOBS="$(_wait_file "$name")"
  sprintbias_scratch "${name%%-*}"; _new_snap "$name"
  where="$(_task_where "$name")"
  prompt="$(_task_prompt "${where:-$WORKING_DIR/$name}")"; rules="$(_task_rules "${where:-$WORKING_DIR/$name}")"
  local _WORK_DENY _TR_ONE _TR_NONE; _work_deny "${where:-$WORKING_DIR/$name}"
  [ -n "$nudge" ] && prompt="$prompt

$nudge"
  local handoff
  handoff="$(sprintbias_handoff_steps work "${where:-$WORKING_DIR/$name}" "./sprint.sh work $(task_id "$name")")"
  local rc=0
  sprintbias_run_bounded "$SPRINTBIAS_WORK_TIMEOUT" - \
    _run_cli "$prompt" "$handoff" "$display" "$log" "$rules" || rc=$?
  if [ "$rc" -eq 124 ] && [ "$SPRINTBIAS_WORK_TIMEOUT" -gt 0 ]; then
    echo "  ⚠ #$(task_id "$name") timed out (WORK_TIMEOUT ${SPRINTBIAS_WORK_TIMEOUT}s) and was stopped (log: $log)"
  fi
  return "$rc"
}

# _run_cli PROMPT HANDOFF DISPLAY LOG RULES — one worker CLI call: RULES as the
# system prompt, PROMPT as the opening message. DISPLAY=1 renders live progress
# through sprintbias_stream_filter; else the stream goes to LOG only. The caller's _WORK_DENY (_work_deny) rides as --deny-commands.
_run_cli() {
  local prompt="$1" handoff="$2" display="$3" log="$4" rules="$5"
  if [ "$display" -eq 1 ]; then
    sprintbias_run -p "$prompt" --append-system-prompt "$rules" --handoff "$handoff" \
      ${_model_args[@]+"${_model_args[@]}"} \
      ${_budget_args[@]+"${_budget_args[@]}"} \
      --tools "$TOOLS" --deny-commands "${_WORK_DENY:-}" \
      --permissions "$PERMISSIONS" \
      --output-format stream-json 2>&1 \
      | tee -a "$log" | sprintbias_stream_filter
  else
    sprintbias_run -p "$prompt" --append-system-prompt "$rules" --handoff "$handoff" \
      ${_model_args[@]+"${_model_args[@]}"} \
      ${_budget_args[@]+"${_budget_args[@]}"} \
      --tools "$TOOLS" --deny-commands "${_WORK_DENY:-}" \
      --permissions "$PERMISSIONS" \
      --output-format stream-json >> "$log" 2>&1
  fi
}

# _no_session_mark LOG -> _NSM, the marker beside LOG that says this run landed
# its task with no session (_work_task); _land_completed removes it. No fork.
_no_session_mark() { _NSM="${1%/*}/.no-session-$$-${1##*/}"; }

# _run_outcome RC LOG -> sets _OC to the run's outcome from LOG (sprintbias_interpret_run):
# finished | max_turns | budget | no_start | error. A non-zero exit never reads as finished.
# It runs in this shell, so the read serves the session result that follows.
_run_outcome() {
  # No session ran (_work_task landed a proven task): it reads as a clean end.
  _no_session_mark "$2"; if [ -f "$_NSM" ]; then _OC=finished; return 0; fi
  sprintbias_interpret_run "$2" "$1" >/dev/null 2>&1 || true
  _OC="${SPRINTBIAS_RUN_OUTCOME:-error}"
  [ "$1" -eq 0 ] || [ "$_OC" != finished ] || _OC=error
}

# True when the worker's ## Outcome reads **Result**: decision (or an older `blocked`).
_worker_decision() {
  case "$(sprintbias_meta_value "$1" Result | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')" in
    decision|blocked) return 0 ;;
  esac
  return 1
}

_NUDGE="Your last run on this task ended without ## Completed or its JSON result. Finish it
by the rules in your system prompt, and end with the JSON result they ask for. Give
## Outcome **Result**: decision only to a decision the person alone can make.
$(sprintbias_wait_rule)"

# _result_of NAME -> NAME's last worker verdict this run (_take_result): REVIEW,
# DECISION, none; empty (an early end, a batch member) routes by its file.
_result_file() { printf '%s/.result-%s-%s' "$LOG_DIR" "${1%.md}" "$$"; }
_result_of() {
  local f="$LOG_DIR/.result-${1%.md}-$$" l
  [ -f "$f" ] || return 0
  while IFS= read -r l || [ -n "$l" ]; do printf '%s\n' "$l"; done < "$f" 2>/dev/null
  return 0
}

# _take_result NAME RC LOG — read NAME's solo session result in LOG with the
# shared reader, note it, and write the Markdown it implies when missing:
# REVIEW → ## Completed **Summary**, DECISION → the decision ## Outcome.
_take_result() {
  local name="$1" note cur v
  note="$(_result_file "$name")"; rm -f "$note"
  cur="$(_task_where "$name")"
  _run_outcome "$2" "$3"
  [ "$_OC" = finished ] && [ -n "$cur" ] && [ "$cur" != "$NEXT_DIR/$name" ] || return 0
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
# same log, unless its ## Completed and ticked Done when send it to the Proof
# step (sprintbias_completed_ticked). Returns the last run's exit code; the router reads its outcome.
_work_task() {
  local name="$1" display="$2" log="$3" rc=0
  # Finished and proven already (a held one whose proof has since passed): it
  # needs no session; the landing steps rerun its proof and land it.
  if sprintbias_proven_complete "$WORKING_DIR/$name"; then
    echo "  ✓ #$(task_id "$name") is complete and proven — landing it with no session."
    _no_session_mark "$log"; : > "$_NSM"
    return 0
  fi
  # Held for failing **Tests** once finished: the code is done and a cause
  # outside it (setup, a stack that was down, another task's fix) is the usual
  # hold, so the landing steps rerun its proof with no session. A setup failure
  # holds it again; any other failure gets _proof_step's one repair session.
  if _proof_first "$WORKING_DIR/$name"; then
    echo "  ↻ #$(task_id "$name") was held for failing Tests — running its proof first, with no session."
    _no_session_mark "$log"; : > "$_NSM"
    return 0
  fi
  # A plan's test task builds nothing: the harness runs its tests, no session.
  if sprintbias_is_plan_test_task "$WORKING_DIR/$name"; then
    _no_session_mark "$log"; : > "$_NSM"
    _plan_test_task "$name" "$log"
    return 0
  fi
  rm -f "$(_waits_file "$name")"
  _work_sessions "$name" "$display" "$log"
}

# _member_needs_resume NAME RC LOG -> 0 when a batch member's session finished
# clean but left it in doing/ with no ## Completed and no decision Outcome (the
# batch's one result cannot route a member; its file does).
_member_needs_resume() {
  [ -f "$WORKING_DIR/$1" ] && ! grep -q '^## Completed' "$WORKING_DIR/$1" \
    && ! _worker_decision "$WORKING_DIR/$1" && _run_outcome "$2" "$3" && [ "$_OC" = finished ]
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
  local _SPRINTBIAS_HEARTBEAT_ON=1 SPRINTBIAS_END_AT_RESULT="$log" SPRINTBIAS_SCRATCH
  local SPRINTBIAS_WAIT_JOBS wf waited=0; wf="$(_wait_file "$1")"; SPRINTBIAS_WAIT_JOBS="$wf"
  sprintbias_scratch "${1%%-*}"; for n; do _new_snap "$n"; done
  local _WORK_DENY _TR_ONE _TR_NONE; _work_deny "${paths[@]}"
  sprintbias_run_bounded "$SPRINTBIAS_WORK_TIMEOUT" - _run_cli \
    "$(_batch_prompt "${paths[@]}")" "$(sprintbias_handoff_steps batch "${paths[*]}" "./sprint.sh work")" \
    "$display" "$log" "$(_batch_rules "${paths[@]}")" || rc=$?
  # A batch session that waited on its own command hands each unfinished member the result.
  [ -s "$wf" ] && { mv -f "$wf" "$wf.batch"; waited=1; }
  for n; do
    mrc=$rc; mlog=$log; rm -f "$(_result_file "$n")" "$(_waits_file "$n")"
    if _member_needs_resume "$n" "$rc" "$log"; then
      mlog="$(sprintbias_log_path work "$n")"
      if [ "$waited" -eq 1 ]; then
        _note_wait_end "$n" "$wf.batch" 1
        _work_sessions "$n" "$display" "$mlog" "$(_wait_prompt "$wf.batch")" resume 1 && mrc=0 || mrc=$?
      else
        echo "  ↻ #$(task_id "$n") ended without '## Completed' — resuming it once, alone."
        _work_sessions "$n" "$display" "$mlog" "$_NUDGE" resume && mrc=0 || mrc=$?
      fi
    fi
    printf '%s %s\n' "$mrc" "$mlog" > "$LOG_DIR/.batch-${n%.md}-$$"
  done
  rm -f "$wf.batch"
  [ "${_BATCH_LAND:-0}" = 1 ] || return "$rc"
  for n; do
    _batch_result "$n" "$rc" "$log" keep
    _run_completed "$n" || continue
    p="$LOG_DIR/.post-land-${n%.md}-$$.out"
    _run_outcome "$_BRC" "$_BLOG"
    if [ "${_LIVE:-0}" -eq 1 ]; then _post_land "$n" "$_OC" "$_BLOG" || true
    else _post_land "$n" "$_OC" "$_BLOG" > "$p" 2>&1 || true; fi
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
# _post_land runs test runs, proof, files, checks, breaker (checks first, so the breaker attacks rule-clean code).
# _step: a time limit (BREAK_TIMEOUT; Proof has none, since proof.sh stops each run at TEST_TIMEOUT),
# a log, one result line; returns 0 pass, 1 findings, 2 skipped (last line says why); no step
# moves the file or fails the queue.
_step() {
  local label="$1" name="$2" fn="$3" why="${4:-}" log out rc=0 limit secs detail t0
  _STEP_RESULT=skipped
  if [ -z "$fn" ]; then
    _step_line "·" "$label" skipped "$why"
    return 0
  fi
  local _sb_lower
  _sprintbias_lower "$label"
  log="$(sprintbias_log_path "$_sb_lower" "$name")"
  out="$log.result"
  local SPRINTBIAS_SESSION_STEP="$_sb_lower" SPRINTBIAS_SESSION_TASK="$name" SPRINTBIAS_SESSION_LOG="$log"
  secs="${SPRINTBIAS_BREAK_TIMEOUT:-2400}"; limit="$secs"
  # Proof bounds itself: proof.sh stops each run at TEST_TIMEOUT, so a slow but healthy proof finishes.
  [ "$label" = Proof ] && limit=0
  # The breaker bounds itself at the same limit and writes its not-run line
  # then; the margin lets it.
  [ "$label" = Breaker ] && [ "$limit" -gt 0 ] && limit=$((limit + 30))
  echo "  ▸ $label: running (log: $log)"
  t0=$SECONDS
  sprintbias_run_bounded "$limit" - "$fn" "$name" "$log" > "$out" 2>> "$log" || rc=$?
  t0=$((SECONDS - t0))
  # The step's non-blank lines, read in the shell: the last is its detail, the rest its notes.
  local l; local -a notes=()
  if [ -f "$out" ]; then
    while IFS= read -r l || [ -n "$l" ]; do
      case "$l" in *[![:space:]]*) notes+=("${l#"${l%%[![:space:]]*}"}") ;; esac
    done < "$out"
  fi
  detail=""
  if [ ${#notes[@]} -gt 0 ]; then
    detail="${notes[${#notes[@]}-1]}"; unset "notes[${#notes[@]}-1]"
  fi
  case "$rc" in
    0) _STEP_RESULT=pass; _step_line "✓" "$label" pass "${detail:-done}" "$t0" ;;
    1) _STEP_RESULT=findings; _step_line "⚠" "$label" findings "${detail:-see $log}" "$t0" ;;
    2) _step_line "·" "$label" skipped "${detail:-did not finish} (log: $log)" "$t0" ;;
    124) _step_line "·" "$label" skipped "timed out after ${secs}s and was stopped (log: $log)" "$t0" "timed out" ;;
    *) _step_line "·" "$label" skipped "did not finish (exit $rc; log: $log)" "$t0" ;;
  esac
  # A step's notes (every line before its last) follow its result line.
  for l in ${notes[@]+"${notes[@]}"}; do printf '    %s\n' "$l"; done
  rm -f "$out"
  return 0
}

# _step_line MARK LABEL RESULT DETAIL [SECONDS [JOURNAL_RESULT]] -> one result
# line on stdout, and one `step` event in the run journal (task from the
# caller's NAME, seconds 0 unless _step timed it; rc 124 journals `timed out`).
# Test runs journals its own `test_runs` event instead.
_step_line() {
  local _sb_lower
  echo "  $1 $2: $3 — $4"
  [ "$2" != "Test runs" ] || return 0
  _sprintbias_lower "$2"
  sprintbias_journal step task "${name:-}" step "$_sb_lower" result "${6:-$3}" seconds "${5:-0}"
}

# The steps. Each takes NAME LOG, sends its tool's output to LOG, prints what
# it found as its last line (any notes before it), and returns 0 (pass), 1
# (findings) or 2 (did not finish).
_step_proof() {
  local st="$LOG_DIR/proof-fail-$1" out rc=0 cmd
  rm -f "$st"
  out="$(mktemp "${TMPDIR:-/tmp}/sprintbias-proofstep.XXXXXX")"
  bash "$PROOF_SCRIPT" "$(task_id "$1")" < /dev/null > "$out" 2>&1 || rc=$?
  cat "$out" >> "$2"
  grep -v '^[[:space:]]*$' "$out" | tail -n 1
  if [ "$rc" -ne 0 ] || ! sprintbias_has_proof "$(_task_where "$1")"; then
    # The repair round's input: the failing command and its failure lines.
    cmd="$(grep -E '^✗ Task [0-9]+ unproven: `' "$out" | tail -n 1 | sed -E 's/^✗ Task [0-9]+ unproven: `(.*)` (exited|hung).*/\1/')"
    # The test's own lines: proof's ▸ / ✗ / ⚠ lines left out.
    grep -vE '^(▸ |✗ Task |⚠ )' "$out" > "$out.t" || true
    { printf 'Failing command: %s (exit %s)\n' "${cmd:-./sprint.sh proof $(task_id "$1")}" "$rc"
      ( source "$_SPRINTBIAS_LIB_DIR/scripts/flaky-lib.sh" && sprintbias_tail_block "$out.t" ) || tail -n 20 "$out.t"
    } > "$st"
    rm -f "$out.t"
    rm -f "$out"
    return 1
  fi
  rm -f "$out"
  return 0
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
  # A breaker that left no result did not run: skipped, as its line says, never pass.
  case "$b" in "not run"*) return 2 ;; *" 0 filed"*|*"nothing broke"*|"") return 0 ;; *filed*) return 1 ;; esac
}
_proof_nudge() {
  printf "The harness ran this task's **Tests** as its proof, and they fail:
%s
Fix the code so the check passes, rerun that check, keep ## Completed current,
and end with the JSON result; the harness then runs the proof again." "$(cat "$LOG_DIR/proof-fail-$1" 2>/dev/null)"
}
_checks_nudge() {
  printf "The project's checks fail on your finished change:
%s
Fix the code so each check passes, and keep ## Completed current. Never change
a Check: line: policy docs are governing sources, so a check you believe is
wrong goes under ### Doc follow-ups." "$(cat "$LOG_DIR/checks-fail-$1.report" 2>/dev/null)"
}

# _proof_blame NAME LOG -> 0 when the proof failed in another plan member's files and a
# fix was filed on it (sprintbias_proof_blame): .unproven-NAME-PID's third line reads
# "fix #N on #B" for _hold_unproven. 1 runs the repair round.
_proof_blame() {
  local rc=0 out o
  out="$(mktemp "${TMPDIR:-/tmp}/sprintbias-blame.XXXXXX")"
  sprintbias_proof_blame "$WORKING_DIR/$1" "$LOG_DIR/proof-fail-$1" > "$out" 2>&1 || rc=$?
  o="#$SPRINTBIAS_BLAME_OWNER"
  if [ "$rc" -eq 0 ]; then
    sed 's/^/    /' "$out"
    { head -n 1 "$LOG_DIR/proof-fail-$1" | sed 's/^Failing command: //'; echo; echo "fix #$SPRINTBIAS_FIX_ID on $o"; } > "$LOG_DIR/.unproven-${1%.md}-$$"
    echo "    fails in $o's files, no repair round: fix #$SPRINTBIAS_FIX_ID filed on $o; #$(task_id "$1") waits on it"
  elif [ "$rc" -eq 1 ]; then
    cat "$out" >> "$2"; echo "    fails in $o's files, but the fix on $o could not be filed: repair round instead"
  fi
  rm -f "$out"; [ "$rc" -eq 0 ]
}

# _proof_step NAME OUTCOME LOG — the Proof landing step: the harness runs
# ./sprint.sh proof on the task's **Tests**, whatever Proof line the session
# wrote. A failing proof after a clean end gets one repair round (the failing
# command and its lines), then one more proof; still failing, it leaves
# .unproven-NAME-PID with that command, and _land_completed holds the task.
# One failing on missing local setup (sprintbias_setup_line) skips the repair
# round: .unproven-NAME-PID carries the setup line as its second line. One
# failing in another plan member's files skips it too (_proof_blame).
_proof_step() {
  local name="$1" outcome="$2" log="$3" file _sb_tests setup
  file="$WORKING_DIR/$name"; [ -f "$file" ] || file="$(_task_where "$name")"
  if [ ! -f "$PROOF_SCRIPT" ]; then _step Proof "$name" "" "proof.sh not found"; return 0; fi
  sprintbias_tests_get "$file"
  if [ -z "$_sb_tests" ] || ! grep -q '^check' <<<"$(sprintbias_tests_entries "$_sb_tests")"; then
    _step Proof "$name" "" "no **Tests** checks to run"; return 0
  fi
  _step Proof "$name" _step_proof
  [ "$_STEP_RESULT" = pass ] && return 0
  _clean_end "$outcome" || return 0
  [ -s "$LOG_DIR/proof-fail-$name" ] || return 0
  # Missing local setup is the person's to fix: no repair round can win it.
  setup="$( ( source "$_SPRINTBIAS_LIB_DIR/scripts/flaky-lib.sh" && sprintbias_setup_line "$LOG_DIR/proof-fail-$name" ) || true)"
  if [ -n "$setup" ]; then
    { head -n 1 "$LOG_DIR/proof-fail-$name" | sed 's/^Failing command: //'; printf '%s\n' "$setup"; } \
      > "$LOG_DIR/.unproven-${name%.md}-$$"
    echo "    fails on local setup, no repair round: $setup"
    return 0
  fi
  # Another member's files failed: a fix on that member, and this task waits on it.
  _proof_blame "$name" "$log" && return 0
  echo "  ↻ Proof: repair round 1 of 1:"
  head -n 12 "$LOG_DIR/proof-fail-$name" | sed 's/^/    /' || true
  _run_task "$name" 0 "$log" "$(_proof_nudge "$name")" repair || true
  _step Proof "$name" _step_proof
  [ "$_STEP_RESULT" = pass ] && return 0
  head -n 1 "$LOG_DIR/proof-fail-$name" 2>/dev/null | sed 's/^Failing command: //' \
    > "$LOG_DIR/.unproven-${name%.md}-$$"
  echo "    still failing after 1 repair round: the task is held in doing/"
}

# _post_land NAME OUTCOME LOG — the landing steps, run as a job (it sets no
# counters). A failing proof gets one repair round and a failing check up to
# two (both resume the worker in LOG); an early end with no proof, or a proof
# still failing, runs nothing after the proof.
_post_land() {
  local name="$1" outcome="${2:-finished}" log="${3:-}" file round=0
  [ -f "$log" ] || log="$(sprintbias_log_path work "$name")"
  # A plan's test task wrote its Proof line from its own run, and changed no file.
  if sprintbias_is_plan_test_task "$(_task_where "$name")"; then
    _STEP_RESULT=pass; _step_line "✓" Proof pass "written by the plan's test run"; return 0
  fi
  [ ! -f "$LOG_DIR/.unproven-${name%.md}-$$" ] || rm -f "$LOG_DIR/.unproven-${name%.md}-$$"
  _test_runs_step "$name" "$log"
  _proof_step "$name" "$outcome" "$log"
  _early_unproven "$name" "$outcome" && return 0
  [ -f "$LOG_DIR/.unproven-${name%.md}-$$" ] && return 0
  _files_step "$name" "$log"
  _new_step "$name" "$log"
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
  else _step Breaker "$name" "" "the plan's test task builds nothing to break"; fi
  return 0
}

# True when the per-task breaker runs on FILE this session: BREAK=on and FILE
# is not a plan's test task.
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
      if SPRINTBIAS_FIX_FOUND_BY=agent sprintbias_file_fix_task "$(task_id "$name")" "$body" "$title" > /dev/null 2> "$st.err" \
         && [ -n "$SPRINTBIAS_FIX_ID" ]; then
        n="$SPRINTBIAS_FIX_ID"
        grep '^  + #' "$st.err" | sed 's/^/  /' || true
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
  rm -f "$st" "$st.report" "$st.err"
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
    sprintbias_id "$p" && [ "$_sb_tid" = "$key" ] || continue
    printf '%s\n' "$f"
  done
  return 0
}

_JOIN=()   # _take_follow_ons (work-lib.sh) fills it

# True when the run finished NAME: ## Completed, in doing/ or in review/ (the
# worker moved it), however its session ended. In doing/, a solo session's
# JSON result decides (_result_of): only REVIEW lands, or no result with every
# Done when ticked (sprintbias_completed_ticked), which the Proof step then decides. A session that did not
# end clean (_clean_end) lands only once proven (_early_unproven).
_run_completed() {
  local cur v
  cur="$(_task_where "$1")"
  [ -n "$cur" ] && [ "$cur" != "$NEXT_DIR/$1" ] \
    && grep -q '^## Completed' "$cur" || return 1
  [ "$cur" = "$WORKING_DIR/$1" ] || return 0
  v="$(_result_of "$1")"
  [ -z "$v" ] || [ "$v" = REVIEW ] || { [ "$v" = none ] && sprintbias_completed_ticked "$cur"; }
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

# Hold NAME (at CUR) in doing/ for the new files _new_step left in .strays-NAME:
# stamp incomplete with each path and the two ways out; the next work resumes it.
_hold_strays() {
  local name="$1" cur="$2" list why
  list="$(paste -sd ' ' "$LOG_DIR/.strays-${name%.md}" | sed 's/ /, /g')"
  rm -f "$LOG_DIR/.strays-${name%.md}"
  [ "$cur" = "$WORKING_DIR/$name" ] || { move_file "$cur" "$WORKING_DIR/$name"; cur="$WORKING_DIR/$name"; }
  why="$_STRAY_WHY: $list — name each under ### Files changed as kept work, or move it to docs/tmp/scratch/$(task_id "$name")/"
  _stamp_outcome "$cur" incomplete "$why"
  INCOMPLETE=$((INCOMPLETE + 1))
  _note_fail "$name" incomplete "$WORKING_DIR" "$why"
  sprintbias_journal routed task "$name" dest doing outcome finished reason new-files
  echo "  ⚠ Held: #$(task_id "$name") $_STRAY_WHY: $list"
  echo "    Name each under ### Files changed as kept work, or move it to docs/tmp/scratch/$(task_id "$name")/."
  echo "    Left in $WORKING_DIR/$name (## Outcome stamped: incomplete). Resume: ./sprint.sh work $(task_id "$name")"
}

# Hold NAME (at CUR) in doing/ when the harness proof still failed after its
# repair round (_proof_step left .unproven-NAME-PID): stamp failed with the
# command, as _held_for_tests reads it, so the next work resumes it. The
# failure lines are in ## Test log (proof.sh wrote them).
_hold_unproven() {
  local name="$1" cur="$2" f="$LOG_DIR/.unproven-${1%.md}-$$" cmd setup fix why id
  id="$(task_id "$name")"
  cmd="$(head -n 1 "$f" 2>/dev/null)"; setup="$(sed -n 2p "$f" 2>/dev/null)"; fix="$(sed -n 3p "$f" 2>/dev/null)"; rm -f "$f"
  [ "$cur" = "$WORKING_DIR/$name" ] || { move_file "$cur" "$WORKING_DIR/$name"; cur="$WORKING_DIR/$name"; }
  why="$_UNPROVEN_WHY after one repair round: ${cmd:-see ## Test log}"
  [ -z "$setup" ] || why="$_SETUP_WHY: $setup"
  [ -z "$fix" ] || why="held: $fix — $_UNPROVEN_WHY in #${fix##*#}'s files: ${cmd:-see ## Test log}"
  _stamp_outcome "$cur" failed "$why"
  FAILED=$((FAILED + 1))
  _note_fail "$name" failed "$WORKING_DIR" "$why"
  sprintbias_journal routed task "$name" dest doing outcome finished reason unproven
  if [ -n "$fix" ]; then echo "  ✗ #$id $why"; else echo "  ✗ Held: #$id $why"; fi
  echo "    Left in $WORKING_DIR/$name (## Outcome stamped: failed; the failure is in its ## Test log)."
  if [ -n "$fix" ]; then
    echo "    It waits on ${fix%% on *}: once that lands, ./sprint.sh work $id proves it first and lands it on a pass."
  elif [ -n "$setup" ]; then
    echo "    Set it up, then: ./sprint.sh proof $id (then ./sprint.sh work $id lands it, with no session)"
  else
    echo "    Resume: ./sprint.sh work $id (proves it first; a session starts only if it still fails)"
  fi
}

# Land a task once _post_land has run: doing/ → review/ (one already in
# review/ stays), count it and read its landing report. Anything else goes
# back through _route_result. An early end lands with a **Result**: review
# note, or, unproven in doing/, stays there failed (_fail_unproven).
_land_completed() {
  local name="$1" outcome="${2:-finished}" rc="${3:-0}" log="${4:-}" cur note="" jn=""
  cur="$(_task_where "$name")"
  [ -z "$log" ] || { _no_session_mark "$log"; [ ! -f "$_NSM" ] || rm -f "$_NSM"; }
  if _early_unproven "$name" "$outcome"; then
    _fail_unproven "$name" "$rc" "$outcome" "$log"; return 0
  elif [ -f "$LOG_DIR/.unproven-${name%.md}-$$" ] && [ -n "$cur" ]; then
    _hold_unproven "$name" "$cur"; return 0
  elif [ -s "$LOG_DIR/.strays-${name%.md}" ] && [ -n "$cur" ]; then
    _hold_strays "$name" "$cur"; return 0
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
  sprintbias_scratch_drop "${name%%-*}"; [ ! -f "$LOG_DIR/.untracked-${name%.md}" ] || rm -f "$LOG_DIR/.untracked-${name%.md}" "$LOG_DIR/.untracked-${name%.md}.now"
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
  local name="$1" rc="$2" outcome="${3:-error}" cur="" id why did w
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
        w="$(cat "$(_waits_file "$name")" 2>/dev/null)" || w=""
        if [ "${w:-0}" -gt "$_WAIT_LIMIT" ] 2>/dev/null; then
          did="no JSON result"
          why="run ended with no JSON result: its sessions ended their turn to wait on their own commands $w times ($_WAIT_LIMIT resumes with the result, proof_waiting in the run journal)"
        fi
        _stamp_outcome "$cur" incomplete "$why"
        INCOMPLETE=$((INCOMPLETE + 1))
        _note_fail "$name" incomplete "$WORKING_DIR" "$why"
        sprintbias_journal routed task "$name" dest doing outcome "$outcome" reason incomplete
        if [ "${w:-0}" -gt "$_WAIT_LIMIT" ] 2>/dev/null; then echo "  ⚠ Incomplete — $why."
        else echo "  ⚠ Incomplete — $did, even after one resume."; fi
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
  local _sb_meta _sb_meta_found
  sprintbias_meta_get "$1" Size
  case "${_sb_meta//[[:space:]]/}" in [Ss][Mm][Aa][Ll][Ll]) ;; *) return 1 ;; esac
  _is_runnable "$1" && [ -n "$(_declared_files "$1")" ]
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
    elif sprintbias_is_plan_test_task "$f" && unmet="$(sprintbias_plan_test_waits "$f")" && [ -n "$unmet" ]; then
      # Held by _plan_test_hold: a member on the plan's list not landed, a missing one included.
      _held_dep+=("${f##*/}  (needs: $(sprintbias_dep_list "$unmet"))")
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
      sprintbias_id "$id" || true
      case "$_STALL_SCOPE" in *" $_sb_tid "*|*" $id "*) ;; *) continue ;; esac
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
NTASK=${#TASK_FILES[@]}; _REJOINED=0  # _REJOINED: test-task red passes that rejoined the pool
STATE=(); PIDS=()                       # STATE[i]: 0 pending, 1 running, 3 post-landing, 2 done
LOGS=(); STARTS=(); OUTCOMES=(); RCS=()  # each task's live log, launch time, run outcome, exit code
POST_OUT=(); WAIT_NOTE=()               # post-landing output file; last shared path noted
SLOTS=()                                # each job's SPRINTBIAS_SLOT (sprintbias_slot_claim)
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

# _free_slots -> release each claimed slot no live job holds (worker, landing job
# and audit share one), so other runs on this machine can take it.
_free_slots() {
  local s k used
  for s in ${_sb_slots_mine:-}; do
    used=0
    for ((k=0; k<NTASK; k++)); do
      case "${STATE[$k]}" in 1|3) [ "${SLOTS[$k]}" = "$s" ] && { used=1; break; } ;; esac
    done
    [ "$used" -eq 1 ] || sprintbias_slot_release "$s"
  done
}
# Every SPRINTBIAS_PROGRESS_SECS (default 60; 0 = off) the pulse prints each
# session's new log lines in plain words (sprintbias_stream_filter); five
# quiet pulses print "working", and landing steps say so once.
_PROGRESS_SECS="${SPRINTBIAS_PROGRESS_SECS:-60}"; [ "$_LIVE" -eq 0 ] || _PROGRESS_SECS=0
_next_progress=$((SECONDS + _PROGRESS_SECS))
_QUIET_SECS=$((_PROGRESS_SECS * 5))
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

# _overlaps_running IDX -> 0 when task IDX and a running or post-landing task, or a doing/
# task a crew member or another work run holds, overlap (sprintbias_task_overlap); prints
# "<shares|uses|changes> <id> <run|work|crew:name> <path>". Read fresh: a worker adds its lines once it starts.
_overlaps_running() {
  local k cur hit mine="" mt mu
  mt="$(_declared_files "${TASK_FILES[$1]}")"; mu="$(_uses_files "${TASK_FILES[$1]}")"
  for ((k=0; k<NTASK; k++)); do
    case "${STATE[$k]}" in 1|3) mine="$mine ${TASK_FILES[$k]##*/}" ;; *) continue ;; esac
    cur="$(_task_where "${TASK_FILES[$k]##*/}")"
    [ -n "$cur" ] || continue
    if hit="$(sprintbias_task_overlap "${TASK_FILES[$1]}" "$cur" "$mt" "$mu")"; then printf '%s %s run %s' "${hit%% *}" "$(task_id "$cur")" "${hit#* }"; return 0; fi
  done
  sprintbias_doing_hold "${TASK_FILES[$1]}" "$$" "$mine"
}

# Launch runnable tasks in launch order while a slot and the cap remain; one
# sharing files with a running task, or changing or using a file it uses or
# changes, waits (said once per file and reason).
_try_launch() {
  local idx j name hit why rid rby rpath; _HELD_OUT=0
  [ "$_LIVE" -eq 1 ] || _free_slots
  while [ "$RUNNING" -lt "$MAX_JOBS" ] && [ "$LAUNCHED" -lt "$COUNT" ] && [ "$HARD_FAIL" -eq 0 ]; do
    idx=-1
    for ((j=0; j<NTASK; j++)); do
      [ "${STATE[$j]}" -eq 0 ] || continue
      if _left_queue "${TASK_FILES[$j]}"; then
        STATE[$j]=2; LAUNCHED=$((LAUNCHED + 1)); continue
      fi
      if ! _is_runnable "${TASK_FILES[$j]}"; then
        _note_wait "${TASK_FILES[$j]##*/}" deps
        if hit="$(_waits_on_crew "${TASK_FILES[$j]}")"; then
          _HELD_OUT=1
          [ "${WAIT_NOTE[$j]}" = "crew $hit" ] || { WAIT_NOTE[$j]="crew $hit"
            echo "  ⏸ #$(task_id "${TASK_FILES[$j]}") waits on #${hit%% *} (crew: ${hit#* }); it starts once that lands in review/"; }
        fi
        continue
      fi
      _waits_on_post_land "${TASK_FILES[$j]}" && { _note_wait "${TASK_FILES[$j]##*/}" deps; continue; }
      _plan_test_hold "$j" && { _note_wait "${TASK_FILES[$j]##*/}" deps; continue; }
      _alone_hold "$j" && { _note_wait "${TASK_FILES[$j]##*/}" files; continue; }
      if hit="$(_overlaps_running "$j")"; then
        _note_wait "${TASK_FILES[$j]##*/}" files
        read -r why rid rby rpath <<<"$hit"; [ "$rby" = run ] || _HELD_OUT=1
        if [ "${WAIT_NOTE[$j]}" != "$why $rpath" ]; then
          WAIT_NOTE[$j]="$why $rpath"; [ "$rby" = run ] && rby="running #$rid" || rby="#$rid (${rby/:/: })"
          echo "  ⏸ #$(task_id "${TASK_FILES[$j]}") waits: $(sprintbias_hold_why "$why" "$rpath" "$rby")"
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
    slot=""; [ "$_LIVE" -eq 1 ] || { sprintbias_slot_claim job; slot="$_sb_slot"; }
    sprintbias_run_mark; mark="$_sb_mark"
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
    ( trap 'echo >&9' EXIT; [ "$_LIVE" -eq 1 ] || sprintbias_slot_env "$slot"; sprintbias_mark_env "$mark"
      _BATCH_LAND=1 _work_batch "$_LIVE" "$log" "${names[@]}" 9>&- || exit $? ) &
    for k in "${mem[@]}"; do PIDS[$k]=$!; STATE[$k]=1; done
  done
}
# _task_time IDX [LEAD] -> "5m, 4m AI · at +5h 27m": entry IDX's own time
# since its last launch (STARTS), the AI seconds its sessions ended since
# its last task_started (LEAD: a batch's session, journaled under its first
# task), and the run's clock, labelled.
_task_time() {
  local n="${TASK_FILES[$1]##*/}" ai=""
  if [ -n "$RUN_JOURNAL" ] && [ "$_SB_JOURNAL" != "-" ]; then
    ai="$(awk -v a="\"task\":\"$n\"" -v b="\"task\":\"${2:-$n}\"" '
      index($0, "\"event\":\"task_started\"") && index($0, a) { s = 0 }
      index($0, "\"event\":\"session_ended\"") && (index($0, a) || index($0, b)) &&
        match($0, /"seconds":"[0-9]+"/) { s += substr($0, RSTART + 11, RLENGTH - 12) }
      END { print s + 0 }' "$RUN_JOURNAL" 2>/dev/null)" || ai=""
  fi
  local _sb_ct own
  _sprintbias_ct $((SECONDS - STARTS[$1])); own="$_sb_ct"
  if [ -n "$ai" ]; then _sprintbias_ct "$ai"; ai=", $_sb_ct AI"; fi
  _sprintbias_ct $((SECONDS - TOTAL_START))
  printf '%s%s · at +%s' "$own" "$ai" "$_sb_ct"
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
    _run_outcome "$_BRC" "$_BLOG"; OUTCOMES[$k]="$_OC"
    echo "$_RULE"
    echo "▸ Finished $n ($(_task_time "$k" "${TASK_FILES[$b]##*/}"), one session)"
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
if [ "$RUNNING" -eq 0 ] && [ "$_HELD_OUT" -eq 0 ]; then
  echo "  (no tasks are currently runnable — all remaining wait on unfinished dependencies)"
fi
echo ""

# Poll for completions; route each immediately, then try to launch more so
# dependents released from hold start without waiting for the whole batch.
# A task a crew member's doing/ task holds, or (plan run) one waiting on a task
# routed to a member, keeps the run polling until that hold ends.
while [ "$RUNNING" -gt 0 ] || [ "$_HELD_OUT" -eq 1 ]; do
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
      _run_outcome "$_rc" "${LOGS[$i]}"; OUTCOMES[$i]="$_OC"; RCS[$i]=$_rc
      echo "$_RULE"
      echo "▸ Finished $_name ($(_task_time "$i"))"
      _progressed=1
      # A plan's test task that failed: its fixes (and it) rejoin the pool.
      if _plan_test_joined "$_name" "${LOGS[$i]}"; then
        STATE[$i]=2; RUNNING=$((RUNNING - 1)); echo ""; continue
      fi
      # A split task's follow-on joins the pool as a pending entry; it
      # depends on this task, so it launches once this one lands.
      if _run_completed "$_name"; then
        _take_follow_ons "$_name"
        for _sf in ${_JOIN[@]+"${_JOIN[@]}"}; do _pool_add "$_sf"; done
        # Completed: the landing steps run as a job that keeps the slot, so
        # a slow suite never stalls other launches; the parent lands the
        # task when it exits, below.
        [ "$_LIVE" -eq 1 ] || POST_OUT[$i]="$LOG_DIR/.post-land-${_name%.md}-$$.out"
        sprintbias_run_mark; MARKS[$i]="$_sb_mark"
        ( trap 'echo >&9' EXIT; [ "$_LIVE" -eq 1 ] || { sprintbias_slot_env "${SLOTS[$i]}"; exec > "${POST_OUT[$i]}" 2>&1; }
          sprintbias_mark_env "${MARKS[$i]}"; _post_land "$_name" "${OUTCOMES[$i]}" "${LOGS[$i]}" 9>&- ) &
        PIDS[$i]=$!
        STATE[$i]=3
        sprintbias_journal post_land_started task "$_name"
        [ "$_LIVE" -eq 1 ] || printf '  ▸ Landing steps running in the background (proof, files, checks, breaker)\n\n'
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
      echo "$_RULE"
      echo "▸ Landing steps done: $_name ($(_task_time "$i"))"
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
  # A fix a landing step filed on a plan member joins this run (plan runs).
  [ "$_progressed" -eq 0 ] || _take_plan_fixes
  { [ "$_progressed" -eq 1 ] || [ "$_HELD_OUT" -eq 1 ]; } && _try_launch
  if [ "$RUNNING" -gt 0 ] && [ "$_PROGRESS_SECS" -gt 0 ] && [ "$SECONDS" -ge "$_next_progress" ]; then
    _pulse=""
    for ((i=0; i<NTASK; i++)); do
      case "${STATE[$i]}" in 1|3) ;; *) continue ;; esac
      # A batch shares one session and log: its first task speaks for it.
      [ "${BATCHOF[$i]}" -lt 0 ] || [ "${BATCHOF[$i]}" -eq "$i" ] || continue
      _new=""
      _tid="$(task_id "${TASK_FILES[$i]}")"
      if [ "${STATE[$i]}" -eq 3 ]; then
        [ "${LAND_SAID[$i]}" -eq 1 ] || { _new="    #$_tid landing"; LAND_SAID[$i]=1; }
      elif [ "$_pulse_py" -eq 1 ]; then
        # One python3 start reads, words and cuts this session's new lines.
        _new="$(sprintbias_stream_filter "${LOGS[$i]}" "${OFFS[$i]}" "    #$_tid " 2>/dev/null || true)"
        _l="${_new%%$'\n'*}"
        case "$_l" in ''|*[!0-9]*) _new="" ;; *) OFFS[$i]="$_l"
          if [ "$_new" = "$_l" ]; then _new=""; else _new="${_new#*$'\n'}"; fi ;; esac
      fi
      if [ -n "$_new" ]; then
        SAID_AT[$i]=$SECONDS; SHOWN_AT[$i]=$SECONDS
      elif [ $((SECONDS - SHOWN_AT[i])) -ge "$_QUIET_SECS" ]; then
        _q=$((SECONDS - SAID_AT[i]))
        if [ "$_q" -ge 60 ]; then _q="$((_q / 60))m"; else _q="${_q}s"; fi
        _new="    #$_tid working (quiet $_q)"; SHOWN_AT[$i]=$SECONDS
      fi
      [ -z "$_new" ] || _pulse="$_pulse$_new"$'\n'
    done
    if [ -n "$_pulse" ]; then
      printf '  · at +%s\n' "$(sprintbias_cost_time $((SECONDS - TOTAL_START)))"
      printf '%s' "$_pulse"
    fi
    _next_progress=$((SECONDS + _PROGRESS_SECS))
  fi
  [ "$RUNNING" -gt 0 ] || [ "$_HELD_OUT" -eq 1 ] && _wait_wake 3
done
exec 9>&-; rm -f "$_WAKE"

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
_named_recap
# One plain result line, then the one next command. "skipped" = tasks left in
# next/ this pass (held on deps, or beyond the launch cap) = defined tasks minus
# those that executed. Uses the full defined set, not COUNT, so held dependents
# are counted even when the cap was not the limiter; a test task's red pass that
# rejoined (_REJOINED) is one task, counted by its rejoined entry.
_done_extra=""
[ "${_PREREQ_ROUTED:-0}" -gt 0 ] && _done_extra=" (${_PREREQ_ROUTED} finished task(s) routed from doing/)"
echo "▸ Done: $COMPLETED completed, $FAILED failed, $INCOMPLETE incomplete, $(( ${#TASK_FILES[@]} - ${_REJOINED:-0} - COMPLETED - FAILED - INCOMPLETE )) skipped — total $((TOTAL_ELAPSED / 60))m $((TOTAL_ELAPSED % 60))s${_done_extra}"
unset _done_extra
# Inside the pipeline, it prints and journals the cost of the whole run.
[ -n "$_IN_PIPELINE" ] || [ "$_SB_JOURNAL" = "-" ] || sprintbias_cost_report "$TOTAL_ELAPSED" "$PLAN_ID" "$RUN_JOURNAL"
_next_cmd() {
  local rec name id why n=0 first=""
  if [ ${#TO_FAIL[@]} -gt 0 ]; then
    IFS="$FAIL_DELIM" read -r name rec _ why <<< "${TO_FAIL[0]}"
    id=$(printf '%s' "$name" | grep -oE '^[0-9]+' || true)
    case "$rec:$why" in
      "failed:$_SETUP_WHY"*) printf './sprint.sh proof %s   # once the setting is in place' "${id:-$name}" ;;
      failed:*|incomplete:*) printf './sprint.sh work %s   # resume what did not finish' "${id:-$name}" ;;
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
[ "$_NAMED_LEFT" -eq 0 ] || exit 1
exit
}
