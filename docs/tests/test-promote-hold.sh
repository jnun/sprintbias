#!/usr/bin/env bash
# Test: promote's one hold rule (task 485). A review/ task closes only when
# every Depends on prerequisite has landed (review/ with a **Proof**: line, or
# done/) and every fix its **Held** line names is in done/. The page states the
# rule once, and each run ends with a result line, then Next: ./sprint.sh ….
#
# Sandboxed board, breaker off, no AI. Discovered by run-all.sh.
# (Split from test-promote.sh so each runs under a minute.)

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
# The breaker before sign-off has its own test (test-edge-cases.sh); these
# fixtures check the shell gates, so it stays off here.
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote-hold.sh ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -euo pipefail
export SPRINTBIAS_BREAK=off NO_COLOR=1

PASS=0
FAIL=0
SB="$SB_SRC/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
in_dir() { if [ -f "$B/docs/tasks/$2/$3" ]; then ok "$1"; else bad "$1 (not in $2/: $3)"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

B="$TMP/b"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tests" "$B/docs/tmp"
cp -R "$SB" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias.local.conf"
git -C "$B" init -q
printf '#!/usr/bin/env bash\nexit 0\n' > "$B/docs/tests/green.sh"
pr() { (cd "$B" && bash docs/sprintbias/scripts/ship.sh "$@" </dev/null 2>&1) || true; }
PROOF='\n## Completed\n\n**Proof**: 2026-10-25 · bash docs/tests/green.sh · pass\n'
dep() {  # dep ID DEPENDS [DIR] [EXTRA] → a task with green Tests
    printf '# Task %s: t\n\n**Tests**: docs/tests/green.sh\n**Depends on**: %s\n%s' "$1" "$2" "${4:-}" \
        > "$B/docs/tasks/${3:-review}/$1-t.md"
}
last_two() { printf '%s\n' "$1" | grep -v '^[[:space:]]*$' | tail -2; }

echo "A prerequisite in review/ with proof releases its dependent"
dep 1 none review; printf "$PROOF" >> "$B/docs/tasks/review/1-t.md"
dep 2 1
out="$(pr 2)"
in_dir "dependent of a landed prerequisite closes" done 2-t.md
has "it says proven green" "$out" "#2  proven green → done/"

echo "A noted proof below a later heading lands its prerequisite (#451)"
dep 21 none review; printf '\n## Completed\n\n## Test log\n\nran\n\n**Proof**: 2026-10-25 · bash docs/tests/green.sh · pass (90)\n' >> "$B/docs/tasks/review/21-t.md"
printf '# Plan 7: p\n\n**Status:** STARTED\n\n## Goal\n\nx\n\n## Member tasks\n\n- #21\n' > "$B/docs/plans/7-p.md"
out="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 7 </dev/null 2>&1 || true)"
lacks "plan check: not unproven" "$out" "unproven"
has "plan check: counts it landed" "$out" "in review 1"
dl="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh 2>/dev/null; sprintbias_dep_landed 21 && echo yes || echo no')"
dli="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh 2>/dev/null; sprintbias_task_index_build; sprintbias_dep_landed 21 && echo yes || echo no')"
has "work's readiness check: landed (live)" "$dl" "yes"
has "work's readiness check: landed (index)" "$dli" "yes"
dep 22 21
out="$(pr 22)"
in_dir "promote releases its dependent" done 22-t.md

echo "A prerequisite in review/ without proof holds its dependent"
dep 3 none review
dep 4 3
out="$(pr 4)"
in_dir "dependent stays in review/" review 4-t.md
has "the hold names the unproven prerequisite" "$out" "#3 → in review, unproven"
has "the Held line states the rule" "$out" "Held = a **Depends on** prerequisite is not in review (review/ with a"
lacks "no 'not yet in review/ or done/' wording" "$out" "not yet in review/ or"

echo "A prerequisite still open holds; one in done/ releases"
dep 5 none backlog
dep 6 5
out="$(pr 6)"
in_dir "open prerequisite holds" review 6-t.md
has "the hold names its stage" "$out" "#5 → backlog"
mv "$B/docs/tasks/backlog/5-t.md" "$B/docs/tasks/done/5-t.md"
pr 6 >/dev/null
in_dir "prerequisite in done/ releases" done 6-t.md

echo "A Held original waits for its fix in done/, not just landed"
dep 7 none review "**Held**: fix #8
$(printf "$PROOF")"
dep 8 none review; printf "$PROOF" >> "$B/docs/tasks/review/8-t.md"
out="$(pr 7)"
in_dir "fix landed but not in done/: original held" review 7-t.md
has "the hold names the fix" "$out" "fix #8 → review"
mv "$B/docs/tasks/review/8-t.md" "$B/docs/tasks/done/8-t.md"
pr 7 >/dev/null
in_dir "fix in done/: original closes" done 7-t.md

echo "--accept obeys the same rule"
printf '# Task 9: t\n\n**Tests**: none\n**Depends on**: 3\n' > "$B/docs/tasks/review/9-t.md"
out="$(pr --accept 9)"
in_dir "--accept holds on an unproven prerequisite" review 9-t.md
has "--accept says held" "$out" "#9  held in review/ — waits for:"

echo "Each run ends with a result line, then Next"
out="$(pr 4)"
has "held run: result line" "$(last_two "$out")" "▸ 0 shipped, 0 sent back to work, 1 held, 0 skipped (no **Tests**)"
case "$(last_two "$out" | tail -1)" in "Next: ./sprint.sh "*) ok "held run: last line is Next" ;; *) bad "held run: last line is Next" ;; esac
out="$(pr --dry-run)"
case "$(last_two "$out" | tail -1)" in "Next: ./sprint.sh ship"*"run it for real") ok "dry run: Next is the real run" ;; *) bad "dry run: Next is the real run ($(last_two "$out" | tail -1))" ;; esac

echo "The page states the rule once"
P="$(cat "$SB/help/ship.md")"
is_n() { if [ "$2" -eq "$3" ]; then ok "$1"; else bad "$1 (expected $3, got $2)"; fi; }
is_n "one '**The hold rule.**' paragraph" "$(grep -c '^\*\*The hold rule\.\*\*' <<<"$P")" 1
lacks "no 'are already closed'" "$P" "are already closed"
lacks "no 'not yet in review/'/'done/'" "$P" "not yet in \`review/\`/\`done/\`"
has "the rule names landed as review/ with proof, or done/" "$P" 'prerequisite is in review (in `review/` with a `**Proof**:` line, or in `done/`)'

# #556: the help lists the breaker before the Check: commands, as promote.sh runs them.
# A missing heading or call reports a FAIL (|| true keeps pipefail from aborting).
_hb=$(grep -n '^- \*\*The breaker first\*\*' "$SB/help/ship.md" | cut -d: -f1 || true)
_hc=$(grep -n '^- \*\*Checks next\*\*' "$SB/help/ship.md" | cut -d: -f1 || true)
_cb=$(grep -n '^sprintbias_break_signoff ' "$SB/scripts/ship.sh" | cut -d: -f1 || true)
_cc=$(grep -n '^promote_checks ' "$SB/scripts/ship.sh" | cut -d: -f1 || true)
is_n "help: breaker bullet above the Checks bullet" "$([ -n "$_hb" ] && [ -n "$_hc" ] && [ "$_hb" -lt "$_hc" ] && echo 1 || echo 0)" 1
is_n "promote.sh: breaker runs before the checks" "$([ -n "$_cb" ] && [ -n "$_cc" ] && [ "$_cb" -lt "$_cc" ] && echo 1 || echo 0)" 1
# plan:N is sign-off only: one breaker call (task sign-off), none in the plan batch.
is_n "promote.sh plan:N runs no breaker (each member had its own)" "$(grep -c 'sprintbias_break_signoff "\$BREAK_JOBS"' "$SB/scripts/ship.sh" || true)" 1
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
