#!/usr/bin/env bash
# Test: plan lifecycle — plan start STARTED latch + plan done audit/delete
# Covers task 290 SC1:
#   - plan start stamps **Status:** STARTED (one-way, no duplicate line on re-run)
#   - plan done refuses (exit 1, plan intact) when any member is not in done/
#   - plan done retires the plan file into a docs/history/ record when every
#     member is in done/ (task 421: record shape, summaries, refusal, failure)
#   - plan done dedups a member id listed twice (harmless when its one file is done/)

set -euo pipefail
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1
# A worker's session runs with SPRINTBIAS_FAST set; the golden reads config.
unset SPRINTBIAS_FAST

PASS=0
FAIL=0
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"

# Fresh throwaway project with the whole sprintbias tree (plan-start.sh sources
# lib.sh + gate-lib.sh; lib.sh loads a cli/ provider profile). Copying the tree
# gives every runtime dependency without hand-picking files.
setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT
    mkdir -p "$TMPDIR/docs/plans"
    mkdir -p "$TMPDIR/docs/tasks"/{backlog,next,doing,review,done,blocked}
    cp -R "$SPRINTBIAS_SRC" "$TMPDIR/docs/sprintbias"
    git -C "$TMPDIR" init -q
}

# Write a plan file with the given id, status, and member bullet lines (each a
# full "- [ ] #ID — title" string passed as a trailing arg).
make_plan() {
    local id="$1" status="$2"; shift 2
    local f="$TMPDIR/docs/plans/${id}-throwaway.md"
    {
        echo "# Plan ${id}: Throwaway"
        echo ""
        echo "**Status:** ${status}"
        echo ""
        echo "## Goal"
        echo "Exercise the plan lifecycle."
        echo ""
        echo "## Members"
        local line
        for line in "$@"; do echo "$line"; done
    } > "$f"
    printf '%s' "$f"
}

# Create a task file for member ID in the given lifecycle folder.
# Optional $3 = Depends-on value (default none). Optional $4 = READY stamp.
make_task() {
    local id="$1" folder="$2" deps="${3:-none}" ready="${4:-}"
    {
        printf '# Task %s: member\n\n' "$id"
        printf '**Depends on**: %s\n' "$deps"
        if [ "$ready" = "READY" ]; then
            printf '\n## Questions\n\n**Status: READY**\n'
        fi
    } > "$TMPDIR/docs/tasks/$folder/${id}-member.md"
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    # -- so needles that start with '-' (e.g. "--model needs…") are not flags.
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (must not contain '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected '$expected', got '$actual')"; FAIL=$((FAIL + 1))
    fi
}

echo "=== test-plan-lifecycle.sh ==="

# --- Test 1: plan start stamps STARTED (one-way, idempotent) ---
echo "Test 1: plan start stamps STARTED and never duplicates the status line"
setup
make_plan 100 READY "- [ ] #500 — member" >/dev/null
make_task 500 backlog
(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 100 --commit-only >/dev/null 2>&1)
plan="$TMPDIR/docs/plans/100-throwaway.md"
assert_contains "Status flipped to STARTED" "$(cat "$plan")" '**Status:** STARTED'
assert_eq "Member promoted into next/" "true" "$([ -f "$TMPDIR/docs/tasks/next/500-member.md" ] && echo true || echo false)"
# The latch is a set-or-replace of the single status line, so it replaces the
# prior READY line rather than appending — exactly one **Status:** line remains.
count=$(grep -c '^\*\*Status:\*\*' "$plan" || true)
assert_eq "Exactly one **Status:** line (replaced, not appended)" "1" "$count"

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

# --- Test 5: STARTED re-run demotes unstamped next/ → backlog (self-heal) ---
echo "Test 5: unstamped next/ member is demoted to backlog on plan start"
setup
make_plan 104 STARTED "- [ ] #506 — member" >/dev/null
make_task 506 next
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 104 --commit-only 2>&1) || {
    echo "  FAIL: plan start on STARTED should exit 0 non-interactively"
    echo "$out"
    FAIL=$((FAIL + 1))
    out=""
}
if [ -n "$out" ]; then
    assert_contains "Mentions already STARTED" "$out" "already STARTED"
    assert_contains "Demotes not-READY next/ to backlog" "$out" "not READY → backlog/"
    assert_eq "File left next/" "false" \
      "$([ -f "$TMPDIR/docs/tasks/next/506-member.md" ] && echo true || echo false)"
    assert_eq "File now in backlog/" "true" \
      "$([ -f "$TMPDIR/docs/tasks/backlog/506-member.md" ] && echo true || echo false)"
    assert_eq "Still STARTED after re-run" "STARTED" \
      "$(grep -m1 '^\*\*Status:\*\*' "$TMPDIR/docs/plans/104-throwaway.md" | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')"
fi

# --- Test 6: non-interactive DRAFT still refuses ---
echo "Test 6: non-interactive plan start refuses DRAFT plans"
setup
make_plan 105 DRAFT "- [ ] #507 — member" >/dev/null
make_task 507 backlog
if (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 105 --commit-only >/dev/null 2>&1); then
    echo "  FAIL: non-interactive DRAFT start should exit non-zero"; FAIL=$((FAIL + 1))
else
    echo "  PASS: non-interactive DRAFT start exits non-zero"; PASS=$((PASS + 1))
fi
assert_eq "DRAFT plan left unstarted" "DRAFT" \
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
    assert_contains "Notices already READY in next/" "$out" "already in next/ (READY)"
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
  assert_contains "Hold message names deps not in sprint" "$out" "held (deps not in sprint)"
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

# --- newplan backlog: every unplanned backlog task, plan READY ---
echo "Test: newplan <name> backlog binds unplanned backlog tasks and marks READY"
setup
cp "$SPRINTBIAS_SRC/../plans/.TEMPLATE-plan.md" "$TMPDIR/docs/plans/"
printf '# State\n**sprint_TASK_ID**: 12\n**sprint_PLAN_ID**: 4\n**Last Updated**: 2026-01-01\n' \
  > "$TMPDIR/docs/sprintbias/DOC_STATE.md"
for _i in 10 3; do printf '# Task %s: thing\n\n**Plan**: none\n' "$_i" > "$TMPDIR/docs/tasks/backlog/${_i}-thing.md"; done
printf '# Task 12: planned\n\n**Plan**: 2\n' > "$TMPDIR/docs/tasks/backlog/12-planned.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Clear the backlog" backlog </dev/null 2>&1) || true
_pf=$(ls "$TMPDIR"/docs/plans/5-*.md 2>/dev/null | head -1)
assert_contains "binds unplanned members lowest first" "$out" "Members: 3 10"
assert_eq "skips a task already in a plan" "0" "$(grep -c '#12' "$_pf" || true)"
assert_eq "member lines sit under ## Member tasks, before ## Signoff" "- #3 — thing" \
  "$(awk '/^## Member tasks/ { m = 1 } /^## Signoff/ { m = 0 } m && /^- #/ { print; exit }' "$_pf")"
assert_eq "plan with bound members is READY" "READY" \
  "$(grep -m1 '^\*\*Status:\*\*' "$_pf" | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')"
rc=0
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Again" backlog </dev/null 2>&1) || rc=$?
assert_eq "nothing unplanned left exits non-zero" "1" "$rc"
assert_contains "says why" "$out" "no tasks outside a plan"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Empty" </dev/null 2>&1) || true
assert_eq "plan created empty stays DRAFT" "DRAFT" \
  "$(grep -m1 '^\*\*Status:\*\*' "$TMPDIR"/docs/plans/6-*.md | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')"

# --- follow-ups: plan done names them, newplan from:N groups them ---
echo "Test: plan done points at follow-ups; newplan from:N groups only those"
setup
cp "$SPRINTBIAS_SRC/../plans/.TEMPLATE-plan.md" "$TMPDIR/docs/plans/"
printf '# State\n**sprint_TASK_ID**: 22\n**sprint_PLAN_ID**: 24\n**Last Updated**: 2026-01-01\n' \
  > "$TMPDIR/docs/sprintbias/DOC_STATE.md"
printf '# Plan 24: Tighten login\n\n**Status:** STARTED\n\n## Members\n- [x] #5 — a\n' > "$TMPDIR/docs/plans/24-tighten-login.md"
printf '# Task 5: a\n\n**Plan**: 24\n' > "$TMPDIR/docs/tasks/done/5-a.md"
printf '# Task 21: rework\n\n**Plan**: none\n**From plan**: 24\n' > "$TMPDIR/docs/tasks/backlog/21-rework.md"
printf '# Task 22: enh\n\n**Plan**: none\n**From plan**: 24\n' > "$TMPDIR/docs/tasks/blocked/22-enh.md"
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
# land_task ID: a review/ member with a passing proof line under ## Completed.
land_task() {
    printf '# Task %s: member\n\n**Depends on**: none\n\n## Completed\n\n### Files changed\nx.sh\n\n**Proof**: 2026-10-08 · bash t.sh · pass\n' \
        "$1" > "$TMPDIR/docs/tasks/review/${1}-member.md"
}
plan_check() { (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh "$1" </dev/null 2>&1) || true; }
plan_status() { (cd "$TMPDIR" && NO_COLOR=1 bash sprint.sh status </dev/null 2>&1) || true; }
latch_of() { grep -m1 '^\*\*Status:\*\*' "$1" | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]'; }

echo "Test: every member landed → review, three counts, never stalled; plan done refuses"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
plan=$(make_plan 120 STARTED "- [ ] #820 — a" "- [ ] #821 — b")
before=$(cat "$plan")
land_task 820; land_task 821
out=$(plan_check 120)
assert_contains "plan check reads review" "$out" "Plan state:  review "
assert_contains "plan check prints the three counts" "$out" "open 0 · landed 2 · signed off 0  (of 2)"
assert_contains "plan check points at sign-off" "$out" "reads review: every member landed"
out=$(plan_status)
assert_contains "status reads review" "$out" "plan 120  review   Throwaway"
assert_eq "state is computed, latch unchanged" "STARTED" "$(latch_of "$plan")"
assert_eq "plan check and status write nothing into the plan" "$before" "$(cat "$plan")"
if (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh done 120 >/dev/null 2>&1); then
    echo "  FAIL: plan done must refuse a plan that is landed but not signed off"; FAIL=$((FAIL + 1))
else
    echo "  PASS: plan done refuses a landed plan (needs done/)"; PASS=$((PASS + 1))
fi

echo "Test: review/ without proof → blocked and flagged in review, unproven"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 121 STARTED "- [ ] #830 — a" "- [ ] #831 — b" "- [ ] #832 — c" >/dev/null
land_task 830
make_task 831 review
make_task 832 backlog
out=$(plan_check 121)
assert_contains "unproven member makes the plan read blocked" "$out" "Plan state:  blocked (#831 in review/ with no proof)"
assert_contains "counts: open / landed / signed off + unproven" "$out" "open 1 · landed 1 · signed off 0  (of 3) · in review, unproven 1"
assert_contains "plan check flags the unproven member" "$out" "in review, unproven (review/, no **Proof**: line): #831"
out=$(plan_status)
assert_contains "status reads blocked on the unproven member" "$out" "plan 121  blocked  Throwaway  (#831 in review/ with no proof)"

echo "Test: every member in done/ → done"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 122 STARTED "- [x] #840 — a" "- [x] #841 — b" >/dev/null
make_task 840 done; make_task 841 done
out=$(plan_check 122)
assert_contains "plan check reads done" "$out" "Plan state:  done "
assert_contains "signed-off counts" "$out" "open 0 · landed 0 · signed off 2  (of 2)"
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
assert_contains "held and unproven members: the plan reads blocked" "$out" "Plan state:  blocked (#871 in review/ with no proof)"
assert_contains "counts: held apart from unproven" "$out" "open 0 · landed 1 · signed off 0  (of 3) · held 1 · in review, unproven 1"
assert_contains "member table shows held: fix #N" "$out" "held: fix #880"
assert_contains "plan check lists held apart" "$out" "#870 held: fix #880"
assert_contains "plan check still flags the unproven member" "$out" "in review, unproven (review/, no **Proof**: line): #871"
if grep -qF "#870" <<<"$(grep -F "no **Proof**: line" <<<"$out")"; then
    echo "  FAIL: held member must not be called unproven"; FAIL=$((FAIL + 1))
else
    echo "  PASS: held member is not called unproven"; PASS=$((PASS + 1))
fi
out=$(plan_status)
assert_contains "status names the unproven member as the block" "$out" "plan 125  blocked  Throwaway  (#871 in review/ with no proof)"
assert_not_contains "status prints no member rows" "$out" "#870"
# Every fix lands → the original reads landed again (sprintbias_dep_landed).
rm "$TMPDIR/docs/tasks/backlog/880-fix.md"; land_task 880
assert_eq "fix landed → original reads landed" "landed" "$(standing 870)"
make_plan 126 STARTED "- [ ] #870 — a" "- [ ] #872 — c" >/dev/null
assert_contains "held fix landed → plan can read review" "$(plan_check 126)" "Plan state:  review "

echo "Test: plan start gathers every person-only check into one human test in review/"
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

echo "Test: a DRAFT plan with nothing moved reads backlog (draft)"
setup
make_plan 124 DRAFT "- [ ] #860 — a" >/dev/null
make_task 860 backlog
assert_contains "backlog (draft) while the record is DRAFT" "$(plan_check 124)" "Plan state:  backlog (draft)"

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
assert_contains "bare check: a DRAFT plan reads backlog (draft)" "$out" "plan 124  backlog  Throwaway  (draft)"
assert_contains "bare check: a READY plan reads backlog" "$out" "plan 126  backlog  Throwaway"
assert_contains "bare check: an unproven member reads blocked" "$out" "plan 128  blocked  Throwaway  (#864 in review/ with no proof)"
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
    "$(grep -nE 'plan-why|claude|grok|sprintbias_provider_|sprintbias_run_' "$pc" | grep -v 'sprintbias_run_live' || true)"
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
assert_contains "record is staged in a git work tree" "$(git -C "$TMPDIR" diff --cached --name-only)" \
  "docs/history/$TODAY-plan-40-sharper-login.md"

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

echo "Test: breaker — a missing member makes the plan read blocked and is named as the hold"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 130 STARTED "- [ ] #900 — a" "- [ ] #901 — gone" >/dev/null
land_task 900
out=$(plan_check 130)
assert_contains "missing member makes the plan read blocked" "$out" "Plan state:  blocked (#901 no task file)"
assert_contains "missing counted apart" "$out" "open 0 · landed 1 · signed off 0  (of 2) · missing 1"
assert_not_contains "no held-fix wording without a held member" "$out" "held member's fix"
assert_contains "result names the missing member" "$out" "#901"
out=$(plan_status)
assert_contains "status names the missing member" "$out" "plan 130  blocked  Throwaway  (#901 no task file)"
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
make_task 930 backlog; make_task 931 doing; make_task 932 blocked
land_task 933; make_task 934 done
printf '# Task 935: member\n\n## Completed\n\n**Proof**: 2026-10-08 · bash t.sh · fail\n' > "$TMPDIR/docs/tasks/review/935-member.md"
out=$(plan_check 133)
assert_contains "mixed counts" "$out" "open 3 · landed 1 · signed off 1  (of 6) · in review, unproven 1"
assert_contains "a failing proof line is unproven" "$out" "no **Proof**: line): #935"
assert_contains "status names the first cause" "$(plan_status)" "plan 133  blocked  Throwaway  (#932 in blocked/, +1 more)"

echo "Test: breaker — hand-written proof variants still land"
setup
make_plan 134 STARTED "- [ ] #940 — a" >/dev/null
printf '# Task 940: member\n\n## Completed\n\n- **Proof:** 2026-10-08 · bash t.sh · PASS.\n' > "$TMPDIR/docs/tasks/review/940-member.md"
assert_contains "**Proof:** bullet, PASS. → review" "$(plan_check 134)" "Plan state:  review "

echo "Test: breaker — check and status twice leave a READY plan byte-identical"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
plan=$(make_plan 135 READY "- [ ] #950 — a" "- [ ] #951 — b")
make_task 950 backlog; make_task 951 next
before=$(cksum <"$plan")
out=$(plan_check 135); plan_check 135 >/dev/null; plan_status >/dev/null; plan_status >/dev/null
assert_contains "nothing moved → backlog" "$out" "Plan state:  backlog   ("
assert_eq "plan file unchanged after two runs of each" "$before" "$(cksum <"$plan")"

echo "Test: breaker — a plan whose only member is its human test reads as no agent work"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 136 STARTED "- [ ] #960 — human test" >/dev/null
printf '# Task 960: human test\n\n**Owner**: human\n' > "$TMPDIR/docs/tasks/review/960-human.md"
out=$(plan_check 136)
assert_not_contains "no held-fix wording for a human-only plan" "$out" "held member's fix"
assert_contains "human test is named as the person's turn" "$out" "human test — yours to run"

echo "Test: plan check prints each cause record, then why each other member is not landed"
setup
make_plan 140 STARTED "- [ ] #900 — a" "- [ ] #901 — b" "- [ ] #902 — c" "- [ ] #903 — d" "- [ ] #904 — e" \
    "- [ ] #905 — f" "- [ ] #906 — g" "- [ ] #907 — h" "- [ ] #908 — i" "- [ ] #909 — j" >/dev/null
done_when='## Done when (automated)\n\n- [ ] The thing works `bash t.sh`\n'
printf "# Task 900: q\n\n**Depends on**: none\n\n$done_when\n### Questions for the developer\n\n- Which port does the server use?\n" > "$TMPDIR/docs/tasks/blocked/900-member.md"
printf "# Task 901: limbo\n\n**Depends on**: none\n\n$done_when" > "$TMPDIR/docs/tasks/blocked/901-member.md"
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
assert_contains "A question names the block" "$out" "#900   blocked: open question: Which port does the server use?"
assert_contains "Its fix is a chat" "$out" "→ ./sprint.sh chat 900"
assert_contains "blocked/ with no reason says so" "$out" "#901   blocked: no open question and no stamp saying why"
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
assert_contains "A blocked/ task with no reason keeps its chat" "$out" "→ ./sprint.sh chat 901"
assert_contains "Sent back twice is talked through" "$out" "→ ./sprint.sh chat 907"
assert_contains "The result names the first cause" "$out" "Plan 140 reads blocked: 5 cause(s); the first is #900 (in blocked/)."
assert_not_contains "No diagnosis runs" "$out" "Diagnosing"
assert_not_contains "No AI offer" "$out" "--why"
assert_not_contains "No line names plan fix yet" "$out" "plan fix"
assert_contains "It ends on the first cause's command" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh chat 900"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 140 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "A blocked plan exits 3 (id)" "3" "$rc"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "A blocked plan exits 3 (bare)" "3" "$rc"
make_plan 141 STARTED "- [ ] #910 — a" >/dev/null
printf "# Task 910: ready\n\n**Depends on**: none\n\n$done_when" > "$TMPDIR/docs/tasks/next/910-member.md"
out=$(plan_check 141)
assert_contains "A ready task is named ready" "$out" "#910   ready; no run has taken it yet"
assert_not_contains "No unexplained hang-up, no diagnosis offer" "$out" "--why"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 141 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "A plan with nothing blocked exits 0 (id)" "0" "$rc"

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
assert_contains "an unproven member reads blocked" "$out" "plan 146  blocked  Throwaway  (#942 in review/ with no proof)"
assert_not_contains "no '0 of N open'" "$out" "(0 of"
assert_contains "Next goes to the blocked plan" "$out" "Next: ./sprint.sh plan check 146"

echo "Test: bare plan check exits 0 when nothing reads blocked"
setup
make_plan 147 STARTED "- [ ] #943 — a" >/dev/null
land_task 943
make_plan 148 READY "- [ ] #944 — b" >/dev/null
make_task 944 backlog
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "bare check exits 0 with nothing blocked" "0" "$rc"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 147 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "id check exits 0 on a landed plan" "0" "$rc"

# Bare and id must agree on every blocked class: bare walks counts first and
# only open members (task 505 breaker), the id report walks every member.
echo "Test: breaker — bare and id plan check agree on each blocked class"
check_rc() { local rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh "$@" </dev/null >/dev/null 2>&1) || rc=$?; printf '%s' "$rc"; }
blocked_case() {
    local name="$1" want="$2"
    assert_eq "$name: id exits $want" "$want" "$(check_rc 150)"
    assert_eq "$name: bare exits $want" "$want" "$(check_rc)"
}
fresh_pair() {
    setup
    make_plan 149 STARTED "- [ ] #949 — clean" >/dev/null; land_task 949
    make_plan 150 STARTED "- [ ] #950 — x" >/dev/null
}
fresh_pair; make_task 950 blocked;                                   blocked_case "blocked/" 3
fresh_pair; make_plan 150 STARTED "- [ ] #951 — gone" >/dev/null;    blocked_case "missing file" 3
fresh_pair; make_task 950 review;                                    blocked_case "review/ no proof" 3
fresh_pair; make_task 950 next; printf '**Reworked**: 2\n' >> "$TMPDIR/docs/tasks/next/950-member.md"
blocked_case "sent back twice" 3
fresh_pair; make_task 950 doing; printf '\n## Outcome\n**Result**: failed\n**Reason**: boom\n' >> "$TMPDIR/docs/tasks/doing/950-member.md"
blocked_case "failed run" 3
fresh_pair; make_task 950 doing; touch -t 202001010000 "$TMPDIR/docs/tasks/doing/950-member.md"
blocked_case "stalled claim" 3
fresh_pair; make_task 950 doing;                                     blocked_case "fresh claim" 0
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
blocked_case "landed after rework" 0
fresh_pair; make_task 950 next 949;                                  blocked_case "waits on a landed dep" 0

# --- Task 506: the one plan listing tolerates odd files ---
echo "Test: plan listing — numeric order, non-plan files skipped, duplicate ids shown"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 2 READY "- [ ] #902 — two" >/dev/null
make_plan 10 READY "- [ ] #910 — ten" >/dev/null
mv "$TMPDIR/docs/plans/10-throwaway.md" "$TMPDIR/docs/plans/10-ten.md"
printf '# Plan 10: Dupe\n\n**Status:** DRAFT\n\n- [ ] #911 — dupe\n' > "$TMPDIR/docs/plans/10-dupe.md"
printf '# Scratch notes\n\n- #902 — not a plan\n' > "$TMPDIR/docs/plans/notes.md"
make_task 902 next; make_task 910 next; make_task 911 backlog
out_check=$(plan_check "")
out_status=$(plan_status)
for view in check status; do
    if [ "$view" = check ]; then out="$out_check"; else out="$out_status"; fi
    first2=$(grep -v "^Plan id" <<<"$out" | grep -n -m1 -E "plan 2 |2-throwaway" | cut -d: -f1)
    first10=$(grep -v "^Plan id" <<<"$out" | grep -n -m1 -E "plan 10 |10-dupe|10-ten" | cut -d: -f1)
    if [ -n "$first2" ] && [ -n "$first10" ] && [ "$first2" -lt "$first10" ]; then
        echo "  PASS: $view lists plan 2 before plan 10"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $view lists plan 2 before plan 10 (2 at '$first2', 10 at '$first10')"; FAIL=$((FAIL + 1))
    fi
    assert_not_contains "$view skips notes.md" "$out" "notes"
    assert_eq "$view shows no plan without an id" "0" "$(grep -cE "chat plan *$" <<<"$out" || true)"
    assert_contains "$view warns on the duplicate id" "$out" "Plan id 10 is on more than one file"
    assert_contains "$view warning names 10-ten.md" "$(grep 'Plan id 10' <<<"$out")" "10-ten.md"
    assert_contains "$view warning names 10-dupe.md" "$(grep 'Plan id 10' <<<"$out")" "10-dupe.md"
    assert_eq "$view warns once" "1" "$(grep -c 'Plan id 10 is on more than one file' <<<"$out")"
done
assert_contains "plan check lists the first dup file" "$out_check" "Throwaway"
assert_contains "plan check lists the second dup file" "$out_check" "Dupe"
assert_contains "status lists 10-ten" "$out_status" "10-ten"
assert_contains "status lists 10-dupe" "$out_status" "10-dupe"
assert_eq "status has no blank chat plan line" "0" "$(grep -cE 'chat plan *$' <<<"$out_status" || true)"
out=$(plan_check 10)
assert_contains "plan check 10 reports 10-dupe.md" "$out" "Plan 10 health — Plan 10: Dupe"
assert_contains "plan check 10 reports 10-ten.md" "$out" "Plan 10 health — Plan 10: Throwaway"
assert_eq "plan check 10 warns once" "1" "$(grep -c 'Plan id 10 is on more than one file' <<<"$out")"
rc=0; out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-start.sh 10 --commit-only </dev/null 2>&1) || rc=$?
assert_contains "breaker: plan start on a duplicated id warns" "$out" "Plan id 10 is on more than one file"
assert_contains "breaker: plan start names the file it uses" "$out" "Using docs/plans/10-dupe.md for plan 10."
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-start.sh 2 --commit-only </dev/null 2>&1) || true
assert_not_contains "breaker: a unique id names no file choice" "$out" "Using docs/plans"

echo "Test: breaker — newplan backlog binds only <id>-<slug>.md files"
setup
cp "$SPRINTBIAS_SRC/../plans/.TEMPLATE-plan.md" "$TMPDIR/docs/plans/"
printf '# State\n**sprint_TASK_ID**: 12\n**sprint_PLAN_ID**: 4\n**Last Updated**: 2026-01-01\n' \
  > "$TMPDIR/docs/sprintbias/DOC_STATE.md"
printf '# Task 7: thing\n\n**Plan**: none\n' > "$TMPDIR/docs/tasks/backlog/7-thing.md"
printf '# About backlog\n' > "$TMPDIR/docs/tasks/backlog/README.md"
printf '# Task 3\n' > "$TMPDIR/docs/tasks/backlog/3.md"
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/create-plan.sh "Odd backlog" backlog </dev/null 2>&1) || true
assert_contains "breaker: backlog token binds the real task only" "$out" "Members: 7"
_pf=$(ls "$TMPDIR"/docs/plans/5-*.md 2>/dev/null | head -1)
assert_eq "breaker: no README.md or 3.md member line" "0" "$(grep -cE '^- #(README|3\.md)' "$_pf" || true)"

echo "Test: plan listing — CRLF plan reads clean"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
printf '# Plan 4: Carriage\r\n\r\n**Status:** READY\r\n\r\n## Members\r\n- [ ] #940 — a\r\n- [ ] #941 — b\r\n' \
    > "$TMPDIR/docs/plans/4-crlf.md"
printf '# Task 940: member\r\n\r\n**Depends on**: none\r\n' > "$TMPDIR/docs/tasks/next/940-member.md"
printf '# Task 941: member\r\n\r\n**Depends on**: 940\r\n' > "$TMPDIR/docs/tasks/next/941-member.md"
for view in check status; do
    if [ "$view" = check ]; then out=$(plan_check ""); else out=$(plan_status); fi
    assert_not_contains "$view prints no CR for a CRLF plan" "$out" $'\r'
    assert_contains "$view reads the CRLF title" "$out" "Carriage"
done
out=$(plan_check 4)
assert_not_contains "plan check 4 prints no CR" "$out" $'\r'
assert_contains "plan check 4 reads both CRLF members" "$out" "of 2"
assert_eq "CRLF member ids" "940 941" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/4-crlf.md | tr '\n' ' ' | sed 's/ $//')"

echo "Test: padded member ids and ghost members"
setup
make_plan 5 READY "- [ ] #007 — padded" >/dev/null
make_task 7 next
assert_eq "#007 resolves to task 7" "7" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/5-throwaway.md)"
assert_eq "#0 stays 0" "0" "$(cd "$TMPDIR" && printf -- '- #0 — z\n' > docs/plans/zero.md && source docs/sprintbias/lib.sh && sprintbias_plan_member_ids docs/plans/zero.md)"
out=$(plan_check "")
assert_not_contains "padded member is not missing" "$out" "missing"
setup
make_plan 6 READY "- [ ] #007 — ghost" >/dev/null
out=$(plan_check "")
assert_not_contains "ghost-only READY plan does not read backlog" "$out" "backlog"
assert_not_contains "ghost-only READY plan does not say plan start" "$out" "plan start"
assert_contains "ghost-only READY plan reads blocked on it" "$out" "plan 6    blocked  Throwaway  (#7 no task file)"
out=$(plan_check 6)
assert_not_contains "ghost-only report does not say plan start" "$out" "plan start"
assert_contains "ghost-only report counts it missing" "$out" "missing 1"
setup
make_plan 8 DRAFT "- [ ] #981 — ghost" >/dev/null
assert_contains "DRAFT plan with a ghost reads blocked" "$(plan_check "")" "(#981 no task file)"
setup
make_plan 9 STARTED "- [ ] #990 — open" "- [ ] #991 — ghost" >/dev/null
make_task 990 next
out=$(plan_check "")
assert_contains "STARTED plan with open work still names the ghost" "$out" "(#991 no task file)"

echo "Test: zero plans is an empty state"
setup
rc=0; out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || rc=$?
assert_eq "bare plan check with no plans exits 0" "0" "$rc"
assert_contains "no plans says so" "$out" "No plans yet."
assert_contains "no plans names newplan" "$out" 'Next: ./sprint.sh newplan "<name>"'
printf '# notes\n' > "$TMPDIR/docs/plans/notes.md"
rc=0; out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || rc=$?
assert_eq "only notes.md is still zero plans (exit 0)" "0" "$rc"
assert_contains "only notes.md is still zero plans" "$out" "No plans yet."
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 5 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "breaker: plan check <id> with no plans exits 1" "1" "$rc"
assert_contains "breaker: help names no plans yet as exit 0, not misuse" \
    "$(tr '\n' ' ' < "$SPRINTBIAS_SRC/help/plan.md")" '`0` nothing reads blocked, or no plans yet'

echo "Test: breaker — plan help says passive, never read-only"
assert_not_contains "help/plan.md drops read-only for plan check" \
    "$(grep -n 'plan check' "$SPRINTBIAS_SRC/help/plan.md")" "read-only"

# --- Task 507: one plan line in the folder words, shared by status and check ---
echo "Test: the plan board — one plan per word and per blocked cause"
FIXTURE="$SPRINTBIAS_SRC/../tests/fixtures/plan-board"
GOLDEN="$FIXTURE/clean.golden"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
rm -f "$TMPDIR/docs/sprintbias/config.local"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
board() { (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 "$@" </dev/null 2>&1) || true; }
bare=$(board bash docs/sprintbias/scripts/plan-check.sh)
line_of() { grep -E "^plan $1 " <<<"$bare"; }
assert_eq "backlog (draft) while the latch is DRAFT" "plan 1    backlog  Draft plan  (draft)" "$(line_of 1)"
assert_eq "backlog: scoped, not in the sprint" "plan 2    backlog  Scoped plan" "$(line_of 2)"
assert_eq "next: started, nothing worked yet" "plan 3    next     Started plan" "$(line_of 3)"
assert_eq "doing (running): a live session holds a member" "plan 4    doing    Running plan  (2 of 2 open, running)" "$(line_of 4)"
assert_eq "a budget stop reads doing (paused)" "plan 5    doing    Budget stop  (1 of 2 open, paused)" "$(line_of 5)"
assert_eq "a dependency wait reads doing" "plan 6    doing    Dependency wait  (1 of 2 open, paused)" "$(line_of 6)"
assert_eq "a held fix reads doing" "plan 7    doing    Held fix  (1 of 1 open, 1 open fix, paused)" "$(line_of 7)"
assert_eq "review: every member landed" "plan 8    review   Landed plan  (ready to close)" "$(line_of 8)"
assert_eq "done: every member signed off" "plan 9    done     Signed-off plan" "$(line_of 9)"
assert_eq "blocked: a failed run" "plan 10   blocked  Failed run  (#100 run failed)" "$(line_of 10)"
assert_eq "blocked: a doing/ claim with no session and no record" "plan 11   blocked  Stalled claim  (#110 claim stalled)" "$(line_of 11)"
assert_eq "blocked: sent back twice or more" "plan 12   blocked  Sent back twice  (#120 sent back twice or more)" "$(line_of 12)"
assert_eq "blocked: a task in blocked/" "plan 13   blocked  Blocked task  (#130 in blocked/)" "$(line_of 13)"
assert_eq "blocked: a member with no task file" "plan 14   blocked  Missing member  (#141 no task file)" "$(line_of 14)"
assert_eq "blocked: review/ with no proof" "plan 15   blocked  No proof  (#150 in review/ with no proof)" "$(line_of 15)"
# Without the live session, the running plan's claim is no longer held.
out=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/none" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true)
assert_contains "no live session: the old claim reads stalled" "$out" "plan 4    blocked  Running plan  (#40 claim stalled)"
# Breaker: a crashed session's registry file whose pid a newer process took is
# stale (as ./sprint.sh agents reads it), so the claim reads stalled.
mkdir -p "$TMPDIR/stale/sessions"
sleep 300 & reused=$!
printf '{"pid":%s,"cwd":"%s","kind":"interactive","name":"runner","status":"busy"}\n' \
    "$reused" "$(cd "$TMPDIR" && pwd -P)" > "$TMPDIR/stale/sessions/$reused.json"
touch -t 202601010000 "$TMPDIR/stale/sessions/$reused.json"
out=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/stale" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true)
kill "$reused" 2>/dev/null || true; wait "$reused" 2>/dev/null || true
assert_contains "breaker: a reused pid in a stale registry file reads stalled" "$out" "plan 4    blocked  Running plan  (#40 claim stalled)"
rm -rf "$TMPDIR/stale"

echo "Test: blocked outranks every other word, and lists every cause"
printf -- '- #50 — budget member\n- #130 — blocked member\n' >> "$TMPDIR/docs/plans/8-board.md"
assert_contains "a landed plan with one blocked member reads blocked" \
    "$(board bash docs/sprintbias/scripts/plan-check.sh)" "plan 8    blocked  Landed plan  (#130 in blocked/)"
printf -- '- #150 — unproven member\n' >> "$TMPDIR/docs/plans/8-board.md"
assert_contains "more causes are counted in the note" \
    "$(board bash docs/sprintbias/scripts/plan-check.sh)" "plan 8    blocked  Landed plan  (#130 in blocked/, +1 more)"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"

echo "Test: one lib function emits the cause records; plan check <id> prints them"
causes() { (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" && source docs/sprintbias/lib.sh \
    && sprintbias_plan_causes "docs/plans/$1-board.md"); }
assert_eq "failed record" "10|100|failed|CLI exited 1" "$(causes 10)"
assert_contains "stalled record" "$(causes 11)" "11|110|stalled|no live run, no stamp, untouched for "
assert_eq "sent-back record keeps its reason last" \
    "12|120|sent-back|sent back 2 times; last: The login test still fails on an empty password." "$(causes 12)"
assert_eq "blocked record" "13|130|blocked|open question: Which port does the server use?" "$(causes 13)"
assert_eq "missing record" "14|141|missing|listed in the plan, no task file on disk" "$(causes 14)"
assert_eq "unproven record" "15|150|unproven|in review/ with no **Proof**: line" "$(causes 15)"
assert_eq "no record for a doing plan" "" "$(causes 5)"
for p in 10 11 12 13 14 15; do
    rec="$(causes "$p")"
    IFS='|' read -r _p _id _cause _ev <<<"$rec"
    printed="$(board bash docs/sprintbias/scripts/plan-check.sh "$p" | sed -n '/^  Blocked:/,/^$/p' | grep -E '^  #')"
    assert_eq "plan check $p prints its record" "$(printf '  #%-5s %s: %s' "$_id" "$_cause" "$_ev")" "$printed"
done
assert_eq "plan-check.sh computes no cause itself" "" \
    "$(grep -nE 'Reworked|STALL_MIN|sprintbias_has_proof|\|(failed|stalled|unproven)\|' "$SPRINTBIAS_SRC/scripts/plan-check.sh" || true)"
assert_eq "summary_line is gone" "" "$(grep -n 'summary_line' "$SPRINTBIAS_SRC/scripts/plan-check.sh" || true)"
assert_eq "nobody wraps the summary in \$(...)" "" \
    "$(grep -nE '\$\(sprintbias_plan_summary' "$SPRINTBIAS_SRC/scripts/"*.sh "$SPRINTBIAS_SRC/../../sprint.sh" || true)"

echo "Test: status prints the same plan lines, one per plan, no member rows"
st=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash sprint.sh status </dev/null 2>&1) || true)
st_plain=$(printf '%s\n' "$st" | sed $'s/\033\\[[0-9;]*m//g')
assert_eq "status plan lines equal bare plan check's" "$(grep '^plan ' <<<"$bare")" "$(grep '^plan ' <<<"$st_plain")"
assert_contains "the Plans heading names plan check <id>" "$st_plain" "Plans:  (one line each; why: ./sprint.sh plan check <id>)"
assert_not_contains "no per-plan next: line" "$st_plain" "      next: ./sprint.sh"
assert_not_contains "no member rows" "$st_plain" "#40   "

echo "Test: bare plan check's Next ranks blocked, doing (paused), review, next, backlog"
rank_next() { board bash docs/sprintbias/scripts/plan-check.sh | tail -1; }
assert_eq "blocked wins" "Next: ./sprint.sh plan check 10" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/1[0-5]-board.md
assert_eq "then doing (paused)" "Next: ./sprint.sh work plan 5" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/[567]-board.md
assert_eq "then review (a running plan waits)" "Next: ./sprint.sh promote plan:8" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/8-board.md
assert_eq "then next" "Next: ./sprint.sh work plan 3" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/3-board.md
assert_eq "then backlog (READY starts)" "Next: ./sprint.sh plan start 2" "$(rank_next)"
rm -f "$TMPDIR"/docs/plans/2-board.md
assert_eq "a draft is chatted through" "Next: ./sprint.sh chat plan 1" "$(rank_next)"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 0 when no plan reads blocked" "0" "$rc"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 3 when one does" "3" "$rc"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh 13 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 3 for a blocked plan by id" "3" "$rc"
rc=0; (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh 8 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "exit 0 for a review plan by id" "0" "$rc"
# Breaker: a duplicated id where one copy reads blocked exits 3 and its Next
# is the blocked copy's command, in either file order.
sed 's/^# Plan 13:/# Plan 8:/' "$TMPDIR/docs/plans/13-board.md" > "$TMPDIR/docs/plans/8-dup.md"
rc=0; dup=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 bash docs/sprintbias/scripts/plan-check.sh 8 </dev/null 2>&1) ) || rc=$?
assert_eq "breaker: duplicated id with one blocked copy exits 3" "3" "$rc"
assert_eq "breaker: the blocked copy's command wins Next" "Next: ./sprint.sh chat 130" "$(tail -1 <<<"$dup")"
mv "$TMPDIR/docs/plans/8-dup.md" "$TMPDIR/docs/plans/08-dup.md"
dup=$( (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 bash docs/sprintbias/scripts/plan-check.sh 8 </dev/null 2>&1) || true)
assert_eq "breaker: blocked copy listed first still wins Next" "Next: ./sprint.sh chat 130" "$(tail -1 <<<"$dup")"
rm -f "$TMPDIR/docs/plans/08-dup.md"

echo "Test: clean.golden — status, bare plan check and plan check <id>, byte for byte"
# Dates and ages are masked; the board's mtimes are pinned, so no sleep.
snapshot() {
    local p
    {
        echo "=== status"
        (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash sprint.sh status </dev/null 2>&1) || true
        echo "=== plan check"
        (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh </dev/null 2>&1) || true
        for p in $(seq 1 15); do
            echo "=== plan check $p"
            (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh "$p" </dev/null 2>&1) || true
        done
    } | sed -E $'s/\033\\[[0-9;]*m//g; s/[0-9]{4}-[0-9]{2}-[0-9]{2}/<date>/g; s/(untouched for |last change )[0-9]+m/\\1<age>m/g'
}
if [ "${UPDATE_GOLDEN:-}" = "1" ]; then
    TZ=UTC snapshot > "$GOLDEN"
    echo "  (rewrote $GOLDEN)"
fi
for tz in UTC Asia/Tokyo; do
    if [ "$(TZ="$tz" snapshot)" = "$(cat "$GOLDEN" 2>/dev/null)" ]; then
        echo "  PASS: golden matches under TZ=$tz"; PASS=$((PASS + 1))
    else
        echo "  FAIL: golden differs under TZ=$tz (UPDATE_GOLDEN=1 rewrites it):"; FAIL=$((FAIL + 1))
        diff <(TZ="$tz" snapshot) "$GOLDEN" | head -20 || true
    fi
done

echo "Test: breaker — open work a live session holds is never sent to work plan"
# Plan 4 alone, its one open member in doing/ held by the live "runner"
# session: work plan 4 would start it a second time.
rm -f "$TMPDIR"/docs/plans/{1,2,3,5,6,7,8,9,10,11,12,13,14,15}-board.md
sed -i.bak '/#41/d' "$TMPDIR/docs/plans/4-board.md"; rm -f "$TMPDIR/docs/plans/4-board.md.bak"
find "$TMPDIR/docs/tasks" -name '*.md' ! -name '40-member.md' -delete
st=$(board bash sprint.sh status)
assert_contains "breaker: the plan still reads running" "$st" "plan 4    doing    Running plan  (1 of 1 open, running)"
assert_not_contains "breaker: status never says work plan for held work" "$st" "Next: ./sprint.sh work plan 4"
assert_eq "breaker: plan check <id> points at the live sessions" "Next: ./sprint.sh agents" \
    "$(board bash docs/sprintbias/scripts/plan-check.sh 4 | tail -1)"
out=$(board bash sprint.sh work plan 4 --dry-run)
assert_contains "breaker: work plan leaves a task a live session holds" "$out" "#40 is in flight in another work run or session"
assert_not_contains "breaker: work plan does not resume it" "$out" "resum"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
assert_contains "breaker: a running plan with backlog work still gives work plan" \
    "$(cd "$TMPDIR" && rm -f docs/plans/{1,2,3,5,6,7,8,9,10,11,12,13,14,15}-board.md \
        docs/tasks/next/* docs/tasks/backlog/* docs/tasks/review/* docs/tasks/blocked/* \
        docs/tasks/doing/1[01]0-member.md \
        && printf '# Task 41: member\n\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] works `bash t.sh`\n' > docs/tasks/backlog/41-member.md \
        && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" NO_COLOR=1 bash sprint.sh status </dev/null 2>&1 | tail -1)" \
    "Next: ./sprint.sh work plan 4"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"

# --- Task 510: a budget stop is the plan paused, never blocked (P3) ---
echo "Test: a budget-stamped blocked/ member reads doing (paused); with a question, blocked"
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
make_plan 160 STARTED "- [ ] #960 — a" "- [ ] #961 — b" >/dev/null
make_task 960 next
make_task 961 blocked
printf '\n## Outcome\n**Result**: budget\n**Reason**: hit its budget cap: raise BUDGET_WORK or split the task\n' \
    >> "$TMPDIR/docs/tasks/blocked/961-member.md"
out=$(plan_check 160)
assert_contains "budget stop reads doing, paused" "$out" "Plan state:  doing (2 of 2 open, paused)"
assert_not_contains "budget stop is no blocked cause" "$out" "Blocked:"
assert_contains "budget stop names its chat" "$out" "paused: budget stop: hit its budget cap"
rc=0; (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 160 </dev/null >/dev/null 2>&1) || rc=$?
assert_eq "budget stop exits 0" "0" "$rc"
assert_contains "status agrees" "$(plan_status)" "plan 160  doing    Throwaway  (2 of 2 open, paused)"
printf '\n### Questions for the developer\n\n- Split it or raise the cap?\n' >> "$TMPDIR/docs/tasks/blocked/961-member.md"
assert_contains "a budget stop with an open question reads blocked" "$(plan_check 160)" "Plan state:  blocked (#961 in blocked/)"
# Breaker (510): a hand-edited stamp, a plan never started, and a gate
# BLOCKED verdict on a budget-stopped task.
make_plan 161 DRAFT "- [ ] #962 — a" >/dev/null
make_task 962 blocked
printf '\n## Outcome\n**Result**:  Budget \n**Reason**: cap\n' >> "$TMPDIR/docs/tasks/blocked/962-member.md"
assert_contains "a hand-cased budget stamp on an unstarted plan reads doing, paused" \
    "$(plan_check 161)" "Plan state:  doing (1 of 1 open, paused)"
assert_contains "status agrees on the unstarted budget stop" "$(plan_status)" "plan 161  doing"
make_plan 162 STARTED "- [ ] #963 — a" >/dev/null
make_task 963 blocked
printf '\n## Questions\n\n**Status: BLOCKED**\n\n## Outcome\n**Result**: budget\n**Reason**: cap\n' \
    >> "$TMPDIR/docs/tasks/blocked/963-member.md"
assert_contains "a budget stop the gate stamped BLOCKED reads blocked" \
    "$(plan_check 162)" "Plan state:  blocked (#963 in blocked/)"
assert_contains "status agrees on the BLOCKED budget stop" "$(plan_status)" "plan 162  blocked"
# Breaker (510, round 2): the judge's CURRENCY block names the plan in the
# folder word, never the coarse internal "open".
printf '**Plan**: 160\n' >> "$TMPDIR/docs/tasks/next/960-member.md"
cur=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_currency_block docs/tasks/next/960-member.md "" 2>/dev/null | grep '^- Plan:')
assert_contains "currency block reads the plan's folder word" "$cur" "- Plan: 160 (reads blocked), lists this task"
assert_not_contains "currency block never prints the coarse word" "$cur" "(open)"
for f in "$SPRINTBIAS_SRC/scripts/plan-check.sh" "$SPRINTBIAS_SRC/lib.sh"; do
    assert_not_contains "$(basename "$f") names no old count variable" \
        "$(grep -nE '\b(LANDED|SIGNED)\b' "$f" || true)" "LANDED"
done

# --- Task 508: the plan rollup reads the task folders and fix tasks once ---
echo "Test: the task index reads every field the way the per-file readers do"
setup
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
# Odd forms beside the board: hand-written labels, CRLF, indented, fenced
# proof, a Result outside ## Outcome, an empty file, a padded id.
printf '# Task 801: odd\n\n**Owner:** Human (store)\n  **Held**: fix #3, fix #12\n**Fixes**: #70 and #9\n**Reworked**: 3x\n**Crew**: core\n\n## Outcome\n**Result**: Failed\n**Reason**: x\n' \
    > "$TMPDIR/docs/tasks/next/801-odd.md"
printf '# Task 802: crlf\r\n\r\n**Owner**: `human`\r\n**Crew**:\r\n\r\n## Completed\r\n\r\n**Proof**: 2026-01-01 · bash t.sh · PASS\r\n' \
    > "$TMPDIR/docs/tasks/review/802-crlf.md"
printf '# Task 803: fenced\n\n**Result**: budget\n\n## Completed\n\n```\n**Proof**: 2026-01-01 · bash t.sh · pass\n```\n\n## Outcome\n\n**Result**:  Incomplete \n' \
    > "$TMPDIR/docs/tasks/review/803-fenced.md"
: > "$TMPDIR/docs/tasks/backlog/804-empty.md"
printf '# Task 7: padded\n' > "$TMPDIR/docs/tasks/backlog/007-padded.md"
fields() {
    local f
    for f in docs/tasks/*/*.md; do
        printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$f" "$(sprintbias_meta_value "$f" Owner)" \
            "$(sprintbias_meta_value "$f" Held)" "$(sprintbias_meta_value "$f" Fixes)" \
            "$(sprintbias_meta_value "$f" Reworked)" "$(sprintbias_meta_value "$f" Crew)" \
            "$(sprintbias_has_proof "$f" && echo proof)" "$(sprintbias_outcome_result "$f")" \
            "$(sprintbias_is_human_task "$f" && echo human)" "$(sprintbias_held_fixes "$f" | tr '\n' ,)"
    done
}
live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && fields)
cached=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && fields)
assert_eq "cached fields equal the per-file readers" "$live" "$cached"
assert_contains "a hand-written Owner label reads" "$cached" "801-odd.md|Human (store)|"
assert_contains "Result is read only inside ## Outcome, lowercased" "$cached" "803-fenced.md|||||||incomplete||"
assert_contains "a CRLF proof line counts" "$cached" "802-crlf.md|\`human\`|||||proof||human|"
summaries() { local f; for f in docs/plans/*.md; do sprintbias_plan_summary "$f"; echo "$SPRINTBIAS_PLAN_WORD|$SPRINTBIAS_PLAN_HOLD|$SPRINTBIAS_PLAN_OPEN|$SPRINTBIAS_PLAN_LATCH"; done; }
board_live=$(cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" && source docs/sprintbias/lib.sh && summaries)
board_cached=$(cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && summaries)
assert_eq "every plan line reads the same with the index" "$board_live" "$board_cached"
assert_eq "plan member ids: padded, duplicated, checkbox forms" "7 12 3" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# P\n- #007 — a\n- [x] #12 — b\n- #7 — dup\n  - #99 — nested\n- [ ] #3' > p.md && sprintbias_plan_member_ids p.md | tr '\n' ' ' | sed 's/ $//')"

echo "Test: members come from ## Member tasks only"
assert_eq "a '- #5 is decided' note under ## Notes is not a member" "1 2" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 9: P\n\n## Member tasks\n\n- #1 — a\n- [x] #2 — b\n\n## Notes\n\n- #5 is decided\n\n## Crew\n\n- #6 lead\n' > m.md && sprintbias_plan_member_ids m.md | tr '\n' ' ' | sed 's/ $//')"
assert_eq "a CRLF plan ends the section at its next heading too" "1" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# P\r\n## Member tasks\r\n- #1 — a\r\n## Decisions\r\n- #5 is decided\r\n' > m.md && sprintbias_plan_member_ids m.md | tr '\n' ' ' | sed 's/ $//')"

# Breaker (task 557): the writers and the currency block agree with the reader.
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$TMPDIR/docs/tasks/.TEMPLATE-task.md"
for _i in 571 572 573 576; do printf '# Task %s: t%s\n\n**Plan**: none\n' $_i $_i > "$TMPDIR/docs/tasks/next/$_i-t.md"; done
assert_eq "add to a plan with no ## Member tasks heading keeps its members" "571 572 573" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 57: P\n\n## Members\n\n- #571 — a\n- #572 — b\n\n## Notes\n\ntext\n' > docs/plans/57-p.md \
       && sprintbias_plan_add_member docs/plans/57-p.md 573 && sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//'; rm -f docs/plans/57-p.md)"
assert_eq "add to a CRLF plan with no heading keeps CRLF and its members" "571 573|4" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 57: P\r\n\r\n- #571 — a\r\n' > docs/plans/57-p.md \
       && sprintbias_plan_add_member docs/plans/57-p.md 573 && echo "$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')|$(grep -c $'\r$' docs/plans/57-p.md)"; rm -f docs/plans/57-p.md)"
printf '# Task 575: orig\n\n**Plan**: 57\n\n**Proof**: 2026-01-01 · x · pass\n' > "$TMPDIR/docs/tasks/review/575-orig.md"
printf '# Task 576: other\n\n**Plan**: 57\n' > "$TMPDIR/docs/tasks/next/576-t.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh \
    && printf '# Plan 57: P\n\n## Why\n\n- #575 is the root cause\n\n## Member tasks\n\n- #575 — orig\n- #576 — other\n\n## Notes\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- it breaks" >/dev/null 2>&1 && echo "$SPRINTBIAS_FIX_ID:$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')")
assert_eq "a fix lands under the original's member line, not a note above the section" "575 ${out%%:*} 576" "${out#*:}"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sed -i.bak '/Held/d' docs/tasks/review/575-orig.md \
    && printf '# Plan 57: P\n\n## Member tasks\n\n- #576 — other\n\n## Notes\n\n- #575 was split\n' > docs/plans/57-p.md \
    && sprintbias_file_fix_task 575 "- again" >/dev/null 2>&1 && echo "$SPRINTBIAS_FIX_ID:$(sprintbias_plan_member_ids docs/plans/57-p.md | tr '\n' ' ' | sed 's/ $//')")
assert_eq "an original named only in a note: the fix still joins ## Member tasks" "576 ${out%%:*}" "${out#*:}"
cur=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && printf '# Plan 57: P\n\n## Member tasks\n\n- #576 — other\n\n## Notes\n\n- #575 was split\n' > docs/plans/57-p.md \
    && sprintbias_currency_block docs/tasks/review/575-orig.md "" 2>/dev/null | grep '^- Plan:'; rm -f docs/plans/57-p.md)
assert_contains "currency block: a task named only in a note is no longer listed" "$cur" "NO LONGER lists this task"
rm -f "$TMPDIR"/docs/tasks/*/57[0-9]-*.md "$TMPDIR"/docs/tasks/*/57[0-9]-*.md.bak

echo "Test: stage precedence — the first SPRINTBIAS_STAGES folder wins, indexed or not"
printf '# Task 805: twin\n' > "$TMPDIR/docs/tasks/backlog/805-twin.md"
printf '# Task 805: twin\n' > "$TMPDIR/docs/tasks/done/805-twin.md"
assert_eq "scan reads backlog over done" "backlog" "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_stage 805)"
assert_eq "index reads backlog over done" "backlog" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_task_stage 805)"

echo "Test: a task moved after the index is built reads its new folder"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build \
    && mv docs/tasks/next/30-member.md docs/tasks/review/30-member.md \
    && printf '%s %s ' "$(sprintbias_task_stage 30)" "$(sprintbias_task_path 30)" \
    && { sprintbias_has_proof docs/tasks/review/30-member.md && echo proof || echo noproof; } \
    && sprintbias_task_stage 99999 || echo "missing")
assert_eq "stage, path and fields follow the move" "review docs/tasks/review/30-member.md noproof
missing" "$out"
mv "$TMPDIR/docs/tasks/review/30-member.md" "$TMPDIR/docs/tasks/next/30-member.md"

echo "Test: an index inherited from the environment changes nothing"
out=$(cd "$TMPDIR" && SPRINTBIAS_TASK_INDEXED=1 SPRINTBIAS_IDX_PATH=docs/tasks/done/805-twin.md \
    SPRINTBIAS_IDX_FIX_PAIRS="805 30" SPRINTBIAS_IDX_PROOF=1 bash -c \
    'source docs/sprintbias/lib.sh; printf "[%s] " "${SPRINTBIAS_TASK_INDEXED:-}" "${SPRINTBIAS_IDX_FIX_PAIRS:-}"; sprintbias_task_stage 805; echo; sprintbias_task_index_build; export -p | grep -c "SPRINTBIAS_IDX\|SPRINTBIAS_TASK_INDEXED" || true')
assert_eq "lib.sh clears it when sourced, and never exports it" "[] [] backlog
0" "$out"
rm -f "$TMPDIR/docs/tasks/backlog/805-twin.md" "$TMPDIR/docs/tasks/done/805-twin.md"

echo "Test: race — a task flipping between next/ and review/ never reads missing"
SEED_PID=$$ bash "$FIXTURE/seed.sh" "$TMPDIR"
(
    cd "$TMPDIR" || exit 0
    for i in $(seq 1 15); do
        mv docs/tasks/next/30-member.md docs/tasks/review/30-member.md; sleep 0.02
        mv docs/tasks/review/30-member.md docs/tasks/next/30-member.md; sleep 0.02
    done
    : > flips.done
) &
flipper=$!
missing=0 runs=0
while [ ! -f "$TMPDIR/flips.done" ] || [ "$runs" -eq 0 ]; do
    out=$(cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$TMPDIR/.claude-home" bash docs/sprintbias/scripts/plan-check.sh 3 </dev/null 2>&1 || true)
    runs=$((runs + 1))
    case "$out" in *"no task file"*) missing=$((missing + 1)) ;; esac
done
wait "$flipper" 2>/dev/null || true
assert_eq "no run of $runs read #30 missing" "0" "$missing"

echo "Test: plan check and status run find, grep and sed a fixed number of times"
# 30 plans x 20 members = 600 tasks, every folder used, open fixes, one doing
# claim and one blocked task. Counting PATH wrappers prove the bound: the old
# per-plan scans ran these about 12,000 + 27,000 + 15,000 times here.
setup
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
rm -f "$TMPDIR/docs/sprintbias/config.local"
stages=(backlog next review done review done)
for p in $(seq 1 30); do
    {
        printf '# Plan %s: big %s\n\n**Status:** STARTED\n\n## Member tasks\n\n' "$p" "$p"
        for k in $(seq 1 20); do printf -- '- #%s — m\n' $((p * 100 + k)); done
    } > "$TMPDIR/docs/plans/$p-big.md"
    for k in $(seq 1 20); do
        id=$((p * 100 + k)); st=${stages[$((k % 6))]}
        [ "$id" -eq 101 ] && st=doing
        [ "$id" -eq 102 ] && st=blocked
        {
            printf '# Task %s: m\n\n**Depends on**: none\n' "$id"
            [ "$k" -eq 7 ] && printf '**Fixes**: #%s\n' $((p * 100 + 1))
            printf '\n## Done when (automated)\n\n- [ ] x `bash t.sh`\n'
            [ "$st" = review ] && printf '\n## Completed\n\n**Proof**: 2026-01-01 · bash t.sh · pass\n'
            [ "$st" = blocked ] && printf '\n### Questions for the developer\n\n- Which port?\n'
        } > "$TMPDIR/docs/tasks/$st/$id-m.md"
    done
done
mkdir -p "$TMPDIR/bin" "$TMPDIR/calls"
for c in find grep sed; do
    printf '#!/bin/sh\necho x >> "%s/calls/%s"\nexec %s "$@"\n' "$TMPDIR" "$c" "$(command -v "$c")" > "$TMPDIR/bin/$c"
    chmod +x "$TMPDIR/bin/$c"
done
calls() { if [ -f "$TMPDIR/calls/$1" ]; then wc -l < "$TMPDIR/calls/$1" | tr -d ' '; else echo 0; fi; }
for view in "plan check:bash docs/sprintbias/scripts/plan-check.sh" "status:bash sprint.sh status"; do
    name="${view%%:*}"; cmd="${view#*:}"
    rm -f "$TMPDIR"/calls/find "$TMPDIR"/calls/grep "$TMPDIR"/calls/sed
    out=$(cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" CLAUDE_CONFIG_DIR="$TMPDIR/none" NO_COLOR=1 $cmd </dev/null 2>&1 || true)
    assert_contains "$name prints all 30 plans" "$out" "plan 30   "
    n_find=$(calls find); n_grep=$(calls grep); n_sed=$(calls sed)
    if [ "$n_find" -le 5 ] && [ "$n_grep" -le 40 ] && [ "$n_sed" -le 20 ]; then
        echo "  PASS: $name: find=$n_find grep=$n_grep sed=$n_sed (bound 5/40/20)"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $name: find=$n_find grep=$n_grep sed=$n_sed exceeds the bound 5/40/20"; FAIL=$((FAIL + 1))
    fi
done
assert_contains "the blocked member still reads blocked" "$out" "#102 in blocked/"
assert_contains "an open fix still counts" "$out" "1 open fix"

echo "Test: one outcome reader — loop.sh and plan-check.sh call lib.sh's"
assert_eq "loop.sh has no reader of its own" "" "$(grep -n '_outcome_result()\|meta_value "$1" Result\|meta_value "$f" Result' "$SPRINTBIAS_SRC/scripts/loop.sh" || true)"
assert_contains "loop.sh reads the budget stamp through lib.sh" "$(cat "$SPRINTBIAS_SRC/scripts/loop.sh")" 'sprintbias_outcome_result "$f"'
printf '# Task 1: x\n\n> **Result**: budget\n\n## Outcome\n**Result**: Failed\n' > "$TMPDIR/one.md"
assert_eq "Failed reads failed, scoped to ## Outcome" "failed" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_outcome_result one.md)"

# --- Breaker (task 508): the index must never answer for a file it did not read ---
echo "Test: a file awk cannot read mid-build leaves later files reading live"
setup
printf '# Task 850: early\n\n**Owner**: agent\n' > "$TMPDIR/docs/tasks/backlog/850-early.md"
printf '# Task 851: proven\n\n**Owner**: human\n\n## Completed\n\n**Proof**: 2026-01-01 · bash t.sh · pass\n' \
    > "$TMPDIR/docs/tasks/review/851-proven.md"
probe() { printf '%s|%s' "$(sprintbias_has_proof docs/tasks/review/851-proven.md && echo proof)" \
    "$(sprintbias_meta_value docs/tasks/review/851-proven.md Owner)"; }
live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && probe)
# An awk wrapper that removes 850 first: the task moved between the glob and the read.
mkdir -p "$TMPDIR/bin"
printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = docs/tasks/backlog/850-early.md ] && rm -f "$a"; done\nexec %s "$@"\n' "$(command -v awk)" > "$TMPDIR/bin/awk"
chmod +x "$TMPDIR/bin/awk"
moved=$(cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && PATH="${PATH#*:}" && probe)
assert_eq "a task vanishing mid-build: 851 still reads its proof and Owner" "$live" "$moved"
rm -f "$TMPDIR/bin/awk"
printf '# Task 850: early\n' > "$TMPDIR/docs/tasks/backlog/850-early.md"; chmod 000 "$TMPDIR/docs/tasks/backlog/850-early.md"
locked=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && probe)
chmod 644 "$TMPDIR/docs/tasks/backlog/850-early.md"
assert_eq "an unreadable task file: 851 still reads its proof and Owner" "$live" "$locked"

echo "Test: open fix pairs with the index match the scan for odd file names"
setup
printf '# Task 860: target\n' > "$TMPDIR/docs/tasks/next/860-target.md"
printf '# Task 7: padded fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/backlog/007-padded-fix.md"
printf '# Task 861: twin fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/backlog/861-twin.md"
printf '# Task 861: twin fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/next/861-twin.md"
printf '# Task 862: done fix\n\n**Fixes**: #860\n' > "$TMPDIR/docs/tasks/done/862-done.md"
printf '# P\n\n- #860 — t\n' > "$TMPDIR/docs/plans/170-p.md"
pairs_live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_open_fixes docs/plans/170-p.md)
pairs_idx=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_plan_open_fixes docs/plans/170-p.md)
assert_eq "padded and twin fix tasks count the same with the index" "$pairs_live" "$pairs_idx"
assert_eq "the same index built twice reads the same" "$pairs_idx" \
    "$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_task_index_build && sprintbias_plan_open_fixes docs/plans/170-p.md)"

echo "Test: an empty task folder set and a board with no tasks"
setup
printf '# P\n\n**Status:** STARTED\n\n- #870 — t\n' > "$TMPDIR/docs/plans/171-p.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && echo "built:${SPRINTBIAS_TASK_INDEXED}" && { sprintbias_task_stage 870 || echo missing; })
assert_eq "no task files: build succeeds, lookups read missing" "built:1
missing" "$out"
rm -rf "$TMPDIR/docs/tasks"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && { sprintbias_task_stage 870 || echo missing; })
assert_eq "no docs/tasks at all: build succeeds" "missing" "$out"

echo "Test (breaker): a non-UTF-8 byte in one task file loses nothing after it"
setup
# A Latin-1 title (0xE9) made a UTF-8 awk abort on tolower, dropping every
# later file's fix pair and cached fields from the index.
printf '# Task 880: caf\xe9 \xff\n\n**Owner**: agent\n' > "$TMPDIR/docs/tasks/backlog/880-latin1.md"
printf '# Task 881: target\n' > "$TMPDIR/docs/tasks/next/881-target.md"
printf '# Task 882: fix\n\n**Fixes**: #881\n**Owner**: human\n' > "$TMPDIR/docs/tasks/next/882-fix.md"
# The proof keeps its written ' · ' fields (#451 reads the last as the result).
printf '# Task 883: proven\n\n## Completed\n\n**Proof**: 2026-11-10 · \xe9 x \xb7 · pass\n' > "$TMPDIR/docs/tasks/review/883-proven.md"
printf '# P\n\n- #881 — t\n' > "$TMPDIR/docs/plans/180-p.md"
pairs_live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_plan_open_fixes docs/plans/180-p.md)
pairs_idx=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && sprintbias_plan_open_fixes docs/plans/180-p.md)
assert_eq "an open fix after a Latin-1 file still counts" "882 881" "$pairs_idx"
assert_eq "the same pairs as the scan" "$pairs_live" "$pairs_idx"
live=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && fields 2>&1)
cached=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build && fields 2>&1)
assert_eq "cached fields equal the per-file readers with a stray byte" "$live" "$cached"
assert_contains "a proof line holding a stray byte still counts" "$cached" "883-proven.md||||||proof|"
assert_not_contains "no awk byte-sequence error leaks" "$cached" "illegal byte"
cp "$SPRINTBIAS_SRC/../../sprint.sh" "$TMPDIR/sprint.sh"
printf '# Task 884: a\n\n**Tests**: t\n' > "$TMPDIR/docs/tasks/review/884-a.md"
printf '# Task 879: b \xe9\n\n**Tests**: t\n' > "$TMPDIR/docs/tasks/review/879-b.md"
out=$(plan_status)
assert_contains "status lists a review/ task after a Latin-1 one" "$out" "884-a  (Tests set"

echo "Test (breaker): a long-lived board past ARG_MAX keeps its open fixes"
setup
# done/ grows forever; one awk given every file path failed with E2BIG and
# left the index empty, so every open fix vanished from the plan counts.
python3 - "$TMPDIR/docs/tasks/done" <<'PY'
import sys
slug = "x" * 200
for i in range(2000, 8000):
    open(f"{sys.argv[1]}/{i}-{slug}.md", "w").write("# T\n")
PY
printf '# Task 890: target\n' > "$TMPDIR/docs/tasks/next/890-target.md"
printf '# Task 891: fix\n\n**Fixes**: #890\n**Owner**: human\n' > "$TMPDIR/docs/tasks/backlog/891-fix.md"
printf '# P\n\n- #890 — t\n' > "$TMPDIR/docs/plans/181-p.md"
out=$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_task_index_build \
    && sprintbias_plan_open_fixes docs/plans/181-p.md && echo "owner=${SPRINTBIAS_IDX_OWNER[891]:-none}")
assert_eq "6,000 done/ files: the open fix and cached Owner survive" "891 890
owner==human" "$out"

# --- Task 591: plan start warns on oversized members and starts anyway ---
echo "Test 591: plan start prints the shape flags as warnings and still starts"
cat > "$TMPDIR/docs/tasks/backlog/895-member.md" <<'TASK'
# Task 895: New signup flow with stricter sign-in

**Depends on**: none

## Problem

Add a consent column, change the sign-in rule, ship a signup screen and update about 88 existing test suites.

## Done when (automated)

- [ ] A migration adds the consent column (`bash t.sh`)
- [ ] Update the 88 existing test suites to the new sign-in flow (`bash t.sh`)
TASK
make_plan 190 READY "- [ ] #895 — member" >/dev/null
out=$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh start 190 --commit-only 2>&1) || {
    echo "  FAIL: plan start with an oversized member should exit 0"; FAIL=$((FAIL + 1)); }
assert_contains "the flag prints as a warning" "$out" "⚠ #895   split, sweep: migration + rule change + UI + suite sweep (88 suites)"
assert_contains "it says the plan starts anyway" "$out" "Starting anyway; ./sprint.sh plan think 190 splits them."
assert_eq "the member still moves to next/" "yes" "$([ -f "$TMPDIR/docs/tasks/next/895-member.md" ] && echo yes || echo no)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
