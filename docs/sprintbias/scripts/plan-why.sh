#!/usr/bin/env bash
# plan-why.sh — read-only AI diagnosis of hang-ups plan check cannot explain.
# Note: kept for the coming plan fix command; no caller until then.
# See: ./sprint.sh help plan
#
# Reached from plan-check.sh, never typed: it reads one hang-up per stdin line,
# "PLAN_ID|ID|evidence paths|what the files show", gathers the facts a shell
# can (each task's last commits, the live sessions for a stalled claim), and
# hands them to one read-only session (ai/plan-why.md). Two or more hang-ups
# fan out: one subagent each, in parallel. It edits no files: read tools only,
# plan permission mode, and fast mode held off so --skip-permissions never
# lifts that.

set -euo pipefail

# Read-only: fast mode would add --skip-permissions, which outranks plan mode.
export SPRINTBIAS_FAST=off

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

items=""; n=0; stalled=0
while IFS= read -r line; do
  [ -n "$line" ] || continue
  # Free text is the last field, so a '|' inside it stays in "what".
  IFS='|' read -r plan id evidence what <<<"$line"
  n=$((n + 1))
  case "$what" in stalled:*) stalled=1 ;; esac
  task="${evidence%% *}"
  commits="$(git log -3 --format='%h %ad %s' --date=short -- "docs/tasks/*/$(basename "$task")" 2>/dev/null || true)"
  items="${items}
- Plan ${plan}, task #${id}: ${what}
  Read: ${evidence}${commits:+
  Last commits touching it:
$(printf '%s\n' "$commits" | sed 's/^/    /')}"
done

[ "$n" -gt 0 ] || exit 0

# A stalled claim may still have a session working it: list the live ones.
sessions=""
if [ "$stalled" -eq 1 ] && [ -f "$_SPRINTBIAS_LIB_DIR/scripts/agents.py" ] && command -v python3 >/dev/null 2>&1; then
  sessions="$(python3 "$_SPRINTBIAS_LIB_DIR/scripts/agents.py" --local 2>/dev/null | head -40 || true)"
fi

fanout="Diagnose each hang-up yourself, one after another."
if [ "$n" -ge 2 ]; then
  fanout="$(sprintbias_subagent_spawn_phrase "each hang-up below, ALL IN PARALLEL (every launch in one message)"). Give each subagent this whole brief and its one hang-up; it reads, diagnoses, and returns only its block in the output format. $(sprintbias_subagent_no_nest) Where you cannot launch subagents, diagnose each yourself, one after another. Print every block: ${n} in all."
fi

prompt="Diagnose why these plan members are hung up. The deterministic sweep (./sprint.sh plan check) found each one and could not tell why from the files.
${fanout}

Hang-ups (${n}):${items}
${sessions:+
Live AI sessions on this machine (a stalled claim whose holder still runs is not stalled):
${sessions}
}"

_MODEL="$(sprintbias_tier_model AUDIT)"
_model_args=()
[ -n "$_MODEL" ] && _model_args=(--model "$_MODEL")

# One -p prompt: a headless run takes its whole brief there.
sprintbias_run -p "$(sprintbias_orient)

$(cat "$_SPRINTBIAS_LIB_DIR/ai/plan-why.md")

${prompt}" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Grep,Glob,Task,Agent" \
  --permissions "plan" \
  --max-turns 60
