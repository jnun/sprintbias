# shellcheck shell=bash
# docs/sprintbias/scripts/gate-lib.sh — the shared workability gate.
#
# Sourced (not executed) helper — no shebang or `set`; the caller provides those,
# and must have sourced lib.sh first. This is NOT a CLI command: there is no
# registry row, no dispatch arm, no help page. It is a library of gate functions.
#
# The gate runs the READY/COMPLETE workability review on task files. For each
# file it runs the invariant review contract, writes the ## Questions section +
# stamp, applies the dependency-vs-definition rules, and routes the file by
# verdict (COMPLETE → review/, READY stays where it is — or moves
# to a caller-supplied READY_DIR, e.g. `plan start` promoting a vetted backlog
# member into next/). The reviewer decides each open call (the finishing rule,
# sprintbias_assume_rule) and records it in ## Notes; the shell takes any
# (Suggestion: …) left on the list and files a question with none as the
# person's decision task, which the task then Depends on (stamp READY). A READY
# Done when that names no test returns the task to backlog/. COMPLETE means work is already in the codebase — not the
# docs/tasks/done/ lifecycle folder.
#
# Every surface that may send a task into next/ (the sprint) shares this one
# implementation so verdicts never drift: `work <id>` (an unvetted next/ task), `plan start`,
# and the `chat` folder move. The only supported move is sprintbias_promote_to_sprint (or the
# same READY_DIR=next/ init + review plan start uses in bulk).
#
# Requires from lib.sh: sprintbias_run, sprintbias_ai_mode, sprintbias_ai_tier,
# sprintbias_tier_model, sprintbias_orient, sprintbias_review_verdict,
# move_file, sprintbias_log_path.
#
# Usage:
#   sprintbias_gate_init [KIND] [STAY_DIR] [READY_DIR]  # once — invariant context
#   sprintbias_gate_review FILE              # one task: run + route; sets outputs
#   sprintbias_gate_parallel FILE...         # emit-mode orchestration fan-out
#   sprintbias_promote_to_sprint FILE [KIND] # gate then READY→next/ (only entry)
#
# sprintbias_gate_review sets, on return:
#   SPRINTBIAS_GATE_VERDICT  READY | PERSON | BACKLOG | COMPLETE | EMIT | NOSTAMP | FAILED
#     BACKLOG — READY refused: Done when names no test; moved to backlog/.
#     PERSON  — READY with **Owner**: human (work only the person can do), seen
#               by a move into next/: kept out of the sprint, in backlog/
#               closed with ship --accept <id>.
#   SPRINTBIAS_GATE_HELD     the decision task id READY waits on, else empty
#     EMIT    — emit mode: the surrounding agent runs the review and moves the
#               file itself; nothing to count here.
#     NOSTAMP — the review ran but ended with no JSON result; file left in place.
#     FAILED  — the review process errored; file left in place.
#   SPRINTBIAS_GATE_LOG      exec-mode log path, else empty
#   SPRINTBIAS_GATE_ERROR    raw failure cause when VERDICT=FAILED (may be empty),
#                          else empty. Callers apply their own default text.

# Fix tasks and the plan's human test.
_sb_gate_dir="${BASH_SOURCE[0]%/*}"; [ "$_sb_gate_dir" != "${BASH_SOURCE[0]}" ] || _sb_gate_dir=.
source "$_sb_gate_dir/signoff-lib.sh"

SPRINTBIAS_GATE_REVIEW_DIR="docs/tasks/review"

# Sprint context — an index of every OTHER task queued in next/ and waiting in
# backlog/. The reviewer sees one task at a time; without this it reads the task
# in isolation, finds that the code the task builds on doesn't exist yet, and —
# blind to the sibling task that will create it — mistakes a sequencing
# dependency for a blocker. With the index it can attribute a missing
# prerequisite to a real queued task, record it in '**Depends on**', and stay
# READY. Built once; identical for every task's review.
_sprintbias_gate_sprint_index() {
  local label dir f id title
  for label in next backlog; do
    dir="docs/tasks/$label"
    [ -d "$dir" ] || continue
    for f in "$dir"/*.md; do
      [ -e "$f" ] || continue
      sprintbias_is_task_name "${f##*/}" || continue
      id="${f##*/}"; id="${id%%-*}"
      title=$(grep -m1 '^# ' "$f" 2>/dev/null | sed 's/^#[[:space:]]*//')
      [ -n "$title" ] || title="${f##*/}"
      printf '  - %s (%s): %s\n' "$id" "$label" "$title"
    done
  done
}

# sprintbias_gate_init [KIND] [STAY_DIR] [READY_DIR]
# Resolve the model/tool surface and build the task-independent context every
# review shares: the emit-mode move instruction, the profile pointer, and the
# next/backlog index block. Call once before sprintbias_gate_review /
# sprintbias_gate_parallel.
#   KIND      log-file kind for sprintbias_log_path (default "gate").
#   STAY_DIR  where a READY task stays, for the emit move instruction's wording
#             (default: "its current location"). Ignored when READY_DIR is set.
#   READY_DIR when set, a READY task is MOVED here instead of staying in place —
#             `plan start` passes next/ so a vetted backlog member is promoted
#             into the sprint. Empty (gate) = READY stays where it was.
sprintbias_gate_init() {
  SPRINTBIAS_GATE_KIND="${1:-gate}"
  local stay_dir="${2:-}"
  SPRINTBIAS_GATE_READY_DIR="${3:-}"

  # Tier-aware: empty MODEL_GATE → opus / grok-4.5; foreign pins coerced.
  SPRINTBIAS_GATE_MODEL="$(sprintbias_tier_model GATE)"
  SPRINTBIAS_GATE_TOOLS="Read,Bash,Grep,Glob,Edit,Write"
  SPRINTBIAS_GATE_PERMISSIONS="auto"
  SPRINTBIAS_GATE_MAX_TURNS=40

  # In emit mode the agent moves files itself per its verdict; fold the moves
  # into the prompt. In exec mode the shell moves them by reading the verdict.
  SPRINTBIAS_GATE_MOVE_INSTR=""
  if [ "$(sprintbias_ai_mode)" = "emit" ]; then
    local ready_instr
    if [ -n "$SPRINTBIAS_GATE_READY_DIR" ]; then
      ready_instr="- READY   → git mv the task file to $SPRINTBIAS_GATE_READY_DIR/ || mv it there
  (READY with **Owner**: human is the person's work: it stays out of $SPRINTBIAS_GATE_READY_DIR/, in docs/tasks/backlog/)"
    else
      local stay_where="its current location"
      [ -n "$stay_dir" ] && stay_where="$stay_dir/"
      ready_instr="- READY   → leave the file in $stay_where"
    fi
    SPRINTBIAS_GATE_MOVE_INSTR="

After writing the verdict, act on it. Always move with: git mv SRC DEST || mv SRC DEST
(git mv first; plain mv finishes when the file is untracked).
Route by the stamp you wrote (the contract above says when each applies):
- COMPLETE → git mv the task file to $SPRINTBIAS_GATE_REVIEW_DIR/ || mv it there
  (COMPLETE = work already in the codebase; not docs/tasks/done/)
$ready_instr
Then, when its ## Grounding lists conflicts, print them for the human:
▸ Conflicts noted in <task name>:
    - <each conflict line, as written>
    Disagree? → ./sprint.sh newtask \"<the change you want>\""
  fi

  # Orientation is task-independent — resolve it once, not per task.
  SPRINTBIAS_GATE_ORIENT="$(sprintbias_orient)"

  local idx
  idx="$(_sprintbias_gate_sprint_index)"
  SPRINTBIAS_GATE_SPRINT_BLOCK=""
  if [ -n "$idx" ]; then
    SPRINTBIAS_GATE_SPRINT_BLOCK="

Other tasks already in this sprint (next/) and the backlog — a prerequisite this
task builds on is very likely one of these: name it under **Depends on** and keep THIS task ready:
$idx"
  fi
}

# The invariant review contract. Both the sequential per-task path and the
# claude-code parallel-subagent path build their prompt from this one source so
# the two can never drift. $1 is the task file the reviewer must read and edit.
sprintbias_gate_contract() {
  cat <<EOF
You are a senior developer reviewing a task before it enters a sprint.

${SPRINTBIAS_GATE_ORIENT}
$(sprintbias_policy build)
$(sprintbias_policy test)
$(sprintbias_policy audit)${SPRINTBIAS_GATE_SPRINT_BLOCK}

The task file is at: $1 — read it first.

$(sprintbias_task_rules)
The durable brief:
- ## Problem
- ## Done when (automated) — each outcome names its test or command in
  backticks (\`bash docs/tests/test-x.sh\`). When these pass, an agent may
  land the task.
- ## Signoff (human) — what only a person can judge; checked before done/
- ## Notes and ## References — optional
An older task with ## Success criteria instead: that section reads as Done when
(automated). Rename its heading to ## Done when (automated) and add
## Signoff (human) after it when you sharpen it.

Keep commit, push and release out of Done when, Signoff and Notes: they stay
the person's, and a task file that names them is not an ask.

Your job:
1. Read the task file at $1.
2. Ensure the durable brief is present (see "Fill the brief first" below).
3. Read the actual source files this task references. Thoroughly check the
   current code against Done when (automated) (and any concrete notes/references).
4. Sort each outcome: COMPLETE (already in the code), REMAINING (still to do),
   or a call to decide (see "Questions in the gate"). Code missing because a
   queued task will build it is a dependency (see "Dependencies").
5. Ground the task: write or complete its ## Grounding section (see "Grounding"
   below), settling each conflict in place.
6. Produce an overall verdict: READY or COMPLETE.

Fill the brief first (before stamping READY):
- Write the durable work in ## Problem, ## Done when (automated) and
  ## Signoff (human). Split a mixed list: what a test or command proves goes
  under Done when (automated); what needs a person's judgment goes under
  Signoff (human).
- Done when (automated) names at least one test or command in backticks — the
  existing suite script that covers the change, or the new test the work adds
  (name its path). READY requires this (the shell enforces it).
- Template blanks with a clear title, Notes, References or code: write a
  concise Problem and a testable Done when (automated) from them.
- A Done when line that lists cases names a check per case, drawn from
  test.md ## Edge cases and sized by test.md ## Proving work. A gap you find in another code path: ./sprint.sh newtask
  "<the failing case>".
- Notes may hold short hints and the calls you made. Leave ## Completed /
  ### Files changed for after work.

$(sprintbias_grounding_rule)

$(sprintbias_assume_rule)

Questions in the gate: decide each one. By the finishing rule above, write the
pick into the body (Done when when a test proves it, Signoff (human) when a
person checks it, otherwise Notes). Fold micro-choices and implementer
judgment without a line. '### Questions for the developer'
then reads: None — task is fully defined. READY and COMPLETE require that
line; the shell takes any (Suggestion: …) left there as the answer.

A decision only the person can make (it changes the goal or the result, and no
reasonable default exists): leave that one question under '### Questions for
the developer' with no suggestion and stamp READY. The shell files it as the
person's decision task in this plan, and this task waits on it in next/.

Verdicts:
- READY — Problem and Done when (automated) are filled, Done when names a test
  or command in backticks, work remains, and a developer can start. Waiting on
  other tasks is fine (see Dependencies).
- COMPLETE — everything is already in the code (stamp **Status: COMPLETE**;
  it routes to review/, not done/). Note what is implemented and any defect
  as remaining work.
- A gap the finishing rule settles (a person-only check, missing access,
  criteria that contradict each other or the code): settle it, then READY.

Person work: when the task's whole job needs the person's own access or
judgment (a store listing, a production switch, approving public copy, a
sign-off on a device), it is fully defined work only the person can do. Set
'**Owner**: human' near the top (add the field when absent), stamp READY, and
say why in one line in ## Notes (- Decided: person work, because …). Done when
may then list what the person does, with no test. The shell keeps it out of
next/ and agents leave it; the person does it when the plan closes, or any
time with ./sprint.sh ship --accept <id>. It holds no other task: a
dependent builds on the assumption it happens. Add '**Safety hold**: <why>'
only when building a dependent first risks security or safety (live secrets,
production data, real money, real users, an irreversible step); then its
dependents wait for it.

Dependencies (sequencing): when this task builds on work another
task in next/ or backlog/ will produce — even a rough one — record those ids
in a bold '**Depends on**:' field near the top (e.g. '**Depends on**: 900-920,
922'), adding or completing it, and keep the verdict. The runner holds the task
until each prerequisite lands (review/ with a proof line) or reaches done/.

Touching: every READY task carries one '**Touching:** <paths>' line, first in
its ## Grounding, naming the files the work will change (your best
prediction); keep one it already has. Right after it, one '**Uses:** <paths>'
line names the few files outside Touching whose change would break this work
(what the change or its tests load, call or run through: a shared library,
config, the test harness), or '**Uses:** none'. Work holds apart tasks that
share a file, or where one changes a file the other uses.
Size: when a READY task is small (a short change in a file or two, no new
command or design call), also add '**Size**: small' near the top; small tasks
that share a file run in one worker session.

Then add a ## Questions section at the end of the task file (before any HTML
comments), replacing one left by a previous review:

## Questions

**Status: READY**

(or **Status: COMPLETE** — that bold stamp on its own
line directly under ## Questions, nothing else on the line. Never DONE.)

### Already complete
Code findings: what is already implemented and verified (by file or
function) and any quality concern. Nothing yet: "None — no matching
implementation found." and brief bullets of what you checked.

### Remaining work
Short concrete outcomes still left against Done when (automated), for the
implementer who runs work.

### Questions for the developer
None — task is fully defined.

$(sprintbias_result_contract 'READY|COMPLETE')
The verdict is the stamp you wrote.

You may only use Edit/Write on the task file at $1.
EOF
}

# ── Orchestration-capable fast path: parallel subagents ─────────────────────
# On claude-code / grok-build in emit mode, one subagent per task is faster than
# N sequential prompts; reviews are independent. Subagent wording comes from
# sprintbias_subagent_parallel_dispatch (Task tool vs spawn_subagent). Args: the
# task file paths to review (one subagent each).
sprintbias_gate_parallel() {
  local count=$# f _parallel_files=""
  for f in "$@"; do
    _parallel_files="${_parallel_files}
- ${f}"
  done

  sprintbias_run -p "You are orchestrating a parallel task-definition review of $count tasks.

$(sprintbias_subagent_parallel_dispatch gate) Each subagent reviews exactly one file and
follows this contract verbatim, substituting its assigned file path.
$(sprintbias_subagent_no_nest)

COMPLETE SET — gate EVERY listed file. Do not sample, skip, or stop early after a
subset (hosts sometimes limit concurrent subagents; if so, run further waves until
every file has a verdict). The final summary must have exactly $count rows — one
per listed path. Missing a path is a failure of this orchestration, not a pass.

────────────────────────────────────────────────────────────
$(sprintbias_gate_contract "<the task file assigned to this subagent>")${SPRINTBIAS_GATE_MOVE_INSTR}
────────────────────────────────────────────────────────────

Task files to review (one subagent each — all $count required):${_parallel_files}

When every subagent has finished, print a summary table: one row per task with
its file name and final verdict (READY / COMPLETE). Count the rows —
if fewer than $count, launch another wave for the missing files and finish them."
}

# Return a task the shell refused to keep READY, because its Done when
# (automated) names no test or command, to backlog/ (undefined work): drop its
# stamp and say why in ## Notes. $1 is the task file; prints its new path.
_sprintbias_gate_to_backlog() {
  local file="$1" name dest
  name="$(basename "$file")"
  dest="docs/tasks/backlog/$name"
  python3 - "$file" "$(date +%Y-%m-%d)" <<'PY' || true
import re, sys
path, day = sys.argv[1:3]
text = open(path, encoding="utf-8").read()
text = re.sub(r"(?m)^\*\*Status: (READY|BLOCKED|COMPLETE)\*\*[ \t]*\n?", "", text)
line = (f"- Decided: returned to backlog (gate review {day}), because Done when (automated) "
        "names no test or command; name one in backticks, then ./sprint.sh work " + path.rsplit("/", 1)[-1].split("-", 1)[0])
m = re.search(r"(?m)^## Notes[ \t]*\n", text)
if m:
    text = text[:m.end()] + "\n" + line + "\n" + text[m.end():]
else:
    text = text.rstrip("\n") + "\n\n## Notes\n\n" + line + "\n"
open(path, "w", encoding="utf-8").write(text)
PY
  if [ ! "$file" -ef "$dest" ] 2>/dev/null; then
    mkdir -p docs/tasks/backlog
    move_file "$file" "$dest"
  fi
  printf '%s' "$dest"
}

# sprintbias_gate_review FILE
# Run the gate on ONE task file in the current AI mode, apply its verdict, and
# report the outcome via the SPRINTBIAS_GATE_* output variables (see header).
# In exec mode the file is moved here (COMPLETE → review/, BACKLOG → backlog/); in
# emit mode the surrounding agent performs the move per the folded-in instruction.
# shellcheck disable=SC2034  # SPRINTBIAS_GATE_VERDICT/LOG/ERROR are outputs read by callers
sprintbias_gate_review() {
  local task_file="$1" task_name
  task_name="$(basename "$task_file")"
  # Names this review's sessions in the run journal.
  local SPRINTBIAS_SESSION_STEP="${SPRINTBIAS_SESSION_STEP:-gate}" SPRINTBIAS_SESSION_TASK="$task_name" SPRINTBIAS_SESSION_LOG=""
  SPRINTBIAS_GATE_LOG=""
  SPRINTBIAS_GATE_ERROR=""
  SPRINTBIAS_GATE_CONFLICTS=""
  SPRINTBIAS_GATE_HELD=""

  local prompt
  prompt="$(sprintbias_gate_contract "$task_file")${SPRINTBIAS_GATE_MOVE_INSTR}"

  local _model_args=()
  [ -n "$SPRINTBIAS_GATE_MODEL" ] && _model_args=(--model "$SPRINTBIAS_GATE_MODEL")

  # Emit mode: print the review prompt for the current agent to run and move.
  if [ "$(sprintbias_ai_mode)" = "emit" ]; then
    sprintbias_run -p "$prompt" \
      ${_model_args[@]+"${_model_args[@]}"} \
      --tools "$SPRINTBIAS_GATE_TOOLS" --permissions "$SPRINTBIAS_GATE_PERMISSIONS"
    SPRINTBIAS_GATE_VERDICT="EMIT"
    return 0
  fi

  local log_file
  log_file="$(sprintbias_log_path "$SPRINTBIAS_GATE_KIND" "$task_name")"
  SPRINTBIAS_GATE_LOG="$log_file"
  SPRINTBIAS_SESSION_LOG="$log_file"

  if sprintbias_run -p "$prompt" \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "$SPRINTBIAS_GATE_TOOLS" \
    --permissions "$SPRINTBIAS_GATE_PERMISSIONS" \
    --max-turns "$SPRINTBIAS_GATE_MAX_TURNS" \
    --output-format json > "$log_file"; then

    # Route by the session's JSON result; a file stamp that is missing or
    # disagrees is written from it, so the file matches the route. No result
    # reads as no verdict: NOSTAMP, the file left in place.
    # An open question with a (Suggestion: …) is taken as answered below; one
    # with no suggestion is the person's decision, filed below.
    sprintbias_interpret_run "$log_file"
    sprintbias_session_result 'READY|BLOCKED|COMPLETE'
    _verdict="$SPRINTBIAS_RESULT_VERDICT"
    if [ -n "$_verdict" ] && [ "$(sprintbias_review_verdict "$task_file")" != "$_verdict" ]; then
      sprintbias_set_review_status "$task_file" "$_verdict" \
        || printf '\n## Questions\n\n**Status: %s**\n' "$_verdict" >> "$task_file"
    fi
    # A READY or COMPLETE task needs a full ## Grounding and a **Tests** line that names a
    # targeted test (sprintbias_suite_only): one resume asks for only what is missing; a gap
    # left after it warns, and the verdict stands. It runs before the invariants below, so
    # they judge the file as the resume left it, and the review's stamp is written back as the one stamp.
    if [ "$_verdict" = "READY" ] || [ "$_verdict" = "COMPLETE" ]; then
      _gap="$(sprintbias_grounding_missing "$task_file")"
      _only="$(sprintbias_suite_only "$task_file")"
      if [ -n "$_gap" ] || [ -n "$_only" ]; then
        _ask=""
        [ -z "$_gap" ] || _ask="The gate review left ## Grounding incomplete in $task_file; missing: $_gap.
Read the task file and the sources it touches, then add those lines.
**Touching:** names the files the work will change; **Uses:** the files outside Touching whose change would break it (what its tests load), or none.
$(sprintbias_policy build)

$(sprintbias_grounding_rule)
"
        [ -z "$_only" ] || _ask="${_ask:+$_ask
}The task in $task_file $_only.
Rewrite its **Tests** line to name the test scripts (with their filter arguments) that prove its Done when; the whole suite runs on its own.
"
        # A second session on the same review: the run's cost counts it a rerun.
        SPRINTBIAS_SESSION_STEP=resume sprintbias_run -p "$_ask
Edit only the ## Grounding section and the **Tests** line; leave every other section as it is.
You may only use Edit/Write on the task file at $task_file." \
          ${_model_args[@]+"${_model_args[@]}"} \
          --tools "$SPRINTBIAS_GATE_TOOLS" \
          --permissions "$SPRINTBIAS_GATE_PERMISSIONS" \
          --max-turns "$SPRINTBIAS_GATE_MAX_TURNS" \
          --output-format json >> "$log_file" 2>&1 || true
        sprintbias_set_review_status "$task_file" "$_verdict" || true
        _gap="$(sprintbias_grounding_missing "$task_file")"
        [ -n "$_gap" ] && echo "  ⚠ $task_name: ## Grounding still lacks $_gap after one resume; verdict stands" >&2
        _only="$(sprintbias_suite_only "$task_file")"
        [ -n "$_only" ] && echo "  ⚠ $task_name $_only after one resume; verdict stands" >&2
      fi
      unset _gap _only _ask
    fi
    # An older reviewer's BLOCKED is read as READY with its question: the
    # decision path below holds the task on the person's answer.
    if [ "$_verdict" = "BLOCKED" ]; then
      _verdict="READY"
      sprintbias_set_review_status "$task_file" "READY" || true
      if ! sprintbias_has_open_questions "$task_file"; then
        SPRINTBIAS_GATE_HELD="$(sprintbias_hold_on_decision "$task_file" "${SPRINTBIAS_RESULT_SUMMARY:-}")" \
          || { SPRINTBIAS_GATE_HELD=""; _verdict="BACKLOG"; }
      fi
    fi
    # A question with a (Suggestion: …) is answered by it; one with none is a
    # decision only the person can make: filed as their task, which this task
    # Depends on, and the verdict stands (sprintbias_hold_open_questions).
    # When no decision task can be filed, the task returns to backlog/.
    if { [ "$_verdict" = "READY" ] || [ "$_verdict" = "COMPLETE" ]; } \
         && sprintbias_has_open_questions "$task_file"; then
      if sprintbias_hold_open_questions "$task_file"; then
        SPRINTBIAS_GATE_HELD="$(sprintbias_decision_holds "$task_file" | tail -1 | cut -d'|' -f1)"
      elif sprintbias_has_open_questions "$task_file"; then
        _verdict="BACKLOG"
        echo "  ⚠ A question has no answer and no decision task could be filed — returned to backlog/" >&2
      fi
    fi
    # Invariant: READY needs a testable Done when (automated) — a test or
    # command in backticks — so the worker can prove the task done. Without
    # one the task is not defined yet: it returns to backlog/.
    # Person work needs no test: the person closes it with ship --accept.
    if [ "$_verdict" = "READY" ] && ! sprintbias_is_person_task "$task_file" \
         && ! sprintbias_done_when_testable "$task_file"; then
      _verdict="BACKLOG"
      echo "  ⚠ Done when (automated) names no test or command — returned to backlog/ (cannot stay READY)" >&2
    fi
    # Surface the conflicts the review settled under ## Grounding, so the human
    # sees them now — not only when they next open the file.
    SPRINTBIAS_GATE_CONFLICTS="$(sprintbias_grounding_conflicts "$task_file")"
    if [ -n "$SPRINTBIAS_GATE_CONFLICTS" ]; then
      echo "  ▸ Conflicts noted in $task_name (## Grounding):" >&2
      printf '%s\n' "$SPRINTBIAS_GATE_CONFLICTS" | sed 's/^/    /' >&2
      echo "    Disagree? → ./sprint.sh newtask \"<the change you want>\"" >&2
    fi
    case "$_verdict" in
      BACKLOG)
        _sprintbias_gate_to_backlog "$task_file" >/dev/null
        SPRINTBIAS_GATE_VERDICT="BACKLOG"
        ;;
      COMPLETE)
        move_file "$task_file" "$SPRINTBIAS_GATE_REVIEW_DIR/$task_name"
        SPRINTBIAS_GATE_VERDICT="COMPLETE"
        ;;
      READY)
        # Default (gate): READY stays put. With READY_DIR set (plan start),
        # a vetted member is promoted — moved into next/ — only now that it
        # graded READY, so unready work never touches the sprint.
        # Re-vet of a member already in next/: same path → no-op (do not
        # call move_file on identical src/dest).
        # Person work (Owner: human) never enters the sprint: it stays in
        # place as PERSON.
        if [ -n "${SPRINTBIAS_GATE_READY_DIR:-}" ] && sprintbias_is_person_task "$task_file"; then
          SPRINTBIAS_GATE_VERDICT="PERSON"
          unset _verdict
          return 0
        fi
        if [ -n "${SPRINTBIAS_GATE_READY_DIR:-}" ]; then
          _ready_dest="$SPRINTBIAS_GATE_READY_DIR/$task_name"
          if [ ! "$task_file" -ef "$_ready_dest" ] 2>/dev/null; then
            move_file "$task_file" "$_ready_dest"
          fi
          unset _ready_dest
        fi
        SPRINTBIAS_GATE_VERDICT="READY"
        ;;
      *)
        SPRINTBIAS_GATE_VERDICT="NOSTAMP"
        ;;
    esac
    unset _verdict
  else
    SPRINTBIAS_GATE_ERROR=$(grep -oE 'API Error[^"]*' "$log_file" 2>/dev/null | tail -1 || true)
    SPRINTBIAS_GATE_VERDICT="FAILED"
  fi
  return 0
}

# sprintbias_promote_to_sprint FILE [KIND]
# The only supported way to move a task into next/ (the sprint). Runs the shared
# workability gate; routes by verdict:
#   READY    → next/   (stamped workable; held on the person's decision task
#              when a question only they can answer is filed)
#   BACKLOG  → backlog/ (Done when names no test: not defined yet)
#   COMPLETE → review/ (work already in the codebase)
# Never raw-mv into next/. KIND is the log-file kind (default: gate).
# Sets SPRINTBIAS_GATE_* like sprintbias_gate_review. Returns 0 after a completed
# review attempt; non-zero only when the file is missing.
sprintbias_promote_to_sprint() {
  local task_file="${1:?sprintbias_promote_to_sprint: file required}"
  local kind="${2:-gate}"
  if [ ! -f "$task_file" ]; then
    SPRINTBIAS_GATE_VERDICT="FAILED"
    SPRINTBIAS_GATE_ERROR="file not found: $task_file"
    SPRINTBIAS_GATE_LOG=""
    return 1
  fi
  mkdir -p docs/tasks/next docs/tasks/backlog "$SPRINTBIAS_GATE_REVIEW_DIR"
  # Always re-init so READY_DIR is next/ even if a prior stay-in-place gate init
  # ran in this process.
  sprintbias_gate_init "$kind" "docs/tasks/next" "docs/tasks/next"
  sprintbias_gate_review "$task_file"
}

# sprintbias_backlog_prereqs FILE... -> the backlog/ ids FILEs wait on (through each one's
# own prerequisites) the gate could keep: not person work, a tested Done when, and
# not a file the gate already kept in backlog/ unchanged (docs/tmp/gate-backlog.sums).
SPRINTBIAS_BACKLOG_SUMS="docs/tmp/gate-backlog.sums"
sprintbias_backlog_prereqs() {
  local todo="" seen=" " id path f
  for f in "$@"; do todo="$todo $(sprintbias_unmet_deps "$f")"; done
  while set -- $todo && [ "$#" -gt 0 ]; do
    id="$1"; shift; todo="$*"
    case "$seen" in *" $id "*) continue ;; esac
    seen="$seen$id "
    [ "$(sprintbias_task_stage "$id" 2>/dev/null || true)" = backlog ] || continue
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    [ -n "$path" ] || continue
    sprintbias_is_person_task "$path" && continue
    sprintbias_done_when_testable "$path" || continue
    grep -qxF "$(cksum < "$path") ${path##*/}" "$SPRINTBIAS_BACKLOG_SUMS" 2>/dev/null && continue
    printf '%s\n' "$id"
    todo="$todo $(sprintbias_unmet_deps "$path")"
  done | sort -n | tr '\n' ' ' | sed 's/ *$//'
}

# _backlog_keep NAME — record backlog/NAME's cksum as kept, so the gate skips it until it changes.
_backlog_keep() {
  [ -f "docs/tasks/backlog/$1" ] || return 0
  mkdir -p docs/tmp
  { grep -vF " $1" "$SPRINTBIAS_BACKLOG_SUMS" 2>/dev/null || true
    printf '%s %s\n' "$(cksum < "docs/tasks/backlog/$1")" "$1"; } > "$SPRINTBIAS_BACKLOG_SUMS.$$" \
    && mv "$SPRINTBIAS_BACKLOG_SUMS.$$" "$SPRINTBIAS_BACKLOG_SUMS"
}

# sprintbias_plan_word ID -> "plan P" for the plan that lists task ID (else its **Plan**), or "no plan".
sprintbias_plan_word() {
  local p path
  p="$(sprintbias_primary_plan_of "$1")"
  if [ -z "$p" ] && path="$(sprintbias_task_path "$1" 2>/dev/null)"; then
    p="$(sprintbias_meta_value "$path" Plan | tr -dc '0-9')"
  fi
  if [ -n "$p" ]; then printf 'plan %s' "$p"; else printf 'no plan'; fi
}

# _needed_by ID "IDS" FILE... -> "#A, #B": the FILEs and the pulled backlog/ IDS that wait on ID.
_needed_by() {
  local id="$1" ids=" $2 " f out="" d
  shift 2
  for f in "$@" docs/tasks/backlog/*.md; do
    [ -f "$f" ] || continue
    case "$f" in docs/tasks/backlog/*) case "$ids" in *" $(task_id "$f") "*) ;; *) continue ;; esac ;; esac
    for d in $(sprintbias_unmet_deps "$f"); do
      [ "$d" = "$id" ] || continue
      case "$out, " in *"#$(task_id "$f"), "*) ;; *) out="${out:+$out, }#$(task_id "$f")" ;; esac
    done
  done
  printf '%s' "${out:-?}"
}

# sprintbias_pull_backlog_prereqs FILE... — gate each of them once; READY paths (now in
# next/) go in SPRINTBIAS_PULLED. A check that kept one in backlog/ (BACKLOG, NOSTAMP)
# records its file's cksum, so it is not paid for again until the file changes.
# Emit mode prints the checks and the re-run lines and sets SPRINTBIAS_PULL_EMITTED=1; each emitted file
# goes in docs/tmp/gate-backlog.emitted, and the next call that finds it still in
# backlog/ records it as kept (its sum taken after the check's own edits).
SPRINTBIAS_BACKLOG_EMITTED="docs/tmp/gate-backlog.emitted"
sprintbias_pull_backlog_prereqs() {
  local ids id p name
  SPRINTBIAS_PULLED=()
  SPRINTBIAS_PULL_EMITTED=0
  if [ -f "$SPRINTBIAS_BACKLOG_EMITTED" ]; then
    while IFS= read -r name; do [ -n "$name" ] && _backlog_keep "$name"; done < "$SPRINTBIAS_BACKLOG_EMITTED"
    rm -f "$SPRINTBIAS_BACKLOG_EMITTED"
  fi
  [ "$#" -gt 0 ] || return 0
  ids="$(sprintbias_backlog_prereqs "$@")"
  [ -n "$ids" ] || return 0
  echo "▸ Queued work depends on backlog/ task(s) ${ids// /, } — gating them first:"
  for id in $ids; do
    p="$(sprintbias_task_path "$id")"; name="${p##*/}"
    echo "  #$id ($(sprintbias_plan_word "$id")), needed by $(_needed_by "$id" "$ids" "$@")"
    sprintbias_promote_to_sprint "$p" work || true
    echo "  $(sprintbias_promote_summary "$name" | head -1)"
    case "${SPRINTBIAS_GATE_VERDICT:-}" in
      READY) SPRINTBIAS_PULLED+=("docs/tasks/next/$name") ;;
      BACKLOG|NOSTAMP) _backlog_keep "$name" ;;
      EMIT) SPRINTBIAS_PULL_EMITTED=1
        mkdir -p docs/tmp; printf '%s\n' "$name" >> "$SPRINTBIAS_BACKLOG_EMITTED" ;;
    esac
  done
  echo ""
  [ "$SPRINTBIAS_PULL_EMITTED" -eq 1 ] || return 0
  # Emit mode gates and works in separate passes: the caller stops after these lines.
  echo "▸ Run the readiness check above, then re-run ./sprint.sh work:"
  echo "    READY    → worked with its dependent on the next run"
  echo "    Kept in backlog/ → its dependent waits; not checked again until the file changes"
}

# Human one-liner for a gate verdict (stdout). Safe when VERDICT unset.
sprintbias_promote_summary() {
  local name="${1:-task}"
  case "${SPRINTBIAS_GATE_VERDICT:-}" in
    READY)
      if [ -n "${SPRINTBIAS_GATE_HELD:-}" ]; then
        echo "✓ READY → next/: $name — held on #$SPRINTBIAS_GATE_HELD, a decision only you can make → answer it, then ./sprint.sh ship --accept $SPRINTBIAS_GATE_HELD"
      else
        echo "✓ READY → next/: $name"
      fi ;;
    PERSON)   echo "⊘ yours (**Owner**: human) — kept out of next/, only you can do it: $name → done it? ./sprint.sh ship --accept ${name%%-*}" ;;
    BACKLOG)  echo "⊘ backlog/: $name — Done when names no test or command → ./sprint.sh chat ${name%%-*}" ;;
    COMPLETE) echo "✓ COMPLETE → review/: $name" ;;
    EMIT)     echo "▸ Readiness check emitted for $name — run the prompt above (READY → next/)." ;;
    NOSTAMP)  echo "✗ readiness check NOSTAMP: $name — left in place (no verdict written) → retry: ./sprint.sh work ${name%%-*}" ;;
    FAILED)
      echo "✗ readiness check FAILED: $name — left in place → retry: ./sprint.sh work ${name%%-*}"
      [ -n "${SPRINTBIAS_GATE_ERROR:-}" ] && echo "  ${SPRINTBIAS_GATE_ERROR}"
      [ -n "${SPRINTBIAS_GATE_LOG:-}" ] && echo "  log: $SPRINTBIAS_GATE_LOG"
      ;;
    *)        echo "? readiness check ${SPRINTBIAS_GATE_VERDICT:-unknown}: $name" ;;
  esac
}

# sprintbias_fast_parallel [STEADY] [PLAN_ID] — settle the caller's PARALLEL / MAX_JOBS
# for work. STEADY=1 (a --steady flag) runs sequentially; with no parallel flag,
# fast mode runs 4 jobs and a plan run (PLAN_ID set) runs MAX_JOBS (2 by default);
# otherwise the flags stand (--jobs N keeps its count).
sprintbias_fast_parallel() {
    if [ "${1:-0}" -eq 1 ]; then
        PARALLEL=0
    elif [ "${PARALLEL:-0}" -eq 0 ] && sprintbias_fast_on; then
        PARALLEL=1; MAX_JOBS=4
    elif [ "${PARALLEL:-0}" -eq 0 ] && [ -n "${2:-}" ]; then
        # plan start organized the members and checked them for overlap; the holds keep the rest apart.
        PARALLEL=1
    fi
}

# The grounding contract: before a task is worked, its file names the sources
# it relies on, copies the terms it uses, and settles its conflicts. Shared by
# the gate (writes it) and work (fills what is missing) so both say it once.
sprintbias_grounding_rule() {
    cat <<'EOF'
Grounding (before any other work): the task file carries a ## Grounding
section after ## References. Write it, or add what is missing, as build.md
## Grounding says.

## Grounding

**Sources:** `path` (what it governs), comma-separated: the map entries this task touches.
**Standards:** `path` → section, the rule for each design call; 'None — no design calls.' when none.
**Terms:**
- **term** — definition copied word for word from the glossary; 'None.' when it has none.
**Conflicts:**
- <what disagrees with what> → <how the work proceeds>
('None found.' when there are none.)

A conflict that changes scope is decided like any call. A decision that goes
against a policy rule is a Consequence (the finishing rule's form) whose
because ends: it departs from "<the rule>" in `<its doc>`.
EOF
}

# sprintbias_grounding_missing FILE — the ## Grounding lines FILE lacks, on
# one line, comma-separated (**Touching:**, **Uses:**, **Sources:**,
# **Standards:**, **Terms:**, **Conflicts:**; "none" counts as present), or
# "## Grounding" when the section is missing. Nothing when all six are there. Reads CRLF files; a line under another ## heading does
# not count, nor does a fenced example. The gate resumes once on a gap, then warns.
sprintbias_grounding_missing() {
    [ -f "$1" ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        { sub(/\r$/, "") }
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## / { in_g = ($0 ~ /^## Grounding[[:space:]]*$/); if (in_g) seen = 1; next }
        in_g && match($0, /^\*\*(Sources|Standards|Terms|Conflicts):\*\*/) { have[substr($0, 3, RLENGTH - 5)] = 1 }
        in_g && match($0, /^[[:space:]]*([-*+][[:space:]]+)?\*\*(Touching|Uses)(:\*\*|\*\*[[:space:]]*:)/) { k0 = substr($0, RSTART, RLENGTH); sub(/^[^A-Z]*/, "", k0); sub(/[^A-Za-z].*$/, "", k0); have[k0] = 1 }
        END {
            if (!seen) { print "## Grounding"; exit }
            n = split("Touching Uses Sources Standards Terms Conflicts", k, " "); out = ""
            for (i = 1; i <= n; i++) if (!(k[i] in have)) out = out (out == "" ? "" : ", ") "**" k[i] ":**"
            if (out != "") print out
        }
    ' "$1"
}

# Print the conflict bullets recorded under ## Grounding → **Conflicts:** in
# FILE (one per line, leading "- " kept). Nothing when absent or "None found."
# Fenced examples are skipped.
sprintbias_grounding_conflicts() {
    local f="$1"
    [ -f "$f" ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## / { in_g = ($0 ~ /^## Grounding[[:space:]]*$/); in_c = 0; next }
        in_g && /^\*\*Conflicts:\*\*/ { in_c = 1; next }
        in_g && /^\*\*[A-Za-z ]+:\*\*/ { in_c = 0; next }
        in_c && /^- / { if ($0 !~ /^- *None/) print }
    ' "$f"
}

# sprintbias_done_when_testable FILE -> exit 0 when the automated done-when
# names at least one test or command, written in backticks
# (`bash docs/tests/test-x.sh`, `npm test`). A backticked heading such as
# `## Problem` does not count. The gate keeps a task out of next/ until this holds.
sprintbias_done_when_testable() {
    sprintbias_done_when "$1" | grep -qE '`[^`#[:space:]][^`]*`'
}

# sprintbias_set_review_status FILE STATUS
# Rewrite **Status: …** in the LAST ## Questions section as its one stamp line
# (creates it if the section exists without one; drops any later stamp line).
# STATUS is READY | BLOCKED | COMPLETE.
sprintbias_set_review_status() {
    local file="$1" status="$2"
    [ -f "$file" ] || return 1
    case "$status" in
        READY|BLOCKED|COMPLETE) ;;
        *) return 1 ;;
    esac
    python3 - "$file" "$status" <<'PY' || return 1
import re, sys
path, status = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
parts = re.split(r"(?m)^(?=## Questions\s*$)", text)
if len(parts) < 2:
    sys.exit(1)
head, last = "".join(parts[:-1]), parts[-1]
stamp = f"**Status: {status}**"
# A stamp is a line of its own; prose that quotes one stays as written.
line = re.compile(r"(?m)^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[ \t]*$")
m = line.search(last)
if m:
    # Rewrite at the match, then drop any later stamp line (a resume that stamped again).
    rest = re.sub(r"(?m)^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[ \t]*(\n|\Z)", "", last[m.end():])
    last = last[:m.start()] + stamp + rest
else:
    # Insert stamp right after the ## Questions heading.
    last = re.sub(
        r"(?m)^(## Questions\s*\n)",
        r"\1\n" + stamp + "\n",
        last,
        count=1,
    )
open(path, "w", encoding="utf-8").write(head + last)
PY
}

# sprintbias_accept_suggestions FILE
# For each still-open question that carries (Suggestion: …), fold the suggestion
# into ## Notes as a "- Decided:" line and delete the question. Questions
# without a suggestion stay. When the list is empty, write
# "None — task is fully defined." under ### Questions for the developer.
# Prints: settled=N remaining=M
# Exit 0 always when file exists (even if nothing settled).
sprintbias_accept_suggestions() {
    local file="$1"
    [ -f "$file" ] || return 1
    python3 - "$file" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()

q_heads = list(re.finditer(r"(?m)^## Questions\s*$", text))
if not q_heads:
    print("settled=0 remaining=0")
    sys.exit(0)
qh_start = q_heads[-1].start()
# From last ## Questions to EOF (or keep rest of file after we splice)
tail = text[qh_start:]
dev = re.search(r"(?m)^### Questions for the developer\s*\n", tail)
if not dev:
    print("settled=0 remaining=0")
    sys.exit(0)
dev_body_rel = dev.end()
# End of developer-questions body: next ## / ### heading after the dev heading
rest_after_dev = tail[dev_body_rel:]
end_m = re.search(r"(?m)^(?:## |### )", rest_after_dev)
if end_m:
    body = rest_after_dev[: end_m.start()]
    after_body = rest_after_dev[end_m.start() :]
else:
    body = rest_after_dev
    after_body = ""

# Parse list items; join continuation lines (indented or non-marker non-blank).
raw_lines = body.splitlines()
items = []  # full multi-line strings without trailing newline
cur = None
for line in raw_lines:
    if re.match(r"^([-*]|[0-9]+\.)\s", line):
        if cur is not None:
            items.append(cur)
        cur = line
    elif cur is not None and line.strip() and not re.match(r"^(## |### )", line):
        cur += " " + line.strip()
    else:
        if cur is not None:
            items.append(cur)
            cur = None
if cur is not None:
    items.append(cur)

sug_re = re.compile(r"\(\s*Suggestion\s*:\s*(.+?)\)\s*$", re.IGNORECASE | re.DOTALL)
sug_re_any = re.compile(r"\(\s*Suggestion\s*:\s*(.+?)\)", re.IGNORECASE | re.DOTALL)

def is_sentinel(plain: str) -> bool:
    if re.match(r"(?i)^(resolved|answered|decided|settled|none)\b", plain):
        return True
    if re.search(r"(?i)(?:—|–|\-)\s*(resolved|answered|decided|settled)\b", plain):
        return True
    if re.search(r"(?i)\((resolved|answered|decided|settled)\)", plain):
        return True
    return False

settled = []
keep = []
for chunk in items:
    plain = re.sub(r"^([-*]|[0-9]+\.)\s*", "", chunk.strip())
    plain = re.sub(r"\*\*", "", plain)
    plain = re.sub(r"\s+", " ", plain).strip()
    if is_sentinel(plain):
        continue
    m = sug_re.search(chunk) or sug_re_any.search(chunk)
    if m:
        suggestion = re.sub(r"\s+", " ", m.group(1).strip())
        topic = sug_re_any.sub("", plain)
        topic = re.sub(r"\s+", " ", topic).strip(" ?.")
        if len(topic) > 120:
            topic = topic[:117] + "..."
        settled.append((topic, suggestion))
    else:
        keep.append(chunk.strip())

if keep:
    renum = []
    n = 1
    for k in keep:
        if re.match(r"^\d+\.\s", k):
            renum.append(re.sub(r"^\d+\.\s", f"{n}. ", k, count=1))
            n += 1
        else:
            renum.append(k)
    new_body = "\n".join(renum) + "\n"
else:
    new_body = "None — task is fully defined.\n"

new_tail = tail[:dev_body_rel] + new_body + after_body
text = text[:qh_start] + new_tail

if settled:
    notes_lines = []
    for topic, sug in settled:
        sug = sug.rstrip(" .")
        call = f"{topic}: {sug}" if topic else sug
        notes_lines.append(f"- Decided: {call}, because it was the suggested answer")
    block = "\n".join(notes_lines) + "\n"
    nm = re.search(r"(?m)^## Notes\s*$", text)
    if nm:
        # Insert block at end of ## Notes (before next ## heading)
        notes_start = nm.end()
        rest = text[notes_start:]
        nxt = re.search(r"(?m)^## ", rest)
        if nxt:
            insert_at = notes_start + nxt.start()
            text = text[:insert_at].rstrip() + "\n\n" + block + "\n" + text[insert_at:]
        else:
            text = text.rstrip() + "\n\n" + block + "\n"
    else:
        q_heads = list(re.finditer(r"(?m)^## Questions\s*$", text))
        at = q_heads[-1].start() if q_heads else len(text)
        text = text[:at] + "## Notes\n\n" + block + "\n" + text[at:]

open(path, "w", encoding="utf-8").write(text)
print(f"settled={len(settled)} remaining={len(keep)}")
PY
}

# sprintbias_hold_open_questions FILE
# Invariant enforcer: first takes each (Suggestion: …) as its answer; the
# questions with none left are a decision only the person can make, filed as
# one **Owner**: human decision task the task Depends on
# (sprintbias_hold_on_decision). The task keeps its folder and its READY or
# COMPLETE stamp; `work` skips it until the person answers. Loud report on
# stderr. Exit 0 if held, 1 if not applicable (no open questions, every
# question settled by its suggestion, or no decision task could be filed).
sprintbias_hold_open_questions() {
    local file="$1" id qs did
    [ -f "$file" ] || return 1
    sprintbias_has_open_questions "$file" || return 1
    # Speed first: a question with a (Suggestion: …) is answered by it.
    sprintbias_accept_suggestions "$file" >/dev/null 2>&1 || true
    id="$(task_id "$file")"
    if ! sprintbias_has_open_questions "$file"; then
        printf '▸ %s: took the suggested answer to each open question (## Notes)\n' "$id" >&2
        return 1
    fi
    qs="$(sprintbias_open_questions "$file")"
    did="$(sprintbias_hold_on_decision "$file" "$(printf '%s\n' "$qs" | paste -sd';' - | sed 's/;/; /g')")" || return 1
    printf '⊘ %s: held on #%s, a decision only you can make:\n' "$id" "$did" >&2
    printf '%s\n' "$qs" | sed 's/^/    • /' >&2
    printf '  Answer it in docs/tasks/backlog/, then: ./sprint.sh ship --accept %s\n' "$did" >&2
    return 0
}

# sprintbias_sweep_ready_open_questions [NEXT_DIR]
# Scan NEXT_DIR for tasks that still have open questions; hold each on the
# person's decision. Prints a banner when any is held. Exit 0. Sets
# SPRINTBIAS_SWEEP_HELD to the count.
sprintbias_sweep_ready_open_questions() {
    local next_dir="${1:-docs/tasks/next}"
    local f n=0
    SPRINTBIAS_SWEEP_HELD=0
    [ -d "$next_dir" ] || return 0
    for f in "$next_dir"/*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" || continue
        sprintbias_is_person_task "$f" && continue
        if sprintbias_has_open_questions "$f" && sprintbias_hold_open_questions "$f"; then
            n=$((n + 1))
        # A worker's decision Outcome returned here by hand (emit mode), with
        # no decision task filed yet: file it now.
        elif case "$(sprintbias_outcome_result "$f")" in decision|blocked) true ;; *) false ;; esac \
             && [ -z "$(sprintbias_decision_holds "$f")" ] \
             && sprintbias_hold_on_decision "$f" "$(sprintbias_outcome_field "$f" Reason)" >/dev/null; then
            n=$((n + 1))
        fi
    done
    SPRINTBIAS_SWEEP_HELD=$n
    if [ "$n" -gt 0 ]; then
        printf '\n▸ %s next/ task(s) held on a decision only you can make; work runs the rest.\n\n' "$n" >&2
    fi
    return 0
}

# sprintbias_human_close FILE -> the command that closes an **Owner**: human
# task: ship plan:N for a plan's human test, ship --accept <id> otherwise
# (a deferred human test too: it closes on its own).
sprintbias_human_close() {
    local id plan
    id=$(basename "$1" | grep -oE '^[0-9]+' || true)
    if sprintbias_is_plan_human_test "$1" && ! sprintbias_is_deferred_human_test "$1"; then
        plan=$(sprintbias_meta_value "$1" "Plan" | tr -dc '0-9')
        printf './sprint.sh ship plan:%s' "${plan:-N}"
    else
        printf './sprint.sh ship --accept %s' "$id"
    fi
}

# One-line parallel dispatch instruction for gate-lib and similar fan-outs.
# $1 = role for the Grok subagent_type; default gate — its only current caller.
sprintbias_subagent_parallel_dispatch() {
    local role="${1:-gate}"
    _sprintbias_tier; case "$_sb_tier" in
        grok-build)
            printf 'Dispatch ONE subagent per task file below, ALL IN PARALLEL (issue every spawn_subagent call in a single message; subagent_type: %s).' "$(sprintbias_subagent_type_for "$role")"
            ;;
        *)
            printf 'Dispatch ONE subagent per task file below, ALL IN PARALLEL (issue every Task tool call in a single message).'
            ;;
    esac
}
