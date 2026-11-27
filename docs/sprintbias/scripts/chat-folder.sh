#!/usr/bin/env bash
# shellcheck disable=SC2207
set -euo pipefail

# chat-folder.sh — Express one-at-a-time sweep of a single stage folder
# (blocked/, next/, or backlog/). Reached via `./sprint.sh chat <stage>` —
# chat.sh's dispatcher validates the stage name and routes here. This is the
# THIRD case of chat's grammar, completing `chat [target]`:
#   chat            → walk the whole sprint's structural health (chat-sprint.sh)
#   chat <id>       → chat one task through (chat.sh)
#   chat <folder>   → this: a fast verdict-first sweep of one stage folder
#
# It absorbs the retired `triage` verb: auto-assess each task, you decide per
# task (commit-to-sprint/define/kill/skip/quit), moving briskly through the queue.
# Commit-to-sprint ([w] from backlog/ or blocked/) always runs the shared
# workability gate before next/ — never a raw promote.
#
# TWO-TIER by model to keep triage's fast tempo: the per-task verdict runs on
# the cheap TRIAGE model (single-shot card: STATUS, alignment, relevance,
# solves, impact, workable, recommendation), fetched one card ahead in the
# background while the person reads the current card; only
# escalating a task to "define it" hands it to chat.sh, whose full conversation
# runs on the strongest TALK model. Fast cheap sort by default, full depth only
# where you ask for it.
#
# Dependency resolution is INTRINSIC to chat and runs on every file the sweep
# analyzes, exactly as it does for `chat <id>` and the no-arg walk: whenever a
# swept task's `Depends on` points into blocked/, the sweep lifts and defines
# that dependency (via the shared sprintbias_next_blocked_resolution helper and
# chat's own fresh-context chain) so the dependent task can actually be worked.
# The folder argument only selects WHICH files are swept.  See: help chat

# ── Config ───────────────────────────────────────────────────────────
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
# Promote into next/ only via the shared gate (never raw mv).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

# sprintbias_run_bounded_dots SECS CMD [ARGS…] — sprintbias_run_bounded with a
# fresh mark and a progress ticker, so a long headless AI call never looks
# hung. Dots go to /dev/tty (or stderr) so they stay visible under
# out=$(sprintbias_run_bounded_dots …). CMD's stdout is captured (in PF_DIR,
# the sweep's temp folder, when set) and replayed on this call's stdout when
# it finishes, so callers parse the real result; its stderr is dropped. The ticker is a loop in this call, so the dots pace
# with the watched run.
sprintbias_run_bounded_dots() {
    local secs="$1"; shift
    local tmp pid ret n=0 out
    # This call owns the ticker: a provider heartbeat nested in "$@" skips.
    local _SPRINTBIAS_HEARTBEAT_ON=1
    tmp=$(mktemp "${PF_DIR:-${TMPDIR:-/tmp}}/sprintbias-wait.XXXXXX") || return 1
    sprintbias_run_bounded "$secs" - "$@" >"$tmp" 2>/dev/null &
    pid=$!
    out=/dev/tty
    { true >"$out"; } 2>/dev/null || out=/dev/stderr
    while kill -0 "$pid" 2>/dev/null; do
        printf '.' >"$out" 2>/dev/null || true
        n=$((n + 1))
        [ $((n % 48)) -eq 0 ] && { printf '\n' >"$out" 2>/dev/null || true; }
        sleep 1
    done
    wait "$pid" 2>/dev/null
    ret=$?
    [ "$n" -gt 0 ] && { printf '\n' >"$out" 2>/dev/null || true; }
    cat "$tmp"
    rm -f "$tmp"
    return "$ret"
}

# sprintbias_has_orcha -> true when a member file in docs/crew/ is the orcha.
sprintbias_has_orcha() {
    local f
    for f in docs/crew/*.md; do
        [ -f "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        sprintbias_is_orcha "$f" && return 0
    done
    return 1
}

STAGE="${1:-}"
case "$STAGE" in
  blocked|next|backlog) : ;;
  *)
    echo "Usage: chat <folder>   (folder must be one of: blocked, next, backlog)"
    exit 1 ;;
esac
DIR="docs/tasks/$STAGE"

# Colours (RED/YELLOW/BLUE/CYAN/DIM/BOLD/NC) come from lib.sh.
timeout_sec=120
# The per-task verdict is a single-shot classification (three lines out). Cap
# turns so a misbehaving model can't burn a long session before the wall-clock
# timeout fires — same guard triage/define/split use.
MAX_TURNS=15
AI_MODE="$(sprintbias_ai_mode)"

# Cheap model for the fast verdict pass (as the old triage did). The deep
# "define it" path shells to chat.sh, which picks the strong TALK model itself.
# Coerce foreign pins; empty → provider strong default (grok-4.5 / opus).
_triage_model="$(sprintbias_tier_model TRIAGE)"
_model_args=()
[ -n "$_triage_model" ] && _model_args=(--model "$_triage_model")

# One-ahead prefetch: the next card's verdict runs silently in the background
# while the person reads this one. Its files live in PF_DIR; the EXIT trap (hit
# by [q], Ctrl-C and the end of the sweep alike) stops it and removes them.
PF_DIR=""
pf_pid=""
pf_file=""
pf_sum=""

stop_prefetch() {
  if [ -n "$pf_pid" ]; then
    { sprintbias_kill_tree "$pf_pid"; wait "$pf_pid" 2>/dev/null; } 2>/dev/null || true
  fi
  pf_pid=""; pf_file=""; pf_sum=""
  [ -n "$PF_DIR" ] && rm -f "$PF_DIR/verdict" "$PF_DIR/rc" 2>/dev/null
  return 0
}

# The cleanup ignores further signals: a lost terminal can send HUP twice.
# It writes nowhere, and drains what a write to a lost terminal left in the
# shell's output buffer (echo -n to /dev/null), because bash 3.2 replays that
# text into every later $(echo …) and stop_prefetch's process walk never ends.
trap 'trap "" HUP INT TERM; exec >/dev/null 2>&1; echo -n; stop_prefetch; [ -n "$PF_DIR" ] && rm -rf "$PF_DIR"' EXIT
trap 'echo ""; echo "Sweep interrupted."; exit 130' INT TERM
# A lost terminal (window closed) sends HUP: exit through the EXIT cleanup.
trap 'exit 129' HUP

# ── Collect tasks in this folder, numerically ─────────────────────────
all_files=()
if [ -d "$DIR" ]; then
  IFS=$'\n' all_files=($(
    find "$DIR" -maxdepth 1 -type f -name '*.md' -exec basename {} \; \
      | awk -F- '/^[0-9]+-/ { print $0 }' \
      | sort -t- -k1,1n \
      | sed "s|^|$DIR/|"
  )) || true
  unset IFS
fi

total=${#all_files[@]}
if [ "$total" -eq 0 ]; then
  echo "▸ Sweep $STAGE/"
  echo "  $DIR/ is empty — nothing to walk."
  exit 0
fi

echo -e "${CYAN}=== Sweep $STAGE/: $total task(s), one at a time ===${NC}"

# ── Shared dependency-resolution block ────────────
# Written once in lib.sh so the no-arg sprint walk, `chat <id>`, and this folder
# sweep all resolve a dependency that points into blocked/ identically.
NEXT_BLOCKED_RESOLUTION="$(sprintbias_next_blocked_resolution)"

# ── The card: one shape for exec and emit (doc-style.md → Terminal Cards) ──
# Created and its age are shell facts (read_created); the model judges the rest.
CARD_FIELDS="ALIGNMENT: <a whole number 1-10: how closely the task still matches the code; 10 = its paths, names and assumptions all hold, 1 = almost none do>
RELEVANCE: <RELEVANT or OUTDATED>
SOLVES: <one sentence: what the task does or fixes>
IMPACT: <one sentence: what landing it changes today, naming the files or behavior it touches>
WORKABLE: <WORKABLE, or NEEDS UPDATE: the one thing to change before it can be worked>"

CARD_RULES="- OUTDATED: the work is already done, the problem is not real in the code, or another task or decision superseded it. A task that is still relevant but drifted is RELEVANT with NEEDS UPDATE.
- Judge alignment and OUTDATED against these sources: the code the task names (read it); $SPRINTBIAS_PROJECT_MAP when present; and the '- Decided:' lines in docs/tasks/review/ and docs/tasks/done/ that touch the same files. Search those lines (grep -rn -- '- Decided:' docs/tasks/review docs/tasks/done, then keep the ones naming the task's files); do not load those folders whole. A task that would undo a settled Decided call reads OUTDATED or NEEDS UPDATE and names the call."

CARD_SUGGEST="Mark one key (suggested): STATUS COMPLETE on backlog/ or blocked/ suggests [w] (the gate files it to review/); otherwise OUTDATED suggests [k], NEEDS UPDATE suggests [d], and WORKABLE suggests [w]."

# record_decided FILE RECOMMENDATION -> when the sweep decided an open choice
# ('- Decided: X, because Y' in its RECOMMENDATION), write that line at the end
# of the task's ## Notes, so the call is in the file before [w] gates it.
record_decided() {
  python3 - "$1" "$2" <<'PY_DECIDED' || true
import re, sys
path, rec = sys.argv[1], sys.argv[2]
m = re.search(r"Decided:\s*(.+?,\s*because\s+.+?)['\u2019`]?(?:\s+to record\b.*)?\.?\s*$", rec)
if not m:
    sys.exit(0)
line = "- Decided: " + m.group(1).strip().rstrip(".")
text = open(path, encoding="utf-8").read()
if line in text:
    sys.exit(0)
nm = re.search(r"(?m)^## Notes\s*$", text)
if nm:
    nxt = re.search(r"(?m)^## ", text[nm.end():])
    at = nm.end() + nxt.start() if nxt else len(text)
    text = text[:at].rstrip() + "\n" + line + "\n\n" + text[at:].lstrip("\n")
else:
    q = list(re.finditer(r"(?m)^## Questions\s*$", text))
    at = q[-1].start() if q else len(text)
    text = text[:at].rstrip() + "\n\n## Notes\n\n" + line + "\n\n" + text[at:]
open(path, "w", encoding="utf-8").write(text.rstrip("\n") + "\n")
print("  ▸ Recorded in ## Notes: " + line)
PY_DECIDED
}

# blocked_deps FILE -> space-separated dependency ids that currently sit in
# blocked/ (work that cannot start yet). The dependent is on hold until
# those resolve; the sweep lifts them via the shared resolution above.
blocked_deps() {
  local file="$1" u out=""
  for u in $(sprintbias_unmet_deps "$file"); do
    if sprintbias_find_task "$u" docs/tasks/blocked >/dev/null 2>&1; then
      out="$out $u"
    fi
  done
  printf '%s' "${out# }"
}

# ── Plans: [p] files a task into a plan; the sweep never starts one ───
# open_plans -> plan files, lowest id first, that still have work: no members,
# or a member outside done/ (a member id with no task file counts as not done).
open_plans() {
  local f id st open
  for f in "$SPRINTBIAS_PLANS_DIR"/[0-9]*-*.md; do
    [ -f "$f" ] || continue
    open=1
    for id in $(sprintbias_plan_member_ids "$f"); do
      open=1
      st="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
      [ "$st" = "done" ] || break
      open=0
    done
    if [ "$open" -eq 1 ]; then printf '%s\t%s\n' "$(sprintbias_plan_file_id "$f")" "$f"; fi
  done | sort -n | cut -f2
}

plan_status() { local s; s="$(sprintbias_meta_value "$1" Status | tr -d '[:space:]')"; printf '%s' "${s:-?}"; }
plan_name() { task_title "$1" | sed 's/^Plan [0-9]*: *//'; }

# plan_list -> one line per open plan, "N  title  STATUS", then "n  new plan".
plan_list() {
  local f
  for f in $(open_plans); do
    printf '    %s  %s  %s\n' "$(sprintbias_plan_file_id "$f")" "$(plan_name "$f")" "$(plan_status "$f")"
  done
  echo "    n  new plan"
}

# plan_next PLAN_FILE -> the full next command for a plan the sweep touched.
plan_next() {
  local pid; pid="$(sprintbias_plan_file_id "$1")"
  if [ "$(plan_status "$1")" = "STARTED" ]; then
    # A re-run on **Status:** STARTED gates the members still in backlog/, the new one too.
    printf './sprint.sh plan start %s' "$pid"
  elif sprintbias_has_orcha; then
    printf './sprint.sh plan think %s, then ./sprint.sh crew up plan:%s' "$pid" "$pid"
  else
    printf './sprint.sh plan think %s, then ./sprint.sh plan start %s' "$pid" "$pid"
  fi
}

# ── Emit mode: hand the whole sweep to the surrounding agent ──────────
# The agent IS the model here, so there is no separate cheap/strong split to
# make — instead the tempo is a prompt contract: fast verdict first, go deep
# ONLY on request. Dependency resolution rides along on every file.
if [ "$AI_MODE" = "emit" ]; then
  _file_list=$(printf '%s\n' "${all_files[@]}")
  _plan_list="$(plan_list)"
  if sprintbias_has_orcha; then _after_think="./sprint.sh crew up plan:<N> (a docs/crew/ member is the orcha)"
  else _after_think="./sprint.sh plan start <N>"; fi
  sprintbias_run -p "You are sweeping the $STAGE/ task folder with the developer, one task at a time — a fast verdict-first sort, NOT a full conversation on every file. Rip through the queue; go deep only where asked.

$(sprintbias_orient)

Tasks to sweep, in order:
$_file_list

For EACH task in order:
1. Read the task file and do a QUICK check of the current codebase — a fast size-up, not a deep review.
2. Show the task as one card, in this order (keep it tight; this is the cheap sort pass):
   [n/total] task name ($STAGE/)
   Created YYYY-MM-DD (N days), alignment N/10, RELEVANT or OUTDATED   (Created from the task header; age in days to today; 'Created ?' when missing, malformed or in the future)
   Solves: <one sentence>
   Impact: <one sentence>
   WORKABLE, or NEEDS UPDATE: <the one thing to change>
   Status: COMPLETE/BLOCKED/UNDEFINED/READY/STALE
   <one-sentence recommendation>
   the [w]/[d]/[p]/[k]/[s]/[q] keys, one marked (suggested)
   A value you cannot judge prints '?' (alignment ?/10, Solves: ?), never an empty line.
   The card's model fields mean:
$CARD_FIELDS
$CARD_RULES
   $CARD_SUGGEST
   COMPLETE = work already in the codebase (not 'file is in done/').
   READY = clear enough to work. Open **Depends on** alone is NOT blocked — the task is dependent (on hold); work holds ordered tasks until deps finish.
   BLOCKED = THIS task cannot start: no reasonable reading of it. Access or credentials only the person holds is not BLOCKED: build to a stub and file the person's step as an **Owner**: human task. An open choice with a reasonable pick is not BLOCKED: decide it, record it in the task's ## Notes as '- Decided: X, because Y', and carry on. UNDEFINED = too thin to act on yet. Never mark BLOCKED only because another task is still open.
   For a BLOCKED task, name the next step: ./sprint.sh chat <id>.
3. Offer the developer the choice:
   [w] work it   — depends on stage:
                   next/ → start it (git mv next/ → doing/)
                   blocked|backlog → COMMIT TO SPRINT via the shared gate only:
                     bash docs/sprintbias/scripts/promote-to-sprint.sh <file>
                     That runs the workability gate: READY → next/, BLOCKED → blocked/
                     (reason in file), COMPLETE → review/. NEVER raw git mv into next/.
   [d] define it — go DEEP: run './sprint.sh chat <id>' so the full chat conversation (strongest model) refines the task and closes the loop. This is the only step that escalates past the fast verdict.
   [p] add to plan — file the task into a plan; it stays in its folder. Show the open plans, one line each, then 'n  new plan':
$_plan_list
                   A number adds it to that plan with exactly this shell line (never hand-edit a member list):
                     bash -c 'source docs/sprintbias/lib.sh && sprintbias_plan_add_member \"\$(sprintbias_find_plan <N>)\" <id>'
                   It refuses a task already in a plan and says which; report that and move on.
                   n asks for a name, refuses a task already in a plan the same way, then runs: ./sprint.sh newplan \"<name>\" <id>
                   An empty answer, an empty name or a number not in the list cancels with nothing written; a failed newplan: show its error and move on.
                   Never edit a plan's **Status:** line and never run plan start: the sweep files tasks, the person starts plans.
                   After a [d] session on a task, offer [p] for it before moving on.
   [k] kill it   — delete after confirming: git rm -f PATH || rm -f PATH
   [s] skip      — leave it where it is
   [q] quit      — stop the sweep
4. Act on the choice within the task pipeline. Entry into next/ is ONLY via promote-to-sprint.sh (gate). Other moves: git mv SRC DEST || mv SRC DEST. Always delete with: git rm -f PATH || rm -f PATH. Then continue to the next task.

DEPENDENCY RESOLUTION — only when a dep sits in blocked/ (cannot start yet), not for ordinary open deps:
When a swept task's '**Depends on**:' names a task that currently sits in blocked/, that dependency cannot start yet and must be resolved before the dependent can run. Resolve it per the shared rule below. A dep that is merely still in backlog/next/doing is normal ordering — the dependent is on hold, not BLOCKED; do not force a define on the dependent.

$NEXT_BLOCKED_RESOLUTION

Recording calls:
$(sprintbias_consequence_rule)

END SUMMARY: the counts, then each plan [p] touched, listed once, with its member count and its next command in full: a plan with **Status:** STARTED reads ./sprint.sh plan start <N> (the re-run gates the new member); any other plan reads ./sprint.sh plan think <N>, then $_after_think.

Be concise and move briskly. One task at a time; wait for the developer between tasks." \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "Read,Edit,Write,Bash,Grep,Glob"
  exit 0
fi

# ── Exec mode: interactive loop ──────────────────────────────────────
worked=0
defined=0
killed=0
skipped=0
planned=0
touched=" "   # plan ids [p] wrote to, in order, each once

# add_to_plan ID -> the [p] flow: list the open plans, read one key, and file
# task ID into the chosen plan (sprintbias_plan_add_member) or a new one
# (newplan). An empty answer, an empty name or an unlisted answer cancels with
# nothing written. Never touches a plan's **Status:** line.
add_to_plan() {
  local id="$1" ans name f p out in pid
  echo ""
  echo "  Add #$id to plan:"
  plan_list
  printf "  Plan (Enter cancels): "
  read -r ans </dev/tty 2>/dev/null || ans=""
  ans="$(printf '%s' "$ans" | tr -d '[:space:]')"
  case "$ans" in
    "")
      echo -e "  ${DIM}-> Cancelled, nothing written${NC}"; return 0 ;;
    n|N)
      in="$(sprintbias_primary_plan_of "$id")"
      if [ -n "$in" ]; then
        echo -e "  ${YELLOW}Task $id is already in plan $in ($(sprintbias_find_plan "$in" || true)); move it by editing the plan files.${NC}"
        return 0
      fi
      printf "  New plan name (Enter cancels): "
      read -r name </dev/tty 2>/dev/null || name=""
      if [ -z "${name//[[:space:]]/}" ]; then
        echo -e "  ${DIM}-> Cancelled, nothing written${NC}"; return 0
      fi
      if out="$(./sprint.sh newplan "$name" "$id" 2>&1)"; then
        pid="$(sprintbias_primary_plan_of "$id")"
      else
        pid=""
      fi
      if [ -z "$pid" ]; then
        echo -e "  ${RED}newplan failed:${NC}"
        printf '%s\n' "$out" | sed 's/^/    /'
        return 0
      fi ;;
    *)
      f=""
      if [[ "$ans" =~ ^[0-9]+$ ]]; then
        # Leading zeros stripped as a string: $((10#...)) wraps an oversized id.
        ans="${ans#"${ans%%[!0]*}"}"; ans="${ans:-0}"
        for p in $(open_plans); do
          if [ "$(sprintbias_plan_file_id "$p")" = "$ans" ]; then f="$p"; fi
        done
      fi
      if [ -z "$f" ]; then
        echo -e "  ${DIM}-> $ans is not a plan in the list; nothing written${NC}"; return 0
      fi
      if ! out="$(sprintbias_plan_add_member "$f" "$id" 2>&1)"; then
        echo -e "  ${YELLOW}$out${NC}"; return 0
      fi
      pid="$(sprintbias_plan_file_id "$f")" ;;
  esac
  case "$touched" in *" $pid "*) ;; *) touched="$touched$pid " ;; esac
  planned=$((planned + 1))
  echo -e "  ${CYAN}-> Added #$id to plan $pid: $(plan_name "$(sprintbias_find_plan "$pid")")${NC}"
}

mkdir -p docs/tasks/next docs/tasks/doing docs/tasks/review

# verdict_prompt FILE -> the single-shot card prompt for one task.
verdict_prompt() {
  printf '%s' "You are sweeping a task file from $STAGE/.

$(sprintbias_orient)
Read the task file at: $1

Then do a quick check of the current codebase to assess the task's status.

Output EXACTLY these lines in this format:

STATUS: <one of: COMPLETE, BLOCKED, UNDEFINED, READY, STALE>
$CARD_FIELDS
RECOMMENDATION: <one sentence telling the user what to do with it>

Status definitions:
- COMPLETE: Work has already been completed on this task (already present in the codebase). Not the same as the done/ folder — the file may still sit in $STAGE/ until the developer moves it.
- BLOCKED: THIS task cannot start — no reasonable reading of it. Missing access is built to a stub, not BLOCKED. An open **Depends on** line alone is NOT blocked — that is dependent/on hold.
- UNDEFINED: Too thin to act on yet — lacks a clear problem statement or actionable success criteria (prefer UNDEFINED for thin writing; BLOCKED only when the task cannot start).
- An open choice, open question or contradiction with a reasonable pick is NOT blocked: decide it and say READY, with the RECOMMENDATION naming the pick as '- Decided: X, because Y' to record in the task's ## Notes.
- READY: The task is well-defined, relevant, and ready to be worked. Unfinished prerequisites listed under **Depends on** mean the task is dependent (on hold) — normal pipeline ordering; ./sprint.sh work holds it until those deps finish. Still say READY (not BLOCKED).
- STALE: The task is not wrong but feels low-priority or superseded by other work

Card fields:
$CARD_RULES

Rules:
- Be conservative: if in doubt, say READY
- NEVER choose BLOCKED or UNDEFINED only because **Depends on** names another open task
- Keep SOLVES, IMPACT and RECOMMENDATION each to ONE sentence
- Do not output anything else"
}

# sweep_dir -> make PF_DIR, the sweep's temp folder, once. Every temp file the
# sweep writes lives in it, so the EXIT cleanup removes them all, even when a
# closed window kills a verdict fetch mid-run.
sweep_dir() {
  [ -n "$PF_DIR" ] && return 0
  PF_DIR="$(mktemp -d "${TMPDIR:-/tmp}/sprintbias-sweep.XXXXXX")" || { PF_DIR=""; return 1; }
}

# start_prefetch FILE -> fetch FILE's verdict in the background into PF_DIR,
# silently: no dots, no banner, stdin and output off the terminal (a nested
# [d] session may own it). sprintbias_run_bounded, not _dots, which writes the tty.
start_prefetch() {
  stop_prefetch
  [ -f "$1" ] || return 0
  sweep_dir || return 0
  pf_file="$1"
  pf_sum="$(cksum <"$1")"
  (
    _SPRINTBIAS_HEARTBEAT_ON=1
    _SPRINTBIAS_PROVIDER_ANNOUNCED=1
    rc=0
    sprintbias_run_bounded "$timeout_sec" - sprintbias_run -p "$(verdict_prompt "$pf_file")" \
      ${_model_args[@]+"${_model_args[@]}"} --max-turns "$MAX_TURNS" --skip-permissions \
      >"$PF_DIR/verdict" 2>/dev/null || rc=$?
    echo "$rc" >"$PF_DIR/rc"
  ) </dev/null >/dev/null 2>&1 &
  pf_pid=$!
}

# take_prefetch FILE -> set $verdict from the prefetch and return 0 when it is
# FILE's, finished cleanly, and FILE is unchanged since it started ([d] on the
# card before can rewrite this one). Otherwise return 1: fetch in the foreground.
take_prefetch() {
  local ok=1
  if [ -n "$pf_pid" ] && [ "$pf_file" = "$1" ]; then
    if kill -0 "$pf_pid" 2>/dev/null; then
      echo ""
      echo -e "${DIM}[$idx/$total] $taskname — thinking, wait just a minute…${NC}"
    fi
    wait "$pf_pid" 2>/dev/null || true
    if [ "$(cat "$PF_DIR/rc" 2>/dev/null)" = "0" ] && [ -s "$PF_DIR/verdict" ] \
       && [ "$(cksum <"$1")" = "$pf_sum" ]; then
      verdict="$(cat "$PF_DIR/verdict")"
      ok=0
    fi
  fi
  stop_prefetch
  return "$ok"
}

# read_created FILE -> "Created YYYY-MM-DD (N days)" from the header; a missing,
# malformed or future date reads "Created ?" (a shell fact, never a model guess).
read_created() {
  python3 - "$1" <<'PY_CREATED' 2>/dev/null || echo "Created ?"
import datetime, re, sys
head = open(sys.argv[1], encoding="utf-8", errors="replace").read(4000)
m = re.search(r"(?mi)^\s*\*\*Created(?:\*\*\s*:|:\*\*)\s*(\d{4}-\d{2}-\d{2})\s*$", head)
try:
    d = datetime.datetime.strptime(m.group(1), "%Y-%m-%d").date() if m else None
except ValueError:
    d = None
age = (datetime.date.today() - d).days if d else -1
print("Created %s (%d day%s)" % (d, age, "" if age == 1 else "s") if age >= 0 else "Created ?")
PY_CREATED
}

# card_field NAME -> NAME's value from $verdict (tolerates bold, indent and a
# leading '- ' bullet).
card_field() {
  printf '%s\n' "$verdict" | tr -d '\r' \
    | sed -n "s/^[[:space:]*-]*$1[*]*:[*]*[[:space:]]*//p" | head -1 | sed 's/[[:space:]*]*$//' || true
}

for i in "${!all_files[@]}"; do
  file="${all_files[$i]}"
  idx=$((i + 1))

  # A prior define action may have moved the file out of this folder.
  if [ ! -f "$file" ]; then
    echo -e "\n${DIM}[$idx/$total] (moved or deleted, skipping)${NC}"
    continue
  fi

  taskname=$(basename "$file")

  # ── Fast verdict — cheap TRIAGE model, single shot, one card ahead ─
  verdict=""
  _have=0
  take_prefetch "$file" && _have=1
  # The next card's verdict fetches while this one is fetched and read.
  if [ "$idx" -lt "$total" ]; then
    start_prefetch "${all_files[$idx]}"
  fi
  if [ "$_have" -eq 0 ]; then
    # Headless one-shot can take a while with no CLI output until it returns.
    echo ""
    echo -e "${DIM}[$idx/$total] $taskname — thinking, wait just a minute…${NC}"
    sweep_dir || true
    verdict=$(sprintbias_run_bounded_dots "$timeout_sec" sprintbias_run -p "$(verdict_prompt "$file")" \
      ${_model_args[@]+"${_model_args[@]}"} --max-turns "$MAX_TURNS" --skip-permissions) || true
  fi

  status=$(card_field STATUS | grep -oE '^(COMPLETE|DONE|BLOCKED|UNDEFINED|READY|STALE)' | head -1 || true)
  if [ -z "$status" ]; then
    # A bare status word, outside the card's free-text fields (a SOLVES line
    # that says "marks a task COMPLETE" is not a status).
    status=$(printf '%s\n' "$verdict" \
      | grep -vE '^[[:space:]*-]*(ALIGNMENT|RELEVANCE|SOLVES|IMPACT|WORKABLE|NEEDS UPDATE|RECOMMENDATION)[*]*:' \
      | grep -oE '\b(COMPLETE|DONE|BLOCKED|UNDEFINED|READY|STALE)\b' | head -1 || true)
  fi
  # Legacy model slip: older prompts used DONE for the same meaning.
  [ "$status" = "DONE" ] && status="COMPLETE"
  [ -z "$status" ] && status="UNKNOWN"

  recommendation=$(card_field RECOMMENDATION)

  # Card fields fail soft: a missing or malformed value prints '?'.
  created="$(read_created "$file")"
  align="$(card_field ALIGNMENT | grep -oE '^[0-9]+' || true)"
  if [ -n "$align" ] && [ "$align" -ge 1 ] 2>/dev/null && [ "$align" -le 10 ]; then
    align="$align/10"
  else
    align="?/10"
  fi
  relevance="$(card_field RELEVANCE | grep -oE 'RELEVANT|OUTDATED' | head -1 || true)"
  [ -z "$relevance" ] && relevance="?"
  solves="$(card_field SOLVES)";  [ -z "$solves" ] && solves="?"
  impact="$(card_field IMPACT)";  [ -z "$impact" ] && impact="?"
  workable="$(card_field WORKABLE)"
  [ -z "$workable" ] && workable="$(card_field 'NEEDS UPDATE' | sed 's/^/NEEDS UPDATE: /')"
  case "$workable" in
    "NEEDS UPDATE"*)
      _change="$(printf '%s' "${workable#NEEDS UPDATE}" | sed 's/^[[:space:]:—-]*//')"
      workable="NEEDS UPDATE: ${_change:-?}" ;;
    WORKABLE*) workable="WORKABLE" ;;
    *) workable="" ;;
  esac

  # One suggested key. COMPLETE on backlog/ or blocked/ goes to [w]: the gate
  # files finished work to review/, where [k] would erase the record. No field
  # → no mark; a hint the model never gave misleads.
  suggest=""
  if [ "$status" = "COMPLETE" ] && [ "$STAGE" != "next" ]; then suggest=w
  elif [ "$relevance" = "OUTDATED" ]; then suggest=k
  elif [ "${workable%%:*}" = "NEEDS UPDATE" ]; then suggest=d
  elif [ "$workable" = "WORKABLE" ]; then suggest=w
  fi

  # Dependency awareness — deps of this task that are stuck in blocked/. A
  # dependent task can't be worked until these are defined; [d] resolves them
  # (chat.sh's chain lifts the most-upstream one first).
  bdeps="$(blocked_deps "$file")"

  # ── Display: one card (doc-style.md → Terminal Cards) ──────────────
  echo ""
  echo -e "${BOLD}[$idx/$total] $taskname${NC}  ${BLUE}$STAGE/${NC}"
  case "$relevance" in
    RELEVANT) _rel="${GREEN}RELEVANT${NC}" ;;
    OUTDATED) _rel="${YELLOW}OUTDATED${NC}" ;;
    *)        _rel="?" ;;
  esac
  echo -e "  $created, alignment $align, $_rel"
  echo "  Solves: $solves"
  echo "  Impact: $impact"
  case "$workable" in
    WORKABLE) echo -e "  ${GREEN}WORKABLE${NC}" ;;
    "")       echo "  Workable: ?" ;;
    *)        printf '  %bNEEDS UPDATE%b: %s\n' "$YELLOW" "$NC" "${workable#NEEDS UPDATE: }" ;;
  esac
  if [ "$status" = "UNKNOWN" ]; then
    echo -e "  Status: ${DIM}(timed out)${NC}"
  elif [ "$status" = "COMPLETE" ]; then
    echo -e "  Status: ${CYAN}COMPLETE${NC} — work already completed on this task"
  elif [ "$status" = "BLOCKED" ]; then
    echo -e "  Status: ${RED}BLOCKED${NC} — cannot start (not merely waiting on a dep); ./sprint.sh chat $(task_id "$file")"
  elif [ "$status" = "UNDEFINED" ]; then
    echo -e "  Status: ${RED}UNDEFINED${NC} — too thin; needs definition before it can be worked"
  elif [ "$status" = "STALE" ]; then
    echo -e "  Status: ${YELLOW}$status${NC}"
  elif [ "$status" = "READY" ]; then
    echo -e "  Status: ${GREEN}READY${NC}"
  else
    echo -e "  Status: $status"
  fi
  if [ -n "$recommendation" ]; then
    printf '  %b%s%b\n' "$DIM" "$recommendation" "$NC"
  else
    echo "  Recommendation: ?"
  fi
  if [ -n "$bdeps" ]; then
    # Dep in the blocked/ *folder* (cannot start yet) — not ordinary open Depends on.
    echo -e "  ${RED}⚠ depends on $bdeps (in blocked/ — cannot start yet); [d] lifts it${NC}"
  fi
  echo ""
  case "$STAGE" in
    next) _w_label="Start it" ;;
    *)    _w_label="Commit to sprint (gate)" ;;
  esac
  _row=""
  for _k in "w:$_w_label" "d:Define it (go deep)" "p:Add to plan" "k:Kill it" "s:Skip" "q:Quit"; do
    _mark=""
    [ "${_k%%:*}" = "$suggest" ] && _mark=" (suggested)"
    _row="$_row  ${BOLD}[${_k%%:*}]${NC} ${_k#*:}$_mark"
  done
  echo -e "$_row"
  printf "  > "
  # End of input (Ctrl-D, a closed terminal) ends the sweep as [q] does: no
  # one is left to answer. A partial line before EOF still counts as its key.
  choice=""
  if ! read -r choice </dev/tty 2>/dev/null && [ -z "$choice" ]; then
    echo ""
    echo -e "  ${DIM}-> Input closed, ending the sweep${NC}"
    break
  fi

  # ── Act ────────────────────────────────────────────────────────────
  case "$choice" in
    w|W)
      record_decided "$file" "$recommendation"
      case "$STAGE" in
        blocked|backlog)
          # Invariant: nothing enters next/ without the shared workability gate.
          # Triage STATUS is advisory only — gate decides READY / BLOCKED / COMPLETE.
          echo -e "  ${BLUE}-> Gating before next/…${NC}"
          sprintbias_promote_to_sprint "$file" "chat-${STAGE}"
          echo -e "  ${CYAN}$(sprintbias_promote_summary "$taskname")${NC}"
          [ -n "${SPRINTBIAS_GATE_LOG:-}" ] && [ "${SPRINTBIAS_GATE_VERDICT:-}" = "FAILED" ] \
            && echo -e "  ${DIM}log: $SPRINTBIAS_GATE_LOG${NC}"
          ;;
        next)
          move_file "$file" "docs/tasks/doing/$taskname"
          echo -e "  ${CYAN}-> Moved to doing/${NC}"
          ;;
      esac
      worked=$((worked + 1))
      ;;
    d|D)
      task_id=$(echo "$taskname" | grep -oE '^[0-9]+' || true)
      if [ -n "$task_id" ]; then
        echo -e "  ${BLUE}-> Going deep: launching chat on $task_id...${NC}"
        # Nested TUI owns the terminal until the user leaves it. The conversation
        # can finish while the process is still running — without an exit cue the
        # sweep looks stuck. /quit (or quit / /exit) ends the TUI; then we resume.
        echo -e "  ${DIM}When finished, type /quit (or quit) to return to the sweep.${NC}"
        # chat.sh runs the full conversation on the strong TALK model AND, being
        # chat, resolves this task's blocked dependencies via its own fresh-
        # context chain — the intrinsic dep resolution, not reimplemented here.
        # Open the REAL pty slave READ-WRITE (not the /dev/tty alias, not
        # O_RDONLY): Claude and Grok TUIs need `0u /dev/ttysNN` — `<>/dev/tty`
        # is rw but still wedges after turn 1 (device 2,0). sprintbias_tty
        # resolves the slave path; `<>` re-opens it so a drained parent stdin
        # cannot break the nested chat. Child `read -r … </dev/tty` prompts
        # reopen the tty themselves and are unaffected.
        bash "$(dirname "${BASH_SOURCE[0]}")/chat.sh" "$task_id" <>"$(sprintbias_tty)" || true
        echo ""
        echo -e "  ${DIM}Chat session complete.${NC}"
        defined=$((defined + 1))
        # The task is clear now: offer to file it into a plan before moving on.
        if sprintbias_task_path "$task_id" >/dev/null 2>&1; then
          echo -e "  ${BOLD}[p]${NC} Add to plan  ${BOLD}[s]${NC} Move on"
          printf "  > "
          read -r _after </dev/tty 2>/dev/null || _after="s"
          case "$_after" in p|P) add_to_plan "$task_id" ;; esac
        fi
      else
        echo -e "  ${YELLOW}Could not extract task ID. Skipping define.${NC}"
        skipped=$((skipped + 1))
      fi
      ;;
    p|P)
      # The task stays in its folder; a plan only lists it.
      add_to_plan "$(task_id "$file")"
      ;;
    k|K)
      printf "  Delete %s? [y/N]: " "$taskname"
      read -r confirm </dev/tty 2>/dev/null || confirm="n"
      if [[ "$confirm" =~ ^[Yy]$ ]]; then
        git rm "$file" 2>/dev/null || rm "$file"
        echo -e "  ${RED}-> Deleted${NC}"
        killed=$((killed + 1))
      else
        echo -e "  ${DIM}-> Kept${NC}"
        skipped=$((skipped + 1))
      fi
      ;;
    q|Q)
      echo -e "  ${DIM}-> Quitting sweep${NC}"
      break
      ;;
    *)
      skipped=$((skipped + 1))
      ;;
  esac
done

# ── Summary ──────────────────────────────────────────────────────────
stop_prefetch
echo ""
echo -e "${CYAN}=== Sweep complete ===${NC}"
echo "  Worked:   $worked"
echo "  Defined:  $defined"
echo "  Killed:   $killed"
echo "  Skipped:  $skipped"
echo "  Planned:  $planned"
# Each plan [p] touched, once, with the next command in full (doc-style.md →
# Terminal Cards). The sweep files tasks; the person starts the plan.
if [ "$touched" != " " ]; then
  echo ""
  echo "Plans:"
  for _pid in $(printf "%s\n" $touched | sort -n); do
    _pf="$(sprintbias_find_plan "$_pid" || true)"
    [ -n "$_pf" ] || continue
    _n="$(sprintbias_plan_member_ids "$_pf" | grep -c . || true)"
    _t="tasks"; [ "$_n" = "1" ] && _t="task"
    echo "  Plan $_pid  $(plan_name "$_pf")  $(plan_status "$_pf"), $_n $_t"
    echo "    Next: $(plan_next "$_pf")"
  done
fi
