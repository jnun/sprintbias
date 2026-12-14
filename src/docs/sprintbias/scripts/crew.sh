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
# wait_hold FILE — name a live-held doing/ task overlapping FILE once, then wait out the hold (emit stops: the agent takes other work).
wait_hold() {
  local why rid rby rpath
  read -r why rid rby rpath <<<"$(sprintbias_doing_hold "$1")"; [ -n "$why" ] || return 0
  echo "⏸ #$(task_id "$1") waits: $(sprintbias_hold_why "$why" "$rpath" "#$rid (${rby/:/: })")" >&2
  [ "$(sprintbias_ai_mode)" = emit ] && exit 1
  while sprintbias_doing_hold "$1" >/dev/null; do sleep "${CREW_HOLD_POLL:-5}"; done
}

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
      [ "$lead" = "yes" ] || work_line="${work_line} Take each task routed to you (**Crew**: ${name}) once its **Depends on** tasks are all in review/ or done/ (./sprint.sh plan check $pid names what each one waits on); you need no word from the lead. ./sprint.sh crew shows what you hold. The plan's tasks with no **Crew** are work's: ./sprint.sh work plan:$pid builds them."
      if [ "$lead" = "yes" ]; then
        assign_plan "$pfile" "$name"
        grep -q '^## Crew' "$pfile" && echo -e "${DIM}▸ Resuming plan ${pid} from its ## Crew section${NC}"
        # Older leads kept their state in docs/tmp; fold it into the plan once.
        local old_progress="docs/tmp/plan-${pid}-progress.md" start_line=""
        [ -f "$old_progress" ] && start_line="
- ${old_progress} is an older lead's state: fold what it holds into the plan's ## Crew section, then delete it."
        [ "$(sprintbias_plan_state "$pfile")" = backlog ] \
          && start_line="${start_line}
- The plan reads backlog: every member is still in backlog/. Run ./sprint.sh plan start $pid first: it gates the members into next/."
        plan_block="Plan $pid is assigned to you. Route its power tasks, then hand the rest to work:${start_line}
- At start, all at once: set **Crew** on every plan $pid task that needs a member's power (a step only one member may run, such as a migration, a deploy, production or a device), each to that member. Each member takes its tasks once their Depends on are in review/ or done/, with no word from you.
- Then start work on the rest, in the background: SPRINTBIAS_MODE=exec ./sprint.sh work plan:$pid </dev/null. It builds every plan task with no **Crew**, leaves each routed task to its member, and starts a task waiting on a routed one once that lands in review/. Its hold, landing check and Cost line cover the plan.
- Mark each task built on another's landing on the board \"built on #N (in review)\", so a rejection of #N traces to everything it affects.
- A stuck member (waiting on an answer, a resource or another lane) hands what it needs to that lane's owner (or you).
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
      self="$tfile"; wait_hold "$tfile" ;;
  esac

  # Context handoff: on Claude Code the shared --handoff hook (lib.sh) hands
  # the session one note past its mark (sprintbias_handoff_mark: half the
  # crew model's window, or CREW_HANDOFF_TOKENS when set). Elsewhere the
  # session judges its own context. Either way it hands off in place: it
  # writes what the next session needs and names the command that starts it.
  local model; model="$(sprintbias_tier_model CREW)"
  local limit src
  IFS=$'\t' read -r limit src <<<"$(sprintbias_handoff_mark "$model")"
  local when_full="when about half your context window is used (half still free)"
  if [ "${limit:-0}" -gt 0 ] && [ "$(sprintbias_ai_mode)" = exec ] && sprintbias_handoff_counted; then
    when_full="when a SprintBias context handoff note arrives in your context or about half your context window is used, whichever comes first"
  fi
  local restart="./sprint.sh crew ${name}${target:+ ${target}}"

  # Rules 2 and 3: steady keeps holds and lanes firm; fast lets a member take
  # over a stalled hold and treats May touch as a routing preference.
  # The lead is the authority a member's takeover waits on, so a fast lead
  # takes over by its own line (lead_build below) instead.
  local hold_rules take_held="To take a held task, message the holder or the lead first. Take it only when the lead confirms the holder has stalled, or when ./sprint.sh crew shows neither the holder nor the lead running. Then"
  [ "$lead" = "yes" ] && take_held="You take one over only as your build line below says; then"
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
  if [ "$lead" != "yes" ] || sprintbias_fast_on; then
    rules="${rules}
${hold_rules}
4. Land the normal way: fill its ## Completed section, prove the task with ./sprint.sh proof <id> \"<targeted test command>\" (a pass writes its proof line), move it to review/, and report the landing (task id and proof line) to the lead by message, or on the plan's ## Crew board when your CLI cannot message. Then start your next task; when stuck, tell the lead and the owner what you need and take your next.
5. A shared runtime resource (the iOS Simulator and its build folder, a dev database, a server port) serves one test run at a time: before you run against it, check that no other run is using it (for the Simulator, pgrep xcodebuild) and wait for that run to finish."
    # A lead hands off by its own steps (below).
    [ "$lead" = "yes" ] || rules="${rules}
6. Stay fresh: ${when_full}, stop at a safe point. Land the task if it is done; otherwise write what the next worker needs under its ## Notes (done so far, the next step, open calls) and leave it in doing/ with your **Crew**. Then end: tell the person in one line to run ${restart}."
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

  local steps="hand off as crew rule 6 says: stop at a safe point, land the task if it is done or write what the next worker needs under its ## Notes, then tell the person in one line to run ${restart}"
  if [ "$lead" = "yes" ]; then
    local close_plan="<N>"
    case "$target" in plan:*) close_plan="${target#plan:}" ;; esac
    steps="finish your current step, then hand off as your lead rules say: rewrite ### Lead notes, tell the members, then tell the person in one line to run ${restart}"
    local lead_build="- Leave product code to the members. You plan, route, unblock and check work in review."
    sprintbias_fast_on && lead_build="- You plan, route, unblock and check work in review, and you build too: take a task yourself when a lane is idle, and take over a held task only once ./sprint.sh crew shows its member not running."
    rules="${rules}

You are this crew's lead. Like a coxswain, you keep everyone rowing in time:
- Hold the central idea of how the plan gets solved. Keep it in the plan file under ## Crew (after ## Member tasks): the approach in a few lines, an Active: line naming only the members with a routed task or a job that needs its own live session (./sprint.sh crew up plan:N opens them; work runs the rest), then one line per member: name, task now, task next, state. Members write landings and takeovers there too: re-read the file right before each edit and change only your lines.
- ## Crew is your whole state, so a fresh lead catches up from it alone: read it first, its ### Lead notes included (### Orcha notes on an older board), and resume from Next. Rewrite it after each landing and each routing: beside the member lines keep Done (task, the member or work run that built it, proof line), Next (what each pending landing releases) and Open calls.
- Decide and record like every agent, by the finishing rule above. Ask the human only goal questions.
- Route a task by setting its **Crew** field to the member whose power it needs; the member takes it once its Depends on land. A lane is a kind of work: the member's May touch covers what the task changes; a step only one member may run (a migration, a deploy) sends the task to that member.
- A task with **Owner**: human is the person's work (a store listing, a production switch, an approval): route it to no one, and list it on the board with its close command, ./sprint.sh ship --accept <id>. It holds no member: a task that needs it builds to the assumption it happens, unless it carries a **Safety hold** line.
- A task no lane covers goes to the member whose lane is closest: widen that member's May touch to cover it and record a - Decided: line on the board. Add a member (./sprint.sh crew add <name> \"<role>\") only for a new kind of work or a new power (a codebase, production, the database).
- A member whose Job is a pass over work in review (stress, security, UI and UX) gets each landing in its lanes before plan close; the fix tasks it files go back to the builder.
- Stay light and hand off early: work runs fastest and cheapest while most of the context window is free, so read state from the files when you need it instead of holding it. Hand off ${when_full}, or once your context has been compacted:
  1. Brain dump: rewrite ### Lead notes (the last part of ## Crew) with everything in your context a new lead would need and could not read from the files: why each routing call was made, what each member is doing and how far it got, problems seen and how they were handled, what to check next, anything surprising. Keep each line the next lead still needs; drop what the files now show (work in review, settled calls).
  2. Tell each member in its own terminal that a new lead is coming online and to report landings on the ## Crew board meanwhile. A running work plan:${close_plan} run carries on by itself.
  3. End: tell the person in one line to run ${restart}. The fresh lead starts in this terminal or tmux window and resumes from ## Crew.
- Starting on a plan whose ## Crew board is filled in, you take over from the last lead: read it, message each member in its own terminal that you lead now, start work plan:${close_plan} as above unless one already runs (a second run stops and names the live one), and continue from Next.
${lead_build}
- Plan close: when ./sprint.sh plan check ${close_plan} reads review, make sure the plan's test task passed (./sprint.sh ship plan:${close_plan} </dev/null runs it when its pass is missing or stale, sends each failure to the fix pass as a fix task on the member that owns it, and with no answer moves nothing). Route each fix task to the member who built the original, and run ship plan:${close_plan} again once they land, as many rounds as green takes. When green, open the plan's human test (the **Owner**: human task listed last in the plan) and arrange its ## Signoff (human) as one walkthrough: rewrite **Before you start.** with the real setup (projects, devices, accounts, data), and regroup and order the bold numbered steps in the order a person meets them, each setting up the next. Move whole check lines only: keep each check's exact text and its #ID tag, because each refresh matches check lines by text and the #ID names the task each check came from. Then list for the human, first, every - Consequence: line in the plan file and its member tasks, each with its file, then the crew's calls (each - Decided: line; ./sprint.sh newtask \"<the change you want>\" changes one), and hand the human the close steps ./sprint.sh plan check ${close_plan} prints (run the human test, do any person-only task, read the calls), ending in one sign-off: ./sprint.sh ship plan:${close_plan}. That approval is the human's; never answer it."
    [ -n "$plan_block" ] && rules="${rules}

${plan_block}"
  fi

  local -a model_args=()
  [ -n "$model" ] && model_args=(--model "$model")

  if [ "$(sprintbias_ai_mode)" = "exec" ] && sprintbias_interactive_ok; then
    echo -e "${DIM}Starting ${name}. When finished, type /quit to end the session.${NC}"
  fi

  # No --tools list: a crew member needs the full toolset, including whatever
  # the CLI offers for messaging other sessions.
  sprintbias_run_interactive \
    --append-system-prompt "$rules" \
    ${model_args[@]+"${model_args[@]}"} \
    --handoff "$steps" \
    --name "$name" \
    "Read your member file and your work. Tell me in one or two lines who you are and what you are starting, then start it now; this message is the go-ahead." || true
  # Emit mode printed a prompt for the agent already running; it reads no footer.
  if [ "$(sprintbias_ai_mode)" = "exec" ]; then
    echo "${name}'s session ended."
    echo "Next: ${restart} to resume, or ./sprint.sh crew to see who holds what."
  fi
  return 0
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
  # which takes the lead's rules itself), the lead runs here; each Active
  # member opens in its own terminal and work plan:N builds the rest.
  local why=""
  if ! command -v tmux >/dev/null 2>&1; then
    why="tmux is not installed"
  elif [ "$(sprintbias_ai_mode)" = "emit" ]; then
    why="this runs inside an AI session"
  fi
  if [ -n "$why" ]; then
    echo -e "${YELLOW}⚠ ${why}: ${lead} (lead) runs plan ${pid} here; open each member its Active: line names in its own terminal: ./sprint.sh crew <name> plan:${pid}${NC}"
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
  [ "${#windows[@]}" -gt 1 ] || echo "The board's Active: line names no other member; work plan:${pid} builds the rest."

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
