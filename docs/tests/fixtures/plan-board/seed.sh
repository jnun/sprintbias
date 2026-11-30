#!/usr/bin/env bash
# seed.sh — Materialize the plan board: one plan per plan word and one per
# cause that needs the person (plan 38, P3), for the clean.golden snapshot.
#
# Usage:
#   bash docs/tests/fixtures/plan-board/seed.sh TARGET_DIR
#
# Writes TARGET/docs/plans, TARGET/docs/tasks and a session registry at
# TARGET/.claude-home/sessions (run with CLAUDE_CONFIG_DIR=TARGET/.claude-home):
# one live session named "runner" in TARGET, its pid SEED_PID (default: the
# caller's pid, so it lives as long as the test). Every file's mtime is pinned
# to 2026-01-01 00:00, so a doing/ claim no run holds reads stalled with no
# sleep. Safe to re-run: wipes TARGET/docs/tasks and TARGET/docs/plans first.
#
#   plan  word                    plan  cause (needs you)
#   1     backlog (draft)         10    failed run
#   2     backlog                 11    stalled claim
#   3     next                    12    sent back twice
#   4     doing (running)         13    held on a decision
#   5     doing (paused, budget)  14    no task file
#   6     doing (dependency wait) 15    in review/ with no proof
#   7     doing (held fix)
#   8     review
#   9     done
#
# Plan 5's #51 sits in next/ stamped budget, where work returns a spent cap;
# a budget stop reads doing (paused). Plan 13's #130 waits in next/ on #131,
# the person's decision task (**Owner**: human with a **Safety hold**).

set -euo pipefail

TARGET="${1:?usage: seed.sh TARGET_DIR}"
SEED_PID="${SEED_PID:-$PPID}"

rm -rf "$TARGET/docs/tasks" "$TARGET/docs/plans" "$TARGET/.claude-home"
mkdir -p "$TARGET/docs/tasks/"{backlog,next,doing,review,done} \
  "$TARGET/docs/plans" "$TARGET/.claude-home/sessions"

DONE_WHEN='## Done when (automated)

- [ ] The thing works `bash t.sh`'
PROOF='## Completed

**Proof**: 2026-01-01 · bash t.sh · pass'

# task STAGE ID [HEADER_LINES] [BODY]
task() {
  local stage="$1" id="$2" head="${3:-}" body="${4:-}"
  {
    printf '# Task %s: member %s\n\n**Depends on**: none\n' "$id" "$id"
    if [ -n "$head" ]; then printf '%s\n' "$head"; fi
    printf '\n%s\n' "$DONE_WHEN"
    if [ -n "$body" ]; then printf '\n%s\n' "$body"; fi
  } > "$TARGET/docs/tasks/$stage/${id}-member.md"
}

# plan ID LATCH TITLE MEMBER...
plan() {
  local id="$1" latch="$2" title="$3"; shift 3
  {
    printf '# Plan %s: %s\n\n**Status:** %s\n\n## Goal\n\nG1. Exercise one plan word.\n\n## Member tasks\n\n' \
      "$id" "$title" "$latch"
    local m; for m in "$@"; do printf -- '- #%s — member %s\n' "$m" "$m"; done
  } > "$TARGET/docs/plans/${id}-board.md"
}

# ── words ────────────────────────────────────────────────────────────
plan 1 DRAFT "Draft plan" 10;            task backlog 10
plan 2 READY "Scoped plan" 20;           task backlog 20
plan 3 STARTED "Started plan" 30 31;     task next 30; task next 31
plan 4 STARTED "Running plan" 40 41;     task doing 40 "**Crew**: runner"; task next 41
plan 5 STARTED "Budget stop" 50 51;      task review 50 "" "$PROOF"
task next 51 "" "## Outcome
**Result**: budget
**Reason**: hit its budget cap: raise BUDGET_WORK or split the task"
plan 6 STARTED "Dependency wait" 60 61;  task review 60 "" "$PROOF"
task next 61; sed -i.bak 's/^\*\*Depends on\*\*: none/**Depends on**: 99/' "$TARGET/docs/tasks/next/61-member.md"
task backlog 99                          # outside any plan: the wait
plan 7 STARTED "Held fix" 70;            task review 70 "**Held**: fix #71" "$PROOF"
task backlog 71 "**Fixes**: #70"
plan 8 STARTED "Landed plan" 80 81;      task review 80 "" "$PROOF"; task review 81 "" "$PROOF"
plan 9 STARTED "Signed-off plan" 90;     task done 90

# ── causes that need the person ───────────────────────────────────────────────────
plan 10 STARTED "Failed run" 100;        task doing 100 "" "## Outcome
**Result**: failed
**Reason**: CLI exited 1"
plan 11 STARTED "Stalled claim" 110;     task doing 110
plan 12 STARTED "Sent back twice" 120;   task next 120 "**Reworked**: 2" "## Rework (round 2)

**Why:** The login test still fails on an empty password."
plan 13 STARTED "Held task" 130 131;     task next 130
sed -i.bak 's/^\*\*Depends on\*\*: none/**Depends on**: 131/' "$TARGET/docs/tasks/next/130-member.md"
task backlog 131 "**Owner**: human
**Safety hold**: Which port does the server use?"
plan 14 STARTED "Missing member" 140 141; task review 140 "" "$PROOF"
plan 15 STARTED "No proof" 150;          task review 150

rm -f "$TARGET"/docs/tasks/*/*.bak

# The live session that holds plan 4's #40 (lib.sh sprintbias_crew_live reads
# this registry).
here="$(cd "$TARGET" && pwd -P)"
printf '{"pid":%s,"cwd":"%s","kind":"interactive","name":"runner","status":"busy"}\n' \
  "$SEED_PID" "$here" > "$TARGET/.claude-home/sessions/$SEED_PID.json"

find "$TARGET/docs/plans" "$TARGET/docs/tasks" -type f -exec touch -t 202601010000 {} +
