#!/usr/bin/env bash
# promote.sh — Test-gated promotion of review/ tasks to done/. See: ./sprint.sh help promote
#
# Invoked as: ./sprint.sh promote [id] [--dry-run]
#             ./sprint.sh promote --accept <id>     (your sign-off: closes a task with no Tests)
#             ./sprint.sh promote --reject <id> "what is wrong"
#             ./sprint.sh promote plan:N   (sign off a whole plan once polish is green)
#
# Pure shell, except the breaker: before sign-off, each landed task with no
# **Breaker**: line gets one breaker pass (sprintbias_break_signoff; off with
# BREAK=off or --no-break; under BREAK=plan only a task in no plan gets it
# here, and plan members get theirs from polish). This is the one automated way a task leaves review/ for
# done/. For each task in docs/tasks/review/, read its **Tests**: field (legacy
# alias **Proven by**) — one or more docs/tests/*.sh paths that prove the work.
# Run them. Every named test green → git mv review/ → done/. A task whose field
# is `none` (or missing) stays in review/ for a human: automation never guesses
# a task is finished; it demands a passing suite script that says so.
#
# The hold rule (one rule, stated once in help/promote.md): a review/ task
# closes only when every **Depends on** prerequisite has landed (review/ with a
# **Proof**: line, or done/ — sprintbias_dep_landed, the rule work uses) and
# every fix its **Held** line names is in done/. Otherwise it is held: it stays
# in review/ and each open item is named with its stage. task_held_by applies
# the rule; a missing/folded prereq is classified, never assumed satisfied.
# Holds self-clear: a later promote closes newly-eligible dependents (a chain
# closes over successive runs — single pass, no --drain). --reject files the
# fix task through sprintbias_file_fix_task in lib.sh.
#
# plan:N is the sign-off: on a plan that reads review and that polish left
# green on this code (its docs/tmp/polish-plan-N.pass stamp), it shows the
# plan's combined Signoff (human) checklist; one "y" moves every member to
# done/. It runs no suite and no breaker: polish does (polish-lib.sh).
#
# After promoting, name any plan whose every member now sits in done/ so the
# developer can retire it with `./sprint.sh plan done <id>`. promote plan:N is
# the one close: its y moves the batch and retires the plan (plan-done.sh).

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
# The polish pass's stamp and the suite helpers (polish-lib.sh).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/polish-lib.sh"

# sprintbias_held_fixes FILE -> the fix task ids named on FILE's '**Held**:'
# line ('**Held**: fix #412' or, after a second rejection, 'fix #412, fix
# #415'), one per line. Only '#N' counts, so a date or note on the line is not
# read as a fix id. Empty when the task carries no hold.
sprintbias_held_fixes() {
    local fix
    _sprintbias_held_ids "$1"
    for fix in $_sb_held; do printf '%s\n' "$fix"; done
}

# sprintbias_edge_text "report" — the one-line form a ## Known edges entry
# takes: list markers dropped, tabs, CRs and runs of spaces squeezed, 200 chars.
sprintbias_edge_text() {
    local text
    text=$(printf '%s\n' "$1" | tr '\t\r' '  ' | sed -E 's/^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+//' \
        | sed '/^[[:space:]]*$/d' | paste -sd' ' - | tr -s ' ' | sed -E 's/^ //; s/ $//')
    [ "${#text}" -gt 200 ] && text="${text:0:197}..."
    printf '%s' "$text"
}

# sprintbias_add_known_edge ID "report" — append one line to the project map's
# ## Known edges (created when missing): the rejected case, so later work on
# that area tests it. Silent no-op without a map. Called by promote --reject.
sprintbias_add_known_edge() {
    local id="$1" text map="$SPRINTBIAS_PROJECT_MAP" tmp
    [ -f "$map" ] || return 0
    text=$(sprintbias_edge_text "$2")
    [ -n "$text" ] || return 0
    tmp="$map.edge.$$"
    SB_EDGE="- $text (#$id)" awk '
        BEGIN { e = ENVIRON["SB_EDGE"] }
        /^## / { if (in_k && !done) { print e; print ""; done = 1 } in_k = ($0 ~ /^## Known edges/) }
        in_k && /^[[:space:]]*$/ && !done { blank++; next }
        in_k && blank { for (; blank > 0; blank--) print "" }
        { print }
        END {
            if (in_k && !done) { print e; done = 1 }
            if (!done) { print ""; print "## Known edges"; print ""; print e }
        }' "$map" > "$tmp" && mv "$tmp" "$map"
    return 0
}

# sprintbias_lift_edges FILE… — copy each "- <class>: <case>" line under a
# task's ### Edges found (the defects its worker or breaker confirmed) into the
# project map's ## Known edges, once (a case wrapped onto indented lines
# joins its bullet). Run at sign-off, one task at a time, so
# parallel agents never edit the map together. Silent no-op without a map.
sprintbias_lift_edges() {
    local f id line n=0
    [ -f "$SPRINTBIAS_PROJECT_MAP" ] || return 0
    for f in "$@"; do
        [ -f "$f" ] || continue
        id="$(task_id "$f")"
        while IFS= read -r line; do
            line="$(sprintbias_edge_text "$line")"
            [ -n "$line" ] || continue
            # Once: the same text already under ## Known edges, from any task.
            SB_EDGE="$line" awk '
                /^## / { in_k = ($0 ~ /^## Known edges/); next }
                in_k && /^- / { b = substr($0, 3); sub(/[ \t\r]*\(#[0-9]+\)[ \t\r]*$/, "", b)
                    if (b == ENVIRON["SB_EDGE"]) { found = 1; exit } }
                END { exit !found }' "$SPRINTBIAS_PROJECT_MAP" && continue
            sprintbias_add_known_edge "$id" "$line"
            n=$((n + 1))
        done < <(tr -d '\r' < "$f" | awk '
            function out() { if (cur != "") print cur; cur = "" }
            /^### Edges found/ { out(); on = 1; next }
            /^#/ { out(); on = 0; next }
            on && /^[-*] / { out(); cur = $0; next }
            on && cur != "" && /^[ \t]+[^ \t]/ { sub(/^[ \t]+/, ""); cur = cur " " $0; next }
            { out() }
            END { out() }')
    done
    [ "$n" -gt 0 ] && echo "▸ Added $n case(s) to ## Known edges in $SPRINTBIAS_PROJECT_MAP"
    return 0
}

# sprintbias_defer_human_test PLAN_FILE HT -> set the plan's human test aside
# to run later: drop it from the plan's ## Member tasks, set **Plan**: none and
# **From plan**: N, stamp **Deferred**: <date>, and park it in review/. The plan
# then closes without it; later refreshes add the plan's new checks to it.
# Prints the test's new path.
sprintbias_defer_human_test() {
    local plan="$1" ht="$2" pid hid today tmp f
    pid=$(sprintbias_plan_file_id "$plan"); hid=$(task_id "$ht")
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-defer.XXXXXX") || return 1
    awk -v id="$hid" '
        /^## Member tasks[[:space:]]*$/ { sec = 1; print; next }
        sec && /^## / { sec = 0 }
        sec { l = $0; sub(/^- (\[[ xX]\] )?#0*/, "", l)
              if (l != $0 && match(l, /^[0-9]+/) && substr(l, 1, RLENGTH) == id) next }
        { print }' "$plan" > "$tmp" && cat "$tmp" > "$plan"
    rm -f "$tmp"
    for f in "Plan:none" "From plan:$pid" "Deferred:$today — plan $pid closes without this test; run it later, then ./sprint.sh promote --accept $hid"; do
        _sprintbias_write_field "$ht" "${f%%:*}" "${f#*:}" || {
            tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-defer.XXXXXX") || return 1
            awk -v line="**${f%%:*}**: ${f#*:}" 'NR == 1 { print; print ""; print line; next } { print }' "$ht" > "$tmp" \
                && cat "$tmp" > "$ht"; rm -f "$tmp"; }
    done
    case "$ht" in docs/tasks/review/*) ;; *)
        mkdir -p docs/tasks/review
        move_file "$ht" "docs/tasks/review/${ht##*/}"; ht="docs/tasks/review/${ht##*/}" ;;
    esac
    printf '%s' "$ht"
}

# sprintbias_human_test_failures HT -> the "- fail: …" lines under ## Results
# (comments skipped), one per line. Read-only; used by filing and --dry-run.
sprintbias_human_test_failures() {
    awk '/^## Results[[:space:]]*$/ { cap = 1; next } cap && /^## / { exit }
         !cap { next }
         incom { if (index($0, "-->")) incom = 0; next }
         index($0, "<!--") { if (!index($0, "-->")) incom = 1; next }
         /^[[:space:]]*[-*][[:space:]]*[Ff][Aa][Ii][Ll]:/ { print }' "$1" 2>/dev/null
}

# sprintbias_human_test_file_failures HT_FILE -> file one fix task per
# '- fail: …' line under the human test's ## Results and mark the line
# '- filed #N: …' so it is never filed twice. Prints how many it filed.
sprintbias_human_test_file_failures() {
    local ht="$1" hid line text n=0
    hid=$(task_id "$ht")
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        text=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*[-*][[:space:]]*[Ff][Aa][Ii][Ll]:[[:space:]]*//')
        sprintbias_file_fix_task "$hid" "$text" "Fix #$hid: $(printf '%s' "$text" | cut -c1-60)" >/dev/null || continue
        SB_OLD="$line" SB_NEW="- filed #$SPRINTBIAS_FIX_ID: $text" awk '
            BEGIN { o = ENVIRON["SB_OLD"]; nw = ENVIRON["SB_NEW"] }
            !d && $0 == o { print nw; d = 1; next } { print }
        ' "$ht" > "$ht.tmp" && mv "$ht.tmp" "$ht"
        echo "    fix #$SPRINTBIAS_FIX_ID ← $text" >&2
        n=$((n + 1))
    done <<EOT
$(sprintbias_human_test_failures "$ht")
EOT
    printf '%s' "$n"
}

# promote and its plan-wide break pass test with the project's default setup:
# SPRINTBIAS_SLOT belongs to work's parallel jobs only.
unset SPRINTBIAS_SLOT

REVIEW_DIR="docs/tasks/review"
DONE_DIR="docs/tasks/done"
NEXT_DIR="docs/tasks/next"
PLANS_DIR="docs/plans"

# ── Args: optional task id, --dry-run, --audit, --move ───────────────
# Default mode is the pure-shell test-gate. --audit switches to the AI
# acceptance judge (judges each review/ task's Success criteria, protocol
# docs/sprintbias/ai/accept.md). --audit reports and moves NOTHING unless --move
# is also given — auto-advancing to done/ on an AI verdict is a one-way door, so
# it stays behind an explicit flag the same way --dry-run gates the default mode.
ONLY_ID=""
DRY_RUN=0
AUDIT=0
MOVE=0
REJECT=0
ACCEPT=0
REPORT=""
PLAN_ID=""
TEST_LATER=0
NO_BREAK=0
BREAK_JOBS=""
_STEADY=0
_next_is_jobs=0
# One plan-target reader (lib.sh): plan N / plan:N is a plan; a bare number is
# a task. A bare N with no task but a plan N stops with "Did you mean".
sprintbias_plan_args --bare "$@"
set -- ${SPRINTBIAS_ARGS[@]+"${SPRINTBIAS_ARGS[@]}"}
for _arg in "$@"; do
  if [ "$REJECT" -eq 1 ] && [ -n "$ONLY_ID" ] && [ -z "$REPORT" ]; then
    REPORT="$_arg"; continue
  fi
  if [ "$_next_is_jobs" -eq 1 ]; then
    case "$_arg" in ''|*[!0-9]*|0) echo "✗ --jobs needs a number 1 or greater" >&2; exit 2 ;; esac
    BREAK_JOBS="$_arg"; _next_is_jobs=0; continue
  fi
  case "$_arg" in
    --no-break) NO_BREAK=1 ;;
    --jobs)    _next_is_jobs=1 ;;
    --steady)  _STEADY=1 ;;
    --reject)  REJECT=1 ;;
    --accept)  ACCEPT=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --audit)   AUDIT=1 ;;
    --move)    MOVE=1 ;;
    --test-later) TEST_LATER=1 ;;
    plan:[0-9]*) PLAN_ID="${_arg#plan:}" ;;
    -h|--help) exec "$(dirname "${BASH_SOURCE[0]}")/../../../sprint.sh" help promote ;;
    [0-9]*)    [ -z "$ONLY_ID" ] && ONLY_ID="$_arg" ;;
    *)         echo "Unknown argument: $_arg (try: ./sprint.sh help promote)" >&2; exit 2 ;;
  esac
done
unset _arg
[ "$_next_is_jobs" -eq 1 ] && { echo "✗ --jobs needs a number" >&2; exit 2; }
# The breaker before sign-off runs in parallel: 4 at a time in fast mode, 2
# otherwise; --steady one at a time; --jobs N sets the count.
if [ -z "$BREAK_JOBS" ]; then
  if [ "$_STEADY" -eq 1 ]; then BREAK_JOBS=1
  elif sprintbias_fast_on; then BREAK_JOBS=4
  else BREAK_JOBS=2; fi
fi
[ "$NO_BREAK" -eq 1 ] && export SPRINTBIAS_BREAK=off
unset _STEADY _next_is_jobs

# --move only means anything under --audit; the default mode has --dry-run.
if [ "$MOVE" -eq 1 ] && [ "$AUDIT" -eq 0 ]; then
  echo "✗ --move applies to --audit only. Default promote already moves proven-green tasks;" >&2
  echo "  use --dry-run to preview it. Did you mean:  ./sprint.sh promote --audit --move" >&2
  exit 2
fi

if [ "$TEST_LATER" -eq 1 ] && [ -z "$PLAN_ID" ]; then
  echo "✗ --test-later applies to plan:N only: ./sprint.sh promote plan:N --test-later" >&2
  exit 2
fi

# --accept <id>: the person's sign-off for one task. A task with no **Tests**
# closes on it (the person is the judge); named Tests still run and must pass;
# Held and Depends on holds still apply. Handled in the main loop below.
if [ "$ACCEPT" -eq 1 ]; then
  if [ -z "$ONLY_ID" ]; then
    echo "Usage: ./sprint.sh promote --accept <id>" >&2
    exit 2
  fi
  if [ "$REJECT" -eq 1 ] || [ "$AUDIT" -eq 1 ] || [ "$MOVE" -eq 1 ] || [ -n "$PLAN_ID" ]; then
    echo "✗ --accept stands alone with one task id: ./sprint.sh promote --accept <id>" >&2
    exit 2
  fi
fi

# ── --reject: send a review/ task back as a linked fix task ──────────
# The original stays in review/ with **Held**: fix #N; the fix task carries
# **Fixes**, the report as tests to add, and the original's Crew and Plan.
# The report also becomes one ## Known edges line in the project map.
if [ "$REJECT" -eq 1 ]; then
  if [ -z "$ONLY_ID" ] || [ -z "$REPORT" ]; then
    echo "Usage: ./sprint.sh promote --reject <id> \"what is wrong\"" >&2
    exit 2
  fi
  if [ "$DRY_RUN" -eq 1 ] || [ "$AUDIT" -eq 1 ] || [ "$MOVE" -eq 1 ]; then
    echo "✗ --reject stands alone: it files a fix task and moves nothing." >&2
    exit 2
  fi
  sprintbias_file_fix_task "$ONLY_ID" "$REPORT" || exit 1
  # The rejected case joins the project map's ## Known edges, so later work in
  # that area tests it (no map: nothing to add to).
  if [ -f "$SPRINTBIAS_PROJECT_MAP" ]; then
    sprintbias_add_known_edge "$ONLY_ID" "$REPORT"
    echo "▸ Added to ## Known edges in $SPRINTBIAS_PROJECT_MAP"
  fi
  echo ""
  echo "  Next: shape and run the fix —  ./sprint.sh work $SPRINTBIAS_FIX_ID"
  case "$(sprintbias_task_path "$ONLY_ID" 2>/dev/null)" in docs/tasks/review/*)
    echo "  promote closes #$ONLY_ID once #$SPRINTBIAS_FIX_ID is in done/." ;; esac
  exit 0
fi

# A deferred human test (promote plan:N --test-later) closes on its own: run
# its checks, write failures under ## Results, then --accept. Each '- fail:'
# line becomes a fix task and the test stays open until a re-run passes.
if [ -n "$ONLY_ID" ] && [ -z "$PLAN_ID" ]; then
  _dp=$(sprintbias_task_path "$ONLY_ID" 2>/dev/null || true)
  if [ -n "$_dp" ] && sprintbias_is_deferred_human_test "$_dp"; then
    _from=$(sprintbias_meta_value "$_dp" "From plan" | tr -dc '0-9')
    case "$_dp" in "$DONE_DIR"/*) echo "#$ONLY_ID is already closed (done/)."; exit 0 ;; esac
    if [ "$ACCEPT" -eq 0 ]; then
      echo "#$ONLY_ID is the deferred human test from plan ${_from:-?}: run its checks, write any"
      echo "failure under its ## Results, then:  ./sprint.sh promote --accept $ONLY_ID"
      exit 0
    fi
    _fails=$(sprintbias_human_test_failures "$_dp" | grep -c . || true)
    # Its fix tasks close first: each one in done/ (the --reject hold rule).
    _held=""
    for _fid in $(sprintbias_held_fixes "$_dp"); do
      _fst=$(sprintbias_task_stage "$_fid" 2>/dev/null || echo missing)
      [ "$_fst" = done ] || _held="$_held        fix #$_fid → $_fst/
"
    done
    if [ "$DRY_RUN" -eq 1 ]; then
      if [ "${_fails:-0}" -gt 0 ]; then
        echo "  (dry-run) #$ONLY_ID  $_fails failure(s) under ## Results would become fix tasks; the test would stay open."
      elif [ -n "$_held" ]; then
        echo "  (dry-run) #$ONLY_ID  held — its fix tasks are not in done/ yet:"
        printf '%s' "$_held"
      else
        echo "  ✓ #$ONLY_ID  deferred human test → would move to done/  (your sign-off)"
      fi
      exit 0
    fi
    # Fix tasks file from review/, the deferred test's home; one moved by hand
    # goes back there first, so a failure is never dropped.
    case "$_dp" in "$REVIEW_DIR"/*) ;; *)
      if [ "${_fails:-0}" -gt 0 ]; then
        mkdir -p "$REVIEW_DIR"
        move_file "$_dp" "$REVIEW_DIR/$(basename "$_dp")"; _dp="$REVIEW_DIR/$(basename "$_dp")"
      fi ;;
    esac
    _filed=$(sprintbias_human_test_file_failures "$_dp")
    _left=$(sprintbias_human_test_failures "$_dp" | grep -c . || true)
    if [ "${_filed:-0}" -gt 0 ] || [ "${_left:-0}" -gt 0 ]; then
      [ "${_filed:-0}" -gt 0 ] && echo "  Filed $_filed fix task(s) from your results. #$ONLY_ID stays open."
      [ "${_left:-0}" -gt 0 ] && echo "  ✗ $_left failure(s) under ## Results could not be filed; #$ONLY_ID stays open."
      echo "  The agents build them:  ./sprint.sh work"
      echo "  Once they land, re-run the failed checks, then:  ./sprint.sh promote --accept $ONLY_ID"
      exit 1
    fi
    if [ -n "$_held" ]; then
      echo "  ⊘ #$ONLY_ID  held — its fix tasks are not in done/ yet:"
      printf '%s' "$_held"
      exit 0
    fi
    mkdir -p "$DONE_DIR"
    move_file "$_dp" "$DONE_DIR/$(basename "$_dp")"
    echo "  ✓ #$ONLY_ID  deferred human test → done/  (your sign-off)"
    echo "Next: ./sprint.sh status"
    exit 0
  fi
  unset _dp
fi

# Person-only work (**Owner**: human, not a plan's human test) is the person's
# to close from whatever open folder it sits in: --accept moves it to done/ with
# no breaker and no tests (the person did the work); promote <id> names that step.
if [ -n "$ONLY_ID" ] && [ -z "$PLAN_ID" ]; then
  _pp=$(sprintbias_task_path "$ONLY_ID" 2>/dev/null || true)
  if [ -n "$_pp" ] && sprintbias_is_person_task "$_pp"; then
    _pst=$(sprintbias_task_stage "$ONLY_ID")
    if [ "$_pst" = "done" ]; then
      echo "#$ONLY_ID is already closed (done/)."
      exit 0
    fi
    if [ "$ACCEPT" -eq 0 ]; then
      echo "#$ONLY_ID is yours (**Owner**: human): only you can do it, so no test closes it."
      echo "Next: ./sprint.sh promote --accept $ONLY_ID   # once you have done it"
      exit 0
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  ✓ #$ONLY_ID  yours → would move $_pst/ → done/  (your sign-off)"
    else
      mkdir -p "$DONE_DIR"
      move_file "$_pp" "$DONE_DIR/$(basename "$_pp")"
      echo "  ✓ #$ONLY_ID  yours → done/ from $_pst/  (your sign-off)"
    fi
    echo "Next: ./sprint.sh status"
    exit 0
  fi
  unset _pp
fi

[ -d "$REVIEW_DIR" ] || [ -n "$PLAN_ID" ] || { echo "No $REVIEW_DIR/ — nothing to promote."; exit 0; }
mkdir -p "$DONE_DIR"
# A plan or full-queue promote runs the suite and breakers, so it owns the
# checkout; one task's sign-off beside a live run needs no lock.
if [ "$DRY_RUN" -eq 0 ] && { [ -n "$PLAN_ID" ] || [ -z "$ONLY_ID" ]; }; then
  sprintbias_run_lock promote
fi

# Doc follow-ups recorded in finished work become one backlog task before
# anything closes (a preview files nothing).
[ "$DRY_RUN" -eq 1 ] || sprintbias_file_doc_followups

# ── Gather review/ tasks (optionally a single id) ────────────────────
declare -a TASKS=()
while IFS= read -r f; do
  [ -f "$f" ] || continue
  sprintbias_is_task_name "$(basename "$f")" || continue
  if [ -n "$ONLY_ID" ]; then
    [ "$(basename "$f" | grep -oE '^[0-9]+')" = "$ONLY_ID" ] || continue
  fi
  # A plan's human test is the person's to run; it closes with promote plan:N.
  if sprintbias_is_human_task "$f"; then
    if [ -n "$ONLY_ID" ]; then
      _hp=$(sprintbias_meta_value "$f" "Plan" | tr -dc '0-9')
      echo "#$ONLY_ID is the human test for plan ${_hp:-?}: run its checks, write any"
      echo "failure under its ## Results, then close it with the plan:"
      echo "    ./sprint.sh promote plan:${_hp:-N}"
      exit 0
    fi
    continue
  fi
  TASKS+=("$f")
done < <(find "$REVIEW_DIR" -maxdepth 1 -name '*.md' -type f | sort -t/ -k4)

if [ ${#TASKS[@]} -eq 0 ] && [ -z "$PLAN_ID" ]; then
  if [ -n "$ONLY_ID" ]; then
    echo "No task #$ONLY_ID in $REVIEW_DIR/. Find it:  ./sprint.sh search $ONLY_ID"
  else
    echo "No tasks in $REVIEW_DIR/ to promote. Build some:  ./sprint.sh work"
  fi
  exit 0
fi

# Read the **Tests**: value (raw, may be `none` or a path list). Prefer the
# canonical **Tests** header; fall back to legacy **Proven by** for one
# compatibility window. Always exits 0 — a no-match under set -e must not kill
# the caller.
task_tests() {
  local v
  v=$( { grep -m1 -iE '^\*\*Tests\*\*:' "$1" 2>/dev/null || true; } \
    | sed 's/^[^:]*://; s/^[[:space:]]*//; s/[[:space:]]*$//' )
  if [ -z "$v" ]; then
    v=$( { grep -m1 -iE '^\*\*Proven by\*\*:' "$1" 2>/dev/null || true; } \
      | sed 's/^[^:]*://; s/^[[:space:]]*//; s/[[:space:]]*$//' )
  fi
  printf '%s' "$v"
}

# task_held_by FILE — the hold rule (see the header). A dependent must never
# reach done/ ahead of the work it needs. A prereq counts as satisfied ONLY
# under the shared rule sprintbias_dep_landed: in done/, or in review/ with a
# **Proof**: line. A
# review/ prereq without proof prints "in review, unproven"; every other
# classification (backlog/next/doing/blocked, folded, or missing) holds the
# dependent too. Uses sprintbias_classify_dep so a missing/folded id is
# classified, never assumed done. Prints one "#ID → reason" line per
# unsatisfied prereq; empty output means clear. Always exits 0 — a no-match
# under set -e must not kill the caller.
task_held_by() {
  local f="$1" raw kind id cls fixes fix
  # A rejected original closes only after every fix it names is in done/.
  for fix in $(sprintbias_held_fixes "$f"); do
    [ "$(sprintbias_classify_dep "$fix" missing)" = "done" ] \
      || printf 'fix #%s → %s (Held: closes after its fix is in done/)\n' "$fix" "$(sprintbias_classify_dep "$fix" missing)"
  done
  raw=$(sprintbias_meta_value "$f" "Depends on")
  [ -z "$raw" ] && return 0
  while read -r kind id; do
    [ "$kind" = "id" ] || continue
    cls=$(sprintbias_classify_dep "$id" missing)
    case "$cls" in
      review|done)
        # Landed (review/ + proof) or signed off (done/) releases the dependent.
        if ! sprintbias_dep_landed "$id"; then
          fixes=$(sprintbias_held_fixes "$(sprintbias_task_path "$id")" | sed 's/^/#/' | tr '\n' ' ')
          if [ -n "$fixes" ]; then
            printf '#%s → held (fix %snot landed)\n' "$id" "$fixes"
          else
            printf '#%s → %s\n' "$id" "$SPRINTBIAS_UNPROVEN_LABEL"
          fi
        fi
        ;;
      *) printf '#%s → %s\n' "$id" "$cls" ;;
    esac
  done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
  return 0
}

# unproven_note — printed once per run when any hold names a review/
# prerequisite without a proof line. Tasks that reached review/ before proof
# lines existed land here: sign them off (promote with **Tests**, or move to
# done/) or record proof, and their dependents release.
HELD_UNPROVEN=0
note_unproven() {
  case "$1" in *"$SPRINTBIAS_UNPROVEN_LABEL"*) HELD_UNPROVEN=1 ;; esac
}
unproven_note() {
  [ "$HELD_UNPROVEN" -eq 1 ] || return 0
  echo "  Note: a review/ prerequisite releases its dependents only with a proof line."
  echo "  Sign it off (./sprint.sh promote <id>, or move it to done/), or add"
  echo "  '**Proof**: YYYY-MM-DD · <test commands> · pass' under its ## Completed."
}

# Label prefix: "(dry-run) " only when the flag is set (DRY_RUN=0 is non-empty,
# so ${DRY_RUN:+…} would wrongly fire — test the value explicitly).
DRY_LABEL=""
[ "$DRY_RUN" -eq 1 ] && DRY_LABEL="(dry-run) "

# Cache test results within one run so a test shared by two tasks runs once.
# Keyed by path → "0" pass / non-zero fail. Bash 3.2 has no assoc arrays we can
# rely on across hosts, so use two parallel arrays.
declare -a RC_PATHS=() RC_CODES=()
run_test() {  # PATH [ARGS] — prints exit code, running each check at most once
  local p="$1" args="${2:-}" key i rc cmd a words=()
  key="$p${args:+ $args}"
  for i in "${!RC_PATHS[@]}"; do
    [ "${RC_PATHS[$i]}" = "$key" ] && { printf '%s' "${RC_CODES[$i]}"; return; }
  done
  cmd="$(sprintbias_test_cmd "$p")"
  # Arguments from the field are quoted one by one, never parsed as shell.
  read -r -a words <<< "$args" || true
  for a in ${words[@]+"${words[@]}"}; do cmd="$cmd $(printf '%q' "$a")"; done
  set +e
  # Output is kept per path so a failure can quote it in the task's Rework.
  bash -c "$cmd" > "$(test_log "$p" "$args")" 2>&1
  rc=$?
  set -e
  RC_PATHS+=("$key"); RC_CODES+=("$rc")
  printf '%s' "$rc"
}

# has_checks VALUE -> exit 0 when a **Tests** value names a script to run.
# Empty, `none` and prose-only fields name none: they wait for --accept.
# (Captured first: grep -q quitting early would SIGPIPE a pipe under pipefail.)
has_checks() {
  grep -q '^check' <<<"$(sprintbias_tests_entries "$1")"
}

# One log per check: the full path and its arguments, so scripts/test.sh and
# ios/scripts/test.sh (or one script with two argument sets) never share a log.
test_log() { printf '%s/promote-test-%s.log' "$TEST_LOG_DIR" "$(printf '%s' "$1${2:+ $2}" | tr -c 'A-Za-z0-9._-' '_')"; }

# A task whose Tests fail goes back to work: append a '## Rework (round N)'
# naming each failure with the lines that show it, then move it to next/. Pure
# shell: work gates a next/ task that lacks a READY stamp before it runs it.
# Leaves the **Reworked** counter alone: that is polish's round cap.
send_back() {
  local f="$1"; shift
  local round today w p a excerpt
  round=$(( $(grep -c '^## Rework' "$f" 2>/dev/null || true) + 1 ))
  today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  {
    printf '\n## Rework (round %s)\n\n' "$round"
    printf '**Why:** `promote` ran this task'"'"'s Tests on %s and they failed, so the\n' "$today"
    printf 'work has not landed. Fix the code, or, when later work changed what it\n'
    printf 'should do, update the test to match that later decision.\n\n**Improve:**\n'
    for w in "$@"; do
      p="${w%% → *}"
      if [ "$p" = "the breaker's case" ]; then
        printf -- '- [ ] **The breaker'"'"'s case passes** — the failure under ## Test log is fixed and its test passes.\n'
        continue
      fi
      a=""; case "$p" in *" "*) a="${p#* }"; p="${p%% *}" ;; esac
      printf -- '- [ ] **Tests pass: %s** — `%s` exits 0 (%s).\n' "$(basename "$p")" "$(sprintbias_test_cmd "$p")${a:+ $a}" "${w#* → }"
      excerpt=$({ grep -iE 'fail|error|✗|not ok|traceback|assert' "$(test_log "$p" "$a")" 2>/dev/null || true; } | head -3 | cut -c1-160)
      [ -n "$excerpt" ] && printf '      Hint: %s\n' "$(printf '%s' "$excerpt" | tr '\n' ';' | sed 's/;$//; s/;/; /g')"
    done
  } >> "$f"
  move_file "$f" "$NEXT_DIR/$(basename "$f")"
  SENT_TO="next/"
}

# ═════════════════════════════════════════════════════════════════════
# MODE: plan:N — the sign-off batch. A plan signs off as one unit:
#   1. only a plan that reads review (every member landed, no open fix task)
#      and that polish left green on this code proceeds;
#   2. it shows the plan's human test (created or refreshed here from every
#      ## Signoff (human) and ### Assumptions) and asks once — "y" moves every
#      member and the human test to done/. No answer moves nothing: humans
#      own done/.
# At any state, each '- fail: …' line under the human test's ## Results is
# filed as a fix task first, so what the person found reaches the agents.
# ═════════════════════════════════════════════════════════════════════

# signoff_items FILE — the ## Signoff (human) body, comments and blank lines
# dropped. An old task with no such section prints nothing.
signoff_items() {
  awk '
    /^## Signoff \(human\)[[:space:]]*$/ { cap = 1; next }
    cap && /^## / { exit }
    !cap { next }
    incom { if (index($0, "-->")) incom = 0; next }
    {
      gsub(/<!--.*-->/, "")
      if (index($0, "<!--")) { sub(/<!--.*/, ""); incom = 1 }
      if ($0 ~ /[^[:space:]]/ && $0 !~ /^[[:space:]]*-[[:space:]]*\[[ xX]\][[:space:]]*$/) print
    }
  ' "$1" 2>/dev/null
}

# promote_checks FILE… — run the policy docs' Check: lines once
# for this invocation, before any Tests. A failure prints the report and exits
# 1 with nothing moved; a pass marks FILEs' **Checks:** failing line pass.
# --dry-run lists them. No checks: no output.
promote_checks() {
  local list f
  list="$(sprintbias_policy_checks)"
  [ -n "$list" ] || return 0
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  (dry-run) Checks would run:"
    printf '%s\n' "$list" | awk -F'\t' '{ printf "    %s (%s): %s\n", ($2 == "" ? "(no rule)" : $2), $1, $3 }'
    echo ""
    return 0
  fi
  if ! sprintbias_run_checks "$list"; then
    echo "  ✗ Checks failing — nothing moved; every task stays in review/:"
    printf '%s' "$SPRINTBIAS_CHECKS_REPORT" | sed 's/^/    /'
    echo ""
    echo "  Fix the code (the Fix check: task, or ./sprint.sh work), then: ./sprint.sh promote"
    exit 1
  fi
  echo "  ✓ Checks: $SPRINTBIAS_CHECKS_N passed"
  echo ""
  for f in "$@"; do
    [ -f "$f" ] && grep -q '^\*\*Checks:\*\* failing' "$f" || continue
    sed 's/^\*\*Checks:\*\* failing.*$/**Checks:** pass/' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  done
}

if [ -n "$PLAN_ID" ]; then
  if [ -n "$ONLY_ID" ] || [ "$AUDIT" -eq 1 ] || [ "$MOVE" -eq 1 ] || [ "$REJECT" -eq 1 ]; then
    echo "✗ plan:N stands alone (only --dry-run or --test-later may join it): ./sprint.sh promote plan:$PLAN_ID" >&2
    exit 2
  fi
  PLAN_FILE=$(sprintbias_find_plan "$PLAN_ID") || {
    echo "✗ No plan #$PLAN_ID in $PLANS_DIR/." >&2; exit 1; }
  STATE=$(sprintbias_plan_state "$PLAN_FILE")

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ promote plan:$PLAN_ID  sign-off batch — $(task_title "$PLAN_FILE" | sed 's/^Plan [0-9]*: *//')"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""

  if [ "$STATE" = "done" ]; then
    echo "  Plan $PLAN_ID reads done: every member is in done/."
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  (dry-run) Nothing moved. Close it:  ./sprint.sh promote plan:$PLAN_ID"
      exit 0
    fi
    printf '  Close plan %s and retire it into docs/history/? [y/N] ' "$PLAN_ID"
    ANSWER=""
    read -r ANSWER || true
    echo ""
    case "$ANSWER" in
      y|Y|yes|YES|Yes) exec bash "$_SPRINTBIAS_LIB_DIR/scripts/plan-done.sh" "$PLAN_ID" ;;
    esac
    echo "  Not closed. Close it:  ./sprint.sh promote plan:$PLAN_ID   (or ./sprint.sh plan done $PLAN_ID)"
    exit 0
  fi
  # ── --test-later: the plan closes now, its human test runs later ─────
  if [ "$TEST_LATER" -eq 1 ]; then
    if [ "$DRY_RUN" -eq 1 ]; then HT=$(sprintbias_plan_human_test "$PLAN_FILE")
    else HT=$(sprintbias_plan_ensure_human_test "$PLAN_FILE") || exit 1; fi
    case "$HT" in "$DONE_DIR"/*) HT="" ;; esac
    if [ -z "$HT" ]; then
      _dht=$(sprintbias_plan_deferred_human_test "$PLAN_FILE")
      if [ -n "$_dht" ]; then echo "  Human test #$(task_id "$_dht") is already set aside for later."
      elif [ "$DRY_RUN" -eq 1 ] && [ -n "$(sprintbias_plan_human_checks "$PLAN_FILE")" ]; then
        echo "  (dry-run) A human test would be made from the plan's checks and set aside: off the plan, parked in review/."
      else echo "  Plan $PLAN_ID has no open human test to set aside."; fi
    elif [ "$DRY_RUN" -eq 1 ]; then
      echo "  (dry-run) Human test #$(task_id "$HT") would be set aside: off the plan, parked in review/."
    else
      HT=$(sprintbias_defer_human_test "$PLAN_FILE" "$HT")
      echo "  Human test #$(task_id "$HT") set aside for later: $HT"
      echo "    The plan closes without it. When you have run it:  ./sprint.sh promote --accept $(task_id "$HT")"
    fi
    echo ""
    unset _dht
  fi

  # ── The human's results come back as agent work ──────────────────────
  HT=$(sprintbias_plan_human_test "$PLAN_FILE")
  if [ -n "$HT" ]; then
    echo "  Human test #$(task_id "$HT"): reading ## Results"
    if [ "$DRY_RUN" -eq 1 ]; then
      FAILS=$(sprintbias_human_test_failures "$HT" | grep -c . || true)
      if [ "${FAILS:-0}" -gt 0 ]; then
        echo "  (dry-run) $FAILS failure(s) under ## Results would become fix tasks. Nothing ran and nothing moved."
        exit 0
      fi
      echo ""
    else
    FILED=$(sprintbias_human_test_file_failures "$HT")
    if [ "${FILED:-0}" -gt 0 ]; then
      echo ""
      echo "  Filed $FILED fix task(s) from your results. Nothing moved."
      echo "  The agents build them:  ./sprint.sh work   (or a crew lane)"
      echo "  When the plan lands again, re-run your test, then:  ./sprint.sh promote plan:$PLAN_ID"
      exit 1
    fi
    echo ""
    fi
  fi

  if [ "$STATE" != "review" ]; then
    # The word bare plan check prints (next, doing, blocked, ...); called
    # directly so its globals survive.
    sprintbias_plan_summary "$PLAN_FILE" >/dev/null
    echo "  Plan $PLAN_ID reads $SPRINTBIAS_PLAN_WORD, not review. Sign-off waits for every member to land"
    echo "  (review/ with a proof line) and every fix task to close. Still open:"
    # An open fix task is usually also a plan member; list it once, as a fix.
    OPEN_FIXES=$(sprintbias_plan_open_fixes "$PLAN_FILE")
    FIX_IDS=" $(printf '%s\n' "$OPEN_FIXES" | awk '{print $1}' | tr '\n' ' ') "
    for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
      st=$(sprintbias_member_standing "$mid")
      case "$st" in
        landed|signed-off|human) ;;
        held)     echo "    #$mid  $(sprintbias_held_label "$mid")" ;;
        unproven) echo "    #$mid  $SPRINTBIAS_UNPROVEN_LABEL — add its **Proof**: line" ;;
        missing)  echo "    #$mid  missing — no task file" ;;
        *)        case "$FIX_IDS" in *" $mid "*) continue ;; esac
                  echo "    #$mid  open — $(sprintbias_task_stage "$mid")/  $(task_title "$(sprintbias_task_path "$mid")")" ;;
      esac
    done
    while read -r fid target; do
      [ -n "$fid" ] && echo "    fix #$fid for #$target  open — $(sprintbias_task_stage "$fid")/"
    done <<EOF
$OPEN_FIXES
EOF
    echo ""
    echo "  Nothing ran and nothing moved. Re-run once they land:  ./sprint.sh promote plan:$PLAN_ID"
    exit 0
  fi

  # Never beside a live work run: polish and sign-off wait for it.
  if LIVE=$(sprintbias_plan_live_member "$PLAN_FILE"); then
    echo "  Held — #$LIVE is still in a live work run. Nothing moved. When that run ends:  ./sprint.sh promote plan:$PLAN_ID"
    exit 0
  fi

  # The human test gathers every person-only check; refreshed so assumptions
  # recorded since plan start are on it. Created here for an older plan.
  if [ "$DRY_RUN" -eq 1 ]; then HT=$(sprintbias_plan_human_test "$PLAN_FILE")
  else HT=$(sprintbias_plan_ensure_human_test "$PLAN_FILE") || exit 1; fi

  # ── Batch: landed members in review/, in dependency order ──────────
  BATCH=" "
  for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
    [ "$(sprintbias_member_standing "$mid")" = "landed" ] && BATCH="$BATCH$mid "
  done
  # Edges: in-batch **Depends on** ids and **Held** fixes come first.
  ORDER=""; REMAIN="$BATCH"
  while [ -n "${REMAIN// /}" ]; do
    ready=""
    for mid in $REMAIN; do
      mpath=$(sprintbias_task_path "$mid")
      waits=0
      for pre in $(sprintbias_iter_id_list "$(sprintbias_meta_value "$mpath" "Depends on")" | awk '$1=="id"{print $2}') \
                 $(sprintbias_held_fixes "$mpath"); do
        case "$REMAIN" in *" $pre "*) [ "$pre" != "$mid" ] && waits=1 ;; esac
      done
      [ "$waits" -eq 0 ] && ready="$ready$mid "
    done
    [ -n "$ready" ] || ready="$REMAIN"   # a cycle: keep plan order rather than loop
    for mid in $ready; do ORDER="$ORDER$mid "; REMAIN="${REMAIN/ $mid / }"; done
  done
  # Open person-only members (the person's own steps) and the human test
  # close last, with the batch: approving says the person did them.
  for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
    mpath=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
    case "$mpath" in "$DONE_DIR"/*) continue ;; esac
    sprintbias_is_person_task "$mpath" && ORDER="$ORDER$mid "
  done
  [ -n "$HT" ] && ORDER="$ORDER$(task_id "$HT") "

  # A prerequisite outside the batch still holds the close (same gate as
  # promote <id>); in-batch prerequisites and fixes move together.
  OUTSIDE=""
  for mid in $ORDER; do
    while IFS= read -r hr; do
      [ -n "$hr" ] || continue
      hid=$(printf '%s' "$hr" | grep -oE '[0-9]+' | head -1)
      case "$BATCH" in *" $hid "*) continue ;; esac
      OUTSIDE="$OUTSIDE    #$mid waits on $hr
"
    done <<EOF
$(task_held_by "$(sprintbias_task_path "$mid")")
EOF
  done
  if [ -n "$OUTSIDE" ]; then
    echo "  Held — a prerequisite outside the plan is not landed or signed off:"
    printf '%s' "$OUTSIDE"
    echo ""
    echo "  Nothing ran and nothing moved. Close those first, then:  ./sprint.sh promote plan:$PLAN_ID"
    exit 0
  fi

  N_BATCH=$(printf '%s' "$ORDER" | wc -w | tr -d ' ')
  echo "  Plan $PLAN_ID reads review. $N_BATCH task(s) to sign off, in dependency order:"
  for mid in $ORDER; do
    echo "    #$mid  $(task_title "$(sprintbias_task_path "$mid")")"
  done
  echo ""
  CHECK_FILES=()
  for mid in $ORDER; do CHECK_FILES+=("$(sprintbias_task_path "$mid")"); done
  promote_checks "${CHECK_FILES[@]}"
  # Sign-off only: polish ran the suite and the fixing pass on this code.
  if sprintbias_polish_fresh "plan-$PLAN_ID"; then
    read -r _ _at < "docs/tmp/polish-plan-$PLAN_ID.pass" || true
    echo "  ✓ Polished $_at: suite green, nothing left to fix."
  else
    echo "  Not polished on this code yet: polish runs the suite and fixes what it finds."
    echo "  Nothing moved. Run:  ./sprint.sh polish plan:$PLAN_ID   (or ./sprint.sh work plan $PLAN_ID)"
    exit 1
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  (dry-run) Nothing moved. Sign off:  ./sprint.sh promote plan:$PLAN_ID"
    exit 0
  fi
  echo ""

  # ── Is the plan ready to close? The steps, then one approval ────────
  if [ -n "$HT" ]; then
    echo "  Human test #$(task_id "$HT") — run these, then approve once:"
    echo "    $HT"
    echo ""
    signoff_items "$HT" | sed 's/^/    /'
  else
    echo "  No human checks: no member or the plan lists a Signoff (human) item."
  fi
  echo ""
  echo "  Is plan $PLAN_ID ready to close? Before you answer y:"
  sprintbias_plan_close_steps "$PLAN_FILE" here
  echo ""
  printf '  Close plan %s: move %s task(s) to done/ and retire the plan? [y/N] ' "$PLAN_ID" "$N_BATCH"
  ANSWER=""
  read -r ANSWER || true
  echo ""
  case "$ANSWER" in
    y|Y|yes|YES|Yes) ;;
    *)
      echo "  Not closed — nothing moved. Re-run and answer y to close it:"
      echo "      ./sprint.sh promote plan:$PLAN_ID"
      if [ -n "$HT" ]; then
        echo "  Something failed? Write '- fail: <what you saw>' under ## Results in"
        echo "  $HT and re-run: each line becomes a fix task the agents build."
      fi
      exit 0 ;;
  esac
  sprintbias_file_doc_followups
  for mid in $ORDER; do
    mpath=$(sprintbias_task_path "$mid")
    move_file "$mpath" "$DONE_DIR/$(basename "$mpath")"
    echo "  ✓ #$mid → done/"
  done
  echo ""
  if [ "$(sprintbias_plan_state "$PLAN_FILE")" = "done" ]; then
    exec bash "$_SPRINTBIAS_LIB_DIR/scripts/plan-done.sh" "$PLAN_ID"
  fi
  echo "  Plan $PLAN_ID reads $(sprintbias_plan_state "$PLAN_FILE"). Retire it:  ./sprint.sh plan done $PLAN_ID"
  exit 0
fi

# ═════════════════════════════════════════════════════════════════════
# MODE: audit — AI acceptance judge (opt-in). Judges each review/ task's
# Success criteria (protocol docs/sprintbias/ai/accept.md) and, only under
# --move, closes the DONE ones review/ → done/. The Depends-on hold gate still
# applies: a DONE task whose prerequisite is open is held, never moved.
# ═════════════════════════════════════════════════════════════════════
if [ "$AUDIT" -eq 1 ]; then
  PROTOCOL="docs/sprintbias/ai/accept.md"
  if [ ! -f "$PROTOCOL" ]; then
    echo "✗ Protocol file missing: $PROTOCOL" >&2
    exit 1
  fi
  AI_MODE="$(sprintbias_ai_mode)"
  MODEL="$(sprintbias_tier_model ACCEPT)"
  TOOLS="Read,Grep,Glob,Bash"    # acceptance is read-only — the judge writes nothing
  PERMISSIONS="auto"
  MAX_TURNS="${SPRINTBIAS_AUDIT_MAX_TURNS:-30}"
  LOG_DIR="docs/tmp"
  mkdir -p "$LOG_DIR"

  MOVE_LABEL="report-only"
  [ "$MOVE" -eq 1 ] && MOVE_LABEL="--move: DONE → done/"

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ promote --audit  review/ acceptance judge ($MOVE_LABEL)"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  # --move closes tasks, so the checks gate it like any sign-off.
  [ "$MOVE" -eq 1 ] && promote_checks "${TASKS[@]}"

  # Build the per-task accept prompt. Success criteria + ## Completed are the
  # yardstick; the changed-file list is a trust aid, so a missing manifest is not
  # fatal here (unlike --code) — the judge falls back to ## Completed.
  _accept_prompt() {
    local task_file="$1"
    sprintbias_change_manifest "$task_file"
    local changed="$SPRINTBIAS_CHANGED_FILES" ctx="$SPRINTBIAS_CONTEXT_SOURCE"
    local orient; orient="$(sprintbias_orient)
$(sprintbias_policy audit)"
    local changed_block
    if [ -n "$changed" ]; then
      changed_block="CHANGED FILES (source: $ctx):
$changed"
    else
      changed_block="CHANGED FILES: none detected ($ctx). Judge from the task's
## Completed section and Done when (automated), confirming against git history."
    fi
    cat <<PROMPT
Acceptance judge on ONE finished task.
${orient}

You judge ONE thing: is this task's ## Done when (automated) met by the work
that landed (an older ## Success criteria reads as it)? You never edit anything — your only output is the verdict.

PROTOCOL ($PROTOCOL):
---
$(<"$PROTOCOL")
---

TASK FILE: $task_file

ORIGINAL TASK:
---
$(<"$task_file")
---

$changed_block

End with a '## Acceptance' section, then your VERY LAST line must be the verdict
and nothing after it:
VERDICT: DONE | VERDICT: NOT-DONE — <the unmet criterion>
PROMPT
  }

  # ── emit: hand the sweep to the surrounding agent ──────────────────
  if [ "$AI_MODE" = "emit" ]; then
    _orient="$(sprintbias_orient)
$(sprintbias_policy audit)"
    _task_list=""
    for f in "${TASKS[@]}"; do _task_list="${_task_list}
- ${f}"; done

    _move_rule="Move NOTHING. This is a report-only run (no --move): for each task
print its id and the subagent's verdict (DONE / NOT-DONE + reason), then stop.
Tell the developer to re-run with --move to close the DONE ones."
    if [ "$MOVE" -eq 1 ]; then
      _move_rule="For each task, route by the subagent's verdict:
   - DONE  → close it: git mv $REVIEW_DIR/<file> $DONE_DIR/<file> || mv (fallback).
             First confirm no open **Depends on** prerequisite (a prereq not in
             done/, and not in review/ with a **Proof**: line under ## Completed,
             HOLDS the task — leave it in review/ and say so).
   - NOT-DONE → leave it in $REVIEW_DIR/ and print the unmet criterion."
    fi

    _RULES="Follow $PROTOCOL exactly. Judge ACCEPTANCE only — are the task's
Done when (automated) met by what landed (an older ## Success criteria reads
as it)? You never edit anything. End with:
VERDICT: DONE | VERDICT: NOT-DONE — <unmet criterion>."

    # Summary tail — value check, not ${MOVE:+…} (MOVE=0 is a non-empty string).
    _summary_tail="DONE vs NOT-DONE"
    [ "$MOVE" -eq 1 ] && _summary_tail="DONE vs NOT-DONE and how many moved to done/"

    if sprintbias_orchestration_capable; then
      sprintbias_run -p "You are running the SprintBias promote --audit queue:
${#TASKS[@]} finished task(s) in review/ to judge for acceptance.
${_orient}

Judge each task in $(sprintbias_subagent_own_fresh polish) so contexts never mix.
You are the orchestrator — the subagents judge; you route the files.

For EACH task file below:
1. Launch a subagent whose entire instruction is:
     \"Acceptance judge on ONE finished task. Read the task file at <path> and
      judge it. $(sprintbias_subagent_no_nest)
$_RULES\"
2. When it returns, $_move_rule

Tasks (in order):$_task_list

When every task is judged, report a one-line summary: how many $_summary_tail.
Then one line per NOT-DONE task: ./sprint.sh promote --reject <id> \"what is missing\"
End with the next command (./sprint.sh status when nothing else is left)."
    else
      sprintbias_run -p "You are running the SprintBias promote --audit queue:
${#TASKS[@]} finished task(s) in review/ to judge for acceptance.
${_orient}

Work the tasks ONE AT A TIME, in the listed order. You have no subagent tool, so
you are the judge — after each task, reset your focus and start the next clean.

For EACH task file below:
1. Read the task file at <path> and judge it.
$_RULES
2. $_move_rule

Tasks (in order):$_task_list

When every task is judged, report a one-line summary: how many $_summary_tail.
Then one line per NOT-DONE task: ./sprint.sh promote --reject <id> \"what is missing\"
End with the next command (./sprint.sh status when nothing else is left)."
    fi
    exit 0
  fi

  # ── exec: headless loop, one judge per task, serialized ────────────
  if ! command -v "$SPRINTBIAS_CLI" &>/dev/null; then
    echo "✗ AI CLI '$SPRINTBIAS_CLI' not found in PATH" >&2
    echo "  Edit docs/sprintbias/config to change CLI, or install the tool." >&2
    exit 1
  fi

  _model_args=(); [ -n "$MODEL" ] && _model_args=(--model "$MODEL")
  _budget_args=()
  if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_AUDIT:-}" ]; then
    _budget_args=(--budget "$SPRINTBIAS_BUDGET_AUDIT")
  fi

  A_DONE=0; A_NOTDONE=0; A_MOVED=0; A_HELD=0; A_UNCLEAR=0

  declare -a A_NOTDONE_IDS=()
  N=0; TOTAL=${#TASKS[@]}
  for f in "${TASKS[@]}"; do
    name=$(basename "$f")
    id=$(echo "$name" | grep -oE '^[0-9]+' || true)
    N=$((N + 1))
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "▸ Audit $N/$TOTAL: #$id  $name"

    LOG_FILE="$(sprintbias_log_path promote-audit "$name")"
    sprintbias_run -p "$(_accept_prompt "$f")" \
      ${_model_args[@]+"${_model_args[@]}"} \
      ${_budget_args[@]+"${_budget_args[@]}"} \
      --tools "$TOOLS" \
      --permissions "$PERMISSIONS" \
      --max-turns "$MAX_TURNS" \
      --output-format json > "$LOG_FILE" 2>/dev/null || true

    # One read of the run: outcome + the text to grep a verdict from. A judge
    # that aborted (max-turns / never started) produced no verdict for a very
    # different reason than one that answered oddly — say which, and leave the
    # task in review/ rather than blaming the verdict parse.
    sprintbias_interpret_run "$LOG_FILE"
    if [ "$SPRINTBIAS_RUN_OUTCOME" != "finished" ]; then
      A_UNCLEAR=$((A_UNCLEAR + 1))
      echo "  ⚠ #$id  judge did not finish — $(sprintbias_run_hint "$SPRINTBIAS_RUN_OUTCOME"). Left in review/. See $LOG_FILE"
      continue
    fi

    VERDICT=$(printf '%s' "$SPRINTBIAS_RUN_VERDICT_TEXT" | sprintbias_parse_verdict 'DONE|NOT-DONE')
    # NOT-DONE contains DONE as a substring — parse_verdict returns the first
    # token it matched, so guard the order explicitly.
    if grep -qiE 'VERDICT:[[:space:]]*NOT-DONE' <<<"$SPRINTBIAS_RUN_VERDICT_TEXT"; then
      VERDICT="NOT-DONE"
    fi

    if [ "$VERDICT" = "DONE" ]; then
      held=$(task_held_by "$f")
      if [ -n "$held" ]; then
        echo "  ⊘ #$id  DONE but held in review/ — waits for:"
        while IFS= read -r hr; do
          case "$hr" in
            "") ;;
            fix*|*"→ held ("*) echo "        $hr" ;;
            *) echo "        $hr  (needs review/ with proof, or done/)" ;;
          esac
        done <<EOF
$held
EOF
        A_HELD=$((A_HELD + 1))
        note_unproven "$held"
      elif [ "$MOVE" -eq 1 ]; then
        move_file "$f" "$DONE_DIR/$name"
        echo "  ✓ #$id  DONE → done/"
        A_DONE=$((A_DONE + 1)); A_MOVED=$((A_MOVED + 1))
      else
        echo "  ✓ #$id  DONE → would move to done/ (re-run with --move)"
        A_DONE=$((A_DONE + 1))
      fi
    elif [ "$VERDICT" = "NOT-DONE" ]; then
      # Strip through "NOT-DONE" then any leading punctuation/space (an em-dash is
      # multibyte, so drop non-alphanumeric leading bytes rather than match it).
      reason=$(printf '%s' "$SPRINTBIAS_RUN_VERDICT_TEXT" | grep -iE 'VERDICT:[[:space:]]*NOT-DONE' | head -1 | sed 's/.*NOT-DONE//; s/^[^[:alnum:]]*//')
      echo "  ○ #$id  NOT-DONE — stays in review/${reason:+: $reason}"
      A_NOTDONE=$((A_NOTDONE + 1))
      A_NOTDONE_IDS+=("$id")
    else
      A_UNCLEAR=$((A_UNCLEAR + 1))
      echo "  ? #$id  judge finished with no VERDICT token — left in review/. See $LOG_FILE"
    fi
  done

  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  if [ "$MOVE" -eq 1 ]; then
    echo "▸ audit: $A_MOVED moved → done/, $A_NOTDONE not-done, $A_HELD held (dep), $A_UNCLEAR unclear"
  else
    echo "▸ audit: $A_DONE done, $A_NOTDONE not-done, $A_HELD held (dep), $A_UNCLEAR unclear — moved nothing"
    [ "$A_DONE" -gt 0 ] && echo "  Close the $A_DONE DONE task(s):  ./sprint.sh promote --audit --move${ONLY_ID:+ $ONLY_ID}"
  fi
  for nid in ${A_NOTDONE_IDS[@]+"${A_NOTDONE_IDS[@]}"}; do
    echo "  #$nid is not done — send it back:  ./sprint.sh promote --reject $nid \"what is missing\""
  done
  [ "$A_UNCLEAR" -gt 0 ] && echo "  No verdict for $A_UNCLEAR task(s) — re-judge:  ./sprint.sh promote --audit${ONLY_ID:+ $ONLY_ID}"
  if [ "$A_DONE" -eq 0 ] && [ "$A_NOTDONE" -eq 0 ] && [ "$A_UNCLEAR" -eq 0 ] || [ "$MOVE" -eq 1 ]; then
    echo "  Next: ./sprint.sh status   # see what is left to build or sign off"
  fi
  unproven_note
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  exit 0
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ promote  ${DRY_LABEL}review/ → done/ (test-gated)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── The breaker, before sign-off, on each task this run could close ──
BREAK_FILES=()
for f in "${TASKS[@]}"; do
  # Overwritten work closes as it stands; there is nothing current to break.
  grep -q '^\*\*Overwritten\*\*:' "$f" 2>/dev/null && continue
  [ -z "$(task_held_by "$f")" ] || continue
  # BREAK=plan: a plan member is broken in its plan's polish pass; a task
  # in no plan keeps this one when polish has not broken it (sprintbias_break_task).
  sprintbias_break_task "$f" || continue
  _t=$(task_tests "$f")
  if [ "$ACCEPT" -eq 1 ] || has_checks "$_t"; then
    BREAK_FILES+=("$f")
  fi
done
unset _t
sprintbias_break_signoff "$BREAK_JOBS" "$DRY_RUN" ${BREAK_FILES[@]+"${BREAK_FILES[@]}"}
[ "$DRY_RUN" -eq 1 ] || sprintbias_lift_edges ${BREAK_FILES[@]+"${BREAK_FILES[@]}"}
if [ "$SPRINTBIAS_BREAK_EMIT" -eq 1 ]; then
  echo ""
  _again="./sprint.sh promote"; [ "$ACCEPT" -eq 1 ] && _again="$_again --accept"
  echo "  Nothing moved. Then:  $_again${ONLY_ID:+ $ONLY_ID}"
  exit 0
fi
[ ${#BREAK_FILES[@]} -gt 0 ] && echo ""
promote_checks ${TASKS[@]+"${TASKS[@]}"}

PROMOTED=0; FAILED=0; SKIPPED=0; HELD=0
declare -a PROMOTED_IDS=()
declare -a FAILED_IDS=()
SENT_TO=""
TEST_LOG_DIR="docs/tmp"; mkdir -p "$TEST_LOG_DIR"
declare -a SKIP_IDS=()   # skipped (no Tests) ids — each gets its --accept line

for f in "${TASKS[@]}"; do
  name=$(basename "$f")
  id=$(echo "$name" | grep -oE '^[0-9]+' || true)
  proven=$(task_tests "$f")

  # Polish found later work replaced this task's work (**Overwritten**). Its
  # Tests may test code that no longer exists, so close it without running
  # them; holding it would hold back the work that replaced it.
  if grep -q '^\*\*Overwritten\*\*:' "$f" 2>/dev/null; then
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  ✓ #$id  overwritten by later work → would move to done/"
    else
      move_file "$f" "$DONE_DIR/$name"
      echo "  ✓ #$id  overwritten by later work → done/"
    fi
    PROMOTED=$((PROMOTED + 1))
    PROMOTED_IDS+=("$id")
    continue
  fi

  # The breaker found a failure it could not fix and removed the proof line.
  case " $SPRINTBIAS_BREAK_LOST " in *" $id "*)
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  ↩ #$id  the breaker found a failure it could not fix → would go back to next/"
    else
      send_back "$f" "the breaker's case → it found a failure it could not fix; see ## Test log"
      echo "  ↩ #$id  the breaker found a failure it could not fix → $SENT_TO (see ## Test log)"
    fi
    FAILED=$((FAILED + 1))
    FAILED_IDS+=("$id")
    continue ;;
  esac

  # A rejected original (**Held**) is held before anything else, so the
  # no-Tests hint never invites a hand move ahead of its fix.
  held=""
  [ -n "$(sprintbias_held_fixes "$f")" ] && held=$(task_held_by "$f")
  if [ -n "$held" ]; then
    echo "  ⊘ #$id  held in review/ — waits for:"
    while IFS= read -r hr; do
      [ -n "$hr" ] && echo "        $hr"
    done <<EOF
$held
EOF
    HELD=$((HELD + 1))
    continue
  fi

  # No field, an explicit `none`, or prose naming no script → not automatable.
  # --accept is the person's sign-off and closes it (holds still apply);
  # otherwise it waits.
  if ! has_checks "$proven"; then
    if [ "$ACCEPT" -eq 1 ]; then
      held=$(task_held_by "$f")
      if [ -n "$held" ]; then
        echo "  ⊘ #$id  held in review/ — waits for:"
        while IFS= read -r hr; do
          [ -n "$hr" ] && echo "        $hr"
        done <<EOF
$held
EOF
        HELD=$((HELD + 1))
        note_unproven "$held"
        continue
      fi
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "  ✓ #$id  accepted → would move to done/  (your sign-off)"
      else
        move_file "$f" "$DONE_DIR/$name"
        echo "  ✓ #$id  accepted → done/  (your sign-off)"
      fi
      PROMOTED=$((PROMOTED + 1))
      PROMOTED_IDS+=("$id")
      continue
    fi
    case "$(printf '%s' "$proven" | tr '[:upper:]' '[:lower:]')" in
      ""|none|n/a|-) echo "  ○ #$id  no **Tests** — waits for your sign-off:  ./sprint.sh promote --accept $id" ;;
      *) echo "  ○ #$id  **Tests** names no script (\"$proven\") — waits for your sign-off:  ./sprint.sh promote --accept $id" ;;
    esac
    SKIPPED=$((SKIPPED + 1))
    SKIP_IDS+=("$id")
    continue
  fi

  # Depends-on gate: a task with green Tests still may not close while a
  # prerequisite is open. Hold it (do not run its tests, do not move) and name
  # each unsatisfied prereq with its stage. Self-clearing on a later run.
  held=$(task_held_by "$f")
  if [ -n "$held" ]; then
    echo "  ⊘ #$id  held in review/ — waits for:"
    while IFS= read -r hr; do
      case "$hr" in
        "") ;;
        fix*|*"→ held ("*) echo "        $hr" ;;
        *) echo "        $hr  (needs review/ with proof, or done/)" ;;
      esac
    done <<EOF
$held
EOF
    HELD=$((HELD + 1))
    note_unproven "$held"
    continue
  fi

  # One check per script the field names (sprintbias_tests_entries, the same
  # reading validate reports on); prose in the field runs nothing.
  all_green=1
  declare -a why=()
  while IFS=$'\t' read -r kind p args; do
    [ "$kind" = check ] || continue
    # Guardrail: only run scripts under a test root (docs/tests/ + TEST_ROOTS).
    # A script elsewhere is a mis-authored field, not a licence to run it.
    if ! sprintbias_test_in_root "$p"; then
      all_green=0; why+=("$p → not under a test root ($(sprintbias_test_roots | tr '\n' ' ' | sed 's/ $//'))"); continue
    fi
    if [ ! -f "$p" ]; then
      all_green=0; why+=("$p → test file not found"); continue
    fi
    rc=$(run_test "$p" "$args")
    if [ "$rc" -ne 0 ]; then
      all_green=0; why+=("$p${args:+ $args} → FAIL (exit $rc)")
    fi
  done <<EOF
$(sprintbias_tests_entries "$proven")
EOF

  if [ "$all_green" -eq 1 ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  ✓ #$id  proven green → would move to done/  [$proven]"
    else
      move_file "$f" "$DONE_DIR/$name"
      echo "  ✓ #$id  proven green → done/  [$proven]"
    fi
    PROMOTED=$((PROMOTED + 1))
    PROMOTED_IDS+=("$id")
  else
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  ↩ #$id  tests fail → would go back to next/ with a Rework item:"
    else
      send_back "$f" "${why[@]}"
      echo "  ↩ #$id  tests fail → $SENT_TO with a Rework item:"
    fi
    for w in "${why[@]}"; do echo "        $w"; done
    FAILED=$((FAILED + 1))
    FAILED_IDS+=("$id")
  fi
  unset why
done

# ── Closing: what each outcome means, then one result line and Next ─
# Skips are not failures (exit 0) but they leave a dead-end-looking summary
# unless we say what to do next — same contract work prints when it lands
# tasks in review/ with Tests: none.
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
unproven_note
if [ "$SKIPPED" -gt 0 ]; then
  echo ""
  echo "  Skipped = **Tests** is missing, \`none\`, or names no script. promote only moves"
  echo "  review/ → done/ when the field names test scripts and every one exits 0."
  echo ""
  echo "  Try each one; happy with it? Close it with your sign-off:"
  for sid in "${SKIP_IDS[@]}"; do
    echo "      ./sprint.sh promote --accept $sid"
  done
  echo "    Auto next time — edit the task header, then re-run promote:"
  echo "      **Tests**: docs/tests/<suite>.sh"
fi
if [ "$FAILED" -gt 0 ]; then
  echo ""
  echo "  Sent back = a named suite exited non-zero, the file is missing, or the path"
  echo "  is outside every test root. Each went back to work with a '## Rework' item"
  echo "  naming the failure; work fixes it and lands it in review/ again."
fi
if [ "$HELD" -gt 0 ]; then
  echo ""
  echo "  Held = a **Depends on** prerequisite has not landed (review/ with a"
  echo "  **Proof**: line, or done/), or a fix named on the task's **Held** line is"
  echo "  not in done/. A dependent never reaches done/ ahead of the work it needs."
  echo "  Land the prerequisite (or close the fix) and re-run: it releases itself."
fi

# ── Name plans now fully in done/ so they can be retired ─────────────
declare -a RETIRABLE=()
if [ "$PROMOTED" -gt 0 ] && [ "$DRY_RUN" -eq 0 ] && [ -d "$PLANS_DIR" ]; then
  # The one plan listing and member reader (lib.sh), so a padded id (007-x.md,
  # #007) or a note file reads here as it does in plan check and status.
  while IFS= read -r plan; do
    [ -f "$plan" ] || continue
    pid=$(sprintbias_plan_file_id "$plan")
    members=$(sprintbias_plan_member_ids "$plan")
    [ -n "$members" ] || continue
    all_done=1
    for m in $members; do
      [ -n "$(find "$DONE_DIR" -maxdepth 1 -name "${m}-*.md" 2>/dev/null | head -1)" ] || { all_done=0; break; }
    done
    [ "$all_done" -eq 1 ] && RETIRABLE+=("$pid")
  done <<EOF
$(sprintbias_plan_files 2>/dev/null)
EOF
  if [ ${#RETIRABLE[@]} -gt 0 ]; then
    echo ""
    echo "  Plans now fully in done/ — retire with:"
    for pid in "${RETIRABLE[@]}"; do echo "    ./sprint.sh plan done $pid"; done
  fi
fi

# One plain result line, then the one next command (dry run → the real run;
# a failure → re-run after the fix; a skip → your sign-off; a hold → re-run
# once the prerequisite lands; a retirable plan → plan done; else status).
echo ""
echo "▸ ${DRY_LABEL}$PROMOTED promoted, $FAILED sent back to work, $HELD held, $SKIPPED skipped (no **Tests**)"
if [ "$DRY_RUN" -eq 1 ]; then
  _real="./sprint.sh promote"; [ "$ACCEPT" -eq 1 ] && _real="$_real --accept"
  echo "Next: $_real${ONLY_ID:+ $ONLY_ID}   # run it for real"
elif [ "$FAILED" -gt 0 ]; then
  echo "Next: ./sprint.sh work   # rework the ${FAILED} sent back, then promote again"
elif [ "$SKIPPED" -gt 0 ]; then
  echo "Next: ./sprint.sh promote --accept ${SKIP_IDS[0]}   # your sign-off, once you have tried it"
elif [ "$HELD" -gt 0 ]; then
  echo "Next: ./sprint.sh status   # see what the held tasks wait for; promote again once it lands"
elif [ ${#RETIRABLE[@]} -gt 0 ]; then
  echo "Next: ./sprint.sh plan done ${RETIRABLE[0]}"
else
  echo "Next: ./sprint.sh status   # see what is left to build or sign off"
fi
[ "$FAILED" -gt 0 ] && exit 1
exit 0
exit
}
