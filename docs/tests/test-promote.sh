#!/usr/bin/env bash
# Test: promote — the test-gated close path proves itself (task 333 / plan 15).
#
# The one command that closes work is dogfooded here: throwaway fixtures under a
# temp board, no live AI, no touch of the real docs/tasks/. Covers both gates —
# **Tests** gates the close, **Depends on** gates it too:
#   - **Tests** green            → review/ → done/
#   - a failing test             → back to next/ with a Rework item, run exits 1
#   - none / missing field       → skipped, does not fail the run (exit 0)
#   - out-of-tree **Tests** path → back to next/ with the guardrail message
#   - legacy **Proven by** alias → still read, green → done/
#   - open **Depends on** prereq → held in review/, not moved (self-clears)
#   - plan fully in done/        → prints the plan-retire hint
#   - --reject <id> "report"     → linked fix task (**Fixes**, Crew, Plan),
#
# ship plan:N: test-promote-plan.sh; the hold rule: test-promote-hold.sh; the
# run lock and several ids: test-promote-ids.sh.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail
# The breaker before sign-off has its own test (test-edge-cases.sh); these
# fixtures check the shell gates, so it stays off here.
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote.sh ==="

# --- Test 1: Tests green → done/ ---
echo "Test 1: a task whose **Tests** all pass moves review/ → done/"
setup
write_pass_test green.sh
make_review 700 tests-green "**Tests**: docs/tests/green.sh"
run_promote
assert_eq "exit 0 on a clean green promote" "0" "$RC"
assert_eq "moved to done/" "true" "$(in_done 700-tests-green.md)"
assert_eq "no longer in review/" "false" "$(in_review 700-tests-green.md)"

# --- Test 2: failing test → back to next/ with a Rework item, run exits 1 ---
echo "Test 2: a failing **Tests** script sends the task back to next/ with a Rework item"
setup
write_fail_test red.sh
make_review 701 tests-red "**Tests**: docs/tests/red.sh"
run_promote
assert_eq "exit 1 when a named test fails" "1" "$RC"
assert_eq "back in next/" "true" "$(in_next 701-tests-red.md)"
assert_eq "not moved to done/" "false" "$(in_done 701-tests-red.md)"
_rw=$(cat "$BOARD/docs/tasks/next/701-tests-red.md" 2>/dev/null || true)
assert_contains "Rework section written" "$_rw" "## Rework (round 1)"
assert_contains "Rework names the failing test" "$_rw" '- [ ] **Tests pass: red.sh** — `bash docs/tests/red.sh` exits 0 (FAIL (exit 1)).'
assert_contains "summary says sent back" "$OUT" "1 sent back to work"
assert_contains "next command is work" "$OUT" "Next: ./sprint.sh work"

echo "Test 2b: the rework Hint names the failure, never a PASS line that says fail"
setup
printf '#!/usr/bin/env bash\necho "  PASS: a FAIL line is kept"\necho "  PASS: Error named"\necho "  FAIL: the real one"\nexit 1\n' > "$BOARD/docs/tests/mixed.sh"
make_review 703 tests-mixed "**Tests**: docs/tests/mixed.sh"
run_promote
_rw=$(cat "$BOARD/docs/tasks/next/703-tests-mixed.md" 2>/dev/null || true)
assert_eq "Hint names the real failure" "1" "$(grep -c 'Hint:.*FAIL: the real one' <<<"$_rw" || true)"
assert_eq "Hint carries no PASS line" "0" "$(grep -c 'Hint:.*PASS' <<<"$_rw" || true)"

# --- Test 3: none / missing → skipped, does not fail the run ---
echo "Test 3: **Tests: none** is skipped for human sign-off and does not fail"
setup
make_review 702 tests-none "**Tests**: none"
run_promote
assert_eq "exit 0 — a skip is not a failure" "0" "$RC"
assert_eq "stays in review/ for a human" "true" "$(in_review 702-tests-none.md)"
assert_contains "reports the skip with its one-line close" "$OUT" "./sprint.sh ship --accept 702"

# --- Test 3b: --accept <id> is the person's sign-off ---
echo "Test 3b: --accept <id> closes a no-Tests task; named Tests still gate; holds apply"
setup
make_review 705 accept-none "**Tests**: none"
make_review 706 accept-other "**Tests**: none"
run_promote --accept 705
assert_eq "accept exits 0" "0" "$RC"
assert_eq "accepted task in done/" "true" "$(in_done 705-accept-none.md)"
assert_contains "says it was your sign-off" "$OUT" "#705  accepted → done/  (your sign-off)"
assert_eq "only the named task moved" "true" "$(in_review 706-accept-other.md)"
write_fail_test accept-red.sh
make_review 707 accept-red "**Tests**: docs/tests/accept-red.sh"
run_promote --accept 707
assert_eq "named Tests still run: red exits 1" "1" "$RC"
assert_eq "red task goes back to next/" "true" "$(in_next 707-accept-red.md)"
make_task 708 accept-prereq backlog
make_review 709 accept-held "**Tests**: none" "708"
run_promote --accept 709
assert_eq "an open Depends on still holds" "true" "$(in_review 709-accept-held.md)"
assert_contains "names the open prereq" "$OUT" "#708 → backlog"
run_promote --accept
assert_eq "--accept without an id prints usage" "2" "$RC"
assert_contains "usage names the id" "$OUT" "ship --accept <id>"
run_promote --accept 706 --reject
assert_eq "--accept refuses other modes" "2" "$RC"

# --- Test 4: out-of-tree path → stays in review/ with the guardrail message ---
echo "Test 4: a **Tests** path outside docs/tests/ is refused with a guardrail line"
setup
make_review 703 tests-outside "**Tests**: /etc/passwd"
run_promote
assert_eq "exit 1 on an out-of-tree path" "1" "$RC"
assert_eq "back to next/ (never ran an arbitrary path)" "true" "$(in_next 703-tests-outside.md)"
assert_contains "names the test-root guardrail" "$OUT" "/etc/passwd → not under a test root (docs/tests/)"

# --- Test 5: legacy **Proven by** alias still read ---
echo "Test 5: the legacy **Proven by** field is still read and gates the close"
setup
write_pass_test proven.sh
make_review 704 proven-alias "**Proven by**: docs/tests/proven.sh"
run_promote
assert_eq "exit 0 via legacy alias" "0" "$RC"
assert_eq "moved to done/ via **Proven by**" "true" "$(in_done 704-proven-alias.md)"

# --- Test 5b: Tests entries — prose, a bash prefix, TEST_ROOTS, arguments ---
echo "Test 5b: Tests reads whole entries: prose waits, bash prefix runs, TEST_ROOTS and args"
setup
write_pass_test ok.sh
make_review 780 prose-tests "**Tests**: Fixed the one failing test"
make_review 781 bash-prefix "**Tests**: \`bash docs/tests/ok.sh\`; docs/tests/ok.sh (new), docs/tests/ok.sh"
printf 'TEST_ROOTS=scripts/\n' > "$BOARD/docs/sprintbias.local.conf"
make_review 783 outside-root "**Tests**: src/run.sh"
run_promote
assert_eq "prose-only Tests stays in review/" "true" "$(in_review 780-prose-tests.md)"
assert_contains "prose-only Tests waits for --accept" "$OUT" "#780  **Tests** names no script"
assert_eq "a bash prefix and a (note) still run the script" "true" "$(in_done 781-bash-prefix.md)"
assert_eq "a script outside every root goes back" "true" "$(in_next 783-outside-root.md)"
assert_contains "names the roots it checked" "$OUT" "src/run.sh → not under a test root (docs/tests/ scripts/)"
setup
mkdir -p "$BOARD/scripts"
printf '#!/usr/bin/env bash\n[ "$1" = "tests/test_api.py" ] && [ "$2" = "-k" ] && [ "$3" = "login" ]\n' > "$BOARD/scripts/pytest.sh"
printf 'TEST_ROOTS=scripts/\n' > "$BOARD/docs/sprintbias.local.conf"
make_review 784 args-pass "**Tests**: scripts/pytest.sh tests/test_api.py -k login"
make_review 785 args-quoted "**Tests**: docs/tests/ok.sh \$(touch PWNED) \`touch PWNED2\`"
write_pass_test ok.sh
run_promote
assert_eq "arguments reach the script" "true" "$(in_done 784-args-pass.md)"
assert_eq "an argument is quoted, never run as shell" "false" "$( [ -e "$BOARD/PWNED" ] || [ -e "$BOARD/PWNED2" ] && echo true || echo false)"

# --- Test 5c (breaker, #558): two roots, one basename; args reach the Rework ---
echo "Test 5c: scripts/test.sh and ios/scripts/test.sh keep their own logs; a file argument under a root stays an argument"
setup
mkdir -p "$BOARD/scripts" "$BOARD/ios/scripts" "$BOARD/tests"
printf 'echo AAA-failure-detail; exit 1\n' > "$BOARD/scripts/test.sh"
printf 'echo ok\n' > "$BOARD/ios/scripts/test.sh"
printf '[ "$1" = tests/test_api.py ] || { echo error: got "$*"; exit 1; }\n' > "$BOARD/scripts/pytest.sh"
printf 'exit 1\n' > "$BOARD/tests/test_api.py"
printf 'TEST_ROOTS=scripts/ ios/scripts/ tests/\n' > "$BOARD/docs/sprintbias.local.conf"
make_review 786 same-basename "**Tests**: scripts/test.sh, ios/scripts/test.sh"
make_review 787 file-arg "**Tests**: scripts/pytest.sh tests/test_api.py"
run_promote
_rw=$(cat "$BOARD/docs/tasks/next/786-same-basename.md" 2>/dev/null || true)
assert_contains "the failing script's own output is quoted" "$_rw" "AAA-failure-detail"
assert_eq "a test file under a root is the script's argument, not a second check" "true" "$(in_done 787-file-arg.md)"
setup
mkdir -p "$BOARD/scripts"
printf '[ "$1" = good ] || { echo error: bad arg; exit 1; }\n' > "$BOARD/scripts/check.sh"
printf 'TEST_ROOTS=scripts/\n' > "$BOARD/docs/sprintbias.local.conf"
make_review 788 args-fail "**Tests**: scripts/check.sh bad"
run_promote
_rw=$(cat "$BOARD/docs/tasks/next/788-args-fail.md" 2>/dev/null || true)
assert_contains "the Rework command keeps the arguments" "$_rw" '`bash scripts/check.sh bad` exits 0'
assert_contains "the Rework hint reads that run's log" "$_rw" "error: bad arg"

# --- Test 6: held by an open Depends-on prereq → not moved ---
echo "Test 6: a task with green Tests but an OPEN Depends-on prereq is held, not moved"
setup
write_pass_test held-green.sh
make_task 710 open-prereq backlog                 # prereq still open (backlog)
make_review 711 dependent "**Tests**: docs/tests/held-green.sh" "710"
run_promote
assert_eq "exit 0 — a dependency hold is not a failure" "0" "$RC"
assert_eq "held in review/ (dependent never leads its prereq)" "true" "$(in_review 711-dependent.md)"
assert_eq "not moved to done/" "false" "$(in_done 711-dependent.md)"
assert_contains "names the open prereq and its stage" "$OUT" "#710 → backlog"

# --- Test 6b: a prereq in review/ without proof still holds (in review, unproven) ---
echo "Test 6b: a prereq moved into review/ with no proof line keeps the dependent held"
mv "$BOARD/docs/tasks/backlog/710-open-prereq.md" "$BOARD/docs/tasks/review/710-open-prereq.md"
run_promote
assert_eq "unproven review/ prereq → dependent still in review/" "true" "$(in_review 711-dependent.md)"
assert_contains "hold names the prereq as in review, unproven" "$OUT" "#710 → in review, unproven"
assert_contains "one note says how to release it (promote or proof)" "$OUT" "**Proof**: YYYY-MM-DD"

# --- Test 6c: the hold self-clears once the prereq lands (review/ + proof) ---
echo "Test 6c: recording a proof line on the review/ prereq releases the dependent on re-run"
printf '\n## Completed\n\n**Proof**: 2026-10-08 · bash docs/tests/x.sh · pass\n' \
    >> "$BOARD/docs/tasks/review/710-open-prereq.md"
run_promote
assert_eq "released once prereq landed → done/" "true" "$(in_done 711-dependent.md)"
assert_eq "no longer held in review/" "false" "$(in_review 711-dependent.md)"

# --- Test 7: plan-retire hint fires when a plan's members all reach done/ ---
echo "Test 7: promoting the last member of a plan prints the plan-retire hint"
setup
write_pass_test plan-green.sh
make_review 720 plan-member "**Tests**: docs/tests/plan-green.sh"
cat > "$BOARD/docs/plans/80-throwaway.md" <<EOF
# Plan 80: Throwaway

**Status:** STARTED

## Member tasks

- #720 — plan member
EOF
run_promote
assert_eq "member moved to done/" "true" "$(in_done 720-plan-member.md)"
assert_contains "names the plan for retirement" "$OUT" "plan done 80"

# --- Test 8: --reject files a linked fix task and holds the original ---------
echo "Test 8: ship --reject files a linked fix task, holds the original, traces dependents"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
write_pass_test rej-green.sh
make_landed() {  # ID SLUG STAGE DEPENDS — a proven task on plan 81, crew alice
    cat > "$BOARD/docs/tasks/$3/$1-$2.md" <<EOF
# Task $1: $2

**Plan**: 81
**Depends on**: $4
**Crew**: alice
**Tests**: docs/tests/rej-green.sh

## Problem

Throwaway reject fixture.

## Completed

**Proof**: 2026-10-08 · bash docs/tests/rej-green.sh · pass
EOF
}
make_landed 730 rejected review none
make_landed 731 dep-landed review 730
make_landed 732 dep-signed done 730
make_landed 733 dep-open next 730
printf '# Plan 81: Throwaway\n\n## Member tasks\n\n- #730 — rejected\n- #731 — dep\n' \
    > "$BOARD/docs/plans/81-throwaway.md"
run_promote --reject 730 'Saving crashes with "TypeError: x is undefined"
- export drops the last row
- human: the empty state reads cramped'
assert_eq "reject exits 0" "0" "$RC"
FIX=$(ls "$BOARD"/docs/tasks/backlog/*-fix-730-*.md 2>/dev/null | head -1)
FIXID=$(basename "${FIX:-none}" | grep -oE '^[0-9]+' || true)
assert_eq "fix task filed through newtask (next id)" "734" "$FIXID"
FIXBODY=$(cat "$FIX" 2>/dev/null || true)
assert_contains "fix task carries **Fixes**" "$FIXBODY" "**Fixes**: #730"
# fail: a person's reject must count as escaped in the field trial, never as agent-caught.
assert_contains "a --reject fix carries **Found by**: person" "$FIXBODY" "**Found by**: person"
# fail: the field-trial guide's caught/escaped greps must count agent fixes as caught only,
# person and pre-field (no Found by) fixes as escaped, and skip plan-level Fixes: none.
_ft=$(mktemp -d "${TMPDIR:-/tmp}/sb-ft.XXXXXX"); mkdir -p "$_ft/docs/tasks/backlog" "$_ft/docs/tasks/done"
printf '**Fixes**: #1\n**Found by**: agent\n' > "$_ft/docs/tasks/backlog/2-agent.md"
printf '**Fixes**: none\n**Found by**: agent\n' > "$_ft/docs/tasks/backlog/3-plan-agent.md"
printf '**Fixes**: #1\n**Found by**: person\n' > "$_ft/docs/tasks/done/4-person.md"
printf '**Fixes**: #1\n' > "$_ft/docs/tasks/done/5-legacy.md"
printf '**Fixes**: none\n' > "$_ft/docs/tasks/done/6-plain.md"
_ftcount() { (cd "$_ft" && bash -c "$(grep -E "# $1([: ]|$)" "$SPRINTBIAS_SRC/../guides/field-trial.md" | sed -E 's/[[:space:]]*# (caught|escaped).*$//')" | tr -d ' '); }
assert_eq "field-trial caught count: agent-filed fixes" "2" "$(_ftcount caught)"
assert_eq "field-trial escaped count: person and unfielded fixes" "2" "$(_ftcount escaped)"
rm -rf "$_ft"
assert_contains "fix task copies **Crew**" "$FIXBODY" "**Crew**: alice"
assert_contains "fix task copies **Plan**" "$FIXBODY" "**Plan**: 81"
assert_contains "each reported bug becomes a test to add" "$FIXBODY" "Add a test that fails on this, then make it pass: export drops the last row"
assert_contains "error output becomes a test to add" "$FIXBODY" 'make it pass: Saving crashes with "TypeError: x is undefined"'
assert_contains "test lines name the suite in backticks" "$FIXBODY" '`bash docs/tests/rej-green.sh`'
SIGNOFF=$(awk '/^## Signoff \(human\)/{s=1;next} /^## /{s=0} s' "$FIX")
assert_contains "untestable item goes to Signoff (human)" "$SIGNOFF" "- [ ] the empty state reads cramped"
assert_contains "fix task keeps the report in its Test log" "$FIXBODY" "## Test log"
assert_contains "fix listed on the original's plan" "$(cat "$BOARD/docs/plans/81-throwaway.md")" "- #734 — Fix #730"
# fail (#922): a rejection was filed apart from every other failure, with its own wording and no round.
assert_contains "the reject goes through the fix pass: titled for the report" "$(head -1 "$FIX")" 'Fix #730: Saving crashes with "TypeError: x is undefined"'
assert_contains "…and the plan records the round" "$(sed -n '/^## Fix pass/,$p' "$BOARD/docs/plans/81-throwaway.md")" "- Round 1 · "
assert_contains "…naming the rejected task and its fix" "$(cat "$BOARD/docs/plans/81-throwaway.md")" '#730: Saving crashes with "TypeError: x is undefined" → #734'
assert_eq "original stays in review/" "true" "$(in_review 730-rejected.md)"
assert_contains "original carries **Held**" "$(cat "$BOARD/docs/tasks/review/730-rejected.md")" "**Held**: fix #734"
assert_contains "landed dependent gets a re-check line" \
    "$(cat "$BOARD/docs/tasks/review/731-dep-landed.md")" "re-check: prerequisite #730 was sent back (fix #734)"
assert_contains "signed-off dependent gets a re-check line" \
    "$(cat "$BOARD/docs/tasks/done/732-dep-signed.md")" "re-check: prerequisite #730 was sent back"
assert_contains "done/ dependent is flagged in the output" "$OUT" "#732 is signed off (done/)"
assert_eq "done/ dependent is not moved" "true" "$(in_done 732-dep-signed.md)"
if grep -q "re-check" "$BOARD/docs/tasks/next/733-dep-open.md"; then
    echo "  FAIL: open dependent got a re-check line"; FAIL=$((FAIL + 1))
else
    echo "  PASS: open dependent gets no re-check line"; PASS=$((PASS + 1))
fi

# --- Test 9: Held holds dependents until the fix lands, the original until done/ ---
echo "Test 9: a Held original releases nothing until its fix lands, and closes after the fix is in done/"
# Bare ship leaves a started plan's members to ship plan:N (#721).
run_promote
assert_contains "bare ship lists a plan member for its plan" "$OUT" "#730  plan 81:  ./sprint.sh ship plan:81"
assert_eq "bare ship leaves the plan member in review/" "true" "$(in_review 731-dep-landed.md)"
# Plan 81 retires; its tasks now close one by one.
rm -f "$BOARD/docs/plans/81-throwaway.md"
run_promote
assert_eq "held original stays in review/" "true" "$(in_review 730-rejected.md)"
assert_contains "hold names the open fix" "$OUT" "fix #734 → backlog"
assert_eq "landed dependent of a held original stays in review/" "true" "$(in_review 731-dep-landed.md)"
assert_contains "dependent hold names the held prereq" "$OUT" "#730 → held (fix #734 not in review)"
# The fix lands (review/ + proof): dependents release, the original still waits.
mv "$FIX" "$BOARD/docs/tasks/review/"
FIX="$BOARD/docs/tasks/review/$(basename "$FIX")"
printf '\n## Completed\n\n**Proof**: 2026-10-08 · bash docs/tests/rej-green.sh · pass\n' >> "$FIX"
run_promote --dry-run
assert_contains "once the fix lands the dependent releases" "$OUT" "#731  proven green"
assert_contains "the original waits for its fix in done/" "$OUT" "fix #734 → review"
# The fix is signed off: the original closes.
mv "$FIX" "$BOARD/docs/tasks/done/"
run_promote
assert_eq "original closes once its fix is in done/" "true" "$(in_done 730-rejected.md)"

# --- Test 10: --reject guards ----------------------------------------------
echo "Test 10: --reject refuses a non-review/ task and an empty report"
run_promote --reject 733 "broken"
assert_eq "an unlanded id is refused" "1" "$RC"
assert_contains "names why" "$OUT" "reject works on work in review (review/ or done/)"
# Found broken after sign-off: a linked fix task is filed; the original stays done.
run_promote --reject 730 "breaks on an empty file"
assert_eq "a done/ task can be reported broken" "0" "$RC"
assert_contains "says the original stays signed off" "$OUT" "#730 stays in done/ (signed off)"
assert_not_contains "no close-later promise for a done/ task" "$OUT" "ship closes #730"
assert_eq "original stays in done/" "true" "$(in_done 730-rejected.md)"
_sfix=$(grep -l '^\*\*Fixes\*\*: #730$' "$BOARD"/docs/tasks/backlog/*.md 2>/dev/null | tail -1)
assert_eq "the fix task links the original" "true" "$([ -n "$_sfix" ] && echo true || echo false)"
assert_contains "the fix says it broke after sign-off" "$(cat "$_sfix" 2>/dev/null)" "was signed off, then found broken"
assert_contains "the original's test log links the fix" "$(cat "$BOARD/docs/tasks/done/730-rejected.md")" "found broken after sign-off: breaks on an empty file"
run_promote --reject 731
assert_eq "missing report prints usage" "2" "$RC"
assert_contains "usage names the report" "$OUT" 'ship --reject <id> "what is wrong"'

# --- Test 10a: --reject edges (breaker for #402) ---------------------------
echo "Test 10a: --reject keeps pasted fences, odd titles and repeat rejections intact"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
printf '# Task 770: Parse C:\\new\\temp paths\n\n**Held**: none\n**Tests**: none\n\n## Problem\n\nx\n' \
    > "$BOARD/docs/tasks/review/770-parse.md"
run_promote --reject 770 '

- save fails:
```
Error: boom
```
- login looks up the wrong account'
assert_eq "reject with a pasted fence exits 0" "0" "$RC"
_fx=$(grep -l '^\*\*Fixes\*\*: #770$' "$BOARD"/docs/tasks/backlog/*.md 2>/dev/null | tail -1 || true)
_fb=$(cat "$_fx" 2>/dev/null || true)
assert_contains "a pasted \`\`\` block gets a longer outer fence" "$_fb" '````'
assert_eq "the outer fence opens and closes" "2" "$(grep -c '^````$' "$_fx" 2>/dev/null || echo 0)"
assert_contains "a backslash in the title survives" "$_fb" 'Task #770 (Parse C:\new\temp paths)'
assert_contains "'looks up' is a bug to test, not a human check" "$_fb" "make it pass: login looks up the wrong account"
_o=$(cat "$BOARD/docs/tasks/review/770-parse.md")
assert_contains "log summary skips the blank first line and bullet" "$_o" "sent back: save fails: → fix #"
assert_contains "a hand-written Held: none is replaced" "$_o" "**Held**: fix #"
assert_not_contains "no 'none,' left on Held" "$_o" "**Held**: none,"
run_promote --reject 770 "second problem"
assert_contains "second rejection says the whole hold" "$OUT" "**Held**: fix #771, fix #772"
assert_contains "second rejection appends to Held" "$(cat "$BOARD/docs/tasks/review/770-parse.md")" "**Held**: fix #771, fix #772"
# One fix closed, the other open: the original still waits.
mv "$BOARD"/docs/tasks/backlog/771-*.md "$BOARD/docs/tasks/done/"
run_promote --accept 770
assert_eq "held by the open second fix: stays in review/" "true" "$(in_review 770-parse.md)"
assert_contains "names the open fix" "$OUT" "fix #772 → backlog"

# --- Test 10b: a **Tests** file runs the way the project runs it -----------
echo "Test 10b: .py runs through TEST_RUN or pytest, an executable directly"
setup
printf 'import sys\nsys.exit(0)\n' > "$BOARD/docs/tests/green_check.py"
printf 'import sys\nsys.exit(1)\n' > "$BOARD/docs/tests/red_check.py"
make_review 760 py-green "**Tests**: docs/tests/green_check.py"
make_review 761 py-red "**Tests**: docs/tests/red_check.py"
printf '\nTEST_RUN=python3 {}\n' >> "$BOARD/docs/sprintbias.conf"
run_promote
assert_eq "TEST_RUN runs a green .py: done/" "true" "$(in_done 760-py-green.md)"
assert_eq "TEST_RUN runs a red .py: back to next/" "true" "$(in_next 761-py-red.md)"
assert_contains "Rework names the project's runner" "$(cat "$BOARD/docs/tasks/next/761-py-red.md")" '`python3 docs/tests/red_check.py` exits 0'
mv "$BOARD/docs/tasks/next/761-py-red.md" "$BOARD/docs/tasks/review/"
assert_contains "red .py names its exit" "$OUT" "docs/tests/red_check.py → FAIL (exit 1)"
# {file} is the name alone, run from the tests folder (scripts/pytest.sh style).
printf '#!/usr/bin/env bash\ncd docs/tests && python3 "$1"\n' > "$BOARD/run-py.sh"
sed -i.bak 's#^TEST_RUN=python3 {}$#TEST_RUN=bash run-py.sh {file}#' "$BOARD/docs/sprintbias.conf"
mv "$BOARD/docs/tasks/done/760-py-green.md" "$BOARD/docs/tasks/review/"
run_promote 760
assert_eq "TEST_RUN with {file}: done/" "true" "$(in_done 760-py-green.md)"
# Not .sh, no TEST_RUN: an executable file runs directly (its own shebang).
sed -i.bak '/^TEST_RUN=bash run-py.sh/d' "$BOARD/docs/sprintbias.conf"
printf '#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n' > "$BOARD/docs/tests/exec_check"
chmod +x "$BOARD/docs/tests/exec_check"
make_review 762 exec-green "**Tests**: docs/tests/exec_check"
run_promote 762
assert_eq "an executable test runs by its shebang: done/" "true" "$(in_done 762-exec-green.md)"
# The fix task's proof command names the same runner.
printf '\nTEST_RUN=scripts/pytest.sh {file}\n' >> "$BOARD/docs/sprintbias.conf"
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
run_promote --reject 761 "an empty row crashes"
_fx=$(grep -l '^\*\*Fixes\*\*: #761$' "$BOARD"/docs/tasks/backlog/*.md 2>/dev/null | tail -1 || true)
assert_contains "fix task proof uses the project's runner" "$(cat "$_fx")" '`scripts/pytest.sh red_check.py`'
assert_not_contains "never bash on a .py" "$(cat "$_fx")" 'bash docs/tests/red_check.py'


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
