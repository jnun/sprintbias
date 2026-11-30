#!/usr/bin/env bash
# Test: polish picks its scopes (task 668). Bare polish takes each plan that
# reads review and is not polished on this code, then the landed tasks in no
# plan that carry no **Polished** line; plan:N waits until every member has
# landed; a task that has not landed is refused; a clean pass stamps the plan
# and a second bare polish skips it; --safe changes no file but the reports.
# A stub CLI plays each lane — no real AI provider.

set -euo pipefail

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
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'
STUB
chmod +x "$TMP/stub"
export LANES="$TMP/lanes"

B="$TMP/b"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/tmp"
cp -R "$ROOT/docs/sprintbias" "$B/docs/"; cp "$ROOT/sprint.sh" "$B/"
rm -f "$B/docs/sprintbias/config.local"
printf 'BREAK=off\n' >> "$B/docs/sprintbias/config"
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

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
