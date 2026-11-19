#!/usr/bin/env bash
# Test: plan check's Shape block (task 591) — member count, critical path,
# widest set, overlap groups and oversized-member flags, from lib.sh's
# sprintbias_plan_shape / sprintbias_task_shape. Sandboxed project, no AI.

set -euo pipefail

PASS=0
FAIL=0
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT
mkdir -p "$TMPDIR/docs/plans" "$TMPDIR/docs/tasks"/{backlog,next,doing,review,done,blocked}
cp -R "$SPRINTBIAS_SRC" "$TMPDIR/docs/sprintbias"
git -C "$TMPDIR" init -q

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()  { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3')"; fi; }
hasnt() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (must not contain '$3')"; else ok "$1"; fi; }
eq()   { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$2', got '$3')"; fi; }

# plan ID MEMBER_ID... -> a READY plan listing the members.
plan() {
    local id="$1" m; shift
    { printf '# Plan %s: Shape\n\n**Status:** READY\n\n## Goal\nShape.\n\n## Members\n' "$id"
      for m in "$@"; do printf -- '- [ ] #%s — member\n' "$m"; done; } > "$TMPDIR/docs/plans/$id-shape.md"
}

# task ID FOLDER DEPS TOUCHING [DONE_WHEN_ITEM...] -> a small task file.
task() {
    local id="$1" folder="$2" deps="$3" touch="$4" d; shift 4
    { printf '# Task %s: small fix\n\n**Depends on**: %s\n\n## Problem\n\nA typo.\n\n## Done when (automated)\n\n' "$id" "$deps"
      if [ "$#" -eq 0 ]; then printf -- '- [ ] The typo is gone (`bash t.sh`)\n'; fi
      for d in "$@"; do printf -- '- [ ] %s\n' "$d"; done
      printf '\n## Grounding\n\n**Touching:** %s\n' "$touch"; } > "$TMPDIR/docs/tasks/$folder/$id-member.md"
}

check() { (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh check "$1" 2>&1) || true; }
shape_of() { (cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_task_shape "$1"' _ "$1"); }

# ── 1. Field task: split and sweep; a one-file fix: no flag ──────────
echo "Test 1: the field-shaped task is flagged split and sweep; a one-file fix is not"
cat > "$TMPDIR/docs/tasks/backlog/10-member.md" <<'EOF'
# Task 10: New signup flow with stricter sign-in

**Depends on**: none

## Problem

Users sign up through an old page. We add a column for consent, change the sign-in rule, ship a new signup screen and update about 88 existing test suites.

## Done when (automated)

- [ ] A migration adds the consent column (`bash t.sh`)
- [ ] Sign-in rejects unverified accounts (`bash t.sh`)
- [ ] The signup screen shows the consent checkbox (`bash t.sh`)
- [ ] Update the 88 existing test suites to the new sign-in flow (`bash t.sh`)

## Grounding

**Touching:** db/migrate/001_consent.rb, app/auth/signin.rb, app/views/signup.html
EOF
task 11 backlog none "src/typo.sh"
plan 1 10 11
out="$(check 1)"
has "Shape block prints" "$out" "Shape:       2 members"
has "field task flagged split and sweep" "$out" "#10    split, sweep:"
has "the reason names each kind in plain words" "$out" "migration + rule change + UI + suite sweep (88 suites)"
has "the flag points at plan think, not the split command" "$out" "plan think splits it and moves the sweep out"
hasnt "the one-file fix is not flagged" "$out" "#11    s"
row="$(shape_of docs/tasks/backlog/11-member.md)"
eq "task_shape: one-file fix has no flag" "" "$(printf '%s' "$row" | cut -d$'\037' -f6)"
row="$(shape_of docs/tasks/backlog/10-member.md)"
eq "task_shape: field kinds" "migration,rule,ui,suites" "$(printf '%s' "$row" | cut -d$'\037' -f2)"
eq "task_shape: field size score (4 done + 3 touching + 12 + 5)" "24" "$(printf '%s' "$row" | cut -d$'\037' -f5)"

# ── 2. The count rules ───────────────────────────────────────────────
echo "Test 2: more than 8 Done when items or 15 Touching paths splits; a two-suite edit is no sweep"
task 20 next none "a.sh" i1 i2 i3 i4 i5 i6 i7 i8 i9
task 21 next none "$(printf 'p%s.sh, ' $(seq 1 16))"
task 22 next none "a.sh" "Update the two existing suites for the new label (\`bash t.sh\`)"
task 23 next none "b.sh" "Update every existing test suite to the new flag (\`bash t.sh\`)"
task 24 next none "c.sh" i1 i2 i3 i4 i5 i6 i7 i8
plan 2 20 21 22 23 24
out="$(check 2)"
has "nine Done when items: split" "$out" "#20    split: 9 Done when items"
has "sixteen Touching paths: split" "$out" "#21    split: 16 Touching paths"
hasnt "a two-suite edit is no sweep" "$out" "#22    s"
has "every suite: sweep" "$out" "#23    sweep: suite sweep (all suites) — plan think moves the sweep to its own task"
hasnt "exactly eight Done when items: no flag" "$out" "#24    s"

# ── 3. Path, widest, overlap ─────────────────────────────────────────
echo "Test 3: critical path, widest set and overlap groups"
task 30 next none "src/a.sh"
task 31 next 30 "src/a.sh, src/b.sh"
task 32 next 31 "src/c.sh, CHANGELOG.md"
task 33 next 30 "src/b.sh"
task 34 next none "src/d.sh"
plan 3 30 31 32 33 34
out="$(check 3)"
has "path 3, widest 2" "$out" "5 members · critical path 3 tasks · widest 2 at once"
has "the chain itself" "$out" "Path:        #30 → #31 → #32"
has "overlap group for src/a.sh" "$out" "#30 #31  src/a.sh"
has "overlap group for src/b.sh" "$out" "#31 #33  src/b.sh"
hasnt "shared changelog never groups" "$out" "CHANGELOG.md"
# Overlap reads ### Files changed too, in review/ as well; References are reads.
printf '\n## References\n\nsrc/d.sh (the reader)\n' >> "$TMPDIR/docs/tasks/next/30-member.md"
printf '# Task 35: landed\n\n**Depends on**: none\n\n## Completed\n\n### Files changed\nsrc/d.sh\n' > "$TMPDIR/docs/tasks/review/35-member.md"
plan 3 30 31 32 33 34 35
out="$(check 3)"
has "a Files changed path overlaps a Touching path" "$out" "#34 #35  src/d.sh"
hasnt "a References path (a read) is no overlap" "$out" "#30 #34 #35  src/d.sh"

# ── 4. Edge cases ────────────────────────────────────────────────────
echo "Test 4: empty, one, cycle, outside dependency, missing file, prose in Touching"
plan 40
out="$(check 40)"
hasnt "no members: no Shape block" "$out" "Shape:"
has "no members: report unchanged" "$out" "Plan 40 has no member tasks yet."

task 41 next none "src/one.sh"
plan 41 41
out="$(check 41)"
has "one member: path 1, widest 1" "$out" "1 member · critical path 1 task · widest 1 at once"
hasnt "one member: no overlap" "$out" "Overlap:"
hasnt "one member: no Path line" "$out" "Path:"

task 42 next 43 "x1.sh"; task 43 next 42 "x2.sh"; task 44 next 42 "x3.sh"; task 45 next 9999 "x4.sh"; task 46 next 45 "x5.sh"
plan 42 42 43 44 45 46
# A hang fails here instead of stalling the suite (timeout when present).
T=""; command -v timeout >/dev/null 2>&1 && T="timeout 10"
out="$($T bash -c "cd '$TMPDIR' && bash docs/sprintbias/scripts/plan.sh check 42" 2>&1 || true)"
has "cycle is named once" "$out" "Cycle:       #42 #43 — their Depends on loops; left out of the path"
eq "cycle named only once" "1" "$(grep -c 'Cycle:' <<<"$out")"
has "outside dependency ignored; cycle not counted as chain" "$out" "5 members · critical path 2 tasks · widest 2 at once"
has "the chain skips the cycle" "$out" "Path:        #45 → #46"

task 51 next 51 "s1.sh"; task 52 next none "s2.sh"
plan 51 51 52
out="$(check 51)"
has "a task that depends on itself is a loop of one" "$out" "Cycle:       #51 — its Depends on names itself"
has "the loop of one is no chain" "$out" "2 members · critical path 1 task · widest 1 at once"

task 47 next none "src/m.sh"
plan 47 47 4777
out="$(check 47)"
has "missing member: skipped, counted" "$out" "2 members · critical path 1 task · widest 1 at once · missing 1"

task 48 next none "https://example.com/a/b.sh, docs/lib.sh:12, and/or N/A src/z.sh-ish (see notes)"
task 49 next none "docs/lib.sh"
plan 48 48 49
out="$(check 48)"
has "line suffix reads as the path" "$out" "#48 #49  docs/lib.sh"
hasnt "URL is no path" "$out" "example.com"
hasnt "and/or is prose" "$out" "and/or"

# ── 5. Advice only: exit code and Next unchanged ─────────────────────
echo "Test 5: flags change neither the exit code nor the Next line"
task 50 next none "a.sh"
plan 50 50
rc_a=0; outa="$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh check 50 2>&1)" || rc_a=$?
cp "$TMPDIR/docs/tasks/backlog/10-member.md" "$TMPDIR/docs/tasks/next/50-member.md"
sed -i.bak 's/^# Task 10/# Task 50/' "$TMPDIR/docs/tasks/next/50-member.md"; rm -f "$TMPDIR/docs/tasks/next/50-member.md.bak"
rc_b=0; outb="$(cd "$TMPDIR" && bash docs/sprintbias/scripts/plan.sh check 50 2>&1)" || rc_b=$?
has "flagged member shows" "$outb" "#50    split, sweep:"
eq "same exit code" "$rc_a" "$rc_b"
eq "same Next line" "$(grep '^Next:' <<<"$outa")" "$(grep '^Next:' <<<"$outb")"

# ── 6. Flags only for work not landed ────────────────────────────────
echo "Test 6: a landed member is counted but never flagged"
cp "$TMPDIR/docs/tasks/backlog/10-member.md" "$TMPDIR/docs/tasks/review/60-member.md"
plan 60 60
out="$(check 60)"
has "counted" "$out" "1 member · critical path 1 task"
hasnt "not flagged" "$out" "Flags:"

# ── 7. Speed: 24 members under 2 seconds ─────────────────────────────
echo "Test 7: the Shape block for a 24-member plan takes under 2 seconds"
ids=""
for i in $(seq 100 123); do
    dep=none; [ "$i" -gt 100 ] && dep=$((i - 1))
    task "$i" next "$dep" "src/f$((i % 5)).sh, src/g$i.sh" i1 i2 i3
    ids="$ids $i"
done
# shellcheck disable=SC2086
plan 99 $ids
start=$(python3 -c 'import time; print(time.time())')
out="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_task_index_build; sprintbias_plan_shape docs/plans/99-shape.md')"
secs=$(python3 -c "import time; print(round(time.time() - $start, 2))")
has "24 members, chain of 24" "$out" "24 members · critical path 24 tasks · widest 1 at once"
if python3 -c "import sys; sys.exit(0 if $secs < 2 else 1)"; then ok "took ${secs}s"; else bad "took ${secs}s (over 2s)"; fi

# ── 8. Breaker (task 591 review): cases written to fail ──────────────
echo "Test 8: an empty member file keeps every flag on its own member"
task 80 next none "a.sh"
: > "$TMPDIR/docs/tasks/next/81-member.md"
cp "$TMPDIR/docs/tasks/backlog/10-member.md" "$TMPDIR/docs/tasks/next/82-member.md"
sed -i.bak 's/^# Task 10/# Task 82/' "$TMPDIR/docs/tasks/next/82-member.md"; rm -f "$TMPDIR/docs/tasks/next/82-member.md.bak"
plan 80 80 81 82
out="$(check 80)"
has "the field-shaped member keeps its flag" "$out" "#82    split, sweep:"
hasnt "the empty member is not flagged" "$out" "#81    s"
row="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_task_shape "$@"' _ docs/tasks/next/81-member.md docs/tasks/next/82-member.md | sed -n 2p)"
eq "task_shape: the row after an empty file is its own" "docs/tasks/next/82-member.md" "$(printf '%s' "$row" | cut -d$'\037' -f1)"

echo "Test 9: a member between two loops is no part of either"
task 90 next 92 "b0.sh"; task 91 next 90 "b1.sh"; task 92 next 91 "b2.sh"
task 93 next 92 "b3.sh"; task 94 next "93, 95" "b4.sh"; task 95 next 94 "b5.sh"
plan 90 90 91 92 93 94 95
out="$(check 90)"
has "the loops are named, the bridge is not" "$out" "Cycle:       #90 #91 #92 #94 #95 —"
has "the bridge alone is the path" "$out" "critical path 1 task"

echo "Test 10: the Proof line under ### Files changed is no changed file"
task 96 review none "a96.sh"
printf '\n## Completed\n\n### Files changed\nsrc/one.sh\n\n**Proof**: 2026-01-01 · bash docs/tests/shared.sh · pass\n' >> "$TMPDIR/docs/tasks/review/96-member.md"
task 97 next none "docs/tests/shared.sh"
plan 96 96 97
out="$(check 96)"
hasnt "a test run is no overlap" "$out" "docs/tests/shared.sh"
fc="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_declared_files "$1" all' _ docs/tasks/review/96-member.md | grep '^F' || true)"
eq "Files changed reads only its list" "F	src/one.sh" "$fc"

echo "Test 11: overlap agrees with work's collision check on partial paths and folders"
task 98 next none "lib.sh"; task 99 next none "docs/sprintbias/lib.sh"
task 100 next none "db/migrations/"; task 101 next none "db/migrations/001.sql"
plan 97 98 99 100 101
out="$(check 97)"
has "a partial path overlaps its full path" "$out" "#98 #99  docs/sprintbias/lib.sh"
has "a folder overlaps a file inside it" "$out" "#100 #101  db/migrations/001.sql"

echo "Test 12: run twice, the same Shape block"
eq "deterministic" "$(check 90)" "$(check 90)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
