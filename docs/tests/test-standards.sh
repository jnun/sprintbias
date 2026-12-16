#!/usr/bin/env bash
# test-standards.sh — every shipped standard keeps its shape (task 831).
#
# Covers, per docs/sprintbias/standards/_index.md ## Shape:
#   - each standard file has an `Updated: YYYY-MM-DD` line
#   - each bullet under ## Rules is one line carrying `Why:` (## Boundary is
#     a contract, so it is not read)
#   - each bullet under ## Sources ends in `checked <date>`, `cited <date>`
#     or, for a field-decisions line, `— <date>`
#   - no file names release.sh, src/, CONTRIBUTING, "this repo" or a noun
#     from the source build's domain (DENY below)
#   - every file a row of _index.md ## Layers names exists, and every
#     standard file on disk has a row (## Stacks is a different table)
# Each failure prints `file:line: reason: the line`.
#
# Usage:
#   bash docs/tests/test-standards.sh          # live library + fixtures
#   bash docs/tests/test-standards.sh <root>   # check one library root only
# Fixtures are temp copies of the live library with one line broken each.
# Discovered by run-all.sh.

set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LIVE="${STANDARDS_DIR:-$SB_SRC/docs/sprintbias/standards}"

# Words that never appear in a shipped standard: maintainer-only names, and
# the domain nouns of the build the field decisions came from.
DENY='release\.sh|src/|CONTRIBUTING|this repo|heavy equipment|equipment|work ?orders?|service ?logs?'
DATE='[0-9]{4}-[0-9]{2}-[0-9]{2}'

# check_lib ROOT: print one line per broken spot; exit 1 when any.
check_lib() {
    local root="${1%/}" out="" f rel
    [ -f "$root/_index.md" ] || { echo "_index.md: missing"; return 1; }

    while IFS= read -r f; do
        rel="${f#"$root"/}"
        out+="$(awk -v rel="$rel" -v date="$DATE" '
            /^Updated: / && $0 ~ "^Updated: " date "$" { upd=1 }
            /^## / { sec=$0; seen[sec]=1; next }
            sec == "## Rules" && NF {
                if ($0 !~ /^- /) print rel ":" NR ": rule runs past one line: " $0
                else if ($0 !~ /^- [^ ].* Why: [^ ]/) print rel ":" NR ": rule has no Why: " $0
            }
            sec == "## Sources" && NF {
                src++
                if ($0 !~ "^- .*(checked " date "|cited " date "|— " date ")$")
                    print rel ":" NR ": source has no checked, cited or dated line: " $0
            }
            END {
                if (!upd) print rel ": no Updated: YYYY-MM-DD line"
                if (!seen["## Rules"]) print rel ": no ## Rules section"
                if (!src) print rel ": no ## Sources section with a source"
            }
        ' "$f")"$'\n'
    done < <(find "$root" -mindepth 2 -name '*.md' | sort)

    # Deny list, every file including _index.md.
    out+="$(cd "$root" && grep -rniE --include='*.md' "$DENY" . \
        | sed -E 's#^\./##; s#^([^:]+:[0-9]+):#\1: names a denied word: #')"$'\n'

    # ## Layers rows: Layer<tabs>Read when<tabs>Files (comma list of stems).
    local rows listed="" layer stem
    rows="$(awk '/^## /{s=$0; next} s=="## Layers" && /\t/ && !/^Layer\t/' "$root/_index.md")"
    while IFS= read -r row; do
        [ -n "$row" ] || continue
        layer="${row%%$'\t'*}"
        IFS=',' read -ra stems <<<"$(printf '%s' "$row" | awk -F'\t+' '{sub(/[ \t\r]+$/, ""); print $NF}')"
        for stem in ${stems[@]+"${stems[@]}"}; do
            stem="${stem//[[:space:]]/}"
            listed+="$layer/$stem.md"$'\n'
            [ -f "$root/$layer/$stem.md" ] || out+="_index.md: ## Layers names a missing file: $layer/$stem.md"$'\n'
        done
    done <<<"$rows"
    while IFS= read -r f; do
        rel="${f#"$root"/}"
        grep -qxF "$rel" <<<"$listed" || out+="$rel: no row in _index.md ## Layers"$'\n'
    done < <(find "$root" -mindepth 2 -name '*.md' | sort)

    out="$(printf '%s' "$out" | grep -v '^$')"
    [ -z "$out" ] && return 0
    printf '%s\n' "$out"
    return 1
}

if [ $# -gt 0 ]; then
    check_lib "$1"; exit $?
fi

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# fixture: a fresh copy of the live library; prints its root.
fixture() { local d; d="$(mktemp -d "$TMP/lib.XXXXXX")"; cp -R "$LIVE/." "$d"; echo "$d"; }

# expect_fail LABEL ROOT TEXT: check_lib fails and its output holds TEXT.
expect_fail() {
    local out
    if out="$(check_lib "$2")"; then bad "$1 (passed)"; return; fi
    if grep -qF -- "$3" <<<"$out"; then ok "$1"; else bad "$1 (missing: $3; got: $out)"; fi
}

echo "Standards library shape"

if out="$(check_lib "$LIVE")"; then ok "live library passes"; else bad "live library: $out"; fi

R="$(fixture)"; perl -ni -e 'print unless /^Updated: /' "$R/auth/README.md"
expect_fail "missing Updated: line fails" "$R" "auth/README.md: no Updated:"

R="$(fixture)"; perl -pi -e 's/^Updated: .*/Updated: soon/' "$R/auth/README.md"
expect_fail "undated Updated: line fails" "$R" "auth/README.md: no Updated:"

R="$(fixture)"; perl -pi -e 's/ Why: .*// if /^- / && !$d++' "$R/auth/sessions.md"
line="$(awk '/^## Rules/{r=1;next} r&&/^- /{print NR; exit}' "$R/auth/sessions.md")"
expect_fail "Rules bullet without Why: fails, naming file and line" "$R" "auth/sessions.md:$line: rule has no Why: - "

R="$(fixture)"; perl -0pi -e 's/(## Rules\n\n- [^\n]*\n)/$1  continued text\n/' "$R/db/README.md"
expect_fail "a rule past one line fails" "$R" "db/README.md:"

R="$(fixture)"; perl -0pi -e 's/(## Boundary\n\n- [^\n]*)/$1 with no reason/' "$R/auth/README.md"
if out="$(check_lib "$R")"; then ok "Boundary bullets need no Why:"; else bad "Boundary bullets need no Why: ($out)"; fi

R="$(fixture)"; perl -pi -e 's/ — checked \d{4}-\d\d-\d\d$// if /^- http/ && !$d++' "$R/_cross-cutting/security.md"
expect_fail "undated source fails" "$R" "_cross-cutting/security.md:"

R="$(fixture)"; perl -pi -e 's/ — \d{4}-\d\d-\d\d$// if /^- Field decisions/' "$R/auth/native-tokens.md"
expect_fail "undated field-decisions source fails" "$R" "native-tokens.md:"

R="$(fixture)"; perl -pi -e 's/checked (\d{4}-\d\d-\d\d)$/cited $1/' "$R/storage/uploads.md"
if out="$(check_lib "$R")"; then ok "cited <date> source passes"; else bad "cited <date> source passes ($out)"; fi

for word in "release.sh" "src/" "CONTRIBUTING" "this repo" "work orders" "service log" "equipment"; do
    R="$(fixture)"
    W="$word" perl -pi -e 's/$/ See $ENV{W} for more./ if $. == 3' "$R/fastapi/README.md"
    expect_fail "denied word '$word' fails" "$R" "fastapi/README.md:3: names a denied word"
done

R="$(fixture)"; rm "$R/sync/protocol.md"
expect_fail "Layers row naming a missing file fails" "$R" "names a missing file: sync/protocol.md"

R="$(fixture)"; perl -pi -e 's/README, sessions, native-tokens$/README, sessions, native-tokens, ghost/' "$R/_index.md"
expect_fail "Layers row naming an unknown stem fails" "$R" "names a missing file: auth/ghost.md"

R="$(fixture)"; cp "$R/auth/sessions.md" "$R/auth/extra.md"
expect_fail "standard file with no Layers row fails" "$R" "auth/extra.md: no row in _index.md ## Layers"

R="$(fixture)"; mkdir "$R/vue"; cp "$R/auth/sessions.md" "$R/vue/README.md"
expect_fail "new layer folder with no row fails" "$R" "vue/README.md: no row"

# Polish (plan 59): forms people type and hand edits that slipped past.
# guards: tab completion hands the root with a trailing slash.
if out="$(check_lib "$LIVE/")"; then ok "root with a trailing slash passes"; else bad "root with a trailing slash ($out)"; fi

# guards: an editor leaves a trailing tab or space on a Layers row.
R="$(fixture)"; perl -pi -e 's/(README, sessions, native-tokens)$/$1\t /' "$R/_index.md"
if out="$(check_lib "$R" 2>&1)"; then ok "Layers row with trailing whitespace passes"; else bad "Layers row with trailing whitespace ($out)"; fi

# guards: a source written as a `*` bullet with no date.
R="$(fixture)"; perl -pi -e 's/^- (http\S+) — checked \S+$/* $1/ if /^- http/ && !$d++' "$R/auth/sessions.md"
expect_fail "undated '*' source fails" "$R" "auth/sessions.md:"

# guards: a hand edit drops a whole section.
R="$(fixture)"; perl -0pi -e 's/\n## Sources\n.*//s' "$R/auth/sessions.md"
expect_fail "file with no ## Sources fails" "$R" "auth/sessions.md: no ## Sources"
R="$(fixture)"; perl -0pi -e 's/\n## Rules\n.*?(\n## )/$1/s' "$R/auth/sessions.md"
expect_fail "file with no ## Rules fails" "$R" "auth/sessions.md: no ## Rules"

# guards: a rule that lost its path and kept only the reason.
R="$(fixture)"; perl -pi -e 's/^- .* Why: (.*)/- Why: $1/ if /^- / && !$d++' "$R/db/README.md"
expect_fail "rule with only a Why: fails" "$R" "db/README.md:"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
