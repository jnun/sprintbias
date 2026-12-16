# shellcheck shell=bash
# work-emit.sh — work's emit mode: hand the queue to the surrounding agent.
#
# Sourced by work.sh (not a command: no registry row, no help page) once the
# queue is built, gated and ranked; it reads work.sh's settings (TASK_FILES,
# COUNT, _TASK_RULES, _CHECKS_LIST, RUN_BREAK,
# PARALLEL, MAX_JOBS). On orchestration-capable tiers
# (claude-code Task tool; grok-build spawn_subagent) it emits one prompt that
# hands each task to a FRESH subagent, so contexts never mix; other tiers get
# the same steps worked one at a time. Same routing rules either way.

# Emit orchestrator goal (fan-out + sequential).
_WORKER_GOAL="Land each task ## Completed → review/. Workers decide, record and finish
(the finishing rule each worker carries); a decision only the person can make returns to next/."

_orient="$(sprintbias_orient session)"
_parallel="$(sprintbias_parallel_rule)"
_proof="$(sprintbias_proof_rule)"
# Fast mode rides with the proof rule so every worker prompt carries it, in the
# worker wording: a spawned worker builds a missing piece itself.
_fast="$(sprintbias_fast_rules worker)"
[ -n "$_fast" ] && _proof="${_proof}

${_fast}"

# A plan's test task builds nothing: it goes back to the harness as one shell
# command (exec's path, no AI session, no breaker), run after the worker tasks.
# _SPRINTBIAS_PLAN_TESTS=1 runs that task alone and ends after its fix pass
# files fixes, so the agent's next emit run builds them with fresh subagents.
_task_list="" _tt_cmds="" _workers=0
for ((i=0; i<COUNT; i++)); do
  _tf="${TASK_FILES[$i]}"
  _tn="${_tf##*/}"
  if sprintbias_is_plan_test_task "$_tf"; then
    _tp="$(_test_task_plan "$_tf")"
    _tt_cmds="${_tt_cmds}
     SPRINTBIAS_MODE=exec _SPRINTBIAS_PLAN_TESTS=1 ./sprint.sh work $(task_id "$_tn")
       the test task of plan ${_tp} · when it files fix tasks, next: ./sprint.sh work plan ${_tp}"
    continue
  fi
  _workers=$((_workers + 1))
  case "$_tf" in
    "$WORKING_DIR"/*)
      _task_list="${_task_list}
- $_tf  (already in doing/ — RESUME unfinished work as it stands, past the gate)"
      ;;
    *)
      _task_list="${_task_list}
- $_tf"
      ;;
  esac
done
unset _tf _tn _tp
_tt_how="the harness runs it, with no subagent and no breaker. From the project root, run:$_tt_cmds
   It runs each member's Tests, then the full suite, with no AI session, and
   lands the test task in review/ when they pass. A member still short of
   review/ holds it, and its wait line names that member. When it files fix
   tasks, run the ./sprint.sh work plan command after it: that run lists the
   fixes, then the test task last."

_jobs_hint="in parallel, a few at a time"

# Checks: the policy docs' Check: lines, run on the finished change before
# it moves to review/. Only when there are checks.
_check_step=""
if [ -n "$_CHECKS_LIST" ]; then
  _check_step="
   Checks (before the breaker and before the task moves to review/): from the
   project root run each command below. When one fails, fix the code (the
   Check: line stays as written) and run them again, up to two repair rounds. Still
   failing: unless an open task is titled \"Fix check: <rule>\", run
   ./sprint.sh newtask \"Fix check: <rule>\", then write
   **Checks:** failing — #<that task's id> under the task's ## Completed.
$(printf '%s\n' "$_CHECKS_LIST" | awk -F'\t' '{ printf "     - %s (%s): `%s`\n", ($2 == "" ? "(no rule)" : $2), $1, $3 }')"
fi
[ "$PARALLEL" -eq 1 ] && _jobs_hint="in parallel, up to $MAX_JOBS at a time"

# Breaker: a fresh context tries to break the change before it lands.
_break_step=""
_break_who="the task has '## Completed'"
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

_dep_order_note="
Dependency order: only start a task when every '**Depends on**' id is in
done/, or in review/ with a '**Proof**:' line under ## Completed (or absent
from disk). A review/ task without proof is in review, unproven and holds its
dependents. Among runnable tasks, take the first in the list below: it is in
launch order (most tasks waiting on it in this run, then most **Touching:**
files, then lowest ID).
If a listed path is already under doing/, it is a RESUME — work it in place
(it stays in doing/). Prerequisites still in backlog/ stay
in backlog/; leave their dependents in next/ and tell the user to run
./sprint.sh chat <id>."

# The closing report: the same shape work prints in exec mode
# (_report_human_review, _report_failures), so a person reads one recap
# whichever mode ran.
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
       → ./sprint.sh ship --reject <id> \"what is wrong\"
    3. Happy with it? Sign it off (the breaker checks it first):
       → ./sprint.sh ship --accept <id>
  (for each '- Decided:' line saying out of scope with no #<id>, add after step 1:
         Unfiled gap: <the gap> → ./sprint.sh newtask \"<the gap>\"
   and when the task has no **Proof** line, add after step 1:
    2. Its tests have not passed yet — read ## Test log in docs/tasks/review/<name>
       → ./sprint.sh work <id>   # try again once you know why
   drop step 1 and renumber when there are no calls. When the
   task's Tests field names suite scripts, step 3 reads instead:)
    3. Happy with it? Sign it off (the breaker checks it, then its tests):
       → ./sprint.sh ship <id>

For each task still open (returned to next/ on a decision, or stopped short in doing/),
and each new problem a worker filed to backlog/:
▸ Needs your attention (<N> did not complete this run):
    <name>  [failed|incomplete|decision]
      Why:   <the one-line Reason from that task's ## Outcome stamp>
      Where: <docs/tasks/next/<name> on a decision, or docs/tasks/doing/<name> when it stopped short>
      → ./sprint.sh work <id>   # resume it (doing/)
      → ./sprint.sh work        # on a decision: files it as your decision task; answer it, then ship --accept <its id>
    New problems filed to backlog/ this run:
      #<id> <title>

When any task recorded '### Doc follow-ups', end with:
▸ Doc follow-ups recorded (<N>) — filed into one backlog task per document
  on the next ./sprint.sh work or ship.

Use each task's numeric id for <id>."

# One prompt for both tiers: an orchestrator hands each task to a fresh
# subagent; without a subagent tool the agent works them one at a time.
if sprintbias_orchestration_capable; then
  _how="Execute each task in its own fresh subagent so each task has its own
context. Dispatch them $_jobs_hint. You are the orchestrator — the subagents
do the work, you move the files."
  _do="2. Launch $(sprintbias_subagent_own_fresh work) whose entire instruction is:
     \"Execute ONE task. Read the task file at docs/tasks/doing/<name> and do the work.
$(sprintbias_subagent_no_nest)
$_TASK_RULES

$_parallel

$_proof\"$_check_step$_break_step
3. When the subagent returns, read the task (docs/tasks/doing/<name>, or
   docs/tasks/review/<name> when the worker moved it) and route it:
   a. contains a '## Completed' section"
else
  _how="Work the tasks ONE AT A TIME, in dependency order (then the listed launch order). With no
subagent tool here, you are the worker, not an orchestrator — after
finishing each task, reset your focus and start the next one from a clean slate."
  _do="2. Read docs/tasks/doing/<name> and do the work:
$_TASK_RULES

$_parallel

$_proof$_check_step$_break_step
3. Route it:
   a. you wrote a '## Completed' section"
fi
_tt_step=""
[ -z "$_tt_cmds" ] || _tt_step="

Last, once every task above is routed — the plan's test task: $_tt_how"
if [ "$_workers" -eq 0 ]; then
  echo ""
  echo "▸ The plan's test task: $_tt_how"
else
sprintbias_run -p "You are running the SprintBias task queue: $_workers task(s) to execute.
${_orient}

$_how

Always move with: git mv SRC DEST || mv SRC DEST (git mv first; plain mv finishes when untracked).
$_dep_order_note
$_WORKER_GOAL

For EACH task file listed below (honor dependency order):
1. If it is not already in doing/: move it — git mv <path> docs/tasks/doing/ || mv <path> docs/tasks/doing/
   If it is already in doing/, skip the move (resume in place).
$_do → first DELETE any stale '## Outcome'
      block left by a prior failed attempt (a completed task must not carry a
      contradictory failure stamp into review/), then, unless it is already
      there, git mv it to docs/tasks/review/ || mv it to docs/tasks/review/
      Then tell the user: Requires human review; close it with ./sprint.sh ship <id> (or ./sprint.sh ship --accept <id> when its **Tests** line is none).
   b. the worker wrote ## Outcome with **Result**: decision (a call only the
      person can make) → keep that Outcome and git mv it to docs/tasks/next/ ||
      mv it to docs/tasks/next/; the next ./sprint.sh work files the question
      as the person's decision task and holds the task on it
   c. otherwise (it stopped short) → leave it in docs/tasks/doing/, where the
      next ./sprint.sh work resumes it, ending with a durable ## Outcome stamp
      so every dependent's hold line can name the reason:
        ## Outcome
        **Result**: incomplete
        **Reason**: <one line — why it stopped short>
        **At**: <today, YYYY-MM-DD>

Tasks (in order):$_task_list$_tt_step

$_EMIT_REPORT"
fi
