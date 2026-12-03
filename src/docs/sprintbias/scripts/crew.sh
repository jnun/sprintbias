#!/usr/bin/env bash
# crew.sh — Named AI sessions with roles. See: ./sprint.sh help crew
#
#   crew                          list members, the tasks each holds, running or not (no AI)
#   crew add <name> "<role>" [--lead]  create docs/crew/<name>.md from the template
#   crew setup                    an AI session builds the crew from the project
#   crew <name> [ID | plan:N]     start an interactive session as that member;
#                                 a lead started on plan:N is assigned that plan
#   crew up plan:N                start the lead and the members its Active: line
#                                 names, one tmux window each, in session plan-N
#
# The lead is the member whose file reads **Lead**: yes. For one release the
# old forms (**Orcha**: yes, crew add --orcha, the sb:orcha template marker and
# a board's ### Orcha notes) still read as the lead, silently.
#
# A member is a markdown file (docs/crew/<name>.md). A task's **Crew** field
# routes it to a member; a member moving the task into doing/ sets the field to
# its own name, which is the claim. The files are the shared state; messages
# between sessions are only the nudge.

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$(cd "$SCRIPTS_DIR/.." && pwd)/lib.sh"

# The standards loop for crew sessions, builders and passes alike. A task the
# gate grounded carries it on its **Standards:** line; a task filed mid-plan
# (a fix, a pass finding) reaches a member ungated, so the member carries it.
sprintbias_standards_rule() {
    cat <<'EOF'
Standards: every design call follows, improves or writes a written rule, as
build.md ## Grounding says. Building, name the rule on the task's ## Grounding
**Standards:** line. Reviewing, check the work against the rule, and where the
review finds the rule unclear or silent, write or improve it before you file the fix.
EOF
}

# sprintbias_plan_waves PLAN_FILE -> the plan's open members laid out in waves
# for parallel work: wave 1 has no open in-plan prerequisite, wave N waits only
# on earlier waves. Each line names the task, its stage, its **Crew** holder,
# and what it waits on. Finished members (review/, done/) are left out. A
# dependency cycle is listed as Unordered rather than looping. bash 3.2: plain
# space-padded strings, no associative arrays. Always returns 0.
sprintbias_plan_waves() {
    local plan="$1" id path stage open=" " deps=" " remaining wave=0 ready line
    local d crew after outside
    for id in $(sprintbias_plan_member_ids "$plan"); do
        stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
        case "$stage" in backlog|next|doing) open="$open$id " ;; esac
    done
    [ "$open" = " " ] && { echo "Every member is finished (review/ or done/)."; return 0; }
    # deps: "id:dep,dep;" pairs, in-plan open prerequisites only.
    for id in $open; do
        path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
        d=""
        while read -r kind tok; do
            [ "$kind" = id ] && case "$open" in *" $tok "*) d="$d$tok," ;; esac
        done <<EOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$path" "Depends on")")
EOF
        deps="$deps$id:$d; "
    done
    remaining="$open"
    while [ -n "${remaining// /}" ]; do
        ready=""
        for id in $remaining; do
            d="${deps#* $id:}"; d="${d%%;*}"
            local held=0 x
            for x in ${d//,/ }; do
                case "$remaining" in *" $x "*) held=1 ;; esac
            done
            [ "$held" -eq 0 ] && ready="$ready$id "
        done
        if [ -z "$ready" ]; then
            echo "Unordered (a dependency cycle holds these; settle it first):"
            for id in $remaining; do echo "- #$id"; done
            break
        fi
        wave=$((wave + 1))
        if [ "$wave" -eq 1 ]; then
            echo "Wave 1 (start together):"
        else
            echo "Wave $wave (each starts when its own prerequisites land in review/ with proof):"
        fi
        for id in $ready; do
            path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
            stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
            line="- #$id $(task_title "$path") [$stage/]"
            crew="$(sprintbias_meta_value "$path" Crew)"
            case "$crew" in ''|[Nn]one) ;; *) line="$line crew: $crew" ;; esac
            d="${deps#* $id:}"; d="${d%%;*}"; d="${d%,}"
            [ -n "$d" ] && line="$line, after #${d//,/, #}"
            outside=""
            for x in $(sprintbias_unmet_deps "$path"); do
                case "$open" in *" $x "*) ;; *) outside="$outside #$x" ;; esac
            done
            [ -n "$outside" ] && line="$line, waits outside the plan on$outside"
            echo "$line"
            remaining="${remaining/ $id / }"
        done
    done
    return 0
}

CREW_DIR="docs/crew"
TEMPLATE="$CREW_DIR/.TEMPLATE-crew.md"

usage() {
  echo "Usage: ./sprint.sh crew                            list the crew, what each holds, running or not"
  echo "       ./sprint.sh crew add <name> \"<role>\" [--lead] add a member"
  echo "       ./sprint.sh crew setup                        AI builds the crew from the project"
  echo "       ./sprint.sh crew <name> [ID | plan:N]         start a session as that member"
  echo "       ./sprint.sh crew up plan:N                    start the lead and its Active members (tmux)"
}

# Lowercase letters, digits and dashes: the name is a file name and a session name.
valid_name() { [[ "$1" =~ ^[a-z][a-z0-9-]*$ ]]; }

member_file() { printf '%s/%s.md' "$CREW_DIR" "$1"; }

# is_lead FILE: true when the member file marks the orchestrator (one rule,
# in lib.sh, shared with the chat sweep's next-command line).
is_lead() { sprintbias_is_lead "$1"; }

# held_by NAME -> "stage<TAB>file" lines for open tasks whose **Crew** is NAME.
held_by() {
  local name="$1" stage f
  for stage in "${SPRINTBIAS_OPEN_STAGES[@]}"; do
    for f in docs/tasks/"$stage"/[0-9]*-*.md; do
      [ -f "$f" ] || continue
      [ "$(sprintbias_meta_value "$f" Crew | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')" = "$name" ] \
        && printf '%s\t%s\n' "$stage" "$f"
    done
  done
  return 0
}

# assigned_plan NAME -> the plan file whose **Crew** is NAME (first match).
assigned_plan() {
  local f
  for f in "${SPRINTBIAS_PLANS_DIR:-docs/plans}"/[0-9]*-*.md; do
    [ -f "$f" ] || continue
    [ "$(sprintbias_meta_value "$f" Crew | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')" = "$1" ] \
      && { printf '%s' "$f"; return 0; }
  done
  return 1
}

# set_plan_crew PLAN_FILE VALUE: write **Crew**: VALUE, adding the field under
# the status line (**Status:** or **Status**:) when the plan predates it, else
# under the title, else first.
set_plan_crew() {
  local plan="$1" val="$2" tmp
  tmp="$(mktemp "${TMPDIR:-/tmp}/sprintbias-crew.XXXXXX")"
  if grep -qE '^\*\*Crew\*\*:' "$plan"; then
    awk -v n="$val" '/^\*\*Crew\*\*:/ && !d { print "**Crew**: " n; d = 1; next } { print }' "$plan" > "$tmp"
  else
    awk -v n="$val" -v st="$(grep -qE '^\*\*Status(:\*\*|\*\*:)' "$plan" && echo 1)" '
      !d && st && /^\*\*Status(:\*\*|\*\*:)/ { print; print "**Crew**: " n; d = 1; next }
      !d && !st && /^# / { print; print ""; print "**Crew**: " n; d = 1; next }
      { print }
      END { if (!d) print "**Crew**: " n }' "$plan" > "$tmp"
  fi
  mv "$tmp" "$plan" && grep -q "^\*\*Crew\*\*: $val\$" "$plan"
}

# assign_plan PLAN_FILE NAME: a lead runs one plan at a time, so this releases
# any other plan it held, then stamps this one.
assign_plan() {
  local plan="$1" name="$2" prev old
  while old="$(assigned_plan "$name")" && [ "$old" != "$plan" ]; do
    set_plan_crew "$old" none || break
    echo -e "${YELLOW}$name now orchestrates plan $(sprintbias_plan_file_id "$plan"); released plan $(sprintbias_plan_file_id "$old").${NC}"
  done
  prev="$(sprintbias_meta_value "$plan" Crew | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
  case "$prev" in ""|[Nn]one|"$name") ;; *) echo -e "${YELLOW}Plan was orchestrated by $prev; now by $name.${NC}" ;; esac
  set_plan_crew "$plan" "$name"
}

# ── crew (list) ──────────────────────────────────────────────────────
# live_windows -> the names of the live tmux windows (crew up's, one per
# member) in sessions started in this folder, one per line. No tmux, none.
live_windows() {
  command -v tmux >/dev/null 2>&1 || return 0
  tmux list-windows -a -F '#{pane_dead}	#{session_path}	#{window_name}' 2>/dev/null \
    | awk -F '\t' -v a="$PWD" -v b="$(pwd -P)" '$1 == "0" && ($2 == a || $2 == b) { print $3 }' || true
}

# member_state NAME WINDOWS -> "running" when NAME has a live session here
# (sprintbias_crew_live) or a live window in WINDOWS, else "not running".
member_state() {
  if sprintbias_crew_live "$1" || grep -qxF "$1" <<<"$2"; then
    echo running
  else
    echo "not running"
  fi
}

cmd_list() {
  local f name role stage task any=0 members=0 held_total=0 lead="" windows state
  windows="$(live_windows)"
  for f in "$CREW_DIR"/*.md; do
    [ -f "$f" ] || continue
    any=1; members=$((members + 1))
    name="$(basename "$f" .md)"
    role="$(sprintbias_meta_value "$f" Role)"
    state="$(member_state "$name" "$windows")"
    local held=0
    if is_lead "$f"; then
      [ -n "$lead" ] || lead="$name"
      echo -e "${BOLD}${name}${NC} (lead) — ${role} — ${state}"
      local lp; lp="$(assigned_plan "$name" || true)"
      if [ -n "$lp" ]; then
        held=1
        echo "    orchestrates plan $(sprintbias_plan_file_id "$lp"): $(task_title "$lp" | sed 's/^Plan [0-9]*: *//')"
      fi
    else
      echo -e "${BOLD}${name}${NC} — ${role} — ${state}"
    fi
    while IFS=$'\t' read -r stage task; do
      [ -n "$task" ] || continue
      held=1; held_total=$((held_total + 1))
      echo "    ${stage}/  $(task_id "$task")  $(task_title "$task")"
    done < <(held_by "$name")
    [ "$held" -eq 1 ] || echo "    holds nothing"
  done
  if [ "$any" -eq 0 ]; then
    echo "No crew yet."
    echo "Next: ./sprint.sh crew setup (an AI session builds the crew from the project), or add one member per role, the lead first:"
    echo "  ./sprint.sh crew add lead \"Keeps everyone rowing: holds the plan, routes tasks\" --lead"
    echo "  ./sprint.sh crew add builder \"Builds and runs the project locally\""
    return 0
  fi
  echo
  echo "${members} member(s); ${held_total} open task(s) routed to them."
  if [ -n "$lead" ]; then
    echo "Next: ./sprint.sh crew ${lead} plan:N (the lead runs a plan), or ./sprint.sh crew <name> to watch one member."
  else
    echo "Next: ./sprint.sh crew add lead \"Holds the plan, routes tasks\" --lead, or ./sprint.sh crew <name> to start one member."
  fi
}

# ── crew add ─────────────────────────────────────────────────────────
cmd_add() {
  # The flag goes anywhere; the words after the name are the role, so an
  # unquoted role (crew add dill Finds and fixes bugs) reads the same as a quoted one.
  local name="" role="" lead="no" a
  for a in "$@"; do
    case "$a" in
      --lead|--orcha) lead="yes" ;;
      -*) echo -e "${RED}✗ Unknown option $a (crew add takes --lead)${NC}" >&2; usage >&2; exit 1 ;;
      *) if [ -z "$name" ]; then name="$a"; else role="${role:+$role }$a"; fi ;;
    esac
  done
  if [ -z "$name" ] || [ -z "$role" ]; then usage; exit 1; fi
  if ! valid_name "$name" || [[ "$name" =~ ^(add|list|help|setup|up)$ ]]; then
    echo -e "${RED}✗ Crew names use lowercase letters, digits and dashes (not add, list, help, setup or up): $name${NC}" >&2
    exit 1
  fi
  local dest; dest="$(member_file "$name")"
  if [ -f "$dest" ]; then
    echo -e "${YELLOW}$dest already exists — edit it directly.${NC}"
    exit 1
  fi
  copy_template "$TEMPLATE" "$dest" || exit 1
  local display; display="$(printf '%s' "${name:0:1}" | tr '[:lower:]' '[:upper:]')${name:1}"
  # Role text goes in through ENVIRON (awk -v would turn \n into a newline), so
  # slashes, ampersands and backslashes stay literal.
  local tmp; tmp="$(mktemp "${TMPDIR:-/tmp}/sprintbias-crew.XXXXXX")"
  # The template carries a lead and a member version of each section; keep
  # the one this member needs and drop the markers (sb:orcha is the old name).
  local keep="member"; [ "$lead" = "yes" ] && keep="lead"
  CREW_ROLE="$role" awk -v n="$display" -v o="$lead" -v keep="$keep" '
    BEGIN { r = ENVIRON["CREW_ROLE"] }
    /^<!-- sb:(lead|orcha|member) -->$/ { split($2, a, ":"); t = (a[2] == "orcha") ? "lead" : a[2]; skip = (t != keep); next }
    /^<!-- \/sb:(lead|orcha|member) -->$/ { skip = 0; next }
    skip { next }
    /^# Crew: / { print "# Crew: " n; next }
    /^\*\*Role\*\*:/ { print "**Role**: " r; next }
    /^\*\*(Lead|Orcha)\*\*:/ { print "**Lead**: " o; next }
    { print }' "$dest" > "$tmp" && mv "$tmp" "$dest"
  echo -e "${GREEN}Added crew member: $dest${NC}"
  if [ "$lead" = "yes" ]; then
    echo "The lead's Job, May touch and Reports are filled in; add any project docs to Reads first."
    echo "Next: ./sprint.sh crew $name plan:N"
  else
    echo "Fill in its Job and May touch (the lane this member owns)."
    echo "Next: ./sprint.sh crew $name"
  fi
}

# ── crew <name> (start a session) ────────────────────────────────────
cmd_start() {
  local name="$1" target="${2:-}" file role lead="no"
  if [ $# -gt 2 ]; then
    echo -e "${RED}✗ One target per session: ./sprint.sh crew $name <task id | plan:N>${NC}" >&2; exit 1
  fi
  # #42 (as handoffs and boards write it) and 042 both mean task 42.
  target="${target#\#}"
  # Strip as a string: $((10#...)) wraps an oversized id onto a real task.
  if [[ "$target" =~ ^[0-9]+$ ]]; then target="${target#"${target%%[!0]*}"}"; target="${target:-0}"; fi
  file="$(member_file "$name")"
  if [ ! -f "$file" ]; then
    echo -e "${RED}✗ No crew member '$name'. See ./sprint.sh crew${NC}" >&2
    exit 1
  fi
  role="$(sprintbias_meta_value "$file" Role)"
  is_lead "$file" && lead="yes"

  local work_line self="" plan_block=""
  # A lead with no target resumes the plan assigned to it.
  if [ -z "$target" ] && [ "$lead" = "yes" ]; then
    local ap; ap="$(assigned_plan "$name" || true)"
    [ -n "$ap" ] && target="plan:$(sprintbias_plan_file_id "$ap")"
  fi
  case "$target" in
    "")
      if [ "$lead" = "yes" ]; then
        work_line="No target was given. Run ./sprint.sh status and ./sprint.sh crew, then orchestrate the plan that reads doing, else next (the lowest id when several; ./sprint.sh plan check names each plan in one line). Say which in one line; the human can redirect you."
      else
        work_line="No target was given. Run ./sprint.sh crew to see what you hold. If it is nothing, take the lowest-id READY task in docs/tasks/next/ that fits your role, has no **Crew** yet, is not **Owner**: human (that marks work only the person can do), and whose **Depends on** tasks are all in review/ or done/ (./sprint.sh plan check names what each one waits on); set its **Crew** to ${name}, and tell the lead."
      fi ;;
    plan:*)
      local pid="${target#plan:}" pfile
      if ! pfile="$(sprintbias_find_plan "$pid")"; then
        echo -e "${RED}✗ No plan $pid in docs/plans/${NC}" >&2; exit 1
      fi
      work_line="Your work is plan $pid: $pfile."
      [ "$lead" = "yes" ] || work_line="${work_line} Take the tasks the lead routes to you (**Crew**: ${name}). Until one arrives, run ./sprint.sh crew to see what you hold; if it is nothing, take the lowest-id plan $pid task in docs/tasks/next/ that fits your role, has no **Crew** yet, is not **Owner**: human, and whose **Depends on** tasks are all in review/ or done/ (./sprint.sh plan check $pid names what each one waits on); set its **Crew** to ${name}, and tell the lead."
      if [ "$lead" = "yes" ]; then
        assign_plan "$pfile" "$name"
        if handoff_ready "$(handoff_line "$pfile")"; then
          echo -e "${DIM}▸ Taking over plan ${pid}: the last lead handed off in ${pfile}${NC}"
        elif grep -q '^## Crew' "$pfile"; then
          echo -e "${DIM}▸ Resuming plan ${pid} from its ## Crew section${NC}"
        fi
        # Older leads kept their state in docs/tmp; fold it into the plan once.
        local old_progress="docs/tmp/plan-${pid}-progress.md" start_line=""
        [ -f "$old_progress" ] && start_line="
- ${old_progress} is an older lead's state: fold what it holds into the plan's ## Crew section, then delete it."
        [ "$(sprintbias_plan_state "$pfile")" = backlog ] \
          && start_line="${start_line}
- The plan reads backlog: every member is still in backlog/. Run ./sprint.sh plan start $pid first: it gates the members into next/."
        plan_block="Parallel build: plan $pid is assigned to you. Build as much at once as its dependencies allow. Layout from each member's Depends on, when you started:
$(sprintbias_plan_waves "$pfile")
${start_line}
- Route all of wave 1 at once. No one idles: every member has a task now and one queued next on the board, and works them one at a time.
- Route on landing: when a member reports one, check its **Proof**: line (./sprint.sh plan check $pid shows it in review) and route the tasks it releases in that same turn. Review releases it, ahead of done/.
- Mark each released task on the board \"built on #N (in review)\", so a rejection of #N traces to everything it affects.
- A stuck member (waiting on an answer, a resource or another lane) hands what it needs to that lane's owner (or you) and starts its next task. A member with nothing runnable writes its next task's ## Grounding with **Touching:**, ready to start the moment it is free.
- The plan's human test (**Owner**: human, in review/) is the person's. No member waits on it or works it; the fix tasks its ## Results file route like any other."
      fi ;;
    *)
      local tfile
      if ! [[ "$target" =~ ^[0-9]+$ ]] || ! tfile="$(sprintbias_task_path "$target")"; then
        if [[ "$target" =~ ^[0-9]+$ ]] && sprintbias_find_plan "$target" >/dev/null; then
          echo -e "${RED}✗ No task $target. Did you mean: ./sprint.sh crew $name plan:$target?${NC}" >&2
        else
          echo -e "${RED}✗ No task $target. Pass a task ID or plan:N.${NC}" >&2
        fi
        exit 1
      fi
      work_line="Your work is task $target: $tfile. Claim it before you start."
      self="$tfile" ;;
  esac

  # Context handoff. Where crew can count this session's context (Claude Code
  # writes it to the session transcript, and each subagent's to its own), a
  # watcher compares it with the handoff mark (sprintbias_handoff_mark: half
  # the crew model's window, or CREW_HANDOFF_TOKENS when set; the lead and
  # each subagent share it) and, past it, writes the handoff note a hook hands
  # that session or subagent. Elsewhere the session judges its own context.
  # The flag is keyed on this crew.sh ($$), so two terminals running one
  # member never share one.
  local model; model="$(sprintbias_tier_model CREW)"
  local counted=0 limit src flag="docs/tmp/crew-${name}-$$-handoff"
  IFS=$'\t' read -r limit src <<<"$(sprintbias_handoff_mark "$model")"
  limit="${limit:-0}"
  if [ "$limit" -gt 0 ] && sprintbias_interactive_ok && sprintbias_handoff_counted; then
    counted=1
  fi
  # Overlap: inside tmux, crew opens the new lead in its own window while the
  # outgoing one still runs, so the old one briefs and vets it before it ends.
  # The read-back travels by message, so it needs Claude Code. A plain
  # terminal holds one session, so there the new lead starts after.
  local overlap=0
  if [ "$lead" = "yes" ] && [ -n "${TMUX:-}" ] && command -v tmux >/dev/null 2>&1 \
     && sprintbias_interactive_ok && [ "$(sprintbias_ai_tier)" = "claude-code" ]; then
    case "$target" in plan:*) overlap=1 ;; esac
  fi
  local when_full="when about half your context window is used (half still free)"
  if [ "$counted" -eq 1 ]; then
    when_full="when crew tells you (a note in your context, or the file ${flag}) or about half your context window is used, whichever comes first"
  elif [ "$lead" != "yes" ] && [ "$limit" -gt 0 ] && [ "$(sprintbias_ai_mode)" = "emit" ] \
       && [ "$(sprintbias_ai_tier)" = "claude-code" ]; then
    # Printed for a subagent: the lead's crew counts it and the note arrives
    # through the lead's hook.
    when_full="when a Crew context handoff note arrives after a tool call or about half your context window is used, whichever comes first"
  fi

  # Rules 2 and 3: steady keeps holds and lanes firm; fast lets a member take
  # over a stalled hold and treats May touch as a routing preference.
  # The lead is the authority a member's takeover waits on, so a fast lead
  # takes over by its own line (lead_build below) instead.
  local hold_rules take_held="To take a held task, message the holder or the lead first. Take it only when the lead confirms the holder has stalled (the lead tracks its subagents, which ./sprint.sh crew never lists), or when ./sprint.sh crew shows neither the holder nor the lead running. Then"
  [ "$lead" = "yes" ] && take_held="You take one over only as your takeover line below says; then"
  if sprintbias_fast_on; then
    hold_rules="2. Claim a task before you work it: move it into docs/tasks/doing/ (git mv SRC DEST || mv SRC DEST) and set its **Crew** field to ${name}. A task in doing/ whose Crew names another member is theirs while they work it. ${take_held} set **Crew** to ${name}, add one takeover line to the plan's ## Crew board (Takeover: #id from <holder> to ${name}, because <why>), and continue.
3. May touch in your member file is your routing preference: work there first and hand other lanes to their owner (./sprint.sh crew lists everyone). When that owner is idle or stalled and the work waits, do it yourself."
  else
    hold_rules="2. Claim a task before you work it: move it into docs/tasks/doing/ (git mv SRC DEST || mv SRC DEST) and set its **Crew** field to ${name}. A task in doing/ whose Crew names another member is theirs. Leave it alone and tell the lead if you need it.
3. Stay inside what your member file says you may touch. Hand everything else to the member who owns it (./sprint.sh crew lists everyone)."
  fi

  local rules="You are ${name}, a member of this project's crew. Your role: ${role}.
Your member file is ${file}. It is your job description: read it first, then docs/project.md if it exists.

${work_line}

Crew rules:
1. The files are the shared state: anything that must last goes in a task file or the plan file, never only in a message or your memory notes. A task you file while working a plan carries it: ./sprint.sh newtask \"<the task>\" --from-plan <that plan's id>, so plan done lists it as a follow-up. Other members are reachable by their crew name; messages are for nudges and questions."
  # A steady lead builds nothing, so the builder rules go to the members only.
  # A subagent gets them by running SPRINTBIAS_MODE=emit crew <member> <id>
  # (the lead's rules say so); emit prints them without starting a nested CLI.
  if [ "$lead" != "yes" ] || sprintbias_fast_on; then
    rules="${rules}
${hold_rules}
4. Land the normal way: fill its ## Completed section, prove the task with ./sprint.sh proof <id> \"<targeted test command>\" (a pass writes its proof line), move it to review/, and report the landing (task id and proof line) to the lead by message, or on the plan's ## Crew board when your CLI cannot message. Then start your next task; when stuck, tell the lead and the owner what you need and take your next.
5. A shared runtime resource (the iOS Simulator and its build folder, a dev database, a server port) serves one test run at a time: before you run against it, check that no other run is using it (for the Simulator, pgrep xcodebuild) and wait for that run to finish."
    # A lead hands off by its own steps (below); this one is a member's,
    # in its own terminal or as the lead's subagent.
    [ "$lead" = "yes" ] || rules="${rules}
6. Stay fresh: ${when_full}, stop at a safe point. Land the task if it is done; otherwise write what the next worker needs under its ## Notes (done so far, the next step, open calls) and leave it in doing/ with your **Crew**. Then end: as a subagent, return Handoff: #<task id> and the lead starts a fresh one on it; in your own terminal, tell the person in one line to run ./sprint.sh crew ${name}."
    rules="${rules}

$(sprintbias_parallel_rule "$self")

$(sprintbias_policy build)
$(sprintbias_proof_rule)"
  else
    # The parallel rule's shared-checkout line, for the lead that skips it.
    rules="${rules}
Changes you did not make belong to another agent: leave them, and never stash, reset, checkout, or revert them."
  fi
  # The lead checks landed work and runs sign-off, so it carries the audit doc.
  [ "$lead" = "yes" ] && rules="${rules}
$(sprintbias_policy audit)"
  rules="${rules}

$(sprintbias_standards_rule)

$(sprintbias_assume_rule)"
  local fast; fast="$(sprintbias_fast_rules)"
  [ -n "$fast" ] && rules="${rules}

${fast}"

  if [ "$lead" = "yes" ]; then
    local close_plan="<N>"
    case "$target" in plan:*) close_plan="${target#plan:}" ;; esac
    local lead_build="- Leave product code to the members. You plan, route, unblock and check work in review."
    # Steps 2-4 of the handoff: with overlap the outgoing lead keeps its work
    # running and ends on done; without, ready ends it and running work first lands.
    local handoff_steps="  2. Tell the crew: start no new subagents or work runs, and let a running work --parallel run finish; message each subagent still running, and each member in its own terminal, that a new lead is coming online: finish the current task, land it with its proof line, and report on the ## Crew board. Wait for the running subagents to land (they end with this session).
  3. Mark the plan last: set its line **Handoff:** ready (YYYY-MM-DD HH:MM), first in ## Crew. That line ends this session; crew starts the new lead by itself in this terminal. Tell the person in one line that a fresh lead is taking over, and, if it does not start, to run ./sprint.sh crew ${name} plan:${close_plan} to bring the new lead online."
    [ "$overlap" -eq 1 ] && handoff_steps="  2. Tell the crew: start no new subagents or work runs, and let running ones go on; message each member in its own terminal that a new lead is coming online and to report landings on the ## Crew board until it says it orchestrates.
  3. Mark the plan: set its line **Handoff:** ready (YYYY-MM-DD HH:MM), first in ## Crew. Crew opens the new lead by itself in a new tmux window beside you. Tell the person in one line that a fresh lead is coming online there, and, if no window opens, to run ./sprint.sh crew ${name} plan:${close_plan} in a new terminal.
  4. Brief and vet: the new lead messages you its read-back. Answer its questions, fix in ### Lead notes what it got wrong, and pass on each landing your subagents report. When the read-back matches and your subagents have all returned, set **Handoff:** done (YYYY-MM-DD HH:MM) while the line still reads your successor's online; when it reads a newer ready or online, leave it as it is and end. That line ends this session; you stay until then."
    sprintbias_fast_on && lead_build="- You plan, route, unblock and check work in review, and you build too: take a task yourself when a lane is idle, and take over a held task only once its subagent has returned or stopped (a member in its own terminal: once ./sprint.sh crew shows it not running)."
    rules="${rules}

You are this crew's lead. Like a coxswain, you keep everyone rowing in time:
- Hold the central idea of how the plan gets solved. Keep it in the plan file under ## Crew (after ## Member tasks): the approach in a few lines, an Active: line naming only the members with a task they can start now (its Depends on tasks in review/ or done/) or a job that needs its own live session (the rest run as your subagents), then one line per member: name, task now, task next, state. Members write landings and takeovers there too: re-read the file right before each edit and change only your lines.
- ## Crew is your whole state, so a fresh lead catches up from it alone: read it first and resume from Next. Rewrite it after each landing and each routing: beside the member lines keep Done (task, the member and agent type that built it, proof line), Next (what each pending landing releases and to whom) and Open calls.
- Decide and record like every agent, by the finishing rule above. Ask the human only goal questions.
- Split for parallel work: tasks that run at once need disjoint **Touching:** sets. Overlapping tasks go to one member, or run in order through **Depends on**, lower id first. Shared runtime resources count as touched too: builds, passes and reviewers that test against the same Simulator, dev database or port run one after another.
- Route a task by setting its **Crew** field to the member whose lane fits, then message that member the task id. A lane is a kind of work: the member's May touch covers what the task changes; a step only one member may run (a migration, a deploy) sends the task to that member.
- A task with **Owner**: human is the person's work (a store listing, a production switch, an approval): route it to no one, and list it on the board with its close command, ./sprint.sh ship --accept <id>. It holds no member: a task that needs it builds to the assumption it happens, unless it carries a **Safety hold** line.
- A task no lane covers goes to the member whose lane is closest: widen that member's May touch to cover it and record a - Decided: line on the board. Add a member (./sprint.sh crew add <name> \"<role>\") only for a new kind of work or a new power (a codebase, production, the database).
- A member whose Job is a pass over work in review (stress, security, UI and UX) gets each landing in its lanes before plan close; the fix tasks it files go back to the builder.
- Run the members yourself as subagents (where your CLI has them). A member running in its own session (./sprint.sh crew) gets a message instead. For each other task you route, start a background subagent: the agent type its member file's Reads first names (the project's own agent, such as .claude/agents/api-engineer.md), or the general-purpose agent. Its prompt: run SPRINTBIAS_MODE=emit ./sprint.sh crew <member> <task id> and follow what it prints (the member rules: claim, build, prove with ./sprint.sh proof, land in review/), then return only the task id, its proof line and any - Decided: lines, so your context stays small. A subagent that returns Handoff: #<id> ran low on context: start a fresh one on the same task; it resumes from the task file. Vet the brief first: the task's ## Notes name what is done, the next step and open calls; when one is missing, message the returned subagent (it still answers) to add it, then start the fresh one and let the returned one go.
- Subagents start none of their own, so you run each pass's reviewers: when a pass member's Job names reviewer agents (security, contracts, gates), start those agents on the landing directly.
- One coordination path per stretch of the plan: when every plan task left in next/ needs no particular member (no lane-only step such as a migration or deploy, no member with a live session holding one), drain them with the shell pool instead of subagents: SPRINTBIAS_MODE=exec ./sprint.sh work --parallel plan:${close_plan} </dev/null, run in the background. It trades each member's specialist context (member file, agent type) for speed, so it suits generic tasks. It claims each task, keeps dependents waiting until their prerequisites land, and runs a few at a time in fresh sessions; start no subagent on a next/ task while it runs. Record its landings as built by the work pool and route what they release as usual.
- Stay light and hand off early: work runs fastest and cheapest while most of the context window is free, so read state from the files when you need it instead of holding it. Hand off ${when_full}, or once your context has been compacted:
  1. Brain dump: rewrite ### Lead notes (the last part of ## Crew) with everything in your context a new lead would need and could not read from the files: why each routing call was made, what each member is doing and how far it got, problems seen and how they were handled, what to check next, anything surprising. Keep each line the next lead still needs; drop what the files now show (work in review, settled calls).
${handoff_steps}
- Taking over: when the plan's **Handoff:** line reads ready, you are the new lead. Read ## Crew, its notes included (### Lead notes, or ### Orcha notes on an older board); change that line to **Handoff:** online (YYYY-MM-DD HH:MM); leave in doing/ each task there with no live session and no **Crew** field, because the next ./sprint.sh work run resumes it in place with its log and ## Outcome, and start that run for each one in the background: SPRINTBIAS_MODE=exec ./sprint.sh work <id> </dev/null (it leaves a task another run still holds to that run); message each member in its own terminal that you orchestrate now; when the outgoing lead still runs (./sprint.sh crew shows ${name} running beside you), message it your read-back in a few lines (the approach, Next, what is in flight, any question its notes leave open) and act on its answers, as it sets **Handoff:** done and ends; and continue from Next.
${lead_build}
- Plan close: when ./sprint.sh plan check ${close_plan} reads review, run the full suite once (./sprint.sh ship plan:${close_plan} </dev/null runs it, files a fix task per failure and, with no answer, moves nothing), or have a member run it. Route each fix to the member who built the original in that turn, and run the suite again once they land, as many rounds as green takes. When green, open the plan's human test (the **Owner**: human task listed last in the plan) and arrange its ## Signoff (human) as one walkthrough: rewrite **Before you start.** with the real setup (projects, devices, accounts, data), and regroup and order the bold numbered steps in the order a person meets them, each setting up the next. Move whole check lines only: keep each check's exact text and its #ID tag, because the refresh matches by text. Then list for the human, first, every - Consequence: line in the plan file and its member tasks, each with its file, then the crew's calls (each - Decided: line; ./sprint.sh newtask \"<the change you want>\" changes one), and hand the human the close steps ./sprint.sh plan check ${close_plan} prints (run the human test, do any person-only task, read the calls), ending in one sign-off: ./sprint.sh ship plan:${close_plan}. That approval is the human's; never answer it."
    [ -n "$plan_block" ] && rules="${rules}

${plan_block}"
  fi

  local -a model_args=()
  [ -n "$model" ] && model_args=(--model "$model")

  if [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
    echo -e "${DIM}Starting ${name}. When finished, type /quit to end the session.${NC}"
  fi

  # A lead on a plan that crew runs (a terminal or headless) hands off by itself: when the plan's
  # **Handoff:** line turns to ready, crew starts a fresh lead. With overlap it
  # opens in a new tmux window and this session ends on done; without, this
  # session ends and the fresh lead starts here.
  local plan_file=""
  if [ "$lead" = "yes" ] && [ "$(sprintbias_ai_mode)" = "exec" ]; then
    case "$target" in plan:*) plan_file="$(sprintbias_find_plan "${target#plan:}")" || plan_file="" ;; esac
  fi
  # The watchers end with this crew.sh: on exit, Ctrl-C or kill (they also
  # check it each poll, for a kill -9). Background jobs ignore SIGINT.
  CREW_WATCHERS=""; CREW_FLAG="$flag"; CREW_COUNTED="$counted"
  trap 'stop_watchers' EXIT
  trap 'stop_watchers; exit 130' INT
  trap 'stop_watchers; exit 143' TERM HUP

  # Claude Code delivers the handoff note through hooks passed with --settings:
  # after each tool call, and on the person's next prompt. These hooks fire for
  # the session's subagents too (their events carry agent_id), so each
  # subagent gets its own note (proven on Claude Code 2.1.310).
  local -a hook_args=()
  if [ "$counted" -eq 1 ]; then
    local hook_settings
    hook_settings="$(handoff_hook_settings "$PWD/$flag")" && hook_args=(--settings "$hook_settings")
  fi

  local round=0 started first
  while :; do
    first=""; [ -n "$plan_file" ] && first="$(handoff_line "$plan_file")"
    started="$(date +%s)"
    local watcher="" counter=""
    if [ -n "$plan_file" ]; then
      rm -f "$flag.next" 2>/dev/null || true
      watch_handoff "$plan_file" "$first" "$$" "$overlap" "$flag.next" "$name" "$target" </dev/null >/dev/null 2>&1 &
      watcher=$!
    fi
    if [ "$counted" -eq 1 ]; then
      rm -rf "$flag" "$flag.sent" "$flag.tmp" "$flag.sub" 2>/dev/null || true
      watch_context "$name" "$flag" "$limit" "$lead" "$$" "$src" </dev/null >/dev/null 2>&1 &
      counter=$!
    fi
    CREW_WATCHERS="$watcher $counter"
    # No --tools list: a crew member needs the full toolset, including whatever
    # the CLI offers for messaging other sessions.
    sprintbias_run_interactive \
      --append-system-prompt "$rules" \
      ${model_args[@]+"${model_args[@]}"} \
      ${hook_args[@]+"${hook_args[@]}"} \
      --name "$name" \
      "Read your member file and your work. Tell me in one or two lines who you are and what you are starting, then start it now; this message is the go-ahead." || true
    [ -n "$watcher" ] && { kill "$watcher" 2>/dev/null || true; wait "$watcher" 2>/dev/null || true; }
    [ -n "$counter" ] && { kill "$counter" 2>/dev/null || true; wait "$counter" 2>/dev/null || true; }
    CREW_WATCHERS=""
    [ -n "$plan_file" ] || break
    stty sane 2>/dev/null || true
    # A fresh lead opened in its own window carries on; this terminal is done.
    if [ -f "$flag.next" ]; then
      rm -f "$flag.next" 2>/dev/null || true
      echo -e "${DIM}▸ Handed off: the fresh lead for ${target} runs in tmux window ${name}.${NC}"
      break
    fi
    # Only a fresh Handoff: ready line starts another lead; a session that
    # ended any other way (/quit, Ctrl-C) ends the loop.
    handoff_ready "$(handoff_line "$plan_file")" || break
    [ "$(handoff_line "$plan_file")" != "$first" ] || break
    round=$((round + 1))
    if [ $(( $(date +%s) - started )) -lt "${CREW_HANDOFF_MIN:-60}" ] || [ "$round" -ge "${CREW_HANDOFFS:-50}" ]; then
      echo -e "${YELLOW}⚠ The lead handed off again within a minute (or ${CREW_HANDOFFS:-50} times). Stopping.${NC}"
      echo "Next: ./sprint.sh crew ${name} ${target}"
      break
    fi
    echo -e "${DIM}▸ Handoff ${round}: starting a fresh lead for ${target} from ${plan_file}${NC}"
  done
  stop_watchers
  trap - EXIT INT TERM HUP
  # Emit mode printed a prompt for the agent already running; it reads no footer.
  if [ "$(sprintbias_ai_mode)" = "exec" ]; then
    echo "${name}'s session ended."
    echo "Next: ./sprint.sh crew ${name}${target:+ ${target}} to resume, or ./sprint.sh crew to see who holds what."
  fi
  return 0
}

# stop_watchers: end this crew.sh's watchers and clear its handoff flag.
stop_watchers() {
  local p
  for p in ${CREW_WATCHERS:-}; do kill "$p" 2>/dev/null || true; done
  CREW_WATCHERS=""
  [ "${CREW_COUNTED:-0}" -eq 1 ] && rm -rf "$CREW_FLAG" "$CREW_FLAG.sent" "$CREW_FLAG.tmp" "$CREW_FLAG.sub" 2>/dev/null
  rm -f "$CREW_FLAG.next" 2>/dev/null
  return 0
}

# handoff_line PLAN_FILE -> the plan's **Handoff:** line (the lead's marker), or nothing.
handoff_line() { grep -m1 '^\*\*Handoff:\*\*' "$1" 2>/dev/null || true; }

# handoff_ready LINE: true for a **Handoff:** ready line.
handoff_ready() { [[ "$1" =~ ^\*\*Handoff:\*\*[[:space:]]*ready ]]; }

# handoff_done LINE: true for a **Handoff:** done line (the outgoing lead's last).
handoff_done() { [[ "$1" =~ ^\*\*Handoff:\*\*[[:space:]]*done ]]; }

# crew_secs VALUE DEFAULT [int] -> VALUE when it is a number of seconds above 0
# (whole seconds with int), else DEFAULT. A bad poll or grace setting never
# fires a handoff early.
crew_secs() {
  local re='^[0-9]*\.?[0-9]+$'
  [ "${3:-}" = int ] && re='^[0-9]+$'
  if [[ "$1" =~ $re ]] && [[ "$1" =~ [1-9] ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi
}

# watch_handoff PLAN_FILE START_LINE SHELL_PID [OVERLAP NEXT_FLAG NAME TARGET]
# Runs beside a lead session. When the plan's **Handoff:** line becomes a new
# ready line: with OVERLAP 1, open the fresh lead in a new tmux window (this
# window renamed NAME-outgoing) and mark NEXT_FLAG. A successor that is not
# online within CREW_HANDOFF_ONLINE seconds (300) is closed and the handoff
# falls back to the in-place restart; one that is online is given until the
# done line, capped at CREW_HANDOFF_OVERLAP seconds (1800). Then wait for the
# lead's last words and end the session (the CLI is a child of SHELL_PID;
# this watcher is skipped). Ends with SHELL_PID.
watch_handoff() {
  local file="$1" start="$2" shell="$3" overlap="${4:-0}" next="${5:-}" name="${6:-}" target="${7:-}"
  local line="" self poll grace win cap online now since
  poll="$(crew_secs "${CREW_HANDOFF_POLL:-}" 5)"
  grace="$(crew_secs "${CREW_HANDOFF_GRACE:-}" 20)"
  cap="$(crew_secs "${CREW_HANDOFF_OVERLAP:-$(sprintbias_cfg CREW_HANDOFF_OVERLAP)}" 1800 int)"
  online="$(crew_secs "${CREW_HANDOFF_ONLINE:-}" 300 int)"
  self="$(sh -c 'echo $PPID')"
  while :; do
    sleep "$poll"
    kill -0 "$shell" 2>/dev/null || return 0
    line="$(handoff_line "$file")"
    handoff_ready "$line" && [ "$line" != "$start" ] && break
  done
  if [ "$overlap" = "1" ] && win="$(open_successor "$name" "$target")"; then
    write_note "$next" "$line"
    since="$(date +%s)"
    while :; do
      sleep "$poll"
      kill -0 "$shell" 2>/dev/null || return 0
      now="$(handoff_line "$file")"
      handoff_done "$now" && break
      if [ "$now" = "$line" ] && [ $(( $(date +%s) - since )) -ge "$online" ]; then
        # Never came online: close it, and the loop restarts in place.
        close_successor "$win" "$name"
        rm -f "$next" 2>/dev/null || true
        break
      fi
      [ $(( $(date +%s) - since )) -lt "$cap" ] || break
    done
  fi
  sleep "$grace"
  kill -0 "$shell" 2>/dev/null || return 0
  # shellcheck disable=SC2046
  sprintbias_kill_tree $(pgrep -P "$shell" 2>/dev/null | grep -vx "$self")
}

# open_successor NAME TARGET -> the new window's id: open a fresh lead in a
# new tmux window of this session, then rename this window NAME-outgoing so
# crew up finds the new one by NAME. It forwards every SPRINTBIAS_* and CREW_*
# setting this run holds. Fails, renaming nothing, without tmux.
open_successor() {
  local name="$1" target="$2" sid cmd v win
  [ -n "$name" ] && [ -n "$target" ] && [ -n "${TMUX:-}" ] && [ -n "${TMUX_PANE:-}" ] || return 1
  sid="$(tmux display-message -p -t "$TMUX_PANE" '#{session_id}' 2>/dev/null)" || return 1
  [ -n "$sid" ] || return 1
  cmd="./sprint.sh crew $name $target"
  [ -x ./sprint.sh ] || cmd="bash $(printf '%q' "$SCRIPTS_DIR/crew.sh") $name $target"
  for v in PATH CLAUDE_CONFIG_DIR $(compgen -e | grep -E '^(SPRINTBIAS|CREW)_' || true); do
    [ -n "${!v:-}" ] && cmd="$v=$(printf '%q' "${!v}") $cmd"
  done
  win="$(tmux new-window -P -F '#{window_id}' -t "${sid}:" -n "$name" -c "$PWD" "$cmd" 2>/dev/null)" || return 1
  tmux rename-window -t "$TMUX_PANE" "${name}-outgoing" 2>/dev/null || true
  printf '%s' "$win"
}

# close_successor WINDOW NAME: close a successor that never came online and
# give this window its name back.
close_successor() {
  [ -n "$1" ] && tmux kill-window -t "$1" 2>/dev/null || true
  tmux rename-window -t "${TMUX_PANE:-}" "$2" 2>/dev/null || true
}

# watch_context NAME FLAG LIMIT LEAD CREW_PID [SOURCE]
# Runs beside a Claude Code session. Every CREW_CONTEXT_POLL seconds (30) it
# reads the context tokens of the session CREW_PID launched and of each of its
# subagents (handoff.py --contexts --parent). Past LIMIT it writes the handoff
# note: FLAG for the session, FLAG.sub/<agent id> for a subagent. Each note is
# written once, through a temp file, so the hook never reads half a note. A
# failed read is "no answer yet": this helper never stops or slows the
# session. LIMIT 0 is off; it ends with CREW_PID.
watch_context() {
  local name="$1" flag="$2" limit="$3" lead="$4" crew_pid="$5" src="${6:-CREW_HANDOFF_TOKENS}" out who n steps
  [ "$limit" -gt 0 ] 2>/dev/null || return 0
  steps="hand off as crew rule 6 says: stop at a safe point, land the task if it is done or write what the next worker needs under its ## Notes, then tell the person in one line to run ./sprint.sh crew ${name}"
  [ "$lead" = "yes" ] && steps="finish your current step, then hand off as your lead rules say (Lead notes, tell the crew, Handoff: ready, and the steps after it)"
  while sleep "${CREW_CONTEXT_POLL:-30}"; do
    kill -0 "$crew_pid" 2>/dev/null || return 0
    out="$(python3 "$SCRIPTS_DIR/handoff.py" --contexts "$name" --parent "$crew_pid" 2>/dev/null)" || out=""
    while read -r who n; do
      case "$n" in ""|*[!0-9]*) continue ;; esac
      [ "$n" -ge "$limit" ] || continue
      if [ "$who" = "main" ]; then
        [ -f "$flag" ] || write_note "$flag" "Crew context handoff: this session carries ${n} tokens of context, past the handoff mark of ${limit} (${src}). Hand off now: ${steps}."
      else
        case "$who" in ""|*[!A-Za-z0-9_-]*) continue ;; esac
        [ -f "$flag.sub/$who" ] || write_note "$flag.sub/$who" "Crew context handoff: this note comes from crew, the tool running this session. You are a subagent carrying ${n} tokens of context, past the handoff mark of ${limit} (${src}). Stop at a safe point: land the task if it is done; otherwise write what the next worker needs under its ## Notes and leave it in doing/. Then return Handoff: #<task id>, and the lead starts a fresh subagent on it."
      fi
    done <<CONTEXTS
$out
CONTEXTS
  done
}

# write_note PATH TEXT: write TEXT to PATH through a temp file, so a reader
# sees the whole note or none of it. Never fails.
write_note() {
  mkdir -p "$(dirname "$1")" 2>/dev/null || true
  { printf '%s\n' "$2" > "$1.tmp" && mv -f "$1.tmp" "$1"; } 2>/dev/null || rm -f "$1.tmp" 2>/dev/null
  return 0
}

# handoff_hook_settings FLAG -> a --settings JSON whose PostToolUse and
# UserPromptSubmit hooks hand each note to the session or subagent it is for,
# once. The shell test keeps a tool call to builtins until a note exists: FLAG
# for the session, the FLAG.sub folder once any subagent passed its mark.
handoff_hook_settings() {
  local flag="$1"
  python3 - "$flag" "$SCRIPTS_DIR/handoff.py" <<'PY' 2>/dev/null
import json, shlex, sys
flag, helper = sys.argv[1], sys.argv[2]
q = shlex.quote
cmd = "{ [ -f %s ] && [ ! -f %s ]; } || [ -d %s ] || exit 0; python3 %s --hook-note %s; exit 0" % (
    q(flag), q(flag + ".sent"), q(flag + ".sub"), q(helper), q(flag))
hook = [{"matcher": "*", "hooks": [{"type": "command", "command": cmd}]}]
print(json.dumps({"hooks": {"PostToolUse": hook, "UserPromptSubmit": [{"hooks": hook[0]["hooks"]}]}}))
PY
}

# ── crew up plan:N (start a crew) ────────────────────────────────────
# One tmux session per plan (plan-N), one window per member, named after it, so
# a window that still runs is the "already running" check and no state file is
# kept. The lead starts first; the members wait for its Active: line.

# plan_lead PLAN_FILE -> the lead for the plan: the member its **Crew** names
# when that member is a lead, else the first lead in docs/crew/.
plan_lead() {
  local f held
  held="$(sprintbias_meta_value "$1" Crew | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
  if [ -n "$held" ] && valid_name "$held" && [ -f "$(member_file "$held")" ] && is_lead "$(member_file "$held")"; then
    printf '%s' "$held"; return 0
  fi
  for f in "$CREW_DIR"/*.md; do
    [ -f "$f" ] && is_lead "$f" && { basename "$f" .md; return 0; }
  done
  return 1
}

# active_line PLAN_FILE -> the text after Active: on the plan's ## Crew board
# (bold, list markers and case ignored). Fails when the board has no such line.
active_line() {
  awk '
    /^## / { inc = ($0 ~ /^## Crew([[:space:]]|$)/); next }
    inc {
      l = $0; gsub(/\*\*/, "", l)
      sub(/^[[:space:]]*([-*][[:space:]]+)?/, "", l)
      if (tolower(substr(l, 1, 7)) == "active:") { print substr(l, 8); found = 1; exit }
    }
    END { exit !found }' "$1"
}

# active_names TEXT -> one member name per line, in order, once each. Names are
# split on commas, semicolons and "and"; the first word of each part is the
# name, so "dill (api), pixel and kit" reads dill, pixel, kit. "none" is empty.
active_names() {
  printf '%s\n' "$1" | awk '{
    gsub(/\([^)]*\)/, ""); gsub(/[`@*_]/, "")
    gsub(/[[:space:]]+(and|&)[[:space:]]+/, ",")
    n = split($0, part, /[,;]/)
    for (i = 1; i <= n; i++) {
      s = part[i]; sub(/^[[:space:]]+/, "", s); split(s, w, /[[:space:]]+/)
      x = tolower(w[1]); sub(/[.:]+$/, "", x)
      if (x != "" && x != "none" && !seen[x]++) print x
    }
  }'
}

# up_session PID -> this project's tmux session for plan PID: plan-PID, or
# <folder>-plan-PID when another project's crew already holds plan-PID (one
# tmux server serves every project the person runs).
up_session() {
  local name="plan-$1" path here
  path="$(tmux list-sessions -F '#{session_name}	#{session_path}' 2>/dev/null \
    | awk -F '\t' -v n="$name" '$1 == n { print $2; exit }')" || true
  here="$(pwd -P)"
  if [ -n "$path" ] && [ "$(cd "$path" 2>/dev/null && pwd -P)" != "$here" ]; then
    name="$(basename "$here" | tr -c 'A-Za-z0-9_\n-' '_' | tr -d '\n')-plan-$1"
  fi
  printf '%s' "$name"
}

# window_row SESSION NAME -> "<pane_dead> <window_id>" for NAME's window. Fails
# when the session has no window by that name.
window_row() {
  tmux list-windows -t "=$1" -F '#{pane_dead} #{window_id} #{window_name}' 2>/dev/null \
    | awk -v n="$2" '$3 == n { print $1, $2; found = 1; exit } END { exit !found }'
}

# up_window SESSION NAME COMMAND -> started | running. Starts NAME's window
# (the session too, when it is new) unless one already runs. A window whose
# program ended but stays open (tmux remain-on-exit) is started again in place.
up_window() {
  local session="$1" name="$2" command="$3" row
  if ! tmux has-session -t "=$session" 2>/dev/null; then
    tmux new-session -d -s "$session" -n "$name" -c "$PWD" "$command" || return 1
  elif row="$(window_row "$session" "$name")"; then
    [ "${row%% *}" = "1" ] || { echo running; return 0; }
    tmux respawn-window -k -t "${row#* }" -c "$PWD" "$command" || return 1
  else
    tmux new-window -d -t "=$session:" -n "$name" -c "$PWD" "$command" || return 1
  fi
  echo started
}

cmd_up() {
  local target="${1:-}"
  if [ $# -ne 1 ] || ! [[ "$target" =~ ^plan:[0-9]+$ ]]; then
    echo "crew up starts a plan's crew: the lead, then the members its Active: line names." >&2
    usage >&2; exit 1
  fi
  local pid="${target#plan:}" pfile lead
  if ! pfile="$(sprintbias_find_plan "$pid")"; then
    echo -e "${RED}✗ No plan $pid in docs/plans/${NC}" >&2; exit 1
  fi
  if ! lead="$(plan_lead "$pfile")"; then
    echo -e "${RED}✗ No lead in $CREW_DIR/. Add one first: ./sprint.sh crew add <name> \"<role>\" --lead${NC}" >&2
    exit 1
  fi
  local session lead_cmd="./sprint.sh crew $lead plan:$pid"

  # tmux only adds a window per member. Without it (or inside an AI session,
  # which takes the lead's rules itself), the lead runs here and runs every
  # member without a live session as a subagent.
  local why=""
  if ! command -v tmux >/dev/null 2>&1; then
    why="tmux is not installed"
  elif [ "$(sprintbias_ai_mode)" = "emit" ]; then
    why="this runs inside an AI session"
  fi
  if [ -n "$why" ]; then
    echo -e "${YELLOW}⚠ ${why}: ${lead} (lead) runs plan ${pid} here and runs its members as subagents.${NC}"
    [ "$why" = "tmux is not installed" ] && echo "  Suggested: install tmux for one window per member you can watch."
    exec ./sprint.sh crew "$lead" "plan:$pid"
  fi

  local state row
  session="$(up_session "$pid")"
  state="$(up_window "$session" "$lead" "$lead_cmd")" \
    || { echo -e "${RED}✗ tmux could not start ${lead}'s window${NC}" >&2; exit 1; }
  if [ "$state" = "running" ]; then echo "${lead} (lead) already runs in ${session}."
  else echo -e "${GREEN}Started ${lead} (lead) on plan ${pid} in tmux session ${session}.${NC}"; fi

  # Wait (capped) for the lead to name the members on its board.
  local wait="${CREW_UP_WAIT:-600}" poll="${CREW_UP_POLL:-5}" text
  case "$wait" in ""|*[!0-9]*) wait=600 ;; esac
  case "$poll" in ""|*[!0-9]*|0) poll=5 ;; esac
  if ! text="$(active_line "$pfile")"; then
    echo "Waiting up to ${wait}s for the Active: line on plan ${pid}'s ## Crew board. Ctrl-C stops the wait; the lead keeps running."
    local waited=0
    while ! text="$(active_line "$pfile")"; do
      if [ "$waited" -ge "$wait" ]; then
        echo -e "${YELLOW}No Active: line on plan ${pid}'s ## Crew board after ${wait}s; ${lead} runs on in ${session}.${NC}"
        echo "Watch: tmux attach -t ${session}"
        echo "Next: ./sprint.sh crew up plan:${pid} (starts the members once the board names them)"
        return 0
      fi
      if ! row="$(window_row "$session" "$lead")" || [ "${row%% *}" = "1" ]; then
        echo -e "${YELLOW}${lead}'s window ended before the board named its members.${NC}"
        echo "Next: ./sprint.sh crew up plan:${pid}"
        return 0
      fi
      sleep "$poll"; waited=$((waited + poll))
    done
  fi

  local n; local -a windows=("$lead")
  while IFS= read -r n; do
    [ -n "$n" ] && [ "$n" != "$lead" ] || continue
    if ! valid_name "$n" || [ ! -f "$(member_file "$n")" ]; then
      echo -e "${YELLOW}⚠ Active: names $n, who has no $CREW_DIR/$n.md; skipped.${NC}" >&2; continue
    fi
    state="$(up_window "$session" "$n" "./sprint.sh crew $n plan:$pid")" \
      || { echo -e "${YELLOW}⚠ tmux could not start ${n}'s window; skipped.${NC}" >&2; continue; }
    windows+=("$n")
    if [ "$state" = "running" ]; then echo "${n} already runs."; else echo "Started ${n}."; fi
  done < <(active_names "$text")
  [ "${#windows[@]}" -gt 1 ] || echo "The board's Active: line names no other member; the lead runs the rest as subagents."

  echo
  echo "Crew for plan ${pid} in tmux session ${session}, one window per member:"
  for n in "${windows[@]}"; do echo "  ${n}"; done
  echo "Inside: Ctrl-b w picks a member's window; Ctrl-b d leaves, and the crew keeps running."
  echo "Run crew up plan:${pid} again after the board's Active: line changes; running windows are left alone."
  if [ -n "${TMUX:-}" ]; then echo "Next: tmux switch-client -t ${session}"
  else echo "Next: tmux attach -t ${session}"; fi
}

# ── crew setup (builds the crew) ────────────────────────────────────────
# An AI session reads the project, settles each call from what it shows, and
# builds the smallest crew that gives every lane one owner, filling the member files.
# Shapes live in guides/crew.md (people read them too); the procedure and the
# per-provider tuning live in ai/crew-setup.md. Only the active provider's
# section is sent, so the other provider's notes cost no context.
cmd_setup() {
  local guide="docs/sprintbias/ai/crew-setup.md" tier heading
  if [ ! -f "$guide" ]; then
    echo -e "${RED}✗ Missing $guide — re-run setup.sh to restore the framework.${NC}" >&2
    exit 1
  fi
  tier="$(sprintbias_ai_tier)"
  case "$tier" in
    claude-code) heading="## Claude Code" ;;
    grok-build)  heading="## Grok Build" ;;
    *)           heading="## Other CLIs" ;;
  esac
  # Everything before the first provider heading, then that provider's section.
  local method
  method="$(awk -v h="$heading" '
    /^## (Claude Code|Grok Build|Other CLIs)$/ { inp = ($0 == h); started = 1; if (inp) print; next }
    !started || inp { print }' "$guide")"

  # No map yet: build it first with profile's method (one source in lib.sh),
  # deciding what profile would ask. An existing map is read, never rewritten;
  # an empty file (a run that stopped before writing) counts as none.
  local map_block=""
  if ! grep -q '[^[:space:]]' "$SPRINTBIAS_PROJECT_MAP" 2>/dev/null; then
    map_block="
BUILD THE PROJECT MAP FIRST. This project has no map, so write
$SPRINTBIAS_PROJECT_MAP before the crew method below, then build the crew from it.

$(sprintbias_map_scan)

Decide what profile would ask the person instead of asking: which document is
the authority when two could be, and who may deploy (default: human-owned).
Record each call as a \`- Decided: X, because Y\` line in the lead's file.

$(sprintbias_map_format "$(sprintbias_map_checked_line)")
- Write the map before any crew file; it is the one map file you create.
"
  fi

  local rules="You are setting up a SprintBias crew for this project.
$(sprintbias_orient session)
$map_block
$method

$(sprintbias_assume_rule)"
  local fast; fast="$(sprintbias_fast_rules)"
  [ -n "$fast" ] && rules="${rules}

${fast}"

  if [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
    echo -e "${DIM}Starting crew setup. When finished, type /quit to end the session.${NC}"
  fi
  local rc=0
  sprintbias_run_interactive \
    --append-system-prompt "$rules" \
    --name "crew-setup" \
    "Read the project and any existing crew, then build the crew now; this message is the go-ahead. Close with the table, your calls and the start commands." || rc=$?
  # A map this session built gets its fingerprint now that it lists its paths.
  if [ -n "$map_block" ] && [ "${SPRINTBIAS_LAST_MODE:-}" != "emit" ]; then
    sprintbias_map_stamp "$SPRINTBIAS_PROJECT_MAP" || true
  fi
  return "$rc"
}

# ── Dispatch ─────────────────────────────────────────────────────────
case "${1:-}" in
  ""|list)        cmd_list ;;
  add)            shift; cmd_add "$@" ;;
  setup)
    shift
    case "${1:-}" in -h|--help|help) usage; exit 0 ;; esac
    if [ $# -gt 0 ]; then usage >&2; exit 1; fi
    cmd_setup ;;
  up)
    shift
    case "${1:-}" in -h|--help|help) usage; exit 0 ;; esac
    sprintbias_plan_args --bare --cmd "crew up" "$@"
    cmd_up ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"} ;;
  -h|--help|help) usage ;;
  *)
    if ! valid_name "$1"; then
      lower="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
      valid_name "$lower" && echo -e "${RED}✗ Crew names are lowercase: ./sprint.sh crew $lower${NC}" >&2
      usage; exit 1
    fi
    _name="$1"; shift
    sprintbias_plan_args --bare --cmd "crew $_name" "$@"
    cmd_start "$_name" ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"} ;;
esac
exit
}
