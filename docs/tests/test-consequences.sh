#!/usr/bin/env bash
# Test: a product-facing call is a Consequence line, listed first in every end
# report (task 452, plan 34).
#
#   1. sprintbias_consequence_rule prints the line shape and the three trigger
#      classes; sprintbias_assume_rule carries it after its Decided bullet; the
#      chat prompts splice it alone; ai/task-creation.md and
#      ai/conversation.md name it in their Decided rules (task 553).
#   2. sprintbias_consequence_list: none, one, two files, a wrapped line, a
#      bold label, fenced examples skipped, a nested bullet not joined, a
#      Rework item's call, a call repeated in one file listed once.
#   3. End reports print it first: plan think exec (stub run), work exec (stub
#      run), plan think emit and crew plan close (prompt text).
#   4. Readers of recorded calls keep it: _task_calls, the currency block,
#      plan done's ## Decided carry.
#
# Sandboxed in temp dirs with stub CLIs; no live AI. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$REPO/docs/sprintbias"
# shellcheck source=/dev/null
source "$SB/lib.sh"
eval "$(sed -n '/^sprintbias_currency_block() {/,/^}/p' "$SB/scripts/polish.sh")"

has() {
    if grep -qF -- "$3" <<<"$2"; then echo "  PASS: $1"; PASS=$((PASS + 1))
    else echo "  FAIL: $1 (expected '$3')"; FAIL=$((FAIL + 1)); fi
}
lacks() {
    if grep -qF -- "$3" <<<"$2"; then echo "  FAIL: $1 (unexpected '$3')"; FAIL=$((FAIL + 1))
    else echo "  PASS: $1"; PASS=$((PASS + 1)); fi
}
ok() {
    local desc="$1"; shift
    if "$@"; then echo "  PASS: $desc"; PASS=$((PASS + 1))
    else echo "  FAIL: $desc"; FAIL=$((FAIL + 1)); fi
}
# before DESC HAYSTACK FIRST SECOND -> FIRST appears earlier than SECOND
# (by first occurrence; the same line counts).
before() {
    local hay="$2" a b
    case "$hay" in *"$3"*) a="${hay%%"$3"*}"; a=${#a} ;; *) a="" ;; esac
    case "$hay" in *"$4"*) b="${hay%%"$4"*}"; b=${#b} ;; *) b="" ;; esac
    if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then echo "  PASS: $1"; PASS=$((PASS + 1))
    else echo "  FAIL: $1 ('$3' at ${a:-none}, '$4' at ${b:-none})"; FAIL=$((FAIL + 1)); fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
CHANGE='Change one: ./sprint.sh newtask "<the change you want>"'

echo "=== test-consequences.sh ==="

echo "The rule"
R="$(sprintbias_consequence_rule)"
has "rule: line shape" "$R" '- Consequence: <what changes for people>, was <what it replaces, or none>, because <why>'
has "rule: words people read" "$R" "word people read (glossary, UI copy)"
has "rule: stored or public names" "$R" "a stored or public name (table,"
has "rule: names config keys" "$R" "permission, sync or config key"
has "rule: what a person can do" "$R" "person can do (an action added, removed or replaced, a role's reach)"
has "rule: replaces its Decided line" "$R" "in place of its Decided line, in the same spot"
has "rule: glossary term on the was side" "$R" "When the was side is a term in the glossary the project map lists"
A="$(sprintbias_assume_rule)"
has "assume_rule carries the rule" "$A" "$(sed -n 1p <<<"$R")"
before "assume_rule: rule after the Decided bullet" "$A" "  - Decided: X, because Y" "A call is a Consequence when"
for s in chat.sh chat-plan.sh chat-folder.sh; do
    body="$(cat "$SB/scripts/$s")"
    has "$s splices the rule" "$body" '$(sprintbias_consequence_rule)'
    lacks "$s leaves assume_rule out" "$body" 'sprintbias_assume_rule'
done
for g in task-creation.md conversation.md; do
    body="$(tr '\n' ' ' < "$SB/ai/$g" | tr -s ' ')"
    has "ai/$g: Consequence line shape" "$body" '`- Consequence: X, was Y, because Z`'
    has "ai/$g: names the three triggers" "$body" "word people read, a stored or public name, or what a person can do"
done

echo "The list"
cd "$TMP"
mkdir -p docs/tasks/review docs/plans
printf '# Task 1: A\n\n## Notes\n\n- Decided: x, because y\n' > docs/tasks/review/1-a.md
ok "none: prints nothing" [ -z "$(sprintbias_consequence_list docs/tasks/review/1-a.md)" ]
ok "missing file: prints nothing" [ -z "$(sprintbias_consequence_list docs/tasks/review/nope.md)" ]
ok "no files: prints nothing" [ -z "$(sprintbias_consequence_list)" ]
cat > docs/tasks/review/2-b.md <<'EOF'
# Task 2: B

## Notes

- Decided: a flush order, because speed
- Consequence: "Holder" is the word for the person who has a unit, was
  "operator" in the UI, because the UI names what a person holds
  - Example nested bullet stays out
- **Consequence:** new API field `held_since`, was none, because the app
  shows how long a unit has been out

```
- Consequence: an example in a code block, was none, because docs
```
EOF
L="$(sprintbias_consequence_list docs/tasks/review/2-b.md)"
has "one file: wrapped line joined" "$L" 'docs/tasks/review/2-b.md: Consequence: "Holder" is the word for the person who has a unit, was "operator" in the UI, because the UI names what a person holds'
has "one file: bold label read" "$L" 'docs/tasks/review/2-b.md: Consequence: new API field `held_since`, was none, because the app shows how long a unit has been out'
lacks "nested bullet not joined" "$L" "Example nested bullet"
lacks "fenced example skipped" "$L" "an example in a code block"
lacks "Decided lines left out" "$L" "flush order"
has "ends with the change line" "$(tail -n1 <<<"$L")" "$CHANGE"
ok "one file: two calls + change line" [ "$(grep -c . <<<"$L")" -eq 3 ]
printf '# Plan 9: P\n\n## Decided\n\n- Consequence: Return replaces Release, was "Release", because people return a unit\n' > docs/plans/9-p.md
L2="$(sprintbias_consequence_list docs/tasks/review/1-a.md docs/tasks/review/2-b.md "$TMP/docs/plans/9-p.md")"
has "two files: plan path is repo-relative" "$L2" 'docs/plans/9-p.md: Consequence: Return replaces Release'
ok "two files: three calls, one change line" [ "$(grep -c . <<<"$L2")" -eq 4 ]
ok "two files: change line once" [ "$(grep -cF -- "$CHANGE" <<<"$L2")" -eq 1 ]
# A Rework item's shape: the call is an indented line under its
# Improve item; a Hint at the bullet's own indent is not joined; round 2 adds
# one; the executor copies round 1's into ## Completed (listed once).
cat > docs/tasks/review/5-r.md <<'EOF'
# Task 5: R

## Rework (round 1)

**Improve:**
- [ ] **Rename the holder** — the unit screen says Holder (`bash t.sh`).
      - Consequence: "Holder" names the person with a unit, was
        "operator", because people hold units
      Hint: app/ui.sh
- [ ] **Another** — x (`bash t.sh`).

## Rework (round 2)

**Improve:**
- [ ] **Field** — y (`bash t.sh`).
  - Consequence: API field `held_since`, was none, because the app shows it

## Completed

### Decided
- Consequence: "Holder" names the person with a unit, was
  "operator", because people hold units
EOF
LR="$(sprintbias_consequence_list docs/tasks/review/5-r.md)"
has "rework: item's call joined" "$LR" '5-r.md: Consequence: "Holder" names the person with a unit, was "operator", because people hold units'
lacks "rework: Hint not joined" "$LR" "app/ui.sh"
has "rework: round 2's call" "$LR" '5-r.md: Consequence: API field `held_since`, was none'
ok "rework: copied call listed once" [ "$(grep -c 'Holder' <<<"$LR")" -eq 1 ]
ok "rework: again gives the same list" [ "$LR" = "$(sprintbias_consequence_list docs/tasks/review/5-r.md)" ]
cp docs/tasks/review/5-r.md docs/tasks/review/6-r.md
ok "same call in two files: listed for each" [ "$(sprintbias_consequence_list docs/tasks/review/5-r.md docs/tasks/review/6-r.md | grep -c Holder)" -eq 2 ]
printf -- '- Consequence: crlf line, was none, because windows\r\n' > docs/tasks/review/3-c.md
has "CRLF file read" "$(sprintbias_consequence_list docs/tasks/review/3-c.md)" "3-c.md: Consequence: crlf line, was none, because windows"
# A built task restates its planned call in ### Decided: that set alone lists.
printf '# Task 4: B\n\n## Notes\n\n- Consequence: a plan word, was none, because planned\n\n## Completed\n\n### Decided\n\n- Consequence: the built word, was none, because built\n' > docs/tasks/review/4-s.md
L4="$(sprintbias_consequence_list docs/tasks/review/4-s.md)"
has "built task: its ### Decided call lists" "$L4" "Consequence: the built word"
lacks "built task: the planned ## Notes call drops" "$L4" "a plan word"
printf '# Task 8: P\n\n## Notes\n\n- Consequence: a plan word, was none, because planned\n' > docs/tasks/review/8-p.md
has "unbuilt task: its ## Notes call lists" "$(sprintbias_consequence_list docs/tasks/review/8-p.md)" "Consequence: a plan word"
SH="$(sprintbias_consequence_list docs/tasks/review/4-s.md docs/plans/9-p.md | sprintbias_consequence_show "  ")"
eq_lines="$(printf '%s\n' "$SH" | grep -c .)"
ok "show: one line per call, no change line" [ "$eq_lines" -eq 2 ]
has "show: #id and the what part" "$SH" "  #4      the built word"
has "show: a plan file reads plan N" "$SH" "  plan 9  Return replaces Release"
lacks "show: no was part" "$SH" "was none"
LONG="$(printf 'docs/tasks/review/7-x.md: Consequence: %s, was none, because y\n' "$(printf 'word%.0s ' $(seq 1 30))" | sprintbias_consequence_show "  ")"
ok "show: wraps at 78 columns" [ "$(printf '%s\n' "$LONG" | awk '{ if (length($0) > 78) bad = 1 } END { print bad + 0 }')" -eq 0 ]
ok "show: wrapped lines hang under the text" [ "$(printf '%s\n' "$LONG" | sed -n 2p | cut -c1-10)" = "          " ]
cd "$REPO"

echo "Readers keep Consequence lines"
W="$TMP/work"
mkdir -p "$W"/docs/tasks/{next,doing,review,blocked,backlog,done} "$W/docs/plans" "$W/docs/tmp"
printf '# Plan 7: Units\n\n**Status:** STARTED\n\n## Member tasks\n\n- #100 — Holder\n\n## Decided\n\n- Consequence: Return replaces Release, was "Release", because people return a unit\n' \
    > "$W/docs/plans/7-units.md"
printf '# Task 100: Holder\n\n**Plan**: 7\n\nDo it.\n\n## Questions\n\n**Status: READY**\n' > "$W/docs/tasks/next/100-holder.md"
cat > "$W/stub" <<'STUB'
#!/usr/bin/env bash
for f in docs/tasks/doing/*.md; do
  [ -f "$f" ] || continue
  printf '\n## Completed\n\n**Summary**: built it.\n\n### Decided\n\n- Decided: a flush order, because speed\n- Consequence: "Holder" names the person with a unit, was\n  "operator", because the UI names what a person holds\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' >> "$f"
done
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'
STUB
chmod +x "$W/stub"
WOUT="$(cd "$W" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$W/stub" NO_COLOR=1 SPRINTBIAS_BREAK=off \
    bash "$SB/scripts/work.sh" </dev/null 2>&1 || true)"
ok "work: task landed in review/" [ -f "$W/docs/tasks/review/100-holder.md" ]
has "work: Consequences block" "$WOUT" "What changes for people (each task's ### Decided says what it replaces and why):"
has "work: the task's line, the what part only" "$WOUT" '    #100    "Holder" names the person with a unit'
lacks "work: the was/because stays in the file" "$(sed -n '/What changes for people/,/Change one/p' <<<"$WOUT")" 'because the UI names'
has "work: its plan's line" "$WOUT" '    plan 7  Return replaces Release'
has "work: one change line" "$WOUT" '    Change one: ./sprint.sh newtask'
before "work: listed first in Your turn" "$WOUT" "What changes for people" "  #100  "
lacks "work: Decided lines stay out of the block" "$(sed -n '/Consequences —/,/^$/p' <<<"$WOUT")" "flush order"
# _task_calls is work.sh's; load it without running the queue.
eval "$(sed -n '/^_task_calls() {/,/^}/p' "$SB/scripts/work.sh")"
C="$(cd "$W" && _task_calls docs/tasks/review/100-holder.md)"
has "_task_calls: Decided line" "$C" "- Decided: a flush order, because speed"
has "_task_calls: Consequence line" "$C" '- Consequence: "Holder" names the person with a unit, was'

# Currency block: a later task on the same file shows its Consequence line.
CU="$TMP/cur"
mkdir -p "$CU/docs/tasks/review" "$CU/docs/tasks/done"
printf '# Task 10: Early\n\n**Created**: 2026-01-01\n\n## Completed\n\n### Files changed\napp.sh\n\n**Proof**: 2026-01-02 · t · pass\n' > "$CU/docs/tasks/done/10-early.md"
printf '# Task 11: Later\n\n## Notes\n\n- Decided: keep it, because simple\n- Consequence: action Return, was Release,\n  because people return\n\n## Completed\n\n### Files changed\napp.sh\n\n**Proof**: 2026-02-01 · t · pass\n' > "$CU/docs/tasks/review/11-later.md"
CB="$(cd "$CU" && sprintbias_currency_block docs/tasks/done/10-early.md "app.sh")"
has "currency block: Decided line" "$CB" "- Decided: keep it, because simple"
has "currency block: Consequence line joined" "$CB" "- Consequence: action Return, was Release, because people return"
# Breaker (#451): the proof date reads from every form sprintbias_has_proof counts.
printf '# Task 10: Early\n\n**Created**: 2026-01-01\n\n## Completed\n\n### Files changed\napp.sh\n\n- **PROOF:** 2026-03-01 · t · pass\n' > "$CU/docs/tasks/done/10-early.md"
CB="$(cd "$CU" && sprintbias_currency_block docs/tasks/done/10-early.md "app.sh")"
lacks "currency block: its own variant proof date counts (#451)" "$CB" "Decided: keep it"
sed -i.bak 's/^\*\*Proof\*\*: 2026-02-01/- **Proof:** 2026-04-01/' "$CU/docs/tasks/review/11-later.md"; rm -f "$CU"/docs/tasks/*/*.bak
CB="$(cd "$CU" && sprintbias_currency_block docs/tasks/done/10-early.md "app.sh")"
has "currency block: a later task's variant proof date counts (#451)" "$CB" "Decided: keep it"
has "plan done carries ## Decided as written" "$(cat "$SB/scripts/plan-done.sh")" 'decided=$(plan_section "$plan" "Decided")'

echo "plan think and crew"
P="$TMP/pt"
mkdir -p "$P/docs/tasks"/{backlog,next,doing,review,done,blocked} "$P/docs/plans" "$P/docs/tmp"
printf '# Plan 1: P\n\n**Status:** DRAFT\n\n## Goal\n\nG\n\n## Member tasks\n\n- #100 — A\n' > "$P/docs/plans/1-p.md"
printf '# Task 100: T\n\n## Problem\n\nX\n' > "$P/docs/tasks/backlog/100-t100.md"
(cd "$P" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
cat > "$P/stub" <<'STUB'
#!/usr/bin/env bash
printf '\n## Decided\n\n- Consequence: "Holder" is the word, was "operator", because people hold units\n' >> docs/plans/1-p.md
printf '\n## Notes\n\n- Consequence: new field `held_since`, was none, because the app shows it\n' >> docs/tasks/backlog/100-t100.md
printf '1. **What changed**\n- docs/plans/1-p.md — Holder\n\nPLAN THINK COMPLETE — plan 1\n' > docs/tmp/plan-think-1.md
exit 0
STUB
chmod +x "$P/stub"
POUT="$(cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" SPRINTBIAS_FAST=off NO_COLOR=1 \
    bash "$SB/scripts/plan-think.sh" 1 </dev/null 2>&1 || true)"
PREP="$(cat "$P/docs/tmp/plan-think-1-changes.md" 2>/dev/null || true)"
has "plan think: plan's line, short" "$PREP" 'plan 1  "Holder" is the word'
has "plan think: member's line, short" "$PREP" '#100    new field `held_since`'
lacks "plan think: no was/because in the list" "$PREP" 'was "operator"'
has "plan think: change line" "$PREP" "$CHANGE"
before "plan think: what changes before Changes" "$PREP" "What changes for people" "Changes ("
has "plan think: printed to the person" "$POUT" '"Holder" is the word'
has "plan think: names how to change one" "$POUT" 'Change one: ./sprint.sh newtask'
PT="$(cat "$SB/scripts/plan-think.sh")"
has "plan think emit: what changes first" "$PT" "print 'What changes for people:'"
before "plan think emit: before What changed" "$PT" "print 'What changes for people:'" "print your **What changed** lines"
has "plan think emit: nothing when none" "$PT" "print nothing for this when you wrote none"
CR="$(cat "$SB/scripts/crew.sh")"
has "crew close: Consequence lines first" "$CR" "first, every - Consequence: line in the plan file and its member tasks, each with its file"
before "crew close: before the crew's calls" "$CR" "every - Consequence: line in the plan file" "then the crew's calls"
WS="$(cat "$SB/scripts/work.sh" "$SB/scripts/work-emit.sh")"
has "work emit report: Consequences block" "$WS" "<what changes: the part of each '- Consequence:' line before ', was'"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
