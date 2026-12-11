#!/usr/bin/env bash
# Test: the finishing rule (plan 32). One rule, stated once in lib.sh
# (sprintbias_assume_rule) and carried by every prompt that can stop work or
# ask the person: decide, record `- Decided: X, because Y`, keep going; ask only
# goal questions in a live conversation; a call only the person can make holds
# the task in next/ on their decision task (task 715 retired blocked/). Fast
# mode adds reach only (sprintbias_fast_rules).
#
# Pure text checks plus prompt renders in a sandbox; no live AI. Discovered by
# run-all.sh. Later plan-32 tasks add their surfaces below.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
# Here-string, not a pipe: grep -q exits on the first match, and under pipefail
# the writer's SIGPIPE on a large body would read as a miss.
# Whitespace runs collapse on both sides, so a needle wrapped across lines must
# match as one phrase (grep -F reads each needle line as its own pattern).
_flat() { tr -s '[:space:]' ' ' <<<"$1" | sed 's/ $//'; }
_found() { local n; n="$(_flat "$2")"; grep -qF -- "$n" <<<"$(_flat "$1")"; }
has()  { if _found "$2" "$3"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if _found "$2" "$3"; then bad "$1 (found: $3)"; else ok "$1"; fi; }

rule()  { (cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_assume_rule'); }
fastr() { (cd "$ROOT" && SPRINTBIAS_FAST="$1" bash -c 'source docs/sprintbias/lib.sh; sprintbias_fast_rules'); }

# ── 424: one finishing rule; fast adds reach only ────────────────────
echo "Finishing rule (lib.sh)"
R="$(rule)"
has   "rule: decide by best practice"      "$R" "best practice, good security, elegant code and the"
has   "rule: Decided bullet form"          "$R" "  - Decided: X, because Y"
has   "rule: Decided during work"          "$R" "### Decided under ## Completed"
has   "rule: person-only assumption"       "$R" "Name that assumption under ### Assumptions"
has   "rule: change a call with newtask"   "$R" './sprint.sh newtask "<the change you want>"'
has   "rule: person-only check → Signoff"  "$R" "## Signoff (human)"
has   "rule: ask only in a live conversation" "$R" "only in a live conversation"
has   "rule: only goal-changing questions" "$R" "changes
  the goal or the result"
has   "rule: one-keystroke form"           "$R" "1/2/3 with one marked (suggested)"
has   "rule: go on with the suggested option" "$R" "Go on
  with the suggested option meanwhile"
has   "rule: headless decides"             "$R" "Without a conversation, decide."
has   "rule: within policy, fix and keep going" "$R" "Within policy and permission, fix it and keep going"
has   "rule: missing access builds to a stub" "$R" "missing access is built to a stub,
  the person's step filed as an **Owner**: human task"
lacks "rule: no blocked/ route"            "$R" "blocked/"
has   "rule: tool idea → newtask"          "$R" 'A tool or process idea becomes ./sprint.sh newtask'
lines="$(printf '%s\n' "$R" | wc -l | tr -d ' ')"
# 22: task 443 added the build-in-class / filed-scope-out lines.
# 30: task 452 added the Consequence rule after the Decided bullet.
# 31: a built task's ### Decided restates its planned calls (one set per task).
if [ "$lines" -le 31 ]; then ok "rule: short (<= 31 lines, got $lines)"; else bad "rule: short (<= 31 lines, got $lines)"; fi
has   "rule: design choice in class is built" "$R" "Decide and build each design choice inside the example's class"
has   "rule: scope-out names its task"      "$R" "- Decided: X is out of scope, because Y; filed as #N"
F="$(fastr on)"
has   "fast: adds reach"                   "$F" "Fast mode adds reach:"
lacks "fast: no second decide rule"        "$F" "Decided:"
if [ -z "$(fastr off)" ]; then ok "fast: empty when off"; else bad "fast: empty when off"; fi
LIB="$(cat "$SB/lib.sh")"
for gone in "goal-shaping item waits" "write the question into the task file" \
            "product/scope fork for the human"; do
    lacks "lib.sh: no \"$gone\"" "$LIB" "$gone"
done
G="$(cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh; sprintbias_grounding_rule')"
has   "grounding: scope conflict is decided" "$G" "decided like any call"
BG="$(cat "$ROOT/docs/sprintbias/guides/build.md")"
has   "build.md: follows a standard"      "$BG" "A rule exists: follow it."
has   "build.md: improves an unclear one" "$BG" "leaves the case out: improve it."
has   "build.md: writes a missing one"    "$BG" "No rule exists, or the map leaves the layer out: name docs/sprintbias/standards/<layer>/"
D="$(cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; p="/^sprintbias_doc_sync_rule() {/,/^}/p"; eval "$(sed -n "$p" docs/sprintbias/scripts/work.sh)"; sprintbias_doc_sync_rule')"
has   "doc sync: a written standard ships with the task" "$D" "under **Standards:** is part of this task"
CB="$(cat "$SB/scripts/chat-bugs.sh")"
has   "chat bugs: verdict names the standard"   "$CB" "STANDARD: <"
has   "chat bugs: a decision waits as an open question" "$CB" "### Questions for the developer"
has   "chat bugs: convert carries the standard" "$CB" "**Standard:** %s"
has   "chat bugs: a fixed report names evidence" "$CB" "for FIXED, the evidence"

DOC="$(cat "$ROOT/DOCUMENTATION.md")"
has   "manual: chat asks, work finishes"  "$DOC" "**Chat asks; work finishes.**"
FASTSEC="$(awk '/^### Fast mode/{f=1;next} f&&/^## /{exit} f' "$ROOT/DOCUMENTATION.md")"
has   "manual: fast adds reach"            "$FASTSEC" "Fast mode adds reach"
lacks "manual: fast section has no second question rule" "$FASTSEC" "Ask only goal questions"
lacks "manual: no one-at-a-time rule"      "$DOC" "Raise decisions one at a time"


# ── 425: the gate's question procedure is the finishing rule ─────────
echo "Gate contract (gate-lib.sh)"
gate_contract() {
    (cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh
        SPRINTBIAS_GATE_ORIENT=""; SPRINTBIAS_GATE_SPRINT_BLOCK=""; sprintbias_gate_contract T.md')
}
GC_ERR="$(gate_contract 2>&1 >/dev/null)"
GC="$(gate_contract 2>/dev/null)"
if [ -z "$GC_ERR" ]; then ok "gate: renders with nothing on stderr"; else bad "gate: renders with nothing on stderr ($GC_ERR)"; fi
has   "gate: carries the finishing rule"   "$GC" "$(rule | sed -n 1p)"
has   "gate: literal Decided format"       "$GC" "Decided: X, because Y"
has   "gate: decide each question"         "$GC" "Questions in the gate: decide each one."
has   "gate: READY needs the None line"    "$GC" "None — task is fully defined."
has   "gate: person-only call = decision task" "$GC" "A decision only the person can make (it changes the goal or the result, and no
reasonable default exists)"
has   "gate: decision holds the task in next/" "$GC" "person's decision task in this plan, and this task waits on it in next/."
lacks "gate: no BLOCKED verdict"           "$GC" "BLOCKED —"
for gone in "GET the answer" "Bar for an open question" "(Suggestion: [pick and why])" \
            "needs a decision or clarification before work can start"; do
    lacks "gate: no \"$gone\"" "$GC" "$gone"
done
qlines="$(printf '%s\n' "$GC" | awk '/^Questions in the gate:/{f=1} f&&/^$/{exit} f' | wc -l | tr -d ' ')"
if [ "$qlines" -le 12 ]; then ok "gate: question procedure <= 12 lines ($qlines)"; else bad "gate: question procedure <= 12 lines ($qlines)"; fi
glines="$(printf '%s\n' "$GC" | wc -l | tr -d ' ')"
# 240 lines before plan 32 (orientation and sprint index left out).
if [ "$glines" -le 210 ]; then ok "gate: contract at least 30 lines shorter ($glines)"; else bad "gate: contract at least 30 lines shorter ($glines)"; fi


# ── 426: work prompts carry the rule once and no fork-stop ───────────
echo "Work prompts (work.sh)"
W_SB="$(mktemp -d)"
trap 'rm -rf "$W_SB"' EXIT
mkdir -p "$W_SB"/docs/tasks/{next,doing,review,backlog,done} "$W_SB/docs/tmp"
cat > "$W_SB/stub" <<'STUB'
#!/usr/bin/env bash
while [ $# -gt 0 ]; do case "$1" in -p) printf '%s' "$2" > docs/tmp/prompt.txt; shift 2 ;; *) shift ;; esac; done
. "$STUB_LIB" --stub; stub_end
STUB
chmod +x "$W_SB/stub"
seed_task() { printf '# Task 100: Thing\n\nDo it.\n\n## Questions\n\n**Status: READY**\n' > "$W_SB/docs/tasks/next/100-thing.md"; }
seed_task
(cd "$W_SB" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$W_SB/stub" NO_COLOR=1 \
    bash "$SB/scripts/work.sh" </dev/null >/dev/null 2>&1) || true
WX="$(cat "$W_SB/docs/tmp/prompt.txt" 2>/dev/null || true)"
rm -f "$W_SB"/docs/tasks/*/*.md; seed_task
WO="$(cd "$W_SB" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=claude-code NO_COLOR=1 bash "$SB/scripts/work.sh" </dev/null 2>&1 || true)"
WS="$(cd "$W_SB" && SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 bash "$SB/scripts/work.sh" </dev/null 2>&1 || true)"
HEAD1="$(rule | sed -n 1p)"  # sed reads it all: head -1 can SIGPIPE the rule under pipefail
for pair in "exec:$WX" "orchestrated emit:$WO" "sequential emit:$WS"; do
    label="${pair%%:*}"; body="${pair#*:}"
    n="$(printf '%s\n' "$body" | grep -cxF -- "$HEAD1" || true)"
    if [ "$n" = 1 ]; then ok "work $label: finishing rule once"; else bad "work $label: finishing rule once (got $n)"; fi
    for gone in "Product/scope fork" "product/scope fork" "pick a sensible default" \
                "A person-only check never holds a task" "Choose best practice and finish"; do
        lacks "work $label: no \"$gone\"" "$body" "$gone"
    done
done
has   "work emit: a decision returns to next/" "$WO" "**Result**: decision (a call only the
      person can make) → keep that Outcome and git mv it to docs/tasks/next/"
for pair in "exec:$WX" "orchestrated emit:$WO" "sequential emit:$WS"; do
    lacks "work ${pair%%:*}: no blocked/ route" "${pair#*:}" "docs/tasks/blocked"
done
lacks "work nudge: no person's-decision stop" "$(sed -n '/^_NUDGE=/,/"$/p' "$SB/scripts/work.sh")" "person's decision"
has   "work emit: stopped short stays in doing/" "$WO" "leave it in docs/tasks/doing/"
has   "proof rule: a person-only call ends in a decision Outcome" "$(cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_proof_rule')" "A call only the person can make: ## Outcome, **Result**: decision, **Reason**: <the question>. Stop."

# Breaker (426): many tasks and fast mode still carry the rule and its one
# stop once; no spelling of a person-decision stop in any work prompt,
# including the retry nudge run.
rm -f "$W_SB"/docs/tasks/*/*.md
for i in 101 102 103; do printf '# Task %s: T\n\nDo it.\n\n## Questions\n\n**Status: READY**\n' "$i" > "$W_SB/docs/tasks/next/$i-t.md"; done
STOPRE='then stop|needs? (a |a person.s |your |the )?(human|person|decision)|human rewrite|product/scope'
for fast in off on; do
    for prov in claude-code generic; do
        body="$(cd "$W_SB" && SPRINTBIAS_FAST=$fast SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=$prov NO_COLOR=1 bash "$SB/scripts/work.sh" </dev/null 2>&1 || true)"
        n="$(printf '%s\n' "$body" | grep -cxF -- "$HEAD1" || true)"
        s="$(printf '%s\n' "$body" | grep -c '^A call only the person can make' || true)"
        if [ "$n" = 1 ] && [ "$s" = 1 ]; then ok "work emit 3 tasks fast=$fast $prov: rule and stop once"; else bad "work emit 3 tasks fast=$fast $prov: rule and stop once (rule $n, stop $s)"; fi
        if _flat "$body" | grep -qiE "$STOPRE"; then bad "work emit fast=$fast $prov: no person-decision stop"; else ok "work emit fast=$fast $prov: no person-decision stop"; fi
    done
done
cat > "$W_SB/stub2" <<'STUB'
#!/usr/bin/env bash
p=""; while [ $# -gt 0 ]; do case "$1" in -p) p="$2"; shift 2 ;; *) shift ;; esac; done
n=$(ls docs/tmp/p.*.txt 2>/dev/null | wc -l | tr -d ' '); printf '%s' "$p" > "docs/tmp/p.$n.txt"
. "$STUB_LIB" --stub; stub_end
STUB
chmod +x "$W_SB/stub2"
rm -f "$W_SB"/docs/tasks/*/*.md; seed_task
(cd "$W_SB" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$W_SB/stub2" NO_COLOR=1 bash "$SB/scripts/work.sh" </dev/null >/dev/null 2>&1) || true
if [ -f "$W_SB/docs/tmp/p.1.txt" ]; then ok "work exec: retry nudge run rendered"; else bad "work exec: retry nudge run rendered"; fi
for f in "$W_SB"/docs/tmp/p.*.txt; do
    if _flat "$(cat "$f")" | grep -qiE "$STOPRE"; then bad "work exec $(basename "$f"): no person-decision stop"; else ok "work exec $(basename "$f"): no person-decision stop"; fi
done
# --drift is retired (#634): the gate and the worker read the code first.
DR="$(cd "$W_SB" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$W_SB/stub2" NO_COLOR=1 bash "$SB/scripts/work.sh" --drift </dev/null 2>&1 || true)"
has   "work --drift: retired, an unknown argument" "$DR" "Unknown argument: --drift"


# ── 430: chat guidance interviews; work guidance decides ──────
echo "AI guidance (ai/)"
CV="$(cat "$SB/ai/conversation.md")"
has   "conversation: one issue at a time"  "$CV" "## Many decisions: one issue at a time"
has   "conversation: ask and wait"         "$CV" "End with the question
   and wait."
has   "conversation: (suggested) pick"     "$CV" "(suggested)"
has   "conversation: self-settled calls recorded" "$CV" '`- Decided: X, because Y`'
has   "conversation: recap ends with the next command" "$CV" "end with
the exact next command"
TC="$(cat "$SB/ai/task-creation.md")"
has   "task-creation: questions become instructions" "$TC" "### Questions become instructions"
has   "task-creation: dependent is not blocked" "$TC" "A task waiting on them is dependent, not blocked"
lacks "task-creation: no Q&A interview (decide and record wins)" "$TC" "## The Q&A Process"
has   "task-creation: open question never holds work" "$TC" "work\` takes the
suggestion as the answer"
lacks "task-creation: no open-questions-block" "$TC" "Open questions keep the task **BLOCKED**"


# ── 431: chat sessions ask; plan think and crew decide ───────────────
echo "Interactive prompts (chat, chat plan, chat sprint, plan think, crew)"
IB="$(mktemp -d)"
trap 'rm -rf "$W_SB" "$IB"' EXIT
mkdir -p "$IB/docs/tasks"/{backlog,next,doing,review,done} "$IB/docs/plans" "$IB/docs/crew" "$IB/docs/tmp"
cp -R "$SB" "$IB/docs/sprintbias"; cp "$ROOT/sprint.sh" "$IB/"
cp "$ROOT/docs/crew/.TEMPLATE-crew.md" "$IB/docs/crew/"
rm -f "$IB/docs/sprintbias.local.conf"
printf '# Task 100: Thing\n\n**Plan**: 1\n\n## Problem\n\nX\n' > "$IB/docs/tasks/backlog/100-thing.md"
printf '# Task 101: Queued\n\n**Plan**: none\n\n## Problem\n\nY\n' > "$IB/docs/tasks/next/101-queued.md"
printf '# Plan 1: P\n\n**Status:** DRAFT\n\n## Goal\n\nG\n\n## Member tasks\n\n- #100 — Thing\n' > "$IB/docs/plans/1-p.md"
(cd "$IB" && git init -q)
iemit() {  # iemit ARGS… → the emitted prompt (fast off)
    (cd "$IB" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        SPRINTBIAS_FAST=off SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=claude ./sprint.sh "$@" </dev/null 2>&1) || true
}
(cd "$IB" && ./sprint.sh crew add dill "Finds and fixes bugs" >/dev/null 2>&1; ./sprint.sh crew add lead "Orchestrates" --lead >/dev/null 2>&1) || true
PCHAT="$(iemit chat 100)"
PPLAN="$(iemit chat plan 1)"
PSPRINT="$(iemit chat)"
PTHINK="$(iemit plan think 1)"
PMEM="$(iemit crew dill 100)"
PORCHA="$(iemit crew lead plan:1)"
PSETUP="$(iemit crew setup)"
# work-side sessions make best-practice calls: they carry the finishing rule.
for pair in "plan think:$PTHINK" "crew member:$PMEM" "crew lead:$PORCHA" "crew setup:$PSETUP"; do
    label="${pair%%:*}"; body="${pair#*:}"
    has "$label: carries the finishing rule" "$body" "$HEAD1"
done
# chat sessions dig into questions with the person: no finishing rule, Q&A kept.
for pair in "chat:$PCHAT" "chat plan:$PPLAN" "chat sprint:$PSPRINT"; do
    label="${pair%%:*}"; body="${pair#*:}"
    lacks "$label: no finishing rule (chat asks)" "$body" "$HEAD1"
done
has   "chat: one question, wait"            "$PCHAT" "One message, one issue"
has   "chat: done changes read Fixed:"       "$PCHAT" "Fixed: <what changed>"
has   "chat plan: done changes read Fixed:"  "$PPLAN" "Fixed: <what changed>"
has   "crew lead: starts without waiting"     "$PORCHA" "this message is the go-ahead"
has   "crew member: starts without waiting"   "$PMEM" "this message is the go-ahead"
has   "chat: questions become instructions" "$PCHAT" "write the answer into the body at once, delete the question it answers"
has   "chat: chat is where questions get dug into" "$PCHAT" "talking a task through with the colleague who wrote it"
has   "chat: closes with the next command"  "$PCHAT" "end with the next command, usually ./sprint.sh work 100"
has   "chat: open question keeps its suggestion" "$PCHAT" "that work takes as the answer"
has   "chat: demote only when it cannot start" "$(cat "$SB/scripts/chat.sh")" "RETURN TO BACKLOG only when the task has no reasonable reading yet"
has   "chat plan: focused Q&A"              "$PPLAN" "Through focused Q&A"
has   "chat plan: one question, wait"       "$PPLAN" "One question at a time; wait for the answer."
has   "chat plan: ends with work plan"      "$PPLAN" "end with the next command: './sprint.sh work plan 1'"
has   "chat sprint: the person answers"     "$PSPRINT" "An open question: let the person answer"
has   "chat sprint: ends with next commands" "$PSPRINT" "its next command in full"
lacks "chat sprint: no keep-BLOCKED-while-open" "$PSPRINT" "remains open, keep the task BLOCKED"
has   "plan think: records calls in the plan" "$PTHINK" "under a ## Decided heading in"
has   "plan think: holds only goal questions" "$PTHINK" "HOLD a finding only when its answer changes the plan's goal"
lacks "plan think: no hold-for-the-human list" "$PTHINK" "genuinely their call"
lacks "crew lead: no one-at-a-time decisions" "$PORCHA" "Raise decisions for the human one at a time"
has   "crew lead: closes with the calls"   "$PORCHA" 'then the crew'"'"'s calls (each - Decided: line; ./sprint.sh newtask "<the change you want>" changes one)'
has   "crew lead: closes with the plan's sign-off" "$PORCHA" "ending in one sign-off: ./sprint.sh ship plan:1."
lacks "crew: no ask-the-human for a target" "$(cat "$SB/scripts/crew.sh")" "ask the human which plan to lead"

# ── 436/715: unready work is UNDEFINED, a person-only call is a decision ──
echo ""
echo "Five states: undefined → backlog, a person's call holds next/ (436, 715)"
CF="$(cat "$SB/scripts/chat-folder.sh")"
has   "sweep: UNDEFINED = no reasonable reading" "$CF" "UNDEFINED = too thin to act on yet, or no reasonable reading of it; name the next step: ./sprint.sh chat <id>."
has   "sweep: open choice is decided"       "$CF" "An open choice with a reasonable pick is READY: decide it and record it in the task's ## Notes as '- Decided: X, because Y'"
has   "sweep: missing access builds to a stub" "$CF" "Access or credentials only the person holds: build to a stub and file the person's step as an **Owner**: human task."
has   "sweep verdict: UNDEFINED = too thin" "$CF" "- UNDEFINED: Too thin to act on yet"
has   "sweep verdict: open choice → READY + Decided" "$CF" "An open choice, open question or contradiction with a reasonable pick: decide it and say READY"
lacks "sweep: no unresolved-choice block"   "$CF" "unresolved choice, open question, contradiction"
# [w] writes the sweep's Decided call into ## Notes before the gate runs.
eval "$(sed -n '/^record_decided()/,/^}/p' "$SB/scripts/chat-folder.sh")"
_rd="$IB/rd-task.md"
printf '# Task 9: x\n\n## Notes\n\n- hint\n\n## Questions\n\nNone\n' > "$_rd"
record_decided "$_rd" "Work it: '- Decided: use the blue theme, because it's the house style' to record in ## Notes." >/dev/null
has   "sweep [w]: records the Decided line" "$(cat "$_rd")" "- Decided: use the blue theme, because it's the house style"
has   "sweep [w]: line sits in ## Notes"    "$(awk '/^## Notes/{f=1} /^## Questions/{f=0} f' "$_rd")" "- Decided: use the blue"
record_decided "$_rd" "Move it to next/ via the gate." >/dev/null
has   "sweep [w]: no Decided, file unchanged" "$(grep -c 'Decided' "$_rd")" "1"
has   "status: next counts the held tasks"  "$(cat "$ROOT/sprint.sh")" 'ready to work (%s held on your decision)'
lacks "status: no Blocked row"              "$(cat "$ROOT/sprint.sh")" 'Blocked (cannot start):'
GT="$(cat "$SB/scripts/gate-lib.sh")"
has   "gate: held label names the decision and its sign-off" "$GT" '— held on #$SPRINTBIAS_GATE_HELD, a decision only you can make → answer it, then ./sprint.sh ship --accept $SPRINTBIAS_GATE_HELD'
has   "gate: no test → backlog/ names chat <id>" "$GT" '⊘ backlog/: $name — Done when names no test or command → ./sprint.sh chat ${name%%-*}'
LP="$(cat "$SB/scripts/pipeline.sh")"
has   "work: a hold names its reason and work <id>" "$LP" 'stopped short twice ($_strike) — read its log, then: ./sprint.sh work $(task_id "$_name")'
has   "help/status: next names the held count" "$(cat "$SB/help/status.md")" "next (ready to work; K held on your decision)"
has   "help/chat: cannot start"             "$(cat "$SB/help/chat.md")" "means *this* task cannot start"
HW="$(tr '\n' ' ' < "$SB/help/work.md")"
has   "help/work: finish-first decides"     "$HW" 'records each open call as `- Decided: X, because Y` under `### Decided` in `## Completed`, and finishes.'
has   "help/work: a decision waits in next/" "$HW" "**Result**: decision → next/, waiting on your decision task"
lacks "help/work: no human-decision stop"   "$HW" "human decision"
has   "help/chat: piped run is one pass"     "$(cat "$SB/help/chat.md")" "Piped, CI, or another CLI: one refinement pass"
# Guard: the old meaning of blocked/ stays gone from every shipped surface.
# Each file is read with whitespace collapsed, so a phrase wrapped across lines
# is caught too.
_old="$(cd "$ROOT" && find docs/sprintbias sprint.sh DOCUMENTATION.md GETSTARTED.md docs/guides/command-matrix.md \
    -type f ! -path '*/tests/*' ! -path '*/__pycache__/*' ! -name '*.pyc' -print0 \
  | xargs -0 perl -0ne 's/\s+/ /g; while (/(decisions? ?(?:or|\/) ?clarifications?|needs? (?:a |a person.s |your )?decision|waiting on a decision|owes a decision|scope fork|not defined well enough)/gi) { print "$ARGV: $1\n" }' || true)"
if [ -z "$_old" ]; then ok "no old blocked/ meaning in docs/sprintbias, sprint.sh, DOCUMENTATION.md, GETSTARTED.md, command-matrix"
else bad "old blocked/ meaning found:"; printf '%s\n' "$_old" | sed 's/^/    /'; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
