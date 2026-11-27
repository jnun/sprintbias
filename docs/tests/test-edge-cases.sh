#!/usr/bin/env bash
# Test: work finds and fixes edge cases a task never names (task 443).
#
#   1. The edge-case classes live once in test.md ## Edge cases: the gate
#      contract, the work prompts (exec + both emit) and a crew member prompt
#      reach them only through the test policy line, with no class list.
#   2. The breaker runs by default after a task lands in exec and both emit
#      prompts; BREAK=off and work --no-break skip it. A breaker that cannot
#      fix removes **Proof**, so the task lands unproven.
#   3. promote --reject appends a ## Known edges line to the project map (none
#      without a map); orient points at it; profile check ignores its paths and
#      warns past 15 lines.
#
# Sandboxed with a stub CLI; no live AI. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$REPO/docs/sprintbias"
# shellcheck source=/dev/null
source "$SRC/lib.sh"
for _fn in sprintbias_lift_edges sprintbias_add_known_edge sprintbias_edge_text; do
    _p="/^$_fn() {/,/^}/p"; eval "$(sed -n "$_p" "$SRC/scripts/promote.sh")"
done

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
count_of() { grep -cF -- "$2" <<<"$1" || true; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

# The old edge-case fragment and the test policy pointer that replaced it.
FRAG_HEAD="Edge cases to test:"
POLICY='We test by `docs/sprintbias/guides/test.md`'

SANDBOX=""
trap '[ -n "$SANDBOX" ] && rm -rf "$SANDBOX"' EXIT

# A sandbox project with the framework, one READY task 100 in next/, and a
# stub CLI. The stub appends every prompt to docs/tmp/prompts.log. As the
# worker it lands the task with a proof line (STUB_MOVE=1 also moves it to
# review/ itself, as a real worker does); as the breaker (STUB_BREAK):
#   fix (default) — adds a **Breaker** line
#   unfixed       — logs a failure and removes the **Proof** line
setup() {
    [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
    SANDBOX=$(mktemp -d)
    mkdir -p "$SANDBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$SANDBOX/docs/tmp" "$SANDBOX/docs/plans"
    cp -R "$SRC" "$SANDBOX/docs/sprintbias"
    rm -f "$SANDBOX/docs/sprintbias/config.local" "$SANDBOX/docs/project.md"
    cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/"
    printf '# Task 100: Import contacts\n\nDo the thing.\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Questions\n\n**Status: READY**\n' \
        > "$SANDBOX/docs/tasks/next/100-import.md"
    STUB="$SANDBOX/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
printf '%s\n=====\n' "$prompt" >> docs/tmp/prompts.log
for f in docs/tasks/doing/*.md docs/tasks/review/*.md docs/tasks/done/*.md; do
  [ -f "$f" ] || continue
  case "$prompt" in
    *"You are the breaker"*)
      grep -qF "Task file: $f" <<<"$prompt" || continue
      [ "${STUB_BREAK:-fix}" = "crash" ] && exit 3
      if [ "${STUB_BREAK:-fix}" = "unfixed" ]; then
        grep -v '^\*\*Proof\*\*:' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
        printf '\n## Test log\n\n- bash t.sh — imports twice — duplicate rows\n' >> "$f"
      else
        printf '**Breaker**: 4 cases tried · 1 fixed · 0 filed\n' >> "$f"
      fi ;;
    *"Test loop:"*)
      case "$f" in docs/tasks/doing/*) ;; *) continue ;; esac
      printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
      [ -n "${STUB_FILES:-}" ] && printf '\n### Files changed\n%s\n' "$STUB_FILES" >> "$f"
      if [ "${STUB_DECIDED:-0}" = "1" ]; then
        printf '\n## Notes\n\n- Decided: decimal hours (1.5h) stay out of scope, because they need a rounding rule; file a newtask if wanted.\n- Decided: duplicates on re-import are out of scope here; filed as task 2\n- Decided: trailing spaces are out of scope, because the parser trims; filed as #7\n' >> "$f"
      fi
      # STUB_MOVE=1: land like a real worker — move to review/ itself.
      [ "${STUB_MOVE:-0}" = "1" ] && mv "$f" docs/tasks/review/ ;;
  esac
done
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":10,"total_cost_usd":%s}\n' "${STUB_COST:-0}"
STUBEOF
    chmod +x "$STUB"
}

run_exec() {
    (cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
        bash docs/sprintbias/scripts/work.sh "$@" 2>&1) || true
}
run_emit() {
    local provider="$1"; shift
    (cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER="$provider" NO_COLOR=1 \
        bash docs/sprintbias/scripts/work.sh "$@" 2>&1) || true
}
prompts() { cat "$SANDBOX/docs/tmp/prompts.log" 2>/dev/null || true; }

echo "=== test-edge-cases.sh ==="

echo "Test 1: the edge-case classes live in test.md; prompts carry only the policy line"
TG="$(cat "$SRC/guides/test.md")"
F="$TG"
is  "the fragment function is gone" "$(type -t sprintbias_edge_cases || true)" ""
has "names the example's class"   "$F" "the class its example stands for"
has "round trips"                 "$F" "what the real tools people use emit"
has "again and after"             "$F" "Again and after: run twice"
has "empty, one, many, malformed" "$F" "Empty, one, many, malformed."
has "neighbors"                   "$F" "Neighbors: other code that reads or writes the same data"
GC="$(cd "$REPO" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh
    SPRINTBIAS_GATE_ORIENT=""; SPRINTBIAS_GATE_SPRINT_BLOCK=""; sprintbias_gate_contract T.md' 2>/dev/null)"
is  "gate: no edge-case line" "$(count_of "$GC" "$FRAG_HEAD")" "0"
is  "gate: test policy line once" "$(count_of "$GC" "$POLICY")" "1"
has "gate: cases drawn from test.md" "$GC" "test.md ## Edge cases"
has "gate: a check per listed case" "$GC" "A Done when line that lists cases names a check per case"
has "gate: other code path is filed" "$GC" "A gap you find in another code path: ./sprint.sh newtask"
R="$(sprintbias_proof_rule)"
has "proof rule: names test.md ## Edge cases" "$R" "test.md ## Test loop and ## Edge cases"
has "test.md: a test per Done when case" "$TG" "Prove each Done when case with a test"
has "test.md: a known bug is fixed now" "$TG" "Fix each known bug in any code the change reaches"
has "test.md: as deep as needed"   "$TG" "as deep as a solid result"
has "proof rule: lists Edges found"   "$R" "### Edges found"
has "test.md: never park a failure" "$TG" "Never park a known failure"
setup
run_exec >/dev/null
P="$(prompts | awk '/^=====$/{exit} {print}')"
has "exec worker prompt: test loop"    "$P" "Test loop:"
is  "exec worker prompt: no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
is  "exec worker prompt: test policy line once" "$(count_of "$P" "$POLICY")" "1"
setup
P="$(run_emit claude-code --no-break)"
is  "orchestrated emit (--no-break): no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
has "orchestrated emit (--no-break): test policy line" "$P" "$POLICY"
P="$(run_emit generic --no-break)"
is  "sequential emit (--no-break): no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
has "sequential emit (--no-break): test policy line" "$P" "$POLICY"
mkdir -p "$SANDBOX/docs/crew"
printf '# Crew member: dill\n\n**Role**: builder\n' > "$SANDBOX/docs/crew/dill.md"
P="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh dill 100 2>&1 || true)"
is  "crew member prompt: no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
has "crew member prompt: test policy line" "$P" "$POLICY"

echo "Test 2: the breaker runs by default; BREAK=off and --no-break skip it"
setup
out="$(run_exec)"
P="$(prompts)"
is  "exec: worker then breaker (2 prompts)" "$(count_of "$P" "=====")" "2"
has "exec: breaker prompt sent" "$P" "You are the breaker"
has "exec: breaker prompt names the task" "$P" "Task file: docs/tasks/doing/100-import.md"
BP="$(prompts | awk '/You are the breaker/{f=1} f')"
is  "exec: breaker prompt carries no fragment" "$(count_of "$BP" "$FRAG_HEAD")" "0"
is  "exec: breaker prompt carries the test policy line once" "$(count_of "$BP" 'We test by `docs/sprintbias/guides/test.md`')" "1"
has "exec: breaker draws from Break: lines first" "$BP" "first each Break: line of the policy rules the change"
lacks "exec: breaker prompt has no class text" "$BP" "Round trips: every form"
has "exec: says the breaker ran" "$out" "✓ Breaker: pass — 4 cases tried · 1 fixed · 0 filed"
has "exec: lands in review/" "$(ls "$SANDBOX/docs/tasks/review/")" "100-import.md"
lacks "exec: proven task has no unproven note" "$out" "No **Proof**: line"
setup
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
is  "BREAK=off (env): only the worker runs" "$(count_of "$(prompts)" "=====")" "1"
setup
sed -i.bak 's/^BREAK=.*/BREAK=off/' "$SANDBOX/docs/sprintbias/config" && rm -f "$SANDBOX/docs/sprintbias/config.bak"
run_exec >/dev/null
is  "BREAK=off (config): only the worker runs" "$(count_of "$(prompts)" "=====")" "1"
setup
out="$(run_exec --no-break)"
is  "--no-break: only the worker runs" "$(count_of "$(prompts)" "=====")" "1"
has "--no-break: the breaker reads skipped" "$out" "· Breaker: skipped — off (--no-break or BREAK=off)"
lacks "--no-break: no breaker runs" "$out" "▸ Breaker: running"
setup
out="$(cd "$SANDBOX" && STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
has "unfixed failure: lands in review/" "$(ls "$SANDBOX/docs/tasks/review/")" "100-import.md"
has "unfixed failure: lands unproven" "$out" "No **Proof**: line"
has "unfixed failure: Test log kept" "$(cat "$SANDBOX/docs/tasks/review/100-import.md")" "imports twice"
echo "Test 2b: a worker that moves its task to review/ itself still gets the breaker and --audit"
setup
out="$(cd "$SANDBOX" && STUB_MOVE=1 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
has "self-landed: breaker prompt sent for review/ path" "$(prompts)" "Task file: docs/tasks/review/100-import.md"
has "self-landed: says the breaker ran" "$out" "✓ Breaker: pass — 4 cases tried"
has "self-landed: Breaker line in the task" "$(cat "$SANDBOX/docs/tasks/review/100-import.md")" "**Breaker**: 4 cases tried"
has "self-landed: counted complete" "$out" "moved there during the run"
setup
out="$(cd "$SANDBOX" && STUB_MOVE=1 STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
has "self-landed, unfixed: reported unproven" "$out" "No **Proof**: line"
setup
out="$(cd "$SANDBOX" && STUB_MOVE=1 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh --audit --no-break 2>&1 || true)"
has "self-landed: --audit runs" "$out" "▸ Audit: running"
setup
out="$(run_exec --audit --no-break)"
has "doing/ path: --audit runs" "$out" "▸ Audit: running"

echo "Test 2c: an out-of-scope call with no filed task is listed as an unfiled gap"
setup
out="$(cd "$SANDBOX" && STUB_DECIDED=1 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh --no-break 2>&1 || true)"
has   "unfiled gap listed with its newtask" "$out" 'Unfiled gap: decimal hours (1.5h) stay out of scope → ./sprint.sh newtask "decimal hours (1.5h) stay out of scope"'
is    "only the unfiled one is listed" "$(count_of "$out" "Unfiled gap:")" "1"
lacks "filed as task N is not a gap" "$out" "Unfiled gap: duplicates"
lacks "filed as #N is not a gap" "$out" "Unfiled gap: trailing"
setup
P="$(run_emit generic --no-break)"
has   "emit report spec lists unfiled gaps" "$P" "Unfiled gap: <the gap>"

setup
P="$(run_emit claude-code)"
has "orchestrated emit: breaker step" "$P" "launch one more
   FRESH subagent"
has "orchestrated emit: breaker fires on a worker-moved task" "$P" "already moved
   to review/ by the worker"
has "orchestrated emit: breaker instruction" "$P" "You are the breaker"
is  "orchestrated emit: no edge-case line" "$(count_of "$P" "$FRAG_HEAD")" "0"
lacks "orchestrated emit: no class text" "$P" "Round trips: every form"
P="$(run_emit generic)"
has "sequential emit: breaker step" "$P" "reset your focus and act as a"
has "sequential emit: breaker instruction" "$P" "You are the breaker"
P="$(run_emit claude-code --no-break)"
lacks "orchestrated emit --no-break: no breaker" "$P" "You are the breaker"
P="$(cd "$SANDBOX" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh 2>&1 || true)"
lacks "sequential emit BREAK=off: no breaker" "$P" "You are the breaker"

echo "Test 3: promote --reject records a Known edge; profile check handles it"
setup
printf '# Task 200: Import contacts\n\n**Tests**: none\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' \
    > "$SANDBOX/docs/tasks/review/200-import.md"
printf '# Task 201: Export\n\n**Tests**: none\n\n## Completed\n' > "$SANDBOX/docs/tasks/review/201-export.md"
printf '# State\n**sprint_TASK_ID**: 300\n**Last Updated**: 2026-01-01\n' > "$SANDBOX/docs/sprintbias/DOC_STATE.md"
out="$(cd "$SANDBOX" && bash docs/sprintbias/scripts/promote.sh --reject 201 "Exports drop the last row" 2>&1 || true)"
has   "no map: fix task still filed" "$out" "Next: shape and run the fix"
is    "no map: none created" "$([ -f "$SANDBOX/docs/project.md" ] && echo yes || echo no)" "no"
printf '# Project Profile\n\n## Code\n**Structure:** `docs/` docs\n\n**Checked:** 2026-10-10\n' > "$SANDBOX/docs/project.md"
O="$(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_orient')"
lacks "orient: no Known edges sentence without the section" "$O" "Known edges"
out="$(cd "$SANDBOX" && bash docs/sprintbias/scripts/promote.sh --reject 200 "Re-import: the same file imported twice duplicates contacts" 2>&1 || true)"
has   "reject says it added a Known edge" "$out" "Added to ## Known edges"
MAP="$(cat "$SANDBOX/docs/project.md")"
has   "map has the section" "$MAP" "## Known edges"
has   "map line carries the case and the task" "$MAP" "- Re-import: the same file imported twice duplicates contacts (#200)"
O="$(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_orient')"
has   "orient: points at Known edges" "$O" "Its ## Known edges lists cases that broke before"
printf -- '- `missing/path.sh` broke on empty input (#9)\n' >> "$SANDBOX/docs/project.md"
out="$(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_profile_check' 2>&1 || true)"
lacks "profile check: Known edges paths are not tracked" "$out" "missing/path.sh"
for i in $(seq 1 15); do printf -- '- case %s (#%s)\n' "$i" "$i" >> "$SANDBOX/docs/project.md"; done
out="$(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_profile_check' 2>&1 || true)"
has   "profile check: warns past 15 lines" "$out" "17 ## Known edges lines (keep ~15)"
has   "profile format documents the section" "$(cat "$SRC/lib.sh")" "## Known edges"

echo "Test 4: the breaker rule starts from real use, re-decides, names filed tasks"
BR="$(sprintbias_break_rule T.md)"
has "breaker: real use first"        "$BR" "Start from real use: the commands and inputs as people type or paste them"
has "breaker: extremes after"        "$BR" "Reach for extremes after"
has "breaker: re-decides a bad call" "$BR" "When a - Decided: line caused it,"
has "breaker: replaces the Decided line" "$BR" "replace that line (say what"
has "breaker: failing test names its task" "$BR" "A test left failing names its filed task"
has "breaker: fixes neighboring code too" "$BR" "A defect in a neighboring code path is fixed too"
has "breaker: lists Edges found"     "$BR" "### Edges found"
WK="$(tr '\n' ' ' < "$SRC/help/work.md")"
has "help work: known bug fixed now, in any code reached" "$WK" "A known bug is fixed now, in any code the change reaches, as deep as a solid result needs"
has "help work: cases listed under Edges found" "$WK" "listed under \`### Edges found\`"
has "help work: joins Known edges at promote" "$WK" "joins the project map's \`## Known edges\` at promote"

# sign-off lifts each task's ### Edges found into the map's ## Known edges, once
LE="$(mktemp -d)"
printf '# Project map\n\n## Code\n\n- src/\n' > "$LE/project.md"
printf '# Task 77: Parse\n\n## Completed\n\n### Edges found\n- quoting: a path with a space\n- empty: a blank CSV row\n\n### Files changed\nsrc/a.sh\n' > "$LE/77-parse.md"
SPRINTBIAS_PROJECT_MAP="$LE/project.md" sprintbias_lift_edges "$LE/77-parse.md" >/dev/null
SPRINTBIAS_PROJECT_MAP="$LE/project.md" sprintbias_lift_edges "$LE/77-parse.md" >/dev/null
has "lift edges: case added with its id" "$(cat "$LE/project.md")" "- quoting: a path with a space (#77)"
is  "lift edges: each case once across runs" "$(grep -c 'blank CSV row' "$LE/project.md")" "1"
lacks "lift edges: Files changed not lifted" "$(cat "$LE/project.md")" "src/a.sh (#77)"
# breaker: forms agents write, again and after, and other text already in the map
lift() { SPRINTBIAS_PROJECT_MAP="$LE/project.md" sprintbias_lift_edges "$@"; }
printf '# Project map\n\n## Code\n\n- empty: a blank row handler lives in src/csv.sh\n\n## Known edges\n\n- unicode: a name with an accent and an emoji (#5)\n' > "$LE/project.md"
printf '# Task 78: Names\n\n## Completed\n\n### Edges found\n- empty: a blank row\n- unicode: a name with an accent\n- spacing:  two  spaces\tand a tab\n- dup: listed twice\n- dup: listed twice\n-\x20\n* star: a star bullet\n- long: %s\n\n**Breaker**: 3 cases tried\n' "$(printf 'x%.0s' $(seq 1 230))" > "$LE/78-names.md"
printf '# Task 79: CRLF\r\n\r\n### Edges found\r\n- crlf: a Windows line ending\r\n- dup: listed twice\r\n' > "$LE/79-crlf.md"
printf '# Task 80: None\n\n### Edges found\n\n### Files changed\nsrc/b.sh\n' > "$LE/80-none.md"
lift "$LE/78-names.md" "$LE/79-crlf.md" "$LE/80-none.md" >/dev/null
first="$(cat "$LE/project.md")"
out="$(lift "$LE/78-names.md" "$LE/79-crlf.md" "$LE/80-none.md")"
is  "lift edges: a second run changes nothing" "$(cat "$LE/project.md")" "$first"
is  "lift edges: a second run reports nothing" "$out" ""
has "lift edges: text elsewhere in the map does not hide a case" "$first" "- empty: a blank row (#78)"
has "lift edges: a longer known case does not hide a shorter one" "$first" "- unicode: a name with an accent (#78)"
has "lift edges: whitespace squeezed" "$first" "- spacing: two spaces and a tab (#78)"
is  "lift edges: a case listed twice, by two tasks, lands once" "$(grep -c 'dup: listed twice' <<<"$first")" "1"
has "lift edges: a star bullet counts" "$first" "- star: a star bullet (#78)"
is  "lift edges: a long case lands once, truncated" "$(grep -c '^- long: x' <<<"$first")" "1"
has "lift edges: CRLF case lifted" "$first" "- crlf: a Windows line ending (#79)"
is  "lift edges: no carriage return reaches the map" "$(grep -c $'\r' <<<"$first")" "0"
lacks "lift edges: an empty bullet adds nothing" "$first" "- (#78)"
lacks "lift edges: an empty section adds nothing" "$first" "(#80)"
# breaker (#552): a case wrapped onto indented lines lands whole, one line;
# the next bullet, a blank line or a heading ends it
printf '# Task 81: Wrap\n\n### Edges found\n\n- neighbors: the fix sends output to /dev/null, so\n  a project without the template sees only an error;\n\tthe task still lands.\n- next: a second case\n\n  not a continuation after a blank\n### Files changed\n  src/c.sh\n' > "$LE/81-wrap.md"
printf '# Project map\n\n## Known edges\n\n' > "$LE/project.md"
lift "$LE/81-wrap.md" >/dev/null
wrapped="$(cat "$LE/project.md")"
has "lift edges: a wrapped case lands whole" "$wrapped" "- neighbors: the fix sends output to /dev/null, so a project without the template sees only an error; the task still lands. (#81)"
has "lift edges: the case after a wrapped one is its own line" "$wrapped" "- next: a second case (#81)"
lacks "lift edges: text after a blank line is no continuation" "$wrapped" "not a continuation"
lacks "lift edges: an indented line under the next heading is no continuation" "$wrapped" "src/c.sh"
lift "$LE/81-wrap.md" >/dev/null
is  "lift edges: a wrapped case lands once across runs" "$(grep -c 'neighbors: the fix' "$LE/project.md")" "1"
rm -rf "$LE"

echo "Test 5: polish --break runs the breaker alone on landed work"
setup
rm -f "$SANDBOX/docs/tasks/next/100-import.md"
printf '# Task 300: Parse input\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/300-parse.md"
printf '# Task 301: Save input\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/done/301-save.md"
printf '# Task 302: Human test\n\n**Owner**: human\n' > "$SANDBOX/docs/tasks/review/302-human-test.md"
printf '# Task 303: Later\n\n**Status: READY**\n' > "$SANDBOX/docs/tasks/next/303-later.md"
printf '# Plan 9: Input\n\n## Member tasks\n\n- #300 — parse\n- #301 — save\n- #302 — human test\n- #303 — later\n' > "$SANDBOX/docs/plans/9-input.md"
pol() { (cd "$SANDBOX" && SPRINTBIAS_MODE="${M:-exec}" SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/polish.sh --break "$@" 2>&1); }
out="$(pol 300 || true)"
has "single id: breaker prompt for the task" "$(prompts)" "Task file: docs/tasks/review/300-parse.md"
has "single id: prints the Breaker line" "$out" "#300  **Breaker**: 4 cases tried"
has "single id: summary and next command" "$out" "▸ Breaker: 1 task(s) checked · 0 lost its proof — next: ./sprint.sh promote 300"
lacks "single id: no worker prompt" "$(prompts)" "Test loop:"
: > "$SANDBOX/docs/tmp/prompts.log"
out="$(pol plan:9 || true)"
is  "plan: only the unchecked member is broken (#300 already has a Breaker line)" "$(count_of "$(prompts)" "You are the breaker")" "1"
has "plan: done/ member included" "$(prompts)" "Task file: docs/tasks/done/301-save.md"
has "plan: prints each checked member's line" "$out" "#301  **Breaker**: 4 cases tried"
: > "$SANDBOX/docs/tmp/prompts.log"
out="$(pol plan:9 || true)"
is  "plan: every member checked — no run" "$(prompts)" ""
has "plan: names the single-task re-run" "$out" "Re-run one:  ./sprint.sh polish --break <id>"
lacks "plan: human test skipped" "$(prompts)" "302-human-test.md"
lacks "plan: unlanded member skipped" "$(prompts)" "303-later.md"
has "plan: next is plan check, then promote plan:N" "$out" "next: ./sprint.sh plan check 9   # then sign off: ./sprint.sh promote plan:9"
out="$(cd "$SANDBOX" && STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/polish.sh --break 300 2>&1 || true)"
has "unfixed: counts the lost proof" "$out" "1 lost its proof"
rc=0; out="$(pol 303)" || rc=$?
is  "unlanded task: exits 1" "$rc" "1"
has "unlanded task: says land it first" "$out" "has not landed"
: > "$SANDBOX/docs/tmp/prompts.log"
out="$(M=emit pol plan:9 || true)"
has "emit: breaker rule" "$out" "You are the breaker"
has "emit: lists landed members" "$out" "- docs/tasks/done/301-save.md"
lacks "emit: no human test" "$out" "302-human-test.md"
is  "emit: no CLI run" "$(prompts)" ""

echo "Test 6: promote runs the breaker before sign-off"
setup
rm -f "$SANDBOX/docs/tasks/next/100-import.md"
mkdir -p "$SANDBOX/docs/tests"
printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t.sh"
landed() {  # landed ID SLUG [EXTRA-LINE]
    printf '# Task %s: %s\n\n**Tests**: docs/tests/t.sh\n**Depends on**: none\n\n## Completed\n\n**Proof**: 2026-10-10 · bash docs/tests/t.sh · pass\n%s' \
        "$1" "$2" "${3:-}" > "$SANDBOX/docs/tasks/review/$1-$2.md"
}
prom() { (cd "$SANDBOX" && SPRINTBIAS_MODE="${M:-exec}" SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/promote.sh "$@" 2>&1 </dev/null); }
landed 400 parse
out="$(prom --dry-run 400 || true)"
has "dry-run: lists the check" "$out" "#400  would be checked"
is  "dry-run: no AI" "$(prompts)" ""
out="$(prom 400 || true)"
has "checks before sign-off" "$out" "▸ Checking 1 task(s) before sign-off (breaker)…"
has "prints the task's Breaker line" "$out" "#400  **Breaker**: 4 cases tried"
has "then signs it off" "$(ls "$SANDBOX/docs/tasks/done/")" "400-parse.md"
: > "$SANDBOX/docs/tmp/prompts.log"
landed 401 save "**Breaker**: 3 cases tried · 0 fixed · 0 filed
"
out="$(prom 401 || true)"
is  "a Breaker line already: not re-run" "$(prompts)" ""
has "…and signed off" "$(ls "$SANDBOX/docs/tasks/done/")" "401-save.md"
landed 402 load
out="$(cd "$SANDBOX" && STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/promote.sh 402 2>&1 </dev/null)" && rc=0 || rc=$?
is  "lost proof: exits 1" "$rc" "1"
has "lost proof: says why and what to run" "$out" "the breaker found a failure it could not fix"
has "lost proof: next command" "$out" "Next: ./sprint.sh work"
has "lost proof: back to next/" "$(ls "$SANDBOX/docs/tasks/next/")" "402-load.md"
has "lost proof: Rework points at the Test log" "$(cat "$SANDBOX"/docs/tasks/next/402-load.md)" "the failure under ## Test log is fixed"
landed 403 crash
out="$(cd "$SANDBOX" && STUB_BREAK=crash SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/promote.sh 403 2>&1 </dev/null || true)"
has "crash: warns, checked not run" "$out" "breaker did not finish — checked, not run"
has "crash: never blocks sign-off" "$(ls "$SANDBOX/docs/tasks/done/")" "403-crash.md"
has "crash: stamped so it is not re-run" "$(cat "$SANDBOX/docs/tasks/done/403-crash.md")" "**Breaker**: not run"
: > "$SANDBOX/docs/tmp/prompts.log"
landed 404 off
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/promote.sh 404 2>&1 </dev/null || true)"
is  "BREAK=off: no breaker" "$(prompts)" ""
landed 405 nobreak
out="$(prom --no-break 405 || true)"
is  "--no-break: no breaker" "$(prompts)" ""
has "--no-break: signed off" "$(ls "$SANDBOX/docs/tasks/done/")" "405-nobreak.md"
landed 406 emit
out="$(M=emit prom 406 || true)"
has "emit: names the polish --break command" "$out" "./sprint.sh polish --break 406"
has "emit: nothing moved" "$(ls "$SANDBOX/docs/tasks/review/")" "406-emit.md"
rm -f "$SANDBOX"/docs/tasks/review/*.md; : > "$SANDBOX/docs/tmp/prompts.log"
landed 407 two-a; landed 408 two-b
out="$(prom --jobs 2 || true)"
is  "batch: both checked in one run" "$(count_of "$(prompts)" "You are the breaker")" "2"
has "batch: both signed off" "$(ls "$SANDBOX/docs/tasks/done/")" "408-two-b.md"

echo "Test 7: promote plan:N is sign-off only: no breaker even under BREAK=on (polish breaks the plan)"
export SPRINTBIAS_BREAK=on
setup
rm -f "$SANDBOX/docs/tasks/next/100-import.md"
mkdir -p "$SANDBOX/docs/tests"; printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t.sh"
landed 420 member
printf '# Task 421: Human test for plan 12\n\n**Owner**: human\n**Plan**: 12\n\n## Signoff (human)\n\n- [ ] try it\n' > "$SANDBOX/docs/tasks/review/421-human-test.md"
printf '# Plan 12: Input\n\n**Status:** STARTED\n\n## Member tasks\n\n- #420 — member\n- #421 — human test\n' > "$SANDBOX/docs/plans/12-input.md"
printf '\n## Results\n\n<!-- sb:hint\n       - fail: an example inside a comment\n     -->\n' >> "$SANDBOX/docs/tasks/review/421-human-test.md"
out="$(prom plan:12 --dry-run || true)"
has "unpolished: sign-off waits for polish" "$out" "./sprint.sh polish plan:12"
is  "unpolished: no AI" "$(prompts)" ""
(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh
  fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code); mkdir -p docs/tmp
  printf "%s %s\n" "${fp:--}" "2026-11-27 10:00" > docs/tmp/polish-plan-12.pass')
out="$(prom plan:12 --dry-run || true)"
has "plan dry-run: ends with the sign-off command" "$out" "(dry-run) Nothing moved. Sign off:  ./sprint.sh promote plan:12"
lacks "plan dry-run: lists no breaker check" "$out" "would be checked"
has "plan dry-run: nothing moved" "$(ls "$SANDBOX/docs/tasks/review/")" "420-member.md"
printf -- '- fail: the export button does nothing\n' >> "$SANDBOX/docs/tasks/review/421-human-test.md"
out="$(prom plan:12 --dry-run || true)"
has "plan dry-run: counts real failures only" "$out" "(dry-run) 1 failure(s) under ## Results"
lacks "plan dry-run: files no fix task" "$(ls "$SANDBOX/docs/tasks/backlog/" "$SANDBOX/docs/tasks/next/" 2>/dev/null)" "fix"
sed -i.bak '/^- fail: the export button/d' "$SANDBOX/docs/tasks/review/421-human-test.md" && rm -f "$SANDBOX/docs/tasks/review/421-human-test.md.bak"
out="$(prom plan:12 || true)"
is  "plan: no breaker runs" "$(count_of "$(prompts)" "You are the breaker")" "0"
has "plan: goes on to the approval" "$out" "Close plan 12:"

unset SPRINTBIAS_BREAK

echo "Test 8: one plan-target reader (plan N / plan:N = plan, a bare number = task)"
setup
printf '# Plan 31: Input\n\n## Member tasks\n\n- #100 — import\n' > "$SANDBOX/docs/plans/31-input.md"
printf '# Plan 100: Same number\n\n## Member tasks\n\n- #100 — import\n' > "$SANDBOX/docs/plans/100-same.md"
w() { (cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 bash docs/sprintbias/scripts/work.sh "$@" 2>&1 || true); }
has "work plan 31: plan's member queued" "$(w plan 31 --no-break)" "docs/tasks/next/100-import.md"
has "work plan:31: plan's member queued" "$(w plan:31 --no-break)" "docs/tasks/next/100-import.md"
out="$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 bash docs/sprintbias/scripts/work.sh 31 --no-break 2>&1)" && rc=0 || rc=$?
is  "work 31 (no task 31, plan 31 exists): exits 1" "$rc" "1"
is  "work 31: one Did-you-mean line" "$out" "No task 31. Did you mean: ./sprint.sh work plan 31?"
out="$(w 100 --no-break)"
has "work 100 (task and plan 100): works the task" "$out" "100-import.md"
lacks "work 100: never reads as the plan" "$out" "plan 100"
has "work 77 (no task, no plan): the plain no-task error" "$(w 77 --no-break)" "No task 77 found"
has "promote plan 31: plan mode" "$(prom plan 31 || true)" "promote plan:31"
out="$(prom 31)" && rc=0 || rc=$?
is  "promote 31 (no task): exits 1" "$rc" "1"
is  "promote 31: Did you mean" "$out" "No task 31. Did you mean: ./sprint.sh promote plan:31?"
lacks "promote 100 (both): no plan hint" "$(prom 100 || true)" "plan 100"
has "polish --break plan 31: plan target" "$(pol plan 31 || true)" "Plan 31 has no landed members"
out="$(pol 31)" && rc=0 || rc=$?
is  "polish --break 31 (no task): exits 1" "$rc" "1"
is  "polish --break 31: Did you mean" "$out" "No task 31. Did you mean: ./sprint.sh polish plan:31?"
mkdir -p "$SANDBOX/docs/crew"; printf '# Crew member: lea\n\n**Role**: lead\n' > "$SANDBOX/docs/crew/lea.md"
has "crew plan 31: plan target" "$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh lea plan 31 2>&1 || true)" "Your work is plan 31"
has "crew 31 (no task): Did you mean, with the member's name" "$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh lea 31 2>&1 || true)" "No task 31. Did you mean: ./sprint.sh crew lea plan:31?"
has "polish 31 (no task): Did you mean" "$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/polish.sh 31 2>&1 || true)" "No task 31. Did you mean: ./sprint.sh polish plan:31?"

echo "Test 9: breaker caps from config, cost on the Breaker line, status --edges"
setup
rm -f "$SANDBOX/docs/tasks/next/100-import.md"
printf 'BREAK_MAX_TURNS=40\nBREAK_TIMEOUT=1200\nBUDGET_BREAK=5.00\n' > "$SANDBOX/docs/sprintbias/config.local"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT -u SPRINTBIAS_BUDGET_BREAK \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT $SPRINTBIAS_BUDGET_BREAK"')"
is  "config.local raises the breaker caps" "$caps" "40 1200 5.00"
rm -f "$SANDBOX/docs/sprintbias/config.local"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
is  "defaults: 50 turns, 2400 seconds" "$caps" "50 2400"
is  "shipped config matches the lib.sh defaults" \
    "$(grep -E '^BREAK_(MAX_TURNS|TIMEOUT)=' "$SANDBOX/docs/sprintbias/config" | tr '\n' ' ')" "BREAK_MAX_TURNS=50 BREAK_TIMEOUT=2400 "
caps="$(cd "$SANDBOX" && SPRINTBIAS_BREAK_MAX_TURNS=80 SPRINTBIAS_BREAK_TIMEOUT=0 \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
is  "env overrides the caps; timeout 0 = no limit" "$caps" "80 0"
for bad_cap in abc -5 ' ' 0x10 99999999999 '12 # note' '"12"' $'12\r'; do
    printf 'BREAK_MAX_TURNS=%s\nBREAK_TIMEOUT=%s\n' "$bad_cap" "$bad_cap" > "$SANDBOX/docs/sprintbias/config.local"
    caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT \
        bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
    case "$bad_cap" in *12*) want="12 12" ;; *) want="50 2400" ;; esac
    is  "cap '$bad_cap' reads as $want" "$caps" "$want"
done
printf 'BREAK_MAX_TURNS=0\nBREAK_TIMEOUT=0900\n' > "$SANDBOX/docs/sprintbias/config.local"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
is  "0 turns falls back to the default; 0900 reads as 900" "$caps" "50 900"
rm -f "$SANDBOX/docs/sprintbias/config.local"
# Sign-off: the breaker's own watchdog is the one timeout. BREAK_TIMEOUT=0
# (no limit) lets a slow breaker finish instead of killing it at once.
printf '# Task 310: Slow\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/310-slow.md"
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK_TIMEOUT=0 SPRINTBIAS_MODE=exec NO_COLOR=1 bash -c '
    source docs/sprintbias/lib.sh
    sprintbias_break_run() { sleep 2; printf "**Breaker**: 3 cases tried · 0 fixed · 0 filed\n" >> "$1"; }
    sprintbias_break_signoff 1 0 docs/tasks/review/310-slow.md' 2>&1)"
has "sign-off, timeout 0: the slow breaker finishes" "$out" "**Breaker**: 3 cases tried"
lacks "sign-off, timeout 0: not stopped at once" "$out" "did not finish"
# A hung breaker at sign-off is stopped at BREAK_TIMEOUT, stamped, and promote goes on.
printf '# Task 310: Slow\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/310-slow.md"
t0=$(date +%s)
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK_TIMEOUT=1 SPRINTBIAS_MODE=exec NO_COLOR=1 bash -c '
    source docs/sprintbias/lib.sh
    sprintbias_run() { sleep 30; }
    sprintbias_break_signoff 1 0 docs/tasks/review/310-slow.md; echo "rc=$?"' 2>&1)"
has "sign-off, hung breaker: reported, not blocking" "$out" "not run (timed out after 1s"
has "sign-off, hung breaker: returns 0" "$out" "rc=0"
has "sign-off, hung breaker: task stamped with the re-run" "$(cat "$SANDBOX/docs/tasks/review/310-slow.md")" "polish --break 310"
if [ $(( $(date +%s) - t0 )) -lt 15 ]; then ok "sign-off, hung breaker: stopped near BREAK_TIMEOUT"; else bad "sign-off, hung breaker: ran past BREAK_TIMEOUT"; fi
rm -f "$SANDBOX/docs/tasks/review/310-slow.md"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK -u SPRINTBIAS_BUDGET_AUDIT -u SPRINTBIAS_BUDGET_BREAK \
    bash -c 'source docs/sprintbias/lib.sh; echo "[$SPRINTBIAS_BUDGET_WORK|$SPRINTBIAS_BUDGET_AUDIT|$SPRINTBIAS_BUDGET_BREAK]"')"
is  "shipped config: no budget cap by default" "$caps" "[||]"
# A claude-code-tier run through a PATH-shimmed `claude` that logs its args,
# then lands the task like the stub. Budgets come from config.local only.
mkdir -p "$SANDBOX/bin"
printf '#!/usr/bin/env bash\necho "$*" >> docs/tmp/claude-args.log\nexec "%s" "$@"\n' "$STUB" > "$SANDBOX/bin/claude"
chmod +x "$SANDBOX/bin/claude"
run_capped() {
    rm -f "$SANDBOX/docs/tmp/claude-args.log"
    rm -f "$SANDBOX"/docs/tasks/{doing,review}/100-import.md
    printf '# Task 100: Import contacts\n\nDo the thing.\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Questions\n\n**Status: READY**\n' \
        > "$SANDBOX/docs/tasks/next/100-import.md"
    (cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK -u SPRINTBIAS_BUDGET_AUDIT -u SPRINTBIAS_BUDGET_BREAK PATH="$SANDBOX/bin:$PATH" \
        SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_PROVIDER=claude-code \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 NO_COLOR=1 \
        bash docs/sprintbias/scripts/work.sh "$@" >/dev/null 2>&1) || true
    cat "$SANDBOX/docs/tmp/claude-args.log" 2>/dev/null || true
}
printf 'BUDGET_WORK=5.00\nBUDGET_BREAK=2.50\n' > "$SANDBOX/docs/sprintbias/config.local"
args="$(run_capped 100)"
has "config.local BUDGET_WORK reaches the CLI" "$args" "--max-budget-usd 5.00"
has "the default turn cap reaches the breaker" "$args" "--max-turns 50"
has "config.local BUDGET_BREAK reaches the breaker" "$args" "--max-budget-usd 2.50"
args="$(run_capped 100 --max)"
has "work --max still runs the worker" "$args" "--output-format"
lacks "work --max: no budget sent to the CLI" "$args" "--max-budget-usd"
# --max clears every cap for the run, including the audit it launches.
printf 'BUDGET_WORK=5.00\nBUDGET_AUDIT=3.50\nBUDGET_BREAK=2.50\n' > "$SANDBOX/docs/sprintbias/config.local"
echo 'echo ok' > "$SANDBOX/t.sh"   # the audit scopes to files that exist
args="$(STUB_FILES=t.sh run_capped 100 --audit)"
has "config.local BUDGET_AUDIT reaches work --audit" "$args" "--max-budget-usd 3.50"
args="$(STUB_FILES=t.sh run_capped 100 --max --audit)"
lacks "work --max --audit: no budget sent to the audit" "$args" "--max-budget-usd"
if [ "$(count_of "$args" "--output-format")" -ge 3 ]; then ok "work --max --audit: worker, breaker and audit all ran"; else bad "work --max --audit: the audit never ran"; fi
rm -f "$SANDBOX/docs/sprintbias/config.local"
args="$(run_capped 100)"
lacks "no config: no budget sent to the CLI" "$args" "--max-budget-usd"
# The forms people write in config.local; 0 means no cap; a typo warns, uncapped.
budget_of() {
    printf 'BUDGET_WORK=%s\n' "$1" > "$SANDBOX/docs/sprintbias/config.local"
    (cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK bash -c 'source docs/sprintbias/lib.sh; echo "[$SPRINTBIAS_BUDGET_WORK]"' 2>&1)
}
is  "budget 5 reads as 5" "$(budget_of 5)" "[5]"
is  "budget \$5 reads as 5" "$(budget_of '$5')" "[5]"
is  "budget \"5.00\" reads as 5.00" "$(budget_of '"5.00"')" "[5.00]"
is  "budget with a trailing comment" "$(budget_of '5.00 # per task')" "[5.00]"
is  "budget with CRLF" "$(budget_of $'5.00\r')" "[5.00]"
is  "budget 0 is no cap" "$(budget_of 0)" "[]"
is  "budget 0.00 is no cap" "$(budget_of 0.00)" "[]"
out="$(budget_of five)"
has "budget typo warns" "$out" "not a dollar amount"
has "budget typo runs uncapped" "$out" "[]"
is  "budget \$ 5 reads as 5" "$(budget_of '$ 5')" "[5]"
is  "budget '5.00' reads as 5.00" "$(budget_of "'5.00'")" "[5.00]"
has "budget -5 warns" "$(budget_of -5)" "not a dollar amount"
# Child scripts re-source lib.sh; the typo warning shows once per run.
printf 'BUDGET_WORK=five\n' > "$SANDBOX/docs/sprintbias/config.local"
cp "$REPO/sprint.sh" "$SANDBOX/"
out="$(cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK -u _SPRINTBIAS_BUDGET_WARNED NO_COLOR=1 ./sprint.sh status 2>&1 || true)"
is  "budget typo warns once per run" "$(count_of "$out" "not a dollar amount")" "1"
is  "empty env beats config.local" "$(cd "$SANDBOX" && SPRINTBIAS_BUDGET_WORK= bash -c 'source docs/sprintbias/lib.sh; echo "[$SPRINTBIAS_BUDGET_WORK]"')" "[]"
rm -f "$SANDBOX/docs/sprintbias/config.local"
rm -f "$SANDBOX"/docs/tasks/{next,doing,review,done,blocked}/100-import.md
printf '# Task 300: Parse input\n\n**Plan**: 9\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/300-parse.md"
(cd "$SANDBOX" && STUB_COST=1.234 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/polish.sh --break 300 >/dev/null 2>&1) || true
is  "cost stamped on the Breaker line" "$(sprintbias_break_line "$SANDBOX/docs/tasks/review/300-parse.md")" '4 cases tried · 1 fixed · 0 filed · $1.23'
printf '# Task 307: Free run\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/307-free.md"
(cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/polish.sh --break 307 >/dev/null 2>&1) || true
is  "no cost reported: line left as written" "$(sprintbias_break_line "$SANDBOX/docs/tasks/review/307-free.md")" '4 cases tried · 1 fixed · 0 filed'
rm -f "$SANDBOX/docs/tasks/review/307-free.md"
# The board: #300 breaker-checked (plan 9), #301 unchecked, #303 breaker not run,
# #302 plan 9's human test. Fix tasks: #304 rejects #300, #305 rejects #301,
# #306 a human-test failure (plan 9 is checked).
printf '# Task 300: Parse input\n\n**Plan**: 9\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n**Breaker**: 10 cases tried · 3 fixed · 1 filed — trims input · $2.00\n' > "$SANDBOX/docs/tasks/review/300-parse.md"
printf '# Task 301: Save input\n\n**Plan**: none\n' > "$SANDBOX/docs/tasks/done/301-save.md"
printf '# Task 302: Human test\n\n**Owner**: human\n**Plan**: 9\n' > "$SANDBOX/docs/tasks/review/302-human-test.md"
printf '# Task 303: Load input\n\n**Breaker**: not run (crashed or timed out, 2026-10-11) — re-run: ./sprint.sh polish --break 303\n' > "$SANDBOX/docs/tasks/done/303-load.md"
printf '# Task 304: Fix #300: Parse input\n\n**Fixes**: #300\n**Plan**: 9\n' > "$SANDBOX/docs/tasks/backlog/304-fix.md"
printf '# Task 305: Fix #301: Save input\n\n**Fixes**: #301\n' > "$SANDBOX/docs/tasks/backlog/305-fix.md"
printf '# Task 306: Fix #302: empty file crashes\n\n**Fixes**: #302\n**Plan**: 9\n' > "$SANDBOX/docs/tasks/next/306-fix.md"
edges() { (cd "$SANDBOX" && NO_COLOR=1 bash docs/sprintbias/scripts/edges.sh "$@" 2>&1); }
out="$(edges || true)"
has "landed split: 1 checked, 2 unchecked (not run counts unchecked)" "$out" "Tasks landed (review/ + done/)              1   2"
has "escapes split: 2 past the breaker, 1 without" "$out" "Found by you (escaped)                      2   1"
has "reject escapes" "$out" "via promote --reject                      1   1"
has "human-test escapes count for a checked plan" "$out" "via a human test                          1   0"
has "breaker totals" "$out" "Breaker on 1 task(s): 10 cases tried · 3 fixed · 1 filed"
has "catch rate counts fixed + filed" "$out" "Catch rate: 67% — agents found 4, you found 2"
has "cost and cost per defect" "$out" 'Breaker cost: $2.00 over 1 run(s) · $0.50 per defect caught'
has "not-run count with the re-run command" "$out" "Breaker not run (crash, timeout or no line written): 1"
has "lists the escape from a reject" "$out" "#304 (rejected #300, backlog)"
has "lists the escape from a human test" "$out" "#306 (human test #302, next)"
lacks "an unchecked escape is not in the learn list" "$out" "#305 ("
has "no map: points at profile" "$out" "./sprint.sh profile"
out="$(edges plan:9 || true)"
has "plan scope" "$out" "Scope: plan 9"
has "plan scope drops other tasks" "$out" "Tasks landed (review/ + done/)              1   0"
printf '# Project map\n\n## Known edges\n\n- #300: empty file crashes\n- #301: BOM header\n\n## Commands\n\n- x\n' > "$SANDBOX/docs/project.md"
has "counts known edges in the map" "$(edges || true)" "Known edges in docs/project.md: 2"
rc=0; edges plan:x >/dev/null || rc=$?
is  "bad plan id: exits 2" "$rc" "2"
has "status --edges dispatches to the scorecard" "$(cd "$SANDBOX" && cp "$REPO/sprint.sh" . && NO_COLOR=1 bash sprint.sh status --edges 2>&1 || true)" "=== Edge cases: caught by agents vs found by you ==="
has "status --edges plan:N still scopes (task 509)" "$(cd "$SANDBOX" && NO_COLOR=1 bash sprint.sh status --edges plan:9 2>&1 || true)" "Scope: plan 9"
has "status <id> shows one task beside --edges" "$(cd "$SANDBOX" && NO_COLOR=1 bash sprint.sh status 300 2>&1 || true)" "▸ Task 300"
for _bad in foo -5 "12 extra"; do
  rc=0; _o="$(cd "$SANDBOX" && NO_COLOR=1 bash sprint.sh status $_bad 2>&1)" || rc=$?
  is  "status $_bad: exits 1" "$rc" "1"
  has "status $_bad: prints usage" "$_o" "Usage: ./sprint.sh status <id>"
done

echo "Test 10: parallel breakers never share a code file (lanes)"
L="$(mktemp -d)"
printf '# Task 1\n\n## Completed\n\n### Files changed\n- api/import.py\n- docs/guide.md\n\nTests run: `pytest api/shared.py`\n' > "$L/1.md"
printf '# Task 2\n\n## Completed\n\n### Files changed\n- `api/import.py` (edited)\n- web/page.tsx\n' > "$L/2.md"
printf '# Task 3\n\n## Completed\n\n### Files changed\n- docs/guide.md\n- web/other.tsx\n' > "$L/3.md"
printf '# Task 4\n\n## Completed\n\n### Files changed\n- api/shared.py\n' > "$L/4.md"
printf '# Task 5\n\nNo list.\n' > "$L/5.md"
printf '# Task 6\n\nNo list either.\n' > "$L/6.md"
printf '# Task 7\n\n## Completed\n\n### Files changed\n- web/page.tsx\n' > "$L/7.md"
lanes="$(sprintbias_break_lanes "$L"/{1,2,3,4,5,6,7}.md)"
is  "shared code file chains 1, 2 and 7 (longest lane first)" "$(sed -n 1p <<<"$lanes")" "0 1 6"
is  "tasks with no list share one lane" "$(grep -cx '4 5' <<<"$lanes")" "1"
is  "a shared .md file alone does not join a lane" "$(grep -cx '2' <<<"$lanes")" "1"
lacks "a path in prose after the list does not join a lane" "$lanes" "0 1 3"
is  "seven tasks make 4 lanes" "$(wc -l <<<"$lanes" | tr -d ' ')" "4"
# Bare path lines (the common form) count the same as list items.
printf '# Task 8\n\n## Completed\n\n### Files changed\ndocs/sprintbias/lib.sh\nsprint.sh\n' > "$L/8.md"
printf '# Task 9\n\n## Completed\n\n### Files changed\n- docs/sprintbias/help/_registry\n- `sprint.sh`\n' > "$L/9.md"
printf '# Task 10\n\n## Completed\n\n### Files changed\ndocs/sprintbias/help/_registry\n' > "$L/10.md"
is  "bare path lines join a lane, extensionless paths too" "$(sprintbias_break_lanes "$L"/{8,9,10}.md)" "0 1 2"
rm -rf "$L"

# ── #562: the breaker prompt builds under bash 3.2 for every KIND ───────
# A case pattern's ")" inside a heredoc's $(...) broke the prompt on macOS
# bash 3.2 and bash -n never sees it (heredoc substitutions parse at run
# time), so build the real prompt under /bin/bash with a stub sprintbias_run.
echo ""
echo "breaker prompt under bash 3.2 (#562)"
B32=/bin/bash
[ -x "$B32" ] || B32="$(command -v bash)"
BP="$(mktemp -d)"
printf '# Task 7: x\n\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' > "$BP/7-x.md"
for kind in "" test audit build bogus; do
    out="$(cd "$BP" && "$B32" -c '
        set -euo pipefail
        source "$1/lib.sh"
        sprintbias_run() { printf "%s\n" "$2"; }
        sprintbias_break_stamp_cost() { :; }
        SPRINTBIAS_BREAK_TIMEOUT=0 sprintbias_break_run "$2" /dev/stdout ${3:+"$3"}
    ' _ "$SRC" "$BP/7-x.md" "$kind" 2>&1)" && rc=0 || rc=$?
    label="kind '${kind:-none}'"
    is    "$label: break_run exits 0" "$rc" "0"
    lacks "$label: no syntax error" "$out" "syntax error"
    lacks "$label: no unbound variable" "$out" "unbound variable"
    has   "$label: breaker prompt sent" "$out" "You are the breaker"
    is    "$label: test policy line once" "$(count_of "$out" "$POLICY")" "1"
done
out="$(cd "$BP" && "$B32" -c 'source "$1/lib.sh"; sprintbias_run() { printf "%s\n" "$2"; }; sprintbias_break_stamp_cost() { :; }
    SPRINTBIAS_BREAK_TIMEOUT=0 sprintbias_break_run "$2" /dev/stdout build' _ "$SRC" "$BP/7-x.md" 2>&1)"
has "kind build: build policy line joins the prompt" "$out" "We build by"
rm -rf "$BP"
# Static guard: no case statement inside a $(...) in a shipped script.
scan="$(python3 - "$SRC" "$REPO/sprint.sh" <<'PY2'
import os, re, sys
paths = []
for a in sys.argv[1:]:
    if os.path.isdir(a):
        for d, _, fs in os.walk(a):
            paths += [os.path.join(d, f) for f in fs if f.endswith(".sh")]
    else:
        paths.append(a)
for p in paths:
    src = open(p, errors="replace").read()
    for m in re.finditer(r"\$\(", src):
        i = j = m.end(); depth = 1
        while j < len(src) and depth:
            depth += {"(": 1, ")": -1}.get(src[j], 0); j += 1
        if re.search(r"(^|[\s;(])case\s.*\sin\s+[^(\s]", src[i:j]):
            print("%s:%d" % (p, src[:m.start()].count("\n") + 1))
PY2
)"
is "no case statement inside \$(...) in shipped scripts" "$scan" ""

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
