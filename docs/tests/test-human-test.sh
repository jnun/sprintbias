#!/usr/bin/env bash
# Test: a plan's human test reads as one walkthrough a person works top to
# bottom, and a refresh keeps every line where it is.
#
#   1. A new human test: opening line, Before you start paragraph, one numbered
#      bold step per member with checks (prerequisites first, landed members
#      too), each check tagged, then The whole plan.
#   2. Refresh: a new check lands after its tag's last line ('#ID assumed:'
#      shares '#ID'; untagged after the last untagged check), else under
#      New since the last pass; a re-run with nothing new writes nothing.
#   3. An older flat human test and a hand-arranged one keep their order.
#   4. Step lines and the paragraph are never read as checks; ## Results
#      '- fail:' filing still works.
#   11. A person-only task (**Owner**: human, any written form) adds no check,
#      assumption or step; the agent task's check that it works does.
#   5. Edges: a wrapped check, a checked box, a reworded check, a dependency
#      cycle, a member with no checks, no plan-level checks.
#
# Sandboxed: real lib, no AI. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$REPO/docs/sprintbias"
export NO_COLOR=1 SPRINTBIAS_TODAY=2026-10-25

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
    cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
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
ensure() { lib sprintbias_plan_ensure_human_test "docs/plans/$1-walk.md"; }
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
has "an assumption keeps its tag" "$body" "- [ ] #13 assumed: The board runs on 5V"
has "a plan check stays a check" "$body" "- [ ] Walk the whole flow once"
is "step lines sit between blank lines" \
    "$(awk '/^\*\*[0-9]+\./ { getline n; if (n != "" || p != "") bad++ } { p = $0 } END { print bad + 0 }' "$B/$ht")" "0"
is "only the checks are read as checks" "$(items "$ht" | wc -l | tr -d ' ')" "5"
lacks "the paragraph is never read as a check" "$(items "$ht")" "Before you start"
lacks "a step line is never read as a check" "$(items "$ht")" "Wire the board"
has "## Results follows" "$(cat "$B/$ht")" "## Results"

echo "2. refresh places each new check, never moves one"
snap="$(cat "$B/$ht")"
ensure 7 >/dev/null
is "a re-run with nothing new writes nothing" "$(cat "$B/$ht")" "$snap"
printf '\n## Completed\n\n### Assumptions\n- The tone is 440 Hz\n- Decided: one tone, because it is simpler\n' >> "$B/docs/tasks/next/12-m.md"
printf -- '- [ ] Pair a second speaker\n' > "$TMP/add"
member 15 next "Late add" none "- [ ] The late thing works"
lib sprintbias_plan_add_member docs/plans/7-walk.md 15 >/dev/null
printf '\n- [ ] Unplug it and nothing breaks\n' >> "$B/docs/plans/7-walk.md"
ensure 7 >/dev/null
after="$(cat "$B/$ht")"
is "no existing line moved or changed" "$(diff <(printf '%s\n' "$snap") <(printf '%s\n' "$after") | grep -c '^<' || true)" "0"
before "#ID assumed: lands after its tag's last line" "$ht" "- [ ] #12: The tone sounds right" "- [ ] #12 assumed: The tone is 440 Hz"
before "…inside its own step" "$ht" "- [ ] #12 assumed: The tone is 440 Hz" "**3. Pair the speaker.**"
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
printf '\n## Completed\n\n### Assumptions\n- a runs offline\n' >> "$B/docs/tasks/next/21-m.md"
member 24 next "D" none "- [ ] d works"
lib sprintbias_plan_add_member docs/plans/8-walk.md 24 >/dev/null
ensure 8 >/dev/null
f=docs/tasks/review/23-ht.md
lacks "the flat list is not rewritten into steps" "$(cat "$B/$f")" "Work top to bottom"
before "its order is kept" "$f" "- [ ] #22: b works" "- [ ] #21: a works"
before "a tagged new check lands after its tag" "$f" "- [ ] #21: a works" "- [ ] #21 assumed: a runs offline"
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
printf '\n## Completed\n\n### Assumptions\n- b keeps state\n' >> "$B/docs/tasks/next/32-m.md"
ensure 9 >/dev/null
f=docs/tasks/review/33-ht.md
has "the agent's Before you start is kept" "$(cat "$B/$f")" "Open the app on the phone, signed in as the test user."
before "hand order kept" "$f" "**1. Start on the phone.**" "**2. Then the web.**"
before "a ticked check still anchors its tag" "$f" "- [x] #32: b works" "- [ ] #32 assumed: b keeps state"
before "…in its step" "$f" "- [ ] #32 assumed: b keeps state" "**2. Then the web.**"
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
# A line tagged #42: is the framework's copy: reworded in the test, it is
# swapped back to its member's wording.
sed -i.bak 's/#42: b works/#42: b works well/' "$B/$ht" && rm -f "$B/$ht.bak"
ensure 4 >/dev/null
is "a reworded tagged line: one line for the check" "$(grep -c '#42:' "$B/$ht")" "1"
has "…in its member's wording" "$(cat "$B/$ht")" "- [ ] #42: b works"
lacks "…and the reworded copy is gone" "$(cat "$B/$ht")" "b works well"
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
printf '\n## Completed\n\n### Assumptions\n- a works offline\n' >> "$B/docs/tasks/next/61-m.md"
ensure 2 >/dev/null
before "…a new check lands after its tag" "$ht" "- [ ] #61: a plain" "- [ ] #61 assumed: a works offline"
before "…before the next step" "$ht" "- [ ] #61 assumed: a works offline" "**2. Then.**"

echo "8. a deferred human test: the plan closes now, the test runs later"
board
export SPRINTBIAS_BREAK=off
landed() {  # landed ID SIGNOFF — a member in review/ with a proof line
    printf '# Task %s: Landed\n\n**Depends on**: none\n**Tests**: none\n\n## Problem\n\nx\n\n## Signoff (human)\n\n%s\n\n## Completed\n\n**Proof**: 2026-10-25 · bash t.sh · pass\n' \
        "$1" "$2" > "$B/docs/tasks/review/$1-m.md"
}
ship() { (cd "$B" && bash docs/sprintbias/scripts/ship.sh "$@" 2>&1) || true; }
# stamp N — polish left plan N green (no git here: any stamp holds).
stamp() { mkdir -p "$B/docs/tmp"; echo "- 2026-10-25 10:00" > "$B/docs/tmp/polish-plan-$1.pass"; }
humans() { grep -l '^\*\*Owner\*\*: human' "$B"/docs/tasks/*/*.md 2>/dev/null | grep -c . || true; }
landed 71 "- [ ] a works"
plan 9 71
ht="$(ensure 9)"
hid="${ht##*/}"; hid="${hid%%-*}"
stamp 9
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
stamp 14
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

echo "9. a check reworded in its task replaces the old line"
board
member 81 next "Light" none "- [ ] the light turns green"
plan 12 81
ht="$(ensure 12)"
member 81 next "Light" none "- [ ] the light turns green within a second"
ensure 12 >/dev/null
has "the new wording is in" "$(cat "$B/$ht")" "- [ ] #81: the light turns green within a second"
lacks "the old wording is gone" "$(grep -xF -- '- [ ] #81: the light turns green' "$B/$ht" || true)" "green"
is "one line for the check" "$(grep -c '#81:' "$B/$ht")" "1"
sed -i.bak 's/^- \[ \] #81: .*/- [x] #81: the light turns green within a second/' "$B/$ht" && rm -f "$B/$ht.bak"
member 81 next "Light" none "- [ ] the light turns green within one second"
ensure 12 >/dev/null
has "a reworded check is unchecked again" "$(cat "$B/$ht")" "- [ ] #81: the light turns green within one second"
member 81 next "Light" none "- [ ] the light turns green within one second
- [ ] the buzzer sounds"
ensure 12 >/dev/null
has "a new check beside it is added" "$(cat "$B/$ht")" "- [ ] #81: the buzzer sounds"
is "…and nothing else changed" "$(grep -c '#81:' "$B/$ht")" "2"
sum="$(cksum < "$B/$ht")"
ensure 12 >/dev/null
is "a re-run after a swap writes nothing" "$(cksum < "$B/$ht")" "$sum"

echo "9b. breaker: rewordings in the forms task files are written in"
board
# A check wrapped across lines in its task file, reworded on its second line.
member 82 next "Wrap" none "- [ ] the screen shows the total after the
  card is tapped"
plan 16 82
ht="$(ensure 16)"
member 82 next "Wrap" none "- [ ] the screen shows the total after the
  card is tapped twice"
ensure 16 >/dev/null
has "a wrapped check reworded: the new wording is in" "$(cat "$B/$ht")" "- [ ] #82: the screen shows the total after the card is tapped twice"
is "…one line for the check" "$(grep -c '#82:' "$B/$ht")" "1"
# A wrapped check reworded on its first line, its continuation unchanged.
member 82 next "Wrap" none "- [ ] the display shows the total after the
  card is tapped twice"
ensure 16 >/dev/null
is "a wrapped check reworded on its first line: one line" "$(grep -c '#82:' "$B/$ht")" "1"
# An assumption reworded in its task's ### Assumptions.
board
member 83 review "Power" none "" "- The board runs on 5V from USB"
plan 17 83
ht="$(ensure 17)"
member 83 review "Power" none "" "- The board runs on 5V from a USB port"
ensure 17 >/dev/null
has "an assumption reworded: the new wording is in" "$(cat "$B/$ht")" "- [ ] #83 assumed: The board runs on 5V from a USB port"
is "…one line for it" "$(grep -c '#83 assumed:' "$B/$ht")" "1"
# A member task moved to another folder between the two wordings.
board
member 84 next "Move" none "- [ ] the fan spins up"
plan 18 84
ht="$(ensure 18)"
rm "$B/docs/tasks/next/84-m.md"
member 84 review "Move" none "- [ ] the fan spins up quietly"
ensure 18 >/dev/null
is "a member moved between folders: one line for its reworded check" "$(grep -c '#84:' "$B/$ht")" "1"
# A person rewords the line in the test, untagged, and the member's check changes too.
board
member 85 next "Edit" none "- [ ] the door locks"
plan 19 85
ht="$(ensure 19)"
sed -i.bak 's/#85: the door locks/the door locks with the key fob/' "$B/$ht" && rm -f "$B/$ht.bak"
member 85 next "Edit" none "- [ ] the door locks at once"
ensure 19 >/dev/null
has "a person's untagged line stays" "$(cat "$B/$ht")" "- [ ] the door locks with the key fob"
has "…and the source wording is added" "$(cat "$B/$ht")" "- [ ] #85: the door locks at once"
# No git at all: the tagged line is swapped for the new wording.
board
member 86 next "Nogit" none "- [ ] the bell rings"
plan 20 86
ht="$(ensure 20)"
member 86 next "Nogit" none "- [ ] the bell rings twice"
ensure 20 >/dev/null
is "no git: the reworded check swaps its line" "$(grep -c '#86:' "$B/$ht")" "1"
has "…in the new wording" "$(cat "$B/$ht")" "- [ ] #86: the bell rings twice"
# Breaker 747: a check rewritten in new words (little overlap) still swaps its tagged line.
board
member 87 next "Chime" none "- [ ] the bell rings"
plan 21 87
ht="$(ensure 21)"
member 87 next "Chime" none "- [ ] a chime plays when someone presses the button"
ensure 21 >/dev/null
is "a check rewritten in new words: one line for it" "$(grep -c '#87:' "$B/$ht")" "1"
has "…in the new wording" "$(cat "$B/$ht")" "- [ ] #87: a chime plays when someone presses the button"
# Two checks: one rewritten in new words, one kept, one added: no stale line lingers.
member 87 next "Chime" none "- [ ] a chime plays when someone presses the button
- [ ] the porch light stays on"
ensure 21 >/dev/null
member 87 next "Chime" none "- [ ] the doorbell is heard in every room
- [ ] the porch light stays on
- [ ] the camera records the visitor"
ensure 21 >/dev/null
is "rewritten, kept and added: one line each" "$(grep -c '#87:' "$B/$ht")" "3"
lacks "…the stale wording is gone" "$(cat "$B/$ht")" "a chime plays"
has "…the kept check stays" "$(cat "$B/$ht")" "#87: the porch light stays on"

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
has "…with its assumption" "$body" "- [ ] #105 assumed: The host has a secrets screen (105)"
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
ht="$(ensure 32)"
has "an agent task depending on a person-only one keeps its step" "$(signoff "$ht")" "**1. Use the keys.**"
is "…the only check in the test" "$(items "$ht" | wc -l | tr -d ' ')" "1"
has "the dry-run preview at sign-off lists only agent checks" \
    "$(lib sprintbias_plan_human_checks docs/plans/32-walk.md)" "- [ ] #122: The page loads with the live key"
lacks "…never the person-only steps" "$(lib sprintbias_plan_human_checks docs/plans/32-walk.md)" "(121)"

echo "7. prompts and manual"
lacks "task-creation leaves the layout to the human test builder" "$(cat "$SRC/ai/task-creation.md")" "**Before you start.**"
has "task-creation puts go-live steps in the person-only task" "$(tr '\n' ' ' < "$SRC/ai/task-creation.md")" "nothing in a person-only task joins the human test"
has "manual glossary says walkthrough" "$(grep -A1 -F '**human test**' "$REPO/DOCUMENTATION.md")" "walkthrough"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
