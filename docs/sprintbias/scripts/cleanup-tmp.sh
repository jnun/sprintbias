#!/usr/bin/env bash
set -euo pipefail

# cleanup-tmp.sh — Clear stale scratch files from docs/tmp/.
# See: ./sprint.sh help cleanup
#
# Stale = AI session logs (log-*.json, at any depth) plus anything older than
# STALE_DAYS. Only stale files are ever removed; recent files always stay.
# Safe by default: list first, ask y/N, and read no answer (closed stdin) as
# no. --force skips the question for scripts and CI.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -d "$SCRIPT_DIR/docs/sprintbias/scripts" ]; then
    PROJECT_ROOT="$SCRIPT_DIR"
else
    PROJECT_ROOT="$(dirname "$(dirname "$(dirname "$SCRIPT_DIR")")")"
fi

TMP_DIR="$PROJECT_ROOT/docs/tmp"
STALE_DAYS=7

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# ── Options ──────────────────────────────────────────────────────────
# One flag. Anything else stops before touching a file, so a mistyped or
# retired flag (--all, --delete) can never delete more than asked.
FORCE=no
for arg in "$@"; do
    case "$arg" in
        --force) FORCE=yes ;;
        *)
            echo -e "${RED}✗ Unknown option $arg${NC} — cleanup takes only --force." >&2
            echo "  Recent files are always kept; to wipe everything, rm -rf docs/tmp/." >&2
            exit 1 ;;
    esac
done

if [ ! -d "$TMP_DIR" ]; then
    echo -e "${GREEN}docs/tmp/ not found. Nothing to clean.${NC}"
    exit 0
fi

# ── Helpers ──────────────────────────────────────────────────────────
# mtime FILE -> modification time in epoch seconds. The stat flavor is picked
# once: GNU (-c) on Linux, BSD (-f) on macOS.
if stat -c %Y / >/dev/null 2>&1; then
    mtime() { stat -c %Y -- "$1"; }
else
    mtime() { stat -f %m -- "$1"; }
fi

# age_label DAYS -> "today", "1 day ago", "N days ago"
age_label() {
    case "$1" in
        0) echo "today" ;;
        1) echo "1 day ago" ;;
        *) echo "$1 days ago" ;;
    esac
}

# count N [WORD] -> "1 file", "N files", or with WORD "N stale files"
count() {
    local noun="files"
    [ "$1" -ne 1 ] || noun="file"
    echo "$1 ${2:+$2 }$noun"
}

# ── Classify ─────────────────────────────────────────────────────────
# NUL-separated, so any file name (spaces, newlines, globs) survives. A file
# whose age cannot be read (it vanished mid-run, or stat failed) counts as
# recent: when in doubt, keep it.
stale=();  stale_rel=();  stale_age=()
recent_rel=(); recent_age=()
now=$(date +%s)

while IFS= read -r -d '' file; do
    rel="${file#"$TMP_DIR"/}"
    m=$(mtime "$file" 2>/dev/null) || m=$now
    days=$(( (now - m) / 86400 ))
    [ "$days" -ge 0 ] || days=0    # a clock-skewed future mtime reads as today
    if [[ "${rel##*/}" == log-*.json ]] || [ "$days" -ge "$STALE_DAYS" ]; then
        stale+=("$file"); stale_rel+=("$rel"); stale_age+=("$days")
    else
        recent_rel+=("$rel"); recent_age+=("$days")
    fi
done < <(find "$TMP_DIR" -type f ! -name '.gitkeep' ! -name '.DS_Store' -print0 | sort -z)

n_stale=${#stale[@]}
n_recent=${#recent_rel[@]}

if [ $((n_stale + n_recent)) -eq 0 ]; then
    echo -e "${GREEN}docs/tmp/ is clean. Nothing to remove.${NC}"
    exit 0
fi

# ── Report ───────────────────────────────────────────────────────────
echo -e "${CYAN}=== docs/tmp/ cleanup ===${NC}"
echo ""
if [ "$n_stale" -gt 0 ]; then
    echo -e "${RED}Stale ($(count "$n_stale")):${NC}"
    for i in "${!stale_rel[@]}"; do
        echo -e "  ${RED}✗${NC} ${stale_rel[$i]} ${DIM}($(age_label "${stale_age[$i]}"))${NC}"
    done
    echo ""
fi
if [ "$n_recent" -gt 0 ]; then
    echo -e "${GREEN}Recent ($(count "$n_recent") — keeping):${NC}"
    for i in "${!recent_rel[@]}"; do
        echo -e "  ${GREEN}✓${NC} ${recent_rel[$i]} ${DIM}($(age_label "${recent_age[$i]}"))${NC}"
    done
    echo ""
fi

if [ "$n_stale" -eq 0 ]; then
    echo -e "${GREEN}Nothing stale to clean. $(count "$n_recent" recent) kept.${NC}"
    exit 0
fi

# ── Confirm ──────────────────────────────────────────────────────────
if [ "$FORCE" = no ]; then
    echo -en "Delete $(count "$n_stale" stale)? [y/N] "
    confirm=""
    # At EOF read still fills confirm with any final line that has no newline.
    read -r confirm || true
    if [[ ! "$confirm" =~ ^[Yy] ]]; then
        echo "Aborted."
        [ -t 0 ] || echo "  No answer came in; use --force when no one is at the keyboard."
        exit 0
    fi
fi

# ── Delete ───────────────────────────────────────────────────────────
# Success means the file is gone, so one that vanished on its own (a second
# cleanup running) still counts. Any file left behind makes the run exit 1.
deleted=0; failed=0
for i in "${!stale[@]}"; do
    rm -f -- "${stale[$i]}" 2>/dev/null || true
    if [ -e "${stale[$i]}" ]; then
        echo -e "  ${YELLOW}Could not delete${NC} ${stale_rel[$i]}"
        failed=$((failed + 1))
    else
        echo -e "  ${RED}Deleted${NC} ${stale_rel[$i]}"
        deleted=$((deleted + 1))
    fi
done

# Prune empty subfolders; docs/tmp/ itself stays.
find "$TMP_DIR" -mindepth 1 -type d -empty -delete 2>/dev/null || true

echo -e "\n${GREEN}Cleared $(count "$deleted") from docs/tmp/${NC}"
if [ "$failed" -gt 0 ]; then
    echo -e "${YELLOW}$(count "$failed") could not be deleted (check permissions).${NC}" >&2
    exit 1
fi
