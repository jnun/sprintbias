#!/usr/bin/env bash
# Test: the learning demos run, write nothing, and show what the commands print
# (plan 32, task 432).
#
#   1. Every demo in docs/sprintbias/learning/ runs with --fast --no-color from
#      an empty directory, exits 0, and leaves that directory empty.
#   2. The end-of-run checklist work.py plays is the one work.sh prints: a real
#      work run (stub CLI, one landed task with a call and no Tests) and the
#      demo both carry each checklist line, so the two cannot drift.
#   3. promote.py closes its no-Tests task with promote --accept; no demo names
#      the retired settle command.
#   4. crew.py: the orcha routes what a landing releases ("built on #N (landed)")
#      and closes the plan with one promote plan:N.
#   5. Parity: a real status and plan check on the seeded plan board
#      (fixtures/plan-board/seed.sh) and the demos share the plan words and
#      line shapes (ANSI and \r stripped).
#
# No live AI. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LEARN="$ROOT/docs/sprintbias/learning"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has() { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (still shows: $3)"; else ok "$1"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Every demo runs and writes nothing"
mkdir -p "$TMP/empty"
for demo in "$LEARN"/*.py; do
    name="$(basename "$demo")"
    if (cd "$TMP/empty" && python3 -I "$demo" --fast --no-color </dev/null >/dev/null 2>&1); then
        ok "$name exits 0"
    else
        bad "$name exits 0"
    fi
done
if [ -z "$(ls -A "$TMP/empty")" ]; then ok "no demo wrote a file"; else bad "a demo wrote: $(ls -A "$TMP/empty" | tr '\n' ' ')"; fi

echo "work.py shows the checklist work.sh prints"
B="$TMP/board"
mkdir -p "$B"/docs/tasks/{next,doing,review,blocked,backlog,done} "$B/docs/tmp"
printf '# Task 100: Original work\n\nDo the thing.\n\n## Questions\n\n**Status: READY**\n' \
    > "$B/docs/tasks/next/100-original.md"
cat > "$TMP/stub" <<'STUB'
#!/usr/bin/env bash
for f in docs/tasks/doing/*.md; do
  [ -f "$f" ] || continue
  printf '\n## Completed\n\n### Assumptions\n- Decided: limit per IP, because it is simpler\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' >> "$f"
done
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":10,"total_cost_usd":0}\n'
STUB
chmod +x "$TMP/stub"
REAL="$(cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/stub" NO_COLOR=1 \
    bash "$ROOT/docs/sprintbias/scripts/work.sh" </dev/null 2>&1 || true)"
DEMO="$(cd "$TMP/empty" && python3 -I "$LEARN/work.py" --fast --no-color </dev/null 2>&1 || true)"
for want in "▸ Your turn — " \
            "1. Check the 1 call(s) the AI made for you:" \
            "- Decided: limit per IP" \
            'Want one changed? → ./sprint.sh newtask "<the change you want>"' \
            "2. Try the change. Something wrong?" \
            "→ ./sprint.sh promote --reject " \
            "Happy with it? Sign it off (the breaker checks it first):" \
            "→ ./sprint.sh promote --accept "; do
    has "work.sh prints: $want" "$REAL" "$want"
    has "work.py shows:  $want" "$DEMO" "$want"
done

echo "promote.py and settle"
PDEMO="$(cd "$TMP/empty" && python3 -I "$LEARN/promote.py" --fast --no-color </dev/null 2>&1 || true)"
has "promote.py closes the no-Tests task with --accept" "$PDEMO" "./sprint.sh promote --accept 74"
if grep -lw "settle" "$LEARN"/*.py >/dev/null 2>&1; then
    bad "no demo names settle ($(grep -lw settle "$LEARN"/*.py | xargs -n1 basename | tr '\n' ' '))"
else
    ok "no demo names settle"
fi

echo "crew.py routes on landing and closes with one promote plan:N"
CDEMO="$(cd "$TMP/empty" && python3 -I "$LEARN/crew.py" --fast --no-color </dev/null 2>&1 || true)"
has "a member reports its landing" "$CDEMO" "#41 landed"
has "the orcha routes what the landing releases" "$CDEMO" "built on #41 (landed)"
has "the orcha hands one promote plan:N" "$CDEMO" "One sign-off for you: ./sprint.sh promote plan:5"
if grep -qF "review, commit, and ship" <<<"$CDEMO"; then
    bad "crew.py no longer ends on review, commit, and ship"
else
    ok "crew.py no longer ends on review, commit, and ship"
fi
_routed=$(grep -nF "built on #41 (landed)" <<<"$CDEMO" | head -1 | cut -d: -f1)
_landed=$(grep -nF "review/41" <<<"$CDEMO" | head -1 | cut -d: -f1)
if [ -n "$_routed" ] && [ -n "$_landed" ] && [ "$_landed" -lt "$_routed" ]; then
    ok "#43 is routed after #41 lands"
else
    bad "#43 is routed after #41 lands (landed line ${_landed:-?}, routed line ${_routed:-?})"
fi

# Breaker: the crew demo teaches "the move into doing/ is the claim", so #43
# is claimed (next/43 → doing/43) after #41 lands and before #43 lands.
_line() { { grep -nF -- "$1" <<<"$CDEMO" || true; } | head -1 | cut -d: -f1; }
_l41=$(_line "review/41"); _c43=$(_line "next/43 → doing/43"); _r43=$(_line "review/43")
if [ -n "$_l41" ] && [ -n "$_c43" ] && [ -n "$_r43" ] && [ "$_l41" -lt "$_c43" ] && [ "$_c43" -lt "$_r43" ]; then
    ok "Breaker: #43 is claimed into doing/ after #41 lands, before it lands"
else
    bad "Breaker: #43 claimed between #41 landing and #43 landing (41 ${_l41:-?}, claim ${_c43:-?}, 43 ${_r43:-?})"
fi
# Breaker: the orcha runs the full suite only after every member has landed.
_r42=$(_line "review/42"); _suite=$(_line "promote plan:5 </dev/null")
if [ -n "$_suite" ] && [ -n "$_r42" ] && [ -n "$_r43" ] && [ "$_r42" -lt "$_suite" ] && [ "$_r43" -lt "$_suite" ]; then
    ok "Breaker: the full suite runs after #42 and #43 land"
else
    bad "Breaker: full suite after every landing (42 ${_r42:-?}, 43 ${_r43:-?}, suite ${_suite:-?})"
fi
# Breaker: no member starts #43 on its own before #41 lands.
if grep -qF "starting #43" <<<"$CDEMO"; then bad "Breaker: dill starts #43 on its own"; else ok "Breaker: dill waits for the orcha to route #43"; fi
# Breaker: one promote plan:N hand-off, and the same output on a second run.
_n=$(grep -cF "One sign-off for you" <<<"$CDEMO" || true)
[ "$_n" = "1" ] && ok "Breaker: exactly one sign-off hand-off" || bad "Breaker: sign-off hand-off appears $_n times"
CDEMO2="$(cd "$TMP/empty" && python3 -I "$LEARN/crew.py" --fast --no-color </dev/null 2>&1 || true)"
[ "$CDEMO" = "$CDEMO2" ] && ok "Breaker: crew.py prints the same on a second run" || bad "Breaker: crew.py output differs run to run"

# Breaker (task 410): the teamwork story is three parts, each playable alone
# through the launcher, each pointing at the next, each story short.
echo "teamwork splits into three parts that chain"
LIST="$(NO_COLOR=1 bash "$ROOT/docs/sprintbias/scripts/learn.sh" </dev/null 2>&1 || true)"
_next=(team-landing team-signoff "docs/sprintbias/guides/crew.md")
_i=0
for part in teamwork team-landing team-signoff; do
    _n=$((_i + 1))
    has "learn lists $part" "$LIST" " $part "
    OUT="$(cd "$TMP/empty" && bash "$ROOT/docs/sprintbias/scripts/learn.sh" "$part" --fast --no-color </dev/null 2>&1)" \
        && ok "learn $part plays to the end" || bad "learn $part exits non-zero"
    has "$part opens with its place in the story" "$OUT" "teamwork, part $_n of 3"
    has "$part ends pointing at ${_next[$_i]}" "$OUT" "${_next[$_i]}"
    OUT2="$(cd "$TMP/empty" && bash "$ROOT/docs/sprintbias/scripts/learn.sh" "$part" --fast --no-color </dev/null 2>&1 || true)"
    [ "$OUT" = "$OUT2" ] && ok "$part prints the same on a second run" || bad "$part output differs run to run"
    _story=$(awk '/^def act1\(/{s=NR} /^def main\(/{print NR-s; exit}' "$LEARN/$part.py")
    [ -n "$_story" ] && [ "$_story" -lt 150 ] && ok "$part story is $_story lines (< 150)" \
        || bad "$part story is ${_story:-?} lines (want < 150)"
    _i=$_n
done
for doc in docs/sprintbias/help/crew.md docs/sprintbias/guides/crew.md docs/sprintbias/learning/README.md; do
    for part in teamwork team-landing team-signoff; do
        grep -qw -- "$part" "$ROOT/$doc" && ok "$doc names $part" || bad "$doc names $part"
    done
done

# Breaker: the plan check and sign-off lines the demos play are the ones the
# scripts print today, so the demos cannot drift from the commands.
echo "team-signoff and work.py show what plan check and promote print"
SDEMO="$(cd "$TMP/empty" && python3 -I "$LEARN/team-signoff.py" --fast --no-color </dev/null 2>&1 || true)"
for want in "(computed from the members' folders)" \
            "reads review: every member landed. To close it:"; do
    grep -qF -- "$want" "$ROOT/docs/sprintbias/scripts/plan-check.sh" && ok "plan-check.sh prints: $want" || bad "plan-check.sh prints: $want"
    has "team-signoff.py shows: $want" "$SDEMO" "$want"
    has "work.py shows: $want" "$DEMO" "$want"
done
# plan check no longer explains the **Status:** field (task 505).
for gone in "Plan file:" "(plan start's record; trust Plan state)"; do
    grep -qF -- "$gone" "$ROOT/docs/sprintbias/scripts/plan-check.sh" && bad "plan-check.sh still prints: $gone" || ok "plan-check.sh no longer prints: $gone"
    lacks "team-signoff.py drops: $gone" "$SDEMO" "$gone"
    lacks "work.py drops: $gone" "$DEMO" "$gone"
done
grep -qF 'complete — every member in done/. Retired' "$ROOT/docs/sprintbias/scripts/plan-done.sh" \
    && ok "plan-done.sh prints: complete … Retired" || bad "plan-done.sh prints: complete … Retired"
grep -qF 'move %s task(s) to done/ and retire the plan? [y/N]' "$ROOT/docs/sprintbias/scripts/promote.sh" \
    && ok "promote.sh asks to close and retire" || bad "promote.sh asks to close and retire"
has "team-signoff.py shows the retire line" "$SDEMO" "Plan 14 complete — every member in done/. Retired"
has "work.py shows the retire line" "$DEMO" "Plan 12 complete — every member in done/. Retired"

# Parity (plan 38, task 510): a real status and plan check on the seeded plan
# board and the demos share the plan words and line shapes, compared after
# stripping ANSI and \r. Shapes: the one-line plan summary
# (plan N  <word>  <title>  (note)), the report's "Plan state:" line, and
# promote's "Plan N reads <word>." lines.
echo "status, plan check and the demos share the plan words and line shapes"
strip() { sed -E $'s/\033\\[[0-9;]*m//g; s/\r//g'; }
PB="$TMP/plan-board"
mkdir -p "$PB/docs"
cp -R "$ROOT/docs/sprintbias" "$PB/docs/sprintbias"
cp "$ROOT/sprint.sh" "$PB/sprint.sh"
rm -f "$PB/docs/sprintbias/config.local"
git -C "$PB" init -q
SEED_PID=$$ bash "$ROOT/docs/tests/fixtures/plan-board/seed.sh" "$PB"
pb() { (cd "$PB" && CLAUDE_CONFIG_DIR="$PB/.claude-home" "$@" </dev/null 2>&1) | strip || true; }
BOARD_OUT="$(pb bash sprint.sh status; pb bash docs/sprintbias/scripts/plan-check.sh
             for p in 1 4 5 8 9 10; do pb bash docs/sprintbias/scripts/plan-check.sh "$p"; done)"
DEMOS_OUT="$(for d in status work team-signoff crew; do
               (cd "$TMP/empty" && python3 -I "$LEARN/$d.py" --fast --no-color </dev/null 2>&1 || true)
             done | strip)"
WORDS='backlog|next|doing|blocked|review|done'
SUMMARY_RE="^plan [0-9]+ +($WORDS) +[^ ].*"
STATE_RE="^(  )?  Plan state:  ($WORDS)( \\([^)]*\\))?   \\(computed from the members' folders\\)$"
READS_RE="Plan [0-9]+ reads ($WORDS)[.,: ]"
# The real board prints every shape the demos copy.
for re in "$SUMMARY_RE" "$STATE_RE"; do
    grep -qE -- "$re" <<<"$BOARD_OUT" && ok "the seeded board prints: $re" || bad "the seeded board prints: $re"
done
grep -qE 'echo "  Plan \$PLAN_ID reads (review|\$)' "$ROOT/docs/sprintbias/scripts/promote.sh" \
    && ok "promote.sh prints: Plan N reads <word>" || bad "promote.sh prints: Plan N reads <word>"
# A demo that sets its replay in from the margin (team-signoff.py) adds two
# spaces; the line after them is the board's.
# Every plan line a demo shows has the board's shape, byte for byte in its
# spacing (printf 'plan %-4s %-8s %s', the format lib.sh uses).
n=0
while IFS= read -r l; do
    n=$((n + 1))
    id="$(awk '{print $2}' <<<"$l")"; word="$(awk '{print $3}' <<<"$l")"
    rest="$(sed -E 's/^plan [0-9]+ +[a-z]+ +//' <<<"$l")"
    if grep -qE -- "$SUMMARY_RE" <<<"$l" \
        && [ "$(printf 'plan %-4s %-8s %s' "$id" "$word" "$rest")" = "$l" ]; then
        ok "demo plan line has the summary shape: $l"
    else bad "demo plan line has the summary shape: $l"; fi
done < <(grep -E '^plan [0-9]+ ' <<<"$DEMOS_OUT" || true)
[ "$n" -gt 0 ] && ok "status.py shows plan lines ($n)" || bad "status.py shows plan lines"
n=0
while IFS= read -r l; do
    n=$((n + 1))
    grep -qE -- "$STATE_RE" <<<"$l" && ok "demo Plan state line has the report shape: $l" \
        || bad "demo Plan state line has the report shape: $l"
done < <(grep -E 'Plan state:' <<<"$DEMOS_OUT" || true)
[ "$n" -gt 0 ] && ok "demos show Plan state lines ($n)" || bad "demos show Plan state lines"
n=0
while IFS= read -r l; do
    n=$((n + 1))
    grep -qE -- "$READS_RE" <<<"$l" && ok "demo plan sentence uses a folder word: $l" \
        || bad "demo plan sentence uses a folder word: $l"
done < <(grep -E 'Plan [0-9]+ (is|reads) ' <<<"$DEMOS_OUT" || true)
[ "$n" -gt 0 ] && ok "demos show Plan N reads lines ($n)" || bad "demos show Plan N reads lines"
for old in STARTED LANDED "SIGNED OFF"; do
    if grep -qwF -- "$old" <<<"$DEMOS_OUT$BOARD_OUT"; then bad "no old plan word in demos or board: $old"
    else ok "no old plan word in demos or board: $old"; fi
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
