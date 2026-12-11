#!/usr/bin/env bash
# Test: crew up plan:N (split from test-crew.sh). tmux and the AI CLI are
# stubs; no session starts. Covers the lead first, then each member the plan's
# Active: line names, re-runs that leave running windows alone, dead windows,
# another project's session, the fallback without tmux or inside an AI session
# (the lead runs here), and the error cases. (#785) crew <member> <id> waits
# while a live-held doing/ task shares its files. (#786) The plan's last
# landing, from a member or from work, names ship plan:N; guides/crew.md
# ## How the lead works, ## Closing a plan and ## Claiming match.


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


# ══ crew up plan:N ══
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
cp "$(dirname "$SCRIPT_UNDER_TEST")/signoff-lib.sh" "$TMPDIR/docs/sprintbias/scripts/signoff-lib.sh"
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

echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
