#!/usr/bin/env bash
# Test: ./sprint.sh proof <id> ["<cmd>" …] [--dry-run] (task 583).
#
#   Pass writes one Proof line last in ## Completed (replacing any earlier one,
#   opening the section when missing); no command runs the **Tests** checks;
#   several commands all must pass and join with '; '; a failure removes every
#   Proof line (also one below a later ## Test log), logs the tail (failure lines and
#   summary first, task 655) and passes the exit code through; usage errors exit 2; --dry-run changes nothing;
#   sprintbias_has_proof and status <id> agree with what was written.
#
# Sandboxed install-shaped board; no AI. Discovered by run-all.sh.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()  { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3' in: $2)"; fi; }
lacks(){ if grep -qF -- "$3" <<<"$2"; then bad "$1 (did not expect '$3')"; else ok "$1"; fi; }
eq()   { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', want '$3')"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
B="$TMP/board"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tests" "$B/sub/dir"
cp -R "$ROOT/docs/sprintbias" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias/config.local"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
git -C "$B" init -q
printf '#!/usr/bin/env bash\necho green "$@"\n' > "$B/docs/tests/ok.sh"
printf '#!/usr/bin/env bash\nfor i in $(seq 1 30); do echo line$i; done\necho "\\`\\`\\`"\nexit 7\n' > "$B/docs/tests/bad.sh"
TODAY="$(date +%Y-%m-%d)"
mkdir -p "$B/docs/bugs"; cp "$ROOT/docs/bugs/.TEMPLATE-bug.md" "$B/docs/bugs/"
# flaky.sh NAME N: fails (exit 4) its first N runs, counted in docs/tmp/NAME.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp; n=$(cat docs/tmp/$1 2>/dev/null || echo 0); echo $((n+1)) > docs/tmp/$1\nif [ "$n" -lt "$2" ]; then for i in $(seq 1 25); do echo "flake$i"; done; exit 4; fi\necho steady\n' > "$B/docs/tests/flaky.sh"
runs() { cat "$B/docs/tmp/$1" 2>/dev/null || echo 0; }
bugs() { ls "$B"/docs/bugs/[0-9]*.md 2>/dev/null | grep -c . || true; }
setcfg() { printf '%s\n' "$1" > "$B/docs/sprintbias/config.local"; }

task() {  # task FOLDER ID TESTS [BODY]
    printf '# Task %s: t\n\n**Depends on**: none\n**Tests**: %s\n\n## Done when (automated)\n\n- [ ] x\n%s' \
        "$2" "$3" "${4:-}" > "$B/docs/tasks/$1/$2-t.md"
}
f() { printf '%s' "$B/docs/tasks/$1/$2-t.md"; }
proof() { (cd "$B/sub/dir" && bash ../../sprint.sh proof "$@" </dev/null 2>&1); }
proven() { (cd "$B" && source docs/sprintbias/lib.sh && sprintbias_has_proof "$1"); }
nproof() { grep -c '^\*\*Proof\*\*:' "$1" || true; }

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

echo "▸ #585 flaky: fails once, passes on a rerun → flaky line, one Test log line, one bug"
task doing 60 none
out="$(proof 60 "bash docs/tests/flaky.sh a 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "ran twice" "$(runs a)" 2
eq "flaky Proof line, real counts" "$(tail -1 "$(f doing 60)")" "**Proof**: $TODAY · bash docs/tests/flaky.sh a 1 · pass (flaky: 1 of 2 runs failed)"
proven "$(f doing 60)" && ok "flaky line reads proven" || bad "flaky line reads proven"
eq "one bug filed" "$(bugs)" 1
BUG="$(ls "$B"/docs/bugs/[0-9]*.md | head -1)"; BREL="docs/bugs/$(basename "$BUG")"
has "bug title" "$(head -1 "$BUG")" ": Flaky test: bash docs/tests/flaky.sh a 1 (#60)"
bp="$(sed -n '/^## Problem/,/^## Steps/p' "$BUG")"
has "Problem: exit code" "$bp" "exited 4"
has "Problem: last line of the failing run" "$bp" "      flake25"
has "Problem: 20 lines kept" "$bp" "      flake6"
eq "Problem: older lines trimmed" "$(grep -cx '      flake5' <<<"$bp")" 0
has "Problem: block lead-in" "$bp" "Its failing output:"
lacks "Problem: no last-20 wording" "$bp" "Its last 20 lines"
lacks "template comments gone" "$(cat "$BUG")" "<!--"
has "Notes carries the dated line" "$(sed -n '/^## Notes/,$p' "$BUG")" "- $TODAY · #60 · 1 of 2 runs failed"
eq "one Test log line" "$(grep -c 'flaky:' <(sed -n '/^## Test log/,/^## Completed/p' "$(f doing 60)"))" 1
has "Test log names the flake and the bug" "$(cat "$(f doing 60)")" "flaky: bash docs/tests/flaky.sh a 1 · 1 of 2 runs failed (last exit 4), then passed · filed $BREL"
has "output says flaky" "$out" "Flaky:"

echo "▸ #585 flaky again: same command, another task → no new bug, one Notes line"
task doing 61 none
rm -f "$B/docs/tmp/a"
proof 61 "bash docs/tests/flaky.sh a 2" >/dev/null
eq "different args: a new bug" "$(bugs)" 2
rm -f "$B/docs/tmp/a"
out="$(proof 61 "bash docs/tests/flaky.sh a 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "same command: still two bugs" "$(bugs)" 2
eq "two Notes lines on the first bug" "$(grep -c ' runs failed$' "$BUG")" 2
has "second note names task 61" "$(cat "$BUG")" "- $TODAY · #61 · 1 of 2 runs failed"
has "Test log says noted" "$(cat "$(f doing 61)")" "noted on $BREL"
eq "one Proof line" "$(nproof "$(f doing 61)")" 1

echo "▸ #585 fails on every run → unproven, last failure logged, its code"
task doing 62 none $'\n## Completed\n\n**Proof**: 2020-01-01 · x · pass\n'
rm -f "$B/docs/tmp/b"
nb="$(bugs)"
out="$(proof 62 "bash docs/tests/flaky.sh b 9")"; rc=$?
eq "exit 4" "$rc" 4
eq "ran 3 times (default 2 reruns)" "$(runs b)" 3
eq "no Proof line" "$(nproof "$(f doing 62)")" 0
has "log says all runs failed" "$(cat "$(f doing 62)")" "proof failed: bash docs/tests/flaky.sh b 9 · exit 4 · failed all 3 runs"
eq "no bug for a steady failure" "$(bugs)" "$nb"

echo "▸ #585 several commands: each reruns on its own; any flake marks the line"
task doing 63 none
rm -f "$B/docs/tmp/c" "$B/docs/tmp/d"
proof 63 "true" "bash docs/tests/flaky.sh c 1" "bash docs/tests/flaky.sh d 2" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "c ran twice" "$(runs c)" 2
eq "d ran three times" "$(runs d)" 3
eq "line sums the runs" "$(tail -1 "$(f doing 63)")" "**Proof**: $TODAY · true; bash docs/tests/flaky.sh c 1; bash docs/tests/flaky.sh d 2 · pass (flaky: 3 of 6 runs failed)"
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
rm -f "$B/docs/tmp/g"; proof 65 "bash docs/tests/flaky.sh g 2" >/dev/null; rc=$?
eq "empty: reads 2 (3 runs, passes)" "$(runs g):$rc" "3:0"
for v in abc -1 2.5; do
  setcfg "PROOF_RERUNS=$v"
  rm -f "$B/docs/tmp/g"; out="$(proof 65 "bash docs/tests/flaky.sh g 2")"; rc=$?
  eq "$v: reads 2" "$(runs g):$rc" "3:0"
  eq "$v: one warning line" "$(grep -c 'PROOF_RERUNS' <<<"$out")" 1
done
setcfg "PROOF_RERUNS=1   # one more try"
rm -f "$B/docs/tmp/g"; proof 65 "bash docs/tests/flaky.sh g 2" >/dev/null; rc=$?
eq "1 with a comment: 2 runs, still red" "$(runs g):$rc" "2:4"
rm -f "$B/docs/sprintbias/config.local"

echo "▸ #585 --dry-run prints the rerun count"
setcfg "PROOF_RERUNS=5"
out="$(proof 40 --dry-run)"
has "names the count" "$out" "reruns up to 5 more time(s)"
rm -f "$B/docs/sprintbias/config.local"

echo "▸ #585 bug filing fails (no template): one warning, proof kept"
mv "$B/docs/bugs/.TEMPLATE-bug.md" "$B/docs/tmp/tpl"
task doing 66 none; rm -f "$B/docs/tmp/h"
out="$(proof 66 "bash docs/tests/flaky.sh h 1")"; rc=$?
eq "exit 0" "$rc" 0
eq "one warning" "$(grep -c 'Could not file the flaky-test bug' <<<"$out")" 1
proven "$(f doing 66)" && ok "proof kept" || bad "proof kept"
has "Test log says no bug" "$(cat "$(f doing 66)")" "no bug filed"
mv "$B/docs/tmp/tpl" "$B/docs/bugs/.TEMPLATE-bug.md"

echo "▸ breaker #585: sed and glob characters in the command round-trip into one bug"
# race.sh NAME: the first two runs anywhere fail (exit 4), every later run passes.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp\nif mkdir docs/tmp/$1-1 2>/dev/null || mkdir docs/tmp/$1-2 2>/dev/null; then exit 4; fi\necho ok\n' > "$B/docs/tests/race.sh"
nb="$(bugs)"
SPECIAL="bash docs/tests/flaky.sh k 1 && echo 'a/b & c\\d | [x]*'"
task doing 70 none; task doing 71 none
proof 70 "$SPECIAL" >/dev/null; rc=$?
eq "exit 0" "$rc" 0
eq "one new bug" "$(bugs)" $((nb + 1))
KBUG="$(grep -lF 'flaky.sh k 1' "$B"/docs/bugs/[0-9]*.md | head -1)"
has "title keeps the command as typed" "$(head -1 "$KBUG")" ": Flaky test: $SPECIAL (#70)"
rm -f "$B/docs/tmp/k"; proof 71 "$SPECIAL" >/dev/null
eq "same command again: no new bug" "$(bugs)" $((nb + 1))
has "noted on the first" "$(cat "$KBUG")" "- $TODAY · #71 · 1 of 2 runs failed"
task doing 72 none; rm -f "$B/docs/tmp/k"
proof 72 "bash docs/tests/flaky.sh k 1 && echo '*'" >/dev/null
eq "a glob in another command matches no bug by pattern" "$(bugs)" $((nb + 2))

echo "▸ breaker #585: a hand-edited bug with no ## Notes gains one"
sed -i.bak '/^## Notes/,$d' "$KBUG"; rm -f "$KBUG.bak"
rm -f "$B/docs/tmp/k"; proof 71 "$SPECIAL" >/dev/null
eq "no new bug" "$(bugs)" $((nb + 2))
eq "one ## Notes section" "$(grep -c '^## Notes$' "$KBUG")" 1
has "the note landed" "$(sed -n '/^## Notes/,$p' "$KBUG")" "- $TODAY · #71 · 1 of 2 runs failed"

echo "▸ breaker #585: two tasks flake on the same command at once → one bug"
task doing 73 none; task doing 74 none
nb="$(bugs)"
(cd "$B" && { bash sprint.sh proof 73 "bash docs/tests/race.sh r" >/dev/null 2>&1 &
  bash sprint.sh proof 74 "bash docs/tests/race.sh r" >/dev/null 2>&1; wait; })
eq "both proven" "$(nproof "$(f doing 73)")$(nproof "$(f doing 74)")" 11
eq "one bug, not two" "$(bugs)" $((nb + 1))
RBUG="$(grep -lF 'race.sh r (' "$B"/docs/bugs/[0-9]*.md | head -1)"
eq "two notes on it" "$(grep -c ' runs failed$' "$RBUG")" 2
[ -d "$B/docs/sprintbias/.sprint-flaky.lock" ] && bad "lock released" || ok "lock released"

echo "▸ breaker #585: a stale flaky lock is taken, not waited on forever"
mkdir "$B/docs/sprintbias/.sprint-flaky.lock"
task doing 75 none; rm -f "$B/docs/tmp/m"
out="$(proof 75 "bash docs/tests/flaky.sh m 1")"; rc=$?
eq "exit 0" "$rc" 0
has "bug filed" "$(cat "$B"/docs/bugs/[0-9]*.md)" "Flaky test: bash docs/tests/flaky.sh m 1 (#75)"
[ -d "$B/docs/sprintbias/.sprint-flaky.lock" ] && bad "stale lock cleared" || ok "stale lock cleared"

echo "▸ help"
out="$(cd "$B" && bash sprint.sh help proof 2>&1)"
has "help page" "$out" "--dry-run"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
