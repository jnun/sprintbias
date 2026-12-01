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
