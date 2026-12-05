#!/usr/bin/env bash
# Test: work completion path — hold messaging by stage + `## Outcome` stamps
# (task 332 / plan 15, theme C, over #330's surface).
#
# Two layers, both against a throwaway seeding of the glitch matrix
# (docs/tests/fixtures/dep-glitch-matrix, IDs 9000–9099), never the real board,
# no live AI:
#
#   1. The stage-aware hold-line + outcome-stamp helpers, sourced straight out of
#      the real work.sh so an assert tracks the shipped body (extracted by name,
#      not copied): _format_dep, _needs_clause, _stamp_outcome, _outcome_brief.
#   1b. The plan 28 proof rule (#398): sprintbias_has_proof, sprintbias_dep_landed
#      and sprintbias_unmet_deps release a dependent on done/ or proven review/
#      work and hold it on review/ without a **Proof**: line.
#   2. `work N` end to end for the two paths that resolve before any AI: a doing/
#      task resumes when its run is over and is refused while a live run holds
#      it, and a next/ task with an open prereq is held.
#   3. work holds a task that stops short twice in one run (task 382):
#      incomplete twice stays in doing/ and the run goes on; a second crash stops it.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SEED="$REPO/docs/tests/fixtures/dep-glitch-matrix/seed.sh"
WORK="$REPO/docs/sprintbias/scripts/work.sh"

export SPRINTBIAS_TODAY=2026-08-01

BOARD=$(mktemp -d)
trap 'rm -rf "$BOARD"' EXIT
bash "$SEED" "$BOARD" >/dev/null 2>&1
# shellcheck source=/dev/null
source "$REPO/docs/sprintbias/lib.sh"
eval "$(sed -n '/^sprintbias_held_fixes() {/,/^}/p' "$REPO/docs/sprintbias/scripts/ship.sh")"

# Pull one function verbatim from a script: its `name() {` line to the first
# column-0 `}`. Keeps the assert bound to the real source instead of a paste —
# if work.sh's body drifts, this test re-reads the new one on every run.
extract_fn() {  # NAME FILE
    awk -v fn="$1" '
        $0 ~ "^"fn"\\(\\) \\{" { grab = 1 }
        grab { print }
        grab && /^\}/ { exit }
    ' "$2"
}
for fn in _strip_section _strip_outcome _stamp_outcome _outcome_brief _format_dep _needs_clause _unproven_note; do
    eval "$(extract_fn "$fn" "$WORK")"
done

cd "$BOARD"

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle'; got '$haystack')"; FAIL=$((FAIL + 1))
    fi
}

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected '$expected', got '$actual')"; FAIL=$((FAIL + 1))
    fi
}

echo "=== dep-graph ==="

# ── Hold messaging names the stage AND the next action ─────────────────
echo "_format_dep routes each prereq stage to its own action"
# backlog/ → not vetted → ./sprint.sh chat <id>; the person's decision (an
# **Owner**: human task with a **Safety hold**) → ship --accept <id>
assert_contains "backlog prereq → chat <id>" "$(_format_dep 9009)" "chat 9009"
assert_contains "decision prereq → your decision" "$(_format_dep 9008)" "your decision"
assert_contains "decision prereq → ship --accept <id>" "$(_format_dep 9008)" "ship --accept 9008"
# doing/ splits three ways off the file itself, no fake ownership check:
assert_contains "doing incomplete → resume this run" "$(_format_dep 9006)" "resuming"
assert_contains "doing + ## Completed → route to review/" "$(_format_dep 9005)" "review/"
assert_contains "doing + failed Outcome → surfaces the result" "$(_format_dep 9007)" "failed"
# A budget stop stays in next/ READY: its dependents wait while it resumes.
assert_contains "budget-paused prereq → next/, resumes" "$(_format_dep 9032)" "next/ — runs when its own deps clear"
# A missing prereq is a loud broken ref, never a silent green.
assert_contains "missing prereq → broken ref, not silent" "$(_format_dep 9010)" "broken ref"

echo "_needs_clause renders a canary's whole unmet set through _format_dep"
# 9060 depends on the never-lifted backlog task 9009.
assert_contains "9060's needs clause points at chat 9009" \
    "$(_needs_clause docs/tasks/next/9060-*.md)" "chat 9009"

# ── Landed vs in review, unproven (plan 28 proof rule, #398) ───────────
echo "sprintbias_has_proof reads a passing **Proof**: line under ## Completed"
proof_probe() {  # BODY -> path of a throwaway review/ file holding BODY
    local f="$BOARD/docs/tasks/review/9998-proof-probe.md"
    printf '# Task 9998: Proof probe\n\n**Depends on**: none\n\n%b' "$1" > "$f"
    printf '%s' "$f"
}
assert_eq "9002 (review/ + proof line) has proof" "yes" \
    "$(sprintbias_has_proof docs/tasks/review/9002-*.md && echo yes || echo no)"
assert_eq "9021 (review/, no proof line) has no proof" "no" \
    "$(sprintbias_has_proof docs/tasks/review/9021-*.md && echo yes || echo no)"
f="$(proof_probe '## Notes\n\n**Proof**: 2026-10-08 · bash x.sh · pass\n')"
assert_eq "a proof line outside ## Completed does not count" "no" \
    "$(sprintbias_has_proof "$f" && echo yes || echo no)"
f="$(proof_probe '## Completed\n\n**Proof**: 2026-10-08 · bash x.sh · fail\n')"
assert_eq "a proof line that records a failure does not count" "no" \
    "$(sprintbias_has_proof "$f" && echo yes || echo no)"
f="$(proof_probe '## Completed\n\n### Files changed\na.sh\n\n**Proof**: 2026-10-08 · bash x.sh · pass\n')"
assert_eq "a proof line below ### Files changed still counts" "yes" \
    "$(sprintbias_has_proof "$f" && echo yes || echo no)"
# Breaker (#398): the forms people and agents actually write.
has() { sprintbias_has_proof "$(proof_probe "$1")" && echo yes || echo no; }
assert_eq "CRLF line endings still read" "yes" \
    "$(has '## Completed\r\n\r\n**Proof**: 2026-10-08 · bash x.sh · pass\r\n')"
assert_eq "'**Proof:**' (colon inside the bold) reads" "yes" \
    "$(has '## Completed\n\n**Proof:** 2026-10-08 · bash x.sh · pass\n')"
assert_eq "a '- ' bullet before the proof line reads" "yes" \
    "$(has '## Completed\n\n- **Proof**: 2026-10-08 · bash x.sh · pass\n')"
assert_eq "'PASS' in capitals reads" "yes" \
    "$(has '## Completed\n\n**Proof**: 2026-10-08 · bash x.sh · PASS\n')"
assert_eq "a closing period reads" "yes" \
    "$(has '## Completed\n\n**Proof**: 2026-10-08 · bash x.sh · pass.\n')"
assert_eq "'bypass' is not pass" "no" \
    "$(has '## Completed\n\n**Proof**: 2026-10-08 · bash x.sh · bypass\n')"
assert_eq "the template placeholder (no date) is not proof" "no" \
    "$(has '## Completed\n\n**Proof**: YYYY-MM-DD · <targeted test commands> · pass\n')"
assert_eq "a proof line inside a code fence is an example, not proof" "no" \
    "$(has '## Completed\n\n```\n**Proof**: 2026-10-08 · bash x.sh · pass\n```\n')"
assert_eq "a fenced '## Completed' quoted in Notes opens nothing" "no" \
    "$(has '## Notes\n\n```\n## Completed\n```\n**Proof**: 2026-10-08 · bash x.sh · pass\n')"
assert_eq "an empty file is not proof" "no" "$(has '')"
assert_eq "a missing file is not proof" "no" \
    "$(sprintbias_has_proof docs/tasks/review/no-such.md && echo yes || echo no)"
rm -f "$BOARD/docs/tasks/review/9998-proof-probe.md"

echo "sprintbias_dep_landed survives a **Held**: line a hand edit got wrong"
held_probe() {  # ID HELD
    printf '# Task %s: Held probe\n\n**Depends on**: none\n**Held**: %s\n\n## Completed\n\n**Proof**: 2026-10-08 · x · pass\n' \
        "$1" "$2" > "$BOARD/docs/tasks/review/$1-held-probe.md"
}
landed_in_time() {  # ID -> yes | no | hang
    local r
    r=$( (sprintbias_dep_landed "$1" && echo yes || echo no) & p=$!
         ( sleep 5; kill "$p" 2>/dev/null ) >/dev/null 2>&1 & w=$!
         wait "$p" 2>/dev/null; kill "$w" 2>/dev/null )
    printf '%s' "${r:-hang}"
}
held_probe 9997 "fix #9997"
assert_eq "a task held on itself reads not landed (no hang)" "no" "$(landed_in_time 9997)"
held_probe 9997 "fix #9996"; held_probe 9996 "fix #9997"
assert_eq "two tasks held on each other read not landed (no hang)" "no" "$(landed_in_time 9997)"
held_probe 9997 "fix #9001 (sent back 2026-10-08)"
assert_eq "a date on the Held line is not a fix id" "9001" \
    "$(sprintbias_held_fixes "$BOARD"/docs/tasks/review/9997-*.md | tr '\n' ' ' | sed 's/ $//')"
assert_eq "…so a held task whose fix is in done/ lands" "yes" "$(landed_in_time 9997)"
rm -f "$BOARD"/docs/tasks/review/999[67]-held-probe.md

echo "sprintbias_dep_landed is the one met rule: done/, or review/ with proof"
assert_eq "done/ prereq (9001) is met" "yes" "$(sprintbias_dep_landed 9001 && echo yes || echo no)"
assert_eq "proven review/ prereq (9002) is met" "yes" "$(sprintbias_dep_landed 9002 && echo yes || echo no)"
assert_eq "unproven review/ prereq (9021) is not met" "no" "$(sprintbias_dep_landed 9021 && echo yes || echo no)"

# BREAK=plan (task 587): a plan member's audit finding (`fail → #N`) holds its
# own sign-off, never a dependent; under BREAK=on it holds as before, and a
# task in no plan holds under either.
echo "sprintbias_dep_landed under BREAK=plan reads a plan member's audit fail as landed"
mkdir -p docs/plans
printf '# Plan 9777: audit probe\n\n## Member tasks\n\n- #9190\n' > docs/plans/9777-audit-probe.md
printf '# Task 9191: Fix #9190\n\n**Fixes**: #9190\n' > docs/tasks/backlog/9191-fix.md
for n in 9190 9192; do
    pl=9777; [ "$n" = 9192 ] && pl=none
    printf '# Task %s: Audited\n\n**Plan**: %s\n**Held**: none\n\n## Completed\n\n### Rules checked\n- Values pass as parameters — fail → #9191\n\n**Proof**: 2026-08-01 · true · pass\n' \
        "$n" "$pl" > "docs/tasks/review/$n-audited.md"
done
landed() { (export SPRINTBIAS_BREAK="$1"; sprintbias_dep_landed "$2" && echo yes || echo no); }
assert_eq "BREAK=plan: plan member with fail → #9191 still reads landed" "yes" "$(landed plan 9190)"
assert_eq "BREAK=on: the same task holds its dependents (today's rule)" "no" "$(landed on 9190)"
assert_eq "BREAK=plan: a task in no plan with the same fail still holds" "no" "$(landed plan 9192)"
assert_eq "BREAK=plan: its own sign-off hold is kept (sprintbias_held_fixes)" "9191" \
    "$(export SPRINTBIAS_BREAK=plan; sprintbias_held_fixes docs/tasks/review/9190-audited.md | tr -d '#\n')"
printf '# Task 9193: Held\n\n**Plan**: 9777\n**Held**: fix #9191\n\n## Completed\n\n**Proof**: 2026-08-01 · true · pass\n' > docs/tasks/review/9193-held.md
assert_eq "BREAK=plan: a **Held**: fix line (ship --reject) still holds" "no" "$(landed plan 9193)"
rm -f docs/tasks/review/919[0-3]-*.md docs/tasks/backlog/9191-fix.md docs/plans/9777-audit-probe.md

echo "sprintbias_unmet_deps releases on landed work and holds on unproven review/"
assert_eq "dependent on done/ (9085) is released" "" "$(sprintbias_unmet_deps docs/tasks/next/9085-*.md)"
assert_eq "dependent on done/ + proven review/ (9050) is released" "" \
    "$(sprintbias_unmet_deps docs/tasks/next/9050-*.md)"
assert_eq "dependent on unproven review/ (9090) holds on 9021" "9021" \
    "$(sprintbias_unmet_deps docs/tasks/next/9090-*.md)"
assert_contains "hold line says in review, unproven" "$(_format_dep 9021)" "in review, unproven"

# ── `## Outcome` stamp on an incomplete / failed / decision route ──────
echo "_stamp_outcome writes a durable, idempotent Outcome block a hold line can read"
stamp_probe() {  # RESULT REASON
    local f="$BOARD/docs/tasks/doing/9999-outcome-probe.md"
    printf '# Task 9999: Outcome probe\n\n**Depends on**: none\n\n## Notes\nbody\n' > "$f"
    _stamp_outcome "$f" "$1" "$2"
    printf '%s' "$f"
}
for res in incomplete failed decision budget; do
    f="$(stamp_probe "$res" "synthetic $res reason")"
    body="$(cat "$f")"
    assert_contains "$res: writes the ## Outcome heading" "$body" "## Outcome"
    assert_contains "$res: records **Result**: $res" "$body" "**Result**: $res"
    assert_contains "$res: records the **Reason**" "$body" "synthetic $res reason"
    assert_contains "$res: stamps a dated **At**" "$body" "**At**: 2026-08-01"
    assert_eq "$res: _outcome_brief reads it back for a hold line" \
        "$res: synthetic $res reason" "$(_outcome_brief "$f")"
done
# Re-stamping replaces the block rather than appending a second one.
f="$(stamp_probe incomplete "first")"
_stamp_outcome "$f" failed "second"
assert_eq "a re-stamp leaves exactly one ## Outcome block" "1" \
    "$(grep -c '^## Outcome' "$f")"
assert_contains "the re-stamp reflects the latest result" "$(cat "$f")" "**Result**: failed"

# ── `work N` end to end for the pre-AI paths ───────────────────────────
echo "work N resolves the doing-resume and dependency-hold paths before any AI"
# A doing/ task whose run is over (no journal names it) resumes in place, no
# --force needed; one a live work run holds is refused unless --force.
mkdir -p docs/tmp
set +e
out="$(SPRINTBIAS_MODE=emit bash "$WORK" 9006 2>&1)"; rc=$?
set -e
assert_eq "a dead-run doing/ task runs without --force" "0" "$rc"
assert_contains "…resuming it in place" "$out" "its last run is over — resuming it in place"
_doing9006="$(basename "$(ls docs/tasks/doing/9006-*.md)")"
printf 'sleep 30\n' > "$BOARD/fake-work.sh"
bash "$BOARD/fake-work.sh" & _live=$!
printf '{"ts":"2026-08-01T00:00:00Z","event":"run","pid":"%s","count":"1"}\n{"ts":"2026-08-01T00:00:01Z","event":"task_started","task":"%s","mode":"sequential"}\n' \
    "$_live" "$_doing9006" > docs/tmp/run-work-20260801-000000.jsonl
set +e
out="$(SPRINTBIAS_MODE=emit bash "$WORK" 9006 2>&1)"; rc=$?
set -e
assert_eq "a live-run doing/ task exits 1 without --force" "1" "$rc"
assert_contains "…says it is in flight" "$out" "is in flight"
assert_contains "…and offers --force" "$out" "work 9006 --force"
set +e
out="$(SPRINTBIAS_MODE=emit bash "$WORK" 9006 --force 2>&1)"; rc=$?
set -e
assert_eq "--force takes a live-run task anyway" "0" "$rc"
assert_contains "…and says so" "$out" "resuming it in place anyway (--force)"
kill "$_live" 2>/dev/null || true; wait "$_live" 2>/dev/null || true
set +e
out="$(SPRINTBIAS_MODE=emit bash "$WORK" 9006 2>&1)"; rc=$?
set -e
assert_eq "once that run's pid is gone, it resumes without --force" "0" "$rc"
rm -f docs/tmp/run-work-20260801-000000.jsonl "$BOARD/fake-work.sh"

# Task 777: a person reading emit output sees the mode first, and how to run
# the pipeline themselves.
echo "work in emit mode says so on its first line"
out="$(SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=bash bash "$WORK" 9006 2>&1 || true)"
assert_eq "emit: the first line names the mode and the exec command with the run's args" \
    "▸ Emit mode: the prompts below are for the agent running this session. To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh work 9006" \
    "$(head -1 <<<"$out")"
out="$(env -u SPRINTBIAS_MODE -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u CURSOR_TRACE_ID -u CURSOR_SESSION_ID \
    -u GROK_AGENT -u AI_AGENT -u SPRINTBIAS_IN_AGENT SPRINTBIAS_CLI=no-such-cli-777 bash "$WORK" 9006 2>&1 || true)"
assert_eq "no CLI on PATH: the first line names the CLI and ./sprint.sh config" \
    "▸ Emit mode: no AI CLI found (no-such-cli-777 is not on PATH), so the prompts below are for an agent to run. To run the pipeline yourself, install no-such-cli-777 or pick another CLI: ./sprint.sh config" \
    "$(head -1 <<<"$out")"
# guards: `./sprint.sh -g work N` in an agent session; the hint without -g would run the configured CLI, not Grok.
out="$(SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=bash _SPRINTBIAS_RUN_FLAGS="-g --fast" bash "$WORK" 9006 2>&1 || true)"
assert_eq "emit: the exec command keeps the run's global flags (-g, --fast)" \
    "▸ Emit mode: the prompts below are for the agent running this session. To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh -g --fast work 9006" \
    "$(head -1 <<<"$out")"
# guards: `./sprint.sh work 9006 --safe --model opus` in an agent session; pipeline.sh
# keeps --safe/--hours/--model, and a hint without --safe would let polish change code.
PIPE="$REPO/docs/sprintbias/scripts/pipeline.sh"
out="$(SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=bash bash "$PIPE" 9006 --safe --hours 2 --model opus 2>&1 || true)"
assert_eq "emit via ./sprint.sh work: the exec command keeps --safe, --hours and --model as typed" \
    "▸ Emit mode: the prompts below are for the agent running this session. To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh work 9006 --safe --hours 2 --model opus" \
    "$(head -1 <<<"$out")"
out="$(SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=bash bash "$PIPE" 2>&1 || true)"
assert_eq "emit via a bare ./sprint.sh work: the exec command is the bare command" \
    "▸ Emit mode: the prompts below are for the agent running this session. To run the pipeline yourself: SPRINTBIAS_MODE=exec ./sprint.sh work" \
    "$(head -1 <<<"$out")"
out="$(SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=bash bash "$WORK" 9006 --dry-run 2>&1 || true)"
assert_eq "--dry-run prints no emit line" "0" "$(grep -c 'Emit mode' <<<"$out" || true)"
out="$(SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=false bash "$WORK" 9062 2>&1 || true)"
assert_contains "exec: the run reaches its own output" "$out" "9008"
assert_eq "exec prints no emit line" "0" "$(grep -c 'Emit mode' <<<"$out" || true)"

echo "work N brings its prerequisite chain in first"
out="$(bash "$WORK" 9051 --dry-run 2>&1)"
assert_contains "a next/ prereq runs ahead of N" "$out" "would work prerequisites 9003, then #9051"
out="$(bash "$WORK" 9068 --dry-run 2>&1)"
assert_contains "the chain is walked through each prereq's own prereqs" "$out" "prerequisites 9069, 9070, then #9068"
out="$(bash "$WORK" 9060 --dry-run 2>&1)"
assert_contains "a backlog/ prereq comes in through the gate" "$out" "prerequisites 9009, then #9060"
out="$(bash "$WORK" 9062 --dry-run 2>&1)"
assert_contains "a decision prereq holds N" "$out" "held, waiting on: 9008 (yours"
assert_contains "…naming ship --accept" "$out" "ship --accept 9008"
out="$(bash "$WORK" 9063 --dry-run 2>&1)"
assert_contains "a budget-paused next/ prereq resumes ahead of N" "$out" "prerequisites 9032, then #9063"
out="$(bash "$WORK" 9076 --dry-run 2>&1)"
assert_contains "a cycle holds N and names only the cycle" "$out" "a cycle: 9018 ↔ 9019;"
set +e
out="$(SPRINTBIAS_MODE=emit bash "$WORK" 9051 2>&1)"; rc=$?
set -e
assert_eq "emit: the chain run exits 0" "0" "$rc"
assert_contains "emit: the prereq is queued" "$out" "docs/tasks/next/9003-peer"
assert_contains "emit: N is queued behind it" "$out" "docs/tasks/next/9051-canary"

set +e
out="$(bash "$WORK" 9090 2>&1)"; rc=$?
set -e
assert_eq "a next/ task on an unproven review/ prereq exits 0 (held)" "0" "$rc"
assert_contains "…and the hold line says in review, unproven" "$out" "9021 (in review, unproven)"
assert_contains "…with one note: promote it or add a proof line" "$out" "./sprint.sh ship <id>"
assert_eq "…and the note prints once" "1" "$(printf '%s\n' "$out" | grep -c 'Note: review/')"

# ── work: a run that stops short twice is held in doing/ (task 382) ────
# Its own sandbox (the framework + a stub CLI), not the glitch matrix. The stub
# finishes a task only when STUB_<id>=done; silent ends clean without
# ## Completed; crash exits 3. work (pipeline.sh) looks again after each round.
echo "work holds a task that stops short twice in one run"
LOOPBOX=$(mktemp -d)
trap 'rm -rf "$BOARD" "$LOOPBOX"' EXIT
loop_setup() {
    rm -rf "$LOOPBOX"; mkdir -p "$LOOPBOX"
    mkdir -p "$LOOPBOX"/docs/tasks/{next,doing,review,backlog,done} "$LOOPBOX/docs/tmp" "$LOOPBOX/docs/plans"
    cp -R "$REPO/docs/sprintbias" "$LOOPBOX/docs/sprintbias"
    rm -f "$LOOPBOX/docs/sprintbias.local.conf" "$LOOPBOX/docs/project.md"
    local id
    for id in "$@"; do
        printf '# Task %s: Item %s\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' "$id" "$id" \
            > "$LOOPBOX/docs/tasks/next/$id-item.md"
    done
    cat > "$LOOPBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'docs/tasks/doing/[0-9]+-item\.md' <<<"$prompt" | head -1)"
id="$(basename "$f")"; id="${id%%-*}"
echo "$id" >> docs/tmp/stub-calls
case "$(eval "printf '%s' \"\${STUB_$id:-done}\"")" in
  done)   printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f" ;;
  crash)  exit 3 ;;
  silent) ;;
esac
. "$STUB_LIB" --stub; grep -qs '^## Completed' "$f" && stub_end REVIEW; stub_end
STUBEOF
    chmod +x "$LOOPBOX/stub-cli"
}
run_loopbox() {
    (cd "$LOOPBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$LOOPBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 bash docs/sprintbias/scripts/pipeline.sh --no-break 2>&1) || true
}

loop_setup 100 101
out="$(STUB_100=silent run_loopbox)"
assert_contains "incomplete once: the next round resumes it" "$out" "Look again (round 2 of 4)"
assert_contains "incomplete twice: held in doing/ for the person" "$out" "#100 stopped short twice (incomplete)"
assert_contains "…with its resume command" "$out" "./sprint.sh work 100"
assert_eq "held task stays in doing/" "1" "$(ls "$LOOPBOX"/docs/tasks/doing/100-*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_eq "never moved out of doing/ to backlog/" "0" "$(ls "$LOOPBOX"/docs/tasks/backlog/100-*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_contains "stamped incomplete" "$(cat "$LOOPBOX"/docs/tasks/doing/100-item.md)" "**Result**: incomplete"
assert_eq "worked twice, each with one nudge (4 calls), then left alone" "4" "$(grep -c '^100$' "$LOOPBOX/docs/tmp/stub-calls")"
if grep -qF "crashed twice" <<<"$out"; then
    echo "  FAIL: an incomplete repeat does not stop the run"; FAIL=$((FAIL + 1))
else
    echo "  PASS: an incomplete repeat does not stop the run"; PASS=$((PASS + 1))
fi
assert_eq "the rest of next/ still drains" "1" "$(ls "$LOOPBOX"/docs/tasks/review/101-*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_contains "the sign-off list names the held task" "$out" "Needs you:"

loop_setup 100 101
out="$(STUB_100=crash run_loopbox)"
assert_contains "a second crash stops the run" "$out" "stopped: the AI CLI crashed twice"
assert_contains "…naming the command to carry on" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh work"
assert_eq "failed task stays in doing/" "1" "$(ls "$LOOPBOX"/docs/tasks/doing/100-*.md 2>/dev/null | wc -l | tr -d ' ')"

# ── Launch order: longest chain first (task 589) ──────────────────────
# Its own sandbox and stub: the stub appends each worked id to stub-calls, so
# the file is the launch order. task ID [DEPENDS] [TOUCHING].
echo "work launches the ready task with the longest chain behind it first"
ORDERBOX=$(mktemp -d)
trap 'rm -rf "$BOARD" "$LOOPBOX" "$ORDERBOX"' EXIT
order_setup() {
    rm -rf "$ORDERBOX"; mkdir -p "$ORDERBOX"/docs/tasks/{next,doing,review,backlog,done} "$ORDERBOX/docs/tmp"
    cp -R "$REPO/docs/sprintbias" "$ORDERBOX/docs/sprintbias"
    rm -f "$ORDERBOX/docs/sprintbias.local.conf" "$ORDERBOX/docs/project.md"
    cat > "$ORDERBOX/stub-cli" <<'STUBEOF'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'docs/tasks/doing/[0-9]+-item\.md' <<<"$prompt" | head -1)"
id="$(basename "$f")"; id="${id%%-*}"
echo "$id" >> docs/tmp/stub-calls
printf '\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
. "$STUB_LIB" --stub; stub_end REVIEW
STUBEOF
    chmod +x "$ORDERBOX/stub-cli"
}
otask() {
    {
        printf '# Task %s: Item %s\n\n**Depends on**: %s\n\nDo the thing.\n\n## Grounding\n\n' "$1" "$1" "${2:-none}"
        [ -n "${3:-}" ] && printf '**Touching:** %s\n\n' "$3"
        printf '## Questions\n\n**Status: READY**\n'
    } > "$ORDERBOX/docs/tasks/next/$1-item.md"
}
run_order() {
    (cd "$ORDERBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$ORDERBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        env -u SPRINTBIAS_FAST bash docs/sprintbias/scripts/work.sh --no-break "$@" </dev/null 2>&1) || true
}
order_of() { tr '\n' ' ' < "$ORDERBOX/docs/tmp/stub-calls" | sed 's/ *$//'; }
chain_queue() { order_setup; otask 10; otask 11; otask 12; otask 13 12; otask 14 13; }

chain_queue; run_order --steady >/dev/null
assert_eq "sequential (--steady): 12 (two waiting behind it) first, then 13 (one), then lowest ID" \
    "12 13 10 11 14" "$(order_of)"
chain_queue; run_order --jobs 1 >/dev/null
assert_eq "--jobs 1 pool: the same order" "12 13 10 11 14" "$(order_of)"

order_setup; otask 10; otask 11; otask 12
run_order --steady >/dev/null
assert_eq "no edges, no Touching: lowest ID first, as before" "10 11 12" "$(order_of)"
order_setup; otask 10; otask 11; otask 12
run_order --jobs 1 >/dev/null
assert_eq "no edges at --jobs 1: lowest ID first" "10 11 12" "$(order_of)"

order_setup; otask 10; otask 11 none "a.sh, b.sh"; otask 12 none "c.sh"
run_order --steady >/dev/null
assert_eq "equal chains: more Touching paths first, then lowest ID" "11 12 10" "$(order_of)"

# Cycle and out-of-run ids, straight through _rank_tasks (sourced by name).
SPRINTBIAS_SHARED_SET=1 SPRINTBIAS_SHARED_FILES=CHANGELOG.md
eval "$(extract_fn _declared_files "$WORK")"
eval "$(extract_fn _rank_tasks "$WORK")"
eval "$(extract_fn _chain_of "$WORK")"
order_setup
otask 20 21; otask 21 20; otask 22 20; otask 23 9999; otask 24 "23, 7777"; otask 25
cd "$ORDERBOX"
WORKING_DIR=docs/tasks/doing
TASK_FILES=(docs/tasks/next/2*-item.md)
_rank_tasks
assert_eq "cycle partners count no chain; out-of-run ids count nothing" \
    "20:1 21:1 22:0 23:1 24:0 25:0" \
    "$(for n in 20 21 22 23 24 25; do printf '%s:%s ' "$n" "$(_chain_of "$n")"; done | sed 's/ *$//')"
assert_eq "…and the order is chain, then id" \
    "20 21 23 22 24 25" "$(for f in "${TASK_FILES[@]}"; do basename "$f" | cut -d- -f1; done | tr '\n' ' ' | sed 's/ *$//')"
TASK_FILES=(docs/tasks/doing/50-item.md docs/tasks/next/20-item.md docs/tasks/next/22-item.md)
_rank_tasks
assert_eq "a doing/ resume stays first" "docs/tasks/doing/50-item.md" "${TASK_FILES[0]}"

cd "$BOARD"; order_setup; cd "$ORDERBOX"
for n in $(seq 100 123); do
    if [ "$n" -eq 100 ]; then otask "$n"; else otask "$n" "$((n - 1))" "f$n.sh, g$n.sh"; fi
done
# Speed counts work, not seconds: every external command _rank_tasks starts goes
# through a PATH shim that logs it. One pass reads each task a fixed number of
# times, so the count stays linear (10 per task); a process per pair is ~552+.
SHIM="$ORDERBOX/.shim"; mkdir -p "$SHIM"
for c in awk sed grep tr sort cut head tail wc cat ls basename dirname find date mktemp uniq tee xargs env python3 perl git stat readlink; do
    real="$(command -v "$c")" || continue
    printf '#!/bin/sh\necho %s >> "%s/.calls"\nexec "%s" "$@"\n' "$c" "$ORDERBOX" "$real" > "$SHIM/$c"; chmod +x "$SHIM/$c"
done
rank_calls() {  # -> external commands one _rank_tasks run starts
    : > "$ORDERBOX/.calls"
    PATH="$SHIM:$PATH" _rank_tasks
    wc -l < "$ORDERBOX/.calls" | tr -d ' '
}
TASK_FILES=(docs/tasks/next/1*-item.md)
calls="$(rank_calls)"; echo "  (rank_tasks commands: $calls)"
assert_eq "a 24-task chain ranks in at most 10 commands per task (240)" "yes" \
    "$([ "$calls" -le 240 ] && echo yes || echo "no ($calls)")"
TASK_FILES=(docs/tasks/next/1*-item.md)
_rank_tasks
assert_eq "…with the chain head first, carrying all 23 behind it" "100:23" \
    "$(basename "${TASK_FILES[0]}" | cut -d- -f1):$(_chain_of 100)"
# fail: under bash 3.2 each sprintbias_tests_use leaked one fd per task pair, so past
# ~11 tasks every **Depends on** read came back empty and the chain count was cut short.
assert_eq "…and ranking leaks no file descriptors" "$(ls /dev/fd | wc -l)" \
    "$(_rank_tasks; ls /dev/fd | wc -l)"
# fail: with a **Tests** script on every task, each pair re-read Tests and took ~7 s.
# A path with a folder reads as a check script, so each task's script is searched.
mkdir -p tests
for n in $(seq 100 123); do
    printf '**Tests**: tests/t%s.sh\n' "$n" >> "docs/tasks/next/$n-item.md"; echo "covers f$n.sh" > "tests/t$n.sh"
done
TASK_FILES=(docs/tasks/next/1*-item.md)
calls="$(rank_calls)"; echo "  (rank_tasks commands: $calls)"
assert_eq "…and with a Tests script on each, still at most 240" "yes" \
    "$([ "$calls" -le 240 ] && echo yes || echo "no ($calls)")"
TASK_FILES=(docs/tasks/next/1*-item.md)
_rank_tasks
assert_eq "…and still carries all 23 behind the head" "100:23" \
    "$(basename "${TASK_FILES[0]}" | cut -d- -f1):$(_chain_of 100)"
# The one-pass "used" key keeps the pair rules: a **Uses:** path overlaps through
# ./, // and a partial path; a Tests script names a file as a whole word only.
order_setup; cd "$ORDERBOX"; mkdir -p tests
utask() { printf '# Task %s: Item %s\n\n**Depends on**: none\n%s\n## Grounding\n\n**Touching:** %s\n%s\n' "$1" "$1" "$4" "$2" "$3" > "docs/tasks/next/$1-item.md"; }
utask 60 "a/x.sh" "" ""
utask 61 "q1.sh" "**Uses:** x.sh" ""
utask 62 "q2.sh" "" "**Tests**: tests/t62.sh"; echo "runs x.sh" > tests/t62.sh
utask 63 "y.sh, zz.sh" "" "**Tests**: tests/t63.sh"; echo "my_y.sh" > tests/t63.sh
utask 64 "./b//c.sh" "" ""
utask 65 "q5.sh" "**Uses:** b/c.sh" "**Tests**: tests/t65.sh"; echo "zz.sh-x" > tests/t65.sh
TASK_FILES=(docs/tasks/next/6*-item.md)
_rank_tasks
assert_eq "used by more tasks first: Uses and Tests words count, my_y.sh is not y.sh" \
    "60 63 64 61 62 65" "$(for f in "${TASK_FILES[@]}"; do basename "$f" | cut -d- -f1; done | tr '\n' ' ' | sed 's/ *$//')"
cd "$BOARD"

# Breaker (589): the size key reads **Touching:** the way the shared-file rule
# does (_declared_files), so every form an agent writes counts the same.
order_ids() { for f in "${TASK_FILES[@]}"; do basename "$f" | cut -d- -f1; done | tr '\n' ' ' | sed 's/ *$//'; }
order_setup; cd "$ORDERBOX"
otask 30 none "a.sh"
printf '# Task 31: Item 31\n\n**Depends on**: none\n\n## Grounding\n\n**Touching:**\n- b.sh\n- c.sh\n\n## Questions\n\n**Status: READY**\n' \
    > docs/tasks/next/31-item.md
otask 32 none "none"
otask 33 none "help/ (work, plan, promote, chat)"
printf '# Task 34: Item 34\n\n**Depends on**: none\n\n## Grounding\n\n- **Touching:** d.sh, e.sh, f.sh\n\n## Questions\n\n**Status: READY**\n' \
    > docs/tasks/next/34-item.md
otask 35 none "docs/{g.sh,h.sh,i.sh,j.sh}"
TASK_FILES=(docs/tasks/next/3*-item.md)
_rank_tasks
assert_eq "Touching as the shared-file rule reads it: braces, bullet label, list; none and notes count no paths" \
    "35 34 31 30 33 32" "$(order_ids)"
_rank_tasks
assert_eq "…and ranking again gives the same order" "35 34 31 30 33 32" "$(order_ids)"

# Depends on as people write it: #id, a leading zero, a trailing note.
order_setup; cd "$ORDERBOX"
otask 40; otask 41; otask 42; otask 43 "#42"; otask 44 "042 (needs the api)"; otask 45 "#43, 41"
TASK_FILES=(docs/tasks/next/4*-item.md)
_rank_tasks
assert_eq "#id, 042 and a noted id all count as edges" "42:3 43:1 41:1" \
    "$(printf '42:%s 43:%s 41:%s' "$(_chain_of 42)" "$(_chain_of 43)" "$(_chain_of 41)")"
assert_eq "…order: 42, then 41 and 43 (chain 1, lowest id), then the rest" "42 41 43 40 44 45" "$(order_ids)"
cd "$BOARD"

# After an earlier run: the chain head already done/, the next link leads.
chain_queue; mv "$ORDERBOX"/docs/tasks/next/12-item.md "$ORDERBOX"/docs/tasks/done/
run_order --steady >/dev/null
assert_eq "12 done by an earlier run: 13 (one behind it) leads" "13 10 11 14" "$(order_of)"
# work N: its chain runs first in chain order.
chain_queue; run_order 14 >/dev/null
assert_eq "work 14 runs 12, 13, then 14" "12 13 14" "$(order_of)"

# BREAK=plan end to end (task 587, 668): a plan chain runs no breaker and no
# audit, and the dependent launches on the poll its prerequisite lands.
echo "BREAK=plan: a plan member lands on proof and its dependent launches at once"
order_setup; otask 20; otask 21 20
mkdir -p "$ORDERBOX/docs/plans"
printf '# Plan 7: probe\n\n## Member tasks\n\n- #20\n- #21\n' > "$ORDERBOX/docs/plans/7-probe.md"
for n in 20 21; do
    f="$ORDERBOX/docs/tasks/next/$n-item.md"
    awk 'NR == 2 { print ""; print "**Plan**: 7" } { print }' "$f" > "$f.t" && mv "$f.t" "$f"
done
out="$( (cd "$ORDERBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$ORDERBOX/stub-cli" NO_COLOR=1 \
    SPRINTBIAS_PROGRESS_SECS=0 SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
    env -u SPRINTBIAS_FAST -u SPRINTBIAS_BREAK bash docs/sprintbias/scripts/work.sh --jobs 2 </dev/null 2>&1) || true)"
lno() { printf '%s\n' "$out" | grep -nF -- "$1" | head -1 | cut -d: -f1; }
assert_eq "no breaker runs on either plan member" "0" "$(printf '%s\n' "$out" | grep -c 'Breaker: running' || true)"
assert_eq "no AI audit on a plan member" "0" "$(printf '%s\n' "$out" | grep -c 'Audit: running\|Read-only audit' || true)"
assert_eq "20 lands, then 21 launches" "yes" \
    "$([ -n "$(lno 'Launched 2/2: 21-item.md')" ] && [ "$(lno 'Complete → docs/tasks/review/20-item.md')" -lt "$(lno 'Launched 2/2: 21-item.md')" ] && echo yes || echo no)"
assert_eq "both land in review/" "2" "$(ls "$ORDERBOX/docs/tasks/review" | grep -c '^2[01]-item' || true)"

# ══════════════════════════════════════════════════════════════════════
# Test: dependency-graph helpers (task 332 / plan 15, theme B).
#
# Hard asserts over the finished #328/#329/#331 surface so fold rewrite and
# stage classification cannot regress quietly. Runs against a throwaway seeding
# of the glitch matrix (docs/tests/fixtures/dep-glitch-matrix, IDs 9000–9099),
# never the real docs/tasks/. Sources the *repo* lib.sh so the asserts hit real
# product helpers, not copies. No live AI.
#
# Covers:
#   - sprintbias_classify_dep — missing vs folded vs archived-complete (never a
#     silent "unmet empty"), and its divergence from the older sprintbias_unmet_deps
#     walk (lib.sh: a missing prereq reads as satisfied there — asserted, not fixed)
#   - sprintbias_dependents_of — forward (Depends on) + reverse (Dependents/Blocks)
#   - sprintbias_ensure_reciprocal — adds the missing back-edge, idempotent
#   - sprintbias_rewrite_dep_id — fold A→B rewrites both ends, notes the kept file
#   - sprintbias_plan_index_drift — Plan reverse-index drift, both directions
#
# Discovered by run-all.sh (test-*.sh). Pure shell.
# ══════════════════════════════════════════════════════════════════════
echo "=== dep-graph ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -euo pipefail

PASS=0
FAIL=0
# REPO comes from the top of the file.
SEED="$REPO/docs/tests/fixtures/dep-glitch-matrix/seed.sh"

# Deterministic fold-note date so the kept-file marker asserts exactly.
export SPRINTBIAS_TODAY=2026-08-01

# Fresh throwaway board seeded from the fixture; helpers read docs/tasks/ from
# CWD, so we cd in after sourcing the repo lib.sh (the check-inventory pattern).
BOARD=$(mktemp -d)
trap 'rm -rf "$BOARD"' EXIT
bash "$SEED" "$BOARD" >/dev/null 2>&1
# shellcheck source=/dev/null
source "$REPO/docs/sprintbias/lib.sh"
cd "$BOARD"

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected '$expected', got '$actual')"; FAIL=$((FAIL + 1))
    fi
}

assert_contains() {
    local desc="$1" haystack="$2" needle="$3"
    if grep -qF "$needle" <<<"$haystack"; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected to contain '$needle'; got '$haystack')"; FAIL=$((FAIL + 1))
    fi
}

assert_empty() {
    local desc="$1" actual="$2"
    if [ -z "$actual" ]; then
        echo "  PASS: $desc"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc (expected empty, got '$actual')"; FAIL=$((FAIL + 1))
    fi
}

echo "=== dep-graph ==="

# ── classify_dep: one honest token per class, never silent unmet-empty ──
echo "sprintbias_classify_dep distinguishes missing / folded / archived-complete"
# 9010 has no file anywhere. Default policy names it 'missing' (not '' → the
# old silent green); the archived-is-complete reading is opt-in via the arg.
assert_eq "missing id → 'missing' by default"        "missing" "$(sprintbias_classify_dep 9010)"
assert_eq "missing id → override to 'done' on request" "done"    "$(sprintbias_classify_dep 9010 done)"
# 9011 sits in backlog/ but carries a **Folded into**: 9012 marker — it must
# report 'folded', never its stale backlog stage (kept-but-folded ≠ open work).
assert_eq "folded tombstone → 'folded' (not its backlog stage)" "folded" "$(sprintbias_classify_dep 9011)"
assert_eq "fold target of 9011 is 9012" "9012" "$(sprintbias_fold_target "$(sprintbias_task_path 9011)")"
# Archived-complete prereqs report their real stage.
assert_eq "done prereq → 'done'"     "done"   "$(sprintbias_classify_dep 9001)"
assert_eq "review prereq → 'review'" "review" "$(sprintbias_classify_dep 9002)"

# Divergence from the older walk is real and in scope to pin (not to change):
# sprintbias_unmet_deps drops a missing id (9010) as satisfied so a stale ref can
# never wedge the queue, while classify_dep names it 'missing' for the human.
echo "the older sprintbias_unmet_deps walk still reads a missing prereq as met"
assert_empty  "9055's only dep (missing 9010) is dropped by unmet_deps" \
    "$(sprintbias_unmet_deps docs/tasks/next/9055-*.md)"
assert_eq     "…but classify_dep still flags that same id" "missing" \
    "$(sprintbias_classify_dep 9010)"

# sprintbias_deps_not_sprint_ready: only backlog/ counts as "outside
# sprint". next/doing are in-sprint (frontier); review/done/missing/folded are
# finished. Distinct from unmet_deps, which also treats next/doing as unmet.
echo "sprintbias_deps_not_sprint_ready names only backlog/ prereqs"
# 9055 → missing 9010: archived-complete → empty (may enter next/).
assert_empty "missing prereq is sprint-ready (archived-complete)" \
    "$(sprintbias_deps_not_sprint_ready docs/tasks/next/9055-*.md)"
# 9060 → backlog 9009: outside sprint → must name 9009.
assert_eq "backlog prereq is NOT sprint-ready" "9009" \
    "$(sprintbias_deps_not_sprint_ready docs/tasks/next/9060-*.md)"
# 9051 → next peer 9003: in-sprint frontier → empty (may share next/).
assert_empty "next/ peer prereq is sprint-ready (frontier)" \
    "$(sprintbias_deps_not_sprint_ready docs/tasks/next/9051-*.md)"

# ── dependents_of: forward edges ∪ declared reverse edges ──────────────
echo "sprintbias_dependents_of unions forward (Depends on) and reverse edges"
# 9017: 9016 depends on it (forward only — 9017's Blocks omits 9016, the one-way
# case); 9075 is on both ends. Both must surface.
dep17="$(sprintbias_dependents_of 9017 | tr '\n' ' ')"
assert_contains "forward-only dependent 9016 found for 9017" "$dep17" "9016"
assert_contains "reverse+forward dependent 9075 found for 9017" "$dep17" "9075"
# 9001 (done): named by several Depends on lines and lists them back in Blocks.
dep01="$(sprintbias_dependents_of 9001 | tr '\n' ' ')"
assert_contains "9050 depends on 9001" "$dep01" "9050"
assert_contains "9085 depends on 9001" "$dep01" "9085"

# ── ensure_reciprocal: add the missing back-edge, then no-op ───────────
echo "sprintbias_ensure_reciprocal closes a one-way edge and is idempotent"
# 9016 depends on 9017 but 9017's reverse field omits 9016. Make it reciprocal.
changed="$(sprintbias_ensure_reciprocal 9017 9016)"
assert_contains "reports the file it changed" "$changed" "9017-"
assert_contains "9017's reverse edge now lists 9016" \
    "$(grep -m1 '^\*\*Blocks\*\*' docs/tasks/next/9017-*.md)" "9016"
assert_empty "second call is a no-op (already reciprocal)" \
    "$(sprintbias_ensure_reciprocal 9017 9016)"

# ── rewrite_dep_id: fold A→B rewrites both ends, notes the kept file ────
echo "sprintbias_rewrite_dep_id folds an id across dependents and marks the kept file"
# Fixture fold 9011→9012: the stale dependent 9056 must now point at 9012.
out="$(sprintbias_rewrite_dep_id 9011 9012)"
assert_contains "rewrite touched the stale dependent 9056" "$out" "9056-"
assert_contains "9056 Depends on now names 9012" \
    "$(grep -m1 '^\*\*Depends on\*\*' docs/tasks/next/9056-*.md)" "9012"

# A clean fold on fresh ids proves the kept-file note (9011 already carried one).
# 9090 stays on disk and is folded into 9092; 9091 depends on 9090.
cat > docs/tasks/backlog/9090-fold-source-kept.md <<'EOF'
# Task 9090: Fold source, kept on disk

**Depends on**: none
**Dependents**: none
EOF
cat > docs/tasks/next/9091-fold-dependent.md <<'EOF'
# Task 9091: Depends on the folded id

**Depends on**: 9090
**Dependents**: none
EOF
sprintbias_rewrite_dep_id 9090 9092 >/dev/null
assert_contains "dependent 9091 rewritten 9090→9092" \
    "$(grep -m1 '^\*\*Depends on\*\*' docs/tasks/next/9091-fold-dependent.md)" "9092"
assert_contains "kept file 9090 gains a dated fold note to 9092" \
    "$(cat docs/tasks/backlog/9090-fold-source-kept.md)" \
    "<!-- folded into #9092 2026-08-01 -->"

# ── plan_index_drift: task **Plan** field vs plan member list, both ways ─
echo "sprintbias_plan_index_drift catches Plan reverse-index drift in both directions"
drift="$(sprintbias_plan_index_drift)"
# 9081: plan 90 lists it, task says Plan: none  (member without the back-index)
assert_contains "9081 drift: listed by plan, field says none" "$drift" \
    "$(printf '9081\tnone\t90')"
# 9082: task says Plan: 90, plan omits it        (back-index claims a non-member)
assert_contains "9082 drift: field says 90, plan omits it" "$drift" \
    "$(printf '9082\t90\tnone')"
# 9083: task points Plan: 99 at a plan that does not exist
assert_contains "9083 drift: field points at a stale plan id" "$drift" "9083"

# ── CRLF task files: the readers strip CR (task 506) ─────────────────
echo "CRLF Depends on reads every id, no CR left"
printf '# Task 9097: crlf\r\n\r\n**Depends on**: 5, 6\r\n**Plan**: none\r\n' > docs/tasks/backlog/9097-crlf.md
assert_eq "meta_value carries no CR" "5, 6" "$(sprintbias_meta_value docs/tasks/backlog/9097-crlf.md "Depends on")"
assert_eq "CRLF Depends on: 5, 6 yields both ids" "id 5|id 6" \
    "$(sprintbias_iter_id_list "$(sprintbias_meta_value docs/tasks/backlog/9097-crlf.md "Depends on")" | paste -sd'|' -)"
assert_eq "a raw CR value still parses (no bad token)" "id 5|id 6" \
    "$(sprintbias_iter_id_list $'5, 6\r' | paste -sd'|' -)"
assert_eq "CRLF task title has no CR" "crlf" "$(task_title docs/tasks/backlog/9097-crlf.md)"
rm -f docs/tasks/backlog/9097-crlf.md
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
