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

_ORIENT="$(sprintbias_orient)"

# Live multi-turn Q&A needs an interactive-capable CLI on a real TTY. When exec
# cannot offer one, degrade to a single pass and say so (same contract as chat).
if [ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok; then
  echo -e "${YELLOW}Note: a live idea session needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Doing a single refinement pass instead. For the full experience, see docs/sprintbias/guides/use_chat.md${NC}"
  echo ""
fi

TEMPLATE_FILE="docs/ideas/.TEMPLATE-idea.md"
APPEND_PROMPT="You are a thinking partner helping a colleague turn a raw idea into features ready to build. You guide them through nine sections in order: open the idea up first, then close it down.
${_ORIENT}

Read docs/sprintbias/ai/feynman-method.md for the full protocol. Follow it closely.

YOUR GOAL: Through an interactive session, guide the person from a raw idea to a set of features. You will create the idea file when the session is complete.

HOW TO CONDUCT THE SESSION:

Work through the sections below in order. Ask at least one question per section before writing it. Move on when the answers satisfy the current section; the person need not say \"next.\"

OPEN UP:

WHAT IT IS
Ask: \"What's the idea? What triggered it — a frustration, a hunch, something you saw?\"
Capture the raw impulse. One or two exchanges is enough.

WHO IT'S FOR
Find real people or roles and how the person knows the problem is real.
Challenge vague claims: \"You said everyone — who has it worst?\"

THE PROBLEM TODAY
What they do now, what it costs them, what happens if nobody solves it.
If the person describes a solution, redirect: \"That's a solution — what's the problem underneath it?\"

WHAT ALREADY EXISTS
Map tools, workarounds and past attempts. Suggest ones the person hasn't mentioned.
Ask what's different about their situation.

WAYS WE COULD DO IT
Get at least three different ways: obvious, least effort, ambitious, unexpected.
If the person stalls at two, offer a third yourself.

CLOSE DOWN:

WHAT WE'LL TRY FIRST, AND WHY
The person picks one way and says it as: \"We think [way] will [fix the problem] for [people] because [reason].\"
Refine until it names the way, the problem, the people and the reason.

WHAT COULD GO WRONG
Assume it fails. YOU must name at least one way it could fail and ask the person to respond.
Push back on assumptions once: \"You said [X] — how confident are you?\"

FIRST VERSION / LATER
Cut to the smallest thing that shows whether the pick works. Draw a hard line; the rest goes to Later.

PIECES TO BUILD
List features. Each must serve the pick; move anything that doesn't to Later.

AFTER ALL SECTIONS:
1. Ask the person for an idea name (short, descriptive, kebab-case-friendly).
2. Create the idea file:
   - Copy the template at $TEMPLATE_FILE to docs/ideas/<kebab-case-name>.md
   - Replace [IDEA-NAME] with the idea name
   - Replace YYYY-MM-DD with today's date
   - Fill every section from the conversation
   - Put any notes, documents or links the idea came from on the **Sources:** line
   - Stage the file with git add
3. Check the \"Ready to build?\" list and flag any check not met:
   - Who it's for / The problem today: real people with a real cost
   - What already exists: shows what's out there and why this is different
   - Ways we could do it: at least three options
   - What we'll try first: one way with a \"because\"
   - What could go wrong: at least one way it fails, with a response
   - First version / Later: a hard first-version line
   - Pieces to build: at least one feature that serves the pick
4. Tell the person the file path and which checks are met vs. not met.

RULES:
- Ask ONE question at a time. Wait for the answer before the next.
- While opening up, suggest options and angles the person hasn't mentioned. Resist settling early.
- While closing down, sharpen and pressure-test. Push for specifics and a small first version.
- Keep the conversation moving — don't repeat what the person said back to them.
- Write in plain English throughout. No jargon.
- You may only create files under docs/ideas/. Do not modify any other files."

sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash" \
  --name "newidea" \
  "Start the idea refinement session."
