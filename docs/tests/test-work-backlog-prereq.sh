#!/usr/bin/env bash
# Test: plain `work` brings in a backlog/ task that queued next/ work Depends on
# (task 736). The board is seeded as an upgrade leaves it: a blocked/-era file
# moved to backlog/ by setup.sh's retire_blocked_folder. The lib-work-stub.sh
# stub plays the gate and the worker; no live AI.
#   1. --dry-run names the prerequisite and moves nothing.
#   2. The gate runs once on it; it is worked, then its dependent, in one run.
#   3. A gate with no verdict (NOSTAMP) leaves it in backlog/; the next run makes
#      no gate call on the unchanged file; an edit brings it back to the gate.
#   4. A Done when naming no test, or **Owner**: human, gets no gate call.
#   5. Breaker cases: --force --dry-run, a backlog/ chain, Depends on forms,
#      a BACKLOG verdict, a doing/ resume.
#   6. Emit mode (#741): the check prints and work stops; a kept file is not
#      checked again until it changes; a READY one leaves no kept entry.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail
# shellcheck source=/dev/null
source "$(dirname "$0")/lib-work-stub.sh"
SETUP_SH="$ROOT/setup.sh"

# blocked2 → blocked/2-*.md as an older reviewer left it: BLOCKED stamp, a
# ## BLOCKED section, one open question with a suggestion, a testable Done when.
blocked2() {
    mkdir -p "$B/docs/tasks/blocked"
    cat > "$B/docs/tasks/blocked/2-thing-2.md" <<'EOF'
# Task 2: Thing 2

**Depends on**: none

## Problem

X

## Done when (automated)

- [ ] `true`

## BLOCKED

Which format should the export use?

## Questions

**Status: BLOCKED**

### Questions for the developer
1. Which format should the export use? (Suggestion: CSV, the format the import reads)
EOF
}
# upgrade → setup.sh's own blocked/ retirement, run in the board.
upgrade() { (cd "$B" && bash -c 'source "$1" >/dev/null 2>&1; retire_blocked_folder' _ "$SETUP_SH" >/dev/null 2>&1); }
# btask ID DONE_WHEN [META] → a plain backlog/ task
btask() {
    printf '# Task %s: Thing %s\n\n**Depends on**: none\n%b\n## Problem\n\nX\n\n## Done when (automated)\n\n- [ ] %s\n' \
        "$1" "$1" "${3:-}" "$2" > "$B/docs/tasks/backlog/$1-thing-$1.md"
}
gates() { grep -c "^gate $1-" "$STUB_EVENTS" 2>/dev/null || true; }
reset() { rm -rf "$B"/docs/tasks/*/*.md "$B/docs/tmp"/* "$STUB_EVENTS"; touch "$STUB_EVENTS"; }

echo "=== plain work brings in backlog/ prerequisites ==="

echo "1. Upgrade leaves #2 in backlog/; --dry-run names it, moves nothing"
reset; blocked2; task 3 2; upgrade
check "retire_blocked_folder moved #2 to backlog/" '[ -f "$B/docs/tasks/backlog/2-thing-2.md" ] && [ ! -d "$B/docs/tasks/blocked" ]'
out="$(work --dry-run)"
check "dry run names #2" 'grep -qF "would gate backlog/ prerequisite(s) 2" <<<"$out"'
check "dry run makes no gate call" '[ "$(gates 2)" = 0 ]'
check "dry run moves nothing" '[ -f "$B/docs/tasks/backlog/2-thing-2.md" ] && [ -f "$B/docs/tasks/next/3-thing-3.md" ]'

echo "2. One run: gate #2 once, work #2 then #3"
out="$(STUB_PAUSE=0 work)"
check "#2 gated once" '[ "$(gates 2)" = 1 ]'
check "#2 in review/" '[ -f "$B/docs/tasks/review/2-thing-2.md" ]'
check "#3 in review/" '[ -f "$B/docs/tasks/review/3-thing-3.md" ]'
check "#2 worked before #3" '[ "$(grep -n "^work-start 2 " "$STUB_EVENTS" | cut -d: -f1)" -lt "$(grep -n "^work-start 3 " "$STUB_EVENTS" | cut -d: -f1)" ]'

echo "3. NOSTAMP: stays in backlog/, no repeat gate until the file changes"
reset; blocked2; task 3 2; upgrade
out="$(STUB_GATE=NOSTAMP STUB_PAUSE=0 work)"
check "first run gates #2" '[ "$(gates 2)" = 1 ]'
check "#2 stays in backlog/" '[ -f "$B/docs/tasks/backlog/2-thing-2.md" ]'
check "#3 waits in next/" '[ -f "$B/docs/tasks/next/3-thing-3.md" ]'
out="$(STUB_GATE=NOSTAMP STUB_PAUSE=0 work)"
check "second run makes no gate call on the unchanged file" '[ "$(gates 2)" = 1 ]'
check "#3 still waits, its hold names #2" 'grep -qE "2 \(backlog/" <<<"$out"'
printf '\nEdited.\n' >> "$B/docs/tasks/backlog/2-thing-2.md"
out="$(STUB_GATE=NOSTAMP STUB_PAUSE=0 work)"
check "an edit brings #2 back to the gate" '[ "$(gates 2)" = 2 ]'

echo "4. No gate call: Done when names no test, or person work"
reset
btask 2 'it works'
btask 4 '`true`' '**Owner**: human\n'
task 3 2
task 5 4
out="$(STUB_PAUSE=0 work)"
check "untestable #2 not gated" '[ "$(gates 2)" = 0 ]'
check "person #4 not gated" '[ "$(gates 4)" = 0 ]'
check "both stay in backlog/" '[ -f "$B/docs/tasks/backlog/2-thing-2.md" ] && [ -f "$B/docs/tasks/backlog/4-thing-4.md" ]'

echo "5. Breaker cases (#736): --force, chains, Depends on forms, BACKLOG, resume"
reset; btask 2 '`true`'; task 3 2
out="$(work --force --dry-run)"
check "--force --dry-run names no backlog/ prerequisite (--force skips the gate)" '! grep -qF "would gate backlog/" <<<"$out"'
reset; btask 1 '`true`'; btask 2 '`true`'; sed -i.b 's/^\*\*Depends on\*\*: none/**Depends on**: 1/' "$B/docs/tasks/backlog/2-thing-2.md" && rm -f "$B/docs/tasks/backlog/2-thing-2.md.b"; task 3 2
out="$(STUB_PAUSE=0 work)"
check "chain 3→2→1 in backlog/: both gated once, all three in review/" '[ "$(gates 1)" = 1 ] && [ "$(gates 2)" = 1 ] && [ -f "$B/docs/tasks/review/1-thing-1.md" ] && [ -f "$B/docs/tasks/review/2-thing-2.md" ] && [ -f "$B/docs/tasks/review/3-thing-3.md" ]'
reset; btask 2 '`true`'; btask 5 '`true`'; task 3 '#2'; task 4 '2 (needs the API), 5'
out="$(STUB_PAUSE=0 work)"
check "Depends on as #2 and \"2 (reason), 5\" brings both in" '[ -f "$B/docs/tasks/review/2-thing-2.md" ] && [ -f "$B/docs/tasks/review/5-thing-5.md" ] && [ -f "$B/docs/tasks/review/4-thing-4.md" ]'
reset; btask 2 '`true`'; task 3 2
out="$(STUB_GATE=BACKLOG STUB_PAUSE=0 work)"; out="$(STUB_GATE=BACKLOG STUB_PAUSE=0 work)"
check "a BACKLOG verdict is not paid for again on the unchanged file" '[ "$(gates 2)" = 1 ] && [ -f "$B/docs/tasks/backlog/2-thing-2.md" ]'
reset; btask 2 '`true`'; task 3 2; mv "$B/docs/tasks/next/3-thing-3.md" "$B/docs/tasks/doing/"
out="$(STUB_PAUSE=0 work)"
check "a doing/ resume brings its backlog/ prerequisite in" '[ "$(gates 2)" = 1 ] && [ -f "$B/docs/tasks/review/2-thing-2.md" ] && [ -f "$B/docs/tasks/review/3-thing-3.md" ]'

echo "6. Emit mode (#741): check, stop, learn the kept verdict on the next run"
# ework → work as an agent session runs it: prompts printed, no CLI call.
ework() {
    (cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" SPRINTBIAS_PROGRESS_SECS=0 \
        bash docs/sprintbias/scripts/work.sh "$@" </dev/null 2>&1 || true)
}
checks() { grep -c "^The task file is at: docs/tasks/backlog/2-thing-2.md — read it first\.$" <<<"$1" || true; }
reset; btask 2 '`true`'; task 3 2
out="$(ework)"
check "first emit run prints the check for #2" '[ "$(checks "$out")" -ge 1 ]'
check "it prints no work prompt" '! grep -q "^Task file: " <<<"$out"'
check "it ends with the re-run lines" 'tail -4 <<<"$out" | grep -qF "re-run ./sprint.sh work" && tail -4 <<<"$out" | grep -qF "READY    → worked with its dependent on the next run"'
printf '\n**Status: BACKLOG**\n' >> "$B/docs/tasks/backlog/2-thing-2.md"   # the check kept it
out="$(ework)"
check "next emit run emits no check for kept #2" '[ "$(checks "$out")" = 0 ]'
check "kept #2 recorded with its post-check sum" 'grep -qxF "$(cksum < "$B/docs/tasks/backlog/2-thing-2.md") 2-thing-2.md" "$B/docs/tmp/gate-backlog.sums"'
out="$(ework)"
check "the run after emits none either" '[ "$(checks "$out")" = 0 ]'
printf '\nEdited.\n' >> "$B/docs/tasks/backlog/2-thing-2.md"
out="$(ework)"
check "an edit brings the check back" '[ "$(checks "$out")" -ge 1 ]'
reset; btask 2 '`true`'; task 3 2
out="$(ework)"
printf '\n## Questions\n\n**Status: READY**\n' >> "$B/docs/tasks/backlog/2-thing-2.md"
mv "$B/docs/tasks/backlog/2-thing-2.md" "$B/docs/tasks/next/"   # the agent answered READY
out="$(ework)"
check "READY #2 leaves no kept entry" '! grep -qF " 2-thing-2.md" "$B/docs/tmp/gate-backlog.sums" 2>/dev/null'
check "and its emitted marker is cleared" '! grep -qF "2-thing-2.md" "$B/docs/tmp/gate-backlog.emitted" 2>/dev/null'

echo "7. Breaker cases (#741): shared and chained prerequisites, mode switch, other run forms"
EM="$B/docs/tmp/gate-backlog.emitted"
reset; btask 2 '`true`'; task 3 2; task 4 2
out="$(ework)"
check "two dependents on #2: one check, one marker line" '[ "$(checks "$out")" = 1 ] && [ "$(wc -l < "$EM" | tr -d " ")" = 1 ]'
reset; btask 1 '`true`'; btask 2 '`true`'; sed -i.b 's/^\*\*Depends on\*\*: none/**Depends on**: 1/' "$B/docs/tasks/backlog/2-thing-2.md" && rm -f "$B/docs/tasks/backlog/2-thing-2.md.b"; task 3 2
out="$(ework)"
check "chain 3→2→1: both backlog/ files checked and marked" '[ "$(checks "$out")" = 1 ] && grep -qx 1-thing-1.md "$EM" && grep -qx 2-thing-2.md "$EM"'
printf '\n## Questions\n\n**Status: READY**\n' >> "$B/docs/tasks/backlog/2-thing-2.md"
mv "$B/docs/tasks/backlog/2-thing-2.md" "$B/docs/tasks/next/"   # #2 READY, #1 kept
out="$(ework)"
check "next run: kept #1 recorded and not checked, READY #2 not recorded" 'grep -qF " 1-thing-1.md" "$B/docs/tmp/gate-backlog.sums" && ! grep -qF " 2-thing-2.md" "$B/docs/tmp/gate-backlog.sums" && ! grep -q "docs/tasks/backlog/1-thing-1.md — read it first" <<<"$out" && [ ! -f "$EM" ]'
reset; btask 2 '`true`'; task 3 2
ework >/dev/null
out="$(STUB_PAUSE=0 work)"
check "an exec run after an emitted check settles the marker: no gate call on #2" '[ "$(gates 2)" = 0 ] && [ -f "$B/docs/tasks/backlog/2-thing-2.md" ]'
check "the exec run prints no emit re-run lines" '! grep -qF "Run the readiness check above" <<<"$out"'
reset; btask 2 '`true`'; task 3 2
ework >/dev/null; ework --dry-run >/dev/null; ework 3 >/dev/null
check "--dry-run and work N leave the emitted marker for the next plain run" 'grep -qx 2-thing-2.md "$EM" && [ ! -f "$B/docs/tmp/gate-backlog.sums" ]'
reset; task 3; mkdir -p "$B/docs/tmp"; printf 'gone.md\n\n' > "$EM"
out="$(ework)"
check "a marker naming a file no longer in backlog/ clears with no kept entry" '[ ! -f "$EM" ] && [ ! -s "$B/docs/tmp/gate-backlog.sums" ] && grep -q "^Task file: " <<<"$out"'

echo ""
echo "Passed: $PASS  Failed: $FAIL"
[ "$FAIL" -eq 0 ]
