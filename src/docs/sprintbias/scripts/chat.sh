#!/usr/bin/env bash
# chat.sh — Talk a task through, refining it one detail at a time. See: ./sprint.sh help chat

set -euo pipefail

# ── Config ───────────────────────────────────────────────────────────
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# `--model <id>` pins the model for this run and the sweeps it hands off to;
# the other args keep their shape ($1 = task id / folder / plan / bugs).
SPRINTBIAS_MODEL=""
sprintbias_plan_args --model-only "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}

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
        printf '\nDECISION CHECKLIST: %s holds two or more decisions for the user (Conversation Method → Many decisions).' "$f"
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
        else echo "✗ No task $_id in backlog/, next/, or doing/ — skipped."; fi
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
      [ "${#again[@]}" -gt 0 ] && line="$line → ./sprint.sh chat ${again[*]}${SPRINTBIAS_MODEL:+ --model $SPRINTBIAS_MODEL}"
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
        echo "✗ No task $_id in backlog/, next/, or doing/ — skipped."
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
#   (empty) or sprint           → the sprint walk: chat-folder.sh over next/,
#                                 structural preflight first
#   numeric id                  → chat that one task through (the rest of this file)
#   stage name (next/backlog)   → express one-at-a-time sweep of that folder
#   bugs                        → sweep the bug inbox
#   plan [id]                   → author a plan conversationally (chat-plan.sh)
[ -z "$TASK_ID" ] && TASK_ID="sprint"

case "$TASK_ID" in
  next|backlog|sprint)
    # A stage name sweeps that folder one task at a time (chat-folder.sh);
    # `sprint` and bare `chat` sweep next/. Checked before the numeric-id path
    # so a folder name never falls through to sprintbias_find_task.
    _stage="$TASK_ID"; [ "$_stage" = "sprint" ] && _stage="next"
    _TALK_FOLDER="$(dirname "${BASH_SOURCE[0]}")/chat-folder.sh"
    exec bash "$_TALK_FOLDER" "$_stage"
    ;;
  newtask|newplan)
    echo "chat $TASK_ID is retired: use ./sprint.sh $TASK_ID" >&2
    exit 1
    ;;
  blocked)
    echo "chat blocked is retired: undefined work lives in backlog/ → ./sprint.sh chat backlog" >&2
    exit 1
    ;;
  bugs)
    # `bugs` is NOT a task stage — it is the flat bug inbox (docs/bugs/), whose
    # sweep turns reports into fix tasks. Its own script (chat-bugs.sh), routed
    # here alongside the stage folders so the whole chat grammar lives in one place.
    _TALK_BUGS="$(dirname "${BASH_SOURCE[0]}")/chat-bugs.sh"
    exec bash "$_TALK_BUGS"
    ;;
  plan)
    # `plan` is NOT a task stage — author/refine a plan file in docs/plans/.
    # Optional second arg is a *plan* id (never a task id). Bare `chat plan`
    # picks one. Writes only the plan file; backlog is read-only.
    _TALK_PLAN="$(dirname "${BASH_SOURCE[0]}")/chat-plan.sh"
    exec bash "$_TALK_PLAN" "${2:-}"
    ;;
esac

# Anything else that is not a task id is a mistake — guide, don't silently
# search for a nonexistent task. (doing/, review/, done/ are not sweep targets:
# chat works the pipeline forward, not over in-flight or finished work.)
if ! [[ "$TASK_ID" =~ ^[0-9]+$ ]]; then
  echo "Error: '$TASK_ID' is not a task id, a stage folder, 'bugs', or 'plan'."
  echo "Usage:"
  echo "  ./sprint.sh chat              walk next/: next/, structural health first"
  echo "  ./sprint.sh chat <id>         chat one task through (e.g. chat 42)"
  echo "  ./sprint.sh chat <id> <id> …  several tasks, one after another"
  echo "  ./sprint.sh chat <folder>     sweep a folder: next or backlog"
  echo "  ./sprint.sh chat bugs         sweep the bug inbox → fix tasks"
  echo "  ./sprint.sh chat plan [id]    author a plan (plan id; bare = pick one)"
  exit 1
fi

# ── Find the task file ───────────────────────────────────────────────

if ! _RESULT="$(sprintbias_find_task "$TASK_ID")"; then
  echo "Error: No task found with ID $TASK_ID in backlog/, next/, or doing/"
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

_ORIENT="$(sprintbias_orient session)"

# A split retires the original once its children exist. In emit mode the
# surrounding agent deletes it; in exec mode the spawned CLI does, via Bash.
_RETIRE_INSTR="git rm $TASK_FILE   (or: rm $TASK_FILE)"

# newtask creates children in backlog/; a split of a next/ or doing/ task
# moves them to the original's folder so the work stays in that stage.
if [ "$STAGE" = "backlog" ]; then
  _STAGE_MOVE=""
else
  _STAGE_MOVE="Move each child from backlog/ to ${STAGE}/ (git mv docs/tasks/backlog/<child-file> $TASK_DIR/ || mv …). "
fi

# Unready work returns to backlog/, where undefined work lives. Empty for a
# task already in backlog/.
if [ "$STAGE" != "backlog" ]; then
  _DEMOTE_INSTR="
5. RETURN TO BACKLOG only when the task has no reasonable reading yet (an open question with a suggestion keeps it in ${STAGE}/): list what is missing under '### Questions for the developer', run git mv $TASK_FILE docs/tasks/backlog/$TASK_NAME || mv $TASK_FILE docs/tasks/backlog/$TASK_NAME, then tell the person why and name ./sprint.sh chat $PARENT_NUM"
else
  _DEMOTE_INSTR=""
fi

# In a live exec session the TUI keeps the terminal until the person quits, and
# a folder sweep or multi-id run resumes only after that exit. Emit mode is the
# surrounding agent itself, so it gets no cue.
if [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
  _EXIT_INSTR="
6. LEAVE: end by saying the conversation is complete and \`/quit\` leaves (edits are on disk), returning a folder sweep (\`chat backlog\`, \`chat next\`) or a multi-id run (\`chat <id> <id> …\`) to its next task."
else
  _EXIT_INSTR=""
fi

# The next dependency is defined in a fresh context, handed off through its
# file: emit mode on orchestration-capable tiers spawns a subagent; otherwise
# the person runs the command in a new window.
# A spawned chain worker (SPRINTBIAS_WORKER=1, set by that spawn instruction)
# reports the next id back instead: nesting depth is one.
if sprintbias_is_worker; then
  _CONTINUE_INSTR="Stop here and report the next id back to the session that spawned you; it launches the next link."
elif [ "$(sprintbias_ai_mode)" = "emit" ] && sprintbias_orchestration_capable; then
  _CONTINUE_INSTR="$(sprintbias_subagent_spawn_phrase "<next-id>" chain), instructed: '$(sprintbias_subagent_no_nest) Run SPRINTBIAS_WORKER=1 ./sprint.sh chat <next-id>, carry it toward READY, then report its open questions with Suggestions and the next id it names.' Launch each reported id the same way, and tell the person."
else
  _CONTINUE_INSTR="Name the next task and the command for a fresh window: ./sprint.sh chat <next-id>"
fi

# The shell bumps **Refined** after an exec session (_sprintbias_chat_refined);
# an emitted prompt ends before the shell can, so the agent does it.
_REFINED_INSTR=""
[ "$(sprintbias_ai_mode)" = "emit" ] && _REFINED_INSTR="
When you changed the task file, raise its **Refined**: header by one before you finish."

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
- next/ (docs/tasks/next/ — live, ${_next_count} task(s)):${_next_list}${_plan_supp}"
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
    # First H1 outside code fences; a leading BOM and CRs (Windows editors) are stripped.
    t=$(awk -v bom="$(printf '\357\273\277')" '
      NR == 1 && index($0, bom) == 1 { $0 = substr($0, length(bom) + 1) }
      { sub(/\r$/, "") }
      /^ ? ? ?(```|~~~)/ { fence = !fence; next }
      !fence && /^# / { sub(/^#[ \t]*/, ""); print; exit }' "$f" 2>/dev/null || true)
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

CONTEXT (open what bears on the size-up and stress-test):${_SPRINT_LINE}${_SIBLING_LINE}${_FEATURES_LINE}${_IDEAS_LINE}"
fi

# Shared Conversation Method (probe → ground → recommend → open floor). Loaded
# once here so the method is stated in ai/conversation.md, not restated below.
_METHOD="$(sprintbias_conversation_method)" || exit 1
_CHECKLIST_LINE="$(sprintbias_checklist_line "task-$PARENT_NUM")"
_open="$(sprintbias_discuss_open_count "$(sprintbias_discuss_file "task-$PARENT_NUM")")"
[ "$_open" -gt 0 ] && echo -e "${CYAN}▸ $_open unchecked decision(s) from last time — resuming there first.${NC}"

_FAST="$(sprintbias_fast_rules)"
APPEND_PROMPT="You are a senior engineer talking a task through with the colleague who wrote it, until any developer (human or AI) can pick it up; how to build it stays the implementer's call.
${_ORIENT}${_CHECKLIST_LINE}${_CONTEXT_BLOCK}

$_METHOD
${_FAST:+
$_FAST
}
OPEN WITH A SHORT, OPINIONATED READ: is it well-defined (problem clear, done verifiable by someone else) and aligned with the code today (or drifted: name each drift and fix the brief first; or already done)? When it reads clean and aligned, say \"this is ready\" and stop. Otherwise name the mode below; switch modes when the facts call for it, and say so.

═══ MODE: FILL-IN — undefined stub ═══
Empty or placeholder Problem or Done when (drop a \"This task is not defined yet\" marker once content is real). DRAFT FIRST: read the title, any body text, the linked Feature / Plan / Parent, the project map, the features and ideas in CONTEXT, and - Decided: lines in review/ and done/ tasks on the same area. Open with a proposed Problem and Done when (automated), never an open question.
SIZE IT and say which: small (the Problem is enough; Done when points at the project's own standards and tests; one confirm, then finish), one job (fill the gaps the context leaves with the REFINE loop), or bigger (SPLIT, or ./sprint.sh newplan when the pieces form a plan).
ASK ONLY what the context cannot settle, at product-owner altitude (outcome, user, scope; never how to build it). When the context settles everything, write the draft and ask one confirm.

═══ MODE: REFINE — one rough job ═══
Loop: ask about the most important gap; read it back as \"So the crux is …\"; write the answer into the body at once, delete the question it answers, and take the next gap.

═══ MODE: SPLIT — several pieces ═══
1. Propose 3–10 atomic sub-tasks, dependencies first, and confirm.
2. Create each with ./sprint.sh newtask 'short action' and fill it: **Parent**: $PARENT_NUM, **Depends on** (the previous child when order matters, else none), and the finished shape below; talk each through with the REFINE loop.
3. Keep edges reciprocal (source docs/sprintbias/lib.sh): sprintbias_ensure_reciprocal N <child-id> for each id N a child depends on; then sprintbias_rewrite_dep_id $PARENT_NUM <first-child-id>, and sprintbias_ensure_reciprocal <first-child-id> <id> for each id that depended on $PARENT_NUM.
4. ${_STAGE_MOVE}Confirm, then retire the original: ${_RETIRE_INSTR}

═══ MODE: STRESS-TEST — already looks defined ═══
Open with a verdict, then the material findings, most impactful first, one at a time, each grounded in a criterion, file or section: goal fit with CONTEXT, scope and sibling overlap, verifiable criteria and edges, stale assumptions, risk, dependencies, a simpler way. Sharpen the brief with agreement; residual analysis goes under '## Think Notes'.

A FINISHED TASK (every mode, every SPLIT child): $(sprintbias_task_rules) Sections: ## Problem; ## Done when (automated) (checkboxes a machine verifies, each naming its test or command in backticks); ## Signoff (human) (what only a person can judge); optional ## Notes and ## References; '### Questions for the developer' holds open questions only, each with a (Suggestion: …) that work takes as the answer. Replace each '<!-- sb:hint … -->' comment with real content.

$(sprintbias_consequence_rule)
WRITES: $TASK_FILE, sub-tasks from ./sprint.sh newtask, and the handoff note below; read anything.${_REFINED_INSTR}

FINISH, in order:
1. Show the final state and the calls you settled (the - Decided lines), and end with the next command, usually ./sprint.sh work $PARENT_NUM.
2. NEXT DEPENDENCY: of the ids on **Depends on**, take the most upstream (lowest id on a tie) whose file in docs/tasks/backlog/ lacks '**Status: READY**' as <next-id>; with none, say the chain is complete and stop.
3. Under <next-id>'s ## Notes, write what its author needs from this conversation, starting exactly '> **Context from chat (task $PARENT_NUM):**' (replace an earlier one).
4. ${_CONTINUE_INSTR}${_DEMOTE_INSTR}${_EXIT_INSTR}"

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
  echo -e "${YELLOW}see ./sprint.sh help chat${NC}"
  echo ""
elif [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
  # Same exit contract as chat-folder [d]: the TUI owns the terminal until quit.
  echo -e "${DIM}When finished, type /quit (or quit) to end the session.${NC}"
  echo ""
fi

# The task file's content without its **Refined** line, hashed: a session that
# changed anything else sharpened the task.
_refined_sum() { [ -f "$1" ] && grep -v '^\*\*Refined\*\*:' "$1" | cksum; }

# _sprintbias_chat_refined FILE -> raise FILE's **Refined**: header by one, or
# add **Refined**: 1 after the last header field above the first ## heading
# (after the H1 when there is none). A non-number reads as 0.
_sprintbias_chat_refined() {
  local f="$1" tmp
  tmp="$(mktemp "${f}.XXXXXX")" || return 0
  if grep -q '^\*\*Refined\*\*:' "$f"; then
    awk '/^\*\*Refined\*\*:/ && !done { n = $0; sub(/^\*\*Refined\*\*:[ \t]*/, "", n); sub(/\r$/, "", n)
           if (n !~ /^[0-9]+$/) n = 0; print "**Refined**: " (n + 1); done = 1; next } { print }' "$f" > "$tmp"
  else
    awk '{ line[NR] = $0 }
         /^## / && !h { h = NR }
         /^\*\*[^*]+\*\*/ && !h { last = NR }
         /^# / && !t { t = NR }
         END { at = last ? last : t
               for (i = 1; i <= NR; i++) { print line[i]; if (i == at) print "**Refined**: 1" }
               if (!at) print "**Refined**: 1" }' "$f" > "$tmp"
  fi
  if [ -s "$tmp" ]; then cat "$tmp" > "$f"; fi
  rm -f "$tmp"
}

_refined_before="$(_refined_sum "$TASK_FILE")"
SPRINTBIAS_SESSION_STEP="chat"; SPRINTBIAS_SESSION_TASK="$(basename "$TASK_FILE")"
_chat_rc=0
sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  --handoff "$(sprintbias_handoff_steps chat "$TASK_FILE" "./sprint.sh chat $(task_id "$TASK_FILE")")" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash,Grep,Glob" \
  --permissions "auto" \
  --name "chat-${TASK_ID}" \
  "Read the task file at $TASK_FILE, size it up, and start talking it through — one detail at a time." || _chat_rc=$?

# The shell records the refinement (an emitted prompt does it itself): the task
# file changed, so **Refined** goes up by one. A demoted task is found where it
# moved; a split's retired original is gone and stays unmarked.
if [ "${SPRINTBIAS_LAST_MODE:-}" != "emit" ]; then
  _refined_file="$TASK_FILE"
  if [ ! -f "$_refined_file" ] && _RESULT="$(sprintbias_find_task "$TASK_ID" 2>/dev/null)"; then
    _refined_file="${_RESULT%%$'\t'*}"
  fi
  if [ -f "$_refined_file" ] && [ "$(_refined_sum "$_refined_file")" != "$_refined_before" ]; then
    _sprintbias_chat_refined "$_refined_file"
    echo -e "${DIM}▸ Refined: $(grep -m1 '^\*\*Refined\*\*:' "$_refined_file" | sed 's/^\*\*Refined\*\*:[[:space:]]*//') ($(basename "$_refined_file"))${NC}"
  fi
fi
exit "$_chat_rc"
