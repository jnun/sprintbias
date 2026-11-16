#!/usr/bin/env bash
# profile.sh — the project map. See: ./sprint.sh help profile
#
# profile        — interactive create/update of docs/project.md
# profile show   — print the current map (or how to create one); no AI
# profile check  — no-AI health check: listed paths exist, nothing it tracks
#                  changed since its **Checked:** stamp (work + plan start run it)
#
# project.md is the ONE place that answers "how do I know what I need to know":
# stack, code layout, commands, sources of truth, environments. Every AI prompt
# orients through it (sprintbias_orient in lib.sh).

set -euo pipefail

# ── Config ───────────────────────────────────────────────────────────

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
PROFILE_FILE="$PROJECT_ROOT/docs/project.md"
PROFILE_REL="docs/project.md"

# Shared scan instructions (sprintbias_map_scan in lib.sh, also sent by crew
# setup) — create and update both auto-detect everything. Update mode diffs
# that draft against the existing map and surfaces drift.
SCAN_INSTRUCTION="$(sprintbias_map_scan)"

# ── Arg parsing ──────────────────────────────────────────────────────
# profile [show|check] | profile --help
# Unknown args print usage and exit 1 so a typo never silently starts AI.

usage() {
  cat <<'EOF'
Usage:
  ./sprint.sh profile           # create or update the project map (interactive AI)
  ./sprint.sh profile show      # print the current map (no AI)
  ./sprint.sh profile check     # check the map is current: paths exist, nothing it tracks changed (no AI)

Options:
  --help, -h    Show this help
EOF
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  usage
  exit 0
fi

if [ "${1:-}" = "show" ]; then
  if [ -f "$PROFILE_FILE" ]; then
    cat "$PROFILE_FILE"
    exit 0
  fi
  echo "No project profile yet."
  echo "Run:  ./sprint.sh profile"
  echo "to create one at $PROFILE_REL"
  exit 0
fi

if [ "${1:-}" = "check" ]; then
  cd "$PROJECT_ROOT"
  # The rule coverage line is information: it never changes the exit code.
  if sprintbias_profile_check; then
    echo -e "${GREEN}✓ Project map is current ($PROFILE_REL)${NC}"
    sprintbias_rule_coverage || true
    exit 0
  fi
  sprintbias_rule_coverage || true
  exit 1
fi

if [ -n "${1:-}" ]; then
  echo -e "${RED}Unknown argument: $1${NC}" >&2
  usage >&2
  exit 1
fi

# ── Interactive create / update ──────────────────────────────────────

_MODEL="$(sprintbias_tier_model PROFILE)"
_model_args=()
[ -n "$_MODEL" ] && _model_args=(--model "$_MODEL")

# The stamp the check compares against. Computed here so every session writes
# the exact same line, whichever mode or provider runs it.
_CHECKED_LINE="$(cd "$PROJECT_ROOT" && sprintbias_map_checked_line)"
# Offered once: the baseline audit, when this session first gives the map
# a ## Policy section (sprintbias_baseline_offer).
_BASELINE_OFFER="$(cd "$PROJECT_ROOT" && sprintbias_baseline_offer)"

if [ -f "$PROFILE_FILE" ]; then
  echo "▸ Updating existing profile: $PROFILE_REL"
  _drift="$(cd "$PROJECT_ROOT" && sprintbias_profile_check || true)"
  _drift_block=""
  [ -n "$_drift" ] && _drift_block="

The no-AI check already found:
$_drift"
  MODE_INSTRUCTION="An existing project map is at: $PROFILE_REL — read it first.$_drift_block

Then re-scan the project the same way you would for a first-time create:
$SCAN_INSTRUCTION

Build a draft map from what you detect NOW. Diff it against the existing
$PROFILE_REL and surface drift proactively — do not only ask \"what changed?\"
Call out concrete signals, e.g.:
- a new or removed framework dependency in a manifest
- a new test config, CI workflow, or deploy target
- a new, moved, or deleted source-of-truth document
- language/structure shifts visible from the tree

Walk fields that still match briefly (\"Language still looks like Go — OK?\").
Spend the conversation on detected drift and gaps you could not auto-fill.
Keep it conversational. Update the file in place when done."
else
  echo "▸ Creating project profile: $PROFILE_REL"
  MODE_INSTRUCTION="No project map exists yet. You will create one at: $PROFILE_REL

$SCAN_INSTRUCTION

Then present what you found and ask the user to confirm or correct it.
Only ask about things you could not detect — most projects need 2-3
confirmations, not a questionnaire. Ask which documents are the authority when
two could be (e.g. two READMEs), and who may deploy.

NEW PROJECT: when the scan finds no code and no manifests, there is nothing to
detect yet, so help the person make the environment decisions first. Ask in
one line what they are building and who uses it (read any brief, README, or
docs/ideas/ file first and skip what they already say). Then propose one
choice per field (language and framework, tests, style, where code goes, the
run / test / lint / build commands, local setup, CI, where it runs and who may
deploy), each the common, well-supported option for what they described, with
a few words on why. Take their changes in one round. Record each choice as a
plain fact. Put a path in backticks only once it exists; name a planned folder
in plain words (\"app code will live in src/\"), so profile check stays green.
Leave out a field they want to decide later. Then tell them the next step:
./sprint.sh newtask \"Set up the <stack> project skeleton\" (or chat to talk it
through), and to run ./sprint.sh profile again once code exists."
fi

APPEND_PROMPT="You are helping a developer build the project map: the one place every AI
session reads to know where this project's knowledge lives. Agents jump
straight to the paths it names instead of searching, so accuracy matters more
than completeness.

$MODE_INSTRUCTION

HOW TO CONDUCT THE SESSION:
1. Read the project files to auto-detect as much as possible.
2. Present your findings as a draft map (and, on update, call out drift vs the existing file).
3. Ask the user to confirm, correct, or add. Prefer ONE round of questions over one-at-a-time grilling — but answer any follow-ups they raise.
4. Write the final map to $PROFILE_REL.

$(sprintbias_map_format "$_CHECKED_LINE")
- You may only write to $PROFILE_REL. Do not modify any other files.${_BASELINE_OFFER:+
$_BASELINE_OFFER}
- After writing the file, tell the user it's done: every AI command now orients from it, and \`./sprint.sh profile check\` (run automatically by work and plan start) flags when it drifts."

# profile is a dialogue (confirm fields) — sprintbias_run_interactive keeps the
# CLI attached to the terminal so the user sees live activity and can answer.
# When a live session is not possible, degrade to one-shot and say so (same
# guard and wording pattern as chat.sh).
if [ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok; then
  echo -e "${YELLOW}Note: a live back-and-forth needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Doing a single profile pass instead. To wire up the full interactive experience,${NC}"
  echo -e "${YELLOW}see docs/sprintbias/guides/use_chat.md${NC}"
  echo ""
fi

sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash,Grep,Glob" \
  --permissions "auto" \
  --name "profile" \
  "Read the project files and start the profile session."
