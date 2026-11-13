#!/usr/bin/env bash
# status-task.sh — One task's status: where it sits, why, and the next step.
# See: ./sprint.sh help status
#
# Invoked as: ./sprint.sh status <id>
#
# Shell only, no AI, changes nothing. Prints the task's folder and what it
# means, its plan, what it depends on and what waits on it (from the other
# tasks' **Depends on** lines), its proof or its Tests, the cause records plan
# check prints (lib.sh sprintbias_task_causes) or else why it is not landed
# (sprintbias_member_why), then one result line and Next: ./sprint.sh ….
# A bare number always means a task; a plan with the same id gets a pointer.
#
# Exit: 0 task shown · 1 misuse or no such task.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
cd "$PROJECT_ROOT"
source "$SCRIPT_DIR/../lib.sh"

usage() { echo "Usage: ./sprint.sh status <id>   # task id; plan check <id> for a plan" >&2; }

[ "$#" -eq 1 ] || { usage; exit 1; }
RAW="${1#\#}"
[[ "$RAW" =~ ^[0-9]{1,18}$ ]] || { usage; exit 1; }
ID=$((10#$RAW))

sprintbias_task_index_build
PLAN_POINTER=""
sprintbias_find_plan "$ID" >/dev/null && PLAN_POINTER="Plan $ID: ./sprint.sh plan check $ID"

if ! FILE="$(sprintbias_task_path "$ID")"; then
  echo "No task $ID." >&2
  [ -n "$PLAN_POINTER" ] && echo "$PLAN_POINTER" >&2
  exit 1
fi
STAGE="${FILE#docs/tasks/}"; STAGE="${STAGE%%/*}"

case "$STAGE" in
  backlog) MEANING="waiting to be planned" ;;
  next)    MEANING="ready to work: the sprint" ;;
  doing)   MEANING="being worked now" ;;
  blocked) MEANING="cannot start yet" ;;
  review)  MEANING="built, waiting for sign-off" ;;
  done)    MEANING="signed off" ;;
esac

TITLE="$(grep -m1 '^# ' "$FILE" 2>/dev/null | tr -d '\r' | sed -E 's/^# *//; s/^Task [0-9]+: *//')" || TITLE=""

# Plans: the primary (lowest id, the reverse-index rule), then the others.
PLAN="$(sprintbias_primary_plan_of "$ID")"
OTHERS=""
if [ -n "$PLAN" ]; then
  while IFS= read -r _pf; do
    [ -n "$_pf" ] || continue
    _pid="$(sprintbias_plan_file_id "$_pf")"   # zeros already stripped, no wrap
    [ "$_pid" != "$PLAN" ] || continue
    case " $OTHERS " in *" $_pid "*) continue ;; esac
    sprintbias_plan_member_ids "$_pf" | grep -qx "$ID" && OTHERS="${OTHERS:+$OTHERS }$_pid"
  done <<EOF
$(sprintbias_plan_files 2>/dev/null)
EOF
fi
PLAN_LINE="${PLAN:-none}"
[ -n "$OTHERS" ] && PLAN_LINE="$PLAN_LINE (also in ${OTHERS// /, })"

DEPS=""
while read -r _kind _tok; do
  [ "$_kind" = "id" ] && DEPS="${DEPS:+$DEPS }$((10#$_tok))"
done <<EOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$FILE" "Depends on")")
EOF
DEPENDENTS="$(sprintbias_dependents_of --forward "$ID" | tr '\n' ' ' | sed 's/ *$//')"

TESTS="$(sprintbias_meta_value "$FILE" Tests | sed 's/[[:space:]]*$//')"
PROOF=""
if sprintbias_has_proof "$FILE"; then
  # The line sprintbias_has_proof counts: under ## Completed, outside fences.
  PROOF="$(tr -d '\r' <"$FILE" | LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
      sb_fence($0, fence) { fence = !fence; next }
      fence { next }
      /^## Completed[[:space:]]*$/ { inc = 1; next }
      /^## / { inc = 0 }
      { line = tolower($0) }
      inc && line ~ /^(- )?\*\*proof(\*\*:|:\*\*)[[:space:]]*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/ \
          && line ~ /[[:space:]]pass\.?[[:space:]]*$/ { print; exit }
    ' | sed -E 's/^[^:]*:(\*\*)?[[:space:]]*//')" || PROOF=""
fi

_sprintbias_standing "$ID"; STANDING="$_sb_standing"
CAUSES="$(sprintbias_task_causes "$PLAN" "$ID" "$SPRINTBIAS_STALL_MIN")"
SPRINTBIAS_WHY_TEXT="" SPRINTBIAS_WHY_CMD=""
[ -n "$CAUSES" ] || sprintbias_member_why "$ID" "$STAGE" "$FILE" "$STANDING" "$PLAN"

echo "▸ Task $ID — ${TITLE:-$(basename "$FILE" .md)}"
echo ""
printf '  %-12s %s (%s)\n' "Folder:" "$STAGE" "$MEANING"
printf '  %-12s %s\n' "Plan:" "$PLAN_LINE"
printf '  %-12s %s\n' "Depends on:" "$( [ -n "$DEPS" ] && sprintbias_dep_list "$DEPS" || echo none)"
printf '  %-12s %s\n' "Dependents:" "$( [ -n "$DEPENDENTS" ] && sprintbias_dep_list "$DEPENDENTS" || echo none)"
if [ -n "$PROOF" ]; then
  printf '  %-12s %s\n' "Proof:" "$PROOF"
else
  printf '  %-12s %s\n' "Tests:" "${TESTS:-none}"
fi
if [ -n "$CAUSES" ]; then
  echo ""
  echo "  Blocked:"
  while IFS='|' read -r _cp _cid _ccause _cev; do
    [ -n "$_cid" ] || continue
    printf '  #%-5s %s: %s\n' "$_cid" "$_ccause" "$_cev"
    printf '         → ./sprint.sh %s\n' "$(sprintbias_cause_cmd "$_ccause" "$_cid" "$PLAN")"
  done <<EOF
$CAUSES
EOF
elif [ -n "$SPRINTBIAS_WHY_TEXT" ]; then
  echo ""
  printf '  %-12s %s\n' "Why:" "$SPRINTBIAS_WHY_TEXT"
fi
echo ""

# ── Result, then the one next command ────────────────────────────────
if [ -n "$CAUSES" ]; then
  IFS='|' read -r _cp _cid _ccause _cev <<EOF
$CAUSES
EOF
  RESULT="Task $ID reads blocked: $(sprintbias_cause_label "$_ccause")."
  NEXT="$(sprintbias_cause_cmd "$_ccause" "$_cid" "$PLAN")"
else
  # The why line's lead words: up to its first colon, unless that colon sits
  # inside a parenthesis ("paused (crew: core), …"), which keeps the whole line.
  WHY_LEAD="${SPRINTBIAS_WHY_TEXT%%:*}"
  case "$WHY_LEAD" in *"("*) case "$WHY_LEAD" in *")"*) ;; *) WHY_LEAD="$SPRINTBIAS_WHY_TEXT" ;; esac ;; esac
  case "$STANDING" in
    signed-off)
      RESULT="Task $ID is signed off; nothing to do."; NEXT="status" ;;
    human)
      RESULT="Task $ID is yours: only you can do it and sign it off."; NEXT="promote --accept $ID" ;;
    landed)
      case "$(printf '%s' "$TESTS" | tr '[:upper:]' '[:lower:]')" in
        ""|none) RESULT="Task $ID landed with proof and has no Tests: it takes your sign-off."; NEXT="promote --accept $ID" ;;
        *)       RESULT="Task $ID landed with proof; promote runs its Tests and closes it green."; NEXT="promote $ID" ;;
      esac ;;
    *)
      if [ -n "$SPRINTBIAS_WHY_CMD" ]; then
        RESULT="Task $ID is $STAGE: $WHY_LEAD."; NEXT="$SPRINTBIAS_WHY_CMD"
      elif [[ "$SPRINTBIAS_WHY_TEXT" =~ ^waits\ on\ \#([0-9]+) ]]; then
        RESULT="Task $ID waits on #${BASH_REMATCH[1]}; its status names the step that moves it."
        NEXT="status ${BASH_REMATCH[1]}"
      elif [ "$STAGE" = "doing" ]; then
        RESULT="Task $ID is $WHY_LEAD; if no session has it, ./sprint.sh work $ID --force resumes it."
        NEXT="agents"
      else
        RESULT="Task $ID is $STAGE."; NEXT="work $ID"
      fi ;;
  esac
fi
echo "$RESULT"
[ -n "$PLAN_POINTER" ] && echo "$PLAN_POINTER"
echo "Next: ./sprint.sh $NEXT"
exit 0
