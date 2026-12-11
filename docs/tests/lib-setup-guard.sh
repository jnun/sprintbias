#!/usr/bin/env bash
# lib-setup-guard.sh — shared setup for the test-setup-guard*.sh scripts:
# counters and asserts, the installer as the next release ships it ($SETUP_SH),
# a sandbox HOME, a git stub whose ls-remote finds FAKE_TAG, and fingerprint.
# Source it after set -euo pipefail. Dev-only (does not ship).

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (missing '$3')" ;; esac; }

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="$(cat "$ROOT/src/VERSION")"
TMP="$(mktemp -d)"
LIVE=""
trap '[ -z "$LIVE" ] || kill "$LIVE" 2>/dev/null; rm -rf "$TMP"' EXIT
# The installer as the next release ships it (live docs/ shaped as src/).
# shellcheck source=/dev/null
source "$ROOT/docs/tests/lib-release-src.sh"; sb_release_src "$TMP/rel"
SETUP_SH="$TMP/rel/setup.sh"
unset SPRINT_TARGET SPRINTBIAS_SETUP_CMD
# setup.sh's status-line offer looks in the AI tools' home folders; point them
# at the sandbox so a run never reads or writes the real ones.
export HOME="$TMP/home" CLAUDE_CONFIG_DIR="$TMP/home/.claude" GROK_HOME="$TMP/home/.grok"
mkdir -p "$HOME"
# A git stub stands in for GitHub: `ls-remote` finds the release tag only when
# FAKE_TAG is set; every other git call runs the real git.
REAL_GIT="$(command -v git)"
mkdir -p "$TMP/bin"
cat > "$TMP/bin/git" <<STUB
#!/usr/bin/env bash
if [ "\${1:-}" = ls-remote ]; then
    [ -n "\${FAKE_TAG:-}" ] || exit 2
    printf '0000000000000000000000000000000000000000\trefs/tags/%s\n' "\$FAKE_TAG"
    exit 0
fi
exec "$REAL_GIT" "\$@"
STUB
chmod +x "$TMP/bin/git"
export PATH="$TMP/bin:$PATH"
unset FAKE_TAG

# fingerprint DIR — every path plus a checksum of every file, in a stable order
fingerprint() {
    (cd "$1" && find . | LC_ALL=C sort && find . -type f | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done)
}
