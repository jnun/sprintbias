# shellcheck shell=bash
# docs/sprintbias/scripts/gate.sh — the shared workability gate.
#
# Sourced (not executed) helper — no shebang or `set`; the caller provides those,
# and must have sourced lib.sh first. This is NOT a CLI command: there is no
# registry row, no dispatch arm, no help page. It is a library of gate functions.
#
# The gate runs the READY/BLOCKED/COMPLETE workability review on task files. For each
# file it runs the invariant review contract, writes the ## Questions section +
# stamp, applies the dependency-vs-definition rules, and routes the file by
# verdict (BLOCKED → blocked/, COMPLETE → review/, READY stays where it is — or moves
# to a caller-supplied READY_DIR, e.g. `plan start` promoting a vetted backlog
# member into next/). The reviewer decides each open call (the finishing rule,
# sprintbias_assume_rule) and records it in ## Notes; the shell takes any
# (Suggestion: …) left on the list and stamps BLOCKED only for a question with
# none. COMPLETE means work is already in the codebase — not the
# docs/tasks/done/ lifecycle folder.
#
# Every surface that may send a task into next/ (the sprint) shares this one
# implementation so verdicts never drift: `gate` (next/ CLI), `plan start`,
# `chat` folder promote, `chat` close-the-loop from blocked/, and `polish`
# REOPEN. The only supported promote is sprintbias_promote_to_sprint (or the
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
#   SPRINTBIAS_GATE_VERDICT  READY | PERSON | BLOCKED | COMPLETE | EMIT | NOSTAMP | FAILED
#     PERSON  — READY with **Owner**: human (work only the person can do), seen
#               by a promote into next/: kept out of the sprint, in backlog/
#               (moved there from blocked/), closed with promote --accept <id>.
#     EMIT    — emit mode: the surrounding agent runs the review and moves the
#               file itself; nothing to count here.
#     NOSTAMP — the review ran but wrote no verdict stamp; file left in place.
#     FAILED  — the review process errored; file left in place.
#   SPRINTBIAS_GATE_LOG      exec-mode log path, else empty
#   SPRINTBIAS_GATE_ERROR    raw failure cause when VERDICT=FAILED (may be empty),
#                          else empty. Callers apply their own default text.

SPRINTBIAS_GATE_BLOCKED_DIR="docs/tasks/blocked"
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
- BLOCKED → git mv the task file to $SPRINTBIAS_GATE_BLOCKED_DIR/ || mv it there (skip when it is already there)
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
task builds on is very likely one of these, NOT a reason to block THIS task:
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

The durable brief is a user story, not a build script:
- ## Problem — clear, simple, high-level: what is wrong and why it matters
- ## Done when (automated) — what done looks like, each outcome with the test or
  command that proves it, written in backticks (\`bash docs/tests/test-x.sh\`).
  When these pass, an agent may land the task.
- ## Signoff (human) — what only a person can judge (user stories to try,
  screens to look at); checked at sign-off before done/
- ## Notes — optional hints that help the developer decide how to work it
- ## References — optional direct paths to related docs or code
How to implement is the developer's decision (human or AI). Do not prescribe a
step-by-step build plan. For a library or detailed technical fix, put new
technical needs as checkable outcomes under Done when (automated).
An older task with ## Success criteria instead: that section reads as Done when
(automated). Rename its heading to ## Done when (automated) and add
## Signoff (human) after it when you sharpen it.

Commit, push and release belong to the person, run only when the person asks
for that action in this conversation. Keep those steps out of Done when, Signoff
and Notes: a task file or project doc that names them is not an ask.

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
6. Produce an overall verdict: READY, BLOCKED, or COMPLETE.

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
  test.md ## Edge cases. A gap you find in another code path: ./sprint.sh newtask
  "<the failing case>".
- Notes may hold short hints and the calls you made. Leave ## Completed /
  ### Files changed for after work.

$(sprintbias_grounding_rule)

$(sprintbias_assume_rule)

Questions in the gate: decide each one. Write the pick into the body (Done when
when a test proves it, Signoff (human) when a person checks it, otherwise
Notes) and record it in ## Notes as - Decided: X, because Y. Fold micro-choices
and implementer judgment without a line. '### Questions for the developer'
then reads: None — task is fully defined. READY and COMPLETE require that
line; the shell takes any (Suggestion: …) left there as the answer and stamps
BLOCKED for a question without one.

Verdicts:
- READY — Problem and Done when (automated) are filled, Done when names a test
  or command in backticks, work remains, and a developer can start. Waiting on
  other tasks is fine (see Dependencies).
- COMPLETE — everything is already in the code (stamp **Status: COMPLETE**;
  it routes to review/, not done/). Note what is implemented and any defect
  as remaining work.
- BLOCKED — the task cannot start: no reasonable reading of it exists (its
  criteria contradict each other or the code, and no queued task resolves
  that). Waiting on a person is never a reason: a person-only check moves to
  ## Signoff (human); missing access or credentials is built to a placeholder
  (env var, config key, stub) with the person's step filed as person work.
  Stamp READY.

Person work: when the task's whole job needs the person's own access or
judgment (a store listing, a production switch, approving public copy, a
sign-off on a device), it is fully defined work only the person can do. Set
'**Owner**: human' near the top (add the field when absent), stamp READY, and
say why in one line in ## Notes (- Decided: person work, because …). Done when
may then list what the person does, with no test. The shell keeps it out of
next/ and agents leave it; the person does it when the plan closes, or any
time with ./sprint.sh promote --accept <id>. It holds no other task: a
dependent builds on the assumption it happens. Add '**Safety hold**: <why>'
only when building a dependent first risks security or safety (live secrets,
production data, real money, real users, an irreversible step); then its
dependents wait for it.

Dependencies (sequencing, never BLOCKED): when this task builds on work another
task in next/ or backlog/ will produce — even a rough one — record those ids
in a bold '**Depends on**:' field near the top (e.g. '**Depends on**: 900-920,
922'), adding or completing it, and keep the verdict. The runner holds the task
until each prerequisite lands (review/ with a proof line) or reaches done/.

Then add a ## Questions section at the end of the task file (before any HTML
comments), replacing one left by a previous review:

## Questions

**Status: READY**

(or **Status: BLOCKED** / **Status: COMPLETE** — that bold stamp on its own
line directly under ## Questions, nothing else on the line. Never DONE.)

### Already complete
Code findings: what is already implemented and verified (paths/lines when
useful) and any quality concern. Nothing yet: "None — no matching
implementation found." and brief bullets of what you checked.

### Remaining work
Short concrete outcomes still left against Done when (automated), for the
implementer who runs work.

### Questions for the developer
None — task is fully defined.

For BLOCKED, also add a '## BLOCKED' section directly above ## Questions: one
plain paragraph naming what is missing (the reading, or the access) and what
would let the work start, ending with: Run ./sprint.sh chat <task-number>.
Otherwise delete any ## BLOCKED section left from a previous review.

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
its file name and final verdict (READY / BLOCKED / COMPLETE). Count the rows —
if fewer than $count, launch another wave for the missing files and finish them."
}

# If the review stamped BLOCKED but didn't write a ## BLOCKED section, synthesize
# one from the open questions so the file stands alone. The reason must live IN
# the file — screen output is evanescent and other agents can only work what is
# written down. $1 is the (already-moved) blocked task file.
_sprintbias_gate_ensure_blocked_section() {
  local file="$1" name
  name="$(basename "$file")"
  grep -q '^## BLOCKED' "$file" && return 0
  # Extract the questions BEFORE opening the append redirection — reading the
  # file while appending to it would copy the half-written section back into
  # itself.
  local _qs
  _qs=$(awk '/^## Questions[[:space:]]*$/{s=""; f=1} f{s=s $0 "\n"} END{printf "%s", s}' "$file" \
          | sed -n '/^### Questions for the developer/,$p' | sed '1d')
  {
    echo ""
    echo "## BLOCKED"
    echo ""
    echo "Cannot start yet (gate review $(date +%Y-%m-%d)): a question below has no"
    echo "reasonable answer. Write the answer into the body and delete the question:"
    echo "./sprint.sh chat ${name%%-*} — then run it: ./sprint.sh work ${name%%-*}"
    echo "$_qs"
  } >> "$file" \
    || echo "  ⚠ Could not write ## BLOCKED section to $file"
}

# Write the ## BLOCKED reason for a READY stamp the shell refused because the
# task's Done when (automated) names no test or command. $1 is the task file
# (still in place; the BLOCKED route moves it next).
_sprintbias_gate_untestable_section() {
  local file="$1" name
  name="$(basename "$file")"
  grep -q '^## BLOCKED' "$file" && return 0
  {
    echo ""
    echo "## BLOCKED"
    echo ""
    echo "Done when (automated) names no test or command (gate review $(date +%Y-%m-%d))."
    echo "Name the test or command that proves each outcome, in backticks: the suite"
    echo "script that covers the change, or the new test the work adds. Then re-enter"
    echo "via the gate: ./sprint.sh chat ${name%%-*} — then run it: ./sprint.sh work ${name%%-*}"
  } >> "$file" \
    || echo "  ⚠ Could not write ## BLOCKED section to $file"
}

# sprintbias_gate_review FILE
# Run the gate on ONE task file in the current AI mode, apply its verdict, and
# report the outcome via the SPRINTBIAS_GATE_* output variables (see header).
# In exec mode the file is moved here (BLOCKED → blocked/, COMPLETE → review/); in
# emit mode the surrounding agent performs the move per the folded-in instruction.
# shellcheck disable=SC2034  # SPRINTBIAS_GATE_VERDICT/LOG/ERROR are outputs read by callers
sprintbias_gate_review() {
  local task_file="$1" task_name
  task_name="$(basename "$task_file")"
  SPRINTBIAS_GATE_LOG=""
  SPRINTBIAS_GATE_ERROR=""
  SPRINTBIAS_GATE_CONFLICTS=""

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

  if sprintbias_run -p "$prompt" \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "$SPRINTBIAS_GATE_TOOLS" \
    --permissions "$SPRINTBIAS_GATE_PERMISSIONS" \
    --max-turns "$SPRINTBIAS_GATE_MAX_TURNS" \
    --output-format json > "$log_file"; then

    # Route by the review's verdict stamp (anchored — body text that merely
    # mentions the verdict vocabulary cannot mis-route, see lib.sh).
    # An open question with a (Suggestion: …) is taken as answered below; one
    # with no suggestion leaves the task unable to start, so it stays BLOCKED.
    _verdict="$(sprintbias_review_verdict "$task_file")"
    # A READY or COMPLETE task needs a full ## Grounding: one resume asks for
    # only the missing lines; a gap left after it warns, and the verdict stands.
    # It runs before the invariants below, so they judge the file as the resume
    # left it, and the review's stamp is written back as the one stamp.
    if [ "$_verdict" = "READY" ] || [ "$_verdict" = "COMPLETE" ]; then
      _gap="$(sprintbias_grounding_missing "$task_file")"
      if [ -n "$_gap" ]; then
        sprintbias_run -p "The gate review left ## Grounding incomplete in $task_file; missing: $_gap.
Read the task file and the sources it touches, then add those lines.
$(sprintbias_policy build)

$(sprintbias_grounding_rule)

Edit only the ## Grounding section; leave every other section as it is.
You may only use Edit/Write on the task file at $task_file." \
          ${_model_args[@]+"${_model_args[@]}"} \
          --tools "$SPRINTBIAS_GATE_TOOLS" \
          --permissions "$SPRINTBIAS_GATE_PERMISSIONS" \
          --max-turns "$SPRINTBIAS_GATE_MAX_TURNS" \
          --output-format json >> "$log_file" 2>&1 || true
        sprintbias_set_review_status "$task_file" "$_verdict" || true
        _gap="$(sprintbias_grounding_missing "$task_file")"
        [ -n "$_gap" ] && echo "  ⚠ $task_name: ## Grounding still lacks $_gap after one resume; verdict stands" >&2
      fi
      unset _gap
    fi
    # Invariant: a question with no suggestion means BLOCKED — rewrite the
    # stamp (not only the route) so next/ never keeps a READY file work refuses.
    # Speed first: take every (Suggestion: …) as the answer before judging.
    if sprintbias_has_open_questions "$task_file"; then
      sprintbias_accept_suggestions "$task_file" >/dev/null 2>&1 || true
    fi
    if { [ "$_verdict" = "READY" ] || [ "$_verdict" = "COMPLETE" ]; } \
         && sprintbias_has_open_questions "$task_file"; then
      _verdict="BLOCKED"
      sprintbias_set_review_status "$task_file" "BLOCKED" || true
      echo "  ⚠ A question has no suggested answer — overriding stamp to BLOCKED" >&2
    fi
    # Invariant: READY needs a testable Done when (automated) — a test or
    # command in backticks — so the worker can prove the task done.
    # Person work needs no test: the person closes it with promote --accept.
    if [ "$_verdict" = "READY" ] && ! sprintbias_is_person_task "$task_file" \
         && ! sprintbias_done_when_testable "$task_file"; then
      _verdict="BLOCKED"
      sprintbias_set_review_status "$task_file" "BLOCKED" || true
      _sprintbias_gate_untestable_section "$task_file"
      echo "  ⚠ Done when (automated) names no test or command — overriding stamp to BLOCKED (cannot stay READY)" >&2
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
      BLOCKED)
        # A member re-gated from blocked/ (plan start) is already in place.
        [ "$task_file" -ef "$SPRINTBIAS_GATE_BLOCKED_DIR/$task_name" ] 2>/dev/null \
          || move_file "$task_file" "$SPRINTBIAS_GATE_BLOCKED_DIR/$task_name"
        _sprintbias_gate_ensure_blocked_section "$SPRINTBIAS_GATE_BLOCKED_DIR/$task_name"
        SPRINTBIAS_GATE_VERDICT="BLOCKED"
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
        # place (blocked/ → backlog/, since it is fully defined) as PERSON.
        if [ -n "${SPRINTBIAS_GATE_READY_DIR:-}" ] && sprintbias_is_person_task "$task_file"; then
          [ "$task_file" -ef "$SPRINTBIAS_GATE_BLOCKED_DIR/$task_name" ] 2>/dev/null \
            && mkdir -p docs/tasks/backlog \
            && move_file "$task_file" "docs/tasks/backlog/$task_name"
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
#   READY    → next/   (stamped workable)
#   BLOCKED  → blocked/ (reason written into the file)
#   COMPLETE → review/ (work already in the codebase)
# Never raw-mv into next/. KIND is the log-file kind (default: promote).
# Sets SPRINTBIAS_GATE_* like sprintbias_gate_review. Returns 0 after a completed
# review attempt; non-zero only when the file is missing.
sprintbias_promote_to_sprint() {
  local task_file="${1:?sprintbias_promote_to_sprint: file required}"
  local kind="${2:-promote}"
  if [ ! -f "$task_file" ]; then
    SPRINTBIAS_GATE_VERDICT="FAILED"
    SPRINTBIAS_GATE_ERROR="file not found: $task_file"
    SPRINTBIAS_GATE_LOG=""
    return 1
  fi
  mkdir -p docs/tasks/next "$SPRINTBIAS_GATE_BLOCKED_DIR" "$SPRINTBIAS_GATE_REVIEW_DIR"
  # Always re-init so READY_DIR is next/ even if a prior stay-in-place gate init
  # ran in this process.
  sprintbias_gate_init "$kind" "docs/tasks/next" "docs/tasks/next"
  sprintbias_gate_review "$task_file"
}

# Human one-liner for a promote/gate verdict (stdout). Safe when VERDICT unset.
sprintbias_promote_summary() {
  local name="${1:-task}"
  case "${SPRINTBIAS_GATE_VERDICT:-}" in
    READY)    echo "✓ READY → next/: $name" ;;
    PERSON)   echo "⊘ yours (**Owner**: human) — kept out of next/, only you can do it: $name → done it? ./sprint.sh promote --accept ${name%%-*}" ;;
    BLOCKED)  echo "⊘ BLOCKED → blocked/: $name → ./sprint.sh chat ${name%%-*}" ;;
    COMPLETE) echo "✓ COMPLETE → review/: $name" ;;
    EMIT)     echo "▸ Gate review emitted for $name — run the prompt above (READY → next/)." ;;
    NOSTAMP)  echo "✗ gate NOSTAMP: $name — left in place (no verdict written) → retry: ./sprint.sh work ${name%%-*}" ;;
    FAILED)
      echo "✗ gate FAILED: $name — left in place → retry: ./sprint.sh work ${name%%-*}"
      [ -n "${SPRINTBIAS_GATE_ERROR:-}" ] && echo "  ${SPRINTBIAS_GATE_ERROR}"
      [ -n "${SPRINTBIAS_GATE_LOG:-}" ] && echo "  log: $SPRINTBIAS_GATE_LOG"
      ;;
    *)        echo "? gate ${SPRINTBIAS_GATE_VERDICT:-unknown}: $name" ;;
  esac
}

# sprintbias_fast_parallel [STEADY] — settle the caller's PARALLEL / MAX_JOBS
# for work and polish. STEADY=1 (a --steady flag) runs sequentially; with no
# parallel flag and fast on, run in parallel at 4 jobs; otherwise the flags
# stand (--jobs N keeps its count).
sprintbias_fast_parallel() {
    if [ "${1:-0}" -eq 1 ]; then
        PARALLEL=0
    elif [ "${PARALLEL:-0}" -eq 0 ] && sprintbias_fast_on; then
        PARALLEL=1; MAX_JOBS=4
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

A conflict that changes scope is decided like any call. A decision that goes against a policy rule is rewritten in place as
- Consequence: <what changes for people>, was <what it replaces, or none>, because <why; it departs from "<the rule>" in `<its doc>`>
EOF
}

# sprintbias_grounding_missing FILE — the ## Grounding lines FILE lacks, on
# one line, comma-separated (**Sources:**, **Standards:**, **Terms:**,
# **Conflicts:**), or "## Grounding" when the section is missing. Nothing when
# all four are there. Reads CRLF files; a line under another ## heading does
# not count, nor does a fenced example. The gate resumes once on a gap, then warns.
sprintbias_grounding_missing() {
    [ -f "$1" ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        { sub(/\r$/, "") }
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## / { in_g = ($0 ~ /^## Grounding[[:space:]]*$/); if (in_g) seen = 1; next }
        in_g && match($0, /^\*\*(Sources|Standards|Terms|Conflicts):\*\*/) { have[substr($0, 3, RLENGTH - 5)] = 1 }
        END {
            if (!seen) { print "## Grounding"; exit }
            n = split("Sources Standards Terms Conflicts", k, " "); out = ""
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

# sprintbias_demote_open_questions FILE [BLOCKED_DIR]
# Invariant enforcer: first takes each (Suggestion: …) as its answer; a
# question with none left keeps READY/COMPLETE out of next/. Rewrites stamp to BLOCKED, ensures a ## BLOCKED section, moves the
# file into BLOCKED_DIR (default docs/tasks/blocked). Loud report on stderr.
# Exit 0 if demoted, 1 if not applicable (no open Qs, every Q settled by its
# suggestion, or already blocked path without READY/COMPLETE stamp needing fix).
sprintbias_demote_open_questions() {
    local file="$1"
    local blocked_dir="${2:-docs/tasks/blocked}"
    local name id qs verdict dest
    [ -f "$file" ] || return 1
    sprintbias_has_open_questions "$file" || return 1
    # Speed first: a question with a (Suggestion: …) is answered by it.
    sprintbias_accept_suggestions "$file" >/dev/null 2>&1 || true
    if ! sprintbias_has_open_questions "$file"; then
        printf '▸ %s: took the suggested answer to each open question (## Notes)\n' "$(basename "$file" | cut -d- -f1)" >&2
        return 1
    fi
    verdict="$(sprintbias_review_verdict "$file")"
    name="$(basename "$file")"
    id="${name%%-*}"
    qs="$(sprintbias_open_questions "$file")"

    # Always fix stamp when open questions remain under READY/COMPLETE, or when
    # the file still lives under next/ with open questions (integrity bug).
    case "$verdict" in
        READY|COMPLETE|"")
            sprintbias_set_review_status "$file" "BLOCKED" || true
            ;;
    esac

    mkdir -p "$blocked_dir"
    dest="$blocked_dir/$name"
    # If already in blocked/, still rewrite stamp + ensure section; no move.
    if [ ! "$file" -ef "$dest" ] 2>/dev/null; then
        case "$file" in
            */next/*|*/doing/*)
                move_file "$file" "$dest"
                file="$dest"
                ;;
        esac
    fi

    # Ensure ## BLOCKED section (reuse gate helper if loaded; else local).
    if declare -F _sprintbias_gate_ensure_blocked_section >/dev/null 2>&1; then
        _sprintbias_gate_ensure_blocked_section "$file"
    elif ! grep -q '^## BLOCKED' "$file" 2>/dev/null; then
        {
            echo ""
            echo "## BLOCKED"
            echo ""
            echo "A question below has no reasonable answer yet, so the task cannot start."
            echo "Give it one (write the answer into the body and delete the question):"
            echo "./sprint.sh chat $id — then run it: ./sprint.sh work $id"
            echo ""
            echo "$qs" | sed 's/^/- /'
        } >> "$file"
    fi

    printf '⊘ %s: READY/COMPLETE + open questions — demoted to blocked/\n' "$id" >&2
    printf '  Open questions still pending:\n' >&2
    printf '%s\n' "$qs" | sed 's/^/    • /' >&2
    printf '  File: %s\n' "$file" >&2
    printf '  Answer it:  ./sprint.sh chat %s   # turn the answer into body instruction\n' "$id" >&2
    printf '  Then run:   ./sprint.sh work %s   # gates it back into next/ and works it\n' "$id" >&2
    return 0
}

# sprintbias_sweep_ready_open_questions [NEXT_DIR] [BLOCKED_DIR]
# Scan next/ for READY/COMPLETE (or any) tasks that still have open questions;
# demote each. Prints a banner when any move. Exit 0. Sets
# SPRINTBIAS_SWEEP_DEMOTED to the count.
sprintbias_sweep_ready_open_questions() {
    local next_dir="${1:-docs/tasks/next}"
    local blocked_dir="${2:-docs/tasks/blocked}"
    local f n=0
    SPRINTBIAS_SWEEP_DEMOTED=0
    [ -d "$next_dir" ] || return 0
    for f in "$next_dir"/*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" || continue
        if sprintbias_has_open_questions "$f"; then
            if sprintbias_demote_open_questions "$f" "$blocked_dir"; then
                n=$((n + 1))
            fi
        fi
    done
    SPRINTBIAS_SWEEP_DEMOTED=$n
    if [ "$n" -gt 0 ]; then
        printf '\n▸ Integrity sweep: demoted %s next/ task(s) with open questions → blocked/\n' "$n" >&2
        printf '  A READY stamp with open questions is invalid — work will not run them.\n' >&2
        printf '  Answer each listed task:  ./sprint.sh chat <id>, then ./sprint.sh work <id>\n\n' >&2
    fi
    return 0
}

# sprintbias_human_close FILE -> the command that closes an **Owner**: human
# task: promote plan:N for a plan's human test, promote --accept <id> otherwise
# (a deferred human test too: it closes on its own).
sprintbias_human_close() {
    local id plan
    id=$(basename "$1" | grep -oE '^[0-9]+' || true)
    if sprintbias_is_plan_human_test "$1" && ! sprintbias_is_deferred_human_test "$1"; then
        plan=$(sprintbias_meta_value "$1" "Plan" | tr -dc '0-9')
        printf './sprint.sh promote plan:%s' "${plan:-N}"
    else
        printf './sprint.sh promote --accept %s' "$id"
    fi
}

# One-line parallel dispatch instruction for gate-lib and similar fan-outs.
# $1 = role for the Grok subagent_type; default gate — its only current caller.
sprintbias_subagent_parallel_dispatch() {
    local role="${1:-gate}"
    case "$(sprintbias_ai_tier)" in
        grok-build)
            printf 'Dispatch ONE subagent per task file below, ALL IN PARALLEL (issue every spawn_subagent call in a single message; subagent_type: %s).' "$(sprintbias_subagent_type_for "$role")"
            ;;
        *)
            printf 'Dispatch ONE subagent per task file below, ALL IN PARALLEL (issue every Task tool call in a single message).'
            ;;
    esac
}
