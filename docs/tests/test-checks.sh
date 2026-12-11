#!/usr/bin/env bash
# Test: Check: lines in the policy docs (task 541).
#
#   1. sprintbias_policy_checks lists doc, rule and command per Check: line:
#      framework guides first, then the map's ## Policy docs; fences, sections,
#      CRLF, missing files, duplicate docs and backtick-less lines handled.
#   2. sprintbias_run_checks runs them, reports failures and timeouts.
#   4. work (emit) lists the checks only when there are some.
#   5. promote runs them once before any Tests: a failure moves nothing, a pass
#      rewrites **Checks:** failing to pass, --dry-run lists them.
#   6. Breaker cases: the test.md example form, a re-landed CRLF task, a long
#      rule with quotes, and a stale state file.
#   (3, work (exec) running them as a task lands, is test-checks-work.sh.)
#
# Sandboxed in a temp dir with a stub CLI (lib-checks.sh); no live AI.
# Discovered by run-all.sh.

set -euo pipefail
# shellcheck source=lib-checks.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-checks.sh"  # loads the shared AI stub, lib-work-stub.sh

echo "=== test-checks.sh ==="

echo "Test 1: sprintbias_policy_checks reads the policy docs"
setup
assert_eq "No guides, no map: prints nothing" "$(checks)" ""
guide build.md '# Build

- Code is formatted.
  Check: `true`
- No TODOs.
  Check: `! grep -r TODO src`
'
guide test.md '# Test

- Tests run alone.

```
- Example rule.
  Check: `echo never`
```

- Check: `echo bullet`
'
guide audit.md '# Audit

- Logged.
  Check: no backticks here
'
out="$(checks)"
assert_eq "No map: framework checks only, in doc order" "$out" \
"docs/sprintbias/guides/build.md${TAB}Code is formatted.${TAB}true
docs/sprintbias/guides/build.md${TAB}No TODOs.${TAB}! grep -r TODO src
docs/sprintbias/guides/test.md${TAB}Tests run alone.${TAB}echo bullet"
assert_missing "A fenced Check: is an example, never listed" "$out" "echo never"
assert_contains "A Check: with no backticks warns, naming doc and line" "$(cat "$SANDBOX/err.txt")" \
    "docs/sprintbias/guides/audit.md:4: Check: line has no backticked command, skipped"
assert_eq "One warning only" "$(wc -l < "$SANDBOX/err.txt" | tr -d ' ')" "1"
assert_missing "The fenced example does not warn" "$(cat "$SANDBOX/err.txt")" "test.md"

printf '# Map\n\n## Areas\n\nnone\n' > "$SANDBOX/docs/project.md"
assert_eq "A map with no ## Policy: framework checks only" "$(checks | wc -l | tr -d ' ')" "3"

mkdir -p "$SANDBOX/docs/guides"
printf '# Rules\r\n\r\n- Rule one.\r\n  Check: `echo one`\r\n\r\n## Data\r\n\r\n- Rule two.\r\n  Check: `echo two`\r\n\r\n### Detail\r\n\r\n- Rule three.\r\n  Check: `echo three`\r\n\r\n## Other\r\n\r\n- Rule four.\r\n  Check: `echo four`\r\n' \
    > "$SANDBOX/docs/guides/rules.md"
printf '# Map\n\n## Policy\n\n**Build:** `docs/guides/rules.md` (## Data)\n**Test:** `docs/guides/missing.md`\n' \
    > "$SANDBOX/docs/project.md"
out="$(checks)"
assert_contains "Section pointer reads that section" "$out" "docs/guides/rules.md${TAB}Rule two.${TAB}echo two"
assert_contains "A deeper heading stays in the section" "$out" "Rule three.${TAB}echo three"
assert_missing "Text before the section is out" "$out" "echo one"
assert_missing "The next same-level section ends it" "$out" "echo four"
assert_missing "CRLF: no carriage return in the command" "$out" $'\r'
assert_missing "A missing map file is skipped" "$out" "missing.md"
assert_eq "Framework first, project docs after" "$(printf '%s\n' "$out" | tail -1 | cut -f1)" "docs/guides/rules.md"

printf '# Map\n\n## Policy\n\n**Build:** `docs/guides/rules.md` (## Data)\n**Test:** `docs/guides/rules.md`\n**Audit:** `docs/guides/rules.md`\n' \
    > "$SANDBOX/docs/project.md"
out="$(checks)"
assert_eq "The same doc named twice lists its checks once" "$(grep -c 'echo two' <<<"$out")" "1"
assert_contains "A whole-doc pointer covers its sections" "$out" "echo four"

rm -f "$SANDBOX"/docs/sprintbias/guides/*.md "$SANDBOX/docs/project.md"
guide build.md '# Build

- No checks here.
'
assert_eq "No Check: lines anywhere: prints nothing" "$(checks)" ""
assert_true "No Check: lines anywhere: returns 0" checks

echo "Test 2: sprintbias_run_checks runs them and reports failures"
assert_true "No checks: passes" sprintbias_run_checks ""
list="a.md${TAB}Passes.${TAB}true
a.md${TAB}Fails.${TAB}echo broken-output; exit 3
a.md${TAB}${TAB}false"
if sprintbias_run_checks "$list"; then rc=0; else rc=1; fi
assert_eq "A failure returns 1" "$rc" "1"
assert_eq "Counts every check run" "$SPRINTBIAS_CHECKS_N" "3"
assert_eq "Lists the failing lines" "$(printf '%s' "$SPRINTBIAS_CHECKS_FAILED" | wc -l | tr -d ' ')" "2"
assert_contains "Report names rule, doc, command and exit" "$SPRINTBIAS_CHECKS_REPORT" '- Fails. (a.md): `echo broken-output; exit 3` exited 3. Output:'
assert_contains "Report carries the output tail" "$SPRINTBIAS_CHECKS_REPORT" "    broken-output"
assert_contains "An empty rule still reports" "$SPRINTBIAS_CHECKS_REPORT" "- (no rule) (a.md): \`false\` exited 1"
if _SPRINTBIAS_CHECK_TIMEOUT=1 sprintbias_run_checks "a.md${TAB}Hangs.${TAB}sleep 5"; then rc=0; else rc=1; fi
assert_eq "A timeout fails" "$rc" "1"
assert_contains "A timeout says so" "$SPRINTBIAS_CHECKS_REPORT" "timed out after 1s"

echo "Test 4: work (emit) lists the checks only when there are some"
setup; add_task 100
emit() { (cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$1" NO_COLOR=1 bash "$WORK" 2>&1 || true); }
for p in claude-code generic; do
    assert_missing "$p emit, no checks: no step" "$(emit $p)" "Checks (before the breaker"
done
guide build.md '- Builds.
  Check: `make lint`
'
for p in claude-code generic; do
    out="$(emit $p)"
    assert_contains "$p emit: the step" "$out" "Checks (before the breaker"
    assert_contains "$p emit: lists the check" "$out" '- Builds. (docs/sprintbias/guides/build.md): `make lint`'
    assert_contains "$p emit: files the fix task" "$out" './sprint.sh newtask "Fix check: <rule>"'
done

echo "Test 5: promote runs the checks once, before any Tests"
setup
mkdir -p "$SANDBOX/docs/tests"; printf 'exit 0\n' > "$SANDBOX/docs/tests/t.sh"
add_task 100 review
sed -i.bak 's|^\*\*Tests\*\*: t.sh|**Tests**: docs/tests/t.sh|' "$SANDBOX/docs/tasks/review/100-work.md"
rm -f "$SANDBOX/docs/tasks/review/100-work.md.bak"
printf '\n## Completed\n\n**Checks:** failing — #9\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' >> "$SANDBOX/docs/tasks/review/100-work.md"
ship() { (cd "$SANDBOX" && NO_COLOR=1 SPRINTBIAS_BREAK=off bash "$PROMOTE" "$@" 2>&1); }
guide build.md '- Fixed file exists.
  Check: `test -f fixed.txt`
'
out="$(ship --dry-run || true)"
assert_contains "Dry run lists the checks" "$out" "(dry-run) Checks would run:"
assert_contains "Dry run names the command" "$out" "test -f fixed.txt"
assert_missing "Dry run runs nothing" "$out" "Checks failing"
if out="$(ship)"; then rc=0; else rc=1; fi
assert_eq "A failure exits non-zero" "$rc" "1"
assert_contains "A failure prints the rule and command" "$out" '- Fixed file exists. (docs/sprintbias/guides/build.md): `test -f fixed.txt` exited 1'
assert_true "A failure keeps the task in review/" test -f "$SANDBOX/docs/tasks/review/100-work.md"
if out="$(ship 100)"; then rc=0; else rc=1; fi
assert_eq "One task: a failure exits non-zero" "$rc" "1"
touch "$SANDBOX/fixed.txt"
out="$(ship 100 || true)"
assert_contains "A pass: one line" "$out" "✓ Checks: 1 passed"
assert_true "A pass: the task closes" test -f "$SANDBOX/docs/tasks/done/100-work.md"
assert_contains "A pass rewrites the failing line" "$(cat "$SANDBOX/docs/tasks/done/100-work.md" 2>/dev/null)" "**Checks:** pass"
rm -f "$SANDBOX"/docs/sprintbias/guides/*.md
add_task 101 review
printf '\n## Completed\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' >> "$SANDBOX/docs/tasks/review/101-work.md"
out="$(ship || true)"
assert_missing "No checks: promote output unchanged" "$out" "Checks"

echo "Test 6: breaker cases"; DEBUG6=1
# Round trip: the example form test.md teaches, unfenced, runs as written.
setup
guide build.md '- Queries pass values as parameters.
  Check: `! grep -rnE "execute\(.*(%|\+ |f\")" app/` prints nothing
'
assert_eq "test.md example: the first backticked span, trailing words dropped" "$(checks | cut -f3)" \
    '! grep -rnE "execute\(.*(%|\+ |f\")" app/'
mkdir -p "$SANDBOX/app"; printf 'cur.execute("x" + y)\n' > "$SANDBOX/app/db.py"
if (cd "$SANDBOX" && sprintbias_run_checks "$(checks)"); then rc=0; else rc=1; fi
assert_eq "test.md example: a joined query fails the check" "$rc" "1"

# Again and after: a task that lands a second time with the check still failing
# keeps one **Checks:** line, and a CRLF task file still gets the line.
setup; add_task 100
guide build.md '- Fixed file exists.
  Check: `test -f fixed.txt`
'
printf '\n## Completed\n\n**Checks:** failing — #77\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' \
    >> "$SANDBOX/docs/tasks/next/100-work.md"
sed -i.bak 's/$/\r/' "$SANDBOX/docs/tasks/next/100-work.md"; rm -f "$SANDBOX/docs/tasks/next/100-work.md.bak"
out="$(run_exec)"
f100="$(cat "$SANDBOX/docs/tasks/review/100-work.md")"
assert_eq "Re-landed CRLF task: one **Checks:** line" "$(grep -c '^\*\*Checks:\*\*' <<<"$f100" || true)" "1"
assert_missing "Re-landed task: the stale #77 line is replaced" "$f100" "#77"
assert_contains "Re-landed task: the new fix task is named" "$f100" "**Checks:** failing — #"

# A long rule with quotes, backticks and $( ) files one task and reuses it.
setup; add_task 100; add_task 101
guide build.md '- Every `make` target is "phony" and $(whoami) never runs while this long rule keeps going on and on.
  Check: `test -f fixed.txt`
'
out="$(run_exec --steady)"
n="$(ls "$SANDBOX"/docs/tasks/backlog/*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_eq "Long rule with quotes: one fix task across two tasks" "$n" "1"
assert_contains "Long rule: task 101 reuses it" "$(cat "$SANDBOX/docs/tasks/review/101-work.md")" "**Checks:** failing — #"

# Half-finished run: a state file left behind, and no checks now.
setup; add_task 100
printf 'a.md\tOld rule.\tfalse\n' > "$SANDBOX/docs/tmp/checks-fail-100-work.md"
printf -- '- Old rule. (a.md): `false` exited 1. Output:\n' > "$SANDBOX/docs/tmp/checks-fail-100-work.md.report"
out="$(run_exec)"
assert_eq "Stale state, no checks: no fix task filed" "$(ls "$SANDBOX"/docs/tasks/backlog/*.md 2>/dev/null | wc -l | tr -d ' ')" "0"
assert_missing "Stale state, no checks: no failing line" "$(cat "$SANDBOX/docs/tasks/review/100-work.md")" "**Checks:**"


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
