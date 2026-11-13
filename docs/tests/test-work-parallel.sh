#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016
# Test: the parallel work pool keeps moving and keeps tasks apart.
#   1. Post-landing runs in the background: while one task's slow breaker runs,
#      another task finishes, lands in review/, and frees its slot for a third.
#      A dependent of the slow task still waits for its breaker to finish, even
#      when the worker moved the task to review/ with proof itself.
#   2. Touching overlap: two tasks that declare the same file never run at once;
#      the later one waits (one progress line) and runs once the other lands. A
#      task that declares nothing runs alongside.
#   3. The path reader and overlap rule (sourced from work.sh by name): only
#      **Touching:** counts, links keep their target, prose is not a path.
#   4. TERM during a background post-landing job kills it, leaves no scratch
#      files, and leaves the task in doing/.
#   5. An excellence BLOCKER found by a background job is counted.
#   6. A dependent waits while its prerequisite's worker keeps running after
#      moving its task to review/ with proof.
#   7. A breaker past BREAK_TIMEOUT is killed; the task lands with a note and
#      its dependent runs.
#   8. Speed: the pool wakes when a job ends (no fixed 3 s poll). Measured on
#      this stub (one-second tasks): 6 independent at --jobs 2 took 19.3 s
#      before, 4.5 s after; a chain of 4 took 25.9 s, then 6.1 s; 10 tasks on one
#      shared file took 33.0 s with 45 "waits" lines, then 12.5 s with 9. The
#      bounds below sit well under the old times so a slow machine still passes.
#
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$ROOT/docs/sprintbias/scripts/work.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# The stub logs "<event> <id> <epoch>" to $STUB_EVENTS. As a worker it sleeps
# STUB_PAUSE_<id> (default 1), writes ## Completed with a proof line, and moves
# the task to review/ itself when its id is in STUB_SELF_MOVE, then keeps
# running STUB_LINGER_<id> seconds (default 0). As the breaker
# it sleeps STUB_BREAK_PAUSE_<id> (default 0) and adds a **Breaker**: line.
STUB="$TMP/stub"
cat > "$STUB" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do
  case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac
done
f="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p' | head -1)"
id="${f##*/}"; id="${id%%-*}"
case "$prompt" in
  *"You are the breaker"*)
    echo "break-start $id $(date +%s)" >> "$STUB_EVENTS"
    eval "sleep \${STUB_BREAK_PAUSE_$id:-0}"
    printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' >> "$f"
    echo "break-end $id $(date +%s)" >> "$STUB_EVENTS"
    ;;
  *)
    echo "work-start $id $(date +%s)" >> "$STUB_EVENTS"
    eval "sleep \${STUB_PAUSE_$id:-1}"
    printf '\n## Completed\n\n**Summary**: did it\n\n**Proof**: 2026-10-24 · true · pass\n' >> "$f"
    case " ${STUB_SELF_MOVE:-} " in
      *" $id "*) mv "$f" "docs/tasks/review/${f##*/}"; eval "sleep \${STUB_LINGER_$id:-0}" ;;
    esac
    echo "work-end $id $(date +%s)" >> "$STUB_EVENTS"
    ;;
esac
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'
STUB
chmod +x "$STUB"

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp"
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias/config.local"
(cd "$B" && git init -q)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_BREAK
export NO_COLOR=1 STUB_EVENTS="$TMP/events"

# task ID [DEPENDS] [TOUCHING] → a READY task in next/
task() {
    {
        printf '# Task %s: Thing %s\n\n**Depends on**: %s\n\n## Problem\n\nX\n\n' "$1" "$1" "${2:-none}"
        printf '## Done when (automated)\n\n- [ ] `true`\n\n## Grounding\n\n'
        [ -n "${3:-}" ] && printf '**Touching:** %s\n\n' "$3"
        printf '## Questions\n\n**Status: READY**\n'
    } > "$B/docs/tasks/next/$1-thing-$1.md"
}
work() {
    (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 \
        bash docs/sprintbias/scripts/work.sh "$@" </dev/null 2>&1 || true)
}
at() { awk -v e="$1" -v i="$2" '$1 == e && $2 == i { print $3; exit }' "$STUB_EVENTS"; }
line_of() { printf '%s\n' "$out" | grep -nF -- "$1" | head -1 | cut -d: -f1; }

# ── 1. A slow breaker does not stall the pool ─────────────────────────
echo "Post-landing runs in the background"
: > "$STUB_EVENTS"
task 101; task 102; task 103; task 104 101
out="$(STUB_SELF_MOVE=101 STUB_BREAK_PAUSE_101=14 STUB_PAUSE_102=2 work --jobs 2)"
check "101 hands its breaker to the background" \
    '[[ "$out" == *"Post-landing steps running in the background"* ]]'
check "102 lands while 101's breaker runs" \
    '[ "$(line_of "Complete → docs/tasks/review/102-thing-102.md")" -lt "$(line_of "Post-landing done: 101-thing-101.md")" ]'
check "103 launches before 101's breaker ends" \
    '[ "$(at work-start 103)" -lt "$(at break-end 101)" ]'
check "104 (depends on 101) waits for 101's breaker, though 101 moved itself with proof" \
    '[ "$(at work-start 104)" -ge "$(at break-end 101)" ]'
check "101's breaker output is shown when it lands" \
    '[[ "$out" == *"Breaker done — 1 cases tried · 0 fixed · 0 filed"* ]]'
check "all four land in review/" \
    '[ "$(ls "$B/docs/tasks/review" | grep -c "^10[1-4]-")" -eq 4 ]'
check "summary counts all four" '[[ "$out" == *"▸ Done: 4 completed, 0 failed, 0 incomplete"* ]]'
check "no post-landing scratch files left" '[ -z "$(ls -A "$B/docs/tmp" | grep "^\.post-land" || true)" ]'

# ── 2. Touching overlap keeps tasks apart ─────────────────────────────
echo "Tasks that share files never run at once"
rm -f "$B"/docs/tasks/*/1*.md; : > "$STUB_EVENTS"
task 201 none "src/app.sh, docs/a.md"
task 202 none "\`src/app.sh\` (the main loop)"
task 203
out="$(STUB_PAUSE_201=4 work --jobs 3 --no-break)"
check "202 waits on 201's file (one line)" \
    '[ "$(printf "%s\n" "$out" | grep -cF "#202 waits: shares src/app.sh with running #201")" -eq 1 ]'
check "202 starts after 201 ends" '[ "$(at work-start 202)" -ge "$(at work-end 201)" ]'
check "203 (declares nothing) runs alongside 201" '[ "$(at work-start 203)" -lt "$(at work-end 201)" ]'
check "all three land" '[[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'
check "no 'cap reached' or 'not runnable' report" \
    '[[ "$out" != *"launch cap reached"* && "$out" != *"no tasks are currently runnable"* ]]'

# ── 3. Path reader and overlap rule ───────────────────────────────────
echo "_declared_files and _paths_overlap"
fns="$(awk '/^(_declared_files|_brace_paths|_paths_overlap|_files_overlap)\(\) \{/{g=1} g{print} g&&/^\}/{g=0}' "$WORK")"
eval "$fns"
# Task 554: _declared_files uses lib.sh's shared fence function; take its one definition.
eval "$(awk '/^SPRINTBIAS_AWK_FENCE=/{g=1} g{print} g&&/^'\''$/{exit}' "$ROOT/docs/sprintbias/lib.sh")"
_SHARED_FILES="CHANGELOG.md"
# touching LINE -> the paths _declared_files reads from a **Touching:** LINE, space-joined
touching() { printf '## Grounding\n\n**Touching:** %s\n' "$1" > "$TMP/t.md"; _declared_files "$TMP/t.md" | tr '\n' ' '; }
printf '# T\n\n## References\n\nmigrations/\nREADME.md\n\n## Notes\n\nx/y.md\n' > "$TMP/ref.md"
check "References alone declare nothing (they are reads)" '[ -z "$(_declared_files "$TMP/ref.md")" ]'
check "a References-only task conflicts with nothing" \
    '! _files_overlap "$(_declared_files "$TMP/ref.md")" "migrations/ README.md"'
check "Touching: none declares nothing" '[ -z "$(touching none)" ]'
printf '## Grounding\n\n**Touching**: `./lib/x.sh` (helpers), lib/y.sh.\n' > "$TMP/alt.md"
check "**Touching**: form, backticks, ./ and trailing dot" '[ "$(_declared_files "$TMP/alt.md" | tr "\n" " ")" = "lib/x.sh lib/y.sh " ]'
check "a markdown link keeps its target"     '[ "$(touching "[the loop](src/loop.sh) and [x](docs/a.md)")" = "src/loop.sh docs/a.md " ]'
check "a plain parenthetical is a note"      '[ "$(touching "src/a.sh (not src/b.sh)")" = "src/a.sh " ]'
check "line numbers :N and :N-M drop"        '[ "$(touching "src/a.sh:12, lib/b.sh:3-40")" = "src/a.sh lib/b.sh " ]'
check "quotes drop"                          "[ \"\$(touching \"\\\"src/a.sh\\\" 'lib/b.sh'\")\" = \"src/a.sh lib/b.sh \" ]"
brace='docs/x/{a,b}.md, c.sh'   # in a variable: bash would brace-expand it inside "$(...)"
check "braces expand to each path"           '[ "$(touching "$brace")" = "docs/x/a.md docs/x/b.md c.sh " ]'
check "e.g. and i.e. are prose"              '[ "$(touching "e.g. i.e. src/a.sh")" = "src/a.sh " ]'
check "Node.js is prose"                     '[ "$(touching "Node.js src/a.sh")" = "src/a.sh " ]'
check "v2.0 is prose (digit extension)"      '[ "$(touching "v2.0 src/a.sh")" = "src/a.sh " ]'
check "URLs are not paths"                   '[ "$(touching "http://x.com/a https://y.org/b src/a.sh")" = "src/a.sh " ]'
check "plain words are not paths"            '[ "$(touching "the main loop")" = "" ]'
check "a bare file name with a letter extension counts" '[ "$(touching "work.sh README.md a.c")" = "work.sh README.md a.c " ]'
check "exact match overlaps"            '_paths_overlap src/a.sh src/a.sh'
check "directory covers files under it" '_paths_overlap migrations/ migrations/001.sql && _paths_overlap migrations/001.sql migrations'
check "sibling prefix does not overlap" '! _paths_overlap migrations/ migrations2/x.sql'
check "different files do not overlap"  '! _files_overlap "a.sh" "b.sh"'
check "a bare name overlaps a path ending in it" '_paths_overlap work.sh docs/sprintbias/scripts/work.sh && _paths_overlap docs/sprintbias/scripts/work.sh work.sh'
check "a bare name does not overlap a longer name" '! _paths_overlap work.sh docs/scripts/homework.sh'
check "a partial path overlaps a full path ending in it" '_paths_overlap help/chat.md docs/sprintbias/help/chat.md && _paths_overlap docs/sprintbias/help/chat.md help/chat.md'
check "a partial path does not overlap a longer segment" '! _paths_overlap help/chat.md docs/myhelp/chat.md'
check "./ and // collapse before comparing" '_paths_overlap src/./a.sh src/a.sh && _paths_overlap src//a.sh src/a.sh'
check "an absolute path overlaps its repo-relative form" '_paths_overlap /home/me/proj/src/a.sh src/a.sh'
crlf="$(printf 'src/a.sh, src/b.sh\r')"
check "CRLF keeps the last path"             '[ "$(touching "$crlf")" = "src/a.sh src/b.sh " ]'
sp='src/{a.sh, b.sh}'; open='src/{a.sh,b.sh'; nest='{a,{b,c}}/x.sh'
check "a space inside braces still expands"  '[ "$(touching "$sp")" = "src/a.sh src/b.sh " ]'
check "an unclosed brace closes at the word end" '[ "$(touching "$open")" = "src/a.sh src/b.sh " ]'
check "nested braces expand"                 '[ "$(touching "$nest")" = "a/x.sh b/x.sh c/x.sh " ]'
big=""; for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do big="$big{a,b}"; done; big="src/$big.sh"
check "brace expansion caps at 64 paths"     '[ "$(touching "$big" | wc -w | tr -d " ")" -eq 64 ]'
check "dotless names and dotfiles count"     '[ "$(touching "Makefile Dockerfile LICENSE .env .gitignore")" = "Makefile Dockerfile LICENSE .env .gitignore " ]'
check "a non-ASCII path counts"              '[ "$(touching "docs/café.md")" = "docs/café.md " ]'
check "prose with a slash is not a path"     '[ "$(touching "N/A and/or I/O read/write 24/7 client/server")" = "" ]'
check "e.g without its dot and Ph.D are prose" '[ "$(touching "e.g Ph.D src/a.sh")" = "src/a.sh " ]'
check "the repo root is stripped"            '[ "$(touching "$PWD/src/a.sh ./src//b.sh")" = "src/a.sh src/b.sh " ]'
printf '## Grounding\n\n- **Touching:** src/a.sh\n' > "$TMP/t.md"
check "a bulleted label counts"              '[ "$(_declared_files "$TMP/t.md")" = "src/a.sh" ]'
printf '## Grounding\n\nTouching: src/a.sh\n' > "$TMP/t.md"
check "a plain label counts"                 '[ "$(_declared_files "$TMP/t.md")" = "src/a.sh" ]'
printf '## Grounding\n\n**Touching:**\n\n- src/a.sh\n- `src/b.sh`\n\nProse after.\n' > "$TMP/t.md"
check "a list under the label counts"        '[ "$(_declared_files "$TMP/t.md" | tr "\n" " ")" = "src/a.sh src/b.sh " ]'
printf '## Example\n\n```\n**Touching:** example/x.sh\n```\n\n## Grounding\n\n**Touching:** src/a.sh\n' > "$TMP/t.md"
check "a Touching line in a code fence is skipped" '[ "$(_declared_files "$TMP/t.md")" = "src/a.sh" ]'
printf '**Touching:** src/a.sh, CHANGELOG.md\n' > "$TMP/shared.md"
check "shared file (CHANGELOG.md) never holds tasks apart" '[ "$(_declared_files "$TMP/shared.md" | tr "\n" " ")" = "src/a.sh " ]'
_SHARED_FILES=""
check "PARALLEL_SHARED_FILES=none keeps the changelog as a conflict" '[ "$(_declared_files "$TMP/shared.md" | tr "\n" " ")" = "src/a.sh CHANGELOG.md " ]'
printf 'PARALLEL_SHARED_FILES=none\n' > "$B/docs/sprintbias/config.local"
check "config PARALLEL_SHARED_FILES=none turns the exemption off" \
    '[ "$(cd "$B" && bash -c ". docs/sprintbias/lib.sh; sprintbias_cfg PARALLEL_SHARED_FILES")" = "none" ]'
rm -f "$B/docs/sprintbias/config.local"

# ── 4. Ctrl-C during a background post-landing job ────────────────────
echo "TERM during post-landing kills the job and leaves the task in doing/"
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
task 401; task 402
(cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
    SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 STUB_BREAK_PAUSE_401=4 STUB_BREAK_PAUSE_402=4 \
    exec bash docs/sprintbias/scripts/work.sh --jobs 2 </dev/null > "$TMP/term.out" 2>&1) &
wpid=$!
for _ in $(seq 1 80); do
    [ -n "$(at break-start 401)" ] && [ -n "$(at break-start 402)" ] && break
    sleep 0.25
done
kill -TERM "$wpid" 2>/dev/null || true
wait "$wpid" 2>/dev/null || true
sleep 5
out="$(cat "$TMP/term.out")"
check "the breaker had started in the background" '[[ "$out" == *"Post-landing steps running in the background"* ]]'
check "the run says it was interrupted" '[[ "$out" == *"Interrupted — killing background tasks"* ]]'
check "the breaker jobs were killed (they never finished)" '[ -z "$(at break-end 401)$(at break-end 402)" ]'
check "no post-landing or temp files left in docs/tmp" \
    '[ -z "$(ls -A "$B/docs/tmp" | grep -E "^\.post-land|\.tmp$" || true)" ]'
check "no wake pipe left in docs/tmp" '[ -z "$(ls -A "$B/docs/tmp" | grep "^\.work-wake" || true)" ]'
check "the tasks are left in doing/" '[ -f "$B/docs/tasks/doing/401-thing-401.md" ] && [ -f "$B/docs/tasks/doing/402-thing-402.md" ]'

# ── 5. An excellence BLOCKER from a background job is counted ─────────
echo "A BLOCKER from background post-landing reaches the summary"
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
cp "$B/docs/sprintbias/scripts/polish.sh" "$TMP/polish.sh.orig"
printf '#!/usr/bin/env bash\nsleep 1\nprintf "\\n## Excellence\\n\\n- **Verdict**: BLOCKER\\n" >> "$1"\nexit 1\n' \
    > "$B/docs/sprintbias/scripts/polish.sh"
task 501; task 502
out="$(work --jobs 2 --no-break --excellence)"
cp "$TMP/polish.sh.orig" "$B/docs/sprintbias/scripts/polish.sh"
check "post-landing ran in the background" '[[ "$out" == *"Post-landing steps running in the background"* ]]'
check "each BLOCKER is recorded" '[ "$(printf "%s\n" "$out" | grep -cF "Excellence: BLOCKER recorded")" -eq 2 ]'
check "the summary counts both blockers" '[[ "$out" == *"2 excellence blocker(s) recorded"* ]]'
check "both still land in review/" '[ "$(ls "$B/docs/tasks/review" | grep -c "^50[12]-")" -eq 2 ]'

# ── 6. A self-moved prerequisite that keeps running holds its dependent ──
echo "A dependent waits for a prerequisite that moved itself and keeps running"
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
task 601; task 602; task 603 601
out="$(STUB_SELF_MOVE=601 STUB_LINGER_601=8 STUB_PAUSE_602=2 work --jobs 2)"
check "603 starts only after 601's run and breaker end" \
    '[ "$(at work-start 603)" -ge "$(at work-end 601)" ] && [ "$(at work-start 603)" -ge "$(at break-end 601)" ]'
check "all three land" '[[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'

# ── 7. A hung breaker is stopped at BREAK_TIMEOUT ─────────────────────
echo "A breaker past BREAK_TIMEOUT is stopped and the task lands"
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
task 701; task 702 701
t0=$SECONDS
out="$(SPRINTBIAS_BREAK_TIMEOUT=2 STUB_BREAK_PAUSE_701=600 work --jobs 2)"
check "the run does not wait for the hung breaker" '[ $((SECONDS - t0)) -lt 300 ]'
check "the timeout is reported" '[[ "$out" == *"Breaker timed out (BREAK_TIMEOUT 2s) and was stopped"* ]]'
check "the hung breaker never finished (killed)" '[ -z "$(at break-end 701)" ]'
check "the task gets a not-run note" \
    'grep -qF "**Breaker**: not run (timed out after 2s" "$B/docs/tasks/review/701-thing-701.md"'
check "its dependent runs and both land" '[[ "$out" == *"▸ Done: 2 completed, 0 failed, 0 incomplete"* ]]'

# ── 8. The pool wakes when a job ends ─────────────────────────────────
echo "The pool wakes when a job ends, and a wait is said once"
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
for i in 1 2 3 4 5 6; do task 80$i; done
t0=$SECONDS
out="$(work --jobs 2)"
t_ind=$((SECONDS - t0))
check "6 one-second tasks at --jobs 2 with the breaker finish in under 12 s (was 19 s): ${t_ind}s" \
    '[ "$t_ind" -lt 12 ] && [[ "$out" == *"▸ Done: 6 completed, 0 failed, 0 incomplete"* ]]'
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
task 811; task 812 811; task 813 812; task 814 813
t0=$SECONDS
out="$(work --jobs 2)"
t_chain=$((SECONDS - t0))
check "a chain of 4 finishes in under 15 s (was 26 s): ${t_chain}s" \
    '[ "$t_chain" -lt 15 ] && [[ "$out" == *"▸ Done: 4 completed, 0 failed, 0 incomplete"* ]]'
rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
for i in 1 2 3 4 5 6; do task 82$i none src/app.sh; done
out="$(work --jobs 4 --no-break)"
check "6 tasks on one file print one wait line each (5), not one per blocker" \
    '[ "$(printf "%s\n" "$out" | grep -c " waits: shares src/app.sh")" -eq 5 ]'
check "a run ends with the result line, then Next" \
    '[ "$(printf "%s\n" "$out" | tail -2 | head -1 | cut -d, -f1)" = "▸ Done: 6 completed" ] \
     && [ "$(printf "%s\n" "$out" | tail -1)" = "Next: ./sprint.sh promote   # sign off what landed, after the checklist above" ]'
rm -f "$B"/docs/tasks/*/[0-9]*.md
out="$(work)"
check "an empty queue says so, then Next: status" \
    '[ "$(printf "%s\n" "$out" | tail -2 | head -1)" = "▸ No tasks to work in docs/tasks/next." ] && [ "$(printf "%s\n" "$out" | tail -1)" = "Next: ./sprint.sh status   # see what to start or sign off" ]'
check "no wake pipe left after a run" '[ -z "$(ls -A "$B/docs/tmp" | grep "^\.work-wake" || true)" ]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
