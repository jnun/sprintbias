#!/usr/bin/env bash
# ship.sh — Test-gated promotion of review/ tasks to done/. See: ./sprint.sh help ship
#
# Invoked as: ./sprint.sh ship [id] [--dry-run]
#             ./sprint.sh ship --accept <id>     (your sign-off: closes a task with no Tests)
#             ./sprint.sh ship --reject <id> "what is wrong"
#             ./sprint.sh ship plan:N   (sign off a whole plan; runs its test task first when needed)
#
# Pure shell, except the breaker: before sign-off, each landed task with no
# **Breaker**: line, or a not-run one, gets one breaker pass
# (sprintbias_break_signoff; off with BREAK=off or --no-break), so ship <id> is
# also how a person runs the breaker by hand. This is the one automated way a task leaves review/ for
# done/. For each task in docs/tasks/review/, read its **Tests**: field (legacy
# alias **Proven by**) — one or more docs/tests/*.sh paths that prove the work.
# Run them. Every named test green → git mv review/ → done/. A task whose field
# is `none` (or missing) stays in review/ for a human: automation never guesses
# a task is finished; it demands a passing suite script that says so.
#
# The hold rule (one rule, stated once in help/ship.md): a review/ task
# closes only when every **Depends on** prerequisite has landed (review/ with a
# **Proof**: line, or done/ — sprintbias_dep_landed, the rule work uses) and
# every fix its **Held** line names is in done/. Otherwise it is held: it stays
# in review/ and each open item is named with its stage. task_held_by applies
# the rule; a missing/folded prereq is classified, never assumed satisfied.
# Holds self-clear: a later ship closes newly-eligible dependents (a chain
# closes over successive runs — single pass, no --drain). --reject files the
# fix task through the fix pass (sprintbias_fix_pass in signoff-lib.sh).
#
# plan:N is the sign-off: on a plan that reads review it closes only once the plan's test
# task passed on the files as they are (running it first when its pass is missing or stale,
# sprintbias_plan_test_run in signoff-lib.sh), then shows the plan's combined Signoff (human)
# checklist; one "y" moves every member to done/. A fresh pass runs no suite and no breaker.
#
# After shipping, name any plan whose every member now sits in done/ so the
# developer can retire it with `./sprint.sh plan done <id>`. ship plan:N is
# the one close: its y moves the batch and retires the plan (plan-done.sh).

# Bash reads a script as it runs. A long run can outlive edits to this file
# (an agent's task, or a setup.sh update), so the braces make bash parse the
# whole script before running any of it.
{
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
# The plan's test task, the fix pass and the human test (signoff-lib.sh).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/signoff-lib.sh"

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
# that area tests it. Silent no-op without a map. Called by ship --reject.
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
    for f in "Plan:none" "From plan:$pid" "Deferred:$today — plan $pid closes without this test; run it later, then ./sprint.sh ship --accept $hid"; do
        # Writes under **Depends on**, else under the title line.
        _sprintbias_write_field "$ht" "${f%%:*}" "${f#*:}" || true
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

# sprintbias_human_test_file_failures HT_FILE -> send the '- fail: …' lines
# under the human test's ## Results through the fix pass (one fix task each,
# on the human test, one round) and mark each line '- filed #N: …' so it is
# never filed twice. Prints how many it filed.
sprintbias_human_test_file_failures() {
    local ht="$1" hid line text n=0 i=0 fid lines=() texts=() args=()
    hid=$(task_id "$ht")
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        text=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*[-*][[:space:]]*[Ff][Aa][Ii][Ll]:[[:space:]]*//')
        lines+=("$line"); texts+=("$text"); args+=("" "" "$text")
    done <<EOT
$(sprintbias_human_test_failures "$ht")
EOT
    [ "${#lines[@]}" -gt 0 ] || { printf '0'; return 0; }
    SPRINTBIAS_FIX_IDS=()
    sprintbias_fix_pass --owner "$hid" -- "${args[@]}" >/dev/null || true
    while [ "$i" -lt "${#lines[@]}" ]; do
        fid="${SPRINTBIAS_FIX_IDS[$i]:-}"; text="${texts[$i]}"
        if [ -n "$fid" ]; then
            SB_OLD="${lines[$i]}" SB_NEW="- filed #$fid: $text" awk '
                BEGIN { o = ENVIRON["SB_OLD"]; nw = ENVIRON["SB_NEW"] }
                !d && $0 == o { print nw; d = 1; next } { print }
            ' "$ht" > "$ht.tmp" && mv "$ht.tmp" "$ht"
            echo "    fix #$fid ← $text" >&2
            n=$((n + 1))
        fi
        i=$((i + 1))
    done
    printf '%s' "$n"
}

REVIEW_DIR="docs/tasks/review"
DONE_DIR="docs/tasks/done"
NEXT_DIR="docs/tasks/next"
PLANS_DIR="docs/plans"

# ── Args: optional task id, --dry-run, --accept, --reject, plan:N ────
# Default mode is the pure-shell test-gate.
ONLY_ID=""
DRY_RUN=0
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
# Several ids (`ship 12 13`): an id-first list is ids only, so a non-number in
# it prints the ids-only usage line (the matrix's Several ids rule).
if [[ "${1:-}" =~ ^[0-9] ]]; then
  for _arg in "$@"; do
    case "$_arg" in --reject) break ;; -*) continue ;; esac
    if ! [[ "$_arg" =~ ^[0-9]+$ ]]; then
      echo "Usage: ./sprint.sh ship <id> [<id> …]   (ids only — '$_arg' is not a task id)" >&2
      exit 2
    fi
  done
fi
IDS=()
for _arg in "$@"; do
  if [ "$REJECT" -eq 1 ] && [ -n "$ONLY_ID" ] && [ -z "$REPORT" ] && ! [[ "$_arg" =~ ^[0-9]+$ ]]; then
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
    --test-later) TEST_LATER=1 ;;
    plan:[0-9]*) PLAN_ID="${_arg#plan:}" ;;
    -h|--help) exec "$(dirname "${BASH_SOURCE[0]}")/../../../sprint.sh" help ship ;;
    [0-9]*)    case "$_arg" in *[!0-9]*) echo "Unknown argument: $_arg (try: ./sprint.sh help ship)" >&2; exit 2 ;; esac
               [ -z "$ONLY_ID" ] && ONLY_ID="$_arg"
               IDS+=("$_arg") ;;
    *)         echo "Unknown argument: $_arg (try: ./sprint.sh help ship)" >&2; exit 2 ;;
  esac
done
unset _arg
# 012 and 12 repeat one id: it ships once, kept as typed so 012-x.md resolves.
if [ "${#IDS[@]}" -gt 1 ]; then sprintbias_ids "${IDS[@]}"; IDS=("${_sb_ids[@]}"); fi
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
# ship tests on the default slot when no other live run holds it (sprintbias_slot_claim).
if [ "$DRY_RUN" -eq 0 ]; then sprintbias_slot_claim default; trap 'sprintbias_slot_release' EXIT; fi

if [ "$TEST_LATER" -eq 1 ] && [ -z "$PLAN_ID" ]; then
  echo "✗ --test-later applies to plan:N only: ./sprint.sh ship plan:N --test-later" >&2
  exit 2
fi

# --accept and --reject take exactly one id: a second prints the usage line.
if [ "${#IDS[@]}" -gt 1 ]; then
  if [ "$ACCEPT" -eq 1 ]; then echo "Usage: ./sprint.sh ship --accept <id>   (one id)" >&2; exit 2; fi
  if [ "$REJECT" -eq 1 ]; then echo "Usage: ./sprint.sh ship --reject <id> \"what is wrong\"   (one id)" >&2; exit 2; fi
  if [ -n "$PLAN_ID" ]; then echo "✗ plan:N stands alone: ./sprint.sh ship plan:N" >&2; exit 2; fi
fi

# ── Several ids → one ship.sh child per id, in Depends on order ──────
# Each sign-off's moves finish before the next starts, and the single-id path
# stays the one tested path (chat.sh's "Several ids" pattern). A prerequisite
# named in the list runs before its dependent, so the hold rule never holds a
# dependent whose prerequisite ships in this same run; otherwise the order
# given. A repeated id runs once. One tally line ends the run; it exits
# non-zero when any id did not reach done/.
if [ "${#IDS[@]}" -gt 1 ]; then
  _pass=()
  [ "$DRY_RUN" -eq 1 ] && _pass+=(--dry-run)
  [ "$NO_BREAK" -eq 1 ] && _pass+=(--no-break)
  _pass+=(--jobs "$BREAK_JOBS")
  # Order: a prerequisite named in the list ships before its dependent;
  # a cycle runs in the order given.
  sprintbias_ids_by_deps "${IDS[@]}"; _order=("${_sb_ids[@]}")
  _done=(); _open=(); _failed=(); _k=0; _n="${#_order[@]}"
  for _id in "${_order[@]}"; do
    _k=$((_k + 1))
    echo ""
    echo -e "${CYAN}[$_k/$_n] ship $_id${NC}"
    _rc=0
    bash "${BASH_SOURCE[0]}" "$_id" "${_pass[@]}" || _rc=$?
    if [ "$DRY_RUN" -eq 1 ]; then
      if [ "$_rc" -eq 0 ]; then _done+=("$_id"); echo "▸ #$_id previewed"
      else _failed+=("$_id"); echo "▸ #$_id failed (exit $_rc)"; fi
    elif [ "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" = done ]; then
      _done+=("$_id"); echo "▸ #$_id signed off → done/"
    elif [ "$_rc" -ne 0 ]; then
      _failed+=("$_id"); echo "▸ #$_id failed (exit $_rc) → $(sprintbias_task_stage "$_id" 2>/dev/null || echo missing)/"
    else
      _open+=("$_id"); echo "▸ #$_id held → $(sprintbias_task_stage "$_id" 2>/dev/null || echo missing)/"
    fi
  done
  echo ""
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "▸ (dry-run) Previewed: ${_done[*]:-none} · Failed: ${_failed[*]:-none}"
  else
    echo "▸ Signed off: ${_done[*]:-none} · Held: ${_open[*]:-none} · Failed: ${_failed[*]:-none}"
  fi
  [ "${#_open[@]}" -eq 0 ] && [ "${#_failed[@]}" -eq 0 ] && exit 0
  _left=(${_failed[@]+"${_failed[@]}"} ${_open[@]+"${_open[@]}"})
  echo "✗ Not in done/: ${_left[*]}" >&2
  exit 1
fi

# --accept <id>: the person's sign-off for one task. A task with no **Tests**
# closes on it (the person is the judge); named Tests still run and must pass;
# Held and Depends on holds still apply. Handled in the main loop below.
if [ "$ACCEPT" -eq 1 ]; then
  if [ -z "$ONLY_ID" ]; then
    echo "Usage: ./sprint.sh ship --accept <id>" >&2
    exit 2
  fi
  if [ "$REJECT" -eq 1 ] || [ -n "$PLAN_ID" ]; then
    echo "✗ --accept stands alone with one task id: ./sprint.sh ship --accept <id>" >&2
    exit 2
  fi
fi

# ── --reject: send a review/ task back as a linked fix task ──────────
# The original stays in review/ with **Held**: fix #N; the fix task carries
# **Fixes**, the report as tests to add, and the original's Crew and Plan.
# The report also becomes one ## Known edges line in the project map.
if [ "$REJECT" -eq 1 ]; then
  if [ -z "$ONLY_ID" ] || [ -z "$REPORT" ]; then
    echo "Usage: ./sprint.sh ship --reject <id> \"what is wrong\"" >&2
    exit 2
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "✗ --reject stands alone: it files a fix task and moves nothing." >&2
    exit 2
  fi
  sprintbias_fix_pass --owner "$ONLY_ID" -- "" "" "$REPORT" || exit 1
  # The rejected case joins the project map's ## Known edges, so later work in
  # that area tests it (no map: nothing to add to).
  if [ -f "$SPRINTBIAS_PROJECT_MAP" ]; then
    sprintbias_add_known_edge "$ONLY_ID" "$REPORT"
    echo "▸ Added to ## Known edges in $SPRINTBIAS_PROJECT_MAP"
  fi
  echo ""
  echo "  Next: shape and run the fix —  ./sprint.sh work $SPRINTBIAS_FIX_ID"
  case "$(sprintbias_task_path "$ONLY_ID" 2>/dev/null)" in docs/tasks/review/*)
    echo "  ship closes #$ONLY_ID once #$SPRINTBIAS_FIX_ID is in done/." ;; esac
  exit 0
fi

# A deferred human test (ship plan:N --test-later) closes on its own: run
# its checks, write failures under ## Results, then --accept. Each '- fail:'
# line becomes a fix task and the test stays open until a re-run passes.
if [ -n "$ONLY_ID" ] && [ -z "$PLAN_ID" ]; then
  _dp=$(sprintbias_task_path "$ONLY_ID" 2>/dev/null || true)
  if [ -n "$_dp" ] && sprintbias_is_deferred_human_test "$_dp"; then
    _from=$(sprintbias_meta_value "$_dp" "From plan" | tr -dc '0-9')
    case "$_dp" in "$DONE_DIR"/*) echo "#$ONLY_ID is already closed (done/)."; exit 0 ;; esac
    if [ "$ACCEPT" -eq 0 ]; then
      echo "#$ONLY_ID is the deferred human test from plan ${_from:-?}: run its checks, write any"
      echo "failure under its ## Results, then:  ./sprint.sh ship --accept $ONLY_ID"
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
      echo "  Once they land, re-run the failed checks, then:  ./sprint.sh ship --accept $ONLY_ID"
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
# no breaker and no tests (the person did the work); ship <id> names that step.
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
      echo "Next: ./sprint.sh ship --accept $ONLY_ID   # once you have done it"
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

[ -d "$REVIEW_DIR" ] || [ -n "$PLAN_ID" ] || { echo "No $REVIEW_DIR/ — nothing to ship."; exit 0; }
mkdir -p "$DONE_DIR"
# A plan or full-queue ship runs the suite and breakers, so it owns the
# checkout; one task's sign-off beside a live run needs no lock.
if [ "$DRY_RUN" -eq 0 ] && { [ -n "$PLAN_ID" ] || [ -z "$ONLY_ID" ]; }; then
  sprintbias_run_lock ship "${PLAN_ID:+plan $PLAN_ID}"
  trap 'sprintbias_slot_release; [ "$(cut -d" " -f1 docs/tmp/run.lock 2>/dev/null)" = "$$" ] && rm -f docs/tmp/run.lock || true' EXIT
fi

# Doc follow-ups recorded in finished work file into one backlog task per document before
# anything closes (a preview files nothing).
[ "$DRY_RUN" -eq 1 ] || sprintbias_file_doc_followups

# ── Gather review/ tasks (optionally a single id) ────────────────────
declare -a TASKS=() PLAN_WAIT=()
_only_key=""; [ -z "$ONLY_ID" ] || { sprintbias_id "$ONLY_ID"; _only_key="$_sb_tid"; }
while IFS= read -r f; do
  [ -f "$f" ] || continue
  sprintbias_is_task_name "$(basename "$f")" || continue
  if [ -n "$ONLY_ID" ]; then
    sprintbias_id "$(task_id "$f")" && [ "$_sb_tid" = "$_only_key" ] || continue
  fi
  # A plan's human test is the person's to run; it closes with ship plan:N.
  if sprintbias_is_human_task "$f"; then
    if [ -n "$ONLY_ID" ]; then
      _hp=$(sprintbias_meta_value "$f" "Plan" | tr -dc '0-9')
      echo "#$ONLY_ID is the human test for plan ${_hp:-?}: run its checks, write any"
      echo "failure under its ## Results, then close it with the plan:"
      echo "    ./sprint.sh ship plan:${_hp:-N}"
      exit 0
    fi
    continue
  fi
  # Bare ship leaves a started plan's members to ship plan:N, so the plan
  # closes as one unit (its test task, human test and retirement together).
  if [ -z "$ONLY_ID" ] && [ -z "$PLAN_ID" ]; then
    _mp=$(sprintbias_meta_value "$f" "Plan" | tr -dc '0-9')
    if [ -n "$_mp" ] && sprintbias_find_plan "$_mp" >/dev/null; then
      PLAN_WAIT+=("$(task_id "$f") $_mp")
      continue
    fi
  fi
  TASKS+=("$f")
done < <(find "$REVIEW_DIR" -maxdepth 1 -name '*.md' -type f | sort -t/ -k4)

if [ ${#PLAN_WAIT[@]} -gt 0 ]; then
  echo "▸ In a plan — each closes with its plan:"
  for _pw in "${PLAN_WAIT[@]}"; do
    echo "  ○ #${_pw% *}  plan ${_pw#* }:  ./sprint.sh ship plan:${_pw#* }"
  done
fi

if [ ${#TASKS[@]} -eq 0 ] && [ -z "$PLAN_ID" ]; then
  if [ ${#PLAN_WAIT[@]} -gt 0 ]; then
    exit 0
  elif [ -n "$ONLY_ID" ]; then
    echo "No task #$ONLY_ID in $REVIEW_DIR/. Find it:  ./sprint.sh search $ONLY_ID"
  else
    echo "No tasks in $REVIEW_DIR/ to ship. Build some:  ./sprint.sh work"
  fi
  exit 0
fi

# task_held_by FILE — the hold rule (see the header). A dependent must never
# reach done/ ahead of the work it needs. A prereq counts as satisfied ONLY
# under the shared rule sprintbias_dep_landed: in done/, or in review/ with a
# **Proof**: line. A
# review/ prereq without proof prints "in review, unproven"; every other
# classification (backlog/next/doing, folded, or missing) holds the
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
            printf '#%s → held (fix %snot in review)\n' "$id" "$fixes"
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
# lines existed land here: sign them off (ship with **Tests**, or move to
# done/) or record proof, and their dependents release.
HELD_UNPROVEN=0
note_unproven() {
  case "$1" in *"$SPRINTBIAS_UNPROVEN_LABEL"*) HELD_UNPROVEN=1 ;; esac
}
unproven_note() {
  [ "$HELD_UNPROVEN" -eq 1 ] || return 0
  echo "  Note: a review/ prerequisite releases its dependents only with a proof line."
  echo "  Sign it off (./sprint.sh ship <id>, or move it to done/), or add"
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
test_log() { printf '%s/ship-test-%s.log' "$TEST_LOG_DIR" "$(printf '%s' "$1${2:+ $2}" | tr -c 'A-Za-z0-9._-' '_')"; }

# A task whose Tests fail goes back to work: append a '## Rework (round N)'
# naming each failure with the lines that show it, then move it to next/. Pure
# shell: work gates a next/ task that lacks a READY stamp before it runs it.
# Leaves the **Reworked** counter alone.
send_back() {
  local f="$1"; shift
  local round today w p a excerpt
  round=$(( $(grep -c '^## Rework' "$f" 2>/dev/null || true) + 1 ))
  today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  {
    printf '\n## Rework (round %s)\n\n' "$round"
    printf '**Why:** `ship` ran this task'"'"'s Tests on %s and they failed, so the\n' "$today"
    printf 'work is not in review. Fix the code, or, when later work changed what it\n'
    printf 'should do, update the test to match that later decision.\n\n**Improve:**\n'
    for w in "$@"; do
      p="${w%% → *}"
      if [ "$p" = "the breaker's case" ]; then
        printf -- '- [ ] **The breaker'"'"'s case passes** — the failure under ## Test log is fixed and its test passes.\n'
        continue
      fi
      a=""; case "$p" in *" "*) a="${p#* }"; p="${p%% *}" ;; esac
      printf -- '- [ ] **Tests pass: %s** — `%s` exits 0 (%s).\n' "$(basename "$p")" "$(sprintbias_test_cmd "$p")${a:+ $a}" "${w#* → }"
      excerpt=$({ grep -iE 'fail|error|✗|not ok|traceback|assert' "$(test_log "$p" "$a")" 2>/dev/null | grep -vE '^[[:space:]]*(PASS|ok)([: ]|$)' || true; } | head -3 | cut -c1-160)
      [ -n "$excerpt" ] && printf '      Hint: %s\n' "$(printf '%s' "$excerpt" | tr '\n' ';' | sed 's/;$//; s/;/; /g')"
    done
  } >> "$f"
  move_file "$f" "$NEXT_DIR/$(basename "$f")"
  SENT_TO="next/"
}

# ═════════════════════════════════════════════════════════════════════
# MODE: plan:N — the sign-off batch. A plan signs off as one unit:
#   1. only a plan that reads review (every member landed, no open fix task)
#      proceeds; with no fresh pass of its test task on this code it runs the
#      test task first, and a red run files fixes and stops here;
#   2. it shows the plan's human test (refreshed here, or created once the test
#      task is green, from every ## Signoff (human) item) and asks once — "y" moves every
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
    echo "  Fix the code (the Fix check: task, or ./sprint.sh work), then: ./sprint.sh ship${PLAN_ID:+ plan:$PLAN_ID}"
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
  if [ -n "$ONLY_ID" ] || [ "$REJECT" -eq 1 ]; then
    echo "✗ plan:N stands alone (only --dry-run or --test-later may join it): ./sprint.sh ship plan:$PLAN_ID" >&2
    exit 2
  fi
  PLAN_FILE=$(sprintbias_find_plan "$PLAN_ID") || {
    _closed=$(ls docs/history/*-plan-"$PLAN_ID"-*.md 2>/dev/null | head -1) || true
    if [ -n "$_closed" ]; then
      echo "✓ Plan $PLAN_ID is already finished: $_closed" >&2; exit 0
    fi
    echo "✗ No plan #$PLAN_ID in $PLANS_DIR/." >&2; exit 1; }
  STATE=$(sprintbias_plan_state "$PLAN_FILE")

  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▸ ship plan:$PLAN_ID  sign-off batch — $(task_title "$PLAN_FILE" | sed 's/^Plan [0-9]*: *//')"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""

  if [ "$STATE" = "done" ]; then
    echo "  Plan $PLAN_ID reads done: every member is in done/."
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  (dry-run) Nothing moved. Close it:  ./sprint.sh ship plan:$PLAN_ID"
      exit 0
    fi
    printf '  Close plan %s and retire it into docs/history/? [y/N] ' "$PLAN_ID"
    ANSWER=""
    read -r ANSWER || true
    echo ""
    case "$ANSWER" in
      y|Y|yes|YES|Yes) exec bash "$_SPRINTBIAS_LIB_DIR/scripts/plan-done.sh" "$PLAN_ID" ;;
    esac
    echo "  Not closed. Close it:  ./sprint.sh ship plan:$PLAN_ID   (or ./sprint.sh plan done $PLAN_ID)"
    exit 0
  fi
  # ── --test-later: the plan closes now, its human test runs later ─────
  if [ "$TEST_LATER" -eq 1 ]; then
    if [ "$DRY_RUN" -eq 1 ]; then HT=$(sprintbias_plan_human_test "$PLAN_FILE")
    else HT=$(sprintbias_plan_ensure_human_test "$PLAN_FILE" --now) || exit 1; fi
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
      echo "    The plan closes without it. When you have run it:  ./sprint.sh ship --accept $(task_id "$HT")"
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
      echo "  When the plan lands again, re-run your test, then:  ./sprint.sh ship plan:$PLAN_ID"
      exit 1
    fi
    echo ""
    fi
  fi

  if [ "$STATE" != "review" ]; then
    # The word bare plan check prints (next, doing, review, ...); called
    # directly so its globals survive.
    sprintbias_plan_summary "$PLAN_FILE" >/dev/null
    echo "  Plan $PLAN_ID reads $SPRINTBIAS_PLAN_WORD, not review. Sign-off waits for every member to land"
    echo "  (review/ with a proof line) and every fix task to close. Still open:"
    # An open fix task is usually also a plan member; list it once, as a fix.
    OPEN_FIXES=$(sprintbias_plan_open_fixes "$PLAN_FILE")
    FIX_IDS=" $(printf '%s\n' "$OPEN_FIXES" | awk '{print $1}' | tr '\n' ' ') "
    # AGENT_WORK: an open member or fix in backlog/, next/ or doing/, which
    # `work plan N` lands; the rest wait on the step their own line names.
    AGENT_WORK=""
    for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
      st=$(sprintbias_member_standing "$mid")
      case "$st" in
        landed|signed-off|human) ;;
        held)     echo "    #$mid  $(sprintbias_held_label "$mid")" ;;
        unproven) echo "    #$mid  $SPRINTBIAS_UNPROVEN_LABEL — add its **Proof**: line" ;;
        missing)  echo "    #$mid  missing — no task file" ;;
        *)        AGENT_WORK=1   # open reads backlog/, next/ or doing/
                  case "$FIX_IDS" in *" $mid "*) continue ;; esac
                  echo "    #$mid  open — $(sprintbias_task_stage "$mid")/  $(task_title "$(sprintbias_task_path "$mid")")" ;;
      esac
    done
    while read -r fid target; do
      [ -n "$fid" ] || continue
      stage=$(sprintbias_task_stage "$fid")
      # A person's fix (**Owner**: human) is one work skips, so it keeps the rerun line.
      case "$stage" in
        backlog|next|doing) sprintbias_is_human_task "$(sprintbias_task_path "$fid")" || AGENT_WORK=1 ;;
      esac
      echo "    fix #$fid for #$target  open — $stage/"
    done <<EOF
$OPEN_FIXES
EOF
    echo ""
    if [ -n "$AGENT_WORK" ]; then
      echo "  Nothing ran and nothing moved."
      echo "  Next: ./sprint.sh work plan $PLAN_ID, then ./sprint.sh ship plan:$PLAN_ID"
    else
      echo "  Nothing ran and nothing moved. Re-run once they land:  ./sprint.sh ship plan:$PLAN_ID"
    fi
    exit 0
  fi

  # Never beside a live work run: the test task and sign-off wait for it.
  if LIVE=$(sprintbias_plan_live_member "$PLAN_FILE"); then
    echo "  Held — #$LIVE is still in a live work run. Nothing moved. When that run ends:  ./sprint.sh ship plan:$PLAN_ID"
    exit 0
  fi

  # The human test gathers every person-only check: refreshed here, and created
  # once the plan's test task is green (sprintbias_plan_landed), after the batch below.
  if [ "$DRY_RUN" -eq 1 ]; then HT=$(sprintbias_plan_human_test "$PLAN_FILE")
  else HT=$(sprintbias_plan_ensure_human_test "$PLAN_FILE") || exit 1; fi

  # ── Batch: landed members in review/, in dependency order ──────────
  BATCH=""
  for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
    [ "$(sprintbias_member_standing "$mid")" = "landed" ] && BATCH="$BATCH$mid "
  done
  # Edges: in-batch **Depends on** ids and **Held** fixes come first.
  ORDER=""
  # shellcheck disable=SC2086  # ids are words
  for mid in $(sprintbias_dep_order --also sprintbias_held_fixes $BATCH); do ORDER="$ORDER$mid "; done
  # Open person-only members (the person's own steps) and the human test
  # close last, with the batch: approving says the person did them.
  for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
    mpath=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
    case "$mpath" in "$DONE_DIR"/*) continue ;; esac
    sprintbias_is_person_task "$mpath" && ORDER="$ORDER$mid "
  done
  [ -n "$HT" ] && ORDER="$ORDER$(task_id "$HT") "

  # A prerequisite outside the batch still holds the close (same gate as
  # ship <id>); in-batch prerequisites and fixes move together.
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
    echo "  Held — a prerequisite outside the plan is not in review or signed off:"
    printf '%s' "$OUTSIDE"
    echo ""
    echo "  Nothing ran and nothing moved. Close those first, then:  ./sprint.sh ship plan:$PLAN_ID"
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
  # The plan's test task: the plan closes only when it passed on the files as they are now.
  # A missing or stale pass runs it here (no AI session); a failure files fixes and stops.
  TT=$(sprintbias_plan_test_task "$PLAN_FILE")
  if [ -n "$TT" ]; then
    if sprintbias_plan_test_fresh "$TT"; then
      echo "  ✓ Test task #$(task_id "$TT") passed on these files: $(sprintbias_meta_value "$TT" Proof | head -n 1)"
    elif [ "$DRY_RUN" -eq 1 ]; then
      echo "  (dry-run) Test task #$(task_id "$TT") has not passed on these files: ship runs it first."
    else
      echo "  Test task #$(task_id "$TT") has not passed on these files: running it now."
      TT_RC=0; sprintbias_plan_test_run "$TT" || TT_RC=$?
      if [ "$TT_RC" -ne 0 ]; then
        echo ""
        echo "  The plan's tests did not pass, so nothing moved."
        [ "$TT_RC" -ne 3 ] || echo "  The fix pass passed 10 rounds: study the research task(s) #${SB_PT_RESEARCH// /, #} first."
        echo "  Build the fixes:  ./sprint.sh work plan $PLAN_ID   — then:  ./sprint.sh ship plan:$PLAN_ID"
        exit 1
      fi
      TT=$(sprintbias_task_path "$(task_id "$TT")")
      case "$TT" in "$REVIEW_DIR"/*|"$DONE_DIR"/*) ;; *) move_file "$TT" "$REVIEW_DIR/${TT##*/}" ;; esac
    fi
    echo ""
  fi
  # Every automated check passed: the person's checks become the human test now, signed off last.
  if [ -z "$HT" ] && [ "$DRY_RUN" -eq 0 ]; then
    HT=$(sprintbias_plan_ensure_human_test "$PLAN_FILE") || exit 1
    if [ -n "$HT" ]; then
      ORDER="$ORDER$(task_id "$HT") "; N_BATCH=$((N_BATCH + 1))
      echo "  Human test #$(task_id "$HT") made from the plan's Signoff (human) items: $HT"
      echo ""
    fi
  elif [ -z "$HT" ] && [ -n "$(sprintbias_plan_human_checks "$PLAN_FILE")" ]; then
    echo "  (dry-run) Once the tests pass, the plan's Signoff (human) items become its human test."
    echo ""
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  (dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:$PLAN_ID"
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
      echo "      ./sprint.sh ship plan:$PLAN_ID"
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

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ ship  ${DRY_LABEL}review/ → done/ (test-gated)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── The breaker, before sign-off, on each task this run could close ──
BREAK_FILES=()
for f in "${TASKS[@]}"; do
  # Overwritten work closes as it stands; there is nothing current to break.
  grep -q '^\*\*Overwritten\*\*:' "$f" 2>/dev/null && continue
  [ -z "$(task_held_by "$f")" ] || continue
  # The test task builds nothing, so it gets no breaker (sprintbias_break_task).
  sprintbias_break_task "$f" || continue
  _t=$(sprintbias_task_tests "$f")
  if [ "$ACCEPT" -eq 1 ] || has_checks "$_t"; then
    BREAK_FILES+=("$f")
  fi
done
unset _t
sprintbias_break_signoff "$BREAK_JOBS" "$DRY_RUN" ${BREAK_FILES[@]+"${BREAK_FILES[@]}"}
[ "$DRY_RUN" -eq 1 ] || sprintbias_lift_edges ${BREAK_FILES[@]+"${BREAK_FILES[@]}"}
if [ "$SPRINTBIAS_BREAK_EMIT" -eq 1 ]; then
  echo ""
  _again="./sprint.sh ship"; [ "$ACCEPT" -eq 1 ] && _again="$_again --accept"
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
  proven=$(sprintbias_task_tests "$f")

  # An earlier version's polish found later work replaced this task's work (**Overwritten**). Its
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
      ""|none|n/a|-) echo "  ○ #$id  no **Tests** — waits for your sign-off:  ./sprint.sh ship --accept $id" ;;
      *) echo "  ○ #$id  **Tests** names no script (\"$proven\") — waits for your sign-off:  ./sprint.sh ship --accept $id" ;;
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
  echo "  Skipped = **Tests** is missing, \`none\`, or names no script. ship only moves"
  echo "  review/ → done/ when the field names test scripts and every one exits 0."
  echo ""
  echo "  Try each one; happy with it? Close it with your sign-off:"
  for sid in "${SKIP_IDS[@]}"; do
    echo "      ./sprint.sh ship --accept $sid"
  done
  echo "    Auto next time — edit the task header, then re-run ship:"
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
  echo "  Held = a **Depends on** prerequisite is not in review (review/ with a"
  echo "  **Proof**: line, or done/), or a fix named on the task's **Held** line is"
  echo "  not in done/. A dependent reaches done/ after the work it needs."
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
echo "▸ ${DRY_LABEL}$PROMOTED shipped, $FAILED sent back to work, $HELD held, $SKIPPED skipped (no **Tests**)"
if [ "$DRY_RUN" -eq 1 ]; then
  _real="./sprint.sh ship"; [ "$ACCEPT" -eq 1 ] && _real="$_real --accept"
  echo "Next: $_real${ONLY_ID:+ $ONLY_ID}   # run it for real"
elif [ "$FAILED" -gt 0 ]; then
  echo "Next: ./sprint.sh work   # rework the ${FAILED} sent back, then ship again"
elif [ "$SKIPPED" -gt 0 ]; then
  echo "Next: ./sprint.sh ship --accept ${SKIP_IDS[0]}   # your sign-off, once you have tried it"
elif [ "$HELD" -gt 0 ]; then
  echo "Next: ./sprint.sh status   # see what the held tasks wait for; ship again once it lands"
elif [ ${#RETIRABLE[@]} -gt 0 ]; then
  echo "Next: ./sprint.sh plan done ${RETIRABLE[0]}"
else
  echo "Next: ./sprint.sh status   # see what is left to build or sign off"
fi
[ "$FAILED" -gt 0 ] && exit 1
exit 0
exit
}
