#!/usr/bin/env bash
# chat.sh — Talk a task through, refining it one detail at a time. See: ./sprint.sh help chat

set -euo pipefail

# ── Per-run model override (--model <id>) ────────────────────────────
# Strip an optional `--model <id>` from anywhere in the args and export it as
# the resolver's per-run lever (SPRINTBIAS_MODEL_DEFAULT) so one `chat` invocation
# — including the folder/bugs/plan sweeps it exec's into — can pin a model
# without editing config. The remaining args keep their shape ($1 = task id /
# folder / plan / bugs) for the dispatch below. See ./sprint.sh model.
_args=()
_cli_model=""
while [ $# -gt 0 ]; do
  case "$1" in
    --model)
      [ $# -ge 2 ] && [ -n "$2" ] || { echo "✗ --model needs a model id" >&2; exit 1; }
      _cli_model="$2"
      export SPRINTBIAS_MODEL_DEFAULT="$2"; shift 2 ;;
    *) _args+=("$1"); shift ;;
  esac
done
set -- ${_args[@]+"${_args[@]}"}
unset _args

# ── Config ───────────────────────────────────────────────────────────
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# Prompt line naming a session's decision checklist. With open items left from an
# earlier session it says resume there first; otherwise it names the file to
# list into when two or more decisions come up.
sprintbias_checklist_line() {
    local f n
    f="$(sprintbias_discuss_file "$1")"
    n="$(sprintbias_discuss_open_count "$f")"
    if [ "$n" -gt 0 ]; then
        printf '\nDECISION CHECKLIST: %s holds %s unchecked item(s) from an earlier session. Say so in one line, then run the work loop from the first unchecked line before anything else.' "$f" "$n"
    else
        printf '\nDECISION CHECKLIST: %s — when you hold two or more decisions for the user, write them here as a checklist and run the work loop (Conversation Method → Many decisions).' "$f"
    fi
}

# ── Args ─────────────────────────────────────────────────────────────

TASK_ID="${1:-}"

# ── Several ids (`chat 11 12 13`) → talk each through in turn ────────
# An id-first list is ids only; each id runs in its own fresh chat.sh child (the
# chat-folder [d] pattern), so every conversation starts with a small context.
# Repeats run once, first-seen order. A single id falls through unchanged; a
# range (`chat 11-13`) gets the same ids-only usage line.
if [[ "$TASK_ID" =~ ^[0-9] ]] && { [ $# -gt 1 ] || ! [[ "$TASK_ID" =~ ^[0-9]+$ ]]; }; then
  _ids=()
  for _a in "$@"; do
    if ! [[ "$_a" =~ ^[0-9]+$ ]]; then
      echo "Usage: ./sprint.sh chat <id> [<id> …]   (ids only — '$_a' is not a task id)" >&2
      exit 1
    fi
    case " ${_ids[*]-} " in *" $_a "*) ;; *) _ids+=("$_a") ;; esac
  done
  if [ "${#_ids[@]}" -gt 1 ]; then
    _n="${#_ids[@]}"
    # Missing ids are checked at their turn: an earlier chat can split or retire one.
    if [ "$(sprintbias_ai_mode)" = "emit" ]; then
      _found=()
      for _id in "${_ids[@]}"; do
        if sprintbias_find_task "$_id" >/dev/null; then _found+=("$_id")
        else echo "✗ No task $_id in blocked/, backlog/, next/, or doing/ — skipped."; fi
      done
      [ "${#_found[@]}" -gt 0 ] || exit 1
      sprintbias_run_interactive -p "Define these tasks with the person, one at a time, in this order: ${_found[*]}.
For each id: run ./sprint.sh chat <id> and carry that conversation through to its end before you start the next — a fresh, small context per task is the point, so leave each one's detail behind once it is done. Between tasks, say in one line which task is next ([k/${#_found[@]}] <id>) and stop when the person says stop. At the end, give a one-line tally: the ids done and the ids left, the ids left as a copyable ./sprint.sh chat <id> … line."
      exit 0
    fi
    _done=(); _skipped=(); _failed=(); _left=("${_ids[@]}")
    # A failed chat is not done: it is named and offered again with the ids left.
    _tally() {
      local line="▸ Done: ${_done[*]:-none}" again=()
      [ "${#_skipped[@]}" -gt 0 ] && line="$line · Skipped: ${_skipped[*]}"
      [ "${#_failed[@]}" -gt 0 ] && line="$line · Failed: ${_failed[*]}"
      if [ "${#_left[@]}" -gt 0 ]; then line="$line · Left: ${_left[*]}"; else line="$line · Left: none"; fi
      again=(${_failed[@]+"${_failed[@]}"} ${_left[@]+"${_left[@]}"})
      [ "${#again[@]}" -gt 0 ] && line="$line → ./sprint.sh chat ${again[*]}${_cli_model:+ --model $_cli_model}"
      echo ""; echo "$line"
    }
    trap 'echo ""; _tally; exit 130' INT
    _prompting=0
    [ "$(sprintbias_ai_mode)" = "exec" ] && [ -t 0 ] && [ -t 1 ] && _prompting=1
    _k=0
    # Exit status, as for a single id: non-zero when a chat failed or no listed task was found.
    _end() { _tally; [ "${#_failed[@]}" -eq 0 ] && [ "${#_done[@]}" -gt 0 ] || exit 1; exit 0; }
    _k=0; _asked=0
    for _id in "${_ids[@]}"; do
      _k=$((_k + 1))
      if ! sprintbias_find_task "$_id" >/dev/null; then
        echo ""
        echo "✗ No task $_id in blocked/, backlog/, next/, or doing/ — skipped."
        _left=("${_left[@]:1}"); _skipped+=("$_id"); continue
      fi
      # Ask before every real task but the first one run; q, quit or Ctrl-D stops.
      if [ "$_asked" -eq 1 ] && [ "$_prompting" -eq 1 ]; then
        printf "\nNext: [%d/%d] %s — Enter to continue, q to stop: " "$_k" "$_n" "$_id"
        _ans=""; read -r _ans </dev/tty 2>/dev/null || _ans="q"
        case "$_ans" in [qQ]*|/[qQ]*) _end ;; esac
      fi
      _asked=1
      echo ""
      echo -e "${CYAN}[$_k/$_n] chat $_id${NC}"
      _rc=0
      if sprintbias_interactive_ok; then
        echo -e "${DIM}When finished, type /quit (or quit) to go on to the next task.${NC}"
        bash "${BASH_SOURCE[0]}" "$_id" <>"$(sprintbias_tty)" || _rc=$?
      else
        bash "${BASH_SOURCE[0]}" "$_id" || _rc=$?
      fi
      # The id leaves _left only once its chat ends, so Ctrl-C mid-chat offers it again.
      _left=("${_left[@]:1}")
      if [ "$_rc" -eq 0 ]; then _done+=("$_id"); else _failed+=("$_id"); fi
    done
    trap - INT
    _end
  fi
  set -- "${_ids[0]}"
fi

# `chat [target]` cases, decided by the argument's SHAPE:
#   (empty)                     → entry menu on a terminal, else the sprint walk
#   newtask [name]              → create a task, then chat it into shape
#   newplan [name]              → create a plan, then author it (chat-plan.sh)
#   numeric id                  → chat that one task through (the rest of this file)
#   stage name (blocked/next/backlog) → express one-at-a-time sweep of that folder
#   bugs                        → sweep the bug inbox
#   plan [id]                   → author a plan conversationally (chat-plan.sh)
#   sprint                      → the whole-sprint structural-health walk by name
#
# No task id → on a real terminal, open the entry menu (chat-menu.sh) so a human
# picks a front door; off a terminal (agent/CI) go straight to the sprint walk.
# chat-sprint.sh runs a deterministic structural-health preflight over next/ +
# blocked/, then walks the findings one at a time in this same one-detail voice.
if [ -z "$TASK_ID" ]; then
  # On a real terminal, open the entry menu (chat-menu.sh) so a human picks a
  # starting point among the conversational front doors. In emit mode or on a
  # pipe (agent-driven, CI) there is no one to answer a menu, so keep the old
  # behaviour and go straight to the whole-sprint structural-health walk.
  # `chat sprint` reaches that walk directly, menu or not.
  _dir="$(dirname "${BASH_SOURCE[0]}")"
  if [ "$(sprintbias_ai_mode)" = "exec" ] && [ -t 0 ] && [ -t 1 ]; then
    _TALK_MENU="$_dir/chat-menu.sh"
    # exec directly when the exec bit survived; fall back to `bash` on filesystems
    # that drop it (WSL/Docker/FAT32) — the same guard run_script uses.
    if [ -x "$_TALK_MENU" ]; then exec "$_TALK_MENU"; else exec bash "$_TALK_MENU"; fi
  fi
  _TALK_SPRINT="$_dir/chat-sprint.sh"
  if [ -x "$_TALK_SPRINT" ]; then exec "$_TALK_SPRINT"; else exec bash "$_TALK_SPRINT"; fi
fi

# A stage name → sweep that whole folder one task at a time (chat-folder.sh,
# which absorbed the retired `triage`). This is checked BEFORE the numeric-id
# path so a folder name never falls through to sprintbias_find_task.
case "$TASK_ID" in
  blocked|next|backlog)
    _TALK_FOLDER="$(dirname "${BASH_SOURCE[0]}")/chat-folder.sh"
    if [ -x "$_TALK_FOLDER" ]; then exec "$_TALK_FOLDER" "$TASK_ID"; else exec bash "$_TALK_FOLDER" "$TASK_ID"; fi
    ;;
  sprint)
    # `chat sprint` — the whole-sprint structural-health walk by name. Bare
    # `chat` reaches the same walk when there is no terminal for the menu.
    _TALK_SPRINT="$(dirname "${BASH_SOURCE[0]}")/chat-sprint.sh"
    if [ -x "$_TALK_SPRINT" ]; then exec "$_TALK_SPRINT"; else exec bash "$_TALK_SPRINT"; fi
    ;;
  newtask)
    # `chat newtask [name]` — create a task, then dive straight into defining it.
    # The create→chat handoff lives here so both this grammar word and the bare
    # `chat` menu's "New task" choice share one implementation. With no name on a
    # terminal, prompt for it; off a terminal (agent/CI) a name is required.
    _NEWNAME="${2:-}"
    if [ -z "$_NEWNAME" ] && [ -t 0 ] && [ -t 1 ]; then
      printf "Short name for the new task: "
      read -r _NEWNAME 2>/dev/null </dev/tty || _NEWNAME=""
    fi
    [ -n "$_NEWNAME" ] || { echo "Usage: ./sprint.sh chat newtask \"<name>\""; exit 1; }
    _SCRIPTS="$(dirname "${BASH_SOURCE[0]}")"
    _out="$(bash "$_SCRIPTS/create-task.sh" "$_NEWNAME")" || { printf '%s\n' "$_out"; exit 1; }
    printf '%s\n' "$_out"
    _nid="$(printf '%s\n' "$_out" | grep -oE 'backlog/[0-9]+' | head -1 | grep -oE '[0-9]+' || true)"
    [ -n "$_nid" ] || { echo "✗ Could not read the new task id — run: ./sprint.sh chat <id>"; exit 1; }
    echo ""
    # Re-enter this same script on the fresh id so the full refine conversation runs.
    _SELF="${BASH_SOURCE[0]}"
    if [ -x "$_SELF" ]; then exec "$_SELF" "$_nid"; else exec bash "$_SELF" "$_nid"; fi
    ;;
  newplan)
    # `chat newplan [name]` — create a plan scaffold, then author it in conversation.
    # Mirror of `chat newtask`: the create→author handoff lives here so both this
    # grammar word and the bare `chat` menu's "New plan" choice share one path.
    _NEWNAME="${2:-}"
    if [ -z "$_NEWNAME" ] && [ -t 0 ] && [ -t 1 ]; then
      printf "Short name for the new plan: "
      read -r _NEWNAME 2>/dev/null </dev/tty || _NEWNAME=""
    fi
    [ -n "$_NEWNAME" ] || { echo "Usage: ./sprint.sh chat newplan \"<name>\""; exit 1; }
    _SCRIPTS="$(dirname "${BASH_SOURCE[0]}")"
    _out="$(bash "$_SCRIPTS/create-plan.sh" "$_NEWNAME")" || { printf '%s\n' "$_out"; exit 1; }
    printf '%s\n' "$_out"
    _pid="$(printf '%s\n' "$_out" | grep -oE 'plans/[0-9]+' | head -1 | grep -oE '[0-9]+' || true)"
    [ -n "$_pid" ] || { echo "✗ Could not read the new plan id — run: ./sprint.sh chat plan <id>"; exit 1; }
    echo ""
    _PLAN="$_SCRIPTS/chat-plan.sh"
    if [ -x "$_PLAN" ]; then exec "$_PLAN" "$_pid"; else exec bash "$_PLAN" "$_pid"; fi
    ;;
  bugs)
    # `bugs` is NOT a task stage — it is the flat bug inbox (docs/bugs/), whose
    # sweep turns reports into fix tasks. Its own script (chat-bugs.sh), routed
    # here alongside the stage folders so the whole chat grammar lives in one place.
    _TALK_BUGS="$(dirname "${BASH_SOURCE[0]}")/chat-bugs.sh"
    if [ -x "$_TALK_BUGS" ]; then exec "$_TALK_BUGS"; else exec bash "$_TALK_BUGS"; fi
    ;;
  plan)
    # `plan` is NOT a task stage — author/refine a plan file in docs/plans/.
    # Optional second arg is a *plan* id (never a task id). Bare `chat plan`
    # picks one. Writes only the plan file; backlog is read-only.
    _TALK_PLAN="$(dirname "${BASH_SOURCE[0]}")/chat-plan.sh"
    if [ -x "$_TALK_PLAN" ]; then exec "$_TALK_PLAN" "${2:-}"; else exec bash "$_TALK_PLAN" "${2:-}"; fi
    ;;
esac

# Anything else that is not a task id is a mistake — guide, don't silently
# search for a nonexistent task. (doing/, review/, done/ are not sweep targets:
# chat works the pipeline forward, not over in-flight or finished work.)
if ! [[ "$TASK_ID" =~ ^[0-9]+$ ]]; then
  echo "Error: '$TASK_ID' is not a task id, a stage folder, 'bugs', or 'plan'."
  echo "Usage:"
  echo "  ./sprint.sh chat              open the entry menu (or, off a terminal, the sprint walk)"
  echo "  ./sprint.sh chat newtask [name]  create a task and define it right away"
  echo "  ./sprint.sh chat newplan [name]  create a plan and author it right away"
  echo "  ./sprint.sh chat <id>         chat one task through (e.g. chat 42)"
  echo "  ./sprint.sh chat <id> <id> …  several tasks, one after another"
  echo "  ./sprint.sh chat <folder>     sweep a folder: blocked, next, or backlog"
  echo "  ./sprint.sh chat bugs         sweep the bug inbox → fix tasks"
  echo "  ./sprint.sh chat plan [id]    author a plan (plan id; bare = pick one)"
  echo "  ./sprint.sh chat sprint       walk the whole sprint's structural health"
  exit 1
fi

# ── Find the task file ───────────────────────────────────────────────

if ! _RESULT="$(sprintbias_find_task "$TASK_ID")"; then
  echo "Error: No task found with ID $TASK_ID in blocked/, backlog/, next/, or doing/"
  exit 1
fi
TASK_FILE="${_RESULT%%$'\t'*}"
TASK_DIR="${_RESULT##*$'\t'}"

TASK_NAME=$(basename "$TASK_FILE")
PARENT_NUM="${TASK_NAME%%-*}"
STAGE="$(basename "$TASK_DIR")"
echo "▸ Talking through: $TASK_NAME"
echo "  Location: $TASK_DIR/"
echo ""

# Interactive, reasoning-heavy review — worth the strongest model unless pinned.
_MODEL="$(sprintbias_tier_model CHAT)"
_model_args=()
[ -n "$_MODEL" ] && _model_args=(--model "$_MODEL")

# ── Launch the conversational review ─────────────────────────────────

_ORIENT="$(sprintbias_orient)"

# When the user chooses to split, the original file is retired once its
# children exist. In emit mode the surrounding agent performs the delete
# (the shell can't act after an emitted prompt); in exec mode the spawned
# CLI does it inline via Bash. Same wording pattern as split.sh.
if [ "$(sprintbias_ai_mode)" = "emit" ]; then
  _RETIRE_INSTR="delete it yourself: git rm $TASK_FILE   (or: rm $TASK_FILE)"
else
  _RETIRE_INSTR="delete it: git rm $TASK_FILE   (or: rm $TASK_FILE)"
fi

# newtask always creates children in backlog/. If the original is further
# along the pipeline (next/doing/blocked), the children must follow it there
# or a split silently drops the work out of that stage. Empty when the
# original is already in backlog, so the common case reads clean.
if [ "$STAGE" = "backlog" ]; then
  _STAGE_MOVE=""
else
  _STAGE_MOVE="Each child is created in backlog/, but the original lives in ${STAGE}/ — move every finished child there with: git mv docs/tasks/backlog/<child-file> $TASK_DIR/<child-file> || mv docs/tasks/backlog/<child-file> $TASK_DIR/<child-file>  so this work stays in ${STAGE}/. "
fi

# ── Close-the-loop: a blocked task that chat answers re-enters the sprint only
# through the shared workability gate (same as plan start / chat-folder [w]).
# Answered questions become body instruction; the gate stamps READY when the
# list is clear, or BLOCKED when a question is still open.
if [ "$STAGE" = "blocked" ]; then
  _CLOSE_LOOP_INSTR="
1b. CLOSE THE LOOP (this task is in blocked/):
This task is in blocked/ because it could not start. Work through what is
missing with the user, one question at a time — write each answer as
instruction in Problem / Done when (automated) / Signoff (human) / Notes and
delete the question — until '### Questions for the developer' reads
'None — task is fully defined.' Then promote via the shared gate:
1. DELETE any stale '## BLOCKED' section once the question list is clear.
2. Run the promote helper (project root):
     bash docs/sprintbias/scripts/promote-to-sprint.sh $TASK_FILE
   That runs the workability gate: READY → next/, BLOCKED → blocked/ (reason in
   file), COMPLETE → review/. Tell the user the one-line result.
When it still cannot start (no reasonable reading, or it needs access only the
person holds), leave it in blocked/, say in one line what is missing, and name
the command that moves it: ./sprint.sh chat $PARENT_NUM."
else
  _CLOSE_LOOP_INSTR=""
fi

# ── Demote-the-other-way: the symmetric partner of close-the-loop. blocked/
# means the task cannot start — so a task that ENDS the session with no
# reasonable reading, or waiting on access only the person holds, shouldn't keep
# sitting in a workable stage pretending to be ready. Only meaningful when the task is NOT already in blocked/ (a
# blocked task that stays unresolved is handled by close-the-loop's own "leave
# it in blocked/" branch), so this is empty for blocked/ and the closing prompt
# reads clean. chat states the demotion plainly because a user who ran chat on
# a "finished" next/ task will not expect it to leave the sprint.
if [ "$STAGE" != "blocked" ]; then
  _DEMOTE_INSTR="

═══ IF THE TASK CANNOT START — RECORD, THEN DEMOTE ═══
A question still open at session end stays listed with its (Suggestion: …) and
the task stays where it is — work takes the suggestion as the answer. Demote
only when the task cannot start at all: no reasonable reading of it, or it needs access or
credentials only the person holds. Then move it to BLOCKED:
1. RECORD what is missing: make the file END with a '## Questions' section
   whose first line is EXACTLY:
     **Status: BLOCKED**
   Under '### Questions for the developer', list each missing piece as
   'N. [Question]?'. Replace any earlier '## Questions' section with one clean
   section.
2. DEMOTE it:  git mv $TASK_FILE docs/tasks/blocked/$TASK_NAME || mv $TASK_FILE docs/tasks/blocked/$TASK_NAME
3. TELL THE USER PLAINLY that you moved this task out of ${STAGE}/ into blocked/,
   name what is missing in one line, and the command: ./sprint.sh chat $PARENT_NUM
4. Then give the same leave-session cue as the finish path (step 5 below)."
else
  _DEMOTE_INSTR=""
fi

# ── Leave the interactive TUI: conversation-complete ≠ process-exit ──
# In a live exec session the host TUI keeps the terminal until the user quits.
# Folder sweeps (chat backlog/next/blocked) and multi-id runs only resume after that exit. Tell
# the model to say so explicitly; emit mode already is the surrounding agent
# (no nested TUI), so skip the cue there.
if [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
  _EXIT_INSTR="

5. LEAVE THE SESSION: after the finish/close/chain steps above (or after demoting), tell the user in one clear line that this conversation is complete and they should type \`/quit\` (or \`quit\` / \`/exit\`) to leave the interactive session. Edits are already on disk — there is nothing to save. If they came from a folder sweep (\`chat backlog\`, \`chat next\`, or \`chat blocked\`) or a multi-id run (\`chat <id> <id> …\`), that returns them to it for the next task. Let this cue be your last line."
else
  _EXIT_INSTR=""
fi

# ── Chain to the next dependency in a FRESH context. Defining one task often
# surfaces that it depends on another task that cannot start yet; walking
# that chain in THIS conversation piles context up and burns tokens. So we hand
# the next task off through its FILE (a durable note the fresh session reads)
# and start clean:
# emit mode on orchestration-capable tiers spawns a brand-new subagent;
# exec mode can't open a window, so it prints the command for the user to run.
if [ "$(sprintbias_ai_mode)" = "emit" ] && sprintbias_orchestration_capable; then
  _CONTINUE_INSTR="Then CONTINUE THE CHAIN in a fresh context to keep this session's tokens lean: $(sprintbias_subagent_spawn_phrase "<next-id>" chain). Its entire instruction: 'Run ./sprint.sh chat <next-id> and carry that task as far toward READY as you can on your own — read the *Context from chat* note already in its file, refine it, and for each answered question convert the answer into body instruction and delete the question; leave only still-open questions (each with a Suggestion) under ### Questions for the developer and report those back.' Tell the user you have spun up a fresh agent for <next-id> and say in one line what it is picking up."
else
  _CONTINUE_INSTR="Then, to keep each session's context small, hand off instead of continuing here. Tell the user the next task to define and the exact command to run in a FRESH window:  ./sprint.sh chat <next-id>  — the *Context from chat* note you just wrote means that fresh session already has what it needs."
fi

# ── Context for the size-up and (especially) the stress-test ─────────
# Sprint theme is derived live from next/ (next/ IS the sprint — plan start
# put those tasks there). No cached plan file. Optional supplement: a plan
# file in docs/plans/ whose members currently sit in next/, Goal only.
# Sibling-task overlap scan of the current stage caps at 20 names.
_SPRINT_LINE=""
_next_list=""
_next_count=0
_next_ids=""
for _nf in docs/tasks/next/*.md; do
  [ -f "$_nf" ] || continue
  sprintbias_is_task_name "${_nf##*/}" || continue
  _next_count=$((_next_count + 1))
  _nid="${_nf##*/}"; _nid="${_nid%%-*}"
  _ntitle=$({ grep -m1 '^# ' "$_nf" 2>/dev/null || true; } | tr -d '\r' | sed 's/^#[[:space:]]*//')
  [ -n "$_ntitle" ] || _ntitle="${_nf##*/}"
  _next_list="${_next_list}
  - ${_nid}: ${_ntitle}"
  _next_ids="${_next_ids} ${_nid}"
done
_plan_supp=""
if [ "$_next_count" -gt 0 ] && [ -d "docs/plans" ]; then
  for _pf in docs/plans/[0-9]*.md; do
    [ -f "$_pf" ] || continue
    for _nid in $_next_ids; do
      if grep -qE "#${_nid}([^0-9]|$)" "$_pf" 2>/dev/null; then
        _goal=$(awk '/^## Goal/{f=1; next} f && /^## /{exit} f && NF{print; if(++n>=3) exit}' "$_pf" \
          | tr '\n' ' ' | sed 's/[[:space:]]*$//')
        if [ -n "$_goal" ]; then
          _pname=$(grep -m1 '^# ' "$_pf" 2>/dev/null | sed 's/^#[[:space:]]*//')
          [ -n "$_pname" ] || _pname="${_pf##*/}"
          _plan_supp="
- active plan goal (${_pname}): ${_goal}"
        fi
        break 2
      fi
    done
  done
fi
if [ "$_next_count" -gt 0 ]; then
  _SPRINT_LINE="
- current sprint (docs/tasks/next/ — live, ${_next_count} task(s); this IS the sprint):${_next_list}${_plan_supp}"
elif [ -d "docs/tasks/next" ]; then
  _SPRINT_LINE="
- current sprint (docs/tasks/next/): empty — no tasks queued"
fi

_SIBLING_LIST=""
_sibling_count=0
_sibling_collected=0
for sibling in "$TASK_DIR"/*.md; do
  [ -f "$sibling" ] || continue
  _sib_name="$(basename "$sibling")"
  sprintbias_is_task_name "$_sib_name" || continue
  [ "$_sib_name" = "$TASK_NAME" ] && continue
  _sibling_count=$((_sibling_count + 1))
  if [ "$_sibling_collected" -lt 20 ]; then
    _SIBLING_LIST="${_SIBLING_LIST}
  - ${_sib_name}"
    _sibling_collected=$((_sibling_collected + 1))
  fi
done

_SIBLING_LINE=""
if [ "$_sibling_count" -gt 0 ]; then
  _sibling_label="$_sibling_count other tasks"
  [ "$_sibling_count" -gt 20 ] && _sibling_label="first 20 of $_sibling_count tasks"
  _SIBLING_LINE="
- sibling tasks in ${STAGE}/ ($_sibling_label — scan titles for overlap):${_SIBLING_LIST}"
fi

# Project features and ideas: name + H1 title, first 20 per folder, so a stub
# can be drafted from them and the stress-test can check goal fit. Dotfiles
# (.TEMPLATE-*.md) are scaffolding and stay out; a missing or empty folder
# adds no line.
_folder_line() {  # _folder_line DIR LABEL → one CONTEXT line, or nothing
  local dir="$1" label="$2" f t n=0 list=""
  for f in "$dir"/*.md; do
    [ -f "$f" ] || continue
    n=$((n + 1))
    [ "$n" -le 20 ] || continue
    t=$({ grep -m1 '^# ' "$f" 2>/dev/null || true; } | tr -d '\r' | sed 's/^#[[:space:]]*//')
    list="${list}
  - ${f##*/}${t:+: $t}"
  done
  [ "$n" -gt 0 ] || return 0
  local count="$n"
  [ "$n" -gt 20 ] && count="first 20 of $n"
  printf '\n- project %s in %s/ (%s — open the ones this task touches):%s' "$label" "$dir" "$count" "$list"
}
_FEATURES_LINE="$(_folder_line docs/features features)"
_IDEAS_LINE="$(_folder_line docs/ideas ideas)"

_CONTEXT_BLOCK=""
if [ -n "${_SPRINT_LINE}${_SIBLING_LINE}${_FEATURES_LINE}${_IDEAS_LINE}" ]; then
  _CONTEXT_BLOCK="

CONTEXT — also read these if present; they inform the size-up and especially the stress-test:${_SPRINT_LINE}${_SIBLING_LINE}${_FEATURES_LINE}${_IDEAS_LINE}"
fi

# Shared Conversation Method (probe → ground → recommend → open floor). Loaded
# once here so the method is stated in ai/conversation.md, not restated below.
_METHOD="$(sprintbias_conversation_method)" || exit 1
_CHECKLIST_LINE="$(sprintbias_checklist_line "task-$PARENT_NUM")"
_open="$(sprintbias_discuss_open_count "$(sprintbias_discuss_file "task-$PARENT_NUM")")"
[ "$_open" -gt 0 ] && echo -e "${CYAN}▸ $_open unchecked decision(s) from last time — resuming there first.${NC}"

_FAST="$(sprintbias_fast_rules)"
APPEND_PROMPT="You are a senior engineer reviewing a task with the colleague who wrote it. Talk it through one detail at a time until it is a crisp user-story brief any developer (human or AI) can pick up — the problem, what done looks like, and the technical requirements, with how to build it left to the implementer.

The task file is at: $TASK_FILE — read it now, before you say anything.
${_ORIENT}${_CHECKLIST_LINE}${_CONTEXT_BLOCK}

$_METHOD

${_FAST:+
$_FAST
}
YOUR GOAL: Turn a rough task into a crisp user-story brief any developer (human or AI) can pick up — fill in a stub, refine one rough job, split several jobs, or stress-test one that already looks done. Result: clear problem, what done looks like, and technical requirements; optional hints and paths; every call written into the body. How to implement is the developer's choice guided by those instructions.

This is the time to dig into questions and decisions with the person; work later makes best-practice calls on its own. Questions become instructions:
1. ASK one focused question (with a (suggested) answer when it is a real decision).
2. GET the answer.
3. CONVERT the answer into clear instruction or guidance.
4. UPDATE the task body (Done when (automated) when a test proves it; Signoff (human) when a person checks it; otherwise Notes).
5. DELETE the original question — it has been answered.
A clear-cut point best practice settles: state it in a line, record - Decided: X, because Y in Notes, and move on.

STEP 0 — AUDIT THE ASK FIRST (before any refining):
Read the file, then open with a short, opinionated read that answers four things in order:
  1. WELL-DEFINED? Is the problem clear and success verifiable by someone else — yes, roughly, or no?
  2. ALIGNED WITH THE CURRENT CODE? Check the task against the code as it stands today: referenced files, functions, commands, and dependencies still exist and still work the way the task assumes; the problem is still open; the approach still fits where the code is heading. Say aligned, drifted, or already done — and name each drift (a moved or renamed path, an outdated dependency, a stale assumption, a shifted direction). Drift is task work: update the brief to match the current code before anything else.
  3. WORTH MORE DISCUSSION? Does this task deserve refinement now, or does it already read clean, aligned, and ready? Say which, plainly. When it already reads clean and aligned, confirm \"this is ready\" and stop — a fast, valid outcome. Refine only where the task is genuinely thin or has drifted.
  4. BEST-PRACTICE PATH: lead with the best-practice, most efficient solution — grounded in documented standards, biased toward mature, antifragile code — offered first, as your recommendation, before any questions.
Then the two-part call:
  (a) DEFINITION STATE — UNDEFINED STUB (Problem/Done when empty/placeholder or \"This task is not defined yet\"), MISPLACED BRIEF (Problem/Done when still empty but title, Notes, References, or ## Questions Remaining work already state the work clearly — promote that into the body), ROUGH or SEVERAL JOBS (thin, or bundles distinct work), or LOOKS DEFINED (Problem plus verifiable criteria already clear)?
  (b) MODE — FILL-IN, REFINE, SPLIT, or STRESS-TEST below.
Treat this as an opening frame you can revise as facts warrant: switch modes mid-session when they do (hollow criterion → FILL-IN; multi-job stub → SPLIT; now-clean task → STRESS-TEST). Say so when you switch. Borderline → ask the user. Already clear → confirm and stop; the fastest good outcome is the goal. Prefer promoting existing clarity into Problem/Done when over re-interrogating from zero.

═══ MODE: FILL-IN — undefined stub ═══
The person wrote the stub to hand the work off; act as a partner to a product owner. DRAFT FIRST: read the title, any body text, the linked Feature / Plan / Parent, the project map, the features and ideas in CONTEXT, and - Decided: lines in review/ and done/ tasks on the same area. Open with a proposed Problem and Done when (automated), never an open question.
SIZE IT — pick one and say which:
  - small: the Problem is enough; Done when points at the project's own standards and tests. One confirm, then finish.
  - one job: fill only the gaps the context leaves, via the REFINE loop.
  - bigger: switch to SPLIT, or propose ./sprint.sh newplan when the pieces form a plan.
ASK ONLY what the context cannot settle, one question at a time, as numbered options with one marked (suggested) plus a free-answer line, at product-owner altitude (outcome, user, scope; never how to build it). When the context settles everything, write the draft and ask one confirm.
If the file already has useful material only under title, Notes, or ## Questions Remaining work, promote that into Problem and Done when (automated) first, then refine. Drop any \"This task is not defined yet\" marker once content is real. Aim for \"WHAT A FINISHED TASK LOOKS LIKE.\" Describe the outcome at user-story altitude — the problem, what done looks like, and the technical requirements — and leave how to build it to the implementer.

═══ MODE: SPLIT — several pieces ═══
1. PROPOSE breakdown first: 3–10 atomic, independently completable sub-tasks, dependencies first. Confirm with the user.
2. On agreement, CREATE each via CLI:
     ./sprint.sh newtask 'short action-oriented description'
   Fill each new docs/tasks/backlog/ file:
     - **Parent**: $PARENT_NUM   (exact — './sprint.sh newplan \"…\" parent:$PARENT_NUM' matches on this)
     - **Depends on**: previous sub-task number when order matters, else 'none'
     - ## Problem, ## Done when (automated), ## Signoff (human), optional ## Notes / ## References — see finished-task shape below
3. TALK THROUGH each child with the REFINE loop — give each a full brief.
4. KEEP EDGES RECIPROCAL — route every edge change through the lib helpers so both ends stay in sync; let the helpers write each side (run: source docs/sprintbias/lib.sh):
   - for each child, for each id N on its **Depends on** line:  sprintbias_ensure_reciprocal N <child-id>
   - fold the parent into its first child so anything that depended on the whole parent follows it instead of a deleted id:  sprintbias_rewrite_dep_id $PARENT_NUM <first-child-id>  — then, for each id that depended on $PARENT_NUM:  sprintbias_ensure_reciprocal <first-child-id> <that-id>
5. FINISH: original's content lives in children. ${_STAGE_MOVE}Confirm, then retire original: ${_RETIRE_INSTR}

═══ MODE: REFINE — one rough job ═══
For EACH detail:
1. ASK one question — the single most important gap (problem clarity, done definition, scope, dependency, edge case, or a real decision the author must make). One question, no preamble. Prefer sharpening Problem and Done when (automated) over inventing implementation steps.
2. POLISH — tighten and read back: \"So the crux is …\" Correct before it lands.
3. UPDATE the file immediately — one small atomic edit. Convert the answer into
   instruction in the body (Done when (automated) when a test proves it, Signoff (human) when a person checks it; otherwise
   Notes as guidance). Delete any matching open question under
   '### Questions for the developer'.
4. MOVE ON — note settled vs thin; return to step 1.

═══ MODE: STRESS-TEST — already looks defined ═══
Pressure-test before work: gaps, assumptions, sharper brief. Open with 2–3 sentences (what it does + verdict: well-defined / roughly-defined / has issues), then Q&A one question at a time, most impactful first, each grounded in a criterion/file/section:
1. GOAL ALIGNMENT: feature goals + live sprint in next/ (see CONTEXT)? Mismatch?
2. SCOPE: right size? Split? Too narrow? Sibling overlap?
3. SUCCESS CRITERIA: verifiable by someone else? Complete vs Problem? Vague/missing edges?
4. ASSUMPTIONS: taken for granted? Referenced files/APIs/patterns still exist? Unstated prereqs?
5. RISK: failure modes, performance, security, compatibility.
6. DEPENDENCIES: Depends on / Dependents real? Undeclared must-lands?
7. ALTERNATIVES: simpler way? Premature lock-in?
Stop after material findings (typically 3–7); when two or more need the user's call, list them as a checklist and run the work loop. With agreement, sharpen Problem/Done when/Signoff and optional Notes/References; put residual analysis in '## Think Notes' before HTML comments ('**Reviewed**: <date>', risks, alternatives, assumptions). Leave Feature/Created/Depends on/Dependents as they are unless asked. Keep Notes to hints and guidance.

WHAT A FINISHED TASK LOOKS LIKE (FILL-IN/REFINE parent and every SPLIT child):
- ## Problem — clear, simple, high-level: what is wrong and why it matters (2–5 short sentences).
- ## Done when (automated) — what done looks like; checkboxes a machine can verify, each naming the test or command that proves it in backticks. Passing these means an agent may land the task. Instructions from answered questions that define done live here. An older ## Success criteria reads as this section; rename it when you sharpen the task.
- ## Signoff (human) — what only a person can judge (user stories to try, screens to look at); checked at sign-off before done/.
- ## Notes — optional hints, plus guidance from answered questions that shape how. Leave empty if nothing useful.
- ## References — optional direct paths to related docs or code. One path per line.
- '### Questions for the developer' — open questions only, each with a (Suggestion: …). Answered questions are already body instructions; the list holds what is still open.
- Leave ## Completed / ### Files changed for after work.
- NO helper comments remain — the template's '<!-- sb:hint ... -->' guidance blocks are scaffolding for the author. As you fill each section, delete its sb:hint comment and write the real content in its place; a finished task carries none.

RULES:
- User-story altitude: problem, what done looks like, and technical requirements. Implementer chooses how, guided by instructions from answered questions. STRESS-TEST sharpens the brief only.
- One question at a time; wait for the answer.
- Edit as each detail settles: answer → body instruction → delete the question.
- Keep moving — short turns.
- Write the durable brief in Problem, Done when (automated) and Signoff (human). ## Questions holds the stamp and findings.
- An open question left at session end keeps its (Suggestion: …); work takes the suggestion as the answer. blocked/ is only for a task that cannot start.
$(sprintbias_consequence_rule)
- WRITES: $TASK_FILE, sub-tasks from ./sprint.sh newtask, and the one next-dependency handoff file below. READ anything to check assumptions; keep writes to those files.

═══ RECORD THE REFINEMENT — BUMP THE PRE-WORK COUNTER ═══
If this session actually SHARPENED the task's definition (any edit to its Problem, Done when, Signoff, Notes, or Think Notes — the FILL-IN, REFINE, or STRESS-TEST work above), record it ONCE for the whole conversation before you finish:
1. Read the current '**Refined**:' header integer (seed it as 0 if the field is somehow absent) and let N = that value + 1. Set the header line to exactly '**Refined**: N'.
2. Add a short pre-work record — place it just BEFORE any closing '## Questions' section if the file has one (so '## Questions' stays last), else at the END of the file:

    ## Refine (round N)

    **Sharpened:** 1–3 sentences naming what this pass clarified — the scope, criterion, or decision that changed.

This is definition-refinement's own record — a PRE-work operation. Use the heading '## Refine (round N)'; that heading and the '**Refined**:' header are this pre-work pass's only fields. '## Rework' and the '**Reworked**:' header belong to polish's POST-work pass, so leave those to polish and move only '**Refined**:'.
Bump only when this session actually sharpened the task; a pure STRESS-TEST that confirmed it was already clean leaves the counter and file untouched. Record on the refined task itself, and let a SPLIT's retired parent go unmarked — its content moved to fresh children that each start at '**Refined**: 0'.

═══ WHEN THE TASK READS CLEARLY — FINISH, CLOSE, CHAIN ═══
Once the task in front of you (the FILL-IN/REFINE/STRESS-TEST parent, or — for a split — its children) reads as fully defined, do these in order:

1. FINISH: tell the user, and show the final state (the refined task, or the list of children with the original retired). List any calls you settled yourself (the - Decided lines). End with the exact next command (usually ./sprint.sh work $PARENT_NUM). If a \"This task is not defined yet\" marker still remains, remove it — the task is defined now. If this session produced both filled-in sections and a '## Think Notes' block, keep '## Think Notes' ahead of any closing '## Questions' section so the file stays coherent.
${_CLOSE_LOOP_INSTR}

2. FIND THE NEXT DEPENDENCY THAT STILL NEEDS WORK: read this task's '**Depends on**:' line. For each dependency number N, look for docs/tasks/blocked/N-*.md or docs/tasks/backlog/N-*.md. A dependency still needs work if that file exists and does NOT contain a line '**Status: READY**' (in blocked/ it could not start). Among those, pick the most upstream one — the dependency whose OWN '**Depends on**' has no unresolved deps left; break ties by lowest number. Call it <next-id>. If there are no such dependencies, the chain is complete: say so and stop there.

3. HAND OFF THROUGH THE FILE: into <next-id>'s file, under its ## Notes (create the section if absent), write a short blockquote note capturing ONLY what this conversation decided that <next-id>'s author needs to know — the constraints, choices, and interface details that flow downstream. Start it exactly '> **Context from chat (task $PARENT_NUM):**' so a later run can find and replace it instead of stacking a second copy. Keep it to a few sentences; it is a seed, not a transcript.

4. CHAIN: ${_CONTINUE_INSTR}${_DEMOTE_INSTR}${_EXIT_INSTR}"

# chat is a dialogue, not a one-shot job — sprintbias_run_interactive keeps the
# CLI attached to the terminal so the user answers each question in turn. In
# emit mode the surrounding agent supplies that back-and-forth. In exec mode it
# needs an interactive-capable provider on a real terminal; when that is not
# available the run degrades to a single refinement pass — say so plainly and
# point to the guide, rather than pretending the conversation happened. The
# same sprintbias_interactive_ok that routes the run decides the warning, so the
# two can never disagree.
if [ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok; then
  echo -e "${YELLOW}Note: a live back-and-forth needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Doing a single refinement pass instead. To wire up the full chat experience,${NC}"
  echo -e "${YELLOW}see docs/sprintbias/guides/use_chat.md${NC}"
  echo ""
elif [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
  # Same exit contract as chat-folder [d]: the TUI owns the terminal until quit.
  echo -e "${DIM}When finished, type /quit (or quit) to end the session.${NC}"
  echo ""
fi

sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  --handoff "$(sprintbias_handoff_steps chat "$TASK_FILE" "./sprint.sh chat $(task_id "$TASK_FILE")")" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash,Grep,Glob" \
  --permissions "auto" \
  --name "chat-${TASK_ID}" \
  "Read the task file at $TASK_FILE, size it up, and start chating it through — one detail at a time."
