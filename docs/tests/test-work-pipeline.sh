#!/usr/bin/env bash
# Test: ./sprint.sh work runs everything to sign-off, and polish fixes what it
# finds (task 668). Stub CLI, no live AI; a throwaway board per section.
#
#   1. Bare work: starts the READY plan, works next/ (two plans and a task in
#      no plan), polishes each plan whose members landed and the task in no
#      plan, and ends with the sign-off list; the seeded bug is fixed in place
#      with a Decided line, no task is filed, and the plan is stamped green.
#   2. --safe: the same bug is reported and filed as one task; code unchanged.
#   3. A fix that still fails after 2 repair rounds is reverted and filed as
#      one task (never one per member); ship plan:N then refuses.
#   4. A person's step is filed as the person's task and listed for them.
#   5. Bounds: at most 3 look-again rounds; a second CLI crash stops the run;
#      --hours takes a whole number; work N runs the same stages on one task.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline.sh ==="

echo "Test 1: bare work runs to sign-off; polish fixes the seeded bug, files nothing"
board
out="$(run work)"
has "plan 2 (all members in backlog/) is started" "$out" "Starting plan 2 (all members in backlog/)"
eq  "every task landed in review/" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md 201-thing-201.md 301-thing-301.md "
has "plan 1 is polished" "$out" "Polish plan 1:"
has "plan 2 is polished" "$out" "Polish plan 2:"
has "the task in no plan is polished" "$out" "Polish the tasks in no plan:"
eq  "the seeded bug is fixed in the code" "$(cat "$B/src/bug.sh")" "echo ok"
eq  "no task filed" "$(tasks_now)" "4"
has "the fix is a Decided line in its task" "$(cat "$B"/docs/tasks/review/10[12]-*.md)" "- Decided: fixed the seeded bug in src/bug.sh, because it printed BUG"
[ -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "plan 1 is stamped green" || bad "plan 1 is stamped green"
has "the plan records its polish" "$(cat "$B/docs/plans/1-one.md")" "## Polish"
has "sign-off: plan 1 is ready" "$out" "plan 1: polished, suite green → ./sprint.sh ship plan:1"
has "sign-off: the task in no plan is ready" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
has "sign-off: one Next command" "$out" "Next: ./sprint.sh ship plan:1"
hasnt "work's own checklist stays quiet inside the run" "$out" "Your turn"
hasnt "plan members get no audit while the plan runs" "$out" "Read-only audit"
hasnt "no per-task Audit step line prints" "$out" "Audit:"
out="$(cd "$B" && bash sprint.sh ship plan:1 --dry-run 2>&1 || true)"
has "ship plan:1 reads the polish stamp" "$out" "Polished"
hasnt "ship plan:1 runs no suite" "$out" "Suite:"

echo "Test 2: --safe reports and files the bug as one task; the code is unchanged"
board
out="$(run work --safe)"
eq  "the code is unchanged" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "one task filed" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
hasnt "no Decided line" "$(cat "$B"/docs/tasks/review/*.md)" "- Decided: fixed"
has "the plan reads polish left work open" "$out" "Needs you:"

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
board
out="$(STUB_STUCK=1 STUB_FILES="$B/src/bug.sh" run work)"
[ -f "$B/src/bug.sh" ] && ok "an absolute path is not deleted" || bad "an absolute path is not deleted"
eq  "an absolute path inside the project is reverted" "$(cat "$B/src/bug.sh" 2>/dev/null)" "echo BUG"
board
out="$(STUB_STUCK=1 STUB_FILES='`src/bug.sh`, `src/w-101.sh`' run work)"
eq  "a backticked list is reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "a file the fix did not touch stays" "$(cat "$B/src/w-101.sh")" "w101"
board
echo keep > "$B/../outside-$N.txt"
out="$(STUB_STUCK=1 STUB_FILES="../outside-$N.txt, src/bug.sh" run work)"
eq  "a path outside the project is left alone" "$(cat "$B/../outside-$N.txt" 2>/dev/null)" "keep"
eq  "the rest of the list is still reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
rule="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; sprintbias_polish_rule "plan 1" a r 0 0 "" docs/tasks/review/101-thing-101.md')"
hasnt "the lane leaves the Decided line to the shell (one line per fix)" "$rule" "add one line under"
has   "the lane is told its fixed line is the Decided line" "$rule" "Your fixed line becomes the task's - Decided: line"

echo "Test 4: a person's step joins the plan's human test, and holds nothing"
board
out="$(STUB_PERSON=1 run work plan 1)"
eq  "no person-step task is filed" "$(ls "$B"/docs/tasks/*/ | grep -c 'person-step' || true)" "0"
eq  "no member is held" "$(grep -l '^\*\*Held\*\*' "$B"/docs/tasks/*/*.md 2>/dev/null | wc -l | tr -d ' ')" "0"
s="sign in to the store console — only the account owner holds the login"
has "the step is in its task's Signoff (human)" "$(cat "$B"/docs/tasks/*/101-*.md)" "- [ ] $s"
ht="$(grep -l '^# Task [0-9]*: Human test for plan 1' "$B"/docs/tasks/review/*.md 2>/dev/null | head -1)"
has "the plan's human test holds it" "$(cat "$ht" 2>/dev/null)" "$s"
has "the sign-off list sends the person to the human test" "$out" "run the human test"
eq  "work plan 1 leaves plan 2 alone" "$(ls "$B/docs/tasks/backlog" | grep -c '^301-' || true)" "1"

echo "Test 5: bounds"
board
echo "STUB_NEWTASK_201=500" >> "$TMP_ENV"
out="$(run work)"
eq  "at most 3 look-again rounds (4 work rounds)" "$(grep -c 'Look again (round' <<<"$out")" "3"
has "the run says the next work carries on" "$out" "Still workable after 3 look-again rounds"
board
echo "STUB_CRASH_101=1" >> "$TMP_ENV"; echo "STUB_CRASH_102=1" >> "$TMP_ENV"
out="$(run work --steady)"
has "a second CLI crash stops the run" "$out" "stopped: the AI CLI crashed twice"
hasnt "no polish after the stop" "$out" "Polish plan"
board
# work.sh exits 130 when Ctrl-C stops it; the run ends there.
printf '#!/usr/bin/env bash\n[ -n "${_SPRINTBIAS_ARGS_ONLY:-}" ] && exit 0\necho "work round" >> "$STUB_EVENTS"\nexit 130\n' > "$B/docs/sprintbias/scripts/work.sh"
out="$(run work --steady)"
eq  "Ctrl-C in a work round ends the run: one round" "$(grep -c '^work round' "$STUB_EVENTS")" "1"
has "…named as the stop" "$out" "stopped: interrupted (Ctrl-C)"
hasnt "…with no look-again round" "$out" "Look again (round"
hasnt "…and no polish" "$out" "Polish plan"
out="$(run work --hours x)"
has "--hours takes a whole number" "$out" "--hours needs a whole number"
out="$(run work --hours 2 --dry-run)"
hasnt "--hours N is not read as task N when plan N exists" "$out" "No task 2"
board
out="$(run work 201)"
eq  "work N lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "work N polishes that task" "$out" "Polish task #201"
has "work N ends with the sign-off list" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
board
out="$(run work 201 --no-break)"
eq  "work N --no-break lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "…with its Proof line" "$(cat "$B/docs/tasks/review/201-thing-201.md")" "**Proof**:"
hasnt "…and no breaker or polish" "$out" "Polish task"
eq  "…and no AI step after the worker" "$(grep -vc '^work' "$STUB_EVENTS" || true)" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
