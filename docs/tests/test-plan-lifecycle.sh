#!/usr/bin/env bash
# Test: plan lifecycle — plan state from the members' folders + plan done audit/delete
# Covers task 290 SC1 and task 716:
#   - plan start writes no status line; a plan's state reads from its members'
#     folders, and an old **Status:** line (DRAFT, READY, STARTED) is ignored
#   - plan done refuses (exit 1, plan intact) when any member is not in done/
#   - plan done retires the plan file into a docs/history/ record when every
#     member is in done/ (task 421: record shape, summaries, refusal, failure)
#   - plan done dedups a member id listed twice (harmless when its one file is done/)

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A worker's session runs with SPRINTBIAS_FAST set; the golden reads config.
unset SPRINTBIAS_FAST
# shellcheck source=lib-plan-lifecycle.sh
. "$(dirname "$0")/lib-plan-lifecycle.sh"

echo "=== test-plan-lifecycle.sh ==="

# --- Test 1: plan start leaves the plan file's lines as they are (task 716) ---
echo "Test 1: plan start writes no status line; an old one is left as it is"
setup
make_plan 100 READY "- [ ] #500 — member" >/dev/null
make_task 500 backlog
plan="$TMPDIR/docs/plans/100-throwaway.md"
before="$(cat "$plan")"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 100 --commit-only >/dev/null 2>&1)
assert_eq "Member promoted into next/" "true" "$([ -f "$TMPDIR/docs/tasks/next/500-member.md" ] && echo true || echo false)"
assert_eq "Plan file untouched by start (old **Status:** line ignored, not migrated)" "$before" "$(cat "$plan")"
# A plan with no status line at all (today's template) starts the same way.
make_plan 99 READY "- [ ] #499 — member" >/dev/null
grep -v '^\*\*Status:\*\*' "$TMPDIR/docs/plans/99-throwaway.md" > "$TMPDIR/p99" && mv "$TMPDIR/p99" "$TMPDIR/docs/plans/99-throwaway.md"
make_task 499 backlog
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 99 --commit-only >/dev/null 2>&1)
assert_eq "Plan with no status line starts" "true" "$([ -f "$TMPDIR/docs/tasks/next/499-member.md" ] && echo true || echo false)"
assert_eq "No status line written" "0" "$(grep -c '^\*\*Status:\*\*' "$TMPDIR/docs/plans/99-throwaway.md" || true)"

# --- Test 2: plan done refuses when a member is not in done/ ---
echo "Test 2: plan done exits non-zero and leaves the plan intact when a member is outside done/"
setup
plan=$(make_plan 101 STARTED "- [x] #501 — done member" "- [x] #502 — review member")
make_task 501 done
make_task 502 review    # in review/, not done/ → must fail
if (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh done 101 >/dev/null 2>&1); then
    echo "  FAIL: plan done should exit non-zero with a member in review/"; FAIL=$((FAIL + 1))
else
    echo "  PASS: plan done exits non-zero with a member in review/"; PASS=$((PASS + 1))
fi
assert_eq "Plan file left intact on failure" "true" "$([ -f "$plan" ] && echo true || echo false)"

# --- Test 3: plan done removes the plan when every member is in done/ ---
echo "Test 3: plan done removes the plan file once every member is in done/"
setup
plan=$(make_plan 102 STARTED "- [x] #503 — a" "- [x] #504 — b")
make_task 503 done
make_task 504 done
if (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh done 102 >/dev/null 2>&1); then
    echo "  PASS: plan done exits zero when all members are in done/"; PASS=$((PASS + 1))
else
    echo "  FAIL: plan done should exit zero when all members are in done/"; FAIL=$((FAIL + 1))
fi
assert_eq "Plan file removed on full pass" "true" "$([ -f "$plan" ] && echo false || echo true)"

# --- Test 4: plan done dedups a member id listed twice ---
echo "Test 4: a member id listed twice is deduped, not treated as two required files"
setup
plan=$(make_plan 103 STARTED "- [x] #505 — first mention" "- [x] #505 grep report — duplicate mention")
make_task 505 done   # ONE file for the id that appears on two member lines
if (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh done 103 >/dev/null 2>&1); then
    echo "  PASS: plan done passes with a deduped duplicate member id"; PASS=$((PASS + 1))
else
    echo "  FAIL: duplicate member id should dedup to one required file"; FAIL=$((FAIL + 1))
fi
assert_eq "Plan file removed after dedup pass" "true" "$([ -f "$plan" ] && echo false || echo true)"

# --- Test 5: a started plan's re-run demotes unvetted next/ → backlog (self-heal) ---
echo "Test 5: unstamped next/ member is demoted to backlog on plan start"
setup
make_plan 104 STARTED "- [ ] #506 — member" >/dev/null
make_task 506 next
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 104 --commit-only 2>&1) || {
    echo "  FAIL: plan start on a started plan should exit 0 non-interactively"
    echo "$out"
    FAIL=$((FAIL + 1))
    out=""
}
if [ -n "$out" ]; then
    assert_contains "A member in next/ reads started" "$out" "already started"
    assert_contains "Demotes unvetted next/ to backlog" "$out" "in next/ unvetted → backlog/"
    assert_eq "File left next/" "false" \
      "$([ -f "$TMPDIR/docs/tasks/next/506-member.md" ] && echo true || echo false)"
    assert_eq "File now in backlog/" "true" \
      "$([ -f "$TMPDIR/docs/tasks/backlog/506-member.md" ] && echo true || echo false)"
fi

# --- Test 6: an old **Status:** DRAFT line reads as no line (task 716) ---
echo "Test 6: non-interactive plan start starts an all-backlog plan with an old DRAFT line"
setup
make_plan 105 DRAFT "- [ ] #507 — member" >/dev/null
make_task 507 backlog
if out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 105 --commit-only 2>&1); then
    echo "  PASS: non-interactive start of an old DRAFT plan exits zero"; PASS=$((PASS + 1))
else
    echo "  FAIL: an old DRAFT line should not stop plan start"; echo "$out"; FAIL=$((FAIL + 1))
fi
assert_eq "Member moved to next/" "true" "$([ -f "$TMPDIR/docs/tasks/next/507-member.md" ] && echo true || echo false)"
assert_not_contains "First start, not a re-run" "$out" "already started"
# A re-run of plan start on the now-started plan reads started and moves nothing back.
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 105 --commit-only 2>&1) || true
assert_contains "Re-run on a started plan reads started" "$out" "already started"
assert_eq "Re-run writes no status line either" "DRAFT" \
  "$(grep -m1 '^\*\*Status:\*\*' "$TMPDIR/docs/plans/105-throwaway.md" | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')"

# --- Test 7: stamped READY next/ member stays put ---
echo "Test 7: next/ member already stamped READY stays in next/"
setup
make_plan 106 STARTED "- [ ] #508 — ready member" >/dev/null
make_task 508 next none READY
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 106 --commit-only 2>&1) || {
    echo "  FAIL: plan start should exit 0 for stamped next/ member"
    echo "$out"
    FAIL=$((FAIL + 1))
    out=""
}
if [ -n "$out" ]; then
    assert_contains "Notices a vetted member in next/" "$out" "already in next/: "
    assert_eq "Stamped READY stays in next/" "true" \
      "$([ -f "$TMPDIR/docs/tasks/next/508-member.md" ] && echo true || echo false)"
    assert_eq "Stamped READY not demoted to backlog/" "false" \
      "$([ -f "$TMPDIR/docs/tasks/backlog/508-member.md" ] && echo true || echo false)"
fi

# --- Test 8: large plan promotes every member (no hard cap); warn over 10 ---
echo "Test 8: plan start promotes all members (12) and soft-warns over 10"
setup
_bullets=()
for i in $(seq 600 611); do
  make_task "$i" backlog
  _bullets+=("- [ ] #$i — member $i")
done
make_plan 107 READY "${_bullets[@]}" >/dev/null
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 107 --commit-only 2>&1) || {
  echo "  FAIL: plan start on 12-member plan should exit 0"
  echo "$out"
  FAIL=$((FAIL + 1))
  out=""
}
if [ -n "$out" ]; then
  assert_contains "Soft-warns when member count exceeds 10" "$out" "has 12 members"
  assert_contains "Names no hard cap" "$out" "no hard member cap"
  _moved=0
  for i in $(seq 600 611); do
    [ -f "$TMPDIR/docs/tasks/next/${i}-member.md" ] && _moved=$((_moved + 1))
  done
  assert_eq "All 12 members promoted into next/" "12" "$_moved"
  assert_contains "Summary names total member count" "$out" "12 members"
fi

# --- Test 9: member depending on outside-plan backlog dep is held ---
echo "Test 9: member with Depends on outside the plan (backlog) stays in backlog/"
setup
make_plan 108 READY "- [ ] #620 — dependent" >/dev/null
make_task 620 backlog "630"
make_task 630 backlog   # prereq exists but is NOT a plan member
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 108 --commit-only 2>&1) || {
  echo "  FAIL: plan start should exit 0 when holding an unworkable member"
  echo "$out"
  FAIL=$((FAIL + 1))
  out=""
}
if [ -n "$out" ]; then
  assert_contains "Hold message names deps not in sprint" "$out" "held (deps not in next/)"
  assert_contains "Hold message names the outside dep" "$out" "#630 (backlog/)"
  assert_eq "Dependent left in backlog/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/backlog/620-member.md" ] && echo true || echo false)"
  assert_eq "Dependent not promoted to next/" "false" \
    "$([ -f "$TMPDIR/docs/tasks/next/620-member.md" ] && echo true || echo false)"
  assert_eq "Outside dep left untouched in backlog/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/backlog/630-member.md" ] && echo true || echo false)"
fi

# --- Test 10: co-promote members that depend on each other both enter next/ ---
echo "Test 10: co-promote A→B both in the plan both land in next/"
setup
make_plan 109 READY "- [ ] #640 — prereq" "- [ ] #641 — dependent" >/dev/null
make_task 640 backlog none
make_task 641 backlog "640"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 109 --commit-only 2>&1) || {
  echo "  FAIL: plan start should exit 0 for co-promote chain"
  echo "$out"
  FAIL=$((FAIL + 1))
  out=""
}
if [ -n "$out" ]; then
  assert_eq "Prereq promoted to next/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/next/640-member.md" ] && echo true || echo false)"
  assert_eq "Dependent co-promoted to next/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/next/641-member.md" ] && echo true || echo false)"
fi

# --- Test 11: dep already in next/ allows dependent promote ---
echo "Test 11: dependent promotes when its dep is already READY in next/"
setup
make_plan 110 READY "- [ ] #650 — dependent" >/dev/null
make_task 650 backlog "651"
make_task 651 next none READY
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 110 --commit-only 2>&1) || {
  echo "  FAIL: plan start should exit 0 when dep is already in next/"
  echo "$out"
  FAIL=$((FAIL + 1))
  out=""
}
if [ -n "$out" ]; then
  assert_eq "Dependent promoted because dep is in next/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/next/650-member.md" ] && echo true || echo false)"
  assert_eq "Existing dep stayed in next/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/next/651-member.md" ] && echo true || echo false)"
fi

# --- Test 12: READY next/ member demoted when dep sits in backlog outside ---
echo "Test 12: READY next/ member with outside backlog dep is demoted"
setup
make_plan 111 STARTED "- [ ] #660 — dependent" >/dev/null
make_task 660 next "661" READY
make_task 661 backlog
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 111 --commit-only 2>&1) || {
  echo "  FAIL: plan start should exit 0 when demoting unworkable next/ member"
  echo "$out"
  FAIL=$((FAIL + 1))
  out=""
}
if [ -n "$out" ]; then
  assert_contains "Demotes next/ member with outside dep" "$out" "demoted next/ → backlog/"
  assert_eq "Dependent demoted to backlog/" "true" \
    "$([ -f "$TMPDIR/docs/tasks/backlog/660-member.md" ] && echo true || echo false)"
  assert_eq "Dependent no longer in next/" "false" \
    "$([ -f "$TMPDIR/docs/tasks/next/660-member.md" ] && echo true || echo false)"
fi

# --- Test: plan start accepts --model (pin for gate; no silent ignore) ---
echo "Test: plan start --model is accepted with --commit-only (no AI)"
setup
make_plan 110 READY "- [ ] #710 — member" >/dev/null
make_task 710 backlog
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 110 --commit-only --model claude-opus-4-8 2>&1) && rc=0 || rc=$?
assert_eq "plan start --model --commit-only exits 0" "0" "$rc"
assert_eq "Member still promoted with --model present" "true" \
  "$([ -f "$TMPDIR/docs/tasks/next/710-member.md" ] && echo true || echo false)"
# Unknown flag must fail loudly (regression: --model used to be silently dropped).
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 110 --commit-only --not-a-flag 2>&1) && rc=0 || rc=$?
assert_eq "Unknown flag exits non-zero" "1" "$rc"
assert_contains "Unknown flag names itself" "$out" "Unknown flag"

# --model without a value must fail.
setup
make_plan 111 READY "- [ ] #711 — member" >/dev/null
make_task 711 backlog
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 111 --commit-only --model 2>&1) && rc=0 || rc=$?
assert_eq "--model without id exits non-zero" "1" "$rc"
assert_contains "--model needs a model id" "$out" "--model needs a model id"

# --- newplan backlog: every unplanned backlog task, no status line ---
echo "Test: newplan <name> backlog binds unplanned backlog tasks; the plan reads backlog"
setup
cp "$SPRINTBIAS_SRC/../plans/.TEMPLATE-plan.md" "$TMPDIR/docs/plans/"
printf 'TASK_ID=12\nPLAN_ID=4\n' \
  > "$TMPDIR/docs/sprintbias.state"
for _i in 10 3; do printf '# Task %s: thing\n\n**Plan**: none\n' "$_i" > "$TMPDIR/docs/tasks/backlog/${_i}-thing.md"; done
printf '# Task 12: planned\n\n**Plan**: 2\n' > "$TMPDIR/docs/tasks/backlog/12-planned.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Clear the backlog" backlog </dev/null 2>&1) || true
_pf=$(ls "$TMPDIR"/docs/plans/5-*.md 2>/dev/null | head -1)
assert_contains "binds unplanned members lowest first" "$out" "Members: 3 10"
assert_eq "skips a task already in a plan" "0" "$(grep -c '#12' "$_pf" || true)"
assert_eq "member lines sit under ## Member tasks, before ## Signoff" "- #3 — thing" \
  "$(awk '/^## Member tasks/ { m = 1 } /^## Signoff/ { m = 0 } m && /^- #/ { print; exit }' "$_pf")"
assert_eq "plan with bound members carries no status line" "0" "$(grep -c '^\*\*Status:\*\*' "$_pf" || true)"
assert_eq "plan with all members in backlog/ reads backlog (plan start or work plan N starts it)" "backlog" \
  "$(cd "$TMPDIR" && . docs/sprintbias/lib.sh && sprintbias_plan_state "$_pf")"
rc=0
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Again" backlog </dev/null 2>&1) || rc=$?
assert_eq "nothing unplanned left exits non-zero" "1" "$rc"
assert_contains "says why" "$out" "no tasks outside a plan"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Empty" </dev/null 2>&1) || true
assert_eq "plan created empty carries no status line" "0" \
  "$(cat "$TMPDIR"/docs/plans/6-*.md | grep -c '^\*\*Status:\*\*' || true)"
assert_eq "an empty plan reads empty (nothing for work to start)" "empty" \
  "$(cd "$TMPDIR" && . docs/sprintbias/lib.sh && sprintbias_plan_state "$(ls docs/plans/6-*.md)")"

# --- follow-ups: plan done names them, newplan from:N groups them ---
echo "Test: plan done points at follow-ups; newplan from:N groups only those"
setup
cp "$SPRINTBIAS_SRC/../plans/.TEMPLATE-plan.md" "$TMPDIR/docs/plans/"
printf 'TASK_ID=22\nPLAN_ID=24\n' \
  > "$TMPDIR/docs/sprintbias.state"
printf '# Plan 24: Tighten login\n\n**Status:** STARTED\n\n## Members\n- [x] #5 — a\n' > "$TMPDIR/docs/plans/24-tighten-login.md"
printf '# Task 5: a\n\n**Plan**: 24\n' > "$TMPDIR/docs/tasks/done/5-a.md"
printf '# Task 21: rework\n\n**Plan**: none\n**From plan**: 24\n' > "$TMPDIR/docs/tasks/backlog/21-rework.md"
printf '# Task 22: enh\n\n**Plan**: none\n**From plan**: 24\n' > "$TMPDIR/docs/tasks/next/22-enh.md"
printf '# Task 23: other\n\n**Plan**: 30\n**From plan**: 24\n' > "$TMPDIR/docs/tasks/backlog/23-other.md"
printf '# Task 9: unrelated\n\n**Plan**: none\n' > "$TMPDIR/docs/tasks/backlog/9-unrelated.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 24 </dev/null 2>&1) || true
assert_contains "plan done counts follow-ups" "$out" "2 follow-up task(s) came out of this plan"
assert_contains "plan done prints the grouping command" "$out" 'newplan "Tighten login — follow-ups" from:24'
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Tighten login — follow-ups" from:24 </dev/null 2>&1) || true
assert_contains "from:N binds only plan 24's unbound follow-ups" "$out" "Members: 21 22"
rc=0
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Again" from:24 </dev/null 2>&1) || rc=$?
assert_eq "from:N with nothing left exits non-zero" "1" "$rc"

# --- Plan states (plan 28 Policy): open / landed / signed off, computed ---

echo "Test: every member landed → review, three counts, never stalled; plan done refuses"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
plan=$(make_plan 120 STARTED "- [ ] #820 — a" "- [ ] #821 — b")
before=$(cat "$plan")
land_task 820; land_task 821
out=$(plan_check 120)
assert_contains "plan check reads review" "$out" "Plan state:  review "
assert_contains "plan check prints the three counts" "$out" "open 0 · in review 2 · signed off 0  (of 2)"
assert_contains "plan check points at sign-off" "$out" "reads review: every member in review"
out=$(plan_status)
assert_contains "status reads review" "$out" "plan 120  review   Throwaway"
assert_eq "state is computed, latch unchanged" "STARTED" "$(latch_of "$plan")"
assert_eq "plan check and status write nothing into the plan" "$before" "$(cat "$plan")"
if (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh done 120 >/dev/null 2>&1); then
    echo "  FAIL: plan done must refuse a plan that is landed but not signed off"; FAIL=$((FAIL + 1))
else
    echo "  PASS: plan done refuses a landed plan (needs done/)"; PASS=$((PASS + 1))
fi

echo "Test: a member landed after an early session end reads landed, not failed (#630)"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 126 STARTED "- [ ] #826 — a" >/dev/null
land_task 826
printf '\n## Outcome\n**Result**: review\n**Reason**: session ended crashed (exit 3)\n**At**: 2026-11-18\n' \
    >> "$TMPDIR/docs/tasks/review/826-member.md"
out=$(plan_check 126)
assert_contains "early-end member: plan reads review" "$out" "Plan state:  review "
assert_contains "early-end member: counted landed" "$out" "open 0 · in review 1 · signed off 0  (of 1)"
if grep -q "failed" <<<"$out"; then
    echo "  FAIL: early-end member must not read failed"; FAIL=$((FAIL + 1))
else
    echo "  PASS: early-end member never reads failed"; PASS=$((PASS + 1))
fi
assert_contains "early-end member: status reads review" "$(plan_status)" "plan 126  review   Throwaway"

echo "Test: review/ without proof → the folder word plus the cause, flagged in review, unproven"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 121 STARTED "- [ ] #830 — a" "- [ ] #831 — b" "- [ ] #832 — c" >/dev/null
land_task 830
make_task 831 review
make_task 832 backlog
out=$(plan_check 121)
assert_contains "unproven member: the plan keeps its folder word and names the cause" "$out" "Plan state:  doing (#831 in review/ with no proof)"
assert_contains "counts: open / landed / signed off + unproven" "$out" "open 1 · in review 1 · signed off 0  (of 3) · in review, unproven 1"
assert_contains "plan check flags the unproven member" "$out" "in review, unproven (review/, no **Proof**: line): #831"
out=$(plan_status)
assert_contains "status names the unproven member as the cause" "$out" "plan 121  doing    Throwaway  (#831 in review/ with no proof)"

echo "Test: every member in done/ → done"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 122 STARTED "- [x] #840 — a" "- [x] #841 — b" >/dev/null
make_task 840 done; make_task 841 done
out=$(plan_check 122)
assert_contains "plan check reads done" "$out" "Plan state:  done "
assert_contains "signed-off counts" "$out" "open 0 · in review 0 · signed off 2  (of 2)"
assert_contains "status reads done" "$(plan_status)" "plan 122  done     Throwaway"

echo "Test: an open fix task (**Fixes**: #N) is flagged and holds the plan out of review"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 123 STARTED "- [ ] #850 — a" >/dev/null
land_task 850
printf '# Task 851: fix\n\n**Fixes**: #850\n' > "$TMPDIR/docs/tasks/backlog/851-fix.md"
out=$(plan_check 123)
assert_contains "open fix keeps the plan doing" "$out" "Plan state:  doing ("
assert_contains "plan check flags the open fix" "$out" "#851 fixes #850 — in backlog/"
assert_contains "status reads doing on the open fix" "$(plan_status)" "plan 123  doing    Throwaway  (1 open fix, paused)"

echo "Test: a held original (**Held**: fix #N) reads held with proof, unproven without"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 125 STARTED "- [ ] #870 — a" "- [ ] #871 — b" "- [ ] #872 — c" >/dev/null
land_task 870
printf '# Task 870: member\n\n**Depends on**: none\n**Held**: fix #880\n\n## Completed\n\n### Files changed\nx.sh\n\n**Proof**: 2026-10-08 · bash t.sh · pass\n' \
    > "$TMPDIR/docs/tasks/review/870-member.md"
printf '# Task 871: member\n\n**Depends on**: none\n**Held**: fix #881\n' > "$TMPDIR/docs/tasks/review/871-member.md"
land_task 872
printf '# Task 880: fix\n\n**Fixes**: #870\n' > "$TMPDIR/docs/tasks/backlog/880-fix.md"
printf '# Task 881: fix\n\n**Fixes**: #871\n' > "$TMPDIR/docs/tasks/next/881-fix.md"
standing() { (cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_member_standing "$1"); }
assert_eq "held with proof → held" "held" "$(standing 870)"
assert_eq "held without proof → unproven" "unproven" "$(standing 871)"
assert_eq "proof, no hold → landed" "landed" "$(standing 872)"
assert_eq "held label names the open fix" "held: fix #880" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_held_label 870)"
out=$(plan_check 125)
assert_contains "held and unproven members: doing, with the unproven cause" "$out" "Plan state:  doing (#871 in review/ with no proof)"
assert_contains "counts: held apart from unproven" "$out" "open 0 · in review 1 · signed off 0  (of 3) · held 1 · in review, unproven 1"
assert_contains "member table shows held: fix #N" "$out" "held: fix #880"
assert_contains "plan check lists held apart" "$out" "#870 held: fix #880"
assert_contains "plan check still flags the unproven member" "$out" "in review, unproven (review/, no **Proof**: line): #871"
if grep -qF "#870" <<<"$(grep -F "no **Proof**: line" <<<"$out")"; then
    echo "  FAIL: held member must not be called unproven"; FAIL=$((FAIL + 1))
else
    echo "  PASS: held member is not called unproven"; PASS=$((PASS + 1))
fi
out=$(plan_status)
assert_contains "status names the unproven member as the cause" "$out" "plan 125  doing    Throwaway  (#871 in review/ with no proof)"
assert_not_contains "status prints no member rows" "$out" "#870"
# Every fix lands → the original reads landed again (sprintbias_dep_landed).
rm "$TMPDIR/docs/tasks/backlog/880-fix.md"; land_task 880
assert_eq "fix landed → original reads landed" "landed" "$(standing 870)"
make_plan 126 STARTED "- [ ] #870 — a" "- [ ] #872 — c" >/dev/null
assert_contains "held fix landed → plan can read review" "$(plan_check 126)" "Plan state:  review "

echo "Test: plan start moves every person-only check into one human test in review/"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/.TEMPLATE-task.md"
f=$(make_plan 127 READY "- [ ] #890 — a" "- [ ] #891 — b")
printf '\n## Signoff (human)\n\n- [ ] Pair it with a real speaker\n' >> "$f"
make_task 890 backlog
printf '\n## Signoff (human)\n\n- [ ] The tone sounds right on the device\n' >> "$TMPDIR/docs/tasks/backlog/890-member.md"
make_task 891 backlog
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 127 --commit-only 2>&1)
ht=$(ls "$TMPDIR"/docs/tasks/review/*-human-test-for-plan-127-*.md 2>/dev/null | head -1)
assert_eq "one human test in review/" "1" "$(ls "$TMPDIR"/docs/tasks/review/*-human-test-*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_contains "start names it" "$out" "Human test: docs/tasks/review/"
assert_contains "it holds the plan's check" "$(cat "${ht:-/dev/null}")" "- [ ] Pair it with a real speaker"
assert_contains "and each member's, tagged" "$(cat "${ht:-/dev/null}")" "- [ ] #890: The tone sounds right on the device"
assert_contains "the plan lists it" "$(cat "$f")" "Human test for plan 127"
assert_eq "agent members still entered next/" "2" "$(ls "$TMPDIR"/docs/tasks/next/ | wc -l | tr -d ' ')"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 127 --commit-only >/dev/null 2>&1)
assert_eq "a re-run makes no second human test" "1" "$(ls "$TMPDIR"/docs/tasks/review/*-human-test-*.md | wc -l | tr -d ' ')"
for id in 890 891; do
    mv "$TMPDIR"/docs/tasks/*/$id-member.md "$TMPDIR/docs/tasks/review/"
    printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash x · pass\n' >> "$TMPDIR/docs/tasks/review/$id-member.md"
done
assert_contains "landed members make the plan read review while the human test waits" "$(plan_check 127)" "Plan state:  review "
assert_contains "plan check points at the human test" "$(plan_check 127)" "1. Run the human test #"

echo "Test: an all-backlog plan with an old DRAFT line reads backlog, as one without it"
setup
make_plan 124 DRAFT "- [ ] #860 — a" >/dev/null
make_task 860 backlog
assert_contains "old DRAFT line: reads backlog" "$(plan_check 124)" "Plan state:  backlog"
assert_not_contains "old DRAFT line adds no draft note" "$(plan_check 124)" "(draft)"

echo "Test: bare plan check prints one line per plan; all and --why are gone"
make_plan 125 DRAFT "- [ ] #861 — b" >/dev/null
make_task 861 backlog
make_plan 126 READY "- [ ] #862 — c" >/dev/null
make_task 862 backlog
make_plan 128 STARTED "- [ ] #863 — d
- [ ] #864 — e" >/dev/null
make_task 863 doing
make_task 864 review
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) ; echo "rc=$?")
assert_contains "bare check: an old DRAFT plan reads backlog" "$out" "plan 124  backlog  Throwaway"
assert_not_contains "bare check: no draft note" "$out" "(draft)"
assert_contains "bare check: a READY plan reads backlog" "$out" "plan 126  backlog  Throwaway"
assert_contains "bare check: an unproven member reads doing with its cause" "$out" "plan 128  doing    Throwaway  (#864 in review/ with no proof)"
assert_not_contains "bare check prints no full report" "$out" "health —"
assert_contains "bare check points at the incomplete plan" "$out" "Next: ./sprint.sh plan check 128"
assert_contains "bare check exits 3: #864 sits in review/ with no proof" "$out" "rc=3"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh all </dev/null 2>&1) ; echo "rc=$?")
assert_contains "check all prints usage" "$out" "Usage: ./sprint.sh plan check [id]"
assert_not_contains "check all prints no report" "$out" "health —"
assert_contains "check all exits 1" "$out" "rc=1"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 124 --why </dev/null 2>&1) ; echo "rc=$?")
assert_contains "check <id> --why prints usage" "$out" "Usage: ./sprint.sh plan check [id]"
assert_contains "check <id> --why exits 1" "$out" "rc=1"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh --why </dev/null 2>&1) ; echo "rc=$?")
assert_contains "bare --why exits 1" "$out" "rc=1"

echo "Test: plan check echoes the id as typed, never a wrapped number (task 522)"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 99999999999999999999 </dev/null 2>&1) ; echo "rc=$?")
assert_contains "oversized id is named as typed" "$out" "No plan found with ID 99999999999999999999 in"
assert_not_contains "oversized id is not wrapped" "$out" "7766279631452241919"
assert_contains "oversized id exits 1" "$out" "rc=1"
# 2^64 + 124 wraps to 124 under $((10#...)); it must not open plan 124.
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 18446744073709551740 </dev/null 2>&1) ; echo "rc=$?")
assert_not_contains "a wrapping id never opens another plan" "$out" "health —"
assert_contains "a wrapping id is named as typed" "$out" "No plan found with ID 18446744073709551740 in"
assert_contains "leading zeros still name the plan" "$(plan_check 0124)" "Plan 124 health"
assert_contains "all zeros read as id 0" "$(plan_check 000)" "No plan found with ID 0 in"
assert_eq "plan_files: a wrapping id lists nothing" "" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_files 18446744073709551740 2>/dev/null)"
assert_contains "plan_files: 0124 lists plan 124" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_files 0124 2>/dev/null)" "124-throwaway.md"
# Breaker (522): a plan FILE whose name carries an oversized id (a hand edit)
# keeps its own id in the listing, never wraps onto plan 124, and the lowest-id
# compare reads it without an integer error.
sed 's/^# Plan 124:/# Plan 18446744073709551740:/' "$TMPDIR/docs/plans/124-throwaway.md" \
    > "$TMPDIR/docs/plans/18446744073709551740-wrap.md"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true)
assert_contains "listing: an oversized plan file keeps its id" "$out" "plan 18446744073709551740"
assert_eq "listing: plan 124 is listed once, the oversized file not wrapped onto it" "1" \
    "$(printf '%s\n' "$out" | grep -c '^plan 124 ')"
assert_not_contains "listing: no integer error" "$out" "integer expression"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_primary_plan_of 860 2>&1)
assert_eq "primary_plan_of: 124 beats an oversized id, no error" "124" "$out"
rm -f "$TMPDIR/docs/plans/18446744073709551740-wrap.md"

echo "Test: plan check is passive: no AI, no file changed"
pc="$SPRINTBIAS_SRC/scripts/plan-check.sh"
assert_eq "plan-check.sh names no AI caller" "" \
    "$(grep -nE 'claude|grok|sprintbias_provider_|sprintbias_run_' "$pc" | grep -v 'sprintbias_run_live' || true)"
before=$(cd "$TMPDIR" && find docs -type f -exec cksum {} + | sort)
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || true
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 128 </dev/null >/dev/null 2>&1) || true
after=$(cd "$TMPDIR" && find docs -type f -exec cksum {} + | sort)
assert_eq "bare and id checks change no file" "$before" "$after"

# --- history record: plan done writes docs/history/<date>-plan-N-<slug>.md ---
echo "Test: plan done writes a history record before removing the plan"
setup
TODAY=$(date +%Y-%m-%d)
cat > "$TMPDIR/docs/plans/40-sharper-login.md" <<'PLAN'
# Plan 40: Sharper login

**Status:** STARTED

## Goal

Users log in with email and password.

## Why

<!-- Optional short rationale. -->

## Member tasks

<!-- One line per task. -->
- [ ] #601 — form
- [x] #602 — session
- #603 — errors

## Decided

- Decided: sessions last a day, because people log in daily.

## Signoff (human)

<!-- Optional. -->
PLAN
printf '# Task 601: Login form\n\n## Completed\n\n### Assumptions\n- one\n\n**Summary**: The login form takes email and password.\n\n### Files changed\na.sh\n' \
  > "$TMPDIR/docs/tasks/done/601-login-form.md"
printf '# Task 602: Session cookie\n\n## Completed\n\nSessions now persist for a day. Cookies are signed.\nSecond line.\n\n### Files changed\nb.sh\n' \
  > "$TMPDIR/docs/tasks/done/602-session-cookie.md"
printf '# Task 603: Error copy\n\n## Completed\n\n### Assumptions\n- Errors read plainly. Really.\n\n**Proof**: 2026-10-10 · bash x · pass\n' \
  > "$TMPDIR/docs/tasks/done/603-error-copy.md"
printf '# Task 610: Rate limit\n\n**Plan**: none\n**From plan**: 40\n' > "$TMPDIR/docs/tasks/backlog/610-rate-limit.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 40 </dev/null 2>&1) || true
rec="$TMPDIR/docs/history/$TODAY-plan-40-sharper-login.md"
assert_eq "record written at docs/history/<date>-plan-N-<slug>.md" "true" "$([ -f "$rec" ] && echo true || echo false)"
assert_eq "plan file removed after the record" "false" "$([ -f "$TMPDIR/docs/plans/40-sharper-login.md" ] && echo true || echo false)"
body=$(cat "$rec" 2>/dev/null || true)
assert_eq "record opens with the plan heading" "# Plan 40: Sharper login" "$(head -1 <<<"$body")"
assert_contains "header line: finish date and member count" "$body" "**Finished**: $TODAY · **Members**: 3"
assert_contains "Goal copied" "$body" "Users log in with email and password."
assert_eq "empty Why (comment only) left out" "0" "$(grep -c '^## Why' <<<"$body" || true)"
assert_contains "Decided copied" "$body" "- Decided: sessions last a day, because people log in daily."
assert_eq "sections in order" "## Goal|## Decided|## What changed|## Follow-ups|" \
  "$(grep '^## ' <<<"$body" | tr '\n' '|')"
assert_contains "Summary line wins, even after ### Assumptions" "$body" \
  "- #601 — Login form: The login form takes email and password. (docs/tasks/done/601-login-form.md)"
assert_contains "else the first sentence of the opening prose" "$body" \
  "- #602 — Session cookie: Sessions now persist for a day. (docs/tasks/done/602-session-cookie.md)"
assert_contains "else title only (### Assumptions first, no prose)" "$body" \
  "- #603 — Error copy (docs/tasks/done/603-error-copy.md)"
assert_contains "follow-ups listed" "$body" "- #610 — Rate limit (docs/tasks/backlog/610-rate-limit.md)"
assert_eq "no proof lines or file lists in the record" "0" "$(grep -cE 'Proof|Files changed|a\.sh' <<<"$body" || true)"
assert_contains "prints a ready-to-paste changelog line" "$out" \
  "- Plan 40: Sharper login — see docs/history/$TODAY-plan-40-sharper-login.md"
assert_eq "writes no changelog file" "false" "$([ -e "$TMPDIR/CHANGELOG.md" ] && echo true || echo false)"
assert_eq "record is left unstaged in a git work tree" "" \
  "$(git -C "$TMPDIR" diff --cached --name-only -- docs/history)"
assert_contains "closing line names only the staged removal" "$out" "only the removal is staged"

echo "Test: a plan with no follow-ups and no Decided leaves those sections out"
setup
plan=$(make_plan 41 STARTED "- [x] #620 — a")
make_task 620 done
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 41 </dev/null >/dev/null 2>&1) || true
body=$(cat "$TMPDIR/docs/history/$TODAY-plan-41-throwaway.md" 2>/dev/null || true)
assert_eq "only Goal and What changed" "## Goal|## What changed|" "$(grep '^## ' <<<"$body" | tr '\n' '|')"

echo "Test: a refused plan done writes no record"
setup
plan=$(make_plan 42 STARTED "- [x] #630 — a" "- [x] #631 — b")
make_task 630 done
make_task 631 review
before=$(cat "$plan")
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 42 </dev/null >/dev/null 2>&1) || true
assert_eq "no record on refusal" "0" "$(ls "$TMPDIR/docs/history" 2>/dev/null | wc -l | tr -d ' ')"
assert_eq "plan file untouched on refusal" "$before" "$(cat "$plan")"

echo "Test: a record that cannot be written keeps the plan and exits non-zero"
setup
plan=$(make_plan 43 STARTED "- [x] #640 — a")
make_task 640 done
before=$(cat "$plan")
: > "$TMPDIR/docs/history"     # a file where the folder should be → write fails
rc=0
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 43 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exits non-zero when the record fails" "1" "$rc"
assert_eq "plan file untouched when the record fails" "$before" "$(cat "$plan" 2>/dev/null)"

echo "Test: breaker — a wrapped Summary is kept whole, e.g. and all"
setup
plan=$(make_plan 44 STARTED "- [x] #650 — a")
printf '# Task 650: Dates\n\n## Completed\n\n**Summary**: Dates now read the e.g. ISO form, for someone reading\nthe project history.\n\n### Files changed\nx.sh\n' \
  > "$TMPDIR/docs/tasks/done/650-dates.md"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 44 </dev/null >/dev/null 2>&1) || true
assert_contains "Summary line joined across its wrap, not cut at a period" \
  "$(cat "$TMPDIR/docs/history/$TODAY-plan-44-throwaway.md" 2>/dev/null)" \
  "- #650 — Dates: Dates now read the e.g. ISO form, for someone reading the project history. (docs/tasks/done/650-dates.md)"

echo "Test: breaker — a plan with no # heading still retires, titled Plan N"
setup
printf '**Status:** STARTED\n\n## Goal\n\nShip it.\n\n## Members\n- [x] #660 — a\n' > "$TMPDIR/docs/plans/45-no-head.md"
make_task 660 done
rc=0
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 45 </dev/null 2>&1) || rc=$?
assert_eq "headless plan exits 0" "0" "$rc"
assert_eq "headless plan record heading falls back to Plan N" "# Plan 45: Plan 45" \
  "$(head -1 "$TMPDIR/docs/history/$TODAY-plan-45-no-head.md" 2>/dev/null)"

echo "Test: breaker — CRLF plan and task files read like LF ones"
setup
printf '# Plan 46: Windows\r\n\r\n**Status:** STARTED\r\n\r\n## Goal\r\n\r\nWorks on Windows.\r\n\r\n## Members\r\n- [x] #670 — a\r\n' \
  > "$TMPDIR/docs/plans/46-windows.md"
printf '# Task 670: Line endings\r\n\r\n## Completed\r\n\r\n**Summary**: CRLF files read the same.\r\n' \
  > "$TMPDIR/docs/tasks/done/670-line-endings.md"
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 46 </dev/null >/dev/null 2>&1) || true
body=$(cat "$TMPDIR/docs/history/$TODAY-plan-46-windows.md" 2>/dev/null || true)
assert_eq "no carriage returns in the record" "0" "$(tr -cd '\r' <<<"$body" | wc -c | tr -d ' ')"
assert_contains "CRLF Goal copied" "$body" "Works on Windows."
assert_contains "CRLF member summary read" "$body" \
  "- #670 — Line endings: CRLF files read the same. (docs/tasks/done/670-line-endings.md)"

echo "Test: breaker — plan done twice: the second run finds no plan, the record stays"
setup
plan=$(make_plan 47 STARTED "- [x] #680 — a")
make_task 680 done
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 47 </dev/null >/dev/null 2>&1) || true
first=$(cat "$TMPDIR/docs/history/$TODAY-plan-47-throwaway.md" 2>/dev/null || true)
rc=0
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 47 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "second run exits 1 (no plan)" "1" "$rc"
assert_eq "record unchanged by the second run" "$first" "$(cat "$TMPDIR/docs/history/$TODAY-plan-47-throwaway.md" 2>/dev/null)"
assert_eq "no temp files left in docs/history" "1" "$(ls -A "$TMPDIR/docs/history" | wc -l | tr -d ' ')"

echo "Test: breaker — % and backslashes in plan and task text print literally"
setup
printf '# Plan 48: 100%% done\n\n**Status:** STARTED\n\n## Goal\n\nCut 50%% of C:\\\\temp.\n\n## Members\n- [x] #690 — a\n' \
  > "$TMPDIR/docs/plans/48-percent.md"
printf '# Task 690: %%s title\n\n## Completed\n\n**Summary**: Handles %%d and \\\\n literally.\n' > "$TMPDIR/docs/tasks/done/690-pct.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 48 </dev/null 2>&1) || true
body=$(cat "$TMPDIR/docs/history/$TODAY-plan-48-percent.md" 2>/dev/null || true)
assert_eq "title with % kept" "# Plan 48: 100% done" "$(head -1 <<<"$body")"
assert_contains "Goal with % and backslash kept" "$body" 'Cut 50% of C:\\temp.'
assert_contains "member line with %s / %d kept" "$body" '- #690 — %s title: Handles %d and \\n literally.'
assert_contains "changelog line with % kept" "$out" "- Plan 48: 100% done — see"

echo "Test: breaker — a staged, uncommitted plan has its removal staged too"
setup
plan=$(make_plan 49 STARTED "- [x] #695 — a")
make_task 695 done
git -C "$TMPDIR" add docs/plans/49-throwaway.md
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-done.sh 49 </dev/null >/dev/null 2>&1) || true
assert_eq "plan gone from the index, not left as AD" "" "$(git -C "$TMPDIR" status --short docs/plans)"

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

echo "Test: plan start moves each check into the human test; plan check moves a later one"
setup
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/"
make_plan 141 READY "- [ ] #970 — a" "- [ ] #971 — b" >/dev/null
make_task 970 backlog; make_task 971 backlog
printf '\n## Signoff (human)\n\n- [ ] it glows\n' >> "$TMPDIR/docs/tasks/backlog/970-member.md"
out=$( (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 141 --commit-only </dev/null 2>&1) || true)
assert_contains "plan start names the human test" "$out" "Human test: docs/tasks/review/"
ht=$(ls "$TMPDIR"/docs/tasks/review/*human-test* 2>/dev/null | head -1)
assert_contains "the check is in the human test, tagged" "$(cat "$ht")" "- [ ] #970: it glows"
assert_not_contains "…and left its member" "$(cat "$TMPDIR/docs/tasks/next/970-member.md")" "it glows"
printf -- '- [ ] it hums\n' >> "$TMPDIR/docs/tasks/next/970-member.md"
plan_check 141 >/dev/null
assert_contains "plan check moves a check added later" "$(cat "$ht")" "- [ ] #970: it hums"
assert_not_contains "…out of the member" "$(cat "$TMPDIR/docs/tasks/next/970-member.md")" "it hums"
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
