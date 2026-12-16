#!/usr/bin/env bash
# release.sh — DEV-ONLY release tool. Gates src/, bumps the version, and
# installs src/ into this repo. Run from the repo root:
#
#     ./release.sh            # bump patch  (X.Y.Z -> X.Y.Z+1) and install
#     ./release.sh minor      # bump minor  (X.Y.Z -> X.Y+1.0) and install
#     ./release.sh major      # bump major  (X.Y.Z -> X+1.0.0) and install
#     ./release.sh --dry-run  # list what the install would replace, touch nothing
#     ./release.sh --no-bump  # install only, leave the version alone
#     ./release.sh publish    # optional: tag main on GitHub, make the GitHub Release
#
# The bump works offline and needs no git or GitHub: run it, then install src/
# anywhere with setup.sh. publish is a separate, optional step: after you push
# main, it tags the commit at the tip of main on GitHub and creates the GitHub
# Release from that commit's CHANGELOG section. release.sh runs no git.
#
# THIS SCRIPT IS NOT DISTRIBUTED. It lives at the repo root (never under src/),
# so setup.sh — which only walks src/ — can never copy it into a user's project.
# Do not move it into src/ or docs/sprintbias/.
#
# ── Why this exists ──────────────────────────────────────────────────
# This repo runs SprintBias exactly as an installed project does: docs/sprintbias/
# and the root shipped files are the installed copy, and all editing happens in
# src/, the package setup.sh installs everywhere. release.sh is the one thing
# that changes what runs here: after its gates it installs src/ into this repo
# through setup.sh's one named entry (sb_release_install), so the SprintBias
# running a build is never the one being changed. It records what it installed
# (docs/sprintbias.installed) and stops when the installed copy changed since,
# so an edit made in the wrong copy is never overwritten.
# Each release also writes src/.release-manifest (every src/ file's cksum), and
# ./setup.sh <project> installs only a src/ that still matches it. A release
# never writes into src/ beyond src/VERSION and that manifest: with no record,
# it installs only when the installed copy already matches src/.
# You only edit release.sh's manifest when a NEW distributable path appears
# OUTSIDE the trees listed below (a new root file or work-item template).

set -euo pipefail

# Run from the repo root regardless of caller's CWD.
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Colors (blanked under NO_COLOR, matching sprint.sh) ────────────────
if [ -n "${NO_COLOR:-}" ] || [ ! -t 1 ]; then
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' BOLD='' NC=''
else
    RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
    BLUE='\033[0;34m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
fi

# ── Distribution manifest ────────────────────────────────────────────
# Everything that must exist in src/ for a working install: a release stops
# when one is missing. The install itself lays down whatever src/ ships
# (setup.sh sb_release_files).

# Single files at the repo root and in src/ (SRC = "src/<same name>").
ROOT_FILES=(
    "sprint.sh"
    "DOCUMENTATION.md"
    "GETSTARTED.md"
)

# Work-item templates, listed by name: their parent dirs hold this repo's own
# work items (tasks/bugs/features/ideas/plans/crew), which never ship and which
# the install never touches. Entry X maps to src/X.
TEMPLATE_FILES=(
    "docs/tasks/.TEMPLATE-task.md"
    "docs/bugs/.TEMPLATE-bug.md"
    "docs/features/.TEMPLATE-feature.md"
    "docs/ideas/.TEMPLATE-idea.md"
    "docs/plans/.TEMPLATE-plan.md"
    "docs/crew/.TEMPLATE-crew.md"
)

# Whole trees, "INSTALLED_DIR:SRC_DIR". The install replaces the installed tree
# whole.
TREE_MIRRORS=(
    "docs/sprintbias:src/docs/sprintbias"
)

# Paths (relative to a shipped tree's root) that are DEV-ONLY and must never
# ship: tmp/ is scratch/logs. A project's own files (sprintbias.conf,
# sprintbias.local.conf, sprintbias.state) live outside the tree, so it holds
# nothing per-project to exclude.
TREE_EXCLUDES=(
    "tmp"
    "__pycache__"    # Python bytecode: generated, and its bytes carry stale
                     # pre-rebrand paths the text-only legacy scan cannot see
    "*.pyc"
)

# ── Legacy-reference gate ────────────────────────────────────────────
# A byte-clean mirror is necessary but NOT sufficient: it proves src/ matches
# the live tree, not that the distribution is correct. A rename can leave stale
# brand/paths behind (this exact tool once shipped "5DayDocs" in src/CLAUDE.md
# and an orphaned src/docs/5day/ that the mirror never noticed). This pattern is
# the tripwire; scan_legacy applies it to the WHOLE distribution before ship
# declares success. Extend it whenever a rename retires a name.
#
# It matches: the old brand in any spelling; the legacy launcher/dir names; the
# retired framework dir 'sprintmd' in any path form and the lowercase 'sprintmd_'
# symbol namespace (the rebrand renamed both to 'sprintbias'); and
# 'sprint/<framework-subdir>' or a bare 'sprint/' dir (tree diagrams), which is
# NOT the current 'sprintbias/'. 'sprintbias/' has 'b' after 'sprint', so the
# 'sprint/' alternation (slash right after 'sprint') never matches it; the
# subdir/space/EOL requirement after 'sprint/' avoids the workflow noun ("plan a
# sprint", "sprint/backlog index"). The 'sprintmd' alternation is LOWERCASE on
# purpose: the two pre-rebrand env vars SPRINTMD_CLI / SPRINTMD_PROVIDER survive
# as documented back-compat fallbacks in lib.sh and must NOT trip this gate.
LEGACY_RE='5DayDocs|Five Day Docs|5 Day Docs|docs/5day|5day\.sh|sprintmd|(^|[^m])sprint/(scripts|ai|help|cli|guides|lib|config|DOC_STATE|theory|[[:space:]]|$)'

# scan_legacy PATH... — print "file:line:match" for every legacy reference under
# the given files/dirs. Uses find+xargs, NOT grep -r, so gitignored-but-shipped
# files (src/CLAUDE.md, src/.cursorrules, …) are still scanned — a grep that
# honored .gitignore is precisely how the stale brand slipped through before.
scan_legacy() {
    local p ex
    # Prune the dev-only paths (tmp/, bytecode):
    # they never ship, so a legacy string in an old tmp log must not block a ship.
    local -a prunes=()
    for ex in "${TREE_EXCLUDES[@]}"; do
        prunes+=( -name "$ex" -o )
    done
    for p in "$@"; do
        [ -e "$p" ] || continue
        if [ -d "$p" ]; then
            find "$p" \( "${prunes[@]}" -false \) -prune -o -type f -print0 2>/dev/null \
                | xargs -0 grep -HnIE "$LEGACY_RE" 2>/dev/null || true
        else
            grep -HnIE "$LEGACY_RE" "$p" 2>/dev/null || true
        fi
    done
}

# find_orphan_frameworks — print any src/ subtree sitting under a mirror target's
# parent that has NO live docs/ counterpart by name. This is the class rsync
# --delete cannot catch: it prunes INSIDE a target, never a renamed sibling like
# src/docs/sprintmd (left by a docs/sprintmd -> docs/sprintbias move) or src/docs/epics
# (left by a docs/epics -> docs/plans rename). The check is purely STRUCTURAL —
# "src/docs/<name>/ with no docs/<name>/" — so it is brand-agnostic and catches
# the whole class of "renamed live dir, stale src/ sibling," including
# template-only dirs a lib.sh/scripts heuristic would miss.
find_orphan_frameworks() {
    local pair live dist src_parent live_parent d name
    for pair in "${TREE_MIRRORS[@]}"; do
        live="${pair%%:*}"; dist="${pair#*:}"
        src_parent="$(dirname "$dist")"; live_parent="$(dirname "$live")"
        [ -d "$src_parent" ] || continue
        for d in "$src_parent"/*/; do
            [ -d "$d" ] || continue
            d="${d%/}"; name="$(basename "$d")"
            [ -d "$live_parent/$name" ] && continue
            echo "$d"
        done
    done | sort -u
}

# ── Usage ────────────────────────────────────────────────────────────
# Self-contained help text. Kept here (not sed'd out of the header comment)
# so it can never drift with the comment's line numbers.
usage() {
    cat <<'EOF'
release.sh — DEV-ONLY release tool. Gates src/, bumps the version, and installs
src/ into this repo (docs/sprintbias/, sprint.sh, DOCUMENTATION.md, GETSTARTED.md
and the .TEMPLATE-* files) the way setup.sh installs a project, then checks the
installed copy byte for byte. Run from the repository root.

It stops before changing a file while a work or ship run holds docs/tmp/run.lock,
and when the installed copy changed since the last release (an edit belongs in
src/). With no docs/sprintbias.installed it installs only when the installed
copy already matches src/; it never copies the installed copy into src/.

Two gates guard every real run (--no-bump too):
  suite    before any change: a docs/tmp/run-all.pass stamp from a green
           bash docs/tests/run-all.sh on these exact files counts as green;
           otherwise release.sh runs the suite, and a red suite stops here
  install  before the bump: setup.sh installs the new src/ into a temp folder,
           then ./sprint.sh status and ./sprint.sh --version run there

The bump needs no git or GitHub; install the new src/ with setup.sh.
Publishing is optional and separate:
  ./release.sh publish  after you push main, tags the commit at the tip of main
                        on GitHub v<VERSION> and creates the GitHub Release with
                        that commit's CHANGELOG section (gh, signed in). Changes
                        no file.

Usage: ./release.sh [major|minor|patch] [--dry-run] [--no-bump]
       ./release.sh publish [--dry-run]

  patch         bump patch (X.Y.Z -> X.Y.Z+1) and install   [default]
  minor         bump minor (X.Y.Z -> X.Y+1.0) and install
  major         bump major (X.Y.Z -> X+1.0.0) and install
  --dry-run     list what the install would replace (with gate + version
                preview), run neither the suite nor the install, touch nothing
  --no-bump     install with no version change (updates the running copy
                between versions)
  publish       optional: tag main on GitHub and create the GitHub Release
  -h, --help    show this help and exit

Not distributed: this script lives at the repo root, never under src/, so
setup.sh — which only walks src/ — can never copy it into a user's project.
EOF
}

# ── Argument parsing ─────────────────────────────────────────────────
BUMP="patch"
DRY_RUN=0
NO_BUMP=0
PUBLISH=0
for arg in "$@"; do
    case "$arg" in
        major|minor|patch) BUMP="$arg" ;;
        --dry-run)         DRY_RUN=1 ;;
        --no-bump)         NO_BUMP=1 ;;
        publish)           PUBLISH=1 ;;
        -h|--help)         usage; exit 0 ;;
        *)
            echo -e "${RED}✗ Unknown argument: $arg${NC}" >&2
            usage >&2
            exit 1 ;;
    esac
done

# ── Version helper ───────────────────────────────────────────────────
bump_version() {
    local cur="$1" level="$2" major minor patch
    IFS='.' read -r major minor patch <<< "$cur"
    if ! [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ && "$patch" =~ ^[0-9]+$ ]]; then
        echo -e "${RED}✗ src/VERSION is not X.Y.Z: '$cur'${NC}" >&2
        return 1
    fi
    case "$level" in
        major) major=$((major + 1)); minor=0; patch=0 ;;
        minor) minor=$((minor + 1)); patch=0 ;;
        patch) patch=$((patch + 1)) ;;
    esac
    printf '%s.%s.%s' "$major" "$minor" "$patch"
}

# ── Publish ──────────────────────────────────────────────────────────
# release.sh runs no git: GitHub is the record, read and written through gh
# with the repo named outright. publish reads main on GitHub (its commit,
# src/VERSION and CHANGELOG.md) and tags that commit, so only a release commit
# the maintainer has pushed to main can become a release; a branch never can.
# Installs pin their sync workflows to the tag when it exists, else @main
# (setup.sh github_pin), so an unpublished version still installs and runs.
RELEASE_REPO="${SPRINTBIAS_RELEASE_REPO:-jnun/sprintbias}"
RELEASE_BRANCH="main"

# gh_ready — 0 when gh can reach GitHub as a signed-in user.
gh_ready() { command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; }

# gh_main_sha — the commit at the tip of main on GitHub.
gh_main_sha() { gh api "repos/$RELEASE_REPO/commits/$RELEASE_BRANCH" --jq .sha 2>/dev/null; }

# gh_file REF PATH — a file's bytes at REF on GitHub.
gh_file() { gh api -H "Accept: application/vnd.github.raw" "repos/$RELEASE_REPO/contents/$2?ref=$1" 2>/dev/null; }

# gh_tag VERSION — 0 when tag v<VERSION> is on GitHub, 2 when absent, 1 when
# GitHub could not be asked.
gh_tag() {
    local n
    n="$(gh api "repos/$RELEASE_REPO/git/matching-refs/tags/v$1" \
        --jq "map(select(.ref == \"refs/tags/v$1\")) | length" 2>/dev/null)" || return 1
    case "$n" in 0) return 2 ;; 1) return 0 ;; *) return 1 ;; esac
}

# changelog_section VERSION — the body of "## VERSION — date" in the
# CHANGELOG.md on stdin.
changelog_section() {
    awk -v ver="$1" '
        done {next}
        index($0, "## " ver " ") == 1 || $0 == "## " ver {on=1; next}
        on && /^## / {done=1; next}
        on {print}
    '
}

# gh_released SHA — 0 when the commit's src/ matches its src/.release-manifest,
# checked by that commit's own setup.sh, the one the curl one-liner runs. A tag
# on any other commit installs code setup.sh refuses as unreleased; on a
# mismatch it names the differing files and the step that fixes it.
gh_released() {
    local sha="$1" t d rc=0 diffs
    t="$(mktemp -d "${TMPDIR:-/tmp}/sb-publish.XXXXXX")" || return 1
    if ! gh api "repos/$RELEASE_REPO/tarball/$sha" > "$t/main.tgz" 2>/dev/null \
        || ! tar -xzf "$t/main.tgz" -C "$t" 2>/dev/null; then
        rm -rf "$t"
        echo -e "${RED}✗ Could not download $RELEASE_BRANCH at ${sha:0:7} from github.com/$RELEASE_REPO to check its src/${NC}" >&2
        return 1
    fi
    d="$(find "$t" -mindepth 1 -maxdepth 1 -type d | head -1)"
    diffs="$( cd "$d" 2>/dev/null && ( set +e +u +o pipefail
        source ./setup.sh >/dev/null 2>&1 && declare -F sb_manifest_released >/dev/null || exit 2
        sb_manifest_released "$d/src" && exit 0
        [ -f src/.release-manifest ] || { echo "    src/.release-manifest is missing"; exit 1; }
        LC_ALL=C comm -3 <(tail -n +2 src/.release-manifest | LC_ALL=C sort) \
             <(sb_manifest_sums "$d/src" | LC_ALL=C sort) | awk '{print "    " $3}' | LC_ALL=C sort -u | head -10
        exit 1 ) )" || rc=$?
    rm -rf "$t"
    [ "$rc" -eq 0 ] && return 0
    echo -e "${RED}✗ $RELEASE_BRANCH on GitHub at ${sha:0:7} is not a release: its src/ does not match its src/.release-manifest${NC}" >&2
    [ "$rc" -eq 2 ] && echo "    its setup.sh has no release manifest check" >&2
    [ -n "$diffs" ] && printf '%s\n' "$diffs" >&2
    echo "  setup.sh refuses this commit as unreleased, so its tag would not install." >&2
    echo "  Run ./release.sh, commit and push the release to $RELEASE_BRANCH, then ./release.sh publish." >&2
    return 1
}

# run_publish DRY — read main on GitHub, then gh creates tag v<VERSION> on its
# commit and the GitHub Release with that version's CHANGELOG section.
run_publish() {
    local dry="$1" sha ver trc notes
    echo -e "${BOLD}SprintBias — publish${NC}"
    gh_ready || { echo -e "${RED}✗ gh is missing or signed out (gh auth login)${NC}" >&2; return 1; }
    sha="$(gh_main_sha)" || sha=""
    [ -n "$sha" ] || { echo -e "${RED}✗ Could not read $RELEASE_BRANCH on github.com/$RELEASE_REPO (offline?)${NC}" >&2; return 1; }
    ver="$(gh_file "$sha" src/VERSION | tr -d '[:space:]')"
    [ -n "$ver" ] || { echo -e "${RED}✗ $RELEASE_BRANCH on GitHub has no src/VERSION${NC}" >&2; return 1; }
    trc=0; gh_tag "$ver" || trc=$?
    case "$trc" in
        0) echo -e "${YELLOW}v$ver is already published; $RELEASE_BRANCH on GitHub holds no new release.${NC}"
           echo "  Commit and push the bump from ./release.sh first."; return 1 ;;
        1) echo -e "${RED}✗ Could not list tags on github.com/$RELEASE_REPO${NC}" >&2; return 1 ;;
    esac
    gh_released "$sha" || return 1
    notes="$(mktemp "${TMPDIR:-/tmp}/sb-notes.XXXXXX")"
    gh_file "$sha" CHANGELOG.md | changelog_section "$ver" > "$notes"
    if [ "$dry" -eq 1 ]; then
        rm -f "$notes"
        echo -e "${BLUE}▸ Would publish v${ver}${NC} on $RELEASE_BRANCH at ${sha:0:7}:"
        echo "    gh release create v$ver -R $RELEASE_REPO --target $sha --title v$ver --notes-file <CHANGELOG section $ver>"
        return 0
    fi
    if ! gh release create "v$ver" -R "$RELEASE_REPO" --target "$sha" --title "v$ver" --notes-file "$notes" >/dev/null; then
        rm -f "$notes"
        echo -e "${RED}✗ gh release create failed; v$ver is not published${NC}" >&2
        return 1
    fi
    rm -f "$notes"
    echo -e "${GREEN}${BOLD}✓ Published v${ver}${NC}: tag and GitHub Release on $RELEASE_BRANCH at ${sha:0:7}"
}

# ── Changelog helper ─────────────────────────────────────────────────
# CHANGELOG.md is repo-only (never mirrored into src/). On a real bump we roll
# its top "## Unreleased" section into "## <new-version> — <date>" and open a
# fresh empty Unreleased above it — the Keep-a-Changelog flow. An empty
# Unreleased is a warning, not a failure: ship stays biased toward action.
# awk-only, so release.sh gains no new dependency.
changelog_has_unreleased() { grep -qE '^## +Unreleased[[:space:]]*$' "$1"; }

roll_changelog() {
    local new_ver="$1" changelog="CHANGELOG.md" date_str body tmp
    [ -f "$changelog" ] || { echo -e "  ${YELLOW}(no CHANGELOG.md — skipping notes roll)${NC}"; return 0; }
    if ! changelog_has_unreleased "$changelog"; then
        echo -e "  ${YELLOW}CHANGELOG: no '## Unreleased' section — leaving CHANGELOG.md untouched.${NC}"
        return 0
    fi
    date_str="$(date +%Y-%m-%d)"
    # Body of the Unreleased section = lines between its heading and the next '## '.
    body="$(awk '
        /^## +Unreleased[[:space:]]*$/ {inu=1; next}
        inu && /^## / {inu=0}
        inu {print}
    ' "$changelog")"
    # "Real" content is any non-blank line that is not an HTML comment marker.
    if ! printf '%s\n' "$body" | grep -qvE '^[[:space:]]*($|<!--|-->)'; then
        echo -e "  ${YELLOW}CHANGELOG: '## Unreleased' has no entries — v$new_ver ships with an empty changelog section. Add notes before committing.${NC}"
    fi
    tmp="$(mktemp)"
    awk -v ver="$new_ver" -v d="$date_str" '
        /^## +Unreleased[[:space:]]*$/ && !done {
            print "## Unreleased"; print ""; print "## " ver " — " d; done=1; next
        }
        {print}
    ' "$changelog" > "$tmp" && mv "$tmp" "$changelog"
    echo -e "  ${BLUE}▸ CHANGELOG:${NC} rolled ## Unreleased -> ## $new_ver — $date_str"
}

# ── Suite and install gates ──────────────────────────────────────────
# A release ships only from a green full suite on the files it installs and a
# working fresh install (0.0.169 shipped with four red suite scripts). There is
# no bypass: the gates are the release.
SUITE_STAMP="docs/tmp/run-all.pass"
SUITE_LOG="docs/tmp/release-suite.log"

# clean_env CMD… — run CMD with none of the caller's SPRINTBIAS_* settings, which
# change command paths in an install.
clean_env() {
    local -a envs=(env)
    local v
    while IFS= read -r v; do envs+=(-u "$v"); done < <(compgen -e | grep '^SPRINTBIAS_' || true)
    "${envs[@]}" "$@"
}

# suite_stamp_state — "green" when docs/tmp/run-all.pass holds the release
# fingerprint of the files on disk now; otherwise why the suite must run.
suite_stamp_state() {
    local fp
    fp="$(sb_release_fingerprint "$PWD" 2>/dev/null || true)"
    if [ -z "$fp" ]; then echo "no git work tree to verify a stamp"
    elif [ ! -f "$SUITE_STAMP" ]; then echo "no $SUITE_STAMP"
    elif [ "$(cat "$SUITE_STAMP" 2>/dev/null)" = "$fp" ]; then echo "green"
    else echo "$SUITE_STAMP is stale (files changed since the green run)"
    fi
}

# install_gate — install src/ into a temp folder and run status and --version
# there; on a failure print the step's output and return 1. The trap removes
# the folder on every exit path.
INSTALL_TMP=""
install_gate() {
    local out step
    INSTALL_TMP="$(mktemp -d "${TMPDIR:-/tmp}/sprintbias-release.XXXXXX")"
    # A stop here also puts the previous release manifest back (MANIFEST_PENDING),
    # so an interrupted release never leaves unreleased src/ reading as released.
    trap 'rc=$?; rm -rf "$INSTALL_TMP"; [ "$rc" -eq 0 ] || manifest_pending_restore; exit $rc' EXIT
    trap 'rm -rf "$INSTALL_TMP"; manifest_pending_restore; exit 130' INT
    trap 'rm -rf "$INSTALL_TMP"; manifest_pending_restore; exit 143' TERM
    for step in setup status version; do
        case "$step" in
            setup)   out="$(clean_env bash ./setup.sh "$INSTALL_TMP" </dev/null 2>&1)" ;;
            status)  out="$(cd "$INSTALL_TMP" && clean_env bash ./sprint.sh status </dev/null 2>&1)" ;;
            version) out="$(cd "$INSTALL_TMP" && clean_env bash ./sprint.sh --version </dev/null 2>&1)" ;;
        esac || {
            case "$step" in
                setup)   echo -e "  ${RED}✗ ./setup.sh <temp folder> failed:${NC}" ;;
                status)  echo -e "  ${RED}✗ ./sprint.sh status failed in the fresh install:${NC}" ;;
                version) echo -e "  ${RED}✗ ./sprint.sh --version failed in the fresh install:${NC}" ;;
            esac
            printf '%s\n' "$out" | sed 's/^/    /'
            rm -rf "$INSTALL_TMP"
            return 1
        }
        [ "$step" = version ] && INSTALL_VERSION="$(printf '%s' "$out" | tail -1)"
    done
    rm -rf "$INSTALL_TMP"
    return 0
}

# ── Preflight: must be the SprintBias dev root ─────────────────────────
for required in "setup.sh" "src" "docs/sprintbias" "src/VERSION" "docs/tests/run-all.sh" "docs/tests/lib-release-src.sh"; do
    if [ ! -e "$required" ]; then
        echo -e "${RED}✗ Not in the SprintBias dev root (missing: $required)${NC}" >&2
        echo "  Run ./release.sh from the repository root." >&2
        exit 1
    fi
done

if [ "$PUBLISH" -eq 1 ]; then
    run_publish "$DRY_RUN"; exit $?
fi

# Fail fast on a malformed version BEFORE any files are touched — a bump we
# can't compute must not leave a half-done release behind. (Skipped when
# --no-bump, since the version is then irrelevant.)
if [ "$NO_BUMP" -eq 0 ] && ! bump_version "$(cat src/VERSION)" "$BUMP" >/dev/null 2>&1; then
    echo -e "${RED}✗ src/VERSION is not X.Y.Z: '$(cat src/VERSION)' — fix it or use --no-bump${NC}" >&2
    exit 1
fi

# shellcheck source=docs/tests/lib-release-src.sh
source docs/tests/lib-release-src.sh

# sb_setup FN [ARG…] — run one of setup.sh's release-install functions (its
# one named entry and the helpers it shares) in a subshell. Sourced, setup.sh
# defines its functions and installs nothing; src/VERSION is read then, so a
# call after the bump installs the new version.
sb_setup() { ( set +e +u +o pipefail; source ./setup.sh >/dev/null 2>&1 || exit 1; "$@" ); }
RECORD="$(sb_setup eval 'printf %s "$SB_RELEASE_RECORD"')"
[ -n "$RECORD" ] || { echo -e "${RED}✗ setup.sh has no release install (sb_release_install)${NC}" >&2; exit 1; }

# run_holder — "PID KIND START [SCOPE]" of a live work or ship run holding
# docs/tmp/run.lock, read the way status reads it (a dead pid is no holder).
run_holder() {
    [ -f docs/tmp/run.lock ] && [ -f docs/sprintbias/lib.sh ] || return 1
    ( set +e +u +o pipefail; . docs/sprintbias/lib.sh >/dev/null 2>&1 && sprintbias_run_holder 2>/dev/null )
}

# installed_changes — each installed file changed since the last release: it
# differs from the record and from src/, so the install would overwrite an
# edit. A file equal to src/ loses nothing, and a re-run after an install that
# stopped midway finds only such files. A recorded file src/ no longer ships
# (a retired template) is summed too, so an unchanged one is no edit. With no
# record, every installed file that differs from src/ counts: nothing says
# which copy is newer, so neither is overwritten. One path per line.
installed_changes() {
    {
        sb_setup sb_release_sums
        if [ -f "$RECORD" ]; then
            sed -n 's/^[^#][^ ]* [^ ]* //p' "$RECORD" | while IFS= read -r p; do
                [ -f "$p" ] && cksum "$p" || true
            done
        fi
    } | LC_ALL=C sort -u | awk -v rec="$RECORD" '
        function path(l) { sub(/^[^ ]* [^ ]* /, "", l); return l }
        BEGIN { while ((getline l < rec) > 0) if (l !~ /^#/) { split(l, a, " "); want[path(l)] = a[1] " " a[2] } }
        { p = path($0); have[p] = 1; if (!(p in want) || want[p] != $1 " " $2) print p }
        END { for (p in want) if (!(p in have)) print p }
    ' | while IFS= read -r p; do
        if [ -f "$p" ]; then
            [ -f "src/$p" ] && cmp -s "$p" "src/$p" && continue
        else
            [ -f "src/$p" ] || continue
        fi
        printf '%s\n' "$p"
    done | LC_ALL=C sort -u
}

# install_preview — what installing src/ here replaces, one "~ + -" line per
# file; prints nothing when the installed copy already matches src/.
install_preview() {
    local list rel
    list="$(sb_setup sb_release_files src)"
    while IFS= read -r rel; do
        [ -n "$rel" ] || continue
        if [ ! -f "$rel" ]; then echo "  + $rel (new)"
        elif ! cmp -s "src/$rel" "$rel"; then echo "  ~ $rel (edited)"
        fi
    done <<< "$list"
    {
        sb_setup sb_release_files .
        if [ -f "$RECORD" ]; then
            sed -n 's/^[^#][^ ]* [^ ]* //p' "$RECORD" | while IFS= read -r rel; do
                [ -f "$rel" ] && printf '%s\n' "$rel" || true
            done
        fi
    } | LC_ALL=C sort -u | LC_ALL=C comm -23 - <(printf '%s\n' "$list") | sed 's/^\(.*\)$/  - \1 (removed: src\/ no longer ships it)/'
}

# verify_installed — the byte check: every file src/ ships equals its
# installed copy, and docs/sprintbias/ holds nothing src/ lacks.
verify_installed() {
    local list rel bad=0
    list="$(sb_setup sb_release_files src)"
    while IFS= read -r rel; do
        cmp -s "src/$rel" "$rel" || { echo -e "  ${RED}MISMATCH: $rel != src/$rel${NC}"; bad=1; }
    done <<< "$list"
    while IFS= read -r rel; do
        [ -n "$rel" ] && { echo -e "  ${RED}EXTRA: $rel is not in src/${NC}"; bad=1; }
    done < <(sb_setup sb_release_files . | LC_ALL=C comm -23 - <(printf '%s\n' "$list"))
    return "$bad"
}

# ── A live run keeps its framework ───────────────────────────────────
# The SprintBias running a build is never the one being replaced: a work or
# ship run holding docs/tmp/run.lock stops the release before it changes a file.
LIVE_NOTE=""
if holder="$(run_holder)" && [ -n "$holder" ]; then
    read -r h_pid h_kind h_started h_scope <<< "$holder"
    if [ "$DRY_RUN" -eq 1 ]; then
        LIVE_NOTE="▸ A real release would stop now: a $h_kind${h_scope:+ $h_scope} run (pid $h_pid, started $h_started) is live in this checkout."
    else
        echo -e "${RED}✗ A $h_kind${h_scope:+ $h_scope} run (pid $h_pid, started $h_started) is live in this checkout; nothing was released. Let it finish, then re-run ./release.sh.${NC}" >&2
        exit 1
    fi
fi

echo -e "${BOLD}SprintBias — release${NC}"
[ "$DRY_RUN" -eq 1 ] && echo -e "${YELLOW}(dry run — no files will change)${NC}"
[ -n "$LIVE_NOTE" ] && echo -e "${YELLOW}$LIVE_NOTE${NC}"
echo ""

[ "$NO_BUMP" -eq 0 ] && NEXT_VERSION="$(bump_version "$(cat src/VERSION)" "$BUMP")"

# Every file the release manifest names must be in src/.
for f in "${ROOT_FILES[@]}" "${TEMPLATE_FILES[@]}"; do
    [ -f "src/$f" ] || { echo -e "${RED}✗ src/$f is missing; nothing was installed. Restore it in src/, then re-run ./release.sh.${NC}" >&2; exit 1; }
done
[ -f src/docs/sprintbias/lib.sh ] || { echo -e "${RED}✗ src/docs/sprintbias/lib.sh is missing; nothing was installed. Restore it in src/, then re-run ./release.sh.${NC}" >&2; exit 1; }
# An edit made in the installed copy, not in src/, is never overwritten.
changed="$(installed_changes)"
if [ -n "$changed" ] && [ ! -f "$RECORD" ]; then
    echo -e "${RED}✗ $RECORD is missing, and the installed copy differs from src/ in the files below, so a release cannot tell which copy is newer; nothing was released. Restore $RECORD from git, or make each file match in both copies, then re-run ./release.sh:${NC}" >&2
    printf '%s\n' "$changed" | sed 's/^/    /' >&2
    exit 1
elif [ -n "$changed" ]; then
    echo -e "${RED}✗ The installed copy changed since the last release; nothing was released. Move each edit into src/ (or drop it), then re-run ./release.sh:${NC}" >&2
    printf '%s\n' "$changed" | sed 's/^/    /' >&2
    exit 1
fi
echo -e "${BLUE}▸ Install src/ into this repo:${NC}"
preview="$(install_preview)"
if [ -n "$preview" ]; then
    printf '%s\n' "$preview"
    echo -e "  ${YELLOW}$(printf '%s\n' "$preview" | wc -l | tr -d ' ') path(s) will change${NC}"
else
    echo "  (none — the installed copy already matches src/)"
fi
echo ""

if [ "$DRY_RUN" -eq 1 ]; then
    # Preview the release gates read-only so a dry run is a FULL preview: the
    # distribution the real run would gate is src/.
    gate_preview="$(scan_legacy src | sort -u)"
    orphan_preview="$(find_orphan_frameworks)"
    if [ -n "$gate_preview" ] || [ -n "$orphan_preview" ]; then
        echo -e "${YELLOW}▸ Release gates would BLOCK this release:${NC}"
        [ -n "$gate_preview" ]   && { echo "  legacy references:";     echo "$gate_preview"   | sed 's/^/    /'; }
        [ -n "$orphan_preview" ] && { echo "  orphan framework dirs:"; echo "$orphan_preview" | sed 's/^/    /'; }
    else
        echo -e "${GREEN}▸ Release gates: clean (no legacy refs, no orphan framework dirs)${NC}"
    fi
    echo ""
    suite_state="$(suite_stamp_state)"
    if [ "$suite_state" = green ]; then
        echo -e "${GREEN}▸ Suite gate: green — $SUITE_STAMP matches these files; the suite would not rerun${NC}"
    else
        echo -e "${YELLOW}▸ Suite gate: would run bash docs/tests/run-all.sh ($suite_state)${NC}"
    fi
    echo -e "${BLUE}▸ Install gate:${NC} would install src/ into a temp folder (after writing src/.release-manifest) and run ./sprint.sh status and --version"
    echo ""
    CUR="$(cat src/VERSION)"
    if [ "$NO_BUMP" -eq 0 ]; then
        echo -e "${BLUE}▸ Version:${NC} $CUR -> $(bump_version "$CUR" "$BUMP" 2>/dev/null || echo '?')"
        if [ -f CHANGELOG.md ] && changelog_has_unreleased CHANGELOG.md; then
            echo -e "${BLUE}▸ CHANGELOG:${NC} would roll ## Unreleased -> ## $(bump_version "$CUR" "$BUMP" 2>/dev/null || echo '?') — $(date +%Y-%m-%d)"
        else
            echo -e "${YELLOW}▸ CHANGELOG:${NC} no '## Unreleased' section — would leave CHANGELOG.md untouched"
        fi
    fi
    echo ""
    if [ "$NO_BUMP" -eq 0 ]; then
        echo -e "${BLUE}▸ Then:${NC} install with ./setup.sh <project>; optional: push main, then ./release.sh publish (tags v${NEXT_VERSION}, creates the GitHub Release)"
    else
        echo -e "${BLUE}▸ Publish:${NC} none (--no-bump installs only)"
    fi
    echo ""
    echo -e "${YELLOW}Dry run complete. Re-run without --dry-run to apply.${NC}"
    exit 0
fi

# ── Suite gate: a green full suite on the files about to ship ────────
# Before any change, so a red suite leaves src/, src/VERSION and the installed
# copy as they were.
echo -e "${BLUE}▸ Suite gate…${NC}"
suite_state="$(suite_stamp_state)"
if [ "$suite_state" = green ]; then
    echo -e "  ${GREEN}✓ Full suite green on these files ($SUITE_STAMP)${NC}"
else
    echo "  Running bash docs/tests/run-all.sh ($suite_state); log: $SUITE_LOG"
    mkdir -p "$(dirname "$SUITE_LOG")"
    if ! bash docs/tests/run-all.sh </dev/null > "$SUITE_LOG" 2>&1; then
        echo -e "  ${RED}✗ The full suite is red — refusing to ship.${NC}" >&2
        failed="$(awk '/^  Failed:/ {on=1; next} on && /^    - / {sub(/^    - /, ""); print; next} on && /^  [^ ]/ {on=0}' "$SUITE_LOG")"
        if [ -n "$failed" ]; then
            echo "  Failing scripts:" >&2
            printf '%s\n' "$failed" | sed 's/^/    - /' >&2
        else
            tail -15 "$SUITE_LOG" | sed 's/^/    /' >&2
        fi
        echo -e "${YELLOW}  (src/, src/VERSION and the installed copy are unchanged. Full output: $SUITE_LOG)${NC}" >&2
        exit 1
    fi
    echo -e "  ${GREEN}✓ Full suite green${NC}"
fi
echo ""

# ── Release gates over the WHOLE distribution ────────────────────────
# These prove the ENTIRE shipped src/ is correct — including the files only
# src/ holds (.github, .gitignore.template) and any sibling a rename left
# behind. They would have caught both bugs this tool once shipped: a stale
# "5DayDocs" brand in gitignored pointer files, and an orphaned src/docs/5day/.
echo -e "${BLUE}▸ Gating the distribution (legacy refs, orphan dirs)…${NC}"
GATE_FAIL=0

legacy_hits="$(scan_legacy src)"
if [ -n "$legacy_hits" ]; then
    echo -e "  ${RED}Legacy references in the distribution:${NC}"
    echo "$legacy_hits" | sed 's/^/    /'
    GATE_FAIL=1
fi

orphans="$(find_orphan_frameworks)"
if [ -n "$orphans" ]; then
    echo -e "  ${RED}Orphan framework dir(s) no manifest entry produces:${NC}"
    echo "$orphans" | sed 's/^/    /'
    echo -e "  ${YELLOW}(a rename left these behind — delete them, then re-run ./release.sh)${NC}"
    GATE_FAIL=1
fi

# Every file only src/ holds must be git-TRACKABLE, not just present on disk:
# a file the repo's .gitignore silently ignores is missing from any clone, so
# setup.sh installs a broken tree (how the src/ AI-pointer files once got
# eaten by an unanchored pattern). git check-ignore prints any ignored path.
SHIP_MUST_TRACK=(
    src/.github
    src/.gitignore.template
    src/.release-manifest
)
if command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
    ignored_shipped="$(git check-ignore "${SHIP_MUST_TRACK[@]}" 2>/dev/null || true)"
    if [ -n "$ignored_shipped" ]; then
        echo -e "  ${RED}Shipped file(s) are git-ignored — absent from any clone:${NC}"
        echo "$ignored_shipped" | sed 's/^/    /'
        echo -e "  ${YELLOW}(an over-broad .gitignore pattern matches these — anchor it to the repo root with a leading \"/\")${NC}"
        GATE_FAIL=1
    fi
fi

if [ "$GATE_FAIL" -ne 0 ]; then
    echo -e "${RED}✗ Distribution gate failed — refusing to ship. Fix the above, then re-run.${NC}" >&2
    echo -e "${YELLOW}  (the version was NOT bumped and nothing was installed.)${NC}" >&2
    exit 1
fi
echo -e "  ${GREEN}✓ No legacy references, no orphan framework dirs${NC}"
echo ""

# ── Install gate: the new src/ installs and runs ─────────────────────
# After every distribution gate, before the bump: a broken install leaves the
# version, CHANGELOG.md and the installed copy alone.
# The release manifest is written first, so the gate installs the way a
# project does: setup.sh installs only a src/ that matches it. A stop before
# the bump puts the previous manifest back.
MANIFEST="src/.release-manifest"
MANIFEST_PREV=""
[ -f "$MANIFEST" ] && MANIFEST_PREV="$(cat "$MANIFEST")"
manifest_restore() {
    MANIFEST_PENDING=0
    if [ -n "$MANIFEST_PREV" ]; then printf '%s\n' "$MANIFEST_PREV" > "$MANIFEST"; else rm -f "$MANIFEST"; fi
}
# Ctrl-C or a kill between this write and the bump restores it too (install_gate's traps).
manifest_pending_restore() { [ "${MANIFEST_PENDING:-0}" != 1 ] || manifest_restore; }
MANIFEST_PENDING=1
if ! sb_setup sb_manifest_write; then
    echo -e "${RED}✗ Could not write $MANIFEST — refusing to ship.${NC}" >&2
    manifest_restore
    exit 1
fi
echo -e "${BLUE}▸ Install gate (setup.sh into a temp folder)…${NC}"
INSTALL_VERSION=""
if ! install_gate; then
    manifest_restore
    echo -e "${RED}✗ Install gate failed — refusing to ship. Fix the above, then re-run.${NC}" >&2
    echo -e "${YELLOW}  (the version was NOT bumped and nothing was installed.)${NC}" >&2
    exit 1
fi
echo -e "  ${GREEN}✓ Fresh install works: ./sprint.sh status and --version (${INSTALL_VERSION})${NC}"
echo ""

# ── A live run keeps its framework, again ────────────────────────────
# The suite gate can run for minutes: a work or ship run started meanwhile
# stops the release here, before the bump and the install change a file.
if holder="$(run_holder)" && [ -n "$holder" ]; then
    read -r h_pid h_kind h_started h_scope <<< "$holder"
    manifest_restore
    echo -e "${RED}✗ A $h_kind${h_scope:+ $h_scope} run (pid $h_pid, started $h_started) started during the gates and is live in this checkout; nothing was released. Let it finish, then re-run ./release.sh.${NC}" >&2
    exit 1
fi

# ── Bump the version (only after every gate has passed) ──────────────
MANIFEST_PENDING=0
CUR_VERSION="$(cat src/VERSION)"
if [ "$NO_BUMP" -eq 1 ]; then
    echo -e "${BLUE}▸ Version:${NC} $CUR_VERSION (unchanged — --no-bump)"
else
    NEW_VERSION="$(bump_version "$CUR_VERSION" "$BUMP")"
    printf '%s' "$NEW_VERSION" > src/VERSION
    sb_setup sb_manifest_write || { echo -e "${RED}✗ Could not write $MANIFEST after the bump; re-run ./release.sh --no-bump.${NC}" >&2; exit 1; }
    echo -e "${BLUE}▸ Version:${NC} $CUR_VERSION -> ${GREEN}$NEW_VERSION${NC} ($BUMP)"
    roll_changelog "$NEW_VERSION"
fi
echo ""

# ── Install src/ into this repo, then the byte check ─────────────────
# setup.sh's one named entry: the way an install lays down a project's
# framework, minus everything the project owns. A failure names the file and
# leaves the previous install whole; ./release.sh --no-bump finishes it.
echo -e "${BLUE}▸ Installing src/ into this repo (setup.sh sb_release_install)…${NC}"
if ! sb_setup sb_release_install; then
    echo -e "${YELLOW}  (src/VERSION is $(cat src/VERSION); re-run ./release.sh --no-bump to install it.)${NC}" >&2
    exit 1
fi
if ! verify_installed; then
    echo -e "${RED}✗ The installed copy does not match src/. Re-run ./release.sh --no-bump.${NC}" >&2
    exit 1
fi
echo -e "  ${GREEN}✓ The installed copy matches src/ byte for byte${NC}"
echo ""

# ── Done ─────────────────────────────────────────────────────────────
if [ "$NO_BUMP" -eq 1 ]; then
    echo -e "${GREEN}${BOLD}✓ Installed v$(cat src/VERSION).${NC} --no-bump publishes nothing."
    exit 0
fi
echo -e "${GREEN}${BOLD}✓ v${NEW_VERSION} is installed here and ready.${NC} Next:"
echo "  Test it:  ./setup.sh <project>"
echo "  Publish (optional): push main, then ./release.sh publish   (tags v${NEW_VERSION}, creates the GitHub Release)"
