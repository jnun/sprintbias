#!/usr/bin/env bash
# Test: crew.sh
# Covers crew add, list (with held tasks), name checks, and the prompt a
# member and the lead start with (emit mode, so no AI CLI runs).
# Also covers crew up plan:N (tmux and the AI CLI are stubs; no session
# starts): the lead first, then each member the plan's Active: line names,
# re-runs that leave running windows alone, the fallback without tmux or inside
# an AI session (the lead runs here), and the error cases.
# (#787) A lead hands off in place (plain terminal and tmux) and crew stays
# under its size caps. (#786) The lead routes power tasks at start and starts work plan:N for the
# rest; a member takes its routed tasks once their Depends on land; the plan's
# last landing, from a member or from work, names ship plan:N; guides/crew.md
# ## How the lead works matches.

set -euo pipefail
# A run's mode (a --fast session, or a --fast work run proving this task)
# must not reach the stubs this file drives; each case sets its own.
unset SPRINTBIAS_FAST

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/crew.sh"
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
DOCS_SRC="$(cd "$(dirname "$0")/.." && pwd)"
# A test run inside tmux must not reach the cases that run without it; 6f sets it.
unset TMUX TMUX_PANE
source "$DOCS_SRC/tests/lib-pty.sh"

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    mkdir -p "$TMPDIR/docs/sprintbias/scripts" "$TMPDIR/docs/crew" "$TMPDIR/docs/plans"
    for s in backlog next doing review "done"; do mkdir -p "$TMPDIR/docs/tasks/$s"; done

    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/crew.sh"
    cp "$(dirname "$SCRIPT_UNDER_TEST")/handoff.py" "$TMPDIR/docs/sprintbias/scripts/handoff.py"
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
    mkdir -p "$TMPDIR/docs/sprintbias/ai"
    cp "$SPRINTBIAS_SRC/ai/crew-setup.md" "$TMPDIR/docs/sprintbias/ai/crew-setup.md"
    cp "$DOCS_SRC/crew/.TEMPLATE-crew.md" "$TMPDIR/docs/crew/.TEMPLATE-crew.md"
    printf 'TASK_ID=0\n' > "$TMPDIR/docs/sprintbias.state"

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
assert_contains "Empty list hints at crew add" "$out" "crew add lead"
assert_contains "Empty list ends with a Next line" "$out" "Next: ./sprint.sh crew setup"
assert_contains "Empty list says setup builds the crew" "$out" "builds the crew"
assert_not_contains "Empty list drops the propose wording" "$out" "proposes a crew"
out="$(crew setup extra || true)"
assert_contains "Usage says setup builds the crew" "$out" "AI builds the crew from the project"
assert_not_contains "Usage drops the guided-build wording" "$out" "guided build"
assert_not_contains "Template hint drops the propose wording" "$(cat "$TMPDIR/docs/crew/.TEMPLATE-crew.md")" "proposes one"

echo "Test 2: add writes name, role and lead flag"
out="$(crew add lead "Keeps everyone rowing & routes tasks / plans" --lead)"
assert_contains "add ends with the start command" "$out" "Next: ./sprint.sh crew lead plan:N"
out="$(crew add dill "Finds and fixes bugs")"
assert_contains "member add ends with the start command" "$out" "Next: ./sprint.sh crew dill"
f="$TMPDIR/docs/crew/lead.md"
assert_contains "Title uses the display name" "$(cat "$f")" "# Crew: Lead"
assert_contains "Role keeps & and / literally" "$(cat "$f")" "**Role**: Keeps everyone rowing & routes tasks / plans"
assert_contains "Lead flag set" "$(cat "$f")" "**Lead**: yes"
assert_contains "Member flag" "$(cat "$TMPDIR/docs/crew/dill.md")" "**Lead**: no"

echo "Test 2a: the old orcha forms still read as the lead for one release (aliases)"
crew add olda "Old style" --orcha >/dev/null
assert_contains "--orcha writes the lead flag" "$(cat "$TMPDIR/docs/crew/olda.md")" "**Lead**: yes"
assert_contains "--orcha fills the lead Job" "$(cat "$TMPDIR/docs/crew/olda.md")" "Keeps the crew rowing in time"
assert_not_contains "--orcha writes no Orcha field" "$(cat "$TMPDIR/docs/crew/olda.md")" "**Orcha**"
reads_lead() { (cd "$TMPDIR" && source docs/sprintbias/lib.sh && sprintbias_is_lead "docs/crew/$1.md") && echo yes || echo no; }
[ "$(reads_lead lead)" = yes ] && { echo "  PASS: A --lead member reads as lead (sprintbias_is_lead)"; PASS=$((PASS + 1)); } \
  || { echo "  FAIL: A --lead member reads as lead (sprintbias_is_lead)"; FAIL=$((FAIL + 1)); }
[ "$(reads_lead olda)" = yes ] && { echo "  PASS: An --orcha member reads as lead (sprintbias_is_lead)"; PASS=$((PASS + 1)); } \
  || { echo "  FAIL: An --orcha member reads as lead (sprintbias_is_lead)"; FAIL=$((FAIL + 1)); }
[ "$(reads_lead dill)" = no ] && { echo "  PASS: A plain member is not the lead"; PASS=$((PASS + 1)); } \
  || { echo "  FAIL: A plain member is not the lead"; FAIL=$((FAIL + 1)); }
printf '# Crew: Oldb\n\n**Role**: Old file\n**Orcha**: yes\n' > "$TMPDIR/docs/crew/oldb.md"
assert_contains "An **Orcha**: yes file lists as the lead" "$(crew | grep oldb)" "(lead)"
printf '# Plan 4: Alias\n\n**Status:** STARTED\n' > "$TMPDIR/docs/plans/4-alias.md"
assert_contains "An **Orcha**: yes file starts as the lead" "$(crew oldb plan:4)" "You are this crew's lead"
oldt="$(mktemp)"; sed 's/sb:lead/sb:orcha/g; s/^\*\*Lead\*\*:/**Orcha**:/' "$TMPDIR/docs/crew/.TEMPLATE-crew.md" > "$oldt"
cp "$TMPDIR/docs/crew/.TEMPLATE-crew.md" "$oldt.keep"; cp "$oldt" "$TMPDIR/docs/crew/.TEMPLATE-crew.md"
crew add oldc "Old template" --lead >/dev/null
cp "$oldt.keep" "$TMPDIR/docs/crew/.TEMPLATE-crew.md"; rm -f "$oldt" "$oldt.keep"
assert_contains "An older template (sb:orcha) still fills the lead" "$(cat "$TMPDIR/docs/crew/oldc.md")" "Keeps the crew rowing in time"
assert_contains "An older template writes the new field" "$(cat "$TMPDIR/docs/crew/oldc.md")" "**Lead**: yes"
assert_not_contains "An older template leaves no markers" "$(cat "$TMPDIR/docs/crew/oldc.md")" "sb:orcha"
rm -f "$TMPDIR"/docs/crew/old[abc].md "$TMPDIR/docs/plans/4-alias.md"

echo "Test 2b: the lead's file arrives filled in; a member's keeps its prompts"
lf="$(cat "$TMPDIR/docs/crew/lead.md")"; mf="$(cat "$TMPDIR/docs/crew/dill.md")"
assert_contains "Lead Job filled" "$lf" "Keeps the crew rowing in time"
assert_contains "Lead May touch filled" "$lf" "The plan file: its ## Crew board"
assert_contains "Lead widens the closest lane (Decided)" "$lf" "widen the May touch of the member whose"
assert_contains "Lead adds a member only for new work or a new power" "$lf" "lane is closest; add a member (./sprint.sh crew add) only for a new kind of"
assert_contains "Lead May touch is mode-aware (F9)" "$lf" "in fast mode (./sprint.sh config set FAST on), a task when a lane is idle"
assert_not_contains "Lead has no member prompts" "$lf" "One lane per member"
assert_not_contains "No section markers left (lead)" "$lf" "sb:lead"
assert_contains "Member Job prompt" "$mf" "One lane per member"
assert_contains "Member Reports filled" "$mf" "then tells the lead in one line: the task id and its proof"
assert_not_contains "Member has no lead text" "$mf" "Keeps the crew rowing in time"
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
assert_contains "Lead is marked" "$out" "lead"
assert_contains "Lead label" "$out" "(lead)"
assert_contains "List ends with a result line" "$out" "member(s); 1 open task(s) routed to them."
assert_contains "List ends with the next command" "$out" "Next: ./sprint.sh crew lead plan:N"
assert_contains "Held task listed" "$out" "doing/  7  Fix the upload"
assert_not_contains "Unrouted task not listed" "$out" "Something else"
assert_not_contains "A member holding a task shows no holds nothing" "$(crew_block dill "$out")" "holds nothing"
assert_contains "A lead with no plan and no tasks holds nothing" "$(crew_block lead "$out")" "holds nothing"
printf '# Crew: Idle\n\n**Role**: Waits\n**Lead**: no\n' > "$TMPDIR/docs/crew/idle.md"
assert_contains "A member with no tasks holds nothing" "$(crew_block idle "$(crew)")" "holds nothing"

echo "Test 4b: list shows each member running or not running"
# dill has a live Claude Code session here (this shell's pid); idle has a live
# crew up tmux window (a stub tmux); lead has neither.
reg="$TMPDIR/claude-home"; mkdir -p "$reg/sessions" "$TMPDIR/stubbin"
here="$(cd "$TMPDIR" && pwd -P)"
printf '{"pid":%s,"cwd":"%s","kind":"interactive","name":"dill","status":"busy"}\n' "$$" "$here" > "$reg/sessions/$$.json"
printf '#!/bin/sh\n[ "$1" = list-windows ] || exit 1\nprintf "0\\t%%s\\tidle\\n1\\t%%s\\torcha\\n0\\t/elsewhere\\torcha\\n" "%s" "%s"\n' "$here" "$here" > "$TMPDIR/stubbin/tmux"
chmod +x "$TMPDIR/stubbin/tmux"
live="$(cd "$TMPDIR" && PATH="$TMPDIR/stubbin:$PATH" CLAUDE_CONFIG_DIR="$reg" SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh 2>&1)"
assert_contains "A member with a live session here reads running" "$(crew_block dill "$live" | head -1)" "— running"
assert_contains "A member with a live crew up window reads running" "$(crew_block idle "$live" | head -1)" "— running"
assert_contains "A dead window or another folder's reads not running" "$(crew_block lead "$live" | head -1)" "— not running"
assert_contains "The held task still shows beside the state" "$(crew_block dill "$live")" "doing/  7  Fix the upload"
dead="$(cd "$TMPDIR" && PATH="$TMPDIR/stubbin:$PATH" CLAUDE_CONFIG_DIR="$TMPDIR/none" SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh 2>&1)"
assert_contains "No session record reads not running" "$(crew_block dill "$dead" | head -1)" "— not running"
rm -rf "$reg" "$TMPDIR/stubbin"
rm -f "$TMPDIR/docs/crew/idle.md"

echo "Test 5: a member starts with the crew rules and its target"
out="$(crew dill 7)"
assert_contains "Names the member" "$out" "You are dill"
assert_contains "Points at the member file" "$out" "docs/crew/dill.md"
assert_contains "Names the task" "$out" "Your work is task 7"
assert_contains "Claim rule" "$out" "set its **Crew** field to dill"
assert_not_contains "No lead rules for a member" "$out" "You are this crew's orchestrator"
assert_contains "Project map is read only if it exists" "$out" "then docs/project.md if it exists"
assert_contains "A member out of context mid-task writes state, not a landing" "$out" "otherwise write what the next worker needs under its ## Notes"
assert_contains "A member out of context names its restart command" "$out" "Then end: tell the person in one line to run ./sprint.sh crew dill 7."
assert_contains "A stuck member says what it needs" "$out" "when stuck, tell the lead and the owner what you need"
assert_contains "Standards loop: points at build.md" "$out" "every design call follows, improves or writes a written rule"
assert_contains "Standards loop: a pass improves the rule" "$out" "before you file the fix"
assert_contains "A member keeps what lasts in files, not memory" "$out" "never only in a message or your memory notes"

echo "Test 6: the lead gets lead rules on a plan"
printf '# Plan 3: Upload fixes\n\n**Status:** STARTED\n' > "$TMPDIR/docs/plans/3-upload-fixes.md"
out="$(crew lead plan:3)"
assert_contains "Lead rules" "$out" "You are this crew's lead"
assert_contains "The lead decides and records like every agent" "$out" "Decide and record like every agent, by the finishing rule above"
assert_contains "The lead asks only goal questions" "$out" "Ask the human only goal questions."
assert_contains "The lead gets the finishing rule" "$out" "Finish the work:"
assert_contains "Plan target" "$out" "Your work is plan 3"
out="$(crew dill plan:3)"
assert_contains "A member on a plan takes each task routed to it once its prerequisites land" "$out" "Take each task routed to you (**Crew**: dill) once its **Depends on** tasks are all in review/ or done/ (./sprint.sh plan check 3"
assert_contains "…with no word from the lead (#786)" "$out" "you need no word from the lead"
assert_contains "A member on a plan leaves unrouted tasks to work" "$out" "The plan's tasks with no **Crew** are work's: ./sprint.sh work plan:3 builds them."
assert_not_contains "A member waits for no routing message" "$out" "Until one arrives"
out="$(crew dill)"
assert_contains "A member with no target skips tasks still waiting" "$out" "whose **Depends on** tasks are all in review/ or done/"
assert_contains "A member with no target skips a routed task" "$out" "has no **Crew** yet"
assert_contains "The lead keeps what lasts in files, not memory" "$out" "never only in a message or your memory notes"

echo "Test 6a: a lead on a plan is assigned it and gets the parallel layout"
mkt() { printf '# Task %s: %s\n\n**Depends on**: %s\n**Crew**: none\n' "$1" "$2" "$3" > "$TMPDIR/docs/tasks/next/$1-t.md"; }
mkt 41 "API grace window" none; mkt 42 "iOS retry" none; mkt 43 "End-to-end test" "41, 42"
printf '# Plan 5: iOS logout race\n\n**Created**: 2026-10-08\n**Status:** DRAFT\n\n## Member tasks\n\n- #41 — a\n- #42 — b\n- #43 — c\n' > "$TMPDIR/docs/plans/5-ios-logout-race.md"
out="$(crew lead plan:5)"
assert_contains "Plan stamped with its lead" "$(cat "$TMPDIR/docs/plans/5-ios-logout-race.md")" "**Crew**: lead"
assert_contains "Plan block" "$out" "Plan 5 is assigned to you. Route its power tasks, then hand the rest to work:"
# Task 786: the lead routes only power tasks, all at once, then starts work plan:N.
assert_contains "The lead routes every power task at start, all at once" "$out" "At start, all at once: set **Crew** on every plan 5 task that needs a member's power"
assert_contains "…then starts work plan:N for the rest" "$out" "Then start work on the rest, in the background: SPRINTBIAS_MODE=exec ./sprint.sh work plan:5 </dev/null"
assert_contains "…which leaves routed tasks to their members" "$out" "leaves each routed task to its member"
assert_not_contains "The lead prompt names no subagent at all (#787)" "$out" "subagent"
assert_not_contains "No wave layout" "$out" "Wave 1"
assert_not_contains "No free-wave drain" "$out" "work --parallel plan:5"
assert_not_contains "No subagent runs" "$out" "Run the members yourself as subagents"
assert_not_contains "No coordination-path choice" "$out" "One coordination path per stretch"
assert_not_contains "Members in next/: started, an old DRAFT line ignored" "$out" "Run ./sprint.sh plan start 5 first"
mv "$TMPDIR"/docs/tasks/next/4[123]-t.md "$TMPDIR/docs/tasks/backlog/"
assert_contains "All members in backlog/: says plan start" "$(crew lead plan:5)" "Run ./sprint.sh plan start 5 first"
mv "$TMPDIR"/docs/tasks/backlog/4[123]-t.md "$TMPDIR/docs/tasks/next/"
echo "Test 6a2: the lead prompt carries the routing rules (plan 28)"
assert_contains "Built on landed work is marked" "$out" '"built on #N (in review)"'
assert_contains "Stuck member hands off what it needs" "$out" "hands what it needs to that lane's owner (or you)"
assert_not_contains "No loose 'blocked member' wording" "$out" "blocked member"
assert_contains "Plan close at review" "$out" "Plan close: when ./sprint.sh plan check 5 reads review, run the full suite once"
assert_contains "Fixes go to the right member" "$out" "Route each fix to the member who built the original"
assert_contains "One sign-off batch for the human" "$out" "ending in one sign-off: ./sprint.sh ship plan:5"
assert_contains "Plan close arranges the human test as a walkthrough" "$out" "arrange its ## Signoff (human) as one walkthrough: rewrite **Before you start.** with the real setup"
assert_contains "…steps in the order a person meets them" "$out" "in the order a person meets them, each setting up the next"
assert_contains "…keeping each check's text and tag" "$out" "keep each check's exact text and its #ID tag"
assert_contains "Lead never answers the approval" "$out" "That approval is the human's; never answer it"
assert_contains "Board holds task now and next" "$out" "name, task now, task next, state"
member="$(crew dill 41)"
assert_contains "Members report landings" "$member" "report the landing (task id and proof line) to the lead by message"
assert_contains "Board is the channel without messaging" "$member" "on the plan's ## Crew board when your CLI cannot message"
echo "Test 6a3: the lead runs an active set, routes unowned work to the closest lane, and feeds passes (plan 33)"
assert_contains "Board names the active set" "$out" "an Active: line naming only the members with a routed task"
assert_not_contains "Unowned work does not add a member by default" "$out" "gets an owner: add one with"
assert_contains "Lane rule: closest lane, widened" "$out" "A task no lane covers goes to the member whose lane is closest: widen that member's May touch"
assert_contains "Lane rule: a new member only for new work or a new power" "$out" "Add a member (./sprint.sh crew add <name> \"<role>\") only for a new kind of work or a new power"
assert_contains "Lane is defined in the prompt" "$out" "A lane is a kind of work"
assert_contains "Landings reach pass members" "$out" "A member whose Job is a pass over work in review (stress, security, UI and UX) gets each landing"
assert_contains "Members prove with the proof command" "$member" "prove the task with ./sprint.sh proof <id>"
assert_contains "Members share a runtime resource one run at a time" "$member" "serves one test run at a time"
assert_contains "Filed tasks carry their plan" "$out" "--from-plan <that plan's id>"
assert_not_contains "Parallel splitting is work's, not the lead's (#787)" "$out" "Split for parallel work"
# Task 570: the rule lives in test.md; the member prompt points at it.
assert_contains "Member prompt points at test.md" "$member" 'We test by `docs/sprintbias/guides/test.md`'
assert_contains "test.md: full suite at plan close" "$(cat "$SPRINTBIAS_SRC/guides/test.md")" "the full suite runs at plan close"
assert_contains "Lead keeps its state in ## Crew" "$out" "## Crew is your whole state, so a fresh lead catches up from it alone"
assert_not_contains "Lead state is not in docs/tmp" "$out" "docs/tmp/plan-5-progress.md"
assert_contains "Progress names who built what" "$out" "the member or work run that built it"
assert_contains "Fresh lead reads ## Crew first" "$out" "read it first, its ### Lead notes included (### Orcha notes on an older board), and resume from Next"
assert_contains "Lead hands off at half its context (no count here)" "$out" "Hand off when about half your context window is used (half still free)"
assert_contains "Terminal member restarts fresh at half" "$member" "Land the task if it is done; otherwise write what the next worker needs under its ## Notes"
assert_contains "Lead writes a brain dump" "$out" "rewrite ### Lead notes (the last part of ## Crew)"
assert_contains "Brain dump keeps what the next lead needs" "$out" "Keep each line the next lead still needs; drop what the files now show"
assert_contains "Lead tells the crew a new lead is coming" "$out" "a new lead is coming online"
assert_not_contains "The board carries no Handoff: line (#787)" "$out" "**Handoff:**"
assert_contains "Lead names the restart command" "$out" "End: tell the person in one line to run ./sprint.sh crew lead plan:5. The fresh lead starts in this terminal or tmux window and resumes from ## Crew."
assert_not_contains "No read-back between two leads (#787)" "$out" "read-back"
assert_contains "A new lead takes over from the board" "$out" "Starting on a plan whose ## Crew board is filled in, you take over from the last lead"
assert_contains "…and starts work plan:N unless one runs" "$out" "start work plan:5 as above unless one already runs"
assert_contains "A running work plan:N run carries on through a handoff" "$out" "A running work plan:5 run carries on by itself."
assert_not_contains "Lead planning uses Touching only (F22)" "$out" "or References, before a task has one"
echo "Test 6a4: the trimmed lead prompt states each lead duty once"
for duty in \
    "Hold the central idea of how the plan gets solved" \
    "re-read the file right before each edit" \
    "Route a task by setting its **Crew** field" \
    "an Active: line naming only the members with a routed task" \
    "At start, all at once: set **Crew** on every plan 5 task" \
    "./sprint.sh work plan:5 </dev/null" \
    "a step only one member may run (a migration, a deploy) sends the task to that member" \
    "A task no lane covers goes to the member whose lane is closest" \
    "Decide and record like every agent" \
    "gets each landing in its lanes before plan close" \
    "## Crew is your whole state" \
    "Stay light and hand off early" \
    "Brain dump" \
    "Tell each member in its own terminal that a new lead is coming online" \
    "End: tell the person in one line to run ./sprint.sh crew lead plan:5" \
    "you take over from the last lead" \
    "Leave product code to the members" \
    "Plan close: when ./sprint.sh plan check 5 reads review" \
    "then the crew's calls (each - Decided: line" \
    "built on #N (in review)" \
    "A stuck member (waiting on an answer, a resource or another lane) hands what it needs" \
    "The plan's human test (**Owner**: human, in review/) is the person's" \
    "A task you file while working a plan carries it" \
    "Finish the work:" \
    "Standards:"; do
    assert_contains "Lead duty: $duty" "$out" "$duty"
done
n="$(grep -c "ship plan:5 </dev/null runs it" <<<"$out" || true)"
assert_contains "Plan close is stated once" "count=$n" "count=1"
assert_not_contains "No session is sent to DOCUMENTATION.md for the rules" "$out" "Crew section of DOCUMENTATION.md"
assert_not_contains "A steady lead gets no builder rules" "$out" "Test loop:"
assert_not_contains "A steady lead gets no claim rule" "$out" "Claim a task before you work it"
assert_contains "A steady lead keeps the shared-checkout rule" "$out" "Changes you did not make belong to another agent: leave them, and never stash, reset, checkout, or revert them."
assert_not_contains "A new lead starts no work <id> runs; work plan:N resumes its own (#787)" "$out" "./sprint.sh work <id>"
fastorcha="$(cd "$TMPDIR" && SPRINTBIAS_FAST=on SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh lead plan:5 2>&1)"
assert_contains "A fast lead builds, so it gets the builder rules" "$fastorcha" "Test loop:"
assert_contains "A fast lead gets the takeover rule" "$fastorcha" "add one takeover line to the plan's ## Crew board"
assert_contains "A fast lead decides and records too" "$fastorcha" "Decide and record like every agent"
assert_contains "A fast lead keeps what lasts in files, not memory" "$fastorcha" "never only in a message or your memory notes"
assert_contains "A member with no task keeps what lasts in files, not memory" "$(crew dill)" "never only in a message or your memory notes"
n="$(grep -c "Changes you did not make belong to another agent" <<<"$fastorcha" || true)"
assert_contains "A fast lead gets the shared-checkout rule once" "count=$n" "count=1"
assert_not_contains "Member prompt sends no one to DOCUMENTATION.md" "$member" "Crew section of DOCUMENTATION.md"
assert_contains "Member without a token count judges its own context" "$member" "about half your context window is used"
assert_not_contains "A member prompt names no subagent (#787)" "$member" "subagent"
p5="$TMPDIR/docs/plans/5-ios-logout-race.md"; cp "$p5" "$TMPDIR/p5.bak"
printf '\n## Crew\n\n**Handoff:** ready (2026-10-12 17:00)\nDone: #41\n' >> "$p5"
resumed="$(crew lead plan:5)"
assert_contains "Fresh lead resumes from the plan's ## Crew" "$resumed" "Resuming plan 5 from its ## Crew section"
assert_not_contains "No leftover file, no fold line" "$resumed" "is an older lead's state"
assert_not_contains "An old board's Handoff: ready line is plain text, no takeover (#787)" "$resumed" "Taking over plan 5"
mkdir -p "$TMPDIR/docs/tmp" && echo "## Done" > "$TMPDIR/docs/tmp/plan-5-progress.md"
folded="$(crew lead plan:5)"
assert_contains "A leftover docs/tmp progress file is folded into the plan" "$folded" "docs/tmp/plan-5-progress.md is an older lead's state: fold what it holds into the plan's ## Crew section, then delete it."
rm -f "$TMPDIR/docs/tmp/plan-5-progress.md"; mv "$TMPDIR/p5.bak" "$p5"
out="$(crew lead)"
assert_contains "Lead resumes its assigned plan" "$out" "Your work is plan 5"
assert_contains "List shows the plan a lead holds" "$(crew)" "orchestrates plan 5: iOS logout race"
assert_not_contains "A lead on a plan does not hold nothing" "$(crew_block lead "$(crew)")" "holds nothing"
# Breaker: the negative check above passes on an empty block, so the block must
# carry the plan line; a lead with a plan and a task lists both; a second
# lead on its own plan, and a run twice, read the same.
assert_contains "The lead's block carries its plan line" "$(crew_block lead "$(crew)")" "orchestrates plan 5: iOS logout race"
printf '# Task 44: Lead chore\n\n**Crew**: lead\n' > "$TMPDIR/docs/tasks/doing/44-lead-chore.md"
blk="$(crew_block lead "$(crew)")"
assert_contains "A lead with a plan and a task lists the plan" "$blk" "orchestrates plan 5"
assert_contains "A lead with a plan and a task lists the task" "$blk" "doing/  44  Lead chore"
assert_not_contains "A lead with a plan and a task does not hold nothing" "$blk" "holds nothing"
rm -f "$TMPDIR/docs/tasks/doing/44-lead-chore.md"
printf '# Crew: Second\n\n**Role**: Backup lead\n**Lead**: yes\n' > "$TMPDIR/docs/crew/second.md"
printf '# Plan 6: Second plan\n\n**Status:** DRAFT\n**Crew**: Second\n' > "$TMPDIR/docs/plans/6-second-plan.md"
l1="$(crew)"; l2="$(crew)"
blk="$(crew_block second "$l1")"
assert_contains "A second lead shows its own plan" "$blk" "orchestrates plan 6: Second plan"
assert_not_contains "A second lead on a plan does not hold nothing" "$blk" "holds nothing"
assert_not_contains "The first lead's block stays clean beside a second" "$(crew_block lead "$l1")" "holds nothing"
assert_contains "The list reads the same run twice" "same=$([ "$l1" = "$l2" ] && echo 1)" "same=1"
rm -f "$TMPDIR/docs/crew/second.md" "$TMPDIR/docs/plans/6-second-plan.md"
out="$(crew dill plan:5)"
assert_contains "Member does not take the plan" "$(cat "$TMPDIR/docs/plans/5-ios-logout-race.md")" "**Crew**: lead"
rm -f "$TMPDIR"/docs/tasks/next/4[123]-t.md "$TMPDIR/docs/plans/5-ios-logout-race.md"
out="$(crew lead)"
assert_contains "A lead with no plan picks one by the plan words" "$out" "orchestrate the plan that reads doing, else next"
assert_not_contains "No-target lead prompt drops the latch word" "$out" "STARTED plan"

echo "Test 6b: members get the parallel-work rule and see the others in doing/"
printf '# Task 9: Tidy the footer\n\n**Crew**: lead\n' > "$TMPDIR/docs/tasks/doing/9-tidy-the-footer.md"
out="$(crew dill 7)"
assert_contains "Parallel rule" "$out" "Parallel work:"
assert_contains "Announce via Touching" "$out" "**Touching:**"
assert_contains "Test loop rule" "$out" "Test loop:"
assert_contains "Prove with the proof command" "$out" './sprint.sh proof <id> "<targeted test command>"'
assert_not_contains "No hand-written Proof format" "$out" "**Proof**: YYYY-MM-DD · <targeted test commands> · pass"
assert_contains "Proof command writes the proof line" "$out" "(a pass writes its proof line)"
assert_contains "Sibling listed with holder" "$out" "docs/tasks/doing/9-tidy-the-footer.md (crew: lead)"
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
assert_contains "Setup sends a plan of clear tasks to work (#787)" "$out" "A plan of clear tasks"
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
assert_contains "Setup writes its calls after crew add creates the lead's file" "$out" "writes them once \`crew add\` creates it"
assert_contains "Setup puts the calls under a ## Decided section" "$out" "under a closing ## Decided section"
assert_not_contains "Setup asks no questions" "$out" "Ask at most three questions"
assert_contains "Setup starts building at once" "$out" "build the crew now; this message is the go-ahead"
assert_contains "Setup keeps the crew in project files" "$out" "members read the files, not your memory notes"
assert_contains "Setup hands off one start command" "$out" "The lead routes"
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
assert_contains "Hand-off ends on the start command as Next" "$out" "Next: ./sprint.sh crew <lead> plan:N"
# Task 747: the prompt's stamp is the date only; the shell adds the fingerprint after the session.
assert_contains "No map: the session writes a date-only stamp" "$out" "End the file with exactly this line: $stamp
"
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
**Crew**: lead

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
assert_contains "Board keeps the plan's Crew field" "crew=$crewval" "crew=lead"
rm -f "$TMPDIR/docs/plans/77-board.md"
out="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh setup 2>&1)"
assert_contains "Grok tuning sent" "$out" "## Grok Build"
assert_not_contains "Claude tuning not sent to Grok" "$out" "## Claude Code"
assert_contains "Grok: landings go on the board" "$out" "Add to each member's Reports: \"write each landing (task id and proof"
assert_contains "Grok: lead re-reads the board" "$out" "and ./sprint.sh plan check N each turn, then route what is in review"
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

echo "Test 6f: a lead past its handoff mark hands off in place, in a plain terminal and in tmux (#787)"
# A stub claude plays the session: it runs the --settings hook crew passed on
# a transcript past the mark, prints the note, writes the brain dump to ## Crew
# (### Lead notes) as the lead rules say, and quits. A stub tmux logs any call.
if command -v script >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    stub="$TMPDIR/stub"; mkdir -p "$stub"
    cat > "$stub/claude" <<'STUB'
#!/bin/bash
printf '%s\n' "$@" > "$STUB_DIR/args"
echo "stub session $(( $(cat "$STUB_DIR/count" 2>/dev/null || echo 0) + 1 ))" | tee /dev/stderr | sed 's/.* //' > "$STUB_DIR/count"
cmd=$(python3 -c 'import json,sys;a=sys.argv[1:];print(json.loads(a[a.index("--settings")+1])["hooks"]["PostToolUse"][0]["hooks"][0]["command"])' "$@" 2>/dev/null)
[ -n "$cmd" ] || { echo "no hook"; exit 0; }
printf '{"type":"assistant","message":{"usage":{"input_tokens":%s}}}\n' "$STUB_TOKENS" > "$STUB_DIR/t.jsonl"
echo "hook: [$(printf '{"hook_event_name":"PostToolUse","transcript_path":"%s"}' "$STUB_DIR/t.jsonl" | sh -c "$cmd")]"
if [ -n "${STUB_PLAN:-}" ]; then printf '\n## Crew\n\nActive: none\n\n### Lead notes\n- #41 waits on the API fix\n' >> "$STUB_PLAN"; fi
exit 0
STUB
    printf '#!/bin/bash\necho "tmux $*" >> "%s/tmux.log"\nexit 0\n' "$stub" > "$stub/tmux"
    chmod +x "$stub/claude" "$stub/tmux"
    p5="$TMPDIR/docs/plans/5-handoff.md"
    for term in plain tmux; do
        rm -f "$stub/count" "$stub/tmux.log" "$stub/args"
        printf '# Plan 5: handoff\n\n**Status:** STARTED\n\n## Member tasks\n' > "$p5"
        tm=""; [ "$term" = tmux ] && tm="TMUX=/tmp/fake,1,0 TMUX_PANE=%1"
        run="cd '$TMPDIR' && PATH='$stub':\$PATH $tm STUB_DIR='$stub' STUB_TOKENS=150000 STUB_PLAN='$p5' CREW_HANDOFF_TOKENS=120000 SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec bash docs/sprintbias/scripts/crew.sh lead plan:5"
        first="$(pty_run "$run" | tr -d '\r')"
        assert_contains "$term: past the mark the lead gets one note" "$first" 'hook: [{"hookSpecificOutput"'
        assert_contains "$term: the note says write ### Lead notes and name the restart" "$first" "rewrite ### Lead notes, tell the members, then tell the person in one line to run ./sprint.sh crew lead plan:5"
        assert_contains "$term: the lead's rules name the counted note" "$(cat "$stub/args")" "when a SprintBias context handoff note arrives in your context"
        assert_contains "$term: the session ends on the restart command" "$first" "Next: ./sprint.sh crew lead plan:5 to resume"
        assert_contains "$term: one session, no second lead opened beside it" "$(cat "$stub/count")" "1"
        assert_not_contains "$term: no tmux window is opened or renamed" "$(cat "$stub/tmux.log" 2>/dev/null)" "window"
        assert_not_contains "$term: the board gets no Handoff: line" "$(cat "$p5")" "**Handoff:**"
        run="cd '$TMPDIR' && PATH='$stub':\$PATH $tm STUB_DIR='$stub' STUB_TOKENS=5000 CREW_HANDOFF_TOKENS=120000 SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec bash docs/sprintbias/scripts/crew.sh lead plan:5"
        second="$(pty_run "$run" | tr -d '\r')"
        assert_contains "$term: the new lead resumes from ## Crew" "$second" "Resuming plan 5 from its ## Crew section"
        assert_contains "$term: …reading its ### Lead notes first" "$(cat "$stub/args")" "read it first, its ### Lead notes included"
        assert_contains "$term: below the mark the new lead gets no note" "$second" "hook: []"
    done
    echo "Test 6g: a member past the mark gets the same note, naming its own restart"
    run="cd '$TMPDIR' && PATH='$stub':\$PATH STUB_DIR='$stub' STUB_TOKENS=150000 CREW_HANDOFF_TOKENS=120000 SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec bash docs/sprintbias/scripts/crew.sh dill 7"
    m="$(pty_run "$run" | tr -d '\r')"
    assert_contains "The note names the count and the mark" "$m" "It carries 150000 tokens of context, past the handoff mark of 120000 (CREW_HANDOFF_TOKENS)"
    assert_contains "A member's note says hand off and restart" "$m" "hand off as crew rule 6 says"
    assert_contains "…naming its own command" "$m" "then tell the person in one line to run ./sprint.sh crew dill 7"
    assert_contains "Counted rules keep the half-window backstop" "$(cat "$stub/args")" "or about half your context window is used, whichever comes first"
    run="cd '$TMPDIR' && PATH='$stub':\$PATH STUB_DIR='$stub' STUB_TOKENS=150000 CREW_HANDOFF_TOKENS= SPRINTBIAS_MODEL_CREW=sonnet SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec bash docs/sprintbias/scripts/crew.sh dill 7"
    assert_contains "Unset, the mark is half the crew model's window" "$(pty_run "$run" | tr -d '\r')" "past the handoff mark of 100000 (half the 200000-token context window of sonnet)"
    if grep -q 'sprintbias_handoff_mark "\$model"' "$SCRIPT_UNDER_TEST" && ! grep -q 'sprintbias_cfg CREW_HANDOFF_TOKENS' "$SCRIPT_UNDER_TEST"; then
        echo "  PASS: crew reads its mark only through sprintbias_handoff_mark"; PASS=$((PASS + 1))
    else
        echo "  FAIL: crew reads its mark only through sprintbias_handoff_mark"; FAIL=$((FAIL + 1))
    fi
    echo "Test 6i: without handoff.py, crew starts with the self-estimate"
    mv "$TMPDIR/docs/sprintbias/scripts/handoff.py" "$TMPDIR/handoff.py.off"
    nohandoff="$(pty_run "$run" | tr -d '\r')"
    mv "$TMPDIR/handoff.py.off" "$TMPDIR/docs/sprintbias/scripts/handoff.py"
    assert_contains "No handoff.py: the session still starts, with no hook" "$nohandoff" "no hook"
    assert_contains "No handoff.py: the rules use the self-estimate" "$(cat "$stub/args")" "when about half your context window is used (half still free)"
    assert_contains "A launched member session keeps what lasts in files, not memory" "$(cat "$stub/args")" "never only in a message or your memory notes"
    grokrun="$(cd "$TMPDIR" && SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh dill 7 2>&1)"
    assert_contains "Grok has no count: the self-estimate stays" "$grokrun" "when about half your context window is used"
    rm -rf "$stub" "$p5"
else
    echo "  SKIP: script or python3 not installed"
fi

echo "Test 6j: the handoff mark is checked"
lims="$(/bin/bash -c 'source "$1"
for v in 0 000 abc -5 99999999999999999999 0120000; do printf "%s=%s " "$v" "$(sprintbias_handoff_limit "$v")"; done' _ "$SPRINTBIAS_SRC/lib.sh")"
assert_contains "Mark 0 is off; junk is unset; huge is capped" "$lims" "0=0 000=0 abc= -5= 99999999999999999999=999999999 0120000=120000 "
# Config as people write it: an inline comment, CRLF, quotes, spaces.
lims="$(/bin/bash -c 'source "$1"
for v in "0 # off" "50000  # half" $'"'"'80000\r'"'"' "\"90000\"" " 70000 "; do printf "[%s] " "$(sprintbias_handoff_limit "$v")"; done' _ "$SPRINTBIAS_SRC/lib.sh")"
assert_contains "Mark read through a comment, CRLF, quotes and spaces" "$lims" "[0] [50000] [80000] [90000] [70000] "

echo "Test 6k: crew stays small and leaves the parallel run to work (#787)"
# Guards: crew regrew to 1,008 lines that repeated work (a wave layout, subagent
# runs of plan tasks, a second tmux lead with a read-back, a per-subagent
# context count). Each cut path, and the size, stays out.
n="$(wc -l < "$SCRIPT_UNDER_TEST" | tr -d ' ')"
assert_contains "crew.sh stays under 750 lines (it was 1,008; now $n)" "under=$([ "$n" -lt 750 ] && echo yes)" "under=yes"
n="$(wc -l < "$SPRINTBIAS_SRC/help/crew.md" | tr -d ' ')"
assert_contains "help/crew.md stays under 90 lines (it was 123; now $n)" "under=$([ "$n" -lt 90 ] && echo yes)" "under=yes"
for gone in sprintbias_plan_waves watch_handoff open_successor close_successor watch_context '--contexts' '**Handoff:**' subagent; do
    assert_not_contains "crew.sh carries no $gone" "$(cat "$SCRIPT_UNDER_TEST")" "$gone"
done

echo "Test 7: unknown member, task and plan fail"
assert_fails "Unknown member" nobody
assert_fails "Unknown task" dill 999
assert_fails "Unknown plan" lead plan:99
out="$(cd "$TMPDIR" && bash -c 'source docs/sprintbias/lib.sh; SCRIPTS_DIR=docs/sprintbias/scripts; '"$(awk '/^cmd_start\(\) \{/{g=1} g{print} g&&/^\}/{g=0}' "$SCRIPT_UNDER_TEST")"'
printf "# Plan 12: p\n" > docs/plans/12-p.md; CREW_DIR=docs/crew; member_file() { printf "%s/%s.md" docs/crew "$1"; }
is_lead() { return 1; }; cmd_start dill 12' 2>&1 || true)"
assert_contains "A bare number with no task but a plan names plan:N" "$out" "No task 12. Did you mean: ./sprint.sh crew dill plan:12?"
rm -f "$TMPDIR/docs/plans/12-p.md"

echo "Test 8: no doc, template or prompt tells the lead to raise decisions to the human"
hits="$(grep -rn "Raises decisions\|Escalate" "$SPRINTBIAS_SRC" "$DOCS_SRC/crew" "$DOCS_SRC/../DOCUMENTATION.md" 2>/dev/null || true)"
assert_contains "grep for Escalate / Raises decisions is empty" "[${hits}]" "[]"

echo "Test 9: breaker edges — role text, argument forms, plans without a status line"
out="$(crew add winbox 'Builds C:\new\tools on \\server')"
assert_contains "Backslashes in a role stay literal" "$(cat "$TMPDIR/docs/crew/winbox.md")" '**Role**: Builds C:\new\tools on \\server'
crew add plainrole Finds and fixes bugs >/dev/null
assert_contains "An unquoted role keeps every word" "$(cat "$TMPDIR/docs/crew/plainrole.md")" "**Role**: Finds and fixes bugs"
crew add --lead flagfirst "Routes work" >/dev/null
assert_contains "--lead before the name still makes a lead" "$(cat "$TMPDIR/docs/crew/flagfirst.md")" "**Lead**: yes"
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
    echo "  PASS: A plan with no status line still starts the lead"; PASS=$((PASS + 1))
else
    echo "  FAIL: A plan with no status line still starts the lead (exit non-zero: $out)"; FAIL=$((FAIL + 1))
fi
assert_contains "It gets the Crew field under its title" "$(sed -n 3p "$TMPDIR/docs/plans/13-nostatus.md")" "**Crew**: flagfirst"
assert_contains "The lead's earlier plan is released" "$(cat "$TMPDIR/docs/plans/14-altstatus.md")" "**Crew**: none"
out="$(crew flagfirst plan:13)"
assert_contains "Starting again keeps one Crew line" "$(grep -c '^\*\*Crew\*\*:' "$TMPDIR/docs/plans/13-nostatus.md")" "1"
sed -i.bak 's/^\*\*Crew\*\*: flagfirst/**Crew**: Flagfirst/' "$TMPDIR/docs/plans/13-nostatus.md"
assert_not_contains "A hand-capitalized Crew is the same lead" "$(crew flagfirst plan:13)" "Plan was orchestrated by"
rm -f "$TMPDIR"/docs/plans/1[34]-*.md* "$TMPDIR/docs/tasks/next/77-edge.md" "$TMPDIR"/docs/crew/{winbox,plainrole,flagfirst}.md


# ══ crew up plan:N ══
rm -rf "$TMPDIR"
setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT
    mkdir -p "$TMPDIR/docs/sprintbias/scripts" "$TMPDIR/docs/crew" "$TMPDIR/docs/plans" "$TMPDIR/bin" "$TMPDIR/bin-notmux"
    for s in backlog next doing review "done"; do mkdir -p "$TMPDIR/docs/tasks/$s"; done
    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/crew.sh"
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
    printf 'TASK_ID=0\n' > "$TMPDIR/docs/sprintbias.state"
    git -C "$TMPDIR" init -q

    # The AI CLI: present, never run (tmux is a stub).
    printf '#!/usr/bin/env bash\necho "claude stub ran: $*" >> "%s/claude.log"\n' "$TMPDIR" > "$TMPDIR/bin/claude"
    cp "$TMPDIR/bin/claude" "$TMPDIR/bin-notmux/claude"

    # tmux: windows live in $TMUX_STUB_STATE as "session window" lines (a third
    # word "dead": its program ended, remain-on-exit kept it), each session's
    # start folder as a "#path session folder" line; every call is logged. With
    # TMUX_STUB_ACTIVE set, a new session plays the lead: a second later it
    # writes that Active: line on the plan's board.
    cat > "$TMPDIR/bin/tmux" <<'STUB'
#!/usr/bin/env bash
echo "$*" >> "$TMUX_STUB_LOG"
cmd="$1"; shift
s="" n="" c="" last=""
while [ $# -gt 0 ]; do
  case "$1" in
    -s|-t) s="${2#=}"; s="${s%:}"; shift 2 ;;
    -n) n="$2"; shift 2 ;;
    -c) c="$2"; shift 2 ;;
    -F) shift 2 ;;
    -d|-k|-p) shift ;;
    *) last="$1"; shift ;;
  esac
done
touch "$TMUX_STUB_STATE"
case "$cmd" in
  has-session) grep -q "^$s " "$TMUX_STUB_STATE" ;;
  list-sessions) awk '$1 == "#path" { print $2 "\t" $3 }' "$TMUX_STUB_STATE" ;;
  list-windows) grep -q "^$s " "$TMUX_STUB_STATE" || exit 1
    awk -v s="$s" '$1 == s { print ($3 == "dead" ? 1 : 0), "@" $1 "/" $2, $2 }' "$TMUX_STUB_STATE" ;;
  respawn-window) awk -v id="$s" '"@" $1 "/" $2 == id { print $1, $2; next } { print }' "$TMUX_STUB_STATE" > "$TMUX_STUB_STATE.tmp" \
    && cat "$TMUX_STUB_STATE.tmp" > "$TMUX_STUB_STATE"; rm -f "$TMUX_STUB_STATE.tmp" ;;
  new-session)
    echo "$s $n" >> "$TMUX_STUB_STATE"; echo "#path $s $c" >> "$TMUX_STUB_STATE"
    if [ -n "${TMUX_STUB_ACTIVE:-}" ]; then
      ( sleep 1; printf '\n## Crew\n\nApproach: two lanes.\n%s\n' "$TMUX_STUB_ACTIVE" >> "$TMUX_STUB_PLAN" ) >/dev/null 2>&1 &
    fi ;;
  new-window) echo "$s $n" >> "$TMUX_STUB_STATE" ;;
esac
STUB
    chmod +x "$TMPDIR/bin/tmux" "$TMPDIR/bin/claude" "$TMPDIR/bin-notmux/claude"
}

# up [ARGS…]: crew up with the stubs, in exec mode, outside tmux.
up() {
    (cd "$TMPDIR" && env -u TMUX PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude \
        CREW_UP_WAIT="${CREW_UP_WAIT:-4}" CREW_UP_POLL=1 \
        TMUX_STUB_STATE="$TMPDIR/tmux.state" TMUX_STUB_LOG="$TMPDIR/tmux.log" \
        TMUX_STUB_PLAN="${TMUX_STUB_PLAN:-}" TMUX_STUB_ACTIVE="${TMUX_STUB_ACTIVE:-}" \
        bash docs/sprintbias/scripts/crew.sh up "$@" 2>&1)
}

reset_tmux() { rm -f "$TMPDIR/tmux.state" "$TMPDIR/tmux.log"; touch "$TMPDIR/tmux.log"; }

member() {  # member NAME [lead]
    local o=no; [ -n "${2:-}" ] && o=yes
    printf '# Crew: %s\n\n**Role**: test\n**Lead**: %s\n' "$1" "$o" > "$TMPDIR/docs/crew/$1.md"
}

plan() {  # plan ID [BOARD]: a plan file, with an optional ## Crew board body
    local f="$TMPDIR/docs/plans/$1-swarm.md"
    printf '# Plan %s: Swarm\n\n**Status:** STARTED\n\n## Member tasks\n\n- none\n' "$1" > "$f"
    [ -z "${2:-}" ] || printf '\n## Crew\n\n%s\n' "$2" >> "$f"
    printf 'docs/plans/%s-swarm.md' "$1"
}

check() {  # check DESC CONDITION-COMMAND…
    local desc="$1"; shift
    if "$@"; then echo "  PASS: $desc"; PASS=$((PASS + 1)); else echo "  FAIL: $desc"; FAIL=$((FAIL + 1)); fi
}
has() { grep -qF -- "$2" <<<"$1"; }
lacks() { ! grep -qF -- "$2" <<<"$1"; }
last_is() { [ "$(tail -n 1 <<<"$1")" = "$2" ]; }
logged() { grep -qF -- "$1" "$TMPDIR/tmux.log"; }
not_logged() { ! grep -qF -- "$1" "$TMPDIR/tmux.log"; }

echo "=== crew up ==="
setup

echo "Test 1: no lead in docs/crew/"
plan 7 >/dev/null; reset_tmux
rc=0; out="$(up plan:7)" || rc=$?
check "exits 1" [ "$rc" -eq 1 ]
check "names crew add --lead" has "$out" 'crew add <name> "<role>" --lead'
check "opens no window" not_logged "new-session"

member boss lead; member dill; member pixel

echo "Test 2: no plan target, or a malformed one, prints usage"
for args in "" "plan" "3 4" "plan:7 plan:8" "plan:x" "--fast"; do
    rc=0; out="$(up $args)" || rc=$?
    check "crew up '$args' exits 1" [ "$rc" -eq 1 ]
    check "crew up '$args' prints usage" has "$out" "./sprint.sh crew up plan:N"
done
out="$(up --help)"
check "crew up --help prints usage" has "$out" "./sprint.sh crew up plan:N"

echo "Test 3: no plan N"
rc=0; out="$(up plan:99)" || rc=$?
check "exits 1" [ "$rc" -eq 1 ]
check "says the plan is missing (same as crew <name> plan:N)" has "$out" "No plan 99 in docs/plans/"
rc=0; out="$(up 7)" || rc=$?
check "a bare plan number suggests plan:N" has "$out" "Did you mean: ./sprint.sh crew up plan:7?"
check "a bare plan number exits 1" [ "$rc" -eq 1 ]

echo "Test 4: lead first, waits for Active:, then a window per member"
rm -f "$TMPDIR"/docs/plans/*.md
pf="$(plan 5)"; reset_tmux
out="$(TMUX_STUB_PLAN="$TMPDIR/$pf" TMUX_STUB_ACTIVE="Active: dill (api), pixel" up plan 5)"
check "session plan-5 opens with the lead's window on the plan" logged "new-session -d -s plan-5 -n boss -c $TMPDIR ./sprint.sh crew boss plan:5"
check "it waited for the board" has "$out" "Waiting up to 4s for the Active: line"
check "dill gets a window running crew dill" logged "new-window -d -t =plan-5: -n dill -c $TMPDIR ./sprint.sh crew dill plan:5"
check "pixel gets a window running crew pixel" logged "new-window -d -t =plan-5: -n pixel -c $TMPDIR ./sprint.sh crew pixel plan:5"
check "lead starts before the members" [ "$(grep -n 'new-session' "$TMPDIR/tmux.log" | cut -d: -f1)" -lt "$(grep -n 'new-window' "$TMPDIR/tmux.log" | head -1 | cut -d: -f1)" ]
check "prints how to watch" has "$out" "tmux session plan-5, one window per member"
check "prints how to leave" has "$out" "Ctrl-b d leaves, and the crew keeps running"
check "lists each member's window" has "$out" "  pixel"
check "last line is the next command" last_is "$out" "Next: tmux attach -t plan-5"
check "no AI CLI ran" [ ! -f "$TMPDIR/claude.log" ]

echo "Test 5: run again; running windows are left alone, a new Active member starts"
sed -i.bak 's/^Active: .*/**Active:** dill, pixel and kit/' "$TMPDIR/$pf"; rm -f "$TMPDIR/$pf.bak"
member kit; : > "$TMPDIR/tmux.log"
out="$(up plan:5)"
check "no new session" not_logged "new-session"
check "lead left alone" has "$out" "boss (lead) already runs in plan-5"
check "dill left alone" not_logged "-n dill"
check "kit starts" logged "new-window -d -t =plan-5: -n kit -c $TMPDIR ./sprint.sh crew kit plan:5"
check "no wait when the board has its line" lacks "$out" "Waiting up to"
check "says dill already runs" has "$out" "dill already runs."
check "last line is the next command" last_is "$out" "Next: tmux attach -t plan-5"

echo "Test 6: lead window gone, members running: only the lead restarts"
grep -v ' boss$' "$TMPDIR/tmux.state" > "$TMPDIR/tmux.tmp"; mv "$TMPDIR/tmux.tmp" "$TMPDIR/tmux.state"
: > "$TMPDIR/tmux.log"
out="$(up plan:5)"
check "lead window reopens in the session" logged "new-window -d -t =plan-5: -n boss -c $TMPDIR ./sprint.sh crew boss plan:5"
check "members untouched" not_logged "-n dill"

echo "Test 7: Active: names a member with no file"
pf="$(plan 6 "Active: dill, ghost, pixel")"; reset_tmux
rc=0; out="$(up plan:6)" || rc=$?
check "exits 0" [ "$rc" -eq 0 ]
check "warns about ghost" has "$out" "Active: names ghost, who has no docs/crew/ghost.md; skipped."
check "ghost gets no window" not_logged "-n ghost"
check "pixel still starts" logged "-n pixel"

echo "Test 8: an empty Active: line (or none) runs only the lead"
for board in "Active:" "- Active: none" "**Active:** boss"; do
    pf="$(plan 8 "$board")"; reset_tmux
    out="$(up plan:8)"
    check "'$board': lead starts" logged "new-session -d -s plan-8 -n boss"
    check "'$board': no member window" not_logged "new-window"
    check "'$board': says work builds the rest" has "$out" "names no other member; work plan:"
    check "'$board': ends with the next command" last_is "$out" "Next: tmux attach -t plan-8"
done

echo "Test 9: no Active: line before the wait ends"
pf="$(plan 9)"; reset_tmux
rc=0; out="$(CREW_UP_WAIT=2 up plan:9)" || rc=$?
check "exits 0" [ "$rc" -eq 0 ]
check "says the board has no Active: line" has "$out" "No Active: line on plan 9's ## Crew board after 2s"
check "ends with crew up plan:N again" last_is "$out" "Next: ./sprint.sh crew up plan:9 (starts the members once the board names them)"
check "only the lead runs" not_logged "new-window"
echo "Active: outside ## Crew is not the board's line"
printf '\n## Notes\n\nActive: dill\n' >> "$TMPDIR/$pf"; reset_tmux
out="$(CREW_UP_WAIT=1 up plan:9)"
check "a Notes Active: line is ignored" has "$out" "No Active: line on plan 9's ## Crew board"

echo "Test 10: the lead's window ends during the wait"
pf="$(plan 10)"; reset_tmux
out="$( (cd "$TMPDIR" && env -u TMUX PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_MODE=exec CREW_UP_WAIT=5 CREW_UP_POLL=1 \
    TMUX_STUB_STATE=/dev/null TMUX_STUB_LOG="$TMPDIR/tmux.log" bash docs/sprintbias/scripts/crew.sh up plan:10 2>&1) || true)"
check "stops waiting when the lead's window is gone" has "$out" "boss's window ended before the board named its members"
check "ends with crew up again" last_is "$out" "Next: ./sprint.sh crew up plan:10"

echo "Test 11: inside an AI session (emit mode) the lead runs here, no windows"
pf="$(plan 11 "Active: dill, ghost, pixel")"; reset_tmux
# A stub launcher records the lead crew up hands over to.
printf '#!/usr/bin/env bash\necho "LAUNCHED $*"\n' > "$TMPDIR/sprint.sh"; chmod +x "$TMPDIR/sprint.sh"
rc=0; out="$( (cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_MODE=emit TMUX_STUB_STATE="$TMPDIR/tmux.state" \
    TMUX_STUB_LOG="$TMPDIR/tmux.log" bash docs/sprintbias/scripts/crew.sh up plan:11 2>&1) )" || rc=$?
check "exits 0" [ "$rc" -eq 0 ]
check "warns why" has "$out" "this runs inside an AI session"
check "names each member's own terminal" has "$out" "open each member its Active: line names in its own terminal: ./sprint.sh crew <name> plan:11"
check "hands over to the lead" last_is "$out" "LAUNCHED crew boss plan:11"
check "opens no window" not_logged "new-"

echo "Test 12: without tmux it warns, suggests tmux, and runs the lead here"
if PATH="$TMPDIR/bin-notmux:/usr/bin:/bin" command -v tmux >/dev/null 2>&1; then
    echo "  SKIP: tmux is in /usr/bin or /bin on this machine"
else
    rc=0; out="$( (cd "$TMPDIR" && PATH="$TMPDIR/bin-notmux:/usr/bin:/bin" SPRINTBIAS_MODE=exec \
        bash docs/sprintbias/scripts/crew.sh up plan:11 2>&1) )" || rc=$?
    check "exits 0" [ "$rc" -eq 0 ]
    check "warns tmux is missing" has "$out" "tmux is not installed"
    check "suggests tmux" has "$out" "Suggested: install tmux"
    check "hands over to the lead" last_is "$out" "LAUNCHED crew boss plan:11"
fi
rm -f "$TMPDIR/sprint.sh"

echo "Test 13: the plan's own lead wins when there are several"
member alpha lead
pf="$(plan 13 "Active: dill")"; printf '**Crew**: boss\n' >> "$TMPDIR/$pf"; reset_tmux
out="$(up plan:13)"
check "the plan's **Crew** lead starts" logged "new-session -d -s plan-13 -n boss"
pf="$(plan 14 "Active: dill")"; reset_tmux
out="$(up plan:14)"
check "else the first lead in docs/crew/" logged "new-session -d -s plan-14 -n alpha"
rm -f "$TMPDIR/docs/crew/alpha.md"

echo "Test 14: inside tmux the next command switches client"
pf="$(plan 15 "Active: dill")"; reset_tmux
out="$( (cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" TMUX=/tmp/x,1,0 SPRINTBIAS_MODE=exec CREW_UP_POLL=1 \
    TMUX_STUB_STATE="$TMPDIR/tmux.state" TMUX_STUB_LOG="$TMPDIR/tmux.log" bash docs/sprintbias/scripts/crew.sh up plan:15 2>&1) )"
check "ends with switch-client" last_is "$out" "Next: tmux switch-client -t plan-15"

echo "Test 15: a window whose program ended (tmux remain-on-exit) starts again"
pf="$(plan 16 "Active: dill, pixel")"; reset_tmux
out="$(up plan:16)"
sed -i.bak 's/^plan-16 boss$/plan-16 boss dead/; s/^plan-16 dill$/plan-16 dill dead/' "$TMPDIR/tmux.state"; rm -f "$TMPDIR/tmux.state.bak"
: > "$TMPDIR/tmux.log"
out="$(up plan:16)"
check "the dead lead window restarts in place" logged "respawn-window -k -t @plan-16/boss -c $TMPDIR ./sprint.sh crew boss plan:16"
check "the dead member window restarts in place" logged "respawn-window -k -t @plan-16/dill -c $TMPDIR ./sprint.sh crew dill plan:16"
check "says the lead started, not already runs" lacks "$out" "boss (lead) already runs"
check "a live member is left alone" not_logged "-n pixel"
pf="$(plan 17)"; reset_tmux
printf 'plan-17 boss dead\n#path plan-17 %s\n' "$TMPDIR" > "$TMPDIR/tmux.state"
out="$(up plan:17)"
check "a dead lead window restarts before the wait" logged "respawn-window -k -t @plan-17/boss"
pf="$(plan 18)"; reset_tmux
( sleep 1; sed -i.bak 's/^plan-18 boss$/plan-18 boss dead/' "$TMPDIR/tmux.state" ) >/dev/null 2>&1 &
out="$(CREW_UP_WAIT=8 up plan:18)"; wait
check "the wait stops when the lead's program ends in a kept window" has "$out" "boss's window ended before the board named its members"

echo "Test 16: another project's crew holds plan-N on the same tmux server"
pf="$(plan 19 "Active: dill")"; reset_tmux
printf 'plan-19 boss\nplan-19 dill\n#path plan-19 /elsewhere/other-project\n' > "$TMPDIR/tmux.state"
proj="$(basename "$(cd "$TMPDIR" && pwd -P)" | tr -c 'A-Za-z0-9_\n-' '_' | tr -d '\n')"
out="$(up plan:19)"
check "the other project's session is left alone" not_logged "-t =plan-19"
check "this project's crew opens in <folder>-plan-N" logged "new-session -d -s ${proj}-plan-19 -n boss"
check "its members start there too" logged "new-window -d -t =${proj}-plan-19: -n dill"
check "the next command names that session" last_is "$out" "Next: tmux attach -t ${proj}-plan-19"
: > "$TMPDIR/tmux.log"
out="$(up plan:19)"
check "run again: the project's session is found and left alone" has "$out" "boss (lead) already runs in ${proj}-plan-19"
check "run again: no new session" not_logged "new-session"
pf="$(plan 20 "Active: dill")"; reset_tmux
printf 'plan-20 boss\n#path plan-20 %s\n' "$TMPDIR" > "$TMPDIR/tmux.state"
out="$(up plan:20)"
check "this project's own plan-N is reused" has "$out" "boss (lead) already runs in plan-20"

echo "Test 17: up is a reserved member name"
rc=0; out="$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh add up "x" 2>&1)" || rc=$?
check "crew add up is refused" [ "$rc" -eq 1 ]
check "the refusal names up" has "$out" "setup or up"

echo "Test 18: crew <member> <id> waits while a live-held doing/ task shares its files (#785)"
# hold_task DIR ID TOUCHING CREW -> a task file; TOUCHING "-" writes no Touching line.
hold_task() {
    { printf '# Task %s: Hold %s\n\n**Crew**: %s\n\n## Grounding\n\n' "$2" "$2" "$4"
      [ "$3" = - ] || printf '**Touching:** %s\n' "$3"; } > "$TMPDIR/docs/tasks/$1/$2-hold-$2.md"
}
rm -f "$TMPDIR"/docs/tasks/*/[0-9]*.md
for m in holder waiter; do printf '# Crew: %s\n\n**Role**: Builds\n**Lead**: no\n' "$m" > "$TMPDIR/docs/crew/$m.md"; done
reg="$TMPDIR/claude-18"; mkdir -p "$reg/sessions"; here="$(cd "$TMPDIR" && pwd -P)"
sleep 60 >/dev/null 2>&1 & spid=$!; sleep 1
printf '{"pid":%s,"cwd":"%s","name":"holder"}\n' "$spid" "$here" > "$reg/sessions/$spid.json"
hold_task doing 80 "src/a.sh" holder; hold_task next 81 "src/a.sh, docs/b.md" none; hold_task next 82 - none
c18() { (cd "$TMPDIR" && CLAUDE_CONFIG_DIR="$reg" SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh "$@" 2>&1); }
rc=0; out="$(c18 waiter 81)" || rc=$?
assert_contains "The hold line names the task, the file and the member" "$out" "⏸ #81 waits: shares src/a.sh with #80 (crew: holder)"
[ "$rc" -eq 1 ] && { echo "  PASS: emit stops on a hold, so the agent takes other work"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: emit stops on a hold (rc=$rc)"; FAIL=$((FAIL + 1)); }
assert_not_contains "Emit prints no session prompt while held" "$out" "You are waiter"
out="$(c18 waiter 82)"
assert_not_contains "A task with no Touching or Uses line starts as today" "$out" "waits:"
assert_contains "It starts at once" "$out" "You are waiter"
# A live session waits, then starts by itself once the holder's task leaves doing/.
mkdir -p "$TMPDIR/stub18"; printf '#!/bin/sh\ntouch "%s/started18"\n' "$TMPDIR" > "$TMPDIR/stub18/claude"; chmod +x "$TMPDIR/stub18/claude"
(cd "$TMPDIR" && PATH="$TMPDIR/stub18:$PATH" CLAUDE_CONFIG_DIR="$reg" SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=exec CREW_HOLD_POLL=1 \
    bash docs/sprintbias/scripts/crew.sh waiter 81 > "$TMPDIR/out18" 2>&1 </dev/null) & cpid=$!
sleep 3
[ ! -f "$TMPDIR/started18" ] && { echo "  PASS: the session waits while the hold lasts"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: the session started under a hold"; FAIL=$((FAIL + 1)); }
mv "$TMPDIR/docs/tasks/doing/80-hold-80.md" "$TMPDIR/docs/tasks/review/"
n=0; while kill -0 "$cpid" 2>/dev/null && [ "$n" -lt 20 ]; do sleep 1; n=$((n + 1)); done
[ -f "$TMPDIR/started18" ] && { echo "  PASS: the session starts once the holder's task leaves doing/"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: the session never started ($(cat "$TMPDIR/out18"))"; FAIL=$((FAIL + 1)); }
assert_contains "The hold line prints once" "$(grep -c 'waits:' "$TMPDIR/out18")" "1"
# A doing/ task a live work run holds (no **Crew**) holds a member too.
hold_task doing 83 "docs/b.md" none
printf 'sleep 60\n' > "$TMPDIR/work.sh"; bash "$TMPDIR/work.sh" >/dev/null 2>&1 & wpid=$!
mkdir -p "$TMPDIR/docs/tmp"
printf '{"ts":"2026-01-01T00:00:00","event":"run","pid":"%s"}\n{"ts":"2026-01-01T00:00:01","event":"task_started","task":"83-hold-83.md"}\n' "$wpid" \
    > "$TMPDIR/docs/tmp/run-work-1-$wpid.jsonl"
assert_contains "A work-held task holds the member" "$(c18 waiter 81)" "⏸ #81 waits: shares docs/b.md with #83 (work)"
pkill -P "$wpid" 2>/dev/null; kill "$wpid" "$spid" 2>/dev/null; wait "$wpid" "$spid" 2>/dev/null || true
assert_not_contains "A dead holder's claim holds nothing" "$(c18 waiter 81)" "waits:"
hold_task doing 84 "src/a.sh" holder
assert_not_contains "A dead member's claim holds nothing" "$(c18 waiter 81)" "waits:"
rm -rf "$reg" "$TMPDIR/stub18" "$TMPDIR/work.sh" "$TMPDIR"/docs/tmp/run-work-* "$TMPDIR"/docs/tasks/*/8[0-4]-hold-*.md "$TMPDIR"/docs/crew/{holder,waiter}.md

echo "Test 19: the plan's last landing names ship plan:N, from a member or from work (#786)"
cp "$(dirname "$SCRIPT_UNDER_TEST")/plan-check.sh" "$TMPDIR/docs/sprintbias/scripts/plan-check.sh"
rm -f "$TMPDIR"/docs/tasks/*/9[0-9]-*.md
printf '# Plan 9: Close\n\n## Member tasks\n\n- #91 — power\n- #92 — plain\n' > "$TMPDIR/docs/plans/9-close.md"
land9() { printf '\n## Completed\n\n**Proof**: 2026-12-04 · bash t.sh · PASS\n' >> "$TMPDIR/docs/tasks/next/$1"; mv "$TMPDIR/docs/tasks/next/$1" "$TMPDIR/docs/tasks/review/"; }
pc9() { (cd "$TMPDIR" && bash docs/sprintbias/scripts/plan-check.sh 9 </dev/null 2>&1) || true; }
for last in member work; do
    rm -f "$TMPDIR"/docs/tasks/*/9[12]-*.md
    printf '# Task 91: Run the migration\n\n**Plan**: 9\n**Depends on**: none\n**Crew**: dill\n' > "$TMPDIR/docs/tasks/next/91-power.md"
    printf '# Task 92: Plain change\n\n**Plan**: 9\n**Depends on**: none\n**Crew**: none\n' > "$TMPDIR/docs/tasks/next/92-plain.md"
    if [ "$last" = member ]; then land9 92-plain.md; else land9 91-power.md; fi
    assert_not_contains "One task open ($last lands last): no sign-off yet" "$(pc9)" "./sprint.sh ship plan:9"
    if [ "$last" = member ]; then land9 91-power.md; else land9 92-plain.md; fi
    assert_contains "The last landing from $last names ship plan:9" "$(pc9)" "./sprint.sh ship plan:9"
done
rm -f "$TMPDIR"/docs/tasks/*/9[12]-*.md "$TMPDIR/docs/plans/9-close.md"

echo "Test 20: guides/crew.md ## How the lead works routes power tasks and starts work plan:N (#786)"
lead_rows="$(sed -n '/^## How the lead works/,/^A ## Crew board/p' "$SPRINTBIAS_SRC/guides/crew.md")"
assert_contains "A row routes power tasks at start" "$lead_rows" "Route power tasks"
assert_contains "A row starts work plan:N for the rest" "$lead_rows" "Then starts work plan:N in the background"
assert_not_contains "No row for subagent runs" "$lead_rows" "Runs members as subagents"
assert_not_contains "No row for waves" "$lead_rows" "wave"
assert_not_contains "No row for draining a free wave" "$lead_rows" "work --parallel"
assert_not_contains "No row for routing on landing" "$lead_rows" "Route on landing"

echo ""
echo "Test 21: the guide closes a plan with the command the lead prompt runs (polish lane, plan 52)"
# guards: the guide told the lead to run polish plan:N while the lead prompt and
# ship plan:N (which polishes itself when the code moved) say ship plan:N, so a
# lead following the guide ran polish twice.
close_steps="$(sed -n '/^### Closing a plan/,/^## Claiming/p' "$SPRINTBIAS_SRC/guides/crew.md")"
assert_contains "Closing a plan runs ship plan:N" "$close_steps" "The lead runs ./sprint.sh ship plan:N </dev/null"
assert_not_contains "Closing a plan runs no separate polish" "$close_steps" "runs ./sprint.sh polish plan:N"
assert_contains "The lead prompt closes with the same command" "$(grep -F 'Plan close:' "$SPRINTBIAS_SRC/scripts/crew.sh")" 'ship plan:${close_plan} </dev/null'

echo ""
echo "Test 22: the docs name the crew start hold and work leaving routed tasks (#785, #786; polish lane 1)"
# guards: the guide told a member on shared code to build around the lower id,
# while crew <name> <id> now waits on an overlapping held doing/ task, and
# help work never said work leaves a task whose **Crew** names a member.
claim_rows="$(sed -n '/^## Claiming and collisions/,/^In fast mode/p' "$SPRINTBIAS_SRC/guides/crew.md")"
assert_contains "Claiming names the crew <name> <id> hold" "$claim_rows" "crew <name> <id> waits while a doing/ task held by a live member or work run"
assert_contains "help work names the routed-task skip" "$(cat "$SPRINTBIAS_SRC/help/work.md")" "A task whose **Crew**"
assert_contains "command matrix crew row names the start hold" "$(grep '^crew \[' "$SPRINTBIAS_SRC/../guides/command-matrix.md")" "sprintbias_doing_hold"

pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
