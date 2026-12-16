#!/usr/bin/env bash
# lib-release-src.sh — sb_release_src DEST: a SprintBias source folder shaped as
# ./release.sh reads it (setup.sh + src/), copied from this repo as it stands:
# src/ is the code being built. Tests that run the whole installer use it, so
# they test what the next release ships; it carries its own release
# manifest (src/.release-manifest). Dev-only (does not ship).

sb_release_src() {
    local dest="$1" root
    root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    mkdir -p "$dest"
    cp "$root/setup.sh" "$dest/setup.sh"
    cp -R "$root/src" "$dest/src"
    rm -rf "$dest/src/docs/sprintbias/tmp"
    find "$dest/src" \( -name __pycache__ -o -name '*.pyc' \) -prune -exec rm -rf {} + 2>/dev/null
    # It stands in for a release: the manifest a release writes, through
    # setup.sh's own function, so every install from it needs no flag.
    ( set +e +u +o pipefail; source "$dest/setup.sh" >/dev/null 2>&1 && sb_manifest_write ) || return 1
    return 0
}

# sb_release_fingerprint [ROOT] — one hash of every file that changes what a
# release ships or what the suite proves: all of src/ (less tmp/ and
# bytecode), docs/tests/ and setup.sh, each by bytes and executable bit. The
# installed copy (docs/sprintbias/, the root sprint.sh) is left out: the suite
# tests src/. run-all.sh writes it to docs/tmp/run-all.pass on a green full
# run; release.sh reads it. Prints nothing outside a git work tree.
sb_release_fingerprint() {
    local root="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
    (
        cd "$root" 2>/dev/null || exit 0
        command -v git >/dev/null 2>&1 || exit 0
        git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
        list="$(mktemp "${TMPDIR:-/tmp}/sb-rfp.XXXXXX")" || exit 0
        git ls-files -z -co --exclude-standard -- \
            src docs/tests setup.sh \
            ':(exclude)src/docs/sprintbias/tmp' ':(exclude,glob)**/__pycache__/**' \
            ':(exclude,glob)**/*.pyc' 2>/dev/null \
            | while IFS= read -r -d '' p; do
                [ -f "$p" ] || continue
                if [ -x "$p" ]; then printf 'x %s\n' "$p"; else printf -- '- %s\n' "$p"; fi
              done | LC_ALL=C sort -u -k2 > "$list"
        cut -c3- "$list" | git hash-object --stdin-paths 2>/dev/null \
            | paste -d' ' "$list" - | git hash-object --stdin 2>/dev/null || true
        rm -f "$list"
    )
}
