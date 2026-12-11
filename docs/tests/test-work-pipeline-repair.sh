#!/usr/bin/env bash
# Test: what ./sprint.sh work does with a fix that will not hold and a
# person's step (split from test-work-pipeline.sh so each runs under a
# minute). Stub CLI, no live AI; a throwaway board per section.
#
#   3. A fix that still fails after 2 repair rounds is reverted and filed as
#      one task (never one per member); ship plan:N then refuses.
#   3b. The files: list of a reverted fix (absolute, backticked, outside the
#      project), read and reverted at the function level.
#   4. A person's step is filed as the person's task and listed for them.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline-repair.sh ==="

echo "Test 3: a fix still failing after 2 repair rounds is reverted and filed once"
board
out="$(STUB_STUCK=1 run work)"
eq  "the half fix is reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "two repair rounds" "$(grep -c '^repair' "$STUB_EVENTS")" "2"
eq  "one task for the finding, none per member" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
has "the run names it" "$out" "still failing after 2 repair rounds (reverted)"
out="$(cd "$B" && printf 'y\n' | bash sprint.sh ship plan:1 2>&1 || true)"
has "ship plan:1 waits for the filed fix" "$out" "Plan 1 reads doing, not review"

echo "Test 3b: a reverted fix's files: as agents write them (polish lane 2)"
# The files: parser and the revert, called at the function level; Test 3 runs
# the same revert through a whole work run.
board
pol() { (cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; "$@"' _ "$@"); }
(cd "$B" && echo w101 > src/w-101.sh && git add -A)
pol _sb_polish_snapshot "$TMP/snap3b"
echo half >> "$B/src/bug.sh"
SB_POLISH_SNAP="$TMP/snap3b" pol _sb_polish_restore "$B/src/bug.sh" >/dev/null
[ -f "$B/src/bug.sh" ] && ok "an absolute path is not deleted" || bad "an absolute path is not deleted"
eq  "an absolute path inside the project is reverted" "$(cat "$B/src/bug.sh" 2>/dev/null)" "echo BUG"
eq  "an absolute path reads as the project path" "$(pol _sb_polish_files "$B/src/bug.sh" "")" "src/bug.sh"
eq  "a backticked list is reverted" "$(pol _sb_polish_files '`src/bug.sh`, `src/w-101.sh`' "" | tr '\n' ' ')" "src/bug.sh src/w-101.sh "
eq  "a file the fix did not touch stays" "$(cat "$B/src/w-101.sh")" "w101"
eq  "a path outside the project is left alone" "$(pol _sb_polish_files "../outside-$N.txt, src/bug.sh" "" | tr '\n' ' ')" "src/bug.sh "
eq  "the rest of the list is still reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
rule="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; sprintbias_polish_rule "plan 1" a r 0 0 "" docs/tasks/review/101-thing-101.md')"
hasnt "the lane leaves the Decided line to the shell (one line per fix)" "$rule" "add one line under"
has   "the lane is told its fixed line is the Decided line" "$rule" "Your fixed line becomes the task's - Decided: line"

echo "Test 3c: the run's final suite counts a failure filed already only by a whole file name"
# guards: a finding filed on lib.sh hid an unrelated red script that names polish-lib.sh: no repair, no task.
printf 'docs/sprintbias/lib.sh bash docs/tests/test-lib-unused.sh\n' > "$TMP/run.list.filed"
printf '  FAIL: lanes (found: polish-lib.sh:812)\n' > "$TMP/fail-other"
printf '  FAIL: lib.sh at most 6000 lines\n' > "$TMP/fail-same"
pol _sb_polish_filed_already "$TMP/fail-other" "$TMP/run.list" && bad "a longer name holding it is a new failure" || ok "a longer name holding it is a new failure"
pol _sb_polish_filed_already "$TMP/fail-same" "$TMP/run.list" && ok "the file's own name is filed already" || bad "the file's own name is filed already"

echo "Test 4: a person's step moves into the plan's human test, and holds nothing"
board
out="$(STUB_PERSON=1 run work plan 1)"
eq  "no person-step task is filed" "$(ls "$B"/docs/tasks/*/ | grep -c 'person-step' || true)" "0"
eq  "no member is held" "$(grep -l '^\*\*Held\*\*' "$B"/docs/tasks/*/*.md 2>/dev/null | wc -l | tr -d ' ')" "0"
s="sign in to the store console — only the account owner holds the login"
ht="$(grep -l '^# Task [0-9]*: Human test for plan 1' "$B"/docs/tasks/review/*.md 2>/dev/null | head -1)"
has "the plan's human test holds it, tagged" "$(cat "$ht" 2>/dev/null)" "- [ ] #101: $s"
hasnt "…and it left its task's Signoff (human)" "$(cat "$B"/docs/tasks/*/101-*.md)" "- [ ] $s"
has "…which keeps its heading" "$(cat "$B"/docs/tasks/*/101-*.md)" "## Signoff (human)"
has "the sign-off list sends the person to the human test" "$out" "run the human test"
eq  "work plan 1 leaves plan 2 alone" "$(ls "$B/docs/tasks/backlog" | grep -c '^301-' || true)" "1"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
