#!/usr/bin/env bash
# Test: ./sprint.sh work runs everything to sign-off, and polish fixes what it
# finds (task 668). Stub CLI, no live AI; a throwaway board per section.
#
#   1. Bare work: works next/ only (plan 1 and a task in no plan) and leaves
#      plan 2, all in backlog/, for plan start; polishes plan 1 and the task in no
#      plan, and ends with the sign-off list; the seeded bug is fixed in place
#      with a Decided line, no task is filed, and the plan is stamped green.
#   2. --safe: the same bug is reported and filed as one task; code unchanged.
#   3. A fix that still fails after 2 repair rounds is reverted and filed as
#      one task (never one per member); ship plan:N then refuses.
#   4. A person's step is filed as the person's task and listed for them.
#   5. Bounds: at most 3 look-again rounds; a second CLI crash stops the run;
#      --hours takes a whole number; work N runs the same stages on one task.
#   6. (#694) A batch session ends with one result for the batch; a member it
#      left in doing/ gets its own solo resume, and that resume's JSON result
#      routes it (REVIEW writes its ## Completed).
#   7. (#783) A stale project map warns once per run, before the first stage;
#      work count N and plan start N alone warn once each; a current map, never.
#   8. (#836) Each emit banner of work, plan start and ship plan:N ends with the
#      exec command as typed (no CLI: the config line); an exec run inside an
#      agent session runs to the end and frees the run lock.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline.sh ==="

echo "Test 1: bare work runs to sign-off; polish fixes the seeded bug, files nothing"
board
out="$(run work)"
hasnt "plan 2 (all members in backlog/) waits for plan start" "$out" "Starting plan"
eq  "next/ landed in review/; backlog/ stays" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')|$(ls "$B/docs/tasks/backlog" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md 201-thing-201.md |301-thing-301.md "
has "plan 1 is polished" "$out" "Polish plan 1:"
hasnt "plan 2 is not polished" "$out" "Polish plan 2:"
has "the task in no plan is polished" "$out" "Polish the tasks in no plan:"
eq  "the seeded bug is fixed in the code" "$(cat "$B/src/bug.sh")" "echo ok"
eq  "no task filed" "$(tasks_now)" "4"
has "the fix is a Decided line in its task" "$(cat "$B"/docs/tasks/review/10[12]-*.md)" "- Decided: fixed the seeded bug in src/bug.sh, because it printed BUG"
[ -f "$B/docs/tmp/polish-plan-1.pass" ] && ok "plan 1 is stamped green" || bad "plan 1 is stamped green"
has "the plan records its polish" "$(cat "$B/docs/plans/1-one.md")" "## Polish"
has "sign-off: plan 1 is ready" "$out" "plan 1: polished, suite green → ./sprint.sh ship plan:1"
has "sign-off: the task in no plan is ready" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
has "sign-off: one Next command" "$out" "Next: ./sprint.sh ship plan:1"
hasnt "work's own checklist stays quiet inside the run" "$out" "Your turn"
hasnt "plan members get no audit while the plan runs" "$out" "Read-only audit"
hasnt "no per-task Audit step line prints" "$out" "Audit:"
out="$(cd "$B" && bash sprint.sh ship plan:1 --dry-run 2>&1 || true)"
has "ship plan:1 reads the polish stamp" "$out" "Polished"
hasnt "ship plan:1 runs no suite" "$out" "Suite:"

echo "Test 2: --safe reports and files the bug as one task; the code is unchanged"
board
out="$(run work --safe)"
eq  "the code is unchanged" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "one task filed" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
hasnt "no Decided line" "$(cat "$B"/docs/tasks/review/*.md)" "- Decided: fixed"
has "the plan reads polish left work open" "$out" "Needs you:"

echo "Test 3: a fix still failing after 2 repair rounds is reverted and filed once"
board
out="$(STUB_STUCK=1 run work)"
eq  "the half fix is reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "two repair rounds" "$(grep -c '^repair' "$STUB_EVENTS")" "2"
eq  "one task for the finding, none per member" "$(ls "$B/docs/tasks/backlog" | grep -c 'seeded-bug' || true)" "1"
has "the run names it" "$out" "still failing after 2 repair rounds (reverted)"
out="$(cd "$B" && printf 'y\n' | bash sprint.sh ship plan:1 2>&1 || true)"
has "ship plan:1 waits for the filed fix" "$out" "Plan 1 reads doing, not review"

echo "Test 3b: a reverted fix's files: as agents write them (polish lane 2)"
board
out="$(STUB_STUCK=1 STUB_FILES="$B/src/bug.sh" run work)"
[ -f "$B/src/bug.sh" ] && ok "an absolute path is not deleted" || bad "an absolute path is not deleted"
eq  "an absolute path inside the project is reverted" "$(cat "$B/src/bug.sh" 2>/dev/null)" "echo BUG"
board
out="$(STUB_STUCK=1 STUB_FILES='`src/bug.sh`, `src/w-101.sh`' run work)"
eq  "a backticked list is reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
eq  "a file the fix did not touch stays" "$(cat "$B/src/w-101.sh")" "w101"
board
echo keep > "$B/../outside-$N.txt"
out="$(STUB_STUCK=1 STUB_FILES="../outside-$N.txt, src/bug.sh" run work)"
eq  "a path outside the project is left alone" "$(cat "$B/../outside-$N.txt" 2>/dev/null)" "keep"
eq  "the rest of the list is still reverted" "$(cat "$B/src/bug.sh")" "echo BUG"
rule="$(cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; sprintbias_polish_rule "plan 1" a r 0 0 "" docs/tasks/review/101-thing-101.md')"
hasnt "the lane leaves the Decided line to the shell (one line per fix)" "$rule" "add one line under"
has   "the lane is told its fixed line is the Decided line" "$rule" "Your fixed line becomes the task's - Decided: line"

echo "Test 4: a person's step moves into the plan's human test, and holds nothing"
board
out="$(STUB_PERSON=1 run work plan 1)"
eq  "no person-step task is filed" "$(ls "$B"/docs/tasks/*/ | grep -c 'person-step' || true)" "0"
eq  "no member is held" "$(grep -l '^\*\*Held\*\*' "$B"/docs/tasks/*/*.md 2>/dev/null | wc -l | tr -d ' ')" "0"
s="sign in to the store console — only the account owner holds the login"
ht="$(grep -l '^# Task [0-9]*: Human test for plan 1' "$B"/docs/tasks/review/*.md 2>/dev/null | head -1)"
has "the plan's human test holds it, tagged" "$(cat "$ht" 2>/dev/null)" "- [ ] #101: $s"
hasnt "…and it left its task's Signoff (human)" "$(cat "$B"/docs/tasks/*/101-*.md)" "- [ ] $s"
has "…which keeps its heading" "$(cat "$B"/docs/tasks/*/101-*.md)" "## Signoff (human)"
has "the sign-off list sends the person to the human test" "$out" "run the human test"
eq  "work plan 1 leaves plan 2 alone" "$(ls "$B/docs/tasks/backlog" | grep -c '^301-' || true)" "1"

echo "Test 5: bounds"
board
echo "STUB_NEWTASK_201=500" >> "$TMP_ENV"
out="$(run work)"
eq  "at most 3 look-again rounds (4 work rounds)" "$(grep -c 'Look again (round' <<<"$out")" "3"
has "the run says the next work carries on" "$out" "Still workable after 3 look-again rounds"
board
echo "STUB_FAIL_101=1" >> "$TMP_ENV"; echo "STUB_FAIL_102=1" >> "$TMP_ENV"
out="$(run work --steady)"
has "a second CLI crash stops the run" "$out" "stopped: the AI CLI crashed twice"
hasnt "no polish after the stop" "$out" "Polish plan"
board
# work.sh exits 130 when Ctrl-C stops it; the run ends there.
printf '#!/usr/bin/env bash\n[ -n "${_SPRINTBIAS_ARGS_ONLY:-}" ] && exit 0\necho "work round" >> "$STUB_EVENTS"\nexit 130\n' > "$B/docs/sprintbias/scripts/work.sh"
out="$(run work --steady)"
eq  "Ctrl-C in a work round ends the run: one round" "$(grep -c '^work round' "$STUB_EVENTS")" "1"
has "…named as the stop" "$out" "stopped: interrupted (Ctrl-C)"
hasnt "…with no look-again round" "$out" "Look again (round"
hasnt "…and no polish" "$out" "Polish plan"
out="$(run work --hours x)"
has "--hours takes a whole number" "$out" "--hours needs a whole number"
out="$(run work --hours 2 --dry-run)"
hasnt "--hours N is not read as task N when plan N exists" "$out" "No task 2"
board
out="$(run work 201)"
eq  "work N lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "work N polishes that task" "$out" "Polish task #201"
has "work N ends with the sign-off list" "$out" "#201 Thing 201 → ./sprint.sh ship 201"
board
out="$(run work 201 --no-break)"
eq  "work N --no-break lands that task" "$(ls "$B/docs/tasks/review")" "201-thing-201.md"
has "…with its Proof line" "$(cat "$B/docs/tasks/review/201-thing-201.md")" "**Proof**:"
hasnt "…and no breaker or polish" "$out" "Polish task"
eq  "…and no AI step after the worker" "$(grep -vEc '^(work|session)' "$STUB_EVENTS" || true)" "0"

echo "Test 6: a batch ends with one result; a member left in doing/ is routed by its solo resume's result"
board
rm -f "$B"/docs/tasks/next/*.md "$B"/docs/tasks/backlog/*.md "$B"/docs/plans/*.md
for i in 501 502; do
  printf '# Task %s: Small %s\n\n**Size**: small\n**Plan**: none\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Grounding\n\n**Touching:** src/one.sh\n\n## Questions\n\n**Status: READY**\n' \
    "$i" "$i" > "$B/docs/tasks/next/$i-small-$i.md"
done
printf 'STUB_RESUME_502=1\nSTUB_JSONONLY_502=1\n' >> "$TMP_ENV"
out="$(run work --no-break)"
eq  "the batch prompt asks for one result" "$(grep -c 'verdict is one of: REVIEW, DECISION' "$STUB_EVENTS.batch" 2>/dev/null)" "1"
has "…for the whole batch" "$(cat "$STUB_EVENTS.batch" 2>/dev/null)" "one result for the whole batch"
eq  "one batch session, then 502's solo resume" "$(grep -c '^work-start 502 ' "$STUB_EVENTS")/$(grep -c '^work-start 501 ' "$STUB_EVENTS")" "2/1"
eq  "both land in review/" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "501-small-501.md 502-small-502.md "
has "502's ## Completed is written from its resume's result" "$(cat "$B/docs/tasks/review/502-small-502.md" 2>/dev/null)" "**Summary**: resumed alone"
hasnt "501 keeps its own record" "$(cat "$B/docs/tasks/review/501-small-501.md" 2>/dev/null)" "resumed alone"

echo "Test 7: (#783) the map check prints once per run"
# map EDGES -> docs/project.md listing t/bug.sh with EDGES ## Known edges lines,
# stamped current; stale_map makes the stamp's fingerprint stale.
map() {
  { printf '# Map\n\n## Sources of truth\n**Tests:** `t/bug.sh`\n\n## Known edges\n'
    for i in $(seq 1 "$1"); do echo "- edge $i"; done
    printf '\n**Checked:** 2026-01-01\n'; } > "$B/docs/project.md"
  (cd "$B" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_map_stamp docs/project.md')
}
stale_map() { map 16; echo "# changed" >> "$B/t/bug.sh"; }
once() {  # once LABEL OUT -> each map warning once, every one naming ./sprint.sh profile
  eq  "$1: the Known edges warning prints once" "$(grep -c 'Known edges lines' <<<"$2" || true)" "1"
  eq  "$1: the out-of-date warning prints once" "$(grep -c 'may be out of date' <<<"$2" || true)" "1"
  eq  "$1: each map line names ./sprint.sh profile" "$(grep 'Project map' <<<"$2" | grep -vc './sprint.sh profile' || true)" "0"
}
board; stale_map
out="$(run work --no-break)"
once "bare work" "$out"
board; stale_map
out="$(run work plan 2 --no-break)"
once "work plan 2" "$out"
has "work plan 2 starts its backlog/ members through plan start" "$out" "Plan 2 has members in backlog/ — starting it first."
has "…which lands them in review/" "$(ls "$B/docs/tasks/review")" "301-thing-301.md"
_w="$(grep -n 'may be out of date' <<<"$out" | head -1 | cut -d: -f1)"
_s="$(grep -n 'starting it first' <<<"$out" | head -1 | cut -d: -f1)"
[ -n "$_w" ] && [ -n "$_s" ] && [ "$_w" -lt "$_s" ] && ok "…before the first stage" || bad "…before the first stage (warning line ${_w:-none}, stage line ${_s:-none})"
board; stale_map
once "work count 1 on its own" "$(run work count 1)"
board; stale_map
once "plan start 2 on its own" "$(run plan start 2)"
board; map 3
out="$(run work --no-break)"
hasnt "a current map: bare work prints no map line" "$out" "Project map"
hasnt "…work count 1 none" "$(run work count 1)" "Project map"
board; map 3
hasnt "…plan start 2 none" "$(run plan start 2)" "Project map"

echo "Test: a queue run holds the run lock through polish, then frees it"
board
printf 'TEST_SUITE=cat docs/tmp/run.lock >> %s/lock-seen; bash t/bug.sh\n' "$TMP" >> "$B/docs/sprintbias.conf"
out="$(run work plan:1)"
has "polish ran" "$out" "Polish plan 1:"
has "the suite under polish saw the run's lock, with its plan" "$(cat "$TMP/lock-seen" 2>/dev/null)" " work "
has "…naming plan 1" "$(cat "$TMP/lock-seen" 2>/dev/null)" "plan 1"
[ ! -f "$B/docs/tmp/run.lock" ] && ok "the finished run frees the lock" || bad "the finished run frees the lock"

echo "Test 8: (#836) each emit banner names the command that runs the step as its own process"
# emit ARG… -> ./sprint.sh ARG… in emit mode; a grok stub on PATH serves -g.
mkdir -p "$TMP/bin"; ln -sf "$STUB" "$TMP/bin/grok"
emit() { (cd "$B" && PATH="$TMP/bin:$PATH" SPRINTBIAS_MODE=emit SPRINTBIAS_CLI="$STUB" bash sprint.sh "$@" </dev/null 2>&1) || true; }
# banners LABEL OUT LINE -> OUT has banners, and the line after each closing rule is LINE
banners() {
  local n m
  n="$(grep -c '^── SprintBias: run the following in this session' <<<"$2" || true)"
  m="$(awk -v want="$3" 'p { if ($0 == want) c++; p=0 } /^─+$/ { p=1 } END { print c+0 }' <<<"$2")"
  [ "$n" -gt 0 ] && [ "$n" = "$m" ] && ok "$1 ($n banner(s))" || bad "$1 ($n banner(s), $m ending with: $3)"
}
X="▸ Or run it as its own process and watch ./sprint.sh status: SPRINTBIAS_MODE=exec ./sprint.sh"
# guards: an agent in a session runs work/plan start and needs the real-run command, flags and args kept.
board
banners "work: every banner ends with the exec command, flags and args kept" \
  "$(emit -g --fast work 101 --safe --hours 2 --model opus)" "$X -g --fast work 101 --safe --hours 2 --model opus"
board
banners "plan start: every banner ends with the exec command" "$(emit plan start 2)" "$X plan start 2"
board
run work plan:1 --no-break >/dev/null; rm -f "$B/docs/tmp/polish-plan-1.pass"
banners "ship plan:N: every polish banner ends with the exec command" "$(emit ship plan:1)" "$X ship plan:1"
# guards: no CLI installed, so the exec command would fail; the banner sends the person to config.
board
banners "no CLI on PATH: each banner ends with the config line" \
  "$( (cd "$B" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=no-such-cli-777 bash sprint.sh work 101 </dev/null 2>&1) || true)" \
  "▸ No AI CLI found (no-such-cli-777 is not on PATH): install the CLI or pick another: ./sprint.sh config"
# guards: the exec line belongs to work, plan start and ship; plan think and other commands keep their banner.
board
hasnt "plan think: no exec line" "$(emit plan think 2)" "SPRINTBIAS_MODE=exec"
# guards: the agent then runs the exec command from inside its own session.
echo "Test 8b: an exec run inside an agent session runs to the end and frees the lock"
board
out="$(CLAUDECODE=1 SPRINTBIAS_IN_AGENT=1 run work plan:1 --no-break)"
hasnt "the run prints no emit banner" "$out" "SprintBias: run the following"
eq  "its stub sessions ran: both members landed in review/" "$(ls "$B/docs/tasks/review" | tr '\n' ' ')" "101-thing-101.md 102-thing-102.md "
[ ! -f "$B/docs/tmp/run.lock" ] && ok "the finished run frees the lock" || bad "the finished run frees the lock"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
