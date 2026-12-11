#!/usr/bin/env bash
# lib-release-src.sh — sb_release_src DEST: a SprintBias source folder shaped as
# ./release.sh would leave it (setup.sh + src/), built from the live docs/ tree
# instead of the last release's src/. Tests that run the whole installer use it,
# so they test what the next release ships. Dev-only (does not ship).

sb_release_src() {
    local dest="$1" root t dir
    root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    mkdir -p "$dest"
    cp "$root/setup.sh" "$dest/setup.sh"
    cp -R "$root/src" "$dest/src"
    rm -rf "$dest/src/docs/sprintbias"
    cp -R "$root/docs/sprintbias" "$dest/src/docs/sprintbias"
    rm -rf "$dest/src/docs/sprintbias/tmp"
    find "$dest/src/docs/sprintbias" \( -name __pycache__ -o -name '*.pyc' \) -prune -exec rm -rf {} + 2>/dev/null
    cp "$root/sprint.sh" "$root/DOCUMENTATION.md" "$root/GETSTARTED.md" "$dest/src/"
    for t in "$root"/docs/*/.TEMPLATE-*; do
        [ -f "$t" ] || continue
        dir="${t%/*}"; dir="${dir#"$root"/}"
        mkdir -p "$dest/src/$dir" && cp "$t" "$dest/src/$dir/"
    done
}

# sb_release_fingerprint [ROOT] — one hash of every file that changes what a
# release ships or what the suite proves: docs/sprintbias/ (less tmp/ and
# bytecode), docs/tests/, the docs/*/.TEMPLATE-* files, setup.sh, sprint.sh,
# DOCUMENTATION.md, GETSTARTED.md and src/.github/, each by bytes and
# executable bit. run-all.sh writes it to docs/tmp/run-all.pass on a green full
# run; release.sh reads it. Prints nothing outside a git work tree.
sb_release_fingerprint() {
    local root="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
    (
        cd "$root" 2>/dev/null || exit 0
        command -v git >/dev/null 2>&1 || exit 0
        git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
        list="$(mktemp "${TMPDIR:-/tmp}/sb-rfp.XXXXXX")" || exit 0
        git ls-files -z -co --exclude-standard -- \
            docs/sprintbias docs/tests ':(glob)docs/*/.TEMPLATE-*' \
            setup.sh sprint.sh DOCUMENTATION.md GETSTARTED.md src/.github \
            ':(exclude)docs/sprintbias/tmp' ':(exclude,glob)**/__pycache__/**' \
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
