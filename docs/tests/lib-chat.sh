#!/usr/bin/env bash
# lib-chat.sh — shared setup for the test-chat*.sh scripts: counters and
# asserts, the sandbox root ROOT_TMP with its cleanup, lib-pty.sh, HAVE_PTY.
# Source it first. Dev-only (does not ship).

set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SB="$SB_SRC/docs/sprintbias"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
same()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (want '$3', got '$(tr '\n' ' ' <<<"$2")')"; fi; }

ROOT_TMP="$(mktemp -d)"
SLOW="29.$$7"   # the folder stub's slow sleep, unique to this run so copies can share a machine
trap 'pkill -f "sleep $SLOW\$" 2>/dev/null; rm -rf "$ROOT_TMP"' EXIT
source "$ROOT/docs/tests/lib-pty.sh"
export NO_COLOR=1
HAVE_PTY=0; command -v script >/dev/null 2>&1 && HAVE_PTY=1
