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
#   3. loop holds a task that stops short twice in one loop run (task 382):
#      incomplete twice stays in doing/ and the loop goes on; failed twice stops.
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail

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
for fn in _strip_outcome _stamp_outcome _outcome_brief _format_dep _needs_clause _unproven_note; do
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

echo "=== test-dep-work.sh ==="

# ── Hold messaging names the stage AND the next action ─────────────────
echo "_format_dep routes each prereq stage to its own action"
# backlog/ and blocked/ → not vetted / needs a decision → ./sprint.sh chat <id>
assert_contains "backlog prereq → chat <id>" "$(_format_dep 9009)" "chat 9009"
assert_contains "blocked prereq → chat <id>" "$(_format_dep 9008)" "chat 9008"
# doing/ splits three ways off the file itself, no fake ownership check:
assert_contains "doing incomplete → resume this run" "$(_format_dep 9006)" "resuming"
assert_contains "doing + ## Completed → route to review/" "$(_format_dep 9005)" "review/"
assert_contains "doing + failed Outcome → surfaces the result" "$(_format_dep 9007)" "failed"
# A blocked prereq with an incomplete Outcome names the reason, not a bare stage.
blk32="$(_format_dep 9032)"
assert_contains "blocked incomplete → shows Outcome result" "$blk32" "incomplete"
assert_contains "blocked incomplete → still offers chat" "$blk32" "chat 9032"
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

echo "sprintbias_unmet_deps releases on landed work and holds on unproven review/"
assert_eq "dependent on done/ (9085) is released" "" "$(sprintbias_unmet_deps docs/tasks/next/9085-*.md)"
assert_eq "dependent on done/ + proven review/ (9050) is released" "" \
    "$(sprintbias_unmet_deps docs/tasks/next/9050-*.md)"
assert_eq "dependent on unproven review/ (9090) holds on 9021" "9021" \
    "$(sprintbias_unmet_deps docs/tasks/next/9090-*.md)"
assert_contains "hold line says in review, unproven" "$(_format_dep 9021)" "in review, unproven"

# ── `## Outcome` stamp on an incomplete / failed / blocked route ───────
echo "_stamp_outcome writes a durable, idempotent Outcome block a hold line can read"
stamp_probe() {  # RESULT REASON
    local f="$BOARD/docs/tasks/doing/9999-outcome-probe.md"
    printf '# Task 9999: Outcome probe\n\n**Depends on**: none\n\n## Notes\nbody\n' > "$f"
    _stamp_outcome "$f" "$1" "$2"
    printf '%s' "$f"
}
for res in incomplete failed blocked; do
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

echo "work N brings its prerequisite chain in first"
out="$(bash "$WORK" 9051 --dry-run 2>&1)"
assert_contains "a next/ prereq runs ahead of N" "$out" "would work prerequisites 9003, then #9051"
out="$(bash "$WORK" 9068 --dry-run 2>&1)"
assert_contains "the chain is walked through each prereq's own prereqs" "$out" "prerequisites 9069, 9070, then #9068"
out="$(bash "$WORK" 9060 --dry-run 2>&1)"
assert_contains "a backlog/ prereq comes in through the gate" "$out" "prerequisites 9009, then #9060"
out="$(bash "$WORK" 9062 --dry-run 2>&1)"
assert_contains "a blocked/ prereq holds N" "$out" "held, waiting on: 9008 (blocked/"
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
assert_contains "…with one note: promote it or add a proof line" "$out" "./sprint.sh promote <id>"
assert_eq "…and the note prints once" "1" "$(printf '%s\n' "$out" | grep -c 'Note: review/')"

# ── loop: a run that stops short twice is held in doing/ (task 382) ────
# Its own sandbox (the framework + a stub CLI), not the glitch matrix. The stub
# finishes a task only when STUB_<id>=done; silent ends clean without
# ## Completed; crash exits 3.
echo "loop holds a task that stops short twice in one loop run"
LOOPBOX=$(mktemp -d)
trap 'rm -rf "$BOARD" "$LOOPBOX"' EXIT
loop_setup() {
    rm -rf "$LOOPBOX"; mkdir -p "$LOOPBOX"
    mkdir -p "$LOOPBOX"/docs/tasks/{next,doing,review,blocked,backlog,done} "$LOOPBOX/docs/tmp" "$LOOPBOX/docs/plans"
    cp -R "$REPO/docs/sprintbias" "$LOOPBOX/docs/sprintbias"
    rm -f "$LOOPBOX/docs/sprintbias/config.local" "$LOOPBOX/docs/project.md"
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
printf '{"type":"result","subtype":"success"}\n'
STUBEOF
    chmod +x "$LOOPBOX/stub-cli"
}
run_loopbox() {
    (cd "$LOOPBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$LOOPBOX/stub-cli" NO_COLOR=1 \
        SPRINTBIAS_PROGRESS_SECS=0 bash docs/sprintbias/scripts/loop.sh --no-break 2>&1) || true
}

loop_setup 100 101
out="$(STUB_100=silent run_loopbox)"
assert_contains "incomplete once: left in doing/ for the next pass" "$out" "100-item.md stopped short (incomplete) — left in doing/; the next pass resumes it"
assert_contains "incomplete twice: held in doing/" "$out" "100-item.md stopped short twice (incomplete) — left in doing/ for you"
assert_contains "…with its resume command" "$out" "Resume: ./sprint.sh work 100"
assert_contains "…and its log" "$out" "Log: docs/tmp/log-work-100-item-"
assert_eq "held task stays in doing/" "1" "$(ls "$LOOPBOX"/docs/tasks/doing/100-*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_eq "never swept to blocked/" "0" "$(ls "$LOOPBOX"/docs/tasks/blocked/*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_contains "stamped incomplete" "$(cat "$LOOPBOX"/docs/tasks/doing/100-item.md)" "**Result**: incomplete"
assert_eq "worked twice, each with one nudge (4 calls), then left alone" "4" "$(grep -c '^100$' "$LOOPBOX/docs/tmp/stub-calls")"
if grep -qF "Stopping: a task crashed twice" <<<"$out"; then
    echo "  FAIL: an incomplete repeat does not stop the loop"; FAIL=$((FAIL + 1))
else
    echo "  PASS: an incomplete repeat does not stop the loop"; PASS=$((PASS + 1))
fi
assert_eq "the rest of next/ still drains" "1" "$(ls "$LOOPBOX"/docs/tasks/review/101-*.md 2>/dev/null | wc -l | tr -d ' ')"
assert_contains "the summary lists the held task" "$out" "▸ Held in doing/ (stopped short twice this loop run):"

loop_setup 100 101
out="$(STUB_100=crash run_loopbox)"
assert_contains "failed twice: held in doing/" "$out" "100-item.md stopped short twice (failed) — left in doing/ for you"
assert_contains "…and the loop stops" "$out" "Stopping: a task crashed twice"
assert_contains "…naming the resume command" "$(printf '%s\n' "$out" | tail -1)" "Next: ./sprint.sh work 100"
assert_eq "failed task stays in doing/" "1" "$(ls "$LOOPBOX"/docs/tasks/doing/100-*.md 2>/dev/null | wc -l | tr -d ' ')"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
