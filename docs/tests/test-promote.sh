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
#     original Held in review/, dependent trace, hold until the fix closes
#   - ship plan:N             → sign-off: a plan that reads review; it polishes
#     first unless polish left it green on this code (a fresh stamp runs no
#     suite or breaker); combined
#     Signoff (human) checklist; one y moves every member to done/; a held
#     original reads "held: fix #N" once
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

# --- Test 11-15: ship plan:N — the sign-off batch ------------------------

echo "Test 11: ship plan:N on a plan that is not review names what is open and runs nothing"
plan_board
set_suite 0 "all green"
mv "$BOARD/docs/tasks/review/743-ui.md" "$BOARD/docs/tasks/doing/743-ui.md"
run_promote plan:90 </dev/null
assert_eq "not-review exits 0" "0" "$RC"
assert_contains "says the plan is not review" "$OUT" "Plan 90 reads doing, not review"
assert_contains "names the open member and its folder" "$OUT" "#743  open — doing/"
assert_eq "suite did not run" "0" "$(suite_runs)"

echo "Test 12: a polished plan runs no suite, shows the combined checklist, and moves nothing without an answer"
plan_board
set_suite 0 "all green"
polish_stamp 90
run_promote plan:90 </dev/null
assert_eq "exit 0" "0" "$RC"
assert_eq "promote runs no suite" "0" "$(suite_runs)"
assert_contains "says polish left it green" "$OUT" "✓ Polished 2026-11-27 10:00"
ORDER=$(printf '%s\n' "$OUT" | grep -oE '^    #74[0-9]' | head -3 | tr -d ' #' | tr '\n' ' ')
assert_eq "landed tasks listed in dependency order" "742 741 743 " "$ORDER"
HT=$(ls "$BOARD"/docs/tasks/review/*-human-test-for-plan-90-*.md 2>/dev/null | head -1)
HTID=$(basename "${HT:-0-x}" | cut -d- -f1)
assert_eq "an older plan gets its human test in review/" "true" "$([ -n "$HT" ] && echo true || echo false)"
assert_contains "the human test is the person's" "$(cat "${HT:-/dev/null}")" "**Owner**: human"
assert_contains "it is listed last in the plan" "$(tail -n +1 "$BOARD/docs/plans/90-batch.md")" "- #$HTID — Human test for plan 90"
assert_contains "plan's own human checks" "$OUT" "- [ ] Walk the whole flow once"
assert_contains "member checks tagged by task" "$OUT" "- [ ] #741: Call the API from a browser"
assert_contains "names the human test" "$OUT" "Human test #$HTID — run these, then approve once:"
assert_contains "asks once, the human test closing with the batch" "$OUT" "Close plan 90: move 4 task(s) to done/ and retire the plan? [y/N]"
assert_contains "says how to report a failure" "$OUT" "Write '- fail: <what you saw>' under ## Results"
assert_contains "asks whether the plan is ready to close" "$OUT" "Is plan 90 ready to close? Before you answer y:"
assert_contains "…and names the human test as step 1" "$OUT" "1. Run the human test #$HTID"
assert_contains "no answer moves nothing" "$OUT" "Not closed — nothing moved"
assert_eq "every member still in review/" "true" "$(all_review)"

echo "Test 13: answering y moves every member to done/ and retires the plan"
run_promote plan:90 <<< "y"
assert_eq "exit 0" "0" "$RC"
assert_eq "still no suite run" "0" "$(suite_runs)"
assert_eq "741 in done/" "true" "$(in_done 741-api.md)"
assert_eq "742 in done/" "true" "$(in_done 742-store.md)"
assert_eq "743 in done/" "true" "$(in_done 743-ui.md)"
assert_eq "the human test in done/" "true" "$(in_done "$(basename "$HT")")"
assert_contains "the y retires the plan" "$OUT" "✓ Plan 90 complete — every member in done/. Retired"
assert_eq "the plan file is gone" "false" "$([ -f "$BOARD/docs/plans/90-batch.md" ] && echo true || echo false)"

echo "Test 14: no stamp, or code changed since: ship polishes first, then asks the close question"
# The polish lanes run on the suite's one AI stub (lib-work-stub.sh).
. "$(dirname "$0")/lib-work-stub.sh" --stub
POLISH_STUB_DIR="$(mktemp -d)"; POLISH_STUB="$POLISH_STUB_DIR/stub"; stub_cli "$POLISH_STUB"
run_polish_ship() { SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$POLISH_STUB" SPRINTBIAS_RETRIES=0 run_promote "$@"; }
plan_board
set_suite 0 "all green"
run_polish_ship plan:90 </dev/null
assert_eq "missing stamp: exit 0" "0" "$RC"
assert_contains "missing stamp: says it polishes first" "$OUT" "Not polished on this code yet: polishing first"
assert_contains "missing stamp: the plan's polish pass runs" "$OUT" "Polish plan 90: 3 task(s)"
assert_eq "missing stamp: the suite ran" "1" "$(suite_runs)"
assert_contains "missing stamp: green polish reaches the close question" "$OUT" "Close plan 90: move 4 task(s) to done/ and retire the plan? [y/N]"
assert_eq "missing stamp: the pass left its stamp" "true" "$([ -f "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"
assert_eq "missing stamp: nothing moved without a y" "true" "$(all_review)"
echo "// edit" > "$BOARD/src-edit.js"
run_polish_ship plan:90 <<< "y"
assert_eq "stale stamp: exit 0" "0" "$RC"
assert_contains "stale stamp: polishes first" "$OUT" "Polish plan 90: 3 task(s)"
assert_eq "stale stamp: the suite ran again" "2" "$(suite_runs)"
assert_contains "stale stamp: then the y closes the plan" "$OUT" "✓ Plan 90 complete"
assert_eq "stale stamp: 741 in done/" "true" "$(in_done 741-api.md)"

echo "Test 14b: polish that stays red moves nothing, exits 1, names what it filed and ./sprint.sh work"
plan_board
set_suite 1 "FAIL: totals are off"
run_polish_ship plan:90 <<< "y"
assert_eq "red polish: exit 1" "1" "$RC"
assert_contains "red polish: says nothing moved" "$OUT" "Polish did not end green, so nothing moved. It filed:"
FIXID=$(printf '%s\n' "$OUT" | sed -nE 's/^    #([0-9]+)  Fix plan 90: full suite fails after polish.*/\1/p' | head -1)
assert_eq "red polish: names the task it filed" "true" "$([ -n "$FIXID" ] && echo true || echo false)"
assert_contains "red polish: names the next command" "$OUT" "./sprint.sh work"
assert_not_contains "red polish: never asks the close question" "$OUT" "Close plan 90:"
assert_eq "red polish: nothing moved, even with y" "true" "$(all_review)"
assert_eq "red polish: no stamp" "false" "$([ -f "$BOARD/docs/tmp/polish-plan-90.pass" ] && echo true || echo false)"

echo "Test 14c: a fresh stamp skips polish; --dry-run on a missing or stale stamp runs nothing"
plan_board
set_suite 0 "all green"
polish_stamp 90
printf -- '- Decided: a later note\n' >> "$BOARD/docs/tasks/review/741-api.md"
run_polish_ship plan:90 --dry-run </dev/null
assert_contains "a task-file edit keeps the stamp" "$OUT" "✓ Polished"
assert_not_contains "fresh stamp: no polish pass" "$OUT" "Polish plan 90"
assert_eq "fresh stamp: no suite" "0" "$(suite_runs)"
assert_contains "--dry-run names the sign-off" "$OUT" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:90"
echo "// edit" > "$BOARD/src-edit.js"
run_polish_ship plan:90 --dry-run </dev/null
assert_eq "stale --dry-run: exit 0" "0" "$RC"
assert_contains "stale --dry-run: says ship polishes first" "$OUT" "ship polishes first"
assert_not_contains "stale --dry-run: no polish pass" "$OUT" "Polish plan 90"
assert_eq "stale --dry-run: no suite" "0" "$(suite_runs)"
rm -f "$BOARD/docs/tmp/polish-plan-90.pass"
run_polish_ship plan:90 --dry-run </dev/null
assert_contains "missing --dry-run: says ship polishes first" "$OUT" "ship polishes first"
assert_eq "missing --dry-run: no suite" "0" "$(suite_runs)"
assert_eq "--dry-run: nothing moved" "true" "$(all_review)"
# fail: a person types the documented `ship plan 90` form on a stale stamp.
run_polish_ship plan 90 --dry-run </dev/null
assert_contains "plan N form: says ship polishes first" "$OUT" "ship polishes first"

echo "Test 14d: the help a person reads names the step ship takes"
# fail: help told the person to run polish by hand before ship (plan 36).
SHIP_HELP=$(cat "$SPRINTBIAS_SRC/help/ship.md")
POLISH_HELP=$(cat "$SPRINTBIAS_SRC/help/polish.md")
assert_contains "help ship quotes ship's own line" "$SHIP_HELP" "Not polished on this code"
assert_contains "help ship names ship polishes first" "$SHIP_HELP" "ship polishes"
assert_contains "help ship names the next command" "$SHIP_HELP" "./sprint.sh work"
assert_contains "help polish says ship runs the pass itself" "$POLISH_HELP" "runs this pass itself"
assert_not_contains "help polish sends no one back to polish" "$POLISH_HELP" "asks for polish again"
# fail: the docs named only a stale stamp; a plan whose only polish ended red (no stamp) is polished by ship too (plan 36).
assert_contains "help polish names the missing stamp" "$POLISH_HELP" "the stamp is
missing"
assert_contains "help ship names the missing stamp" "$SHIP_HELP" "With the stamp missing or stale"
MANUAL=$(cat "$SPRINTBIAS_SRC/../../DOCUMENTATION.md")
assert_contains "manual: ship polishes unless a green pass covers this code" "$MANUAL" "polishes again unless that pass left this"

rm -rf "$POLISH_STUB_DIR"

echo "Test 15: a held original and its open fix read once each; plan:N takes no other arguments"
plan_board
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
run_promote --reject 742 "save drops the last row"
FIX=$(ls "$BOARD"/docs/tasks/backlog/*-fix-742-*.md 2>/dev/null | head -1)
FIXID=$(basename "${FIX:-0-x}" | cut -d- -f1)
run_promote plan:90 </dev/null
assert_contains "the open fix keeps the plan from review" "$OUT" "fix #$FIXID for #742  open — backlog/"
assert_contains "the held original reads held: fix #N" "$OUT" "#742  held: fix #$FIXID"
assert_eq "the held original is listed once" "1" "$(printf '%s\n' "$OUT" | grep -c '^    #742 ' || true)"
assert_eq "the open fix is listed once, not also as a plain member" "1" "$(printf '%s\n' "$OUT" | grep -c "#$FIXID " || true)"
run_promote plan:90 742
assert_eq "plan:N refuses other arguments" "2" "$RC"
run_promote plan:90 --fresh
assert_eq "--fresh is gone (polish always runs fresh)" "2" "$RC"

echo "Test 17: the human test gathers assumptions, skips the agents' paths, and its failures come back as fix tasks"
plan_board
set_suite 0 "all green"
printf '\n### Assumptions\n- The reader holds the phone upright\n- Decided: cache for a minute, because it is simpler\n' >> "$BOARD/docs/tasks/review/742-store.md"
polish_stamp 90
run_promote plan:90 </dev/null
HT=$(ls "$BOARD"/docs/tasks/review/*-human-test-for-plan-90-*.md 2>/dev/null | head -1)
HTID=$(basename "${HT:-0-x}" | cut -d- -f1)
assert_contains "an assumption becomes a check" "$(cat "${HT:-/dev/null}")" "- [ ] #742 assumed: The reader holds the phone upright"
assert_not_contains "a Decided: call is not a check" "$(cat "${HT:-/dev/null}")" "cache for a minute"
run_promote plan:90 </dev/null
assert_eq "a refresh with nothing new adds no line" "1" "$(grep -c 'phone upright' "${HT:-/dev/null}")"
run_promote --dry-run </dev/null
assert_not_contains "promote leaves the human test alone" "$OUT" "#$HTID "
run_promote "$HTID" </dev/null
assert_contains "ship <id> on the human test points at the plan batch" "$OUT" "ship plan:90"
printf -- '- fail: the save button does nothing on the tablet\n' >> "$HT"
run_promote plan:90 <<< "y"
assert_eq "a reported failure exits 1" "1" "$RC"
assert_eq "nothing moved, even with y" "true" "$(all_review)"
HFIX=$(ls "$BOARD"/docs/tasks/backlog/*-fix-"$HTID"-the-save-button*.md 2>/dev/null | head -1)
assert_eq "the failure is a fix task named for it" "true" "$([ -n "$HFIX" ] && echo true || echo false)"
assert_contains "the fix task carries the report" "$(cat "${HFIX:-/dev/null}")" "the save button does nothing on the tablet"
assert_contains "the result line is marked filed" "$(cat "$HT")" "- filed #$(basename "${HFIX:-0-x}" | cut -d- -f1): the save button"
run_promote plan:90 </dev/null
assert_eq "no second fix task for the same line" "1" "$(ls "$BOARD"/docs/tasks/backlog/*-fix-"$HTID"-*.md | wc -l | tr -d ' ')"
assert_contains "the open fix keeps the plan from review" "$OUT" "Plan 90 reads doing, not review"

echo "Test 18: members closed one by one leave the plan in review, not done, until the human test closes"
plan_board
polish_stamp 90
run_promote plan:90 </dev/null
HT=$(ls "$BOARD"/docs/tasks/review/*-human-test-for-plan-90-*.md 2>/dev/null | head -1)
run_promote </dev/null
assert_eq "bare ship leaves a started plan's members in review/" "true" "$(in_review 741-api.md)"
assert_contains "bare ship names the plan close" "$OUT" "#741  plan 90:  ./sprint.sh ship plan:90"
run_promote 742 </dev/null; run_promote 741 </dev/null; run_promote 743 </dev/null
assert_eq "the members closed on their tests" "true" "$(in_done 741-api.md)"
run_promote plan:90 <<< "y"
assert_contains "the plan still asks for the human test" "$OUT" "Close plan 90: move 1 task(s) to done/ and retire the plan? [y/N]"
assert_eq "the human test closes with the y" "true" "$(in_done "$(basename "${HT:-x}")")"
assert_contains "then the plan retires" "$OUT" "✓ Plan 90 complete"


echo "Test 21: the 'plan 90' form signs off the same plan"
plan_board
polish_stamp 90
run_promote plan 90 </dev/null
assert_contains "plan 90 reaches the close question" "$OUT" "Close plan 90:"

echo "Test 22: a plan with no members is not signed off by a y"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$BOARD/docs/tasks/.TEMPLATE-task.md"
printf '# Plan 91: Empty\n\n**Status:** STARTED\n\n## Member tasks\n\n' > "$BOARD/docs/plans/91-empty.md"
run_promote plan:91 <<< "y"
assert_not_contains "an empty plan asks no approval" "$OUT" "Approve plan 91"
assert_eq "and moves nothing" "" "$(ls "$BOARD/docs/tasks/done/" 2>/dev/null)"

echo "Test 23: a member's landed fix and its held original sign off together, fix first"
plan_board
set_suite 0 "all green"
polish_stamp 90
make_member 744 fix-742 review none "src/store.js" ""
printf '**Fixes**: 742\n' >> "$BOARD/docs/tasks/review/744-fix-742.md"
sed -i.bak 's/^\*\*Crew\*\*: bob$/**Crew**: bob\n**Held**: fix #744/' "$BOARD/docs/tasks/review/742-store.md" && rm -f "$BOARD/docs/tasks/review/742-store.md.bak"
sed -i.bak 's/^- #743 — ui$/&\
- #744 — fix-742/' "$BOARD/docs/plans/90-batch.md"
run_promote plan:90 <<< "y"
assert_contains "the plan with a landed fix reads review" "$OUT" "Plan 90 reads review"
ORDER=$(printf '%s\n' "$OUT" | grep -oE '^    #74[0-9]' | tr -d ' #' | tr '\n' ' ')
assert_contains "the fix orders before its original" "$ORDER" "744 742"
assert_eq "the original reaches done/" "true" "$(in_done 742-store.md)"
assert_eq "its fix reaches done/" "true" "$(in_done 744-fix-742.md)"

echo "Test 24: create-task.sh printing no path warns once and the caller goes on (#705)"
setup
printf '#!/usr/bin/env bash\necho "no task for you"\n' > "$BOARD/docs/sprintbias/scripts/create-task.sh"
make_review 745 noted "**Tests**: none"
printf '\n## Completed\n\n### Doc follow-ups\n- `README.md` — say the new thing\n' >> "$BOARD/docs/tasks/review/745-noted.md"
OUT=$(cd "$BOARD" && bash -c 'set -euo pipefail; source docs/sprintbias/lib.sh
    sprintbias_file_doc_followups; echo "after doc tracker"
    sprintbias_file_fix_task 745 "- it broke" || echo "fix task warned"; echo "after fix task"' 2>&1) || true
assert_contains "doc tracker goes on" "$OUT" "after doc tracker"
assert_contains "doc tracker: one-line warning" "$OUT" "Could not file 1 doc follow-up(s): task creation failed"
assert_contains "fix task: create-task output shown" "$OUT" "no task for you"
assert_contains "fix task caller goes on" "$OUT" "after fix task"
assert_eq "no task file made" "0" "$(find "$BOARD/docs/tasks/backlog" -name '*.md' | wc -l | tr -d ' ')"

# ══════════════════════════════════════════════════════════════════════
# Test: promote's one hold rule (task 485). A review/ task closes only when
# every Depends on prerequisite has landed (review/ with a **Proof**: line, or
# done/) and every fix its **Held** line names is in done/. The page states the
# rule once, and each run ends with a result line, then Next: ./sprint.sh ….
#
# Sandboxed board, breaker off, no AI. Discovered by run-all.sh.
# ══════════════════════════════════════════════════════════════════════
echo "=== promote-hold ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -euo pipefail
export SPRINTBIAS_BREAK=off NO_COLOR=1

PASS=0
FAIL=0
ROOT="$(cd "$SPRINTBIAS_SRC/../.." && pwd)"
SB="$ROOT/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
in_dir() { if [ -f "$B/docs/tasks/$2/$3" ]; then ok "$1"; else bad "$1 (not in $2/: $3)"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

B="$TMP/b"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tests" "$B/docs/tmp"
cp -R "$SB" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias.local.conf"
git -C "$B" init -q
printf '#!/usr/bin/env bash\nexit 0\n' > "$B/docs/tests/green.sh"
pr() { (cd "$B" && bash docs/sprintbias/scripts/ship.sh "$@" </dev/null 2>&1) || true; }
PROOF='\n## Completed\n\n**Proof**: 2026-10-25 · bash docs/tests/green.sh · pass\n'
dep() {  # dep ID DEPENDS [DIR] [EXTRA] → a task with green Tests
    printf '# Task %s: t\n\n**Tests**: docs/tests/green.sh\n**Depends on**: %s\n%s' "$1" "$2" "${4:-}" \
        > "$B/docs/tasks/${3:-review}/$1-t.md"
}
last_two() { printf '%s\n' "$1" | grep -v '^[[:space:]]*$' | tail -2; }

echo "A prerequisite in review/ with proof releases its dependent"
dep 1 none review; printf "$PROOF" >> "$B/docs/tasks/review/1-t.md"
dep 2 1
out="$(pr 2)"
in_dir "dependent of a landed prerequisite closes" done 2-t.md
has "it says proven green" "$out" "#2  proven green → done/"

echo "A noted proof below a later heading lands its prerequisite (#451)"
dep 21 none review; printf '\n## Completed\n\n## Test log\n\nran\n\n**Proof**: 2026-10-25 · bash docs/tests/green.sh · pass (90)\n' >> "$B/docs/tasks/review/21-t.md"
printf '# Plan 7: p\n\n**Status:** STARTED\n\n## Goal\n\nx\n\n## Member tasks\n\n- #21\n' > "$B/docs/plans/7-p.md"
out="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 7 </dev/null 2>&1 || true)"
lacks "plan check: not unproven" "$out" "unproven"
has "plan check: counts it landed" "$out" "in review 1"
dl="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh 2>/dev/null; sprintbias_dep_landed 21 && echo yes || echo no')"
dli="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh 2>/dev/null; sprintbias_task_index_build; sprintbias_dep_landed 21 && echo yes || echo no')"
has "work's readiness check: landed (live)" "$dl" "yes"
has "work's readiness check: landed (index)" "$dli" "yes"
dep 22 21
out="$(pr 22)"
in_dir "promote releases its dependent" done 22-t.md

echo "A prerequisite in review/ without proof holds its dependent"
dep 3 none review
dep 4 3
out="$(pr 4)"
in_dir "dependent stays in review/" review 4-t.md
has "the hold names the unproven prerequisite" "$out" "#3 → in review, unproven"
has "the Held line states the rule" "$out" "Held = a **Depends on** prerequisite is not in review (review/ with a"
lacks "no 'not yet in review/ or done/' wording" "$out" "not yet in review/ or"

echo "A prerequisite still open holds; one in done/ releases"
dep 5 none backlog
dep 6 5
out="$(pr 6)"
in_dir "open prerequisite holds" review 6-t.md
has "the hold names its stage" "$out" "#5 → backlog"
mv "$B/docs/tasks/backlog/5-t.md" "$B/docs/tasks/done/5-t.md"
pr 6 >/dev/null
in_dir "prerequisite in done/ releases" done 6-t.md

echo "A Held original waits for its fix in done/, not just landed"
dep 7 none review "**Held**: fix #8
$(printf "$PROOF")"
dep 8 none review; printf "$PROOF" >> "$B/docs/tasks/review/8-t.md"
out="$(pr 7)"
in_dir "fix landed but not in done/: original held" review 7-t.md
has "the hold names the fix" "$out" "fix #8 → review"
mv "$B/docs/tasks/review/8-t.md" "$B/docs/tasks/done/8-t.md"
pr 7 >/dev/null
in_dir "fix in done/: original closes" done 7-t.md

echo "--accept obeys the same rule"
printf '# Task 9: t\n\n**Tests**: none\n**Depends on**: 3\n' > "$B/docs/tasks/review/9-t.md"
out="$(pr --accept 9)"
in_dir "--accept holds on an unproven prerequisite" review 9-t.md
has "--accept says held" "$out" "#9  held in review/ — waits for:"

echo "Each run ends with a result line, then Next"
out="$(pr 4)"
has "held run: result line" "$(last_two "$out")" "▸ 0 shipped, 0 sent back to work, 1 held, 0 skipped (no **Tests**)"
case "$(last_two "$out" | tail -1)" in "Next: ./sprint.sh "*) ok "held run: last line is Next" ;; *) bad "held run: last line is Next" ;; esac
out="$(pr --dry-run)"
case "$(last_two "$out" | tail -1)" in "Next: ./sprint.sh ship"*"run it for real") ok "dry run: Next is the real run" ;; *) bad "dry run: Next is the real run ($(last_two "$out" | tail -1))" ;; esac

echo "The page states the rule once"
P="$(cat "$SB/help/ship.md")"
is_n() { if [ "$2" -eq "$3" ]; then ok "$1"; else bad "$1 (expected $3, got $2)"; fi; }
is_n "one '**The hold rule.**' paragraph" "$(grep -c '^\*\*The hold rule\.\*\*' <<<"$P")" 1
lacks "no 'are already closed'" "$P" "are already closed"
lacks "no 'not yet in review/'/'done/'" "$P" "not yet in \`review/\`/\`done/\`"
has "the rule names landed as review/ with proof, or done/" "$P" 'prerequisite is in review (in `review/` with a `**Proof**:` line, or in `done/`)'

# #556: the help lists the breaker before the Check: commands, as promote.sh runs them.
# A missing heading or call reports a FAIL (|| true keeps pipefail from aborting).
_hb=$(grep -n '^- \*\*The breaker first\*\*' "$SB/help/ship.md" | cut -d: -f1 || true)
_hc=$(grep -n '^- \*\*Checks next\*\*' "$SB/help/ship.md" | cut -d: -f1 || true)
_cb=$(grep -n '^sprintbias_break_signoff ' "$SB/scripts/ship.sh" | cut -d: -f1 || true)
_cc=$(grep -n '^promote_checks ' "$SB/scripts/ship.sh" | cut -d: -f1 || true)
is_n "help: breaker bullet above the Checks bullet" "$([ -n "$_hb" ] && [ -n "$_hc" ] && [ "$_hb" -lt "$_hc" ] && echo 1 || echo 0)" 1
is_n "promote.sh: breaker runs before the checks" "$([ -n "$_cb" ] && [ -n "$_cc" ] && [ "$_cb" -lt "$_cc" ] && echo 1 || echo 0)" 1
# plan:N is sign-off only: one breaker call (task sign-off), none in the plan batch.
is_n "promote.sh plan:N runs no breaker (polish breaks the plan)" "$(grep -c 'sprintbias_break_signoff "\$BREAK_JOBS"' "$SB/scripts/ship.sh" || true)" 1
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

# --- Run lock: who holds the checkout (#721) ---------------------------------
# A live ship run, or one under the old script name, holds it; the maintainer's
# root ./release.sh holding a reused pid reads stale and is taken over.
echo "Run lock: a live scripts/ship.sh or old promote.sh run holds; a root release.sh is stale"
setup
_lk="$(mktemp -d)"
mkdir -p "$_lk/docs/sprintbias/scripts"
for _s in "docs/sprintbias/scripts/ship.sh" "docs/sprintbias/scripts/promote.sh" "release.sh"; do
    printf '#!/usr/bin/env bash\nsleep 30\n' > "$_lk/$_s"
    bash "$_lk/$_s" & _holder=$!
    mkdir -p "$BOARD/docs/tmp"; echo "$_holder ship 09:00:00" > "$BOARD/docs/tmp/run.lock"
    set +e
    OUT=$(cd "$BOARD" && env -u SPRINTBIAS_RUN_LOCK bash docs/sprintbias/scripts/ship.sh --no-break </dev/null 2>&1)
    RC=$?
    set -e
    kill "$_holder" 2>/dev/null; wait "$_holder" 2>/dev/null || true
    case "$_s" in
        release.sh) assert_not_contains "root release.sh holding the pid reads stale" "$OUT" "is live in this checkout"
                 assert_eq "root release.sh: the run goes on" "0" "$RC"
                 assert_eq "a finished ship removes its own lock" "gone" "$([ -f "$BOARD/docs/tmp/run.lock" ] && echo kept || echo gone)" ;;
        *)       assert_contains "a live $_s run holds the checkout" "$OUT" "A ship run (pid $_holder, started 09:00:00) is live in this checkout"
                 assert_eq "a live $_s run stops the second run" "1" "$RC" ;;
    esac
done
rm -rf "$_lk"

# --- Several ids: one ship.sh child per id, Depends on order, one tally ---
# Guards ship's several-ids rule (command matrix, task 804): no id is dropped.
echo "Test S1: ship <id> <id> signs off each id, a result line per id"
setup
write_pass_test green.sh
make_review 760 multi-a "**Tests**: docs/tests/green.sh"
make_review 761 multi-b "**Tests**: docs/tests/green.sh"
run_promote 760 761 760
assert_eq "exit 0 when every id closes" "0" "$RC"
assert_eq "first id in done/" "true" "$(in_done 760-multi-a.md)"
assert_eq "second id in done/ (not dropped)" "true" "$(in_done 761-multi-b.md)"
assert_contains "a result line for the first id" "$OUT" "▸ #760 signed off → done/"
assert_contains "a result line for the second id" "$OUT" "▸ #761 signed off → done/"
assert_contains "a repeated id runs once" "$OUT" "[2/2] ship 761"
assert_contains "one tally line" "$OUT" "▸ Signed off: 760 761 · Held: none · Failed: none"

echo "Test S2: a dependent named before its prerequisite ships after it"
setup
write_pass_test green.sh
# 763 has no **Proof** line, so 762 would be held if it ran first.
make_review 762 multi-dep "**Tests**: docs/tests/green.sh" 763
make_review 763 multi-pre "**Tests**: docs/tests/green.sh"
run_promote 762 763
assert_eq "exit 0" "0" "$RC"
assert_contains "the prerequisite runs first" "$OUT" "[1/2] ship 763"
assert_eq "dependent in done/" "true" "$(in_done 762-multi-dep.md)"
assert_eq "prerequisite in done/" "true" "$(in_done 763-multi-pre.md)"

echo "Test S3: one failing id leaves the others standing; the run exits non-zero naming it"
setup
write_pass_test green.sh
write_fail_test red.sh
make_review 764 multi-red "**Tests**: docs/tests/red.sh"
make_review 765 multi-ok "**Tests**: docs/tests/green.sh"
make_review 766 multi-held "**Tests**: docs/tests/green.sh" 767
make_task 767 multi-open next
run_promote 764 765 766
assert_eq "exit 1 when an id fails" "1" "$RC"
assert_eq "the green id still closes" "true" "$(in_done 765-multi-ok.md)"
assert_eq "the failing id went back to next/" "true" "$(in_next 764-multi-red.md)"
assert_eq "the held id stays in review/" "true" "$(in_review 766-multi-held.md)"
assert_contains "tally names each outcome" "$OUT" "▸ Signed off: 765 · Held: 766 · Failed: 764"
assert_contains "the run names what is not in done/" "$OUT" "✗ Not in done/: 764 766"

echo "Test S4: a non-number in an id list prints the ids-only usage line"
setup
make_review 768 multi-x "**Tests**: none"
run_promote 768 abc
assert_eq "exit 2 on a non-number" "2" "$RC"
assert_contains "ids-only usage line" "$OUT" "Usage: ./sprint.sh ship <id> [<id> …]   (ids only — 'abc' is not a task id)"

echo "Test S5: --accept and --reject take exactly one id"
setup
make_review 769 multi-acc-a "**Tests**: none"
make_review 770 multi-acc-b "**Tests**: none"
run_promote --accept 769 770
assert_eq "--accept with two ids exits 2" "2" "$RC"
assert_contains "--accept usage line" "$OUT" "Usage: ./sprint.sh ship --accept <id>"
assert_eq "nothing closed on --accept" "true" "$(in_review 769-multi-acc-a.md)"
run_promote --reject 769 770 "broken"
assert_eq "--reject with two ids exits 2" "2" "$RC"
assert_contains "--reject usage line" "$OUT" "Usage: ./sprint.sh ship --reject <id>"
assert_eq "no fix task filed" "2" "$(find "$BOARD/docs/tasks" -name '[0-9]*.md' | wc -l | tr -d ' ')"

echo "Test S6: --dry-run with several ids previews each and moves nothing"
setup
write_pass_test green.sh
make_review 771 multi-dry-a "**Tests**: docs/tests/green.sh"
make_review 772 multi-dry-b "**Tests**: docs/tests/green.sh"
run_promote 771 772 --dry-run
assert_eq "exit 0" "0" "$RC"
assert_eq "nothing moved" "true" "$(in_review 772-multi-dry-b.md)"
assert_contains "dry-run tally" "$OUT" "▸ (dry-run) Previewed: 771 772 · Failed: none"

echo "Test S7: a zero-padded repeat (12 and 012) names one task and runs once"
setup
write_pass_test green.sh
make_review 773 multi-pad "**Tests**: docs/tests/green.sh"
run_promote 773 0773
assert_eq "exit 0" "0" "$RC"
assert_eq "in done/" "true" "$(in_done 773-multi-pad.md)"
assert_eq "one sign-off, through the single-id path" "0" "$(printf '%s\n' "$OUT" | grep -c '\[1/2\]')"

echo "Test S8: a zero-padded file name ships by the id as typed"
setup
write_pass_test green.sh
make_review 0774 multi-padfile "**Tests**: docs/tests/green.sh"
run_promote 0774
assert_eq "exit 0" "0" "$RC"
assert_eq "in done/" "true" "$(in_done 0774-multi-padfile.md)"

# Guards #822: ship and work read ids through one helper, so they agree.
echo "Test S9: 012 ships 12-x.md"
setup
write_pass_test green.sh
make_review 775 multi-padarg "**Tests**: docs/tests/green.sh"
run_promote 0775
assert_eq "exit 0" "0" "$RC"
assert_eq "in done/" "true" "$(in_done 775-multi-padarg.md)"

echo "Test S10: an id past 19 digits names no task and never wraps"
setup
write_pass_test green.sh
make_review 777 multi-long "**Tests**: docs/tests/green.sh"
# 2^64 + 777: $((10#...)) wraps it onto 777.
run_promote 18446744073709552393
assert_eq "777 stays in review/" "true" "$(in_review 777-multi-long.md)"
assert_not_contains "777 is not named" "$OUT" "#777"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
