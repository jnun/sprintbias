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
# Each result line carries the script's elapsed and CPU seconds (user + system,
# children included); docs/tmp/run-all-times keeps "ELAPSED NAME CPU" per script.
# Each script that costs more than RUN_ALL_BUDGET CPU seconds (default 60; 0 =
# off) gets a "slow:" line after the totals; it warns and leaves the exit code.
# The totals line adds the suite's CPU seconds and the load average at start;
# a run started with load above the core count says its elapsed time does not
# count against the budget. A measure that cannot be read prints "unknown".
# At most RUN_ALL_HEAVY_JOBS (default 3) scripts on the heavy list run at once;
# light scripts fill the other job slots.
# The summary leads with each failing script: its cause (its first FAIL line
# and detail, its last output lines, or the time-out) and its rerun command.
# A green run (unit or --emit) writes docs/tmp/run-all.pass, the stamp
# ./release.sh reads; any other run removes it, and --list leaves it alone.
# Exit 0 only if every selected script exits 0; 2 on a bad option.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TESTS="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

CAP_DEFAULT=400
BUDGET_DEFAULT=60
USAGE="Usage: run-all.sh [--unit|--emit|--live] [-j N] [--slowest] [--fail-fast] [--list] [--help]"

# Scripts that cannot share the machine run alone, one at a time, after the
# parallel batch. One per line: the file name, then the reason. Fix a script
# rather than list it; add one only for a failure seen under -j.
RUN_ALONE='
'

# Heavy scripts drive work.sh with real sleeps and many process starts; at
# most RUN_ALL_HEAVY_JOBS (default 3) of them run at once, and light scripts
# fill the other slots. One per line: the file name, then the reason.
RUN_ALL_HEAVY='
test-work-parallel.sh      runs ten work.sh pools at once inside the script
test-work-parallel-plan.sh runs nine work.sh pools at once inside the script
test-work-plan-close.sh    drives work.sh plan close (test task, fix pass) with real sleeps
test-work-resume.sh        drives work.sh resume runs with real sleeps
'
HEAVY_DEFAULT=3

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
      awk 'NR == 1 { next } !/^#/ { exit } { sub(/^# ?/, ""); print }' "$0"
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
heavy_jobs="${RUN_ALL_HEAVY_JOBS-$HEAVY_DEFAULT}"
case "$heavy_jobs" in
  ''|*[!0-9]*|0*) echo "run-all.sh: RUN_ALL_HEAVY_JOBS must be a whole number above 0 (got: ${heavy_jobs:-nothing})" >&2; echo "$USAGE" >&2; exit 2 ;;
esac
# Past 9999 a count adds no limit: hold it there, so a number too big for the
# shell's [ -lt ] never reaches the launch loop.
[ "${#jobs}" -le 4 ] || jobs=9999
[ "${#heavy_jobs}" -le 4 ] || heavy_jobs=9999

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
    echo "  ${s#"$ROOT"/}"
  done
  exit 0
fi

# The release stamp: a green full run writes docs/tmp/run-all.pass holding the
# release fingerprint taken as the run starts (sb_release_fingerprint), so a
# file edited mid-run leaves a stale stamp; release.sh reads it. Any other end
# (red, --fail-fast stop, Ctrl-C) leaves none.
STAMP="$ROOT/docs/tmp/run-all.pass"
rm -f "$STAMP"
RELEASE_FP=""
if [ -f "$TESTS/lib-release-src.sh" ]; then
  # shellcheck source=lib-release-src.sh
  source "$TESTS/lib-release-src.sh"
  RELEASE_FP="$(sb_release_fingerprint "$ROOT" || true)"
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
heavy_names=" $(printf '%s\n' "$RUN_ALL_HEAVY" | awk 'NF {print $1}' | tr '\n' ' ')"
is_heavy=()
for i in "${!order[@]}"; do
  case "$heavy_names" in *" $(basename "${order[$i]}") "*) is_heavy[$i]=1 ;; *) is_heavy[$i]=0 ;; esac
done

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "▸ platform suite  mode=$MODE  scripts=$total  heavy=$heavy_jobs  jobs=$jobs"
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
source "$SB_SRC/docs/sprintbias/lib.sh"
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
budget="${RUN_ALL_BUDGET:-$BUDGET_DEFAULT}"
case "$budget" in ''|*[!0-9]*) echo "RUN_ALL_BUDGET must be whole seconds (got: $budget)" >&2; exit 2 ;; esac
BUF="$(mktemp -d "${TMPDIR:-/tmp}/run-all.XXXXXX")"

# slot_cpu FILE — whole CPU seconds (user + system) of a slot's reaped
# children, from the second line of the times builtin that run_slot wrote to
# FILE; empty when it cannot be read. A comma locale writes 0m1,25s (bash 4+),
# so either decimal mark reads.
slot_cpu() {
  LC_ALL=C awk 'NR == 2 { t = 0; for (f = 1; f <= 2; f++) { v = $f; if (v !~ /^[0-9]+m[0-9]+([.,][0-9]+)?s$/) exit; sub(/s$/, "", v); sub(/,/, ".", v); split(v, a, "m"); t += a[1] * 60 + a[2] } printf "%d\n", t + 0.5 }' "$1" 2>/dev/null || true
}

# load_avg — the 1-minute load average (macOS sysctl, Linux /proc/loadavg);
# empty when it cannot be read. A comma locale's sysctl writes { 4,75 … }, so
# the comma reads as a decimal point.
load_avg() {
  { sysctl -n vm.loadavg 2>/dev/null || cat /proc/loadavg 2>/dev/null || true; } \
    | LC_ALL=C awk '{ gsub(/[{}]/, ""); sub(/,/, ".", $1); if ($1 ~ /^[0-9]+(\.[0-9]+)?$/) print $1; exit }'
}
load_start="$(load_avg || true)"
cores="$(getconf _NPROCESSORS_ONLN 2>/dev/null || true)"
case "$cores" in ''|*[!0-9]*|0) cores="" ;; esac

# run_slot I SCRIPT — run one script under its cap; its output goes to the
# slot's stdout (the buffer), and "RC TIMED_OUT SECONDS CPU" to $BUF/I.rc
# last (CPU empty when unreadable). Run it in its own process (a background
# job or a subshell), so its times hold only this script's tree.
run_slot() {
  local i="$1" s="$2" t0=$SECONDS child watcher="" rc timed=0 cpu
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
  # times runs here, in the slot's own shell: inside $( ) or a pipe it would
  # run in a fresh subshell and report nothing.
  times > "$BUF/$i.times" 2>/dev/null || true
  cpu="$(slot_cpu "$BUF/$i.times" || true)"
  echo "$rc $timed $((SECONDS - t0)) $cpu" > "$BUF/$i.rc.tmp"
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
CPU_TOTAL=0   # becomes "unknown" once a script's CPU cannot be read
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
  local s="${order[$1]}" name rc timed secs cpu=""
  name=$(basename "$s")
  echo "── ${s#"$ROOT"/} ──"
  cat "$BUF/$1.out"
  if [ -f "$BUF/$1.rc" ]; then read -r rc timed secs cpu < "$BUF/$1.rc"; else rc="?"; timed=0; secs=0; fi
  case "$cpu" in ''|*[!0-9]*) cpu=""; CPU_TOTAL=unknown ;; *) [ "$CPU_TOTAL" = unknown ] || CPU_TOTAL=$((CPU_TOTAL + cpu)) ;; esac
  TIMES="$TIMES$secs $name $cpu
"
  secs="${secs}s · ${cpu:-unknown}${cpu:+s} CPU"
  if [ "$timed" -eq 1 ]; then
    echo "  ▸ script FAIL ($name) timed out after ${cap}s · ${secs}"
    FAIL_S=$((FAIL_S + 1))
    FAILED_IDX+=("$1")
    write_cause "$BUF/$1.out" "$rc" "$timed" > "$BUF/$1.cause"
  elif [ "$rc" = 0 ]; then
    echo "  ▸ script OK ($name) · ${secs}"
    PASS_S=$((PASS_S + 1))
  else
    echo "  ▸ script FAIL ($name) exit=$rc · ${secs}"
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
# script before it have finished. At most heavy_jobs heavy scripts run at
# once: while those slots are full, a heavy script waits and the next light
# one in start order takes the free slot. The run-alone scripts start only
# when the batch has finished, one at a time.
printed=0; active=0; heavy_active=0; STOPPED=""
pid_of=(); state=()
while [ "$printed" -lt "$total" ]; do
  k=0
  while [ "$k" -lt "$total" ]; do
    i="${start[$k]}"; k=$((k + 1))
    [ -z "${state[$i]:-}" ] || continue
    if [ "$i" -lt "$nbatch" ]; then
      [ "$active" -lt "$jobs" ] || break
      [ "${is_heavy[$i]}" -eq 0 ] || [ "$heavy_active" -lt "$heavy_jobs" ] || continue
    else
      [ "$active" -eq 0 ] || break
    fi
    run_slot "$i" "${order[$i]}" > "$BUF/$i.out" 2>&1 &
    pid_of[$i]=$!; state[$i]=run
    live="$live $!"
    active=$((active + 1))
    [ "${is_heavy[$i]}" -eq 0 ] || heavy_active=$((heavy_active + 1))
  done
  changed=0
  still=""
  for i in "${!state[@]}"; do
    [ "${state[$i]}" = run ] || continue
    if kill -0 "${pid_of[$i]}" 2>/dev/null; then still="$still ${pid_of[$i]}"; else
      wait "${pid_of[$i]}" 2>/dev/null || true
      state[$i]=fin; active=$((active - 1)); changed=1
      [ "${is_heavy[$i]}" -eq 0 ] || heavy_active=$((heavy_active - 1))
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
RUN_TIMES="$TIMES"   # this run's own times, for the slow lines
# A --fail-fast stop keeps the last run's times for the scripts it did not
# finish, so the next run still starts the slowest first.
if [ -n "$STOPPED" ] && [ -f "$TIMES_FILE" ]; then
  TIMES="$TIMES$(printf '%s' "$TIMES" | awk 'NR == FNR { if (NF) seen[$2] = 1; next } NF && !seen[$2]' - "$TIMES_FILE" 2>/dev/null || true)
"
fi
mkdir -p "$ROOT/docs/tmp" && printf '%s' "$TIMES" | awk NF > "$TIMES_FILE" 2>/dev/null || true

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
    ( run_slot "r$i" "${order[$i]}" ) > "$BUF/r$i.out" 2>&1
    cpu=""; read -r rc timed secs cpu < "$BUF/r$i.rc"
    case "$cpu" in ""|*[!0-9]*) cpu="" ;; esac
    secs="${secs}s · ${cpu:-unknown}${cpu:+s} CPU"
    if [ "$rc" = 0 ] && [ "$timed" -eq 0 ]; then
      echo "  ▸ script OK alone ($name) · ${secs} — flaky beside the others"
      FAIL_S=$((FAIL_S - 1)); PASS_S=$((PASS_S + 1)); FLAKY_NAMES+=("$name")
      kept=()
      for k in "${FAILED_IDX[@]}"; do [ "$k" = "$i" ] || kept+=("$k"); done
      FAILED_IDX=(${kept[@]+"${kept[@]}"})
    else
      echo "  ▸ script FAIL alone ($name) exit=$rc · ${secs}"
      write_cause "$BUF/r$i.out" "$rc" "$timed" > "$BUF/$i.cause"
    fi
  done
  echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
cpu_note="$CPU_TOTAL"; [ "$CPU_TOTAL" = unknown ] || cpu_note="${CPU_TOTAL}s"
echo "▸ Suite: $PASS_S passed, $FAIL_S failed (of $total scripts) · $((SECONDS - t_start))s · $cpu_note CPU · load ${load_start:-unknown} on ${cores:-unknown} cores"
if [ -n "$load_start" ] && [ -n "$cores" ] && LC_ALL=C awk -v l="$load_start" -v c="$cores" 'BEGIN { exit !(l > c) }'; then
  echo "  Busy machine: load $load_start above $cores cores at start, so this run's elapsed time does not count against the budget."
fi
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
# Each script over the CPU budget, costliest first: a warning, not a failure.
# A script whose CPU could not be read gets no line.
if [ "$budget" != 0 ]; then
  printf '%s' "$RUN_TIMES" | awk -v b="$budget" '$3 ~ /^[0-9]+$/ && $3 > b' | sort -rn -k3,3 \
    | awk -v b="$budget" '{printf "  slow: %s %ss CPU (budget %ss)\n", $2, $3, b}'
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
if [ -n "$RELEASE_FP" ]; then
  mkdir -p "$ROOT/docs/tmp" && printf '%s\n' "$RELEASE_FP" > "$STAMP" 2>/dev/null || true
fi
exit 0
