#!/usr/bin/env bash
# install.sh — one-breath bootstrap for SprintBias
#
# From *your* project, install the latest release:
#   curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash
#
# Or pin a ref (a release tag, or main) / target:
#   curl -fsSL .../install.sh | bash -s -- .
#   curl -fsSL .../install.sh | SPRINT_REF=v0.0.58 bash
#   ./install.sh /path/to/project
#   curl -fsSL .../install.sh | bash -s -- --force .   # update over a live run
#
# With no SPRINT_REF it asks GitHub for the latest release (main when that
# lookup fails), fetches that source tree, then runs setup.sh into the target.

if [ -z "${BASH_VERSION:-}" ]; then
    echo "Error: install.sh must be run with bash." >&2
    echo "  curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash" >&2
    exit 1
fi

# Under `curl | bash`, bash reads this script from stdin as it runs. Every
# command lives in main(), called on the last line, so bash has read the whole
# file before anything runs (and a cut-off download runs nothing). Only
# setup.sh gets the terminal for its questions; rebinding this shell's own
# stdin to /dev/tty would make bash read its next commands from the keyboard.
main() {
set -euo pipefail

# --force (anywhere) goes to setup.sh: update even while a run is live;
# --unreleased too: install a ref whose src/ changed since its last release.
FORCE=()
TARGET=
for a in "$@"; do
    case "$a" in --force|--unreleased) FORCE+=("$a") ;; *) [ -n "$TARGET" ] || TARGET="$a" ;; esac
done
TARGET="${TARGET:-.}"
REPO="${SPRINT_REPO:-jnun/sprintbias}"
BASE="https://github.com/${REPO}"
# Users get released code: main can carry unreleased src/, which setup.sh
# refuses. A lookup that fails or answers no plain tag installs main.
REF="${SPRINT_REF:-}"
if [ -z "$REF" ]; then
    REF="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
        | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)" || REF=
    case "$REF" in *[!A-Za-z0-9._-]*) REF= ;; esac
    if [ -z "$REF" ]; then
        echo "Could not find the latest release of ${REPO}; installing main."
        REF=main
    fi
fi

TMP=
cleanup() {
    if [ -n "${TMP:-}" ] && [ -d "${TMP:-}" ]; then
        rm -rf "$TMP"
    fi
}
trap cleanup EXIT

echo "================================================"
echo "  SprintBias — install"
echo "================================================"
echo "  Ref:    $REF"
echo "  Target: $TARGET"
echo ""

if [ ! -d "$TARGET" ]; then
    echo "Error: target is not a directory: $TARGET" >&2
    echo "Create it first, then re-run." >&2
    exit 1
fi

TMP=$(mktemp -d)
ARCHIVE="$TMP/sprintbias.tgz"

echo "→ Fetching source…"
if ! curl -fsSL "${BASE}/archive/refs/heads/${REF}.tar.gz" -o "$ARCHIVE" 2>/dev/null; then
    if ! curl -fsSL "${BASE}/archive/refs/tags/${REF}.tar.gz" -o "$ARCHIVE"; then
        echo "Error: could not download ${REPO}@${REF}" >&2
        echo "Check the ref, or clone: git clone ${BASE}.git" >&2
        exit 1
    fi
fi

tar -xzf "$ARCHIVE" -C "$TMP"
# GitHub archives unpack to <repo>-<ref> (slashes in tags become -).
# Accept current repo name, legacy sprint.md archives, and any SPRINT_REPO override.
REPO_BASE="${REPO##*/}"
SRC=$(find "$TMP" -maxdepth 1 -type d \( \
    -name "${REPO_BASE}-*" -o -name "${REPO_BASE}*" \
    -o -name 'sprintbias-*' -o -name 'sprintbias*' \
    -o -name 'sprint.md-*' -o -name 'sprint.md*' \
  \) ! -path "$TMP" | head -1)
if [ -z "$SRC" ] || [ ! -f "$SRC/setup.sh" ]; then
    echo "Error: archive did not contain setup.sh" >&2
    exit 1
fi

# setup.sh names this command, not ./setup.sh, when a live run stops the update.
export SPRINTBIAS_SETUP_CMD="curl -fsSL https://raw.githubusercontent.com/${REPO}/${REF}/install.sh | bash -s --"
echo "→ Running setup into $(cd "$TARGET" && pwd)…"
echo ""
# Hand setup.sh the terminal's own device (/dev/ttys003, /dev/pts/0). On macOS
# an fd opened from the /dev/tty alias fails kqueue, and Bun-built AI CLIs
# (claude) crash on it with "EINVAL: invalid argument, kqueue".
TTY_DEV="/dev/$(ps -o tty= -p $$ 2>/dev/null | tr -d ' ')"
case "$TTY_DEV" in /dev/|/dev/\?*) TTY_DEV=/dev/tty ;; esac
if [ -p /dev/stdin ] && { : < "$TTY_DEV"; } 2>/dev/null; then
    bash "$SRC/setup.sh" ${FORCE[@]+"${FORCE[@]}"} "$TARGET" < "$TTY_DEV"
else
    bash "$SRC/setup.sh" ${FORCE[@]+"${FORCE[@]}"} "$TARGET"
fi
}

main "$@"
