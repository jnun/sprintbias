#!/usr/bin/env bash
# Test: setup.sh detection/merge helpers and the scaffold conflict machinery
#
# setup.sh writes into other people's projects, so its "did WE already install
# this?" decisions are the highest-stakes logic in the repo. Two fenced blocks in
# setup.sh carry them, and we extract both verbatim and source them so every
# assertion below runs the exact shipped code rather than a restatement of it:
#
#   `# >>> SprintBias detection helpers` — pure string logic (already_ours,
#     gitignore_merge, sprint_marker_version, ver_lt). No file I/O, no state.
#   `# >>> SprintBias scaffold helpers`   — the version-marker machinery that
#     acts on real paths (classify_target, pointer_block/readme_block, prepend /
#     replace, apply_conflict, resolve_conflict_interactive, resolve_manual_file).
#   `# >>> SprintBias legacy-docs overlay helpers` — 5DayDocs leftover cleanup
#     (counter seed, manual detect, README rewrite, prune).
#
# The scaffold block touches files and prints through msg_*, so its tests run in
# a temp working directory with CURRENT_VERSION / MANUAL_FILE set and the msg_*
# reporters stubbed — the same inputs the installer supplies, minus the UI.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SETUP_SH="$(cd "$(dirname "$0")/../.." && pwd)/setup.sh"

# --- Extract the fenced helper blocks from setup.sh and source them ---
HELPERS="$(mktemp)"
SCAFFOLD="$(mktemp)"
OVERLAY="$(mktemp)"
WORK="$(mktemp -d)"
trap 'rm -f "$HELPERS" "$SCAFFOLD" "$OVERLAY"; rm -rf "$WORK"' EXIT
awk '/# >>> SprintBias detection helpers/{f=1;next} /# <<< SprintBias detection helpers/{f=0} f' \
    "$SETUP_SH" > "$HELPERS"
awk '/# >>> SprintBias scaffold helpers/{f=1;next} /# <<< SprintBias scaffold helpers/{f=0} f' \
    "$SETUP_SH" > "$SCAFFOLD"
awk '/# >>> SprintBias legacy-docs overlay helpers/{f=1;next} /# <<< SprintBias legacy-docs overlay helpers/{f=0} f' \
    "$SETUP_SH" > "$OVERLAY"

if [ ! -s "$HELPERS" ]; then
    echo "FAIL: could not extract detection helpers from $SETUP_SH (sentinels missing?)"
    exit 1
fi
if [ ! -s "$SCAFFOLD" ]; then
    echo "FAIL: could not extract scaffold helpers from $SETUP_SH (sentinels missing?)"
    exit 1
fi
if [ ! -s "$OVERLAY" ]; then
    echo "FAIL: could not extract legacy-docs overlay helpers from $SETUP_SH (sentinels missing?)"
    exit 1
fi
# shellcheck disable=SC1090
source "$HELPERS"
# shellcheck disable=SC1090
source "$SCAFFOLD"
# shellcheck disable=SC1090
source "$OVERLAY"

assert_true() {
    local desc="$1"; shift
    if "$@"; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected success, got exit $?)"
        FAIL=$((FAIL + 1))
    fi
}

assert_false() {
    local desc="$1"; shift
    if "$@"; then
        echo "  FAIL: $desc (expected failure, got success)"
        FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    fi
}

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        printf '    expected: %q\n' "$expected"
        printf '    actual:   %q\n' "$actual"
        FAIL=$((FAIL + 1))
    fi
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"
        FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (unexpectedly contained '$needle')"
        FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    fi
}

echo "=== test-setup-detection.sh ==="

# ---------------------------------------------------------------------------
# already_ours: matches OUR marker, ignores incidental substrings
# ---------------------------------------------------------------------------

echo "Test 1: already_ours matches a file we wrote (marker present)"
OURS='> **Project documentation** → see DOCUMENTATION.md (managed by [SprintBias](https://sprintbias.com))'
assert_true "our README pointer is recognized" \
    already_ours "$SPRINT_README_MARKER" "$OURS"

echo "Test 1b: already_ours_readme recognizes current and legacy README markers"
assert_true "current README pointer via already_ours_readme" \
    already_ours_readme "$OURS"
LEGACY_OURS='> **Project documentation** → see DOCUMENTATION.md (managed by [sprint.md](https://github.com/jnun/sprint.md))'
assert_true "legacy sprint.md README pointer still recognized" \
    already_ours_readme "$LEGACY_OURS"
FIVEDAY_OURS='> **Project documentation** → see [`DOCUMENTATION.md`](DOCUMENTATION.md) (managed by [5DayDocs](https://github.com/jnun/5daydocs))'
assert_true "prior-docs 5DayDocs README pointer still recognized" \
    already_ours_readme "$FIVEDAY_OURS"

echo "Test 2: already_ours does NOT fire on an incidental 'SprintBias' mention"
# A host project that merely references the tool by name must not be mistaken
# for one we've already modified.
INCIDENTAL='# My project\nWe use SprintBias to plan work. See setup notes.'
assert_false "bare 'SprintBias' mention is not treated as ours" \
    already_ours "$SPRINT_README_MARKER" "$INCIDENTAL"

echo "Test 3: already_ours does NOT fire on an incidental 'DOCUMENTATION.md' mention"
# The old gate keyed off this filename; an unrelated mention must not match.
DOC_MENTION='See DOCUMENTATION.md for our internal API docs.'
assert_false "bare 'DOCUMENTATION.md' mention is not treated as ours" \
    already_ours "$SPRINT_AI_MARKER" "$DOC_MENTION"

echo "Test 4: already_ours recognizes an AI pointer we wrote"
AI_OURS='This project manages its work with SprintBias. Read `DOCUMENTATION.md` before making any changes; it explains how tasks are planned, tracked, and worked with `./sprint.sh`.'
assert_true "our AI pointer is recognized" \
    already_ours "$SPRINT_AI_MARKER" "$AI_OURS"

echo "Test 5: already_ours matches the marker literally (glob chars are safe)"
# The gitignore marker contains '===' — ensure it's matched as text, not a glob.
GI='# === SprintBias Recommended Entries ===\n.tmp/'
assert_true "gitignore header marker matched literally" \
    already_ours "$SPRINT_GITIGNORE_MARKER" "$(printf '%b' "$GI")"

# ---------------------------------------------------------------------------
# gitignore_merge: fresh install, idempotent re-run, phrased-differently
# ---------------------------------------------------------------------------

RECOMMENDED='# SprintBias temp
.sprint-tmp/
node_modules/

# Editor
.vscode/'

echo "Test 6: fresh install returns all recommended entries"
merged="$(gitignore_merge "$RECOMMENDED" "")"
assert_contains "includes .sprint-tmp/" "$merged" ".sprint-tmp/"
assert_contains "includes node_modules/" "$merged" "node_modules/"
assert_contains "includes .vscode/" "$merged" ".vscode/"

echo "Test 7: idempotent re-run returns nothing (all entries already present)"
existing="$RECOMMENDED"
merged="$(gitignore_merge "$RECOMMENDED" "$existing")"
assert_eq "empty output when nothing new" "" "$merged"

echo "Test 8: existing .gitignore that incidentally contains 'SprintBias'"
# A comment mentioning SprintBias must NOT suppress the real merge — the entries
# it lacks still come through (this is the exact false-positive the old
# grep -q 'SprintBias' early-out caused).
existing='# we track work with SprintBias
build/'
merged="$(gitignore_merge "$RECOMMENDED" "$existing")"
assert_contains "still adds .sprint-tmp/ despite the SprintBias comment" "$merged" ".sprint-tmp/"
assert_contains "still adds node_modules/" "$merged" "node_modules/"

echo "Test 9: partial overlap — only missing entries returned, no orphan headers"
existing='.sprint-tmp/
node_modules/'
merged="$(gitignore_merge "$RECOMMENDED" "$existing")"
assert_not_contains "does not re-add node_modules/" "$merged" "node_modules/"
assert_contains "adds .vscode/" "$merged" ".vscode/"
# The 'SprintBias temp' section is fully covered, so its header must be dropped;
# only the Editor section (which has a new entry) survives.
assert_not_contains "orphan 'SprintBias temp' header dropped" "$merged" "SprintBias temp"
assert_contains "Editor header kept (its section has a new entry)" "$merged" "# Editor"

echo "Test 10: entries phrased differently are NOT deduped (exact-line match)"
# gitignore_merge dedups by exact line. An equivalent-but-differently-written
# entry is intentionally treated as new (we never guess semantic equivalence).
existing='node_modules'          # no trailing slash -> different line
merged="$(gitignore_merge "$RECOMMENDED" "$existing")"
assert_contains "differently-phrased entry still added" "$merged" "node_modules/"

echo "Test 10b: the shipped template keeps docs/tmp/ ignored and never root tmp/ (#885)"
# A project .gitignore without docs/tmp gets it from the merge; root tmp/ is
# the developer's own and stays out of what the merge adds.
TEMPLATE="$(cat "$(cd "$(dirname "$0")/../.." && pwd)/src/.gitignore.template")"
merged="$(gitignore_merge "$TEMPLATE" 'node_modules/
dist/')"
assert_true "merge adds docs/tmp/* to a .gitignore that lacks it" \
    grep -qxF 'docs/tmp/*' <<< "$merged"
assert_true "merge keeps docs/tmp/.gitkeep tracked" grep -qxF '!docs/tmp/.gitkeep' <<< "$merged"
assert_false "merge never adds root tmp/" grep -qE '^/?tmp(/|/\*)?$' <<< "$merged"
merged="$(gitignore_merge "$TEMPLATE" 'docs/tmp/*
!docs/tmp/.gitkeep')"
assert_false "an existing docs/tmp/* line is not added twice" grep -qxF 'docs/tmp/*' <<< "$merged"

# ---------------------------------------------------------------------------
# sprint_marker_version: the version-stamped ownership marker is the ONLY
# signal that a file is ours (a bare "SprintBias" mention never matches).
# ---------------------------------------------------------------------------

echo "Test 11: reads the version from a Markdown marker"
assert_eq "Markdown marker version parsed" "0.0.58" \
    "$(sprint_marker_version '<!-- SprintBias v0.0.58 -->
# My file')"

echo "Test 11b: reads the version from a legacy sprint.md Markdown marker"
assert_eq "legacy Markdown marker version parsed" "0.0.57" \
    "$(sprint_marker_version '<!-- sprint.md v0.0.57 -->
# My file')"

echo "Test 12: reads the version from a .gitignore marker"
assert_eq "gitignore marker version parsed" "1.2.3" \
    "$(sprint_marker_version '# SprintBias v1.2.3
node_modules/')"

echo "Test 12b: reads the version from a legacy sprint.md .gitignore marker"
assert_eq "legacy gitignore marker version parsed" "1.0.0" \
    "$(sprint_marker_version '# sprint.md v1.0.0
node_modules/')"

echo "Test 13: a bare SprintBias mention has no version (not ours)"
assert_eq "incidental mention -> empty version" "" \
    "$(sprint_marker_version 'We manage work with SprintBias, see setup.')"

# ---------------------------------------------------------------------------
# ver_lt: numeric semver ordering (never string ordering).
# ---------------------------------------------------------------------------

echo "Test 14: older version is strictly less than newer"
assert_true "0.0.9 < 0.0.10 (numeric, not string)" ver_lt "0.0.9" "0.0.10"

echo "Test 15: equal versions are NOT less-than (no needless overwrite)"
assert_false "0.0.58 is not < 0.0.58" ver_lt "0.0.58" "0.0.58"

echo "Test 16: newer version is NOT less than older"
assert_false "0.1.0 is not < 0.0.99" ver_lt "0.1.0" "0.0.99"

# ===========================================================================
# Scaffold helpers — classification, conflict actions, manual-name routing.
#
# From here down the helpers touch real files. Everything runs inside $WORK
# (a temp dir) against the installer's own state variables, with the reporters
# stubbed so assertions read file contents, not terminal output.
# ===========================================================================

CURRENT_VERSION="9.9.9"
MANUAL_FILE="DOCUMENTATION.md"
CONFLICTS=()
FILES_COPIED=1          # non-zero: setup.sh's ((FILES_COPIED++)) is fine at 0,
                        # but this test runs under `set -e`, where it is not.
msg_success() { :; }
msg_step()    { :; }
msg_error()   { :; }
msg_warning() { :; }

cd "$WORK"

USER_BODY='# My Project

Our own instructions live here.'

echo "Test 17: classify_target names all four states of a pointer-style file"
rm -f CLAUDE.md
assert_eq "missing file -> absent" "absent" "$(classify_target CLAUDE.md)"

printf '%s\n' "$(pointer_block)" > CLAUDE.md
assert_eq "file we just wrote -> ours-current:VER" "ours-current:9.9.9" \
    "$(classify_target CLAUDE.md)"

# Same file, product moved on: our older marker authorizes an in-place upgrade.
CURRENT_VERSION="9.9.10"
assert_eq "our older marker -> ours-old:VER" "ours-old:9.9.9" \
    "$(classify_target CLAUDE.md)"
# 9.9.9 < 9.9.10 is the numeric compare — a string compare would call it current.
CURRENT_VERSION="9.9.9"

printf '%s\n' "$USER_BODY" > CLAUDE.md
assert_eq "unmarked user file -> theirs" "theirs" "$(classify_target CLAUDE.md)"

echo "Test 18: apply_conflict prepend keeps the user's content, replace does not"
printf '%s\n' "$USER_BODY" > CLAUDE.md
apply_conflict pointer CLAUDE.md CLAUDE.md prepend
prepended="$(cat CLAUDE.md)"
assert_contains "prepend keeps the user's body" "$prepended" "Our own instructions live here."
assert_contains "prepend adds our versioned marker" "$prepended" "<!-- SprintBias v9.9.9 -->"
assert_eq "prepend puts our marker on line 1" "<!-- SprintBias v9.9.9 -->" "$(head -n1 CLAUDE.md)"

printf '%s\n' "$USER_BODY" > CLAUDE.md
apply_conflict pointer CLAUDE.md CLAUDE.md replace
replaced="$(cat CLAUDE.md)"
assert_not_contains "replace drops the user's body" "$replaced" "Our own instructions live here."
assert_contains "replace leaves our block" "$replaced" "<!-- SprintBias v9.9.9 -->"

echo "Test 18b: an unrecognized action falls back to prepend (never to overwrite)"
# apply_conflict's case is `prepend|*)` — anything we can't parse must take the
# safe branch, because the unsafe one destroys a user's file.
printf '%s\n' "$USER_BODY" > CLAUDE.md
apply_conflict pointer CLAUDE.md CLAUDE.md bogus-action
assert_contains "unknown action still keeps the user's body" "$(cat CLAUDE.md)" \
    "Our own instructions live here."

echo "Test 18c: the silent default path prepends every deferred conflict"
# The non-interactive branch (no "More options?") is the path almost every
# install takes. It runs apply_deferred_conflicts over the CONFLICTS queue; that
# helper must parse each "kind|target|name" entry and apply prepend — keeping the
# user's body, never overwriting. Driven behaviorally, not by grepping source.
printf '%s\n' "$USER_BODY" > CLAUDE.md
printf '%s\n' "$USER_BODY" > AGENTS.md
CONFLICTS=("pointer|CLAUDE.md|CLAUDE.md" "pointer|AGENTS.md|AGENTS.md")
apply_deferred_conflicts
assert_eq "prepend put our marker on line 1 of CLAUDE.md" "<!-- SprintBias v9.9.9 -->" \
    "$(head -n1 CLAUDE.md)"
assert_contains "CLAUDE.md keeps the user's body" "$(cat CLAUDE.md)" \
    "Our own instructions live here."
assert_eq "prepend put our marker on line 1 of AGENTS.md" "<!-- SprintBias v9.9.9 -->" \
    "$(head -n1 AGENTS.md)"
assert_contains "AGENTS.md keeps the user's body" "$(cat AGENTS.md)" \
    "Our own instructions live here."
CONFLICTS=()

echo "Test 19: the interactive binary is Enter=Prepend / o=Overwrite, nothing else"
printf '%s\n' "$USER_BODY" > CLAUDE.md
menu="$(printf '\n' | resolve_conflict_interactive pointer CLAUDE.md CLAUDE.md)"
assert_contains "Enter keeps the user's body (prepend)" "$(cat CLAUDE.md)" \
    "Our own instructions live here."
assert_contains "menu offers Prepend on Enter" "$menu" "[Enter]  Prepend"
assert_contains "menu offers Overwrite on o" "$menu" "o)       Overwrite"

printf '%s\n' "$USER_BODY" > CLAUDE.md
printf 'o\n' | resolve_conflict_interactive pointer CLAUDE.md CLAUDE.md >/dev/null
assert_not_contains "o overwrites the user's body" "$(cat CLAUDE.md)" \
    "Our own instructions live here."

# No third branch: any other keystroke is Prepend, and the menu never says Leave.
printf '%s\n' "$USER_BODY" > CLAUDE.md
other="$(printf 'q\n' | resolve_conflict_interactive pointer CLAUDE.md CLAUDE.md)"
assert_contains "an unlisted key falls through to prepend" "$(cat CLAUDE.md)" \
    "Our own instructions live here."
assert_not_contains "no Leave option is offered" "$other" "Leave"

echo "Test 20: MANUAL_FILE routes to SPRINTDOCUMENTATION.md when the manual is theirs"
printf '%s\n' '# Our internal API docs' > DOCUMENTATION.md   # no marker -> theirs
assert_eq "user-owned DOCUMENTATION.md -> theirs" "theirs" \
    "$(classify_target DOCUMENTATION.md)"
assert_eq "manual retargets to SPRINTDOCUMENTATION.md" "SPRINTDOCUMENTATION.md" \
    "$(resolve_manual_file)"

MANUAL_FILE="$(resolve_manual_file)"
assert_contains "AI pointer block names the retargeted manual" "$(pointer_block)" \
    "SPRINTDOCUMENTATION.md"
assert_contains "README block names the retargeted manual" "$(readme_block)" \
    "SPRINTDOCUMENTATION.md"

echo "Test 20b: MANUAL_FILE stays DOCUMENTATION.md when the manual is ours (or absent)"
printf '<!-- SprintBias v9.9.9 -->\n# Manual\n' > DOCUMENTATION.md
assert_eq "our own manual -> DOCUMENTATION.md" "DOCUMENTATION.md" "$(resolve_manual_file)"
rm -f DOCUMENTATION.md
assert_eq "absent manual -> DOCUMENTATION.md" "DOCUMENTATION.md" "$(resolve_manual_file)"
assert_false "setup.sh asks nothing about the person's manual" grep -qE "prompt_manual_conflict|you chose Replace" "$SETUP_SH"
MANUAL_FILE="$(resolve_manual_file)"

echo "Test 21: README is on the versioned-marker path, like every other scaffold"
# Before #359 the README was recognized only by the text "managed by
# [SprintBias]". It now carries the same <!-- SprintBias vX.Y.Z --> marker as
# the AI pointers, so classify_target governs it and upgrades are in-place.
block="$(readme_block)"
assert_contains "readme_block stamps the versioned marker" "$block" "<!-- SprintBias v9.9.9 -->"
assert_contains "readme_block closes the marker" "$block" "<!-- end SprintBias -->"
assert_contains "readme_block keeps the human-readable attribution" "$block" \
    "managed by [SprintBias]"

printf '%s\n' "$block" > README.md
assert_eq "a README we wrote classifies exactly like a pointer scaffold" \
    "ours-current:9.9.9" "$(classify_target README.md)"

# The legacy text-only pointer is the migration case, not the recognizer: it
# classifies as "theirs" and scaffold_readme upgrades it onto the marker path.
printf '%s\n\n%s\n' \
    '> **Project documentation** → see DOCUMENTATION.md (managed by [SprintBias](https://sprintbias.com))' \
    "$USER_BODY" > README.md
assert_eq "legacy text pointer alone is not a marker" "theirs" "$(classify_target README.md)"
scaffold_readme
assert_eq "scaffold_readme migrates it onto the marker path" "ours-current:9.9.9" \
    "$(classify_target README.md)"
upgraded="$(cat README.md)"
assert_contains "upgrade keeps the user's body" "$upgraded" "Our own instructions live here."
assert_eq "upgrade leaves exactly one pointer line" "1" \
    "$(grep -c 'managed by \[SprintBias\]' README.md)"

echo "Test 22: the deferral policy — a theirs target is queued, not touched"
# scaffold_pointer / scaffold_readme must NOT write a user-owned file inline;
# they append "kind|target|name" to CONFLICTS and leave the file byte-identical
# until the conflict pass runs. This is the visible-deferral guarantee.
CONFLICTS=()
MANUAL_FILE="DOCUMENTATION.md"
printf '%s\n' "$USER_BODY" > CLAUDE.md
before="$(md5 -q CLAUDE.md 2>/dev/null || md5sum CLAUDE.md | cut -d' ' -f1)"
scaffold_pointer CLAUDE.md CLAUDE.md
after="$(md5 -q CLAUDE.md 2>/dev/null || md5sum CLAUDE.md | cut -d' ' -f1)"
assert_eq "scaffold_pointer leaves the theirs file byte-identical" "$before" "$after"
assert_eq "scaffold_pointer queued exactly one conflict" "1" "${#CONFLICTS[@]}"
assert_eq "queued entry is kind|target|name" "pointer|CLAUDE.md|CLAUDE.md" "${CONFLICTS[0]}"

printf '%s\n' "$USER_BODY" > README.md
before="$(md5 -q README.md 2>/dev/null || md5sum README.md | cut -d' ' -f1)"
scaffold_readme
after="$(md5 -q README.md 2>/dev/null || md5sum README.md | cut -d' ' -f1)"
assert_eq "scaffold_readme leaves the theirs file byte-identical" "$before" "$after"
assert_eq "scaffold_readme queued a second conflict" "2" "${#CONFLICTS[@]}"
assert_eq "queued readme entry is kind|target|name" "readme|README.md|README.md" "${CONFLICTS[1]}"
CONFLICTS=()

echo "Test 23: apply_conflict's kind selects the block — readme vs pointer wording"
# The README speaks to human readers; the AI pointer to agents. Same marker,
# different body. Swapping the two block choices in apply_conflict must fail here.
printf '%s\n' "$USER_BODY" > README.md
apply_conflict readme README.md README.md prepend
assert_contains "readme kind writes the README attribution line" "$(cat README.md)" \
    "managed by [SprintBias]"
assert_not_contains "readme kind does NOT write the agent pointer wording" "$(cat README.md)" \
    "before making any changes"

printf '%s\n' "$USER_BODY" > CLAUDE.md
apply_conflict pointer CLAUDE.md CLAUDE.md prepend
assert_contains "pointer kind writes the agent wording" "$(cat CLAUDE.md)" \
    "before making any changes"
assert_not_contains "pointer kind does NOT write the README attribution line" "$(cat CLAUDE.md)" \
    "managed by [SprintBias]"

echo "Test 24: apply_conflict gitignore — prepend merges, replace rewrites fresh"
# _write_gitignore_fresh is the installer's most destructive write; drive both
# actions with a seeded GITIGNORE_CONTENT and a user-owned .gitignore.
GITIGNORE_CONTENT='.sprint-tmp/
node_modules/'
printf '%s\n' 'build/' > .gitignore   # user's own body, no marker
apply_conflict gitignore .gitignore .gitignore prepend
merged="$(cat .gitignore)"
assert_contains "prepend adds the missing SprintBias entry" "$merged" ".sprint-tmp/"
assert_contains "prepend keeps the user's own entry" "$merged" "build/"
assert_eq "prepend puts our marker on line 1" "# SprintBias v9.9.9" "$(head -n1 .gitignore)"

printf '%s\n' 'build/' > .gitignore
apply_conflict gitignore .gitignore .gitignore replace
replaced="$(cat .gitignore)"
assert_contains "replace writes the SprintBias entries" "$replaced" ".sprint-tmp/"
assert_not_contains "replace drops the user's own entry" "$replaced" "build/"
assert_eq "replace opens with our marker" "# SprintBias v9.9.9" "$(head -n1 .gitignore)"
rm -f .gitignore

echo "Test 25: install_owned_doc never clobbers a user-owned target"
# The whole-document installer (GETSTARTED, the manual) must skip a theirs file
# untouched — the guarantee that makes the SPRINTDOCUMENTATION.md retarget safe.
printf '%s\n' '# My own GETSTARTED' > SRC-owned.md   # a "shipped" source
printf '%s\n' "$USER_BODY" > OWNED.md                # a user file with no marker
before="$(md5 -q OWNED.md 2>/dev/null || md5sum OWNED.md | cut -d' ' -f1)"
install_owned_doc SRC-owned.md OWNED.md OWNED.md
after="$(md5 -q OWNED.md 2>/dev/null || md5sum OWNED.md | cut -d' ' -f1)"
assert_eq "install_owned_doc left the user's file byte-identical" "$before" "$after"
assert_not_contains "the user's file did not take our content" "$(cat OWNED.md)" \
    "My own GETSTARTED"
rm -f SRC-owned.md OWNED.md

# ===========================================================================
# Prior-docs overlay — leftover cleanup when SprintBias lands on 5DayDocs
# ===========================================================================

echo "Test 26: legacy_docs_manual_content recognizes our manual across its lineage"
assert_true "H1 5DayDocs is our manual" \
    legacy_docs_manual_content '# 5DayDocs

Project management in markdown files.
- `5day.sh`
- `docs/5day/`'
assert_true "H1 sprint.md is our manual (pre-marker era)" \
    legacy_docs_manual_content '# sprint.md

Project management in markdown files. Folders and plain text.

## Guiding principles'
assert_true "H1 SprintBias (unmarked) is our manual" \
    legacy_docs_manual_content '# SprintBias

Project management in markdown files.'
assert_true "guiding-principles fingerprint is our manual, whatever the title" \
    legacy_docs_manual_content '# Docs

1. Lean into agent bias.
2. Minimize context cost.'
assert_true "old Workflow Guide + 5day.sh is our manual" \
    legacy_docs_manual_content '# Documentation and Workflow Guide

Using the 5day.sh Script
The `5day.sh` script is a convenient command interface.'
assert_false "a host project's own DOCUMENTATION.md is not our manual" \
    legacy_docs_manual_content '# My API docs

See DOCUMENTATION.md for endpoints. We use SprintBias for tasks.'
assert_false "only one guiding-principle name present is not enough" \
    legacy_docs_manual_content '# Team handbook

We lean into agent bias when reviewing PRs.'
assert_false "our current marked manual is not flagged (content sniff only)" \
    legacy_docs_manual_content "$(pointer_block)
# SprintBias

Read this before making changes."

echo "Test 26b: legacy_getstarted_content recognizes our onboarding doc across its lineage"
assert_true "sprint.md-era GETSTARTED is ours" \
    legacy_getstarted_content '# Getting Started with sprint.md

Welcome.'
assert_true "5DayDocs-era GETSTARTED is ours" \
    legacy_getstarted_content '# Getting Started with 5DayDocs'
assert_true "SprintBias (unmarked) GETSTARTED is ours" \
    legacy_getstarted_content '# Getting Started with SprintBias'
assert_false "a user's own onboarding doc is not ours" \
    legacy_getstarted_content '# Getting Started with Acme Corp

Our internal onboarding.'

echo "Test 27: seed helpers take max(state file, disk prefix), leave empty kinds at 0"
STATE_FIVEDAY='# state
**5DAY_TASK_ID**: 0
**5DAY_BUG_ID**: 0
'
assert_eq "zeroed prior-docs counters stay 0" "0" \
    "$(seed_kind_id "$STATE_FIVEDAY" TASK)"
assert_eq "missing bug counter is 0" "0" \
    "$(seed_kind_id "$STATE_FIVEDAY" BUG)"
assert_eq "missing plan counter is 0" "0" \
    "$(seed_kind_id "$STATE_FIVEDAY" PLAN)"

STATE_MIXED='# state
**sprint_TASK_ID**: 0
**5DAY_TASK_ID**: 14
**sprint_BUG_ID**: 0
**5DAY_BUG_ID**: 0
**sprint_EPIC_ID**: 3
'
assert_eq "max of sprint_ 0 and 5DAY_ 14 is 14" "14" \
    "$(seed_kind_id "$STATE_MIXED" TASK)"
assert_eq "highest_numeric_prefix picks 179 over 12" "179" \
    "$(highest_numeric_prefix 'docs/tasks/done/12-old.md' 'docs/tasks/backlog/179-latest.md')"
assert_eq "leading zeros parse as decimal" "7" \
    "$(highest_numeric_prefix 'docs/tasks/done/007-padded.md')"
assert_eq "no names -> 0" "0" "$(highest_numeric_prefix)"
assert_eq "int_max of counter 0 and disk 179 is 179" "179" \
    "$(int_max 0 179)"
assert_eq "int_max keeps a higher counter than disk" "200" \
    "$(int_max 200 179)"

echo "Test 28: rewrite_legacy_docs_readme rewrites brand/paths, keeps the body"
README_OLD='# Project Name

This project uses [5DayDocs](https://github.com/jnun/5daydocs) for task management. See `DOCUMENTATION.md` for workflow details.
Run `./5day.sh status`. Scripts live in docs/5day/scripts.
'
rewritten="$(rewrite_legacy_docs_readme "$README_OLD")"
assert_contains "brand becomes SprintBias" "$rewritten" "SprintBias"
assert_not_contains "old brand is gone" "$rewritten" "5DayDocs"
assert_contains "github link becomes sprintbias.com" "$rewritten" "https://sprintbias.com"
assert_not_contains "old github link is gone" "$rewritten" "github.com/jnun/5daydocs"
assert_contains "launcher becomes sprint.sh" "$rewritten" "./sprint.sh status"
assert_contains "framework path becomes docs/sprintbias/" "$rewritten" "docs/sprintbias/scripts"
assert_contains "user heading kept" "$rewritten" "# Project Name"
assert_contains "DOCUMENTATION.md left as DOCUMENTATION.md" "$rewritten" '`DOCUMENTATION.md`'

echo "Test 29: scaffold_readme upgrades a 5DayDocs banner onto the marker path"
printf '%s\n\n%s\n' \
    '> **Project documentation** → see [`DOCUMENTATION.md`](DOCUMENTATION.md) (managed by [5DayDocs](https://github.com/jnun/5daydocs))' \
    "$USER_BODY" > README.md
assert_eq "5DayDocs banner alone is not a version marker" "theirs" \
    "$(classify_target README.md)"
scaffold_readme
assert_eq "scaffold_readme migrates the 5DayDocs banner onto the marker path" \
    "ours-current:9.9.9" "$(classify_target README.md)"
upgraded="$(cat README.md)"
assert_contains "upgrade keeps the user's body" "$upgraded" "Our own instructions live here."
assert_eq "upgrade leaves exactly one SprintBias pointer" "1" \
    "$(grep -c 'managed by \[SprintBias\]' README.md)"
assert_not_contains "old 5DayDocs banner line is gone" "$upgraded" "managed by [5DayDocs]"

echo "Test 30: drop_legacy_docs_manual removes an unmarked copy of our manual, not a user file"
printf '%s\n' '# 5DayDocs

- `5day.sh`
- `docs/5day/`' > DOCUMENTATION.md
drop_legacy_docs_manual
assert_false "old 5DayDocs manual is gone" test -f DOCUMENTATION.md
assert_eq "resolve_manual_file now returns DOCUMENTATION.md" "DOCUMENTATION.md" \
    "$(resolve_manual_file)"

# The reported case: a pre-marker sprint.md-era manual, unmarked, is replaced too.
printf '%s\n' '# sprint.md

Project management in markdown files. Folders and plain text.

## Guiding principles

1. Lean into agent bias.
2. Minimize context cost.' > DOCUMENTATION.md
drop_legacy_docs_manual
assert_false "old sprint.md-era manual is gone" test -f DOCUMENTATION.md

# Marker guard: our own current manual carries the fingerprint but IS marked, so
# it is upgraded in place by install_owned_doc, never dropped here.
printf '%s\n' '<!-- SprintBias v9.9.9 -->
# SprintBias

1. Lean into agent bias.
2. Minimize context cost.' > DOCUMENTATION.md
drop_legacy_docs_manual || true
assert_true "marked manual with the fingerprint is kept" test -f DOCUMENTATION.md
rm -f DOCUMENTATION.md

printf '%s\n' '# Our internal API docs' > DOCUMENTATION.md
drop_legacy_docs_manual || true
assert_true "user-owned DOCUMENTATION.md is kept" test -f DOCUMENTATION.md
assert_eq "user-owned manual still retargets" "SPRINTDOCUMENTATION.md" \
    "$(resolve_manual_file)"
rm -f DOCUMENTATION.md

echo "Test 31: prune_legacy_docs_leftovers removes framework leftovers, keeps user work"
mkdir -p docs/5day/scripts docs/5day/ai docs/tasks docs/features docs/bugs docs/ideas \
         docs/tasks/backlog
printf '%s\n' '#!/bin/sh' > 5day.sh
printf '%s\n' '# old framework' > docs/5day/lib.sh
printf '%s\n' '# old state' > docs/5day/DOC_STATE.md
printf '%s\n' 'undotted' > docs/tasks/TEMPLATE-task.md
printf '%s\n' 'dotted' > docs/tasks/.TEMPLATE-task.md
printf '%s\n' 'undotted' > docs/features/TEMPLATE-feature.md
printf '%s\n' 'dotted' > docs/features/.TEMPLATE-feature.md
printf '%s\n' 'undotted-only' > docs/bugs/TEMPLATE-bug.md
printf '%s\n' '# Task 179' > docs/tasks/backlog/179-existing.md
printf '%s\n' '**5DAY_TASK_ID**: 0
**5DAY_VERSION**: 4.1.0' > docs/STATE.md

prune_legacy_docs_leftovers
assert_false "5day.sh removed" test -e 5day.sh
assert_false "docs/5day/ removed" test -e docs/5day
assert_false "undotted task template removed" test -e docs/tasks/TEMPLATE-task.md
assert_true "dotted task template kept" test -f docs/tasks/.TEMPLATE-task.md
assert_false "undotted feature template removed" test -e docs/features/TEMPLATE-feature.md
assert_true "dotted feature template kept" test -f docs/features/.TEMPLATE-feature.md
assert_true "undotted bug template kept when no dotted counterpart" \
    test -f docs/bugs/TEMPLATE-bug.md
assert_true "existing task file kept" test -f docs/tasks/backlog/179-existing.md
assert_false "old docs/STATE.md removed after seed" test -e docs/STATE.md

echo "Test 32: install_owned_doc replaces an unmarked lineage file, skips a user's own"
CURRENT_VERSION="9.9.9"
printf '<!-- SprintBias v9.9.9 -->\n# Getting Started with SprintBias\n\nCurrent onboarding.\n' > src-getstarted.md
# An unmarked sprint.md-era GETSTARTED is ours by lineage -> replaced in place.
printf '# Getting Started with sprint.md\n\nOld onboarding.\n' > GETSTARTED.md
install_owned_doc src-getstarted.md GETSTARTED.md GETSTARTED.md "" legacy_getstarted_content
assert_eq "unmarked lineage GETSTARTED is now ours (current)" "ours-current:9.9.9" \
    "$(classify_target GETSTARTED.md)"
assert_contains "replaced file carries the current onboarding body" "$(cat GETSTARTED.md)" \
    "Current onboarding."
# A genuine user file (no lineage match) is left untouched.
printf '# Getting Started with Acme Corp\n\nDo not touch.\n' > GETSTARTED.md
install_owned_doc src-getstarted.md GETSTARTED.md GETSTARTED.md "" legacy_getstarted_content
assert_eq "user onboarding doc stays theirs" "theirs" "$(classify_target GETSTARTED.md)"
assert_contains "user onboarding body is preserved" "$(cat GETSTARTED.md)" "Do not touch."
# With no lineage recognizer, an unmarked file is always left in place (never clobbered).
printf '# Getting Started with sprint.md\n\nOld.\n' > GETSTARTED.md
install_owned_doc src-getstarted.md GETSTARTED.md GETSTARTED.md
assert_eq "no recognizer -> unmarked file left as theirs" "theirs" "$(classify_target GETSTARTED.md)"
rm -f src-getstarted.md GETSTARTED.md

echo "Test 33: the directory step creates an empty docs/history/ before the .gitkeep sweep"
# Static check on setup.sh itself (task 421): safe_mkdir only creates a missing
# folder, so records already in docs/history/ are never touched on re-run.
_hist=$(grep -n 'safe_mkdir "docs/history"' "$SETUP_SH" | head -1 | cut -d: -f1)
_keep=$(grep -n 'find docs -type d -empty -exec touch' "$SETUP_SH" | head -1 | cut -d: -f1)
assert_true "setup.sh creates docs/history" test -n "$_hist"
assert_true "docs/history is created before the .gitkeep sweep" test "${_hist:-0}" -lt "${_keep:-0}"
eval "$(sed -n '/^safe_mkdir() {/,/^}/p' "$SETUP_SH")"
mkdir -p docs/history && printf 'kept\n' > docs/history/2026-01-01-plan-1-a.md
safe_mkdir "docs/history" >/dev/null
assert_eq "safe_mkdir leaves an existing record alone" "kept" "$(cat docs/history/2026-01-01-plan-1-a.md)"
rm -rf docs/history

echo "Test 34: setup moves the project map out of the framework folder (task 535)"
MIGRATE="$(mktemp)"
awk '/# >>> SprintBias project-map migration/{f=1;next} /# <<< SprintBias project-map migration/{f=0} f' \
    "$SETUP_SH" > "$MIGRATE"
assert_true "migration block extracts" test -s "$MIGRATE"
# shellcheck disable=SC1090
source "$MIGRATE"; rm -f "$MIGRATE"
_said=""
msg_step()    { _said="$_said|step:$*"; }
msg_warning() { _said="$_said|warn:$*"; }
_map=$'# Project map\n\n**Language:** bash  \n\t\xc3\xa9 no trailing newline'
# untracked (no git): plain move, byte for byte
( mkdir -p mig1/docs/sprintbias && cd mig1 && printf '%s' "$_map" > docs/sprintbias/project.md \
  && migrate_project_map && printf '%s' "$_said" > ../said1 )
assert_eq "untracked: content kept byte for byte" "${_map}x" "$(cat mig1/docs/project.md; printf x)"
assert_true "untracked: old path gone" test ! -e mig1/docs/sprintbias/project.md
# tracked: git mv, so git sees a rename
( mkdir -p mig2/docs/sprintbias && cd mig2 && git init -q . && printf '%s' "$_map" > docs/sprintbias/project.md \
  && git add docs/sprintbias/project.md && _said="" && migrate_project_map && printf '%s' "$_said" > ../said2 )
assert_eq "tracked: content kept byte for byte" "${_map}x" "$(cat mig2/docs/project.md; printf x)"
assert_true "tracked: moved with git mv" grep -q "step:git mv" said2
assert_eq "tracked: index holds the new path" "docs/project.md" "$(git -C mig2 ls-files docs)"
# both exist: keep docs/project.md, leave the old copy, say so
( mkdir -p mig3/docs/sprintbias && cd mig3 && printf 'old\n' > docs/sprintbias/project.md \
  && printf 'new\n' > docs/project.md && _said="" && migrate_project_map && printf '%s' "$_said" > ../said3 )
assert_eq "both: docs/project.md kept" "new" "$(cat mig3/docs/project.md)"
assert_eq "both: old copy left for the person" "old" "$(cat mig3/docs/sprintbias/project.md)"
assert_true "both: says it kept docs/project.md" grep -q "warn:Kept docs/project.md" said3
# again: a second run (and a project with no map) changes nothing
( cd mig1 && _said="" && migrate_project_map && printf '%s' "$_said" > ../said4 )
assert_eq "re-run: silent no-op" "" "$(cat said4)"
assert_eq "re-run: map untouched" "${_map}x" "$(cat mig1/docs/project.md; printf x)"
# breaker: committed map with unsaved edits moves with history and the edits
( mkdir -p mig5/docs/sprintbias && cd mig5 && git init -q . && printf 'v1\n' > docs/sprintbias/project.md \
  && git add . && git -c user.email=t@t -c user.name=t commit -qm m && printf '%s' "$_map" > docs/sprintbias/project.md \
  && _said="" && migrate_project_map >/dev/null )
assert_eq "committed+edited: worktree edits kept" "${_map}x" "$(cat mig5/docs/project.md; printf x)"
assert_true "committed+edited: git sees a rename" sh -c 'git -C mig5 status --porcelain | grep -q "^R"'
# breaker: docs/project.md is a symlink (even dangling) the person set up — never clobbered
( mkdir -p mig6/docs/sprintbias && cd mig6 && printf 'old\n' > docs/sprintbias/project.md \
  && ln -s ../elsewhere/map.md docs/project.md && _said="" && migrate_project_map && printf '%s' "$_said" > ../said6 )
assert_true "dangling symlink: link kept" test -L mig6/docs/project.md
assert_eq "dangling symlink: old copy left" "old" "$(cat mig6/docs/sprintbias/project.md)"
assert_true "dangling symlink: says so" grep -q "warn:Kept docs/project.md" said6
# breaker: docs/project.md is a directory — old map stays, nothing moves inside it
( mkdir -p mig7/docs/sprintbias mig7/docs/project.md && cd mig7 && printf 'old\n' > docs/sprintbias/project.md \
  && _said="" && migrate_project_map >/dev/null )
assert_eq "dir in the way: old map kept" "old" "$(cat mig7/docs/sprintbias/project.md)"
assert_true "dir in the way: nothing moved inside it" test ! -e mig7/docs/project.md/project.md
# breaker: the old map is a relative symlink — the moved link still reaches its file
( mkdir -p mig8/docs/sprintbias && cd mig8 && printf 'real\n' > MAP.md \
  && ln -s ../../MAP.md docs/sprintbias/project.md && _said="" && migrate_project_map >/dev/null )
assert_true "relative symlink: still a link" test -L mig8/docs/project.md
assert_eq "relative symlink: link resolves to the map" "real" "$(cat mig8/docs/project.md 2>/dev/null)"
assert_true "relative symlink: old link gone" test ! -L mig8/docs/sprintbias/project.md
# breaker: a committed relative symlink — git mv moves it, the link is re-based in place
( mkdir -p mig9/docs/sprintbias && cd mig9 && git init -q . && printf 'real\n' > MAP.md \
  && ln -s ../../MAP.md docs/sprintbias/project.md && git add . \
  && git -c user.email=t@t -c user.name=t commit -qm m && _said="" && migrate_project_map >/dev/null )
assert_eq "tracked symlink: link resolves to the map" "real" "$(cat mig9/docs/project.md 2>/dev/null)"
assert_eq "tracked symlink: index holds the new path" "docs/project.md" "$(git -C mig9 ls-files docs)"
assert_true "tracked symlink: git sees a rename, nothing new staged" \
    sh -c '[ "$(git -C mig9 diff --cached --name-status | cut -c1)" = R ]'
assert_true "tracked symlink: still a link" test -L mig9/docs/project.md
# breaker: an absolute symlink keeps its target
( mkdir -p mig10/docs/sprintbias && cd mig10 && printf 'real\n' > MAP.md \
  && ln -s "$PWD/MAP.md" docs/sprintbias/project.md && _said="" && migrate_project_map >/dev/null )
assert_eq "absolute symlink: link resolves to the map" "real" "$(cat mig10/docs/project.md 2>/dev/null)"

rm -rf mig1 mig2 mig3 mig5 mig6 mig7 mig8 mig9 mig10 said1 said2 said3 said4 said6

echo "Test 35: a leftover 5daydocs submodule goes with git rm || rm (task 749)"
SUBS="$(mktemp)"
awk '/# >>> SprintBias legacy-submodule removal/{f=1;next} /# <<< SprintBias legacy-submodule removal/{f=0} f' \
    "$SETUP_SH" > "$SUBS"
assert_true "submodule block extracts" test -s "$SUBS"
# shellcheck disable=SC1090
source "$SUBS"; rm -f "$SUBS"
assert_false "setup.sh runs no git submodule command" grep -q "git submodule" "$SETUP_SH"
_g() { git -c user.email=t@t -c user.name=t -c protocol.file.allow=always "$@"; }
# a registered submodules/5daydocs in a git repo
( mkdir -p sub-up && cd sub-up && git init -q . && echo up > f && _g add f && _g commit -qm up )
( mkdir -p sub1 && cd sub1 && git init -q . && echo me > mine && _g add mine && _g commit -qm me \
  && _g submodule add -q "$WORK/sub-up" submodules/5daydocs >/dev/null 2>&1 && _g commit -qm sub \
  && git rev-parse HEAD > ../sub1.head && git for-each-ref > ../sub1.refs \
  && _said="" && remove_legacy_submodules && printf '%s|n=%s' "$_said" "$_legacy_sub_removed" > ../saidsub1 )
assert_true "git: the submodule was registered" test -s sub1.head
assert_true "git: submodule folder gone" test ! -e sub1/submodules/5daydocs
assert_true "git: .gitmodules gone" test ! -e sub1/.gitmodules
assert_eq "git: index holds no submodule" "" "$(git -C sub1 ls-files submodules .gitmodules)"
assert_eq "git: HEAD unchanged" "$(cat sub1.head)" "$(git -C sub1 rev-parse HEAD)"
assert_eq "git: refs unchanged" "$(cat sub1.refs)" "$(git -C sub1 for-each-ref)"
assert_true "git: names the removal" grep -q "step:Removed leftover submodules/5daydocs submodule" saidsub1
assert_true "git: counted" grep -q "n=1" saidsub1
assert_false "git: prints no clean-up for the person" grep -qiE "warn:|review|deinit" saidsub1
# the same leftover without git, beside another submodule entry
( mkdir -p sub2/submodules/5daydocs && cd sub2 && echo x > submodules/5daydocs/f \
  && printf '[submodule "submodules/5daydocs"]\n\tpath = submodules/5daydocs\n\turl = ../up\n[submodule "lib"]\n\tpath = lib\n\turl = ../lib\n' > .gitmodules \
  && _said="" && remove_legacy_submodules && printf '%s' "$_said" > ../saidsub2 )
assert_true "no git: submodule folder gone" test ! -e sub2/submodules/5daydocs
assert_false "no git: its entry gone" grep -q "5daydocs" sub2/.gitmodules
assert_true "no git: the other entry stays" grep -q "path = lib" sub2/.gitmodules
assert_false "no git: prints no clean-up for the person" grep -qiE "warn:|review" saidsub2
# without git, the only entry: .gitmodules goes too
( mkdir -p sub3/5daydocs && cd sub3 && echo x > 5daydocs/f \
  && printf '[submodule "5daydocs"]\n\tpath = 5daydocs\n\turl = ../up\n' > .gitmodules \
  && _said="" && remove_legacy_submodules )
assert_true "no git, only entry: folder gone" test ! -e sub3/5daydocs
assert_true "no git, only entry: .gitmodules gone" test ! -e sub3/.gitmodules
rm -rf sub-up sub1 sub2 sub3 sub1.head sub1.refs saidsub1 saidsub2

# ══════════════════════════════════════════════════════════════════════
# Test: setup.sh on update turns the exact old shipped handoff mark
# (CREW_HANDOFF_TOKENS=100000) into the empty default, so the mark follows the
# model's window; any other value is the project's own and stays (task 619).
# Extracts the fenced migration block from setup.sh and runs it on configs.
# Discovered by run-all.sh (test-*.sh). No AI.
# ══════════════════════════════════════════════════════════════════════
echo "=== setup-handoff-default ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -euo pipefail

PASS=0
FAIL=0
ROOT="$(dirname "$SETUP_SH")"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

block="$(sed -n '/^# >>> SprintBias handoff-default migration >>>/,/^# <<< SprintBias handoff-default migration <<</p' "$ROOT/setup.sh")"
if [ -n "$block" ]; then ok "setup.sh carries the migration block"; else bad "setup.sh carries the migration block"; fi

run() { # run CONFIG-CONTENT -> the config after the block, then its messages
    local d="$TMP/p$RANDOM$RANDOM"
    mkdir -p "$d/docs/sprintbias"
    printf '%s' "$1" > "$d/docs/sprintbias/config"
    (cd "$d" && msg_step() { echo "MSG: $*"; } && eval "$block") > "$d/out" 2>&1 || echo "rc!=0" >> "$d/out"
    cat "$d/docs/sprintbias/config"; echo "---"; cat "$d/out"
    ls "$d/docs/sprintbias" | grep -v '^config$' | sed 's/^/LEFT: /' || true
}

echo "The old shipped default becomes the empty one"
out="$(run $'A=1\n# Context handoff comment\nCREW_HANDOFF_TOKENS=100000\nCREW_HANDOFF_OVERLAP=1800\n')"
if grep -qx 'CREW_HANDOFF_TOKENS=' <<<"$out"; then ok "100000 → empty"; else bad "100000 → empty ($out)"; fi
if grep -qx 'A=1' <<<"$out" && grep -qx 'CREW_HANDOFF_OVERLAP=1800' <<<"$out" && grep -qx '# Context handoff comment' <<<"$out"; then
    ok "every other line stays"; else bad "every other line stays ($out)"; fi
if grep -q '^MSG: Set CREW_HANDOFF_TOKENS to follow' <<<"$out"; then ok "it says what changed"; else bad "it says what changed"; fi
if grep -q '^LEFT:' <<<"$out"; then bad "no temp file is left ($out)"; else ok "no temp file is left"; fi

echo "A CRLF config (saved on Windows): the old line still becomes empty, CRLF kept"
out="$(run $'A=1\r\nCREW_HANDOFF_TOKENS=100000\r\nB=2\r\n')"
if grep -qx $'CREW_HANDOFF_TOKENS=\r' <<<"$out" && grep -qx $'B=2\r' <<<"$out"; then ok "CRLF 100000 → empty"; else bad "CRLF 100000 → empty ($(printf '%q' "$out"))"; fi
out="$(run $'CREW_HANDOFF_TOKENS=500000\r\n')"
if grep -qx $'CREW_HANDOFF_TOKENS=500000\r' <<<"$out" && ! grep -q '^MSG:' <<<"$out"; then ok "CRLF 500000 stays, silently"; else bad "CRLF 500000 stays, silently"; fi

echo "Any other value is the person's and stays"
for v in 500000 120000 0 1000000 '100000  # mine' ' 100000' '' abc; do
    out="$(run "CREW_HANDOFF_TOKENS=$v"$'\n')"
    if grep -qxF "CREW_HANDOFF_TOKENS=$v" <<<"$out" && ! grep -q '^MSG:' <<<"$out"; then ok "[$v] stays, silently"
    else bad "[$v] stays, silently ($out)"; fi
done

echo "A config with no key, or no config, is left alone"
out="$(run $'A=1\n')"
if [ "$(sed -n '1p' <<<"$out")" = "A=1" ] && ! grep -q '^MSG:' <<<"$out"; then ok "no key: unchanged"; else bad "no key: unchanged ($out)"; fi
d="$TMP/none"; mkdir -p "$d"
if (cd "$d" && msg_step() { :; } && eval "$block"); then ok "no config: exits clean"; else bad "no config: exits clean"; fi
if [ ! -e "$d/docs" ]; then ok "no config: nothing created"; else bad "no config: nothing created"; fi

echo "Re-running is a no-op"
d="$TMP/twice"; mkdir -p "$d/docs/sprintbias"; printf 'CREW_HANDOFF_TOKENS=100000\n' > "$d/docs/sprintbias/config"
(cd "$d" && msg_step() { :; } && eval "$block" && eval "$block")
if [ "$(cat "$d/docs/sprintbias/config")" = "CREW_HANDOFF_TOKENS=" ]; then ok "twice: still empty"; else bad "twice: still empty"; fi

echo "The shipped config carries the empty default"
if grep -qx 'CREW_HANDOFF_TOKENS=' "$SB_SRC/docs/sprintbias/default.conf"; then ok "default.conf: CREW_HANDOFF_TOKENS="
else bad "default.conf: CREW_HANDOFF_TOKENS="; fi
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

# ══════════════════════════════════════════════════════════════════════
# Test: setup's first-run handoff (task 701). Extracts the fenced
# first_run_handoff helper and runs each case: empty folder or code, live
# (terminal + AI CLI) or not, update mode. prompt_yes_no is stubbed.
# ══════════════════════════════════════════════════════════════════════
echo "=== setup-first-run-handoff ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -uo pipefail
ROOT="$(dirname "$SETUP_SH")"
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing '$3')"; fi; }
hasnt() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (has '$3')"; else ok "$1"; fi; }

block="$(sed -n '/^# >>> SprintBias first-run handoff/,/^# <<< SprintBias first-run handoff <<</p' "$SETUP_SH")"
if [ -n "$block" ]; then ok "setup.sh carries the handoff block"; else bad "setup.sh carries the handoff block"; fi
eval "$block"

ANSWER=yes
prompt_yes_no() { echo "ASK: $2 [default $3]"; printf -v "$1" "%s" "$ANSWER"; }
run() { first_run_handoff "$@"; echo "HANDOFF=$SB_HANDOFF"; }

echo "Empty folder, live: offers start, default yes, opens it"
out="$(run false true true)"
has "asks to start" "$out" "ASK: Start now? [default yes]"
has "opens start" "$out" "HANDOFF=start"
hasnt "no profile offer" "$out" "profile"
ANSWER=no; out="$(run false true true)"; ANSWER=yes
[ "$(tail -1 <<<"$out")" = "HANDOFF=" ] && ok "declined: nothing opens" || bad "declined: nothing opens"
has "declined: names start for later" "$out" './sprint.sh start "what you want"'

echo "Code, live: offers the map, names start after it"
out="$(run false false true)"
has "asks to map" "$out" "ASK: Map this project now? [default yes]"
has "opens profile" "$out" "HANDOFF=profile"
has "names start as the step after the map" "$out" 'After the map: ./sprint.sh start "what you want"'

echo "Not live: one Next: line that matches the case"
out="$(run false true false)"
has "empty: Next is start" "$out" 'Next: ./sprint.sh start "what you want"'
hasnt "empty: no prompt" "$out" "ASK:"
[ "$(grep -c '^Next:' <<<"$out")" = 1 ] && ok "empty: one Next line" || bad "empty: one Next line"
[ "$(tail -1 <<<"$out")" = "HANDOFF=" ] && ok "empty: opens nothing" || bad "empty: opens nothing"
out="$(run false false false)"
has "code: Next is profile" "$out" "Next: ./sprint.sh profile"
hasnt "code: no prompt" "$out" "ASK:"
[ "$(grep -c '^Next:' <<<"$out")" = 1 ] && ok "code: one Next line" || bad "code: one Next line"

echo "Update mode: no offer, no Next line"
for new in true false; do for live in true false; do
    out="$(run true $new $live)"
    [ "$out" = "HANDOFF=" ] && ok "update new=$new live=$live: silent" || bad "update new=$new live=$live: silent (got: $out)"
done; done

echo "New-project detection: what counts as an empty folder"
detect="$(sed -n '/^# >>> SprintBias new-project detection/,/^# <<< SprintBias new-project detection <<</p' "$SETUP_SH")"
[ -n "$detect" ] && ok "setup.sh carries the detection block" || bad "setup.sh carries the detection block"
_dt="$(mktemp -d)"
is_new() {  # is_new LABEL WANT FILE...: a fresh folder holding FILEs
    local label="$1" want="$2" f; shift 2
    rm -rf "$_dt/p"; mkdir -p "$_dt/p"
    for f in "$@"; do mkdir -p "$_dt/p/$(dirname "$f")"; echo x > "$_dt/p/$f"; done
    TARGET_PATH="$_dt/p"; eval "$detect"
    [ "$SB_NEW_PROJECT" = "$want" ] && ok "$label" || bad "$label (got $SB_NEW_PROJECT)"
}
is_new "nothing: new" true
is_new "git, README, LICENSE: new" true .git/HEAD .gitignore README.md LICENSE
is_new "the person's CLAUDE.md only: new (setup points it at the manual)" true CLAUDE.md
is_new "AGENTS.md and README: new" true AGENTS.md README.md
is_new "CLAUDE.md beside code: code" false CLAUDE.md package.json
is_new "a source folder: code" false src/app.js
is_new "notes.txt: code (anything else is the person's material)" false notes.txt
rm -rf "$_dt"

echo "The install end calls the helper and execs its one command"
has "calls the helper" "$(cat "$SETUP_SH")" 'first_run_handoff "$UPDATE_MODE" "$SB_NEW_PROJECT" "$SB_LIVE"'
has "one exec line" "$(cat "$SETUP_SH")" 'exec ./sprint.sh "$SB_HANDOFF"'

echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo "A fresh install's docs/sprintbias.conf carries a commented TEST_SUITE example"
# guards: a new conf teaches the TEST_SUITE form the plan's test task runs; an existing conf
# is never rewritten.
_tc="$(sed -n '/^# >>> SprintBias team conf >>>/,/^# <<< SprintBias team conf <<</p' "$SETUP_SH")"
if [ -n "$_tc" ]; then echo "  PASS: setup.sh carries the team conf block"; PASS=$((PASS + 1))
else echo "  FAIL: setup.sh carries the team conf block"; FAIL=$((FAIL + 1)); fi
_tcd="$(mktemp -d)"; mkdir -p "$_tcd/fresh/docs" "$_tcd/kept/docs"
printf 'BREAK=off\n' > "$_tcd/kept/docs/sprintbias.conf"
(cd "$_tcd/fresh" && eval "$_tc" && new_team_conf)
(cd "$_tcd/kept" && eval "$_tc" && new_team_conf)
if grep -qE '^# TEST_SUITE=[^[:space:]].*test task' "$_tcd/fresh/docs/sprintbias.conf"; then
    echo "  PASS: fresh conf: commented TEST_SUITE line with an example"; PASS=$((PASS + 1))
else echo "  FAIL: fresh conf: commented TEST_SUITE line with an example"; FAIL=$((FAIL + 1)); fi
if ! grep -q '^TEST_SUITE=' "$_tcd/fresh/docs/sprintbias.conf"; then
    echo "  PASS: fresh conf: TEST_SUITE stays unset"; PASS=$((PASS + 1))
else echo "  FAIL: fresh conf: TEST_SUITE stays unset"; FAIL=$((FAIL + 1)); fi
if [ "$(cat "$_tcd/kept/docs/sprintbias.conf")" = "BREAK=off" ]; then
    echo "  PASS: existing conf stays as it was"; PASS=$((PASS + 1))
else echo "  FAIL: existing conf stays as it was"; FAIL=$((FAIL + 1)); fi
rm -rf "$_tcd"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
