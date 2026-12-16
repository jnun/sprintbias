#!/usr/bin/env bash
# Test: what DOCUMENTATION.md says python3 is needed for matches what runs.
# Builds a PATH with every tool except python3, then checks that each command
# the manual names stops with a "needs python3" message, that python3-free
# commands still run, and that the manual and GETSTARTED name each one.
# Runs on a copy of src/; read-only on the repo. Written for bash 3.2.

set -uo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
PASS=0
FAIL=0
ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

NP="$(mktemp -d "${TMPDIR:-/tmp}/sb-nopy.XXXXXX")"
BOX="$(mktemp -d "${TMPDIR:-/tmp}/sb-nopy-box.XXXXXX")"
trap 'rm -rf "$NP" "$BOX"' EXIT
# The commands run on a copy of src/, so the release tree gets no run files.
cp -R "$SB_SRC/." "$BOX/"
cd "$BOX"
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
for cmd in "learn"; do
    # shellcheck disable=SC2086
    out="$(run $cmd)"; rc=$?
    if [ "$rc" -ne 0 ] && grep -qi "python3" <<<"$out"; then ok "$cmd exits naming python3"
    else bad "$cmd (rc=$rc): $(tail -1 <<<"$out")"; fi
done

echo "Commands without python3 still run"
for cmd in "status" "help status" "help learn"; do
    # shellcheck disable=SC2086
    out="$(run $cmd)"; rc=$?
    if [ "$rc" -eq 0 ]; then ok "$cmd runs"; else bad "$cmd (rc=$rc): $(tail -1 <<<"$out")"; fi
done

echo "GETSTARTED names each need (the manual points there, task 713)"
if grep -qF 'GETSTARTED.md' DOCUMENTATION.md; then ok "the manual points at GETSTARTED.md"; else bad "the manual lacks its GETSTARTED.md pointer"; fi
gs="$(grep -A2 'Optional: `python3`' GETSTARTED.md | tr '\n' ' ')"
for needle in 'demo' 'context' '`gh` (for `sync --all`'; do
    if grep -qF -- "$needle" <<<"$gs"; then ok "GETSTARTED names $needle"; else bad "GETSTARTED lacks $needle"; fi
done
if grep -qiE 'python3`? is a suggestion' GETSTARTED.md; then bad "GETSTARTED calls python3 a suggestion"
else ok "GETSTARTED does not call python3 a suggestion"; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
