#!/usr/bin/env bash
# Test: open-question detector, accept-suggestions, hold READY+openQ on a decision task
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SPRINTBIAS="$SB_SRC/docs/sprintbias"
# shellcheck source=/dev/null
source "$SPRINTBIAS/lib.sh"
# shellcheck source=/dev/null
source "$SPRINTBIAS/scripts/gate-lib.sh"

PASS=0
FAIL=0
assert_eq() {
  local name="$1" want="$2" got="$3"
  if [ "$want" = "$got" ]; then
    echo "  PASS: $name"; PASS=$((PASS + 1))
  else
    echo "  FAIL: $name (want='$want' got='$got')"; FAIL=$((FAIL + 1))
  fi
}
assert_true() {
  local name="$1"; shift
  if "$@"; then echo "  PASS: $name"; PASS=$((PASS + 1))
  else echo "  FAIL: $name"; FAIL=$((FAIL + 1)); fi
}
assert_false() {
  local name="$1"; shift
  if "$@"; then echo "  FAIL: $name (expected false)"; FAIL=$((FAIL + 1))
  else echo "  PASS: $name"; PASS=$((PASS + 1)); fi
}

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/docs/tasks/next" "$TMP/docs/tasks/backlog" "$TMP/docs/sprintbias"
# create-task (the decision task) reads the template and the ID counter.
cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$TMP/docs/tasks/"
printf 'TASK_ID=700\n' > "$TMP/docs/sprintbias.state"
cd "$TMP"

echo "=== test-open-questions.sh ==="

echo "Test 1: sentinel detection (mid-line resolved, leading none)"
cat > docs/tasks/next/1-sample.md <<'EOF'
# Task 1: Sample

## Questions

**Status: READY**

### Questions for the developer

1. Shell donor — resolved centrally in the design standard.
2. (resolved) old note
3. None — task is fully defined. (should not match list form alone)
4. Real open question? (Suggestion: pick A because it matches criteria.)
EOF
# Item 3 is a list item starting with "None" — sentinel at first word after marker
# Item 4 is open with suggestion
n=$(sprintbias_open_questions docs/tasks/next/1-sample.md | grep -c . || true)
assert_eq "only real open Q remains" "1" "$n"
assert_true "has_open_questions" sprintbias_has_open_questions docs/tasks/next/1-sample.md
q=$(sprintbias_open_questions docs/tasks/next/1-sample.md)
case "$q" in *"Real open question"*) echo "  PASS: real Q kept"; PASS=$((PASS+1)) ;;
  *) echo "  FAIL: real Q missing ($q)"; FAIL=$((FAIL+1)) ;;
esac

echo "Test 2: accept suggestions folds and clears"
sprintbias_accept_suggestions docs/tasks/next/1-sample.md >/tmp/settle-out.$$
got=$(cat /tmp/settle-out.$$); rm -f /tmp/settle-out.$$
assert_eq "accept prints settled=1 remaining=0" "settled=1 remaining=0" "$got"
assert_false "no open questions after accept" sprintbias_has_open_questions docs/tasks/next/1-sample.md
assert_true "Notes has a Decided line" grep -q -- '- Decided: .*because it was the suggested answer' docs/tasks/next/1-sample.md
assert_true "None line written" grep -q 'None — task is fully defined' docs/tasks/next/1-sample.md

echo "Test 3: hold READY + open Q on the person's decision"
cat > docs/tasks/next/2-open.md <<'EOF'
# Task 2: Open

**Depends on**: None

## Questions

**Status: READY**

### Questions for the developer

1. Needs a human with no suggestion at all?
EOF
assert_true "hold returns 0" sprintbias_hold_open_questions docs/tasks/next/2-open.md
assert_true "stays in next/" test -f docs/tasks/next/2-open.md
assert_eq "stamp stays READY" "READY" "$(sprintbias_review_verdict docs/tasks/next/2-open.md)"
did="$(sprintbias_decision_holds docs/tasks/next/2-open.md | head -1 | cut -d'|' -f1)"
assert_true "decision task filed" test -n "$did"
dfile="$(ls docs/tasks/backlog/"$did"-*.md 2>/dev/null | head -1)"
assert_true "decision task in backlog/" test -f "$dfile"
assert_true "decision title names the task" grep -q '^# .*Decide for #2: Needs a human' "$dfile"
assert_true "decision is Owner: human" grep -q '^\*\*Owner\*\*: human' "$dfile"
assert_true "decision carries the question as its Safety hold" \
  grep -q '^\*\*Safety hold\*\*: .*Needs a human with no suggestion' "$dfile"
assert_true "task Depends on the decision" grep -q "^\*\*Depends on\*\*: $did\$" docs/tasks/next/2-open.md
assert_false "question now held, not open" sprintbias_has_open_questions docs/tasks/next/2-open.md

echo "Test 4: sweep takes suggested answers, holds only the rest"
cat > docs/tasks/next/3-a.md <<'EOF'
# Task 3

## Questions
**Status: READY**
### Questions for the developer
1. Still open A? (Suggestion: do A.)
EOF
cat > docs/tasks/next/4-b.md <<'EOF'
# Task 4

## Questions
**Status: READY**
### Questions for the developer
1. Still open B without suggestion?
EOF
cat > docs/tasks/next/5-clean.md <<'EOF'
# Task 5

## Questions
**Status: READY**
### Questions for the developer
None — task is fully defined.
EOF
sprintbias_sweep_ready_open_questions docs/tasks/next 2>/dev/null
assert_eq "sweep held count" "1" "${SPRINTBIAS_SWEEP_HELD:-}"
assert_true "clean READY stays in next/" test -f docs/tasks/next/5-clean.md
assert_true "3 (suggested answer) stays in next/" test -f docs/tasks/next/3-a.md
assert_eq "3 waits on no decision" "" "$(sprintbias_decision_holds docs/tasks/next/3-a.md)"
assert_true "4 stays in next/" test -f docs/tasks/next/4-b.md
assert_true "4 held on a decision" test -n "$(sprintbias_decision_holds docs/tasks/next/4-b.md)"
assert_false "nothing in a retired blocked/" test -d docs/tasks/blocked

echo "Test 5: hold takes each suggestion and holds only what is left"
cat > docs/tasks/next/6-sug.md <<'EOF'
# Task 6

## Notes

Optional hint.

## Questions

**Status: READY**

### Questions for the developer

1. Draw the meter line? (Suggestion: draw it; criteria already require it.)
2. Human only — no suggestion here?
EOF
# settle (retired in plan 32) did this by hand; the gate, work and the hold
# helper now take each suggestion on their own. Same outcome, one path.
hold_out="$(sprintbias_hold_open_questions docs/tasks/next/6-sug.md 2>&1 || true)"
# Q1 had a suggestion → taken; Q2 had none → held on a decision task
assert_true "6 stays in next/" test -f docs/tasks/next/6-sug.md
held6="$(sprintbias_decision_holds docs/tasks/next/6-sug.md | head -1)"
assert_true "6 held on the remaining human Q" grep -q 'Human only' <<<"$held6"
assert_false "6 hold does not carry the suggested Q" grep -q 'meter line' <<<"$held6"
assert_true "Notes got a Decided line" grep -q -- '- Decided: ' docs/tasks/next/6-sug.md
assert_true "Q1 suggestion folded into Notes" grep -q -- '- Decided: .*draw it' docs/tasks/next/6-sug.md
did6="${held6%%|*}"
assert_true "hold message names ship --accept <decision>" \
  grep -q "./sprint.sh ship --accept $did6" <<<"$hold_out"
assert_false "hold message names no settle" grep -q 'sprint.sh settle' <<<"$hold_out"
assert_false "hold message names no blocked/" grep -q 'blocked/' <<<"$hold_out"

echo "Test 6: a suggested answer never holds a task"
cat > docs/tasks/next/7-fast.md <<'EOF'
# Task 7

## Questions

**Status: READY**

### Questions for the developer

1. Lucide or emoji? (Suggestion: Lucide; the design standard picks it.)
EOF
assert_false "not held when every Q has a suggestion" \
  sprintbias_hold_open_questions docs/tasks/next/7-fast.md 2>/dev/null
assert_true "7 stays in next/" test -f docs/tasks/next/7-fast.md
assert_eq "7 waits on no decision" "" "$(sprintbias_decision_holds docs/tasks/next/7-fast.md)"
assert_false "7 has no open questions left" sprintbias_has_open_questions docs/tasks/next/7-fast.md
assert_true "7 records the call in Notes" grep -q 'Lucide; the design standard' docs/tasks/next/7-fast.md

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
