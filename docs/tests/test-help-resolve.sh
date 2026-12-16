#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016
# Test: conversational help — `./sprint.sh help <plain words>` resolves words to
# one command (exact → joined → registry keywords), a candidate list (exit 0) or
# a miss (exit 1); bare help stays the static list off a terminal and opens the
# menu on one (SPRINTBIAS_HELP_TTY=1 simulates it): the main commands, then
# 1 list, 2 search, 3 walk through (learn, stubbed); a search miss offers the
# read-only AI (scripts/help-ask.sh, stubbed here — no real AI runs).
# Runs on a temp board that mirrors an install.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked}
cp -R "$SB_SRC/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
unset SPRINTBIAS_FAST SPRINTBIAS_HELP_TTY
export NO_COLOR=1

sb() { (cd "$B" && ./sprint.sh "$@" 2>&1) || true; }
rc() { (cd "$B" && ./sprint.sh "$@" >/dev/null 2>&1); echo $?; }
# tty_help INPUT — bare help on a simulated terminal, INPUT typed at the menu.
tty_help() { (cd "$B" && printf '%b' "$1" | SPRINTBIAS_HELP_TTY=1 ./sprint.sh help 2>&1) || true; }
tty_rc() { (cd "$B" && printf '%b' "$1" | SPRINTBIAS_HELP_TTY=1 ./sprint.sh help >/dev/null 2>&1); echo $?; }

PROMPT="Choose 1, 2 or 3 (Enter to quit):"

echo "Syntax"
check "sprint.sh parses"   'bash -n "$SB_SRC/sprint.sh"'
check "help-ask.sh parses" 'bash -n "$SB_SRC/docs/sprintbias/scripts/help-ask.sh"'

# ── Existing behavior ────────────────────────────────────────────────
echo "Unchanged"
out="$(sb help work)"
check "help work prints the work page"     '[[ "$out" == "./sprint.sh work"* ]] && grep -qF "$(head -1 "$B/docs/sprintbias/help/work.md")" <<<"$out"'
check "work --help matches help work"      '[ "$(sb work --help)" = "$out" ]'
out="$(sb help </dev/null)"
check "bare help off a terminal → list"    '[[ "$out" == *"Create:"* && "$out" == *"help <command>"* ]]'
check "bare help off a terminal → no prompt" '[[ "$out" != *"$PROMPT"* ]]'
check "bare help off a terminal → no menu"  '[[ "$out" != *"Walk me through"* ]]'
check "bare help </dev/null exits 0"       '[ "$(cd "$B" && ./sprint.sh help </dev/null >/dev/null 2>&1; echo $?)" = 0 ]'
check "SPRINTBIAS_HELP_TTY=0 never prompts" '[[ "$(cd "$B" && echo work | SPRINTBIAS_HELP_TTY=0 ./sprint.sh help 2>&1)" != *"$PROMPT"* ]]'

# ── Resolver ─────────────────────────────────────────────────────────
echo "Resolve"
out="$(sb help new idea)"
check "new idea → newidea page"            '[[ "$out" == "./sprint.sh newidea"* ]]'
check "page prints no Demo line"           '[[ "$out" != *"Demo:"* && "$out" != *"--demo"* ]]'
check "NEW Idea is case-insensitive"       '[ "$(sb help NEW Idea)" = "$out" ]'
check "idea → newidea (keyword)"           '[ "$(sb help idea)" = "$out" ]'
check "an idea? ignores filler + punctuation" '[ "$(sb help "an idea?")" = "$out" ]'
check "ideas → newidea (plural)"           '[ "$(sb help ideas)" = "$out" ]'
check "single hit exits 0"                 '[ "$(rc help idea)" = 0 ]'
out="$(sb help fix)"
check "several hits → candidate list"      '[[ "$out" == *"Commands that match"* && "$out" == *"  ship "* && "$out" == *"  validate "* ]]'
check "candidates carry the summary"       '[[ "$out" == *"Check task IDs and Depends on"* ]]'
check "candidate list prints no page"      '! grep -q "^\./sprint\.sh " <<<"$out"'
check "candidate list exits 0"             '[ "$(rc help fix)" = 0 ]'
out="$(sb help xyzzy frobnicate)"
check "miss → one line, then the hint"     '[ "$(wc -l <<<"$out" | tr -d " ")" = 2 ] && [[ "$out" == *"for helpful hints."* ]]'
check "miss → points at ./sprint.sh help"  '[[ "$out" == *"No command matches"* && "$out" == *"./sprint.sh help"* ]]'
check "miss exits 1"                       '[ "$(rc help xyzzy)" = 1 ]'
check "filler only is a miss"              '[ "$(rc help what is it)" = 1 ]'
check "no path escape via help words"      '[ "$(rc help ../help/work)" = 1 ]'

# ── Terminal menu ────────────────────────────────────────────────────
echo "Terminal menu"
# Stub the AI fallback and learn: record their arguments instead of running.
ASKLOG="$TMP/ask.log"; LEARNLOG="$TMP/learn.log"
for pair in "help-ask.sh:$ASKLOG" "learn.sh:$LEARNLOG"; do
    printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" > "%s"\necho LEARN-DEMO-STARTED\n' "${pair#*:}" > "$B/docs/sprintbias/scripts/${pair%%:*}"
    chmod +x "$B/docs/sprintbias/scripts/${pair%%:*}"
done

out="$(tty_help '\n')"
check "screen: main commands in newcomer order" 'grep -A5 "main commands" <<<"$out" | awk "{print \$1}" | tail -5 | tr "\n" " " | grep -qx "start chat work ship status "'
check "screen: chat line names <id>"       'grep -q "^  chat <id> " <<<"$out"'
check "screen: choice 1 list"              '[[ "$out" == *"1  List all commands and their use"* ]]'
check "screen: choice 2 search"            '[[ "$out" == *"2  Search for a command (e.g. work, chat)"* ]]'
check "screen: choice 3 walk through"      '[[ "$out" == *"3  Walk me through the whole process"* ]]'
check "screen: ends with the one question" '[[ "$out" == *"$PROMPT " ]]'
check "screen: 16 lines or fewer"          '[ "$(wc -l <<<"$out" | tr -d " ")" -le 16 ]'
check "screen: no list dump"               '[[ "$out" != *"Create:"* ]]'
check "Enter exits 0 quietly"              '[ "$(tty_rc "\\n")" = 0 ] && [ "$(tty_help "\\n")" = "$out" ]'
check "end of input exits 0 quietly"       '[ "$(tty_rc "")" = 0 ] && [ "$(tty_help "")" = "$out" ]'
check "unknown answer exits 0 quietly"     '[ "$(tty_rc "9\\n")" = 0 ] && [ "$(tty_help "9\\n")" = "$out" ]'

out="$(tty_help '1\n')"
check "1 → the full command list"          '[[ "$out" == *"$PROMPT"*"Create:"*"help <command>"* ]]'
check "1 exits 0"                          '[ "$(tty_rc "1\\n")" = 0 ]'

out="$(tty_help '2\nwork\n')"
check "2 work → the work page"             '[[ "$out" == *"Command or plain words:"*"./sprint.sh work"* ]]'
check "2 page offers no AI"                '[[ "$out" != *"Ask the AI instead?"* ]]'
out="$(tty_help '2\nnew idea\n')"
check "2 new idea → newidea page"          '[[ "$out" == *"./sprint.sh newidea"* ]]'
check "2 then Enter exits 0"               '[ "$(tty_rc "2\\n\\n")" = 0 ]'
rm -f "$ASKLOG"
out="$(tty_help '2\nhow do I undo a commit\nn\n')"
check "2 miss offers the AI"               '[[ "$out" == *"No command matches"*"Ask the AI instead? [y/N]"* ]]'
check "no → no AI"                         '[ ! -f "$ASKLOG" ]'
check "miss then no exits 0"               '[ "$(tty_rc "2\\nxyzzy\\nn\\n")" = 0 ]'
check "Enter at y/N → no AI"               'tty_rc "2\\nxyzzy\\n\\n" >/dev/null; [ ! -f "$ASKLOG" ]'
out="$(tty_help '2\nhow do I undo a commit\ny\n')"
check "yes opens the AI with the question" '[ "$(cat "$ASKLOG" 2>/dev/null)" = "how do I undo a commit" ]'
rm -f "$ASKLOG"
out="$(tty_help '2\nfix\ny\n')"
check "candidate list offers the AI too"   '[[ "$out" == *"Commands that match"*"Ask the AI instead?"* ]] && [ -f "$ASKLOG" ]'

rm -f "$LEARNLOG"
out="$(tty_help '3\n')"
check "3 → learn starts"                   '[[ "$out" == *"LEARN-DEMO-STARTED"* ]] && [ -f "$LEARNLOG" ]'
check "3 exits 0"                          '[ "$(tty_rc "3\\n")" = 0 ]'
cp "$SB_SRC/docs/sprintbias/scripts/learn.sh" "$B/docs/sprintbias/scripts/learn.sh"

# ── AI fallback session (stubbed CLI) ────────────────────────────────
echo "AI fallback"
cp "$SB_SRC/docs/sprintbias/scripts/help-ask.sh" "$B/docs/sprintbias/scripts/help-ask.sh"
GUIDE="$SB_SRC/docs/sprintbias/ai/help-ask.md"
check "guidance grounds in the registry"   'grep -q "help/_registry" "$GUIDE"'
check "guidance grounds in help pages"     'grep -q "help/<command>.md" "$GUIDE"'
check "guidance grounds in the manual"     'grep -q "DOCUMENTATION.md" "$GUIDE"'
check "guidance answers with ./sprint.sh"  'grep -q "\./sprint.sh" "$GUIDE"'
check "guidance is read-only"              'grep -qi "read-only" "$GUIDE"'

BIN="$TMP/bin"; mkdir -p "$BIN"
for cli in claude grok; do
    cat > "$BIN/$cli" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do printf '%s\n' "\$a"; done > "$TMP/$cli.args"
. "\$STUB_LIB" --stub; stub_result --raw ok --set 'session_id="x"'
EOF
    chmod +x "$BIN/$cli"
done
ask() {  # ask FLAG — run help-ask.sh through sprint.sh's provider flag, fast on
    (cd "$B" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u GROK_AGENT -u AI_AGENT \
        PATH="$BIN:$PATH" SPRINTBIAS_MODE=exec SPRINTBIAS_FAST=on SPRINTBIAS_RETRIES=0 SPRINTBIAS_STREAM=0 \
        bash -c "export SPRINTBIAS_CLI=$1; [ $1 = grok ] && export SPRINTBIAS_PROVIDER=grok-build || export SPRINTBIAS_PROVIDER=claude-code; bash docs/sprintbias/scripts/help-ask.sh 'how do I start?'" >/dev/null 2>&1) || true
}
ask claude
A="$TMP/claude.args"
check "claude: question reaches the CLI"   'grep -qF "how do I start?" "$A"'
check "claude: plan permission mode"       'grep -A1 -x -- "--permission-mode" "$A" | grep -qx plan'
check "claude: read tools only"            'grep -A1 -x -- "--allowedTools" "$A" | grep -qx "Read,Grep,Glob"'
check "claude: fast mode held off"         '! grep -qx -- "--dangerously-skip-permissions" "$A"'
check "claude: guidance appended"          'grep -q "Help: find the command" "$A"'
ask grok
A="$TMP/grok.args"
check "grok (-g): question reaches the CLI" 'grep -qF "how do I start?" "$A"'
check "grok: plan permission mode"         'grep -A1 -x -- "--permission-mode" "$A" | grep -qx plan'
check "grok: fast mode held off"           '! grep -qx -- "--always-approve" "$A"'

echo "Test: a failed command ends with one help hint at a terminal, none when read by a script"
echo "Where a new project's choices land"
out="$(sb help start)"
check "help start: choices land in docs/guides/build.md" '[[ "$out" == *"framework, tools and commands land in docs/guides/build.md"* ]]'
check "help start: the map points at it"                 '[[ "$out" == *"docs/project.md points at it"* ]]'
check "help start: a map you wrote stays"                '[[ "$out" == *"A docs/project.md you wrote stays as written"* ]]'
out="$(sb help profile)"
check "help profile: choices land in docs/guides/build.md" '[[ "$out" == *"settle lands in docs/guides/build.md"* ]]'
check "help profile: next step is start"                   '[[ "$out" == *"it names ./sprint.sh start \"what you"* ]]'
check "help profile: a map you wrote stays"                '[[ "$out" == *"A docs/project.md you wrote stays as written"* ]]'

# shellcheck source=lib-pty.sh
. "$ROOT/docs/tests/lib-pty.sh"
out="$(PTY_TIMEOUT=30 pty_run "cd '$B' && ./sprint.sh plan nosuchverb" 2>&1 || true)"
check "terminal: failed command names its help page" '[[ "$out" == *"Type '"'"'./sprint.sh help plan'"'"' for helpful hints."* ]]'
out="$(PTY_TIMEOUT=30 pty_run "cd '$B' && ./sprint.sh help zzzq" 2>&1 || true)"
check "terminal: help miss shows the hint once" '[ "$(grep -c "for helpful hints" <<<"$out")" = 1 ]'
out="$(sb plan nosuchverb)"
check "script: no hint when output is read by a script" '[[ "$out" != *"for helpful hints"* ]]'
out="$(PTY_TIMEOUT=30 pty_run "cd '$B' && ./sprint.sh help" 2>&1)"
check "terminal: a passing command adds nothing" '[[ "$out" != *"for helpful hints"* ]]'
pty_tally

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
