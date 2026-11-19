#!/usr/bin/env bash
# Test: crew.sh
# Covers crew add, list (with held tasks), name checks, and the prompt a
# member and the orcha start with (emit mode, so no AI CLI runs).

set -euo pipefail
# A run's mode (a --fast session, or a --fast work run proving this task)
# must not reach the stubs this file drives; each case sets its own.
unset SPRINTBIAS_FAST

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/crew.sh"
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
DOCS_SRC="$(cd "$(dirname "$0")/.." && pwd)"
# A test run inside tmux would switch the orcha to overlap handoff; 6f2 sets it.
unset TMUX TMUX_PANE

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    mkdir -p "$TMPDIR/docs/sprintbias/scripts" "$TMPDIR/docs/crew" "$TMPDIR/docs/plans"
    for s in backlog next doing blocked review "done"; do mkdir -p "$TMPDIR/docs/tasks/$s"; done

    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/crew.sh"
    cp "$(dirname "$SCRIPT_UNDER_TEST")/agents.py" "$TMPDIR/docs/sprintbias/scripts/agents.py"
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
    mkdir -p "$TMPDIR/docs/sprintbias/ai"
    cp "$SPRINTBIAS_SRC/ai/crew-setup.md" "$TMPDIR/docs/sprintbias/ai/crew-setup.md"
    cp "$DOCS_SRC/crew/.TEMPLATE-crew.md" "$TMPDIR/docs/crew/.TEMPLATE-crew.md"
    printf '**sprint_TASK_ID**: 0\n' > "$TMPDIR/docs/sprintbias/DOC_STATE.md"

    git -C "$TMPDIR" init -q
}

crew() { (cd "$TMPDIR" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh "$@" 2>&1); }

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle')"; FAIL=$((FAIL + 1))
    fi
}

assert_not_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (did not expect '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

# crew_block NAME LIST: one member's block of the crew list, from its name line
# to the next unindented line (colors stripped).
crew_block() {
    sed $'s/\x1b\\[[0-9;]*m//g' <<<"$2" | awk -v n="$1" '
        /^[^ ]/ { on = ($1 == n) } on'
}

assert_fails() {
    local desc="$1"; shift
    if crew "$@" >/dev/null; then
        echo "  FAIL: $desc (expected non-zero exit)"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}

echo "=== test-crew.sh ==="
setup

echo "Test 1: empty crew explains how to start"
out="$(crew)"
assert_contains "Empty list hints at crew add" "$out" "crew add orcha"
assert_contains "Empty list ends with a Next line" "$out" "Next: ./sprint.sh crew setup"
assert_contains "Empty list says setup builds the crew" "$out" "builds the crew"
assert_not_contains "Empty list drops the propose wording" "$out" "proposes a crew"
out="$(crew setup extra || true)"
assert_contains "Usage says setup builds the crew" "$out" "AI builds the crew from the project"
assert_not_contains "Usage drops the guided-build wording" "$out" "guided build"
assert_not_contains "Template hint drops the propose wording" "$(cat "$TMPDIR/docs/crew/.TEMPLATE-crew.md")" "proposes one"

echo "Test 2: add writes name, role and orcha flag"
out="$(crew add orcha "Keeps everyone rowing & routes tasks / plans" --orcha)"
assert_contains "add ends with the start command" "$out" "Next: ./sprint.sh crew orcha plan:N"
out="$(crew add dill "Finds and fixes bugs")"
assert_contains "member add ends with the start command" "$out" "Next: ./sprint.sh crew dill"
f="$TMPDIR/docs/crew/orcha.md"
assert_contains "Title uses the display name" "$(cat "$f")" "# Crew: Orcha"
assert_contains "Role keeps & and / literally" "$(cat "$f")" "**Role**: Keeps everyone rowing & routes tasks / plans"
assert_contains "Orcha flag set" "$(cat "$f")" "**Orcha**: yes"
assert_contains "Member flag" "$(cat "$TMPDIR/docs/crew/dill.md")" "**Orcha**: no"

echo "Test 2a: --lead and **Lead**: yes still mark the orcha (aliases)"
crew add olda "Old style" --lead >/dev/null
assert_contains "--lead writes the orcha flag" "$(cat "$TMPDIR/docs/crew/olda.md")" "**Orcha**: yes"
assert_contains "--lead fills the orcha Job" "$(cat "$TMPDIR/docs/crew/olda.md")" "Keeps the crew rowing in time"
printf '# Crew: Oldb\n\n**Role**: Old file\n**Lead**: yes\n' > "$TMPDIR/docs/crew/oldb.md"
assert_contains "A **Lead**: yes file lists as the orcha" "$(crew | grep oldb)" "(orcha)"
printf '# Plan 4: Alias\n\n**Status:** STARTED\n' > "$TMPDIR/docs/plans/4-alias.md"
assert_contains "A **Lead**: yes file gets the orcha rules" "$(crew oldb plan:4)" "You are this crew's orchestrator (orcha)"
oldt="$(mktemp)"; sed 's/sb:orcha/sb:lead/g; s/^\*\*Orcha\*\*:/**Lead**:/' "$TMPDIR/docs/crew/.TEMPLATE-crew.md" > "$oldt"
cp "$TMPDIR/docs/crew/.TEMPLATE-crew.md" "$oldt.keep"; cp "$oldt" "$TMPDIR/docs/crew/.TEMPLATE-crew.md"
crew add oldc "Old template" --orcha >/dev/null
cp "$oldt.keep" "$TMPDIR/docs/crew/.TEMPLATE-crew.md"; rm -f "$oldt" "$oldt.keep"
assert_contains "An older template (sb:lead) still fills the orcha" "$(cat "$TMPDIR/docs/crew/oldc.md")" "Keeps the crew rowing in time"
assert_contains "An older template writes the new field" "$(cat "$TMPDIR/docs/crew/oldc.md")" "**Orcha**: yes"
assert_not_contains "An older template leaves no markers" "$(cat "$TMPDIR/docs/crew/oldc.md")" "sb:lead"
rm -f "$TMPDIR"/docs/crew/old[abc].md "$TMPDIR/docs/plans/4-alias.md"

echo "Test 2b: the orcha's file arrives filled in; a member's keeps its prompts"
lf="$(cat "$TMPDIR/docs/crew/orcha.md")"; mf="$(cat "$TMPDIR/docs/crew/dill.md")"
assert_contains "Orcha Job filled" "$lf" "Keeps the crew rowing in time"
assert_contains "Orcha May touch filled" "$lf" "The plan file: its ## Crew board"
assert_contains "Orcha widens the closest lane (Decided)" "$lf" "widen the May touch of the member whose"
assert_contains "Orcha adds a member only for new work or a new power" "$lf" "lane is closest; add a member (./sprint.sh crew add) only for a new kind of"
assert_contains "Orcha May touch is mode-aware (F9)" "$lf" "in fast mode (./sprint.sh fast on), a task when a lane is idle"
assert_not_contains "Orcha has no member prompts" "$lf" "One lane per member"
assert_not_contains "No section markers left (orcha)" "$lf" "sb:orcha"
assert_contains "Member Job prompt" "$mf" "One lane per member"
assert_contains "Member Reports filled" "$mf" "then tells the orcha in one line: the task id and its proof"
assert_not_contains "Member has no orcha text" "$mf" "Keeps the crew rowing in time"
assert_not_contains "No section markers left (member)" "$mf" "sb:member"

echo "Test 3: bad and duplicate names are refused"
assert_fails "Uppercase name refused" add Dill "x"
assert_fails "Reserved name refused" add list "x"
assert_fails "Duplicate refused" add dill "x"
assert_fails "Missing role refused" add newbie

echo "Test 4: list shows who holds what"
printf '# Task 7: Fix the upload\n\n**Crew**: dill\n' > "$TMPDIR/docs/tasks/doing/7-fix-the-upload.md"
printf '# Task 8: Something else\n\n**Crew**: none\n' > "$TMPDIR/docs/tasks/next/8-something-else.md"
out="$(crew)"
assert_contains "Orcha is marked" "$out" "orcha"
assert_contains "Orcha label" "$out" "(orcha)"
assert_contains "List ends with a result line" "$out" "member(s); 1 open task(s) routed to them."
assert_contains "List ends with the next command" "$out" "Next: ./sprint.sh crew orcha plan:N"
assert_contains "Held task listed" "$out" "doing/  7  Fix the upload"
assert_not_contains "Unrouted task not listed" "$out" "Something else"
assert_not_contains "A member holding a task shows no holds nothing" "$(crew_block dill "$out")" "holds nothing"
assert_contains "An orcha with no plan and no tasks holds nothing" "$(crew_block orcha "$out")" "holds nothing"
printf '# Crew: Idle\n\n**Role**: Waits\n**Orcha**: no\n' > "$TMPDIR/docs/crew/idle.md"
assert_contains "A member with no tasks holds nothing" "$(crew_block idle "$(crew)")" "holds nothing"
rm -f "$TMPDIR/docs/crew/idle.md"

echo "Test 5: a member starts with the crew rules and its target"
out="$(crew dill 7)"
assert_contains "Names the member" "$out" "You are dill"
assert_contains "Points at the member file" "$out" "docs/crew/dill.md"
assert_contains "Names the task" "$out" "Your work is task 7"
assert_contains "Claim rule" "$out" "set its **Crew** field to dill"
assert_not_contains "No orcha rules for a member" "$out" "You are this crew's orchestrator"
assert_contains "Project map is read only if it exists" "$out" "then docs/project.md if it exists"
assert_contains "A member out of context mid-task writes state, not a landing" "$out" "otherwise write what the next worker needs under its ## Notes"
assert_contains "A subagent member returns a handoff" "$out" "as a subagent, return Handoff: #<task id> and the orcha starts a fresh one on it"
assert_contains "A stuck member says what it needs" "$out" "when stuck, tell the orcha and the owner what you need"
assert_contains "Standards loop: points at build.md" "$out" "every design call follows, improves or writes a written rule"
assert_contains "Standards loop: a pass improves the rule" "$out" "before you file the fix"
assert_contains "A member keeps what lasts in files, not memory" "$out" "never only in a message or your memory notes"

echo "Test 6: the orcha gets orcha rules on a plan"
printf '# Plan 3: Upload fixes\n\n**Status:** STARTED\n' > "$TMPDIR/docs/plans/3-upload-fixes.md"
out="$(crew orcha plan:3)"
assert_contains "Orcha rules" "$out" "You are this crew's orchestrator (orcha)"
assert_contains "The orcha decides and records like every agent" "$out" "Decide and record like every agent, by the finishing rule above"
assert_contains "The orcha asks only goal questions" "$out" "Ask the human only goal questions."
assert_contains "The orcha gets the finishing rule" "$out" "Finish the work:"
assert_contains "Plan target" "$out" "Your work is plan 3"
out="$(crew dill plan:3)"
assert_contains "A member on a plan takes what the orcha routes" "$out" "Take the tasks the orcha routes to you (**Crew**: dill)"
assert_contains "A member on a plan takes only landed-ready tasks" "$out" "whose **Depends on** tasks have all landed (./sprint.sh plan check 3"
assert_contains "A member on a plan stays in that plan" "$out" "lowest-id plan 3 task"
out="$(crew dill)"
assert_contains "A member with no target skips tasks still waiting" "$out" "whose **Depends on** tasks have all landed"
assert_contains "A member with no target skips a routed task" "$out" "has no **Crew** yet"
assert_contains "The orcha keeps what lasts in files, not memory" "$out" "never only in a message or your memory notes"

echo "Test 6a: an orcha on a plan is assigned it and gets the parallel layout"
mkt() { printf '# Task %s: %s\n\n**Depends on**: %s\n**Crew**: none\n' "$1" "$2" "$3" > "$TMPDIR/docs/tasks/next/$1-t.md"; }
mkt 41 "API grace window" none; mkt 42 "iOS retry" none; mkt 43 "End-to-end test" "41, 42"
printf '# Plan 5: iOS logout race\n\n**Created**: 2026-10-08\n**Status:** DRAFT\n\n## Member tasks\n\n- #41 — a\n- #42 — b\n- #43 — c\n' > "$TMPDIR/docs/plans/5-ios-logout-race.md"
out="$(crew orcha plan:5)"
assert_contains "Plan stamped with its orcha" "$(cat "$TMPDIR/docs/plans/5-ios-logout-race.md")" "**Crew**: orcha"
assert_contains "Parallel build block" "$out" "Parallel build: plan 5 is assigned to you"
assert_contains "Wave 1 holds both roots" "$out" "- #41 API grace window [next/]"
assert_contains "Wave 2 waits on both" "$out" "- #43 End-to-end test [next/], after #41, #42"
assert_contains "Unstarted plan says plan start" "$out" "Run ./sprint.sh plan start 5 first"
echo "Test 6a2: the orcha prompt carries the routing rules (plan 28)"
assert_contains "Split on disjoint Touching" "$out" "need disjoint **Touching:** sets"
assert_contains "Overlap runs in order, lower id first" "$out" "run in order through **Depends on**, lower id first"
assert_contains "Route on landing" "$out" "Route on landing: when a member reports one, check its **Proof**: line"
assert_contains "Dependents routed the same turn" "$out" "route the tasks it releases in that same turn"
assert_contains "No one idles" "$out" "No one idles: every member has a task now and one queued next on the board"
assert_contains "Built on landed work is marked" "$out" '"built on #N (landed)"'
assert_contains "Stuck member hands off what it needs" "$out" "hands what it needs to that lane's owner (or you) and starts its next task"
assert_not_contains "No loose 'blocked member' wording" "$out" "blocked member"
assert_contains "Plan close at review" "$out" "Plan close: when ./sprint.sh plan check 5 reads review, run the full suite once"
assert_contains "Fixes go to the right member" "$out" "Route each fix to the member who built the original"
assert_contains "One sign-off batch for the human" "$out" "ending in one sign-off: ./sprint.sh promote plan:5"
assert_contains "Plan close arranges the human test as a walkthrough" "$out" "arrange its ## Signoff (human) as one walkthrough: rewrite **Before you start.** with the real setup"
assert_contains "…steps in the order a person meets them" "$out" "in the order a person meets them, each setting up the next"
assert_contains "…keeping each check's text and tag" "$out" "keep each check's exact text and its #ID tag"
assert_contains "Orcha never answers the approval" "$out" "That approval is the human's; never answer it"
assert_contains "Board holds task now and next" "$out" "name, task now, task next, state"
member="$(crew dill 41)"
assert_contains "Members report landings" "$member" "report the landing (task id and proof line) to the orcha by message"
assert_contains "Board is the channel without messaging" "$member" "on the plan's ## Crew board when your CLI cannot message"
echo "Test 6a3: the orcha runs an active set, routes unowned work to the closest lane, and feeds passes (plan 33)"
assert_contains "Board names the active set" "$out" "an Active: line naming the members this plan needs running"
assert_not_contains "Unowned work does not add a member by default" "$out" "gets an owner: add one with"
assert_contains "Lane rule: closest lane, widened" "$out" "A task no lane covers goes to the member whose lane is closest: widen that member's May touch"
assert_contains "Lane rule: a new member only for new work or a new power" "$out" "Add a member (./sprint.sh crew add <name> \"<role>\") only for a new kind of work or a new power"
assert_contains "Lane is defined in the prompt" "$out" "A lane is a kind of work"
assert_contains "The orcha restarts a subagent that handed off" "$out" "A subagent that returns Handoff: #<id> ran low on context: start a fresh one on the same task"
assert_contains "Landings reach pass members" "$out" "A member whose Job is a pass over landed work (stress, security, UI and UX) gets each landing"
assert_contains "Orcha runs members as subagents" "$out" "Run the members yourself as subagents"
assert_contains "Members prove with the proof command" "$member" "prove the task with ./sprint.sh proof <id>"
assert_contains "Members share a runtime resource one run at a time" "$member" "serves one test run at a time"
assert_contains "Filed tasks carry their plan" "$out" "--from-plan <that plan's id>"
assert_contains "Orcha serializes runs on a shared resource" "$out" "Shared runtime resources count as touched too"
# Task 570: the rule lives in test.md; the member prompt points at it.
assert_contains "Member prompt points at test.md" "$member" 'We test by `docs/sprintbias/guides/test.md`'
assert_contains "test.md: full suite once at plan close" "$(cat "$SPRINTBIAS_SRC/guides/test.md")" "the full suite runs once, at plan close"
assert_contains "Orcha uses the project's own agent type" "$out" "the project's own agent, such as .claude/agents/api-engineer.md"
assert_contains "Orcha runs pass reviewers itself" "$out" "you run each pass's reviewers"
assert_contains "Subagents return a short report" "$out" "return only the task id, its proof line"
assert_contains "Orcha keeps its state in ## Crew" "$out" "## Crew is your whole state, so a fresh orcha catches up from it alone"
assert_not_contains "Orcha state is not in docs/tmp" "$out" "docs/tmp/plan-5-progress.md"
assert_contains "Progress names who built what" "$out" "the member and agent type that built it"
assert_contains "Fresh orcha reads ## Crew first" "$out" "read it first and resume from Next"
assert_contains "Orcha hands off at half its context (no count here)" "$out" "Hand off when about half your context window is used (half still free)"
assert_contains "Terminal member restarts fresh at half" "$member" "Land the task if it is done; otherwise write what the next worker needs under its ## Notes"
assert_contains "Orcha writes a brain dump" "$out" "rewrite ### Orcha notes (the last part of ## Crew)"
assert_contains "Brain dump keeps what the next orcha needs" "$out" "Keep each line the next orcha still needs; drop what the files now show"
assert_contains "Orcha tells the crew a new orcha is coming" "$out" "a new orcha is coming online"
assert_contains "Orcha marks the handoff in the plan" "$out" "set its line **Handoff:** ready (YYYY-MM-DD HH:MM), first in ## Crew"
assert_contains "Orcha names the restore command" "$out" "run ./sprint.sh crew orcha plan:5 to bring the new orcha online"
assert_contains "Outside tmux the fresh orcha starts in this terminal" "$out" "crew starts the new orcha by itself in this terminal"
assert_not_contains "Outside tmux there is no done step" "$out" "Brief and vet"
assert_contains "The orcha vets a returned subagent's brief" "$out" "Vet the brief first: the task's ## Notes name what is done, the next step and open calls"
assert_contains "The new orcha reads back to a live predecessor" "$out" "message it your read-back in a few lines"
assert_contains "New orcha takes over from the plan" "$out" "when the plan's **Handoff:** line reads ready, you are the new orcha"
assert_contains "New orcha reads older Lead notes too" "$out" "or ### Lead notes on an older board"
assert_not_contains "Orcha planning uses Touching only (F22)" "$out" "or References, before a task has one"
echo "Test 6a4: the trimmed orcha prompt states each orcha duty once"
for duty in \
    "Hold the central idea of how the plan gets solved" \
    "an Active: line naming the members this plan needs running" \
    "re-read the file right before each edit" \
    "need disjoint **Touching:** sets" \
    "Shared runtime resources count as touched too" \
    "Route a task by setting its **Crew** field" \
    "a step only one member may run (a migration, a deploy) sends the task to that member" \
    "A task no lane covers goes to the member whose lane is closest" \
    "Decide and record like every agent" \
    "gets each landing in its lanes before plan close" \
    "Run the members yourself as subagents" \
    "A member with a live session (./sprint.sh agents) gets a message instead" \
    "you run each pass's reviewers" \
    "## Crew is your whole state" \
    "Stay light and hand off early" \
    "Brain dump" \
    "Tell the crew: start no new subagents or work runs" \
    "Mark the plan last" \
    "Taking over: when the plan's **Handoff:** line reads ready" \
    "Leave product code to the members" \
    "Plan close: when ./sprint.sh plan check 5 reads review" \
    "then the crew's calls (each - Decided: line" \
    "Route all of wave 1 at once" \
    "Route on landing" \
    "built on #N (landed)" \
    "A stuck member (waiting on an answer, a resource or another lane) hands what it needs" \
    "The plan's human test (**Owner**: human, in review/) is the person's" \
    "A task you file while working a plan carries it" \
    "Finish the work:" \
    "Standards:"; do
    assert_contains "Orcha duty: $duty" "$out" "$duty"
done
n="$(grep -c "promote plan:5 </dev/null runs it" <<<"$out" || true)"
assert_contains "Plan close is stated once" "count=$n" "count=1"
assert_not_contains "No session is sent to DOCUMENTATION.md for the rules" "$out" "Crew section of DOCUMENTATION.md"
assert_not_contains "A steady orcha gets no builder rules" "$out" "Test loop:"
assert_not_contains "A steady orcha gets no claim rule" "$out" "Claim a task before you work it"
assert_contains "Subagents fetch the member rules from crew, in emit mode" "$out" "run SPRINTBIAS_MODE=emit ./sprint.sh crew <member> <task id> and follow what it prints"
assert_contains "A steady orcha keeps the shared-checkout rule" "$out" "Changes you did not make belong to another agent: leave them, and never stash, reset, checkout, or revert them."
assert_contains "The work pool names its trade-off" "$out" "It trades each member's specialist context (member file, agent type) for speed, so it suits generic tasks."
assert_contains "A handing-off orcha lets a work run finish" "$out" "start no new subagents or work runs, and let a running work --parallel run finish"
assert_contains "A new orcha leaves orphaned unrouted tasks for work to resume" "$out" "leave in doing/ each task there with no live session and no **Crew** field, because the next ./sprint.sh work run resumes it in place"
assert_not_contains "A new orcha no longer requeues doing/ tasks" "$out" "requeue to next/"
# Breaker: an orcha on the subagent path may never start another work run, so
# "the next work run" alone strands a dead pool task in doing/ and plan check
# never reads review. The new orcha starts that resume itself.
assert_contains "A new orcha resumes each orphaned doing/ task itself" "$out" "SPRINTBIAS_MODE=exec ./sprint.sh work <id> </dev/null"
assert_contains "Orcha may drain a free wave with the work pool" "$out" "SPRINTBIAS_MODE=exec ./sprint.sh work --parallel plan:5 </dev/null"
assert_contains "Pool and subagents never share a stretch" "$out" "start no subagent on a next/ task while it runs"
assert_contains "Lane-only steps stay with subagents" "$out" "no lane-only step such as a migration or deploy"
fastorcha="$(cd "$TMPDIR" && SPRINTBIAS_FAST=on SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh orcha plan:5 2>&1)"
assert_contains "A fast orcha builds, so it gets the builder rules" "$fastorcha" "Test loop:"
assert_contains "A fast orcha gets the takeover rule" "$fastorcha" "add one takeover line to the plan's ## Crew board"
assert_contains "A fast orcha decides and records too" "$fastorcha" "Decide and record like every agent"
assert_contains "A fast orcha keeps what lasts in files, not memory" "$fastorcha" "never only in a message or your memory notes"
assert_contains "A member with no task keeps what lasts in files, not memory" "$(crew dill)" "never only in a message or your memory notes"
n="$(grep -c "Changes you did not make belong to another agent" <<<"$fastorcha" || true)"
assert_contains "A fast orcha gets the shared-checkout rule once" "count=$n" "count=1"
assert_not_contains "Member prompt sends no one to DOCUMENTATION.md" "$member" "Crew section of DOCUMENTATION.md"
assert_contains "Member without a token count judges its own context" "$member" "about half your context window is used"
assert_contains "A member printed for a subagent names the crew note" "$member" "when a Crew context handoff note arrives after a tool call"
p5="$TMPDIR/docs/plans/5-ios-logout-race.md"; cp "$p5" "$TMPDIR/p5.bak"
printf '\n## Crew\n\n**Handoff:** online (2026-10-12 16:00)\nDone: #41\n' >> "$p5"
resumed="$(crew orcha plan:5)"
assert_contains "Fresh orcha resumes from the plan's ## Crew" "$resumed" "Resuming plan 5 from its ## Crew section"
assert_not_contains "No leftover file, no fold line" "$resumed" "is an older orcha's state"
sed -i.bak 's/^\*\*Handoff:\*\* online.*/**Handoff:** ready (2026-10-12 17:00)/' "$p5"
taken="$(crew orcha plan:5)"
assert_contains "New orcha announces a takeover" "$taken" "Taking over plan 5: the last orcha handed off in docs/plans/5-ios-logout-race.md"
mkdir -p "$TMPDIR/docs/tmp" && echo "## Done" > "$TMPDIR/docs/tmp/plan-5-progress.md"
folded="$(crew orcha plan:5)"
assert_contains "A leftover docs/tmp progress file is folded into the plan" "$folded" "docs/tmp/plan-5-progress.md is an older orcha's state: fold what it holds into the plan's ## Crew section, then delete it."
rm -f "$TMPDIR/docs/tmp/plan-5-progress.md" "$p5.bak"; mv "$TMPDIR/p5.bak" "$p5"
out="$(crew orcha)"
assert_contains "Orcha resumes its assigned plan" "$out" "Your work is plan 5"
assert_contains "List shows the plan an orcha holds" "$(crew)" "orchestrates plan 5: iOS logout race"
assert_not_contains "An orcha on a plan does not hold nothing" "$(crew_block orcha "$(crew)")" "holds nothing"
# Breaker: the negative check above passes on an empty block, so the block must
# carry the plan line; an orcha with a plan and a task lists both; a second
# orcha on its own plan, and a run twice, read the same.
assert_contains "The orcha's block carries its plan line" "$(crew_block orcha "$(crew)")" "orchestrates plan 5: iOS logout race"
printf '# Task 44: Orcha chore\n\n**Crew**: orcha\n' > "$TMPDIR/docs/tasks/doing/44-orcha-chore.md"
blk="$(crew_block orcha "$(crew)")"
assert_contains "An orcha with a plan and a task lists the plan" "$blk" "orchestrates plan 5"
assert_contains "An orcha with a plan and a task lists the task" "$blk" "doing/  44  Orcha chore"
assert_not_contains "An orcha with a plan and a task does not hold nothing" "$blk" "holds nothing"
rm -f "$TMPDIR/docs/tasks/doing/44-orcha-chore.md"
printf '# Crew: Second\n\n**Role**: Backup orcha\n**Orcha**: yes\n' > "$TMPDIR/docs/crew/second.md"
printf '# Plan 6: Second plan\n\n**Status:** DRAFT\n**Crew**: Second\n' > "$TMPDIR/docs/plans/6-second-plan.md"
l1="$(crew)"; l2="$(crew)"
blk="$(crew_block second "$l1")"
assert_contains "A second orcha shows its own plan" "$blk" "orchestrates plan 6: Second plan"
assert_not_contains "A second orcha on a plan does not hold nothing" "$blk" "holds nothing"
assert_not_contains "The first orcha's block stays clean beside a second" "$(crew_block orcha "$l1")" "holds nothing"
assert_contains "The list reads the same run twice" "same=$([ "$l1" = "$l2" ] && echo 1)" "same=1"
rm -f "$TMPDIR/docs/crew/second.md" "$TMPDIR/docs/plans/6-second-plan.md"
out="$(crew dill plan:5)"
assert_not_contains "A member on a plan gets no orcha layout" "$out" "Parallel build:"
assert_contains "Member does not take the plan" "$(cat "$TMPDIR/docs/plans/5-ios-logout-race.md")" "**Crew**: orcha"
rm -f "$TMPDIR"/docs/tasks/next/4[123]-t.md "$TMPDIR/docs/plans/5-ios-logout-race.md"
out="$(crew orcha)"
assert_contains "An orcha with no plan picks one by the plan words" "$out" "orchestrate the plan that reads blocked or doing, else next"
assert_not_contains "No-target orcha prompt drops the latch word" "$out" "STARTED plan"

echo "Test 6b: members get the parallel-work rule and see the others in doing/"
printf '# Task 9: Tidy the footer\n\n**Crew**: orcha\n' > "$TMPDIR/docs/tasks/doing/9-tidy-the-footer.md"
out="$(crew dill 7)"
assert_contains "Parallel rule" "$out" "Parallel work:"
assert_contains "Announce via Touching" "$out" "**Touching:**"
assert_contains "Test loop rule" "$out" "Test loop:"
assert_contains "Prove with the proof command" "$out" './sprint.sh proof <id> "<targeted test command>"'
assert_not_contains "No hand-written Proof format" "$out" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "Proof command writes the proof line" "$out" "(a pass writes its proof line)"
assert_contains "Sibling listed with holder" "$out" "docs/tasks/doing/9-tidy-the-footer.md (crew: orcha)"
assert_not_contains "Own task not listed as a sibling" "$out" "- docs/tasks/doing/7-fix-the-upload.md"
rm -f "$TMPDIR/docs/tasks/doing/9-tidy-the-footer.md"

echo "Test 6c: a pile of doing/ files is capped so the prompt stays small"
for i in 20 21 22 23 24 25 26 27 28 29; do
    printf '# Task %s: Old\n' "$i" > "$TMPDIR/docs/tasks/doing/$i-old.md"
done
out="$(crew dill 7)"
assert_contains "Overflow summarized" "$out" "and 2 more in docs/tasks/doing/"
assert_not_contains "Ninth sibling not listed" "$out" "- docs/tasks/doing/29-old.md"
rm -f "$TMPDIR"/docs/tasks/doing/2[0-9]-old.md

echo "Test 6d: crew setup sends the method plus only the active provider's tuning"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_contains "Setup method" "$out" "Build the smallest crew"
assert_contains "Claude tuning sent" "$out" "## Claude Code"
assert_not_contains "Grok tuning not sent to Claude" "$out" "## Grok Build"
assert_contains "Setup draws lanes for disjoint Touching" "$out" "split into disjoint **Touching:** sets"
assert_contains "Setup names the one sign-off" "$out" "handing the human one sign-off"
assert_contains "Claude: landings by message" "$out" "a member reports each landing the same way"
assert_contains "Setup writes a file for every lane" "$out" "write a file for every lane, and"
assert_contains "Setup names the active set" "$out" "Name the active set** for each open plan"
assert_contains "Setup names the invariants" "$out" "Name its invariants too"
assert_contains "Setup points at the Policy lines" "$out" "the map's ## Policy lines (**Build:**,"
assert_contains "Setup files a task when no document holds them" "$out" "Write down the project's"
assert_contains "Known edges stays the breakage record" "$out" "stays the record of cases that broke"
assert_contains "Setup decides where each lane runs" "$out" "iOS on a Mac with Xcode"
assert_contains "Setup reads the project's own agents" "$out" "\`.claude/agents/\`"
assert_contains "Setup builds lanes from existing agents" "$out" "An existing agent definition becomes the lane it describes"
assert_contains "Setup adds a UI and UX pass from design docs" "$out" "a UI and UX"
assert_contains "Setup decides instead of asking" "$out" "**Decide.** Settle each open call"
assert_contains "Setup writes its calls after crew add creates the orcha's file" "$out" "writes them once \`crew add\` creates it"
assert_contains "Setup puts the calls under a ## Decided section" "$out" "under a closing ## Decided section"
assert_not_contains "Setup asks no questions" "$out" "Ask at most three questions"
assert_contains "Setup starts building at once" "$out" "build the crew now; this message is the go-ahead"
assert_contains "Setup keeps the crew in project files" "$out" "members read the files, not your memory notes"
assert_contains "Setup hands off one start command" "$out" "The orcha runs the active members as"
assert_contains "Pass members name their command" "$out" "polish --break"
echo "Test 6d1: crew setup builds the project map first when there is none (task 465)"
assert_contains "No map: build-the-map block sent" "$out" "BUILD THE PROJECT MAP FIRST"
assert_contains "No map: profile's scan sent" "$out" "Start by scanning the project to auto-detect what you can"
assert_contains "No map: profile's format sent" "$out" "# Project Profile"
assert_contains "No map: format carries the Build line" "$out" "**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps"
assert_contains "No map: rules carried" "$out" "Pointers and one-line facts only"
stamp="**Checked:** $(date +%Y-%m-%d)"
assert_contains "No map: the Checked stamp profile computes" "$out" "End the file with exactly this line: $stamp"
assert_contains "No map: decides what profile would ask" "$out" "Decide what profile would ask the person instead of asking"
assert_contains "No map: deploys default to the person" "$out" "who may deploy (default: human-owned)"
assert_not_contains "No map: profile's confirm step stays in profile" "$out" "ask the user to confirm or correct it"
assert_not_contains "No map: profile's write limit stays in profile" "$out" "You may only write to"
map_at="$(grep -nF "BUILD THE PROJECT MAP FIRST" <<<"$out" | head -1 | cut -d: -f1)"
crew_at="$(grep -nF "Build the smallest crew" <<<"$out" | head -1 | cut -d: -f1)"
assert_contains "No map: map block comes before the crew method" "before=$([ "${map_at:-0}" -gt 0 ] && [ "$map_at" -lt "${crew_at:-0}" ] && echo yes)" "before=yes"
assert_contains "Method step 0 builds the map first" "$out" "0. **Build the map first** when the project has none"
assert_contains "Reads first names the map's Policy docs" "$out" "the policy docs the map's"
assert_contains "Reads first gives a pass member Audit" "$out" "**Audit:** for a pass member"
assert_contains "Hand-off ends on the start command as Next" "$out" "Next: ./sprint.sh crew <orcha> plan:N"
mkdir -p "$TMPDIR/.fakebin"
printf '#!/usr/bin/env bash\n[ "$*" = "rev-parse --short HEAD" ] && { echo abc1234; exit 0; }\nexec %s "$@"\n' "$(command -v git)" > "$TMPDIR/.fakebin/git"
chmod +x "$TMPDIR/.fakebin/git"
out="$(cd "$TMPDIR" && PATH="$TMPDIR/.fakebin:$PATH" SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_contains "No map, repo with a HEAD: stamp names it" "$out" "End the file with exactly this line: $stamp @ abc1234"
rm -rf "$TMPDIR/.fakebin"
printf '# Project Profile\n\n**Language:** bash\n' > "$TMPDIR/docs/project.md"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_not_contains "Map present: no build-the-map block" "$out" "BUILD THE PROJECT MAP FIRST"
assert_not_contains "Map present: no map format sent" "$out" "OUTPUT FORMAT"
assert_contains "Map present: orient points at it" "$out" "Project map: docs/project.md"
assert_contains "Map present: crew method still sent" "$out" "Build the smallest crew"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_not_contains "Map present, second run: still no block" "$out" "BUILD THE PROJECT MAP FIRST"
assert_contains "Map present: map left as written" "$(cat "$TMPDIR/docs/project.md")" "**Language:** bash"
# Breaker (task 465): a run that stopped before writing leaves an empty map;
# that is no map, so the block is sent. Whitespace only counts as empty too.
: > "$TMPDIR/docs/project.md"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_contains "Empty map file: block sent" "$out" "BUILD THE PROJECT MAP FIRST"
printf '\n  \n' > "$TMPDIR/docs/project.md"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_contains "Whitespace-only map, Grok: block sent" "$out" "BUILD THE PROJECT MAP FIRST"
printf '**Checked:** 2020-01-01\n' > "$TMPDIR/docs/project.md"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_not_contains "One-line hand-written map: read, not rebuilt" "$out" "BUILD THE PROJECT MAP FIRST"
rm -f "$TMPDIR/docs/project.md"
cp "$(dirname "$SCRIPT_UNDER_TEST")/profile.sh" "$TMPDIR/docs/sprintbias/scripts/profile.sh"
pout="$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/profile.sh 2>&1)"
assert_contains "Profile still sends the scan" "$pout" "Start by scanning the project to auto-detect what you can"
assert_contains "Profile still sends the format" "$pout" "**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps"
assert_contains "Profile still sends the rules" "$pout" "Pointers and one-line facts only"
assert_contains "Profile still sends its stamp" "$pout" "End the file with exactly this line: $stamp"
assert_contains "Profile keeps its confirm step" "$pout" "ask the user to confirm or correct it"
assert_contains "Profile keeps its write limit" "$pout" "You may only write to docs/project.md"
assert_not_contains "Profile gets no crew block" "$pout" "BUILD THE PROJECT MAP FIRST"
printf '# Project Profile\n\n**Language:** bash\n' > "$TMPDIR/docs/project.md"
pout="$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/profile.sh 2>&1)"
assert_contains "Profile update still re-scans" "$pout" "re-scan the project the same way"
assert_contains "Profile update still sends the format" "$pout" "# Project Profile"
rm -f "$TMPDIR/docs/project.md" "$TMPDIR/docs/sprintbias/scripts/profile.sh"
echo "Test 6d2: breaker cases for task 444 (active-set size, pass members, the board)"
assert_contains "Active-set size defers to the CLI notes" "$out" "fewer where your CLI's notes below say so"
guide="$SPRINTBIAS_SRC/guides/crew.md"
assert_not_contains "Guide: pass members are not told they never edit code" "$(cat "$guide")" "files fix tasks instead of editing code"
assert_contains "Guide: a pass fixes inline and files the rest" "$(cat "$guide")" "fixes what it can in that change and files the rest"
cat > "$TMPDIR/docs/plans/77-board.md" <<'PLAN'
# Plan 77: board round trip

**Status:** active
**Crew**: orcha

## Member tasks

- #412 — importer
- #413 — migrations

## Crew

Approach: importer first.

Active: dill, devops, cloudy

- dill — #412 landed; now #415 (built on #412 (landed)); next #418
- devops — #413 working (Touching: migrations/); next #416
- Decided: added ios for #419; start ./sprint.sh crew ios
PLAN
ids="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_plan_member_ids docs/plans/77-board.md' | tr '\n' ' ')"
assert_contains "Board lines add no plan members" "ids=$ids" "ids=412 413 "
crewval="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_meta_value docs/plans/77-board.md Crew')"
assert_contains "Board keeps the plan's Crew field" "crew=$crewval" "crew=orcha"
rm -f "$TMPDIR/docs/plans/77-board.md"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_contains "Grok tuning sent" "$out" "## Grok Build"
assert_not_contains "Claude tuning not sent to Grok" "$out" "## Claude Code"
assert_contains "Grok: landings go on the board" "$out" "Add to each member's Reports: \"write each landing (task id and proof"
assert_contains "Grok: orcha re-reads the board" "$out" "and ./sprint.sh plan check N each turn, then route what landed"
assert_fails "setup is a reserved name" add setup "x"
assert_fails "up is a reserved name" add up "x"
out="$(crew setup plan:5 || true)"
assert_contains "setup with an argument prints usage" "$out" "Usage: ./sprint.sh crew"
assert_not_contains "setup with an argument starts no session" "$out" "Build the smallest crew"
assert_fails "setup with an argument exits non-zero" setup plan:5
assert_fails "setup with an empty argument exits non-zero" setup ""
assert_fails "setup with two arguments exits non-zero" setup a b
out="$(crew setup --help)"; rc=$?
assert_contains "setup --help prints usage" "$out" "Usage: ./sprint.sh crew"
assert_not_contains "setup --help starts no session" "$out" "Build the smallest crew"
assert_contains "setup --help exits 0" "rc=$rc" "rc=0"
out="$(crew setup -h)"; rc=$?
assert_contains "setup -h exits 0" "rc=$rc" "rc=0"
out="$(crew setup help)"; rc=$?
assert_contains "setup help (word form) exits 0" "rc=$rc" "rc=0"
assert_not_contains "setup help starts no session" "$out" "Build the smallest crew"
out="$(crew setup --help extra)"; rc=$?
assert_not_contains "setup --help extra starts no session" "$out" "Build the smallest crew"
assert_fails "setup with a flag-like argument exits non-zero" setup --plan
assert_fails "setup with a quoted phrase exits non-zero" setup "for plan 5"
# Through the launcher, as people type it: sprint.sh forwards the argument
cp "$DOCS_SRC/../sprint.sh" "$TMPDIR/sprint.sh"
rc=0; out="$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit bash sprint.sh crew setup plan:5 </dev/null 2>&1)" || rc=$?
assert_contains "sprint.sh crew setup plan:5 prints usage" "$out" "Usage: ./sprint.sh crew"
assert_not_contains "sprint.sh crew setup plan:5 starts no session" "$out" "Build the smallest crew"
assert_contains "sprint.sh crew setup plan:5 exits 1" "rc=$rc" "rc=1"

echo "Test 6e: provider tuning dates are present (warns past 90 days)"
while IFS= read -r d; do
    if ! age=$(python3 -c "import datetime,sys;print((datetime.date.today()-datetime.date.fromisoformat(sys.argv[1])).days)" "$d" 2>/dev/null); then
        echo "  FAIL: unreadable Tuned date '$d'"; FAIL=$((FAIL + 1)); continue
    fi
    if [ "$age" -gt 90 ]; then
        echo "  WARN: a crew-setup Tuned date is $age days old — re-tune it (docs/guides/provider-reality.md)"
    fi
    echo "  PASS: Tuned date $d"; PASS=$((PASS + 1))
done < <(sed -n 's/^\*\*Tuned\*\*: *//p' "$SPRINTBIAS_SRC/ai/crew-setup.md")

echo "Test 6f: an orcha hands off to a fresh orcha by itself"
# A stub CLI plays three orchas under a pseudo-terminal: the first two write
# Handoff: ready and wait, the third marks itself online and quits.
if command -v script >/dev/null 2>&1 && command -v pgrep >/dev/null 2>&1; then
    stub="$TMPDIR/stub"; mkdir -p "$stub" "$TMPDIR/docs/tmp"
    cat > "$stub/claude" <<'STUB'
#!/bin/bash
n=$(( $(cat "$STUB_COUNT" 2>/dev/null || echo 0) + 1 )); echo $n > "$STUB_COUNT"
echo "stub lead $n"
plan() { printf '# Plan 5: handoff\n\n**Status:** STARTED\n**Crew**: orcha\n\n## Member tasks\n\n## Crew\n\n**Handoff:** %s\n' "$1" > docs/plans/5-handoff.md; }
if [ $n -ge 3 ]; then plan "online ($n)"; exit 0; fi
plan "ready ($n)"
trap 'echo "lead $n ended"; exit 0' TERM
sleep 120 & wait
STUB
    chmod +x "$stub/claude"
    printf '# Plan 5: handoff\n\n**Status:** STARTED\n\n## Member tasks\n\n## Crew\n\n**Handoff:** online (0)\n' > "$TMPDIR/docs/plans/5-handoff.md"
    run="cd '$TMPDIR' && PATH='$stub':\$PATH STUB_COUNT='$stub/count' SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec CREW_HANDOFF_GRACE=1 CREW_HANDOFF_MIN=0 bash docs/sprintbias/scripts/crew.sh orcha plan:5"
    if script -qc true /dev/null >/dev/null 2>&1; then
        auto="$(script -qc "$run" /dev/null </dev/null 2>&1 | tr -d '\r')"
    else
        auto="$(script -q /dev/null bash -c "$run" </dev/null 2>&1 | tr -d '\r')"
    fi
    assert_contains "Watcher ends an orcha that handed off" "$auto" "lead 1 ended"
    assert_contains "A fresh orcha starts by itself" "$auto" "Handoff 2: starting a fresh orcha for plan:5"
    assert_contains "Third orcha runs" "$auto" "stub lead 3"
    assert_not_contains "An orcha that quits ends the loop" "$auto" "Handoff 3:"
assert_contains "A session that ends prints the next command" "$auto" "Next: ./sprint.sh crew orcha plan:5 to resume"
    assert_contains "The watcher fires on the plan's **Handoff:** line" "$auto" "starting a fresh orcha for plan:5 from docs/plans/5-handoff.md"
    assert_not_contains "Handoff writes nothing to docs/tmp" "$(ls -A "$TMPDIR/docs/tmp")" "progress"
    rm -rf "$stub" "$TMPDIR/docs/plans/5-handoff.md"
else
    echo "  SKIP: script or pgrep not installed"
fi

echo "Test 6f2: inside tmux the outgoing orcha stays until its successor is online and it sets done"
# A stub tmux opens the successor (it marks the plan online); the stub orcha
# writes ready, waits to see online, then writes done. The watcher ends it on done.
if command -v script >/dev/null 2>&1 && command -v pgrep >/dev/null 2>&1; then
    stub="$TMPDIR/stub"; mkdir -p "$stub"
    cat > "$stub/claude" <<STUB
#!/bin/bash
printf '%s\n' "\$@" > "$stub/args"
f=docs/plans/5-handoff.md
plan() { printf '# Plan 5: handoff\n\n**Status:** STARTED\n**Crew**: orcha\n\n## Member tasks\n\n## Crew\n\n**Handoff:** %s\n' "\$1" > \$f; }
echo "stub lead 1"
plan "ready (1)"
trap 'echo "lead 1 ended"; exit 0' TERM
for i in \$(seq 1 100); do grep -q 'online' \$f && break; sleep 0.1; done
grep -q 'online' \$f && echo "lead 1 saw online"
plan "done (1)"
sleep 120 & wait
STUB
    cat > "$stub/tmux" <<STUB
#!/bin/bash
echo "tmux \$*" >> "$stub/tmux.log"
case "\$1" in
  display-message) echo '\$1' ;;
  new-window) ( sleep 1; printf '# Plan 5: handoff\n\n## Crew\n\n**Handoff:** online (2)\n' > docs/plans/5-handoff.md ) & echo '@2' ;;
esac
exit 0
STUB
    chmod +x "$stub/claude" "$stub/tmux"
    printf '# Plan 5: handoff\n\n**Status:** STARTED\n\n## Member tasks\n\n## Crew\n\n**Handoff:** online (0)\n' > "$TMPDIR/docs/plans/5-handoff.md"
    run="cd '$TMPDIR' && PATH='$stub':\$PATH TMUX=/tmp/fake,1,0 TMUX_PANE=%1 SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec CREW_HANDOFF_TOKENS=0 CREW_HANDOFF_POLL=0.3 CREW_HANDOFF_GRACE=1 CREW_HANDOFF_MIN=0 bash docs/sprintbias/scripts/crew.sh orcha plan:5"
    if script -qc true /dev/null >/dev/null 2>&1; then
        ov="$(script -qc "$run" /dev/null </dev/null 2>&1 | tr -d '\r')"
    else
        ov="$(script -q /dev/null bash -c "$run" </dev/null 2>&1 | tr -d '\r')"
    fi
    tl="$(cat "$stub/tmux.log" 2>/dev/null)"; args="$(cat "$stub/args" 2>/dev/null)"
    assert_contains "The successor opens in a new tmux window" "$tl" "-t \$1: -n orcha"
    assert_contains "The successor runs the same orcha on the plan" "$tl" "crew orcha plan:5"
    assert_contains "The outgoing window steps aside" "$tl" "rename-window -t %1 orcha-outgoing"
    assert_contains "The outgoing orcha lives until its successor is online" "$ov" "lead 1 saw online"
    assert_contains "Done ends the outgoing orcha" "$ov" "lead 1 ended"
    assert_contains "This terminal hands over instead of restarting" "$ov" "Handed off: the fresh orcha for plan:5 runs in tmux window orcha"
    assert_not_contains "No in-place restart with overlap" "$ov" "Handoff 1: starting a fresh orcha"
    assert_contains "Overlap rules brief and vet the successor" "$args" "4. Brief and vet: the new orcha messages you its read-back"
    assert_contains "Overlap rules end on done" "$args" "set **Handoff:** done (YYYY-MM-DD HH:MM). That line ends this session; you stay until then."
    assert_contains "Overlap rules keep running work going" "$args" "let running ones go on"
    assert_contains "The successor messages its read-back" "$args" "message it your read-back in a few lines"
    assert_contains "Overlap rules hand off at half the window" "$args" "about half your context window is used (half still free)"
    rm -rf "$stub" "$TMPDIR/docs/plans/5-handoff.md"
else
    echo "  SKIP: script or pgrep not installed"
fi

echo "Test 6f3: a successor that never comes online, or never opens, falls back to the in-place restart"
# The stub tmux opens a window that never marks the plan online (mode silent),
# or fails to open one (mode fail). Either way this terminal restarts the orcha.
if command -v script >/dev/null 2>&1 && command -v pgrep >/dev/null 2>&1; then
    for mode in silent fail; do
        stub="$TMPDIR/stub"; rm -rf "$stub"; mkdir -p "$stub"
        cat > "$stub/claude" <<STUB
#!/bin/bash
n=\$(( \$(cat "$stub/count" 2>/dev/null || echo 0) + 1 )); echo \$n > "$stub/count"
echo "stub lead \$n"
[ \$n -ge 2 ] && exit 0
printf '# Plan 5: handoff\n\n**Status:** STARTED\n\n## Crew\n\n**Handoff:** ready (1)\n' > docs/plans/5-handoff.md
trap 'echo "lead 1 ended"; exit 0' TERM
sleep 120 & wait
STUB
        cat > "$stub/tmux" <<STUB
#!/bin/bash
echo "tmux \$*" >> "$stub/tmux.log"
case "\$1" in
  display-message) echo '\$1' ;;
  new-window) [ "$mode" = fail ] && exit 1; echo '@2' ;;
esac
exit 0
STUB
        chmod +x "$stub/claude" "$stub/tmux"
        printf '# Plan 5: handoff\n\n**Status:** STARTED\n\n## Crew\n\n**Handoff:** online (0)\n' > "$TMPDIR/docs/plans/5-handoff.md"
        run="cd '$TMPDIR' && PATH='$stub':\$PATH TMUX=/tmp/fake,1,0 TMUX_PANE=%1 SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec CREW_HANDOFF_TOKENS=0 CREW_HANDOFF_POLL=0.3 CREW_HANDOFF_GRACE=1 CREW_HANDOFF_MIN=0 CREW_HANDOFF_ONLINE=1 bash docs/sprintbias/scripts/crew.sh orcha plan:5"
        if script -qc true /dev/null >/dev/null 2>&1; then
            ov="$(script -qc "$run" /dev/null </dev/null 2>&1 | tr -d '\r')"
        else
            ov="$(script -q /dev/null bash -c "$run" </dev/null 2>&1 | tr -d '\r')"
        fi
        tl="$(cat "$stub/tmux.log" 2>/dev/null)"
        assert_contains "$mode: the outgoing orcha is ended" "$ov" "lead 1 ended"
        assert_contains "$mode: this terminal restarts the orcha" "$ov" "Handoff 1: starting a fresh orcha"
        assert_contains "$mode: the fresh orcha runs" "$ov" "stub lead 2"
        assert_not_contains "$mode: no handed-off claim" "$ov" "Handed off:"
        if [ "$mode" = silent ]; then
            assert_contains "silent: the dead successor's window is closed" "$tl" "kill-window -t @2"
            assert_contains "silent: this window gets its name back" "$tl" "rename-window -t %1 orcha"
        else
            assert_not_contains "fail: the window keeps its name" "$tl" "orcha-outgoing"
        fi
    done
    rm -rf "$stub" "$TMPDIR/docs/plans/5-handoff.md"
else
    echo "  SKIP: script or pgrep not installed"
fi

echo "Test 6f4: a bad poll setting never fires a handoff"
out="$(cd "$TMPDIR" && source docs/sprintbias/lib.sh && eval "$(sed -n '/^crew_secs() {/,/^}/p' docs/sprintbias/scripts/crew.sh)" && \
    printf '%s %s %s %s %s' "$(crew_secs abc 5)" "$(crew_secs 0 5)" "$(crew_secs 0.3 5)" "$(crew_secs 1.5 1800 int)" "$(crew_secs 600 1800 int)")"
assert_contains "abc, 0, a fraction where whole seconds are due fall back; good values stay" "$out" "5 5 0.3 1800 600"

echo "Test 6g: a context watcher tells a session to hand off past CREW_HANDOFF_TOKENS"
# A stub claude registers itself as the live session "dill" in a fake config
# dir, writes a transcript carrying STUB_TOKENS of context, waits for the
# watcher's note, then plays its hook as the main session and as a subagent.
if command -v script >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    stub="$TMPDIR/stub"; cfg="$TMPDIR/claude-cfg"; mkdir -p "$stub" "$cfg"
    cat > "$stub/claude" <<'STUB'
#!/bin/bash
printf '%s\n' "$@" > "$STUB_ARGS"
mkdir -p "$CLAUDE_CONFIG_DIR/sessions"
slug=$(printf '%s' "$PWD" | sed 's/[^A-Za-z0-9]/-/g'); mkdir -p "$CLAUDE_CONFIG_DIR/projects/$slug"
printf '{"pid": %s, "sessionId": "s%s", "cwd": "%s", "name": "dill", "startedAt": %s}\n' $$ $$ "$PWD" "${STUB_STARTED:-1}" > "$CLAUDE_CONFIG_DIR/sessions/$$.json"
printf '{"type":"summary"}\n{"type":"assistant","message":{"model":"m","usage":{"input_tokens":%s,"cache_read_input_tokens":0}}}\n' "$STUB_TOKENS" \
    > "$CLAUDE_CONFIG_DIR/projects/$slug/s$$.jsonl"
if [ -n "${STUB_SUB_TOKENS:-}" ]; then
    mkdir -p "$CLAUDE_CONFIG_DIR/projects/$slug/s$$/subagents"
    printf '{"type":"user","isSidechain":true}\n{"type":"assistant","isSidechain":true,"message":{"model":"m","usage":{"input_tokens":%s}}}\n' "$STUB_SUB_TOKENS" \
        > "$CLAUDE_CONFIG_DIR/projects/$slug/s$$/subagents/agent-a1.jsonl"
fi
cmd=$(python3 -c 'import json,sys;a=sys.argv[1:];print(json.loads(a[a.index("--settings")+1])["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "$@" 2>/dev/null)
[ -n "$cmd" ] || { echo "no hook"; exit 0; }
f=$(python3 -c 'import shlex,sys;print(shlex.split(sys.argv[1])[3])' "$cmd")
echo "flag path: $f"
for i in $(seq 1 "$STUB_WAIT"); do { [ -f "$f" ] || [ -f "$f.sub/a1" ]; } && break; sleep 0.25; done
[ -f "$f" ] && echo "flag: $(cat "$f")" || echo "no flag"
[ -f "$f.sub/a1" ] && echo "sub flag: $(cat "$f.sub/a1")"
sleep "${STUB_LINGER:-0}"
echo "sub hook: [$(echo '{"hook_event_name":"PostToolUse","agent_id":"a1"}' | sh -c "$cmd")]"
echo "main hook: [$(echo '{"hook_event_name":"PostToolUse"}' | sh -c "$cmd")]"
echo "again hook: [$(echo '{"hook_event_name":"PostToolUse"}' | sh -c "$cmd")]"
STUB
    chmod +x "$stub/claude"
    ptyrun() {
        local run="cd '$TMPDIR' && PATH='$stub':${PTY_PATH:-\$PATH} CLAUDE_CONFIG_DIR='$cfg' STUB_ARGS='$stub/args' $1 SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec CREW_CONTEXT_POLL=1 bash docs/sprintbias/scripts/crew.sh dill 7"
        if script -qc true /dev/null >/dev/null 2>&1; then
            script -qc "$run" /dev/null </dev/null 2>&1 | tr -d '\r'
        else
            script -q /dev/null bash -c "$run" </dev/null 2>&1 | tr -d '\r'
        fi
    }
    above="$(ptyrun "STUB_TOKENS=150000 STUB_WAIT=40 CREW_HANDOFF_TOKENS=120000")"
    assert_contains "Past the mark the watcher writes the note" "$above" "flag: Crew context handoff: this session carries 150000 tokens"
    assert_contains "The note names the mark" "$above" "past the handoff mark of 120000"
    assert_contains "A member's note says hand off and restart" "$above" "then tell the person in one line to run ./sprint.sh crew dill"
    assert_contains "A subagent's hook event gets nothing" "$above" "sub hook: []"
    assert_contains "The main session's hook delivers the note" "$above" '"additionalContext": "Crew context handoff'
    assert_contains "The note is delivered once" "$above" "again hook: []"
    assert_contains "Rules name the counted trigger" "$(cat "$stub/args")" "when crew tells you (a note in your context, or the file docs/tmp/crew-dill-"
    assert_contains "Counted rules keep the half-window backstop" "$(cat "$stub/args")" "or about half your context window is used, whichever comes first"
    assert_contains "The flag is keyed on the crew.sh pid" \
        "$(grep -oE 'flag path: .*/docs/tmp/crew-dill-[0-9]+-handoff' <<<"$above" | head -1)" "flag path:"
    assert_not_contains "The note is cleared when the session ends" "$(ls -A "$TMPDIR/docs/tmp")" "crew-dill-"
    rm -rf "$cfg"; mkdir -p "$cfg"
    echo "Test 6g2: a subagent past the mark gets its own note through the same hook"
    sub="$(ptyrun "STUB_TOKENS=5000 STUB_SUB_TOKENS=150000 STUB_WAIT=40 CREW_HANDOFF_TOKENS=120000")"
    assert_contains "The watcher reads the subagent's transcript" "$sub" "sub flag: Crew context handoff: this note comes from crew"
    assert_contains "The subagent note names its count" "$sub" "You are a subagent carrying 150000 tokens of context"
    assert_contains "The subagent note says return a handoff" "$sub" "Then return Handoff: #<task id>, and the orcha starts a fresh subagent on it."
    assert_contains "The subagent's hook event delivers its note" "$sub" 'sub hook: [{"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": "Crew context handoff: this note comes from crew'
    assert_contains "The main session below the mark gets nothing" "$sub" "main hook: []"
    assert_contains "The main session below the mark has no flag" "$sub" "no flag"
    assert_not_contains "Subagent notes are cleared when the session ends" "$(ls -A "$TMPDIR/docs/tmp")" "crew-dill-"
    rm -rf "$cfg"; mkdir -p "$cfg"
    below="$(ptyrun "STUB_TOKENS=5000 STUB_WAIT=12 CREW_HANDOFF_TOKENS=120000")"
    assert_contains "Below the mark the watcher writes nothing" "$below" "no flag"
    rm -rf "$cfg"; mkdir -p "$cfg"
    printf 'CREW_HANDOFF_TOKENS=4000\n' > "$TMPDIR/docs/sprintbias/config.local"
    cfgrun="$(ptyrun "STUB_TOKENS=5000 STUB_WAIT=40")"
    assert_contains "The mark comes from config" "$cfgrun" "past the handoff mark of 4000"
    rm -f "$TMPDIR/docs/sprintbias/config.local"
    echo "Test 6g3: unset, the orcha and each subagent share the window mark from one helper"
    rm -rf "$cfg"; mkdir -p "$cfg"
    win="$(ptyrun "STUB_TOKENS=150000 STUB_WAIT=40 CREW_HANDOFF_TOKENS= SPRINTBIAS_MODEL_CREW=sonnet")"
    assert_contains "A 200k model: the session's mark is half its window" "$win" "past the handoff mark of 100000 (half the 200000-token context window of sonnet)"
    rm -rf "$cfg"; mkdir -p "$cfg"
    win="$(ptyrun "STUB_TOKENS=5000 STUB_SUB_TOKENS=150000 STUB_WAIT=40 CREW_HANDOFF_TOKENS= SPRINTBIAS_MODEL_CREW=sonnet")"
    assert_contains "A subagent reads the same mark" "$win" "You are a subagent carrying 150000 tokens of context, past the handoff mark of 100000 (half the 200000-token context window of sonnet)"
    rm -rf "$cfg"; mkdir -p "$cfg"
    win="$(ptyrun "STUB_TOKENS=150000 STUB_SUB_TOKENS=150000 STUB_WAIT=12 CREW_HANDOFF_TOKENS=")"
    assert_contains "The opus default (1M): 150000 is below its 500000 mark" "$win" "no flag"
    assert_not_contains "The opus default (1M): no subagent note below 500000" "$win" "sub flag:"
    if grep -q 'sprintbias_handoff_mark "\$model"' "$SCRIPT_UNDER_TEST" && ! grep -q 'sprintbias_cfg CREW_HANDOFF_TOKENS' "$SCRIPT_UNDER_TEST"; then
        echo "  PASS: crew reads its mark only through sprintbias_handoff_mark"; PASS=$((PASS + 1))
    else
        echo "  FAIL: crew reads its mark only through sprintbias_handoff_mark"; FAIL=$((FAIL + 1))
    fi
    echo "Test 6h: two terminals running one member each count their own session"
    # B starts later (the newest session) and is past the mark; A is below it
    # and lives through B. A watcher that read the newest session by name would
    # hand A's flag B's count.
    rm -rf "$cfg"; mkdir -p "$cfg"
    ptyrun "STUB_TOKENS=5000 STUB_WAIT=24 STUB_STARTED=1 CREW_HANDOFF_TOKENS=120000" > "$TMPDIR/pty-a" &
    pa=$!
    ptyrun "STUB_TOKENS=150000 STUB_WAIT=40 STUB_LINGER=5 STUB_STARTED=2 CREW_HANDOFF_TOKENS=120000" > "$TMPDIR/pty-b" &
    pb=$!
    wait "$pa" "$pb" || true
    ra="$(cat "$TMPDIR/pty-a")"; rb="$(cat "$TMPDIR/pty-b")"
    fa="$(grep -oE 'crew-dill-[0-9]+-handoff' <<<"$ra" | head -1)"
    fb="$(grep -oE 'crew-dill-[0-9]+-handoff' <<<"$rb" | head -1)"
    assert_contains "Each session has a flag path" "[$fa][$fb]" "-handoff][crew-dill-"
    if [ -n "$fa" ] && [ "$fa" != "$fb" ]; then
        echo "  PASS: The two flags differ"; PASS=$((PASS + 1))
    else
        echo "  FAIL: The two flags differ ($fa vs $fb)"; FAIL=$((FAIL + 1))
    fi
    assert_contains "The session past the mark gets its note" "$rb" "flag: Crew context handoff: this session carries 150000 tokens"
    assert_contains "The session below the mark reads its own count, not the newest's" "$ra" "no flag"
    assert_not_contains "Both flags are cleared when their sessions end" "$(ls -A "$TMPDIR/docs/tmp")" "crew-dill-"
    rm -f "$TMPDIR/pty-a" "$TMPDIR/pty-b"
    echo "Test 6i: without agents.py or python3, crew starts with the self-estimate"
    mv "$TMPDIR/docs/sprintbias/scripts/agents.py" "$TMPDIR/agents.py.off"
    noagents="$(ptyrun "STUB_TOKENS=150000 STUB_WAIT=4")"
    mv "$TMPDIR/agents.py.off" "$TMPDIR/docs/sprintbias/scripts/agents.py"
    assert_contains "No agents.py: the session still starts, with no hook" "$noagents" "no hook"
    assert_contains "No agents.py: the rules use the self-estimate" "$(cat "$stub/args")" "when about half your context window is used (half still free)"
    assert_contains "A launched member session keeps what lasts in files, not memory" "$(cat "$stub/args")" "never only in a message or your memory notes"
    nopy="$TMPDIR/nopy"; mkdir -p "$nopy"
    _oldifs="$IFS"; IFS=:
    for d in $PATH; do
        for x in "$d"/*; do
            n="${x##*/}"
            case "$n" in python3*|python) continue ;; esac
            [ -x "$x" ] && [ ! -e "$nopy/$n" ] && ln -s "$x" "$nopy/$n" 2>/dev/null
        done
    done
    IFS="$_oldifs"
    rm -f "$stub/args"
    nopyrun="$(PTY_PATH="$nopy" ptyrun "STUB_TOKENS=150000 STUB_WAIT=4")"
    assert_contains "No python3: the session still starts" "$nopyrun" "no hook"
    assert_contains "No python3: the rules use the self-estimate" "$(cat "$stub/args" 2>/dev/null)" "when about half your context window is used (half still free)"
    assert_not_contains "No python3: no hook settings are passed" "$(cat "$stub/args" 2>/dev/null)" "--settings"
    rm -rf "$nopy"
    grokrun="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh dill 7 2>&1)"
    assert_contains "Grok has no count: the self-estimate stays" "$grokrun" "when about half your context window is used"
    assert_contains "A Grok member keeps what lasts in files, not memory" "$grokrun" "never only in a message or your memory notes"
    rm -rf "$stub" "$cfg"
else
    echo "  SKIP: script or python3 not installed"
fi

echo "Test 6j: the handoff mark is checked and the watchers end with crew.sh"
fns="$(awk '/^(watch_context|watch_handoff|handoff_line|handoff_ready)\(\) \{/{g=1} g{print} g&&/^\}/{g=0}' "$SCRIPT_UNDER_TEST")"
lims="$(/bin/bash -c 'source "$1"
for v in 0 000 abc -5 99999999999999999999 0120000; do printf "%s=%s " "$v" "$(sprintbias_handoff_limit "$v")"; done' _ "$SPRINTBIAS_SRC/lib.sh")"
assert_contains "Mark 0 is off; junk is unset; huge is capped" "$lims" "0=0 000=0 abc= -5= 99999999999999999999=999999999 0120000=120000 "
# Config as people write it: an inline comment, CRLF, quotes, spaces.
lims="$(/bin/bash -c 'source "$1"
for v in "0 # off" "50000  # half" $'"'"'80000\r'"'"' "\"90000\"" " 70000 "; do printf "[%s] " "$(sprintbias_handoff_limit "$v")"; done' _ "$SPRINTBIAS_SRC/lib.sh")"
assert_contains "Mark read through a comment, CRLF, quotes and spaces" "$lims" "[0] [50000] [80000] [90000] [70000] "
w="$TMPDIR/watch"; mkdir -p "$w/scripts"
printf 'open(%s, "a").write("poll\\n")\nprint(3000)\n' "'$w/polls'" > "$w/scripts/agents.py"
SCRIPTS_DIR="$w/scripts" CREW_CONTEXT_POLL=0.2 /bin/bash -c "$fns"'
watch_context dill "$1/flag" 0 no $$' _ "$w" & wp=$!
sleep 1; kill "$wp" 2>/dev/null || true; wait "$wp" 2>/dev/null || true
if [ -f "$w/flag" ] || [ -f "$w/polls" ]; then
    echo "  FAIL: Mark 0 never polls or writes a note"; FAIL=$((FAIL + 1))
else
    echo "  PASS: Mark 0 never polls or writes a note"; PASS=$((PASS + 1))
fi
# A stand-in crew.sh killed with -9 (no trap runs): each watcher sees it gone.
printf '# Plan 9: w\n\n## Crew\n\n**Handoff:** online\n' > "$w/plan.md"
SCRIPTS_DIR="$w/scripts" CREW_CONTEXT_POLL=0.2 /bin/bash -c "$fns"'
watch_context dill "$1/flag" 100000 no $$ </dev/null >/dev/null 2>&1 & echo $! > "$1/wc"
watch_handoff "$1/plan.md" "**Handoff:** online" $$ </dev/null >/dev/null 2>&1 & echo $! > "$1/wh"
wait' _ "$w" & fake=$!
sleep 1; kill -9 "$fake" 2>/dev/null || true; wait "$fake" 2>/dev/null || true; sleep 6
for which in wc wh; do
    wpid="$(cat "$w/$which" 2>/dev/null || echo 0)"
    if kill -0 "$wpid" 2>/dev/null; then
        echo "  FAIL: watcher $which ends with a killed crew.sh"; FAIL=$((FAIL + 1)); kill "$wpid" 2>/dev/null || true
    else
        echo "  PASS: watcher $which ends with a killed crew.sh"; PASS=$((PASS + 1))
    fi
done
rm -rf "$w"
# The real crew.sh under a terminal: Ctrl-C or TERM ends its watchers with it.
if command -v script >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 && command -v pgrep >/dev/null 2>&1; then
    stub="$TMPDIR/stub"; mkdir -p "$stub"
    cat > "$stub/claude" <<'STUB'
#!/bin/bash
echo $$ > "$STUB_DIR/cli"; echo $PPID > "$STUB_DIR/crew"; pgrep -P $PPID | grep -v "^$$\$" > "$STUB_DIR/watchers"
sleep 60 & wait
STUB
    chmod +x "$stub/claude"
    printf '# Plan 6: sig\n\n**Status:** STARTED\n\n## Member tasks\n' > "$TMPDIR/docs/plans/6-sig.md"
    for sig in INT TERM; do
        rm -f "$stub/crew" "$stub/watchers"
        run="cd '$TMPDIR' && PATH='$stub':\$PATH STUB_DIR='$stub' CLAUDE_CONFIG_DIR='$stub/cfg' SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec bash docs/sprintbias/scripts/crew.sh orcha plan:6"
        # A & job starts with SIGINT ignored; dfl restores it, as a terminal has it.
        dfl='import os,signal,sys; signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(sys.argv[1], sys.argv[1:])'
        if script -qc true /dev/null >/dev/null 2>&1; then
            python3 -c "$dfl" script -qc "$run" /dev/null </dev/null >/dev/null 2>&1 & sp=$!
        else
            python3 -c "$dfl" script -q /dev/null bash -c "$run" </dev/null >/dev/null 2>&1 & sp=$!
        fi
        for _ in $(seq 1 40); do [ -s "$stub/watchers" ] && break; sleep 0.25; done
        cpid="$(cat "$stub/crew" 2>/dev/null || echo 0)"; cli="$(cat "$stub/cli" 2>/dev/null || echo 0)"
        wl="$(cat "$stub/watchers" 2>/dev/null || true)"
        # Ctrl-C reaches crew.sh and the CLI alike; a kill reaches crew.sh,
        # which acts once the CLI it waits on ends.
        kill -"$sig" "$cpid" "$cli" 2>/dev/null || true
        sleep 2
        left=""; for p in $wl; do kill -0 "$p" 2>/dev/null && left="$left $p"; done
        assert_contains "crew.sh started two watchers ($sig)" "n=$(printf '%s\n' $wl | grep -c .)" "n=2"
        assert_contains "$sig on crew.sh ends both watchers" "[${left}]" "[]"
        pkill -P "$cpid" 2>/dev/null || true; pkill -P "$cli" 2>/dev/null || true
        kill "$sp" 2>/dev/null || true; wait "$sp" 2>/dev/null || true
    done
    assert_not_contains "The flag is cleared after a signal" "$(ls -A "$TMPDIR/docs/tmp" 2>/dev/null)" "crew-orcha-"
    rm -rf "$stub" "$TMPDIR/docs/plans/6-sig.md"
else
    echo "  SKIP: script, python3 or pgrep not installed"
fi

echo "Test 7: unknown member, task and plan fail"
assert_fails "Unknown member" nobody
assert_fails "Unknown task" dill 999
assert_fails "Unknown plan" orcha plan:99
out="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; SCRIPTS_DIR=docs/sprintbias/scripts; '"$(awk '/^cmd_start\(\) \{/{g=1} g{print} g&&/^\}/{g=0}' "$SCRIPT_UNDER_TEST")"'
printf "# Plan 12: p\n" > docs/plans/12-p.md; CREW_DIR=docs/crew; member_file() { printf "%s/%s.md" docs/crew "$1"; }
is_orcha() { return 1; }; cmd_start dill 12' 2>&1 || true)"
assert_contains "A bare number with no task but a plan names plan:N" "$out" "No task 12. Did you mean: ./sprint.sh crew dill plan:12?"
rm -f "$TMPDIR/docs/plans/12-p.md"

echo "Test 8: no doc, template or prompt tells the orcha to raise decisions to the human"
hits="$(grep -rn "Raises decisions\|Escalate" "$SPRINTBIAS_SRC" "$DOCS_SRC/crew" "$DOCS_SRC/../DOCUMENTATION.md" 2>/dev/null || true)"
assert_contains "grep for Escalate / Raises decisions is empty" "[${hits}]" "[]"

echo "Test 9: breaker edges — role text, argument forms, plans without a status line"
out="$(crew add winbox 'Builds C:\new\tools on \\server')"
assert_contains "Backslashes in a role stay literal" "$(cat "$TMPDIR/docs/crew/winbox.md")" '**Role**: Builds C:\new\tools on \\server'
crew add plainrole Finds and fixes bugs >/dev/null
assert_contains "An unquoted role keeps every word" "$(cat "$TMPDIR/docs/crew/plainrole.md")" "**Role**: Finds and fixes bugs"
crew add --orcha flagfirst "Routes work" >/dev/null
assert_contains "--orcha before the name still makes an orcha" "$(cat "$TMPDIR/docs/crew/flagfirst.md")" "**Orcha**: yes"
assert_fails "A mistyped flag fails instead of adding a plain member" add typo "Routes work" --orca
assert_not_contains "The mistyped flag wrote no file" "$(ls "$TMPDIR/docs/crew")" "typo.md"
assert_contains "An uppercase name points at the lowercase one" "$(crew Dill || true)" "Crew names are lowercase: ./sprint.sh crew dill"
printf '# Task 77: Edge\n\n**Crew**: none\n' > "$TMPDIR/docs/tasks/next/77-edge.md"
assert_contains "#77 (as boards write it) targets task 77" "$(crew dill '#77')" "Your work is task 77"
assert_contains "077 targets task 77" "$(crew dill 077)" "Your work is task 77"
assert_fails "Two targets fail instead of dropping one" dill 77 78
printf '# Plan 13: nostatus\n\n## Goal\nx\n' > "$TMPDIR/docs/plans/13-nostatus.md"
printf '# Plan 14: altstatus\n\n**Status**: STARTED\n' > "$TMPDIR/docs/plans/14-altstatus.md"
out="$(crew flagfirst plan:14)"
assert_contains "A plan with **Status**: gets the Crew field" "$(cat "$TMPDIR/docs/plans/14-altstatus.md")" "**Crew**: flagfirst"
if out="$(crew flagfirst plan:13)"; then
    echo "  PASS: A plan with no status line still starts the orcha"; PASS=$((PASS + 1))
else
    echo "  FAIL: A plan with no status line still starts the orcha (exit non-zero: $out)"; FAIL=$((FAIL + 1))
fi
assert_contains "It gets the Crew field under its title" "$(sed -n 3p "$TMPDIR/docs/plans/13-nostatus.md")" "**Crew**: flagfirst"
assert_contains "The orcha's earlier plan is released" "$(cat "$TMPDIR/docs/plans/14-altstatus.md")" "**Crew**: none"
out="$(crew flagfirst plan:13)"
assert_contains "Starting again keeps one Crew line" "$(grep -c '^\*\*Crew\*\*:' "$TMPDIR/docs/plans/13-nostatus.md")" "1"
sed -i.bak 's/^\*\*Crew\*\*: flagfirst/**Crew**: Flagfirst/' "$TMPDIR/docs/plans/13-nostatus.md"
assert_not_contains "A hand-capitalized Crew is the same orcha" "$(crew flagfirst plan:13)" "Plan was orchestrated by"
rm -f "$TMPDIR"/docs/plans/1[34]-*.md* "$TMPDIR/docs/tasks/next/77-edge.md" "$TMPDIR"/docs/crew/{winbox,plainrole,flagfirst}.md

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
