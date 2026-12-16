#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016,SC2034
# Test: the one settings command — `./sprint.sh config show | set | models`
# (scripts/config.sh). show / set / models run with no terminal and no AI; the
# bare walk needs a terminal. Runs on a temp board so the real
# docs/sprintbias.conf and docs/sprintbias.local.conf are never touched.
# Layers, key by key: environment > sprintbias.local.conf > sprintbias.conf >
# docs/sprintbias/default.conf.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked}
cp -R "$SB_SRC/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
# A fresh install's team file: a header and only what the project changed.
printf '# SprintBias settings for this project.\n' > "$B/docs/sprintbias.conf"
for v in $(env | sed -n 's/^\(SPRINTBIAS_[A-Z_]*\)=.*/\1/p; s/^\(SPRINTMD_[A-Z_]*\)=.*/\1/p'); do unset "$v"; done
export NO_COLOR=1
LOCAL="$B/docs/sprintbias.local.conf"
TEAM="$B/docs/sprintbias.conf"
# A grok stub that fails, so `models` on grok-build shows the known aliases.
mkdir -p "$TMP/bin"
printf '#!/bin/sh\nexit 1\n' > "$TMP/bin/grok"; chmod +x "$TMP/bin/grok"

# sb ARGS… → output; rc in $RC. No terminal on stdin.
sb() { RC=0; OUT="$(cd "$B" && PATH="$TMP/bin:$PATH" ./sprint.sh "$@" </dev/null 2>&1)" || RC=$?; }
line() { printf '%s\n' "$OUT" | grep -E "^  $1 " || true; }
cnt() { grep -c "^$1=" "$2" || true; }

echo "Syntax"
check "config.sh parses" 'bash -n "$SB_SRC/docs/sprintbias/scripts/config.sh"'

echo "show"
sb config show
check "show runs headless (exit 0)"          '[ "$RC" = 0 ]'
check "show: no AI banner"                   '[[ "$OUT" != *"▸ Provider:"* ]]'
for k in CLI PROVIDER FAST KEEP_AWAKE MODEL_DEFAULT MODEL_WORK MODEL_CHAT MODEL_GATE MODEL_FEATURE MODEL_IDEA \
         MODEL_PROFILE MODEL_BREAK MODEL_TRIAGE MODEL_PLAN_THINK MODEL_CREW; do
    check "show: one $k line" '[ "$(printf "%s\n" "$OUT" | grep -cE "^  $k ")" = 1 ]'
done
check "show: CLI from default"               '[[ "$(line CLI)" =~ CLI\ +claude\ +default$ ]]'
check "show: FAST off from default"          '[[ "$(line FAST)" =~ FAST\ +off\ +default$ ]]'
check "show: MODEL_DEFAULT empty from default" '[[ "$(line MODEL_DEFAULT)" =~ MODEL_DEFAULT\ +\(empty\)\ +default$ ]]'
check "show: role falls to the tier default"  '[[ "$(line MODEL_WORK)" =~ MODEL_WORK\ +opus\ +tier\ default$ ]]'
check "show writes nothing"                  '[ ! -f "$LOCAL" ]'

echo "team layer: sprintbias.conf over default.conf"
printf 'MODEL_DEFAULT=sonnet\nMODEL_GATE=haiku\n' >> "$TEAM"
sb config show
check "show: MODEL_DEFAULT from sprintbias.conf" '[[ "$(line MODEL_DEFAULT)" =~ MODEL_DEFAULT\ +sonnet\ +sprintbias.conf$ ]]'
check "show: role names sprintbias.conf"     '[[ "$(line MODEL_WORK)" =~ MODEL_WORK\ +sonnet\ +sprintbias.conf\ MODEL_DEFAULT$ ]]'
check "show: team role pin"                  '[[ "$(line MODEL_GATE)" =~ MODEL_GATE\ +haiku\ +sprintbias.conf\ MODEL_GATE$ ]]'

echo "set: personal keys go to sprintbias.local.conf"
SUM0="$(cksum < "$TEAM")"
sb config set MODEL_WORK opus
check "set MODEL_WORK: exit 0"               '[ "$RC" = 0 ]'
check "set MODEL_WORK: written to local"     'grep -qx "MODEL_WORK=opus" "$LOCAL"'
check "set MODEL_WORK: names the file"       '[[ "$OUT" == *"MODEL_WORK=opus saved to docs/sprintbias.local.conf"* ]]'
check "set MODEL_WORK: team file untouched"  '[ "$(cksum < "$TEAM")" = "$SUM0" ]'
sb config show
check "show: role pin from local"            '[[ "$(line MODEL_WORK)" =~ MODEL_WORK\ +opus\ +sprintbias.local.conf\ MODEL_WORK$ ]]'
sb config set MODEL_WORK haiku
check "set twice: one line"                  '[ "$(cnt MODEL_WORK "$LOCAL")" = 1 ] && grep -qx "MODEL_WORK=haiku" "$LOCAL"'
sb config set MODEL_GATE ""
check "empty value clears"                   '[ "$RC" = 0 ] && grep -qx "MODEL_GATE=" "$LOCAL" && [ "$(cnt MODEL_GATE "$LOCAL")" = 1 ]'
check "clear says so"                        '[[ "$OUT" == *"MODEL_GATE cleared"* ]]'
sb config show
check "empty local pin clears the team pin"  '[[ "$(line MODEL_GATE)" =~ MODEL_GATE\ +sonnet\ +sprintbias.conf\ MODEL_DEFAULT$ ]]'
sb config set MODEL_DEFAULT 'a|b&c\d'
check "value with | & \\ kept as typed"      'grep -qxF "MODEL_DEFAULT=a|b&c\\d" "$LOCAL"'
sb config show
check "show: local beats team"               '[[ "$(line MODEL_DEFAULT)" =~ sprintbias.local.conf$ ]]'
sb config set MODEL_DEFAULT opus
sb config set PROVIDER grok-build
check "PROVIDER grok-build accepted"         '[ "$RC" = 0 ] && grep -qx "PROVIDER=grok-build" "$LOCAL"'
sb config set PROVIDER claude-code
check "sets leave the team file as it was"   '[ "$(cksum < "$TEAM")" = "$SUM0" ]'

echo "set: refusals"
SUM0="$(cksum < "$TEAM")"; SUML="$(cksum < "$LOCAL")"
sb config set MODEL_BOGUS opus
check "unknown key: exit 1"                  '[ "$RC" = 1 ]'
check "unknown key: lists the valid keys"    '[[ "$OUT" == *"Valid keys: CLI PROVIDER FAST KEEP_AWAKE MODEL_DEFAULT MODEL_WORK"* ]]'
sb config set model_work opus
check "lowercase key is not a key"           '[ "$RC" = 1 ]'
sb config set STALL_MIN 5
check "a config key outside the set: exit 1" '[ "$RC" = 1 ]'
sb config set FAST maybe
check "FAST maybe: exit 1"                   '[ "$RC" = 1 ] && [[ "$OUT" == *"FAST is on or off"* ]]'
sb config set FAST ""
check "FAST empty: exit 1"                   '[ "$RC" = 1 ]'
sb config set FAST ON
check "FAST ON (not on/off): exit 1"         '[ "$RC" = 1 ]'
# guards: a typo such as KEEP_AWAKE=no would read as on and surprise the person.
sb config set KEEP_AWAKE maybe
check "KEEP_AWAKE maybe: exit 1"             '[ "$RC" = 1 ] && [[ "$OUT" == *"KEEP_AWAKE is on or off"* ]]'
sb config set KEEP_AWAKE ""
check "KEEP_AWAKE empty: exit 1"             '[ "$RC" = 1 ]'
sb config set PROVIDER nope
check "PROVIDER outside the tiers: exit 1"   '[ "$RC" = 1 ]'
sb config set MODEL_WORK
check "missing value: exit 1"                '[ "$RC" = 1 ]'
sb config set MODEL_WORK opus sonnet
check "extra argument: exit 1"               '[ "$RC" = 1 ]'
sb config set MODEL_WORK "$(printf 'a\nb')"
check "two-line value: exit 1"               '[ "$RC" = 1 ]'
sb config set
check "no key: exit 1"                       '[ "$RC" = 1 ]'
check "refusals change no file"              '[ "$(cksum < "$TEAM")" = "$SUM0" ] && [ "$(cksum < "$LOCAL")" = "$SUML" ]'

echo "set: team keys go to sprintbias.conf"
# guards: the team keys the docs tell people to set land in the committed file
# work and ship read, each value checked first.
sb config show
for k in TEST_SUITE PROOF_RERUNS TEST_RUN BREAK WORK_TIMEOUT TEST_TIMEOUT; do
    check "show: one $k line" '[ "$(printf "%s\n" "$OUT" | grep -cE "^  $k ")" = 1 ]'
done
check "show: PROOF_RERUNS 2 from default"    '[[ "$(line PROOF_RERUNS)" =~ PROOF_RERUNS\ +2\ +default$ ]]'
check "show: TEST_TIMEOUT from default"      '[[ "$(line TEST_TIMEOUT)" =~ TEST_TIMEOUT\ +900\ +default$ ]]'
check "show: TEST_SUITE empty from default"  '[[ "$(line TEST_SUITE)" =~ TEST_SUITE\ +\(empty\)\ +default$ ]]'
SUML="$(cksum < "$LOCAL")"
sb config set TEST_SUITE "bash docs/tests/run-all.sh --fast"
check "TEST_SUITE: written to the team file" '[ "$RC" = 0 ] && grep -qx "TEST_SUITE=bash docs/tests/run-all.sh --fast" "$TEAM"'
check "TEST_SUITE: names the file"           '[[ "$OUT" == *"TEST_SUITE=bash docs/tests/run-all.sh --fast saved to docs/sprintbias.conf"* ]]'
check "TEST_SUITE: local file untouched"     '[ "$(cksum < "$LOCAL")" = "$SUML" ]'
sb config show
check "show: TEST_SUITE from sprintbias.conf" '[[ "$(line TEST_SUITE)" =~ TEST_SUITE\ +bash\ docs/tests/run-all.sh\ --fast\ +sprintbias.conf$ ]]'
sb config set TEST_SUITE "make test"
check "TEST_SUITE twice: one line"           '[ "$(cnt TEST_SUITE "$TEAM")" = 1 ] && grep -qx "TEST_SUITE=make test" "$TEAM"'
for kv in "BREAK on" "BREAK off" "PROOF_RERUNS 0" "WORK_TIMEOUT 3600" "TEST_TIMEOUT 0" "TEST_RUN python3 {}"; do
    sb config set ${kv%% *} "${kv#* }"
    check "$kv: accepted into the team file" '[ "$RC" = 0 ] && grep -qxF "${kv%% *}=${kv#* }" "$TEAM"'
done
# guards: the retired BREAK=plan (polish broke the plan) was still saved, a value nothing reads.
SUM0="$(cksum < "$TEAM")"
sb config set BREAK plan
check "BREAK plan: refused (exit non-zero)"   '[ "$RC" != 0 ]'
check "BREAK plan: names the two values"      '[[ "$OUT" == *"BREAK is on or off (got '"'"'plan'"'"'"* ]]'
check "BREAK plan: the team file unchanged"   '[ "$(cksum < "$TEAM")" = "$SUM0" ]'
# guards: a project config still holding BREAK=plan from an older install lost its breaker on upgrade.
cp "$TEAM" "$TMP/team.bak"
{ grep -v '^BREAK=' "$TMP/team.bak"; echo 'BREAK=plan'; } > "$TEAM"
BM="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_mode')"
check "a config holding BREAK=plan reads as on" '[ "$BM" = on ]'
cp "$TMP/team.bak" "$TEAM"
sb config set PROOF_RERUNS ""
check "PROOF_RERUNS \"\": the line is gone"    '[ "$RC" = 0 ] && [ "$(cnt PROOF_RERUNS "$TEAM")" = 0 ]'
check "PROOF_RERUNS \"\": says default applies" '[[ "$OUT" == *"PROOF_RERUNS cleared in docs/sprintbias.conf (docs/sprintbias/default.conf applies)"* ]]'
sb config show
check "show: cleared key reads the default"  '[[ "$(line PROOF_RERUNS)" =~ PROOF_RERUNS\ +2\ +default$ ]]'
sb config set PROOF_RERUNS ""
check "clearing an absent key: exit 0"       '[ "$RC" = 0 ]'
SUM0="$(cksum < "$TEAM")"; SUML="$(cksum < "$LOCAL")"
for kv in "BREAK maybe" "BREAK ON" "PROOF_RERUNS -1" "PROOF_RERUNS two" "WORK_TIMEOUT 1.5" "TEST_TIMEOUT 9m" "TEST_TIMEOUT  "; do
    sb config set ${kv%% *} "${kv#* }"
    check "$kv: exit 1" '[ "$RC" = 1 ]'
done
sb config set TEST_SUITE "$(printf 'make\ntest')"
check "two-line TEST_SUITE: exit 1"          '[ "$RC" = 1 ]'
check "bad team values change no file"       '[ "$(cksum < "$TEAM")" = "$SUM0" ] && [ "$(cksum < "$LOCAL")" = "$SUML" ]'
sb config set MODEL_BOGUS opus
check "unknown key lists the team keys"      '[[ "$OUT" == *"TEST_SUITE PROOF_RERUNS TEST_RUN BREAK WORK_TIMEOUT TEST_TIMEOUT"* ]]'
printf 'BREAK=off\n' >> "$LOCAL"
sb config set BREAK on
check "a local value that wins is named"     '[[ "$OUT" == *"sprintbias.local.conf also sets BREAK"* ]]'
sb config show
check "show: local BREAK beats team"         '[[ "$(line BREAK)" =~ BREAK\ +off\ +sprintbias.local.conf$ ]]'
OUT="$(cd "$B" && SPRINTBIAS_BREAK=on ./sprint.sh config show 2>&1)"
check "show: environment BREAK named"        '[[ "$(line BREAK)" =~ BREAK\ +on\ +environment\ SPRINTBIAS_BREAK$ ]]'
OUT="$(cd "$B" && SPRINTBIAS_WORK_TIMEOUT=60 ./sprint.sh config show 2>&1)"
check "show: environment WORK_TIMEOUT named" '[[ "$(line WORK_TIMEOUT)" =~ WORK_TIMEOUT\ +60\ +environment\ SPRINTBIAS_WORK_TIMEOUT$ ]]'
sed_l="$(grep -v '^BREAK=' "$LOCAL")"; printf '%s\n' "$sed_l" > "$LOCAL"

echo "set: FAST"
sb config set FAST on
check "FAST on: written to local"            '[ "$RC" = 0 ] && grep -qx "FAST=on" "$LOCAL"'
sb config set FAST on
check "FAST twice: one line"                 '[ "$(cnt FAST "$LOCAL")" = 1 ]'
sb config show
check "show: FAST on from local"             '[[ "$(line FAST)" =~ FAST\ +on\ +sprintbias.local.conf$ ]]'
sb --steady config show
check "show: --steady names the environment" '[[ "$(line FAST)" =~ FAST\ +off\ +environment ]]'

echo "set: KEEP_AWAKE"
# guards: a person who wants the Mac to sleep mid-run has a saved way out.
sb config show
check "show: KEEP_AWAKE on from default"     '[[ "$(line KEEP_AWAKE)" =~ KEEP_AWAKE\ +on\ +default$ ]]'
sb config set KEEP_AWAKE off
check "KEEP_AWAKE off: written to local"     '[ "$RC" = 0 ] && grep -qx "KEEP_AWAKE=off" "$LOCAL"'
sb config show
check "show: KEEP_AWAKE off from local"      '[[ "$(line KEEP_AWAKE)" =~ KEEP_AWAKE\ +off\ +sprintbias.local.conf$ ]]'
OUT="$(cd "$B" && SPRINTBIAS_KEEP_AWAKE=on ./sprint.sh config show </dev/null 2>&1)"
check "show: env SPRINTBIAS_KEEP_AWAKE wins" '[[ "$(line KEEP_AWAKE)" =~ KEEP_AWAKE\ +on\ +environment ]]'
sb config set KEEP_AWAKE on

echo "environment layer"
OUT="$(cd "$B" && SPRINTBIAS_MODEL_WORK=haiku SPRINTBIAS_MODEL_DEFAULT=opus ./sprint.sh -g config show </dev/null 2>&1)"
check "show: per-role env names it"          '[[ "$(line MODEL_WORK)" =~ environment\ SPRINTBIAS_MODEL_WORK$ ]]'
check "show: --model lever names it"         '[[ "$(line MODEL_DEFAULT)" =~ environment\ \(--model\)$ ]]'
check "show: -g names the environment"       '[[ "$(line CLI)" =~ CLI\ +grok\ +environment$ && "$(line PROVIDER)" =~ grok-build\ +environment$ ]]'

echo "models"
sb config models
check "models (claude-code): aliases"        '[ "$RC" = 0 ] && [[ "$OUT" == *"opus"* && "$OUT" == *"sonnet"* && "$OUT" == *"haiku"* ]]'
check "models: no AI banner"                 '[[ "$OUT" != *"▸ Provider:"* ]]'
sb -g config models
check "models (grok-build, grok fails): aliases" '[ "$RC" = 0 ] && [[ "$OUT" == *"grok-4.5"* ]]'

echo "walk, help, unknown"
sb config
check "bare config needs a terminal: exit 1" '[ "$RC" = 1 ] && [[ "$OUT" == *"needs a terminal"* && "$OUT" == *"config set"* ]]'
# Guards: the walk's "(tier default)" choice stores no pin, so a one-run
# -c/-g switch never warns about a model the person did not choose.
eval "$(sed -n '/^walk_model_value() {/,/^}/p' "$SB_SRC/docs/sprintbias/scripts/config.sh")"
check "walk choice [1] (claude tier default) saves MODEL_DEFAULT empty" '[ -z "$(walk_model_value 1 opus claude-opus-5-5 claude-sonnet-5-5)" ]'
check "walk choice [1] (grok tier default) saves MODEL_DEFAULT empty"   '[ -z "$(walk_model_value 1 grok-4.5 grok-4)" ]'
check "walk choice [3] saves its id"                                    '[ "$(walk_model_value 3 opus claude-opus-5-5 claude-sonnet-5-5)" = claude-sonnet-5-5 ]'
check "the walk saves through walk_model_value"                         'grep -q "new_model=\"\$(walk_model_value" "$SB_SRC/docs/sprintbias/scripts/config.sh"'
sb config --help
check "--help lists show / set / models"     '[ "$RC" = 0 ] && [[ "$OUT" == *"config show"* && "$OUT" == *"config set"* && "$OUT" == *"config models"* ]]'
sb config bogus
check "unknown subcommand: exit 1"           '[ "$RC" = 1 ]'

echo "Retired commands"
sb model show
check "model: one line, exit 1"              '[ "$RC" = 1 ] && [ "$OUT" = "model is retired: use ./sprint.sh config show" ]'
sb fast on
check "fast: one line, exit 1"               '[ "$RC" = 1 ] && [ "$OUT" = "fast is retired: use ./sprint.sh config set FAST on" ]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
