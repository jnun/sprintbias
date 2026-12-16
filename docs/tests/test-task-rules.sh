#!/usr/bin/env bash
# Test: the task-writing rules live once, at the top of the task template
# (task 775). Every prompt that writes or rewrites a task body points at the
# template, keeps only the output contract the shell reads, and carries no
# copy of the rules. Guards: a rule dropped from the template, a prompt that
# loses its pointer, a rule copied back into a prompt, and the readiness check
# asking for line numbers that go stale with the next edit.
#
# Pure text checks plus prompt renders; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$SB_SRC/docs/sprintbias"
TPL="docs/tasks/.TEMPLATE-task.md"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
# Whitespace runs collapse on both sides, so a phrase wrapped across lines matches.
_flat() { tr -s '[:space:]' ' ' <<<"$1" | sed 's/ $//'; }
_found() { local n; n="$(_flat "$2")"; grep -qF -- "$n" <<<"$(_flat "$1")"; }
has()   { if _found "$2" "$3"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if _found "$2" "$3"; then bad "$1 (found: $3)"; else ok "$1"; fi; }

lib() { (cd "$ROOT" && bash -c "source src/docs/sprintbias/lib.sh; source src/docs/sprintbias/scripts/gate-lib.sh; $1"); }

# Rule phrases as the template states them, plus the copies prompts used to carry.
RULE_PHRASES=(
    "who is stuck, what is wrong, why it matters"
    "Point at code by file or function"
    "Write positive, simple, direct sentences"
    "what is wrong and why it matters"
    "who is affected, what is wrong"
    "not a build script"
)

echo "Template holds the rules"
T="$(cat "$ROOT/$TPL")"
has   "template: name the problem"           "$T" "Name the problem: who is stuck, what is wrong, why it matters."
has   "template: name what done looks like"  "$T" "Name what done looks like, each outcome with the test that proves it."
has   "template: name the guides"            "$T" "Name the guides and standards the work rests on"
has   "template: code by file or function"   "$T" "Point at code by file or function"
has   "template: positive, simple, direct"   "$T" "Write positive, simple, direct sentences."
lacks "template: closing hint no longer sends readers to task-creation.md" "$T" "task-creation.md"
rules_at="$(grep -n 'Task rules, for anyone' "$ROOT/$TPL" | cut -d: -f1)"
prob_at="$(grep -n '^## Problem' "$ROOT/$TPL" | cut -d: -f1)"
if [ -n "$rules_at" ] && [ -n "$prob_at" ] && [ "$rules_at" -lt "$prob_at" ]; then ok "template: rules sit at the top of the brief"
else bad "template: rules sit at the top of the brief"; fi
# The rules are a hint: the scaffold scrubber removes them once a task is worked.
has   "template: rules carry the sb:hint marker" "$(grep -B0 'Task rules, for anyone' "$ROOT/$TPL")" "sb:hint"

echo "The one pointer"
PTR="$(lib sprintbias_task_rules)"
has   "pointer names the template"           "$PTR" "$TPL"
has   "pointer says read them first"         "$PTR" "read them first"

echo "Readiness check (gate-lib.sh)"
G="$(lib 'sprintbias_gate_contract docs/tasks/doing/1-x.md')"
has   "gate: names the template"             "$G" "$TPL"
has   "gate: keeps the section contract"     "$G" "## Done when (automated)"
has   "gate: keeps the backticked-test rule" "$G" 'each outcome names its test or command in backticks'
has   "gate: Already complete asks for file or function" "$G" "(by file or function)"
lacks "gate: Already complete leaves paths/lines" "$G" "paths/lines"
for p in "${RULE_PHRASES[@]}"; do lacks "gate: no rule copy ($p)" "$G" "$p"; done

echo "Chat and plan prompts"
for s in chat.sh chat-folder.sh chat-plan.sh chat-bugs.sh plan-think.sh; do
    body="$(cat "$SB/scripts/$s")"
    has "$s: splices the template pointer" "$body" '$(sprintbias_task_rules)'
    for p in "${RULE_PHRASES[@]}"; do lacks "$s: no rule copy ($p)" "$body" "$p"; done
done
lacks "chat-bugs.sh: glean points at the template, not task-creation.md" "$(cat "$SB/scripts/chat-bugs.sh")" "Follow docs/sprintbias/ai/task-creation.md"

echo "Worker fragment (lib.sh) that files and fills a task"
PR="$(lib sprintbias_proof_rule)"
has   "proof rule: a new task is filled by the template" "$PR" "fill it by $TPL"

echo "task-creation.md points at the template"
TC="$(cat "$SB/ai/task-creation.md")"
has   "task-creation: names the template as the rules" "$TC" "The task rules live at the top of \`$TPL\`"
for p in "${RULE_PHRASES[@]}"; do lacks "task-creation: no rule copy ($p)" "$TC" "$p"; done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
