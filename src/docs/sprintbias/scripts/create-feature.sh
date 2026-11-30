#!/usr/bin/env bash
set -euo pipefail

# create-feature.sh — Create a feature. See: ./sprint.sh help newfeature

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# ── Helper: create feature file from template ───────────────────────
create_feature_file() {
    local name="$1"

    # This function's stdout is the return channel (it prints the file path),
    # so every diagnostic must go to stderr or it is swallowed by the caller's
    # command substitution.
    local kebab
    kebab=$(sprintbias_slug "$name") || {
        echo -e "${RED}ERROR: Name has no letters or numbers to build a filename from.${NC}" >&2
        exit 1
    }

    local feature_file="docs/features/${kebab}.md"

    # Honest collision: name the resulting slug. If the name was truncated
    # (sprintbias_slug printed a note above), the user sees the two together —
    # two long names can collapse to the same 50-char slug.
    if [ -f "$feature_file" ]; then
        echo -e "${YELLOW}WARNING: Feature '$kebab' already exists at $feature_file${NC}" >&2
        exit 1
    fi

    local template_file="docs/features/.TEMPLATE-feature.md"
    copy_template "$template_file" "$feature_file" || exit 1

    local created_date
    created_date=$(date +%Y-%m-%d)

    sed_inplace "s/\[FEATURE-NAME\]/$(sed_escape "$name")/g" "$feature_file"
    sed_inplace "s/YYYY-MM-DD/$created_date/g" "$feature_file"

    git add "$feature_file" 2>/dev/null || true

    echo "$feature_file"
}

# ── With argument: fast template creation ───────────────────────────
if [ -n "${1:-}" ]; then
    FEATURE_FILE=$(create_feature_file "$1")
    echo -e "${GREEN}Created feature: $FEATURE_FILE${NC}"
    echo ""
    echo "Next: Edit the file to say who uses it, what they can do, and how we'll know it works."
    exit 0
fi

# ── Without argument: AI-assisted Q&A ───────────────────────────────

echo "▸ Starting feature definition Q&A..."
echo ""

_MODEL="$(sprintbias_tier_model FEATURE)"
_model_args=()
[ -n "$_MODEL" ] && _model_args=(--model "$_MODEL")

_ORIENT="$(sprintbias_orient session)"

# Live multi-turn Q&A needs an interactive-capable CLI on a real TTY. When exec
# cannot offer one, degrade to a single pass and say so (same contract as chat).
if [ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok; then
  echo -e "${YELLOW}Note: a live feature Q&A needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Doing a single definition pass instead. For the full experience, see ./sprint.sh help chat${NC}"
  echo ""
fi

TEMPLATE_FILE="docs/features/.TEMPLATE-feature.md"
APPEND_PROMPT="You are a product-minded developer helping a colleague define a new feature through conversation.
${_ORIENT}

YOUR GOAL: Through a focused Q&A, gather enough information to create a well-defined feature document. You will create the file when you have what you need.

HOW TO CONDUCT THE SESSION:

1. START by greeting the user briefly and asking:
   \"What feature would you like to define? Give me a short name and 1-2 sentences on what it does.\"

2. AFTER their answer, ask follow-up questions ONE AT A TIME. Each question should:
   - Target a specific gap in the feature definition
   - Include a best-practice suggestion when relevant, formatted as: \"(Best practice: [recommendation])\"
   - Be concise — no long preambles

   Ask about these areas in order, skipping any already answered:
   a. WHO uses it? What's their situation? → Who uses it
   b. What can they do with it? One checkable line each, \"A customer can…\" → What they can do
   c. How will you know it works? Include speed, security or accessibility needs → How we'll know it works
   d. What is left out of this version on purpose? → Not in this version

3. WHEN YOU HAVE ENOUGH (typically 4-6 questions), tell the user:
   \"I have enough to write this up. Here's what I'll put in the feature:\"
   Show them a preview of: What it is, Who uses it, What they can do, How we'll know it works, and Not in this version.

4. AFTER the user confirms (or adjusts), create the feature file:
   - Copy the template at $TEMPLATE_FILE to docs/features/<kebab-case-name>.md
   - Replace [FEATURE-NAME] with the feature name
   - Replace YYYY-MM-DD with today's date
   - Fill in What it is, Who uses it, What they can do, How we'll know it works, and Not in this version from the conversation
   - Write every \"What they can do\" and \"How we'll know it works\" line so a test could check it; tasks carry them into their Done when
   - Replace the placeholders in the sections you fill (the \"A ___ can ___\" stub, the blank checkbox under How we'll know it works, the empty - lines)
   - Leave Tasks and Notes with their template placeholders — tasks get linked as they are created
   - Stage the file with git add

5. TELL the user the feature has been created and show the file path.

RULES:
- Ask ONE question at a time. Wait for the answer before asking the next.
- Keep the conversation moving — build on what the user said with the next question.
- Write in plain English throughout. Focus on what users experience, not implementation.
- You may only create files under docs/features/. Do not modify any other files.
- Do not write code or design the implementation — only define the feature."

sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash" \
  --name "newfeature" \
  "Start the feature definition Q&A session."
