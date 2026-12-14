#!/usr/bin/env bash
# Test: ./sprint.sh proof <id> ["<cmd>" …] [--dry-run] (task 583; split from
# test-proof.sh so each runs under a minute).
#
#   Pass writes one Proof line last in ## Completed (replacing any earlier one,
#   opening the section when missing); no command runs the **Tests** checks;
#   several commands all must pass and join with '; '; a failure removes every
#   Proof line (also one below a later ## Test log), logs the tail (failure lines and
#   summary first, task 655) and passes the exit code through; usage errors exit 2; --dry-run changes nothing;
#   sprintbias_has_proof and status <id> agree with what was written; a
#   stamped, complete doing/ task gets the work command that lands it (#894);
#   reruns stop at a repeated failure or a file another doing/ task changes (#895).
#
# Sandboxed install-shaped board; no AI. Discovered by run-all.sh.

set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PASS=0; FAIL=0
echo "=== test-proof-command.sh ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set +e -uo pipefail
# shellcheck source=lib-proof-command.sh
. "$REPO/docs/tests/lib-proof-command.sh"

echo "▸ pass: given command, no ## Completed yet, run from a subfolder"
task doing 10 none
out="$(proof 10 "pwd")"; rc=$?
eq "exit 0" "$rc" 0
has "command ran from the project root" "$out" "$B"
eq "one Proof line" "$(nproof "$(f doing 10)")" 1
eq "opened a column-0 ## Completed" "$(grep -c '^## Completed$' "$(f doing 10)")" 1
eq "line is the last line" "$(tail -1 "$(f doing 10)")" "**Proof**: $TODAY · pwd · pass"
proven "$(f doing 10)" && ok "has_proof reads it proven" || bad "has_proof reads it proven"
[ -f "$(f doing 10)" ] && ok "file not moved" || bad "file not moved"
st="$(cd "$B" && bash sprint.sh status 10 </dev/null 2>&1)"
has "status <id> prints the line" "$st" "$TODAY · pwd · pass"

echo "▸ pass: replaces an earlier line, goes last in ## Completed, before ## Test log"
task review 11 none $'\n## Completed\n\n**Summary**: s\n\n**Proof**: 2020-01-01 · old · pass\n\n### Files changed\na.sh\n\n## Test log\n\n- old entry\n**Proof**: 2020-01-02 · older · pass\n'
proof 11 "true" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "exactly one Proof line" "$(nproof "$(f review 11)")" 1
lacks "old lines gone" "$(cat "$(f review 11)")" "2020-01-0"
prev="$(grep -B2 '^## Test log' "$(f review 11)" | head -1)"
eq "Proof sits just before ## Test log" "$prev" "**Proof**: $TODAY · true · pass"
has "Files changed kept" "$(cat "$(f review 11)")" "a.sh"

echo "▸ pass: fenced and hint Proof-shaped text stays untouched"
task doing 12 none $'\n## Completed\n\n```\n**Proof**: 2020-01-01 · fenced · pass\n```\n'
proof 12 "true" >/dev/null
has "fenced line kept" "$(cat "$(f doing 12)")" "2020-01-01 · fenced · pass"
eq "one new line outside the fence" "$(tail -1 "$(f doing 12)")" "**Proof**: $TODAY · true · pass"

echo "▸ no command: runs the **Tests** checks, with arguments"
task doing 13 '`docs/tests/ok.sh --fast`, docs/tests/ok.sh'
out="$(proof 13)"; rc=$?
eq "exit 0" "$rc" 0
has "argument passed" "$out" "green --fast"
eq "line names the built commands" "$(tail -1 "$(f doing 13)")" "**Proof**: $TODAY · bash docs/tests/ok.sh --fast; bash docs/tests/ok.sh · pass"

echo "▸ neither a command nor checks: exit 2, one line naming both ways"
task doing 14 'run it by hand'
out="$(proof 14)"; rc=$?
eq "exit 2" "$rc" 2
eq "one line" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" 1
has "names a given command" "$out" "proof 14 \"<cmd>\""
has "names the Tests line" "$out" "**Tests**"
task doing 15 none
out="$(proof 15)"; eq "Tests none exits 2" "$?" 2

echo "▸ several commands: all must pass, joined with '; '"
task doing 16 none
proof 16 "true" "echo b" >/dev/null
eq "joined" "$(tail -1 "$(f doing 16)")" "**Proof**: $TODAY · true; echo b · pass"
task doing 17 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
proof 17 "true" "exit 5" "echo never" >/dev/null; rc=$?
eq "second fails → its code" "$rc" 5
eq "no Proof line left" "$(nproof "$(f doing 17)")" 0

echo "▸ failure: removes the line (also below ## Test log), logs the tail, passes the code"
task review 18 none $'\n## Completed\n\n**Summary**: s\n\n## Test log\n\n- earlier\n\n**Proof**: 2020-01-01 · x · pass\n'
proven "$(f review 18)" && ok "starts proven" || bad "starts proven"
out="$(proof 18 "bash docs/tests/bad.sh")"; rc=$?
eq "exit 7 passed through" "$rc" 7
eq "no Proof line" "$(nproof "$(f review 18)")" 0
proven "$(f review 18)" && bad "reads unproven" || ok "reads unproven"
body="$(cat "$(f review 18)")"
has "log line" "$body" "- $TODAY · proof failed: bash docs/tests/bad.sh · exit 7"
has "tail kept" "$body" "      line30"
lacks "older output trimmed to the last 20 lines" "$body" "      line11"
has "line12 is the first kept" "$body" "      line12"
eq "one ## Test log, the existing one" "$(grep -c '^## Test log$' "$(f review 18)")" 1
has "fence marker escaped" "$body" '\```'
st="$(cd "$B" && bash sprint.sh status 18 </dev/null 2>&1)"
lacks "status shows no proof" "$st" "2020-01-01 · x · pass"
# A later pass after a failure still reads proven (the log opened no fence).
proof 18 "true" >/dev/null
proven "$(f review 18)" && ok "pass after a failure reads proven" || bad "pass after a failure reads proven"
[ -f "$(f review 18)" ] && ok "never moved" || bad "never moved"

echo "▸ #655 failure lines: kept in order however early, plus the summary line"
printf '#!/usr/bin/env bash\necho start\necho "  FAIL: early one"\nprintf "\\x60\\x60\\x60 ✗ fenced\\r\\n"\necho "not ok 3 - third"\necho "Error: fourth"\necho "failover and error-free prose"\nfor i in $(seq 1 40); do echo pad$i; done\necho "Results: 1 passed, 4 failed"\necho\nexit 1\n' > "$B/docs/tests/early.sh"
task doing 19 none
proof 19 "bash docs/tests/early.sh" >/dev/null; rc=$?
eq "exit 1 passed through" "$rc" 1
lg="$(sed -n '/^## Test log/,$p' "$(f doing 19)")"
has "FAIL line kept" "$lg" "        FAIL: early one"
has "not ok line kept" "$lg" "      not ok 3 - third"
has "Error line kept" "$lg" "      Error: fourth"
has "summary line kept" "$lg" "      Results: 1 passed, 4 failed"
eq "in output order" "$(grep -o 'early one\|fenced\|third\|fourth\|Results' <<<"$lg" | tr '\n' ' ')" "early one fenced third fourth Results "
has "fence on a failure line escaped" "$lg" '      \``` ✗ fenced'
lacks "CR stripped" "$lg" $'\r'
lacks "padding left out" "$lg" "pad40"
lacks "lowercase prose not a failure" "$lg" "failover"
eq "the code fence count is even" "$(( $(grep -c '^ *```' "$(f doing 19)") % 2 ))" 0

echo "▸ #655 100 FAIL lines: bounded at 40, one line counts the cut"
printf '#!/usr/bin/env bash\nfor i in $(seq 1 100); do echo "FAIL: case$i"; done\necho "Results: 0 passed, 100 failed"\nexit 1\n' > "$B/docs/tests/many.sh"
task doing 20 none
proof 20 "bash docs/tests/many.sh" >/dev/null
blk="$(sed -n '/^## Test log/,$p' "$(f doing 20)" | grep '^      ')"
n="$(grep -c . <<<"$blk")"
[ "$n" -le 40 ] && ok "at most 40 lines ($n)" || bad "at most 40 lines ($n)"
has "first failure kept" "$blk" "      FAIL: case1"
has "30th failure kept" "$blk" "      FAIL: case30"
lacks "31st left out" "$blk" "case31"
eq "one cut line" "$(grep -c '… 70 more failure lines' <<<"$blk")" 1
eq "summary last" "$(tail -1 <<<"$blk")" "      Results: 0 passed, 100 failed"

echo "▸ a suite whose PASS lines say fail: the real failure is kept (plan 48 sign-off)"
{ for i in $(seq 1 45); do echo "  PASS: a FAIL line $i is kept, an Error named"; done
  echo "ok 3 - error path"; echo "  ▸ script FAIL (test-slow.sh) timed out after 400s · 402s"
  for i in $(seq 1 25); do echo "  PASS: after $i"; done; echo "▸ Suite: 62 passed, 1 failed"; } > "$B/suite.log"
blk="$(bash -c 'source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/flaky-lib.sh"; sprintbias_tail_block "$2"' _ "$ROOT" "$B/suite.log")"
has "the timed-out script is named" "$blk" "script FAIL (test-slow.sh) timed out"
lacks "no PASS line kept" "$blk" "PASS:"
lacks "no TAP ok line kept" "$blk" "ok 3"
eq "summary last" "$(tail -1 <<<"$blk")" "      ▸ Suite: 62 passed, 1 failed"

echo "▸ wrong folder or no such id: exit 2, one line naming where"
task next 30 none
out="$(proof 30 "true")"; rc=$?
eq "next/ exits 2" "$rc" 2
has "names the folder" "$out" "next/"
eq "one line" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" 1
task done 31 none
out="$(proof 31 "true")"; eq "done/ exits 2" "$?" 2
lacks "done/ untouched" "$(cat "$(f done 31)")" "Proof"
out="$(proof 999 "true")"; rc=$?
eq "no such id exits 2" "$rc" 2
has "says no task" "$out" "No task 999"
out="$(proof abc)"; eq "bad id exits 2" "$?" 2

echo "▸ --dry-run: runs nothing, changes nothing, prints commands and line"
task doing 40 'docs/tests/ok.sh'
before="$(cat "$(f doing 40)")"
out="$(proof 40 --dry-run)"; rc=$?
eq "exit 0" "$rc" 0
has "prints the command" "$out" "bash docs/tests/ok.sh"
has "prints the line" "$out" "**Proof**: $TODAY · bash docs/tests/ok.sh · pass"
lacks "ran nothing" "$out" "green"
eq "file unchanged" "$(cat "$(f doing 40)")" "$before"
out="$(proof 40 "touch $B/made" --dry-run)"
[ -e "$B/made" ] && bad "dry-run ran the command" || ok "dry-run ran no given command"

echo "▸ breaker: legacy **Proven by** reads as promote reads it"
printf '# Task 50: t\n\n**Proven by**: docs/tests/ok.sh\n' > "$(f doing 50)"
out="$(proof 50)"; rc=$?
eq "exit 0" "$rc" 0
eq "ran the Proven by check" "$(tail -1 "$(f doing 50)")" "**Proof**: $TODAY · bash docs/tests/ok.sh · pass"

echo "▸ breaker: output that is not UTF-8 still logs and passes the code"
task doing 51 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
out="$(proof 51 "printf '\\xff\\xfe bad\\n'; exit 3")"; rc=$?
eq "exit 3 passed through" "$rc" 3
has "log line written" "$(cat "$(f doing 51)")" "proof failed:"
eq "no Proof line" "$(nproof "$(f doing 51)")" 0

echo "▸ breaker: a ## Test log quoted in a fence is not the section"
task doing 52 none $'\n## Notes\n\n```\n## Test log\n- example\n```\n\n## Completed\n\nx\n'
proof 52 "exit 1" >/dev/null
eq "a real ## Test log opened" "$(grep -c '^## Test log$' "$(f doing 52)")" 2
has "log line sits under the real one" "$(grep -A2 '^## Test log$' "$(f doing 52)" | tail -1)" "- $TODAY · proof failed: exit 1 · exit 1"
lacks "fence content untouched" "$(sed -n '/^```$/,/^```$/p' "$(f doing 52)")" "proof failed"

echo "▸ breaker: run twice after a CRLF file keeps one line, still read proven"
printf '# Task 53: t\r\n\r\n**Tests**: none\r\n\r\n## Completed\r\n\r\n**Proof**: 2020-01-01 · x · pass\r\n\r\n## Test log\r\n' > "$(f doing 53)"
proof 53 true >/dev/null; proof 53 true >/dev/null
eq "one Proof line" "$(nproof "$(f doing 53)")" 1
proven "$(f doing 53)" && ok "CRLF file reads proven" || bad "CRLF file reads proven"

echo "▸ #922 flaky: fails once, passes on a rerun → flaky line, one Test log line, one fix task"
# Guards: a flaky test kept as it is trains everyone to ignore a red run; the fix pass files its fix.
task doing 60 none
out="$(proof 60 "bash docs/tests/flaky.sh a 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "ran twice" "$(runs a)" 2
eq "flaky Proof line, real counts" "$(tail -1 "$(f doing 60)")" "**Proof**: $TODAY · bash docs/tests/flaky.sh a 1 · pass (flaky: 1 of 2 runs failed)"
proven "$(f doing 60)" && ok "flaky line reads proven" || bad "flaky line reads proven"
eq "one fix task filed" "$(nfix 60)" 1
eq "no bug report: #60 owns the command" "$(bugs)" 0
FIX="$(fixes 60 | head -1)"; FID="$(basename "$FIX" | cut -d- -f1)"
has "fix task: **Fixes** the task" "$(cat "$FIX")" "**Fixes**: #60"
has "fix task: **Found by**: agent" "$(cat "$FIX")" "**Found by**: agent"
has "fix task: the command is its **Tests**" "$(cat "$FIX")" "**Tests**: bash docs/tests/flaky.sh a 1"
has "fix task: Done when names the command" "$(sed -n '/^## Done when/,/^## /p' "$FIX")" '- [ ] `bash docs/tests/flaky.sh a 1` passes on every run, or it is deleted'
bp="$(sed -n '/^## Test log/,$p' "$FIX")"
has "Test log: how it failed" "$bp" "1 of 2 runs failed (last exit 4), then passed"
has "Test log: last line of the failing run" "$bp" "      flake25"
has "Test log: 20 lines kept" "$bp" "      flake6"
eq "Test log: older lines trimmed" "$(grep -cx '      flake5' <<<"$bp")" 0
lacks "template comments gone from Done when" "$(sed -n '/^## Done when/,/^## Signoff/p' "$FIX")" "<!--"
has "#60 is held on its fix" "$(cat "$(f doing 60)")" "**Held**: fix #$FID"
eq "one Test log line" "$(grep -c ' · flaky: ' <(sed -n '/^## Test log/,/^## Completed/p' "$(f doing 60)"))" 1
has "Test log names the flake and the fix task" "$(cat "$(f doing 60)")" "flaky: bash docs/tests/flaky.sh a 1 · 1 of 2 runs failed (last exit 4), then passed · fix task #$FID"
has "output says flaky" "$out" "Flaky:"

echo "▸ #922 flaky again: same command, another task → no new fix task, one dated note"
task doing 61 none
rm -f "$B/docs/tmp/a"
proof 61 "bash docs/tests/flaky.sh a 2 vary" >/dev/null
eq "different args: a new fix task" "$(nfix 61)" 1
rm -f "$B/docs/tmp/a"
out="$(proof 61 "bash docs/tests/flaky.sh a 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "same command: no second fix task" "$(nfix 61)" 1
note "a dated note on the open fix task" "$FIX"
has "Test log names the open fix task" "$(cat "$(f doing 61)")" "flaky: bash docs/tests/flaky.sh a 1 · 1 of 2 runs failed (last exit 4), then passed · fix task #$FID"
eq "one Proof line" "$(nproof "$(f doing 61)")" 1

echo "▸ #895 fails the same way every run → deterministic after 2 runs, unproven, its code"
# Guards: client #179's proof ran a 7-minute iOS script three times on a failure
# that repeated line for line (23 minutes); the second identical failure ends it.
task doing 62 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
rm -f "$B/docs/tmp/b"
nb="$(bugs)"
out="$(proof 62 "bash docs/tests/flaky.sh b 9")"; rc=$?
eq "exit 4" "$rc" 4
eq "ran 2 times, not 3" "$(runs b)" 2
eq "no Proof line" "$(nproof "$(f doing 62)")" 0
has "Test log says deterministic" "$(sed -n '/^## Test log/,$p' "$(f doing 62)")" "proof failed: bash docs/tests/flaky.sh b 9 · exit 4 · deterministic: the same failure in 2 runs"
has "output says deterministic" "$out" "(deterministic)"
eq "no bug for a steady failure" "$(bugs)" "$nb"
eq "no fix task for a failure at landing: the worker fixes it" "$(nfix 62)" 0

echo "▸ #895 failure lines change each run → reruns up to PROOF_RERUNS, all runs failed"
# Guards: a failure whose lines differ run to run may still be flaky, so it keeps its reruns.
task doing 69 none
rm -f "$B/docs/tmp/v"
out="$(proof 69 "bash docs/tests/flaky.sh v 9 vary")"; rc=$?
eq "exit 4" "$rc" 4
eq "ran 3 times (default 2 reruns)" "$(runs v)" 3
has "log says all runs failed" "$(cat "$(f doing 69)")" "proof failed: bash docs/tests/flaky.sh v 9 vary · exit 4 · failed all 3 runs"
lacks "not called deterministic" "$(cat "$(f doing 69)")" "deterministic"

echo "▸ #585 several commands: each reruns on its own; any flake marks the line"
task doing 63 none
rm -f "$B/docs/tmp/c" "$B/docs/tmp/d"
proof 63 "true" "bash docs/tests/flaky.sh c 1" "bash docs/tests/flaky.sh d 2 vary" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "c ran twice" "$(runs c)" 2
eq "d ran three times" "$(runs d)" 3
eq "line sums the runs" "$(tail -1 "$(f doing 63)")" "**Proof**: $TODAY · true; bash docs/tests/flaky.sh c 1; bash docs/tests/flaky.sh d 2 vary · pass (flaky: 3 of 6 runs failed)"
eq "a Test log line per flaky command" "$(grep -c ' · flaky: ' "$(f doing 63)")" 2
task doing 64 none
rm -f "$B/docs/tmp/e"
proof 64 "bash docs/tests/flaky.sh e 1" "exit 6" >/dev/null; rc=$?
eq "a later steady failure still fails" "$rc" 6
eq "no Proof line" "$(nproof "$(f doing 64)")" 0

echo "▸ #585 PROOF_RERUNS: 0 off, empty = 2, malformed = 2 with one warning"
setcfg "PROOF_RERUNS=0"
task doing 65 none; rm -f "$B/docs/tmp/g"
proof 65 "bash docs/tests/flaky.sh g 1" >/dev/null; rc=$?
eq "0: one failure fails" "$rc" 4
eq "0: ran once" "$(runs g)" 1
eq "0: no Proof line" "$(nproof "$(f doing 65)")" 0
setcfg "PROOF_RERUNS="
rm -f "$B/docs/tmp/g"; proof 65 "bash docs/tests/flaky.sh g 2 vary" >/dev/null; rc=$?
eq "empty: reads 2 (3 runs, passes)" "$(runs g):$rc" "3:0"
for v in abc -1 2.5; do
  setcfg "PROOF_RERUNS=$v"
  rm -f "$B/docs/tmp/g"; out="$(proof 65 "bash docs/tests/flaky.sh g 2 vary")"; rc=$?
  eq "$v: reads 2" "$(runs g):$rc" "3:0"
  eq "$v: one warning line" "$(grep -c 'PROOF_RERUNS' <<<"$out")" 1
done
setcfg "PROOF_RERUNS=1   # one more try"
rm -f "$B/docs/tmp/g"; proof 65 "bash docs/tests/flaky.sh g 2 vary" >/dev/null; rc=$?
eq "1 with a comment: 2 runs, still red" "$(runs g):$rc" "2:4"
rm -f "$B/docs/sprintbias.local.conf"

echo "▸ #847 TEST_TIMEOUT: a hang stops, kills its tree, never reruns, logs it like any failure"
# hang.sh NAME: counts its runs, prints a line, leaves a child behind, then hangs.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp; n=$(cat docs/tmp/$1 2>/dev/null || echo 0); echo $((n+1)) > docs/tmp/$1\necho before-hang\nsleep 31.4159 &\nsleep 31.4159\n' > "$B/docs/tests/hang.sh"
setcfg "TEST_TIMEOUT=2"
task doing 67 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
nb="$(bugs)"; t0=$SECONDS
out="$(proof 67 "bash docs/tests/hang.sh m")"; rc=$?
eq "exit 124" "$rc" 124
[ $((SECONDS - t0)) -lt 20 ] && ok "stops near the limit, not at the hang's end" || bad "took $((SECONDS - t0))s"
eq "ran once (a hang never reruns)" "$(runs m)" 1
eq "no Proof line" "$(nproof "$(f doing 67)")" 0
has "Test log names the hang" "$(cat "$(f doing 67)")" "test hung: bash docs/tests/hang.sh m (2s) · timed out after 2s"
has "Test log keeps the output tail" "$(sed -n '/^## Test log/,$p' "$(f doing 67)")" "      before-hang"
has "output says hung" "$out" "hung and was stopped (timed out after 2s)"
# Guards: a hang is a failure like any other (#922): the worker fixes it at landing.
eq "no bug filed" "$(bugs)" "$nb"
eq "no fix task filed" "$(nfix 67)" 0
for _i in $(seq 1 50); do pgrep -f 'sleep 31.4159' >/dev/null || break; sleep 0.1; done
eq "nothing it started still runs" "$(pgrep -f 'sleep 31.4159' | grep -c . || true)" 0
echo "▸ #847 TEST_TIMEOUT: 0 = no limit, malformed = 900 with one warning, --dry-run names it"
setcfg "TEST_TIMEOUT=0"
task doing 68 none
out="$(proof 68 "sleep 3")"; rc=$?
eq "0: a 3 s command passes" "$rc" 0
setcfg "TEST_TIMEOUT=abc"
out="$(proof 68 "true" "true")"; rc=$?
eq "abc: passes" "$rc" 0
eq "abc: one warning line" "$(grep -c 'TEST_TIMEOUT=abc is not a whole number; using 900' <<<"$out")" 1
rm -f "$B/docs/sprintbias.local.conf"
has "--dry-run names the limit" "$(proof 68 true --dry-run)" "each run stops after 900s (TEST_TIMEOUT"

echo "▸ #585 --dry-run prints the rerun count"
setcfg "PROOF_RERUNS=5"
out="$(proof 40 --dry-run)"
has "names the count" "$out" "reruns up to 5 more time(s)"
rm -f "$B/docs/sprintbias.local.conf"
RULE="Reruns stop at the same failure twice (deterministic), or at once when the failure names a file another doing/ task is changing."
has "#895 --dry-run prints the rerun rule" "$out" "$RULE"

echo "▸ #895 a failure in a file another doing/ task changes: 1 run, that task named"
# Guards: client #182 left a counting bug in the shared docs/tests/ios_test.sh and
# #179's proof reran it three times on #182's failure; #182 owns that fix.
# shared.sh NAME: fails every run (exit 5), its failure lines naming the run, counted in docs/tmp/NAME.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp; n=$(cat docs/tmp/$1 2>/dev/null || echo 0); echo $((n+1)) > docs/tmp/$1\necho "FAIL: count off on run $n"\nexit 5\n' > "$B/docs/tests/shared.sh"
# wrap.sh NAME: runs nothing itself; its failure line names shared.sh.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp; n=$(cat docs/tmp/$1 2>/dev/null || echo 0); echo $((n+1)) > docs/tmp/$1\necho "FAIL: docs/tests/shared.sh: line 3: count off on run $n"\nexit 5\n' > "$B/docs/tests/wrap.sh"
task doing 80 none $'\n## Grounding\n\n**Touching:** docs/tests/shared.sh\n'
task doing 81 none
rm -f "$B/docs/tmp/s1"
out="$(proof 81 "bash docs/tests/shared.sh s1")"; rc=$?
eq "exit 5" "$rc" 5
eq "the command names it: ran once" "$(runs s1)" 1
has "output names the task" "$out" "fails in docs/tests/shared.sh, which #80 is changing"
has "Test log names the task" "$(sed -n '/^## Test log/,$p' "$(f doing 81)")" "proof failed: bash docs/tests/shared.sh s1 · exit 5 · fails in docs/tests/shared.sh, which #80 is changing"
rm -f "$B/docs/tmp/w1"
out="$(proof 81 "bash docs/tests/wrap.sh w1")"; rc=$?
eq "a failure line names it: ran once" "$(runs w1):$rc" "1:5"
has "…and names the task" "$out" "which #80 is changing"
task doing 80 none $'\n## Completed\n\n### Files changed\n- docs/tests/shared.sh\n'
rm -f "$B/docs/tmp/s2"; proof 81 "bash docs/tests/shared.sh s2" >/dev/null
eq "### Files changed counts too: ran once" "$(runs s2)" 1
rm -f "$B/docs/tmp/s3"; proof 81 "bash docs/tests/shared.shx s3" >/dev/null 2>&1
lacks "a longer name is not the file" "$(sed -n '/^## Test log/,$p' "$(f doing 81)" | tail -3)" "which #80"
mv "$(f doing 80)" "$(f review 80)"
rm -f "$B/docs/tmp/s4"
out="$(proof 81 "bash docs/tests/shared.sh s4")"; rc=$?
eq "a task in review/ declaring it: normal reruns" "$(runs s4):$rc" "3:5"
lacks "…and no task named" "$out" "is changing"
task doing 82 none $'\n## Grounding\n\n**Touching:** docs/tests/shared.sh\n'
rm -f "$B/docs/tmp/s5"
out="$(proof 82 "bash docs/tests/shared.sh s5")"; rc=$?
eq "declared only by the task itself: normal reruns" "$(runs s5):$rc" "3:5"
lacks "…and no task named" "$out" "is changing"
rm -f "$(f review 80)" "$(f doing 82)"

echo "▸ #922 fix task filing fails (no task template): one warning, proof kept"
mv "$B/docs/tasks/.TEMPLATE-task.md" "$B/docs/tmp/tpl"
task doing 66 none; rm -f "$B/docs/tmp/h"
out="$(proof 66 "bash docs/tests/flaky.sh h 1")"; rc=$?
eq "exit 0" "$rc" 0
proven "$(f doing 66)" && ok "proof kept" || bad "proof kept"
has "Test log says no fix task" "$(cat "$(f doing 66)")" "no fix task filed (see the warning)"
eq "nothing filed" "$(nfix 66)" 0
mv "$B/docs/tmp/tpl" "$B/docs/tasks/.TEMPLATE-task.md"

echo "▸ breaker #585: sed and glob characters in the command round-trip into one fix task"
# race.sh NAME: the first two runs anywhere fail (exit 4, each naming its slot), every later run passes.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp\nfor s in 1 2; do mkdir docs/tmp/$1-$s 2>/dev/null && { echo "slot $s"; exit 4; }; done\necho ok\n' > "$B/docs/tests/race.sh"
SPECIAL="bash docs/tests/flaky.sh k 1 && echo 'a/b & c\\d | [x]*'"
task doing 70 none; task doing 71 none
proof 70 "$SPECIAL" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "one fix task" "$(nfix 70)" 1
KFIX="$(fixes 70 | head -1)"
has "**Tests** keeps the command as typed" "$(cat "$KFIX")" "**Tests**: $SPECIAL"
rm -f "$B/docs/tmp/k"; proof 71 "$SPECIAL" >/dev/null
eq "same command again: no new fix task" "$(nfix 70)$(nfix 71)" 10
note "noted on the first" "$KFIX"
task doing 72 none; rm -f "$B/docs/tmp/k"
proof 72 "bash docs/tests/flaky.sh k 1 && echo '*'" >/dev/null
eq "a glob in another command matches no fix task by pattern" "$(nfix 72)" 1

echo "▸ breaker #585: a hand-edited fix task with no ## Test log gains one"
sed -i.bak '/^## Test log/,$d' "$KFIX"; rm -f "$KFIX.bak"
rm -f "$B/docs/tmp/k"; proof 71 "$SPECIAL" >/dev/null
eq "no new fix task" "$(nfix 70)$(nfix 71)" 10
eq "one ## Test log section" "$(grep -c '^## Test log$' "$KFIX")" 1
note "the note landed" "$KFIX"

echo "▸ breaker #585: two tasks flake on the same command at once → one fix task"
task doing 73 none; task doing 74 none
(cd "$B" && { bash sprint.sh proof 73 "bash docs/tests/race.sh r" >/dev/null 2>&1 &
  bash sprint.sh proof 74 "bash docs/tests/race.sh r" >/dev/null 2>&1; wait; })
eq "both proven" "$(nproof "$(f doing 73)")$(nproof "$(f doing 74)")" 11
eq "one fix task, not two" "$(( $(nfix 73) + $(nfix 74) ))" 1
RFIX="$(fixes 73; fixes 74)"
note "the other is a note on it" "$RFIX"
[ -d "$B/docs/tmp/.sprint-fix-pass.lock" ] && bad "lock released" || ok "lock released"

echo "▸ #894: a stamped, complete doing/ task gets the command that lands it"
# Guards: client task 246 passed proof under an old ## Outcome stamp and sat in
# doing/; nothing named the command that lands it.
STAMP=$'\n## Outcome\n**Result**: incomplete\n**Reason**: run ended with no JSON result, after one resume\n**At**: 2026-10-01\n'
ticked() {  # FOLDER ID TAIL -> a task with every Done when ticked, ## Completed, then TAIL
    printf '# Task %s: t\n\n**Depends on**: none\n**Tests**: none\n\n## Done when (automated)\n\n- [x] x\n\n## Completed\n\n**Summary**: s\n%s' \
        "$2" "${3:-}" > "$B/docs/tasks/$1/$2-t.md"
}
HINT="land it with ./sprint.sh work"
ticked doing 75 "$STAMP"
out="$(proof 75 "true")"
has "stamped, complete, doing/: names ./sprint.sh work 75" "$out" "$HINT 75"
eq "…on one line" "$(grep -c "$HINT" <<<"$out")" 1
[ -f "$(f doing 75)" ] && ok "…the file stays in doing/" || bad "…the file stays in doing/"
ticked doing 76
out="$(proof 76 "true")"
lacks "no stamp: no hint" "$out" "$HINT"
ticked review 77 "$STAMP"
out="$(proof 77 "true")"
lacks "in review/: no hint" "$out" "$HINT"
task doing 78 none "$STAMP"
out="$(proof 78 "true")"
lacks "an open Done when item: no hint" "$out" "$HINT"
ticked doing 79 "$STAMP"
out="$(proof 79 "false")"
lacks "a failing proof: no hint" "$out" "$HINT"

echo "▸ help"
out="$(cd "$B" && bash sprint.sh help proof 2>&1)"
has "help page" "$out" "--dry-run"
has "#895 help states the rerun rule" "$(tr '\n' ' ' <<<"$out" | tr -s ' ')" "The same failure twice stops the reruns, and so does a failure that names a file another \`doing/\` task is changing (that task is named)."
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
