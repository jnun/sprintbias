#!/usr/bin/env bash
# Test: CHANGELOG.md's shape (task 663). Each `## ` section appears once and
# holds each `### ` heading at most once (compared as rendered: case, trailing
# blanks, repeated blanks, closing hashes and CRLF ignored), and every `### `
# heading has at least one `-`, `*` or `+` bullet before the next heading or
# the end of the file. A failure names the section
# and the heading. Covers: one heading per kind (pass), a duplicate `### Fixed`
# (fail), an empty `### Fixed` right before another heading (fail), an empty
# heading at the end of the file (fail), and the repo's real CHANGELOG.md (pass).

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

# check_changelog FILE — prints one line per problem; exit 1 when any.
check_changelog() {
    awk '
        function close_heading() {
            if (head != "" && bullets == 0) {
                printf "%s: %s has no bullet\n", sec, head; bad = 1
            }
            head = ""; bullets = 0
        }
        # Compare headings as they render: CR, trailing and repeated
        # blanks and closing hashes dropped, so "### Fixed ##" repeats
        # "### Fixed"; heading keys also ignore case.
        function norm(s) { gsub(/[ \t\r]+/, " ", s); sub(/ $/, "", s); sub(/ #+$/, "", s); return s }
        /^## / {
            close_heading(); sec = norm($0); delete seen
            if (secs[sec]++) { printf "%s appears twice\n", sec; bad = 1 }
            next
        }
        /^### / {
            close_heading(); head = norm($0)
            if (seen[tolower(head)]++) { printf "%s: %s appears twice\n", sec, head; bad = 1 }
            next
        }
        /^[-*+] / { if (head != "") bullets++ }
        END { close_heading(); exit bad }
    ' "$1"
}

# expect NAME pass|fail FILE [PATTERN] — the result, and the message naming
# the section and heading when it fails.
expect() {
    local name="$1" want="$2" file="$3" pattern="${4:-}" out rc=0
    out="$(check_changelog "$file")" || rc=$?
    if [ "$want" = pass ]; then
        if [ "$rc" -eq 0 ]; then ok "$name"; else bad "$name: $out"; fi
    elif [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qF -- "$pattern"; then
        ok "$name"
    else
        bad "$name (rc=$rc): ${out:-no output}"
    fi
}

cat > "$TMP/good.md" <<'EOF'
# Changelog

## Unreleased

### Added

- One.

### Changed
- Two.

### Fixed

- Three.

## 0.0.1 — 2026-01-01

### Fixed

- Four.
EOF
expect "one heading per kind passes" pass "$TMP/good.md"

cat > "$TMP/dup.md" <<'EOF'
## Unreleased

### Fixed

- One.

### Fixed

- Two.
EOF
expect "duplicate ### Fixed fails" fail "$TMP/dup.md" "## Unreleased: ### Fixed appears twice"

cat > "$TMP/empty-mid.md" <<'EOF'
## Unreleased

### Fixed

### Changed

- One.
EOF
expect "empty ### Fixed before another heading fails" fail "$TMP/empty-mid.md" "## Unreleased: ### Fixed has no bullet"

cat > "$TMP/empty-end.md" <<'EOF'
## Unreleased

### Added

- One.

## 0.0.1 — 2026-01-01

### Fixed
EOF
expect "empty heading at end of file fails" fail "$TMP/empty-end.md" "## 0.0.1 — 2026-01-01: ### Fixed has no bullet"

printf '## Unreleased\n\n### Fixed\n\n- One.\n\n### Fixed \n\n- Two.\n' > "$TMP/dup-trailing.md"
expect "duplicate ### Fixed with a trailing space fails" fail "$TMP/dup-trailing.md" "## Unreleased: ### Fixed appears twice"

printf '## Unreleased\n\n###  Fixed\n\n- One.\n\n### Fixed\n\n- Two.\n' > "$TMP/dup-spaces.md"
expect "duplicate ### Fixed with a doubled space fails" fail "$TMP/dup-spaces.md" "## Unreleased: ### Fixed appears twice"

printf '## Unreleased\r\n\r\n### Fixed\r\n\r\n- One.\r\n\r\n### Fixed\r\n\r\n- Two.\r\n' > "$TMP/dup-crlf.md"
expect "duplicate ### Fixed in a CRLF file fails, named without CR" fail "$TMP/dup-crlf.md" "## Unreleased: ### Fixed appears twice"

printf '## Unreleased\n\n### Fixed\n\n- One.\n\n## Unreleased\n\n### Fixed\n\n- Two.\n' > "$TMP/dup-section.md"
expect "a second ## Unreleased fails" fail "$TMP/dup-section.md" "## Unreleased appears twice"

printf '## Unreleased\n\n### fixed\n\n- One.\n\n### Fixed\n\n- Two.\n' > "$TMP/dup-case.md"
expect "duplicate ### Fixed in another case fails" fail "$TMP/dup-case.md" "## Unreleased: ### Fixed appears twice"

printf '## Unreleased\n\n### Fixed ###\n\n- One.\n\n### Fixed\n\n- Two.\n' > "$TMP/dup-closing.md"
expect "duplicate ### Fixed with closing hashes fails" fail "$TMP/dup-closing.md" "## Unreleased: ### Fixed appears twice"

printf '## Unreleased\n\n### Fixed\n\n* One.\n\n### Added\n\n+ Two.\n' > "$TMP/star-bullets.md"
expect "* and + bullets count as bullets" pass "$TMP/star-bullets.md"

# Neighbor: release.sh's roll opens a fresh, empty Unreleased above the release;
# the rolled file still passes.
awk '/^## +Unreleased[[:space:]]*$/ && !done { print "## Unreleased"; print ""; print "## 9.9.9 — 2026-01-01"; done=1; next } {print}' \
    "$ROOT/CHANGELOG.md" > "$TMP/rolled.md"
expect "repo CHANGELOG.md after a ship roll passes" pass "$TMP/rolled.md"

expect "repo CHANGELOG.md passes" pass "$ROOT/CHANGELOG.md"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
