#!/usr/bin/env bash
# Test: what DOCUMENTATION.md says python3 is needed for matches what runs.
# Builds a PATH with every tool except python3, then checks that each command
# the manual names stops with a "needs python3" message, that python3-free
# commands still run, and that the manual and GETSTARTED name each one.
# Read-only on the repo. Written for bash 3.2.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
PASS=0
FAIL=0
ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

NP="$(mktemp -d "${TMPDIR:-/tmp}/sb-nopy.XXXXXX")"
trap 'rm -rf "$NP"' EXIT
IFS=: read -r -a dirs <<<"$PATH"
for d in "${dirs[@]}" /usr/bin /bin; do
    [ -d "$d" ] || continue
    for f in "$d"/*; do
        b="${f##*/}"
        case "$b" in python*) continue ;; esac
        [ -e "$NP/$b" ] || [ ! -x "$f" ] || ln -s "$f" "$NP/$b"
    done
done
if PATH="$NP" command -v python3 >/dev/null 2>&1; then
    echo "SKIP: could not hide python3"; exit 0
fi

run() { PATH="$NP" ./sprint.sh "$@" </dev/null 2>&1; }

echo "Commands that need python3 stop and say so"
for cmd in "agents" "learn crew" "status --edges" "status --demo" "newtask --demo"; do
    # shellcheck disable=SC2086
    out="$(run $cmd)"; rc=$?
    if [ "$rc" -ne 0 ] && grep -qi "python3" <<<"$out"; then ok "$cmd exits naming python3"
    else bad "$cmd (rc=$rc): $(tail -1 <<<"$out")"; fi
done

echo "Commands without python3 still run"
for cmd in "status" "learn" "help status" "help learn"; do
    # shellcheck disable=SC2086
    out="$(run $cmd)"; rc=$?
    if [ "$rc" -eq 0 ]; then ok "$cmd runs"; else bad "$cmd (rc=$rc): $(tail -1 <<<"$out")"; fi
done

echo "The manual names each need"
install="$(awk '/^## Installing/{f=1;next} f&&/^## /{exit} f' DOCUMENTATION.md | tr '\n' ' ')"
for needle in '`python3` for' '`agents`' '`learn <demo>`' '`<cmd> --demo`' '`status --edges`' '`gh` for `sync --all`'; do
    if grep -qF -- "$needle" <<<"$install"; then ok "Installing names $needle"; else bad "Installing lacks $needle"; fi
done
if grep -qiE 'python3`? is a suggestion' <<<"$install"; then bad "Installing still calls python3 a suggestion"
else ok "Installing does not call python3 a suggestion"; fi
gs="$(grep -A2 'Optional: `python3`' GETSTARTED.md | tr '\n' ' ')"
for needle in '`agents`' 'demos' '`status --edges`'; do
    if grep -qF -- "$needle" <<<"$gs"; then ok "GETSTARTED names $needle"; else bad "GETSTARTED lacks $needle"; fi
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
