#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016,SC2034
# Test: the one settings command — `./sprint.sh config show | set | models`
# (scripts/config.sh). show / set / models run with no terminal and no AI; the
# bare walk needs a terminal. Runs on a temp board so the real config and
# config.local are never touched.

set -euo pipefail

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
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias/config.local"
for v in $(env | sed -n 's/^\(SPRINTBIAS_[A-Z_]*\)=.*/\1/p; s/^\(SPRINTMD_[A-Z_]*\)=.*/\1/p'); do unset "$v"; done
export NO_COLOR=1
LOCAL="$B/docs/sprintbias/config.local"
TRACKED="$B/docs/sprintbias/config"
# A grok stub that fails, so `models` on grok-build shows the known aliases.
mkdir -p "$TMP/bin"
printf '#!/bin/sh\nexit 1\n' > "$TMP/bin/grok"; chmod +x "$TMP/bin/grok"

# sb ARGS… → output; rc in $RC. No terminal on stdin.
sb() { RC=0; OUT="$(cd "$B" && PATH="$TMP/bin:$PATH" ./sprint.sh "$@" </dev/null 2>&1)" || RC=$?; }
line() { printf '%s\n' "$OUT" | grep -E "^  $1 " || true; }
cnt() { grep -c "^$1=" "$2" || true; }

echo "Syntax"
check "config.sh parses" 'bash -n "$ROOT/docs/sprintbias/scripts/config.sh"'

echo "show"
sb config show
check "show runs headless (exit 0)"          '[ "$RC" = 0 ]'
check "show: no AI banner"                   '[[ "$OUT" != *"▸ Provider:"* ]]'
for k in CLI PROVIDER FAST MODEL_DEFAULT MODEL_WORK MODEL_CHAT MODEL_GATE MODEL_FEATURE MODEL_IDEA \
         MODEL_PROFILE MODEL_BREAK MODEL_TRIAGE MODEL_PLAN_THINK MODEL_CREW; do
    check "show: one $k line" '[ "$(printf "%s\n" "$OUT" | grep -cE "^  $k ")" = 1 ]'
done
check "show: CLI from config"                '[[ "$(line CLI)" =~ CLI\ +claude\ +config$ ]]'
check "show: FAST off from config"           '[[ "$(line FAST)" =~ FAST\ +off\ +config$ ]]'
check "show: MODEL_DEFAULT opus from config" '[[ "$(line MODEL_DEFAULT)" =~ MODEL_DEFAULT\ +opus\ +config$ ]]'
check "show: role falls to MODEL_DEFAULT"    '[[ "$(line MODEL_WORK)" =~ MODEL_WORK\ +opus\ +config\ MODEL_DEFAULT$ ]]'
check "show writes nothing"                  '[ ! -f "$LOCAL" ]'

echo "set: a known key"
SUM0="$(cksum < "$TRACKED")"
sb config set MODEL_WORK sonnet
check "set MODEL_WORK: exit 0"               '[ "$RC" = 0 ]'
check "set MODEL_WORK: written to config"    'grep -qx "MODEL_WORK=sonnet" "$TRACKED"'
check "set MODEL_WORK: names config"         '[[ "$OUT" == *"MODEL_WORK=sonnet saved to docs/sprintbias/config"* ]]'
sb config show
check "show: role pin from config"           '[[ "$(line MODEL_WORK)" =~ MODEL_WORK\ +sonnet\ +config\ MODEL_WORK$ ]]'
sb config set MODEL_WORK haiku
check "set twice: one line"                  '[ "$(cnt MODEL_WORK "$TRACKED")" = 1 ] && grep -qx "MODEL_WORK=haiku" "$TRACKED"'
sb config set MODEL_WORK ""
check "empty value clears the pin"           '[ "$RC" = 0 ] && grep -qx "MODEL_WORK=" "$TRACKED" && [ "$(cnt MODEL_WORK "$TRACKED")" = 1 ]'
check "clear says the next layer applies"    '[[ "$OUT" == *"MODEL_WORK cleared"* ]]'
check "set then clear leaves config as it was" '[ "$(cksum < "$TRACKED")" = "$SUM0" ]'
sb config set MODEL_DEFAULT 'a|b&c\d'
check "value with | & \\ kept as typed"      'grep -qxF "MODEL_DEFAULT=a|b&c\\d" "$TRACKED"'
sb config set MODEL_DEFAULT opus
sb config set PROVIDER grok-build
check "PROVIDER grok-build accepted"         '[ "$RC" = 0 ] && grep -qx "PROVIDER=grok-build" "$TRACKED"'
sb config set PROVIDER claude-code

echo "set: refusals"
SUM0="$(cksum < "$TRACKED")"
sb config set MODEL_BOGUS opus
check "unknown key: exit 1"                  '[ "$RC" = 1 ]'
check "unknown key: lists the valid keys"    '[[ "$OUT" == *"Valid keys: CLI PROVIDER FAST MODEL_DEFAULT MODEL_WORK"* ]]'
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
check "refusals change no file"              '[ "$(cksum < "$TRACKED")" = "$SUM0" ] && [ ! -f "$LOCAL" ]'

echo "set: FAST goes to config.local"
sb config set FAST on
check "FAST on: config.local created"        '[ "$RC" = 0 ] && grep -qx "FAST=on" "$LOCAL"'
check "FAST on: tracked config untouched"    '[ "$(cksum < "$TRACKED")" = "$SUM0" ]'
sb config set FAST on
check "FAST twice: one line"                 '[ "$(cnt FAST "$LOCAL")" = 1 ]'
sb config show
check "show: FAST on from config.local"      '[[ "$(line FAST)" =~ FAST\ +on\ +config.local$ ]]'
sb --steady config show
check "show: --steady names the environment" '[[ "$(line FAST)" =~ FAST\ +off\ +environment ]]'

echo "config.local layers"
echo "MODEL_DEFAULT=sonnet" >> "$LOCAL"
sb config show
check "show: MODEL_DEFAULT from config.local" '[[ "$(line MODEL_DEFAULT)" =~ MODEL_DEFAULT\ +sonnet\ +config.local$ ]]'
check "show: role names config.local"        '[[ "$(line MODEL_GATE)" =~ MODEL_GATE\ +sonnet\ +config.local\ MODEL_DEFAULT$ ]]'
sb config set MODEL_DEFAULT haiku
check "set under a local pin warns"          '[[ "$OUT" == *"config.local sets MODEL_DEFAULT=sonnet, which still wins"* ]]'
sb config set MODEL_DEFAULT opus
sb config set MODEL_CHAT haiku
echo "MODEL_CHAT=" >> "$LOCAL"
sb config show
check "empty local pin clears config's pin"  '[[ "$(line MODEL_CHAT)" =~ MODEL_CHAT\ +sonnet\ +config.local\ MODEL_DEFAULT$ ]]'
sb config set MODEL_CHAT ""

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
