#!/usr/bin/env bash
# Test: the one demo (task 706). docs/sprintbias/learning/ holds example.py
# only; it runs under --fast --no-color, writes nothing, opens with
# ./sprint.sh start and names only registered commands. Through the launcher
# in a sandbox git project, `learn` and `learn <any name>` play it and leave
# `git status` unchanged, and no command's --help prints a Demo line.
#
# No live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LEARN="$SB_SRC/docs/sprintbias/learning"
REGISTRY="$SB_SRC/docs/sprintbias/help/_registry"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (still shows: $3)"; else ok "$1"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "learning/ holds example.py only"
files="$(ls -A "$LEARN" | tr '\n' ' ')"
if [ "$files" = "example.py " ]; then ok "only example.py"; else bad "learning/ holds: $files"; fi

echo "example runs and writes nothing"
mkdir -p "$TMP/empty"
if OUT="$(cd "$TMP/empty" && python3 -I "$LEARN/example.py" --fast --no-color </dev/null 2>&1)"; then
    ok "example.py --fast --no-color exits 0"
else
    bad "example.py --fast --no-color exits 0"
fi
if [ -z "$(ls -A "$TMP/empty")" ]; then ok "it wrote no file"; else bad "it wrote: $(ls -A "$TMP/empty" | tr '\n' ' ')"; fi
has "banner reads positive" "$OUT" "A recording: your project stays exactly as it is."
first="$(grep -oE '\./sprint\.sh [a-z]+' <<<"$OUT" | head -1)"
if [ "$first" = "./sprint.sh start" ]; then ok "opens with ./sprint.sh start"; else bad "opens with: $first"; fi
for step in "start" "work" "review/" "ship"; do has "walks $step" "$OUT" "$step"; done
# Task 744: the files are the source of truth; git is the person's record.
# Lines are joined first: the docstring once wrapped "so git / already knows".
src="$(tr '\n' ' ' < "$LEARN/example.py")"
if grep -qiE 'git[[:space:]]+([a-z]+[[:space:]]+)?knows' <<<"$src"; then
  bad "demo still says git knows the status or where work stands"
else ok "demo leaves status and where work stands to the folders, not git"; fi
has "demo says the folder is the status" "$OUT" "the folder is the status"

echo "example names only registered commands"
reg="$(awk -F'|' '!/^#/ && NF>1 { gsub(/[[:space:]]/, "", $1); print $1 }' "$REGISTRY" | sort -u)"
for c in $(grep -ohE '\./sprint\.sh [a-z]+' "$LEARN/example.py" | awk '{print $2}' | sort -u); do
    if grep -qxF "$c" <<<"$reg"; then ok "$c is in the registry"; else bad "$c is not in the registry"; fi
done

echo "learn through the launcher leaves a sandbox project as it is"
S="$TMP/project"
mkdir -p "$S/docs"
cp "$SB_SRC/sprint.sh" "$S/"
cp -R "$SB_SRC/docs/sprintbias" "$S/docs/"
(cd "$S" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
before="$(cd "$S" && git status --porcelain --untracked-files=all)"
if L1="$(cd "$S" && ./sprint.sh learn --fast --no-color </dev/null 2>&1)"; then ok "learn exits 0"; else bad "learn exits 0"; fi
has "learn plays example" "$L1" "start → work → review → ship"
lacks "bare learn prints no one-demo note" "$L1" "one demo"
if L2="$(cd "$S" && ./sprint.sh learn session --fast --no-color </dev/null 2>&1)"; then ok "learn session exits 0"; else bad "learn session exits 0"; fi
has "learn session plays example" "$L2" "start → work → review → ship"
has "learn session says it is the one demo" "$L2" "There is one demo now; playing it."
after="$(cd "$S" && git status --porcelain --untracked-files=all)"
if [ "$before" = "$after" ]; then ok "git status unchanged"; else bad "git status changed: $after"; fi

echo "no --help prints a Demo line"
for c in work newidea status ship; do
    h="$(cd "$S" && ./sprint.sh "$c" --help </dev/null 2>&1 || true)"
    lacks "$c --help has no Demo line" "$h" "Demo:"
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
