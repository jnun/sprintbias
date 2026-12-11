#!/usr/bin/env bash
# work-lib.sh — helpers work.sh sources: the end-of-run reports, crew routing,
# the Files landing step and the named-task resolve (work N M …). They read
# work's run state (TASK_FILES, TASK_IDS, STATE, BATCHOF, PLAN_ID, NEXT_DIR,
# WORKING_DIR) and call its _run_task, _step_line and _queue_files at call
# time, so they run only inside work.sh.

# _routed_to FILE -> the crew member its **Crew** names: the lead routed it to
# that member, so work leaves it. Fails for an empty or none **Crew**.
_routed_to() {
  local crew _sb_meta _sb_meta_found
  sprintbias_meta_get "$1" Crew; crew="${_sb_meta//[[:space:]]/}"
  case "$crew" in ""|[Nn]one) return 1 ;; esac
  printf '%s' "$crew"
}

# Once, at the end of the run: each person-only task left in next/, with the
# command that closes it.
_report_person() {
  local f id
  [ ${#PERSON_FILES[@]} -gt 0 ] || { _report_routed; return 0; }
  echo ""
  echo "▸ Yours — ${#PERSON_FILES[@]} task(s) in $NEXT_DIR/ only a person can do (**Owner**: human), left for you:"
  for f in "${PERSON_FILES[@]}"; do
    id=$(task_id "$f")
    echo "    #$id  $(sed -n '1s/^# Task [0-9]*: *//p' "$f" 2>/dev/null)"
    echo "      Done it? → $(sprintbias_human_close "$f")"
  done
  echo ""
  _report_routed
}
# Once, at the end of a queue run: each next/ task routed to a crew member
# (read now), named with its member, who takes it once its Depends on land.
_report_routed() {
  local f routed=()
  [ "$_SINGLE" -eq 0 ] || return 0
  while IFS= read -r f; do [ -n "$f" ] && routed+=("$f"); done < <(_queue_files routed)
  [ ${#routed[@]} -gt 0 ] || return 0
  echo ""
  echo "▸ Routed — ${#routed[@]} task(s) in $NEXT_DIR/ left to the crew member each names:"
  for f in "${routed[@]}"; do
    echo "    #$(task_id "$f")  $(sed -n '1s/^# Task [0-9]*: *//p' "$f" 2>/dev/null)  (crew: $(_routed_to "$f"))"
  done
  echo ""
}

# After the queue: one numbered checklist per task waiting on the human —
# check the decisions, try the change, close it (or send it back).
_report_human_review() {
  local name path tests id step c
  local present=0
  for name in ${TO_REVIEW[@]+"${TO_REVIEW[@]}"}; do
    [ -f "$REVIEW_DIR/$name" ] && present=$((present + 1))
  done
  [ "$present" -eq 0 ] && return 0
  echo ""
  echo "▸ Your turn — $present task(s) built and waiting for you in $REVIEW_DIR/"
  # Calls that change the product for people come first: the landed tasks'
  # Consequence lines and their plans'.
  local -a cfiles=()
  local pid pf _sb_meta _sb_meta_found _sb_tests
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    cfiles+=("$path")
    sprintbias_meta_get "$path" Plan; pid="${_sb_meta//[\`*#[:space:]]/}"
    case "$pid" in ''|none) continue ;; esac
    pf="$(sprintbias_find_plan "$pid" 2>/dev/null)" || continue
    case " ${cfiles[*]} " in *" $pf "*) ;; *) cfiles+=("$pf") ;; esac
  done
  c="$(sprintbias_consequence_list "${cfiles[@]}")"
  if [ -n "$c" ]; then
    echo ""
    echo "  What changes for people (each task's ### Decided says what it replaces and why):"
    printf '%s\n' "$c" | sprintbias_consequence_show "    "
    echo "    Change one: ./sprint.sh newtask \"<the change you want>\""
  fi
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    id="${name%%[!0-9]*}"
    sprintbias_tests_get "$path"; tests="$_sb_tests"
    case "$tests" in [Nn][Oo][Nn][Ee]) tests="" ;; esac
    step=1
    echo ""
    echo "  #${id:-?}  $(task_title "$path")"
    c="$(_task_calls "$path")"
    if [ -n "$c" ]; then
      echo "    $step. Check the $(printf '%s\n' "$c" | grep -c .) call(s) the AI made for you:"
      printf '%s\n' "$c" | sed 's/^/         /'
      echo "       Want one changed? → ./sprint.sh newtask \"<the change you want>\""
      step=$((step + 1))
    fi
    c="$(_unfiled_gaps "$path")"
    if [ -n "$c" ]; then
      echo "    $step. Out of scope but not filed — file each gap as a task:"
      while IFS= read -r g; do
        [ -n "$g" ] && echo "         Unfiled gap: $g → ./sprint.sh newtask \"$g\""
      done <<< "$c"
      step=$((step + 1))
    fi
    if ! sprintbias_has_proof "$path"; then
      echo "    $step. Its tests have not passed yet — read ## Test log in $path"
      echo "       → ./sprint.sh work ${id:-$name}   # try again once you know why"
      step=$((step + 1))
    fi
    echo "    $step. Try the change. Something wrong?"
    echo "       → ./sprint.sh ship --reject ${id:-$name} \"what is wrong\""
    step=$((step + 1))
    if [ -n "$tests" ]; then
      echo "    $step. Happy with it? Sign it off (the breaker checks it, then its tests):"
      echo "       → ./sprint.sh ship ${id:-$name}"
    else
      echo "    $step. Happy with it? Sign it off (the breaker checks it first):"
      echo "       → ./sprint.sh ship --accept ${id:-$name}"
    fi
  done
  echo ""
}

# _waits_on_crew FILE -> 0 in a plan run while a prerequisite routed to a crew
# member sits in next/ or doing/; prints "<id> <member>". The run keeps polling
# and starts FILE once that task lands, as it waits on its own running tasks.
_waits_on_crew() {
  local id path crew
  [ -n "$PLAN_ID" ] || return 1
  for id in $(sprintbias_unmet_deps "$1"); do
    case "$(sprintbias_task_stage "$id" 2>/dev/null || true)" in next|doing) ;; *) continue ;; esac
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    [ -n "$path" ] && crew="$(_routed_to "$path")" && { printf '%s %s' "$id" "$crew"; return 0; }
  done
  return 1
}

# ── Files: the changed files against the declared ones ──
# _files_extra FILE -> each ### Files changed path no Touching, Uses or Tests path covers
# (sprintbias_paths_overlap: a folder or partial path covers what it holds), one per line.
# Shared files and the task's own file never count. 1 when the check does not apply:
# no ### Files changed list, or nothing declared.
_files_extra() {
  local f="$1" all decl p
  [ -f "$f" ] && grep -q '^### Files changed[[:space:]]*$' "$f" || return 1
  all="$(sprintbias_declared_files "$f" all)"
  decl="$(printf '%s\n' "$all" | sed -n 's/^T	//p'; sprintbias_declared_files "$f" uses
    sprintbias_tests_entries "$(sprintbias_task_tests "$f")" | awk -F'\t' '$1 == "check" { print $2 }')"
  [ -n "${decl//[[:space:]]/}" ] || return 1
  while IFS= read -r p; do
    [ -n "$p" ] && [ "${p##*/}" != "${f##*/}" ] || continue
    sprintbias_files_overlap "$p" "$decl" > /dev/null || printf '%s\n' "$p"
  done <<EOF
$(printf '%s\n' "$all" | sed -n 's/^F	//p')
EOF
  return 0
}

# _files_held NAME EXTRA -> "path<TAB>id" per EXTRA path that another task's **Touching:**
# names: one this run is running or landing (outside NAME's batch), or a doing/ task a
# live crew member holds.
_files_held() {
  local name="$1" extra="$2" k me=-1 cur ct p crew
  local -a others=()
  [ -n "$extra" ] || return 0
  for ((k=0; k<${NTASK:-0}; k++)); do [ "${TASK_FILES[$k]##*/}" = "$name" ] && me=$k; done
  for ((k=0; k<${NTASK:-0}; k++)); do
    case "${STATE[$k]:-}" in 1|3) ;; *) continue ;; esac
    [ "$k" -ne "$me" ] || continue
    [ "$me" -ge 0 ] && [ "${BATCHOF[$k]:--1}" -ge 0 ] && [ "${BATCHOF[$k]:--1}" = "${BATCHOF[$me]:--1}" ] && continue
    cur="$(_task_where "${TASK_FILES[$k]##*/}")"; [ -n "$cur" ] && others+=("$cur")
  done
  for cur in "$WORKING_DIR"/*.md; do
    [ -f "$cur" ] && [ "${cur##*/}" != "$name" ] || continue
    case " ${others[*]-} " in *" $cur "*) continue ;; esac
    crew="$(sprintbias_meta_value "$cur" Crew | tr -d '[:space:]')"
    case "$crew" in ""|none) continue ;; esac
    sprintbias_crew_live "$crew" && others+=("$cur")
  done
  for cur in ${others[@]+"${others[@]}"}; do
    ct="$(_declared_files "$cur")"; [ -n "$ct" ] || continue
    while IFS= read -r p; do
      [ -n "$p" ] && sprintbias_files_overlap "$p" "$ct" > /dev/null && printf '%s\t%s\n' "$p" "$(task_id "$cur")"
    done <<EOF
$extra
EOF
  done
  return 0
}

# _files_line EXTRA HELD -> the one Files result line.
_files_line() {
  local p ids list=""
  if [ -z "$1" ]; then _step_line "✓" Files pass "every changed file is declared"; return 0; fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    ids="$(printf '%s\n' "$2" | awk -F'\t' -v p="$p" '$1 == p { printf "%s#%s", (n++ ? " " : ""), $2 }')"
    list="${list:+$list, }$p${ids:+ ($ids Touching)}"
  done <<EOF
$1
EOF
  _step_line "⚠" Files findings "not declared: $list"
}

_files_nudge() {
  printf "Your ### Files changed lists files your task does not declare, and another
running task declares them under **Touching:**:
%s
For each file: keep your change only when your Done when needs it, and then add
the file to your **Touching:** line; otherwise restore your own edits to that
file and drop it from ### Files changed. Leave the other task's edits as they are." \
    "$(printf '%s\n' "$1" | awk -F'\t' 'NF { print "- " $1 " (#" $2 ")" }')"
}

# _files_step NAME LOG — the Files landing step: one line, and one repair round
# when an undeclared file is one another running task declares.
_files_step() {
  local name="$1" log="$2" extra held
  extra="$(_files_extra "$(_task_where "$name")")" || return 0
  held="$(_files_held "$name" "$extra")"
  _files_line "$extra" "$held"
  [ -n "$held" ] || return 0
  echo "  ↻ Files: repair round 1 of 1:"
  printf '%s\n' "$held" | awk -F'\t' 'NF { print "    " $1 " — #" $2 " declares it" }'
  _run_task "$name" 0 "$log" "$(_files_nudge "$held")" repair || true
  extra="$(_files_extra "$(_task_where "$name")")" || return 0
  _files_line "$extra" "$(_files_held "$name" "$extra")"
}

# ── Named tasks (work N, work N M …): see work.sh ──────────────────────
# _named_resolve ID -> sets _ONE_RC (0 worked, 1 error, 2 not worked, with
# its reason in _ONE_WHY) and appends its files to _NAMED_FILES. It sets and
# returns instead of exiting, so the run's set -e still holds inside it.
_named_note() { _NAMED_NOTES+=("$1$FAIL_DELIM$2"); }
# _named_next CMD — the one-id run ends on its Next: line; a list notes it per id.
_named_next() {
  if [ ${#TASK_IDS[@]} -eq 1 ]; then echo "Next: $1"; else echo "  → $1"; fi
}
# _named_claim NAME -> journal that this run holds doing/ task NAME, before it
# moves or resumes it, so another run reads it live (sprintbias_run_live).
_named_claim() {
  [ -n "${RUN_JOURNAL:-}" ] && sprintbias_journal task_claimed task "$1"
  return 0
}
_named_resolve() {
  local TASK_ID="$1" _stage _path _name _todo _seen _id _ppath _pname _left _keep _d
  local _CHAIN="" _CHAIN_UNPROVEN="" _CHAIN_RESUME="" _emitted=0 _pre _held_bits _f
  local -a _CHAIN_HOLD _CHAIN_FILES _ONE
  _CHAIN_HOLD=(); _CHAIN_FILES=(); _ONE=()
  _ONE_RC=2; _ONE_WHY=""
  _stage="$(sprintbias_task_stage "$TASK_ID" 2>/dev/null || true)"
  _path="$(sprintbias_task_path "$TASK_ID" 2>/dev/null || true)"
  if [ -z "$_stage" ] || [ -z "$_path" ]; then
    echo "✗ No task $TASK_ID found in any lifecycle folder."
    echo "  Checked backlog/, next/, doing/, review/, done/."
    _ONE_RC=1; _ONE_WHY="no such task"; return 0
  fi
  _name="${_path##*/}"

  # Person work is refused with the command that closes it.
  if sprintbias_is_person_task "$_path"; then
    echo "⊘ #$TASK_ID is yours: **Owner**: human marks work only a person can do, so agents leave it."
    echo "  Done it? Close it:  ./sprint.sh ship --accept $TASK_ID"
    _named_next "./sprint.sh ship --accept $TASK_ID"
    _ONE_WHY="yours (**Owner**: human): ./sprint.sh ship --accept $TASK_ID"; return 0
  fi
  if sprintbias_is_human_task "$_path"; then
    _pre=$(sprintbias_meta_value "$_path" "Plan" | tr -dc '0-9')
    echo "⊘ #$TASK_ID is the human test for plan ${_pre:-?}: its checks are yours, agents leave it."
    _named_next "./sprint.sh ship plan:${_pre:-N}"
    _ONE_WHY="the human test for plan ${_pre:-?}: ./sprint.sh ship plan:${_pre:-N}"; return 0
  fi
  # The prerequisite chain, walked through each one's own prerequisites:
  # backlog/ and next/ come in ahead of N (_CHAIN), doing/ resumes; one only
  # the person can move holds N (_CHAIN_HOLD).
  _todo="$(sprintbias_unmet_deps "$_path")"
  _seen=" $TASK_ID "
  while set -- $_todo && [ "$#" -gt 0 ]; do
    _id="$1"; shift; _todo="$*"
    case "$_seen" in *" $_id "*) continue ;; esac
    _seen="$_seen$_id "
    _ppath="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
    if [ -n "$_ppath" ] && sprintbias_is_person_task "$_ppath"; then
      _CHAIN_HOLD+=("$_id (yours, held for safety by its **Safety hold**; done it? ./sprint.sh ship --accept $_id)")
      continue
    fi
    case "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" in
      review)  _CHAIN_HOLD+=("$_id ($SPRINTBIAS_UNPROVEN_LABEL)"); _CHAIN_UNPROVEN="$_CHAIN_UNPROVEN $_id"; continue ;;
      backlog|next) _CHAIN="$_CHAIN $_id" ;;
      doing) _CHAIN_RESUME="$_CHAIN_RESUME $_id" ;;
    esac
    _todo="$_todo $(sprintbias_unmet_deps "$_ppath")"
  done
  _CHAIN="$(printf '%s\n' $_CHAIN | sort -n | tr '\n' ' ' | sed 's/ *$//')"
  # A cycle (A needs B, B needs A) never drains: peel off every task whose
  # chain prerequisites are already peeled; whatever is left is the cycle.
  _left="$_CHAIN $TASK_ID"
  while :; do
    _keep=""
    for _id in $_left; do
      for _d in $(sprintbias_unmet_deps "$(sprintbias_task_path "$_id")"); do
        case " $_left " in *" $_d "*) _keep="$_keep $_id"; continue 2 ;; esac
      done
    done
    [ "$(echo $_keep)" = "$(echo $_left)" ] && break
    _left="$_keep"
  done
  # Then drop tasks that merely wait on the cycle (nothing left needs them).
  while :; do
    _keep=""
    for _id in $_left; do
      for _d in $_left; do
        case " $(sprintbias_unmet_deps "$(sprintbias_task_path "$_d")") " in
          *" $_id "*) _keep="$_keep $_id"; continue 2 ;;
        esac
      done
    done
    [ "$(echo $_keep)" = "$(echo $_left)" ] && break
    _left="$_keep"
  done
  [ -n "$(echo $_left)" ] && _CHAIN_HOLD+=("a cycle: $(echo $_left | sed 's/ / ↔ /g'); fix **Depends on** in one of them")

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
      echo "▸ Dry run: #$TASK_ID would be held, waiting on: ${_CHAIN_HOLD[*]} (nothing moved)."
      _ONE_WHY="held: waiting on ${_CHAIN_HOLD[*]}"; return 0
    elif [ -n "$_CHAIN$_CHAIN_RESUME" ]; then
      _pre="$(echo $_CHAIN_RESUME $_CHAIN | tr ' ' '\n' | sort -n | tr '\n' ' ' | sed 's/ *$//; s/ /, /g')"
      echo "▸ Dry run: would work prerequisites $_pre, then #$TASK_ID (nothing moved)."
    else
      echo "▸ Dry run: would work #$TASK_ID from $_stage/ (nothing moved)."
    fi
    # The launch order preview reads each file where it lies.
    for _id in $_CHAIN_RESUME $_CHAIN; do _named_add "$(sprintbias_task_path "$_id")"; done
    _named_add "$_path"
    _ONE_RC=0; return 0
  fi

  # doing/: resume a task whose run is over; a live one needs --force.
  if [ "$_stage" = "doing" ]; then
    if ! sprintbias_run_live "$_name" "$$"; then
      echo "▸ $TASK_ID is in doing/ and its last run is over — resuming it in place."
      echo ""
      _named_claim "$_name"
      _ONE=("$_path")
    elif [ "$FORCE" -eq 1 ]; then
      echo "▸ $TASK_ID is in doing/ with a live run — resuming it in place anyway (--force)."
      echo ""
      _named_claim "$_name"
      _ONE=("$_path")
    else
      echo "✗ $TASK_ID is in flight: another work run has it in doing/ right now."
      echo "  Let that run finish. To take it over anyway:"
      echo "    ./sprint.sh work $TASK_ID --force"
      _ONE_RC=1; _ONE_WHY="in flight in another work run (take it over: ./sprint.sh work $TASK_ID --force)"; return 0
    fi
  fi

  # Check dependencies BEFORE any move into next/. A prerequisite only the person can
  # move holds the task and changes nothing: no move up, no move back, no work.
  if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
    _held_bits="$(printf '%s, ' "${_CHAIN_HOLD[@]}")"
    echo "⏳ held: waiting on ${_held_bits%, }"
    echo "   $TASK_ID depends on work only you can move forward. Left in $_stage/ untouched."
    _unproven_note $_CHAIN_UNPROVEN
    _ONE_WHY="held: waiting on ${_held_bits%, }"; return 0
  fi

  # A doing/ prerequisite whose run is over resumes in this run: claim it now.
  for _id in $_CHAIN_RESUME; do
    _pname="$(basename "$(sprintbias_task_path "$_id")")"
    sprintbias_run_live "$_pname" "$$" || _named_claim "$_pname"
  done

  # The chain comes in through the gate and runs in dependency order, N last;
  # a prerequisite that does not grade READY stops the run.
  if [ -n "$_CHAIN" ]; then
    echo "▸ #$TASK_ID depends on ${_CHAIN// /, } — bringing that work in first."
    echo ""
  fi
  for _id in $_CHAIN; do
    _ppath="$(sprintbias_task_path "$_id")"
    _pname="${_ppath##*/}"
    case "$(sprintbias_task_stage "$_id")" in
      next)
        if [ "$FORCE" -eq 1 ] || [ "$(sprintbias_review_verdict "$_ppath")" = "READY" ]; then
          _CHAIN_FILES+=("$_ppath")
          continue
        fi
        sprintbias_gate_init gate "$NEXT_DIR"
        sprintbias_gate_review "$_ppath"
        ;;
      *)
        sprintbias_promote_to_sprint "$_ppath" work
        ;;
    esac
    case "${SPRINTBIAS_GATE_VERDICT:-}" in
      READY)    sprintbias_promote_summary "$_pname"; _CHAIN_FILES+=("$NEXT_DIR/$_pname") ;;
      COMPLETE) sprintbias_promote_summary "$_pname" ;;
      EMIT)     _emitted=1 ;;
      *)
        sprintbias_promote_summary "$_pname"
        echo ""
        echo "  #$TASK_ID not worked: its prerequisite #$_id did not grade READY."
        echo "  Resolve #$_id, then re-run: ./sprint.sh work $TASK_ID"
        _ONE_WHY="not worked: its prerequisite #$_id did not grade READY"; return 0
        ;;
    esac
  done
  if [ "$_emitted" -eq 1 ]; then
    echo ""
    echo "▸ Readiness check emitted for the prerequisites — run the prompt(s) above."
    echo "  When they land READY in next/, run: ./sprint.sh work $TASK_ID"
    _ONE_WHY="readiness check emitted for its prerequisites"; return 0
  fi
  [ -n "$_CHAIN" ] && echo ""

  case "$_stage" in
    next)
      # In the sprint: worked as the queue would, unless open (no --force). An
      # unvetted task goes through the shared gate first, as a prerequisite
      # and plan start do; READY stays in next/.
      if [ "$FORCE" -ne 1 ]; then
        if [ "$(sprintbias_review_verdict "$_path")" != "READY" ]; then
          echo "▸ $TASK_ID is in next/ with no READY stamp — screening it through the readiness check first…"
          echo ""
          sprintbias_gate_init gate "$NEXT_DIR"
          sprintbias_gate_review "$_path"
          _named_gate_route "$TASK_ID" "$_name"
          [ "$_ONE_RC" -eq 0 ] || return 0
        fi
        # Suggested answers are taken; a question with none is the person's
        # decision: filed as their task, which this one waits on in next/.
        if sprintbias_has_open_questions "$_path" \
             && sprintbias_hold_open_questions "$_path"; then
          _pre="$(sprintbias_decision_holds "$_path" | head -1 | cut -d'|' -f1)"
          echo ""
          echo "  Not worked — it waits on your decision; answer it, then:"
          echo "    ./sprint.sh ship --accept $_pre"
          echo "    ./sprint.sh work $TASK_ID"
          _ONE_RC=2; _ONE_WHY="waits on your decision #$_pre: answer it, then ./sprint.sh ship --accept $_pre"; return 0
        fi
      fi
      _ONE=("$_path")
      ;;
    backlog)
      # Through the shared gate: READY → worked, COMPLETE → review/, a Done
      # when with no test stays in backlog/.
      echo "▸ $TASK_ID is in $_stage/ — screening it through the readiness check before working…"
      echo ""
      sprintbias_promote_to_sprint "$_path" work
      _named_gate_route "$TASK_ID" "$_name"
      [ "$_ONE_RC" -eq 0 ] || return 0
      _ONE=("$NEXT_DIR/$_name")
      ;;
    review|done)
      # Re-run: pull it back to doing/, reset the old ## Completed audit block
      # so the router doesn't short-circuit, rework it, and re-route to review/.
      echo "▸ $TASK_ID is in $_stage/ — re-running it (reset audit block + rework)."
      echo ""
      _named_claim "$_name"
      move_file "$_path" "$WORKING_DIR/$_name"
      _strip_section "$WORKING_DIR/$_name" Completed
      _ONE=("$WORKING_DIR/$_name")
      ;;
  esac

  # The chain runs ahead of N; the prereq pass below adds any doing/ resumes.
  # A file another named id already brought in joins once.
  for _f in ${_CHAIN_FILES[@]+"${_CHAIN_FILES[@]}"} "${_ONE[@]}"; do _named_add "$_f"; done
  _ONE_RC=0
}
_named_add() {
  case " ${_NAMED_FILES[*]-} " in *" $1 "*) ;; *) _NAMED_FILES+=("$1") ;; esac
}

# _named_gate_route ID NAME — after the shared gate reviews a named task:
# READY goes on to be worked (_ONE_RC 0); any other verdict says its next step.
_named_gate_route() {
  sprintbias_promote_summary "$2"
  _ONE_RC=2
  case "${SPRINTBIAS_GATE_VERDICT:-}" in
    READY)    echo ""; _ONE_RC=0 ;;
    PERSON)   _named_next "./sprint.sh ship --accept $1"; _ONE_WHY="the gate made it yours: ./sprint.sh ship --accept $1" ;;
    EMIT)     echo "  When it lands READY in next/, run: ./sprint.sh work $1"; _ONE_WHY="readiness check emitted" ;;
    COMPLETE) echo ""; echo "  Not worked — resolve the above, then re-run: ./sprint.sh work $1"; _ONE_WHY="already in the codebase (COMPLETE)" ;;
    *)        echo ""; echo "  Not worked — resolve the above, then re-run: ./sprint.sh work $1"; _ONE_WHY="not worked: the readiness check graded it ${SPRINTBIAS_GATE_VERDICT:-no verdict}" ;;
  esac
}

# _named_recap — with several ids, one result line per id (where it stands,
# and why when short of review/), then the tally; _NAMED_LEFT counts the ids
# short of review/ (the run then exits non-zero, as ship's several ids do).
_named_recap() {
  [ ${#TASK_IDS[@]} -gt 1 ] || return 0
  local id st why rec path
  local -a ok left
  ok=(); left=()
  echo "▸ Named tasks:"
  for id in "${TASK_IDS[@]}"; do
    why=""
    for rec in ${_NAMED_NOTES[@]+"${_NAMED_NOTES[@]}"}; do
      [ "${rec%%"$FAIL_DELIM"*}" = "$id" ] && why="${rec#*"$FAIL_DELIM"}"
    done
    st="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    if [ "$DRY_RUN" -eq 1 ]; then
      if [ -z "$why" ]; then echo "    #$id would work"; ok+=("$id")
      else echo "    #$id would not work — $why"; left+=("$id"); fi
      continue
    fi
    case "$st" in
      review|done) echo "    #$id → $st/${why:+ — $why}"; ok+=("$id"); continue ;;
    esac
    if [ -z "$why" ] && [ -n "$path" ]; then
      case "$st" in
        doing) why="$(_outcome_brief "$path")"; why="${why:-unfinished}" ;;
        next)
          if declare -F _needs_clause >/dev/null && [ -n "$(sprintbias_unmet_deps "$path")" ]; then
            why="waits on $(_needs_clause "$path")"
          else
            why="not launched this run"
          fi ;;
      esac
    fi
    echo "    #$id → ${st:-missing}/${why:+ — $why}"
    left+=("$id")
  done
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "▸ Would work: ${ok[*]:-none} · Would not: ${left[*]:-none}"
  elif [ -z "${_IN_PIPELINE:-${_SPRINTBIAS_PIPELINE:-}}" ]; then
    # Inside the pipeline (work), its sign-off list ends on the tally.
    echo "▸ In review: ${ok[*]:-none} · Not in review: ${left[*]:-none}"
    [ ${#left[@]} -eq 0 ] || echo "✗ Not in review/: ${left[*]}" >&2
  fi
  _NAMED_LEFT=${#left[@]}
}
