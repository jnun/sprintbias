#!/usr/bin/env bash
# Test: polish's lanes (split from test-polish-routing.sh so each script runs
# under a minute in a full run). Every fan-out worker carries the no-nesting
# rule; a chain worker reports the next id back; any suite's exit code is the
# verdict and its file names route the failure to a lane; a failed fix undoes
# only its own lane's change. A stub CLI plays each lane — no real AI provider.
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
for f in docs/sprintbias/scripts/chat.sh docs/sprintbias/scripts/chat-folder.sh; do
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
echo "Test 14: any suite's exit code is the verdict, and its file names route the failure"
# guards (task 854): polish read only run-all's summary; a summary with nothing
# under Failed read green on a non-zero exit, and go's file:line lines never
# reached routing.
X="$TMP/x"; mkdir -p "$X/docs/tests" "$X/docs/tmp" "$X/t" "$X/docs/tasks/review"
cp -R "$ROOT/docs/sprintbias" "$X/docs/"; rm -f "$X/docs/sprintbias.local.conf"
printf 'TEST_SUITE=bash t/canned.sh\n' > "$X/docs/sprintbias.conf"
printf 'cat t/out.txt\nexit "$(cat t/rc)"\n' > "$X/t/canned.sh"
(cd "$X" && git init -q)
printf '# Task 1: One\n\n## Completed\n\n### Files changed\n- src/alpha.py\n' > "$X/docs/tasks/review/1-one.md"
printf '# Task 2: Two\n\n## Completed\n\n### Files changed\n- tests/test_beta.py\n- web/beta.test.js\n- pkg/gamma/gamma.go\n' > "$X/docs/tasks/review/2-two.md"
# canned RC — run _sb_polish_suite on t/out.txt with exit RC; print RC, LANE (the
# lane the failure routes to between tasks 1 and 2), then FAIL.
canned() { printf '%s\n' "$1" > "$X/t/rc"; (cd "$X" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/polish-lib.sh \
  && _sb_polish_suite docs/tmp/polish-suite.log && printf '%s\n%s\n' "$SB_SUITE_FAIL" "$SB_SUITE_FILES" > docs/tmp/route \
  && printf 'RC=%s\nTESTS=%s\nLANE=%s\nFAIL<<\n%s\n' "$SB_SUITE_RC" "$SB_SUITE_TESTS" \
  "$(_sb_polish_route "$(printf '0\tone\n1\ttwo\n')" docs/tmp/route docs/tasks/review/1-one.md docs/tasks/review/2-two.md)" "$SB_SUITE_FAIL") 2>&1; }
printf '============ test session starts ============\ntests/test_beta.py .F\n=========== FAILURES ===========\n    def test_y():\n>       assert 1 == 2\nE       assert 1 == 2\n\ntests/test_beta.py:12: AssertionError\nFAILED tests/test_beta.py::test_y - assert 1 == 2\n======= 1 failed, 1 passed in 0.02s =======\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "pytest red: reads red" "$out" "✗ Suite red (exit 1)"
has   "pytest red: the cause is its failure lines" "${out#*FAIL<<}" "FAILED tests/test_beta.py::test_y"
has   "pytest: routes to the lane whose file it names" "$out" "LANE=2"
printf '============ test session starts ============\ntests/test_beta.py ..\n======= 2 passed in 0.02s =======\n' > "$X/t/out.txt"
out="$(canned 0)"
has   "pytest green: reads green" "$out" "✓ Suite green"
has   "pytest green: RC 0" "$out" "RC=0"
printf ' PASS  web/alpha.test.js\n FAIL  web/beta.test.js\n  ● beta › adds\n\n    expect(received).toBe(expected)\n\nTests:       1 failed, 3 passed, 4 total\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "jest: routes to the lane whose file it names" "$out" "LANE=2"
printf -- '--- FAIL: TestGamma (0.00s)\n    gamma_test.go:12: want 1, got 2\nFAIL\nFAIL\texample.com/mod/pkg/gamma\t0.012s\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "go test: routes to the lane whose package directory it names" "$out" "LANE=2"
printf 'Segmentation fault\nsomething went wrong\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "no file named: red with its tail as the cause" "${out#*FAIL<<}" "something went wrong"
has   "no file named: the first, shared lane" "$out" "LANE=1"
printf '── docs/tests/test-a.sh ──\nok\n  ▸ script ok (test-a.sh) · 1s\n\n▸ Suite: 1 passed, 0 failed (of 1 scripts)\n' > "$X/t/out.txt"
out="$(canned 0)"
has   "summary green: reads green" "$out" "Suite green (exit 0, nothing under Failed)"
: > "$X/docs/tests/test-b.sh"
printf '── docs/tests/test-b.sh ──\nFAIL: b breaks\n  ▸ script FAIL (test-b.sh) exit=1 · 1s\n\n▸ Suite: 0 passed, 1 failed (of 1 scripts)\n  Failed:\n    - test-b.sh\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "summary red: reads red" "$out" "✗ Suite red (exit 1)"
has   "summary red: the cause is its Failed list" "${out#*FAIL<<}" "- test-b.sh"
printf 'FAIL: the runner itself broke after the scripts\n▸ Suite: 1 passed, 0 failed (of 1 scripts)\n' > "$X/t/out.txt"
out="$(canned 2)"
has   "summary with nothing under Failed, exit 2: reads red" "$out" "✗ Suite red (exit 2)"
has   "summary with nothing under Failed, exit 2: RC 2" "$out" "RC=2"
has   "summary with nothing under Failed, exit 2: the tail is the cause" "${out#*FAIL<<}" "the runner itself broke"
# guards (polish of task 854): help polish offers the summary to any project, but
# a script it named outside docs/tests/ went to the fix as docs/tests/<name>, a
# path that does not exist, so each repair rerun failed.
mkdir -p "$X/tests"; : > "$X/tests/test-c.sh"
printf '── tests/test-c.sh ──\nFAIL: c breaks\n  ▸ script FAIL (test-c.sh) exit=1\n▸ Suite: 0 passed, 1 failed (of 1 scripts)\n  Failed:\n    - test-c.sh\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "summary outside docs/tests: the fix reruns the path its block header names" "$out" "TESTS=tests/test-c.sh
"
printf '▸ Suite: 0 passed, 1 failed (of 1 scripts)\n  Failed:\n    - test-gone.sh\n' > "$X/t/out.txt"
out="$(canned 1)"
has   "summary naming a script polish cannot find: red, and the fix reruns the whole suite" "$out" "TESTS=none"
has   "summary naming a script polish cannot find: reads red" "$out" "✗ Suite red (exit 1)"

# Task 875: plan 63's polish reverted all of lib.sh after one lane's fix
# failed, taking another lane's good fix to the same file with it.
echo "Test 15: a failed fix undoes only its own lane's change; overlap or a clash keeps the file and names both lanes"
cat > "$TMP/stub15" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
rep="$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)"
edit() { awk -v n="$1" -v t="$2" '{ print (NR == n ? t : $0) }' src/lib.sh > src/lib.tmp && cat src/lib.tmp > src/lib.sh && rm -f src/lib.tmp; }
case "$prompt" in
  *"One finding from the polish pass"*) edit 10 "repair try" ;;
  *) id="$(printf '%s\n' "$prompt" | sed -n 's|^  docs/tasks/[a-z]*/\([0-9]*\)-.*|\1|p' | head -1)"
     if [ "$id" = 41 ]; then
       edit "$L41" "lane 41 change"; : > src/new41.sh
       # SYNC: lane 41 stays up until lane 42 has edited the same file.
       if [ -n "${SYNC:-}" ]; then : > "$SYNC.41"; n=0; until [ -e "$SYNC.42" ] || [ "$n" -ge 300 ]; do sleep 0.1; n=$((n + 1)); done; fi
       printf 'cases: 1\nopen #41: the bottom still breaks | test: false | files: src/lib.sh, src/new41.sh\nfixed #41: a helper | test: true | files: src/lib.sh\n' > "$rep"
     else
       if [ -n "${SYNC:-}" ]; then n=0; until [ -e "$SYNC.41" ] || [ "$n" -ge 300 ]; do sleep 0.1; n=$((n + 1)); done; fi
       edit "$L42" "lane 42 fix"; [ -z "${SYNC:-}" ] || : > "$SYNC.42"
       printf 'cases: 1\nfixed #42: the top holds | test: true | files: src/lib.sh\n' > "$rep"
     fi ;;
esac
. "$STUB_LIB" --stub; stub_end
STUB
chmod +x "$TMP/stub15"
P="$TMP/p15"  # p15 L41 L42 SYNC JOBS — a fresh project, two lanes on src/lib.sh, one pass; SYNC (a flag path) runs the lanes' edits interleaved.
p15() {
  rm -rf "$P"; mkdir -p "$P/docs/tasks"/{backlog,next,doing,review,done,blocked} "$P/docs/plans" "$P/docs/tmp" "$P/src"
  cp -R "$ROOT/docs/sprintbias" "$P/docs/"; cp "$ROOT/sprint.sh" "$P/"; cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$P/docs/tasks/"
  rm -f "$P/docs/sprintbias.local.conf"; printf 'BREAK=off\n' >> "$P/docs/sprintbias.conf"
  for i in $(seq 1 20); do echo "line $i"; done > "$P/src/lib.sh"
  for t in 41 42; do
    printf '# Task %s: Thing %s\n\n**Plan**: 5\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Completed\n\n### Files changed\n- src/a%s.sh\n\n**Proof**: 2026-11-27 · true · pass\n' "$t" "$t" "$t" > "$P/docs/tasks/review/$t-thing-$t.md"
  done
  printf '# Plan 5: Five\n\n**Status:** STARTED\n\n## Member tasks\n\n- #41 — a\n- #42 — b\n' > "$P/docs/plans/5-five.md"
  (cd "$P" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
  (cd "$P" && L41="$1" L42="$2" SYNC="$3" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/stub15" SPRINTBIAS_RETRIES=0 \
    bash docs/sprintbias/scripts/polish.sh plan:5 --jobs "$4" </dev/null 2>&1) || true
}
filed15() { grep -h "still failing after 2 repair rounds" "$P"/docs/tasks/*/*.md 2>/dev/null || true; }
# One lane at a time, far-apart lines: lane 41 fails, lane 42's fix stays.
out="$(p15 18 2 "" 1)"; lib="$(cat "$P/src/lib.sh")"
has   "sequential: lane 42's fix in the same file stays" "$lib" "lane 42 fix"
hasnt "sequential: lane 41's change is gone" "$lib" "lane 41 change"
hasnt "sequential: the repair rounds' change is gone" "$lib" "repair try"
has   "sequential: the rest of the file is as it was" "$lib" "line 18"
[ ! -e "$P/src/new41.sh" ] && ok "sequential: a file the failed lane added is removed" || bad "sequential: a file the failed lane added is removed"
has   "sequential: the revert names its own change" "$out" "reverted src/lib.sh (its own change; later edits kept)"
has   "sequential: lane 42's fix is recorded" "$out" "✓ fixed #42: the top holds"
has   "sequential: lane 41's same-file fix is undone with it" "$out" "↺ undone with its lane's reverted change #41: a helper"
has   "sequential: the filed task says its lane's change went back" "$(filed15)" "its lane's change was reverted"
has   "sequential: the filed task names the fix undone with it" "$(filed15)" "this also undid the lane's fix: a helper"
# One lane at a time, the same line: the reverse cannot apply, the file stays.
out="$(p15 5 5 "" 1)"; lib="$(cat "$P/src/lib.sh")"
has   "clash: the file is kept as it is" "$lib" "lane 4"
hasnt "clash: no whole-file revert" "$out" "reverted src/lib.sh"
has   "clash: polish says why" "$out" "kept src/lib.sh: its change to src/lib.sh overlaps a later edit"
has   "clash: the filed task says it was kept" "$(filed15)" "kept, could not be undone cleanly"
has   "clash: the filed task names this lane" "$(filed15)" "this finding's lane: #41"
has   "clash: the filed task names the other lane" "$(filed15)" "the other lane: #42"
# Both lanes at once on one file: the end copy holds both, so the file stays.
out="$(p15 18 2 "$TMP/sync15" 2)"; lib="$(cat "$P/src/lib.sh")"
has   "overlap: lane 41's change stays (not undone blind)" "$lib" "lane 41 change"
has   "overlap: lane 42's fix stays" "$lib" "lane 42 fix"
has   "overlap: polish says why" "$out" "kept src/lib.sh: the lane of #42 changed it while this lane ran"
has   "overlap: the filed task names both lanes" "$(filed15)" "this finding's lane: #41; the other lane: #42"
hasnt "overlap: the repair rounds' change still goes back" "$lib" "repair try"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
