#!/usr/bin/env bash
# work-lib.sh — helpers work.sh sources: the end-of-run reports, crew routing
# and the Files landing step. They read work's run state (TASK_FILES, STATE,
# BATCHOF, PLAN_ID, NEXT_DIR, WORKING_DIR) and call its _run_task, _step_line
# and _queue_files at call time, so they run only inside work.sh.

# _routed_to FILE -> the crew member its **Crew** names: the lead routed it to
# that member, so work leaves it. Fails for an empty or none **Crew**.
_routed_to() {
  local crew
  crew="$(sprintbias_meta_value "$1" Crew | tr -d '[:space:]')"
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
  local pid pf
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    cfiles+=("$path")
    pid="$(sprintbias_meta_value "$path" Plan | tr -d '`*#[:space:]')"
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
    id=$(printf '%s' "$name" | grep -oE '^[0-9]+' || true)
    tests="$(sprintbias_task_tests "$path")"
    [ "$(printf '%s' "$tests" | tr '[:upper:]' '[:lower:]')" = "none" ] && tests=""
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
