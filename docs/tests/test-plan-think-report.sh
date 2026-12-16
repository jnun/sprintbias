#!/usr/bin/env bash
# Test: plan think ends with a change report (task 437).
# Drives plan-think.sh in exec mode through a stub CLI that edits, creates,
# moves and deletes fixture files in a temp project, then checks the report the
# script builds from its own before/after snapshot — no real AI provider runs.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SCRIPT="$SB_SRC/docs/sprintbias/scripts/plan-think.sh"

has() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected '$needle')"; FAIL=$((FAIL + 1))
    fi
}
lacks() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF -- "$needle" <<<"$haystack"; then
        echo "  FAIL: $desc (unexpected '$needle')"; FAIL=$((FAIL + 1))
    else
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    fi
}
ok() {
    local desc="$1"; shift
    if "$@"; then echo "  PASS: $desc"; PASS=$((PASS + 1))
    else echo "  FAIL: $desc"; FAIL=$((FAIL + 1)); fi
}

TMP=""
trap 'rm -rf "$TMP"' EXIT

# setup -> fresh project in $P: plan 1 with members #100–#104, committed, then
# #103 and #104 dirtied before the run (the pass touches only #104 further).
setup() {
    rm -rf "$TMP"; TMP="$(mktemp -d)"; P="$TMP/proj"
    mkdir -p "$P/docs/tasks"/{backlog,next,doing,review,done} "$P/docs/plans" "$P/docs/tmp"
    printf '# Plan 1: P\n\n**Status:** DRAFT\n\n## Goal\n\nG\n\n## Member tasks\n\n- #100 — A\n- #101 — B\n- #102 — C\n- #103 — D\n- #104 — E\n' > "$P/docs/plans/1-p.md"
    for n in 100 101 102 103 104; do
        printf '# Task %s: T\n\n**Touching:** src/t%s.sh\n\n## Problem\n\nX\n' "$n" "$n" > "$P/docs/tasks/backlog/$n-t$n.md"
    done
    (cd "$P" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)
    printf 'dirty before\n' >> "$P/docs/tasks/backlog/103-t103.md"
    printf 'dirty before\n' >> "$P/docs/tasks/backlog/104-t104.md"

    STUB="$TMP/stub-cli"
    cat > "$STUB" <<'STUBEOF'
#!/usr/bin/env bash
# Stub agent: save the prompt it receives, act on the plan think fixture per
# STUB_MODE, then exit. A second call is the follow-up pass: it makes no fixture
# edits, saves its prompt as stub-prompt-2.txt, and in mode gaps fills the
# analysis (gaps-stay leaves it as it was).
calls=$(( $(cat docs/tmp/stub-calls 2>/dev/null || echo 0) + 1 )); echo "$calls" > docs/tmp/stub-calls
_p=docs/tmp/stub-prompt.txt; [ "$calls" -gt 1 ] && _p="docs/tmp/stub-prompt-$calls.txt"
while [ "$#" -gt 0 ]; do
    [ "$1" = "-p" ] && { printf '%s' "$2" > "$_p"; break; }
    shift
done
review() {  # review full|thin -> the analysis; thin has a bare yes and no Build line for #103
    cat > docs/tmp/plan-think-1.md <<'REVIEW'
1. **Product**
The big problem: P. Laid out: yes, one chain. Solves it: yes. Best ways: yes.

2. **Reality check**
- #100 — KEEP — x.sh:1
- #101 — KEEP — x.sh:2
- #103 — KEEP — x.sh:3
- #104 — TRIM — x.sh:4
- #200 — KEEP — new delta

3. **Build**
REVIEW
    if [ "$1" = thin ]; then
        echo '- #100 — elegant: yes · efficient: yes, one file · provable: yes, t.sh · antifragile: yes, bad input prints one line' >> docs/tmp/plan-think-1.md
    else
        echo '- #100 — elegant: yes, reuses x.sh · efficient: yes, one file · provable: yes, t.sh · antifragile: yes, bad input prints one line' >> docs/tmp/plan-think-1.md
        echo '- #103 — elegant: yes, one helper · efficient: yes, one file · provable: yes, t.sh · antifragile: yes, re-run is safe' >> docs/tmp/plan-think-1.md
    fi
    cat >> docs/tmp/plan-think-1.md <<'REVIEW'
- #101 — elegant: yes, reuses y.sh · efficient: yes, one file · provable: yes, t.sh · antifragile: yes, a crash leaves it in doing/
- #104 — elegant: changed, one rule · efficient: yes, one file · provable: yes, t.sh · antifragile: yes, missing tool warns
- #200 — elegant: yes, builds on #101 · efficient: yes, small · provable: yes, t.sh · antifragile: yes, idempotent

4. **What changed**
- `docs/plans/1-p.md` — Goal reworded; #200 added to members (step: question)
- docs/tasks/backlog/200-delta.md — delta for #101 (step: simplify)
- docs/tasks/next/101-t101.md — moved to next (step: delete)
- docs/tasks/backlog/104-t104.md: Done when sharpened

5. **Deleted**
- none
REVIEW
    echo "PLAN THINK COMPLETE — plan 1, 3 members aligned" >> docs/tmp/plan-think-1.md
}
if [ "$calls" -gt 1 ]; then
    [ "${STUB_MODE:-}" = gaps ] && review full
    exit 0
fi
sed -i.bak 's/^G$/Goal reworded/' docs/plans/1-p.md && rm -f docs/plans/1-p.md.bak
printf -- '- #200 — Delta\n' >> docs/plans/1-p.md
printf '# Task 200: Delta\n\n**Touching:** src/t200.sh\n\n## Problem\n\nNew\n' > docs/tasks/backlog/200-delta.md
mv docs/tasks/backlog/101-t101.md docs/tasks/next/101-t101.md
rm docs/tasks/backlog/102-t102.md
printf 'pass edit\n' >> docs/tasks/backlog/104-t104.md
case "${STUB_MODE:-complete}" in
    complete|held) review full ;;
    gaps|gaps-stay) review thin ;;
    partial) review full; sed -i.bak '/^PLAN THINK COMPLETE/d' docs/tmp/plan-think-1.md && rm -f docs/tmp/plan-think-1.md.bak ;;
    fail) exit 3 ;;
esac
if [ "${STUB_MODE:-}" = held ]; then
    printf '# Plan 1 — decisions\n\n- [ ] Plan: goal? — suggested: yes\n' > docs/tmp/plan-1_discuss.md
fi
exit 0
STUBEOF
    chmod +x "$STUB"
}

# shape_fixture -> make #100 field-shaped (migration + rule change + UI + a
# sweep of all suites), give #100 and #103 a shared Touching file, and put a
# flagged member #105 in doing/. Only the prompt cases use it.
shape_fixture() {
    cat > "$P/docs/tasks/backlog/100-t100.md" <<'T100'
# Task 100: Add a nickname field

**Touching:** app/models/user.rb, app/views/profile.html

## Problem

Users need a nickname column with a validation rule shown on the profile screen.

## Done when (automated)

- [ ] A migration adds the nickname column
- [ ] The validation rule rejects blank nicknames
- [ ] The profile screen shows the nickname
- [ ] Update all existing suites for the new field
T100
    printf '# Task 103: T\n\n**Touching:** app/models/user.rb\n\n## Problem\n\nX\n' > "$P/docs/tasks/backlog/103-t103.md"
    sed 's/^# Task 100:.*/# Task 105: Doing nickname/' "$P/docs/tasks/backlog/100-t100.md" > "$P/docs/tasks/doing/105-t105.md"
    printf -- '- #105 — F\n' >> "$P/docs/plans/1-p.md"
}

run() {  # run MODE -> output of plan think 1 (exit code in RC), prompt in PROMPT
    RC=0
    rm -f "$P/docs/tmp/stub-prompt.txt" "$P/docs/tmp/stub-prompt-2.txt" "$P/docs/tmp/stub-calls"
    OUT="$(cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        STUB_MODE="$1" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_FAST=off \
        bash "${RUN_SCRIPT:-$SCRIPT}" 1 </dev/null 2>&1)" || RC=$?
    PROMPT="$(cat "$P/docs/tmp/stub-prompt.txt" 2>/dev/null || true)"
    REPORT="$(cat "$P/docs/tmp/plan-think-1-changes.md" 2>/dev/null || true)"
}

echo "=== test-plan-think-report.sh ==="

echo "Completed run"
setup; run complete
ok    "exits 0" [ "$RC" -eq 0 ]
has   "prints a Changes section"              "$OUT" "▸ Changes"
has   "names the report file"                 "$OUT" "Report: docs/tmp/plan-think-1-changes.md"
lacks "no summary block repeating the report" "$OUT" "Member tasks:"
ok    "report file written" [ -f "$P/docs/tmp/plan-think-1-changes.md" ]
has   "edited plan, stat + agent summary"     "$REPORT" "- edited  docs/plans/1-p.md  +2 −1 — Goal reworded; #200 added to members (step: question)"
has   "new delta task"                        "$REPORT" "- new     docs/tasks/backlog/200-delta.md  +7 −0 — delta for #101 (step: simplify)"
has   "move reported once, old → new"         "$REPORT" "- moved   docs/tasks/backlog/101-t101.md → docs/tasks/next/101-t101.md  +0 −0 — moved to next (step: delete)"
lacks "moved file not also new"               "$REPORT" "new     docs/tasks/next/101-t101.md"
lacks "moved file not also deleted"           "$REPORT" "deleted docs/tasks/backlog/101-t101.md"
has   "deleted file, no agent summary"        "$REPORT" "- deleted docs/tasks/backlog/102-t102.md  +0 −7 — (no summary)"
has   "pre-dirty file changed again: only the pass's lines" "$REPORT" "- edited  docs/tasks/backlog/104-t104.md  +1 −0 — Done when sharpened"
lacks "pre-dirty file left alone is not reported" "$REPORT" "103-t103.md"
lacks "docs/tmp is outside the snapshot"      "$REPORT" "docs/tmp/"
has   "counts every change"                   "$REPORT" "Changes (5):"
has   "ends with Unchanged members"           "$(tail -1 "$P/docs/tmp/plan-think-1-changes.md")" "Unchanged members: #100, #103"
lacks "report file is plain text (no color)"  "$REPORT" $'\033'
has   "ends with one Next line"               "$(printf '%s\n' "$OUT" | grep . | tail -1)" "Next: ./sprint.sh work plan 1"
lacks "no git diff homework"                  "$OUT" "git diff"
lacks "no git status homework"                "$OUT" "git status"

echo "Partial run (no completion marker)"
setup; run partial
ok    "exits 1" [ "$RC" -eq 1 ]
has   "prints the change report"              "$OUT" "▸ Changes"
has   "names the run as partial"              "$REPORT" "Run: partial"
has   "lists what was half-updated"           "$OUT" "docs/plans/1-p.md"
lacks "no Review 'git diff' advice"           "$OUT" "git diff"
lacks "no git restore advice"                "$OUT" "git restore"

echo "Failed run"
setup; run fail
ok    "exits 1" [ "$RC" -eq 1 ]
has   "says it failed"                        "$OUT" "✗ plan think failed"
has   "prints the change report"              "$OUT" "▸ Changes"
has   "names the run as failed"               "$REPORT" "Run: failed"
lacks "no git diff advice"                    "$OUT" "git diff"

echo "Analysis gaps: one follow-up pass fills them"
setup; run gaps
ok    "exits 0" [ "$RC" -eq 0 ]
has   "names the gaps"                        "$OUT" "gap(s); one follow-up pass fills them"
has   "a bare yes is a gap"                   "$OUT" "#100: Build elegant is a bare yes"
has   "a missing Build line is a gap"         "$OUT" "#103: no Build line"
ok    "the follow-up pass ran once" [ "$(cat "$P/docs/tmp/stub-calls")" = 2 ]
F2="$(cat "$P/docs/tmp/stub-prompt-2.txt" 2>/dev/null || true)"
has   "the follow-up names each gap"          "$F2" "- #103: no Build line"
has   "the follow-up carries the full rules"  "$F2" "**One home per call.**"
has   "the follow-up fills only the gaps"     "$F2" "Fill only these."
has   "filled: the run is complete"           "$REPORT" "Run: complete."
lacks "filled: nothing left open"             "$OUT" "Still open in the analysis"
has   "the pass's edits are reported once"    "$REPORT" "Changes (5):"

echo "Analysis gaps the follow-up leaves"
setup; run gaps-stay
ok    "exits 0 (advice, not a stop)" [ "$RC" -eq 0 ]
ok    "still one follow-up pass, no loop" [ "$(cat "$P/docs/tmp/stub-calls")" = 2 ]
has   "the report counts them"                "$REPORT" "Run: complete, 2 analysis gap(s) left."
has   "lists what is still open"              "$OUT" "▸ Still open in the analysis:"
has   "names the re-run"                      "$OUT" "Re-run fills them: ./sprint.sh plan think 1"

echo "A kept member with no Touching line is a gap"
setup
printf '# Task 103: T\n\n## Problem\n\nX\n' > "$P/docs/tasks/backlog/103-t103.md"
run complete
has   "names the member with no Touching line" "$OUT" "#103: no **Touching:** line naming the files it will edit"
ok    "it goes to the follow-up pass" [ "$(cat "$P/docs/tmp/stub-calls")" = 2 ]

echo "A complete analysis needs no follow-up"
setup; run complete
ok    "the agent ran once" [ "$(cat "$P/docs/tmp/stub-calls")" = 1 ]
lacks "no gap line"                           "$OUT" "gap(s)"

echo "Held goal questions"
setup; run held
has   "names the held questions"              "$OUT" "goal question(s) held"
has   "held: Next is chat plan"               "$(printf '%s\n' "$OUT" | grep . | tail -1)" "Next: ./sprint.sh chat plan 1"
_order="$(printf '%s\n' "$OUT" | grep -nE '▸ Changes|goal question\(s\) held' | cut -d: -f2- | tr '\n' '|')"
has   "report prints before the hand-off"     "$_order" "▸ Changes|"
ok    "script prints the report before exec chat-plan" \
      awk '/print_change_report "complete"/ { r=NR } /exec (bash )?"\$_CHAT_PLAN"/ { e=NR } END { exit !(r && e && r < e) }' "$SCRIPT"

echo "Shape facts: a field-shaped member"
setup; shape_fixture
SHAPE_OUT="$(cd "$P" && bash -c 'source "$1/docs/sprintbias/lib.sh" && sprintbias_plan_shape docs/plans/1-p.md' _ "$ROOT")"
run complete
ok    "exits 0" [ "$RC" -eq 0 ]
has   "stub saved the prompt"                 "$PROMPT" "PLAN SHAPE"
# Task 919: lens 4 asks for tests on the member's own failure paths; a path
# across members goes to the completing member, a suite-only one to the test task.
has   "lens 4: the member's own failure paths" "$PROMPT" "Each way the member's own change can fail"
has   "lens 4: a test on each own path"       "$PROMPT" "and its Done when names a test on that path."
has   "lens 4: a cross-member path"           "$PROMPT" "A failure path that spans members goes in the **Tests** of the member that completes the flow"
has   "lens 4: a suite-only path"             "$PROMPT" "one only the whole suite can show goes to the plan's test task, which runs the full suite last."
lacks "lens 4: no unscoped test per path"     "$PROMPT" "a test covers that path"
ok    "helper prints a Shape block" [ -n "$SHAPE_OUT" ]
ok    "prompt carries the Shape block plan check prints, byte for byte" \
      grep -qF -- "$SHAPE_OUT" <<<"$PROMPT"
has   "counts and critical path"              "$PROMPT" "Shape:       6 members · critical path"
has   "flag line for the split + sweep member" "$PROMPT" "#100   split, sweep: migration + rule change + UI + suite sweep (all suites)"
lacks "no flag line for the doing member"    "$PROMPT" "#105   split"
has   "overlap group names both members"      "$PROMPT" "Overlap:     #100 #103 #105  app/models/user.rb"
has   "rule: split into one-session tasks"    "$PROMPT" "split it into tasks that each fit one worker session (for example a migration, a rule change, a screen)"
has   "rule: parts wired with Depends on"     "$PROMPT" "wire the parts in order with **Depends on**"
has   "rule: sweep into its own task after the change" "$PROMPT" "into its own task that **Depends on** the change"
has   "rule: each recorded as Decided"        "$PROMPT" "Record each split and each sweep as a - Decided: line"
has   "rule: only backlog/next split"         "$PROMPT" "A \`split\` member in **(backlog/)** or **(next/)**"
has   "rule: other folders stay as they are"  "$PROMPT" "A flagged member in **(doing/)**, **(review/)** or **(done/)** stays as it is; its flag is advice"
has   "rule: overlap order left to the runner" "$PROMPT" "leave their order to work's shared-file rule"
has   "rule: no waves"                        "$PROMPT" "add no waves and no **Depends on** for overlap alone"

echo "Breaker: split order, in-flight flags, banner, shell-looking paths, run twice"
has   "banner keeps its space"                "$OUT" "▸ Plan: 1-p.md"
has   "rule: original keeps the last part, so its dependents wait for all of it" "$PROMPT" "keep the last part in the original task, which **Depends on** the part before it, so every task that waits on the original still waits for the whole change"
lacks "rule: original is not the first part"  "$PROMPT" "Keep the first part in the original task"
lacks "the prompt names no blocked/ folder"   "$PROMPT" "blocked/"
_f100="$(grep -F '#100   split' <<<"$PROMPT" || true)"
has   "backlog flag names plan think"         "$_f100" "plan think splits it and moves the sweep out"
# A Touching path that reads as shell runs nothing: the path parser keeps
# only path text, and the facts reach the prompt as the helper printed them.
setup; shape_fixture
printf '# Task 103: T\n\n**Touching:** app/models/user.rb, app/$(touch PWNED).rb, app/`touch PWNED2`.rb\n\n## Problem\n\nX\n' > "$P/docs/tasks/backlog/103-t103.md"
SHAPE_OUT="$(cd "$P" && bash -c 'source "$1/docs/sprintbias/lib.sh" && sprintbias_plan_shape docs/plans/1-p.md' _ "$ROOT")"
run complete
ok    "shell-looking path runs nothing"       [ ! -e "$P/PWNED" -a ! -e "$P/PWNED2" ]
ok    "run completes"                         [ "$RC" -eq 0 ]
ok    "prompt carries the helper's block as printed" grep -qF -- "$SHAPE_OUT" <<<"$PROMPT"
# Again: a second run on the same plan builds one Shape section, not two.
run complete
ok    "second run completes"                  [ "$RC" -eq 0 ]
ok    "second run carries one Shape section"  [ "$(grep -c '^PLAN SHAPE' <<<"$PROMPT")" -eq 1 ]
unset _f100

echo "Shape facts: no flagged member"
setup; run complete
ok    "exits 0" [ "$RC" -eq 0 ]
has   "still gets its Shape facts"            "$PROMPT" "Shape:       5 members"
lacks "no flag lines"                         "$PROMPT" "Flags:"
lacks "no split flag"                         "$PROMPT" "split, sweep:"

echo "Shape helper fails or prints nothing"
for _how in 'return 1' 'echo half-written; return 1' 'return 0'; do
    setup; shape_fixture
    cp -R "$SB_SRC/docs/sprintbias" "$TMP/fw"
    printf '\nsprintbias_plan_shape() { %s; }\n' "$_how" >> "$TMP/fw/lib.sh"
    RUN_SCRIPT="$TMP/fw/scripts/plan-think.sh" run complete
    ok    "[$_how] run completes" [ "$RC" -eq 0 ]
    has   "[$_how] prompt still built"        "$PROMPT" "YOUR JOB — three passes"
    lacks "[$_how] no Shape section"          "$PROMPT" "PLAN SHAPE"
    lacks "[$_how] no partial output"         "$PROMPT" "half-written"
    has   "[$_how] prompt as today around the gap" "$PROMPT" "Order in the plan is intended execution order.

YOUR JOB"
done
unset _how

echo "Help"
HELP="$(tr '\n' ' ' < "$SB_SRC/docs/sprintbias/help/plan.md")"
has   "plan think reads the Shape block"      "$HELP" "It reads \`plan check\`'s Shape block as facts"
has   "split members become one-session tasks" "$HELP" "a \`split\` member becomes tasks that each fit one session"
has   "sweep moves into its own task"         "$HELP" "a \`sweep\` moves into its own task after the change"

echo "Prompt"
PROMPT_SRC="$(cat "$SCRIPT")"
has   "What changed is one line per file, path first" "$PROMPT_SRC" "**What changed** — one line per file you created, edited, moved or deleted, starting with its repo-relative path"
has   "asks for no separate Changes section"  "$PROMPT_SRC" "Write no separate Changes section"
has   "one home per call"                     "$PROMPT_SRC" "**One home per call.**"
has   "the plan never restates a member's call" "$PROMPT_SRC" "The plan never restates a member's call"
has   "edits only what changes"               "$PROMPT_SRC" "A file whose content still holds stays exactly as it is"
has   "an old Plan Think section is deleted everywhere" "$PROMPT_SRC" "delete it from the plan and every member"
has   "a repeated call leaves the plan"       "$PROMPT_SRC" "delete each plan line that repeats a member's call"
has   "its detail moves to the member first"  "$PROMPT_SRC" "after moving into that member's ## Notes any detail it lacks"
has   "clean-ups count as changes"            "$PROMPT_SRC" "Three clean-ups always count as changes."
has   "an order note the shell computes goes" "$PROMPT_SRC" "an order or parallelism note restates what plan check computes"
has   "a pass log is history"                 "$PROMPT_SRC" "a line about what a past pass found, folded or deleted is history git keeps"
# guards #921: the architect questions live once, in lib.sh, read by plan think and plan start.
ARCH="$(sed -n '/^sprintbias_architect_rule() {/,/^}/p' "$SB_SRC/docs/sprintbias/lib.sh")"
has   "the architect questions are one lib.sh fragment" "$ARCH" "sprintbias_architect_rule()"
has   "…carrying the build policy line"      "$ARCH" "sprintbias_policy build"
for _q in "**Elegant?**" "**Efficient to build?**" "**Provable?**" "**More antifragile than before?**"; do
    has "…asking $_q" "$ARCH" "$_q"
done
has   "plan think reads the fragment"         "$PROMPT_SRC" '$(sprintbias_architect_rule)'
has   "plan start's organize pass reads it too" "$(cat "$SB_SRC/docs/sprintbias/scripts/plan-start.sh")" '$(sprintbias_architect_rule)'
lacks "plan think keeps no inline copy"       "$PROMPT_SRC" "**Efficient to build?**"
has   "plan think's rendered prompt carries the questions" "$PROMPT" "**More antifragile than before?**"
has   "efficient: each member names its edits on one Touching line" "$ARCH" "names the files it will edit on one **Touching:** line under its header fields"
has   "Depends on is the build order"         "$ARCH" "Its **Depends on** line is its build order"
has   "order is never traded for speed"       "$ARCH" "Order is never traded for speed"
lacks "no chain-shortening rule"              "$PROMPT_SRC" "shorten the chain"
lacks "no dropping a false edge for speed"    "$PROMPT_SRC" "drop a false edge"
lacks "no fixing order to fit the shape"      "$PROMPT_SRC" "when the computed shape is wrong"
has   "a Depends on changes only to match real order" "$PROMPT_SRC" "Change a **Depends on** line only to match the real build order"
has   "workers update the planned Touching line" "$(cat "$SB_SRC/docs/sprintbias/lib.sh")" "update the one it has, or add it to ## Grounding, since"
PROMPT_BODY="$(awk '/^PROMPT="You think/,/marker cannot be confused/' "$SCRIPT")"
has   "solve the problem before judging the plan" "$PROMPT_BODY" "Solve it before you judge the plan"
has   "the agent checks its own analysis"     "$PROMPT_BODY" "**Check before you finish.**"
for _w in "this repo" "release.sh" "src/" "CONTRIBUTING" "jnun"; do
    lacks "prompt is project-neutral: no '$_w'" "$PROMPT_BODY" "$_w"
done
CHAT_PLAN_SRC="$(cat "$SB_SRC/docs/sprintbias/scripts/chat-plan.sh")"
has   "chat plan writes no order notes"       "$CHAT_PLAN_SRC" "write no order or parallelism notes"
has   "chat plan puts order on Depends on"    "$CHAT_PLAN_SRC" "record each real one on the member's **Depends on** line"
lacks "chat plan drops the sequential claim"  "$CHAT_PLAN_SRC" "V1 execution stays sequential"
has   "each yes carries evidence"             "$PROMPT_SRC" "each \\\"yes\\\" with the evidence that makes it so"
has   "a bare yes is unchecked"               "$PROMPT_SRC" "A bare \\\"yes\\\" is an unchecked answer."
lacks "writes no Plan Think sections"         "$PROMPT_SRC" "append a lean ## Plan Think"
lacks "no plan-file Plan Think summary"       "$PROMPT_SRC" "## Plan Think summary block"
has   "the review has five items"             "$PROMPT_SRC" "with five items:"
lacks "no Final order item (the plan holds it)" "$PROMPT_SRC" "**Final order**"
lacks "no Decided item (the files hold them)" "$PROMPT_SRC" "6. **Decided**"
has   "emit mode asks for the lines as the final message" "$PROMPT_SRC" "Then print your **What changed** lines"
has   "plan-think.sh defines the snapshot helper" "$(grep -n '^sprintbias_change_snapshot()' "$SB_SRC/docs/sprintbias/scripts/plan-think.sh")" "sprintbias_change_snapshot()"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
