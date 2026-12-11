#!/usr/bin/env bash
# Test: polish picks its scopes (task 668). Bare polish takes each plan that
# reads review and is not polished on this code, then the landed tasks in no
# plan that carry no **Polished** line; plan:N waits until every member has
# landed; a task that has not landed is refused; a clean pass stamps the plan
# and a second bare polish skips it; --safe changes no file but the reports.
# A stub CLI plays each lane — no real AI provider.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
while IFS= read -r v; do unset "$v"; done < <(compgen -e | grep '^SPRINTBIAS_' || true)
export NO_COLOR=1
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (missing: $3)"; printf '%s\n' "$2" | tail -15 | sed 's/^/      /' ;; esac; }
nothas() { case "$2" in *"$3"*) bad "$1" ;; *) ok "$1" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1 (found: $3)" ;; *) ok "$1" ;; esac; }

# The lane stub: logs the task files it was given, writes a clean report.
cat > "$TMP/stub" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
rep="$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)"
printf '%s\n' "$prompt" | sed -n 's|^  docs/tasks/[a-z]*/\([0-9]*\)-.*|lane \1|p' >> "$LANES"
case "$prompt" in *"Change no file except the report"*) echo safe >> "$LANES" ;; esac
[ -n "$rep" ] && echo "cases: 1" > "$rep"
. "$STUB_LIB" --stub; stub_end
STUB
chmod +x "$TMP/stub"
export LANES="$TMP/lanes"

B="$TMP/b"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tmp"
cp -R "$ROOT/docs/sprintbias" "$B/docs/"; cp "$ROOT/sprint.sh" "$B/"
rm -f "$B/docs/sprintbias.local.conf"
printf 'BREAK=off\n' >> "$B/docs/sprintbias.conf"
# mk ID FOLDER PLAN [noproof]
mk() {
  {
    printf '# Task %s: Thing %s\n\n**Plan**: %s\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Completed\n\n### Files changed\n- src/a%s.sh\n' "$1" "$1" "$3" "$1"
    [ -n "${4:-}" ] || printf '\n**Proof**: 2026-11-27 · true · pass\n'
  } > "$B/docs/tasks/$2/$1-thing-$1.md"
}
mk 11 review 1; mk 12 review 1
mk 21 review 2; mk 22 doing 2
mk 31 review none; mk 32 review none noproof; mk 33 next none
printf '# Plan 1: One\n\n**Status:** STARTED\n\n## Member tasks\n\n- #11 — a\n- #12 — b\n' > "$B/docs/plans/1-one.md"
printf '# Plan 2: Two\n\n**Status:** STARTED\n\n## Member tasks\n\n- #21 — a\n- #22 — b\n' > "$B/docs/plans/2-two.md"
(cd "$B" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
polish() { : > "$LANES"; (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/stub" SPRINTBIAS_RETRIES=0 \
  bash docs/sprintbias/scripts/polish.sh "$@" </dev/null 2>&1) || true; }

echo "=== test-polish-routing.sh (polish picks its scopes) ==="

echo "Test 1: bare polish — the landed plan and the landed task in no plan"
out="$(polish)"
has   "plan 1 (every member landed) is polished" "$out" "Polish plan 1: 2 task(s)"
hasnt "plan 2 (a member in doing/) waits" "$out" "Polish plan 2"
has   "the landed task in no plan is polished" "$out" "Polish the tasks in no plan: 1 task(s)"
lanes="$(sort -u "$LANES" | tr '\n' ' ')"
case "$lanes" in *"lane 32"*|*"lane 33"*) bad "an unproven or unlanded task got a lane ($lanes)" ;; *) ok "no lane for an unproven or unlanded task" ;; esac
[ -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "plan 1 is stamped green" || bad "plan 1 is stamped green"
has   "the task records its pass" "$(cat "$B/docs/tasks/review/31-thing-31.md")" "**Polished**: "

echo "Test 2: a second bare polish skips what it already polished"
out="$(polish)"
has   "nothing left to polish" "$out" "Nothing to polish"

echo "Test 3: plan:N waits for its members; a task not landed is refused"
out="$(polish plan 2)"
has   "plan 2 reads open work" "$out" "polish runs once every member is in review"
out="$(polish 33)"
has   "a task in next/ is refused" "$out" "is not in review"

echo "Test 4: --safe tells the lane to change nothing"
out="$(polish plan:1 --safe)"
has   "--safe is said" "$out" "--safe: report, change nothing"
has   "the lane prompt is the report-only one" "$(cat "$LANES")" "safe"

echo "Test 5: a reverted fix restores from polish's own copy (no git stash, show or cat-file)"
lib="$ROOT/docs/sprintbias/scripts/polish-lib.sh"
for w in 'git stash' 'git show' 'git cat-file' 'git diff on'; do
  grep -q "$w" "$lib" && bad "polish-lib.sh still uses '$w'" || ok "polish-lib.sh has no '$w'"
done
has "the lane prompt says read them" "$(cat "$lib")" "one change: read them."
R="$TMP/r"; mkdir -p "$R/src" "$R/docs/tasks" "$R/docs/tmp"
printf 'tracked\n' > "$R/src/t.sh"; printf 'gone\n' > "$R/src/del.sh"; printf 'sp\n' > "$R/src/a b.sh"
printf 'ign/\n' > "$R/.gitignore"; mkdir -p "$R/ign"; printf 'i\n' > "$R/ign/x"
(cd "$R" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
printf 'untracked\n' > "$R/src/u.sh"; printf 'task\n' > "$R/docs/tasks/1.md"
printf 'outside\n' > "$TMP/outside.txt"
out="$(cd "$R" && source "$lib" && fp0=$(sprintbias_tree_fingerprint "" code) && SB_POLISH_SNAP="$(mktemp -d)" && _sb_polish_snapshot "$SB_POLISH_SNAP" \
  && printf 'x\n' >> src/t.sh && printf 'x\n' >> src/u.sh && printf 'x\n' >> "src/a b.sh" && rm src/del.sh \
  && printf 'new\n' > src/new.sh && printf 'x\n' >> ign/x && printf 'x\n' >> docs/tasks/1.md && printf 'x\n' >> ../outside.txt \
  && fp1=$(sprintbias_tree_fingerprint "" code) && { [ "$fp0" != "$fp1" ] && echo "STALE-OK"; } \
  && for f in src/t.sh src/u.sh "src/a b.sh" src/del.sh src/new.sh ign/x docs/tasks/1.md ../outside.txt "$TMP/outside.txt" ""; do _sb_polish_restore "$f"; done \
  && [ "$fp0" = "$(sprintbias_tree_fingerprint "" code)" ] && echo "FRESH-OK"; rm -rf "$SB_POLISH_SNAP")"
has   "a code change makes the fingerprint stale" "$out" "STALE-OK"
has   "after the revert the fingerprint matches again" "$out" "FRESH-OK"
[ "$(cat "$R/src/t.sh")" = tracked ] && ok "a tracked file is byte-identical" || bad "a tracked file is byte-identical"
[ "$(cat "$R/src/u.sh")" = untracked ] && ok "an untracked file is byte-identical" || bad "an untracked file is byte-identical"
[ "$(cat "$R/src/a b.sh")" = sp ] && ok "a path with a space is restored" || bad "a path with a space is restored"
[ "$(cat "$R/src/del.sh" 2>/dev/null)" = gone ] && ok "a file the fix deleted comes back" || bad "a file the fix deleted comes back"
[ ! -e "$R/src/new.sh" ] && ok "a file the fix added is removed" || bad "a file the fix added is removed"
[ "$(cat "$R/ign/x")" = "$(printf 'i\nx')" ] && ok "an ignored file is left alone" || bad "an ignored file is left alone"
[ "$(cat "$R/docs/tasks/1.md")" = "$(printf 'task\nx')" ] && ok "a task file is left alone" || bad "a task file is left alone"
[ "$(cat "$TMP/outside.txt")" = "$(printf 'outside\nx')" ] && ok "a ../ or /abs path is left alone" || bad "a ../ or /abs path is left alone"
E="$TMP/e"; mkdir -p "$E"; (cd "$E" && git init -q)
out="$(cd "$E" && source "$lib" && SB_POLISH_SNAP="$(mktemp -d)" && _sb_polish_snapshot "$SB_POLISH_SNAP" \
  && [ -z "$(ls -A "$SB_POLISH_SNAP")" ] && printf 'n\n' > n.sh && _sb_polish_restore n.sh && echo "EMPTY-OK"; rm -rf "$SB_POLISH_SNAP")"
has   "an empty project snapshots nothing and still reverts" "$out" "EMPTY-OK"
[ ! -e "$E/n.sh" ] && ok "the empty project's new file is removed" || bad "the empty project's new file is removed"

echo "Test 6: restore breaks (./ paths, dash names, executable bit, a missing or partial copy)"
B="$TMP/b"; mkdir -p "$B/src" "$B/docs/tasks"
printf 'x\n' > "$B/src/x.sh"; chmod +x "$B/src/x.sh"; printf 'd\n' > "$B/-d.sh"; printf 'g\n' > "$B/src/g[1].sh"
printf 's\n' > "$B/docs/sprintbias.state"; printf 't\n' > "$B/docs/tasks/1.md"
(cd "$B" && git init -q && git add -A)
out="$(cd "$B" && source "$lib" && SB_POLISH_SNAP="$(mktemp -d)" && _sb_polish_snapshot "$SB_POLISH_SNAP" 2>&1 && echo "SNAP-OK"
  fp0=$(sprintbias_tree_fingerprint "" code)
  chmod -x src/x.sh; printf 'X\n' >> ./-d.sh; printf 'X\n' >> "src/g[1].sh"; printf 'n\n' > "src/n[1].sh"
  for f in ./src/x.sh -d.sh "src/g[1].sh" "src/n[1].sh" ./docs/tasks/1.md ././docs/sprintbias.state src/./x.sh; do _sb_polish_restore "$f" 2>&1; done
  [ "$fp0" = "$(sprintbias_tree_fingerprint "" code)" ] && echo "FRESH-OK"
  rm -rf "$SB_POLISH_SNAP"; SB_POLISH_SNAP=""; _sb_polish_restore src/x.sh
  SB_POLISH_SNAP="$(mktemp -d)"; SB_POLISH_SNAP_OK=0; _sb_polish_restore -d.sh; rm -rf "$SB_POLISH_SNAP")"
has   "a dash-led name is copied" "$out" "SNAP-OK"
nothas "no tool reads a dash-led name as a flag" "$out" "illegal option"
[ -x "$B/src/x.sh" ] && ok "a dropped executable bit is restored" || bad "a dropped executable bit is restored"
[ "$(cat "$B/-d.sh")" = d ] && ok "a dash-led file is restored" || bad "a dash-led file is restored"
[ "$(cat "$B/src/g[1].sh")" = g ] && ok "a glob-character path is restored" || bad "a glob-character path is restored"
[ ! -e "$B/src/n[1].sh" ] && ok "an added glob-character path is removed" || bad "an added glob-character path is removed"
[ -f "$B/docs/tasks/1.md" ] && ok "a ./docs/tasks path is left alone" || bad "a ./docs/tasks path is left alone"
[ -f "$B/docs/sprintbias.state" ] && ok "a ././ id-counter path is left alone" || bad "a ././ id-counter path is left alone"
has   "after the revert the fingerprint matches again" "$out" "FRESH-OK"
[ -f "$B/src/x.sh" ] && ok "with no snapshot folder nothing is removed" || bad "with no snapshot folder nothing is removed"
[ -f "$B/-d.sh" ] && ok "a partial snapshot removes nothing" || bad "a partial snapshot removes nothing"

# Polish lane 4 (plan 49): a doubled slash or (on a case-insensitive disk) a
# case variant names a work item or the id counter past the guard; the
# restore removes a file only when the code list names it byte for byte.
C="$TMP/c"; mkdir -p "$C/src" "$C/docs/tasks/review"
printf 'a\n' > "$C/src/t.sh"; printf 't\n' > "$C/docs/tasks/review/1.md"; printf '3\n' > "$C/docs/sprintbias.state"
(cd "$C" && git init -q && git add -A)
out="$(cd "$C" && source "$lib" && SB_POLISH_SNAP="$(mktemp -d)" && _sb_polish_snapshot "$SB_POLISH_SNAP" \
  && for f in docs//tasks/review/1.md "docs/tasks//review/1.md" Docs/sprintbias.state DOCS/TASKS/review/1.md "src//t.sh"; do _sb_polish_restore "$f"; done
  printf 'n\n' > src/new.sh; _sb_polish_restore "src//new.sh"; rm -rf "$SB_POLISH_SNAP")"
[ -f "$C/docs/tasks/review/1.md" ] && ok "a docs//tasks path is left alone" || bad "a docs//tasks path is left alone"
[ -f "$C/docs/sprintbias.state" ] && ok "a case-variant id-counter path is left alone" || bad "a case-variant id-counter path is left alone"
[ -f "$C/src/t.sh" ] && ok "a src//t.sh path keeps the file" || bad "a src//t.sh path keeps the file"
[ ! -e "$C/src/new.sh" ] && ok "an added file named with a doubled slash is removed" || bad "an added file named with a doubled slash is removed"

# Task 780: plan 46's close reran a really broken suite twice in full before
# any fix. The suite runs once; each script its log names reruns once, alone.
echo "Test 7: a failing suite reruns only its failed scripts, once each"
S="$TMP/s"; mkdir -p "$S/docs/tests" "$S/docs/bugs" "$S/docs/tmp" "$S/t"
cp -R "$ROOT/docs/sprintbias" "$S/docs/"; rm -f "$S/docs/sprintbias.local.conf"; cp "$ROOT/docs/bugs/.TEMPLATE-bug.md" "$S/docs/bugs/"
printf 'TEST_SUITE=bash t/suite.sh\nPROOF_RERUNS=2\n' > "$S/docs/sprintbias.conf"
printf 'echo suite >> runs\nfor n in $SUITE_NAMES; do case $n in slow.sh) echo "  ▸ script FAIL ($n) timed out after 400s · 400s" ;; *) echo "  ▸ script FAIL ($n) exit=1" ;; esac; done\necho "FAIL: boom in the suite"\nexit 1\n' > "$S/t/suite.sh"
printf 'echo slow.sh >> runs\nexit 0\n' > "$S/docs/tests/slow.sh"
printf 'echo real.sh >> runs\necho "FAIL: real breaks"\nexit 1\n' > "$S/docs/tests/real.sh"
printf 'echo flaky.sh >> runs\nexit 0\n' > "$S/docs/tests/flaky.sh"
(cd "$S" && git init -q)
# suite NAMES — run _sb_polish_suite; print its output, the runs, then RC/TESTS/FAIL.
suite() { (cd "$S" && : > runs && export SUITE_NAMES="$1" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/polish-lib.sh \
  && _sb_polish_suite docs/tmp/polish-suite.log && printf 'RUNS=%s\nRC=%s\nTESTS=%s\nFAIL<<\n%s\n' \
  "$(tr '\n' ' ' < runs)" "$SB_SUITE_RC" "$SB_SUITE_TESTS" "$SB_SUITE_FAIL") 2>&1; }
flakybugs() { grep -l '^# Bug .*Flaky test: bash docs/tests/flaky.sh (polish)' "$S"/docs/bugs/*.md 2>/dev/null | wc -l | tr -d ' '; }
out="$(suite real.sh)"
has   "all real: one suite run, one rerun of the script" "$out" "RUNS=suite real.sh "
has   "all real: the suite reads red" "$out" "✗ Suite red"
has   "all real: the fix Tests name the script" "$out" "TESTS=docs/tests/real.sh"
has   "all real: the failing output is the rerun's" "$out" "script FAIL (real.sh) again alone: bash docs/tests/real.sh"
[ "$(flakybugs)" = 0 ] && ok "all real: no flaky bug" || bad "all real: no flaky bug"
out="$(suite flaky.sh)"
has   "all flaky: one suite run, one rerun of the script" "$out" "RUNS=suite flaky.sh "
has   "all flaky: the suite counts green" "$out" "RC=0"
has   "all flaky: it says so" "$out" "Suite green (every failed script passed alone)"
[ "$(flakybugs)" = 1 ] && ok "all flaky: one flaky bug, with the script's command" || bad "all flaky: one flaky bug ($(flakybugs))"
out="$(suite "flaky.sh real.sh")"
has   "mixed: one suite run, each script rerun once" "$out" "RUNS=suite flaky.sh real.sh "
has   "mixed: the suite reads red" "$out" "RC=1"
has   "mixed: the fix Tests carry only the real failure" "$out" "TESTS=docs/tests/real.sh
"
hasnt "mixed: the failing output leaves the flaky script out" "${out#*FAIL<<}" "flaky.sh"
[ "$(flakybugs)" = 1 ] && ok "mixed: the flaky script's one bug gets a note, not a second bug" || bad "mixed: one flaky bug ($(flakybugs))"
out="$(suite "")"
has   "unnamed: one suite run, no rerun" "$out" $'RUNS=suite \n'
has   "unnamed: the suite reads red" "$out" "RC=1"
has   "unnamed: the suite's own output goes to the fix" "$out" "boom in the suite"
hasnt "unnamed: nothing reruns" "$out" "rerun alone"

echo "Test 8: the suite after the lanes follows the same rules; the filed task's Tests are the real failures"
B="$TMP/b8"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tmp" "$B/docs/bugs" "$B/src" "$B/t" "$B/docs/tests"
cp -R "$ROOT/docs/sprintbias" "$B/docs/"; cp "$ROOT/sprint.sh" "$B/"; rm -f "$B/docs/sprintbias.local.conf"
cp "$S/t/suite.sh" "$B/t/"; cp "$ROOT/docs/bugs/.TEMPLATE-bug.md" "$B/docs/bugs/"; cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"; cp "$S/docs/tests/"*.sh "$B/docs/tests/"
printf 'BREAK=off\nTEST_SUITE=bash t/suite.sh\n' > "$B/docs/sprintbias.conf"
printf 'a\n' > "$B/src/a11.sh"
mk 11 review 1
printf '# Plan 1: One\n\n**Status:** STARTED\n\n## Member tasks\n\n- #11 — a\n' > "$B/docs/plans/1-one.md"
(cd "$B" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
# The lane changes code, so the suite runs again after it.
cat > "$TMP/stub8" <<'STUB'
#!/usr/bin/env bash
printf 'x\n' >> src/a11.sh
exec "$STUB_BASE" "$@"
STUB
chmod +x "$TMP/stub8"
: > "$B/runs"
out="$(cd "$B" && SUITE_NAMES="flaky.sh real.sh" STUB_BASE="$TMP/stub" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/stub8" SPRINTBIAS_RETRIES=0 \
  bash docs/sprintbias/scripts/polish.sh plan:1 --safe </dev/null 2>&1 || true)"
runs="$(tr '\n' ' ' < "$B/runs")"
[ "$runs" = "suite flaky.sh real.sh suite flaky.sh real.sh " ] && ok "two suite runs, each with one rerun per failed script" || bad "two suite runs, each with one rerun per failed script ($runs)"
fix="$(grep -l 'full suite fails after polish' "$B"/docs/tasks/*/*.md 2>/dev/null | head -1 || true)"
if [ -n "$fix" ]; then
  ok "the suite failure is filed"
  has   "the filed Tests carry only the real failure" "$(grep -m1 '^\*\*Tests\*\*' "$fix")" "**Tests**: docs/tests/real.sh"
  hasnt "the filed text leaves the flaky script out" "$(cat "$fix")" "flaky.sh"
else bad "the suite failure is filed"; printf '%s\n' "$out" | tail -20 | sed 's/^/      /'; fi

echo ""
echo "Test 9: run-all.sh's own lines name each failed script once, and the help pages agree on the rerun rule"
# guards: a real run-all.sh log (batch FAIL, alone FAIL, time-out) feeds the rerun list; help proof once promised PROOF_RERUNS for polish's suite after #780 changed it.
R="$TMP/r9"; mkdir -p "$R/docs/tests"; : > "$R/docs/tests/test-a.sh"; : > "$R/docs/tests/test-b.sh"
printf '  ▸ script FAIL (test-a.sh) exit=1 · 3s\n  ▸ script FAIL (test-b.sh) timed out after 400s · 400s\n  ▸ script FAIL alone (test-a.sh) exit=1 · 2s\n' > "$R/suite.log"
got="$(cd "$R" && bash -c '. "$1/docs/sprintbias/lib.sh" >/dev/null 2>&1; . "$1/docs/sprintbias/scripts/polish-lib.sh" >/dev/null 2>&1; sprintbias_failing_tests "" suite.log' _ "$ROOT" 2>/dev/null || true)"
[ "$got" = "docs/tests/test-a.sh, docs/tests/test-b.sh" ] && ok "run-all lines: each failed script once, time-out included" || bad "run-all lines: each failed script once, time-out included ($got)"
# guards: help proof said polish's suite has "no reruns of its own", while Test 7 shows another suite's failed script rerunning once alone.
has   "help proof: polish's suite reruns each failed script once at most" "$(tr '\n' ' ' < "$ROOT/docs/sprintbias/help/proof.md" | tr -s ' ')" "reruns each failed script once at most"
hasnt "help proof: no promise that polish never reruns" "$(tr '\n' ' ' < "$ROOT/docs/sprintbias/help/proof.md" | tr -s ' ')" "no reruns of its own"
has   "default.conf: PROOF_RERUNS comment says polish reruns once at most" "$(cat "$ROOT/docs/sprintbias/default.conf")" "Polish's full suite reruns each failed script once at most."
hasnt "help proof: the #780 rerun rule is gone" "$(tr '\n' ' ' < "$ROOT/docs/sprintbias/help/proof.md" | tr -s ' ')" "reruns only its failed scripts"
hasnt "help proof: polish's suite is not on PROOF_RERUNS" "$(cat "$ROOT/docs/sprintbias/help/proof.md")" "in polish follows the same"

echo ""
echo "Test 10: polish follows run-all.sh's own verdict and a time-out stays red"
# guards (task 789): polish reran every failed script after run-all had already
# retried it, and filed time-outs as flaky; bugs 15-20 came from one loaded run.
# A real copy of run-all.sh runs a sandbox suite; each script logs its runs.
W="$TMP/w"; mkdir -p "$W/docs/tests" "$W/docs/bugs" "$W/docs/tmp"
cp -R "$ROOT/docs/sprintbias" "$W/docs/"; rm -f "$W/docs/sprintbias.local.conf"
cp "$ROOT/docs/tests/run-all.sh" "$W/docs/tests/"; cp "$ROOT/docs/bugs/.TEMPLATE-bug.md" "$W/docs/bugs/"
printf 'TEST_SUITE=bash docs/tests/run-all.sh\n' > "$W/docs/sprintbias.conf"
(cd "$W" && git init -q)
# rs NAME BODY — a suite script that logs each run, then runs BODY.
rs() { printf '#!/usr/bin/env bash\necho %s >> "$(dirname "$0")/../../runs"\n%s\n' "$1" "$2" > "$W/docs/tests/test-$1.sh"; }
# ra NAME… — only these scripts in the suite; a fresh run log, flaky marker and bug list.
ra() {
  rm -f "$W"/docs/tests/test-*.sh "$W"/docs/bugs/[0-9]*.md "$W/.seen"; : > "$W/runs"
  for n in "$@"; do case "$n" in
    ok)    rs ok 'exit 0' ;;
    real)  rs real 'echo "FAIL: real breaks"; exit 1' ;;
    flaky) rs flaky 'm="$(dirname "$0")/../../.seen"; [ -f "$m" ] && exit 0; : > "$m"; echo "FAIL: lost a race"; exit 3' ;;
    slow)  rs slow 'sleep 6; exit 0' ;;
  esac; done
}
rasuite() { (cd "$W" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/polish-lib.sh \
  && _sb_polish_suite docs/tmp/polish-suite.log && printf 'RUNS=%s\nRC=%s\nTESTS=%s\nFAIL<<\n%s\n' \
  "$(sort < runs | tr '\n' ' ')" "$SB_SUITE_RC" "$SB_SUITE_TESTS" "$SB_SUITE_FAIL") 2>&1; }
rabugs() { grep -l "^# Bug .*Flaky test: bash docs/tests/test-$1.sh (polish)" "$W"/docs/bugs/*.md 2>/dev/null | wc -l | tr -d ' '; }
ra real flaky ok; out="$(rasuite)"
has   "Failed and Flaky: polish adds no run to run-all's own (each failed script ran twice)" "$out" "RUNS=flaky flaky ok real real "
hasnt "Failed and Flaky: polish starts no rerun" "$out" "rerun alone"
has   "Failed and Flaky: the suite reads red" "$out" "✗ Suite red"
has   "Failed and Flaky: the fix Tests name only the Failed script" "$out" "TESTS=docs/tests/test-real.sh
"
has   "Failed and Flaky: the fix gets run-all's Failed list" "$out" "rerun: bash docs/tests/test-real.sh"
hasnt "Failed and Flaky: the fix leaves the flaky script out" "${out#*FAIL<<}" "test-flaky.sh"
[ "$(rabugs flaky)" = 1 ] && ok "Failed and Flaky: one flaky bug for the Flaky script" || bad "Failed and Flaky: one flaky bug ($(rabugs flaky))"
bug="$(grep -l 'Flaky test: bash docs/tests/test-flaky.sh' "$W"/docs/bugs/*.md 2>/dev/null | head -1 || true)"
has   "the flaky bug quotes the script's own block" "$(cat "${bug:-/dev/null}")" "FAIL: lost a race"
has   "the flaky bug carries the script's own exit code" "$(cat "${bug:-/dev/null}")" "exited 3"
hasnt "the flaky bug leaves the other script's output out" "$(cat "${bug:-/dev/null}")" "real breaks"
ra flaky ok; out="$(rasuite)"
has   "Flaky only: the suite counts green" "$out" "RC=0"
has   "Flaky only: it says nothing is under Failed" "$out" "nothing under Failed"
has   "Flaky only: no polish rerun" "$out" "RUNS=flaky flaky ok "
[ "$(rabugs flaky)" = 1 ] && ok "Flaky only: the flaky bug is filed" || bad "Flaky only: the flaky bug is filed ($(rabugs flaky))"
ra ok; out="$(rasuite)"
has   "all green: the suite counts green" "$out" "RC=0"
[ -z "$(ls "$W"/docs/bugs/[0-9]*.md 2>/dev/null)" ] && ok "all green: no bug" || bad "all green: no bug"
ra slow ok; out="$(RUN_ALL_TIMEOUT=2 rasuite)"
has   "time-out: the suite reads red" "$out" "✗ Suite red"
has   "time-out: the fix Tests name the timed-out script" "$out" "TESTS=docs/tests/test-slow.sh"
has   "time-out: it ran once, with no rerun" "$out" "RUNS=ok slow "
has   "time-out: the fix sees it timed out" "${out#*FAIL<<}" "test-slow.sh (timed out)"
[ "$(rabugs slow)" = 0 ] && ok "time-out: no flaky bug" || bad "time-out: no flaky bug"
ra flaky real; out="$(RUN_ALL_RETRY_MAX=1 rasuite)"
has   "past RUN_ALL_RETRY_MAX: each script ran once" "$out" "RUNS=flaky real "
has   "past RUN_ALL_RETRY_MAX: every failure goes to the fix" "$out" "TESTS=docs/tests/test-flaky.sh, docs/tests/test-real.sh"
[ "$(rabugs flaky)" = 0 ] && ok "past RUN_ALL_RETRY_MAX: no flaky bug" || bad "past RUN_ALL_RETRY_MAX: no flaky bug"
# A custom suite keeps the rerun-once rule, and its time-out goes straight to the fix.
out="$(suite "slow.sh flaky.sh")"
has   "custom suite: the flaky script still reruns once" "$out" "RUNS=suite flaky.sh "
has   "custom suite: the timed-out script goes to the fix" "$out" "TESTS=docs/tests/slow.sh"
has   "custom suite: the time-out says no rerun" "$out" "timed out after 400s · 400s (no rerun)"
[ -z "$(grep -l 'Flaky test: bash docs/tests/slow.sh' "$S"/docs/bugs/*.md 2>/dev/null)" ] && ok "custom suite: no flaky bug for the time-out" || bad "custom suite: no flaky bug for the time-out"
ra flaky ok; sed -i.bak 's/\.seen"/.seen2"/; s/lost a race/lost a second race/; s/exit 3/exit 6/' "$W/docs/tests/test-flaky.sh"
mv "$W/docs/tests/test-flaky.sh" "$W/docs/tests/test-flaky2.sh"; rm -f "$W/docs/tests/test-flaky.sh.bak"; rs flaky 'm="$(dirname "$0")/../../.seen"; [ -f "$m" ] && exit 0; : > "$m"; echo "FAIL: lost a race"; exit 3'
out="$(rasuite)"
has   "run-all, two Flaky: the suite counts green" "$out" "RC=0"
[ "$(rabugs flaky)$(rabugs flaky2)" = 00 ] && ok "run-all, two Flaky: no per-script bug" || bad "run-all, two Flaky: no per-script bug ($(rabugs flaky)$(rabugs flaky2))"
has   "run-all, two Flaky: one grouped bug" "$(head -1 "$W"/docs/bugs/[0-9]*.md 2>/dev/null)" "Flaky suite run: 2 scripts failed together and passed alone (polish)"

echo ""
echo "Test 11: a flaky bug quotes only its own script, and one loaded run files one bug"
# guards (task 790): bugs 15-20 each pasted the whole suite's tail and the
# suite's exit code, and a run where several scripts flaked filed one bug each.
B11="$S/docs/bugs"
printf 'TEST_SUITE=bash t/blocks.sh\n' > "$S/docs/sprintbias.conf"
printf 'echo suite >> runs\nfor n in $SUITE_NAMES; do echo "── docs/tests/$n ──"; echo "FAIL: $n lost a race"; case $n in flaky.sh) echo "  ▸ script FAIL ($n) exit=5 · 1s" ;; *) echo "  ▸ script FAIL ($n) exit=7 · 1s" ;; esac; echo; done\nexit 1\n' > "$S/t/blocks.sh"
printf 'echo flaky2.sh >> runs\nexit 0\n' > "$S/docs/tests/flaky2.sh"
rm -f "$B11"/[0-9]*.md
out="$(suite "flaky.sh real.sh")"
bug="$(grep -l 'Flaky test: bash docs/tests/flaky.sh (polish)' "$B11"/[0-9]*.md 2>/dev/null | head -1 || true)"
has   "one flaky script: its own bug" "$(head -1 "${bug:-/dev/null}")" "Flaky test: bash docs/tests/flaky.sh (polish)"
has   "one flaky script: the bug quotes its own block" "$(cat "${bug:-/dev/null}")" "FAIL: flaky.sh lost a race"
hasnt "one flaky script: the other script's block stays out" "$(cat "${bug:-/dev/null}")" "real.sh"
has   "one flaky script: its own exit code, not the suite's" "$(cat "${bug:-/dev/null}")" "The failing run exited 5."
grep -qE '^- [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2} · polish · 1 of 2 runs failed · 2 scripts failed in the run$' "${bug:-/dev/null}" \
  && ok "one flaky script: the note carries the time and the run's failed count" || bad "one flaky script: timed note with count ($(grep '^- ' "${bug:-/dev/null}"))"
rm -f "$B11"/[0-9]*.md
out="$(suite "flaky.sh flaky2.sh real.sh")"
has   "loaded run: still red for the real script" "$out" "TESTS=docs/tests/real.sh"
[ -z "$(grep -l 'Flaky test:' "$B11"/[0-9]*.md 2>/dev/null)" ] && ok "loaded run: no per-script bugs" || bad "loaded run: no per-script bugs"
grp="$(grep -l '^# Bug .*Flaky suite run:' "$B11"/[0-9]*.md 2>/dev/null || true)"
[ "$(printf '%s' "$grp" | grep -c .)" = 1 ] && ok "loaded run: one grouped bug" || bad "loaded run: one grouped bug ($grp)"
has   "loaded run: the title counts the flaky scripts" "$(head -1 "${grp:-/dev/null}")" "Flaky suite run: 2 scripts failed together and passed alone (polish)"
has   "loaded run: lists each script, its exit and first failing line" "$(cat "${grp:-/dev/null}")" '- `bash docs/tests/flaky.sh` · exited 5 · FAIL: flaky.sh lost a race'
has   "loaded run: lists the second script" "$(cat "${grp:-/dev/null}")" '- `bash docs/tests/flaky2.sh` · exited 7 · FAIL: flaky2.sh lost a race'
hasnt "loaded run: the real script stays out" "$(cat "${grp:-/dev/null}")" "real.sh"
out="$(suite "flaky.sh flaky2.sh")"
[ "$(ls "$B11"/[0-9]*.md | wc -l | tr -d ' ')" = 1 ] && ok "a later loaded run: no second bug" || bad "a later loaded run: no second bug ($(ls "$B11"/[0-9]*.md))"
[ "$(grep -cE '^- [0-9-]{10} [0-9]{2}:[0-9]{2} · polish · 1 of 2 runs failed · [23] scripts failed in the run · bash docs/tests/flaky.sh, bash docs/tests/flaky2.sh$' "${grp:-/dev/null}")" = 2 ] \
  && ok "a later loaded run: a second timed note with its count and scripts" || bad "a later loaded run: two timed notes ($(grep '^- ' "${grp:-/dev/null}"))"
has   "a later loaded run: the note counts this run's failures" "$(cat "${grp:-/dev/null}")" "· 2 scripts failed in the run · bash"
# A custom suite with no block headers keeps the whole log's failure lines.
rm -f "$B11"/[0-9]*.md
printf 'TEST_SUITE=bash t/suite.sh\n' > "$S/docs/sprintbias.conf"
out="$(suite flaky.sh)"
has   "no headers: the bug quotes the whole log's failure lines" "$(cat "$B11"/[0-9]*.md 2>/dev/null)" "FAIL: boom in the suite"
has   "no headers: the suite's exit code" "$(cat "$B11"/[0-9]*.md 2>/dev/null)" "The failing run exited 1."
has   "help polish: a loaded run files one bug" "$(tr '\n' ' ' < "$ROOT/docs/sprintbias/help/polish.md" | tr -s ' ')" "several scripts flaky in one run file one bug"

echo ""
echo "Test 12: every fan-out worker carries the no-nesting rule"
# guards (task 800): polish --break in emit mode launched one subagent per task
# with no no-nesting line (Grok nesting depth is one), and the chat chain and
# the dependency handoff spawned through sprintbias_subagent_spawn_phrase without it.
K="$TMP/k"
mkdir -p "$K/docs/tasks"/{backlog,next,doing,review,done,blocked} "$K/docs/plans" "$K/docs/tmp"
cp -R "$ROOT/docs/sprintbias" "$K/docs/"; cp "$ROOT/sprint.sh" "$K/"; rm -f "$K/docs/sprintbias.local.conf"
printf '# Task 41: Thing 41\n\n**Plan**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n**Proof**: 2026-12-07 · true · pass\n' > "$K/docs/tasks/review/41-thing-41.md"
(cd "$K" && git init -q)
brk() { (cd "$K" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$1" bash docs/sprintbias/scripts/polish.sh --break 41 </dev/null 2>&1) || true; }
nn() { (cd "$K" && SPRINTBIAS_PROVIDER="$1" bash -c '. docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_subagent_no_nest'); }
for t in claude-code grok-build; do
  out="$(brk "$t")"
  has "$t: the breaker fans out" "$out" "OWN fresh subagent"
  has "$t: the breaker worker carries the no-nesting rule" "$out" "$(nn "$t")"
done
out="$(brk generic)"
has   "one at a time: the breaker works the tasks itself" "$out" "one at a time"
hasnt "one at a time: no no-nesting line (nothing is spawned)" "$out" "You are a worker, not an orchestrator"
# The guard (task 808): each spawn site — a spawn helper call or a prose spawn
# phrase — has sprintbias_subagent_no_nest in the same prompt string (the
# outermost double-quoted string around it), so a second site in a file that
# already carries one no-nesting call fails on its own.
sites() { python3 - "$@" <<'PY'
import re, sys
SITE = re.compile(r'sprintbias_subagent_own_fresh|sprintbias_subagent_spawn_phrase|sprintbias_subagent_parallel_dispatch|subagent \(Agent tool\)|with subagents|FRESH subagent')
DEF = re.compile(r'^\s*sprintbias_subagent_\w+\(\)')
NEST = 'sprintbias_subagent_no_nest'

def strings(src):
    """Spans of outermost double-quoted strings; comments and heredocs dropped."""
    out, i, n = [], 0, len(src)
    stack = ['cmd']          # contexts: cmd, dq, sub (a $( inside dq)
    start = None; depth = []
    hd = []                  # pending heredoc delimiters
    blank = list(src)
    while i < n:
        c = src[i]; ctx = stack[-1]
        if ctx in ('cmd', 'sub'):
            if c == '\n' and hd and ctx == 'cmd':
                j = i + 1
                for d in hd:
                    while j < n:
                        e = src.find('\n', j); e = n if e < 0 else e
                        line = src[j:e]; 
                        for k in range(j, e): blank[k] = ' '
                        j = e + 1
                        if line.strip() == d: break
                hd = []; i = j; continue
            if c == '\\': i += 2; continue
            if c == '#' and (i == 0 or src[i-1] in ' \t\n;('):
                e = src.find('\n', i); e = n if e < 0 else e
                for k in range(i, e): blank[k] = ' '
                i = e; continue
            if c == "'":
                e = src.find("'", i + 1); i = (n if e < 0 else e) + 1; continue
            if src.startswith('<<', i) and ctx == 'cmd':
                m = re.match(r"<<-?\s*(['\"]?)(\w+)\1", src[i:])
                if m: hd.append(m.group(2)); i += m.end(); continue
            if c == '"':
                stack.append('dq')
                if len(stack) == 2: start = i
                i += 1; continue
            if ctx == 'sub':
                if src.startswith('$(', i): depth[-1] += 1; i += 2; continue
                if c == '(': depth[-1] += 1
                elif c == ')':
                    depth[-1] -= 1
                    if depth[-1] == 0: depth.pop(); stack.pop()
            i += 1; continue
        # dq
        if c == '\\': i += 2; continue
        if src.startswith('$(', i): stack.append('sub'); depth.append(1); i += 2; continue
        if c == '"':
            stack.pop()
            if len(stack) == 1: out.append((start, i + 1))
        i += 1
    return out, ''.join(blank)

for path in sys.argv[1:]:
    src = open(path).read()
    spans, clean = strings(src)
    for ln_no, line in enumerate(clean.split('\n'), 1):
        if DEF.match(line): continue
    off = 0
    lines = clean.split('\n')
    pos = 0
    for ln_no, line in enumerate(lines, 1):
        if not DEF.match(line):
            for m in SITE.finditer(line):
                at = pos + m.start()
                span = next(((a, b) for a, b in spans if a <= at < b), None)
                text = clean[span[0]:span[1]] if span else line
                print('%s:%d:%s:%d' % (path, ln_no, m.group(0), NEST in text))
        pos += len(line) + 1
PY
}
while IFS= read -r site; do
  case "$site" in
    *:1) ok "spawn site ${site%:*} carries the no-nesting rule" ;;
    *)   bad "spawn site ${site%:*} has no sprintbias_subagent_no_nest in its prompt string" ;;
  esac
done < <(cd "$ROOT" && sites docs/sprintbias/lib.sh docs/sprintbias/scripts/*.sh)
n="$(cd "$ROOT" && sites docs/sprintbias/lib.sh docs/sprintbias/scripts/*.sh | wc -l | tr -d ' ')"
[ "$n" -ge 8 ] && ok "the guard finds every spawn site ($n)" || bad "the guard found only $n spawn sites"
# A planted second site without the rule, in a file that already has one, fails.
cp "$ROOT/docs/sprintbias/scripts/chat.sh" "$TMP/planted.sh"
printf '%s\n' '_X="$(sprintbias_subagent_spawn_phrase "<x>" chain) and build it."' \
  '_Y="Split the work with subagents."' >> "$TMP/planted.sh"
out="$(sites "$TMP/planted.sh")"
has "planted spawn helper without the rule is caught" "$out" "sprintbias_subagent_spawn_phrase:0"
has "planted prose spawn without the rule is caught" "$out" "with subagents:0"
for f in docs/sprintbias/scripts/chat.sh docs/sprintbias/lib.sh; do
  line="$(grep -E 'sprintbias_subagent_spawn_phrase "' "$ROOT/$f" | grep -v '^#' || true)"
  has "chain handoff in $f: the subagent carries the no-nesting rule" "$line" '$(sprintbias_subagent_no_nest)'
  has "chain handoff in $f: the subagent runs chat as a worker" "$line" "SPRINTBIAS_WORKER=1 ./sprint.sh chat <"
  has "chain handoff in $f: the subagent reports the next id" "$line" "the next id it names"
  has "chain handoff in $f: the parent launches each next link" "$line" "Launch each reported id the same way"
done

echo ""
echo "Test 13: a spawned chain worker reports the next id back; the top level launches it"
# guards (task 808): the chat prompt a chain worker runs ended with "Launch a NEW
# subagent", and fast mode told every worker "Start a subagent" — a spawn that
# fails under Grok (nesting depth one).
printf '# Task 50: Fifty\n\n**Plan**: none\n**Depends on**: 51\n\n## Problem\n\nx\n\n## Done when (automated)\n\n- [ ] `true`\n' > "$K/docs/tasks/backlog/50-fifty.md"
printf '# Task 51: Fiftyone\n\n**Plan**: none\n**Dependents**: 50\n\n## Problem\n\nx\n' > "$K/docs/tasks/backlog/51-fiftyone.md"
chatp() { (cd "$K" && env SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$1" SPRINTBIAS_FAST="$2" ${3:+SPRINTBIAS_WORKER=1} \
  bash docs/sprintbias/scripts/chat.sh 50 </dev/null 2>&1) || true; }
for t in claude-code grok-build; do
  for fast in on off; do
    out="$(chatp "$t" "$fast" worker)"
    has   "$t fast $fast worker: FINISH step 4 reports back" "$out" "4. Stop here and report the next id back to the session that spawned you"
    hasnt "$t fast $fast worker: no launch line" "$out" "Launch a NEW subagent"
    hasnt "$t fast $fast worker: no relaunch line" "$out" "Launch each reported id"
    hasnt "$t fast $fast worker: no fast spawn line" "$out" "Start a subagent"
    out="$(chatp "$t" "$fast")"
    has   "$t fast $fast top level: launches the chain" "$out" "Launch each reported id the same way"
    hasnt "$t fast $fast top level: no report-back line" "$out" "back to the session that spawned you"
  done
  out="$(chatp "$t" on worker)"
  has "$t worker: fast reach builds the piece itself" "$out" "Build a missing piece yourself"
  out="$(chatp "$t" on)"
  has "$t top level: fast reach may start a subagent" "$out" "Start a subagent"
done
printf '# Task 52: Fiftytwo\n\n**Plan**: none\n**Depends on**: none\n**Tests**: true\n\n## Problem\n\nx\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' > "$K/docs/tasks/next/52-fiftytwo.md"
for t in claude-code grok-build; do
  out="$( (cd "$K" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$t" SPRINTBIAS_FAST=on bash docs/sprintbias/scripts/work.sh 52 </dev/null 2>&1) || true)"
  has   "$t work emit: the worker gets the fast reach" "$out" "Fast mode adds reach"
  has   "$t work emit: the worker builds a missing piece itself" "$out" "Build a missing piece yourself"
  hasnt "$t work emit: no fast spawn line" "$out" "Start a subagent"
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
