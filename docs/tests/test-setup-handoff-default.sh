#!/usr/bin/env bash
# Test: setup.sh on update turns the exact old shipped handoff mark
# (CREW_HANDOFF_TOKENS=100000) into the empty default, so the mark follows the
# model's window; any other value is the project's own and stays (task 619).
# Extracts the fenced migration block from setup.sh and runs it on configs.
# Discovered by run-all.sh (test-*.sh). No AI.

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

block="$(sed -n '/^# >>> SprintBias handoff-default migration >>>/,/^# <<< SprintBias handoff-default migration <<</p' "$ROOT/setup.sh")"
if [ -n "$block" ]; then ok "setup.sh carries the migration block"; else bad "setup.sh carries the migration block"; fi

run() { # run CONFIG-CONTENT -> the config after the block, then its messages
    local d="$TMP/p$RANDOM$RANDOM"
    mkdir -p "$d/docs/sprintbias"
    printf '%s' "$1" > "$d/docs/sprintbias/config"
    (cd "$d" && msg_step() { echo "MSG: $*"; } && eval "$block") > "$d/out" 2>&1 || echo "rc!=0" >> "$d/out"
    cat "$d/docs/sprintbias/config"; echo "---"; cat "$d/out"
    ls "$d/docs/sprintbias" | grep -v '^config$' | sed 's/^/LEFT: /' || true
}

echo "The old shipped default becomes the empty one"
out="$(run $'A=1\n# Context handoff comment\nCREW_HANDOFF_TOKENS=100000\nCREW_HANDOFF_OVERLAP=1800\n')"
if grep -qx 'CREW_HANDOFF_TOKENS=' <<<"$out"; then ok "100000 → empty"; else bad "100000 → empty ($out)"; fi
if grep -qx 'A=1' <<<"$out" && grep -qx 'CREW_HANDOFF_OVERLAP=1800' <<<"$out" && grep -qx '# Context handoff comment' <<<"$out"; then
    ok "every other line stays"; else bad "every other line stays ($out)"; fi
if grep -q '^MSG: Set CREW_HANDOFF_TOKENS to follow' <<<"$out"; then ok "it says what changed"; else bad "it says what changed"; fi
if grep -q '^LEFT:' <<<"$out"; then bad "no temp file is left ($out)"; else ok "no temp file is left"; fi

echo "A CRLF config (saved on Windows): the old line still becomes empty, CRLF kept"
out="$(run $'A=1\r\nCREW_HANDOFF_TOKENS=100000\r\nB=2\r\n')"
if grep -qx $'CREW_HANDOFF_TOKENS=\r' <<<"$out" && grep -qx $'B=2\r' <<<"$out"; then ok "CRLF 100000 → empty"; else bad "CRLF 100000 → empty ($(printf '%q' "$out"))"; fi
out="$(run $'CREW_HANDOFF_TOKENS=500000\r\n')"
if grep -qx $'CREW_HANDOFF_TOKENS=500000\r' <<<"$out" && ! grep -q '^MSG:' <<<"$out"; then ok "CRLF 500000 stays, silently"; else bad "CRLF 500000 stays, silently"; fi

echo "Any other value is the person's and stays"
for v in 500000 120000 0 1000000 '100000  # mine' ' 100000' '' abc; do
    out="$(run "CREW_HANDOFF_TOKENS=$v"$'\n')"
    if grep -qxF "CREW_HANDOFF_TOKENS=$v" <<<"$out" && ! grep -q '^MSG:' <<<"$out"; then ok "[$v] stays, silently"
    else bad "[$v] stays, silently ($out)"; fi
done

echo "A config with no key, or no config, is left alone"
out="$(run $'A=1\n')"
if [ "$(sed -n '1p' <<<"$out")" = "A=1" ] && ! grep -q '^MSG:' <<<"$out"; then ok "no key: unchanged"; else bad "no key: unchanged ($out)"; fi
d="$TMP/none"; mkdir -p "$d"
if (cd "$d" && msg_step() { :; } && eval "$block"); then ok "no config: exits clean"; else bad "no config: exits clean"; fi
if [ ! -e "$d/docs" ]; then ok "no config: nothing created"; else bad "no config: nothing created"; fi

echo "Re-running is a no-op"
d="$TMP/twice"; mkdir -p "$d/docs/sprintbias"; printf 'CREW_HANDOFF_TOKENS=100000\n' > "$d/docs/sprintbias/config"
(cd "$d" && msg_step() { :; } && eval "$block" && eval "$block")
if [ "$(cat "$d/docs/sprintbias/config")" = "CREW_HANDOFF_TOKENS=" ]; then ok "twice: still empty"; else bad "twice: still empty"; fi

echo "The shipped config carries the empty default"
if grep -qx 'CREW_HANDOFF_TOKENS=' "$ROOT/docs/sprintbias/config"; then ok "docs/sprintbias/config: CREW_HANDOFF_TOKENS="
else bad "docs/sprintbias/config: CREW_HANDOFF_TOKENS="; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
