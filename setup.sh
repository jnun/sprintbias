#!/usr/bin/env bash
# setup.sh - SprintBias unified installer and updater
# Usage:
#   ./setup.sh                  # prompt for the path (no answer installs nothing)
#   ./setup.sh .                # install/update into the current directory
#   ./setup.sh /path/to/project # install/update into that path
#   ./setup.sh ~/code/my-app    # ~ is expanded (target must already exist)
#   SPRINT_TARGET=./my-app ./setup.sh
#   ./setup.sh --force .        # update even while a work or ship run is live
#   ./setup.sh --unreleased .   # install a src/ changed since its last release
#
# One-liner from any project (fetches source, then runs this):
#   curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash
#
# This script handles both fresh installations and updates with version migrations.
# Distribution: src/ mirrors the deployed layout — setup.sh walks it recursively.

# Guard: this script requires bash (arrays, [[ ]], (( )), etc.).
# Running it with sh/dash/zsh will produce cryptic failures.
if [ -z "$BASH_VERSION" ]; then
    echo "Error: setup.sh must be run with bash, not sh." >&2
    echo "Run it as:  ./setup.sh  or  bash setup.sh" >&2
    # Sourced from zsh/sh: return, so the caller's shell keeps running.
    return 1 2>/dev/null || exit 1
fi

# Note: We intentionally omit set -euo pipefail. This is an interactive
# installer that handles errors via msg_error/msg_warning and ERRORS[].
# set -e would abort mid-install on expected failures (missing optional files,
# user declining prompts); -u would break the BASH_VERSION guard above; and
# -o pipefail would kill grep|wc pipelines that legitimately match zero lines.

# Get the SprintBias source directory (where this script lives)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SPRINTBIAS_SOURCE_DIR="$SCRIPT_DIR"

# ============================================================================
# MESSAGE SYSTEM - Consistent, color-coded output
# ============================================================================

# Colors (disabled if not a terminal)
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    NC='\033[0m' # No Color
else
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' BOLD='' NC=''
fi

# Track errors for final summary
ERRORS=()
WARNINGS=()

# Message functions
msg_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

msg_success() {
    echo -e "${GREEN}✓${NC} $1"
}

msg_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
    WARNINGS+=("$1")
}

msg_error() {
    echo -e "${RED}✗${NC} $1"
    ERRORS+=("$1")
}

msg_step() {
    echo -e "  ${CYAN}→${NC} $1"
}

msg_header() {
    echo ""
    echo -e "${BOLD}$1${NC}"
}

# Safe file copy with error handling
# Usage: safe_copy "source" "dest" "description"
safe_copy() {
    local src="$1"
    local dest="$2"
    local desc="${3:-$(basename "$src")}"

    if [ ! -f "$src" ]; then
        msg_warning "Source not found: $desc"
        return 1
    fi

    # Check if destination exists and is writable
    if [ -f "$dest" ] && [ ! -w "$dest" ]; then
        msg_error "Cannot write to $dest (permission denied)"
        msg_step "Fix with: chmod u+w \"$dest\""
        return 1
    fi

    # Check if destination directory is writable
    local dest_dir=.
    case "$dest" in */*) dest_dir="${dest%/*}" ;; esac
    if [ ! -w "$dest_dir" ]; then
        msg_error "Cannot write to directory $dest_dir (permission denied)"
        return 1
    fi

    # Write a temp file beside dest, then rename it into place: a running bash
    # keeps reading the old file's inode (a live `work` run never resumes in
    # the new bytes), and each file lands whole or not at all. mktemp makes
    # 0600, so set the install mode first; a symlinked dest becomes a file.
    if [ -d "$dest" ]; then
        msg_error "Cannot copy $desc: $dest is a folder"
        return 1
    fi
    local tmp mode=644
    case "$dest" in *.sh|*.py) mode=755 ;; esac
    [ -x "$src" ] && mode=755
    if tmp="$(mktemp "$dest.XXXXXX" 2>/dev/null)"; then
        if cp "$src" "$tmp" 2>/dev/null && chmod "$mode" "$tmp" 2>/dev/null \
           && mv -f "$tmp" "$dest" 2>/dev/null; then
            msg_step "Copied $desc"
            return 0
        fi
        rm -f "$tmp"
    fi
    msg_error "Failed to copy $desc"
    return 1
}

# Safe directory creation
# Usage: safe_mkdir "path"
safe_mkdir() {
    local dir="$1"
    if [ -d "$dir" ]; then
        return 0
    fi

    if mkdir -p "$dir" 2>/dev/null; then
        msg_step "Created: $dir"
        return 0
    else
        msg_error "Failed to create directory: $dir"
        return 1
    fi
}

# Read current version from source (the warning prints below the guard)
_sb_version_missing=false
if [ -f "$SPRINTBIAS_SOURCE_DIR/src/VERSION" ]; then
    CURRENT_VERSION=$(cat "$SPRINTBIAS_SOURCE_DIR/src/VERSION")
else
    CURRENT_VERSION="1.0.0"
    _sb_version_missing=true
fi

# ============================================================================
# FUNCTION DEFINITIONS — everything above the guard below only defines.
# ============================================================================

# is_sprintbias_source DIR — true when DIR is, or sits inside, the SprintBias
# source repo: the folder this setup.sh lives in, or any checkout shaped like it
# (release.sh, or ship.sh in an older checkout, beside src/VERSION and
# src/docs/sprintbias/). A hand run there would overwrite src/ or the repo's
# own work with the shipped copy, so the installer refuses it; the one
# exception is release.sh, which installs src/ here through sb_release_install.
# Sets SB_SOURCE_ROOT to the repo found.
is_sprintbias_source() {
    local dir="$1" real src
    real="$(cd "$dir" 2>/dev/null && pwd -P)" || return 1
    src="$(cd "$SPRINTBIAS_SOURCE_DIR" 2>/dev/null && pwd -P)"
    while [ -n "$real" ]; do
        SB_SOURCE_ROOT="$real"
        [ -n "$src" ] && [ "$real" = "$src" ] && return 0
        { [ -f "$real/release.sh" ] || [ -f "$real/ship.sh" ]; } && [ -f "$real/src/VERSION" ] && [ -d "$real/src/docs/sprintbias" ] && return 0
        [ "$real" = "/" ] && break
        real="$(dirname "$real")"
    done
    SB_SOURCE_ROOT=""
    return 1
}

# sb_src_skip REL — 0 when the src/ path REL is never a plain install copy:
# src/'s metadata (VERSION, .gitignore.template, .release-manifest), the AI pointers setup.sh
# writes (CLAUDE.md, AGENTS.md), .github/ (installed after the walk, with sync
# on) and Python bytecode, which is generated and embeds the path and brand it
# was compiled from (stale bytecode once carried a retired framework path into
# every install).
sb_src_skip() {
    case "$1" in
        VERSION|.gitignore.template|.release-manifest|CLAUDE.md|AGENTS.md|.github/*) return 0 ;;
        *__pycache__/*|*.pyc|*.pyo|*.DS_Store) return 0 ;;
    esac
    return 1
}

# ── Release install: the one way the source repo installs itself ─────
# The SprintBias source repo runs SprintBias as an installed project does:
# docs/sprintbias/ and the root shipped files are its installed copy, and all
# editing happens in src/. release.sh, after its gates, calls
# sb_release_install, the one entry that installs src/ here; a hand-run
# ./setup.sh still refuses this repo (is_sprintbias_source). It lays down the
# framework files an install copies and nothing else: the repo's own work,
# settings, counters and dev instruction files stay as they are, and no
# pointer block is written. Each function runs from the repo root.

# The record of the last release install: one "cksum size path" line per file.
SB_RELEASE_RECORD="docs/sprintbias.installed"

# sb_release_files DIR — the files a release install lays down, one path per
# line relative to DIR (src/, or the repo for its installed copy): every file
# under DIR/docs/sprintbias/, then each other file an install copies from
# src/ (the launcher, the manual, GETSTARTED.md, the .TEMPLATE-* files), by
# src/'s names. Leaves out sb_src_skip, .gitkeep placeholders and tmp/.
sb_release_files() {
    local dir="$1" rel
    {
        ( cd "$dir" 2>/dev/null && find docs/sprintbias -type f 2>/dev/null )
        ( cd "$SPRINTBIAS_SOURCE_DIR/src" 2>/dev/null && find . -type f ! -path './docs/sprintbias/*' 2>/dev/null )
    } | while IFS= read -r rel; do
        rel="${rel#./}"
        sb_src_skip "$rel" && continue
        case "$rel" in .gitkeep|*/.gitkeep|tmp/*|*/tmp/*) continue ;; esac
        printf '%s\n' "$rel"
    done | LC_ALL=C sort -u
}

# sb_release_sums — "cksum size path" for each installed release file, the
# record's format; a file that is gone reads "missing - path".
sb_release_sums() {
    local rel
    sb_release_files . | while IFS= read -r rel; do
        if [ -f "$rel" ]; then cksum "$rel"; else printf 'missing - %s\n' "$rel"; fi
    done
}

# ── Release manifest: other projects get released code only ──────────
# release.sh writes src/.release-manifest, one "cksum size path" line per file
# under src/ (the manifest itself, bytecode, .DS_Store and tmp/ left out).
# A run of setup.sh into a project installs only when src/ still matches it.
SB_RELEASE_MANIFEST_HEAD="# SprintBias release manifest: cksum size path of each src/ file"

# sb_manifest_sums [SRC] — the manifest's lines for SRC (default: this
# setup.sh's src/), sorted by path.
sb_manifest_sums() {
    local src="${1:-$SPRINTBIAS_SOURCE_DIR/src}"
    ( cd "$src" 2>/dev/null || exit 1
      find . -type f ! -name .release-manifest ! -name .DS_Store ! -name '*.pyc' ! -name '*.pyo' \
          ! -path '*/__pycache__/*' ! -path './docs/sprintbias/tmp/*' 2>/dev/null \
          | sed 's|^\./||' | LC_ALL=C sort | while IFS= read -r p; do cksum "$p"; done )
}

# sb_manifest_write [SRC] — record SRC's files as released.
sb_manifest_write() {
    local src="${1:-$SPRINTBIAS_SOURCE_DIR/src}" sums
    sums="$(sb_manifest_sums "$src")" || return 1
    { printf '%s\n' "$SB_RELEASE_MANIFEST_HEAD"; printf '%s\n' "$sums"; } > "$src/.release-manifest.tmp" \
        && mv -f "$src/.release-manifest.tmp" "$src/.release-manifest"
}

# sb_manifest_released [SRC] — 0 when SRC matches its manifest. A missing
# manifest, or one that does not parse, reads as unreleased.
sb_manifest_released() {
    local src="${1:-$SPRINTBIAS_SOURCE_DIR/src}" m
    m="$src/.release-manifest"
    [ -f "$m" ] && [ "$(head -1 "$m")" = "$SB_RELEASE_MANIFEST_HEAD" ] || return 1
    tail -n +2 "$m" | grep -q . || return 1
    ! tail -n +2 "$m" | grep -qvE '^[0-9]+ [0-9]+ [^ ].*$' || return 1
    [ "$(tail -n +2 "$m")" = "$(sb_manifest_sums "$src")" ]
}

# sb_release_install — install this repo's src/ into the repo itself. Stages
# every file under docs/tmp/, checks the stage byte for byte against src/,
# then swaps it in: docs/sprintbias/ as one folder rename, each other file by
# its own rename, modes as src/ keeps them. A failure before the swap leaves
# the previous install whole; one after it is finished by a re-run. On a
# failure it prints one ✗ line naming the file and returns 1. Then the state
# file's VERSION takes src/VERSION (its counters only rise) and the record is
# rewritten. With nothing to replace it says so and installs nothing.
sb_release_install() {
    local root stage rel list dir prev gone="" n=0
    root="$(cd "$SPRINTBIAS_SOURCE_DIR" 2>/dev/null && pwd -P)" || return 1
    if ! is_sprintbias_source "$root" || [ "$SB_SOURCE_ROOT" != "$root" ]; then
        echo "✗ $root is not the SprintBias source repo; sb_release_install installs only there." >&2
        return 1
    fi
    cd "$root" || return 1
    list="$(sb_release_files src)"
    [ -n "$list" ] || { echo "✗ src/ holds no framework files; nothing was installed." >&2; return 1; }
    while IFS= read -r rel; do
        cmp -s "src/$rel" "$rel" || n=$((n + 1))
    done <<< "$list"
    n=$((n + $(sb_release_files . | LC_ALL=C comm -23 - <(printf '%s\n' "$list") | wc -l)))
    # A file the last release installed outside docs/sprintbias/ that src/ no longer ships.
    if [ -f "$SB_RELEASE_RECORD" ]; then
        while IFS= read -r rel; do
            case "$rel" in ''|docs/sprintbias/*) continue ;; esac
            printf '%s\n' "$list" | grep -qxF -- "$rel" && continue
            [ -f "$rel" ] && gone="$gone$rel"$'\n'
        done <<< "$(sed -n 's/^[^#][^ ]* [^ ]* //p' "$SB_RELEASE_RECORD")"
        [ -z "$gone" ] || n=$((n + $(printf '%s' "$gone" | wc -l)))
    fi
    if [ "$n" -eq 0 ]; then
        echo "  Nothing to install: the installed copy already matches src/."
    else
        stage="docs/tmp/release-install"
        rm -rf "$stage" 2>/dev/null
        mkdir -p "$stage/new" 2>/dev/null || { echo "✗ Could not make $stage; nothing was installed." >&2; return 1; }
        while IFS= read -r rel; do
            dir="$stage/new"; case "$rel" in */*) dir="$stage/new/${rel%/*}" ;; esac
            mkdir -p "$dir" 2>/dev/null && cp -p "src/$rel" "$stage/new/$rel" 2>/dev/null \
                && cmp -s "src/$rel" "$stage/new/$rel" \
                || { rm -rf "$stage"; echo "✗ Could not copy src/$rel; nothing was installed." >&2; return 1; }
        done <<< "$list"
        while IFS= read -r rel; do
            case "$rel" in docs/sprintbias/*) dir=docs ;; */*) dir="${rel%/*}" ;; *) dir=. ;; esac
            mkdir -p "$dir" 2>/dev/null
            [ -w "$dir" ] || { rm -rf "$stage"; echo "✗ Could not install $rel: $dir is not writable; nothing was installed." >&2; return 1; }
        done <<< "$list"
        if [ -d docs/sprintbias ] && ! mv docs/sprintbias "$stage/old" 2>/dev/null; then
            rm -rf "$stage"; echo "✗ Could not move docs/sprintbias aside; nothing was installed." >&2; return 1
        fi
        if ! mv "$stage/new/docs/sprintbias" docs/sprintbias 2>/dev/null; then
            [ -d "$stage/old" ] && mv "$stage/old" docs/sprintbias 2>/dev/null
            rm -rf "$stage"; echo "✗ Could not install docs/sprintbias; nothing was installed." >&2; return 1
        fi
        while IFS= read -r rel; do
            case "$rel" in docs/sprintbias/*) continue ;; esac
            mv -f "$stage/new/$rel" "$rel" 2>/dev/null \
                || { echo "✗ Could not install $rel; re-run ./release.sh --no-bump to finish the install." >&2; return 1; }
        done <<< "$list"
        while IFS= read -r rel; do
            [ -n "$rel" ] || continue
            rm -f "$rel" 2>/dev/null && echo "  removed $rel (src/ no longer ships it)"
        done <<< "$gone"
        rm -rf "$stage"
        echo "  Installed $n file(s) from src/."
    fi
    if [ -f docs/sprintbias.state ]; then
        prev="$(sed -n 's/^VERSION=//p' docs/sprintbias.state | head -1)"
        [ "$prev" = "$CURRENT_VERSION" ] || sb_state_write docs/sprintbias.state "$CURRENT_VERSION" 0 0 0 \
            || { echo "✗ Could not write docs/sprintbias.state; re-run ./release.sh --no-bump to finish the install." >&2; return 1; }
    fi
    { printf '# What ./release.sh last installed from src/ (cksum, size, path). A release stops when one of these files changed here.\n'
      sb_release_sums; } > "$SB_RELEASE_RECORD.tmp" && mv -f "$SB_RELEASE_RECORD.tmp" "$SB_RELEASE_RECORD" \
        || { rm -f "$SB_RELEASE_RECORD.tmp"; echo "✗ Could not write $SB_RELEASE_RECORD; re-run ./release.sh --no-bump to finish the install." >&2; return 1; }
}

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

# Ensure task pipeline folders exist
ensure_task_folders() {
    safe_mkdir "docs/tasks/backlog"
    safe_mkdir "docs/tasks/next"
    safe_mkdir "docs/tasks/doing"
    safe_mkdir "docs/tasks/review"
    safe_mkdir "docs/tasks/done"
}

# The retired blocked/ folder: its tasks move to backlog/ (undefined or
# mis-filed work belongs there) and the empty folder goes. Run from the target.
retire_blocked_folder() {
    local _bf
    [ -d docs/tasks/blocked ] || return 0
    rm -f docs/tasks/blocked/.gitkeep docs/tasks/blocked/.DS_Store
    for _bf in docs/tasks/blocked/*; do
        [ -f "$_bf" ] || continue
        if [ -e "docs/tasks/backlog/${_bf##*/}" ]; then
            msg_warning "Left $_bf in place: docs/tasks/backlog/${_bf##*/} already exists"
            continue
        fi
        { git mv "$_bf" "docs/tasks/backlog/${_bf##*/}" 2>/dev/null || mv "$_bf" "docs/tasks/backlog/${_bf##*/}"; } \
            && msg_step "Moved $_bf to docs/tasks/backlog/ (blocked/ is retired)"
    done
    rmdir docs/tasks/blocked 2>/dev/null || true
}

# ----------------------------------------------------------------------------
# Prior-docs overlay helpers (5DayDocs leftover cleanup)
# ----------------------------------------------------------------------------
# Installing SprintBias into a project that already has 5DayDocs leaves the old
# launcher, framework tree, undotted templates, and an un-seeded DOC_STATE
# (TASK_ID 0 next to existing tasks). The block between the SENTINEL lines is
# extracted by docs/tests/test-setup-detection.sh. Pure helpers take strings;
# prune_* / drop_* touch paths and are driven in a temp dir by the same test.
# >>> SprintBias legacy-docs overlay helpers (unit-tested) >>>

int_max() {
    local m=0 n
    for n in "$@"; do
        [[ "$n" =~ ^[0-9]+$ ]] || n=0
        (( 10#$n > m )) && m=$((10#$n))
    done
    printf '%s' "$m"
}

# parse_state_counter CONTENT KEY -> integer (0 if missing/invalid)
parse_state_counter() {
    local content="$1" key="$2" n
    n=$(printf '%s\n' "$content" \
        | grep "^\*\*${key}\*\*:" \
        | head -n1 \
        | sed 's/.*:[[:space:]]*//' \
        | grep -o '^[0-9]*')
    [[ "$n" =~ ^[0-9]+$ ]] && printf '%s' "$n" || printf '0'
}

# parse_kv_counter CONTENT KEY -> integer from a "KEY=N" line (0 if missing/invalid)
parse_kv_counter() {
    local n
    n=$(printf '%s\n' "$1" | grep "^${2}=" | head -n1 | sed 's/^[^=]*=//' | grep -o '^[0-9]*')
    [[ "$n" =~ ^[0-9]+$ ]] && printf '%s' "$n" || printf '0'
}

# seed_kind_id CONTENT KIND -> max of sprint_KIND_ID, 5DAY_KIND_ID (older
# markdown state files) and KIND_ID= (docs/sprintbias.state)
seed_kind_id() {
    local content="$1" kind="$2"
    int_max "$(parse_state_counter "$content" "sprint_${kind}_ID")" \
            "$(parse_state_counter "$content" "5DAY_${kind}_ID")" \
            "$(parse_kv_counter "$content" "${kind}_ID")"
}

# highest_numeric_prefix PATH... -> max leading N from names like N-slug.md
highest_numeric_prefix() {
    local disk=0 f base n
    for f in "$@"; do
        [ -n "$f" ] || continue
        base="${f##*/}"
        n="${base%%-*}"
        [[ "$n" =~ ^[0-9]+$ ]] && (( 10#$n > disk )) && disk=$((10#$n))
    done
    printf '%s' "$disk"
}

# True when CONTENT is a version of OUR manual, across its whole brand lineage
# (5DayDocs → sprint.md → SprintBias), rather than a host project's own docs.
# Recognized three ways: the H1 title of any brand era; the old 5day.sh body
# signatures; or the guiding-principles fingerprint that only our manual carries.
# The caller (drop_legacy_docs_manual) acts on this ONLY for an UNMARKED file — a
# marked copy is a tracked version of ours and is upgraded in place, never dropped
# (so our own current manual, which carries the fingerprint, is safe on re-runs).
legacy_docs_manual_content() {
    local c="$1" first
    first=$(printf '%s\n' "$c" | head -n1)
    case "$first" in
        '# 5DayDocs'|'# sprint.md'|'# SprintBias') return 0 ;;
    esac
    case "$c" in
        *5day.sh*)
            case "$c" in
                *docs/5day*|*5DAY_TASK_ID*|*"Using the 5day.sh"*) return 0 ;;
            esac
            ;;
    esac
    # Guiding-principles fingerprint — unmistakably our manual, any brand era.
    case "$c" in
        *"Lean into agent bias"*"Minimize context cost"*) return 0 ;;
        *"Minimize context cost"*"Lean into agent bias"*) return 0 ;;
    esac
    return 1
}

# True when CONTENT is a version of OUR GETSTARTED.md, across its brand lineage
# (5DayDocs → sprint.md → SprintBias), rather than a host project's own file. Our
# onboarding doc has always led with "# Getting Started with <brand>", a strong,
# low-false-positive signal. Only ever consulted for an UNMARKED file (a marked
# copy is recognized by classify_target and upgraded in place).
legacy_getstarted_content() {
    local first
    first=$(printf '%s\n' "$1" | head -n1)
    case "$first" in
        '# Getting Started with 5DayDocs'|'# Getting Started with sprint.md'|'# Getting Started with SprintBias') return 0 ;;
    esac
    return 1
}

# Rewrite leftover brand/paths in a README body. Reads stdin, writes stdout.
rewrite_legacy_docs_readme() {
    if [ $# -gt 0 ]; then
        printf '%s' "$1" | rewrite_legacy_docs_readme
        return
    fi
    sed -E \
        -e 's|https://github.com/jnun/5daydocs|https://sprintbias.com|g' \
        -e 's|\[5DayDocs\]|[SprintBias]|g' \
        -e 's|5DayDocs|SprintBias|g' \
        -e 's|docs/5day/|docs/sprintbias/|g' \
        -e 's|docs/5day|docs/sprintbias|g' \
        -e 's|\./5day\.sh|./sprint.sh|g' \
        -e 's|5day\.sh|sprint.sh|g'
}

_overlay_note() {
    if declare -F msg_step >/dev/null 2>&1; then
        msg_step "$1"
    fi
}

_legacy_rm() {
    local p="$1"
    if [ ! -e "$p" ] && [ ! -L "$p" ]; then
        return 1
    fi
    # git rm first so the index drops tracked leftovers; always finish with
    # rm -rf so empty untracked subdirs (docs/5day/scripts, …) do not remain.
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git rm -rf -- "$p" >/dev/null 2>&1 || true
    fi
    rm -rf "$p" 2>/dev/null || true
    if [ -e "$p" ] || [ -L "$p" ]; then
        return 1
    fi
    return 0
}

# Remove leftover launcher / framework tree / undotted templates / old STATE.md.
# Sets _legacy_pruned to the number of paths removed.
prune_legacy_docs_leftovers() {
    local p dotted
    _legacy_pruned=0
    if _legacy_rm 5day.sh; then
        _overlay_note "Removed leftover 5day.sh"
        _legacy_pruned=$((_legacy_pruned + 1))
    fi
    if [ -d docs/5day ]; then
        if _legacy_rm docs/5day; then
            _overlay_note "Removed leftover docs/5day/"
            _legacy_pruned=$((_legacy_pruned + 1))
        fi
    fi
    if [ -f docs/STATE.md ] \
       && grep -qE '\*\*(sprint|5DAY)_(TASK_ID|BUG_ID|PLAN_ID|EPIC_ID|VERSION)\*\*:' docs/STATE.md 2>/dev/null; then
        if _legacy_rm docs/STATE.md; then
            _overlay_note "Removed leftover docs/STATE.md (IDs already seeded)"
            _legacy_pruned=$((_legacy_pruned + 1))
        fi
    fi
    for p in \
        docs/tasks/TEMPLATE-task.md \
        docs/features/TEMPLATE-feature.md \
        docs/bugs/TEMPLATE-bug.md \
        docs/ideas/TEMPLATE-idea.md \
        docs/tests/TEMPLATE-test.md
    do
        dotted="$(dirname "$p")/.$(basename "$p")"
        if [ -f "$p" ] && [ -f "$dotted" ]; then
            if _legacy_rm "$p"; then
                _overlay_note "Removed leftover $p (dotted template kept)"
                _legacy_pruned=$((_legacy_pruned + 1))
            fi
        fi
    done
}

# If DOCUMENTATION.md is an UNMARKED version of our own manual (any brand era),
# remove it so the current manual reinstalls as DOCUMENTATION.md instead of
# retargeting to SPRINTDOCUMENTATION.md. A marked copy is never dropped here — it
# carries our version stamp, so install_owned_doc upgrades it in place. The marker
# guard also protects our own current manual (it matches the fingerprint) on
# re-runs. What survives both is a DOCUMENTATION.md the user genuinely wrote.
drop_legacy_docs_manual() {
    [ -f DOCUMENTATION.md ] || return 1
    [ -n "$(sprint_marker_version "$(cat DOCUMENTATION.md)")" ] && return 1
    if legacy_docs_manual_content "$(cat DOCUMENTATION.md)"; then
        # Remove it silently; install_owned_doc reports the replacement when it
        # writes the current manual into the now-empty slot.
        _legacy_rm DOCUMENTATION.md && return 0
    fi
    return 1
}
# <<< SprintBias legacy-docs overlay helpers <<<

_seed_from_state_file() {
    local content="$1"
    SEED_TASK_ID=$(int_max "$SEED_TASK_ID" "$(seed_kind_id "$content" TASK)")
    SEED_BUG_ID=$(int_max "$SEED_BUG_ID" "$(seed_kind_id "$content" BUG)")
    SEED_PLAN_ID=$(int_max "$SEED_PLAN_ID" "$(seed_kind_id "$content" PLAN)" \
        "$(parse_state_counter "$content" sprint_EPIC_ID)")
}

# >>> SprintBias project-files migration (unit-tested) >>>
# A project's own files live beside the framework folder, never inside it:
# docs/sprintbias.state (ids + version), docs/sprintbias.conf (team settings
# over docs/sprintbias/default.conf) and
# docs/sprintbias.local.conf (personal, gitignored). Every step checks its
# result; sb_fail stops the update with the cause and the fix. Re-running
# setup.sh after a stop finishes the job.

# sb_fail MESSAGE — stop the update loudly.
sb_fail() {
    echo "" >&2
    echo "✗ Update stopped: $1" >&2
    echo "  Fix the cause above, then re-run ./setup.sh; it picks up where it stopped." >&2
    exit 1
}

# sb_state_write FILE VERSION TASK BUG PLAN — create or update the state file:
# VERSION takes the new value; a counter only rises (max of the line and the
# given id); every other line stays. Returns 1 when the file cannot be written.
sb_state_write() {
    local file="$1" tmp
    [ -f "$file" ] || printf '# SprintBias project state: scripts keep these counters; the next id is the counter + 1.\n' > "$file" || return 1
    tmp="$(_sb_mktemp "$file")" || return 1
    if awk -v ver="$2" -v t="$3" -v b="$4" -v p="$5" '
        function lift(key, n,   v) { v = $0; sub(/^[^=]*=/, "", v); v = v + 0; print key "=" ((n + 0 > v) ? n + 0 : v) }
        /^VERSION=/ && !sv { sv = 1; print "VERSION=" ver; next }
        /^TASK_ID=/ && !st { st = 1; lift("TASK_ID", t); next }
        /^BUG_ID=/  && !sb { sb = 1; lift("BUG_ID", b); next }
        /^PLAN_ID=/ && !sp { sp = 1; lift("PLAN_ID", p); next }
        { print }
        END {
            if (!sv) print "VERSION=" ver
            if (!st) print "TASK_ID=" t + 0
            if (!sb) print "BUG_ID=" b + 0
            if (!sp) print "PLAN_ID=" p + 0
        }' "$file" > "$tmp" && mv -f "$tmp" "$file"; then
        return 0
    fi
    rm -f "$tmp"
    return 1
}

# sb_state_extra_keys CONTENT -> "X_ID=N" for every **sprint_X_ID**: N line an
# older state file holds beyond TASK, BUG, PLAN and EPIC (folded into PLAN).
sb_state_extra_keys() {
    printf '%s\n' "$1" | sed -n 's/^\*\*sprint_\([A-Z][A-Z_]*\)_ID\*\*:[[:space:]]*\([0-9][0-9]*\).*/\1_ID=\2/p' \
        | grep -vE '^(TASK|BUG|PLAN|EPIC)_ID=' || true
}

# <<< SprintBias project-files migration <<<

# ----------------------------------------------------------------------------
# Detection markers + pure decision helpers
# ----------------------------------------------------------------------------
#
# setup.sh writes into other people's projects, so "did WE already install
# this?" must never be answered by an incidental substring (a stray path, a
# comment, an unrelated tool that happens to mention "SprintBias" or
# "DOCUMENTATION.md"). A wrong "yes" silently skips real work; a wrong "no"
# risks duplicating content. Each update path therefore matches a distinctive
# fragment of the exact text we write — an unambiguous "this is ours" marker —
# not a bare filename.
#
# These markers are substrings of the pointers/headers written elsewhere in
# this file. If you change a pointer's wording, keep its marker a substring of
# the new text.
#
# The block between the SENTINEL lines below is pure (no file I/O, no state) and
# is extracted verbatim by docs/tests/test-setup-detection.sh so the helpers can
# be unit-tested without running the installer. Keep it self-contained.
# >>> SprintBias detection helpers (unit-tested) >>>
SPRINT_README_MARKER='managed by [SprintBias]'                               # in readme_block
SPRINT_README_MARKER_LEGACY='managed by [sprint.md]'                         # pre-rebrand pointer
SPRINT_AI_MARKER='manages its work with SprintBias'                     # in every AI pointer (pointer_block)
SPRINT_GITIGNORE_MARKER='# === SprintBias Recommended Entries ==='            # header written into .gitignore
SPRINT_GITIGNORE_MARKER_LEGACY='# === sprint.md Recommended Entries ==='     # pre-rebrand header

# already_ours MARKER CONTENT
# True (0) when CONTENT contains the fixed-string MARKER — i.e. text we wrote
# on a prior install. Pure: decides on the string passed in, does no file I/O,
# and uses a glob (not a regex) so marker characters are matched literally.
already_ours() {
    local marker="$1" content="$2"
    case "$content" in
        *"$marker"*) return 0 ;;
        *)           return 1 ;;
    esac
}

# already_ours_readme CONTENT — true when CONTENT has our current or legacy
# README pointer marker (pre-SprintBias installs used "managed by [sprint.md]";
# a 5DayDocs overlay used "managed by [5DayDocs]").
already_ours_readme() {
    already_ours "$SPRINT_README_MARKER" "$1" \
        || already_ours "$SPRINT_README_MARKER_LEGACY" "$1" \
        || already_ours 'managed by [5DayDocs]' "$1"
}

# gitignore_merge RECOMMENDED EXISTING
# Emit (stdout) the subset of the RECOMMENDED block whose entry lines are not
# already present in EXISTING, grouped into their original blank-line-delimited
# sections. A section whose entries are all duplicates is dropped along with
# its comment/header lines, so no orphaned headers appear. Empty output means
# "nothing new to add" — the idempotent case. Pure: a function of its two
# string arguments only, no file I/O, so it is unit-testable in isolation and
# separable from the interactive prompt flow that consumes its result.
gitignore_merge() {
    local recommended="$1" existing="$2"
    local filtered="" section_lines="" section_has_new=false line

    _flush_section() {
        if [ "$section_has_new" = true ] && [ -n "$section_lines" ]; then
            if [ -n "$filtered" ]; then
                filtered="${filtered}"$'\n'
            fi
            filtered="${filtered}${section_lines}"
        fi
        section_lines=""
        section_has_new=false
    }

    while IFS= read -r line; do
        if [[ "$line" =~ ^[[:space:]]*$ ]]; then
            # Blank line = section boundary
            _flush_section
        elif [[ "$line" =~ ^# ]]; then
            # Comment/header — keep in section, decide when we flush
            section_lines="${section_lines}${line}"$'\n'
        elif ! grep -qxF -- "$line" <<< "$existing" 2>/dev/null; then
            # New entry — this section will be emitted
            section_lines="${section_lines}${line}"$'\n'
            section_has_new=true
        fi
        # Duplicate entries are silently dropped
    done <<< "$recommended"
    _flush_section

    printf '%s' "$filtered"
}

# sprint_marker_version CONTENT
# Print the product version stamped in CONTENT (X.Y.Z), or empty if none.
# Recognizes current and legacy ownership markers:
#   Markdown   <!-- SprintBias vX.Y.Z -->   (current)
#              <!-- sprint.md vX.Y.Z -->    (legacy)
#   .gitignore # SprintBias vX.Y.Z         (current)
#              # sprint.md vX.Y.Z          (legacy)
# The presence of a version here is the ONLY signal that a file is ours — a bare
# product-name mention never matches. Pure: reads only its string argument.
sprint_marker_version() {
    printf '%s\n' "$1" \
        | grep -oE '(SprintBias|sprint\.md) v[0-9]+\.[0-9]+\.[0-9]+' \
        | head -n1 \
        | sed 's/^.*v//'
}

# ver_lt A B — true (0) when semver A is strictly older than B, else false.
# Numeric field compare (not string), so v0.0.9 < v0.0.10 sorts correctly.
# Pure: no file I/O.
ver_lt() {
    [ "$1" = "$2" ] && return 1
    [ "$(printf '%s\n%s\n' "$1" "$2" | sort -t. -k1,1n -k2,2n -k3,3n | head -n1)" = "$1" ]
}
# <<< SprintBias detection helpers <<<

# Strict yes/no prompt — loops until the user gives an unambiguous answer.
# Sets the variable named in $1 to "yes" or "no". $2 is the prompt text.
# On EOF (closed stdin, e.g. piped/CI install) defaults to "no" so we never
# mutate user files without an explicit yes, and never hang.
# prompt_yes_no VARNAME "Prompt text" [default]
# default is "yes" or "no" (defaults to "no"). Empty answer / EOF accepts it.
# Shows [Y/n] or [y/N] so Enter advances without typing.
prompt_yes_no() {
    local __varname="$1"
    local __prompt="$2"
    local __default="${3:-no}"
    local __answer
    local __hint
    case "$__default" in
        yes|y|Y) __default="yes"; __hint="[Y/n]" ;;
        *)       __default="no";  __hint="[y/N]" ;;
    esac
    while true; do
        echo "$__prompt $__hint"
        if ! read -r __answer; then
            echo "  (no input — defaulting to $__default)"
            printf -v "$__varname" "%s" "$__default"
            return 0
        fi
        case "$__answer" in
            "")
                printf -v "$__varname" "%s" "$__default"
                return 0
                ;;
            [Yy]|[Yy][Ee][Ss])  printf -v "$__varname" "yes"; return 0 ;;
            [Nn]|[Nn][Oo])      printf -v "$__varname" "no";  return 0 ;;
            *) echo "Please answer yes or no." ;;
        esac
    done
}

# Helper: check if a value is in an array
_in_list() {
    local needle="$1"; shift
    for item in "$@"; do
        [[ "$item" = "$needle" ]] && return 0
    done
    return 1
}

# ----------------------------------------------------------------------------
# Version-marked scaffold: classify, stamp, prepend, upgrade
# ----------------------------------------------------------------------------
# Every scaffold file we ship or prepend carries a version-stamped marker
# (<!-- SprintBias vX.Y.Z --> for Markdown, "# SprintBias vX.Y.Z" for .gitignore).
# That marker is the ONLY thing that authorizes an overwrite — a file with no
# marker is the user's, and we never clobber it. classify_target decides which
# of four states a path is in; the scaffold_* helpers act on that state and emit
# one outcome line each so a silent batch still reports what it did.
#
# The block between the SENTINEL lines below is extracted verbatim by
# docs/tests/test-setup-detection.sh and sourced alongside the detection helpers,
# so the conflict and manual-name decisions are tested as shipped code. These
# helpers touch files (unlike the detection block) — the test drives them in a
# temp directory with CURRENT_VERSION / MANUAL_FILE set and msg_* stubbed. Keep
# every function the installer's conflict UX depends on inside the fence.
# >>> SprintBias scaffold helpers (unit-tested) >>>

# classify_target TARGET -> echoes: absent | ours-current:VER | ours-old:VER | theirs
classify_target() {
    local target="$1" v
    if [ ! -f "$target" ]; then echo "absent"; return; fi
    v="$(sprint_marker_version "$(cat "$target" 2>/dev/null)")"
    if [ -z "$v" ]; then echo "theirs"; return; fi
    if ver_lt "$v" "$CURRENT_VERSION"; then echo "ours-old:$v"; else echo "ours-current:$v"; fi
}

# The Markdown pointer block we write into CLAUDE.md / AGENTS.md / dotfiles:
# the one source of the pointer text (src/ ships no copy of it).
# Points at $MANUAL_FILE, which is DOCUMENTATION.md unless the user already owns
# one, in which case our manual installs as SPRINTDOCUMENTATION.md.
pointer_block() {
    printf '<!-- SprintBias v%s -->\nThis project manages its work with SprintBias. Read `%s` before making any changes; it explains how tasks are planned, tracked, and worked with `./sprint.sh`.\n<!-- end SprintBias -->' \
        "$CURRENT_VERSION" "$MANUAL_FILE"
}

# The Markdown pointer block we write into the user's README.md. Same versioned
# marker as pointer_block, different wording — a README speaks to readers, not
# to agents. Keeps the "managed by [SprintBias]" text so a pre-marker install is
# still recognized by already_ours_readme.
readme_block() {
    printf '<!-- SprintBias v%s -->\n> **Project documentation** → see [`%s`](%s) (managed by [SprintBias](https://sprintbias.com))\n<!-- end SprintBias -->' \
        "$CURRENT_VERSION" "$MANUAL_FILE" "$MANUAL_FILE"
}

# _sb_mktemp TARGET [MODE] — print a temp file beside TARGET for a write-then-
# rename. mktemp makes 0600, so it takes MODE, or else TARGET's own mode
# (0644 when TARGET is new): a rename never narrows who can read the file.
_sb_mktemp() {
    local target="$1" mode="${2:-}" tmp
    tmp="$(mktemp "${target}.XXXXXX")" || return 1
    if [ -z "$mode" ] && [ -f "$target" ]; then
        cp -p "$target" "$tmp" 2>/dev/null || chmod 644 "$tmp"
    else
        chmod "${mode:-644}" "$tmp"
    fi
    printf '%s\n' "$tmp"
}

# _copy_stamped SRC TARGET — copy SRC to TARGET, normalizing its marker line to
# the current version (atomic via temp file). Rewrites both current SprintBias
# and legacy sprint.md version stamps to the new form.
_copy_stamped() {
    local src="$1" target="$2" tmp
    [ -f "$src" ] || { msg_error "Source missing: $src"; return 1; }
    tmp="$(_sb_mktemp "$target" 644)" || return 1
    if sed -E "s#(SprintBias|sprint\\.md) v[0-9][0-9A-Za-z.]*#SprintBias v${CURRENT_VERSION}#g" "$src" > "$tmp" 2>/dev/null \
       && mv -f "$tmp" "$target"; then
        return 0
    fi
    rm -f "$tmp"; return 1
}

# _prepend_md_block TARGET BLOCK — put BLOCK above TARGET's existing body.
_prepend_md_block() {
    local target="$1" block="$2" tmp
    tmp="$(_sb_mktemp "$target")" || return 1
    if { printf '%s\n\n' "$block"; cat "$target"; } > "$tmp" 2>/dev/null \
       && mv -f "$tmp" "$target"; then
        return 0
    fi
    rm -f "$tmp"; return 1
}

# _replace_md_block TARGET BLOCK — swap our existing (older) block for BLOCK,
# leaving the user's body untouched. Matches current SprintBias and legacy
# sprint.md ownership blocks.
_replace_md_block() {
    local target="$1" block="$2" tmp
    tmp="$(_sb_mktemp "$target")" || return 1
    if { printf '%s\n' "$block"; awk '
        BEGIN{drop=0}
        /<!-- (SprintBias|sprint\.md) v/ {drop=1; next}
        drop==1 && /<!-- end (SprintBias|sprint\.md) -->/ {drop=0; next}
        drop==0 {print}
    ' "$target"; } > "$tmp" 2>/dev/null && mv -f "$tmp" "$target"; then
        return 0
    fi
    rm -f "$tmp"; return 1
}

# _replace_readme_pointer TARGET BLOCK — upgrade a legacy README pointer (a bare
# single line, written before we stamped markers) to the marked BLOCK. Drops the
# old pointer line and the blank lines it left behind at the top, keeping the
# user's body. _replace_md_block can't do this: there is no marker to match.
_replace_readme_pointer() {
    local target="$1" block="$2" tmp body
    body="$(awk '
        seen==0 && /managed by \[(SprintBias|sprint\.md|5DayDocs)\]/ {next}
        seen==0 && /^[[:space:]]*$/ {next}
        {seen=1; print}
    ' "$target" 2>/dev/null)"
    tmp="$(_sb_mktemp "$target")" || return 1
    if { printf '%s\n' "$block"; if [ -n "$body" ]; then printf '\n%s\n' "$body"; fi; } > "$tmp" 2>/dev/null \
       && mv -f "$tmp" "$target"; then
        return 0
    fi
    rm -f "$tmp"; return 1
}

# install_owned_doc SRC TARGET NAME [REPLACED_REASON] — a whole document that is
# entirely ours (GETSTARTED.md, the manual). Create when absent, upgrade when our
# marker is older, skip a user's own file (never clobber). REPLACED_REASON, when
# set, means the target was just removed by a caller (auto-replace of an old
# lineage manual, or the user's Replace choice) so the "absent" write is really a
# replacement — report it as such instead of a misleading "created".
install_owned_doc() {
    local src="$1" target="$2" name="$3" replaced="${4:-}" lineage_fn="${5:-}" cls
    cls="$(classify_target "$target")"
    case "$cls" in
        absent)
            if _copy_stamped "$src" "$target"; then
                if [ -n "$replaced" ]; then msg_success "$name replaced ($replaced)"; else msg_success "$name created"; fi
                ((FILES_COPIED++))
            else msg_error "Failed to write $name"; fi ;;
        ours-current:*) msg_step "$name up to date (v${cls#ours-current:})" ;;
        ours-old:*)
            if _copy_stamped "$src" "$target"; then msg_success "$name upgraded (${cls#ours-old:} → $CURRENT_VERSION)"; else msg_error "Failed to upgrade $name"; fi ;;
        theirs)
            # An UNMARKED file may still be an old version of ours (pre-marker era).
            # If a lineage recognizer confirms it, replace it with the current
            # version; otherwise it is the user's own file — never clobber it.
            if [ -n "$lineage_fn" ] && "$lineage_fn" "$(cat "$target" 2>/dev/null)"; then
                if _copy_stamped "$src" "$target"; then msg_success "$name replaced (was an old SprintBias-lineage file)"; ((FILES_COPIED++)); else msg_error "Failed to replace $name"; fi
            else
                msg_step "Skipped $name (yours left in place)"
            fi ;;
    esac
}

# scaffold_pointer TARGET NAME — an AI pointer file (CLAUDE.md / AGENTS.md).
# Handles create/upgrade/no-op silently; defers a user-owned file to CONFLICTS
# so the batch never prepends-then-unwinds ahead of a possible Overwrite under
# More options. Default path silent-prepends after the batch.
scaffold_pointer() {
    local target="$1" name="$2" block cls
    block="$(pointer_block)"
    cls="$(classify_target "$target")"
    case "$cls" in
        absent)
            if printf '%s\n' "$block" > "$target" 2>/dev/null; then msg_success "$name created"; ((FILES_COPIED++)); else msg_error "Failed to write $name"; fi ;;
        ours-current:*) msg_step "$name up to date (v${cls#ours-current:})" ;;
        ours-old:*)
            if _replace_md_block "$target" "$block"; then msg_success "$name upgraded (${cls#ours-old:} → $CURRENT_VERSION)"; else msg_error "Failed to upgrade $name"; fi ;;
        theirs)
            CONFLICTS+=("pointer|$target|$name")
            msg_step "$name exists (yours) — will prepend after batch (or choose under More options)"
            ;;
    esac
}

# scaffold_readme — the user's README.md. Same four states as scaffold_pointer,
# plus one ahead of them: a README carrying our pre-marker text pointer is ours
# even though classify_target sees no marker and calls it "theirs". That one is
# upgraded in place, so an old install gains the marker instead of a second
# pointer. Everything else follows the batch rules — create when absent, upgrade
# our older block, no-op at the current version, defer a user-owned README to
# CONFLICTS for the silent prepend (or Prepend/Overwrite under More options).
scaffold_readme() {
    local target="README.md" name="README.md" block cls
    block="$(readme_block)"
    cls="$(classify_target "$target")"
    if [ "$cls" = "theirs" ] && already_ours_readme "$(cat "$target" 2>/dev/null)"; then
        if _replace_readme_pointer "$target" "$block"; then
            msg_success "$name pointer upgraded (unversioned → $CURRENT_VERSION)"
        else
            msg_error "Failed to upgrade $name"
        fi
        return
    fi
    case "$cls" in
        absent)
            if printf '%s\n' "$block" > "$target" 2>/dev/null; then msg_success "$name created"; ((FILES_COPIED++)); else msg_error "Failed to write $name"; fi ;;
        ours-current:*) msg_step "$name up to date (v${cls#ours-current:})" ;;
        ours-old:*)
            if _replace_md_block "$target" "$block"; then msg_success "$name upgraded (${cls#ours-old:} → $CURRENT_VERSION)"; else msg_error "Failed to upgrade $name"; fi ;;
        theirs)
            CONFLICTS+=("readme|$target|$name")
            msg_step "$name exists (yours) — will prepend after batch (or choose under More options)"
            ;;
    esac
}

# --- .gitignore variants (hash-comment marker + per-line entry merge) --------
_gitignore_block_open()  { printf '# SprintBias v%s\n' "$CURRENT_VERSION"; }
_gitignore_block_close() { printf '# end SprintBias\n'; }

_write_gitignore_fresh() {
    { _gitignore_block_open; printf '%s\n' "$GITIGNORE_CONTENT"; _gitignore_block_close; } > .gitignore 2>/dev/null
}

_prepend_gitignore() {
    local existing filtered tmp
    existing="$(cat .gitignore 2>/dev/null)"
    filtered="$(gitignore_merge "$GITIGNORE_CONTENT" "$existing")"
    if [ -z "$filtered" ]; then msg_step ".gitignore already has all recommended entries"; return 0; fi
    tmp="$(_sb_mktemp .gitignore)" || return 1
    if { _gitignore_block_open; printf '%s\n' "$filtered"; _gitignore_block_close; printf '\n%s\n' "$existing"; } > "$tmp" 2>/dev/null \
       && mv -f "$tmp" .gitignore; then return 0; fi
    rm -f "$tmp"; return 1
}

_upgrade_gitignore() {
    local body filtered tmp
    # Drop current SprintBias or legacy sprint.md ownership blocks, keep body.
    body="$(awk 'BEGIN{d=0} /^# (SprintBias|sprint\.md) v/{d=1;next} d==1 && /^# end (SprintBias|sprint\.md)/{d=0;next} d==0{print}' .gitignore)"
    filtered="$(gitignore_merge "$GITIGNORE_CONTENT" "$body")"
    tmp="$(_sb_mktemp .gitignore)" || return 1
    if { _gitignore_block_open; printf '%s\n' "$filtered"; _gitignore_block_close; printf '\n%s\n' "$body"; } > "$tmp" 2>/dev/null \
       && mv -f "$tmp" .gitignore; then return 0; fi
    rm -f "$tmp"; return 1
}

scaffold_gitignore() {
    local cls
    cls="$(classify_target ".gitignore")"
    case "$cls" in
        absent)
            if _write_gitignore_fresh; then msg_success ".gitignore created"; else msg_error "Failed to write .gitignore"; fi ;;
        ours-current:*) msg_step ".gitignore up to date (v${cls#ours-current:})" ;;
        ours-old:*)
            if _upgrade_gitignore; then msg_success ".gitignore upgraded (${cls#ours-old:} → $CURRENT_VERSION)"; else msg_error "Failed to upgrade .gitignore"; fi ;;
        theirs)
            CONFLICTS+=("gitignore|.gitignore|.gitignore")
            msg_step ".gitignore exists (yours) — will prepend after batch (or choose under More options)"
            ;;
    esac
}

# apply_conflict KIND TARGET NAME ACTION — write one deferred conflict.
# ACTION is prepend | replace (overwrite). No "leave": skip More options to
# leave user files untouched beyond the silent default prepend.
apply_conflict() {
    local kind="$1" target="$2" name="$3" action="$4" block
    # Each pointer kind writes its own block — the README speaks to readers, the
    # AI files to agents. Same marker, different wording.
    case "$kind" in
        readme) block="$(readme_block)" ;;
        *)      block="$(pointer_block)" ;;
    esac
    case "$action" in
        replace)
            if [ "$kind" = "gitignore" ]; then
                _write_gitignore_fresh && msg_success "Overwrote $name with SprintBias entries" || msg_error "Failed to overwrite $name"
            else
                printf '%s\n' "$block" > "$target" 2>/dev/null \
                    && msg_success "Overwrote $name with SprintBias pointer" \
                    || msg_error "Failed to overwrite $name"
            fi ;;
        prepend|*)
            if [ "$kind" = "gitignore" ]; then
                _prepend_gitignore && msg_success "Prepended SprintBias entries to $name" || msg_error "Failed to prepend to $name"
            else
                _prepend_md_block "$target" "$block" && msg_success "Prepended SprintBias pointer to $name" || msg_error "Failed to prepend to $name"
            fi ;;
    esac
}

# resolve_conflict_interactive KIND TARGET NAME — binary override under
# "More options?" only. Enter = Prepend (parity with silent default);
# o = Overwrite (only deliberate keystroke that replaces a user-owned file).
resolve_conflict_interactive() {
    local kind="$1" target="$2" name="$3" ans
    echo ""
    echo "$name already exists and isn't ours:"
    echo "  [Enter]  Prepend   — keep your content, add our block above it"
    if [ "$kind" = "gitignore" ]; then
        echo "  o)       Overwrite — replace $name with SprintBias entries only"
    else
        echo "  o)       Overwrite — replace $name with our pointer only"
    fi
    printf "Choose [Enter=Prepend / o]: "
    read -r ans
    case "$ans" in
        o|O) apply_conflict "$kind" "$target" "$name" replace ;;
        *)   apply_conflict "$kind" "$target" "$name" prepend ;;
    esac
}

# resolve_manual_file — echo the filename our manual installs as. It is
# DOCUMENTATION.md unless the user already owns one we didn't write, in which
# case ours lands as SPRINTDOCUMENTATION.md and every pointer written this run
# targets that name. Decided once, up front, so all pointers agree.
resolve_manual_file() {
    if [ "$(classify_target "DOCUMENTATION.md")" = "theirs" ]; then
        echo "SPRINTDOCUMENTATION.md"
    else
        echo "DOCUMENTATION.md"
    fi
}

# apply_deferred_conflicts — the silent default path. Every user-owned file the
# scaffold_* helpers deferred sits in CONFLICTS as "kind|target|name"; this
# applies the safe default (prepend) to each. It is the branch almost every
# install takes (the one that skips More options), so it is a helper the test
# can drive directly rather than a loop buried in the main flow.
apply_deferred_conflicts() {
    local entry _ck _rest _ct _cn
    for entry in "${CONFLICTS[@]}"; do
        _ck="${entry%%|*}"; _rest="${entry#*|}"; _ct="${_rest%%|*}"; _cn="${_rest#*|}"
        apply_conflict "$_ck" "$_ct" "$_cn" prepend
    done
}
# <<< SprintBias scaffold helpers <<<

# >>> SprintBias GitHub files
# github_file_ours FILE — true when FILE is absent or is SprintBias's own: it
# names SprintBias or a name the product shipped under before (sprint.md,
# 5daydocs). Every shipped .github/ file names SprintBias, so no extra marker.
github_file_ours() {
    [ -f "$1" ] || return 0
    grep -qiE 'sprintbias|sprint\.md|5daydocs' "$1" 2>/dev/null
}

# github_pin — set GH_PIN, the ref the installed workflows call SprintBias at:
# v$CURRENT_VERSION when that tag is on GitHub, else main with one line saying
# so. A helper step: offline, no git or a slow network reads as no tag. Checked
# once per run.
GH_PIN=""
github_pin() {
    [ -n "$GH_PIN" ] && return 0
    if GIT_TERMINAL_PROMPT=0 GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=10 \
        git ls-remote --exit-code --tags https://github.com/jnun/sprintbias.git \
        "refs/tags/v$CURRENT_VERSION" >/dev/null 2>&1; then
        GH_PIN="v$CURRENT_VERSION"
    else
        GH_PIN="main"
        msg_step "Sync workflows call SprintBias @main: tag v$CURRENT_VERSION was not found on GitHub"
    fi
}

# install_github_files — copy src/.github into the project, file by file. A
# project's own file stays and is named; an unchanged one is left untouched.
# A workflow is written with its `uses:` pinned to GH_PIN (src/ holds @main).
# GH_CHANGED counts the files written, for the closing commit-and-push line.
GH_CHANGED=0
install_github_files() {
    local gf rel from rendered
    rendered="$(mktemp "${TMPDIR:-/tmp}/sb-gh.XXXXXX")" || return 0
    chmod 644 "$rendered" 2>/dev/null || true
    while IFS= read -r gf; do
        rel="${gf#"$SRC_DIR"/}"
        if ! github_file_ours "$rel"; then
            case "$rel" in
                .github/workflows/*) msg_warning "Kept $rel (your own): GitHub sync runs only once this file is SprintBias's; rename yours to turn sync on" ;;
                *) msg_step "Kept $rel (your own)" ;;
            esac
            continue
        fi
        from="$gf"
        case "$rel" in
            .github/workflows/*)
                github_pin
                sed "s#\(uses: jnun/sprintbias/[^@]*\)@main#\1@$GH_PIN#" "$gf" > "$rendered" && from="$rendered" ;;
        esac
        cmp -s "$from" "$rel" && continue
        safe_mkdir "$(dirname "$rel")"
        if safe_copy "$from" "$rel" "$rel"; then ((FILES_COPIED++)); ((GH_CHANGED++)); fi
    done < <(find "$SRC_DIR/.github" -type f)
    rm -f "$rendered"
}

# remove_github_sync — remove SprintBias's own sync workflows; name the
# project's own files of the same name, which stay.
remove_github_sync() {
    local wf
    for wf in ".github/workflows/sync-tasks-to-issues.yml" ".github/workflows/sync-status-to-label.yml"; do
        [ -f "$wf" ] || continue
        if ! github_file_ours "$wf"; then
            msg_step "Kept $wf (your own)"
        elif rm -f "$wf" 2>/dev/null; then
            msg_step "Removed $wf (sync is off)"
        else
            msg_warning "Could not remove $wf"
        fi
    done
}

# github_sync_on — true when sync is on: SprintBias's own
# sync-tasks-to-issues.yml is installed. The workflow is what GitHub runs, so
# it is the one switch; sync.sh checks it with the same grep.
github_sync_on() {
    [ -f .github/workflows/sync-tasks-to-issues.yml ] \
        && github_file_ours .github/workflows/sync-tasks-to-issues.yml
}
# <<< SprintBias GitHub files <<<

# >>> SprintBias legacy-submodule removal
# remove_legacy_submodules — delete a leftover 5daydocs submodule with git rm
# (rm without git), drop its .gitmodules entry, and drop .gitmodules once it
# lists no submodule. Sets _legacy_sub_removed to the count removed.
remove_legacy_submodules() {
    local p tmp re
    _legacy_sub_removed=0
    [ -f .gitmodules ] || return 0
    for p in submodules/5daydocs 5daydocs; do
        re="^[[:space:]]*path = ${p}[[:space:]]*$"
        grep -qE "$re" .gitmodules 2>/dev/null || continue
        git rm -q -f -- "$p" >/dev/null 2>&1 || rm -rf "$p"
        # git rm drops the entry itself; without git, the file is edited here.
        if [ -f .gitmodules ] && grep -qE "$re" .gitmodules 2>/dev/null \
           && tmp="$(mktemp .gitmodules.XXXXXX)"; then
            awk -v re="$re" '
                /^\[submodule/ { if (!hit) printf "%s", blk; blk = $0 "\n"; hit = 0; next }
                blk != ""       { blk = blk $0 "\n"; if ($0 ~ re) hit = 1; next }
                { print }
                END { if (!hit) printf "%s", blk }' .gitmodules > "$tmp" \
                && cat "$tmp" > .gitmodules
            rm -f "$tmp"
        fi
        _overlay_note "Removed leftover $p submodule"
        _legacy_sub_removed=$((_legacy_sub_removed + 1))
    done
    if [ -f .gitmodules ] && ! grep -q '^\[submodule' .gitmodules 2>/dev/null; then
        git rm -q -f -- .gitmodules >/dev/null 2>&1 || rm -f .gitmodules
        _overlay_note "Removed empty .gitmodules"
    fi
}
# <<< SprintBias legacy-submodule removal

# ── Project map → docs/project.md (the framework folder holds only the framework)
# >>> SprintBias project-map migration
migrate_project_map() {
    local old="docs/sprintbias/project.md" new="docs/project.md"
    [ -f "$old" ] || return 0
    if [ -e "$new" ] || [ -L "$new" ]; then
        msg_warning "Kept $new (the project map); $old is an older copy — compare and delete it"
    elif [ -L "$old" ]; then
        # a symlinked map: a relative target is re-based one folder up
        local t; t="$(readlink "$old")"
        case "$t" in /*) ;; *) t="sprintbias/$t" ;; esac
        if { git mv "$old" "$new" 2>/dev/null || mv "$old" "$new" 2>/dev/null; } \
           && ln -sfn "$t" "$new" 2>/dev/null; then
            msg_step "Moved $old → $new (the project map, still a link)"
        else
            msg_warning "Could not move $old to $new"
        fi
    elif git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
         && git ls-files --error-unmatch "$old" >/dev/null 2>&1 \
         && git mv "$old" "$new" 2>/dev/null; then
        msg_step "git mv $old → $new (the project map)"
    elif mv "$old" "$new" 2>/dev/null; then
        msg_step "Moved $old → $new (the project map)"
    else
        msg_warning "Could not move $old to $new"
    fi
}
# <<< SprintBias project-map migration

sb_statusline_on() {
    grep -qF "sprintbias/shell/statusline.sh" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json" 2>/dev/null \
        || grep -qF "sprintbias/shell/statusline.sh" "${GROK_HOME:-$HOME/.grok}/config.toml" 2>/dev/null
}
# Offerable: an AI tool's settings folder exists, python3 is here, the
# installed shell_ai.py has its install mode, and the line is not set up yet.
sb_statusline_offerable() {
    { [ -d "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" ] || [ -d "${GROK_HOME:-$HOME/.grok}" ]; } \
        && command -v python3 >/dev/null 2>&1 \
        && grep -qF '"install":' "$TARGET_PATH/docs/sprintbias/scripts/shell_ai.py" 2>/dev/null \
        && ! sb_statusline_on
}
# shell_ai.py keeps a status line the person already has and backs up each
# settings file before its first change.
sb_statusline_install() {
    python3 "$TARGET_PATH/docs/sprintbias/scripts/shell_ai.py" install "$TARGET_PATH/docs/sprintbias/shell" || true
    if sb_statusline_on; then
        msg_success "AI status line set up — restart your AI session to see it"
    else
        msg_step "AI status line not added — re-run ./setup.sh to add it later"
    fi
}
# A machine that has the line gets the framework's current statusline.sh and
# reply-done.sh on every run; its settings files stay as they are.
sb_statusline_refresh() {
    grep -qF '"refresh":' "$TARGET_PATH/docs/sprintbias/scripts/shell_ai.py" 2>/dev/null || return 0
    command -v python3 >/dev/null 2>&1 || return 0
    python3 "$TARGET_PATH/docs/sprintbias/scripts/shell_ai.py" refresh "$TARGET_PATH/docs/sprintbias/shell" || true
}
# A machine that ran the retired `shell install` keeps its prompt files. On
# the run that retires the project's copies, say they are the person's now,
# name the rc files that source them and the prompt files to delete, and name
# the status-line files in the same folder to keep. Reads only; changes nothing.
sb_shell_prompt_note() {
    local h="${HOME%/}" t="~" f files="" rcs=""
    local xdg="${XDG_CONFIG_HOME:-$h/.config}"; xdg="${xdg%/}"
    local zd="${ZDOTDIR:-$h}"; zd="${zd%/}"
    local dir="$xdg/sprintbias/shell"
    for f in prompt.zsh prompt.bash tmux.conf; do
        [ -f "$dir/$f" ] && files="${files:+$files, }$f"
    done
    [ -n "$files" ] || return 0
    for f in "$zd/.zshrc" "$h/.bashrc" "$h/.bash_profile" \
             "$h/.bash_login" "$h/.profile" "$h/.tmux.conf" \
             "$xdg/tmux/tmux.conf"; do
        grep -qxF "# >>> sprintbias shell >>>" "$f" 2>/dev/null && rcs="${rcs:+$rcs, }${f/#"$h"\//$t/}"
    done
    local keep="" it="them"
    for f in statusline.sh reply-done.sh; do
        [ -f "$dir/$f" ] && keep="${keep:+$keep, }$f"
    done
    [ "$keep" = "${keep%, *}" ] && it="it"
    dir="${dir/#"$h"\//$t/}"
    local drop="delete $files from $dir"
    [ -n "$rcs" ] && drop="delete the '# >>> sprintbias shell >>>' block in $rcs, then $drop"
    [ -n "$keep" ] && drop="$drop (keep $keep: your AI status line uses $it)"
    msg_info "Your shell prompt files are yours to keep. To drop them, $drop."
}

# ============================================================================
# SOURCED GUARD — `source setup.sh` stops here with every function defined and
# nothing installed. Everything below has side effects and runs only when
# setup.sh is executed.
# ============================================================================
# `return` succeeds only when sourced; executed or piped, it fails and we go on.
if (return 0 2>/dev/null); then
    return 0
fi

# If stdin is a pipe (e.g. `curl ... | bash setup.sh`), try to rebind it
# to the controlling tty so interactive prompts still work. If no tty is
# available (backgrounded process, Docker without -t, daemon, etc.) the
# exec silently fails — bash leaves fd 0 intact, we keep reading from
# the pipe, and prompt_yes_no's EOF fallback handles the empty case.
# File redirection (`bash setup.sh < answers.txt`) is untouched: regular
# files don't match `-p`, so scripted installs continue to work.
if [ -p /dev/stdin ]; then
    # Brace group + 2>/dev/null is required: `exec < /dev/tty 2>/dev/null`
    # parses as exec-with-two-redirects, and bash prints the failure of
    # the first redirect to the *original* fd 2 before the second redirect
    # is applied — the error message leaks. Wrapping in `{ ...; } 2>/dev/null`
    # gives the exec a temporary fd 2 pointing at /dev/null for the
    # duration of the group, so the failure (if any) is silenced. The exec
    # only modifies fd 0; the brace group's temporary fd 2 reverts after.
    # The terminal's own device (/dev/ttys003, /dev/pts/0) rather than the
    # /dev/tty alias: on macOS an fd from /dev/tty fails kqueue, and the
    # first-run handoff passes this stdin to a Bun-built AI CLI (claude),
    # which then crashes with "EINVAL: invalid argument, kqueue".
    _sb_tty="/dev/$(ps -o tty= -p $$ 2>/dev/null | tr -d ' ')"
    case "$_sb_tty" in /dev/|/dev/\?*) _sb_tty=/dev/tty ;; esac
    { exec < "$_sb_tty"; } 2>/dev/null || true
fi

if $_sb_version_missing; then
    echo "Warning: VERSION file not found, defaulting to 1.0.0"
fi

echo "================================================"
echo "  SprintBias - Project Documentation Setup"
echo "================================================"
echo "  Version: $CURRENT_VERSION"
echo ""

# --force (before or after the path) installs over a live work or ship run;
# --unreleased installs a src/ changed since its last release.
SB_FORCE=false
SB_UNRELEASED=false
_sb_args=()
for _sb_a in "$@"; do
    case "$_sb_a" in --force) SB_FORCE=true ;; --unreleased) SB_UNRELEASED=true ;; *) _sb_args+=("$_sb_a") ;; esac
done
set -- "${_sb_args[@]}"

# Target project path: $1, SPRINT_TARGET, or prompt (no answer installs nothing)
if [ -n "${1:-}" ]; then
    TARGET_PATH="$1"
elif [ -n "${SPRINT_TARGET:-}" ]; then
    TARGET_PATH="$SPRINT_TARGET"
else
    echo "Enter the path to your project where SprintBias should be installed"
    echo "(type . for the current directory):"
    TARGET_PATH=""
    read -r TARGET_PATH || TARGET_PATH=""
fi

# Expand tilde and resolve relative paths
TARGET_PATH="${TARGET_PATH/#\~/$HOME}"
if [ -z "$TARGET_PATH" ]; then
    msg_error "No path given — nothing installed"
    msg_step "Run it again with the project folder: ./setup.sh /path/to/project (or ./setup.sh . for here)"
    exit 1
fi

if [ ! -d "$TARGET_PATH" ]; then
    msg_error "Path does not exist: $TARGET_PATH"
    msg_step "Create the directory first, then run setup again"
    exit 1
fi

TARGET_PATH="$(cd "$TARGET_PATH" 2>/dev/null && pwd)" || {
    msg_error "Cannot access path: $TARGET_PATH"
    msg_step "Check that you have read permissions for this directory"
    exit 1
}

# A hand run never installs into the SprintBias source repo: it would write
# pointer blocks into the dev files and rewrite the repo's settings. Only
# release.sh installs there, through sb_release_install.
if is_sprintbias_source "$TARGET_PATH"; then
    if [ "$SB_SOURCE_ROOT" = "$(cd "$TARGET_PATH" && pwd -P)" ]; then
        msg_warning "$TARGET_PATH is the SprintBias source repo (it holds release.sh, src/VERSION and src/docs/sprintbias/, or it is where this setup.sh lives)."
    else
        msg_warning "$TARGET_PATH is inside the SprintBias source repo at $SB_SOURCE_ROOT (it holds release.sh, src/VERSION and src/docs/sprintbias/, or it is where this setup.sh lives)."
    fi
    msg_step "setup.sh installs into other projects only; nothing was written. Pass a project folder: ./setup.sh /path/to/project"
    exit 1
fi

# A new project has nothing to map yet: only dotfiles, a README, a LICENSE,
# or the CLAUDE.md / AGENTS.md this install points at the manual, before we
# install. It picks the first-run handoff at the end: start for a new
# project, profile (then start) for one with code.
# >>> SprintBias new-project detection (unit-tested) >>>
SB_NEW_PROJECT=true
if find "$TARGET_PATH" -mindepth 1 -maxdepth 1 ! -name '.*' ! -iname 'README*' ! -iname 'LICENSE*' \
        ! -name 'CLAUDE.md' ! -name 'AGENTS.md' 2>/dev/null | grep -q .; then
    SB_NEW_PROJECT=false
fi
# <<< SprintBias new-project detection <<<

echo ""
echo "Target directory: $TARGET_PATH"
echo ""

# Change to target directory
cd "$TARGET_PATH" || exit 1

# A live work or ship run reads the framework as it goes: wait for it before
# writing anything. The check is the one status uses, from the lib.sh this
# install ships (the target may have none, or an older one), in a subshell.
if ! $SB_FORCE && [ -f "$SPRINTBIAS_SOURCE_DIR/src/docs/sprintbias/lib.sh" ] \
   && read -r _sb_pid _sb_kind _sb_started _sb_scope <<< "$( . "$SPRINTBIAS_SOURCE_DIR/src/docs/sprintbias/lib.sh" >/dev/null 2>&1 && sprintbias_run_holder 2>/dev/null )" \
   && [ -n "${_sb_pid:-}" ]; then
    echo "✗ A $_sb_kind${_sb_scope:+ $_sb_scope} run (pid $_sb_pid, started $_sb_started) is live in this checkout." >&2
    echo "  Let it finish (or stop it: kill $_sb_pid), or rerun with ${SPRINTBIAS_SETUP_CMD:-./setup.sh} --force $TARGET_PATH." >&2
    exit 1
fi

# Other projects get released code only: src/ must match the manifest its
# last release wrote. A missing or unreadable manifest reads as unreleased.
# The path is shell-quoted (printf %q), so the named command pastes as is.
# A curl install (install.sh sets SPRINTBIAS_SETUP_CMD) has no release.sh: it
# names a released ref to install instead. A clone names a release tag to check
# out first (a user's clone, as GETSTARTED shows), then release.sh for a maintainer.
if ! $SB_UNRELEASED && ! sb_manifest_released; then
    _sb_path="$(printf '%q' "$TARGET_PATH")"
    if [ -n "${SPRINTBIAS_SETUP_CMD:-}" ]; then
        echo "✗ This ref's src/ has changes since its last release; nothing was written. Install a release: rerun the one-liner as is for the latest, or pin one with ${SPRINTBIAS_SETUP_CMD/| bash/| SPRINT_REF=<tag> bash} $_sb_path; or rerun with $SPRINTBIAS_SETUP_CMD --unreleased $_sb_path to install these changes anyway." >&2
    else
        _sb_src="$(printf '%q' "$SPRINTBIAS_SOURCE_DIR")"
        echo "✗ src/ has changes since its last release; nothing was written. Install a release: git -C $_sb_src checkout <tag> (git -C $_sb_src tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased $_sb_path to install them anyway." >&2
    fi
    exit 1
fi


# ============================================================================
# DETECT INSTALLATION STATE
# ============================================================================

INSTALLED_VERSION=""
UPDATE_MODE=false

# Check if SprintBias is already installed. Product version lives only in
# docs/sprintbias.state (VERSION=, written from src/VERSION); an install from
# before that file read it from docs/sprintbias/DOC_STATE.md. There is no
# migration-epoch ladder — layout cleanups below are path-presence only.
if [ -f "docs/sprintbias.state" ]; then
    INSTALLED_VERSION=$(grep '^VERSION=' docs/sprintbias.state 2>/dev/null | head -1 | sed 's/^VERSION=//' | tr -d '\r')
    [ -n "$INSTALLED_VERSION" ] || INSTALLED_VERSION="unknown"

    UPDATE_MODE=true
    echo "Existing SprintBias installation detected (version $INSTALLED_VERSION)"
    echo "This will update to version $CURRENT_VERSION"
    echo ""
elif [ -f "docs/sprintbias/DOC_STATE.md" ]; then
    INSTALLED_VERSION=$(grep '^\*\*sprint_VERSION\*\*:' docs/sprintbias/DOC_STATE.md 2>/dev/null | sed 's/.*:[[:space:]]*//' | head -1)
    [ -n "$INSTALLED_VERSION" ] || INSTALLED_VERSION="unknown"

    UPDATE_MODE=true
    echo "Existing SprintBias installation detected (version $INSTALLED_VERSION)"
    echo "This will update to version $CURRENT_VERSION"
    echo ""
elif [ -f "docs/STATE.md" ]; then
    # Older layout: STATE.md at docs/ root — will be moved to DOC_STATE.md below.
    INSTALLED_VERSION=$(grep '^\*\*sprint_VERSION\*\*:' docs/STATE.md 2>/dev/null | sed 's/.*:[[:space:]]*//' | head -1)
    [ -n "$INSTALLED_VERSION" ] || INSTALLED_VERSION="unknown"

    UPDATE_MODE=true
    echo "Existing SprintBias installation detected (version $INSTALLED_VERSION, older layout)"
    echo "This will update to version $CURRENT_VERSION"
    echo ""
elif [ -d "docs/tasks" ] || [ -d "work/tasks" ] || [ -d "docs/work/tasks" ]; then
    INSTALLED_VERSION="unknown"
    UPDATE_MODE=true
    echo "Existing project docs structure detected"
    echo "This will install/update SprintBias to version $CURRENT_VERSION"
    echo ""
elif [ -f "DOCUMENTATION.md" ]; then
    INSTALLED_VERSION="unknown"
    UPDATE_MODE=true
fi

if $UPDATE_MODE; then
    # Remember for the final summary only — never used as a migration gate.
    ORIGINAL_VERSION="$INSTALLED_VERSION"
    echo "Do you want to continue with the update? [Y/n]"
    read -r CONFIRM
    # Enter (or Y/yes) continues; only an explicit N cancels.
    if [[ -n "$CONFIRM" && ! "$CONFIRM" =~ ^[Yy]([Ee][Ss])?$ ]]; then
        echo "Update cancelled."
        exit 0
    fi
fi


# --- Two doors: the whole first impression --------------------------------
# [Enter] Claude Code, [g] Grok Build. Both doors run the identical silent
# scaffold batch below — the only difference is the agent CLI/provider written
# into docs/sprintbias/config. No other rows, no other questions here.
echo "Which coding agent will drive SprintBias?"
echo "  [Enter]  Claude Code"
echo "  [g]      Grok Build"
echo ""
printf "Choose [Enter=Claude / g=Grok]: "
read -r DOOR_CHOICE
case "$DOOR_CHOICE" in
    g|G|grok|Grok|GROK) SELECTED_CLI="grok";   SELECTED_PROVIDER="grok-build"  ;;
    *)                  SELECTED_CLI="claude"; SELECTED_PROVIDER="claude-code" ;;
esac
msg_success "Agent: $SELECTED_CLI (provider tier: $SELECTED_PROVIDER)"
echo ""

# GitHub Issues sync is opt-in behind "More options?" at the end. It is on
# exactly when SprintBias's own sync workflow is installed; an update keeps
# that until the user changes it there.
GH_SYNC_ON=false
if github_sync_on; then GH_SYNC_ON=true; fi

# ============================================================================
# CREATE DIRECTORY STRUCTURE
# ============================================================================

msg_header "Creating directory structure..."

# Task pipeline
ensure_task_folders
retire_blocked_folder

# Plans — a relational grouping over tasks (docs/plans/N-name.md lists task
# IDs). A sibling of docs/tasks/, NOT a lifecycle stage. Created empty here; the
# .TEMPLATE-plan.md lands via the src/ walk below.
safe_mkdir "docs/plans"

# History — one record per retired plan (plan done writes it). Created empty;
# records already here are the project's and are never touched.
safe_mkdir "docs/history"

# Crew — one file per named AI session (role, what it may touch). Created
# empty; .TEMPLATE-crew.md lands via the src/ walk below.
safe_mkdir "docs/crew"

# Other directories
safe_mkdir "docs/ideas"
safe_mkdir "docs/bugs"
safe_mkdir "docs/designs"
safe_mkdir "docs/examples"
safe_mkdir "docs/data"
safe_mkdir "docs/features"
safe_mkdir "docs/guides"
safe_mkdir "docs/tests"
safe_mkdir "docs/tmp"

# Add .gitkeep files to preserve empty directories
find docs -type d -empty -exec touch {}/.gitkeep \; 2>/dev/null || true
msg_step "Added .gitkeep files to empty directories"

# ============================================================================
# STATE.MD MANAGEMENT
# ============================================================================

msg_header "Managing state tracking..."

safe_mkdir "docs/sprintbias"

# Seed counters from every state file we know plus IDs already on disk.
# A prior-docs overlay often writes TASK_ID 0 next to existing tasks — lifting
# the counter here is what stops `newtask` colliding with them.
SEED_TASK_ID=0
SEED_BUG_ID=0
SEED_PLAN_ID=0
for _seed_file in docs/sprintbias.state docs/sprintbias/DOC_STATE.md docs/5day/DOC_STATE.md docs/STATE.md; do
    [ -f "$_seed_file" ] || continue
    _seed_from_state_file "$(cat "$_seed_file")"
done
unset _seed_file
_nullglob_state=$(shopt -p nullglob)
shopt -s nullglob
SEED_TASK_ID=$(int_max "$SEED_TASK_ID" "$(highest_numeric_prefix docs/tasks/*/[0-9]*-*.md)")
SEED_BUG_ID=$(int_max "$SEED_BUG_ID" "$(highest_numeric_prefix docs/bugs/[0-9]*-*.md)")
SEED_PLAN_ID=$(int_max "$SEED_PLAN_ID" "$(highest_numeric_prefix docs/plans/[0-9]*-*.md)")
eval "$_nullglob_state"
unset _nullglob_state

# docs/sprintbias.state: VERSION takes the new value and each counter rises to
# its seed (never lowered). An older state file's counters and any extra
# **sprint_X_ID** keys carry over; the file is checked, then the old one goes.
_state_was=""; [ -f docs/sprintbias.state ] && _state_was=yes
sb_state_write docs/sprintbias.state "$CURRENT_VERSION" "$SEED_TASK_ID" "$SEED_BUG_ID" "$SEED_PLAN_ID" \
    || sb_fail "cannot write docs/sprintbias.state (read-only folder or permission denied)."
for _old_state in docs/sprintbias/DOC_STATE.md docs/STATE.md; do
    [ -f "$_old_state" ] || continue
    while IFS= read -r _kv; do
        [ -n "$_kv" ] || continue
        grep -q "^${_kv%%=*}=" docs/sprintbias.state || printf '%s\n' "$_kv" >> docs/sprintbias.state
    done <<EOF
$(sb_state_extra_keys "$(cat "$_old_state")")
EOF
done
for _k in TASK BUG PLAN; do
    eval "_want=\$SEED_${_k}_ID"
    _got="$(grep "^${_k}_ID=" docs/sprintbias.state | head -1 | sed 's/^[^=]*=//')"
    [[ "$_got" =~ ^[0-9]+$ ]] && [ "$_got" -ge "$_want" ] \
        || sb_fail "docs/sprintbias.state reads ${_k}_ID=${_got:-missing}, expected at least $_want."
done
for _old_state in docs/sprintbias/DOC_STATE.md docs/STATE.md; do
    [ -f "$_old_state" ] || continue
    # docs/STATE.md is ours only when it carries our counters.
    grep -q '^\*\*sprint_[A-Z_]*_ID\*\*:' "$_old_state" || continue
    { git rm -q -f "$_old_state" 2>/dev/null || rm -f "$_old_state"; } \
        || sb_fail "cannot remove $_old_state after copying it into docs/sprintbias.state."
    msg_step "Moved $_old_state → docs/sprintbias.state"
done
if [ -n "$_state_was" ]; then
    msg_step "Updated docs/sprintbias.state (version $CURRENT_VERSION; IDs: task=$SEED_TASK_ID, bug=$SEED_BUG_ID, plan=$SEED_PLAN_ID)"
else
    msg_step "Created docs/sprintbias.state (IDs: task=$SEED_TASK_ID, bug=$SEED_BUG_ID, plan=$SEED_PLAN_ID)"
fi
unset _state_was _old_state _kv _k _want _got

# The installed workflow is the sync switch; the old record of it goes.
if [ -f docs/.platform-config ]; then
    { git rm -q -f docs/.platform-config 2>/dev/null || rm -f docs/.platform-config; } \
        && msg_step "Removed docs/.platform-config (the sync workflow is the switch)"
fi

# ============================================================================
# DETECTION + DECISION HELPERS
# ============================================================================

# Track counters
FILES_COPIED=0

# README.md — we don't ship one (the user owns theirs), so it takes the same
# version-marked pointer-block treatment as CLAUDE.md / AGENTS.md. The block is
# built by readme_block() in the scaffold section below, after $MANUAL_FILE is
# resolved, so the pointer names our manual even when the user owns
# DOCUMENTATION.md.



# ============================================================================
# COPY DISTRIBUTION FILES — single recursive walk of src/
# ============================================================================
#
# src/ mirrors the deployed layout: every file's relative path under src/
# matches its destination in the target project. The walk below copies each
# file, with behavior determined by list membership, not per-file routing.
#
# Behavior (relative paths under src/):
#   sb_src_skip      — never a plain copy: metadata, the AI pointers, .github/
#                      (copied with sync on), Python bytecode
#   GETSTARTED.md, DOCUMENTATION.md — the silent scaffold batch (marker-guarded)
#   Everything else  — standard overwrite via safe_copy

msg_header "Installing distribution files..."


# --- Sync off: remove SprintBias's sync workflows left from prior installs ---
if ! $GH_SYNC_ON; then
    remove_github_sync
fi

# --- Walk src/ and install each file by its relative path ---
# Uses a FIFO on fd 3 for find output so stdin stays free for the prompts
# that follow. (A plain pipe would steal stdin.)
SRC_DIR="$SPRINTBIAS_SOURCE_DIR/src"
_find_fifo="$(mktemp -d)/find_fifo"
mkfifo "$_find_fifo"
find "$SRC_DIR" -type f -print0 > "$_find_fifo" &
exec 3< "$_find_fifo"
while IFS= read -r -d '' src_file <&3; do
    rel_path="${src_file#"$SRC_DIR"/}"

    # Metadata, AI pointers, .github/ and bytecode (sb_src_skip); the manual
    # and GETSTARTED.md install in the scaffold batch, which keeps a user's own.
    if sb_src_skip "$rel_path"; then continue; fi
    case "$rel_path" in GETSTARTED.md|DOCUMENTATION.md) continue ;; esac

    # Standard copy
    # safe_copy sets the mode (755 for .sh and .py) before the rename.
    case "$rel_path" in */*) safe_mkdir "${rel_path%/*}" ;; esac
    if safe_copy "$src_file" "$rel_path" "$rel_path"; then
        ((FILES_COPIED++))
    fi
done
exec 3<&-
rm -f "$_find_fifo" && rmdir "$(dirname "$_find_fifo")" 2>/dev/null
if $GH_SYNC_ON; then install_github_files; fi

# The manual is DOCUMENTATION.md unless the user already owns one — then ours
# installs as SPRINTDOCUMENTATION.md and every pointer (CLAUDE.md, AGENTS.md,
# and the dotfiles below) targets that name. Decided up front so every pointer
# written this run agrees on the manual's filename.
#
# An UNMARKED copy of our own manual (5DayDocs / sprint.md / SprintBias, any era)
# is not the host project's own docs — drop it so the current manual reinstalls
# as DOCUMENTATION.md. If a previous overlay already wrote SPRINTDOCUMENTATION.md,
# drop that duplicate too.
# MANUAL_REPLACED carries the reason an existing DOCUMENTATION.md was removed, so
# install_owned_doc reports "replaced (…)" instead of "created" when it writes the
# current manual into the cleared slot. Empty on a genuine first-time create.
MANUAL_REPLACED=""
if drop_legacy_docs_manual; then
    MANUAL_REPLACED="was an old SprintBias-lineage manual"
    if [ -f SPRINTDOCUMENTATION.md ]; then
        if [ -n "$(sprint_marker_version "$(cat SPRINTDOCUMENTATION.md)")" ]; then
            _legacy_rm SPRINTDOCUMENTATION.md \
                && _overlay_note "Removed leftover SPRINTDOCUMENTATION.md (manual is DOCUMENTATION.md again)" \
                || true
        fi
    fi
fi

# resolve_manual_file: DOCUMENTATION.md unless the person wrote their own (a
# stale copy of ours is already gone above); then theirs stays and ours installs
# as SPRINTDOCUMENTATION.md, said in one line where the manual installs.
MANUAL_FILE="$(resolve_manual_file)"

# Recommended .gitignore entries (template or inline fallback). Loaded here so
# the scaffold batch below can merge them.
GITIGNORE_TEMPLATE="$SPRINTBIAS_SOURCE_DIR/src/.gitignore.template"
if [ -f "$GITIGNORE_TEMPLATE" ]; then
    GITIGNORE_CONTENT=$(cat "$GITIGNORE_TEMPLATE")
else
    GITIGNORE_CONTENT="# OS Files
.DS_Store
Thumbs.db
desktop.ini

# Editor Files
.vscode/
.idea/
*.swp
*.swo
*~

# Temporary Files
*.tmp
*.temp
*.bak
*.log

# Environment and secrets
.env
.env.*
*.pem
*.key
secrets/

# Local data
docs/data/*.csv
docs/data/*.json
docs/data/*.db

# Design files (large binaries)
docs/designs/*.psd
docs/designs/*.sketch
docs/designs/*.fig"
fi

# ============================================================================
# SILENT SCAFFOLD BATCH — identical for both doors, asks nothing
# ============================================================================
# One keystroke laid down the full SprintBias scaffold. Every file below is
# marker-guarded: absent → create, our marker + older version → upgrade, our
# marker + current version → no-op, no marker (user's) → prepend/skip/rename.
# Nothing here overwrites a user-owned file; that lives behind "More options?".
# A user-owned file that would take a prepend is deferred into CONFLICTS so the
# batch never prepends-then-unwinds ahead of a later Overwrite under More options.

msg_header "Scaffolding SprintBias files..."

CONFLICTS=()

# 1) GETSTARTED.md   2) CLAUDE.md   3) the manual   4) .gitignore   5) AGENTS.md
# 6) README.md
install_owned_doc "$SRC_DIR/GETSTARTED.md" "GETSTARTED.md" "GETSTARTED.md" "" legacy_getstarted_content
scaffold_pointer "CLAUDE.md" "CLAUDE.md"
if [ "$MANUAL_FILE" = "SPRINTDOCUMENTATION.md" ]; then
    msg_step "Your DOCUMENTATION.md left in place; installing manual as SPRINTDOCUMENTATION.md"
fi
install_owned_doc "$SRC_DIR/DOCUMENTATION.md" "$MANUAL_FILE" "$MANUAL_FILE" "$MANUAL_REPLACED"
scaffold_gitignore
scaffold_pointer "AGENTS.md" "AGENTS.md"
scaffold_readme

# ============================================================================
# LAYOUT CLEANUP (path-presence only — no version ladder)
# ============================================================================
# setup.sh never deletes what is no longer in the distribution. Renames and
# consolidations leave behind folders/files that block a clean tree. Every
# check below is gated only on "does this path exist?" — not on product version.
# User work (task bodies, plan files) is moved; framework-owned files are removed.

# ── config.sh (the oldest settings file) → set aside ──────────────────
# Its keys predate every current name, so docs/sprintbias.conf starts from the
# defaults; the old file is kept in docs/tmp/ for reference.
if [ -f "docs/sprintbias/config.sh" ]; then
    mkdir -p docs/tmp
    mv "docs/sprintbias/config.sh" "docs/tmp/config.sh.bak" 2>/dev/null \
        || sb_fail "cannot move docs/sprintbias/config.sh to docs/tmp/config.sh.bak."
    msg_step "Set aside the retired docs/sprintbias/config.sh as docs/tmp/config.sh.bak; re-set any CLI/model pins with ./sprint.sh config set"
fi

# ── docs/tasks/live/ → done/ ─────────────────────────────────────────
if [ -d "docs/tasks/live" ]; then
    STALE_LIVE_COUNT=$(find "docs/tasks/live" -name "*.md" -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')
    if [ "$STALE_LIVE_COUNT" -gt 0 ]; then
        msg_header "Stale docs/tasks/live/ folder detected"
        echo "The lifecycle folder is done/ (not live/). Your live/ folder still has"
        echo "$STALE_LIVE_COUNT task file(s)."
        echo ""
        echo "Move files from live/ to done/? [Y]es/No"
        read -r LIVE_CLEANUP_CHOICE
        if [[ -z "$LIVE_CLEANUP_CHOICE" ]] || [[ "$LIVE_CLEANUP_CHOICE" =~ ^[Yy] ]]; then
            safe_mkdir "docs/tasks/done"
            if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
                for f in docs/tasks/live/*.md; do
                    [ -f "$f" ] || continue
                    git mv "$f" "docs/tasks/done/" 2>/dev/null || mv "$f" "docs/tasks/done/"
                done
            else
                mv docs/tasks/live/*.md "docs/tasks/done/" 2>/dev/null || true
            fi
            rmdir "docs/tasks/live" 2>/dev/null || true
            msg_success "Moved task files from live/ to done/"
        fi
    else
        rmdir "docs/tasks/live" 2>/dev/null || true
    fi
fi

# ── docs/tasks/working/ → doing/ ─────────────────────────────────────
if [ -d "docs/tasks/working" ]; then
    STALE_WORKING_COUNT=$(find "docs/tasks/working" -name "*.md" -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')
    if [ "$STALE_WORKING_COUNT" -gt 0 ]; then
        msg_header "Stale docs/tasks/working/ folder detected"
        echo "The lifecycle folder is doing/ (not working/). Your working/ folder still has"
        echo "$STALE_WORKING_COUNT task file(s)."
        echo ""
        echo "Move files from working/ to doing/? [Y]es/No"
        read -r WORKING_CLEANUP_CHOICE
        if [[ -z "$WORKING_CLEANUP_CHOICE" ]] || [[ "$WORKING_CLEANUP_CHOICE" =~ ^[Yy] ]]; then
            safe_mkdir "docs/tasks/doing"
            if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
                for f in docs/tasks/working/*.md; do
                    [ -f "$f" ] || continue
                    git mv "$f" "docs/tasks/doing/" 2>/dev/null || mv "$f" "docs/tasks/doing/"
                done
            else
                mv docs/tasks/working/*.md "docs/tasks/doing/" 2>/dev/null || true
            fi
            rmdir "docs/tasks/working" 2>/dev/null || true
            msg_success "Moved task files from working/ to doing/"
        fi
    else
        rmdir "docs/tasks/working" 2>/dev/null || true
    fi
fi

# ── docs/epics/ → docs/plans/ ────────────────────────────────────────
if [ -d "docs/epics" ]; then
    msg_header "Moving docs/epics/ → docs/plans/"
    safe_mkdir "docs/plans"
    for f in docs/epics/* docs/epics/.[!.]* docs/epics/..?*; do
        [ -e "$f" ] || continue
        base="$(basename "$f")"
        case "$base" in
            .|..|.TEMPLATE-epic.md|.gitkeep) continue ;;
        esac
        if [ -e "docs/plans/$base" ]; then
            msg_warning "docs/plans/$base already exists — left docs/epics/$base in place"
            continue
        fi
        if git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
           && git mv "$f" "docs/plans/$base" 2>/dev/null; then
            msg_step "git mv docs/epics/$base → docs/plans/$base"
        elif mv "$f" "docs/plans/$base" 2>/dev/null; then
            msg_step "mv docs/epics/$base → docs/plans/$base"
        else
            msg_warning "Could not move docs/epics/$base"
        fi
    done
    rm -f docs/epics/.TEMPLATE-epic.md docs/epics/.gitkeep 2>/dev/null || true
    if rmdir "docs/epics" 2>/dev/null; then
        msg_success "Removed empty docs/epics/"
    elif [ -d "docs/epics" ]; then
        msg_warning "docs/epics/ still has files — review and remove manually"
    fi
fi

migrate_project_map

# ── Retired framework files (safe to delete) ─────────────────────────
RETIRED_FRAMEWORK_FILES=(
    # talk → chat
    "docs/sprintbias/scripts/talk.sh"
    "docs/sprintbias/scripts/talk-bugs.sh"
    "docs/sprintbias/scripts/talk-folder.sh"
    "docs/sprintbias/scripts/talk-sprint.sh"
    "docs/sprintbias/help/talk.md"
    "docs/sprintbias/guides/use_talk.md"
    # define → gate
    "docs/sprintbias/scripts/define.sh"
    "docs/sprintbias/help/define.md"
    # tasks (execute) → work
    "docs/sprintbias/scripts/tasks.sh"
    "docs/sprintbias/help/tasks.md"
    # newepic → newplan
    "docs/sprintbias/scripts/create-epic.sh"
    "docs/sprintbias/help/newepic.md"
    "docs/epics/.TEMPLATE-epic.md"
    # look-family renames
    "docs/sprintbias/scripts/ai-context.sh"
    "docs/sprintbias/help/ai-context.md"
    # context → status (state) · profile (the project map)
    "docs/sprintbias/scripts/context.sh"
    "docs/sprintbias/help/context.md"
    "docs/sprintbias/learning/context.py"
    "docs/sprintbias/help/checkfeatures.md"
    # keep-family / retired profession commands
    "docs/sprintbias/scripts/audit-deps.sh"
    "docs/sprintbias/help/audit-deps.md"
    "docs/sprintbias/scripts/audit-code.sh"
    "docs/sprintbias/scripts/audit-excellence.sh"
    "docs/sprintbias/scripts/audit-tasks.sh"
    "docs/sprintbias/help/audit.md"
    "docs/sprintbias/help/excellence.md"
    "docs/sprintbias/help/review-code.md"
    "docs/sprintbias/scripts/review-sprint.sh"
    "docs/sprintbias/help/review-sprint.md"
    # settle → work · chat (gate and work take suggestions themselves)
    "docs/sprintbias/scripts/settle.sh"
    "docs/sprintbias/help/settle.md"
    # consolidated / removed guidance
    "docs/sprintbias/ai/task-writing-rules.md"
    "docs/sprintbias/ai/sprint-review.md"
    "docs/sprintbias/ai/.gitkeep"
    "docs/sprintbias/scripts/.gitkeep"
    "docs/sprintbias/theory/feynman-method.md"
    # maintainer-only check, now kept in the SprintBias repo
    "docs/sprintbias/tests/learn-sandbox.sh"
    # obsolete INDEX.md orientation pages
    "docs/INDEX.md"
    "docs/tasks/INDEX.md"
    "docs/bugs/INDEX.md"
    "docs/features/INDEX.md"
    "docs/designs/INDEX.md"
    "docs/examples/INDEX.md"
    "docs/data/INDEX.md"
    "docs/guides/INDEX.md"
    "docs/sprintbias/scripts/INDEX.md"
    # loop → work (work runs everything to sign-off); the deep judge and the
    # polish sweep → the polish fixing pass
    "docs/sprintbias/scripts/loop.sh"
    "docs/sprintbias/help/loop.md"
    "docs/sprintbias/learning/loop.py"
    "docs/sprintbias/scripts/polish-judge.sh"
    "docs/sprintbias/scripts/plan-polish.sh"
    # polish → the plan's test task (work plan N) and the breaker at landing (ship <id>)
    "docs/sprintbias/scripts/polish.sh"
    "docs/sprintbias/scripts/polish-lib.sh"
    "docs/sprintbias/help/polish.md"
    "docs/sprintbias/ai/refine.md"
    "docs/sprintbias/ai/audit-excellence.md"
    # align → plan think · newtest, deps → newtask · split → chat <id>
    "docs/sprintbias/scripts/check-alignment.sh"
    "docs/sprintbias/help/align.md"
    "docs/sprintbias/scripts/create-test.sh"
    "docs/sprintbias/help/newtest.md"
    "docs/sprintbias/scripts/deps.sh"
    "docs/sprintbias/help/deps.md"
    "docs/sprintbias/scripts/split.sh"
    "docs/sprintbias/help/split.md"
    # shell → setup.sh (it offers the AI status line; shell_ai.py stays)
    "docs/sprintbias/scripts/shell.sh"
    "docs/sprintbias/shell/prompt.bash"
    "docs/sprintbias/shell/prompt.zsh"
    "docs/sprintbias/shell/tmux.conf"
    "docs/sprintbias/help/shell.md"
    # model, fast → config (show / set / models)
    "docs/sprintbias/scripts/model.sh"
    "docs/sprintbias/help/model.md"
    "docs/sprintbias/scripts/fast.sh"
    "docs/sprintbias/help/fast.md"
    # agents → crew (bare crew shows who holds what and who is running)
    "docs/sprintbias/scripts/agents.py"
    "docs/sprintbias/scripts/agents.sh"
    "docs/sprintbias/help/agents.md"
    # 30 demos → one: learning/example.py (learn plays it)
    "docs/sprintbias/learning/README.md"
    "docs/sprintbias/learning/align.py"
    "docs/sprintbias/learning/bug.py"
    "docs/sprintbias/learning/chat.py"
    "docs/sprintbias/learning/cleanup.py"
    "docs/sprintbias/learning/crew.py"
    "docs/sprintbias/learning/deps.py"
    "docs/sprintbias/learning/feature-plan.py"
    "docs/sprintbias/learning/gate.py"
    "docs/sprintbias/learning/learn.py"
    "docs/sprintbias/learning/newfeature.py"
    "docs/sprintbias/learning/newidea.py"
    "docs/sprintbias/learning/newplan.py"
    "docs/sprintbias/learning/newtask.py"
    "docs/sprintbias/learning/newtest.py"
    "docs/sprintbias/learning/parallel.py"
    "docs/sprintbias/learning/polish.py"
    "docs/sprintbias/learning/profile.py"
    "docs/sprintbias/learning/promote.py"
    "docs/sprintbias/learning/search.py"
    "docs/sprintbias/learning/session.py"
    "docs/sprintbias/learning/speedrun.py"
    "docs/sprintbias/learning/split.py"
    "docs/sprintbias/learning/status.py"
    "docs/sprintbias/learning/sync.py"
    "docs/sprintbias/learning/team-landing.py"
    "docs/sprintbias/learning/team-signoff.py"
    "docs/sprintbias/learning/teamwork.py"
    "docs/sprintbias/learning/validate.py"
    "docs/sprintbias/learning/work.py"
    # status --edges → status · bare chat menu, chat-sprint → chat-folder.sh next
    "docs/sprintbias/scripts/edges.sh"
    "docs/sprintbias/scripts/chat-menu.sh"
    "docs/sprintbias/scripts/chat-sprint.sh"
    # gate → work <id> (gates inline) · promote --audit → promote <id>
    "docs/sprintbias/scripts/gate.sh"
    "docs/sprintbias/help/gate.md"
    "docs/sprintbias/ai/accept.md"
    # maintainer checks → docs/tests/ (test-commands.sh, test-docs.sh) in the
    # SprintBias repo · plan-why had no caller after plan check went passive
    "docs/sprintbias/scripts/check-commands.sh"
    "docs/sprintbias/scripts/check-docs.sh"
    "docs/sprintbias/scripts/plan-why.sh"
    "docs/sprintbias/ai/plan-why.md"
    # promote → ship · promote-to-sprint → gate-to-next
    "docs/sprintbias/scripts/promote.sh"
    "docs/sprintbias/scripts/promote-to-sprint.sh"
    "docs/sprintbias/help/promote.md"
    # chat and alias guides → help/chat.md and the manual · provider matrix → guides/
    "docs/sprintbias/guides/use_chat.md"
    "docs/sprintbias/guides/sprint_command.md"
    "docs/sprintbias/ai/provider-capabilities.md"
    # newtest's test-loop template (newtest is retired)
    "docs/tests/.TEMPLATE-test.md"
)

_retired_removed=0
_retired_prompt=false
for f in "${RETIRED_FRAMEWORK_FILES[@]}"; do
    if [ -f "$f" ]; then
        if git rm -f "$f" >/dev/null 2>&1 || rm -f "$f" 2>/dev/null; then
            msg_step "Removed retired $f"
            _retired_removed=$((_retired_removed + 1))
            case "$f" in docs/sprintbias/shell/prompt.zsh|docs/sprintbias/shell/prompt.bash|docs/sprintbias/shell/tmux.conf) _retired_prompt=true ;; esac
        else
            msg_warning "Could not remove retired $f"
        fi
    fi
done
if [ "$_retired_removed" -gt 0 ]; then
    msg_success "Pruned $_retired_removed retired framework file(s)"
fi
if $_retired_prompt; then sb_shell_prompt_note; fi
rmdir "docs/sprintbias/theory" "docs/sprintbias/tests" 2>/dev/null || true

# ── Prior-docs leftovers (5DayDocs overlay) ──────────────────────────
# Framework-owned only: launcher, old framework tree, undotted templates,
# old STATE.md (IDs already seeded above). User tasks/features/bugs stay.
prune_legacy_docs_leftovers
if [ "${_legacy_pruned:-0}" -gt 0 ]; then
    msg_success "Pruned $_legacy_pruned leftover file(s) from a prior docs system"
fi

# A leftover 5daydocs submodule (root or submodules/5daydocs) goes like any
# other delete; .gitmodules loses its entry, and goes when none is left.
remove_legacy_submodules
rmdir submodules 2>/dev/null || true
if [ "$_legacy_sub_removed" -gt 0 ]; then
    msg_success "Removed leftover 5daydocs submodule"
fi
unset _legacy_sub_removed

# ── Strip dead config keys (hard cut — no value carry to new names) ──
# Runtime only reads the current key set. Old pins (MODEL_TALK, BUDGET_TASKS,
# MODEL_REVIEW_SPRINT, …) are removed so they cannot confuse editors; re-set
# under the current names in docs/sprintbias/config if you still need them.
if [ -f "docs/sprintbias/config" ]; then
    _dead_keys=(
        MODEL_TALK MODEL_DEFINE MODEL_TASKS BUDGET_TASKS
        MODEL_REVIEW_SPRINT
        MODEL_PLAN MODEL_SPLIT MODEL_DEPS
        MODEL_EXCELLENCE MODEL_POLISH MODEL_DRIFT
        AGENT_HOSTS
        MODEL_CODE_AUDIT MODEL_ACCEPT AUDIT_MAX_PASSES
        MODEL_AUDIT
    )
    _cfg_tmp="$(mktemp "docs/sprintbias/config.XXXXXX")" || _cfg_tmp=""
    if [ -n "$_cfg_tmp" ]; then
        _dead_re='^(MODEL_TALK|MODEL_DEFINE|MODEL_TASKS|BUDGET_TASKS|MODEL_REVIEW_SPRINT|MODEL_PLAN|MODEL_SPLIT|MODEL_DEPS|MODEL_EXCELLENCE|MODEL_POLISH|MODEL_DRIFT|AGENT_HOSTS|MODEL_CODE_AUDIT|MODEL_ACCEPT|AUDIT_MAX_PASSES|MODEL_AUDIT)='
        if grep -qE "$_dead_re" docs/sprintbias/config 2>/dev/null; then
            # A retired key's shipped comment goes with it (exact lines only).
            if grep -vE "$_dead_re" docs/sprintbias/config 2>/dev/null \
               | grep -vxF \
                   -e '# Servers for `./sprint.sh agents` to check over ssh, as ssh aliases,' \
                   -e '# space-separated (e.g. AGENT_HOSTS=dev-box build-1). Personal, so it usually' \
                   -e '# belongs in config.local. Empty = this machine only.' \
                   -e '# Acceptance judge for `promote --audit` (Done when sign-off → done/).' \
                   -e '# Code audit max iterative passes' > "$_cfg_tmp" \
               && mv -f "$_cfg_tmp" docs/sprintbias/config; then
                msg_step "Removed retired keys from docs/sprintbias/config"
            else
                rm -f "$_cfg_tmp" 2>/dev/null
            fi
        else
            rm -f "$_cfg_tmp" 2>/dev/null
        fi
    fi
    unset _dead_keys _cfg_tmp _dead_re
fi

# ── Old shipped budget caps → no cap (the current default) ───────────
# Earlier versions shipped BUDGET_WORK/BUDGET_AUDIT(/BUDGET_BREAK) set, and an
# update keeps the user's config, so those caps would outlive the change. A
# config still holding an exact shipped set is cleared; any other value is the
# project's own ceiling and stays.
if [ -f "docs/sprintbias/config" ]; then
    _bw="$(grep '^BUDGET_WORK=' docs/sprintbias/config | tail -1 | cut -d= -f2-)"
    _ba="$(grep '^BUDGET_AUDIT=' docs/sprintbias/config | tail -1 | cut -d= -f2-)"
    _bb="$(grep '^BUDGET_BREAK=' docs/sprintbias/config | tail -1 | cut -d= -f2-)"
    case "$_bw|$_ba|$_bb" in
        "10.00|5.00|2.00"|"10.00|5.00|"|"5.00|3.00|")
            _cfg_tmp="$(mktemp "docs/sprintbias/config.XXXXXX")" || _cfg_tmp=""
            if [ -n "$_cfg_tmp" ] \
               && sed -E 's/^(BUDGET_WORK|BUDGET_AUDIT|BUDGET_BREAK)=.*/\1=/' docs/sprintbias/config > "$_cfg_tmp" \
               && cat "$_cfg_tmp" > docs/sprintbias/config; then
                rm -f "$_cfg_tmp"
                msg_step "Cleared the old shipped budget caps (no cap is the default now; set BUDGET_WORK=5.00 for a ceiling)"
            else
                rm -f "$_cfg_tmp" 2>/dev/null
            fi
            ;;
    esac
    unset _bw _ba _bb _cfg_tmp
fi

# >>> SprintBias handoff-default migration >>>
# ── Old shipped handoff mark → follow the window (the current default) ──
# Earlier versions shipped CREW_HANDOFF_TOKENS=100000, and an update keeps the
# user's config, so every install would stay on a mark a tenth of a 1M window.
# The exact old line becomes the empty default (half the model's window); any
# other number is the project's own mark and stays. A CRLF line (a config saved
# on Windows) counts as the same line and keeps its line ending.
_cfg_cr="$(printf '\r')"
if [ -f "docs/sprintbias/config" ] && grep -qE "^CREW_HANDOFF_TOKENS=100000${_cfg_cr}?\$" docs/sprintbias/config; then
    _cfg_tmp="$(mktemp "docs/sprintbias/config.XXXXXX")" || _cfg_tmp=""
    if [ -n "$_cfg_tmp" ] \
       && sed "s/^CREW_HANDOFF_TOKENS=100000\(${_cfg_cr}\{0,1\}\)\$/CREW_HANDOFF_TOKENS=\1/" docs/sprintbias/config > "$_cfg_tmp" \
       && cat "$_cfg_tmp" > docs/sprintbias/config; then
        msg_step "Set CREW_HANDOFF_TOKENS to follow the model's window (half of it; set a number to pin a mark)"
    fi
    rm -f "$_cfg_tmp" 2>/dev/null
    unset _cfg_tmp
fi
unset _cfg_cr
# <<< SprintBias handoff-default migration <<<

# ============================================================================
# PROJECT SETTINGS — docs/sprintbias/config → docs/sprintbias.conf (+ .local)
# ============================================================================
# The old team file moves whole (every line kept). When the new file already
# exists it is the settings file, and the old one stays for the person to delete.
[ -f docs/sprintbias/default.conf ] \
    || sb_fail "docs/sprintbias/default.conf is missing after the install step (incomplete source tree?)."
# >>> SprintBias team conf >>>
# new_team_conf — write a fresh install's docs/sprintbias.conf: a header and a
# commented TEST_SUITE example. A conf that exists stays as it was.
new_team_conf() {
    [ -e docs/sprintbias.conf ] && return 0
    printf '%s\n' \
        '# SprintBias settings for this project: only the values it changed from' \
        '# docs/sprintbias/default.conf, which lists every key. Committed; personal' \
        '# values go in docs/sprintbias.local.conf. Change one: ./sprint.sh config set <KEY> <value>' \
        '' \
        '# TEST_SUITE=npm test   # the full test command each plan'"'"'s test task runs; uncomment and set yours' \
        > docs/sprintbias.conf
}
# <<< SprintBias team conf <<<
if [ -f docs/sprintbias/config ]; then
    if [ -e docs/sprintbias.conf ]; then
        msg_warning "Kept docs/sprintbias.conf (your settings); docs/sprintbias/config is an older copy — delete it when you like"
    else
        { git mv docs/sprintbias/config docs/sprintbias.conf 2>/dev/null || mv docs/sprintbias/config docs/sprintbias.conf; } \
            || sb_fail "cannot move docs/sprintbias/config to docs/sprintbias.conf."
        msg_step "Moved docs/sprintbias/config → docs/sprintbias.conf (every line kept)"
    fi
elif [ ! -f docs/sprintbias.conf ]; then
    new_team_conf || sb_fail "cannot write docs/sprintbias.conf."
    msg_step "Created docs/sprintbias.conf"
fi
if [ -f docs/sprintbias/config.local ]; then
    if [ -e docs/sprintbias.local.conf ]; then
        msg_warning "Kept docs/sprintbias.local.conf (your settings); docs/sprintbias/config.local is an older copy — delete it when you like"
    else
        mv docs/sprintbias/config.local docs/sprintbias.local.conf \
            || sb_fail "cannot move docs/sprintbias/config.local to docs/sprintbias.local.conf."
        msg_step "Moved docs/sprintbias/config.local → docs/sprintbias.local.conf"
    fi
fi
# Lock folders now live in docs/tmp/; an empty docs/sprintbias/tmp/ goes.
rm -rf docs/sprintbias/.sprint-alloc.lock docs/sprintbias/.sprint-flaky.lock 2>/dev/null || true
if [ -d docs/sprintbias/tmp ]; then
    rm -f docs/sprintbias/tmp/.gitkeep docs/sprintbias/tmp/.DS_Store 2>/dev/null
    rmdir docs/sprintbias/tmp 2>/dev/null || msg_warning "docs/sprintbias/tmp/ holds files; move what you need to docs/tmp/ and delete it"
fi

# ============================================================================
# AI CLI CONFIG — write the door's choice into config
# ============================================================================
# SELECTED_CLI / SELECTED_PROVIDER were set by the two-door pick at the top.

msg_header "AI CLI configuration..."

CONFIG_FILE="docs/sprintbias.conf"

# Source lib.sh if available (provides sprintbias_cfg / sprintbias_cfg_set)
_LIB_FILE="docs/sprintbias/lib.sh"
if [ -f "$_LIB_FILE" ]; then
    # shellcheck source=/dev/null
    source "$_LIB_FILE"
fi

# Write CLI and provider tier into the config file
if [ -f "$CONFIG_FILE" ]; then
    if declare -F sprintbias_cfg_set >/dev/null 2>&1; then
        sprintbias_cfg_set CLI "$SELECTED_CLI"
        sprintbias_cfg_set PROVIDER "$SELECTED_PROVIDER"
    else
        for _kv in "CLI=${SELECTED_CLI}" "PROVIDER=${SELECTED_PROVIDER}"; do
            _k="${_kv%%=*}"
            if grep -q "^${_k}=" "$CONFIG_FILE"; then
                sed "s|^${_k}=.*|${_kv}|" "$CONFIG_FILE" > "$CONFIG_FILE.tmp" && mv "$CONFIG_FILE.tmp" "$CONFIG_FILE"
            else
                echo "$_kv" >> "$CONFIG_FILE"
            fi
        done
    fi
    # Drop model pins that belong to the other provider so a claude→grok
    # (or reverse) switch never leaves MODEL_GATE=opus against CLI=grok.
    # Runtime also coerces foreign ids (sprintbias_coerce_model); this cleans
    # the file so config stays honest.
    _model_keys="MODEL_DEFAULT MODEL_FEATURE MODEL_IDEA MODEL_CHAT MODEL_GATE MODEL_WORK MODEL_PROFILE MODEL_BREAK MODEL_TRIAGE MODEL_PLAN_THINK MODEL_CREW"
    _cleared=0
    for _mk in $_model_keys; do
        _mv=""
        if declare -F sprintbias_cfg >/dev/null 2>&1; then
            _mv="$(sprintbias_cfg "$_mk")"
        else
            _mv="$(grep -m1 "^${_mk}=" "$CONFIG_FILE" 2>/dev/null | sed "s/^${_mk}=//" || true)"
        fi
        [ -n "$_mv" ] || continue
        _foreign=0
        case "$SELECTED_PROVIDER" in
            grok-build)
                case "$_mv" in
                    opus|sonnet|haiku|OPUS|SONNET|HAIKU|claude*|Claude*|CLAUDE*) _foreign=1 ;;
                esac
                ;;
            claude-code)
                case "$_mv" in
                    grok*|Grok*|GROK*) _foreign=1 ;;
                esac
                ;;
        esac
        if [ "$_foreign" -eq 1 ]; then
            if declare -F sprintbias_cfg_set >/dev/null 2>&1; then
                sprintbias_cfg_set "$_mk" ""
            else
                sed "s|^${_mk}=.*|${_mk}=|" "$CONFIG_FILE" > "$CONFIG_FILE.tmp" && mv "$CONFIG_FILE.tmp" "$CONFIG_FILE"
            fi
            _cleared=$((_cleared + 1))
        fi
    done
    msg_success "AI CLI set to: $SELECTED_CLI (provider tier: $SELECTED_PROVIDER)"
    if [ "$_cleared" -gt 0 ]; then
        msg_success "Cleared $_cleared provider-foreign MODEL_* pin(s) from config"
    fi
    unset _model_keys _cleared _mk _mv _foreign
else
    msg_warning "Config file not found: $CONFIG_FILE"
fi

# ============================================================================
# MORE OPTIONS — everything past the Easy Button hides here (Enter = No)
# ============================================================================
# Behind this gate: conflict binary (Prepend/Overwrite) and GitHub Issues
# sync. The default path never offers Overwrite: it prepends deferred
# conflicts silently after this prompt.

echo ""
_more_opts_hint="GitHub Issues sync"
if [ ${#CONFLICTS[@]} -gt 0 ]; then
    _more_opts_hint="per-file choices, ${_more_opts_hint}"
fi
prompt_yes_no MORE_OPTIONS "More options? (${_more_opts_hint})" "no"
unset _more_opts_hint

if [ "$MORE_OPTIONS" = "yes" ]; then
    # Conflicts first — the only place a user-owned file can be overwritten.
    for entry in "${CONFLICTS[@]}"; do
        _ck="${entry%%|*}"; _rest="${entry#*|}"; _ct="${_rest%%|*}"; _cn="${_rest#*|}"
        resolve_conflict_interactive "$_ck" "$_ct" "$_cn"
    done

    # --- GitHub Issues sync ---
    # With sync on, Enter keeps it; with sync off, Enter leaves it off.
    echo ""
    if $GH_SYNC_ON; then
        prompt_yes_no GH_SYNC "Keep GitHub Issues sync (workflows + issue/PR templates)?" "yes"
        if [ "$GH_SYNC" = "yes" ]; then
            msg_step "Kept GitHub Issues sync"
        else
            GH_SYNC_ON=false
            remove_github_sync
            msg_success "GitHub Issues sync is off (its workflows are removed)"
        fi
    else
        prompt_yes_no GH_SYNC "Enable GitHub Issues sync (workflows + issue/PR templates)?" "no"
        if [ "$GH_SYNC" = "yes" ]; then
            install_github_files
            if github_sync_on; then
                GH_SYNC_ON=true; GH_TURNED_ON=true
                msg_success "GitHub Issues sync installed"
            fi
        else
            msg_step "Skipped GitHub Issues sync"
        fi
    fi
else
    # Default path: apply the silent safe default (prepend) to each conflict.
    apply_deferred_conflicts
fi

# README body still naming the prior docs system (after the banner is in place).
if [ -f README.md ] && grep -qE '5DayDocs|5day\.sh|docs/5day' README.md 2>/dev/null; then
    _rw_tmp="$(_sb_mktemp README.md)" || _rw_tmp=""
    if [ -n "$_rw_tmp" ] && rewrite_legacy_docs_readme < README.md > "$_rw_tmp" \
       && mv -f "$_rw_tmp" README.md; then
        msg_step "Rewrote leftover 5DayDocs pointers in README.md"
    else
        rm -f "$_rw_tmp" 2>/dev/null
    fi
    unset _rw_tmp
fi

echo ""

# ============================================================================
# VALIDATION
# ============================================================================

msg_header "Running validation checks..."
VALIDATION_PASSED=true

# Check required directories
for dir in docs/tasks/backlog docs/tasks/next docs/tasks/doing docs/tasks/review docs/tasks/done docs/bugs docs/plans docs/sprintbias/scripts docs/features docs/guides; do
    if [ ! -d "$dir" ]; then
        VALIDATION_PASSED=false
        msg_error "Missing directory: $dir"
    fi
done

# Check required files (manual may be SPRINTDOCUMENTATION.md when user owns DOCUMENTATION.md)
for file in docs/sprintbias.state docs/sprintbias.conf "${MANUAL_FILE:-DOCUMENTATION.md}"; do
    if [ ! -f "$file" ]; then
        VALIDATION_PASSED=false
        msg_error "Missing file: $file"
    fi
done

# Check script executability
for script in docs/sprintbias/scripts/*.sh; do
    if [ -f "$script" ] && [ ! -x "$script" ]; then
        chmod +x "$script" 2>/dev/null || msg_warning "Could not make $script executable"
    fi
done

if [ -f "./sprint.sh" ] && [ ! -x "./sprint.sh" ]; then
    chmod +x ./sprint.sh 2>/dev/null || msg_warning "Could not make ./sprint.sh executable"
fi

# ============================================================================
# OPTIONAL: `sprint` shell shortcut
# ============================================================================
# Offer to add `alias sprint='./sprint.sh'` so the user can type `sprint <cmd>`
# from a project root instead of `./sprint.sh <cmd>`. The alias is relative on
# purpose: it always runs the sprint.sh of whatever project you are standing in,
# so it stays correct across multiple installs and versions. Strictly opt-in,
# fresh installs only, and writes only to the user's own shell rc — nothing
# global, nothing outside the project unless the user says yes. The manual
# (DOCUMENTATION.md, Commands) names the alias too.

if ! $UPDATE_MODE; then
    case "$(basename "${SHELL:-}")" in
        zsh)  SPRINT_SHELL_RC="$HOME/.zshrc" ;;
        bash) SPRINT_SHELL_RC="$HOME/.bashrc" ;;
        *)    SPRINT_SHELL_RC="" ;;
    esac

    SPRINT_ALIAS_LINE="alias sprint='./sprint.sh'"

    if [ -z "$SPRINT_SHELL_RC" ]; then
        msg_step "To type 'sprint' instead of './sprint.sh', add alias sprint='./sprint.sh' to your shell rc"
    elif [ -f "$SPRINT_SHELL_RC" ] && grep -qF "$SPRINT_ALIAS_LINE" "$SPRINT_SHELL_RC" 2>/dev/null; then
        msg_step "'sprint' shortcut already present in $SPRINT_SHELL_RC"
    else
        echo ""
        prompt_yes_no SPRINT_ALIAS_CHOICE "Add a 'sprint' shortcut so you can type 'sprint <cmd>' instead of './sprint.sh <cmd>'? (adds an alias to $SPRINT_SHELL_RC)"
        if [ "$SPRINT_ALIAS_CHOICE" = "yes" ]; then
            if printf '\n# SprintBias shortcut — runs ./sprint.sh from a project root (see DOCUMENTATION.md)\n%s\n' "$SPRINT_ALIAS_LINE" >> "$SPRINT_SHELL_RC" 2>/dev/null; then
                msg_success "Added 'sprint' shortcut to $SPRINT_SHELL_RC"
                msg_step "Run 'source $SPRINT_SHELL_RC' (or open a new terminal), then use 'sprint help'"
            else
                msg_warning "Could not write to $SPRINT_SHELL_RC — add $SPRINT_ALIAS_LINE to it manually"
            fi
        else
            msg_step "Skipped 'sprint' shortcut — add $SPRINT_ALIAS_LINE to $SPRINT_SHELL_RC any time"
        fi
    fi
fi

# ============================================================================
# OPTIONAL: AI status line (Claude Code / Grok Build)
# ============================================================================
# Offer the status line (scripts/shell_ai.py): session, machine, context used,
# cost, last reply time. It is per machine, so it is offered only when an AI
# tool's settings folder exists and the line is not already set up. Needs a
# terminal (no input never changes files) and python3. A status line the
# person already has stays; DOCUMENTATION.md says how to swap or take it back.
# A machine that has the line gets its scripts refreshed on every run.

if sb_statusline_on; then sb_statusline_refresh; fi


if ! $UPDATE_MODE && [ -t 0 ]; then
    if sb_statusline_on; then
        msg_step "AI status line already set up on this machine"
    elif sb_statusline_offerable; then
        echo ""
        echo "The AI status line shows session, machine, context used, cost, and last reply time"
        echo "in Claude Code / Grok Build windows."
        prompt_yes_no SB_STATUSLINE_CHOICE "Include useful status details with AI?" "yes"
        if [ "$SB_STATUSLINE_CHOICE" = "yes" ]; then
            sb_statusline_install
        else
            msg_step "Skipped AI status line — re-run ./setup.sh to add it any time"
        fi
    fi
fi

# ============================================================================
# UPDATE: offer new features this machine does not have yet
# ============================================================================
# One question for everything new and optional; Enter adds them, d is done.
# Add a feature here by giving it an offerable check and an install step.

if $UPDATE_MODE && [ -t 0 ]; then
    SB_NEW_FEATURES=()
    sb_statusline_offerable && SB_NEW_FEATURES+=("statusline")
    if [ ${#SB_NEW_FEATURES[@]} -gt 0 ]; then
        echo ""
        echo "New features you can add on this machine:"
        for _f in "${SB_NEW_FEATURES[@]}"; do
            case "$_f" in
                statusline) echo "  • AI status line: session, machine, context used, cost, last reply time" ;;
            esac
        done
        while true; do
            echo "[Enter] add new features   [d] done"
            if ! read -r _sb_feat_answer; then _sb_feat_answer=d; fi
            case "$_sb_feat_answer" in
                ""|a|A|add) _sb_feat_answer=add; break ;;
                d|D|done)   _sb_feat_answer=done; break ;;
                *) echo "Press Enter to add them, or d for done." ;;
            esac
        done
        if [ "$_sb_feat_answer" = "add" ]; then
            for _f in "${SB_NEW_FEATURES[@]}"; do
                case "$_f" in
                    statusline) sb_statusline_install ;;
                esac
            done
        else
            msg_step "Skipped — re-run ./setup.sh to add them any time"
        fi
    fi
fi

# ============================================================================
# SUMMARY
# ============================================================================

echo ""
echo "================================================"
if [ "$VALIDATION_PASSED" = true ] && [ ${#ERRORS[@]} -eq 0 ]; then
    echo -e "  ${GREEN}Setup Complete - All Checks Passed!${NC}"
elif [ ${#ERRORS[@]} -gt 0 ]; then
    echo -e "  ${RED}Setup Complete - With Errors${NC}"
else
    echo -e "  ${YELLOW}Setup Complete - With Warnings${NC}"
fi
echo "================================================"

# Show error summary if any
if [ ${#ERRORS[@]} -gt 0 ]; then
    echo ""
    echo -e "${RED}Errors (${#ERRORS[@]}):${NC}"
    for err in "${ERRORS[@]}"; do
        echo "  • $err"
    done
fi

# Show warning summary if any
if [ ${#WARNINGS[@]} -gt 0 ]; then
    echo ""
    echo -e "${YELLOW}Warnings (${#WARNINGS[@]}):${NC}"
    for warn in "${WARNINGS[@]}"; do
        echo "  • $warn"
    done
fi

echo ""

if $GH_SYNC_ON && { ${GH_TURNED_ON:-false} || [ "$GH_CHANGED" -gt 0 ]; }; then
    echo "Next for GitHub sync: commit and push .github/, then ./sprint.sh sync --all"
    echo ""
fi

if $UPDATE_MODE; then
    msg_success "SprintBias updated to version $CURRENT_VERSION"
    echo ""
    if [ -n "${ORIGINAL_VERSION:-}" ] && [ "$ORIGINAL_VERSION" != "$CURRENT_VERSION" ]; then
        echo "  Version:       $ORIGINAL_VERSION → $CURRENT_VERSION"
    else
        echo "  Version:       $CURRENT_VERSION (no change — files re-synced)"
    fi
    echo "  Files synced:  $FILES_COPIED"
    echo "  Scripts synced from src/ and docs/sprintbias.state reconciled"
else
    msg_success "SprintBias installed to: $TARGET_PATH"
    if $GH_SYNC_ON; then echo "GitHub sync: on"; else echo "GitHub sync: off"; fi
    echo "Files installed: $FILES_COPIED"
    echo ""
    echo "Directory structure created in docs/"
    echo "Scripts available at docs/sprintbias/scripts/"
    echo "Documentation at ${MANUAL_FILE:-DOCUMENTATION.md}"
    echo "Settings: ./sprint.sh config show (team: docs/sprintbias.conf, yours: docs/sprintbias.local.conf)"
    echo ""
    echo "Get started:"
    echo "  Type ./sprint.sh start and say what you want — the AI takes it from there"
    echo "  Project with code: ./sprint.sh profile maps it first, then ./sprint.sh start"
    echo "  Read GETSTARTED.md — the first run and the everyday loop, one page"
    echo "  Type ./sprint.sh and press Enter to see every command"
fi

echo ""

# Exit with error code if there were errors
if [ ${#ERRORS[@]} -gt 0 ]; then
    exit 1
fi

# ============================================================================
# OPTIONAL: first-run handoff (fresh install, last step)
# ============================================================================
# The command it opens takes over the terminal, so it runs after the summary.
# A new project goes to start: the idea comes first and the stack follows
# from it. A project with code gets mapped first, then start.

# >>> SprintBias first-run handoff (unit-tested) >>>
# first_run_handoff UPDATE NEW LIVE: UPDATE and NEW are true/false; LIVE is
# true when a terminal and the AI CLI are both present. Prints the offer (LIVE)
# or one Next: line, and sets SB_HANDOFF to the command to open ("" for none).
first_run_handoff() {
    local update="$1" new="$2" live="$3" choice=""
    SB_HANDOFF=""
    [ "$update" = true ] && return 0
    if [ "$live" != true ]; then
        if [ "$new" = true ]; then
            echo "Next: ./sprint.sh start \"what you want\" — the AI drafts your idea and a first small plan"
        else
            echo "Next: ./sprint.sh profile — maps your project so agents follow it; then ./sprint.sh start \"what you want\""
        fi
        echo ""
        return 0
    fi
    if [ "$new" = true ]; then
        echo "Say what you want to build; the AI drafts it, asks one question at a time,"
        echo "and plans a first small win. The stack follows from the idea."
        prompt_yes_no choice "Start now?" "yes"
        if [ "$choice" = "yes" ]; then SB_HANDOFF="start"; return 0; fi
        echo "  Any time later: ./sprint.sh start \"what you want\""
    else
        echo "The project map tells every agent your stack, commands, and sources of truth."
        echo "After the map: ./sprint.sh start \"what you want\""
        prompt_yes_no choice "Map this project now?" "yes"
        if [ "$choice" = "yes" ]; then SB_HANDOFF="profile"; return 0; fi
        echo "  Any time later: ./sprint.sh profile, then ./sprint.sh start \"what you want\""
    fi
    echo ""
}
# <<< SprintBias first-run handoff <<<

SB_LIVE=false
[ -t 0 ] && command -v "${SELECTED_CLI:-claude}" >/dev/null 2>&1 && SB_LIVE=true
first_run_handoff "$UPDATE_MODE" "$SB_NEW_PROJECT" "$SB_LIVE"
if [ -n "$SB_HANDOFF" ]; then cd "$TARGET_PATH" && exec ./sprint.sh "$SB_HANDOFF"; fi
