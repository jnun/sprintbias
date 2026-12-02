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
rm -f "$B/docs/sprintbias.local.conf"
git -C "$B" init -q

# Stub CLI named claude on PATH, so the Claude profile hands it the system prompt; it
# appends every argument it was handed to docs/tmp/start-log.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/claude" <<'STUB'
#!/usr/bin/env bash
{ printf '%s\n' "$@"; echo "=== end of run ==="; } >> docs/tmp/start-log
# STUB_PLANS="7 9" writes those plans, as a session that planned a win would.
for n in ${STUB_PLANS:-}; do printf '# Plan %s: Win\n\n**Status:** DRAFT\n\n## Member tasks\n\n' "$n" > "docs/plans/$n-win.md"; done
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
has "emit names the chat section" "$OUT" "Follow ## Already in a chat in docs/sprintbias/ai/start.md"

echo "Test: no TTY with a CLI runs one pass that drafts and ends with Next:"
rm -f "$B/docs/tmp/start-log"
run exec "a booking page for my salon"
[ "$RC" -eq 0 ] && ok "one pass exits 0" || bad "one pass exits 0 (got $RC)"
has "says it runs one pass" "$OUT" "Drafting everything in one pass"
LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
lacks "a new session is not told it is in a chat" "$LOG" "IN THIS CHAT"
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

echo "Test: one pass that made a plan prints Next: work plan, no question"
rm -f "$B/docs/plans/"[0-9]*.md
RC=0; OUT="$(cd "$B" && $ENVS SPRINTBIAS_MODE=exec STUB_PLANS="7" bash sprint.sh start "a salon page" <&- 2>&1)" || RC=$?
[ "$RC" -eq 0 ] && ok "stdin closed: exits 0" || bad "stdin closed: exits 0 (got $RC)"
lacks "stdin closed: no question" "$OUT" "Build it now?"
has "stdin closed: Next names the plan" "$OUT" "Next: ./sprint.sh work plan 7"
lacks "stdin closed: nothing built" "$OUT" "Working plan 7"
run exec "a salon page"
lacks "no new plan: no question" "$OUT" "Build it now?"
has "no new plan: one Next line" "$OUT" "No plan yet. Next: ./sprint.sh status"
lacks "no new plan: old plan not offered" "$OUT" "work plan 7"
run emit
lacks "emit: the terminal does not ask" "$OUT" "Build it now?"
lacks "emit: prompt keeps step 4" "$OUT" "THE TERMINAL ASKS"
rm -f "$B/docs/plans/"[0-9]*.md

echo "Test: in a terminal, Build it now? runs work plan on yes and stops on no"
# shellcheck source=lib-pty.sh
. "$ROOT/docs/tests/lib-pty.sh"
pstart() {  # pstart PLANS KEYS → OUT from start under a terminal, KEYS typed at the question
    # Each run starts with no run.lock: an earlier run's lock names a pid that a
    # parallel suite's work.sh can reuse, which would stop this run as "live".
    rm -f "$B/docs/plans/"[0-9]*.md "$B/docs/tmp/start-log" "$B/docs/tmp/run.lock"
    # The typist waits up to 60s for the question, so a busy machine never
    # gets the key before start asks. It then stays open until start answers:
    # a typist that ends closes the terminal's input, and on a busy machine that
    # end of input (^D) can reach the question before the key does.
    OUT="$(PTY_TIMEOUT=90 pty_run "cd '$B' && $ENVS SPRINTBIAS_MODE=exec STUB_PLANS='$1' bash sprint.sh start 'a salon page'" \
        "pty_wait 'Build it now?' 60 >/dev/null; printf '$2'
         for _ in \$(seq 1 300); do grep -qE 'Working plan|Next: ' \"\$PTY_OUT\" && break; sleep 0.1; done" 2>&1)"
}
show() { [ "$FAIL" -eq "$1" ] || printf '%s\n' "$OUT" | sed 's/^/        /'; }  # show N → OUT when a check failed since FAIL was N
pstart "7" 'y\r'
has "yes: asks" "$OUT" "Build it now? [Y/n]"
has "yes: runs work plan" "$OUT" "Working plan 7"
has "terminal: prompt says the terminal asks" "$(cat "$B/docs/tmp/start-log")" "THE TERMINAL ASKS"
pstart "7" '\r'
has "enter (default yes): runs work plan" "$OUT" "Working plan 7"
pstart "7" 'n\r'
has "no: asks" "$OUT" "Build it now? [Y/n]"
lacks "no: builds nothing" "$OUT" "Working plan 7"
has "no: prints Next" "$OUT" "Next: ./sprint.sh work plan 7"
# Again and after: a lock left naming a live work.sh-like pid (a reused pid)
# must not stop the next run; pstart starts each run with no lock.
bash -c 'exec -a work.sh sleep 120' & fk=$!
echo "$fk work 00:00:00" > "$B/docs/tmp/run.lock"
pstart "7 9" 'y\r'; f0=$FAIL
kill "$fk" 2>/dev/null; wait "$fk" 2>/dev/null || true
has "two plans: offers the highest" "$OUT" "Working plan 9"
lacks "two plans: not the lower" "$OUT" "Working plan 7"
lacks "two plans: a stale lock does not stop the run" "$OUT" "is live in this checkout"
show "$f0"
pty_tally
rm -f "$B/docs/plans/"[0-9]*.md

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

echo "Test: ai/start.md turns the material into one tagged outline"
has "reads the sources folder" "$P" "Every file in their sources folder"
has "and what was said" "$P" "plus everything they said in this session"
has "creates the idea with a name" "$P" "\`./sprint.sh newidea \"<name>\"\`; always pass the name"
has "taken name: continue or a new name" "$P" "That idea already exists. a. Continue that one (suggested)"
has "fills the Sources line" "$P" "\`**Sources:**\` line to the sources folder"
has "tag: from a file" "$P" "\`(from: brief.docx)\`"
has "tag: from a PDF" "$P" "\`(from: brief.pdf)\`"
has "tag: from you" "$P" "\`(from: you)\`"
has "tag: assumed" "$P" "\`(assumed)\`"
has "names conflicts" "$P" "\`## Conflicts\`"
has "conflicts carry a suggested fix" "$P" "\`(suggested)\` resolution"
has "answered points turn from: you" "$P" "the point turns \`(from: you)\`"
has "closes with ## Decided" "$P" "\`## Decided\` section"
has "keeps feynman's checks" "$P" "real people with a real"
has "full draft first" "$P" "**Show the full draft** first"
has "gaps one at a time, most important first" "$P" "one question at a time, most important first"
has "two to four lettered options" "$P" "two to four lettered"
has "stops at who, what, why, first version" "$P" "who it's for, what it is, why it"
has "your call takes the suggested picks" "$P" "\"your call\""
has "has the resume section" "$P" "## Coming back to an idea"

echo "Test: start docs/ideas/<name>.md resumes the idea instead of starting over"
I="$B/docs/ideas"
mkdir -p "$I/sources/2026-01-01-0900" "$TMP/inbox"
printf '# Idea: Salon\n\n**Sources:** `docs/ideas/sources/2026-01-01-0900/`\n' > "$I/salon.md"
printf '# Idea: Shop\n\n**Sources:** what you said\n' > "$I/shop.md"
printf 'old notes\n' > "$I/sources/2026-01-01-0900/notes.md"
printf 'new notes\n' > "$TMP/inbox/extra.txt"
srcdirs() { find "$I/sources" -mindepth 1 -maxdepth 1 -type d | sort; }
before="$(srcdirs)"
for form in docs/ideas/salon.md ./docs/ideas/salon.md "$I/salon.md"; do
    rm -f "$B/docs/tmp/start-log"
    run exec "$form"
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
    has "$form: prompt names the idea" "$LOG" "THEIR IDEA: they are coming back to docs/ideas/salon.md"
    has "$form: prompt names its sources folder" "$LOG" "its sources folder docs/ideas/sources/2026-01-01-0900/"
    has "$form: opening continues it" "$LOG" "The person is back to continue docs/ideas/salon.md"
    lacks "$form: intake does not copy it" "$OUT" "Bringing in your files"
done
[ "$(srcdirs)" = "$before" ] && ok "resume makes no new sources folder" || bad "resume makes no new sources folder"

echo "Test: a missing idea path goes to intake, which names it missing"
rm -f "$B/docs/tmp/start-log"
run exec docs/ideas/nope.md
LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
lacks "missing: not resumed" "$LOG" "THEIR IDEA"
has "missing: intake names it" "$OUT" "docs/ideas/nope.md: no such file or folder"

echo "Test: the template and a sources file are sources, never resumed"
for form in docs/ideas/.TEMPLATE-idea.md docs/ideas/sources/2026-01-01-0900/notes.md; do
    [ -f "$B/$form" ] || cp "$ROOT/docs/ideas/.TEMPLATE-idea.md" "$B/$form"
    rm -f "$B/docs/tmp/start-log"
    run exec "$form"
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
    lacks "$form: not resumed" "$LOG" "THEIR IDEA"
    has "$form: brought in" "$OUT" "Bringing in your files"
    has "$form: lands in a sources folder" "$LOG" "THEIR FILES: what the person brought came in to docs/ideas/sources/"
done
find "$I/sources" -mindepth 1 -maxdepth 1 -type d ! -name 2026-01-01-0900 -exec rm -rf {} +

echo "Test: an idea plus a file imports it into the idea's sources folder"
rm -f "$B/docs/tmp/start-log"
run exec docs/ideas/salon.md "$TMP/inbox/extra.txt"
LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
has "idea+file: resumes the idea" "$LOG" "THEIR IDEA: they are coming back to docs/ideas/salon.md"
has "idea+file: files land in its folder" "$LOG" "came in to docs/ideas/sources/2026-01-01-0900/"
[ -f "$I/sources/2026-01-01-0900/extra.txt.md" ] && ok "idea+file: readable copy in its folder" || bad "idea+file: readable copy in its folder"
[ "$(srcdirs)" = "$before" ] && ok "idea+file: no new folder" || bad "idea+file: no new folder"

# Resume with files that never came in: the idea's folder stays, and the AI hears
# that none came in (#661). Once through the converter, once through the copy
# start.sh makes when python3 fails (a stub that exits 1).
mkdir -p "$TMP/badpy"
printf '#!/bin/sh\nexit 1\n' > "$TMP/badpy/python3"; chmod +x "$TMP/badpy/python3"
for how in converter fallback; do
    _envs="$ENVS"
    [ "$how" = fallback ] && ENVS="$ENVS PATH=$TMP/badpy:$TMP/bin:$PATH"
    echo "Test ($how): an idea plus only missing paths says none came in"
    rm -f "$B/docs/tmp/start-log"
    run exec docs/ideas/salon.md ./gone.txt
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
    [ -d "$I/sources/2026-01-01-0900" ] && ok "$how all-missing: idea's folder kept" || bad "$how all-missing: idea's folder kept"
    has "$how all-missing: says no files came in" "$OUT" "No files came in"
    has "$how all-missing: AI told none came in" "$LOG" "THEIR FILES: none came in"
    lacks "$how all-missing: AI not told files arrived" "$LOG" "came in to docs/ideas/sources/"
    has "$how all-missing: still reads the idea's folder" "$LOG" "its sources folder docs/ideas/sources/2026-01-01-0900/"

    echo "Test ($how): an idea plus one good and one missing path reports the good one"
    printf 'more notes\n' > "$TMP/inbox/more.txt"
    rm -f "$B/docs/tmp/start-log"
    run exec docs/ideas/salon.md "$TMP/inbox/more.txt" ./gone.txt
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
    has "$how one-of-two: lands in the idea's folder" "$LOG" "came in to docs/ideas/sources/2026-01-01-0900/"
    lacks "$how one-of-two: not told none came in" "$LOG" "THEIR FILES: none came in"
    [ "$how" = fallback ] && has "fallback one-of-two: copied as-is" "$OUT" "Kept 1 of 2 as-is"
    [ "$(srcdirs)" = "$before" ] && ok "$how one-of-two: no new folder" || bad "$how one-of-two: no new folder"
    rm -f "$I/sources/2026-01-01-0900"/more*
    ENVS="$_envs"
done

echo "Test: an idea whose Sources folder is gone gets a new folder"
rm -f "$B/docs/tmp/start-log"
run exec docs/ideas/shop.md "$TMP/inbox/extra.txt"
LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
has "no folder: resumes the idea" "$LOG" "THEIR IDEA: they are coming back to docs/ideas/shop.md"
lacks "no folder: names no old folder" "$LOG" "its sources folder"
[ "$(srcdirs | wc -l | tr -d ' ')" = 2 ] && ok "no folder: one new folder" || bad "no folder: one new folder"
find "$I/sources" -mindepth 1 -maxdepth 1 -type d ! -name 2026-01-01-0900 -exec rm -rf {} +

# Polish (plan 36): an idea saved with Windows line endings, or whose Sources line
# names a file inside the folder, still resumes into that folder.
echo "Test: a CRLF idea and a Sources line naming a file both find the idea's folder"
printf '# Idea: Salon\r\n\r\n**Sources:** docs/ideas/sources/2026-01-01-0900/\r\n' > "$I/crlf.md"
printf '# Idea: Salon\n\n**Sources:** [brief](docs/ideas/sources/2026-01-01-0900/brief.docx), and you\n' > "$I/link.md"
for form in crlf link; do
    rm -f "$B/docs/tmp/start-log"
    run exec "docs/ideas/$form.md" "$TMP/inbox/extra.txt"
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
    has "$form: files land in the idea's folder" "$LOG" "came in to docs/ideas/sources/2026-01-01-0900/"
    [ "$(srcdirs)" = "$before" ] && ok "$form: no new folder" || bad "$form: no new folder ($(srcdirs | tr '\n' ' '))"
    find "$I/sources" -mindepth 1 -maxdepth 1 -type d ! -name 2026-01-01-0900 -exec rm -rf {} +
    rm -f "$I/sources/2026-01-01-0900"/extra*
done
rm -f "$I/crlf.md" "$I/link.md"

echo "Test: two ideas resume the first and bring the second in"
rm -f "$B/docs/tmp/start-log"
run exec docs/ideas/salon.md docs/ideas/shop.md
LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
has "two ideas: resumes the first" "$LOG" "THEIR IDEA: they are coming back to docs/ideas/salon.md"
lacks "two ideas: second is not resumed" "$LOG" "coming back to docs/ideas/shop.md"
[ -f "$I/sources/2026-01-01-0900/shop.md" ] && ok "two ideas: second copied as a source" || bad "two ideas: second copied as a source"
rm -rf "$I/salon.md" "$I/shop.md" "$I/sources"

echo "Test: ai/start.md plans features and one smallest-win plan"
has "one feature per piece" "$P" "One feature per big piece of the outline"
has "newfeature call" "$P" "\`./sprint.sh newfeature \"<name>\"\`"
has "feature links the idea" "$P" "From the idea: docs/ideas/<name>.md"
has "taken feature name" "$P" "link the existing"
has "taken feature: distinct name" "$P" "pick a distinct name"
has "names the smallest win" "$P" "least work that gives them something to see"
has "tasks under the feature" "$P" "\`./sprint.sh newtask \"<what>\" <feature>\`"
has "tested Done when" "$P" "Done when as checks a test proves"
has "READY left to the gate" "$P" "Leave READY to the gate"
has "groups with newplan" "$P" "\`./sprint.sh newplan \"<name>\" <ids>\`"
has "rest goes to backlog" "$P" "Everything else becomes backlog tasks"
has "three-task cap" "$P" "The first plan holds at most three tasks."
has "cut until it fits" "$P" "Cut"
has "cuts recorded as Decided" "$P" "record each cut as"
has "plan gets ## Decided" "$P" "\`## Decided\` section you add to the"
STACK="$(sed -n '/^6\. \*\*The stack/,/^7\. /p' "$SB/ai/start.md")"
has "picks the stack with no code and no map" "$STACK" "In a project with no code and no project map"
has "never asks for a framework" "$STACK" "Never ask
   them to choose a framework."
has "stack goes to the build guide" "$STACK" "**\`docs/guides/build.md\`** (create it when absent): the framework,
     dependencies, tooling and commands, each a top-level bullet in rule form
     with a few words on why"
has "existing guide keeps the person's rules" "$STACK" "When the file exists, add yours after the person's
     existing rules and keep theirs as written."
has "short map: architecture fact" "$STACK" "a one-line architecture fact under"
has "short map: stack lines" "$STACK" "the stack on the **Language:** and **Framework:** lines"
has "short map: Build points at the guide" "$STACK" "\`\`**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps\`\`"
has "planned folder in plain words" "$STACK" "Name a planned folder in plain words"
# Breaker (polish): start's map test matches profile's, so a stub map (title +
# a field) left by an earlier run is the map, not the person's own text.
has "person's own map: any mark of the map" "$STACK" "one with no mark of the map: no \`# Project Profile\`
   title, no \`## Code\`, \`## Commands\` or \`## Policy\` heading, no
   **Language:**, **Framework:** or **Checked:** line)"
# Breaker (polish): the short map carries the stamp, or every work run after
# start nudges "no **Checked:** stamp".
has "short map ends with the Checked stamp" "$STACK" "ending with \`**Checked:** YYYY-MM-DD\` (today) so \`profile check\` passes."
has "person's own map: kept, map after it, one line" "$STACK" "keep their text
     as written, add the map's sections after it, and say so in one line."
has "the guide is the record" "$STACK" "\`docs/guides/build.md\` is the record."
has "summary: what you'll get" "$P" "**What you'll get:**"
has "summary: in what order" "$P" "**In what order:**"
has "summary: what you'll check" "$P" "**What you'll be asked to check:** the plan's Signoff (human)"
has "chat: asks Build it now?" "$P" "Build it now? a. Yes (suggested) b. Not yet"
has "chat: first work plan run" "$P" "run
   \`./sprint.sh work plan <plan id>\`; it starts the plan"
has "chat: gate then second run" "$P" "follow that prompt, then run \`./sprint.sh work plan <plan id>\` again"
has "one pass ends with work plan" "$(sed -n '/^## One pass/,$p' "$SB/ai/start.md")" "Next: ./sprint.sh work plan <plan id>"
lacks "no plan start <plan id>" "$P" "plan start <plan id>"
has "terminal hand-off named" "$P" "\`THE TERMINAL ASKS\`"

echo "Test: an agent already in a chat runs the flow in place"
CHAT="$(sed -n '/^## Already in a chat/,/^## /p' "$SB/ai/start.md")"
has "chat section exists" "$CHAT" "## Already in a chat"
has "chat: no nested session" "$CHAT" "no new session and no
\`./sprint.sh start\`"
has "chat: imports files with import-doc.py" "$CHAT" "\`import-doc.py\`"
has "chat: writes with the create commands" "$CHAT" "\`newidea\`, \`newfeature\`, \`newtask\`, \`newplan\`"
has "chat: asks Build it now? itself" "$CHAT" "ask \"Build it now?\" yourself"
M="$ROOT/DOCUMENTATION.md"
trig="$(sed -n '/^## Rules for AI agents/,/^1\. /p' "$M")"
has "manual: trigger near the top of the rules" "$trig" "follow \`docs/sprintbias/ai/start.md\` in this chat"
has "manual: trigger covers notes and files" "$trig" "hands over notes or files"
n="$(grep -n 'follow `docs/sprintbias/ai/start.md` in this chat' "$M" | cut -d: -f1)"
[ -n "$n" ] && sed -n "$((n - 1))p" "$M" | grep -qF "When a person describes what they want built" \
    && ok "manual: trigger is two lines" || bad "manual: trigger is two lines"
G="$ROOT/GETSTARTED.md"
first_h2="$(grep -m1 '^## ' "$G")"
[ "$first_h2" = "## New to this?" ] && ok "GETSTARTED opens with New to this?" || bad "GETSTARTED opens with New to this? (got $first_h2)"
NEW="$(sed -n '/^## New to this?/,/^## What you need/p' "$G")"
has "GETSTARTED: open Claude in your project folder" "$NEW" "in your project folder"
has "GETSTARTED: tell it what you want" "$NEW" "Tell it what you want"
has "GETSTARTED: attach or point at files" "$NEW" "Attach your notes or documents, or point at where they are"
has "GETSTARTED: start is the terminal route" "$NEW" "In a terminal,
\`./sprint.sh start\` does the same"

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
second_get="$(grep -A2 'echo "Get started:"' "$ROOT/setup.sh" | tail -1)"
has "code project: profile, then start" "$second_get" "Project with code: ./sprint.sh profile maps it first, then ./sprint.sh start"

echo "Test: GETSTARTED's First run takes setup's order"
FR="$(sed -n '/^## First run/,/^## The loop/p' "$G")"
has "empty folder goes to start" "$FR" "New, empty folder: say what you want to build"
empty_cmd="$(awk '/New, empty folder/{f=1} f && /^\.\/sprint\.sh/{print; exit}' <<<"$FR")"
has "empty folder's first command is start" "$empty_cmd" './sprint.sh start "what you want"'
code_cmds="$(awk '/Project with code/{f=1} f && /^\.\/sprint\.sh/' <<<"$FR" | awk '{print $2}' | tr '\n' ' ')"
[ "$code_cmds" = "profile start " ] && ok "code: profile, then start" || bad "code: profile, then start (got $code_cmds)"

# ══════════════════════════════════════════════════════════════════════
# Test: ./sprint.sh start <file|folder>… — the person's files come in before the
# session opens. A stub CLI logs the prompt start.sh hands it, so the log shows
# which folder the AI is told about. Covers one file, several files plus a
# folder, a name with spaces and parentheses (given relative to the caller's
# folder), no paths, every path missing, no python3 on PATH, a failing python3
# stub, two runs in one minute, the protocol's drop-in rules, and the help line.
# ══════════════════════════════════════════════════════════════════════
echo "=== start-intake ==="
_counts="$(mktemp)"; _rc=0
(
PASS=0; FAIL=0
set -uo pipefail
# ROOT comes from the top of the file.
SB="$ROOT/docs/sprintbias"
PASS=0; FAIL=0

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export NO_COLOR=1

echo "=== start <file|folder> ==="

B="$TMP/proj"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/ideas" "$B/docs/features" "$B/docs/plans" "$B/docs/tmp"
cp -R "$SB" "$B/docs/sprintbias"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
git -C "$B" init -q

# The person's material lives outside the project, as on a real machine.
IN="$TMP/inbox"
mkdir -p "$IN/sample code"
printf 'Salon booking\n\nClients pick a time.\n' > "$IN/notes.txt"
printf '%%PDF-1.4 brief\n' > "$IN/brief.pdf"
printf 'print("hi")\n' > "$IN/sample code/app.py"
python3 - "$IN/My Brief (final).docx" <<'PY'
import sys, zipfile
body = ('<?xml version="1.0"?><w:document xmlns:w="http://schemas.openxmlformats.org/'
        'wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>Book a haircut online</w:t>'
        '</w:r></w:p></w:body></w:document>')
with zipfile.ZipFile(sys.argv[1], "w") as z:
    z.writestr("[Content_Types].xml", '<?xml version="1.0"?><Types/>')
    z.writestr("word/document.xml", body)
PY

# Stub CLI named claude: appends every argument it was handed to docs/tmp/start-log.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/claude" <<'STUB'
#!/usr/bin/env bash
{ printf '%s\n' "$@"; echo "=== end of run ==="; } >> docs/tmp/start-log
exit 0
STUB
chmod +x "$TMP/bin/claude"

# A PATH with every tool but python3, and one whose python3 exits non-zero
# (a stock Mac's /usr/bin/python3 stub without the developer tools).
mkdir -p "$TMP/nopy" "$TMP/badpy"
IFS=: read -r -a _dirs <<<"$PATH"
for d in "${_dirs[@]}"; do
    [ -d "$d" ] || continue
    for f in "$d"/*; do
        n="$(basename "$f")"
        case "$n" in python3*|python) continue ;; esac
        [ -x "$f" ] && [ ! -e "$TMP/nopy/$n" ] && ln -s "$f" "$TMP/nopy/$n"
    done
done
printf '#!/bin/sh\necho "xcode-select: note: no developer tools were found" >&2\nexit 1\n' > "$TMP/badpy/python3"
chmod +x "$TMP/badpy/python3"

SRC="$B/docs/ideas/sources"
run() {  # run PATH CALLER_DIR ARGS… → output; rc in $RC; the stub's log in $LOG
    local path="$1" dir="$2"; shift 2
    rm -f "$B/docs/tmp/start-log"
    RC=0
    OUT="$(cd "$dir" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        -u SPRINTBIAS_MODEL_DEFAULT -u SPRINTBIAS_CALLER_DIR PATH="$TMP/bin:$path" SPRINTBIAS_CLI=claude \
        SPRINTBIAS_MODE=exec bash "$B/sprint.sh" start "$@" </dev/null 2>&1)" || RC=$?
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
}
folders() { find "$SRC" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort; }
newest()  { folders | tail -n 1; }
pattern='^[0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{4}(-[0-9]+)?$'

echo "Test: no paths runs no intake and opens the session as before"
run "$PATH" "$B"
[ "$RC" -eq 0 ] && ok "exits 0" || bad "exits 0 (got $RC)"
[ ! -e "$SRC" ] && ok "makes no sources folder" || bad "makes no sources folder"
lacks "no intake line" "$OUT" "Bringing in your files"
lacks "prompt names no files" "$LOG" "THEIR FILES"
has "greets and asks" "$LOG" "ask what they want"

echo "Test: one file comes in and the prompt names its folder"
run "$PATH" "$B" "$IN/notes.txt"
[ "$RC" -eq 0 ] && ok "exits 0" || bad "exits 0 (got $RC)"
F1="$(newest)"; rel1="docs/ideas/sources/$(basename "$F1")"
[[ "$(basename "$F1")" =~ $pattern ]] && ok "folder is YYYY-MM-DD-HHMM" || bad "folder is YYYY-MM-DD-HHMM (got $F1)"
[ -f "$F1/notes.txt.md" ] && ok "readable .md beside the copy" || bad "readable .md beside the copy"
has "converter lines shown" "$OUT" "1 of 1 came in."
has "prompt names the folder" "$LOG" "came in to $rel1/"
has "opening names the folder" "$LOG" "The person brought files to $rel1/"
cp -R "$F1" "$TMP/first-snapshot"

echo "Test: again and after — a second run in the same minute makes a new folder"
run "$PATH" "$B" "$IN/notes.txt"
n="$(folders | wc -l | tr -d ' ')"
[ "$n" = 2 ] && ok "two folders" || bad "two folders (got $n)"
F2="$(newest)"
[ "$F2" != "$F1" ] && ok "second run names its own folder" || bad "second run names its own folder"
has "prompt names the second folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F2")/"
diff -r "$TMP/first-snapshot" "$F1" >/dev/null && ok "first folder byte-identical" || bad "first folder byte-identical"

echo "Test: several files plus a folder, mixed with words"
run "$PATH" "$B" "a salon site" "$IN/notes.txt" "$IN/brief.pdf" "$IN/sample code"
F="$(newest)"
[ -f "$F/notes.txt.md" ] && [ -f "$F/brief.pdf" ] && [ -f "$F/sample code/app.py" ] \
    && ok "files and folder came in" || bad "files and folder came in ($(ls "$F" 2>&1))"
has "3 of 3 came in" "$OUT" "3 of 3 came in."
has "words still open the run" "$LOG" "The person said: a salon site"
has "prompt names the folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F")/"

echo "Test: a name with spaces and parentheses, relative to the caller's folder"
run "$PATH" "$IN" "My Brief (final).docx"
F="$(newest)"
[ -f "$F/My Brief (final).docx" ] && ok "original kept under its name" || bad "original kept under its name ($(ls "$F" 2>&1))"
grep -qF "Book a haircut online" "$F/My Brief (final).docx.md" 2>/dev/null \
    && ok "converted to .md" || bad "converted to .md"
has "prompt names the folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F")/"
lacks "the name is not read as words" "$LOG" "The person said:"

echo "Test: every path missing — converter lines, no folder named, session opens"
before="$(folders | wc -l | tr -d ' ')"
run "$PATH" "$IN" "gone.docx" "also gone.pdf"
[ "$RC" -eq 0 ] && ok "exits 0" || bad "exits 0 (got $RC)"
has "skipped line names the path as typed" "$OUT" "skipped    gone.docx: no such file or folder"
has "converter count" "$OUT" "0 of 2 came in."
has "says none came in" "$OUT" "No files came in"
after="$(folders | wc -l | tr -d ' ')"
[ "$before" = "$after" ] && ok "no new folder" || bad "no new folder ($before → $after)"
lacks "prompt names no folder" "$LOG" "came in to docs/ideas/sources/"
has "prompt says none came in" "$LOG" "THEIR FILES: none came in"
has "session still opened" "$LOG" "=== end of run ==="

for mode in nopy badpy; do
    if [ "$mode" = nopy ]; then
        echo "Test: python3 absent from PATH — originals kept as-is"; P="$TMP/nopy"
    else
        echo "Test: a failing python3 stub — originals kept as-is"; P="$TMP/badpy:$PATH"
    fi
    before="$(folders | wc -l | tr -d ' ')"
    run "$P" "$B" "$IN/My Brief (final).docx" "$IN/sample code" "$IN/gone.txt"
    [ "$RC" -eq 0 ] && ok "$mode: exits 0" || bad "$mode: exits 0 (got $RC; $OUT)"
    F="$(newest)"
    after="$(folders | wc -l | tr -d ' ')"
    [ "$after" = $((before + 1)) ] && ok "$mode: one new folder" || bad "$mode: one new folder ($before → $after)"
    [[ "$(basename "$F")" =~ $pattern ]] && ok "$mode: same folder pattern" || bad "$mode: same folder pattern (got $F)"
    cmp -s "$IN/My Brief (final).docx" "$F/My Brief (final).docx" && ok "$mode: original byte-identical" || bad "$mode: original byte-identical"
    [ -f "$F/sample code/app.py" ] && ok "$mode: folder copied" || bad "$mode: folder copied"
    [ "$(grep -c 'kept as-is\|Kept .* as-is' <<<"$OUT")" = 1 ] && ok "$mode: one kept-as-is line" || bad "$mode: one kept-as-is line ($OUT)"
    has "$mode: prompt names the folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F")/"
done

# Polish (plan 36): `start .` hands over the project folder itself, which holds the
# sources folder. The converter skips it; the copy fallback skips it the same way
# instead of copying the whole project, .git included, into itself.
for mode in converter badpy; do
    echo "Test ($mode): start . skips the folder that holds the sources folder"
    if [ "$mode" = converter ]; then P="$PATH"; else P="$TMP/badpy:$PATH"; fi
    before="$(folders | wc -l | tr -d ' ')"
    run "$P" "$B" .
    [ "$RC" -eq 0 ] && ok "$mode dot: exits 0" || bad "$mode dot: exits 0 (got $RC)"
    has "$mode dot: names why" "$OUT" "it holds the folder files are copied into"
    has "$mode dot: says none came in" "$OUT" "No files came in"
    [ "$(folders | wc -l | tr -d ' ')" = "$before" ] && ok "$mode dot: no new folder" || bad "$mode dot: no new folder"
    [ -z "$(find "$SRC" -name .git 2>/dev/null)" ] && ok "$mode dot: project not copied into itself" || bad "$mode dot: project not copied into itself"
done

echo "Test: the fallback's clash rule matches import-doc.py's (-2 suffix)"
grep -qF '"%s-%d" % (stamp, n)' "$SB/scripts/import-doc.py" && ok "converter uses <stamp>-N" || bad "converter uses <stamp>-N"
grep -qF 'dest="$base/$stamp-$n"' "$SB/scripts/start.sh" && ok "start.sh uses <stamp>-N" || bad "start.sh uses <stamp>-N"
grep -qF 'strftime("%Y-%m-%d-%H%M")' "$SB/scripts/import-doc.py" && grep -qF 'date +%Y-%m-%d-%H%M' "$SB/scripts/start.sh" \
    && ok "same stamp format" || bad "same stamp format"

echo "Test: ai/start.md covers files dropped in mid-session"
P="$(cat "$SB/ai/start.md")"
has "runs import-doc --into the folder" "$P" "import-doc.py --into <that folder>"
has "without --into when no folder yet" "$P" "With no folder yet, run it without \`--into\`"
has "uses the printed folder" "$P" "use the folder it prints"
has "saves pasted text as .md" "$P" "save it as a \`.md\` file in the"
has "reads PDF, image and folder itself" "$P" "**PDF, image and folder items** come in as copies: read them yourself"

echo "Test: help and registry show the usage and the Google Docs export line"
H="$(cat "$SB/help/start.md")"
has "help usage" "$H" "./sprint.sh start [file or folder…]"
has "Google Docs export line" "$H" "From Google Docs, export first: File, Download, then Microsoft Word (.docx) or Markdown (.md)."
suffix="$(awk -F'|' '{c=$1; gsub(/ /,"",c); if (c=="start") {s=$3; gsub(/^ +| +$/,"",s); print s; exit}}' "$SB/help/_registry")"
[ "$suffix" = "[file or folder…]" ] && ok "registry usage-suffix matches" || bad "registry usage-suffix matches (got $suffix)"
echo "$PASS $FAIL" > "$_counts"
) || _rc=$?
read -r _p _f < "$_counts" || { _p=0; _f=0; }; rm -f "$_counts"
PASS=$((PASS + ${_p:-0})); FAIL=$((FAIL + ${_f:-0}))
[ "$_rc" -ne 0 ] && [ "${_f:-0}" -eq 0 ] && { echo "  FAIL: section exited $_rc"; FAIL=$((FAIL + 1)); }

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
