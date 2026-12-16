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
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/baseline-lib.sh"

# sprintbias_policy_rules — one line per rule in the project's own policy docs
# (the map's ## Policy lines; an old **Invariants:** map reads as Build):
# doc<TAB>rule<TAB>checked|attacked|judged. A rule is a top-level bullet: a
# Check: line makes it checked, a Break: line and no Check: attacked, neither
# judged. A Check: or Break: written as its own bullet belongs to the rule
# above. Fenced lines are examples. Each doc once; a section pointer reads only
# that section (a whole-doc pointer covers it). A missing doc is skipped.
sprintbias_policy_rules() {
    local refs="" ph d ref path sec seen="|"
    for ph in build test audit; do
        d="$(sprintbias_policy_doc "$ph")" && refs="$refs$d"$'\n'
    done
    while IFS= read -r ref; do
        [ -n "$ref" ] || continue
        path="${ref#\`}"; path="${path%%\`*}"; sec=""
        case "$ref" in *'` ('*')') sec="${ref#*\` (}"; sec="${sec%)}" ;; esac
        case "$seen" in *"|$path||"*|*"|$path|$sec|"*) continue ;; esac
        if [ -n "$sec" ] && printf '%s' "$refs" | grep -Fxq "\`$path\`"; then continue; fi
        seen="$seen$path|$sec|"
        [ -f "$path" ] || continue
        awk -v doc="$path" -v sec="$sec" "$SPRINTBIAS_AWK_FENCE"'
            function flush() {
                if (rule != "") printf "%s\t%s\t%s\n", doc, rule, (chk ? "checked" : (brk ? "attacked" : "judged"))
                rule = ""; chk = 0; brk = 0
            }
            BEGIN { on = (sec == ""); if (!on) { match(sec, /^#+/); slvl = RLENGTH } }
            { sub(/\r$/, "") }
            sb_fence($0, fence) { fence = !fence; next }
            fence { next }
            /^#+[ \t]/ {
                flush()
                if (sec != "") {
                    match($0, /^#+/); l = RLENGTH; t = $0; sub(/[ \t]+$/, "", t)
                    if (t == sec) on = 1; else if (on && l <= slvl) on = 0
                }
                next
            }
            !on { next }
            /^[ \t]*([-*][ \t]+)?Check:/ { if (rule != "") chk = 1; next }
            /^[ \t]*([-*][ \t]+)?Break:/ { if (rule != "") brk = 1; next }
            /^[-*][ \t]/ { flush(); rule = $0; sub(/^[-*][ \t]+/, "", rule) }
            END { flush() }
        ' "$path"
    done <<< "$refs"
    return 0
}

# sprintbias_rule_coverage — the one coverage line for profile check, or
# nothing when the map's policy docs hold no rules:
#   ▸ Rules: 12 · 7 checked · 3 attacked · 2 judged
sprintbias_rule_coverage() {
    sprintbias_policy_rules | awk -F'\t' '
        { n++; c[$3]++ }
        END { if (n) printf "▸ Rules: %d · %d checked · %d attacked · %d judged\n", n, c["checked"], c["attacked"], c["judged"] }'
}

# sprintbias_stale_standards — one line for each adopted guide whose standard
# moved on: each `From: <path>, Updated <YYYY-MM-DD>` line in docs/guides/*.md
# (bullet optional) against that standard's own `Updated: <YYYY-MM-DD>` line.
# ISO dates compare as text. A From: line naming a standard that no longer
# ships prints one line; an unreadable date is skipped. Run from the project root.
sprintbias_stale_standards() {
    local g line path gd sd
    # Markdown dressing around the line (quote, bullet, backticks, emphasis,
    # a closing period) and either case of Updated read the same.
    local re='^[[:space:]>]*([-*+][[:space:]]+)?[`*_]*From:[[:space:]]+`?([^`,[:space:]]+)`?,[[:space:]]*[Uu]pdated:?[[:space:]]+([0-9]{4}-[0-9]{2}-[0-9]{2})[.`*_[:space:]]*$'
    for g in docs/guides/*.md; do
        [ -f "$g" ] || continue
        while IFS= read -r line || [ -n "$line" ]; do
            line="${line%$'\r'}"
            [[ "$line" =~ $re ]] || continue
            path="${BASH_REMATCH[2]}"; gd="${BASH_REMATCH[3]}"
            if [ ! -f "$path" ]; then
                echo "▸ Standard gone: $g names $path, which no longer ships"
                continue
            fi
            sd="$(awk '{ sub(/\r$/, "") } /^Updated:[ \t]*/ { sub(/^Updated:[ \t]*/, ""); sub(/[ \t]+$/, ""); print; exit }' "$path")"
            [[ "$sd" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || continue
            [[ "$sd" > "$gd" ]] || continue
            echo "▸ Standard updated: $g copied $path from $gd; it is now $sd — review the changed rules"
        done < "$g"
    done
    return 0
}

# sprintbias_baseline_offer — the profile prompt's one-time offer of the
# baseline audit task (newtask files it filled in, baseline-lib.sh): printed
# when the map has no ## Policy section yet (or no map exists) or records an
# adopted or pointed layer, and no task with the baseline title is in any
# docs/tasks/ folder.
sprintbias_baseline_offer() {
    local map="$SPRINTBIAS_PROJECT_MAP"
    if [ -f "$map" ] && grep -qE '^## Policy[[:space:]]*$' "$map" \
       && ! sprintbias_standards_layers "$map" | grep -qE '^(adopted|own)'; then
        return 0
    fi
    # Each file's own first line (awk FNR; sed's 1s reads one title for all
    # files). The one glob matches files only, so awk never meets a bare pattern.
    if awk 'FNR == 1 { sub(/\r$/, ""); if (sub(/^# Task [0-9]+: /, "")) print }' \
       docs/tasks/*/*.md 2>/dev/null | grep -qxF "$SPRINTBIAS_BASELINE_TITLE"; then
        return 0
    fi
    cat <<OFFER
- If the map you write has a ## Policy section or an adopted or pointed layer,
  end by offering the baseline audit once. It checks the code that already
  exists against the rules and standards and files each finding as a fix task.
  When the person agrees, run ./sprint.sh newtask "$SPRINTBIAS_BASELINE_TITLE";
  it files the task filled in from the map you wrote.
OFFER
}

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
  # The rule coverage and stale-standard lines are information about the
  # guides: they never change the exit code.
  if sprintbias_profile_check; then
    echo -e "${GREEN}✓ Project map is current ($PROFILE_REL)${NC}"
    sprintbias_rule_coverage || true
    sprintbias_stale_standards || true
    exit 0
  fi
  sprintbias_rule_coverage || true
  sprintbias_stale_standards || true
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

# The session writes the date-only stamp; the shell adds the fingerprint once
# the map is written (sprintbias_map_stamp), since it covers the paths the map lists.
_CHECKED_LINE="$(cd "$PROJECT_ROOT" && sprintbias_map_checked_line)"
# Offered once: the baseline audit, when this session first gives the map
# a ## Policy section (sprintbias_baseline_offer).
_BASELINE_OFFER="$(cd "$PROJECT_ROOT" && sprintbias_baseline_offer)"

# A docs/project.md with no mark of the map (its title, a section heading, a
# field line or the Checked stamp) is the person's own text: it stays as
# written and the map's sections go after it (create mode).
_OWN_TEXT=""
_HAS_TEXT=""
grep -q '[^[:space:]]' "$PROFILE_FILE" 2>/dev/null && _HAS_TEXT=1
if [ -n "$_HAS_TEXT" ] && ! grep -qE '^(# Project Profile|## (Code|Commands|Sources of truth|Policy|Environments|Known edges))[[:space:]]*$|^\*\*(Language|Framework|Checked):\*\*' "$PROFILE_FILE"; then
  _OWN_TEXT="$PROFILE_REL already exists and holds the person's own text (no heading,
field or Checked stamp of the map). Read it first: it may answer
what you would ask. Keep its text as written and add the map's sections after
it, and say so in one line (\"Your $PROFILE_REL stays as written; the map goes
after it.\").

"
fi
# The write rule: the map only, plus the build guide a NEW PROJECT records.
_WRITE_RULE="- You may only write to $PROFILE_REL. Do not modify any other files."

# The standards offer: present only when the library ships in this install
# (an older install without it keeps the plain profile). Stacks and the Adopt
# routine live once in _index.md; the prompt points at them.
_STANDARDS_INDEX="docs/sprintbias/standards/_index.md"
_STANDARDS_OFFER=""
_ADOPT_RULE=""
if [ -f "$PROJECT_ROOT/$_STANDARDS_INDEX" ]; then
  _STANDARDS_OFFER="

STANDARDS: once the stack is known, match it to a row of the ## Stacks table in
\`$_STANDARDS_INDEX\`. In your one round of questions, offer each layer on that
row that $PROFILE_REL ## Sources of truth does not name yet or marks later:
adopt it, point at the team's own document for it, or later. Write one
## Sources of truth line for every layer on the stack's row, each in its
## Adopt form: adopted, the team's own, or later. For an adopted layer,
follow ## Adopt in that file. For the team's own document, add its pointer line
and copy nothing. A layer the person skips is written as later. A refresh
re-offers each layer that is missing or later."
  _ADOPT_RULE="
- Beyond that rule, create \`docs/guides/<layer>.md\` for each layer the person
  adopted, only when that file is absent."
fi

if [ -n "$_HAS_TEXT" ] && [ -z "$_OWN_TEXT" ]; then
  echo "▸ Updating existing profile: $PROFILE_REL"
  # Text above the map's title (or the whole file's top, with no title) that is
  # no mark of the map was the person's: an update keeps it as written.
  _KEEP_OWN=""
  awk '{ sub(/\r$/, "") } /^# Project Profile[[:space:]]*$/ { exit }
       /^(## (Code|Commands|Sources of truth|Policy|Environments|Known edges)[[:space:]]*$|\*\*(Language|Framework|Checked):\*\*)/ { exit }
       /[^[:space:]]/ { found = 1; exit } END { exit !found }' "$PROFILE_FILE" \
    && _KEEP_OWN="
The text above the map in $PROFILE_REL is the person's own: keep it as written."
  _stale="$(cd "$PROJECT_ROOT" && sprintbias_stale_standards)"
  _drift="$(cd "$PROJECT_ROOT" && sprintbias_profile_check || true)"
  if [ -n "$_drift" ] && [ -n "$_stale" ]; then _drift="$_drift
$_stale"; else _drift="$_drift$_stale"; fi
  _drift_block=""
  [ -n "$_drift" ] && _drift_block="

The no-AI check already found:
$_drift"
  # A standard that moved on: the session offers its changed rules, and may
  # edit the adopted guide the line names.
  _REVIEW_STANDARDS=""
  if grep -q '^▸ Standard updated:' <<<"$_stale"; then
    _REVIEW_STANDARDS="

For each \"Standard updated\" line, show the person what changed in that standard
since the guide's date and offer to merge the new rules into the guide or keep
it as written; either way, set its From: line's date to the standard's."
    _ADOPT_RULE="$_ADOPT_RULE
- Beyond that rule, edit an adopted guide a \"Standard updated\" line names,
  as the person chooses."
  fi
  MODE_INSTRUCTION="An existing project map is at: $PROFILE_REL — read it first.$_drift_block

Then re-scan the project the same way you would for a first-time create:
$SCAN_INSTRUCTION

Build a draft map from what you detect NOW. Diff it against the existing
$PROFILE_REL and surface drift proactively, with concrete signals ahead of \"what changed?\"
Call out concrete signals, e.g.:
- a new or removed framework dependency in a manifest
- a new test config, CI workflow, or deploy target
- a new, moved, or deleted source-of-truth document
- language/structure shifts visible from the tree

Walk fields that still match briefly (\"Language still looks like Go — OK?\").
Spend the conversation on detected drift and gaps you could not auto-fill.
Keep it conversational. Update the file in place when done.$_KEEP_OWN$_REVIEW_STANDARDS$_STANDARDS_OFFER"
else
  echo "▸ Creating project profile: $PROFILE_REL"
  _WRITE_RULE="- You may only write to $PROFILE_REL, and in a NEW PROJECT to \`docs/guides/build.md\`
  as well. On a project with code, write only $PROFILE_REL. Do not modify any other files."
  MODE_INSTRUCTION="No project map exists yet. You will create one at: $PROFILE_REL

$_OWN_TEXT$SCAN_INSTRUCTION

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
a few words on why. Take their changes in one round. Record the framework,
dependencies, tooling and commands in \`docs/guides/build.md\` (create it when
absent), each a top-level bullet in rule form with its reason (\"- Use Vitest
for tests, because it runs with the Vite build\"). When that file exists, add
yours after the person's existing rules and keep theirs as written. Then write
a short $PROFILE_REL: a one-line architecture fact under **Patterns:**, the
stack on the **Language:** and **Framework:** lines, and ## Policy with
**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps.
Put a path in backticks only once it exists; name a planned folder in plain
words (\"app code will live in src/\"), so profile check stays green. Leave out
a field they want to decide later. Tell them to run ./sprint.sh profile again
once code exists.$_STANDARDS_OFFER"
fi

# TEST_SUITE: the full suite each plan's test task runs last. The session writes it
# with the one config call the write rule allows, once the person confirms the
# command; a value already set is kept, and the session names any difference.
_SUITE_NOW="$(cd "$PROJECT_ROOT" && sprintbias_cfg TEST_SUITE)"
if [ -n "$_SUITE_NOW" ]; then
  _SUITE_RULE="- TEST_SUITE (the full test command each plan's test task runs) is set to \`$_SUITE_NOW\`. Keep it.
  When the person confirms a full test command that differs, name the difference in one line."
else
  _SUITE_RULE="- TEST_SUITE (the full test command each plan's test task runs) is unset. Once the person
  confirms the full test command, run \`./sprint.sh config set TEST_SUITE \"<command>\"\`
  (a write outside the map you may make) and say so in one line."
fi

# profile is a dialogue; with no live session possible it runs one pass
# (exec mode, no interactive CLI or terminal). Emit mode keeps the dialogue:
# the host agent that runs the printed prompt can ask the person.
_ONE_SHOT=""
[ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok && _ONE_SHOT=1

# CHECKS: the project's fast checks become Check: lines under its policy rules,
# which work runs as each task lands. Only a person changes a rule, so a live
# session writes each once confirmed; a one-shot pass lists them and writes none.
if [ -n "$_ONE_SHOT" ]; then
  _CHECK_WRITE="This pass has no live person: list the offers in your
  reply and write no \`Check:\` line."
else
  _CHECK_WRITE="Only a person changes a rule: write each one once the person
  confirms it."
  _ADOPT_RULE="$_ADOPT_RULE
- Beyond that rule, add each \`Check:\` line the person confirmed, with the one-line rule
  it needs, under its rule in a policy doc the map's ## Policy names outside docs/sprintbias/
  (setup.sh replaces that folder), inside the section its line names when it names one,
  and nothing else."
fi
_CHECK_RULE="- CHECKS: find the project's fast checks (a lint, a grep guard, a registry or contract
  test, a compile that runs in about a minute or less). Offer each as a \`Check:\` line
  indented under the policy rule it enforces, the command as its first backticked span;
  give a check that enforces no written rule a one-line rule of its own. The full suite
  and simulator or device runs stay with TEST_SUITE, so every \`Check:\` line stays fast.
  $_CHECK_WRITE When the map's ## Policy names no policy doc outside docs/sprintbias/,
  list the offers with one line that no policy doc holds them yet, and write none."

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
- Write every backticked path in full from the project root (\`docs/sprintbias/ai/\`, not \`ai/\`): profile check tests each one from the root.
$_WRITE_RULE$_ADOPT_RULE
$_SUITE_RULE
$_CHECK_RULE${_BASELINE_OFFER:+
$_BASELINE_OFFER}
- After writing the file, tell the user it's done: every AI command now orients from it, and \`./sprint.sh profile check\` (run automatically by work and plan start) flags when it drifts. Then name the next step: \`./sprint.sh start \"what you want\"\` to say what to build next."

# profile is a dialogue (confirm fields) — sprintbias_run_interactive keeps the
# CLI attached to the terminal so the user sees live activity and can answer.
# When a live session is not possible, degrade to one-shot and say so (same
# guard and wording pattern as chat.sh).
if [ -n "$_ONE_SHOT" ]; then
  echo -e "${YELLOW}Note: a live back-and-forth needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Doing a single profile pass instead. To wire up the full interactive experience,${NC}"
  echo -e "${YELLOW}see ./sprint.sh help chat${NC}"
  echo ""
fi

_rc=0
_before="$(cksum 2>/dev/null < "$PROFILE_FILE" || true)"
sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash,Grep,Glob" \
  --permissions "auto" \
  --name "profile" \
  "Read the project files and start the profile session." || _rc=$?
# A map the session wrote gets its fingerprint. Emit mode only prints the prompt:
# that map is written later and keeps a date-only stamp.
if [ "${SPRINTBIAS_LAST_MODE:-}" != "emit" ] \
   && [ "$(cksum 2>/dev/null < "$PROFILE_FILE" || true)" != "$_before" ]; then
  (cd "$PROJECT_ROOT" && sprintbias_map_stamp "$PROFILE_REL") || true
fi
exit "$_rc"
