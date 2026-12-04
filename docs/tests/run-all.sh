#!/usr/bin/env bash
# run-all.sh — Entry point for the SprintBias *platform* test suite.
#
# Dev-only (does not ship). See docs/guides/running-tests.md.
#
# Usage:
#   bash docs/tests/run-all.sh              # unit: all test-*.sh
#   bash docs/tests/run-all.sh --unit       # same
#   bash docs/tests/run-all.sh --emit       # unit + emit/matrix smokes
#   bash docs/tests/run-all.sh -j N         # N scripts at once (RUN_ALL_JOBS; default: CPU count)
#   bash docs/tests/run-all.sh --slowest    # after the totals, the ten slowest scripts
#   bash docs/tests/run-all.sh --fail-fast  # stop at the first failing script
#   bash docs/tests/run-all.sh --list       # print what would run
#   bash docs/tests/run-all.sh --live       # print pointer to dual-provider guide
#
# Each script is capped at RUN_ALL_TIMEOUT seconds (default 400; 0 = no cap).
# The summary leads with each failing script: its cause (its first FAIL line
# and detail, its last output lines, or the time-out) and its rerun command.
# Exit 0 only if every selected script exits 0; 2 on a bad option.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TESTS="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

CAP_DEFAULT=400
USAGE="Usage: run-all.sh [--unit|--emit|--live] [-j N] [--slowest] [--fail-fast] [--list] [--help]"

# Scripts that cannot share the machine run alone, one at a time, after the
# parallel batch. One per line: the file name, then the reason. Fix a script
# rather than list it; add one only for a failure seen under -j.
RUN_ALONE='
'

MODE=unit
LIST_ONLY=0
SLOWEST=0
FAIL_FAST=0
jobs="${RUN_ALL_JOBS:-}"

bad_jobs() { echo "run-all.sh: the job count must be a whole number above 0 (got: ${1:-nothing})" >&2; echo "$USAGE" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --unit)  MODE=unit ;;
    --emit)  MODE=emit ;;
    --live)  MODE=live ;;
    --list)  LIST_ONLY=1 ;;
    --slowest) SLOWEST=1 ;;
    --fail-fast) FAIL_FAST=1 ;;
    -j)      [ $# -ge 2 ] || bad_jobs; jobs="$2"; shift ;;
    -j*)     jobs="${1#-j}" ;;
    -h|--help)
      sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $1 (try --help)" >&2
      echo "$USAGE" >&2
      exit 2
      ;;
  esac
  shift
done

if [ -z "$jobs" ]; then
  jobs="$(getconf _NPROCESSORS_ONLN 2>/dev/null || true)"
  case "$jobs" in ''|*[!0-9]*|0) jobs=4 ;; esac
fi
case "$jobs" in ''|*[!0-9]*|0*) bad_jobs "$jobs" ;; esac

if [ "$MODE" = "live" ]; then
  cat <<'LIVE'
Tier 3 (live dual-provider) is not automated in this harness.

Follow the maintainer ritual:
  docs/guides/dual-provider-smoke.md

Preconditions: ./release.sh, then fresh setup.sh into /tmp per provider.
For a lighter Grok check (mostly offline):
  bash docs/tests/smoke-grok-spine.sh
LIVE
  exit 0
fi

# Ordered unit scripts: discovery is stable sort. Anything new matching
# test-*.sh is picked up.
unit_scripts=()
while IFS= read -r f; do
  unit_scripts+=("$f")
done < <(find "$TESTS" -maxdepth 1 -name 'test-*.sh' -type f | sort)

emit_scripts=(
  "$TESTS/test-command-matrix-smoke.sh"
  "$TESTS/smoke-grok-spine.sh"
)

scripts=("${unit_scripts[@]}")
if [ "$MODE" = "emit" ]; then
  # unit first, then emit extras (skip if already in unit list)
  for e in "${emit_scripts[@]}"; do
    base=$(basename "$e")
    already=0
    for u in "${unit_scripts[@]}"; do
      [ "$(basename "$u")" = "$base" ] && already=1 && break
    done
    [ "$already" -eq 0 ] && [ -f "$e" ] && scripts+=("$e")
  done
fi

if [ "$LIST_ONLY" -eq 1 ]; then
  echo "Mode: $MODE"
  for s in "${scripts[@]}"; do
    echo "  ${s#$ROOT/}"
  done
  exit 0
fi

# Order: the parallel batch in discovery order, then the run-alone scripts.
alone_names=" $(printf '%s\n' "$RUN_ALONE" | awk 'NF {print $1}' | tr '\n' ' ')"
batch=(); alone=()
for s in "${scripts[@]}"; do
  case "$alone_names" in *" $(basename "$s") "*) alone+=("$s") ;; *) batch+=("$s") ;; esac
done
order=(${batch[@]+"${batch[@]}"} ${alone[@]+"${alone[@]}"})
total=${#order[@]}
nbatch=${#batch[@]}

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ platform suite  mode=$MODE  scripts=$total  jobs=$jobs"
echo "  guide: docs/guides/running-tests.md"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Each script runs in its own slot: no stdin (a prompt waiting on a key would
# hang the suite), none of the caller's SPRINTBIAS_* settings (a --fast run or
# a job slot must not reach the stubs), its output buffered to a file, and a
# cap (RUN_ALL_TIMEOUT seconds; 0 turns it off). The cap is a shell watchdog
# per slot: the script runs as a plain background job, which a non-interactive
# shell keeps in the caller's process group (a new group could leave the
# caller's y/N prompt in the background, where its read stops the job), and on
# expiry the watchdog stops the script's whole tree. A background job starts
# with SIGINT and SIGQUIT ignored, and a script cannot trap a signal ignored at
# its start, so a one-line shim puts both back to default before the script
# runs (tests that send Ctrl-C to what they start rely on it), and the trap
# below stops every running slot's tree on Ctrl-C or TERM to the suite.
# shellcheck source=../sprintbias/lib.sh
source "$ROOT/docs/sprintbias/lib.sh"
sig_default=()
if command -v perl >/dev/null 2>&1; then
  sig_default=(perl -e '$SIG{INT}=$SIG{QUIT}="DEFAULT"; exec @ARGV or die "exec: $!\n"')
elif command -v python3 >/dev/null 2>&1; then
  sig_default=(python3 -c 'import os,signal,sys
for s in (signal.SIGINT, signal.SIGQUIT): signal.signal(s, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])')
else
  echo "  (no perl or python3: scripts run with Ctrl-C ignored)" >&2
fi
clean_env=(env)
while IFS= read -r v; do clean_env+=(-u "$v"); done < <(compgen -e | grep '^SPRINTBIAS_' || true)
cap="${RUN_ALL_TIMEOUT:-$CAP_DEFAULT}"
case "$cap" in ''|*[!0-9]*) echo "RUN_ALL_TIMEOUT must be whole seconds (got: $cap)" >&2; exit 2 ;; esac
BUF="$(mktemp -d "${TMPDIR:-/tmp}/run-all.XXXXXX")"

# run_slot I SCRIPT — run one script under its cap; its output goes to the
# slot's stdout (the buffer), and "RC TIMED_OUT SECONDS" to $BUF/I.rc last.
run_slot() {
  local i="$1" s="$2" t0=$SECONDS child watcher="" rc timed=0
  ${sig_default[@]+"${sig_default[@]}"} "${clean_env[@]}" bash "$s" </dev/null &
  child=$!
  if [ "$cap" != 0 ]; then
    ( sleep "$cap"; : > "$BUF/$i.cap"; sprintbias_kill_tree "$child" ) </dev/null >/dev/null 2>&1 &
    watcher=$!
  fi
  # 2>/dev/null drops the shell's "Terminated" job notice from the buffer.
  set +e; wait "$child" 2>/dev/null; rc=$?; set -e
  if [ -f "$BUF/$i.cap" ]; then
    # Expired: let the watchdog finish the tree kill.
    timed=1
    wait "$watcher" 2>/dev/null || true
  elif [ -n "$watcher" ]; then
    # The sleep first: once the watcher dies its sleep is re-parented, out of
    # pkill -P's reach.
    pkill -P "$watcher" 2>/dev/null || true
    kill "$watcher" 2>/dev/null || true
    wait "$watcher" 2>/dev/null || true
  fi
  echo "$rc $timed $((SECONDS - t0))" > "$BUF/$i.rc.tmp"
  mv "$BUF/$i.rc.tmp" "$BUF/$i.rc"
}

live=""   # pids of running slots
on_signal() {
  trap - INT TERM
  # shellcheck disable=SC2086
  [ -n "$live" ] && sprintbias_kill_tree $live
  rm -rf "$BUF"
  echo ""
  echo "▸ Interrupted"
  exit "$1"
}
trap 'on_signal 130' INT
trap 'on_signal 143' TERM
trap 'rm -rf "$BUF"' EXIT

PASS_S=0
FAIL_S=0
FAILED_IDX=(); RETRY_IDX=()
TIMES=""
t_start=$SECONDS

# write_cause OUT RC TIMED — why a script failed, read from its own output:
# its first FAIL / ✗ / not ok line and the more-indented lines under it (the
# unit-script contract prints expected and actual there), else its last
# output lines, else the time-out. At most 6 lines.
write_cause() {
  if [ "$3" -eq 1 ]; then echo "timed out after ${cap}s"; return 0; fi
  local hit
  # awk caps the lines itself: a head in the pipe would close it early on a
  # long dump, and pipefail with set -e would then end the suite mid-run.
  hit="$(awk '
    function ind(l) { match(l, /^[ \t]*/); return RLENGTH }
    found { if (NF && ind($0) > base && n < 6) { print substr($0, base + 1); n++; next } exit }
    /^[ \t]*(FAIL|✗|not ok)/ { found = 1; n = 1; base = ind($0); print substr($0, base + 1) }
  ' "$1")"
  if [ -n "$hit" ]; then printf '%s\n' "$hit"; return 0; fi
  if grep -q '[^[:space:]]' "$1" 2>/dev/null; then
    echo "exit $2 with no FAIL line; its last output:"
    grep '[^[:space:]]' "$1" | tail -5 | sed 's/^[[:space:]]*/  /'
  else
    echo "exit $2 with no output"
  fi
}

# print_block I — the script's whole output and its result line.
print_block() {
  local s="${order[$1]}" name rc timed secs
  name=$(basename "$s")
  echo "── ${s#$ROOT/} ──"
  cat "$BUF/$1.out"
  if [ -f "$BUF/$1.rc" ]; then read -r rc timed secs < "$BUF/$1.rc"; else rc="?"; timed=0; secs=0; fi
  TIMES="$TIMES$secs $name
"
  if [ "$timed" -eq 1 ]; then
    echo "  ▸ script FAIL ($name) timed out after ${cap}s · ${secs}s"
    FAIL_S=$((FAIL_S + 1))
    FAILED_IDX+=("$1")
    write_cause "$BUF/$1.out" "$rc" "$timed" > "$BUF/$1.cause"
  elif [ "$rc" = 0 ]; then
    echo "  ▸ script OK ($name) · ${secs}s"
    PASS_S=$((PASS_S + 1))
  else
    echo "  ▸ script FAIL ($name) exit=$rc · ${secs}s"
    FAIL_S=$((FAIL_S + 1))
    FAILED_IDX+=("$1"); RETRY_IDX+=("$1")
    write_cause "$BUF/$1.out" "$rc" "$timed" > "$BUF/$1.cause"
  fi
  echo ""
}

# Start order: the batch slowest first, by the last run's times (a script with
# no time yet counts as slowest), so a long script does not start last; then
# the run-alone scripts in discovery order. Output keeps discovery order.
TIMES_FILE="$ROOT/docs/tmp/run-all-times"
start=()
if [ "$nbatch" -gt 0 ]; then
  while read -r _ i; do start+=("$i"); done < <(
    i=0
    for s in "${batch[@]}"; do
      t="$(awk -v n="$(basename "$s")" '$2 == n { print $1; exit }' "$TIMES_FILE" 2>/dev/null || true)"
      echo "${t:-99999} $i"; i=$((i + 1))
    done | sort -s -k1,1rn)
fi
i=$nbatch
while [ "$i" -lt "$total" ]; do start+=("$i"); i=$((i + 1)); done

# The pool (Bash 3.2 has no wait -n): start slots up to the job count, poll
# each running pid with kill -0, and print each block once it and every
# script before it have finished. The run-alone scripts start only when the
# batch has finished, one at a time.
launched=0; printed=0; active=0; STOPPED=""
pid_of=(); state=()
while [ "$printed" -lt "$total" ]; do
  while [ "$launched" -lt "$total" ]; do
    i="${start[$launched]}"
    if [ "$i" -lt "$nbatch" ]; then
      [ "$active" -lt "$jobs" ] || break
    else
      [ "$active" -eq 0 ] || break
    fi
    run_slot "$i" "${order[$i]}" > "$BUF/$i.out" 2>&1 &
    pid_of[$i]=$!; state[$i]=run
    live="$live $!"
    active=$((active + 1)); launched=$((launched + 1))
  done
  changed=0
  still=""
  for i in "${!state[@]}"; do
    [ "${state[$i]}" = run ] || continue
    if kill -0 "${pid_of[$i]}" 2>/dev/null; then still="$still ${pid_of[$i]}"; else
      wait "${pid_of[$i]}" 2>/dev/null || true
      state[$i]=fin; active=$((active - 1)); changed=1
      if [ "$FAIL_FAST" -eq 1 ] && [ -z "$STOPPED" ]; then
        read -r rc timed _ 2>/dev/null < "$BUF/$i.rc" || { rc=1; timed=0; }
        [ "$rc" = 0 ] && [ "$timed" -eq 0 ] || STOPPED="$(basename "${order[$i]}")"
      fi
    fi
  done
  live="$still"
  if [ -n "$STOPPED" ]; then
    # --fail-fast: launch nothing more, stop every running slot's tree, print
    # what finished, and go to the summary.
    # shellcheck disable=SC2086
    [ -n "$live" ] && { sprintbias_kill_tree $live; for p in $live; do wait "$p" 2>/dev/null || true; done; }
    live=""
    for i in "${!state[@]}"; do
      [ "$i" -ge "$printed" ] && [ "${state[$i]}" = fin ] && print_block "$i"
    done
    break
  fi
  while [ "$printed" -lt "$total" ] && [ "${state[$printed]:-}" = fin ]; do
    print_block "$printed"
    printed=$((printed + 1)); changed=1
  done
  [ "$changed" -eq 1 ] || sleep 0.1
done
mkdir -p "$ROOT/docs/tmp" && printf '%s' "$TIMES" > "$TIMES_FILE" 2>/dev/null || true

# A script that failed beside the others gets one more run, alone. Timing
# checks can lose a race on a loaded machine; a real defect fails alone too.
# One that passes alone is listed as flaky and does not fail the suite. A
# time-out is not retried (the cap is far above any script's run), and more
# than RUN_ALL_RETRY_MAX (5) failures reads as real breakage: no retries.
FLAKY_NAMES=()
retry_max="${RUN_ALL_RETRY_MAX:-5}"
case "$retry_max" in ''|*[!0-9]*) retry_max=5 ;; esac
if [ -z "$STOPPED" ] && [ "${#RETRY_IDX[@]}" -gt 0 ] && [ "$FAIL_S" -le "$retry_max" ] && [ "$total" -gt 1 ]; then
  echo "▸ Re-running ${#RETRY_IDX[@]} failed script(s) alone"
  for i in "${RETRY_IDX[@]}"; do
    name="$(basename "${order[$i]}")"
    run_slot "r$i" "${order[$i]}" > "$BUF/r$i.out" 2>&1
    read -r rc timed secs < "$BUF/r$i.rc"
    if [ "$rc" = 0 ] && [ "$timed" -eq 0 ]; then
      echo "  ▸ script OK alone ($name) · ${secs}s — flaky beside the others"
      FAIL_S=$((FAIL_S - 1)); PASS_S=$((PASS_S + 1)); FLAKY_NAMES+=("$name")
      kept=()
      for k in "${FAILED_IDX[@]}"; do [ "$k" = "$i" ] || kept+=("$k"); done
      FAILED_IDX=(${kept[@]+"${kept[@]}"})
    else
      echo "  ▸ script FAIL alone ($name) exit=$rc · ${secs}s"
      write_cause "$BUF/r$i.out" "$rc" "$timed" > "$BUF/$i.cause"
    fi
  done
  echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ Suite: $PASS_S passed, $FAIL_S failed (of $total scripts) · $((SECONDS - t_start))s"
if [ -n "$STOPPED" ]; then
  echo "  Stopped at the first failure ($STOPPED, --fail-fast): $((total - PASS_S - FAIL_S)) script(s) not run or stopped."
fi
# Each failing script first, in discovery order: its cause and how to rerun it.
if [ "$FAIL_S" -gt 0 ]; then
  echo "  Failed:"
  for i in $(printf '%s\n' "${FAILED_IDX[@]}" | sort -n); do
    name="$(basename "${order[$i]}")"
    if grep -q '^timed out after' "$BUF/$i.cause"; then echo "    - $name (timed out)"; else echo "    - $name"; fi
    sed 's/^/        /' "$BUF/$i.cause"
    echo "        rerun: bash ${order[$i]#"$ROOT"/}"
  done
fi
if [ "${#FLAKY_NAMES[@]}" -gt 0 ]; then
  echo "  Flaky (failed beside the others, passed alone):"
  for n in "${FLAKY_NAMES[@]}"; do echo "    - $n"; done
fi
if [ "$SLOWEST" -eq 1 ]; then
  echo "  Slowest:"
  printf '%s' "$TIMES" | sort -rn -k1,1 | head -10 | awk '{printf "    %4ss  %s\n", $1, $2}'
fi
if [ "$FAIL_S" -gt 0 ]; then
  echo "  See docs/guides/running-tests.md"
  exit 1
fi
echo "  All selected scripts green."
exit 0
