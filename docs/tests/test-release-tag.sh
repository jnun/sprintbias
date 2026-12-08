#!/usr/bin/env bash
# Test: release.sh prints the maintainer's tag and push.
#
# The closing lines name the commit, then `git tag v<VERSION>` and
# `git push origin main v<VERSION>`, so installs can pin the release tag.
# `./release.sh --dry-run` prints the same lines with the previewed version
# from the one closing_lines function the real run calls, and changes no file.
# Guards: a release with no pushed tag left every install calling @main.
#
# Runs ./release.sh --dry-run only. No git write, no network, no AI.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

# the lines after "Review and commit:", in order
closing() { sed -n '/Review and commit:/,$p' <<<"$1" | sed -n 's/^    //p'; }
snapshot() { cksum src/VERSION CHANGELOG.md; find src -type f | LC_ALL=C sort | xargs cksum; }

CUR="$(cat src/VERSION)"
IFS='.' read -r MA MI PA <<<"$CUR"
before="$(snapshot)"

echo "=== --dry-run prints the tag and push for the previewed version ==="
out="$(./release.sh --dry-run 2>&1)"
NEXT="$MA.$MI.$((PA + 1))"
check "the closing lines name commit, tag and push in order" "$(closing "$out")" \
"git add -A && git status
git commit -m \"release: v$NEXT\"
git tag v$NEXT
git push origin main v$NEXT"

echo "=== a minor bump previews its own version ==="
out="$(./release.sh minor --dry-run 2>&1)"
NEXT="$MA.$((MI + 1)).0"
check "the tag line names v$NEXT" "$(closing "$out" | grep '^git tag')" "git tag v$NEXT"
check "the push line names v$NEXT" "$(closing "$out" | grep '^git push')" "git push origin main v$NEXT"

echo "=== --no-bump tags the current version ==="
out="$(./release.sh --dry-run --no-bump 2>&1)"
check "the tag line names v$CUR" "$(closing "$out" | grep '^git tag')" "git tag v$CUR"

echo "=== the real run prints the same lines ==="
check "the real run calls closing_lines with src/VERSION" \
    "$(grep -c '^closing_lines "$(cat src/VERSION)"$' release.sh)" "1"

echo "=== a dry run changes no file ==="
check "src/, src/VERSION and CHANGELOG.md are unchanged" "$(snapshot)" "$before"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
