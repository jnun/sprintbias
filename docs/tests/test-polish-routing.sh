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
printf 'echo suite >> runs\nfor n in $SUITE_NAMES; do echo "  ▸ script FAIL ($n) exit=1"; done\necho "FAIL: boom in the suite"\nexit 1\n' > "$S/t/suite.sh"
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
has   "help proof: polish's suite reruns only its failed scripts" "$(tr '\n' ' ' < "$ROOT/docs/sprintbias/help/proof.md" | tr -s ' ')" "reruns only its failed scripts, once each, alone"
hasnt "help proof: polish's suite is not on PROOF_RERUNS" "$(cat "$ROOT/docs/sprintbias/help/proof.md")" "in polish follows the same"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
