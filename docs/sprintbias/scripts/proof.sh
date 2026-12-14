#!/usr/bin/env bash
# proof.sh — Run a task's targeted tests and write its **Proof**: line.
# See: ./sprint.sh help proof
#
# Invoked as: ./sprint.sh proof <id> ["<cmd>" …] [--dry-run]
#
# Shell only, no AI. Runs each command from the project root (no command: the
# task's **Tests** checks, built as ship builds them, a whole-codebase entry
# beside a targeted one left to the platform suite and named on the line, except on a plan's
# test task, which runs it). All pass: one
# '**Proof**: YYYY-MM-DD · <cmds> · pass' line goes last in ## Completed,
# replacing any earlier one. One fails: every Proof line goes, ## Test log gets
# the command, its exit code and its failure lines (sprintbias_tail_block). The
# file never moves; a stamped, complete doing/ task gets the work command that lands it.
# A failing command reruns up to PROOF_RERUNS more times (default 2); a pass
# on a rerun is a flaky test: the line ends 'pass (flaky: F of M runs
# failed)', ## Test log names the flake, and the fix pass files a fix task on
# this task (or notes the open one for that command). A rerun that fails with the same
# failure lines as the run before is deterministic and stops the reruns; a
# first failure whose command or failure lines name a file another doing/ task
# declares (Touching or Files changed) stops at once and names that task.
# Each run stops after TEST_TIMEOUT s (default 900, 0 = none): a hang kills the
# command's tree, never reruns, logs 'test hung: <cmd> (<N>m)' like any other
# failure, and exits 124. A pass removes each open bug report whose **Fix
# task** is this task (sprintbias_fix_bugs_close).
# Proof lines are those the readers count (column-0, after ## Completed,
# outside fences), so the writer never leaves one a reader would still count.
#
# Exit: 0 proven (or --dry-run) · the failing command's code · 2 misuse
# (no command, no such id, a task outside doing/ or review/).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The project root is the working directory when it holds docs/tasks (sprint.sh
# and work run from there); a direct call from elsewhere uses this file's root.
if [ -d docs/tasks ]; then PROJECT_ROOT="$(pwd)"; else PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"; fi
cd "$PROJECT_ROOT"
source "$SCRIPT_DIR/../lib.sh"
source "$SCRIPT_DIR/signoff-lib.sh"

usage() { echo "Usage: ./sprint.sh proof <id> [\"<cmd>\" …] [--dry-run]" >&2; exit 2; }

DRY=0 RAW="" CMDS=()
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    *) if [ -z "$RAW" ]; then RAW="$a"; else CMDS+=("$a"); fi ;;
  esac
done
RAW="${RAW#\#}"
[[ "$RAW" =~ ^[0-9]{1,18}$ ]] || usage
ID=$((10#$RAW))

FILE="$(sprintbias_task_path "$ID")" || { echo "No task $ID." >&2; exit 2; }
STAGE="${FILE#docs/tasks/}"; STAGE="${STAGE%%/*}"
case "$STAGE" in
  doing|review) ;;
  *) echo "Task $ID is in $STAGE/; proof writes only a task in doing/ or review/." >&2; exit 2 ;;
esac

# No command given: the **Tests** checks (legacy **Proven by** when Tests is
# absent, as ship reads it), each as sprintbias_test_cmd PATH plus its
# arguments quoted one by one, under the same root guard ship applies.
# A whole-codebase entry (sprintbias_is_suite) beside a targeted one is left
# to the platform suite and named on the Proof line; a suite-only task runs it.
SUITE_LEFT=()
if [ "${#CMDS[@]}" -eq 0 ]; then
  TESTS_V="$(sprintbias_task_tests "$FILE")"
  SUITE_KEY="$(_sprintbias_cmd_key "$(sprintbias_suite_cmd)")"
  IS_TT=0; sprintbias_is_plan_test_task "$FILE" && IS_TT=1
  while IFS=$'\t' read -r kind p args; do
    [ "$kind" = check ] || continue
    if ! sprintbias_test_in_root "$p"; then
      echo "Task $ID: **Tests** entry $p is not under a test root ($(sprintbias_test_roots | tr '\n' ' ' | sed 's/ $//'))." >&2
      exit 2
    fi
    cmd="$(sprintbias_test_cmd "$p")"
    read -r -a words <<< "$args" || true
    for w in ${words[@]+"${words[@]}"}; do cmd="$cmd $(printf '%q' "$w")"; done
    # A plan's test task runs the full suite itself (its last command).
    if [ "$IS_TT" -eq 0 ] && sprintbias_is_suite "$cmd" "$SUITE_KEY"; then SUITE_LEFT+=("$cmd"); else CMDS+=("$cmd"); fi
  done <<EOF
$(sprintbias_tests_entries "$TESTS_V")
EOF
  if [ "${#CMDS[@]}" -eq 0 ]; then CMDS=(${SUITE_LEFT[@]+"${SUITE_LEFT[@]}"}); SUITE_LEFT=(); fi
fi
if [ "${#CMDS[@]}" -eq 0 ]; then
  echo "Task $ID has no command to run: give one (./sprint.sh proof $ID \"<cmd>\") or name its checks on the task's **Tests** line." >&2
  exit 2
fi

JOINED=""
for c in "${CMDS[@]}"; do
  c="$(printf '%s' "$c" | LC_ALL=C tr '\r\n' '  ')"
  JOINED="${JOINED:+$JOINED; }$c"
done
for c in ${SUITE_LEFT[@]+"${SUITE_LEFT[@]}"}; do JOINED="$JOINED · left to the platform suite: $c"; done
LINE="**Proof**: $(date +%Y-%m-%d) · $JOINED · pass"
RERUNS="$(sprintbias_proof_reruns)"
RERUN_RULE="Reruns stop at the same failure twice (deterministic), or at once when the failure names a file another doing/ task is changing."
# shellcheck disable=SC2034  # read by sprintbias_run_reruns (flaky-lib.sh)
SB_RERUN_OWNER=owner_of

# owner_of CMD TAIL -> "<path>, which #N is changing" for the first file another doing/ task
# declares (its Touching line or ### Files changed) that CMD or TAIL names as a whole path;
# nothing when none. This task's own declarations never count. Read by sprintbias_run_reruns.
owner_of() {
  local f id paths
  for f in docs/tasks/doing/*.md; do
    [ -f "$f" ] && [ "$f" != "$FILE" ] || continue
    id="$(task_id "$f")"; [ -n "$id" ] || continue
    paths="$(sprintbias_declared_files "$f" all | awk -F'\t' '($1 == "T" || $1 == "F") && $2 !~ /^docs\/tasks\// { print $2 }')"
    [ -n "$paths" ] || continue
    SB_TEXT="$1"$'\n'"$2" SB_ROOT="$PROJECT_ROOT/" SB_PATHS="$paths" SB_ID="$id" LC_ALL=C awk '
      BEGIN {
        t = ENVIRON["SB_TEXT"]; r = ENVIRON["SB_ROOT"]
        while ((i = index(t, r)) > 0) t = substr(t, 1, i - 1) substr(t, i + length(r))
        gsub(/(^|[[:space:]"'"'"'`(=])\.\//, " ", t)
        n = split(ENVIRON["SB_PATHS"], ps, "\n")
        for (k = 1; k <= n; k++) {
          p = ps[k]; if (p == "") continue
          rest = t; off = 0
          while ((i = index(rest, p)) > 0) {
            b = (off + i > 1) ? substr(t, off + i - 1, 1) : ""
            a = substr(t, off + i + length(p), 1)
            if (b !~ /[A-Za-z0-9_.\/-]/ && a !~ /[A-Za-z0-9_\/-]/) { print p ", which #" ENVIRON["SB_ID"] " is changing"; exit }
            off += i; rest = substr(t, off + 1)
          }
        }
      }' | grep . && return 0
  done
  return 0
}

# write_proof MODE — LINE as the task's one Proof line (pass), or every Proof line dropped
# (clear): sprintbias_write_proof in signoff-lib.sh.
write_proof() { sprintbias_write_proof "$FILE" "$1" "$LINE"; }

if [ "$DRY" -eq 1 ]; then
  echo "Would run, from $PROJECT_ROOT:"
  for c in "${CMDS[@]}"; do echo "  $c"; done
  echo "A failing command reruns up to $RERUNS more time(s) (PROOF_RERUNS); each run stops after $(sprintbias_test_timeout)s (TEST_TIMEOUT, 0 = no limit)."
  echo "$RERUN_RULE"
  echo "On a pass, would write to $FILE:"
  echo "  $LINE"
  exit 0
fi

OUT=$(mktemp "${TMPDIR:-/tmp}/sprintbias-proof-out.XXXXXX")
trap 'rm -f "$OUT"' EXIT
RUNS=0 FAILS=0 FLAKY=() FLAKY_LOGS=()
for c in "${CMDS[@]}"; do
  echo "▸ $c"
  sprintbias_run_reruns "$c" "$OUT" "$RERUNS" tee
  c1="$(printf '%s' "$c" | LC_ALL=C tr '\r\n' '  ')"
  if [ "$SB_RC" -ne 0 ]; then
    write_proof clear
    TAIL="$(sprintbias_tail_block "$OUT")"
    if [ -n "$SB_HUNG" ]; then
      # A hang never reruns: log it and fail, like any other failure.
      LOG="- $(date +%Y-%m-%d) · $SB_HUNG · $SB_FAIL_RC"
    else
      LOG="- $(date +%Y-%m-%d) · proof failed: $c1 · exit $SB_RC"
      if [ -n "$SB_OWNER" ]; then LOG="$LOG · fails in $SB_OWNER"
      elif [ -n "$SB_SAME" ]; then LOG="$LOG · deterministic: the same failure in $SB_RUNS runs"
      elif [ "$SB_RUNS" -gt 1 ]; then LOG="$LOG · failed all $SB_RUNS runs"; fi
    fi
    [ -n "$TAIL" ] && LOG="$LOG"$'\n\n'"$TAIL"
    sprintbias_add_test_log "$FILE" "$LOG"
    echo ""
    HOW="exited $SB_RC"; [ -n "$SB_HUNG" ] && HOW="hung and was stopped ($SB_FAIL_RC)"
    [ -n "$SB_OWNER" ] && HOW="$HOW; it fails in $SB_OWNER"
    [ -n "$SB_SAME" ] && HOW="$HOW the same way $SB_RUNS times (deterministic)"
    echo "✗ Task $ID unproven: \`$c\` $HOW; its output tail is in $FILE ## Test log."
    exit "$SB_RC"
  fi
  RUNS=$((RUNS + SB_RUNS)) FAILS=$((FAILS + SB_FAILS))
  if [ "$SB_FAILS" -gt 0 ]; then
    FLAKY+=("$c1" "flaky: $SB_FAILS of $SB_RUNS runs failed (last exit $SB_FAIL_RC), then passed" "$SB_FAIL_TAIL")
  fi
done

# Each flaky command goes through the fix pass, on this task: one fix task per
# command, or a note on the open fix task that already runs it.
if [ "${#FLAKY[@]}" -gt 0 ]; then
  SPRINTBIAS_FIX_IDS=()
  FPRC=0; sprintbias_fix_pass --owner "$ID" -- "${FLAKY[@]}" >/dev/null || FPRC=$?
  i=0
  while [ "$i" -lt "${#FLAKY[@]}" ]; do
    c1="${FLAKY[$i]}"; how="${FLAKY[$((i + 1))]}"; fid="${SPRINTBIAS_FIX_IDS[$((i / 3))]:-}"
    if [ -z "$fid" ]; then FIX="no fix task filed (see the warning)"
    else case " ${SPRINTBIAS_RESEARCH_IDS:-} " in
      *" $fid "*) FIX="research task #$fid (the plan's fix pass passed 10 rounds)" ;;
      *) FIX="fix task #$fid" ;;
    esac; fi
    echo "⚠ Flaky: \`$c1\` ${how#flaky: }; $FIX."
    FLAKY_LOGS+=("- $(date +%Y-%m-%d) · flaky: $c1 · ${how#flaky: } · $FIX")
    i=$((i + 3))
  done
  [ "$FPRC" -ne 3 ] || echo "  The fix pass stopped after 10 rounds: study the research task before another fix."
fi

[ "$FAILS" -gt 0 ] && LINE="$LINE (flaky: $FAILS of $RUNS runs failed)"
for l in ${FLAKY_LOGS[@]+"${FLAKY_LOGS[@]}"}; do sprintbias_add_test_log "$FILE" "$l"; done
write_proof pass
echo ""
echo "✓ Task $ID proven: $LINE"
# A fix that lands closes the bug reports that wait on it.
sprintbias_fix_bugs_close "$ID"
# Held in doing/ by an ## Outcome stamp with its write-up whole, and no run on it:
# work lands it (proof never moves the file).
if [ "$STAGE" = doing ] && [ -n "$(sprintbias_outcome_result "$FILE")" ] \
   && sprintbias_proven_complete "$FILE" && ! sprintbias_task_held_live "$FILE"; then
  echo "  Complete and held in doing/ by its ## Outcome: land it with ./sprint.sh work $ID"
fi
