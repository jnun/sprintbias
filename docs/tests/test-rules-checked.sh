#!/usr/bin/env bash
# Test: the audit reports rule by rule (task 545). One Rules checked contract
# in lib.sh, spliced into the breaker and both polish --code prompts; the
# sprintbias_rules_checked parser; a `fail → #N` line holds the task through
# the one hold rule (promote, dependents, plan check); the grounding rule
# turns a decision against a rule into a Consequence.
#
# Sandboxed board, breaker off, stub AI CLI. Discovered by run-all.sh.

set -euo pipefail
export SPRINTBIAS_BREAK=off NO_COLOR=1

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
eq()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (want [$3], got [$2])"; fi; }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
once() { local n; n=$(grep -cF -- "$3" <<<"$2" || true); eq "$1" "$n" 1; }
in_dir() { if [ -f "$B/docs/tasks/$2/$3" ]; then ok "$1"; else bad "$1 (not in $2/: $3)"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

B="$TMP/b"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tests" "$B/docs/tmp"
cp -R "$SB" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias/config.local"
git -C "$B" init -q
printf '#!/usr/bin/env bash\nexit 0\n' > "$B/docs/tests/green.sh"
lib() { (cd "$B" && bash -c 'source docs/sprintbias/lib.sh; "$@"' _ "$@"); }
rc_of() { (cd "$B" && bash -c 'source docs/sprintbias/lib.sh; "$@" >/dev/null' _ "$@") && echo 0 || echo $?; }
pr() { (cd "$B" && bash docs/sprintbias/scripts/promote.sh "$@" </dev/null 2>&1) || true; }
CONTRACT_LINE='- <rule, short> — fail → #N'
PROOF='**Proof**: 2026-11-12 · bash docs/tests/green.sh · pass'
T=$'\t'

echo "The contract is said once and spliced into each prompt once"
once "lib.sh holds the contract text once" "$(cat "$SB/lib.sh")" "$CONTRACT_LINE"
printf '# Task 1: t\n\n## Done when (automated)\n\n- [ ] x\n' > "$B/docs/tasks/review/1-t.md"
brk="$(lib sprintbias_break_rule docs/tasks/review/1-t.md)"
once "breaker prompt carries the contract once" "$brk" "$CONTRACT_LINE"
once "breaker prompt carries the audit policy line" "$brk" 'We audit by `docs/sprintbias/guides/audit.md`'
once "breaker prompt still carries the test policy line" "$brk" 'We test by `docs/sprintbias/guides/test.md`'
has "breaker keeps proof on a rule fail" "$brk" "A rule fail keeps the task's **Proof**: line"

echo "The grounding rule names the rule-conflict case once"
gr="$(lib sprintbias_grounding_rule)"
once "a decision against a policy rule becomes a Consequence" "$gr" "A decision that goes against a policy rule is rewritten in place as"
has "the Consequence names the rule and its doc" "$gr" '- Consequence: <what changes for people>, was <what it replaces, or none>, because <why; it departs from "<the rule>" in `<its doc>`>'
# The gate contract carries the rule once; the grounding resume (#569) sends
# it again on its own, so each prompt is counted by itself.
fn_body() { awk -v f="$2() {" '$0==f{on=1} on{print} on&&/^}/{exit}' "$1"; }
once "the gate contract splices the grounding rule once" "$(fn_body "$SB/scripts/gate-lib.sh" sprintbias_gate_contract)" '$(sprintbias_grounding_rule)'
once "the grounding resume splices the grounding rule once" "$(fn_body "$SB/scripts/gate-lib.sh" sprintbias_gate_review)" '$(sprintbias_grounding_rule)'

echo "polish --code carries the contract in emit and exec prompts"
printf 'x = 1\n' > "$B/sample.py"
STUB="$TMP/stub-cli"
cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
printf '%s\n===END===\n' "$*" >> "$PROMPT_LOG"
cat <<'JSON'
{"result": "## Summary\nStub audit.\n\nVERDICT: PASS"}
JSON
STUBEOF
chmod +x "$STUB"
export PROMPT_LOG="$TMP/prompts"
out="$(cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/polish.sh --code sample.py 2>&1 || true)"
once "emit prompt (plain files) carries the contract once" "$out" "$CONTRACT_LINE"
has "plain files put the section in the Summary" "$out" "No task file: put the ### Rules checked section in your ## Summary instead."
printf '# Task 2: s\n\n## Completed\n\n### Files changed\nsample.py\n\n%s\n' "$PROOF" > "$B/docs/tasks/review/2-s.md"
out="$(cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/polish.sh --code docs/tasks/review/2-s.md 2>&1 || true)"
once "emit prompt (task) carries the contract once" "$out" "$CONTRACT_LINE"
if grep -qF "No task file:" <<<"$out"; then bad "a task audit writes into the task"; else ok "a task audit writes into the task"; fi
: > "$PROMPT_LOG"
(cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/polish.sh --code sample.py >/dev/null 2>&1) || true
first="$(awk '/^===END===$/ { exit } { print }' "$PROMPT_LOG")"
once "exec fixer prompt carries the contract once" "$first" "$CONTRACT_LINE"

echo "sprintbias_rules_checked parses the section"
f="$B/docs/tasks/review/3-p.md"
# A stub breaker writes the section, the way the real one does.
cat > "$TMP/stub-breaker" <<'STUBEOF'
#!/usr/bin/env bash
cat >> "$1" <<'EOF'

### Rules checked
- Personal data stays out of logs — fail, fixed (src/log.py:12)
- Old clients keep working — pass (src/api.py:40)
- Errors name their cause — fail → #77
EOF
STUBEOF
printf '# Task 3: p\n\n## Completed\n\n%s\n' "$PROOF" > "$f"
bash "$TMP/stub-breaker" "$f"
want="Personal data stays out of logs${T}fixed${T}src/log.py:12
Old clients keep working${T}pass${T}src/api.py:40
Errors name their cause${T}fail${T}#77"
eq "stub breaker's section parses, order kept" "$(lib sprintbias_rules_checked docs/tasks/review/3-p.md)" "$want"
eq "same file read twice, same output" "$(lib sprintbias_rules_checked docs/tasks/review/3-p.md)" "$want"

printf '# Task 4\n\n## Completed\n\n%s\n' "$PROOF" > "$B/docs/tasks/review/4-n.md"
eq "no section prints nothing" "$(lib sprintbias_rules_checked docs/tasks/review/4-n.md)" ""
eq "no section returns 0" "$(rc_of sprintbias_rules_checked docs/tasks/review/4-n.md)" 0
printf '# Task 5\n\n## Completed\n\n### Rules checked\n\n### Files changed\na.sh\n' > "$TMP/5.md"
eq "empty section prints nothing" "$(lib sprintbias_rules_checked "$TMP/5.md")" ""
eq "empty section returns 0" "$(rc_of sprintbias_rules_checked "$TMP/5.md")" 0
printf '### Rules checked\n- One rule — pass (a.sh:1)\n' > "$TMP/6.md"
eq "one verdict" "$(lib sprintbias_rules_checked "$TMP/6.md")" "One rule${T}pass${T}a.sh:1"
printf '### Rules checked\n- Arrow rule - fail -> #12\n' > "$TMP/7.md"
eq "ASCII arrow and dash read like the Unicode ones" "$(lib sprintbias_rules_checked "$TMP/7.md")" "Arrow rule${T}fail${T}#12"
printf '### Rules checked\n- Looked at logging, all fine\n- Bad — maybe (x:1)\n- Good — pass (b.sh:2)\n' > "$TMP/8.md"
eq "malformed lines are skipped" "$(lib sprintbias_rules_checked "$TMP/8.md")" "Good${T}pass${T}b.sh:2"
printf '### Rules checked\r\n- Crlf rule \xe2\x80\x94 pass (c.sh:3)\r\n' > "$TMP/9.md"
out="$(lib sprintbias_rules_checked "$TMP/9.md")"
eq "CRLF file parses" "$out" "Crlf rule${T}pass${T}c.sh:3"
if [[ "$out" == *$'\r'* ]]; then bad "no CR in the output"; else ok "no CR in the output"; fi
printf '### Rules checked\n- In — pass (a:1)\n\n### Edges found\n- Out — pass (b:2)\n' > "$TMP/10.md"
eq "parsing stops at the next ### heading" "$(lib sprintbias_rules_checked "$TMP/10.md")" "In${T}pass${T}a:1"
eq "a missing file prints nothing, returns 0" "$(rc_of sprintbias_rules_checked "$TMP/none.md")" 0
# Task 564: a rule name may hold a dash; the verdict follows its separator.
printf '### Rules checked\n- Logs \xe2\x80\x94 no customer email \xe2\x80\x94 fail \xe2\x86\x92 #12\n- Keys - not in logs \xe2\x80\x94 pass (k.sh:4)\n- Plain - a - b - fail, fixed (p.sh:1)\n' > "$TMP/11.md"
eq "a dash inside the rule name keeps the verdict (#564)" "$(lib sprintbias_rules_checked "$TMP/11.md")" \
    "Logs — no customer email${T}fail${T}#12
Keys - not in logs${T}pass${T}k.sh:4
Plain - a - b${T}fixed${T}p.sh:1"
# Task 565: the verdict is a whole word in its place: pass then end or "(";
# fail then end or "→"; fail, fixed then end or "(". A dash in the evidence
# or a trailing note after the verdict leaves it alone.
printf '### Rules checked\n- Logs \xe2\x80\x94 fail \xe2\x86\x92 #12 - failover logs still go to the vendor\n- Auth \xe2\x80\x94 pass (login.sh:12 - password hashed)\n- Keys \xe2\x80\x94 fail, fixed (k.sh:2 - fail-safe default)\n- Retry - fail closed - pass (r.sh:3)\n- Tokens \xe2\x80\x94 pass-through stays off \xe2\x80\x94 fail -> #13 - pass the note on\n- Vague \xe2\x80\x94 passes mostly\n- Bare \xe2\x80\x94 pass\n- Lone - fail\n' > "$TMP/12.md"
eq "a dash after the verdict keeps rule, verdict and evidence (#565)" "$(lib sprintbias_rules_checked "$TMP/12.md")" \
    "Logs${T}fail${T}#12
Auth${T}pass${T}login.sh:12 - password hashed
Keys${T}fixed${T}k.sh:2 - fail-safe default
Retry - fail closed${T}pass${T}r.sh:3
Tokens — pass-through stays off${T}fail${T}#13
Bare${T}pass${T}
Lone${T}fail${T}"
eq "same lines read twice, same output (#565)" "$(lib sprintbias_rules_checked "$TMP/12.md")" "$(lib sprintbias_rules_checked "$TMP/12.md")"

# Task 566: a near-contract verdict (any case, then punctuation) still reads,
# so a fail's #N keeps holding the task.
nc() { printf '### Rules checked\n%s\n' "$1" > "$TMP/nc.md"; lib sprintbias_rules_checked "$TMP/nc.md"; }
eq "fail - #12 reads as fail #12 (#566)" "$(nc '- Logs — fail - #12')" "Logs${T}fail${T}#12"
eq "fail (#12) reads as fail #12 (#566)" "$(nc '- Logs — fail (#12)')" "Logs${T}fail${T}#12"
eq "fail: #12 reads as fail #12 (#566)" "$(nc '- Logs — fail: #12')" "Logs${T}fail${T}#12"
eq "pass. reads as pass (#566)" "$(nc '- Auth — pass.')" "Auth${T}pass${T}"
eq "pass, login.sh:12 reads as pass with evidence (#566)" "$(nc '- Auth — pass, login.sh:12')" "Auth${T}pass${T}login.sh:12"
eq "Pass (a.sh:1) reads as pass with evidence (#566)" "$(nc '- Auth — Pass (a.sh:1)')" "Auth${T}pass${T}a.sh:1"
eq "fail, fixed. reads as fixed (#566)" "$(nc '- X — fail, fixed.')" "X${T}fixed${T}"
eq "pass-through is not a verdict word (#566)" "$(nc '- Keys — pass-through off')" ""
eq "a #N inside a fail's note is prose, not a fix id" "$(nc '- Stamp — fail (lib.sh:3827). Case: a breaker reports defect #741, then filing fails.')" "Stamp${T}fail${T}"

# Task 567: the evidence is the balanced paren group after the verdict; a
# note after its closing paren stays out.
eq "a note after the paren stays out of the evidence (#567)" "$(nc '- Note — pass (a.sh:1) - see also #9')" "Note${T}pass${T}a.sh:1"
eq "nested parens stay in the evidence (#567)" "$(nc '- Nested — pass (a.sh:1 (b))')" "Nested${T}pass${T}a.sh:1 (b)"
eq "a note after a fixed paren stays out (#567)" "$(nc '- X — fail, fixed (b.sh:2) note')" "X${T}fixed${T}b.sh:2"
eq "an unclosed paren keeps the rest as evidence (#567)" "$(nc '- Open — pass (c.sh:3')" "Open${T}pass${T}c.sh:3"

# Task 568: in the loose read a " — " verdict beats a " - " one, so a rule
# name holding " - fail ..." or " - pass..." keeps its whole name.
eq "pass. after a dashed rule name keeps the name (#568)" "$(nc '- Retry - fail closed — pass.')" "Retry - fail closed${T}pass${T}"
eq "Pass (a.sh:1) after a dashed rule name keeps the name (#568)" "$(nc '- Retry - fail closed — Pass (a.sh:1)')" "Retry - fail closed${T}pass${T}a.sh:1"
eq "fail: #13 after a dashed rule name keeps the name (#568)" "$(nc '- Retry - fail closed — fail: #13')" "Retry - fail closed${T}fail${T}#13"
eq "pass, a.sh:3 after a pass/fail rule name keeps the name (#568)" "$(nc '- Login - pass/fail logging — pass, a.sh:3')" "Login - pass/fail logging${T}pass${T}a.sh:3"
eq "hyphen-only line keeps the first verdict (#568)" "$(nc '- Docs - fail - #21')" "Docs${T}fail${T}#21"
eq "failed reads as fail (#568)" "$(nc '- Logs — failed → #14')" "Logs${T}fail${T}#14"
eq "passed reads as pass (#568)" "$(nc '- Logs — passed (l.sh:2)')" "Logs${T}pass${T}l.sh:2"
eq "the #N after → is the fix over an earlier #N (#568)" "$(nc '- Logs — fail (see #9) → #16')" "Logs${T}fail${T}#16"
eq "failedover is not a verdict word (#568)" "$(nc '- Keys — failedover off')" ""

# Breaker (#565): a near-contract verdict (any case, "fail:", "fail - #N",
# "failed", a backtick) is a whole verdict too, so a note after it that holds
# " - pass (...)" or " - fail" leaves the rule, verdict and hold alone.
eq "Fail → #12 then a '- fail' note keeps #12 (breaker #565)" "$(nc '- Logs — Fail → #12 - fail')" "Logs${T}fail${T}#12"
eq "fail - #12 then a '- pass (x)' note stays a fail (breaker #565)" "$(nc '- Logs — fail - #12 - pass (later)')" "Logs${T}fail${T}#12"
eq "fail: #12 then a '- fail' note keeps #12 (breaker #565)" "$(nc '- Logs — fail: #12 - fail')" "Logs${T}fail${T}#12"
eq "fail #12 then a '- pass (x)' note stays a fail (breaker #565)" "$(nc '- Logs — fail #12 - pass (x)')" "Logs${T}fail${T}#12"
eq "fail (#12) then a '- pass (x)' note stays a fail (breaker #565)" "$(nc '- Logs — fail (#12) - pass (x)')" "Logs${T}fail${T}#12"
eq "failed → #14 then a '- fail' note keeps #14 (breaker #565)" "$(nc '- Logs — failed → #14 - fail')" "Logs${T}fail${T}#14"
eq "Pass (...) with a '- pass (x)' inside keeps the evidence (breaker #565)" "$(nc '- Auth — Pass (login.sh:12 - pass (hashed))')" "Auth${T}pass${T}login.sh:12 - pass (hashed)"
eq "a backticked pass with a '- pass (x)' inside keeps it (breaker #565)" "$(nc '- Auth — `pass` (a.sh:1 - pass (b))')" "Auth${T}pass${T}a.sh:1 - pass (b)"
eq "Fail, Fixed (a:1) then a '- pass (b)' note stays fixed (breaker #565)" "$(nc '- Logs — Fail, Fixed (a:1) - pass (b)')" "Logs${T}fixed${T}a:1"
eq "a capital Fail closed in the rule name stays in the name (breaker #565)" "$(nc '- Retry - Fail closed — pass (a)')" "Retry - Fail closed${T}pass${T}a"

# Breaker (#545): the forms agents and people type keep a fail's hold.
eq "an en dash separator reads (breaker)" "$(nc '- Logs – fail → #12')" "Logs${T}fail${T}#12"
eq "a bold verdict reads (breaker)" "$(nc '- Logs — **fail** → #12')" "Logs${T}fail${T}#12"
eq "a backticked verdict reads (breaker)" "$(nc '- Logs — `fail → #12`')" "Logs${T}fail${T}#12"
eq "a backticked pass keeps its evidence (breaker)" "$(nc '- Auth — `pass (a.sh:1)`')" "Auth${T}pass${T}a.sh:1"
eq "a * bullet reads (breaker)" "$(nc '* Logs — fail → #12')" "Logs${T}fail${T}#12"
eq "a tab before the dash reads (breaker)" "$(nc $'- Logs\t— fail → #12')" "Logs${T}fail${T}#12"
eq "fail → 12 with no # reads as #12 (breaker)" "$(nc '- Logs — fail → 12')" "Logs${T}fail${T}#12"
eq "fail → #12, #13 keeps both ids (breaker)" "$(nc '- Logs — fail → #12, #13')" "Logs${T}fail${T}#12 #13"
eq "fail → #12 (a.sh:4) keeps one id (breaker)" "$(nc '- Logs — fail → #12 (a.sh:4)')" "Logs${T}fail${T}#12"
# Breaker (#564): runs of spaces or a tab after the dash keep the verdict and
# its hold; the rule name is trimmed, so judged_fails matches it on text.
eq "two spaces after the dash read (breaker #564)" "$(nc '- Logs —  fail → #12')" "Logs${T}fail${T}#12"
eq "a space and tab after the dash read (breaker #564)" "$(nc $'- Logs — \tfail → #12')" "Logs${T}fail${T}#12"
eq "two spaces in a loose verdict read (breaker #564)" "$(nc '- Logs —  fail - #12')" "Logs${T}fail${T}#12"
eq "two spaces before a pass keep its evidence (breaker #564)" "$(nc '- Auth —  pass (a.sh:1)')" "Auth${T}pass${T}a.sh:1"
eq "extra spaces around the rule are trimmed (breaker #564)" "$(nc '-  Logs  — fail → #12')" "Logs${T}fail${T}#12"
eq "a dash before the evidence is dropped (breaker #564)" "$(nc '- Logs - pass - (a.sh:1)')" "Logs${T}pass${T}a.sh:1"
for h in '### Rules Checked' '### Rules checked:' '#### Rules checked'; do
    printf '%s\n- Logs — fail → #12\n' "$h" > "$TMP/hd.md"
    eq "heading '$h' reads (breaker)" "$(lib sprintbias_rules_checked "$TMP/hd.md")" "Logs${T}fail${T}#12"
done
printf '## Notes\n\n```\n### Rules checked\n- <rule> — fail → #12\n```\n' > "$TMP/fc.md"
eq "a fenced example is not read (breaker)" "$(lib sprintbias_rules_checked "$TMP/fc.md")" ""

echo "A fail → #N holds the task through the one hold rule"
held() {  # held ID "RULES LINES" [HELD-LINE] → a review/ task with proof
    printf '# Task %s: h\n\n**Plan**: 9\n**Tests**: docs/tests/green.sh\n%s\n## Completed\n\n### Rules checked\n%s\n\n%s\n' \
        "$1" "${3:-}" "$2" "$PROOF" > "$B/docs/tasks/review/$1-h.md"
}
fix() { printf '# Task %s: f\n\n**Tests**: docs/tests/green.sh\n' "$1" > "$B/docs/tasks/$2/$1-f.md"; }

fix 21 backlog
held 20 "- Logs stay clean — fail → #21"
eq "held_fixes names #N" "$(lib sprintbias_held_fixes docs/tasks/review/20-h.md)" 21
held 90 "- Logs — no customer email — fail → #21"
eq "held_fixes names #N when the rule name holds an em dash (#564)" "$(lib sprintbias_held_fixes docs/tasks/review/90-h.md)" 21
held 91 "- Logs — fail → #21 - failover logs still go to the vendor"
eq "held_fixes names #N when a note follows it (#565)" "$(lib sprintbias_held_fixes docs/tasks/review/91-h.md)" 21
for v in "fail - #21" "fail (#21)" "fail: #21"; do
    held 92 "- Logs — $v"
    eq "held_fixes names #N for '$v' (#566)" "$(lib sprintbias_held_fixes docs/tasks/review/92-h.md)" 21
done
held 96 "- Logs — fail - #21 - pass (later)"
eq "held_fixes names #N when a '- pass (x)' note follows fail - #N (breaker #565)" "$(lib sprintbias_held_fixes docs/tasks/review/96-h.md)" 21
rm -f "$B/docs/tasks/review/96-h.md"
held 95 "- Logs —  fail → #21"
eq "held_fixes names #N after two spaces (breaker #564)" "$(lib sprintbias_held_fixes docs/tasks/review/95-h.md)" 21
rm -f "$B/docs/tasks/review/95-h.md"
fix 22 backlog
held 93 "- Logs — fail → #21, #22"
eq "held_fixes names every id on one line (breaker)" "$(lib sprintbias_held_fixes docs/tasks/review/93-h.md | tr '\n' ' ')" "21 22 "
printf '# Task 94: h\n\n## Completed\n\n### Rules Checked\n* Logs – **fail** → #21\n' > "$B/docs/tasks/review/94-h.md"
eq "held_fixes reads a title-case heading, * bullet, en dash, bold (breaker)" "$(lib sprintbias_held_fixes docs/tasks/review/94-h.md)" 21
rm -f "$B/docs/tasks/review/93-h.md" "$B/docs/tasks/review/94-h.md" "$B/docs/tasks/backlog/22-f.md"
rm -f "$B/docs/tasks/review/92-h.md"
pr 20 >/dev/null
in_dir "#N in backlog → held in review/" review 20-h.md

fix 23 done
held 22 "- Logs stay clean — fail → #23"
pr 22 >/dev/null
in_dir "#N in done → promotes" done 22-h.md

held 24 "- Logs stay clean — fail → #999"
pr 24 >/dev/null
in_dir "#N missing → held" review 24-h.md

fix 26 done; fix 27 backlog
held 25 "- A — fail → #26
- B — fail → #27"
pr 25 >/dev/null
in_dir "two fails, one fix done → held" review 25-h.md

fix 29 backlog; fix 30 backlog
held 28 "- A — fail → #30" "**Held**: fix #29"
eq "a **Held**: fix plus a rules fail → both named" "$(lib sprintbias_held_fixes docs/tasks/review/28-h.md | tr '\n' ' ')" "29 30 "

held 31 "- A — fail, fixed (a.sh:1)"
eq "a fail, fixed line alone → nothing held" "$(lib sprintbias_held_fixes docs/tasks/review/31-h.md)" ""
pr 31 >/dev/null
in_dir "a fail, fixed line alone → promotes" done 31-h.md

held 32 "- A — fail → #32"
eq "a fail naming the task itself does not loop" "$(rc_of sprintbias_dep_landed 32)" 1

echo "Dependents wait on #N, then release"
fix 34 backlog
held 33 "- A — fail → #34"
printf '# Task 35: d\n\n**Depends on**: 33\n' > "$B/docs/tasks/next/35-d.md"
eq "dependent waits while #N is open" "$(rc_of sprintbias_dep_landed 33)" 1
mv "$B/docs/tasks/backlog/34-f.md" "$B/docs/tasks/done/34-f.md"
eq "dependent releases once #N lands" "$(rc_of sprintbias_dep_landed 33)" 0

echo "plan check lists the task under Held"
printf '# Plan 9: p\n\n## Goal\n\ng\n\n## Tasks\n\n- #20\n' > "$B/docs/plans/9-p.md"
out="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 9 2>&1 || true)"
has "plan check shows the Held block" "$out" "⚠ Held"
has "plan check names the held task" "$out" "#20"

echo "promote's help names the rules-fail hold"
has "promote.md names it" "$(cat "$SB/help/promote.md")" "fail → #N"

echo "A judged rule failing twice: the breaker lists earlier fails (task 546)"
J="$TMP/j"
mkdir -p "$J/docs/tasks"/{backlog,next,doing,review,done,blocked} "$J/docs/guides"
cp -R "$SB" "$J/docs/sprintbias"
rm -f "$J/docs/sprintbias/config.local"
jlib() { (cd "$J" && bash -c 'source docs/sprintbias/lib.sh; "$@"' _ "$@"); }
# The prompt as it reads with the earlier-fails splice turned off.
jbase() { (cd "$J" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_judged_fails_rule() { :; }; sprintbias_break_rule "$1"' _ "$1"); }
printf '# Task 60: now\n\n## Done when (automated)\n\n- [ ] x\n' > "$J/docs/tasks/review/60-now.md"
NOW=docs/tasks/review/60-now.md
INSTR='Write the check for rule: <the rule as listed>'

brk="$(jlib sprintbias_break_rule "$NOW")"
eq "no earlier fails: prompt unchanged" "$brk" "$(jbase "$NOW")"
if grep -qF "$INSTR" <<<"$brk"; then bad "no earlier fails: no file-once line"; else ok "no earlier fails: no file-once line"; fi

printf '# Task 61: a\n\n## Completed\n\n### Rules checked\n- Money is integer cents — fail → #70\n- Logs stay clean — pass (a.sh:1)\n' > "$J/docs/tasks/done/61-a.md"
brk="$(jlib sprintbias_break_rule "$NOW")"
once "one earlier fail: file-once line" "$brk" "$INSTR"
once "one earlier fail: listed once with its task" "$brk" "- Money is integer cents (#61)"
if grep -qF "Logs stay clean" <<<"$brk"; then bad "a pass is not listed"; else ok "a pass is not listed"; fi
eq "same prompt built twice, same text" "$(jlib sprintbias_break_rule "$NOW")" "$brk"

# The task under review is not its own earlier fail.
printf '# Task 60: now\n\n## Completed\n\n### Rules checked\n- Ids are UUIDs — fail, fixed (a.sh:2)\n' > "$J/$NOW"
brk="$(jlib sprintbias_break_rule "$NOW")"
if grep -qF "Ids are UUIDs" <<<"$brk"; then bad "the task's own fail is not listed"; else ok "the task's own fail is not listed"; fi
# The same rule failed in a second earlier task: one line, both ids; a fixed fail counts.
printf '# Task 62: b\n\n## Completed\n\n### Rules checked\n- money is integer cents — fail, fixed (b.sh:3)\n' > "$J/docs/tasks/review/62-b.md"
once "same rule in two tasks: one line, both ids" "$(jlib sprintbias_judged_fails "$NOW")" "Money is integer cents${T}#61,#62"

# The rule now has a Check: line in a policy doc: not listed.
printf '# Project Profile\n\n## Policy\n**Build:** `docs/guides/build.md`\n\n**Checked:** 2026-11-12\n' > "$J/docs/project.md"
printf '# Build\n\n- Money is integer cents.\n  Check: `true`\n' > "$J/docs/guides/build.md"
brk="$(jlib sprintbias_break_rule "$NOW")"
if grep -qF "Money is integer cents" <<<"$brk"; then bad "a rule with a Check: line is not listed"; else ok "a rule with a Check: line is not listed"; fi
eq "every earlier fail checked: prompt unchanged" "$brk" "$(jbase "$NOW")"
rm -f "$J/docs/project.md"

# An open check task already filed for the rule: not listed; a done one is not open.
printf '# Task 63: Write the check for rule: Money is integer cents\n' > "$J/docs/tasks/backlog/63-w.md"
brk="$(jlib sprintbias_break_rule "$NOW")"
if grep -qF "Money is integer cents" <<<"$brk"; then bad "an open check task hides the rule"; else ok "an open check task hides the rule"; fi
# Breaker (#546): the check task sits behind another open task file (sed line
# numbers run across files, so only the first file's title was read).
printf '# Task 59: earlier\n\nbody\n' > "$J/docs/tasks/backlog/59-e.md"
printf '# Task 64: other\n' > "$J/docs/tasks/next/64-o.md"
brk="$(jlib sprintbias_break_rule "$NOW")"
if grep -qF "Money is integer cents" <<<"$brk"; then bad "an open check task behind other tasks hides the rule"; else ok "an open check task behind other tasks hides the rule"; fi
mv "$J/docs/tasks/backlog/63-w.md" "$J/docs/tasks/review/63-w.md"
brk="$(jlib sprintbias_break_rule "$NOW")"
if grep -qF "Money is integer cents" <<<"$brk"; then bad "an open check task in review/ hides the rule"; else ok "an open check task in review/ hides the rule"; fi
rm -f "$J/docs/tasks/backlog/59-e.md" "$J/docs/tasks/next/64-o.md"
mv "$J/docs/tasks/review/63-w.md" "$J/docs/tasks/done/63-w.md"
once "a done check task is not open: listed again" "$(jlib sprintbias_break_rule "$NOW")" "- Money is integer cents (#61,#62)"

echo "Parallel breakers file one check task per rule (task 580)"
cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$J/docs/tasks/.TEMPLATE-task.md"
nt() { (cd "$J" && bash docs/sprintbias/scripts/create-task.sh "$@" </dev/null 2>&1); }
count_rule() { awk 'FNR == 1' "$J"/docs/tasks/{backlog,next,doing,blocked,review}/*.md 2>/dev/null | grep -ciF "Write the check for rule: $1" || true; }
# Eight breakers file the same rule at once (as polish --break plan:N runs them).
for i in 1 2 3 4 5 6 7 8; do nt "Write the check for rule: Logs stay clean" >"$TMP/nt.$i" & done
wait
eq "eight parallel newtasks, one rule: one open task" "$(count_rule "Logs stay clean")" 1
has "a later filer is told which task is open" "$(cat "$TMP"/nt.*)" "Already open: docs/tasks/backlog/"
# The same rule in other words: case, a longer or shorter wording, quotes.
out="$(nt 'write the check for rule: "logs stay clean"')"
has "case and quotes: points at the open task" "$out" "Already open:"
out="$(nt "Write the check for rule: Edge cases: Logs stay clean")"
has "a wording that holds the rule: points at the open task" "$out" "Already open:"
eq "still one open task for the rule" "$(count_rule "Logs stay clean")" 1
# Breaker (#587): the breaker's short form of a rule drops words the open
# task's title keeps ("read the same data" vs "read or write the same data");
# its words in order still name the same rule. Two shared words are too few.
nt "Write the check for rule: Edge cases: neighbors that read or write the same data" >/dev/null
out="$(nt "Write the check for rule: Edge cases: neighbors that read the same data")"
has "a shorter wording, same words in order: points at the open task" "$out" "Already open:"
out="$(nt "Write the check for rule: Logs clean")"
has "two words in order are not the same rule" "$out" "Created task:"
for f in "$J"/docs/tasks/backlog/*.md; do head -1 "$f" | grep -qx '# Task [0-9]*: Write the check for rule: Edge cases: neighbors that read the same data' && rm -f "$f"; done
printf '# Task 65: c\n\n## Completed\n\n### Rules checked\n- Edge cases: neighbors that read the same data — fail, fixed (c.sh:1)\n' > "$J/docs/tasks/done/65-c.md"
if grep -qF "neighbors that read the same data" <<<"$(jlib sprintbias_judged_fails "$NOW")"; then
  bad "an open check task in longer words hides the short form"; else ok "an open check task in longer words hides the short form"; fi
rm -f "$J/docs/tasks/done/65-c.md"
# A different rule files its own task; a plain task is never folded.
out="$(nt "Write the check for rule: Ids are UUIDs")"
has "a different rule files its own task" "$out" "Created task:"
out="$(nt "Logs stay clean")"
has "a plain task title is never folded" "$out" "Created task:"
# A done check task is not open: the rule files again.
for f in "$J"/docs/tasks/backlog/*-write-the-check-for-rule-logs-stay-clean.md; do mv "$f" "$J/docs/tasks/done/"; done
out="$(nt "Write the check for rule: Logs stay clean")"
has "a done check task: the rule files again" "$out" "Created task:"
# Fix #581: the FIRST filing in other case still holds the rule's one task.
out="$(nt "WRITE THE CHECK FOR RULE: Docs build clean")"
has "an uppercase first filing creates the task (#581)" "$out" "Created task:"
out="$(nt "Write the check for rule: docs build clean")"
has "a later filing points at the uppercase task (#581)" "$out" "Already open:"
out="$(nt "  write the check for rule:   Docs build clean")"
has "leading and extra spaces point at it too (#581)" "$out" "Already open:"
eq "one open task for the uppercase-filed rule (#581)" "$(count_rule "Docs build clean")" 1
ids="$(ls "$J"/docs/tasks/*/ | grep -oE '^[0-9]+' | sort -n | uniq -d)"
eq "no two task files share an id" "$ids" ""

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
