#!/usr/bin/env bash
# Test: plan states at the edges (task 401) — a missing member, hand-written
# Fixes and proof forms, every standing at once, passive check and status,
# a human-test-only plan; plan start and plan check move person-only checks
# into the human test; plan check prints each cause record and why each other
# member is not landed, bare and by id agreeing on each cause class; work N
# gates an unvetted next/ task inline; a budget stop reads doing (paused);
# sprintbias_set_task_plan places **Plan** after **Created**. Split from
# test-plan-lifecycle.sh; shares lib-plan-lifecycle.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A worker's session runs with SPRINTBIAS_FAST set; the golden reads config.
unset SPRINTBIAS_FAST
# shellcheck source=lib-plan-lifecycle.sh
. "$(dirname "$0")/lib-plan-lifecycle.sh"

echo "=== test-plan-lifecycle-states.sh ==="

# --- Breaker (task 401): plan states, counts and flags at the edges ---

echo "Test: breaker — a missing member is the plan's cause, named after its folder word"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 130 STARTED "- [ ] #900 — a" "- [ ] #901 — gone" >/dev/null
land_task 900
out=$(plan_check 130)
assert_contains "missing member: doing, with the missing-file cause" "$out" "Plan state:  doing (#901 no task file)"
assert_contains "missing counted apart" "$out" "open 0 · in review 1 · signed off 0  (of 2) · missing 1"
assert_not_contains "no held-fix wording without a held member" "$out" "held member's fix"
assert_contains "result names the missing member" "$out" "#901"
out=$(plan_status)
assert_contains "status names the missing member" "$out" "plan 130  doing    Throwaway  (#901 no task file)"
assert_not_contains "status never reads a missing member as review" "$out" "plan 130  review"

echo "Test: breaker — hand-written **Fixes:** #N (colon inside the bold) is an open fix"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 131 STARTED "- [ ] #910 — a" >/dev/null
land_task 910
printf '# Task 911: fix\n\n**Fixes:** #910\n' > "$TMPDIR/docs/tasks/next/911-fix.md"
out=$(plan_check 131)
assert_contains "colon-inside Fixes keeps the plan doing" "$out" "Plan state:  doing ("
assert_contains "colon-inside Fixes is flagged" "$out" "#911 fixes #910 — in next/"
assert_contains "status reads doing on it too" "$(plan_status)" "plan 131  doing    Throwaway  (1 open fix, paused)"

echo "Test: breaker — Fixes: none, and a fix already in review/, flag nothing"
setup
make_plan 132 STARTED "- [ ] #920 — a" >/dev/null
land_task 920
printf '# Task 921: plain\n\n**Fixes**: none\n' > "$TMPDIR/docs/tasks/backlog/921-plain.md"
printf '# Task 922: fix\n\n**Fixes**: #920\n\n## Completed\n\n**Proof**: 2026-10-08 · bash t.sh · pass\n' > "$TMPDIR/docs/tasks/review/922-fix.md"
out=$(plan_check 132)
assert_contains "landed fix leaves the plan in review" "$out" "Plan state:  review "
assert_not_contains "no open-fix flag" "$out" "Open fix tasks"

echo "Test: breaker — one plan with every standing at once counts each in its place"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 133 STARTED "- [ ] #930 — a" "- [ ] #931 — b" "- [ ] #932 — c" "- [ ] #933 — d" "- [ ] #934 — e" "- [ ] #935 — f" >/dev/null
make_task 930 backlog; make_task 931 doing; make_task 932 next
land_task 933; make_task 934 done
printf '# Task 935: member\n\n## Completed\n\n**Proof**: 2026-10-08 · bash t.sh · fail\n' > "$TMPDIR/docs/tasks/review/935-member.md"
out=$(plan_check 133)
assert_contains "mixed counts" "$out" "open 3 · in review 1 · signed off 1  (of 6) · in review, unproven 1"
assert_contains "a failing proof line is unproven" "$out" "no **Proof**: line): #935"
assert_contains "status names the first cause" "$(plan_status)" "plan 133  doing    Throwaway  (#935 in review/ with no proof)"

echo "Test: breaker — hand-written proof variants still land"
setup
make_plan 134 STARTED "- [ ] #940 — a" >/dev/null
printf '# Task 940: member\n\n## Completed\n\n- **Proof:** 2026-10-08 · bash t.sh · PASS.\n' > "$TMPDIR/docs/tasks/review/940-member.md"
assert_contains "**Proof:** bullet, PASS. → review" "$(plan_check 134)" "Plan state:  review "

echo "Test: breaker — check and status twice leave a plan byte-identical; one member in next/ reads started"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
plan=$(make_plan 135 READY "- [ ] #950 — a" "- [ ] #951 — b")
make_task 950 backlog; make_task 951 next
before=$(cksum <"$plan")
out=$(plan_check 135); plan_check 135 >/dev/null; plan_status >/dev/null; plan_status >/dev/null
assert_contains "one member in next/ → next (started, old READY line ignored)" "$out" "Plan state:  next"
assert_eq "plan file unchanged after two runs of each" "$before" "$(cksum <"$plan")"

echo "Test: breaker — a plan whose only member is its human test reads as no agent work"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 136 STARTED "- [ ] #960 — human test" >/dev/null
printf '# Task 960: human test\n\n**Owner**: human\n\n## Results\n' > "$TMPDIR/docs/tasks/review/960-human.md"
out=$(plan_check 136)
assert_not_contains "no held-fix wording for a human-only plan" "$out" "held member's fix"
assert_contains "human test is named as the person's turn" "$out" "human test — yours to run"

echo "Test: plan start leaves each check in place; plan check moves a later one once landed"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
make_plan 141 READY "- [ ] #970 — a" "- [ ] #971 — b" >/dev/null
make_task 970 backlog; make_task 971 backlog
printf '\n## Signoff (human)\n\n- [ ] it glows\n' >> "$TMPDIR/docs/tasks/backlog/970-member.md"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 141 --commit-only </dev/null 2>&1) || true)
assert_contains "plan start counts the check for later" "$out" "Human test after the plan's tests: 1 check"
assert_contains "…and leaves it in its member" "$(cat "$TMPDIR/docs/tasks/next/970-member.md")" "it glows"
land_task 970; land_task 971; rm -f "$TMPDIR"/docs/tasks/next/97[01]-member.md
printf '\n## Signoff (human)\n\n- [ ] it glows\n' >> "$TMPDIR/docs/tasks/review/970-member.md"
plan_check 141 >/dev/null
ht=$(ls "$TMPDIR"/docs/tasks/review/*human-test* 2>/dev/null | head -1)
assert_contains "the landed plan's check is in the human test, tagged" "$(cat "${ht:-/dev/null}")" "- [ ] #970: it glows"
assert_not_contains "…and left its member" "$(cat "$TMPDIR/docs/tasks/review/970-member.md")" "it glows"
printf -- '- [ ] it hums\n' >> "$TMPDIR/docs/tasks/review/970-member.md"
plan_check 141 >/dev/null
assert_contains "plan check moves a check added later" "$(cat "$ht")" "- [ ] #970: it hums"
assert_not_contains "…out of the member" "$(cat "$TMPDIR/docs/tasks/review/970-member.md")" "it hums"
before=$(cksum <"$ht")
plan_check 141 >/dev/null
assert_eq "a second plan check writes nothing" "$before" "$(cksum <"$ht")"
setup
make_plan 142 READY "- [ ] #972 — a" >/dev/null
make_task 972 backlog
printf '\n## Signoff (human)\n\n- [ ] it glows\n' >> "$TMPDIR/docs/tasks/backlog/972-member.md"
plan_check 142 >/dev/null
assert_contains "plan check on a plan not yet started moves nothing" "$(cat "$TMPDIR/docs/tasks/backlog/972-member.md")" "- [ ] it glows"

echo "Test: plan check prints each cause record, then why each other member is not landed"
setup
make_plan 140 STARTED "- [ ] #900 — a" "- [ ] #901 — b" "- [ ] #902 — c" "- [ ] #903 — d" "- [ ] #904 — e" \
    "- [ ] #905 — f" "- [ ] #906 — g" "- [ ] #907 — h" "- [ ] #908 — i" "- [ ] #909 — j" >/dev/null
done_when='## Done when (automated)\n\n- [ ] The thing works `bash t.sh`\n'
printf "# Task 900: q\n\n**Depends on**: 911\n\n$done_when" > "$TMPDIR/docs/tasks/next/900-member.md"
printf "# Task 911: Decide for #900\n\n**Depends on**: none\n**Owner**: human\n**Safety hold**: Which port does the server use?\n**Dependents**: 900\n" > "$TMPDIR/docs/tasks/backlog/911-decide.md"
printf "# Task 901: defined\n\n**Depends on**: none\n\n$done_when" > "$TMPDIR/docs/tasks/backlog/901-member.md"
printf '# Task 902: raw\n\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ]\n' > "$TMPDIR/docs/tasks/backlog/902-member.md"
printf "# Task 903: waits\n\n**Depends on**: 904\n\n$done_when" > "$TMPDIR/docs/tasks/next/903-member.md"
printf "# Task 904: stalled\n\n**Depends on**: none\n**Crew**: dill\n\n$done_when" > "$TMPDIR/docs/tasks/doing/904-member.md"
touch -t 202601010000 "$TMPDIR/docs/tasks/doing/904-member.md"
printf "# Task 905: budget\n\n**Depends on**: none\n\n$done_when\n## Outcome\n**Result**: budget\n**Reason**: spent the BUDGET_WORK cap\n**At**: 2026-11-01\n" > "$TMPDIR/docs/tasks/doing/905-member.md"
printf "# Task 906: crash\n\n**Depends on**: none\n\n$done_when\n## Outcome\n**Result**: failed\n**Reason**: CLI exited 1\n**At**: 2026-11-01\n" > "$TMPDIR/docs/tasks/doing/906-member.md"
printf "# Task 907: loop\n\n**Depends on**: none\n**Reworked**: 2\n\n$done_when\n## Rework (round 2)\n\n**Why:** The login test still fails on an empty password.\n" > "$TMPDIR/docs/tasks/next/907-member.md"
printf "# Task 908: fresh\n\n**Depends on**: none\n\n$done_when" > "$TMPDIR/docs/tasks/doing/908-member.md"
land_task 909
out=$(plan_check 140)
assert_contains "A decision names its task and question" "$out" "#900   held: #911: Which port does the server use?"
assert_contains "Its fix is the person's accept" "$out" "→ ./sprint.sh ship --accept 911"
assert_contains "A defined backlog member is not in next/ yet" "$out" "#901   defined, not yet in next/"
assert_contains "The plan reads its folder word, held on the decision" "$out" "Plan state:  doing (held on #911: Which port does the server use?, +3 more)"
assert_contains "A placeholder Done when is named" "$out" "#902   not defined: its Done when is still the placeholder"
assert_contains "A dependency wait names the prerequisite and its folder" "$out" "#903   waits on #904 (doing/)"
assert_not_contains "A wait carries no command of its own" "$out" "./sprint.sh work 903"
assert_contains "A stale claim with no record is stalled" "$out" "#904   stalled: no live run, no stamp, untouched for"
assert_contains "A stalled claim names its crew holder" "$out" "(crew: dill)"
assert_contains "A budget stop reads paused, from its stamp" "$out" "#905   paused: last run ended budget: spent the BUDGET_WORK cap"
assert_not_contains "A budget stop is no cause" "$out" "#905   budget"
assert_contains "A crash is a failed cause" "$out" "#906   failed: CLI exited 1"
assert_contains "Sent back twice is a cause with its reason" "$out" "#907   sent-back: sent back 2 times; last: The login test still fails on an empty password."
assert_contains "A fresh claim no run holds is paused" "$out" "#908   paused, last change"
assert_not_contains "A fresh claim carries no command" "$out" "./sprint.sh work 908"
assert_not_contains "A landed member has no why line" "$(printf '%s\n' "$out" | sed -n '/Why it is not landed/,$p')" "#909"
assert_contains "A crash keeps its own command" "$out" "→ ./sprint.sh work 906"
assert_contains "A stalled claim keeps its own command" "$out" "→ ./sprint.sh work 904"
assert_contains "Sent back twice is talked through" "$out" "→ ./sprint.sh chat 907"
assert_contains "The result names the decision" "$out" "Plan 140 reads doing (held on #911: Which port does the server use?): 4 cause(s); answer the decision to release it."
assert_not_contains "No diagnosis runs" "$out" "Diagnosing"
assert_not_contains "No AI offer" "$out" "--why"
assert_not_contains "No line names plan fix yet" "$out" "plan fix"
assert_contains "It ends on the first cause's command" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh ship --accept 911"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 140 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "A plan held on a decision exits 3 (id)" "3" "$rc"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "A plan held on a decision exits 3 (bare)" "3" "$rc"
make_plan 141 STARTED "- [ ] #910 — a" >/dev/null
printf "# Task 910: ready\n\n**Depends on**: none\n\n$done_when" > "$TMPDIR/docs/tasks/next/910-member.md"
out=$(plan_check 141)
assert_contains "A ready task is named ready" "$out" "#910   ready; no run has taken it yet"
assert_not_contains "No unexplained hang-up, no diagnosis offer" "$out" "--why"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 141 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "A plan with no cause exits 0 (id)" "0" "$rc"

echo "Test: a human test already in done/ is not offered again"
setup
make_plan 142 STARTED "- [ ] #920 — a" "- [ ] #921 — human test" >/dev/null
land_task 920
printf '# Task 921: Human test for plan 142\n\n**Owner**: human\n' > "$TMPDIR/docs/tasks/done/921-human-test-for-plan-142.md"
assert_not_contains "plan check skips a signed-off human test" "$(plan_check 142)" "Run the human test #"

echo "Test: a '|' in free text stays in the reason"
setup
make_plan 143 STARTED "- [ ] #930 — a" >/dev/null
printf "# Task 930: pipe\n\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] Works \`bash t.sh\`\n\n## Outcome\n**Result**: failed\n**Reason**: exit 1 | grep foo\n**At**: 2026-11-01\n" > "$TMPDIR/docs/tasks/doing/930-member.md"
out=$(plan_check 143)
assert_contains "the reason keeps its '|'" "$out" "#930   failed: exit 1 | grep foo"
assert_contains "the command stays the plan's" "$out" "→ ./sprint.sh work 930"

echo "Test: the folder words for landed, signed off, and an unproven member"
setup
make_plan 144 STARTED "- [ ] #940 — a" >/dev/null
land_task 940
make_plan 145 STARTED "- [ ] #941 — a" >/dev/null
printf '# Task 941: m\n\n**Depends on**: none\n' > "$TMPDIR/docs/tasks/done/941-member.md"
make_plan 146 STARTED "- [ ] #942 — a" >/dev/null
printf '# Task 942: m\n\n**Depends on**: none\n' > "$TMPDIR/docs/tasks/review/942-member.md"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true)
assert_contains "landed reads review" "$out" "plan 144  review   Throwaway"
assert_contains "signed off reads done" "$out" "plan 145  done     Throwaway"
assert_contains "an unproven member reads doing with its cause" "$out" "plan 146  doing    Throwaway  (#942 in review/ with no proof)"
assert_not_contains "no '0 of N open'" "$out" "(0 of"
assert_contains "Next goes to the plan with a cause" "$out" "Next: ./sprint.sh plan check 146"

echo "Test: bare plan check exits 0 when no plan has a cause"
setup
make_plan 147 STARTED "- [ ] #943 — a" >/dev/null
land_task 943
make_plan 148 READY "- [ ] #944 — b" >/dev/null
make_task 944 backlog
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "bare check exits 0 with no cause" "0" "$rc"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 147 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "id check exits 0 on a landed plan" "0" "$rc"

# Bare and id must agree on every blocked class: bare walks counts first and
# only open members (task 505 breaker), the id report walks every member.
echo "Test: breaker — bare and id plan check agree on each cause class"
check_rc() { local rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh "$@" </dev/null >/dev/null 2>&1) || rc=$?; printf '%s' "$rc"; }
cause_case() {
    local name="$1" want="$2"
    assert_eq "$name: id exits $want" "$want" "$(check_rc 150)"
    assert_eq "$name: bare exits $want" "$want" "$(check_rc)"
}
fresh_pair() {
    setup
    make_plan 149 STARTED "- [ ] #949 — clean" >/dev/null; land_task 949
    make_plan 150 STARTED "- [ ] #950 — x" >/dev/null
}
fresh_pair; make_task 950 next 952; printf '# Task 952: d\n\n**Owner**: human\n**Safety hold**: Which vendor?\n' > "$TMPDIR/docs/tasks/backlog/952-decide.md"
cause_case "held on a decision" 3
fresh_pair; make_plan 150 STARTED "- [ ] #951 — gone" >/dev/null;    cause_case "missing file" 3
fresh_pair; make_task 950 review;                                    cause_case "review/ no proof" 3
fresh_pair; make_task 950 next; printf '**Reworked**: 2\n' >> "$TMPDIR/docs/tasks/next/950-member.md"
cause_case "sent back twice" 3
fresh_pair; make_task 950 doing; printf '\n## Outcome\n**Result**: failed\n**Reason**: boom\n' >> "$TMPDIR/docs/tasks/doing/950-member.md"
cause_case "failed run" 3
fresh_pair; make_task 950 doing; touch -t 202001010000 "$TMPDIR/docs/tasks/doing/950-member.md"
cause_case "stalled claim" 3
fresh_pair; make_task 950 doing;                                     cause_case "fresh claim" 0
# A hand claim (#602): an old file moved into doing/ keeps its mtime, but the
# move sets its ctime, so on the real claim clock it reads fresh.
fresh_pair; make_task 950 backlog; touch -t 202001010000 "$TMPDIR/docs/tasks/backlog/950-member.md"
mv "$TMPDIR/docs/tasks/backlog/950-member.md" "$TMPDIR/docs/tasks/doing/"
assert_eq "hand claim: id exits 0" "0" "$(_SPRINTBIAS_CLAIM_MTIME= check_rc 150)"
assert_eq "hand claim: bare exits 0" "0" "$(_SPRINTBIAS_CLAIM_MTIME= check_rc)"
out=$( (cd "$TMPDIR" && _SPRINTBIAS_CLAIM_MTIME= NO_COLOR=1 bash docs/sprintbias/scripts/plan-check.sh 150 </dev/null 2>&1) || true)
assert_not_contains "hand claim: plan check never reads it stalled" "$out" "#950   stalled"
out=$( (cd "$TMPDIR" && _SPRINTBIAS_CLAIM_MTIME= NO_COLOR=1 bash docs/sprintbias/scripts/status-task.sh 950 </dev/null 2>&1) || true)
assert_contains "hand claim: status <id> dates the last change to the move" "$out" "last change 0m ago"
fresh_pair; land_task 950; printf '**Reworked**: 3\n' >> "$TMPDIR/docs/tasks/review/950-member.md"
cause_case "landed after rework" 0
fresh_pair; make_task 950 next 949;                                  cause_case "waits on a landed dep" 0

# --- work N on an unvetted next/ task gates it inline (#708: gate retired) ---
echo "Test: work N gates an unvetted next/ task through gate-lib.sh, then works it"
# The stub: as the gate it stamps STUB_GATE (READY by default); as the worker it
# writes ## Completed with a proof line and logs "work".
_gate_stub() {
    cat > "$TMPDIR/stub" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
g="$(printf '%s\n' "$prompt" | sed -n 's/^The task file is at: \(.*\) — read it first\.$/\1/p' | head -1)"
if [ -n "$g" ] && [ -f "$g" ]; then
  v="${STUB_GATE:-READY}"
  printf '\n## Questions\n\n**Status: %s**\n\n### Questions for the developer\nNone — task is fully defined.\n' "$v" >> "$g"
  echo gate >> stub.log
  . "$STUB_LIB" --stub; stub_end "$v"
  exit 0
fi
f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
[ -n "$f" ] && printf '\n## Completed\n\n**Summary**: did it\n\n**Proof**: 2026-11-29 · true · pass\n' >> "$f"
echo work >> stub.log
. "$STUB_LIB" --stub; stub_end REVIEW
STUB
    chmod +x "$TMPDIR/stub"
}
# Its ## Grounding carries all six lines (#760 added Touching and Uses), so the
# gate grades it with no grounding-repair session in between.
_vetted_shape() {  # _vetted_shape ID → a next/ task the gate can grade READY
    printf '# Task %s: member\n\n**Depends on**: none\n\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] it works (`true`)\n\n## Grounding\n\n**Touching:** src/app.sh\n**Uses:** none\n**Sources:** none\n**Standards:** None — no design calls.\n**Terms:**\n- None.\n**Conflicts:**\n- None found.\n' "$1" \
        > "$TMPDIR/docs/tasks/next/$1-member.md"
}
_work_n() {  # _work_n ID [ENV…] → the run's output
    local id="$1"; shift
    (cd "$TMPDIR" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMPDIR/stub" SPRINTBIAS_BREAK=off NO_COLOR=1 "$@" \
        bash docs/sprintbias/scripts/work.sh "$id" </dev/null 2>&1) || true
}
setup; _gate_stub; _vetted_shape 600
out="$(_work_n 600)"
assert_contains "unvetted next/: screened through the gate" "$out" "no READY stamp — screening it through the readiness check"
assert_not_contains "unvetted next/: no pointer to the retired gate" "$out" "sprint.sh gate"
assert_eq "unvetted next/: the gate ran, then the worker" "gate work" "$(tr '\n' ' ' < "$TMPDIR/stub.log" | sed 's/ $//')"
assert_eq "unvetted next/: READY task worked to review/" "true" "$([ -f "$TMPDIR/docs/tasks/review/600-member.md" ] && echo true || echo false)"
setup; _gate_stub; _vetted_shape 601
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
printf 'TASK_ID=700\nPLAN_ID=1\n' > "$TMPDIR/docs/sprintbias.state"
out="$(_work_n 601 STUB_GATE=BLOCKED)"
assert_eq "an older gate's BLOCKED: the task stays in next/" "true" "$([ -f "$TMPDIR/docs/tasks/next/601-member.md" ] && echo true || echo false)"
assert_eq "an older gate's BLOCKED: no blocked/ folder" "false" "$([ -d "$TMPDIR/docs/tasks/blocked" ] && echo true || echo false)"
_dec="$(ls "$TMPDIR"/docs/tasks/backlog/*-decide-for-601-*.md 2>/dev/null | head -1)"
assert_eq "an older gate's BLOCKED: a decision task is filed in backlog/" "true" "$([ -n "$_dec" ] && echo true || echo false)"
assert_contains "the decision task is the person's" "$(cat "$_dec" 2>/dev/null)" "**Owner**: human"
assert_contains "the decision task holds the task" "$(cat "$_dec" 2>/dev/null)" "**Safety hold**:"
assert_contains "the task Depends on its decision" "$(cat "$TMPDIR/docs/tasks/next/601-member.md")" "**Depends on**: $(basename "$_dec" | cut -d- -f1)"
assert_eq "an older gate's BLOCKED: no worker session" "gate" "$(tr -d '\n' < "$TMPDIR/stub.log")"
assert_contains "an older gate's BLOCKED: names the person's step" "$out" "ship --accept $(basename "$_dec" | cut -d- -f1)"

echo "Test: a budget stop in next/ reads the plan doing (paused), no cause"
setup
make_plan 160 STARTED "- [ ] #960 — a" "- [ ] #961 — b" >/dev/null
printf "# Task 960: budget\n\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] \`true\`\n\n## Outcome\n**Result**: budget\n**Reason**: hit the cap\n**At**: 2026-11-01\n" > "$TMPDIR/docs/tasks/next/960-member.md"
make_task 961 next
out=$(plan_check 160)
assert_contains "budget stop: doing, paused" "$out" "Plan state:  doing (2 of 2 open, paused)"
assert_not_contains "budget stop: no cause" "$out" "Needs you:"

echo "Test: an older task with no **Plan** and no **Docs** field takes **Plan** after **Created** (task 713)"
_old="$(mktemp -d)"
printf '# Task 70: old\n\n**Feature**: none\n**Created**: 2025-01-01\n**Depends on**: none\n' > "$_old/70-old.md"
printf '# Task 71: older\n\n**Created**: 2025-01-01\n**Docs**: none\n**Depends on**: none\n' > "$_old/71-older.md"
printf '# Task 72: no fields\n\nJust prose.\n' > "$_old/72-bare.md"
_rc=0
(cd "$_old" && bash -c '. "$1/lib.sh" && sprintbias_set_task_plan 70-old.md 48 >/dev/null && sprintbias_set_task_plan 71-older.md 48 >/dev/null && { sprintbias_set_task_plan 72-bare.md 48 >/dev/null; echo "rc=$?" > rc; }' _ "$SPRINTBIAS_SRC") || _rc=$?
assert_eq "older task: the helper runs" "0" "$_rc"
assert_eq "no Plan, no Docs: Plan lands right after Created" "**Created**: 2025-01-01|**Plan**: 48|**Depends on**: none" "$(sed -n '4,6p' "$_old/70-old.md" | paste -sd'|' -)"
assert_eq "an old Docs field: Plan still lands after Created" "**Created**: 2025-01-01|**Plan**: 48|**Docs**: none" "$(sed -n '3,5p' "$_old/71-older.md" | paste -sd'|' -)"
assert_eq "a second run leaves one Plan line" "1" "$( (cd "$_old" && bash -c '. "$1/lib.sh" && sprintbias_set_task_plan 70-old.md 48' _ "$SPRINTBIAS_SRC" >/dev/null); grep -c '^\*\*Plan\*\*:' "$_old/70-old.md")"
assert_eq "no Created anchor: the helper refuses and writes nothing" "rc=1|0" "$(cat "$_old/rc")|$(grep -c 'Plan' "$_old/72-bare.md" || true)"
rm -rf "$_old"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
