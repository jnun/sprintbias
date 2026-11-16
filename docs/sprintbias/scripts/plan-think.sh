#!/usr/bin/env bash
# plan-think.sh — Think a plan into alignment. See: ./sprint.sh help plan
#
# Invoked as: ./sprint.sh plan think [id]
# Automated (not conversational) — chat plan authors; plan think improves the
# plan AND aligns its member tasks to it; plan start commits. It decides and
# applies every finding with a reasonable pick (each recorded as a Decided:
# line), holds only questions whose answer changes the plan's goal in
# docs/tmp/plan-<id>_discuss.md, and when it finishes lifts those into
# `chat plan <id>`, which raises them one at a time. Two collaborating
# leaders (Platform Architect + Experience Officer) shape it by the five steps
# in docs/sprintbias/guides/build.md (reached by pointer, never copied) —
# then apply the improved plan to the plan file and rewrite each unstarted
# member's Problem/Done when to fit it. A finished member (doing/review/done) is
# trusted as-completed and never reopened; if the plan needs more from it, a new
# delta task is filed via newtask and added to the plan. It never runs plan
# start and never moves files.

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

PLANS_DIR="docs/plans"
# ── Args: plan id + optional --model <id> ────────────────────────────
# --model pins PLAN_THINK for this run (SPRINTBIAS_MODEL_DEFAULT). Parse
# before sprintbias_tier_model so the pin wins. See ./sprint.sh model.
PLAN_ID=""
_next_is_model=0
for _arg in "$@"; do
  if [ "$_next_is_model" -eq 1 ]; then
    [ -n "$_arg" ] || { echo "✗ --model needs a model id" >&2; exit 1; }
    export SPRINTBIAS_MODEL_DEFAULT="$_arg"
    _next_is_model=0
    continue
  fi
  case "$_arg" in
    --model) _next_is_model=1 ;;
    -*)
      echo "✗ Unknown flag: $_arg" >&2
      echo "Usage: ./sprint.sh plan think [id] [--model <id>]" >&2
      exit 1
      ;;
    *)
      if [ -z "$PLAN_ID" ]; then
        PLAN_ID="$_arg"
      else
        echo "✗ Unexpected argument: $_arg" >&2
        echo "Usage: ./sprint.sh plan think [id] [--model <id>]" >&2
        exit 1
      fi
      ;;
  esac
done
[ "$_next_is_model" -eq 1 ] && { echo "✗ --model needs a model id" >&2; exit 1; }
unset _arg _next_is_model

# REVIEW_FILE is keyed per plan below, once PLAN_ID is resolved — a fixed shared
# path let one plan's stale analysis survive and satisfy another plan's run.
REVIEW_FILE=""

MODEL="$(sprintbias_tier_model PLAN_THINK)"
TOOLS="Read,Edit,Write,Bash,Grep,Glob"
PERMISSIONS="auto"
MAX_TURNS=50

AI_MODE="$(sprintbias_ai_mode)"

if [ "$AI_MODE" != "emit" ] && ! command -v "$SPRINTBIAS_CLI" &>/dev/null; then
  echo "✗ AI CLI '$SPRINTBIAS_CLI' not found in PATH"
  echo "  Install it, or choose another CLI:  ./sprint.sh config"
  echo "  Required by: plan think (improve plan + align its tasks)"
  exit 1
fi

# ── Plan resolve / picker ────────────────────────────────────────────

list_plans() { sprintbias_list_plans; }
find_plan() { sprintbias_pick_plan "$1"; }

if [ -z "$PLAN_ID" ]; then
  echo "▸ plan think — pick a plan to think through"
  echo ""
  if [ -z "$(sprintbias_plan_files 2>/dev/null)" ]; then
    echo "No plans yet. Author one first:"
    echo "  ./sprint.sh newplan \"<name>\""
    echo "  ./sprint.sh chat plan <id>"
    exit 1
  fi
  echo "Plans:"
  list_plans
  echo ""
  if [ -t 0 ] && [ -t 1 ]; then
    printf "Plan id to think through (or blank to cancel): "
    read -r PLAN_ID </dev/tty 2>/dev/null || PLAN_ID=""
  else
    echo "Usage: ./sprint.sh plan think <id>"
    exit 1
  fi
  [ -n "$PLAN_ID" ] || { echo "Cancelled."; exit 0; }
fi

if ! [[ "$PLAN_ID" =~ ^[0-9]+$ ]]; then
  echo "Error: '$PLAN_ID' is not a plan id."
  echo "Usage: ./sprint.sh plan think [id] [--model <id>]   # plan id, not a task id"
  exit 1
fi

if ! PLAN_FILE="$(find_plan "$PLAN_ID")"; then
  echo "Error: No plan found with ID $PLAN_ID in $PLANS_DIR/"
  echo "Existing plans:"
  list_plans
  exit 1
fi

# Key the review file to THIS plan so a prior plan's analysis can never be
# mistaken for — or satisfy the completion gate of — this run.
REVIEW_FILE="docs/tmp/plan-think-${PLAN_ID}.md"
# Script-owned change report, separate from the agent-owned analysis so the
# agent can never clobber or reorder it.
CHANGES_FILE="docs/tmp/plan-think-${PLAN_ID}-changes.md"
DISCUSS_FILE="$(sprintbias_plan_discuss_file "$PLAN_ID")"

# Member IDs from the plan file (- #N or - [ ] #N lines)
MEMBER_IDS=$(sprintbias_plan_member_ids "$PLAN_FILE" | sort -n)
MEMBER_COUNT=$(printf '%s\n' "$MEMBER_IDS" | grep -cE '^[0-9]+$' || true)

if [ "${MEMBER_COUNT:-0}" -eq 0 ]; then
  echo "Plan $PLAN_ID has no member tasks yet."
  echo "Author members first: ./sprint.sh chat plan $PLAN_ID"
  exit 1
fi

# Resolve each member to a path for the prompt (best-effort listing).
MEMBER_LIST=""
for id in $MEMBER_IDS; do
  if hit=$(sprintbias_find_task "$id" \
            docs/tasks/backlog docs/tasks/next docs/tasks/doing \
            docs/tasks/blocked docs/tasks/review docs/tasks/done 2>/dev/null); then
    fpath="${hit%%$'\t'*}"
    stage=$(basename "$(dirname "$fpath")")
    MEMBER_LIST="${MEMBER_LIST}
  - #$id ($stage/) $(task_title "$fpath") — $fpath"
  else
    MEMBER_LIST="${MEMBER_LIST}
  - #$id (no file on disk — completed/archived or missing)"
  fi
done

mkdir -p "$(dirname "$REVIEW_FILE")"

echo "▸ Plan: $(basename "$PLAN_FILE")"
echo "▸ Members: $MEMBER_COUNT"
echo ""

# ── Prompt (dual persona, plan-scoped) ───────────────────────────────

PROMPT="You are acting as two collaborating leaders who will improve a PLAN before it becomes the sprint, then bring its member tasks into alignment with the improved plan:

- **Chief Platform Architect** — optimizing for backend stability, data integrity, observability, and long-term platform health.
- **Chief Experience Officer** — optimizing for end-user clarity, friction reduction, perceived performance, and trust.

Both of you shape every decision by the five steps, in order, from the build doc below, and apply the project's settled rules instead of deciding them again:
$(sprintbias_policy build)

**Shared goal:** produce an IMPROVED plan AND ALIGNED member tasks, where backend reliability and user experience reinforce each other rather than compete. This is AUTOMATED — apply your changes directly to the files; do not wait for the user mid-pass.

$(sprintbias_assume_rule)

**Act vs hold.** Decide and apply every finding that has a reasonable pick — ordering, dependency edges, sharper wording, missing criteria, a design fix, a trade-off, a member that leaves the plan — and record each call as a bullet under a ## Decided heading in $PLAN_FILE: - Decided: X, because Y. HOLD a finding only when its answer changes the plan's goal or what it delivers (what the plan is for, a cut that would leave the Goal unmet). A held finding is not applied anywhere; it goes to the discuss file (Pass 3).

PROJECT CONTEXT:
$(sprintbias_orient)

PLAN FILE: $PLAN_FILE
Read it fully (Goal, Why, Status, ordered Member tasks, any parallelism notes).

MEMBER TASKS ($MEMBER_COUNT, in plan order):
$MEMBER_LIST

Resolve each member ID to its current file under docs/tasks/*/ and read it. Order in the plan is intended execution order.

YOUR JOB — three passes, in order:

**Pass 1 — Improve the plan.**
Critique the plan as a unit through both personas and the five steps: coherence of Goal vs members, risk areas, dependency gaps, order problems, and anywhere a step was skipped. A conflict with another open plan's Goal is held as one discuss-file line. Decide the improved plan — which members to merge, split, reorder, cut, defer, or add, plus the corrected Goal / Why and the final execution order. Then APPLY those decisions directly to $PLAN_FILE: edit the Goal, Why, the member list, and the order into their improved form. Every member is agent work that lands on assumptions: a member whose whole job is a person checking something (real hardware, a live device, look and feel) folds into the plan's ## Signoff (human) and is cut; a person-only item inside a member's Done when moves to its ## Signoff (human). plan start gathers those into one human test. No member waits on a person: the sprint finishes, then the person tests at plan close. Drop each **Depends on** that names a person-only task (**Owner**: human) without a **Safety hold** line, and add that line only for a real security or safety risk. Only cut, defer, or split a member that is still in **(backlog/)** or **(next/)** — a member already in **(doing/)**, **(review/)**, or **(done/)** represents committed or finished work and stays in the plan (reordering its line is fine; removing it would orphan real work). When you do cut or defer an eligible member, remove it from the plan's member list and record why in the review — leave its task file on disk for the human. Do NOT run plan start, do NOT move task files, and do NOT change **Status:** (plan start owns commitment and latches STARTED).

**Pass 2 — Align each surviving member to the improved plan.**
Work members in the improved order, finishing each fully before the next. Each member's line above is tagged with its current lifecycle folder in parentheses — **let that folder decide how far you edit**:

- Member in **(backlog/)** or **(next/)** — not yet worked, still malleable. First, REALITY-CHECK it against the code as it stands today: open the files, functions, and behavior the task names or implies and confirm the problem is real. Then give it one verdict:
  - **KEEP** — the problem exists in the code and solving it serves the plan's Goal.
  - **TRIM** — the core is real, but the task has grown work the Goal does not need or problems the code does not have. Cut the excess from Problem / Done when (act — this is settled by the evidence).
  - **DONE ALREADY** — the code already does what Done when (automated) asks. Remove it from the plan's member list (its task file stays on disk) and record the call with the evidence (file:line).
  - **NOT REAL** — the problem it describes does not exist in the code, or it rests on a wrong assumption about how the code works. Remove it from the plan's member list and record the call with the evidence.
  - **OFF GOAL** — real work, but it does not serve this plan's Goal. Put it off: remove it from the plan's member list and set its **From plan** to $PLAN_ID (it stays in backlog/ and groups with this plan's follow-ups); record the call.
  Each of those three is held instead only when removing it would change what the plan delivers.
  Base every verdict on what you read in the code, and cite it; a task's own description is a claim to check, not a fact. For KEEP and TRIM, then REWRITE its **Problem**, **Done when (automated)** and **Signoff (human)** so they fit the improved plan's Goal and order and follow the five steps — sharp Problem, testable Done when that names its proving test, execute-ready. An older ## Success criteria reads as Done when; rename the heading as you rewrite it. Sharpen and align; stay truthful to the task's intent and do not invent scope.
- Member in **(doing/)**, **(review/)**, or **(done/)** — trust it as completed exactly as it was originally defined; its code already exists on disk. Do NOT rewrite its Problem/Done when — changing the acceptance bar after the code was built against it is a regression. Two sub-cases:
  - The improved plan needs nothing more from it → leave it untouched (just annotate below).
  - The improved plan genuinely needs MORE from it — a real blocker, not cosmetic drift → do NOT reopen the finished task. Instead file a NEW delta task with:
        ./sprint.sh newtask \"<short description of the delta the plan now needs>\" --from-plan $PLAN_ID
    then append **Problem**, **Done when (automated)**, **Signoff (human)**, and a **Why** to the created file in docs/tasks/backlog/. Write it to START FROM THE CURRENT CODE/FILESYSTEM STATE (the finished member already landed) and add ONLY the new fix — do not re-describe work that already exists. Reference the completed member by id (\"builds on #<member id>\"). Then add the new task's id to $PLAN_FILE's member list so it becomes part of the plan and plan start will gate it. Record the filing in the member's annotation and in the review.

For every member whose file exists, in either case, leave Notes and any Depends on / Dependents lines intact and append a lean ## Plan Think section recording: its reality-check verdict and evidence (unstarted members), how each persona views this task, the key tension and how it resolved, which step drove any change, and — for a worked member — whether you left it as-is or filed a delta task (name its id). If a member has no file on disk, note that in the review instead of inventing a file.

**Pass 3 — Record.**
Held goal questions go to $DISCUSS_FILE as a checklist (docs/sprintbias/ai/conversation.md → Many decisions). If it already exists from an earlier session, read it first: apply any checked \`- [x]\` item that this pass has not yet carried out, keep checked lines as they are, and carry unchecked lines forward unless this pass settles them. Write it in this shape (omit it entirely when nothing is held):

    # Plan $PLAN_ID — decisions
    Work loop: take the first unchecked line, work it to a decision with the user, do the updates, note it, check it off, re-read.

    - [ ] Plan: <one singular issue> — suggested: <your pick and why>
    - [ ] #<id> <task title> — <VERDICT>: <one singular issue> — suggested: <pick> (evidence: <files, lines>)
      - [ ] #<id> follow-up: <one singular question> — suggested: <pick>

One line per singular issue: plan-level calls first, then each member's lines in plan order, with any follow-up questions indented beneath their issue. VERDICT is DONE ALREADY, NOT REAL, OFF GOAL, or GOAL for any other question that changes the plan's goal. Evidence per verdict: DONE ALREADY — where the code already meets each Done when item, and any item it does not; NOT REAL — what you checked and what the code actually does; OFF GOAL — why the work sits outside the plan's Goal. Leave every line unchecked — the human works them in chat.

Write the plan-level analysis to $REVIEW_FILE with:
1. **Reality check** — one line per member: #id — verdict (KEEP / TRIM / DONE ALREADY / NOT REAL / OFF GOAL, or FINISHED for doing/review/done) — the code evidence (file:line) behind it.
2. **What changed** — one line per file you created, edited, moved or deleted, starting with its repo-relative path: \`- <path> — <what changed, in a few words> (step: <which step drove it>)\`. For a moved file, start with its new path. Write no separate Changes section — the script builds its change report from these lines and its own before/after snapshot.
3. **Final order** — the committed execution sequence, one-line rationale per position.
4. **Deleted** — one line per member, part, step or requirement removed and why, or \"none\".
5. **Delta tasks filed** — any new tasks you created for a finished member that the plan now needs more from (id + one line + which member it builds on), or \"none\".
6. **Decided** — every call you applied, one - Decided: X, because Y line each.
7. **Held for discussion** — the count of goal questions in $DISCUSS_FILE with one-line titles, or \"none\".
Also append a short ## Plan Think summary block to $PLAN_FILE (before any HTML comments) pointing at $REVIEW_FILE and listing the top 3 findings.

If the plan and its tasks are already strong and aligned, make minimal edits and say so plainly.

**Style:** Clear, conversational prose — full sentences that commit to a point. Read like a thoughtful colleague.

**Completion signal:** When all three passes are finished, make the very last line of $REVIEW_FILE read exactly:
PLAN THINK COMPLETE — plan $PLAN_ID, <N> members aligned
(replace <N> with the number of member task files you edited; keep the literal text \"plan $PLAN_ID\" so this run's marker cannot be confused with another plan's)."

# Live progress rendering is sprintbias_stream_filter (lib.sh) — one readable
# line per stream-json step, shared with work.sh so both show the same live
# progress while the full raw stream lands in the log file.

# ── Run ─────────────────────────────────────────────────────────────

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ plan think (improve plan + align its tasks)..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
[ -n "$MODEL" ] && echo "  Model: $MODEL (plan_think)"

_model_args=()
[ -n "$MODEL" ] && _model_args=(--model "$MODEL")

# Emit mode: hand the prompt to the surrounding agent. No log file — the run
# happens in this session, and the early exit below mirrors the old behavior.
if [ "$AI_MODE" = "emit" ]; then
  PROMPT="$PROMPT

**Final message:** first print every '- Consequence:' line you wrote, each with its file (<repo path>: Consequence: ...), then one line: Change one: ./sprint.sh newtask \"<the change you want>\"; print nothing for this when you wrote none. Then print your **What changed** lines (one per file you touched, starting with its repo-relative path) so the person sees what changed without opening git, then your **Deleted** lines.

**After the completion marker:** if $DISCUSS_FILE holds items, you are also the chat session. Run the work loop in docs/sprintbias/ai/conversation.md (Many decisions: one issue at a time) over its unchecked lines: one issue per message with numbered options and a (suggested) pick; do the updates it calls for (plan, member tasks, docs), note the decision under the line, check it off, re-read the file, and take the next unchecked line. Delete $DISCUSS_FILE when none remain."
  sprintbias_run -p "$PROMPT" \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "$TOOLS" \
    --permissions "$PERMISSIONS" \
    --max-turns "$MAX_TURNS"
  echo ""
  echo "▸ Prompt emitted — the plan-think pass runs in this agent session."
  echo "  When it finishes: plan file + backlog/next members edited in place,"
  echo "  ## Plan Think on each member, analysis in $REVIEW_FILE,"
  echo "  every call it made listed under ## Decided in $PLAN_FILE, then any held goal"
  echo "  question is raised one at a time from $DISCUSS_FILE."
  echo "  The agent's final message lists what changed, one line per file."
  echo "  Next: ./sprint.sh plan start $PLAN_ID"
  exit 0
fi

# Exec mode: stream the raw event log to docs/tmp/ in real time (like work) —
# tee the full provider-neutral stream to the file while sprintbias_stream_filter renders
# readable progress on the terminal. --output-format stream-json is translated
# per profile by sprintbias_run (Claude keeps it; others map/drop as needed).
LOG_FILE="$(sprintbias_log_path plan-think "$PLAN_ID")"

# This pass writes a fresh analysis; an earlier run's file would pass the
# completion check and print its old Deleted list as this run's.
rm -f "$REVIEW_FILE"

# Snapshot docs/tasks + docs/plans before the pass; the change report diffs it
# against the tree afterwards (sprintbias_change_snapshot). The snapshot is the
# truth; the agent's **What changed** lines only add the words.
SNAP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/sprintbias-plan-think.XXXXXX")"
trap 'rm -rf "$SNAP_DIR"' EXIT
sprintbias_change_snapshot take "$SNAP_DIR" docs/tasks docs/plans

# change_summary PATH -> the agent's one-line summary for PATH from the
# **What changed** section of $REVIEW_FILE, or empty.
change_summary() {
  local want="$1"
  [ -f "$REVIEW_FILE" ] || return 0
  awk -v want="$want" '
    /What changed/ { on=1; next }
    on && (/^#/ || /^[0-9]+\. / || /^\*\*[A-Z]/) { on=0 }
    !on { next }
    {
      line=$0
      sub(/^[[:space:]]*[-*][[:space:]]+/, "", line)
      gsub(/`/, "", line)
      n=index(line, want)
      if (n != 1) next
      rest=substr(line, length(want)+1)
      if (rest != "" && rest !~ /^([[:space:]]|:|—|–|-)/) next
      sub(/^[[:space:]]*(→[[:space:]]*[^[:space:]]+)?[[:space:]]*(:|—|–|-)?[[:space:]]*/, "", rest)
      print rest; exit
    }' "$REVIEW_FILE" 2>/dev/null || true
}

# print_change_report RESULT -> write $CHANGES_FILE and print it under a
# "Changes" banner. RESULT names how the pass ended (complete, partial, ...).
print_change_report() {
  local result="$1" changes count st path from add rem summary where id hit fpath
  local members unchanged="" conseq
  local -a cfiles=("$PLAN_FILE")
  changes="$(sprintbias_change_snapshot diff "$SNAP_DIR")"
  count=$(printf '%s\n' "$changes" | grep -c . || true)
  members=$(sprintbias_plan_member_ids "$PLAN_FILE" | sort -n)
  for id in $members; do
    hit=$(sprintbias_find_task "$id" \
            docs/tasks/backlog docs/tasks/next docs/tasks/doing \
            docs/tasks/blocked docs/tasks/review docs/tasks/done 2>/dev/null) || continue
    cfiles+=("${hit%%$'\t'*}")
  done
  conseq="$(sprintbias_consequence_list "${cfiles[@]}")"
  {
    echo "# plan think $PLAN_ID — changes"
    echo ""
    echo "Run: $result. Compared docs/tasks/ and docs/plans/ before and after the pass."
    echo ""
    if [ -n "$conseq" ]; then
      echo "Consequences — what these calls change for people:"
      printf '%s\n' "$conseq" | sed 's/^/- /'
      echo ""
    fi
    if [ "$count" -eq 0 ]; then
      echo "Changes: none — the pass left every plan and task file as it was."
    else
      echo "Changes ($count):"
      while IFS=$'\t' read -r st path from add rem; do
        [ -n "$path" ] || continue
        [ "$from" = "-" ] && from=""
        summary="$(change_summary "$path")"
        [ -z "$summary" ] && [ -n "$from" ] && summary="$(change_summary "$from")"
        [ -n "$summary" ] || summary="(no summary)"
        where="$path"
        [ -n "$from" ] && where="$from → $path"
        printf -- '- %-7s %s  +%s −%s — %s\n' "$st" "$where" "$add" "$rem" "$summary"
      done <<< "$changes"
    fi
    echo ""
    for id in $members; do
      hit=$(sprintbias_find_task "$id" \
              docs/tasks/backlog docs/tasks/next docs/tasks/doing \
              docs/tasks/blocked docs/tasks/review docs/tasks/done 2>/dev/null) || continue
      fpath="${hit%%$'\t'*}"
      grep -qxF "$fpath" <<< "$(cut -f2 <<< "$changes")" && continue
      unchanged="${unchanged:+$unchanged, }#$id"
    done
    echo "Unchanged members: ${unchanged:-none}"
  } > "$CHANGES_FILE"
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ Changes"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  sed '1,2d' "$CHANGES_FILE" | sed 's/^/  /'
  echo ""
  echo "  Report: $CHANGES_FILE"
}

# print_deleted -> the **Deleted** item of $REVIEW_FILE under its own banner,
# so exec mode ends with the same Deleted list emit mode prints. The item
# reads as `4. **Deleted** —`, `4. **Deleted:**`, `## 4. Deleted` or a bare
# `**Deleted**` label; it ends at the next heading, bold label, bold-led or
# named numbered item, or the completion marker, so a numbered list of
# deletions stays inside it.
print_deleted() {
  local lines
  [ -f "$REVIEW_FILE" ] || return 0
  lines="$(awk '
    { sub(/\r$/, "") }
    !on && /^(#+[[:space:]]*)?(\*\*)?([0-9]+[.)][[:space:]]*)?(\*\*)?Deleted([*:[:space:]]|—|–|-|$)/ {
      on=1
      sub(/^(#+[[:space:]]*)?(\*\*)?([0-9]+[.)][[:space:]]*)?(\*\*)?Deleted(\*\*)?:?(\*\*)?[[:space:]]*(—|–|-|:)?[[:space:]]*/, "")
      if ($0 != "") print
      next
    }
    !on { next }
    /^#/ || /^\*\*[A-Za-z]/ || /^PLAN THINK COMPLETE/ { exit }
    /^[0-9]+[.)][[:space:]]+(\*\*|(Reality check|What changed|Final order|Delta tasks|Decided|Held for discussion)([^A-Za-z]|$))/ { exit }
    NF { print }' "$REVIEW_FILE" 2>/dev/null || true)"
  [ -n "$lines" ] || lines="none"
  echo "▸ Deleted"
  printf '%s\n' "$lines" | sed 's/^/  /'
  echo ""
}

# The filter shows each step live, so claim the line: the provider ticks no dots.
if _SPRINTBIAS_HEARTBEAT_ON=1 sprintbias_run -p "$PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "$TOOLS" \
  --permissions "$PERMISSIONS" \
  --max-turns "$MAX_TURNS" \
  --output-format stream-json 2>&1 | tee "$LOG_FILE" | sprintbias_stream_filter; then

  if [ ! -f "$REVIEW_FILE" ] || ! grep -q "^PLAN THINK COMPLETE — plan $PLAN_ID," "$REVIEW_FILE"; then
    echo ""
    echo "⚠ plan think ended without a completion marker — the run may be partial."
    print_change_report "partial (no completion marker)"
    echo ""
    echo "  The files above may be half-updated. 'git restore <path>' undoes a tracked edit."
    echo "  Analysis (may be missing/partial): $REVIEW_FILE"
    echo "  Full run log: $LOG_FILE"
    echo "  Re-run it:  ./sprint.sh plan think $PLAN_ID"
    exit 1
  fi

  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ plan think complete"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  echo "  Plan file:     Goal / members / order updated in place"
  echo "  Member tasks:  backlog/next aligned; finished members annotated (never reopened)"
  echo "  Plan analysis: $REVIEW_FILE  (see 'Delta tasks filed')"
  echo "  Calls made:    ## Decided in $PLAN_FILE — change one: ./sprint.sh newtask \"<the change you want>\""
  echo "  Change report: $CHANGES_FILE"

  print_change_report "complete"
  echo ""
  print_deleted

  _open="$(sprintbias_discuss_open_count "$DISCUSS_FILE")"
  if [ "$_open" -gt 0 ]; then
    echo "▸ $_open goal question(s) held for you: $DISCUSS_FILE"
    if sprintbias_interactive_ok; then
      echo "  Opening chat plan $PLAN_ID to raise them one at a time..."
      echo ""
      _CHAT_PLAN="$(dirname "${BASH_SOURCE[0]}")/chat-plan.sh"
      rm -rf "$SNAP_DIR"  # exec skips the EXIT trap
      if [ -x "$_CHAT_PLAN" ]; then exec "$_CHAT_PLAN" "$PLAN_ID"; else exec bash "$_CHAT_PLAN" "$PLAN_ID"; fi
    fi
    echo "  Walk them one at a time: ./sprint.sh chat plan $PLAN_ID"
    echo ""
  fi

  echo "Next steps:"
  echo "  1. Read what changed — the Changes list above, kept in $CHANGES_FILE"
  [ "$_open" -gt 0 ] && echo "  2. Decide the held items with ./sprint.sh chat plan $PLAN_ID" \
                     || echo "  2. Refine with ./sprint.sh chat plan $PLAN_ID if needed"
  echo "  3. Commit with ./sprint.sh plan start $PLAN_ID when READY"
else
  echo ""
  echo "✗ plan think failed"
  print_change_report "failed"
  echo ""
  echo "  Run log: $LOG_FILE"
  echo "  Re-run it:  ./sprint.sh plan think $PLAN_ID"
  exit 1
fi
