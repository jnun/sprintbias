#!/usr/bin/env bash
# Test: what routes a finished task's landing (split from
# test-work-landing.sh so each runs under a minute).
#
#  11. Retired blocked/ (task 715): a decision, a budget stop, a new problem.
#  12. The worker's JSON result routes its landing (#694): REVIEW with no
#      ## Completed writes one from the summary; DECISION with no decision
#      ## Outcome writes one and holds the task on the person's decision task;
#      a missing or malformed result (no fence, a fence that is not JSON, no
#      verdict, an unknown word, two fences with the last not a result) gets
#      one resume asking for it, then doing/ stamped incomplete, even after
#      ## Completed; a task proven into review/ lands with no result, and the
#      journal records the missing result.
#  13. The Files landing step (#774): between Proof and Checks, one line
#      compares ### Files changed with Touching, Uses and Tests (a folder or
#      partial path covers what it holds); extras read findings and the task
#      still lands; shared files and the task's own file never count; no
#      list, or nothing declared, prints no Files line.
#
# Resume and stall (Tests 1–5) live in test-work-resume.sh; the shared setup
# in lib-work-landing.sh.
#
# Sandboxed in a temp dir with a stub CLI (the default profile, Test 9 the
# Claude profile); no live AI.
# Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-landing.sh"

echo "=== test-work-landing-route.sh ==="
echo ""
echo "11. Retired blocked/ (task 715): a decision, a budget stop and a new problem"
board715() {
    setup
    mkdir -p "$SANDBOX/docs/sprintbias" "$SANDBOX/docs/plans"
    cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$SANDBOX/docs/tasks/"
    printf 'TASK_ID=900\nPLAN_ID=3\n' > "$SANDBOX/docs/sprintbias.state"
    printf '# Plan 3: P\n\n**Status:** STARTED\n\n## Member tasks\n\n- #200 — Item 200\n' > "$SANDBOX/docs/plans/3-p.md"
    task next 200
    printf '\n**Plan**: 3\n**Depends on**: none\n' >> "$SANDBOX/docs/tasks/next/200-item.md"
}
board715
out="$(STUB_200=decision run_work)"
is "decision: the task returns to next/" "$(where 200)" "next"
is "decision: no blocked/ folder" "$([ -d "$SANDBOX/docs/tasks/blocked" ] && echo yes || echo no)" "no"
dec="$(ls "$SANDBOX"/docs/tasks/backlog/901-*.md 2>/dev/null | head -1)"
has "decision: filed as the person's task" "$(cat "$dec" 2>/dev/null)" "**Owner**: human"
has "decision: the question is its Safety hold" "$(cat "$dec" 2>/dev/null)" "**Safety hold**: Which vendor, A or B?"
has "decision: filed in the same plan" "$(cat "$SANDBOX/docs/plans/3-p.md")" "#901"
has "decision: the task Depends on it" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Depends on**: 901"
has "decision: the end report names it" "$out" "▸ Needs your attention"
has "decision: one next step for the person" "$out" "./sprint.sh ship --accept 901"
: > "$SANDBOX/docs/tmp/stub-calls"
out="$(run_work)"
is "decision: work skips the held task" "$(calls)" ""
pc="$( (cd "$SANDBOX" && bash "$REPO/docs/sprintbias/scripts/plan-check.sh" 3 </dev/null 2>&1); echo "rc=$?")"
has "decision: plan check reads the plan held" "$pc" "Plan state:  next (held on #901: Which vendor, A or B?)"
has "decision: plan check exits 3" "$pc" "rc=3"
board715; claude_stub
out="$(run_claude STUB_W=budget SPRINTBIAS_RETRIES=0)"
is "budget: the task returns to next/" "$(where 200)" "next"
has "budget: stamped budget" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Result**: budget"
has "budget: the report resumes it" "$out" "./sprint.sh work 200"
: > "$SANDBOX/docs/tmp/stub-calls"
STUB_200=done run_work >/dev/null
is "budget: the next work resumes it" "$(where 200)" "review"
board715
out="$(STUB_200=newproblem run_work)"
is "new problem: the task lands" "$(where 200)" "review"
has "new problem: listed for the person" "$out" "New problems filed to backlog/ this run:"
has "new problem: named by id and title" "$out" "#801 Login times out on slow links"

echo ""
echo "12. The worker's JSON result routes its landing (#694)"
setup; task next 200
out="$(STUB_200=silent STUB_RES=$'Built it.\n```json\n{"verdict": "REVIEW", "summary": "Built the importer."}\n```' run_work)"
is  "REVIEW, no ## Completed: lands in review/" "$(where 200)" "review"
has "…its ## Completed is written from the summary" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Summary**: Built the importer."
is  "…in one session" "$(calls | wc -l | tr -d ' ')" "1"
board715
out="$(STUB_200=silent STUB_RES=$'```json\n{"verdict": "DECISION", "summary": "Which region, EU or US?"}\n```' run_work)"
is  "DECISION, no ## Outcome: back to next/" "$(where 200)" "next"
has "…its decision ## Outcome is written" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Result**: decision"
has "…the summary is its Reason" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Reason**: Which region, EU or US?"
has "…held on the person's decision task" "$(cat "$SANDBOX/docs/tasks/next/200-item.md")" "**Depends on**: 901"
bad_results=(
    "no fence|VERDICT: REVIEW"
    $'a fence that is not JSON|```\nverdict: REVIEW\n```'
    $'no verdict|```json\n{"summary": "done"}\n```'
    $'an unknown word|```json\n{"verdict": "LANDED", "summary": "done"}\n```'
    $'two fences, the last not a result|```json\n{"verdict": "REVIEW"}\n```\nthen\n```sh\nbash t.sh\n```'
)
for c in "${bad_results[@]}"; do
    label="${c%%|*}"
    setup; task next 200
    out="$(STUB_RES="${c#*|}" run_work)"
    is  "$label: one resume (2 sessions)" "$(calls | wc -l | tr -d ' ')" "2"
    is  "$label: stays in doing/ though it wrote ## Completed" "$(where 200)" "doing"
    has "$label: stamped incomplete, no JSON result" "$(cat "$SANDBOX/docs/tasks/doing/200-item.md")" "run ended with no JSON result, after one resume"
done
has "the run says it resumes for the JSON result" "$out" "ended without its JSON result"
: > "$SANDBOX/docs/tmp/stub-calls"
out="$(run_work)"
is  "the next work resumes it (a session, not the doing/ sweep)" "$(calls | wc -l | tr -d ' ')" "1"
is  "…and its REVIEW result lands it" "$(where 200)" "review"
lacks "…with the incomplete stamp dropped" "$(cat "$SANDBOX/docs/tasks/review/200-item.md")" "**Result**: incomplete"
setup; task next 200
out="$(STUB_200=proven STUB_RES="" run_work)"
is  "proven into review/, no result: lands" "$(where 200)" "review"
is  "…with no resume" "$(calls | wc -l | tr -d ' ')" "1"
has "…the journal records the missing result" "$(cat "$SANDBOX"/docs/tmp/run-work-*.jsonl)" '"event":"result_missing","task":"200-item.md","folder":"review"'

echo "Test 13: the Files landing step checks changed files against declared ones (#774)"
declare_lines() {  # ID TOUCHING USES TESTS -> those lines on next/ task ID (empty skips one)
    local f="$SANDBOX/docs/tasks/next/$1-item.md"
    { [ -z "$2" ] || printf '\n**Touching:** %s\n' "$2"
      [ -z "$3" ] || printf '**Uses:** %s\n' "$3"
      [ -z "$4" ] || printf '**Tests**: %s\n' "$4"; } >> "$f"
}
FILESRE='^  (✓|⚠|·) Files: '
files_lines() { grep -cE "$FILESRE" <<<"$1" || true; }
setup; guide true; task next 200
declare_lines 200 "src/a.sh, scripts/run.sh" "lib/" "docs/tests/t-x.sh"
out="$(STUB_200=list STUB_LIST="src/a.sh tools/scripts/run.sh lib/b.sh docs/tests/t-x.sh CHANGELOG.md" run_work)"
is  "all declared: one Files line" "$(files_lines "$out")" "1"
has "…it passes (a folder and a partial path cover their files)" "$out" "✓ Files: pass — every changed file is declared"
is  "…between Proof and Checks" "$(grep -E '^  (✓|⚠|·) (Proof|Files|Checks):' <<<"$out" | sed -E 's/^  [^ ]+ ([A-Za-z]+):.*/\1/' | tr '\n' ' ')" "Proof Files Checks "
setup; guide true; task next 200
declare_lines 200 "src/a.sh" "" ""
out="$(STUB_200=list STUB_LIST="src/a.sh src/x.sh docs/y.md" run_work)"
is  "extras: one Files line" "$(files_lines "$out")" "1"
has "…naming every extra path" "$out" "⚠ Files: findings — not declared: src/x.sh, docs/y.md"
is  "…and the task still lands" "$(where 200)" "review"
lacks "…no repair round with no other task" "$out" "repair round 1 of 1"
setup; task next 200
declare_lines 200 "src/a.sh" "" ""
out="$(STUB_200=list STUB_LIST="CHANGELOG.md docs/tasks/doing/200-item.md" run_work)"
has "shared files and the task's own file: pass" "$out" "✓ Files: pass — every changed file is declared"
setup; task next 200
declare_lines 200 "src/a.sh" "" ""
out="$(run_work)"
is  "no ### Files changed list: no Files line" "$(files_lines "$out")" "0"
is  "…lands as before" "$(where 200)" "review"
setup; task next 200
out="$(STUB_200=list STUB_LIST="src/x.sh" run_work)"
is  "nothing declared: no Files line" "$(files_lines "$out")" "0"
is  "…lands as before" "$(where 200)" "review"


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
