#!/usr/bin/env bash
# Test: chat <folder> — the per-task card and the one-ahead prefetch.
#   card     → Created (age), alignment N/10, RELEVANT|OUTDATED; Solves; Impact;
#              WORKABLE | NEEDS UPDATE; Status; recommendation; keys, in order
#   fallback → missing or malformed fields print '?', the sweep carries on
#   suggest  → one key marked (suggested) by the rule; none when no field gives one
#   prefetch → card N+1 fetched before card N's key is read; a changed file is
#              fetched again; nothing outlives the sweep ([q], Ctrl-C, the end)
#   prompts  → exec and emit prompts name every field and source
#   plans    → sprintbias_plan_add_member; [p] to an open, new or STARTED plan,
#              cancel and refusal paths, [d] then [p], the summary's next commands
# Drives the real script through a pseudo-terminal (script(1)); skips without one.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }

if ! command -v script >/dev/null 2>&1; then echo "  SKIP: no script(1)"; echo "Results: 0 passed, 0 failed"; exit 0; fi

TMP="$(mktemp -d)"
SLOW="29.$$7"   # the stub's slow sleep, unique to this run so copies can share a machine
trap 'pkill -f "sleep $SLOW\$" 2>/dev/null; rm -rf "$TMP"' EXIT
source "$ROOT/docs/tests/lib-pty.sh"
export NO_COLOR=1
ago() { python3 -c 'import datetime,sys; print(datetime.date.today() - datetime.timedelta(days=int(sys.argv[1])))' "$1"; }

board() {  # board NAME -> a scratch project with an empty backlog/
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done,blocked} "$b/docs/tmp" "$b/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    rm -f "$b/docs/sprintbias/config.local" "$b/docs/project.md"
    git -C "$b" init -q
    printf '%s' "$b"
}

task() {  # task BOARD ID CREATED [REPLY] -> backlog task whose stub reply is REPLY
    local f="$1/docs/tasks/backlog/$2-task-$2.md"
    printf '# Task %s: task %s\n\n**Created**: %s\n**Depends on**: none\n\n## Problem\n\nX.\n' "$2" "$2" "$3" > "$f"
    [ $# -ge 4 ] && printf '%s\n' "$4" > "$1/docs/tmp/reply-$2-task-$2.md"
}

FULL='STATUS: READY
ALIGNMENT: 8
RELEVANCE: RELEVANT
SOLVES: Adds the export button.
IMPACT: Touches app/export.ts and the toolbar.
WORKABLE: WORKABLE
RECOMMENDATION: Commit it to the sprint.'

# Stub CLI: logs each verdict prompt's task file, keeps the last prompt, sleeps
# when docs/tmp/slow-<task> exists, and replies with docs/tmp/reply-<task>
# (else the FULL card).
cat > "$TMP/stub" <<STUB
#!/usr/bin/env bash
prompt=""
while [ \$# -gt 0 ]; do case "\$1" in -p) prompt="\$2"; shift 2 ;; *) shift ;; esac; done
f="\$(printf '%s\n' "\$prompt" | sed -n 's/^Read the task file at: //p' | head -1)"
n="\$(basename "\$f")"
echo "\$f" >> docs/tmp/stub-log
printf '%s\n' "\$prompt" > docs/tmp/last-prompt
[ -f "docs/tmp/slow-\$n" ] && sleep $SLOW
if [ -f "docs/tmp/reply-\$n" ]; then cat "docs/tmp/reply-\$n"; else cat <<'EOF'
$FULL
EOF
fi
STUB
chmod +x "$TMP/stub"

# sweep BOARD SCRIPT [ENV...] -> sweep output; SCRIPT is shell run as the
# terminal's typist (sleep, printf keys, edit files) with BOARD as cwd.
sweep() {
    local b="$1" typist="$2"; shift 2
    local cmd="cd '$b' && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT SPRINTBIAS_MODE=exec SPRINTBIAS_CLI='$TMP/stub' TMPDIR='$b/tmp' $* bash docs/sprintbias/scripts/chat-folder.sh backlog"
    pty_run "$cmd" "cd '$b' && { $typist
}" | tr -d '\r'
}

# A typist step that times out writes one line here; typist_tally prints each as
# a FAIL and counts it (the typist's own output goes into the terminal).
TYPIST_FAILS="$TMP/typist-fails"; export TYPIST_FAILS
typist_tally() {
    local l
    while IFS= read -r l; do bad "typist: $l"; done < <(cat "$TYPIST_FAILS" 2>/dev/null)
}

# left_in DIR -> pids of processes still open on DIR (their cwd): this run's
# sandbox only, never a machine-wide match.
left_in() {
    local d; d="$(cd "$1" && pwd -P)" || return 0
    if command -v lsof >/dev/null 2>&1; then lsof -t -- "$d" 2>/dev/null || true
    else for p in /proc/[0-9]*; do [ "$(readlink "$p/cwd" 2>/dev/null)" = "$d" ] && echo "${p#/proc/}"; done; fi
}

# Typist steps, no fixed sleeps: CARD waits for the first card's key row and
# the screen to settle, KEY for the screen to settle again (keys typed early
# wait in the terminal), PREFETCHED for card 2's prefetch to have started, and
# END for the sweep to finish and its summary to print (the typist ending
# closes the terminal's input).
CARD='pty_wait "[q] Quit" 30; pty_quiet'
KEY='pty_quiet'
PREFETCHED='for _ in $(seq 1 200); do grep -qF 2-task-2.md docs/tmp/stub-log 2>/dev/null && break; sleep 0.1; done
grep -qF 2-task-2.md docs/tmp/stub-log 2>/dev/null || echo "card 2 prefetch never started in 20 s ($PWD)" >> "$TYPIST_FAILS"'
END='pty_wait "Sweep complete" 20; pty_quiet 5'

card() {  # card OUT N TOTAL -> the lines of card N (header through key row)
    awk -v h="[$2/$3] " 'index($0, h) == 1 && $0 !~ /thinking/ {f=1} f {print} f && /\[q\] Quit/ {exit}' <<<"$1"
}

order() {  # order NAME TEXT NEEDLE... -> each needle on a later line than the last
    local name="$1" text="$2" last=0 n line; shift 2
    for n in "$@"; do
        line="$(grep -nF -- "$n" <<<"$text" | head -1 | cut -d: -f1)"
        if [ -z "$line" ] || [ "$line" -le "$last" ]; then bad "$name (out of order or missing: $n)"; return; fi
        last="$line"
    done
    ok "$name"
}

echo "Test 1: the card, in order, and the prefetch"
B="$(board one)"
task "$B" 1 "$(ago 47)"
task "$B" 2 "$(ago 1)"
out="$(sweep "$B" "$CARD; $PREFETCHED; cp docs/tmp/stub-log docs/tmp/log-at-key1; printf 's\n'; $KEY; printf 's\n'; $END")"
c1="$(card "$out" 1 2)"
order "card: fields in order" "$c1" "Created $(ago 47) (47 days), alignment 8/10, RELEVANT" \
    "Solves: Adds the export button." "Impact: Touches app/export.ts and the toolbar." \
    "WORKABLE" "Status: READY" "Commit it to the sprint." "[w] Commit to sprint (gate) (suggested)"
has "card: one day reads singular" "$(card "$out" 2 2)" "Created $(ago 1) (1 day), alignment 8/10"
has "prefetch: card 2 asked before card 1's key" "$(cat "$B/docs/tmp/log-at-key1" 2>/dev/null)" "2-task-2.md"
[ "$(grep -c '2-task-2.md' "$B/docs/tmp/stub-log")" -eq 1 ] && ok "prefetch: card 2 fetched once" || bad "prefetch: card 2 fetched once"
lacks "prefetch: no wait line for card 2" "$out" "[2/2] 2-task-2.md — thinking"
has "sweep: completes" "$out" "Sweep complete"
[ -z "$(ls -A "$B/tmp")" ] && ok "end: no temp file left" || bad "end: no temp file left ($(ls "$B/tmp"))"

echo "Test 2: missing and malformed fields fall back, the sweep carries on"
B="$(board two)"
task "$B" 1 "not-a-date" "STATUS: READY
RECOMMENDATION: Look again."
task "$B" 2 "$(ago -3)" "STATUS: READY
ALIGNMENT: 15
RELEVANCE: maybe
SOLVES: Fixes the header.
IMPACT: Touches header.css.
WORKABLE: NEEDS UPDATE: name the breakpoint."
sed -i.bak '/Created/d' "$B/docs/tasks/backlog/1-task-1.md" && rm -f "$B"/docs/tasks/backlog/*.bak
out="$(sweep "$B" "$CARD; printf 's\n'; $KEY; printf 's\n'; $END")"
c1="$(card "$out" 1 2)"; c2="$(card "$out" 2 2)"
has "fallback: missing Created"   "$c1" "Created ?, alignment ?/10, ?"
has "fallback: Solves"            "$c1" "Solves: ?"
has "fallback: Impact"            "$c1" "Impact: ?"
has "fallback: Workable"          "$c1" "Workable: ?"
lacks "fallback: no suggestion"   "$c1" "(suggested)"
has "fallback: future Created"    "$c2" "Created ?, alignment ?/10, ?"
has "fallback: out-of-range score" "$c2" "alignment ?/10"
has "fallback: carries on to card 2" "$c2" "Solves: Fixes the header."
has "fallback: NEEDS UPDATE names the change" "$c2" "NEEDS UPDATE: name the breakpoint."
has "fallback: sweep completes"   "$out" "Sweep complete"
eval "$(sed -n '/^read_created()/,/^}/p' "$SB/scripts/chat-folder.sh")"
for d in not-a-date 2026-13-40 "2026-09-10 later"; do
    printf '# Task 9: x\n\n**Created**: %s\n' "$d" > "$TMP/created.md"
    has "fallback: malformed Created '$d'" "$(read_created "$TMP/created.md")" "Created ?"
done
printf '# Task 9: x\n\n**Created:** %s\n' "$(ago 2)" > "$TMP/created.md"
has "created: bold-colon form reads" "$(read_created "$TMP/created.md")" "Created $(ago 2) (2 days)"

echo "Test 3: the suggested key"
B="$(board three)"
task "$B" 1 "$(ago 5)" "$(sed 's/^STATUS: READY/STATUS: COMPLETE/; s/RELEVANT$/OUTDATED/' <<<"$FULL")"
task "$B" 2 "$(ago 5)" "$(sed 's/RELEVANT$/OUTDATED/' <<<"$FULL")"
task "$B" 3 "$(ago 5)" "$(sed 's/^WORKABLE: WORKABLE/WORKABLE: NEEDS UPDATE: split it in two/' <<<"$FULL")"
task "$B" 4 "$(ago 5)"
task "$B" 5 "$(ago 5)" "STATUS: STALE"
out="$(sweep "$B" "$CARD; for k in s s s s s; do printf 's\n'; $KEY; done; $END")"
has "suggest: COMPLETE on backlog → [w]" "$(card "$out" 1 5)" "[w] Commit to sprint (gate) (suggested)"
has "suggest: OUTDATED → [k]"            "$(card "$out" 2 5)" "[k] Kill it (suggested)"
has "suggest: NEEDS UPDATE → [d]"        "$(card "$out" 3 5)" "[d] Define it (go deep) (suggested)"
has "suggest: WORKABLE → [w]"            "$(card "$out" 4 5)" "[w] Commit to sprint (gate) (suggested)"
lacks "suggest: no field → no mark"      "$(card "$out" 5 5)" "(suggested)"
[ "$(grep -c '(suggested)' <<<"$out")" -eq 4 ] && ok "suggest: one mark per card" || bad "suggest: one mark per card"

echo "Test 4: a file changed during card 1 is fetched again"
B="$(board four)"
task "$B" 1 "$(ago 5)"
task "$B" 2 "$(ago 5)"
out="$(sweep "$B" "$CARD; $PREFETCHED; $KEY; echo '- edited' >> docs/tasks/backlog/2-task-2.md; printf 's\n'; $KEY; printf 's\n'; $END")"
[ "$(grep -c '2-task-2.md' "$B/docs/tmp/stub-log")" -eq 2 ] && ok "invalidate: card 2 fetched again" || bad "invalidate: card 2 fetched again ($(cat "$B/docs/tmp/stub-log"))"
has "invalidate: card 2 shown" "$(card "$out" 2 2)" "Solves: Adds the export button."

echo "Test 5: [q] and Ctrl-C stop a running prefetch"
for how in quit ctrl-c; do
    B="$(board "five-$how")"
    task "$B" 1 "$(ago 5)"
    task "$B" 2 "$(ago 5)"
    touch "$B/docs/tmp/slow-2-task-2.md"
    # The key goes in once card 1 waits for it and card 2's prefetch runs.
    wait_key="pty_wait '[q] Quit' 30; $PREFETCHED; pty_wait '  > ' 5"
    if [ "$how" = quit ]; then keys="$wait_key"'; printf "q\n"; pty_quiet 5'; else keys="$wait_key"'; printf "\003"; pty_quiet 5'; fi
    t0=$SECONDS
    out="$(sweep "$B" "$keys")"
    # The stub sleeps 29s: a sweep that waits it out instead of stopping it is slow.
    [ $((SECONDS - t0)) -lt 15 ] && ok "$how: sweep ends without waiting on the prefetch" \
        || bad "$how: sweep ends without waiting on the prefetch ($((SECONDS - t0))s)"
    for _ in $(seq 1 30); do pgrep -f "sleep $SLOW\$" >/dev/null || break; sleep 0.1; done
    has "$how: card 2 prefetch had started" "$(cat "$B/docs/tmp/stub-log")" "2-task-2.md"
    pgrep -f "sleep $SLOW\$" >/dev/null && bad "$how: no prefetch process left" || ok "$how: no prefetch process left"
    [ -z "$(ls -A "$B/tmp")" ] && ok "$how: no temp file left" || bad "$how: no temp file left ($(ls "$B/tmp"))"
    pkill -f "sleep $SLOW\$" 2>/dev/null
done

echo "Test 6: both prompts name every field and source"
B="$(board six)"
task "$B" 1 "$(ago 5)"
sweep "$B" "$CARD; printf 'q\n'; $KEY" >/dev/null
# shellcheck disable=SC2034  # read below through ${!name}
EXEC="$(cat "$B/docs/tmp/last-prompt")"
EMIT="$(cd "$B" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/chat-folder.sh backlog 2>&1)"
for name in EXEC EMIT; do
    p="${!name}"
    for needle in ALIGNMENT RELEVANCE SOLVES IMPACT WORKABLE "NEEDS UPDATE" OUTDATED \
        "docs/project.md when present" "'- Decided:' lines in docs/tasks/review/ and docs/tasks/done/" \
        "do not load those folders whole" "the code the task names"; do
        has "prompt $name: $needle" "$p" "$needle"
    done
done
has "prompt EMIT: card order"     "$EMIT" "Created YYYY-MM-DD (N days), alignment N/10, RELEVANT or OUTDATED"
has "prompt EMIT: suggested rule" "$EMIT" "STATUS COMPLETE on backlog/ or blocked/ suggests [w]"
# The prompt is one -p argument: an inner double quote once split it.
has "prompt EMIT: not in done/ stays quoted" "$EMIT" "(not 'file is in done/')"

echo "Test 6b: 20 sweeps quit with [q], five at a time, each end within 10 s"
B="$(board sixb)"
task "$B" 1 "$(ago 5)"
for wave in 1 2 3 4; do
    for n in 1 2 3 4 5; do
        ( t0=$SECONDS; o="$(PTY_TIMEOUT=30 sweep "$B" 'pty_wait "  > " 30; printf "q\n"' 2>/dev/null)"
          grep -qF "Sweep complete" <<<"$o" && echo "$((SECONDS - t0))" || echo "never" ) > "$TMP/quit-$wave-$n" &
    done
    wait
done
slow="$(cat "$TMP"/quit-* | awk '$1 == "never" || $1 > 10' | grep -c . || true)"
[ "$(cat "$TMP"/quit-* | grep -c .)" -eq 20 ] && [ "$slow" -eq 0 ] && ok "quit: 20 of 20 sweeps end within 10 s" \
    || bad "quit: 20 of 20 sweeps end within 10 s ($slow slow or unfinished: $(cat "$TMP"/quit-* | tr '\n' ' '))"

echo "Test 7: replies in the shapes models really send"
B="$(board seven)"
# Bulleted fields, as a model formatting a list sends them.
task "$B" 1 "$(ago 5)" "- STATUS: READY
- ALIGNMENT: 7
- RELEVANCE: RELEVANT
- SOLVES: Adds the bulleted export.
- IMPACT: Touches app/list.ts.
- WORKABLE: WORKABLE
- RECOMMENDATION: Work the bulleted one."
# No STATUS line, and a status word inside free text: no status is guessed.
task "$B" 2 "$(ago 5)" "ALIGNMENT: 6
RELEVANCE: RELEVANT
SOLVES: Marks a task COMPLETE when its tests pass.
IMPACT: Touches promote.sh.
WORKABLE: NEEDS UPDATE: name the C:\new folder
RECOMMENDATION: Define the C:\temp path first."
out="$(sweep "$B" "$CARD; printf 's\n'; $KEY; printf 's\n'; $END")"
c1="$(card "$out" 1 2)"; c2="$(card "$out" 2 2)"
has "shape: bulleted alignment"      "$c1" "alignment 7/10, RELEVANT"
has "shape: bulleted Solves"         "$c1" "Solves: Adds the bulleted export."
has "shape: bulleted WORKABLE"       "$c1" "WORKABLE"
has "shape: bulleted recommendation" "$c1" "Work the bulleted one."
has "shape: bulleted status"         "$c1" "Status: READY"
lacks "shape: status not read from Solves" "$c2" "Status: COMPLETE"
has "shape: NEEDS UPDATE suggests [d], not COMPLETE's [w]" "$c2" "[d] Define it (go deep) (suggested)"
has "shape: backslash kept in NEEDS UPDATE"   "$c2" 'name the C:\new folder'
has "shape: backslash kept in recommendation" "$c2" 'Define the C:\temp path first.'

plan() {  # plan BOARD ID NAME STATUS [MEMBER...] -> docs/plans/ID-plan-ID.md
    local b="$1" id="$2" name="$3" st="$4" m; shift 4
    {
        printf '# Plan %s: %s\n\n**Created**: 2026-10-01\n**Status:** %s\n**Crew**: none\n\n## Goal\n\nG.\n\n## Member tasks\n\n<!-- One line per task. -->\n\n' "$id" "$name" "$st"
        for m in "$@"; do printf -- '- #%s — task %s\n' "$m" "$m"; done
        printf '\n## Signoff (human)\n\nNone.\n'
    } > "$b/docs/plans/$id-plan-$id.md"
}
planboard() {  # planboard NAME -> a board that can run ./sprint.sh newplan
    local b; b="$(board "$1")"
    mkdir -p "$b/docs/plans" "$b/docs/crew"
    cp "$ROOT/sprint.sh" "$b/"
    cp "$ROOT/docs/plans/.TEMPLATE-plan.md" "$b/docs/plans/"
    printf '%s' "$b"
}
inlib() { (cd "$1" && shift && source docs/sprintbias/lib.sh >/dev/null 2>&1 && "$@"); }
plan_of() { sed -n 's/^\*\*Plan\*\*: //p' "$1"; }

echo "Test 8: sprintbias_plan_add_member"
B="$(planboard eight)"
task "$B" 1 "$(ago 5)"; task "$B" 2 "$(ago 5)"; task "$B" 3 "$(ago 5)"; task "$B" 4 "$(ago 5)"
plan "$B" 5 "Ship export" READY 1
plan "$B" 6 "Empty" DRAFT
cp "$B/docs/plans/.TEMPLATE-plan.md" "$B/docs/plans/7-placeholder.md"
inlib "$B" sprintbias_reconcile_task_plan 1 >/dev/null
st5="$(grep '^\*\*Status:\*\*' "$B/docs/plans/5-plan-5.md")"
inlib "$B" sprintbias_plan_add_member docs/plans/5-plan-5.md 2 && ok "add: returns 0" || bad "add: returns 0"
has "add: line is last in Member tasks" "$(sed -n '/^## Member tasks/,/^## Signoff/p' "$B/docs/plans/5-plan-5.md" | grep '^- ' | tail -1)" "- #2 — task 2"
[ "$(plan_of "$B/docs/tasks/backlog/2-task-2.md")" = 5 ] && ok "add: Plan field is 5" || bad "add: Plan field is 5 ($(plan_of "$B/docs/tasks/backlog/2-task-2.md"))"
[ "$(grep '^\*\*Status:\*\*' "$B/docs/plans/5-plan-5.md")" = "$st5" ] && ok "add: Status line unchanged" || bad "add: Status line unchanged"
cp "$B/docs/plans/6-plan-6.md" "$TMP/p6"
err="$(inlib "$B" sprintbias_plan_add_member docs/plans/6-plan-6.md 2 2>&1)" && bad "refuse: second plan" || ok "refuse: second plan"
has "refuse: names the plan" "$err" "already in plan 5"
cmp -s "$TMP/p6" "$B/docs/plans/6-plan-6.md" && ok "refuse: plan file unchanged" || bad "refuse: plan file unchanged"
inlib "$B" sprintbias_plan_add_member docs/plans/6-plan-6.md 99 2>/dev/null && bad "refuse: no such task" || ok "refuse: no such task"
cmp -s "$TMP/p6" "$B/docs/plans/6-plan-6.md" && ok "refuse: no task, plan unchanged" || bad "refuse: no task, plan unchanged"
inlib "$B" sprintbias_plan_add_member docs/plans/6-plan-6.md 3
has "add: empty plan gets the line" "$(sed -n '/^## Member tasks/,/^## Signoff/p' "$B/docs/plans/6-plan-6.md")" "- #3 — task 3"
has "add: heading kept before Signoff" "$(cat "$B/docs/plans/6-plan-6.md")" "## Signoff (human)"
inlib "$B" sprintbias_plan_add_member docs/plans/7-placeholder.md 4
lacks "add: template placeholder replaced" "$(grep '^- ' "$B/docs/plans/7-placeholder.md")" "- #ID — short title"
has "add: placeholder plan lists #4" "$(cat "$B/docs/plans/7-placeholder.md")" "- #4 — task 4"
[ "$(inlib "$B" sprintbias_plan_member_ids docs/plans/6-plan-6.md)" = 3 ] && ok "add: member reader sees #3" || bad "add: member reader sees #3"
[ -z "$(inlib "$B" sprintbias_plan_index_drift)" ] && ok "add: no plan-index drift" || bad "add: no plan-index drift ($(inlib "$B" sprintbias_plan_index_drift))"

echo "Test 9: [p] on the card — existing, new, STARTED, cancel and refusal paths"
B="$(planboard nine)"
for n in 1 2 3 4 5 6 7 8 9; do task "$B" "$n" "$(ago 5)"; done
plan "$B" 15 "Ship export" READY 6 99
plan "$B" 16 "Old work" READY 98
printf '# Task 98: old\n\n**Created**: 2026-01-01\n' > "$B/docs/tasks/done/98-old.md"
plan "$B" 17 "Running" STARTED
inlib "$B" sprintbias_reconcile_task_plan 6 >/dev/null
st15="$(grep '^\*\*Status:\*\*' "$B/docs/plans/15-plan-15.md")"; st17="$(grep '^\*\*Status:\*\*' "$B/docs/plans/17-plan-17.md")"
keys="$CARD"'
for k in "p" "15" "p" "n" "New lane" "p" "" "p" "x" "p" "17" "p" "n" "p" "n" "" "p" "n" "!!!" "p" "15"; do printf "%s\n" "$k"; pty_quiet; done'"; $END"
out="$(sweep "$B" "$keys")"
[ -n "${DEBUG_SWEEP:-}" ] && printf '%s\n' "$out" >&2
has "p: key on the row" "$(card "$out" 1 9)" "[p] Add to plan"
has "p: lists an open plan"  "$out" "15  Ship export  READY"
has "p: lists an empty STARTED plan" "$out" "17  Running  STARTED"
lacks "p: a finished plan is not listed" "$out" "16  Old work"
has "p: offers a new plan"   "$out" "n  new plan"
has "p: member line written" "$(cat "$B/docs/plans/15-plan-15.md")" "- #1 — task 1"
[ "$(plan_of "$B/docs/tasks/backlog/1-task-1.md")" = 15 ] && ok "p: Plan field set" || bad "p: Plan field set"
[ -f "$B/docs/tasks/backlog/1-task-1.md" ] && ok "p: task stays in backlog/" || bad "p: task stays in backlog/"
np="$(plan_of "$B/docs/tasks/backlog/2-task-2.md")"
[ -n "$np" ] && [ -f "$(ls "$B"/docs/plans/"$np"-new-lane.md 2>/dev/null)" ] && ok "n: new plan created with the task" || bad "n: new plan created with the task (Plan: $np)"
[ "$(plan_of "$B/docs/tasks/backlog/3-task-3.md")" = "" ] && ok "cancel: nothing written" || bad "cancel: nothing written"
has "cancel: says so" "$out" "Cancelled, nothing written"
has "non-number: nothing written" "$out" "x is not a plan in the list; nothing written"
[ "$(plan_of "$B/docs/tasks/backlog/4-task-4.md")" = "" ] && ok "non-number: task untouched" || bad "non-number: task untouched"
has "STARTED: added" "$(cat "$B/docs/plans/17-plan-17.md")" "- #5 — task 5"
has "n: refuses a task already in a plan" "$out" "Task 6 is already in plan 15"
[ "$(plan_of "$B/docs/tasks/backlog/7-task-7.md")" = "" ] && ok "n: empty name cancels" || bad "n: empty name cancels"
has "n: failed newplan shows its error" "$out" "newplan failed"
has "n: sweep goes on after a failure" "$(cat "$B/docs/plans/15-plan-15.md")" "- #9 — task 9"
[ "$(grep '^\*\*Status:\*\*' "$B/docs/plans/15-plan-15.md")" = "$st15" ] && ok "status: plan 15 Status unchanged" || bad "status: plan 15 Status unchanged"
[ "$(grep '^\*\*Status:\*\*' "$B/docs/plans/17-plan-17.md")" = "$st17" ] && ok "status: STARTED plan Status unchanged" || bad "status: STARTED plan Status unchanged"
[ -z "$(inlib "$B" sprintbias_plan_index_drift)" ] && ok "p: no plan-index drift" || bad "p: no plan-index drift ($(inlib "$B" sprintbias_plan_index_drift))"
summary="$(sed -n '/Sweep complete/,$p' <<<"$out")"
has "summary: planned count" "$summary" "Planned:  4"
[ "$(grep -c '^  Plan 15 ' <<<"$summary")" -eq 1 ] && ok "summary: plan touched twice listed once" || bad "summary: plan touched twice listed once"
has "summary: member count" "$summary" "Plan 15  Ship export  READY, 4 tasks"
has "summary: no orcha → plan start" "$summary" "Next: ./sprint.sh plan think 15, then ./sprint.sh plan start 15"
has "summary: STARTED → plan start" "$summary" "Next: ./sprint.sh plan start 17"
has "summary: new plan listed" "$summary" "Plan $np  New lane"

echo "Test 10: no open plans, an orcha on the crew, and [d] then [p]"
B="$(planboard ten)"
task "$B" 1 "$(ago 5)"; task "$B" 2 "$(ago 5)"
printf '# lead\n\n**Role**: orchestrates\n**Orcha**: yes\n' > "$B/docs/crew/lead.md"
printf '#!/usr/bin/env bash\necho "stub chat on $1"\n' > "$B/docs/sprintbias/scripts/chat.sh"
# The last key is the new plan's id, read from task 1 once the plan exists.
keys="$CARD"'; for k in p n Solo d p; do printf "%s\n" "$k"; pty_quiet; done
sed -n "s/^\*\*Plan\*\*: //p" docs/tasks/backlog/1-task-1.md'"; $END"
out="$(sweep "$B" "$keys")"
[ -n "${DEBUG_SWEEP:-}" ] && printf '%s\n' "$out" >&2
list1="$(sed -n '/Add #1 to plan:/,/Plan (Enter cancels)/p' <<<"$out")"
[ "$(grep -c '^    ' <<<"$list1")" -eq 1 ] && has "empty list: only n" "$list1" "n  new plan" || bad "empty list: only n ($list1)"
p1="$(plan_of "$B/docs/tasks/backlog/1-task-1.md")"
has "d: stub chat ran" "$out" "stub chat on 2"
has "d: offers [p] after define" "$out" "[p] Add to plan  [s] Move on"
[ "$(plan_of "$B/docs/tasks/backlog/2-task-2.md")" = "$p1" ] && ok "d then p: task 2 joins plan $p1" || bad "d then p: task 2 joins plan $p1 ($(plan_of "$B/docs/tasks/backlog/2-task-2.md"))"
summary="$(sed -n '/Sweep complete/,$p' <<<"$out")"
has "summary: orcha → crew up" "$summary" "Next: ./sprint.sh plan think $p1, then ./sprint.sh crew up plan:$p1"
[ "$(grep -c "^  Plan $p1 " <<<"$summary")" -eq 1 ] && ok "summary: listed once" || bad "summary: listed once"

echo "Test 11: the emit prompt offers [p] through the one helper"
B="$(planboard eleven)"
task "$B" 1 "$(ago 5)"
plan "$B" 15 "Ship export" READY 99
EMIT="$(cd "$B" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/chat-folder.sh backlog 2>&1)"
has "emit: [p] key"         "$EMIT" "[p] add to plan"
has "emit: helper line"     "$EMIT" "bash -c 'source docs/sprintbias/lib.sh && sprintbias_plan_add_member \"\$(sprintbias_find_plan <N>)\" <id>'"
has "emit: open plan listed" "$EMIT" "15  Ship export  READY"
has "emit: newplan path"    "$EMIT" "./sprint.sh newplan \"<name>\" <id>"
has "emit: never starts"    "$EMIT" "never run plan start"
has "emit: summary rule"    "$EMIT" "a plan with **Status:** STARTED reads ./sprint.sh plan start <N>"

echo "Test 12: titles and plan files as people really write them"
B="$(planboard twelve)"
printf '# Task 1: Fix C:\\new path & \\t tabs\n\n**Created**: 2026-10-01\n**Plan**: none\n' > "$B/docs/tasks/backlog/1-task-1.md"
task "$B" 2 "$(ago 5)"; task "$B" 3 "$(ago 5)"
plan "$B" 5 "Paths" READY
inlib "$B" sprintbias_plan_add_member docs/plans/5-plan-5.md 1
has "backslash: title kept on one line" "$(cat "$B/docs/plans/5-plan-5.md")" '- #1 — Fix C:\new path & \t tabs'
[ "$(inlib "$B" sprintbias_plan_member_ids docs/plans/5-plan-5.md)" = 1 ] && ok "backslash: member reader sees #1" || bad "backslash: member reader sees #1"
printf '# Plan 6: Windows\r\n\r\n**Status:** READY\r\n\r\n## Member tasks\r\n\r\n- #99 — gone\r\n\r\n## Signoff (human)\r\n' > "$B/docs/plans/6-crlf.md"
printf '# Plan 7: Bare\r\n\r\n**Status:** DRAFT\r\n' > "$B/docs/plans/7-bare.md"
inlib "$B" sprintbias_plan_add_member docs/plans/6-crlf.md 2
inlib "$B" sprintbias_plan_add_member docs/plans/7-bare.md 3
[ "$(grep -c $'\r$' "$B/docs/plans/6-crlf.md")" -eq "$(wc -l < "$B/docs/plans/6-crlf.md" | tr -d ' ')" ] \
    && ok "crlf: every line keeps CRLF" || bad "crlf: every line keeps CRLF ($(cat -v "$B/docs/plans/6-crlf.md"))"
[ "$(grep -c $'\r$' "$B/docs/plans/7-bare.md")" -eq "$(wc -l < "$B/docs/plans/7-bare.md" | tr -d ' ')" ] \
    && ok "crlf: an added section keeps CRLF" || bad "crlf: an added section keeps CRLF ($(cat -v "$B/docs/plans/7-bare.md"))"
[ -z "$(inlib "$B" sprintbias_plan_index_drift)" ] && ok "titles: no plan-index drift" || bad "titles: no plan-index drift ($(inlib "$B" sprintbias_plan_index_drift))"
inlib "$B" sprintbias_plan_add_member docs/plans/5-plan-5.md 1 2>/dev/null && bad "again: second add refused" || ok "again: second add refused"
[ "$(grep -c '^- #1 ' "$B/docs/plans/5-plan-5.md")" -eq 1 ] && ok "again: listed once" || bad "again: listed once"

echo "Test 13: end of input ends the sweep; a lost terminal leaves nothing behind"
for how in eof gone; do
    B="$(board "thirteen-$how")"
    for n in 1 2 3; do task "$B" "$n" "$(ago 5)"; done
    touch "$B/docs/tmp/slow-2-task-2.md"
    # Ctrl-D on an empty line is end of input; killing script(1) is the window closing.
    keys="pty_wait '[q] Quit' 30; $PREFETCHED; pty_wait '  > ' 5"
    if [ "$how" = eof ]; then keys="$keys; printf '\\004'; $END"; else keys="$keys; pkill -f '^script .*$B'"; fi
    t0=$SECONDS
    out="$(PTY_TIMEOUT=60 sweep "$B" "$keys")"; [ "$how" = eof ] && out_eof="$out"
    [ $((SECONDS - t0)) -lt 15 ] && ok "$how: sweep ends within seconds" || bad "$how: sweep ends within seconds ($((SECONDS - t0))s)"
    for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && break; sleep 0.1; done
    [ -z "$(left_in "$B")" ] && ok "$how: no sweep process left" || bad "$how: no sweep process left ($(ps -o pid=,command= -p "$(left_in "$B" | paste -sd, -)" 2>/dev/null))"
    pgrep -f "sleep $SLOW\$" >/dev/null && bad "$how: no prefetch process left" || ok "$how: no prefetch process left"
    [ -z "$(ls -A "$B/tmp")" ] && ok "$how: no temp file left" || bad "$how: no temp file left ($(ls "$B/tmp"))"
    lacks "$how: card 2 never shown" "$out" "[2/3] "
    pkill -f "sleep $SLOW\$" 2>/dev/null
done
has "eof: names why it ended" "$out_eof" "Input closed, ending the sweep"
has "eof: prints the summary" "$out_eof" "Sweep complete"
has "eof: no card skipped" "$out_eof" "Skipped:  0"

echo "Test 13b: a window closed while a card's own verdict runs leaves nothing behind"
B="$(board thirteen-verdict)"
for n in 1 2; do task "$B" "$n" "$(ago 5)"; done
touch "$B/docs/tmp/slow-1-task-1.md"
t0=$SECONDS
PTY_TIMEOUT=60 sweep "$B" "pty_wait 'thinking' 30; $KEY; pkill -f '^script .*$B'" >/dev/null
[ $((SECONDS - t0)) -lt 15 ] && ok "verdict: sweep ends within seconds" || bad "verdict: sweep ends within seconds ($((SECONDS - t0))s)"
for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && break; sleep 0.1; done
[ -z "$(left_in "$B")" ] && ok "verdict: no sweep process left" || bad "verdict: no sweep process left"
pgrep -f "sleep $SLOW\$" >/dev/null && bad "verdict: no verdict process left" || ok "verdict: no verdict process left"
[ -z "$(ls -A "$B/tmp")" ] && ok "verdict: no temp file left" || bad "verdict: no temp file left ($(ls "$B/tmp"))"
pkill -f "sleep $SLOW\$" 2>/dev/null

echo "Test 13c: a window closed at the [k] confirm leaves nothing; a partial key before EOF counts"
# The "Kept" line fails to write to the lost terminal first; bash 3.2 then
# replays that text into the cleanup's $(…) captures unless the cleanup drains it.
B="$(board thirteen-confirm)"
for n in 1 2 3; do task "$B" "$n" "$(ago 5)"; done
touch "$B/docs/tmp/slow-2-task-2.md"
PTY_TIMEOUT=60 sweep "$B" "$CARD; $PREFETCHED; printf 'k\n'; pty_wait 'Delete' 10; pkill -f '^script .*$B'" >/dev/null
for _ in $(seq 1 50); do [ -z "$(left_in "$B")" ] && ! pgrep -f "sleep $SLOW\$" >/dev/null && break; sleep 0.1; done
[ -z "$(left_in "$B")" ] && ok "confirm: no sweep process left" || bad "confirm: no sweep process left"
[ -z "$(ls -A "$B/tmp")" ] && ok "confirm: no temp file left" || bad "confirm: no temp file left ($(ls "$B/tmp"))"
[ -f "$B/docs/tasks/backlog/1-task-1.md" ] && ok "confirm: the task is kept" || bad "confirm: the task is kept"
for p in $(left_in "$B"); do kill -9 "$p" 2>/dev/null; done
pkill -f "sleep $SLOW\$" 2>/dev/null
B="$(board thirteen-partial)"
for n in 1 2; do task "$B" "$n" "$(ago 5)"; done
out="$(PTY_TIMEOUT=40 sweep "$B" "$CARD; printf 's\\004\\004'; $KEY; printf 'q\n'; $END")"
has "partial: card 2 shown" "$out" "[2/2] "
lacks "partial: not read as input closed" "$out" "Input closed"

echo ""
typist_tally
pty_tally
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
