#!/usr/bin/env bash
# Test: person-only tasks (**Owner**: human, not a plan's human test) stay out
# of agent work everywhere.
#
#   1. lib: the marker in any case and spacing; a human test (## Results) is
#      not person work; the plan's human test is found past a person member.
#   2. work, work --parallel, work plan N, emit and --dry-run skip a person
#      task in next/, never move it, and list it once at the end with its
#      close command; next/ holding only person tasks works nothing; work <id>
#      refuses one; a dependent names it.
#   3. work (the whole run) works only agent tasks, and a next/ of only person
#      tasks ends with their close commands.
#   4. crew member and lead prompts name the rule.
#   5. The gate prompt grades person work; a stubbed gate's Owner: human READY
#      task stays out of next/ (plan start, gate-to-next).
#   6. status lists person tasks on their own; ship --accept closes one
#      from backlog/, next/ or review/; the human test still answers plan:N.
#   7. Breaker edges: Owner in backticks or with a note; a human test moved
#      into next/ by hand; person tasks in backlog/ or doing/.
#
# Sandboxed: real scripts, stub CLI, no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$SB_SRC/docs/sprintbias"
export NO_COLOR=1

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }
count_of() { grep -cF -- "$2" <<<"$1" || true; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Stub CLI. Gate prompt: a file named *-store* becomes person work (Owner:
# human, READY, no test); any other file READY with a test. Both write a full
# ## Grounding, as a real review does, so the gate runs once. A file named
# *-small* it judges small (task 686): **Size**: small near the top and a
# **Touching:** line in ## Grounding. Work prompt: land
# the named doing/ task with a proof line.
STUB="$TMP/stub-cli"
cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(printf '%s\n' "$prompt" | sed -n 's/^The task file is at: \(.*\) — read it first\.$/\1/p' | head -1)"
if [ -n "$f" ] && [ -f "$f" ]; then
  case "$f" in
    *-store*)
      awk 'NR==2 { print ""; print "**Owner**: human" } { print }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
      printf '\n## Notes\n\n- Decided: person work, because only the person holds the store account.\n\n## Questions\n\n**Status: READY**\n\n### Questions for the developer\nNone — task is fully defined.\n\n## Grounding\n\n**Sources:** none\n**Standards:** none\n**Terms:** none\n**Conflicts:** None found.\n' >> "$f" ;;
    *-small*)
      awk 'NR==2 { print ""; print "**Size**: small" } { print }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
      printf '\n## Done when (automated)\n\n- [ ] works (`bash t.sh`)\n\n## Questions\n\n**Status: READY**\n\n### Questions for the developer\nNone — task is fully defined.\n\n## Grounding\n\n**Touching:** src/one.sh\n**Sources:** none\n**Standards:** none\n**Terms:** none\n**Conflicts:** None found.\n' >> "$f" ;;
    *) printf '\n## Done when (automated)\n\n- [ ] works (`bash t.sh`)\n\n## Questions\n\n**Status: READY**\n\n### Questions for the developer\nNone — task is fully defined.\n\n## Grounding\n\n**Sources:** none\n**Standards:** none\n**Terms:** none\n**Conflicts:** None found.\n' >> "$f" ;;
  esac
fi
case "$prompt" in
  *"Test loop:"*)
    for t in docs/tasks/doing/*.md; do
      [ -f "$t" ] || continue
      grep -qF "Task file: $t" <<<"$prompt" || continue
      printf '\n## Completed\n\n**Proof**: 2026-10-12 · bash t.sh · pass\n' >> "$t"
    done ;;
esac
# A gate review ends with its fenced JSON result (#684's session result).
if [ -n "$f" ]; then
  . "$STUB_LIB" --stub; stub_end READY ok
fi
. "$STUB_LIB" --stub; case "$prompt" in *"REVIEW, DECISION"*) stub_end REVIEW ;; esac; stub_end
STUBEOF
chmod +x "$STUB"

B=""
board() {
    B="$TMP/b$RANDOM$RANDOM"
    mkdir -p "$B"/docs/tasks/{backlog,next,doing,review,done} "$B/docs/tmp" "$B/docs/plans" "$B/docs/tests"
    cp -R "$SRC" "$B/docs/sprintbias"
    rm -f "$B/docs/sprintbias.local.conf" "$B/docs/project.md"
    cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
    cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
}
# agent ID [DIR] — a READY task an agent can work.
agent() {
    printf '# Task %s: Agent %s\n\n**Depends on**: %s\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Questions\n\n**Status: READY**\n' \
        "$1" "$1" "${3:-none}" > "$B/docs/tasks/${2:-next}/$1-agent.md"
}
# person ID OWNER_TEXT [DIR] — a person-only task.
person() {
    printf '# Task %s: Store listing %s\n\n**Owner**:%s\n**Depends on**: none\n**Tests**: none\n\n## Done when (automated)\n\n- [ ] The listing is live\n\n## Questions\n\n**Status: READY**\n' \
        "$1" "$1" "$2" > "$B/docs/tasks/${3:-next}/$1-person.md"
}
in_dir() { [ -f "$B/docs/tasks/$1/$2" ] && echo yes || echo no; }
env_clean() { env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT "$@"; }
work() { (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_PROGRESS_SECS=0 \
    bash docs/sprintbias/scripts/work.sh --no-break "$@" </dev/null 2>&1) || true; }
sprint() { (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_PROGRESS_SECS=0 \
    ./sprint.sh "$@" </dev/null 2>&1) || true; }

echo "=== test-person-only.sh ==="

echo "1. lib"
board
person 11 ' human'
person 12 ' Human'
person 13 '   HUMAN   '
agent 14
printf '# Task 15: x\n\n**Owner**: agent\n' > "$B/docs/tasks/next/15-other.md"
printf '# Task 16: Human test for plan 7\n\n**Owner**: human\n**Plan**: 7\n\n## Signoff (human)\n\n- [ ] look\n\n## Results\n' > "$B/docs/tasks/review/16-ht.md"
person 17 ' human' backlog
printf '# Plan 7: P\n\n**Status:** STARTED\n\n## Member tasks\n\n- #17 — listing\n- #14 — agent\n- #16 — Human test for plan 7\n' > "$B/docs/plans/7-p.md"
lib() { (cd "$B" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/signoff-lib.sh && "$@") 2>&1 || true; }
yn()  { if (cd "$B" && source docs/sprintbias/lib.sh && "$@") >/dev/null 2>&1; then echo y; else echo n; fi; }
for id in 11 12 13; do
    is "Owner human form #$id is person work" "$(yn sprintbias_is_person_task docs/tasks/next/$id-person.md)" "y"
done
is "an agent task is not"            "$(yn sprintbias_is_person_task docs/tasks/next/14-agent.md)" "n"
is "Owner: agent is not"             "$(yn sprintbias_is_person_task docs/tasks/next/15-other.md)" "n"
is "a human test is not person work" "$(yn sprintbias_is_person_task docs/tasks/review/16-ht.md)" "n"
is "person tasks in next/, id order" "$(lib sprintbias_person_tasks docs/tasks/next | tr '\n' ' ')" \
    "docs/tasks/next/11-person.md docs/tasks/next/12-person.md docs/tasks/next/13-person.md "
is "an empty folder lists none"      "$(lib sprintbias_person_tasks docs/tasks/doing)" ""
is "human test found past a person member" "$(lib sprintbias_plan_human_test docs/plans/7-p.md)" "docs/tasks/review/16-ht.md"
is "member standing of a person task" "$(lib sprintbias_member_standing 17)" "human"
is "ensure_human_test refreshes, never adds a second" "$(lib sprintbias_plan_ensure_human_test docs/plans/7-p.md)" "docs/tasks/review/16-ht.md"
is "plan lists one human test"        "$(grep -c 'Human test for plan 7' "$B/docs/plans/7-p.md")" "1"
pc="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 7 2>&1 || true)"
lacks "plan check never names the person task as the human test" "$pc" "17-person.md (failures go"

echo "2. work"
board
agent 21; agent 22; person 23 ' human'; person 24 ' Human '
out="$(work --dry-run)"
has   "dry run lists the agent tasks"     "$out" "#21  Agent 21"
lacks "dry run never lists a person task as work" "$out" "#23  Store listing 23  ("
has   "dry run lists person tasks as yours" "$out" "Yours — 2 task(s)"
has   "dry run names the close command"  "$out" "Done it? → ./sprint.sh ship --accept 24"
is    "dry run moves nothing"            "$(ls "$B/docs/tasks/next" | wc -l | tr -d ' ')" "4"
out="$(sprint --fast work --dry-run)"
has   "--fast work --dry-run skips the same" "$out" "Yours — 2 task(s)"
is    "…and moves nothing"               "$(ls "$B/docs/tasks/next" | wc -l | tr -d ' ')" "4"

out="$(work)"
is    "serial: agent task landed"        "$(in_dir review 21-agent.md)" "yes"
is    "serial: person task stays in next/" "$(in_dir next 23-person.md)" "yes"
is    "serial: never moved to doing/"    "$(in_dir doing 23-person.md)" "no"
is    "listed once at the end"           "$(count_of "$out" "Done it? → ./sprint.sh ship --accept 23")" "1"
has   "listed as yours"                  "$out" "only a person can do (**Owner**: human)"

out="$(work)"
has   "re-run: next/ holds only person tasks says so" "$out" "holds only person-only tasks — nothing for an agent to work"
has   "…Next names the close command"   "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh ship --accept 23"
is    "…and works nothing"               "$(ls "$B/docs/tasks/next" | wc -l | tr -d ' ')" "2"
out="$(work --parallel)"
has   "parallel with only person tasks works nothing" "$out" "holds only person-only tasks"

board
agent 31; agent 32; person 33 ' human'
out="$(work --parallel)"
is    "parallel: agents landed"          "$(in_dir review 31-agent.md)$(in_dir review 32-agent.md)" "yesyes"
is    "parallel: person task stays"      "$(in_dir next 33-person.md)" "yes"
is    "parallel: listed once"            "$(count_of "$out" "ship --accept 33")" "1"
has   "parallel: Next names review first" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh ship"

board
agent 41; person 42 ' human'; agent 43
printf '# Plan 4: P\n\n**Status:** STARTED\n\n## Member tasks\n\n- #41\n- #42\n' > "$B/docs/plans/4-p.md"
out="$(work plan 4)"
is    "work plan N: member agent task landed" "$(in_dir review 41-agent.md)" "yes"
is    "work plan N: person member stays" "$(in_dir next 42-person.md)" "yes"
is    "work plan N: other next/ waits"   "$(in_dir next 43-agent.md)" "yes"
has   "work plan N: lists the person member" "$out" "ship --accept 42"

out="$(work 42)"
has   "work <id> refuses a person task"  "$out" "#42 is yours"
has   "…with the close command"          "$out" "Next: ./sprint.sh ship --accept 42"
out="$(work 42 --force)"
is    "…even with --force"               "$(in_dir next 42-person.md)" "yes"

board
agent 51 next 52; person 52 ' human'
out="$(work)"
is    "a person task holds no dependent: it lands" "$(in_dir review 51-agent.md)" "yes"
is    "…and the person task stays"       "$(in_dir next 52-person.md)" "yes"
is    "lib: a person task counts as met" "$(yn sprintbias_dep_landed 52)" "y"

board
agent 53 next 54; person 54 ' human'
printf '**Safety hold**: live payment keys\n' >> "$B/docs/tasks/next/54-person.md"
out="$(work)"
has   "a Safety hold names it"           "$out" "depends on 54, which only you can do and which holds for safety"
is    "…and the dependent waits in next/" "$(in_dir next 53-agent.md)" "yes"
board
agent 56 next 57
printf '# Task 57: Human test for plan 5\n\n**Owner**: human\n**Plan**: 5\n\n## Signoff (human)\n\n- [ ] look\n\n## Results\n' > "$B/docs/tasks/review/57-ht.md"
out="$(work)"
is    "the human test holds no dependent: it lands" "$(in_dir review 56-agent.md)" "yes"
is    "lib: a human test counts as met"   "$(yn sprintbias_dep_landed 57)" "y"
printf '# Task 58: Keys\n\n**Owner**: human\n**Safety hold**: live payment keys\n' > "$B/docs/tasks/next/58-person.md"
is    "lib: only a Safety hold holds"     "$(yn sprintbias_dep_landed 58)" "n"
is    "lib: Safety hold none holds nothing" "$(printf '# T\n\n**Owner**: human\n**Safety hold**: none\n' > "$B/docs/tasks/next/55-person.md"; yn sprintbias_is_safety_hold docs/tasks/next/55-person.md)" "n"

board
agent 61; person 62 ' human'
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/work.sh </dev/null 2>&1) || true)"
has   "emit: the agent task is in the prompt" "$out" "docs/tasks/next/61-agent.md"
lacks "emit: the person task is not"     "$out" "- docs/tasks/next/62-person.md"
has   "emit: listed as yours"            "$out" "ship --accept 62"

echo "3. work runs only agent tasks and ends on the person's close command"
board
agent 71; person 72 ' human'
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_PROGRESS_SECS=0 \
    bash docs/sprintbias/scripts/pipeline.sh --no-break </dev/null 2>&1) || true)"
is    "work: agent task landed"          "$(in_dir review 71-agent.md)" "yes"
is    "work: person task stays in next/" "$(in_dir next 72-person.md)" "yes"
lacks "work: never looks again for the person task" "$out" "Look again"
has   "work: the sign-off list names the person task and its close" "$out" "#72 is a person's step: Store listing 72 → ./sprint.sh ship --accept 72"
lacks "work: Next is not gate"           "$(printf '%s\n' "$out" | tail -1)" "gate"
board
person 73 ' human'
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" \
    bash docs/sprintbias/scripts/pipeline.sh </dev/null 2>&1) || true)"
has   "work: a next/ of only person tasks ends on the close command" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh ship --accept 73"

echo "4. crew prompts"
crew="$(cat "$SRC/scripts/crew.sh")"
has "member rule skips Owner: human" "$crew" "is not **Owner**: human (that marks work only the person can do)"
has "lead routes it to no one"      "$crew" "A task with **Owner**: human is the person's work"

echo "5. gate"
gl="$(cat "$SRC/scripts/gate-lib.sh")"
has "gate prompt marks small tasks (task 686)" "$gl" "also add '**Size**: small' near the top"
has "gate prompt predicts Touching for every READY task (task 712)" "$gl" "every READY task carries one '**Touching:** <paths>' line, first in"
board
printf '# Task 90: Small fix\n\n**Depends on**: none\n\n## Problem\n\nTypo.\n' > "$B/docs/tasks/backlog/90-small.md"
agent 91 backlog
printf '# Plan 9: P\n\n**Status:** READY\n\n## Goal\n\nG\n\n## Member tasks\n\n- #90\n- #91\n' > "$B/docs/plans/9-p.md"
(cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/plan.sh start 9 </dev/null >/dev/null 2>&1) || true
sm="$B/docs/tasks/next/90-small.md"
is  "stub gate: a small task reaches next/ with **Size**: small near the top" "$(sed -n 3p "$sm" 2>/dev/null)" "**Size**: small"
is  "…and a **Touching:** line in its ## Grounding" "$(awk '/^## Grounding/{g=1} g && /^\*\*Touching:\*\*/{print; exit}' "$sm" 2>/dev/null)" "**Touching:** src/one.sh"
is  "a task it does not judge small gets neither field" "$(grep -cE '^\*\*(Size\*\*:|Touching:\*\*)' "$B/docs/tasks/next/91-agent.md" 2>/dev/null || true)" "0"
has "gate prompt grades person work" "$gl" "Person work: when the task's whole job needs the person's own access or"
has "…sets Owner and stamps READY"   "$gl" "'**Owner**: human' near the top (add the field when absent), stamp READY"
board
agent 80 backlog
printf '# Task 81: App store\n\n**Depends on**: none\n\n## Problem\n\nPublish the listing.\n' > "$B/docs/tasks/backlog/81-store.md"
printf '# Task 82: App store copy\n\n**Depends on**: none\n**Owner**: human\n' > "$B/docs/tasks/next/82-store.md"
printf '# Plan 8: P\n\n**Status:** READY\n\n## Goal\n\nG\n\n## Member tasks\n\n- #80\n- #81\n- #82\n' > "$B/docs/plans/8-p.md"
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/plan.sh start 8 </dev/null 2>&1) || true)"
is    "plan start: agent member reached next/" "$(in_dir next 80-agent.md)" "yes"
is    "plan start: gated person work stays in backlog/" "$(in_dir backlog 81-store.md)" "yes"
is    "plan start: person work already in next/ stays put (work skips it)" "$(in_dir next 82-store.md)" "yes"
has   "…and is named with its close command" "$out" "yours (**Owner**: human), stays in next/: #82 82-store.md → done it? ./sprint.sh ship --accept 82"
is    "…stamped READY"                    "$(grep -c '^\*\*Status: READY\*\*' "$B/docs/tasks/backlog/81-store.md")" "1"
is    "…with Owner: human"                "$(yn sprintbias_is_person_task docs/tasks/backlog/81-store.md)" "y"
has   "plan start prints the reason"      "$out" "yours → stays in backlog/: 81-store.md"
lacks "plan start: no untestable BLOCKED" "$out" "names no test or command"
# The re-run goes through the stub too: the organize pass is an AI step, and the
# real CLI here made the test flaky (task 944).
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/plan.sh start 8 </dev/null 2>&1) || true)"
has   "plan start re-run: an Owner: human member stays and is named" "$out" "yours (**Owner**: human), stays in backlog/: #81"
has   "plan start names each person-only step up front" "$out" "You need to do #81 App store before plan 8 can close → ./sprint.sh ship --accept 81"
has   "…one line each"                    "$out" "You need to do #82 App store copy before plan 8 can close → ./sprint.sh ship --accept 82"
lacks "…in place of a count"              "$out" "yours — person work kept"
pc="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 8 2>&1 || true)"
has   "plan check lists the same line while it is open" "$pc" "You need to do #81 App store before plan 8 can close → ./sprint.sh ship --accept 81"
has   "…and its table row points to it"   "$pc" "yours to do — named below"
lacks "…never as the human test"          "$(grep '^  #81 ' <<<"$pc")" "human test"
printf '\n## Completed\n\nDone.\n' >> "$B/docs/tasks/next/82-store.md"
(cd "$B" && mv docs/tasks/next/82-store.md docs/tasks/done/82-store.md)
pc="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 8 2>&1 || true)"
lacks "…and drops it once done"           "$pc" "You need to do #82"
# fail: plan check named a Safety hold decision twice, under Needs you and as a
# "You need to do" step (test-plan-board.sh golden, #131).
printf '**Safety hold**: picks the port\n' >> "$B/docs/tasks/backlog/81-store.md"
lacks "…a Safety hold decision gets no step line" "$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 8 2>&1 || true)" "You need to do #81"
printf '# Task 83: Store again\n\n**Depends on**: none\n' > "$B/docs/tasks/backlog/83-store.md"
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/gate-to-next.sh docs/tasks/backlog/83-store.md </dev/null 2>&1) || true)"
is    "gate-to-next keeps person work in backlog/" "$(in_dir backlog 83-store.md)" "yes"
has   "…and prints the reason"            "$out" "kept out of next/, only you can do it"

echo "6. status and promote"
board
agent 91; person 92 ' human'; person 93 ' human' backlog; person 94 ' human' review
printf '# Task 95: Human test for plan 9\n\n**Owner**: human\n**Plan**: 9\n\n## Signoff (human)\n\n- [ ] look\n\n## Results\n' > "$B/docs/tasks/review/95-ht.md"
printf '# Plan 9: P\n\n**Status:** STARTED\n\n## Member tasks\n\n- #93\n- #91\n- #95\n' > "$B/docs/plans/9-p.md"
out="$(sprint status)"
has   "status: person tasks on their own line" "$out" "Yours:    3"
has   "status: Next count leaves them out"     "$out" "Next:     1"
has   "status: each close command"             "$out" "./sprint.sh ship --accept 94"
lacks "status: the human test is not person work" "$out" "ship --accept 95"
has   "status: the human test still reads as one" "$out" "95-ht  (human test"
has   "status: agent work still first"         "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh work"
rm "$B/docs/tasks/next/91-agent.md"
out="$(sprint status)"
lacks "status: only person tasks in next/ never points at work" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh work"

out="$(sprint ship 92)"
has   "ship <id> names --accept"     "$out" "Next: ./sprint.sh ship --accept 92"
is    "…and moves nothing"               "$(in_dir next 92-person.md)" "yes"
out="$(sprint ship --accept 92 --dry-run)"
is    "--accept --dry-run moves nothing" "$(in_dir next 92-person.md)" "yes"
for pair in "92 next" "93 backlog" "94 review"; do
    set -- $pair
    out="$(sprint ship --accept "$1")"
    is "ship --accept closes a person task from $2/" "$(in_dir done "$1-person.md")" "yes"
done
out="$(sprint ship --accept 95)"
has   "the human test still answers with ship plan:N" "$out" "./sprint.sh ship plan:9"
is    "…and stays in review/"            "$(in_dir review 95-ht.md)" "yes"

echo "7. breaker edges"
board
printf '# Task 101: x\n\n**Owner**: `human`\n' > "$B/docs/tasks/next/101-x.md"
printf '# Task 102: x\n\n**Owner**: human (store account)\n' > "$B/docs/tasks/next/102-x.md"
printf '# Task 103: x\n\n**Owner**: humans\n' > "$B/docs/tasks/next/103-x.md"
is "Owner in backticks is person work"     "$(yn sprintbias_is_person_task docs/tasks/next/101-x.md)" "y"
is "Owner with a note after it is person work" "$(yn sprintbias_is_person_task docs/tasks/next/102-x.md)" "y"
is "another word is not"                   "$(yn sprintbias_is_person_task docs/tasks/next/103-x.md)" "n"
board
agent 111
printf '# Task 112: Human test for plan 7\n\n**Owner**: human\n**Plan**: 7\n\n## Signoff (human)\n\n- [ ] look\n\n## Results\n' > "$B/docs/tasks/next/112-ht.md"
out="$(work)"
is    "a human test moved into next/ by hand is never worked" "$(in_dir next 112-ht.md)" "yes"
has   "…and is listed with its plan close command" "$out" "Done it? → ./sprint.sh ship plan:7"
rm "$B/docs/tasks/review/111-agent.md"
out="$( (cd "$B" && env_clean SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/pipeline.sh --no-break </dev/null 2>&1) || true)"
is    "work (the whole run) never works it either" "$(in_dir next 112-ht.md)" "yes"
has   "…and ends on its close command"        "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh ship plan:7"
board
person 121 ' human' backlog; person 122 ' human' doing
out="$(sprint status)"
lacks "status: a person task in backlog/ asks no chat" "$out" "chat 121"
lacks "status: a person task in doing/ is not a run to resume" "$(printf '%s\n' "$out" | sed -n '/In progress/,/^$/p')" "122-person"
has   "status: both under Yours"               "$out" "Yours:    2"
out="$(sprint ship --accept 122)"
is    "ship --accept closes one an earlier run left in doing/" "$(in_dir done 122-person.md)" "yes"

echo "8. help and manual"
has "help work names the rule" "$(cat "$SRC/help/work.md")" "**Owner**: human"
has "help crew names the rule" "$(cat "$SRC/help/crew.md")" "**Owner**: human"
has "manual Words used here"   "$(cat "$SB_SRC/DOCUMENTATION.md")" "**person-only task**"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
