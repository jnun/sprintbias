#!/usr/bin/env bash
# Test: a plan's human test reads as one walkthrough a person works top to
# bottom, and a refresh keeps every line where it is.
#
#   1. A new human test: opening line, Before you start paragraph, one numbered
#      bold step per member with checks (prerequisites first, landed members
#      too), each check tagged, then The whole plan.
#   2. Refresh: a new check lands after its tag's last line (untagged after
#      the last untagged check), else under
#      New since the last pass; a re-run with nothing new writes nothing.
#   3. An older flat human test and a hand-arranged one keep their order.
#   4. Step lines and the paragraph are never read as checks; ## Results
#      '- fail:' filing goes through the fix pass (one round per filing).
#   11. A person-only task (**Owner**: human, any written form) adds no check,
#      assumption or step; the agent task's check that it works does.
#   5. Edges: a wrapped check, a checked box, a reworded check, a dependency
#      cycle, a member with no checks, no plan-level checks.
#   9. The move: each member's and the plan's checks leave their source (heading
#      kept), a later check moves on refresh, nothing is added twice, the
#      person's edits stay; assumptions are no check and stay with their task.
#
#   12. The human test is made only once the plan has landed and its test task is
#      green; an empty '- [ ]' is no check; an assumption prints with the calls.
#   13. plan start's organize pass (stub AI): runs before the readiness check,
#      Decided lines in the plan, the shell check with one repair turn, the
#      unchanged stamp, --commit-only, an erroring session, emit order, and the
#      human-check count line.
#
# Sandboxed: real lib, stub AI only. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$SB_SRC/docs/sprintbias"
export NO_COLOR=1 SPRINTBIAS_TODAY=2026-10-25
# No AI in the sandbox, whoever runs it: from a person's terminal the mode
# would read exec and a breaker would start a real AI session.
export SPRINTBIAS_MODE=emit

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

B=""
board() {
    B="$TMP/b$RANDOM$RANDOM"
    mkdir -p "$B"/docs/tasks/{backlog,next,doing,review,blocked,done} "$B/docs/plans"
    cp -R "$SRC" "$B/docs/sprintbias"
    rm -f "$B/docs/sprintbias.local.conf" "$B/docs/project.md"
    # New tasks (the human test) take ids far above the fixtures' own.
    printf 'TASK_ID=700\n' > "$B/docs/sprintbias.state"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
}
# member ID DIR TITLE DEPENDS [SIGNOFF_LINES] [ASSUMPTION_LINES]
member() {
    {
        printf '# Task %s: %s\n\n**Depends on**: %s\n\n## Problem\n\nx\n\n' "$1" "$3" "$4"
        [ -n "${5:-}" ] && printf '## Signoff (human)\n\n%s\n\n' "$5"
        [ -n "${6:-}" ] && printf '## Completed\n\n### Assumptions\n%s\n\n**Proof**: 2026-10-25 · bash t.sh · pass\n' "$6"
        true
    } > "$B/docs/tasks/$2/$1-m.md"
}
plan() {   # plan ID MEMBER_IDS... (plan-level checks via $PLAN_CHECKS)
    local id="$1"; shift
    { printf '# Plan %s: Walk\n\n**Status:** STARTED\n\n## Member tasks\n\n' "$id"
      for m in "$@"; do printf -- '- #%s — m\n' "$m"; done
      [ -n "${PLAN_CHECKS:-}" ] && printf '\n## Signoff (human)\n\n%s\n' "$PLAN_CHECKS"
      true
    } > "$B/docs/plans/$id-walk.md"
}
lib() { (cd "$B" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/gate-lib.sh \
    && eval "$(sed -n '/^_*sprintbias_[a-z_]*() {/,/^}/p' docs/sprintbias/scripts/ship.sh)" && "$@") 2>&1 || true; }
ensure() { lib sprintbias_plan_ensure_human_test "docs/plans/$1-walk.md" --now; }   # format cases: make it now
signoff() { awk '/^## Signoff \(human\)/{s=1;next} s&&/^## /{exit} s' "$B/$1"; }
items() { lib _sprintbias_items "$1" signoff; }
line_of() { { grep -nxF -- "$2" "$B/$1" || true; } | head -1 | cut -d: -f1; }
before() { local a b; a=$(line_of "$2" "$3"); b=$(line_of "$2" "$4")
    if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then ok "$1"; else bad "$1 ('$3' at ${a:-none}, '$4' at ${b:-none})"; fi; }

echo "=== test-human-test.sh ==="

echo "1. a new human test is one walkthrough"
board
# Listed out of order: 12 needs 13, 11 needs 12. 13 has landed (review/).
member 11 next "Pair the speaker" 12 "- [ ] The speaker pairs"
member 12 next "Play a tone" 13 "- [ ] The tone sounds right"
member 13 review "Wire the board" none "- [ ] The LED lights" "- The board runs on 5V"
member 14 next "Refactor" none
PLAN_CHECKS="- [ ] Walk the whole flow once" plan 7 11 12 13 14
ht="$(ensure 7)"
is "one human test in review/" "$(ls "$B"/docs/tasks/review/*-human-test-* | wc -l | tr -d ' ')" "1"
body="$(signoff "$ht")"
is "opens with the one line" "$(printf '%s\n' "$body" | grep -m1 .)" "Work top to bottom: each step sets up the next."
has "then Before you start" "$body" "**Before you start.** Work top to bottom and check each line that works; for"
has "…which names - fail: under Results" "$body" 'add one `- fail:` line under Results below.'
has "step 1 is the landed prerequisite, titled by its task" "$body" "**1. Wire the board.**"
has "step 2 its dependent" "$body" "**2. Play a tone.**"
has "step 3 the last in the chain" "$body" "**3. Pair the speaker.**"
has "the plan's own checks close as The whole plan" "$body" "**4. The whole plan.**"
lacks "a member with no checks gets no step" "$body" "Refactor"
before "steps run in dependency order" "$ht" "**1. Wire the board.**" "**3. Pair the speaker.**"
before "a check sits under its step" "$ht" "**2. Play a tone.**" "- [ ] #12: The tone sounds right"
before "…before the next step" "$ht" "- [ ] #12: The tone sounds right" "**3. Pair the speaker.**"
has "a member check keeps its tag" "$body" "- [ ] #11: The speaker pairs"
# guards #921: a worker's assumption is its call, printed with its Decided lines, never a check.
lacks "an assumption is no check" "$body" "5V"
has "a plan check stays a check" "$body" "- [ ] Walk the whole flow once"
is "step lines sit between blank lines" \
    "$(awk '/^\*\*[0-9]+\./ { getline n; if (n != "" || p != "") bad++ } { p = $0 } END { print bad + 0 }' "$B/$ht")" "0"
is "only the checks are read as checks" "$(items "$ht" | wc -l | tr -d ' ')" "4"
lacks "the paragraph is never read as a check" "$(items "$ht")" "Before you start"
lacks "a step line is never read as a check" "$(items "$ht")" "Wire the board"
has "## Results follows" "$(cat "$B/$ht")" "## Results"

echo "2. refresh places each new check, never moves one"
snap="$(cat "$B/$ht")"
ensure 7 >/dev/null
is "a re-run with nothing new writes nothing" "$(cat "$B/$ht")" "$snap"
printf -- '- [ ] The tone is loud enough\n' >> "$B/docs/tasks/next/12-m.md"
printf '\n## Completed\n\n### Assumptions\n- The tone is 440 Hz\n- Decided: one tone, because it is simpler\n' >> "$B/docs/tasks/next/12-m.md"
printf -- '- [ ] Pair a second speaker\n' > "$TMP/add"
member 15 next "Late add" none "- [ ] The late thing works"
lib sprintbias_plan_add_member docs/plans/7-walk.md 15 >/dev/null
printf '\n- [ ] Unplug it and nothing breaks\n' >> "$B/docs/plans/7-walk.md"
ensure 7 >/dev/null
after="$(cat "$B/$ht")"
is "no existing line moved or changed" "$(diff <(printf '%s\n' "$snap") <(printf '%s\n' "$after") | grep -c '^<' || true)" "0"
before "a later #ID check lands after its tag's last line" "$ht" "- [ ] #12: The tone sounds right" "- [ ] #12: The tone is loud enough"
before "…inside its own step" "$ht" "- [ ] #12: The tone is loud enough" "**3. Pair the speaker.**"
lacks "an assumption added later is no check" "$after" "440 Hz"
lacks "a Decided: call is not a check" "$after" "one tone"
before "an untagged check lands after the last untagged check" "$ht" "- [ ] Walk the whole flow once" "- [ ] Unplug it and nothing breaks"
has "a new member's check goes under New since the last pass" "$after" "**New since the last pass.**"
before "…which comes last" "$ht" "- [ ] Unplug it and nothing breaks" "**New since the last pass.**"
before "…holding the check" "$ht" "**New since the last pass.**" "- [ ] #15: The late thing works"
before "…before ## Results" "$ht" "- [ ] #15: The late thing works" "## Results"
snap="$(cat "$B/$ht")"
ensure 7 >/dev/null
is "a second refresh writes nothing" "$(cat "$B/$ht")" "$snap"
member 16 next "Later still" none "- [ ] The later thing works"
lib sprintbias_plan_add_member docs/plans/7-walk.md 16 >/dev/null
ensure 7 >/dev/null
is "New since the last pass is made once" "$(grep -c 'New since the last pass' "$B/$ht")" "1"
before "a later new check joins it" "$ht" "- [ ] #15: The late thing works" "- [ ] #16: The later thing works"
is "every check listed once" "$(items "$ht" | sort | uniq -d | wc -l | tr -d ' ')" "0"

echo "3. older and hand-arranged human tests keep their order"
board
member 21 next "A" none "- [ ] a works"
member 22 next "B" none "- [ ] b works"
plan 8 21 22 23
printf '# Task 23: Human test for plan 8\n\n**Owner**: human\n**Plan**: 8\n\n## Signoff (human)\n\n- [ ] #22: b works\n- [ ] #21: a works\n\n## Results\n' > "$B/docs/tasks/review/23-ht.md"
ensure 8 >/dev/null
is "an older flat list with nothing new is untouched" "$(cat "$B/docs/tasks/review/23-ht.md")" \
    "$(printf '# Task 23: Human test for plan 8\n\n**Owner**: human\n**Plan**: 8\n\n## Signoff (human)\n\n- [ ] #22: b works\n- [ ] #21: a works\n\n## Results')"
printf -- '- [ ] a runs offline\n' >> "$B/docs/tasks/next/21-m.md"
member 24 next "D" none "- [ ] d works"
lib sprintbias_plan_add_member docs/plans/8-walk.md 24 >/dev/null
ensure 8 >/dev/null
f=docs/tasks/review/23-ht.md
lacks "the flat list is not rewritten into steps" "$(cat "$B/$f")" "Work top to bottom"
before "its order is kept" "$f" "- [ ] #22: b works" "- [ ] #21: a works"
before "a tagged new check lands after its tag" "$f" "- [ ] #21: a works" "- [ ] #21: a runs offline"
before "others under New since the last pass" "$f" "**New since the last pass.**" "- [ ] #24: d works"
is "the flat file's list is blank-separated from the new step" \
    "$(sed -n "$(( $(line_of "$f" '**New since the last pass.**') - 1 ))p" "$B/$f")" ""

board
member 31 next "A" none "- [ ] a works
- [ ] a works again"
member 32 next "B" none "- [ ] b works"
plan 9 31 32 33
cat > "$B/docs/tasks/review/33-ht.md" <<'EOF'
# Task 33: Human test for plan 9

**Owner**: human
**Plan**: 9

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Open the app on the phone, signed in as the test user. Check each line that works.

**1. Start on the phone.**

- [x] #32: b works

**2. Then the web.**

- [ ] #31: a works

## Results

- fail: the button is grey
EOF
printf -- '- [ ] b keeps state\n' >> "$B/docs/tasks/next/32-m.md"
ensure 9 >/dev/null
f=docs/tasks/review/33-ht.md
has "the agent's Before you start is kept" "$(cat "$B/$f")" "Open the app on the phone, signed in as the test user."
before "hand order kept" "$f" "**1. Start on the phone.**" "**2. Then the web.**"
before "a ticked check still anchors its tag" "$f" "- [x] #32: b works" "- [ ] #32: b keeps state"
before "…in its step" "$f" "- [ ] #32: b keeps state" "**2. Then the web.**"
before "a second check of a tag follows the first" "$f" "- [ ] #31: a works" "- [ ] #31: a works again"
before "…before Results" "$f" "- [ ] #31: a works again" "## Results"
is "a ticked check is not re-added" "$(grep -c '#32: b works' "$B/$f")" "1"
lacks "no New since step when every tag has a home" "$(cat "$B/$f")" "New since"

echo "4. Results filing still works"
is "the - fail: line is read" "$(lib sprintbias_human_test_failures "$f")" "- fail: the button is grey"
is "steps are not failures" "$(lib sprintbias_human_test_failures "$f" | wc -l | tr -d ' ')" "1"
n="$(lib sprintbias_human_test_file_failures "$f" 2>/dev/null)"
is "one fix task filed" "$(printf '%s' "$n" | tail -c 1)" "1"
has "…and the line marked filed" "$(cat "$B/$f")" "- filed #"
lacks "no fix task from a step line" "$(ls "$B/docs/tasks/backlog")" "start-on-the-phone"
# guards (#922): the human test's failures went their own way, apart from every other failure.
fid="$(sed -n 's/^- filed #\([0-9]*\): .*/\1/p' "$B/$f")"
fx="$(ls "$B"/docs/tasks/backlog/"$fid"-*.md 2>/dev/null | head -1)"
has "…through the fix pass: the fix task is titled for the failure" "$(head -1 "$fx")" "Fix #33: the button is grey"
has "…it keeps the human test as its owner" "$(cat "$fx")" "**Fixes**: #33"
has "…the plan records the round" "$(sed -n '/^## Fix pass/,$p' "$B/docs/plans/9-walk.md")" "- Round 1 · 2026-10-25 · #33: the button is grey → #$fid"
awk '{ print } /^- filed #/ { print "- fail: the save fails"; print "- fail: the list is empty" }' "$B/$f" > "$B/$f.t" && mv "$B/$f.t" "$B/$f"
lib sprintbias_human_test_file_failures "$f" >/dev/null
is "two failures in one pass: one round" "$(grep -c '^- Round 2 · ' "$B/docs/plans/9-walk.md")" "1"
is "…each its own fix task, marked filed" "$(grep -c '^- filed #' "$B/$f")" "3"

echo "5. edges"
board
member 41 next "Loop A" 42 "- [ ] a works when the screen is
  rotated mid-flow"
member 42 next "Loop B" 41 "- [ ] b works"
plan 4 41 42
ht="$(ensure 4)"
body="$(signoff "$ht")"
has "a cycle keeps member list order" "$body" "**1. Loop A.**"
has "…and lists both" "$body" "**2. Loop B.**"
lacks "no plan checks: no The whole plan step" "$body" "The whole plan"
has "a wrapped check is joined into one line" "$body" "- [ ] #41: a works when the screen is rotated mid-flow"
# A tagged line the person rewords in the test is theirs: a refresh leaves it.
sed -i.bak 's/#42: b works/#42: b works well/' "$B/$ht" && rm -f "$B/$ht.bak"
ensure 4 >/dev/null
is "a reworded tagged line: one line for the check" "$(grep -c '#42:' "$B/$ht")" "1"
has "…in the person's wording" "$(cat "$B/$ht")" "- [ ] #42: b works well"
board
member 51 next "Only" none ""
plan 5 51
is "a plan with no checks gets no human test" "$(ensure 5)" ""
is "…and none is made" "$(ls "$B/docs/tasks/review" | wc -l | tr -d ' ')" "0"
board
member 52 next "Only" none ""
PLAN_CHECKS="- [ ] Walk it" plan 6 52
ht="$(ensure 6)"
has "only plan checks: one step, The whole plan" "$(signoff "$ht")" "**1. The whole plan.**"
member 54 next "Help me." none "- [ ] it helps"
plan 3 54
ht="$(ensure 3)"
has "a title ending in a period gets no second one" "$(signoff "$ht")" "**1. Help me.**"

echo "6. hand and editor edits never make a check read as new"
board
member 61 next "A" none "- [ ] a has a trailing space
- [ ] a plain"
member 62 next "B" none "- [ ] b plain"
plan 2 61 62
ht="$(ensure 2)"
sed -i.bak 's/[[:space:]]*$//' "$B/$ht" && rm -f "$B/$ht.bak"   # editor trims on save
ensure 2 >/dev/null
is "trimmed trailing space: no duplicate" "$(grep -c 'trailing space' "$B/$ht")" "1"
sed -i.bak 's/$/'$'\r''/' "$B/$ht" && rm -f "$B/$ht.bak"         # saved with CRLF
snap="$(cat "$B/$ht")"
ensure 2 >/dev/null
is "CRLF line ends: a refresh writes nothing" "$(cat "$B/$ht")" "$snap"
# An agent arranges steps with no blank line between a check and the next step.
cat > "$B/$ht" <<'EOF'
# Task 63: Human test for plan 2

**Owner**: human
**Plan**: 2

## Signoff (human)

Work top to bottom: each step sets up the next.
**Before you start.** Open it.
**1. First.**
- [ ] #61: a has a trailing space
- [ ] #61: a plain
**2. Then.**
- [ ] #62: b plain

## Results
EOF
snap="$(cat "$B/$ht")"
ensure 2 >/dev/null
is "steps with no blank lines: a refresh writes nothing" "$(cat "$B/$ht")" "$snap"
lacks "…and a step line never joins a check" "$(items "$ht")" "Then."
printf -- '- [ ] a works offline\n' >> "$B/docs/tasks/next/61-m.md"
ensure 2 >/dev/null
before "…a new check lands after its tag" "$ht" "- [ ] #61: a plain" "- [ ] #61: a works offline"
before "…before the next step" "$ht" "- [ ] #61: a works offline" "**2. Then.**"

echo "8. a deferred human test: the plan closes now, the test runs later"
board
export SPRINTBIAS_BREAK=off
landed() {  # landed ID SIGNOFF — a member in review/ with a proof line
    printf '# Task %s: Landed\n\n**Depends on**: none\n**Tests**: none\n\n## Problem\n\nx\n\n## Signoff (human)\n\n%s\n\n## Completed\n\n**Proof**: 2026-10-25 · bash t.sh · pass\n' \
        "$1" "$2" > "$B/docs/tasks/review/$1-m.md"
}
ship() { (cd "$B" && bash docs/sprintbias/scripts/ship.sh "$@" 2>&1) || true; }
humans() { grep -l '^\*\*Owner\*\*: human' "$B"/docs/tasks/*/*.md 2>/dev/null | grep -c . || true; }
landed 71 "- [ ] a works"
plan 9 71
ht="$(ensure 9)"
hid="${ht##*/}"; hid="${hid%%-*}"
out="$(ship plan:9 --test-later <<< "y")"
has "--test-later says the test is set aside" "$out" "Human test #$hid set aside for later"
lacks "the test is off the plan's member list" "$(lib sprintbias_plan_member_ids docs/plans/9-walk.md)" "$hid"
dht="docs/tasks/review/${ht##*/}"
is "it stays in review/" "$([ -f "$B/$dht" ] && echo yes)" "yes"
has "**Plan**: none" "$(cat "$B/$dht")" "**Plan**: none"
has "**From plan**: 9" "$(cat "$B/$dht")" "**From plan**: 9"
has "a dated note says how to close it" "$(cat "$B/$dht")" "**Deferred**: 2026-10-25 — plan 9 closes without this test"
is "the member closes without it" "$([ -f "$B/docs/tasks/done/71-m.md" ] && echo yes)" "yes"
lacks "the test did not close with the plan" "$(ls "$B/docs/tasks/done")" "${ht##*/}"
lib sprintbias_is_deferred_human_test "$dht" >/dev/null && ok "it reads as a deferred human test" || bad "it reads as a deferred human test"
is "the y retires the plan" "$([ -f "$B/docs/plans/9-walk.md" ] && echo kept || echo retired)" "retired"
plan 9 71   # the same plan id again, to prove the deferred test's refresh
member 73 next "Late" none "- [ ] c works"
lib sprintbias_plan_add_member docs/plans/9-walk.md 73 >/dev/null
is "a later refresh makes no second test (prints nothing)" "$(ensure 9)" ""
is "still one human test" "$(humans)" "1"
has "the deferred test gains the new check" "$(cat "$B/$dht")" "- [ ] #73: c works"
snap="$(cat "$B/$dht")"
ensure 9 >/dev/null
is "a re-run with nothing new writes nothing" "$(cat "$B/$dht")" "$snap"
out="$(cd "$B" && bash docs/sprintbias/scripts/plan-start.sh 9 --commit-only 2>&1 || true)"
is "plan start makes no second test" "$(humans)" "1"
lacks "plan start does not name it as the plan's test" "$out" "Human test: $dht"
lacks "it is no follow-up of plan 9" "$(lib sprintbias_plan_followups 9)" "$hid"
out="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 9 2>&1 || true)"
lacks "plan check does not ask to run it" "$out" "Run the human test"
has "ship <id> names the close" "$(ship "$hid")" "ship --accept $hid"
printf -- '- fail: c is broken\n' >> "$B/$dht"
has "--accept --dry-run counts the fix tasks" "$(ship --accept "$hid" --dry-run)" "1 failure(s) under ## Results would become fix tasks"
out="$(ship --accept "$hid")"
has "--accept files each failure" "$out" "Filed 1 fix task(s)"
is "…and the test stays open" "$([ -f "$B/$dht" ] && echo yes)" "yes"
has "…marked filed" "$(cat "$B/$dht")" "- filed #"
fix="$(grep -l '^\*\*Fixes\*\*: #'"$hid" "$B"/docs/tasks/*/*.md | head -1)"
[ -n "$fix" ] && ok "a fix task names the test" || bad "a fix task names the test"
has "--accept waits while the fix is open" "$(ship --accept "$hid")" "held"
mv "$fix" "$B/docs/tasks/done/"
has "--accept closes it once the fix is done" "$(ship --accept "$hid")" "deferred human test → done/"
is "…in done/" "$([ -f "$B/docs/tasks/done/${ht##*/}" ] && echo yes)" "yes"
board
landed 75 "- [ ] e works"
plan 11 75
ht="$(ensure 11)"; hid="${ht##*/}"; hid="${hid%%-*}"
ship plan:11 --test-later <<< "y" >/dev/null
has "--accept with no failures moves it straight to done/" "$(ship --accept "$hid")" "deferred human test → done/"
has "--test-later needs plan:N" "$(ship --test-later)" "--test-later applies to plan:N only"

echo "10. breaker: a deferred human test across previews, re-runs and hand edits"
board
landed 91 "- [ ] g works"
plan 13 91
out="$(ship --test-later plan:13 --dry-run)"
has "--dry-run with no test yet previews the one it would set aside" "$out" "would be made from the plan's checks and set aside"
is "…and makes nothing" "$(humans)" "0"
out="$(ship --test-later plan:13 <<< "n")"
has "flag before plan:N works" "$out" "set aside for later"
dht="$(grep -l '^\*\*Owner\*\*: human' "$B"/docs/tasks/review/*.md | head -1)"; dht="${dht#"$B/"}"
hid="${dht##*/}"; hid="${hid%%-*}"
has "a second --test-later says it is already set aside" "$(ship plan:13 --test-later <<< "n")" "already set aside"
is "…still one human test" "$(humans)" "1"
ship >/dev/null
is "bulk promote leaves it in review/" "$([ -f "$B/$dht" ] && echo yes)" "yes"
mkdir -p "$B/docs/tasks/next"; mv "$B/$dht" "$B/docs/tasks/next/"
is "work names --accept as its close" "$(lib sprintbias_human_close "docs/tasks/next/${dht##*/}")" "./sprint.sh ship --accept $hid"
printf -- '- fail: g is broken\n' >> "$B/docs/tasks/next/${dht##*/}"
out="$(ship --accept "$hid")"
lacks "a hand-moved test with a failure never closes unfiled" "$(ls "$B/docs/tasks/done")" "${dht##*/}"
has "…its failure is filed" "$(cat "$B"/docs/tasks/*/"${dht##*/}")" "- filed #"
has "--accept --dry-run says held while a fix is open" "$(ship --accept "$hid" --dry-run)" "held"
board
landed 95 "- [ ] h works"
plan 14 95
ship plan:14 --test-later <<< "y" >/dev/null
rec="$(cat "$B"/docs/history/*14* 2>/dev/null || true)"
lacks "the history record lists no follow-up for it" "$rec" "## Follow-ups"
has "…it names the deferred human test" "$rec" "Human test for plan 14"
board
landed 97 "- [ ] k works"
plan 15 97
ht="$(ensure 15)"; hid="${ht##*/}"; hid="${hid%%-*}"
sed -i.bak 's/^\*\*Plan\*\*: 15/**Plan**: none\
**From plan**: #15/' "$B/$ht" && rm -f "$B/$ht.bak"
awk -v id="$hid" '$0 !~ "^- #"id" " { print }' "$B/docs/plans/15-walk.md" > "$B/p" && mv "$B/p" "$B/docs/plans/15-walk.md"
is "a test deferred by hand (From plan: #15) is found" "$(lib sprintbias_plan_deferred_human_test docs/plans/15-walk.md)" "$ht"
unset SPRINTBIAS_BREAK

echo "9. the human test takes each check; assumptions stay with their task"
board
member 81 next "Light" none "<!-- sb:hint  what only a person can judge -->

- [ ] the light turns green
- [ ] the light is bright when the
  room is dark"
member 82 review "Power" none "- [ ] the board boots" "- The board runs on 5V from USB"
PLAN_CHECKS="- [ ] Walk it once" plan 12 81 82
ht="$(ensure 12)"
has "a member's check is in the human test" "$(cat "$B/$ht")" "- [ ] #81: the light turns green"
has "…a wrapped one joined" "$(cat "$B/$ht")" "- [ ] #81: the light is bright when the room is dark"
has "…and the plan's own" "$(cat "$B/$ht")" "- [ ] Walk it once"
is "the member's Signoff holds no check after the move" "$(items docs/tasks/next/81-m.md)" ""
has "…its heading stays" "$(cat "$B/docs/tasks/next/81-m.md")" "## Signoff (human)"
has "…and its comment" "$(cat "$B/docs/tasks/next/81-m.md")" "<!-- sb:hint  what only a person can judge -->"
lacks "…the wrapped line's tail is gone too" "$(cat "$B/docs/tasks/next/81-m.md")" "room is dark"
has "…the next section is intact" "$(cat "$B/docs/tasks/next/81-m.md")" "## Problem"
is "a landed member's Signoff is emptied too" "$(items docs/tasks/review/82-m.md)" ""
is "the plan's own Signoff is emptied" "$(items docs/plans/12-walk.md)" ""
has "…its heading stays" "$(cat "$B/docs/plans/12-walk.md")" "## Signoff (human)"
lacks "an assumption is no check" "$(cat "$B/$ht")" "5V"
is "…and its task keeps it" "$(lib _sprintbias_items docs/tasks/review/82-m.md assumed)" "The board runs on 5V from USB"
s1="$(cat "$B/$ht")"; s2="$(cat "$B/docs/tasks/next/81-m.md")"
ensure 12 >/dev/null
is "a re-run writes nothing to the human test" "$(cat "$B/$ht")" "$s1"
is "…nor to the member" "$(cat "$B/docs/tasks/next/81-m.md")" "$s2"
# A check added to the member later moves on the next refresh.
printf -- '- [ ] the buzzer sounds\n' >> "$B/docs/tasks/next/81-m.md"
ensure 12 >/dev/null
has "a check added later moves on refresh" "$(cat "$B/$ht")" "- [ ] #81: the buzzer sounds"
is "…and leaves the member" "$(items docs/tasks/next/81-m.md)" ""
# A check the human test already holds is not added twice, and still leaves the member.
printf -- '- [ ] the light turns green\n' >> "$B/docs/tasks/next/81-m.md"
ensure 12 >/dev/null
is "a check already in the human test is not added again" "$(grep -c '#81: the light turns green' "$B/$ht")" "1"
is "…and leaves the member" "$(items docs/tasks/next/81-m.md)" ""
# The person's edits stay: a reworded line, a ticked box, a deleted check.
sed -i.bak -e 's/#81: the light turns green$/#81: the light turns green within a second/' \
    -e 's/^- \[ \] #81: the buzzer sounds/- [x] #81: the buzzer sounds/' \
    -e '/#81: the light is bright/d' "$B/$ht" && rm -f "$B/$ht.bak"
s1="$(cat "$B/$ht")"
ensure 12 >/dev/null
is "the person's edits stay: a refresh writes nothing" "$(cat "$B/$ht")" "$s1"
# An assumption reworded in its task: still no check, so the refresh writes nothing.
member 82 review "Power" none "" "- The board runs on 5V from a USB port"
s1="$(cat "$B/$ht")"
ensure 12 >/dev/null
is "a reworded assumption writes nothing" "$(cat "$B/$ht")" "$s1"
lacks "the two-copy sync is gone from the library" "$(cat "$SRC/lib.sh")" "closest stale"

echo "11. breaker #561: a person-only task's steps never join the human test"
board
# person ID DIR TITLE OWNER [EXTRA_META] — an **Owner** task with go-live steps
# under Signoff (human) and an assumption, as a writer might mix them.
person() {
    printf '# Task %s: %s\n\n**Owner**: %s\n**Depends on**: none\n%s\n## Problem\n\nx\n\n## Signoff (human)\n\n- [ ] Set the live secret in the host (%s)\n\n## Completed\n\n### Assumptions\n- The host has a secrets screen (%s)\n' \
        "$1" "$3" "$4" "${5:-}" "$1" "$1" > "$B/docs/tasks/$2/$1-p.md"
}
member 101 review "Build the payment page" none "- [ ] A live card payment shows Paid"
person 102 next "Set the live keys" "human"
person 103 backlog "Roll out the release" "Human (store account)"
person 104 next "Approve the listing" '`human`' "**Safety hold**: live secrets"
person 105 next "Agent work" "agent"
plan 30 101 102 103 104 105
ht="$(ensure 30)"
body="$(signoff "$ht")"
has "the agent task's check that it works joins" "$body" "- [ ] #101: A live card payment shows Paid"
lacks "Owner: human: no step line joins" "$body" "(102)"
lacks "Owner: Human (store account): no step line joins" "$body" "(103)"
lacks "Owner: \`human\` with a Safety hold: no step line joins" "$body" "(104)"
lacks "a person-only task's assumption never joins" "$body" "#102 assumed:"
lacks "…nor one in another person-only task" "$body" "#104 assumed:"
lacks "…and it gets no walkthrough step" "$body" "Set the live keys"
has "Owner: agent still joins" "$body" "- [ ] #105: Set the live secret in the host (105)"
lacks "…and its assumption is no check" "$body" "secrets screen (105)"
snap="$(cat "$B/$ht")"
person 106 next "Flip the DNS" "human"
lib sprintbias_plan_add_member docs/plans/30-walk.md 106 >/dev/null
ensure 30 >/dev/null
is "a person-only task added later: the refresh writes nothing" "$(cat "$B/$ht")" "$snap"
board
person 111 next "Only person work" "human"
plan 31 111
is "a plan whose only checks sit in a person-only task gets no human test" "$(ensure 31)" ""
is "…and none is made" "$(ls "$B/docs/tasks/review" | wc -l | tr -d ' ')" "0"
board
person 121 next "Set the keys" "human"
member 122 next "Use the keys" 121 "- [ ] The page loads with the live key"
plan 32 122 121
has "the dry-run preview at sign-off lists only agent checks" \
    "$(lib sprintbias_plan_human_checks docs/plans/32-walk.md)" "- [ ] #122: The page loads with the live key"
lacks "…never the person-only steps" "$(lib sprintbias_plan_human_checks docs/plans/32-walk.md)" "(121)"
ht="$(ensure 32)"
has "an agent task depending on a person-only one keeps its step" "$(signoff "$ht")" "**1. Use the keys.**"
is "…the only check in the test" "$(items "$ht" | wc -l | tr -d ' ')" "1"
has "a person-only task keeps its own steps" "$(cat "$B/docs/tasks/next/121-p.md")" "- [ ] Set the live secret in the host (121)"

echo "12. the human test comes last: made only once the plan has landed"
# guards #921: a human test made at plan start put the person ahead of the automated work.
board
member 141 next "Glow" none "- [ ] it glows"
member 142 next "Hum" none
plan 40 141 142
is "an open plan gets no human test" "$(lib sprintbias_plan_ensure_human_test docs/plans/40-walk.md)" ""
has "…and its member keeps the check" "$(cat "$B/docs/tasks/next/141-m.md")" "- [ ] it glows"
for id in 141 142; do mv "$B/docs/tasks/next/$id-m.md" "$B/docs/tasks/review/"
    printf '\n## Completed\n\n**Proof**: 2026-10-25 · bash t.sh · pass\n' >> "$B/docs/tasks/review/$id-m.md"; done
printf '# Task 143: Tests for plan 40: Walk\n\n**From plan**: 40\n**Tests**: bash t.sh\n' > "$B/docs/tasks/next/143-tt.md"
lib sprintbias_plan_add_member docs/plans/40-walk.md 143 >/dev/null
is "every member landed but the test task not green: none yet" "$(lib sprintbias_plan_ensure_human_test docs/plans/40-walk.md)" ""
rm "$B/docs/tasks/next/143-tt.md"; sed -i.bak '/#143/d' "$B/docs/plans/40-walk.md" && rm -f "$B/docs/plans/40-walk.md.bak"
ht="$(lib sprintbias_plan_ensure_human_test docs/plans/40-walk.md)"
has "landed with nothing left to test: the human test is made" "$ht" "docs/tasks/review/"
has "…holding the check" "$(cat "$B/$ht")" "- [ ] #141: it glows"
board
member 151 review "Empty" none "- [ ]
- [ ] <!-- sb:hint  what only a person can judge -->"
plan 41 151
is "an empty - [ ] is never a check" "$(lib sprintbias_plan_human_checks docs/plans/41-walk.md)" ""
printf '\n## Completed\n\n**Proof**: 2026-10-25 · bash t.sh · pass\n' >> "$B/docs/tasks/review/151-m.md"
is "…so a landed plan of empty items gets no human test" "$(lib sprintbias_plan_ensure_human_test docs/plans/41-walk.md)" ""
# guards #921: an assumption is the worker's call, shown with its Decided lines.
member 152 review "Calls" none "" "- The board runs on 5V"
printf -- '- Decided: one tone, because it is simpler\n' >> "$B/docs/tasks/review/152-m.md"
calls="$(cd "$B" && source docs/sprintbias/lib.sh && eval "$(sed -n '/^_task_calls() {/,/^}/p' docs/sprintbias/scripts/work.sh)" && _task_calls docs/tasks/review/152-m.md 2>&1)"
has "the run prints an assumption with the calls" "$calls" "- Assumed: The board runs on 5V"
has "…beside the Decided lines" "$calls" "- Decided: one tone"

echo "13. plan start organizes the plan, then counts the human checks for later"
# A stub AI plays the organize pass by STUB_ORG; the gate stamps READY (lib-work-stub.sh).
. "$REPO/docs/tests/lib-work-stub.sh" --stub
HOOK="$TMP/org-hook.sh"
cat > "$HOOK" <<'HOOKEOF'
case "$prompt" in *"You organize plan"*) ;; *) return 0 ;; esac
echo x >> docs/tmp/org-calls
t() { sed -i.b "s|^\*\*$2\*\*:.*|**$2**: $3|" "docs/tasks/$1" && rm -f "docs/tasks/$1.b"; }
repair=0; case "$prompt" in *"The shell checked your last pass"*) repair=1 ;; esac
case "${STUB_ORG:-good}:$repair" in
  good:0|cycle-fix:1)
    t backlog/201-m.md Tests "bash t/a.sh"; t backlog/201-m.md "Depends on" none
    t backlog/202-m.md Tests "bash t/b.sh"; t backlog/202-m.md "Depends on" 201
    sed -i.b '/the page renders/d' docs/tasks/backlog/202-m.md && rm -f docs/tasks/backlog/202-m.md.b
    printf '\n## Decided\n\n- Decided: #202 builds on #201, because both change the page\n' >> docs/plans/50-walk.md
    stub_end ORGANIZED "organized" ;;
  part*:0)
    t backlog/201-m.md Tests "bash t/ios.sh"; t backlog/201-m.md "Depends on" none
    t backlog/202-m.md Tests "bash t/b.sh"; t backlog/202-m.md "Depends on" 201
    stub_end ORGANIZED "organized" ;;
  suite*:0)
    t backlog/201-m.md Tests "bash t/run-all.sh"; t backlog/201-m.md "Depends on" none
    t backlog/202-m.md Tests "bash t/b.sh"; t backlog/202-m.md "Depends on" 201
    stub_end ORGANIZED "organized" ;;
  suite-fix:1|part-fix:1)
    printf '%s' "$prompt" > docs/tmp/org-repair
    t backlog/201-m.md Tests "bash t/a.sh"
    stub_end ORGANIZED "organized" ;;
  cycle*:*)
    t backlog/201-m.md Tests "bash t/a.sh"; t backlog/201-m.md "Depends on" 202
    t backlog/202-m.md Tests "bash t/b.sh"; t backlog/202-m.md "Depends on" 201
    stub_end ORGANIZED "organized" ;;
  error:*) STUB_RC=1 stub_end --error error_during_execution ;;
  *) stub_end ORGANIZED "nothing to change" ;;
esac
HOOKEOF
stub_cli "$TMP/org-cli" "$HOOK"
org_board() {
    board; mkdir -p "$B/docs/tmp"
    printf '# Task 201: Page\n\n**Depends on**: none\n**Tests**: none\n\n## Done when (automated)\n\n- [ ] x works: \`bash t/a.sh\`\n\n## Signoff (human)\n\n- [ ] the colors feel right\n' > "$B/docs/tasks/backlog/201-m.md"
    printf '# Task 202: Form\n\n**Depends on**: none\n**Tests**: none\n\n## Done when (automated)\n\n- [ ] y works: \`bash t/b.sh\`\n\n## Signoff (human)\n\n- [ ] the page renders\n' > "$B/docs/tasks/backlog/202-m.md"
    plan 50 201 202
}
start() {  # start [ARGS] -> plan start 50's output in OUT, exit code in RC
    RC=0
    OUT="$(cd "$B" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/org-cli" SPRINTBIAS_FAST=off STUB_ORG="${STUB_ORG:-good}" \
        bash docs/sprintbias/scripts/plan-start.sh 50 "$@" </dev/null 2>&1)" || RC=$?
}
calls() { grep -c . "$B/docs/tmp/org-calls" 2>/dev/null || echo 0; }
org_board
start
is "the organize pass runs once, before the readiness check" "$(calls)" "1"
printf '%s\n' "$OUT" > "$B/docs/tmp/start.out"
before "…its line comes before the gate's" "docs/tmp/start.out" "▸ Organizing plan 50: one pass over every member" "▸ Gating: 201-m.md"
has "it says where its calls went" "$OUT" "✓ Organized: each change is a - Decided: line in docs/plans/50-walk.md"
has "the plan records each change as a Decided line" "$(cat "$B/docs/plans/50-walk.md")" "- Decided: #202 builds on #201"
is "a machine-provable check left Signoff" "$(lib _sprintbias_items docs/tasks/next/202-m.md signoff)" ""
has "the person-only check stays in its member" "$(cat "$B/docs/tasks/next/201-m.md")" "- [ ] the colors feel right"
has "plan start counts the checks left for after the tests" "$OUT" "Human test after the plan's tests: 1 check"
is "plan start makes no human test" "$(ls "$B/docs/tasks/review/" | grep -c human-test || true)" "0"
is "members organized and ready entered next/" "$(ls "$B/docs/tasks/next/" | grep -c -- '-m.md')" "2"
start
is "a re-run on unchanged members skips the pass" "$(calls)" "1"
has "…with one line" "$OUT" "Organized: unchanged since "
printf '\nedited\n' >> "$B/docs/tasks/next/201-m.md"
start
is "an edited member runs the pass again" "$(calls)" "2"
org_board
start --commit-only
is "--commit-only skips the pass" "$(calls)" "0"
has "…with one line" "$OUT" "Organized: skipped (--commit-only)"
org_board
STUB_ORG=cycle start
is "a failed check gets one repair turn" "$(calls)" "2"
is "…then plan start stops" "$RC" "1"
has "…naming the failed check" "$OUT" "✗ Organize check failed: Depends on cycle: #201 #202"
is "…and moves nothing" "$(ls "$B/docs/tasks/backlog/" | tr '\n' ' ')" "201-m.md 202-m.md "
org_board
STUB_ORG=cycle-fix start
is "a repair that fixes the plan lets the start go on" "$RC" "0"
has "…into next/" "$(ls "$B/docs/tasks/next/")" "202-m.md"
# guards #921 breaker: a cycle only between doing/ members, which the pass must leave as they
# are, stopped plan start after a repair turn the pass could not use.
org_board
member 203 doing "Ctx1" 204; member 204 doing "Ctx2" 203
plan 50 201 202 203 204
STUB_ORG=good start
is "a cycle among context-only members leaves the start going" "$RC" "0"
lacks "…with no failed check" "$OUT" "Organize check failed"
org_board
STUB_ORG=none start
has "a pass that leaves a member with no targeted check is repaired, then stops" "$OUT" "✗ Organize check failed: #201 has no targeted check on its **Tests** line"
is "…with exit 1" "$RC" "1"
# guards #958: a member whose **Tests** named only the whole suite ran the full suite as its proof.
SUITE_ONLY="#201 names only the whole suite on its **Tests** line → name the targeted test that proves it"
org_board; printf 'TEST_SUITE=bash t/run-all.sh\n' > "$B/docs/sprintbias.conf"
printf '# Map\n\n## Commands\n\n**Test one:** `bash t/test-<name>.sh` — one script\n' > "$B/docs/project.md"
STUB_ORG=suite-fix start
has "a suite-only member goes to the repair turn, with the map's Test one form" "$(cat "$B/docs/tmp/org-repair")" "$SUITE_ONLY (the map's **Test one:** form: bash t/test-<name>.sh)"
is "…which fixes it, and the start goes on" "$RC" "0"
lacks "…with no warning" "$OUT" "⚠ $SUITE_ONLY"
org_board; printf 'TEST_SUITE=bash t/run-all.sh\n' > "$B/docs/sprintbias.conf"
STUB_ORG=suite start
is "a suite-only member left after the repair turn: one repair turn" "$(calls)" "2"
has "…warns" "$OUT" "⚠ $SUITE_ONLY"
lacks "…fails nothing" "$OUT" "Organize check failed"
is "…and plan start goes on" "$RC" "0"
has "…into next/" "$(ls "$B/docs/tasks/next/")" "201-m.md"
# guards #965: a member whose **Tests** named only ios_test.sh, a script the wrapper suite runs,
# passed as targeted and ran half the suite as its proof.
org_board; printf 'TEST_SUITE=bash t/suite.sh
TEST_ROOTS=t
' > "$B/docs/sprintbias.conf"
mkdir -p "$B/t"; printf '#!/usr/bin/env bash
bash t/api.sh && bash t/ios.sh
' > "$B/t/suite.sh"; : > "$B/t/api.sh"; : > "$B/t/ios.sh"
STUB_ORG=part-fix start
has "a member naming only a suite part goes to the repair turn" "$(cat "$B/docs/tmp/org-repair")" "$SUITE_ONLY"
is "…which fixes it, and the start goes on" "$RC" "0"
lacks "…with no warning" "$OUT" "⚠ $SUITE_ONLY"
rm -rf "$B/t"
org_board
STUB_ORG=error start
has "an AI session that errors prints one warning" "$OUT" "⚠ The organize pass returned no result; plan start goes on"
lacks "…and stops nothing" "$OUT" "✗ Organize check failed"
is "…no repair turn" "$(calls)" "1"
org_board
sed -i.bak '/the colors feel right/d' "$B/docs/tasks/backlog/201-m.md" && rm -f "$B/docs/tasks/backlog/201-m.md.bak"
STUB_ORG=good start
has "a plan with no person-only check needs no human test" "$OUT" "Human test: none needed"
org_board
OUT="$(cd "$B" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/plan-start.sh 50 </dev/null 2>&1)" || true
has "emit prints the organize prompt" "$OUT" "You organize plan 50"
printf '%s\n' "$OUT" > "$B/docs/tmp/emit.out"
before "…before the readiness prompts" "docs/tmp/emit.out" "▸ Organize prompt emitted above — run it before the readiness prompts below." "▸ Plan 50 (2 members): gating 2 member(s) — run the review prompt(s) above."
has "the prompt carries the shape facts" "$OUT" "PLAN SHAPE"
has "…the shared architect questions" "$OUT" "**Efficient to build?**"
has "…the emulation-first rule" "$OUT" "a simulated flow, an emulated device, a rendered page"
has "…the merge rule" "$OUT" "**Merge a rebuild.**"
has "…and the result contract" "$OUT" "verdict is one of: ORGANIZED."

echo "7. prompts and manual"
lacks "task-creation leaves the layout to the human test builder" "$(cat "$SRC/ai/task-creation.md")" "**Before you start.**"
has "task-creation puts go-live steps in the person-only task" "$(tr '\n' ' ' < "$SRC/ai/task-creation.md")" "nothing in a person-only task joins the human test"
has "manual glossary says walkthrough" "$(grep -A1 -F '**human test**' "$SB_SRC/DOCUMENTATION.md")" "walkthrough"
# guards: help/plan.md named only `plan check N` as the refresh that moves a later check,
# while work plan N and ship move it too (signoff-lib.sh sprintbias_plan_ensure_human_test).
_plan_help="$(tr '\n' ' ' < "$SRC/help/plan.md")"
has "help plan names every refresh that moves a later check" "$_plan_help" "moves on the next \`work plan N\`, \`plan check N\` or \`ship plan:N\`"
has "help plan: plan start organizes the plan" "$_plan_help" "First, one AI pass organizes the plan"
has "help plan: a human test only when a person is needed, after all automated work" "$_plan_help" "A human test exists only when a check needs a person, and it comes after all automated work"
has "help ship: the human test comes after the tests" "$(tr '\n' ' ' < "$SRC/help/ship.md")" "With the tests green, it makes or refreshes the human test, last"
has "manual glossary: made after every automated check" "$(grep -F '**human test**' "$SB_SRC/DOCUMENTATION.md")" "after every automated check and task is done"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
