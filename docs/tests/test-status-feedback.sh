#!/usr/bin/env bash
# Test: command feedback for status and plan check (task 485).
#
#   - status names what each folder means, a command per listed item, and
#     never reads as a hand move to done/
#   - status ends with one result line, then Next: ./sprint.sh …, choosing
#     ready work, then Tests to run, a landed plan, a signed-off plan, a
#     held task, a plan with open work, the backlog, and an empty board
#   - each plan in status reads in one line in the folder words, with no
#     per-plan next: line (task 507)
#   - plan check shows the computed state, with no "Plan file:" line and no
#     "stays X because" paragraph, and ends with a result line and Next: per
#     plan state
#
# Sandboxed boards, no AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
export NO_COLOR=1
# touch -t backdates only the modified time; the claim clock also reads the
# changed time, so the stall fixtures read the modified time alone (#602).
export _SPRINTBIAS_CLAIM_MTIME=1

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
ends_with() {  # ends_with LABEL OUTPUT LINE: the last non-blank line is LINE
    local last
    last="$(printf '%s\n' "$2" | grep -v '^[[:space:]]*$' | tail -1)"
    if [ "$last" = "$3" ]; then ok "$1"; else bad "$1 (last line: $last)"; fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

board() {  # board NAME: a fresh install-shaped board
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/plans"
    cp -R "$SB_SRC/docs/sprintbias" "$b/docs/sprintbias"
    rm -f "$b/docs/sprintbias.local.conf"
    cp "$SB_SRC/sprint.sh" "$b/sprint.sh"
    git -C "$b" init -q
    printf '%s' "$b"
}
task() {  # task BOARD FOLDER ID [extra header lines]
    printf '# Task %s: t\n\n**Depends on**: none\n%s\n' "$3" "${4:-}" > "$1/docs/tasks/$2/$3-t.md"
}
held() {  # held BOARD ID DECISION: ID in next/, held on an Owner: human decision task
    printf '# Task %s: t\n\n**Depends on**: %s\n' "$2" "$3" > "$1/docs/tasks/next/$2-t.md"
    printf '# Task %s: Decide for #%s\n\n**Depends on**: none\n**Owner**: human\n**Safety hold**: Which port?\n' \
        "$3" "$2" > "$1/docs/tasks/backlog/$3-decide.md"
}
landed() {  # landed BOARD ID: review/ with a proof line
    printf '# Task %s: t\n\n**Depends on**: none\n**Tests**: none\n\n## Completed\n\n**Proof**: 2026-10-25 · bash t.sh · pass\n' \
        "$2" > "$1/docs/tasks/review/$2-t.md"
}
plan() {  # plan BOARD ID STATUS MEMBER...
    local b="$1" id="$2" st="$3"; shift 3
    { printf '# Plan %s: P\n\n**Status:** %s\n\n## Member tasks\n\n' "$id" "$st"
      for m in "$@"; do printf -- '- #%s — m\n' "$m"; done; } > "$b/docs/plans/$id-p.md"
}
status() { (cd "$1" && bash sprint.sh status </dev/null 2>&1) || true; }
check()  { (cd "$1" && bash docs/sprintbias/scripts/plan-check.sh "$2" </dev/null 2>&1) || true; }

# ── status: meanings, item commands, no hand move ────────────────────
echo "status: each line says what it means and its command"
B="$(board s1)"
held "$B" 1 6
task "$B" doing 2
task "$B" review 3 "**Tests**: docs/tests/green.sh"
task "$B" review 4 "**Tests**: none"
task "$B" review 5 "**Owner**: human
## Results"   # a human test carries ## Results (sprintbias_plan_ensure_human_test)
out="$(status "$B")"
has   "folder meaning: review"           "$out" "built, waiting for sign-off"
has   "folder meaning: next"             "$out" "ready to work"
has   "folder meaning: next counts held" "$out" "ready to work (1 held on your decision)"
has   "held names its decision's accept" "$out" "./sprint.sh ship --accept 6"
has   "in progress names the resume"     "$out" "2-t  (no live run → ./sprint.sh work 2 --force)"
has   "Tests set names ship <id>"     "$out" "Tests set → ./sprint.sh ship 3"
has   "no Tests names ship --accept"  "$out" "no Tests: your sign-off → ./sprint.sh ship --accept 4"
has   "human test is yours to run"       "$out" "5-t  (human test: run its checks"
lacks "no hand move to done/"            "$out" "→ done/"
lacks "no 'sign off to done/'"           "$out" "sign off to done/"
lacks "no 'Close with eyes'"             "$out" "Close with eyes"
has   "result line before Next"          "$out" "1 task(s) in review/ name Tests; ship runs them"
ends_with "status ends in Next: promote" "$out" "Next: ./sprint.sh ship"
lacks "sprint.sh source keeps no hand-move wording" "$(cat "$SB_SRC/sprint.sh")" "Close with eyes"

# ── status: the one Next line, by priority ───────────────────────────
echo "status: Next picks the best step"
B="$(board s2)"
out="$(status "$B")"
has       "empty board: result"          "$out" "No open work."
ends_with "empty board: newtask"         "$out" 'Next: ./sprint.sh newtask "<what you want built>"'

task "$B" backlog 7
ends_with "backlog only: chat plan"      "$(status "$B")" "Next: ./sprint.sh chat plan"

plan "$B" 9 READY 7
out="$(status "$B")"
has       "not-started plan: one line"   "$out" "plan 9    backlog  P"
lacks     "no per-plan next: line"       "$out" "      next: ./sprint.sh"
ends_with "plan with open work: work plan" "$out" "Next: ./sprint.sh work plan 9"

held "$B" 8 6; plan "$B" 9 READY 7 8
ends_with "a held member beats an open plan" "$(status "$B")" "Next: ./sprint.sh ship --accept 6"
rm -f "$B/docs/tasks/next/8-t.md" "$B/docs/tasks/backlog/6-decide.md"; plan "$B" 9 READY 7

rm -f "$B/docs/tasks/backlog/7-t.md"; landed "$B" 7
out="$(status "$B")"
has       "landed plan reads review"     "$out" "plan 9    review   P"
ends_with "landed plan: ship plan:N"  "$out" "Next: ./sprint.sh ship plan:9"

rm -f "$B/docs/tasks/review/7-t.md"; task "$B" done 7
out="$(status "$B")"
has       "signed-off plan reads done"   "$out" "plan 9    done     P"
ends_with "signed-off plan: plan done"   "$out" "Next: ./sprint.sh plan done 9"

task "$B" next 10
ends_with "ready work comes first"       "$(status "$B")" "Next: ./sprint.sh work"

# A doing plan (one member landed) with a member still in backlog/ and next/
# empty: work plan N starts it.
B="$(board s2b)"
landed "$B" 11; task "$B" backlog 12
plan "$B" 9 STARTED 11 12
out="$(status "$B")"
has       "doing plan reads doing"       "$out" "plan 9    doing    P  (1 of 2 open, paused)"
ends_with "doing plan, empty next/: work plan N" "$out" "Next: ./sprint.sh work plan 9"

# ── status: only <id>-<slug>.md files are tasks (task 506) ───────────
echo "status: README.md and 3.md in a task folder are not work"
B="$(board s3)"
for st in backlog next doing review done; do
    printf '# About this folder\n' > "$B/docs/tasks/$st/README.md"
    printf '# Task 3\n' > "$B/docs/tasks/$st/3.md"
done
out="$(status "$B")"
has       "odd files count as no ready work" "$out" "  Next:     0 "
has       "odd files count as no backlog"    "$out" "  Backlog:  0 "
has       "odd files count as no review"     "$out" "  Review:   0 "
lacks     "odd files are not listed as in progress" "$out" "In progress:"
lacks     "odd files do not read as held"           "$out" "held on your decision"
lacks     "odd files are not listed for sign-off"   "$out" "Waiting for sign-off"
lacks     "odd files do not read as ready work"     "$out" "task(s) ready in next/"
ends_with "odd files only: empty board Next"        "$out" 'Next: ./sprint.sh newtask "<what you want built>"'
dry="$(cd "$B" && bash sprint.sh work --dry-run </dev/null 2>&1 || true)"
lacks     "work queue skips README.md"       "$dry" "README"
lacks     "work queue skips 3.md"            "$dry" "3.md"

echo "breaker: a digit-led name that is not <id>-<slug>.md is not listed beside a real task"
B="$(board s3b)"
task "$B" doing 31; task "$B" next 32; landed "$B" 33
printf '# x\n' > "$B/docs/tasks/doing/1a-b.md"
printf '# x\n' > "$B/docs/tasks/next/2.x-y.md"
printf '# x\n' > "$B/docs/tasks/review/9.5-z.md"
out="$(status "$B")"
has   "breaker: real doing task listed"       "$out" "  31-t"
lacks "breaker: doing list skips 1a-b.md"     "$out" "1a-b"
has   "breaker: next count skips 2.x-y.md"  "$out" "  Next:     1 "
lacks "breaker: review list skips 9.5-z.md"   "$out" "9.5-z"
lacks "breaker: no promote line for 9.5"      "$out" "ship --accept 9.5"

# ── plan check: computed state only, closing pair ────────────────────
echo "plan check: computed state, no Status explanation, then Next"
B="$(board p1)"
landed "$B" 21; landed "$B" 22
plan "$B" 3 DRAFT 21 22
out="$(check "$B" 3)"
has   "computed state shown"             "$out" "Plan state:  review (ready to close)   (computed from the members' folders)"
lacks "no Plan file line"                "$out" "Plan file:"
lacks "no stays-DRAFT paragraph"         "$out" "stays DRAFT because"
lacks "no bare bracket latch"            "$out" "[**Status:**"
has   "landed result line"               "$out" "reads review: every member in review. To close it:"
ends_with "landed: ship plan:N"       "$out" "Next: ./sprint.sh ship plan:3"

task "$B" backlog 31
plan "$B" 4 READY 31
out="$(check "$B" 4)"
has   "a READY plan reads backlog"     "$out" "Plan state:  backlog   ("
lacks "no mismatch note before any move" "$out" "stays READY because"
ends_with "open members: work plan N"    "$out" "Next: ./sprint.sh work plan 4"

task "$B" done 41
plan "$B" 5 STARTED 41
ends_with "signed off: plan done N"      "$(check "$B" 5)" "Next: ./sprint.sh plan done 5"

# A review/ task with no proof line is proven, never reworked (#896):
# a task built before Proof lines has the finished work, so the next step runs its tests.
task "$B" review 51
plan "$B" 6 STARTED 51
out="$(check "$B" 6)"
has   "unproven: Needs you names proof"  "$out" "→ ./sprint.sh proof 51 \"<cmd>\""
lacks "unproven: never work <id>"        "$out" "work 51"
ends_with "unproven, no tests: proof placeholder" "$out" "Next: ./sprint.sh proof 51 \"<cmd>\""
task "$B" review 52 "**Tests**: docs/tests/x.sh"
plan "$B" 9 STARTED 52
out="$(check "$B" 9)"
has   "unproven with Tests: Needs you"   "$out" "→ ./sprint.sh proof 52"
ends_with "unproven with Tests: bare proof" "$out" "Next: ./sprint.sh proof 52"
# Tests none: one quoted command per test backticked on Done when, duplicates
# dropped; a sprint.sh call and a doc path are no test.
printf '# Task 53: t\n\n**Depends on**: none\n**Tests**: none\n\n## Done when (automated)\n\n- [ ] a `bash docs/tests/a.sh --only x` and `docs/tests/b.sh`\n- [ ] b `./docs/tests/a.sh --only x`, `./sprint.sh status`, `docs/project.md`\n' \
    > "$B/docs/tasks/review/53-t.md"
plan "$B" 10 STARTED 53
ends_with "unproven, Done when tests: one per test" "$(check "$B" 10)" \
    "Next: ./sprint.sh proof 53 \"bash docs/tests/a.sh --only x\" \"bash docs/tests/b.sh\""

plan "$B" 7 DRAFT
ends_with "empty plan: chat plan N"      "$(check "$B" 7)" "Next: ./sprint.sh chat plan 7"

# A task that landed after its session ended early carries a **Result**: review
# note (#630): plan check reads it landed, never failed.
landed "$B" 81
printf '\n## Outcome\n**Result**: review\n**Reason**: session ended crashed (exit 3)\n**At**: 2026-11-18\n' >> "$B/docs/tasks/review/81-t.md"
plan "$B" 8 STARTED 81
out="$(check "$B" 8)"
has   "early end landed: plan reads review" "$out" "reads review: every member in review."
lacks "early end landed: never failed"   "$out" "failed"

# ── status <id>: one task explained (task 509) ───────────────────────
echo "status <id>: one task, its folder, plan, edges, proof, cause and Next"
B="$(board s4)"
mkdir -p "$B/cfg"; export CLAUDE_CONFIG_DIR="$B/cfg"   # no live sessions
st1() { (cd "$B" && bash sprint.sh status "$@" </dev/null 2>&1); }
tf() {  # tf FOLDER ID HEADER-LINES [BODY]: a task with its own header
    printf '# Task %s: t%s\n\n%s\n\n%s\n' "$2" "$2" "$3" "${4:-}" > "$B/docs/tasks/$1/$2-t.md"
}
DW=$'## Done when (automated)\n\n- [ ] it works'
PROOF=$'## Completed\n\n**Proof**: 2026-10-25 · bash t.sh · pass'
tf backlog 1 '**Depends on**: none'                       # undefined: no Done when
tf backlog 2 '**Depends on**: none' "$DW"                 # defined, in plan 12
tf backlog 3 '**Depends on**: none' "$DW"                 # defined, in no plan
tf doing   4 '**Depends on**: none'                       # in progress
tf next    5 '**Depends on**: 4'   "$DW"                  # waits on 4
tf doing   6 '**Depends on**: none'                       # stalled
touch -t 202601010000 "$B/docs/tasks/doing/6-t.md"
tf review  7 $'**Depends on**: none\n**Tests**: docs/tests/x.sh' "$PROOF"
tf review  8 $'**Depends on**: none\n**Tests**: docs/tests/x.sh'       # unproven
tf review  9 $'**Depends on**: none\n**Tests**: none\n**Held**: #10' "$PROOF"
tf next   10 $'**Depends on**: none\n**Fixes**: #9' "$DW"
tf done   11 '**Depends on**: none' "$PROOF"
tf next   13 $'**Depends on**: none\n**Owner**: human'
tf review 14 $'**Depends on**: none\n**Tests**: none' "$PROOF"
tf backlog 15 $'**Depends on**: 14\n**Dependents**: 99'     # stored field lags
tf backlog 16 '**Depends on**: 13-15'                      # a range names 14
plan "$B" 12 STARTED 2 4 5 6 7 8 9 10 11 13
plan "$B" 15 DRAFT 2
plan "$B" 20 DRAFT 7

out="$(st1 1)"
has   "header names the task"            "$out" "▸ Task 1 — t1"
has   "folder with its meaning"          "$out" "Folder:      backlog (waiting to be planned)"
has   "backlog undefined: why"           "$out" "not defined: its Done when is still the placeholder"
ends_with "backlog undefined: chat N"    "$out" "Next: ./sprint.sh chat 1"

out="$(st1 2)"
has   "plan with also in"                "$out" "Plan:        12 (also in 15)"
ends_with "in a plan: work plan N"       "$out" "Next: ./sprint.sh work plan 12"

out="$(st1 3)"
has   "no plan"                          "$out" "Plan:        none"
lacks "planless never prints work plan"  "$out" "work plan"
ends_with "planless defined: work N"     "$out" "Next: ./sprint.sh work 3"

out="$(st1 5)"
has   "depends on with folder"           "$out" "Depends on:  #4 (doing/)"
has   "next waiting: why"                "$out" "waits on #4 (doing/)"
ends_with "next waiting: status of dep"  "$out" "Next: ./sprint.sh status 4"
has   "dependents from Depends on"       "$(st1 4)" "Dependents:  #5 (next/)"

out="$(st1 6)"
has   "doing stalled: cause record"      "$out" "#6     stalled: no live run, no stamp, untouched for"
has   "stalled: needs-you result"          "$out" "Task 6 needs you: claim stalled."
ends_with "doing stalled: work N"        "$out" "Next: ./sprint.sh work 6"

out="$(st1 7)"
has   "landed: proof line"               "$out" "Proof:       2026-10-25 · bash t.sh · pass"
has   "plans listed ascending"           "$out" "Plan:        12 (also in 20)"
ends_with "review landed: promote N"     "$out" "Next: ./sprint.sh ship 7"
ends_with "landed, no Tests: --accept"   "$(st1 14)" "Next: ./sprint.sh ship --accept 14"
tf review 28 $'**Depends on**: none\n**Tests**: docs/tests/x.sh' "$PROOF"$'\n\n## Outcome\n**Result**: review\n**Reason**: session ended timed out (WORK_TIMEOUT)\n**At**: 2026-11-18'
out="$(st1 28)"
has   "early end landed: proof shown"    "$out" "Proof:       2026-10-25 · bash t.sh · pass"
lacks "early end landed: not failed"     "$out" "failed"
lacks "early end landed: not paused"     "$out" "paused"
ends_with "early end landed: promote N"  "$out" "Next: ./sprint.sh ship 28"

out="$(st1 8)"
has   "unproven: Tests when no proof"    "$out" "Tests:       docs/tests/x.sh"
has   "unproven: cause record"           "$out" "#8     unproven: in review/ with no **Proof**: line"
has   "unproven: cause names proof"      "$out" "→ ./sprint.sh proof 8"
lacks "unproven: never work N"           "$out" "work 8"
ends_with "review unproven: proof N"     "$out" "Next: ./sprint.sh proof 8"
tf review 17 $'**Depends on**: none\n**Tests**: none' $'## Done when (automated)\n\n- [ ] it works `bash docs/tests/x.sh`'
ends_with "unproven, Done when test: proof it" "$(st1 17)" "Next: ./sprint.sh proof 17 \"bash docs/tests/x.sh\""
tf review 18 $'**Depends on**: none\n**Tests**: none' "$DW"
out="$(st1 18)"
has   "unproven, no test: cause placeholder" "$out" "→ ./sprint.sh proof 18 \"<cmd>\""
ends_with "unproven, no test: proof placeholder" "$out" "Next: ./sprint.sh proof 18 \"<cmd>\""

out="$(st1 9)"
has   "held: waits on its fix"           "$out" "in review, but waits on fix #10"
ends_with "held: work the fix"           "$out" "Next: ./sprint.sh work 10"

out="$(st1 11)"
has   "done: nothing to do"              "$out" "Task 11 is signed off; nothing to do."
ends_with "done: project status"         "$out" "Next: ./sprint.sh status"

ends_with "human-owned: ship --accept" "$(st1 13)" "Next: ./sprint.sh ship --accept 13"

out="$(st1 14)"
has   "dependents: Depends on edges and ranges" "$out" "Dependents:  #15 (backlog/), #16 (backlog/)"
lacks "dependents: never the stored field" "$(st1 15)" "#99"

out="$(st1 007)"
has   "007 normalizes to 7"              "$out" "▸ Task 7 — t7"
has   "#N normalizes to N"               "$(st1 '#13')" "▸ Task 13 — t13"

rc=0; out="$(st1 404)" || rc=$?
has   "unknown id: No task N."           "$out" "No task 404."
if [ "$rc" -eq 1 ]; then ok "unknown id exits 1"; else bad "unknown id exits 1 (got $rc)"; fi
lacks "unknown id, no plan: no pointer"  "$out" "Plan 404"
rc=0; out="$(st1 20)" || rc=$?
has   "unknown task, plan N: pointer"    "$out" "Plan 20: ./sprint.sh plan check 20"
if [ "$rc" -eq 1 ]; then ok "unknown task with plan exits 1"; else bad "unknown task with plan exits 1 (got $rc)"; fi

out="$(st1 15)"
has   "task and plan N: task first"      "$out" "▸ Task 15 — t15"
has   "task and plan N: plan pointer"    "$out" "Plan 15: ./sprint.sh plan check 15"
ends_with "task and plan N: Next last"   "$out" "Next: ./sprint.sh chat 15"

# Breaker (task 509): forms people write, odd inputs, a half-finished move.
FENCE=$'## Notes\n\n```\n**Proof**: 2001-01-01 · example · pass\n```\n\n## Completed\n\n**Proof**: 2026-10-26 · bash real.sh · pass'
tf review 21 $'**Depends on**: none\n**Tests**: docs/tests/x.sh' "$FENCE"
out="$(st1 21)"
has   "proof: the counted line, not a fenced example" "$out" "Proof:       2026-10-26 · bash real.sh · pass"
lacks "proof: never the fenced example" "$out" "2001-01-01"
tf backlog 23 '**Depends on**: #007'                       # zero-padded edge
has   "dependents: a zero-padded Depends on" "$(st1 7)" "#23 (backlog/)"
tf backlog 27 '**Depends on**: 08-09'                      # zero-padded range
has   "dependents: a zero-padded range"  "$(st1 8)" "#27 (backlog/)"
printf '# Task 24: crlf\r\n\r\n**Depends on**: 4\r\n**Tests**: none\r\n' > "$B/docs/tasks/backlog/24-t.md"
out="$(st1 24)"
has   "CRLF file: depends on read"       "$out" "Depends on:  #4 (doing/)"
has   "CRLF file: dependents of 4"       "$(st1 4)" "#24 (backlog/)"
tf backlog 25 '**Depends on**:'                            # blank field
has   "blank Depends on reads none"      "$(st1 25)" "Depends on:  none"
printf '**Depends on**: none\n' > "$B/docs/tasks/backlog/26-t.md"   # no title line
has   "no title: the file name"          "$(st1 26)" "▸ Task 26 — 26-t"
cp "$B/docs/tasks/next/10-t.md" "$B/docs/tasks/doing/10-t.md"     # half-finished move
rc=0; out="$(st1 10)" || rc=$?
if [ "$rc" -eq 0 ]; then ok "file in two folders: still answers"; else bad "file in two folders: still answers (rc $rc)"; fi
ends_with "file in two folders: Next last" "$out" "$(printf '%s\n' "$out" | grep '^Next: ' | tail -1)"
rm -f "$B/docs/tasks/doing/10-t.md"
before="$(cd "$B" && find docs -type f -newer sprint.sh | sort; ls -lR docs/tasks | md5)"
a="$(st1 7)"; b="$(st1 7)"
if [ "$a" = "$b" ]; then ok "run twice: same answer"; else bad "run twice: same answer"; fi
after="$(cd "$B" && find docs -type f -newer sprint.sh | sort; ls -lR docs/tasks | md5)"
if [ "$before" = "$after" ]; then ok "changes nothing on disk"; else bad "changes nothing on disk"; fi
for arg in '٣' '7a' '+7' ' 7' '7 ' '0x7' '1234567890123456789' '' '#' '##7' '7.0'; do
    rc=0; out="$(st1 "$arg")" || rc=$?
    if [ "$rc" -eq 1 ] && grep -q '^Usage: ./sprint.sh status <id>' <<<"$out"; then ok "malformed '$arg': usage, exit 1"
    else bad "malformed '$arg': usage, exit 1 (rc $rc: $(head -1 <<<"$out"))"; fi
done
rc=0; out="$(st1 123456789012345678)" || rc=$?
has   "18 digits: No task"               "$out" "No task 123456789012345678."
rc=0; out="$(st1 7 --edges)" || rc=$?
if [ "$rc" -eq 1 ]; then ok "id then --edges: usage"; else bad "id then --edges: usage (rc $rc)"; fi
# Breaker 2 (task 509): a crew's colon, a fix that is not on disk, a piped question.
tf doing 30 $'**Depends on**: none\n**Crew**: core'          # fresh, unstamped, crewed
out="$(st1 30)"
has   "crewed pause: result keeps the crew" "$out" "Task 30 is paused (crew: core), last change"
lacks "crewed pause: never cut at its colon" "$out" "paused (crew;"
tf review 31 $'**Depends on**: none\n**Tests**: none\n**Held**: fix #77' "$PROOF"
out="$(st1 31)"
lacks "held on a missing fix: never work a task that is not there" "$out" "Next: ./sprint.sh work 77"
ends_with "held on a missing fix: chat N" "$out" "Next: ./sprint.sh chat 31"
tf next 32 '**Depends on**: 34' "$DW"
tf backlog 34 $'**Depends on**: none\n**Owner**: human\n**Safety hold**: Use a | b or c?'
out="$(st1 32)"
has   "question with a pipe: whole text" "$out" "#32    held: #34: Use a | b or c?"
ends_with "held: accept the decision"    "$out" "Next: ./sprint.sh ship --accept 34"
# Done when and Signoff: how far the automated checks are, and what a person checks.
has   "no Done when: none"               "$(st1 1)" "Done when:   none"
has   "no Signoff: none"                 "$(st1 1)" "Signoff:     none"
has   "one open box: 0/1 checked"        "$(st1 3)" "Done when:   0/1 checked"
tf review 40 '**Depends on**: none' $'## Done when (automated)\n\n- [x] a `t.sh`\n- [X] b `t.sh`\n- [ ] c `t.sh`\n- [ ]\n\n## Signoff (human)\n\n<!-- sb:hint  a hint\n     - [ ] not a check -->\n\n- [ ]\n\n## Notes\n\n- [ ] not a check'
out="$(st1 40)"
has   "x and X count, an empty box does not" "$out" "Done when:   2/3 checked"
has   "a hint and an empty box are no signoff" "$out" "Signoff:     none"
tf review 41 '**Depends on**: none' $'## Done when (automated)\n\n- [x] a `t.sh`\n\n## Signoff (human)\n\n- [ ] The page reads well on a phone, and the buttons are big enough to tap without zooming\n- [x] second'
out="$(st1 41)"
has   "signoff: count and the first check, cut" "$out" "Signoff:     2 for you: The page reads well on a phone, and the buttons are big e…"
tf next 42 $'**Depends on**: none\n**Owner**: human' $'## Signoff (human)\n\n- [ ] #41: The page reads well\n\n## Results\n'
plan "$B" 43 STARTED 41 42
has   "plan member: names the human test" "$(st1 41)" "Signoff:     2 for you, in human test #42: The page reads"
has   "the human test itself: no pointer" "$(st1 42)" "Signoff:     1 for you: #41: The page reads well"
unset CLAUDE_CONFIG_DIR

# ── status: the header names the installed version (task 851) ───────
echo "status: the header names the installed version"
B="$(board ver)"
has   "no state file: the bare header" "$(status "$B")" "=== Project Status ==="
lacks "no state file: no version" "$(status "$B")" "(SprintBias"
printf 'TASK_ID=1\nVERSION=0.0.169\n' > "$B/docs/sprintbias.state"
has   "the header names the version" "$(status "$B")" "=== Project Status === (SprintBias 0.0.169)"

# ── status: the last run's cost (task 683) ───────────────────────────
echo "status: Last run shows the newest run_cost"
B="$(board lr)"
lacks "no journal: no Last run line" "$(status "$B")" "Last run:"
mkdir -p "$B/docs/tmp"
printf '%s\n' '{"ts":"2026-11-20T09:00:00Z","event":"run","pid":"1"}' 'not json' \
    '{"ts":"2026-11-20T09:05:00Z","event":"run_end"}' > "$B/docs/tmp/run-work-20261120-090000-1.jsonl"
lacks "a journal with no run_cost: no Last run line" "$(status "$B")" "Last run:"
printf '%s\n' '{"ts":"2026-11-21T10:00:00Z","event":"run_cost","wall_s":"4620","ai_s":"1560","sessions":"9","reruns":"2","repairs":"1","wait_files_s":"180","wait_deps_s":"60"}' \
    > "$B/docs/tmp/run-work-20261121-100000-pipeline2.jsonl"
printf '%s\n' '{"ts":"2026-11-19T10:00:00Z","event":"run_cost","wall_s":"60","ai_s":"0","sessions":"0","reruns":"0","repairs":"0","wait_files_s":"0","wait_deps_s":"0"}' \
    > "$B/docs/tmp/run-work-20261119-100000-3.jsonl"
out="$(status "$B")"
has   "the newest run_cost, with its date" "$out" \
    "Last run: 2026-11-21 · 1h 17m wall · 26m AI in 9 sessions · 2 reruns · 1 repair round · 4m waiting (3m shared files, 1m dependencies)"
lacks "an older run_cost is not shown" "$out" "2026-11-19"
has   "status still ends with Next" "$out" "Next: ./sprint.sh"

# ── status: what runs now (a background run in this checkout) ─────────
echo "status: Running now names a live run and each doing/ task's state"
B="$(board rn)"
task "$B" doing 61
out="$(status "$B")"
has   "no run: says so" "$out" "Running now: no work or ship run"
has   "an unheld doing/ task: no live run, resume command" "$out" "61-t  (no live run → ./sprint.sh work 61 --force)"
mkdir -p "$TMP/bin"; printf 'sleep 30\n' > "$TMP/bin/work.sh"
bash "$TMP/bin/work.sh" & RP=$!
echo "$RP work 09:15:00 plan 7" > "$B/docs/tmp/run.lock" 2>/dev/null || { mkdir -p "$B/docs/tmp"; echo "$RP work 09:15:00 plan 7" > "$B/docs/tmp/run.lock"; }
printf '%s\n' "{\"ts\":\"2099-01-01T00:00:00Z\",\"event\":\"run\",\"pid\":\"$RP\"}" \
    '{"ts":"2099-01-01T00:00:01Z","event":"task_started","task":"61-t.md"}' > "$B/docs/tmp/run-work-20990101-000000-$RP.jsonl"
out="$(status "$B")"
has   "a live queue run: kind, scope, start, pid and its tasks" "$out" "Running now: work plan 7 since 09:15:00 (pid $RP; stop it: kill $RP) · on #61"
has   "a held doing/ task reads running now" "$out" "61-t  (running now)"
rm -f "$B/docs/tmp/run.lock"
has   "a single-task run (no lock) still shows" "$(status "$B")" "Running now: work on #61"
kill "$RP" 2>/dev/null || true; wait "$RP" 2>/dev/null || true
lacks "a dead run reads as no run" "$(status "$B")" "(running now)"

# ── breaker (#834): the lock's forms, stale holders and neighbors ─────
echo "status: Running now reads every lock form; the refusal names the plan"
B="$(board rn2)"; mkdir -p "$B/docs/tmp"
task "$B" doing 71; task "$B" doing 72
lock() { (unset SPRINTBIAS_RUN_LOCK; cd "$B" && source docs/sprintbias/lib.sh && sprintbias_run_lock "$@" 2>&1); }
bash "$TMP/bin/work.sh" & RP=$!
# again and after: a three-field lock an earlier version wrote still reads.
echo "$RP work 09:00:00" > "$B/docs/tmp/run.lock"
out="$(status "$B")"
has   "old three-field lock: kind and start, no scope" "$out" "Running now: work since 09:00:00 (pid $RP; stop it: kill $RP)"
has   "old three-field lock: the refusal reads as before" "$(lock work)" "A work run (pid $RP, started 09:00:00) is live"
# the plan scope: a refused second run names the live run's plan.
echo "$RP work 09:00:00 plan 7" > "$B/docs/tmp/run.lock"
has   "the refusal names the live run's plan" "$(lock work)" "A work plan 7 run (pid $RP, started 09:00:00) is live"
# an unheld doing/ task beside a live queue run that holds another.
printf '%s\n' "{\"ts\":\"2099-01-01T00:00:00Z\",\"event\":\"run\",\"pid\":\"$RP\"}" \
    '{"ts":"2099-01-01T00:00:01Z","event":"task_started","task":"71-t.md"}' > "$B/docs/tmp/run-work-20990101-000000-$RP.jsonl"
out="$(status "$B")"
has   "many: the held task reads running now" "$out" "71-t  (running now)"
has   "many: the other doing/ task names its resume" "$out" "72-t  (no live run → ./sprint.sh work 72 --force)"
has   "many: Running now lists only the held task" "$out" "kill $RP) · on #71"
# round trip: status from a subfolder reads the same lock.
has   "status from a subfolder shows the run" "$(cd "$B/docs" && bash ../sprint.sh status </dev/null 2>&1)" "Running now: work plan 7 since 09:00:00"
# a ship plan run under the shipped script path.
mkdir -p "$TMP/sb/docs/sprintbias/scripts"; printf 'sleep 30\n' > "$TMP/sb/docs/sprintbias/scripts/ship.sh"
bash "$TMP/sb/docs/sprintbias/scripts/ship.sh" & SP=$!
echo "$SP ship 10:00:00 plan 3" > "$B/docs/tmp/run.lock"
has   "a live ship plan run shows its plan" "$(status "$B")" "Running now: ship plan 3 since 10:00:00 (pid $SP"
kill "$SP" 2>/dev/null || true; wait "$SP" 2>/dev/null || true
has   "a dead holder's lock reads as no run" "$(status "$B")" "Running now: work on #71"
# a reused pid: a live process that is no run reads stale.
sleep 30 & ZP=$!
echo "$ZP work 09:00:00 plan 7" > "$B/docs/tmp/run.lock"
lacks "a reused pid (not a run) is no holder" "$(status "$B")" "pid $ZP"
kill "$ZP" 2>/dev/null || true; wait "$ZP" 2>/dev/null || true
# malformed: an empty lock reads free, with no error.
: > "$B/docs/tmp/run.lock"
out="$(status "$B")"
has   "an empty lock reads as free" "$out" "Running now: work on #71"
lacks "an empty lock prints no error" "$out" "No such"
kill "$RP" 2>/dev/null || true; wait "$RP" 2>/dev/null || true
# the lock a run writes: scope as a fourth field, none without a plan.
(unset SPRINTBIAS_RUN_LOCK; cd "$B" && rm -f docs/tmp/run.lock && source docs/sprintbias/lib.sh && sprintbias_run_lock work "plan 7")
has   "a plan run writes its scope in the lock" "$(cat "$B/docs/tmp/run.lock")" " work "
has   "a plan run's lock ends in plan N" "$(cat "$B/docs/tmp/run.lock")" " plan 7"
(unset SPRINTBIAS_RUN_LOCK; cd "$B" && rm -f docs/tmp/run.lock && source docs/sprintbias/lib.sh && sprintbias_run_lock work)
if [ "$(awk '{print NF}' "$B/docs/tmp/run.lock")" = 3 ] && ! grep -q ' $' "$B/docs/tmp/run.lock"; then
    ok "a queue run without a plan writes three fields, no trailing space"
else bad "a queue run without a plan writes three fields: $(cat "$B/docs/tmp/run.lock")"; fi
rm -f "$B/docs/tmp/run.lock" "$B"/docs/tmp/run-work-*.jsonl
# neighbor: a live crew session holds its doing/ task, and no work run exists.
CD="$TMP/claude"; mkdir -p "$CD/sessions"
printf '# Task 73: t\n\n**Depends on**: none\n**Crew**: ana\n' > "$B/docs/tasks/doing/73-t.md"
sleep 30 & CP=$!
printf '{"pid":%s,"name":"ana","cwd":"%s"}\n' "$CP" "$(cd "$B" && pwd -P)" > "$CD/sessions/ana.json"
out="$( (cd "$B" && CLAUDE_CONFIG_DIR="$CD" bash sprint.sh status </dev/null 2>&1) || true)"
has   "a crew-held task reads running now" "$out" "73-t  (running now)"
has   "a crew session is no work or ship run" "$out" "Running now: no work or ship run"
kill "$CP" 2>/dev/null || true; wait "$CP" 2>/dev/null || true

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
