#!/usr/bin/env bash
# Test: crew up plan:N
# Covers starting a plan's crew in tmux: the orcha first, then each member the
# plan's Active: line names, re-runs that leave running windows alone, the
# fallback without tmux or inside an AI session (the orcha runs here), and the error cases.
# tmux and the AI CLI are stubs; no session starts.

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_UNDER_TEST="$(cd "$(dirname "$0")/../sprintbias/scripts" && pwd)/crew.sh"
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"

setup() {
    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT
    mkdir -p "$TMPDIR/docs/sprintbias/scripts" "$TMPDIR/docs/crew" "$TMPDIR/docs/plans" "$TMPDIR/bin" "$TMPDIR/bin-notmux"
    for s in backlog next doing blocked review "done"; do mkdir -p "$TMPDIR/docs/tasks/$s"; done
    cp "$SCRIPT_UNDER_TEST" "$TMPDIR/docs/sprintbias/scripts/crew.sh"
    cp "$SPRINTBIAS_SRC/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$TMPDIR/docs/sprintbias/cli"
    printf '**sprint_TASK_ID**: 0\n' > "$TMPDIR/docs/sprintbias/DOC_STATE.md"
    git -C "$TMPDIR" init -q

    # The AI CLI: present, never run (tmux is a stub).
    printf '#!/usr/bin/env bash\necho "claude stub ran: $*" >> "%s/claude.log"\n' "$TMPDIR" > "$TMPDIR/bin/claude"
    cp "$TMPDIR/bin/claude" "$TMPDIR/bin-notmux/claude"

    # tmux: windows live in $TMUX_STUB_STATE as "session window" lines (a third
    # word "dead": its program ended, remain-on-exit kept it), each session's
    # start folder as a "#path session folder" line; every call is logged. With
    # TMUX_STUB_ACTIVE set, a new session plays the orcha: a second later it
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

member() {  # member NAME [orcha]
    local o=no; [ -n "${2:-}" ] && o=yes
    printf '# Crew: %s\n\n**Role**: test\n**Orcha**: %s\n' "$1" "$o" > "$TMPDIR/docs/crew/$1.md"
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

echo "=== test-crew-up.sh ==="
setup

echo "Test 1: no orcha in docs/crew/"
plan 7 >/dev/null; reset_tmux
rc=0; out="$(up plan:7)" || rc=$?
check "exits 1" [ "$rc" -eq 1 ]
check "names crew add --orcha" has "$out" 'crew add <name> "<role>" --orcha'
check "opens no window" not_logged "new-session"

member boss orcha; member dill; member pixel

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

echo "Test 4: orcha first, waits for Active:, then a window per member"
rm -f "$TMPDIR"/docs/plans/*.md
pf="$(plan 5)"; reset_tmux
out="$(TMUX_STUB_PLAN="$TMPDIR/$pf" TMUX_STUB_ACTIVE="Active: dill (api), pixel" up plan 5)"
check "session plan-5 opens with the orcha's window on the plan" logged "new-session -d -s plan-5 -n boss -c $TMPDIR ./sprint.sh crew boss plan:5"
check "it waited for the board" has "$out" "Waiting up to 4s for the Active: line"
check "dill gets a window running crew dill" logged "new-window -d -t =plan-5: -n dill -c $TMPDIR ./sprint.sh crew dill plan:5"
check "pixel gets a window running crew pixel" logged "new-window -d -t =plan-5: -n pixel -c $TMPDIR ./sprint.sh crew pixel plan:5"
check "orcha starts before the members" [ "$(grep -n 'new-session' "$TMPDIR/tmux.log" | cut -d: -f1)" -lt "$(grep -n 'new-window' "$TMPDIR/tmux.log" | head -1 | cut -d: -f1)" ]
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
check "orcha left alone" has "$out" "boss (orcha) already runs in plan-5"
check "dill left alone" not_logged "-n dill"
check "kit starts" logged "new-window -d -t =plan-5: -n kit -c $TMPDIR ./sprint.sh crew kit plan:5"
check "no wait when the board has its line" lacks "$out" "Waiting up to"
check "says dill already runs" has "$out" "dill already runs."
check "last line is the next command" last_is "$out" "Next: tmux attach -t plan-5"

echo "Test 6: orcha window gone, members running: only the orcha restarts"
grep -v ' boss$' "$TMPDIR/tmux.state" > "$TMPDIR/tmux.tmp"; mv "$TMPDIR/tmux.tmp" "$TMPDIR/tmux.state"
: > "$TMPDIR/tmux.log"
out="$(up plan:5)"
check "orcha window reopens in the session" logged "new-window -d -t =plan-5: -n boss -c $TMPDIR ./sprint.sh crew boss plan:5"
check "members untouched" not_logged "-n dill"

echo "Test 7: Active: names a member with no file"
pf="$(plan 6 "Active: dill, ghost, pixel")"; reset_tmux
rc=0; out="$(up plan:6)" || rc=$?
check "exits 0" [ "$rc" -eq 0 ]
check "warns about ghost" has "$out" "Active: names ghost, who has no docs/crew/ghost.md; skipped."
check "ghost gets no window" not_logged "-n ghost"
check "pixel still starts" logged "-n pixel"

echo "Test 8: an empty Active: line (or none) runs only the orcha"
for board in "Active:" "- Active: none" "**Active:** boss"; do
    pf="$(plan 8 "$board")"; reset_tmux
    out="$(up plan:8)"
    check "'$board': orcha starts" logged "new-session -d -s plan-8 -n boss"
    check "'$board': no member window" not_logged "new-window"
    check "'$board': says the orcha runs the rest" has "$out" "the orcha runs the rest as subagents"
    check "'$board': ends with the next command" last_is "$out" "Next: tmux attach -t plan-8"
done

echo "Test 9: no Active: line before the wait ends"
pf="$(plan 9)"; reset_tmux
rc=0; out="$(CREW_UP_WAIT=2 up plan:9)" || rc=$?
check "exits 0" [ "$rc" -eq 0 ]
check "says the board has no Active: line" has "$out" "No Active: line on plan 9's ## Crew board after 2s"
check "ends with crew up plan:N again" last_is "$out" "Next: ./sprint.sh crew up plan:9 (starts the members once the board names them)"
check "only the orcha runs" not_logged "new-window"
echo "Active: outside ## Crew is not the board's line"
printf '\n## Notes\n\nActive: dill\n' >> "$TMPDIR/$pf"; reset_tmux
out="$(CREW_UP_WAIT=1 up plan:9)"
check "a Notes Active: line is ignored" has "$out" "No Active: line on plan 9's ## Crew board"

echo "Test 10: the orcha's window ends during the wait"
pf="$(plan 10)"; reset_tmux
out="$( (cd "$TMPDIR" && env -u TMUX PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_MODE=exec CREW_UP_WAIT=5 CREW_UP_POLL=1 \
    TMUX_STUB_STATE=/dev/null TMUX_STUB_LOG="$TMPDIR/tmux.log" bash docs/sprintbias/scripts/crew.sh up plan:10 2>&1) || true)"
check "stops waiting when the orcha's window is gone" has "$out" "boss's window ended before the board named its members"
check "ends with crew up again" last_is "$out" "Next: ./sprint.sh crew up plan:10"

echo "Test 11: inside an AI session (emit mode) the orcha runs here, no windows"
pf="$(plan 11 "Active: dill, ghost, pixel")"; reset_tmux
# A stub launcher records the orcha crew up hands over to.
printf '#!/usr/bin/env bash\necho "LAUNCHED $*"\n' > "$TMPDIR/sprint.sh"; chmod +x "$TMPDIR/sprint.sh"
rc=0; out="$( (cd "$TMPDIR" && PATH="$TMPDIR/bin:$PATH" SPRINTBIAS_MODE=emit TMUX_STUB_STATE="$TMPDIR/tmux.state" \
    TMUX_STUB_LOG="$TMPDIR/tmux.log" bash docs/sprintbias/scripts/crew.sh up plan:11 2>&1) )" || rc=$?
check "exits 0" [ "$rc" -eq 0 ]
check "warns why" has "$out" "this runs inside an AI session"
check "says the members run as subagents" has "$out" "runs its members as subagents"
check "hands over to the orcha" last_is "$out" "LAUNCHED crew boss plan:11"
check "opens no window" not_logged "new-"

echo "Test 12: without tmux it warns, suggests tmux, and runs the orcha here"
if PATH="$TMPDIR/bin-notmux:/usr/bin:/bin" command -v tmux >/dev/null 2>&1; then
    echo "  SKIP: tmux is in /usr/bin or /bin on this machine"
else
    rc=0; out="$( (cd "$TMPDIR" && PATH="$TMPDIR/bin-notmux:/usr/bin:/bin" SPRINTBIAS_MODE=exec \
        bash docs/sprintbias/scripts/crew.sh up plan:11 2>&1) )" || rc=$?
    check "exits 0" [ "$rc" -eq 0 ]
    check "warns tmux is missing" has "$out" "tmux is not installed"
    check "suggests tmux" has "$out" "Suggested: install tmux"
    check "hands over to the orcha" last_is "$out" "LAUNCHED crew boss plan:11"
fi
rm -f "$TMPDIR/sprint.sh"

echo "Test 13: the plan's own orcha wins when there are several"
member alpha orcha
pf="$(plan 13 "Active: dill")"; printf '**Crew**: boss\n' >> "$TMPDIR/$pf"; reset_tmux
out="$(up plan:13)"
check "the plan's **Crew** orcha starts" logged "new-session -d -s plan-13 -n boss"
pf="$(plan 14 "Active: dill")"; reset_tmux
out="$(up plan:14)"
check "else the first orcha in docs/crew/" logged "new-session -d -s plan-14 -n alpha"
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
check "the dead orcha window restarts in place" logged "respawn-window -k -t @plan-16/boss -c $TMPDIR ./sprint.sh crew boss plan:16"
check "the dead member window restarts in place" logged "respawn-window -k -t @plan-16/dill -c $TMPDIR ./sprint.sh crew dill plan:16"
check "says the orcha started, not already runs" lacks "$out" "boss (orcha) already runs"
check "a live member is left alone" not_logged "-n pixel"
pf="$(plan 17)"; reset_tmux
printf 'plan-17 boss dead\n#path plan-17 %s\n' "$TMPDIR" > "$TMPDIR/tmux.state"
out="$(up plan:17)"
check "a dead orcha window restarts before the wait" logged "respawn-window -k -t @plan-17/boss"
pf="$(plan 18)"; reset_tmux
( sleep 1; sed -i.bak 's/^plan-18 boss$/plan-18 boss dead/' "$TMPDIR/tmux.state" ) >/dev/null 2>&1 &
out="$(CREW_UP_WAIT=8 up plan:18)"; wait
check "the wait stops when the orcha's program ends in a kept window" has "$out" "boss's window ended before the board named its members"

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
check "run again: the project's session is found and left alone" has "$out" "boss (orcha) already runs in ${proj}-plan-19"
check "run again: no new session" not_logged "new-session"
pf="$(plan 20 "Active: dill")"; reset_tmux
printf 'plan-20 boss\n#path plan-20 %s\n' "$TMPDIR" > "$TMPDIR/tmux.state"
out="$(up plan:20)"
check "this project's own plan-N is reused" has "$out" "boss (orcha) already runs in plan-20"

echo "Test 17: up is a reserved member name"
rc=0; out="$(cd "$TMPDIR" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/crew.sh add up "x" 2>&1)" || rc=$?
check "crew add up is refused" [ "$rc" -eq 1 ]
check "the refusal names up" has "$out" "setup or up"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
