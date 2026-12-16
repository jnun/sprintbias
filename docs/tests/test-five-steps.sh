#!/usr/bin/env bash
# Test: agents shape work by the five steps (task 454). plan think reaches the
# steps by its one `sprintbias_policy build` pointer, never a copy of their
# text; it ends with a Deleted list in both run modes; and the conversation
# guide turns a settled correction into a policy-doc line.
#
# Renders plan think's prompt in emit mode and drives exec mode through a stub
# CLI, both in a temp project; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$SB_SRC/docs/sprintbias"
SCRIPT="$SB/scripts/plan-think.sh"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
# Whitespace runs collapse on both sides, so a needle wrapped across lines
# matches as one phrase. Here-string, not a pipe (pipefail + grep -q).
_flat() { tr -s '[:space:]' ' ' <<<"$1" | sed 's/ $//'; }
_found() { local n; n="$(_flat "$2")"; grep -qF -- "$n" <<<"$(_flat "$1")"; }
has()   { if _found "$2" "$3"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if _found "$2" "$3"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
before() {  # NAME TEXT A B -> A appears before B
    local a b
    a="$(grep -nF -- "$3" <<<"$2" | head -1 | cut -d: -f1)"
    b="$(grep -nF -- "$4" <<<"$2" | head -1 | cut -d: -f1)"
    if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then ok "$1"; else bad "$1 ('$3' at ${a:-none}, '$4' at ${b:-none})"; fi
}
count() { grep -oF -- "$2" <<<"$1" | grep -c . || true; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# setup MAP -> fresh project in $P with plan 1 (member #100); MAP=policy adds a
# project map whose ## Policy names an existing Build doc.
setup() {
    rm -rf "$TMP/proj"; P="$TMP/proj"
    mkdir -p "$P/docs/tasks"/{backlog,next,doing,review,done,blocked} "$P/docs/plans" "$P/docs/tmp" "$P/docs/guides"
    printf '# Plan 1: P\n\n**Status:** DRAFT\n\n## Goal\n\nG\n\n## Member tasks\n\n- #100 — A\n' > "$P/docs/plans/1-p.md"
    printf '# Task 100: T\n\n## Problem\n\nX\n' > "$P/docs/tasks/backlog/100-t100.md"
    if [ "${1:-}" = policy ]; then
        printf -- '- Return always names a place.\n' > "$P/docs/guides/build.md"
        printf '# Project map\n\n## Policy\n\n**Build:** `docs/guides/build.md`\n' > "$P/docs/project.md"
    fi
    (cd "$P" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
}

emit() {  # -> plan think's emitted prompt for plan 1
    (cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        SPRINTBIAS_MODE=emit SPRINTBIAS_FAST=off bash "$SCRIPT" 1 </dev/null 2>&1) || true
}

echo "=== test-five-steps.sh ==="

echo "plan think prompt (no project Build doc)"
setup
PR="$(emit)"
lacks "no three lenses"                    "$PR" "three lenses"
lacks "no perfection"                      "$PR" "perfection"
lacks "no Operating principle line"        "$PR" "Operating principle"
lacks "no lens notes"                      "$PR" "(lens:"
has   "names the five steps"               "$PR" "by the five steps, in order"
has   "applies settled rules"              "$PR" "apply the project's settled rules instead of deciding them again"
has   "What changed ends (step: …)"        "$PR" "(step: <which step drove it>)"
has   "item 5 is Deleted"                  "$PR" "5. **Deleted** — one line per member, part, step or requirement removed and why"
lacks "no Cut / deferred item"             "$PR" "Cut / deferred"
has   "final message prints Deleted"       "$PR" "then your **Deleted** lines"
has   "plan-Goal conflict is held"         "$PR" "A conflict with another open plan's Goal is held as one discuss-file line."
n="$(count "$PR" 'We build by `docs/sprintbias/guides/build.md`')"
if [ "$n" -eq 1 ]; then ok "Build policy line exactly once"; else bad "Build policy line exactly once (got $n)"; fi
lacks "no copy of the steps' text"         "$PR" "Keep a requirement only if"
lacks "no copy of the steps' text (2)"     "$PR" "Use the fewest parts"
has   "product owner first"                "$PR" "**Pass 1 — Product Owner: does the plan solve the big problem?**"
has   "architect second"                   "$PR" "**Pass 2 — Chief Platform Architect: the best way to build it"
before "product pass before the build pass" "$PR" "Pass 1 — Product Owner" "Pass 2 — Chief Platform Architect"
has   "product: well laid out"             "$PR" "**Is it well laid out?**"
has   "product: solves the big problem"    "$PR" "**Does it really solve the big problem?**"
has   "product: the best ways are in"      "$PR" "**Are the best ways in?**"
has   "build: elegant"                     "$PR" "**Elegant?**"
has   "build: efficient to build"          "$PR" "**Efficient to build?**"
has   "build: provable by tests"           "$PR" "**Provable?**"
has   "build: more antifragile"            "$PR" "**More antifragile than before?**"
has   "a no becomes a change, not a note"  "$PR" "where the answer is no, change the task so it becomes yes"
has   "review records the four answers"    "$PR" "elegant · efficient · provable · antifragile"

echo "plan think prompt (project Build doc on the map)"
setup policy
PR="$(emit)"
has   "points at the project's Build doc"  "$PR" "then the project's \`docs/guides/build.md\`"
n="$(count "$PR" 'We build by `docs/sprintbias/guides/build.md`')"
if [ "$n" -eq 1 ]; then ok "Build policy line exactly once"; else bad "Build policy line exactly once (got $n)"; fi
lacks "rule text stays in the doc"         "$PR" "Return always names a place"

echo "Other surfaces"
for f in "$SCRIPT" "$SB/help/_registry" "$SB/help/plan.md"; do
    T="$(cat "$f")"
    lacks "$(basename "$f"): no lens wording" "$T" "lenses"
    lacks "$(basename "$f"): no perfection bar" "$T" "perfection"
done
has   "help: plan think names build.md"    "$(cat "$SB/help/plan.md")" "by the five steps in \`docs/sprintbias/guides/build.md\`"
has   "help: plan think prints Deleted"    "$(cat "$SB/help/plan.md")" "**Deleted** list"

echo "Exec mode prints the Deleted list"
setup
STUB="$TMP/stub-cli"
cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
cat > docs/tmp/plan-think-1.md <<'REVIEW'
2. **What changed**
- docs/plans/1-p.md — Goal sharpened (step: question)

4. **Deleted** — one per line
- #100 dropped step "manual export" — the Goal does not need it

5. **Delta tasks filed** — none
PLAN THINK COMPLETE — plan 1, 0 members aligned
REVIEW
printf 'x\n' >> docs/plans/1-p.md
STUBEOF
chmod +x "$STUB"
RC=0
OUT="$(cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_FAST=off bash "$SCRIPT" 1 </dev/null 2>&1)" || RC=$?
if [ "$RC" -eq 0 ]; then ok "exec run exits 0"; else bad "exec run exits 0 (got $RC)"; fi
has   "prints a Deleted banner"            "$OUT" "▸ Deleted"
has   "prints the Deleted line"            "$OUT" "- #100 dropped step \"manual export\" — the Goal does not need it"
_order="$(printf '%s\n' "$OUT" | grep -nE '▸ Changes|▸ Deleted' | cut -d: -f2- | tr '\n' '|')"
has   "Deleted prints after the changes"  "$_order" "▸ Changes|▸ Deleted|"
lacks "Delta item not under Deleted"       "$(printf '%s\n' "$OUT" | sed -n '/▸ Deleted/,/^$/p')" "Delta tasks"
# No Deleted item -> "none".
sed -i.bak '/Deleted/,/the Goal does not need it/d' "$STUB" && rm -f "$STUB.bak"
OUT="$(cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_FAST=off bash "$SCRIPT" 1 </dev/null 2>&1)" || true
has   "no Deleted item reads none"         "$(printf '%s\n' "$OUT" | sed -n '/▸ Deleted/,/^$/p')" "none"

# Breaker: the forms agents write the Deleted item in. run_review BODY -> the
# exec run's Deleted block when the stub writes BODY as the review.
run_review() {
    setup
    printf '%s\n' "$1" > "$TMP/review-body"
    cat > "$STUB" <<STUBEOF
#!/usr/bin/env bash
cat "$TMP/review-body" > docs/tmp/plan-think-1.md
printf 'PLAN THINK COMPLETE — plan 1, 0 members aligned\n' >> docs/tmp/plan-think-1.md
STUBEOF
    chmod +x "$STUB"
    (cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_FAST=off bash "$SCRIPT" 1 </dev/null 2>&1) \
        | sed -n '/▸ Deleted/,/^$/p' || true
}
echo "Deleted item forms (breaker)"
D="$(run_review $'## 4. Deleted\n- #100 cut — off goal\n\n## 5. Delta tasks filed\nnone')"
has   "heading form prints its lines"      "$D" "- #100 cut — off goal"
lacks "heading form stops at next heading" "$D" "none"
D="$(run_review $'4. **Deleted:** #100 cut — off goal\n5. **Delta tasks filed** — none')"
has   "colon-in-bold form prints inline"   "$D" "#100 cut — off goal"
D="$(run_review $'4. **Deleted**\n1. #100 cut — off goal\n2. step export — not needed\n\n5. **Delta tasks filed** — none')"
has   "numbered deletions stay inside (1)" "$D" "1. #100 cut — off goal"
has   "numbered deletions stay inside (2)" "$D" "2. step export — not needed"
lacks "numbered list stops at item 5"      "$D" "Delta"
D="$(run_review $'**Deleted**\n- #100 cut\n\n**Delta tasks filed** none')"
has   "bare bold label prints its lines"   "$D" "- #100 cut"
D="$(run_review $'4. Deleted\n- #100 cut\n5. Delta tasks filed — none')"
has   "plain numbered form prints"         "$D" "- #100 cut"
lacks "plain form stops at named item"     "$D" "Delta"
D="$(run_review $'2. **What changed**\n- docs/x.md — deleted a stale line (step: delete)\n4. **Deleted** — none\r')"
has   "CRLF none reads none"               "$D" "none"
lacks "a What changed line is not Deleted" "$D" "stale line"

echo "A stale review never passes as this run's (breaker)"
setup
printf '4. **Deleted**\n- OLD RUN cut\nPLAN THINK COMPLETE — plan 1, 3 members aligned\n' > "$P/docs/tmp/plan-think-1.md"
printf '#!/usr/bin/env bash\nexit 0\n' > "$STUB"; chmod +x "$STUB"
RC=0
OUT="$(cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_FAST=off bash "$SCRIPT" 1 </dev/null 2>&1)" || RC=$?
if [ "$RC" -ne 0 ]; then ok "silent agent run is partial, not complete"; else bad "silent agent run is partial, not complete (exit 0)"; fi
lacks "old Deleted list not printed"       "$OUT" "OLD RUN cut"

echo "Conversation guide: a settled correction becomes a policy line"
C="$(cat "$SB/ai/conversation.md")"
has   "names the trigger"                  "$C" "When the person says a correction holds for good"
has   "one positive rule line"             "$C" "offer it as one positive rule line"
has   "yes is suggested"                   "$C" "yes/no with yes (suggested)"
has   "appends to the phase doc"           "$C" "the project's policy doc for its phase (Build, Test or Audit)"
has   "reads the map's ## Policy"          "$C" "the project map's \`## Policy\`"
has   "new-file case"                      "$C" "When the map has no such line, create \`docs/guides/<phase>.md\`"
has   "new-file case adds the map line"    "$C" "add its line to the map's \`## Policy\`"
has   "no-duplicate case"                  "$C" "When the doc already holds the rule in the same words"
has   "no-duplicate shows the line"        "$C" "show that line instead of adding it again"
# Breaker: every map form sprintbias_policy_doc reads has a home for the rule.
has   "section-form line"                  "$C" "under its section when the line names one"
has   "legacy Invariants line is Build"    "$C" "for Build an old map's **Invariants:** line names it"
has   "named but missing doc"              "$C" "A named doc that is missing is created at that path"
has   "no map yet"                         "$C" "with no map yet, name \`./sprint.sh profile\` to make one"

echo "The five steps, said the same way in build.md and CLAUDE.md"
# guards: the product (build.md) and the dev repo (CLAUDE.md) drifting into two
# wordings of the steps (task 929).
step_names() { grep -oE '\*\*(Question|Delete|Simplify|Speed up|Automate)\.\*\*' "$1" | tr '\n' '|'; }
want='**Question.**|**Delete.**|**Simplify.**|**Speed up.**|**Automate.**|'
for f in "$SB/guides/build.md" "$ROOT/CLAUDE.md"; do
    # CLAUDE.md is git-ignored: a fresh clone has none to compare.
    [ -f "$f" ] || { echo "  SKIP: $(basename "$f") absent"; continue; }
    got="$(step_names "$f")"
    if [ "$got" = "$want" ]; then ok "$(basename "$f"): five step names in order"; else bad "$(basename "$f"): five step names in order (got $got)"; fi
done

echo "Manual"
has   "manual: correction becomes a policy line" "$(cat "$SB_SRC/DOCUMENTATION.md")" "a correction settled in chat becomes a line there"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
