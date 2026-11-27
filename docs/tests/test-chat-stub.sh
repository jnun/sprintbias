#!/usr/bin/env bash
# Test: chat <id> on a stub drafts the brief from project context. The emitted
# prompt (SPRINTBIAS_MODE=emit, no AI) lists the project's features and ideas,
# and its FILL-IN mode reads that context first, sizes the work, and asks only
# multiple-choice questions it cannot settle. A defined task keeps REFINE,
# SPLIT and STRESS-TEST.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export NO_COLOR=1

board() {  # board NAME → a sandbox with a stub task (11) and a defined task (12)
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done,blocked} "$b/docs/plans" "$b/docs/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$b/docs/tasks/"
    rm -f "$b/docs/sprintbias/config.local"
    git -C "$b" init -q
    printf '# Task 11: export invoices\n\n## Problem\n\nThis task is not defined yet.\n' \
        > "$b/docs/tasks/backlog/11-export-invoices.md"
    printf '# Task 12: login works\n\n## Problem\n\nUsers cannot log in.\n\n## Done when (automated)\n\n- [ ] Login passes `bash t.sh`\n' \
        > "$b/docs/tasks/backlog/12-login-works.md"
    printf '%s' "$b"
}

ENVS="env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT SPRINTBIAS_CLI=/bin/false"
emit() { (cd "$1" && $ENVS SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/chat.sh "$2" </dev/null 2>&1); }

echo "Test 1: CONTEXT lists features and ideas (name + title), dotfiles left out"
B="$(board ctx)"
mkdir -p "$B/docs/features" "$B/docs/ideas"
printf '# Feature: Billing\n' > "$B/docs/features/billing.md"
printf '# Idea: CSV everywhere\n' > "$B/docs/ideas/csv-everywhere.md"
printf '# Template\n' > "$B/docs/features/.TEMPLATE-feature.md"
printf '# Template\n' > "$B/docs/ideas/.TEMPLATE-idea.md"
out="$(emit "$B" 11)"
has   "features line"         "$out" "- project features in docs/features/ (1 —"
has   "feature name + title"  "$out" "  - billing.md: Feature: Billing"
has   "ideas line"            "$out" "- project ideas in docs/ideas/ (1 —"
has   "idea name + title"     "$out" "  - csv-everywhere.md: Idea: CSV everywhere"
lacks "template skipped"      "$out" ".TEMPLATE-"

echo "Test 2: more than 20 files → first 20 with a count"
for i in $(seq -w 1 23); do printf '# Feature %s\n' "$i" > "$B/docs/features/f$i.md"; done
out="$(emit "$B" 11)"
has   "count shown"     "$out" "(first 20 of 24 —"
has   "20th listed"     "$out" "  - f19.md: Feature 19"
lacks "21st left out"   "$out" "  - f20.md"

echo "Test 3: a missing or empty folder adds no line"
B="$(board none)"
out="$(emit "$B" 11)"
lacks "no features line (missing)" "$out" "- project features"
lacks "no ideas line (missing)"    "$out" "- project ideas"
mkdir -p "$B/docs/features" "$B/docs/ideas"
printf '# Template\n' > "$B/docs/ideas/.TEMPLATE-idea.md"
out="$(emit "$B" 11)"
lacks "no features line (empty)"         "$out" "- project features"
lacks "no ideas line (template only)"    "$out" "- project ideas"

echo "Test 4: FILL-IN drafts first from the project's context"
has   "draft first"          "$out" "DRAFT FIRST"
has   "reads linked items"   "$out" "the linked Feature / Plan / Parent, the project map, the features and ideas in CONTEXT"
has   "reads past decisions" "$out" "- Decided: lines in review/ and done/ tasks on the same area"
has   "opens with a draft"   "$out" "Open with a proposed Problem and Done when (automated), never an open question."
lacks "old open question gone" "$out" "Open: what is the problem, and what does done look like?"

echo "Test 5: FILL-IN sizes the work"
has "pick and say"  "$out" "SIZE IT — pick one and say which:"
has "small"         "$out" "- small: the Problem is enough; Done when points at the project's own standards and tests. One confirm, then finish."
has "one job"       "$out" "- one job: fill only the gaps the context leaves"
has "bigger"        "$out" "- bigger: switch to SPLIT, or propose ./sprint.sh newplan"

echo "Test 6: multiple choice, only when needed"
has "only unsettled"   "$out" "ASK ONLY what the context cannot settle, one question at a time"
has "numbered options" "$out" "numbered options with one marked (suggested) plus a free-answer line"
has "owner altitude"   "$out" "product-owner altitude (outcome, user, scope; never how to build it)"
has "no-question path" "$out" "When the context settles everything, write the draft and ask one confirm."

echo "Test 7: a defined task keeps REFINE, SPLIT and STRESS-TEST"
B="$(board defined)"
before="$(emit "$B" 12)"
mkdir -p "$B/docs/features"; printf '# Feature: Auth\n' > "$B/docs/features/auth.md"
out="$(emit "$B" 12)"
has "refine"       "$out" "═══ MODE: REFINE — one rough job ═══"
has "split"        "$out" "═══ MODE: SPLIT — several pieces ═══"
has "stress-test"  "$out" "═══ MODE: STRESS-TEST — already looks defined ═══"
added="$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$out") | grep '^>' )"
removed="$(diff <(printf '%s\n' "$before") <(printf '%s\n' "$out") | grep '^<' )"
if [ -z "$removed" ] && [ "$added" = "$(printf '> - project features in docs/features/ (1 — open the ones this task touches):\n>   - auth.md: Feature: Auth')" ]; then
    ok "features line is the only added context"
else
    bad "features line is the only added context (added: $added; removed: $removed)"
fi

echo "Test 8: odd files list safely (breaker cases)"
B="$(board odd)"
mkdir -p "$B/docs/features/dir.md" "$B/docs/ideas/sources/2026-01-01-0000"
printf '# T %%s \\n back\\slash $(touch %s/PWNED)\r\n' "$B" > "$B/docs/features/a b.md"
printf 'no heading here\n' > "$B/docs/features/noh.md"
printf '# Locked\n' > "$B/docs/features/locked.md"; chmod 000 "$B/docs/features/locked.md"
printf '# Imported source\n' > "$B/docs/ideas/sources/2026-01-01-0000/brief.md"
out="$(emit "$B" 11)"; rc=$?
again="$(emit "$B" 11)"
chmod 644 "$B/docs/features/locked.md"
[ "$rc" -eq 0 ] && ok "unreadable file does not stop chat" || bad "unreadable file does not stop chat (rc $rc)"
has   "title kept literally"     "$out" '  - a b.md: T %s \n back\slash $(touch '
[ -e "$B/PWNED" ] && bad "title is never run" || ok "title is never run"
lacks "CR stripped"              "$out" $'back\\slash $(touch '"$B"$'/PWNED)\r'
has   "no H1 → name only"        "$out" $'  - noh.md\n'
has   "unreadable → name only"   "$out" "  - locked.md"
lacks "folder named .md skipped" "$out" "  - dir.md"
has   "count is files only"      "$out" "- project features in docs/features/ (3 —"
lacks "sources/ not listed"      "$out" "brief.md"
[ "$again" = "$out" ] && ok "second run emits the same prompt" || bad "second run emits the same prompt"

echo "Test 9: real entry point — ./sprint.sh chat from a subfolder, task in next/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"; mkdir -p "$B/sub"
git -C "$B" mv -k docs/tasks/backlog/11-export-invoices.md docs/tasks/next/ 2>/dev/null \
    || mv "$B/docs/tasks/backlog/11-export-invoices.md" "$B/docs/tasks/next/"
out="$(cd "$B/sub" && $ENVS SPRINTBIAS_MODE=emit ../sprint.sh chat 11 </dev/null 2>&1)"
has "features listed from subfolder" "$out" "- project features in docs/features/ (3 —"
has "FILL-IN reached"                "$out" "DRAFT FIRST"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
