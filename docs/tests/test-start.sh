#!/usr/bin/env bash
# Test: ./sprint.sh start — the newcomer front door. A stub CLI logs the prompt
# start.sh hands it, so the log shows what the AI is told. Covers emit mode, the
# no-TTY one pass, a second run after the first, --help, the protocol's steps,
# every surface the command appears on, and setup.sh's "Get started" block.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export NO_COLOR=1

echo "=== test-start.sh ==="

B="$TMP/proj"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/ideas" "$B/docs/features" "$B/docs/plans" "$B/docs/tmp"
cp -R "$SB" "$B/docs/sprintbias"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias/config.local"
git -C "$B" init -q

# Stub CLI named claude on PATH, so the Claude profile hands it the system prompt; it
# appends every argument it was handed to docs/tmp/start-log.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/claude" <<'STUB'
#!/usr/bin/env bash
{ printf '%s\n' "$@"; echo "=== end of run ==="; } >> docs/tmp/start-log
exit 0
STUB
chmod +x "$TMP/bin/claude"

ENVS="env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT -u SPRINTBIAS_MODEL_DEFAULT PATH=$TMP/bin:$PATH SPRINTBIAS_CLI=claude"
run() {  # run MODE ARGS… → output, no terminal; rc in $RC
    local mode="$1"; shift
    RC=0
    OUT="$(cd "$B" && $ENVS SPRINTBIAS_MODE="$mode" bash sprint.sh start "$@" </dev/null 2>&1)" || RC=$?
}

echo "Test: emit mode prints the prompt for the agent in the chat and exits 0"
run emit
[ "$RC" -eq 0 ] && ok "emit exits 0" || bad "emit exits 0 (got $RC)"
has "emit hands the prompt over" "$OUT" "SprintBias: run the following in this session"
has "prompt points at the protocol" "$OUT" "docs/sprintbias/ai/start.md"
has "prompt names the project map" "$OUT" "Project map: none yet"
has "prompt carries the consequence rule" "$OUT" "A call is a Consequence when it adds, renames or changes"
lacks "protocol is not copied inline" "$OUT" "Take in what they have."
lacks "emit is not the one pass" "$OUT" "ONE PASS"

echo "Test: no TTY with a CLI runs one pass that drafts and ends with Next:"
rm -f "$B/docs/tmp/start-log"
run exec "a booking page for my salon"
[ "$RC" -eq 0 ] && ok "one pass exits 0" || bad "one pass exits 0 (got $RC)"
has "says it runs one pass" "$OUT" "Drafting everything in one pass"
LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
has "stub got the protocol pointer" "$LOG" "Read docs/sprintbias/ai/start.md"
has "stub got the consequence rule" "$LOG" "- Consequence: <what changes for people>, was"
has "one pass records Decided:" "$LOG" "record it as - Decided:"
has "one pass ends with Next:" "$LOG" "end with a Next: line"
has "the person's words open the run" "$LOG" "The person said: a booking page for my salon"

echo "Test: again and after — a second run starts clean"
run exec
[ "$RC" -eq 0 ] && ok "second run exits 0" || bad "second run exits 0 (got $RC)"
runs="$(grep -c '^=== end of run ===$' "$B/docs/tmp/start-log")"
[ "$runs" = 2 ] && ok "stub ran twice" || bad "stub ran twice (got $runs)"
second="$(awk 'f; /^=== end of run ===$/{f=1}' "$B/docs/tmp/start-log")"
has "second run greets and asks" "$second" "ask what they want"
lacks "second run carries no old words" "$second" "booking page"

echo "Test: with a project map, the prompt points at it"
printf '# Project map\n' > "$B/docs/project.md"
run emit
has "prompt names docs/project.md" "$OUT" "Project map: docs/project.md"
rm -f "$B/docs/project.md"

echo "Test: start --help shows its page and names plan start"
RC=0; OUT="$(cd "$B" && bash sprint.sh start --help 2>&1)" || RC=$?
[ "$RC" -eq 0 ] && ok "--help exits 0" || bad "--help exits 0 (got $RC)"
has "--help shows the page" "$OUT" "Start here: say what you want"
has "--help names the difference" "$OUT" "Not \`plan start\`"

echo "Test: plan start still dispatches to plan"
RC=0; OUT="$(cd "$B" && bash sprint.sh plan start --help 2>&1)" || RC=$?
lacks "plan start is not the front door" "$OUT" "Start here: say what you want"

echo "Test: ai/start.md lays out the flow in order"
P="$(cat "$SB/ai/start.md")"
order="$(grep -nE '^[0-9]\. \*\*(Take in what they have|Outline it|Plan the smallest win|Offer to build)' "$SB/ai/start.md" | cut -d: -f1 | tr '\n' ' ')"
[ "$(wc -w <<<"$order" | tr -d ' ')" = 4 ] && [ "$(tr ' ' '\n' <<<"$order" | grep . | sort -n | tr '\n' ' ')" = "$order" ] \
    && ok "four steps, in order" || bad "four steps, in order (lines: $order)"
has "drafts first" "$P" "**Draft first.**"
has "one question at a time" "$P" "**one question at a time**"
has "multiple choice with (suggested)" "$P" "multiple choice with one pick marked \`(suggested)\`"
has "records Decided:" "$P" "- Decided: X, because Y"
has "records Consequence:" "$P" "- Consequence:"
has "has the one pass" "$P" "## One pass"

echo "Test: every surface names start"
REG="$(grep -vE '^#|^$' "$SB/help/_registry")"
first="$(awk -F'|' '{gsub(/ /,"",$2); if ($2=="create") {gsub(/ /,"",$1); print $1; exit}}' <<<"$REG")"
[ "$first" = start ] && ok "registry: start leads create" || bad "registry: start leads create (got $first)"
has "manual Commands line" "$(cat "$ROOT/DOCUMENTATION.md")" "./sprint.sh start "
has "manual rule 6 names start" "$(grep -F '6. **Chat asks; work finishes.**' "$ROOT/DOCUMENTATION.md")" "\`start\`, \`chat\`"
has "command matrix row" "$(cat "$ROOT/docs/guides/command-matrix.md")" "start [words]"
has "command matrix placement row" "$(cat "$ROOT/docs/guides/command-matrix.md")" "walks a newcomer through several create steps"

echo "Test: setup.sh's Get started opens with ./sprint.sh start"
first_get="$(grep -A1 'echo "Get started:"' "$ROOT/setup.sh" | tail -1)"
has "first Get started line is start" "$first_get" "./sprint.sh start"
has "worded for a newcomer" "$first_get" "say what you want"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
