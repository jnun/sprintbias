#!/usr/bin/env bash
# plan-think.sh — Think a plan into alignment. See: ./sprint.sh help plan
#
# Invoked as: ./sprint.sh plan think [id]
# Automated (not conversational) — chat plan authors; plan think improves the
# plan AND aligns its member tasks to it; plan start commits. It decides and
# applies every finding with a reasonable pick (each recorded as a Decided:
# line), holds only questions whose answer changes the plan's goal in
# docs/tmp/plan-<id>_discuss.md, and when it finishes lifts those into
# `chat plan <id>`, which raises them one at a time. A Product Owner pass
# (is it laid out, does it solve the big problem, are the best ways in) comes
# first, then a Chief Platform Architect pass asks each unstarted member four
# questions (elegant, efficient to build, provable, more antifragile), both by
# the five steps in docs/sprintbias/guides/build.md (reached by pointer, never
# copied); the answers are applied to the plan and its members in place. A finished member (doing/review/done) is
# trusted as-completed and never reopened; if the plan needs more from it, a new
# delta task is filed via newtask and added to the plan. It never runs plan
# start and never moves files.

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# sprintbias_change_snapshot take SNAP [ROOT…]  -> record ROOTs into dir SNAP.
# sprintbias_change_snapshot diff SNAP          -> what changed since `take`.
# A before/after view of the working tree that a script takes itself, so it can
# report what an agent pass touched without trusting the agent's say-so and
# without git (new files are untracked; already-dirty files would show old
# edits). ROOTs default to docs/tasks docs/plans. `take` writes SNAP/index
# (hash<TAB>path per file: one batched git hash-object, sprintbias_hash_stdin
# per file as the fallback), SNAP/roots, and
# a copy of each file under SNAP/tree/ for the line counts. `diff` re-hashes the
# same roots and prints one TSV line per changed file, sorted by path:
#   STATUS<TAB>PATH<TAB>FROM<TAB>ADDED<TAB>REMOVED
# STATUS is new | edited | moved | deleted. FROM is the old path for moved
# (a path gone and a path new with the same basename pair up as one move),
# "-" otherwise (a placeholder `read` will not collapse). ADDED/REMOVED are
# diff line counts. A file already dirty before `take` appears only if it
# changed again. Always returns 0.
sprintbias_change_snapshot() {
    local mode="${1:-}" snap="${2:-}" root f
    [ -n "$snap" ] || return 0
    _snap_index() {  # _snap_index ROOT… -> hash<TAB>path per file, sorted by path
        local list hashes
        list="$(for root in "$@"; do
                    [ -d "$root" ] && find "$root" -type f ! -name '.DS_Store' 2>/dev/null
                done | LC_ALL=C sort)"
        [ -n "$list" ] || return 0
        # One git process for every file; sprintbias_hash_stdin per file if not.
        hashes="$(printf '%s\n' "$list" | git hash-object --stdin-paths 2>/dev/null || true)"
        if [ "$(printf '%s\n' "$hashes" | grep -c .)" = "$(printf '%s\n' "$list" | grep -c .)" ]; then
            paste <(printf '%s\n' "$hashes" | cut -c1-16) <(printf '%s\n' "$list")
        else
            printf '%s\n' "$list" | while IFS= read -r f; do
                printf '%s\t%s\n' "$(sprintbias_hash_stdin < "$f")" "$f"
            done
        fi
    }
    _snap_count() {  # ADDED<TAB>REMOVED between two files (either may be absent)
        local a="${1:-/dev/null}" b="${2:-/dev/null}" out
        [ -f "$a" ] || a=/dev/null
        [ -f "$b" ] || b=/dev/null
        out="$(diff "$a" "$b" 2>/dev/null || true)"
        printf '%s\t%s' \
            "$(printf '%s\n' "$out" | grep -c '^>' || true)" \
            "$(printf '%s\n' "$out" | grep -c '^<' || true)"
    }
    case "$mode" in
        take)
            shift 2
            [ "$#" -gt 0 ] || set -- docs/tasks docs/plans
            mkdir -p "$snap/tree"
            printf '%s\n' "$@" > "$snap/roots"
            _snap_index "$@" > "$snap/index"
            [ -s "$snap/index" ] && cut -f2 "$snap/index" | tar -cf - -T - 2>/dev/null \
                | tar -xf - -C "$snap/tree" 2>/dev/null || true
            ;;
        diff)
            [ -f "$snap/index" ] || return 0
            local now edited gone added paired="" path from base roots=()
            while IFS= read -r root; do [ -n "$root" ] && roots+=("$root"); done < "$snap/roots"
            now="$(_snap_index ${roots[@]+"${roots[@]}"})"
            # One join: E<TAB>path (hash moved), G<TAB>path (gone), A<TAB>path (added).
            local joined
            joined="$(awk -F'\t' '
                NR == FNR { old[$2] = $1; next }
                $2 == "" { next }
                ($2 in old) { if (old[$2] != $1) print "E\t" $2; seen[$2] = 1; next }
                { print "A\t" $2 }
                END { for (p in old) if (!(p in seen)) print "G\t" p }
            ' "$snap/index" <(printf '%s\n' "$now") | LC_ALL=C sort)"
            edited="$(printf '%s\n' "$joined" | sed -n 's/^E\t//p')"
            gone="$(printf '%s\n' "$joined" | sed -n 's/^G\t//p')"
            added="$(printf '%s\n' "$joined" | sed -n 's/^A\t//p')"
            {
                while IFS= read -r path; do
                    [ -n "$path" ] || continue
                    printf 'edited\t%s\t-\t%s\n' "$path" "$(_snap_count "$snap/tree/$path" "$path")"
                done <<< "$edited"
                while IFS= read -r path; do
                    [ -n "$path" ] || continue
                    base="${path##*/}" from=""
                    while IFS= read -r f; do
                        [ -n "$f" ] || continue
                        [ "${f##*/}" = "$base" ] || continue
                        case $'\n'"$paired"$'\n' in *$'\n'"$f"$'\n'*) continue ;; esac
                        from="$f"; break
                    done <<< "$gone"
                    if [ -n "$from" ]; then
                        paired="${paired}${from}"$'\n'
                        printf 'moved\t%s\t%s\t%s\n' "$path" "$from" "$(_snap_count "$snap/tree/$from" "$path")"
                    else
                        printf 'new\t%s\t-\t%s\n' "$path" "$(_snap_count "" "$path")"
                    fi
                done <<< "$added"
                while IFS= read -r f; do
                    [ -n "$f" ] || continue
                    case $'\n'"$paired"$'\n' in *$'\n'"$f"$'\n'*) continue ;; esac
                    printf 'deleted\t%s\t-\t%s\n' "$f" "$(_snap_count "$snap/tree/$f" "")"
                done <<< "$gone"
            } | LC_ALL=C sort -t$'\t' -k2,2
            ;;
    esac
    unset -f _snap_index _snap_count
    return 0
}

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

# Shape facts: the Shape block plan check prints, from the one rule in lib.sh
# (sprintbias_plan_shape). A helper that fails or prints nothing leaves the
# prompt without the section; it never stops the run.
SHAPE_SECTION=""
if _shape="$(sprintbias_plan_shape "$PLAN_FILE" 2>/dev/null)" && [ -n "$_shape" ]; then
  SHAPE_SECTION="
PLAN SHAPE (facts from the rule plan check uses; read them, do not re-derive them):
$_shape

**Shape rule (part of Pass 2: efficient to build).** Each Flags line marks an oversized member with its reason. A \`split\` member in **(backlog/)** or **(next/)**: split it into tasks that each fit one worker session (for example a migration, a rule change, a screen). File each earlier part with ./sprint.sh newtask \"<title>\", add it to the member list, wire the parts in order with **Depends on**, and keep the last part in the original task, which **Depends on** the part before it, so every task that waits on the original still waits for the whole change. A \`sweep\` member in **(backlog/)** or **(next/)**: move the suite-wide update out of its Done when into its own task that **Depends on** the change. Record each split and each sweep as a - Decided: line. A flagged member in **(blocked/)**, **(doing/)**, **(review/)** or **(done/)** stays as it is; its flag is advice. The Overlap lines name members that share files: leave their order to work's shared-file rule (it holds a task whose files overlap a running one until that one lands), and add no waves and no **Depends on** for overlap alone.
"
fi
unset _shape

mkdir -p "$(dirname "$REVIEW_FILE")"

echo "▸ Plan: $(basename "$PLAN_FILE")"
echo "▸ Members: $MEMBER_COUNT"
echo ""

# ── Prompt (dual persona, plan-scoped) ───────────────────────────────

PROMPT="You think a PLAN through before it becomes the sprint, in two roles, product first:

- **Product Owner** — owns the big problem the Goal names and judges the plan by what a person gets once it lands.
- **Chief Platform Architect** — owns how the code gets there: elegant, efficient to build, proven by tests, antifragile.

Both of you shape every decision by the five steps, in order, from the build doc below, and apply the project's settled rules instead of deciding them again:
$(sprintbias_policy build)

This pass is AUTOMATED: apply your changes directly to the files and finish without waiting on the person.

$(sprintbias_assume_rule)

**Act vs hold.** Decide and apply every finding that has a reasonable pick: order, dependencies, sharper wording, a missing criterion, a better approach, a trade-off, a member that leaves the plan. HOLD a finding only when its answer changes the plan's goal or what it delivers. A held finding is applied nowhere; it goes to the discuss file (Pass 3).

**One home per call.** Each call is one line in the file it governs: a call about one member goes in that member's ## Notes; a call about the plan as a whole (Goal, membership, order, the shared human check) goes under a ## Decided heading in $PLAN_FILE. The plan never restates a member's call, so every call is read once: delete each plan line that repeats a member's call, after moving into that member's ## Notes any detail it lacks.

**Edit only what changes.** A file whose content still holds stays exactly as it is: no refreshed summaries, no reworded lines, no notes about the pass. Three clean-ups always count as changes. A repeated call (above). A ## Plan Think section left by an earlier pass: delete it from the plan and every member. A note the files already hold: an order or parallelism note restates what plan check computes from **Depends on** and **Touching:**, and a line about what a past pass found, folded or deleted is history git keeps; delete both. A pass over a plan that is still true, with none of these, edits nothing and says so.

PROJECT CONTEXT:
$(sprintbias_orient)

PLAN FILE: $PLAN_FILE
Read it fully.

MEMBER TASKS ($MEMBER_COUNT, in plan order):
$MEMBER_LIST

Read each member's file; the plan's order is the intended execution order.
$SHAPE_SECTION
YOUR JOB — three passes, in order:

**Pass 1 — Product Owner: does the plan solve the big problem?**
Name the big problem in one sentence from the Goal and Why. Solve it before you judge the plan: from the code as it stands, sketch the cleanest way you would solve that problem, then hold the plan against your sketch and answer three questions about it as a whole:
1. **Is it well laid out?** Every member serves the Goal, the order lets each member build on the last, and the Goal and Why say plainly what a person gets.
2. **Does it really solve the big problem?** Once every member lands, a person has what the Goal promises, end to end, with no step left for them to bridge.
3. **Are the best ways in?** Of the ways the code could change to solve the problem, the plan takes the strongest: a member that moves the Goal more replaces one that moves it less, a gap gets a member (./sprint.sh newtask \"<title>\" --from-plan $PLAN_ID, added to the member list), and a member that does not move the Goal leaves.
Apply the answers to $PLAN_FILE: Goal, Why, member list and order. A conflict with another open plan's Goal is held as one discuss-file line. A member whose whole job is a person checking something folds into the plan's ## Signoff (human) and leaves the member list, and each **Depends on** that holds a member on a person-only task without a **Safety hold** line is dropped. Cut, defer or split only members in **(backlog/)** or **(next/)**; a member in **(doing/)**, **(review/)** or **(done/)** is committed work and stays (reordering its line is fine). A removed member leaves the member list and keeps its task file. Plan start owns commitment: run no plan start, move no task files, and leave **Status:** as it is.

**Pass 2 — Chief Platform Architect: the best way to build it, in the improved order.** The folder in parentheses decides how far you edit.
- **(backlog/)** or **(next/)**: reality-check it against the code as it stands today (open what it names; its own description is a claim to check) and give one verdict, citing file:line:
  - **KEEP** — the problem is real and solving it serves the Goal.
  - **TRIM** — the core is real, plus work the Goal does not need or problems the code does not have: cut the excess.
  - **DONE ALREADY** — the code already meets its Done when (automated).
  - **NOT REAL** — the problem does not exist, or rests on a wrong reading of the code.
  - **OFF GOAL** — real, but outside this Goal: also set its **From plan** to $PLAN_ID so it groups with this plan's follow-ups.
  The last three leave the member list (the file stays), unless that changes what the plan delivers; then hold it.
  For KEEP and TRIM, answer four questions against the code, and where the answer is no, change the task so it becomes yes:
  1. **Elegant?** The approach is the simplest one that meets the Product Owner's outcome: it reuses what the code already has, puts each rule in one place, and deletes before it adds.
  2. **Efficient to build?** The task fits one worker session and names the files it will edit on one **Touching:** line under its header fields. Its **Depends on** line is its build order: it names each member whose work this one builds on, and only those. Order is never traded for speed; work schedules everything else, and holds members that share a file apart on its own.
  3. **Provable?** Its Done when (automated) names the test that proves the behavior, and that test fails on a wrong or sloppy build; where elegance or speed is the point, a check proves it too (one shared helper, a time or size budget).
  4. **More antifragile than before?** Each way it can fail (bad input, a missing tool, a crash midway, a re-run) ends in a plain line and a safe state, a test covers that path, and the code is harder to break after the change than before it.
  Write each approach call as a - Decided: line in the member's ## Notes, and rewrite its **Problem**, **Done when (automated)** and **Signoff (human)** where they no longer fit: a sharp Problem and a testable Done when, true to the task's intent with no invented scope. An older ## Success criteria becomes ## Done when (automated).
- **(doing/)**, **(review/)** or **(done/)**: finished as defined, so never rewrite it. When the plan genuinely needs more from it (a real blocker, not drift), file a delta task:
        ./sprint.sh newtask \"<short description of the delta the plan now needs>\" --from-plan $PLAN_ID
  then write its **Problem**, **Done when (automated)**, **Signoff (human)** and **Why** in the new file under docs/tasks/backlog/, starting from the code as it stands, adding only the new fix and naming \"builds on #<member id>\", and add its id to $PLAN_FILE's member list.
Keep each member's Notes. Change a **Depends on** line only to match the real build order, and keep each **Dependents** line in step with it. A member id with no file on disk is noted in the review, never invented.

**Pass 3 — Record.**
Held goal questions go to $DISCUSS_FILE as a checklist (docs/sprintbias/ai/conversation.md → Many decisions). If it already exists from an earlier session, read it first: apply any checked \`- [x]\` item that this pass has not yet carried out, keep checked lines as they are, and carry unchecked lines forward unless this pass settles them. Write it in this shape (omit it entirely when nothing is held):

    # Plan $PLAN_ID — decisions
    Work loop: take the first unchecked line, work it to a decision with the user, do the updates, note it, check it off, re-read.

    - [ ] Plan: <one singular issue> — suggested: <your pick and why>
    - [ ] #<id> <task title> — <VERDICT>: <one singular issue> — suggested: <pick> (evidence: <files, lines>)
      - [ ] #<id> follow-up: <one singular question> — suggested: <pick>

One line per singular issue, plan-level first, then members in plan order, follow-ups indented beneath. VERDICT is DONE ALREADY, NOT REAL, OFF GOAL, or GOAL for any other question that changes the plan's goal, with the code evidence behind it. Leave every line unchecked — the human works them in chat.

Write the analysis to $REVIEW_FILE in plain, full sentences, with five items:
1. **Product** — the big problem in one sentence, then one line each for laid out, solves it, and best ways: \"yes\" or what you changed.
2. **Reality check** — one line per member: #id — verdict (KEEP / TRIM / DONE ALREADY / NOT REAL / OFF GOAL, or FINISHED for doing/review/done) — the code evidence (file:line) behind it.
3. **Build** — one line per KEEP or TRIM member: #id — elegant · efficient · provable · antifragile, each \"yes\" with the evidence that makes it so (a file:line, the reused helper, the named test, the failure path covered) or the change you made, in a few words. A bare \"yes\" is an unchecked answer.
4. **What changed** — one line per file you created, edited, moved or deleted, starting with its repo-relative path: \`- <path> — <what changed, in a few words> (step: <which step drove it>)\`. For a moved file, start with its new path. Write no separate Changes section — the script builds its change report from these lines and its own before/after snapshot.
5. **Deleted** — one line per member, part, step or requirement removed and why, or \"none\".

**Check before you finish.** Re-read the analysis: every unstarted member has a Reality check line, and every KEEP or TRIM member has a Build line whose four answers each carry their evidence or the change made. Fill any gap first; the script checks the same thing and sends a follow-up pass for what is missing.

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

**Final message:** first, when you wrote any '- Consequence:' line, print 'What changes for people:' and under it one line per Consequence, \`#<id>  <the part before ', was'>\` (\`plan $PLAN_ID\` for the plan file's), then one line: Change one: ./sprint.sh newtask \"<the change you want>\"; print nothing for this when you wrote none. Then print your **What changed** lines (one per file you touched, starting with its repo-relative path) so the person sees what changed without opening git, then your **Deleted** lines.

**After the completion marker:** if $DISCUSS_FILE holds items, you are also the chat session. Run the work loop in docs/sprintbias/ai/conversation.md (Many decisions: one issue at a time) over its unchecked lines: one issue per message with numbered options and a (suggested) pick; do the updates it calls for (plan, member tasks, docs), note the decision under the line, check it off, re-read the file, and take the next unchecked line. Delete $DISCUSS_FILE when none remain."
  sprintbias_run -p "$PROMPT" \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "$TOOLS" \
    --permissions "$PERMISSIONS" \
    --max-turns "$MAX_TURNS"
  echo ""
  echo "▸ Prompt emitted — the plan-think pass runs in this agent session."
  echo "  It edits the plan and its unstarted members in place, writes its analysis"
  echo "  to $REVIEW_FILE, and ends by listing what changed."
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
      echo "What changes for people (each file's Consequence line says what it replaces and why):"
      printf '%s\n' "$conseq" | sprintbias_consequence_show "  "
      echo "  Change one: ./sprint.sh newtask \"<the change you want>\""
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
    /^[0-9]+[.)][[:space:]]+(\*\*|(Product|Reality check|Build|What changed|Final order|Delta tasks|Decided|Held for discussion)([^A-Za-z]|$))/ { exit }
    NF { print }' "$REVIEW_FILE" 2>/dev/null || true)"
  [ -n "$lines" ] || lines="none"
  echo "▸ Deleted"
  printf '%s\n' "$lines" | sed 's/^/  /'
  echo ""
}

# analysis_gaps -> one line per hole in $REVIEW_FILE, or nothing: an unstarted
# member (backlog/ or next/) with no Reality check line, a KEEP or TRIM member
# with no Build line or no **Touching:** line in its file, a Build answer
# missing, or one that is a bare "yes" with no evidence. It reads the plan's members as they stand after the pass, so a
# member the pass removed needs no line. A missing file is one gap.
analysis_gaps() {
  local id f open="" bare=""
  [ -f "$REVIEW_FILE" ] || { echo "no analysis file"; return 0; }
  for id in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
    case "$(sprintbias_task_stage "$id" 2>/dev/null || true)" in
      backlog|next)
        f="$(sprintbias_task_path "$id")"
        sprintbias_is_human_task "$f" && continue
        open="$open $id"
        [ -n "$(sprintbias_declared_files "$f")" ] || bare="$bare $id" ;;
    esac
  done
  awk -v open="$open" -v bare=" $bare " '
    { sub(/\r$/, "") }
    /^(#+[[:space:]]*)?(\*\*)?([0-9]+[.)][[:space:]]*)?(\*\*)?(Product|Reality check|Build|What changed|Deleted)([^A-Za-z]|$)/ {
      sec = $0
      sub(/^(#+[[:space:]]*)?(\*\*)?([0-9]+[.)][[:space:]]*)?(\*\*)?/, "", sec)
      sec = (sec ~ /^Product/) ? "p" : (sec ~ /^Reality/) ? "r" : (sec ~ /^Build/) ? "b" : "x"
      if (sec == "p") product = 1
      next
    }
    (sec == "r" || sec == "b") && match($0, /#[0-9]+/) {
      id = substr($0, RSTART + 1, RLENGTH - 1)
      if (sec == "r" && !(id in rc)) rc[id] = $0
      if (sec == "b" && !(id in bl)) bl[id] = $0
    }
    END {
      if (!product) print "no Product item (the big problem and its three answers)"
      n = split(open, ids, " ")
      split("elegant efficient provable antifragile", q, " ")
      for (i = 1; i <= n; i++) {
        id = ids[i]
        if (!(id in rc)) { print "#" id ": no Reality check line"; continue }
        if (rc[id] !~ /KEEP|TRIM/) continue
        if (index(bare, " " id " ")) print "#" id ": no **Touching:** line naming the files it will edit"
        if (!(id in bl)) { print "#" id ": no Build line"; continue }
        line = tolower(bl[id])
        for (k = 1; k <= 4; k++) {
          at = index(line, q[k])
          if (!at) { print "#" id ": Build has no " q[k] " answer"; continue }
          seg = substr(line, at + length(q[k]))
          cut = index(seg, "·"); if (cut) seg = substr(seg, 1, cut - 1)
          gsub(/[`*]/, "", seg)
          if (seg ~ /^[[:space:]]*(:|—|–|-)?[[:space:]]*yes[[:space:]]*[.,;]?[[:space:]]*$/)
            print "#" id ": Build " q[k] " is a bare yes (name its evidence)"
        }
      }
    }' "$REVIEW_FILE" 2>/dev/null || true
}

# run_pass PROMPT -> one provider session, its stream appended to $LOG_FILE and
# shown live. The filter shows each step, so it claims the line: no dots.
run_pass() {
  _SPRINTBIAS_HEARTBEAT_ON=1 sprintbias_run -p "$1" \
    --handoff "$(sprintbias_handoff_steps plan "$PLAN_FILE" "./sprint.sh plan think $PLAN_ID")" \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "$TOOLS" \
    --permissions "$PERMISSIONS" \
    --max-turns "$MAX_TURNS" \
    --output-format stream-json 2>&1 | tee -a "$LOG_FILE" | sprintbias_stream_filter
}

: > "$LOG_FILE"
if run_pass "$PROMPT"; then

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

  # One follow-up pass fills what the analysis left open, so every unstarted
  # member is checked against the code and every Build answer has evidence.
  _gaps="$(analysis_gaps)"
  if [ -n "$_gaps" ]; then
    echo ""
    echo "▸ The analysis left $(printf '%s\n' "$_gaps" | grep -c .) gap(s); one follow-up pass fills them:"
    printf '%s\n' "$_gaps" | sed 's/^/  - /'
    echo ""
    run_pass "$PROMPT

**Follow-up pass.** An earlier pass on this plan finished, and its analysis in $REVIEW_FILE left these gaps:
$(printf '%s\n' "$_gaps" | sed 's/^/- /')
Fill only these. Check each against the code; where an answer is no, change the member until it is yes and add that file to What changed. Keep every other line of the analysis, and keep the completion marker as its last line." || true
    _gaps="$(analysis_gaps)"
  fi

  if [ -n "$_gaps" ]; then
    print_change_report "complete, $(printf '%s\n' "$_gaps" | grep -c .) analysis gap(s) left"
  else
    print_change_report "complete"
  fi
  echo ""
  print_deleted
  if [ -n "$_gaps" ]; then
    echo "▸ Still open in the analysis:"
    printf '%s\n' "$_gaps" | sed 's/^/  - /'
    echo "  Re-run fills them: ./sprint.sh plan think $PLAN_ID"
    echo ""
  fi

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
  fi

  echo "  Analysis: $REVIEW_FILE"
  echo ""
  if [ "$_open" -gt 0 ]; then echo "Next: ./sprint.sh chat plan $PLAN_ID   # raises them one at a time"
  else echo "Next: ./sprint.sh plan start $PLAN_ID"; fi
else
  echo ""
  echo "✗ plan think failed"
  print_change_report "failed"
  echo ""
  echo "  Run log: $LOG_FILE"
  echo "  Re-run it:  ./sprint.sh plan think $PLAN_ID"
  exit 1
fi
