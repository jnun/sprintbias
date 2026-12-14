#!/usr/bin/env bash
# Test: a work run holds the run lock and keeps the Mac awake, and each emit
# banner names the exec command (split from test-work-pipeline.sh so each runs
# under a minute). Stub CLI, no live AI; a throwaway board per case
# (lib-work-pipeline.sh).
#
#   - A queue run holds the run lock through each landing's tests, then frees it.
#   - (#846) A run keeps the Mac awake once, for its own pid.
#   8. (#836) Each emit banner of work and plan start ends with the
#      exec command as typed (no CLI: the config line); an exec run inside an
#      agent session runs to the end and frees the run lock.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline-lock.sh ==="

echo "Test: a queue run holds the run lock through each landing's tests, then frees it"
board
# #101's **Tests** records the lock it runs under.
mkdir -p "$B/docs/tests"; printf 'cat docs/tmp/run.lock >> %s/lock-seen\n' "$TMP" > "$B/docs/tests/lock.sh"
sed -i.b 's/^\*\*Depends on\*\*: none$/&\
**Tests**: docs\/tests\/lock.sh/' "$B/docs/tasks/next/101-thing-101.md" && rm -f "$B/docs/tasks/next/101-thing-101.md.b"
out="$(run work plan:1 --no-break)"
# guards: a second work run started while this one's landing tests ran, so both edited the board.
has "the landing proof ran" "$(cat "$B/docs/tasks/review/101-thing-101.md" 2>/dev/null)" "**Proof**:"
has "the tests saw the run's lock" "$(cat "$TMP/lock-seen" 2>/dev/null)" " work "
has "…naming plan 1" "$(cat "$TMP/lock-seen" 2>/dev/null)" "plan 1"
[ ! -f "$B/docs/tmp/run.lock" ] && ok "the finished run frees the lock" || bad "the finished run frees the lock"

echo "Test: (#846) a run keeps the Mac awake once, for its own pid"
# awake ARGS… -> run with a stub caffeinate first on PATH; it logs "<args>|<lock pid>" to $TMP/caf$N.
awake() {
  mkdir -p "$TMP/cafbin"
  printf '#!/bin/sh\nprintf "%%s|%%s\\n" "$*" "$(cut -d" " -f1 docs/tmp/run.lock)" >> "%s"\n' "$TMP/caf$N" > "$TMP/cafbin/caffeinate"
  chmod +x "$TMP/cafbin/caffeinate"
  PATH="$TMP/cafbin:$PATH" run "$@"
}
caf() { cat "$TMP/caf$N" 2>/dev/null || true; }
# guards: a Mac sleeping mid-run froze a two-hour work run halfway.
board; awake work >/dev/null
eq  "work (pipeline + nested rounds): one caffeinate start" "$(caf | grep -c . || true)" "1"
[[ "$(caf)" =~ ^-i\ -s\ -w\ ([0-9]+)\|([0-9]+)$ ]] && [ "${BASH_REMATCH[1]}" = "${BASH_REMATCH[2]}" ] \
  && ok "…with -i -s -w and the lock holder's pid" || bad "…with -i -s -w and the lock holder's pid (got '$(caf)')"
eq  "the review/ result is unchanged" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md 201-thing-201.md "
# lock [ENV…] -> take the run lock once in $B, outside a run, with the stub caffeinate first on PATH.
lock() { : > "$TMP/caf$N"; rm -f "$B/docs/tmp/run.lock"
  (cd "$B" && env -u SPRINTBIAS_RUN_LOCK PATH="$TMP/cafbin:$PATH" "$@" bash -c 'source docs/sprintbias/lib.sh; sprintbias_run_lock work'); }
lock; for _ in $(seq 20); do [ -s "$TMP/caf$N" ] && break; sleep 0.1; done
eq  "the lock alone starts caffeinate once" "$(caf | grep -c . || true)" "1"
# guards: a person who wants the Mac to sleep turns it off.
lock SPRINTBIAS_KEEP_AWAKE=off; sleep 0.3
eq  "KEEP_AWAKE=off: no caffeinate" "$(caf)" ""
echo KEEP_AWAKE=off >> "$B/docs/sprintbias.conf"; lock; sleep 0.3
eq  "KEEP_AWAKE=off in config: no caffeinate" "$(caf)" ""
# guards: Linux and CI have no caffeinate; the run goes on silently.
mkdir -p "$TMP/nocaf"
IFS=: read -r -a _dirs <<<"$PATH"
for d in "${_dirs[@]}"; do for f in "$d"/*; do n="${f##*/}"
  [ "$n" = caffeinate ] || [ -e "$TMP/nocaf/$n" ] || [ ! -x "$f" ] || ln -s "$f" "$TMP/nocaf/$n" 2>/dev/null || true
done; done
out="$(cd "$B" && rm -f docs/tmp/run.lock && env -u SPRINTBIAS_RUN_LOCK PATH="$TMP/nocaf" bash -c 'source docs/sprintbias/lib.sh; sprintbias_run_lock work; echo took' 2>&1)"
eq  "no caffeinate on PATH: the lock is taken, no message" "$out" "took"

echo "Test 8: (#836) each emit banner names the command that runs the step as its own process"
# emit ARG… -> ./sprint.sh ARG… in emit mode; a grok stub on PATH serves -g.
mkdir -p "$TMP/bin"; ln -sf "$STUB" "$TMP/bin/grok"
emit() { (cd "$B" && PATH="$TMP/bin:$PATH" SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" bash sprint.sh "$@" </dev/null 2>&1) || true; }
# banners LABEL OUT LINE -> OUT has banners, and the line after each closing rule is LINE
banners() {
  local n m
  n="$(grep -c '^── SprintBias: run the following in this session' <<<"$2" || true)"
  m="$(awk -v want="$3" 'p { if ($0 == want) c++; p=0 } /^─+$/ { p=1 } END { print c+0 }' <<<"$2")"
  [ "$n" -gt 0 ] && [ "$n" = "$m" ] && ok "$1 ($n banner(s))" || bad "$1 ($n banner(s), $m ending with: $3)"
}
X="▸ Or run it as its own process and watch ./sprint.sh status: SPRINTBIAS_MODE=exec ./sprint.sh"
# guards: an agent in a session runs work/plan start and needs the real-run command, flags and args kept.
board
banners "work: every banner ends with the exec command, flags and args kept" \
  "$(emit -g --fast work 101 --no-break --hours 2 --model opus)" "$X -g --fast work 101 --no-break --hours 2 --model opus"
board
banners "plan start: every banner ends with the exec command" "$(emit plan start 2)" "$X plan start 2"
# guards: no CLI installed, so the exec command would fail; the banner sends the person to config.
board
banners "no CLI on PATH: each banner ends with the config line" \
  "$( (cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=no-such-cli-777 bash sprint.sh work 101 </dev/null 2>&1) || true)" \
  "▸ No AI CLI found (no-such-cli-777 is not on PATH): install the CLI or pick another: ./sprint.sh config"
# guards: the exec line belongs to work, plan start and ship; plan think and other commands keep their banner.
board
hasnt "plan think: no exec line" "$(emit plan think 2)" "SPRINTBIAS_MODE=exec"
# guards: the agent then runs the exec command from inside its own session.
echo "Test 8b: an exec run inside an agent session runs to the end and frees the lock"
board
out="$(CLAUDECODE=1 SPRINTBIAS_IN_AGENT=1 run work plan:1 --no-break)"
hasnt "the run prints no emit banner" "$out" "SprintBias: run the following"
eq  "its stub sessions ran: both members landed in review/" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md "
[ ! -f "$B/docs/tmp/run.lock" ] && ok "the finished run frees the lock" || bad "the finished run frees the lock"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
