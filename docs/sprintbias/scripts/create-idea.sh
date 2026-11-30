#!/usr/bin/env bash
set -euo pipefail

# create-idea.sh — Create an idea. See: ./sprint.sh help newidea

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# ── Helper: create idea file from template ─────────────────────────
create_idea_file() {
    local name="$1"

    # This function's stdout is the return channel (it prints the file path),
    # so every diagnostic must go to stderr or it is swallowed by the caller's
    # command substitution.
    local kebab
    kebab=$(sprintbias_slug "$name") || {
        echo -e "${RED}ERROR: Name has no letters or numbers to build a filename from.${NC}" >&2
        exit 1
    }

    local idea_file="docs/ideas/${kebab}.md"

    # Honest collision: name the resulting slug. If the name was truncated
    # (sprintbias_slug printed a note above), the user sees the two together —
    # two long names can collapse to the same 50-char slug.
    if [ -f "$idea_file" ]; then
        echo -e "${YELLOW}WARNING: Idea '$kebab' already exists at $idea_file${NC}" >&2
        exit 1
    fi

    local template_file="docs/ideas/.TEMPLATE-idea.md"
    copy_template "$template_file" "$idea_file" || exit 1

    local created_date
    created_date=$(date +%Y-%m-%d)

    sed_inplace "s/\[IDEA-NAME\]/$(sed_escape "$name")/g" "$idea_file"
    sed_inplace "s/YYYY-MM-DD/$created_date/g" "$idea_file"

    git add "$idea_file" 2>/dev/null || true

    echo "$idea_file"
}

# ── With argument: fast template creation ──────────────────────────
if [ -n "${1:-}" ]; then
    IDEA_FILE=$(create_idea_file "$1")
    echo -e "${GREEN}Created idea: $IDEA_FILE${NC}"
    echo ""
    echo "Next: Fill the sections top to bottom — open the idea up first, then close it down."
    exit 0
fi

# ── Without argument: AI-assisted Q&A ──────────────────────────────
# No CLI-presence check: emit mode prints the prompt for the surrounding agent
# when no binary is installed (or already inside a session). Bailing here would
# break that path — same reason create-feature.sh has no such check.

echo "▸ Starting idea refinement session..."
echo ""

_MODEL="$(sprintbias_tier_model IDEA)"
_model_args=()
[ -n "$_MODEL" ] && _model_args=(--model "$_MODEL")

_ORIENT="$(sprintbias_orient session)"

# Live multi-turn Q&A needs an interactive-capable CLI on a real TTY. When exec
# cannot offer one, degrade to a single pass and say so (same contract as chat).
if [ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok; then
  echo -e "${YELLOW}Note: a live idea session needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Doing a single refinement pass instead. For the full experience, see ./sprint.sh help chat${NC}"
  echo ""
fi

TEMPLATE_FILE="docs/ideas/.TEMPLATE-idea.md"
APPEND_PROMPT="You are a thinking partner helping a colleague turn a raw idea into features ready to build.
${_ORIENT}

Read docs/sprintbias/ai/feynman-method.md and run its protocol: draft all nine
sections first, then refine them with the person one question at a time.

WHEN THE SECTIONS ARE SETTLED:
1. Ask the person for an idea name (short, descriptive, kebab-case-friendly).
2. Create the idea file:
   - Copy the template at $TEMPLATE_FILE to docs/ideas/<kebab-case-name>.md
   - Replace [IDEA-NAME] with the idea name
   - Replace YYYY-MM-DD with today's date
   - Fill every section from the conversation
   - Put any notes, documents or links the idea came from on the **Sources:** line
   - Stage the file with git add
3. Check the \"Ready to build?\" list in feynman-method.md ## After the Session.
4. Tell the person the file path and which checks are met vs. not met.

Write in plain English throughout. Create files only under docs/ideas/."

sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash" \
  --name "newidea" \
  "Start the idea refinement session."
