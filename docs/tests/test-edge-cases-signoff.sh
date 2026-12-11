#!/usr/bin/env bash
# Test: the edge-case loop at sign-off (task 443, split from test-edge-cases.sh).
#
#   3. ship --reject appends a ## Known edges line to the project map (none
#      without a map); orient points at it; profile check ignores its paths and
#      warns past 15 lines.
#   4. The breaker rule starts from real use, re-decides, names filed tasks;
#      sign-off lifts each task's ### Edges found into ## Known edges, once.
#   5. polish --break runs the breaker alone on landed work (a task or a plan).
#   6. ship runs the breaker before sign-off; a lost proof goes back to next/,
#      a crash never blocks; BREAK=off, --no-break and emit skip it.
#   7. ship plan:N is sign-off only: no breaker even under BREAK=on.
#   8. One plan-target reader: plan N / plan:N is a plan, a bare number a task.
#
# Shares lib-edge-cases.sh with test-edge-cases.sh and test-edge-cases-caps.sh.
# Sandboxed with a stub CLI; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
# shellcheck source=lib-edge-cases.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-edge-cases.sh"

echo "=== test-edge-cases-signoff.sh ==="

echo "Test 3: ship --reject records a Known edge; profile check handles it"
setup
printf '# Task 200: Import contacts\n\n**Tests**: none\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' \
    > "$SANDBOX/docs/tasks/review/200-import.md"
printf '# Task 201: Export\n\n**Tests**: none\n\n## Completed\n' > "$SANDBOX/docs/tasks/review/201-export.md"
printf 'TASK_ID=300\n' > "$SANDBOX/docs/sprintbias.state"
out="$(cd "$SANDBOX" && bash docs/sprintbias/scripts/ship.sh --reject 201 "Exports drop the last row" 2>&1 || true)"
has   "no map: fix task still filed" "$out" "Next: shape and run the fix"
is    "no map: none created" "$([ -f "$SANDBOX/docs/project.md" ] && echo yes || echo no)" "no"
printf '# Project Profile\n\n## Code\n**Structure:** `docs/` docs\n\n**Checked:** 2026-10-10\n' > "$SANDBOX/docs/project.md"
O="$(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_orient')"
lacks "orient: no Known edges sentence without the section" "$O" "Known edges"
out="$(cd "$SANDBOX" && bash docs/sprintbias/scripts/ship.sh --reject 200 "Re-import: the same file imported twice duplicates contacts" 2>&1 || true)"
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
has "help work: joins Known edges at promote" "$WK" "joins the project map's \`## Known edges\` at ship"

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
has "single id: summary and next command" "$out" "▸ Breaker: 1 task(s) checked · 0 lost its proof — next: ./sprint.sh ship 300"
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
has "plan: next is plan check, then ship plan:N" "$out" "next: ./sprint.sh plan check 9   # then sign off: ./sprint.sh ship plan:9"
out="$(cd "$SANDBOX" && STUB_BREAK=unfixed SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/polish.sh --break 300 2>&1 || true)"
has "unfixed: counts the lost proof" "$out" "1 lost its proof"
rc=0; out="$(pol 303)" || rc=$?
is  "unlanded task: exits 1" "$rc" "1"
has "unlanded task: says land it first" "$out" "is not in review"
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
    bash docs/sprintbias/scripts/ship.sh "$@" 2>&1 </dev/null); }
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
    bash docs/sprintbias/scripts/ship.sh 402 2>&1 </dev/null)" && rc=0 || rc=$?
is  "lost proof: exits 1" "$rc" "1"
has "lost proof: says why and what to run" "$out" "the breaker found a failure it could not fix"
has "lost proof: next command" "$out" "Next: ./sprint.sh work"
has "lost proof: back to next/" "$(ls "$SANDBOX/docs/tasks/next/")" "402-load.md"
has "lost proof: Rework points at the Test log" "$(cat "$SANDBOX"/docs/tasks/next/402-load.md)" "the failure under ## Test log is fixed"
landed 403 crash
out="$(cd "$SANDBOX" && STUB_BREAK=crash SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash docs/sprintbias/scripts/ship.sh 403 2>&1 </dev/null || true)"
has "crash: warns, checked not run" "$out" "breaker did not finish — checked, not run"
has "crash: never blocks sign-off" "$(ls "$SANDBOX/docs/tasks/done/")" "403-crash.md"
has "crash: stamped so it is not re-run" "$(cat "$SANDBOX/docs/tasks/done/403-crash.md")" "**Breaker**: not run"
: > "$SANDBOX/docs/tmp/prompts.log"
landed 404 off
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/ship.sh 404 2>&1 </dev/null || true)"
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

echo "Test 7: ship plan:N is sign-off only: no breaker even under BREAK=on (polish breaks the plan)"
export SPRINTBIAS_BREAK=on
setup
rm -f "$SANDBOX/docs/tasks/next/100-import.md"
mkdir -p "$SANDBOX/docs/tests"; printf '#!/usr/bin/env bash\nexit 0\n' > "$SANDBOX/docs/tests/t.sh"
landed 420 member
printf '# Task 421: Human test for plan 12\n\n**Owner**: human\n**Plan**: 12\n\n## Signoff (human)\n\n- [ ] try it\n' > "$SANDBOX/docs/tasks/review/421-human-test.md"
printf '# Plan 12: Input\n\n**Status:** STARTED\n\n## Member tasks\n\n- #420 — member\n- #421 — human test\n' > "$SANDBOX/docs/plans/12-input.md"
printf '\n## Results\n\n<!-- sb:hint\n       - fail: an example inside a comment\n     -->\n' >> "$SANDBOX/docs/tasks/review/421-human-test.md"
out="$(prom plan:12 --dry-run || true)"
has "unpolished: --dry-run says ship polishes first" "$out" "ship polishes first"
is  "unpolished: no AI" "$(prompts)" ""
(cd "$SANDBOX" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh
  fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code); mkdir -p docs/tmp
  printf "%s %s\n" "${fp:--}" "2026-11-27 10:00" > docs/tmp/polish-plan-12.pass')
out="$(prom plan:12 --dry-run || true)"
has "plan dry-run: ends with the sign-off command" "$out" "(dry-run) Nothing moved. Sign off:  ./sprint.sh ship plan:12"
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
has "ship plan 31: plan mode" "$(prom plan 31 || true)" "ship plan:31"
out="$(prom 31)" && rc=0 || rc=$?
is  "ship 31 (no task): exits 1" "$rc" "1"
is  "ship 31: Did you mean" "$out" "No task 31. Did you mean: ./sprint.sh ship plan:31?"
lacks "ship 100 (both): no plan hint" "$(prom 100 || true)" "plan 100"
has "polish --break plan 31: plan target" "$(pol plan 31 || true)" "Plan 31 has no members in review"
out="$(pol 31)" && rc=0 || rc=$?
is  "polish --break 31 (no task): exits 1" "$rc" "1"
is  "polish --break 31: Did you mean" "$out" "No task 31. Did you mean: ./sprint.sh polish plan:31?"
mkdir -p "$SANDBOX/docs/crew"; printf '# Crew member: lea\n\n**Role**: lead\n' > "$SANDBOX/docs/crew/lea.md"
has "crew plan 31: plan target" "$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh lea plan 31 2>&1 || true)" "Your work is plan 31"
has "crew 31 (no task): Did you mean, with the member's name" "$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh lea 31 2>&1 || true)" "No task 31. Did you mean: ./sprint.sh crew lea plan:31?"
has "polish 31 (no task): Did you mean" "$(cd "$SANDBOX" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/polish.sh 31 2>&1 || true)" "No task 31. Did you mean: ./sprint.sh polish plan:31?"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
