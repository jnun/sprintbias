#!/usr/bin/env bash
set -euo pipefail

# create-bug.sh — Report a bug. See: ./sprint.sh help newbug

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# Get the bug description from the command line argument
DESCRIPTION="${1:-}"
if [ -z "$DESCRIPTION" ]; then
    echo "Usage: $0 \"Brief description of the bug\""
    echo ""
    echo "Examples:"
    echo "  $0 \"Login button unresponsive on mobile\""
    echo "  $0 \"Dashboard shows wrong date format\""
    exit 1
fi

# Convert to a filename-safe slug; reject descriptions with no slug-able text.
KEBAB_CASE_DESC=$(sprintbias_slug "$DESCRIPTION") || {
    echo -e "${RED}ERROR: Description has no letters or numbers to build a filename from.${NC}"
    echo "Provide a description with at least one alphanumeric character."
    exit 1
}

# Serialize ID allocation so concurrent creates never draw the same ID.
sprintbias_lock

# Read highest bug ID and increment with error handling
NEW_ID=$(alloc_id BUG_ID 'docs/bugs/[0-9]*-*.md') || {
    echo -e "${RED}ERROR: cannot write $SPRINTBIAS_DOC_STATE (read-only tree or permission denied)${NC}"
    exit 1
}

FILENAME=$(printf "%d-%s.md" "$NEW_ID" "$KEBAB_CASE_DESC")

# No bug file may already own this ID, whatever its slug. alloc_id reconciles
# the counter with disk, so this should never fire — if it does,
# two files share a numeric prefix by hand.
# Glob-loop (not `ls | head`) so an unmatched pattern can't trip pipefail.
DUP=""
for existing in docs/bugs/"${NEW_ID}"-*.md; do
    [ -e "$existing" ] && { DUP="$existing"; break; }
done
if [ -n "$DUP" ]; then
    echo -e "${RED}ERROR: bug ID ${NEW_ID} already exists: ${DUP}${NC}"
    echo "Two files share id $NEW_ID by hand: ./sprint.sh validate names them."
    exit 1
fi

# Read template and substitute placeholders
TEMPLATE_FILE="docs/bugs/.TEMPLATE-bug.md"
copy_template "$TEMPLATE_FILE" "docs/bugs/$FILENAME" || exit 1

CREATED_DATE=$(date +%Y-%m-%d)

sed_inplace "s/\[ID\]/$NEW_ID/g" "docs/bugs/$FILENAME"
sed_inplace "s/\[Brief Description\]/$(sed_escape "$DESCRIPTION")/g" "docs/bugs/$FILENAME"
sed_inplace "s/YYYY-MM-DD/$CREATED_DATE/g" "docs/bugs/$FILENAME"

# Record the id in the project state file.
bump_doc_state BUG_ID "$NEW_ID"
sprintbias_unlock

# Verify bug file was created successfully
if [ ! -f "docs/bugs/$FILENAME" ]; then
    echo -e "${RED}ERROR: Bug file was not created${NC}"
    exit 1
fi

# Stage the changes (skip gracefully if not in a git repo)
git add "$SPRINTBIAS_DOC_STATE" "docs/bugs/$FILENAME" 2>/dev/null || true

echo -e "${GREEN}Created bug: docs/bugs/$FILENAME${NC}"
echo ""
echo "Next: Fill in the severity, problem description, and steps to reproduce."
