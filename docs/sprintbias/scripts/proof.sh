#!/usr/bin/env bash
# proof.sh — Run a task's targeted tests and write its **Proof**: line.
# See: ./sprint.sh help proof
#
# Invoked as: ./sprint.sh proof <id> ["<cmd>" …] [--dry-run]
#
# Shell only, no AI. Runs each command from the project root (no command: the
# task's **Tests** checks, built as ship builds them). All pass: one
# '**Proof**: YYYY-MM-DD · <cmds> · pass' line goes last in ## Completed,
# replacing any earlier one. One fails: every Proof line goes, ## Test log gets
# the command, its exit code and its failure lines (sprintbias_tail_block). The
# file never moves.
# A failing command reruns up to PROOF_RERUNS more times (default 2); a pass
# on a rerun is a flaky test: the line ends 'pass (flaky: F of M runs
# failed)', ## Test log names the flake, and a flaky-test bug is filed (or the
# open one for that command gains a note).
# Each run stops after TEST_TIMEOUT s (default 900, 0 = none): a hang kills the
# command's tree, never reruns, logs 'test hung: <cmd> (<N>m)', files or notes
# its bug, and exits 124.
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
source "$SCRIPT_DIR/flaky-lib.sh"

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
if [ "${#CMDS[@]}" -eq 0 ]; then
  TESTS_V="$(sprintbias_task_tests "$FILE")"
  while IFS=$'\t' read -r kind p args; do
    [ "$kind" = check ] || continue
    if ! sprintbias_test_in_root "$p"; then
      echo "Task $ID: **Tests** entry $p is not under a test root ($(sprintbias_test_roots | tr '\n' ' ' | sed 's/ $//'))." >&2
      exit 2
    fi
    cmd="$(sprintbias_test_cmd "$p")"
    read -r -a words <<< "$args" || true
    for w in ${words[@]+"${words[@]}"}; do cmd="$cmd $(printf '%q' "$w")"; done
    CMDS+=("$cmd")
  done <<EOF
$(sprintbias_tests_entries "$TESTS_V")
EOF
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
LINE="**Proof**: $(date +%Y-%m-%d) · $JOINED · pass"
RERUNS="$(sprintbias_proof_reruns)"

# write_proof MODE — pass: drop every Proof line after ## Completed and put
# LINE last in that section (before its next column-0 ## heading, or at end
# of file), opening a ## Completed when there is none. clear: drop them only.
write_proof() {
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-proof.XXXXXX") || return 1
  SB_MODE="$1" SB_LINE="$LINE" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
    BEGIN { mode = ENVIRON["SB_MODE"]; l = ENVIRON["SB_LINE"] }
    function flush() { printf "%s", pend; pend = "" }
    function place() { print ""; print l; print ""; pend = ""; placed = 1 }
    sb_fence($0, fence) { fence = !fence; flush(); print; next }
    fence { print; next }
    /^## Completed[[:space:]\r]*$/ && !inc { inc = 1; print; next }
    inc && tolower($0) ~ /^(- )?\*\*proof(\*\*:|:\*\*)/ { next }
    inc && mode == "pass" && !placed && /^## / { place() }
    inc && mode == "pass" && !placed && /^[[:space:]\r]*$/ { pend = pend $0 "\n"; next }
    { flush(); print }
    END {
      if (mode != "pass") { flush(); exit }
      if (!inc) { flush(); print ""; print "## Completed"; print ""; print l }
      else if (!placed) { pend = ""; print ""; print l }
    }
  ' "$FILE" > "$tmp" && cat "$tmp" > "$FILE"
  rm -f "$tmp"
}

if [ "$DRY" -eq 1 ]; then
  echo "Would run, from $PROJECT_ROOT:"
  for c in "${CMDS[@]}"; do echo "  $c"; done
  echo "A failing command reruns up to $RERUNS more time(s) (PROOF_RERUNS); each run stops after $(sprintbias_test_timeout)s (TEST_TIMEOUT, 0 = no limit)."
  echo "On a pass, would write to $FILE:"
  echo "  $LINE"
  exit 0
fi

OUT=$(mktemp "${TMPDIR:-/tmp}/sprintbias-proof-out.XXXXXX")
trap 'rm -f "$OUT"' EXIT
RUNS=0 FAILS=0 FLAKY_LOGS=()
for c in "${CMDS[@]}"; do
  echo "▸ $c"
  sprintbias_run_reruns "$c" "$OUT" "$RERUNS" tee
  c1="$(printf '%s' "$c" | LC_ALL=C tr '\r\n' '  ')"
  if [ "$SB_RC" -ne 0 ]; then
    write_proof clear
    TAIL="$(sprintbias_tail_block "$OUT")"
    if [ -n "$SB_HUNG" ]; then
      # A hang never reruns: log it, file or note its bug, and fail.
      LOG="- $(date +%Y-%m-%d) · $SB_HUNG · $SB_FAIL_RC"
      sprintbias_flaky_bug "$c" "#$ID" "$TAIL"
      [ -n "$SB_FLAKY_BUG" ] && LOG="$LOG · bug $SB_FLAKY_BUG"
    else
      LOG="- $(date +%Y-%m-%d) · proof failed: $c1 · exit $SB_RC"
      [ "$SB_RUNS" -gt 1 ] && LOG="$LOG · failed all $SB_RUNS runs"
    fi
    [ -n "$TAIL" ] && LOG="$LOG"$'\n\n'"$TAIL"
    sprintbias_add_test_log "$FILE" "$LOG"
    echo ""
    HOW="exited $SB_RC"; [ -n "$SB_HUNG" ] && HOW="hung and was stopped ($SB_FAIL_RC)"
    echo "✗ Task $ID unproven: \`$c\` $HOW; its output tail is in $FILE ## Test log."
    exit "$SB_RC"
  fi
  RUNS=$((RUNS + SB_RUNS)) FAILS=$((FAILS + SB_FAILS))
  if [ "$SB_FAILS" -gt 0 ]; then
    sprintbias_flaky_bug "$c" "#$ID" "$SB_FAIL_TAIL"
    if [ -z "$SB_FLAKY_BUG" ]; then BUG="no bug filed (see the warning)"
    elif [ "$SB_FLAKY_NEW" -eq 1 ]; then BUG="filed $SB_FLAKY_BUG"
    else BUG="noted on $SB_FLAKY_BUG"; fi
    echo "⚠ Flaky: \`$c\` failed $SB_FAILS of $SB_RUNS runs, then passed; $BUG."
    FLAKY_LOGS+=("- $(date +%Y-%m-%d) · flaky: $c1 · $SB_FAILS of $SB_RUNS runs failed (last exit $SB_FAIL_RC), then passed · $BUG")
  fi
done

[ "$FAILS" -gt 0 ] && LINE="$LINE (flaky: $FAILS of $RUNS runs failed)"
for l in ${FLAKY_LOGS[@]+"${FLAKY_LOGS[@]}"}; do sprintbias_add_test_log "$FILE" "$l"; done
write_proof pass
echo ""
echo "✓ Task $ID proven: $LINE"
