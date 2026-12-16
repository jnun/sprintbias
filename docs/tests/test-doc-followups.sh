#!/usr/bin/env bash
# Test: sprintbias_doc_followups reads only the ### Doc follow-ups list, and
# sprintbias_file_doc_followups files each item once, into one backlog tracker
# per document (15 items each), splits mixed trackers and drops stale items.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
SPRINTBIAS_SRC="$SB_SRC/docs/sprintbias"
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

check() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        echo "    expected: $(printf '%s' "$expected" | od -c | head -3)"
        echo "    actual:   $(printf '%s' "$actual" | od -c | head -3)"
        FAIL=$((FAIL + 1))
    fi
}

_read() { bash -c "source '$SPRINTBIAS_SRC/lib.sh'; sprintbias_doc_followups '$1'"; }

# #421's real shape: follow-up, paragraph, **Breaker**: with bullets, proof.
write_421() {
    cat > "$1" << 'EOF2'
# Task 421: Plan done writes a history record

## Completed

### Files changed
docs/sprintbias/scripts/plan.sh

### Doc follow-ups
- `CONTRIBUTING.md` — add a `docs/history/` row to the repo map.

Tests run: `bash docs/tests/test-plan-lifecycle.sh` (116 pass).

**Breaker**: 13 cases tried · 4 fixed · 0 filed
- Fixed: a plan file with no `# ` heading made `plan done` exit 1 silently.
- Fixed: a `**Summary**:` line was cut at its first ". ".
- Fixed: CRLF plan and task files lost the member summary.
- Fixed: a plan that was `git add`ed but never committed was left as `AD`.
- Held up: run twice, `%` and backslashes in titles.

**Proof**: 2026-10-11 · bash docs/tests/test-plan-lifecycle.sh · pass
EOF2
}

echo "=== test-doc-followups.sh ==="

echo "Test 1: reader cases"
F="$TMPDIR/t.md"
write_421 "$F"
check "#421 shape yields one item (Breaker bullets left out)" \
    '- `CONTRIBUTING.md` — add a `docs/history/` row to the repo map.' "$(_read "$F")"

printf '### Doc follow-ups\n- `A.md` — one\n\n- `B.md` — two\n\n**Proof**: x\n- not this\n' > "$F"
check "Blank line inside the list keeps reading" "$(printf -- '- `A.md` — one\n- `B.md` — two')" "$(_read "$F")"

printf '## Completed\n\n**Summary**: s\n- not this\n\n### Doc follow-ups\n- `A.md` — last section\n' > "$F"
check "Follow-ups as the last section" '- `A.md` — last section' "$(_read "$F")"

printf '### Doc follow-ups\n- None\n\n**Proof**: x\n' > "$F"
check "'- None' yields nothing" "" "$(_read "$F")"

printf '### Doc follow-ups\r\n- `A.md` — crlf\r\n\r\n**Breaker**: 1 tried\r\n- Fixed: not this\r\n' > "$F"
check "CRLF: one item, no carriage return" '- `A.md` — crlf' "$(_read "$F")"

printf '# Task 1\n\n## Completed\n- Fixed: not this\n**Breaker**: x\n- Held up: not this\n' > "$F"
check "No section yields nothing" "" "$(_read "$F")"

printf '### Doc follow-ups\n- `A.md` — a wrapped\n  follow-up line\n\t- tab-indented note\n- `B.md` — two\nTests run: x\n- not this\n' > "$F"
check "Indented continuation keeps the list; a paragraph ends it" \
    "$(printf -- '- `A.md` — a wrapped\n- `B.md` — two')" "$(_read "$F")"

printf '### Doc follow-ups\n- `A.md` — one\n### Assumptions\n- not this\n' > "$F"
check "A heading ends the list" '- `A.md` — one' "$(_read "$F")"

check "Missing file yields nothing" "" "$(_read "$TMPDIR/absent.md")"

# Breaker cases (#490).
printf '### Doc follow-ups\n- Nonexistent `docs/x.md` is still linked from README\n- None.\n- None — nothing else\n' > "$F"
check "A follow-up starting 'None…' is kept; '- None.' and '- None — …' are not" \
    '- Nonexistent `docs/x.md` is still linked from README' "$(_read "$F")"

printf '### Doc follow-ups\n* `A.md` — star bullet\n+ `B.md` — plus bullet\n- `C.md` — dash\n\n**Breaker**: x\n* not this\n' > "$F"
check "'* ' and '+ ' bullets are items (filed as '- '), not the end of the list" \
    "$(printf -- '- `A.md` — star bullet\n- `B.md` — plus bullet\n- `C.md` — dash')" "$(_read "$F")"

printf '## Completed\n<!-- hint:\n      ### Doc follow-ups\n      - `docs/GLOSSARY.md` — template example\n-->\n**Proof**: x\n' > "$F"
check "The template's indented example inside a comment is not read" "" "$(_read "$F")"

printf '### Doc follow-ups\n- `A.md` — one\n\n**Breaker**: x\n\n### Doc follow-ups\n- `B.md` — two\n' > "$F"
check "Two follow-up sections both read" "$(printf -- '- `A.md` — one\n- `B.md` — two')" "$(_read "$F")"

echo "Test 2: filing a #421-shaped task"
P="$TMPDIR/proj"
mkdir -p "$P/docs/sprintbias/scripts" "$P/docs/tasks/"{backlog,next,doing,review,done,blocked}
cp "$SPRINTBIAS_SRC/lib.sh" "$P/docs/sprintbias/lib.sh"
cp -R "$SPRINTBIAS_SRC/cli" "$P/docs/sprintbias/cli"
cp "$SPRINTBIAS_SRC/scripts/create-task.sh" "$SPRINTBIAS_SRC/scripts/baseline-lib.sh" "$P/docs/sprintbias/scripts/"
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$P/docs/tasks/"
printf 'TASK_ID=500\n' > "$P/docs/sprintbias.state"
touch "$P/CONTRIBUTING.md" "$P/README.md" "$P/OLD.md"
write_421 "$P/docs/tasks/review/421-plan-done.md"
_collect() { ( cd "$P" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_file_doc_followups' 2>&1 ); }
output=$(_collect)
check "Files one follow-up, not six" "yes" "$(grep -qF 'Filed 1 doc follow-up(s)' <<<"$output" && echo yes || echo "no: $output")"
_tracker=$(ls "$P"/docs/tasks/backlog/*.md | head -1)
check "Tracker holds one line from #421" "1" "$(grep -c '(from #421)' "$_tracker")"
check "No Breaker bullet in the tracker" "0" "$(grep -cE 'Fixed:|Held up:' "$_tracker" || true)"
check "Re-run files nothing" "" "$(_collect)"
check "Re-run leaves one line" "1" "$(grep -c '(from #421)' "$_tracker")"

echo "Test 3: a CRLF task files its item without a carriage return"
printf '# Task 422: crlf\r\n\r\n## Completed\r\n\r\n### Doc follow-ups\r\n- `README.md` — crlf item\r\n\r\n**Breaker**: 1 tried\r\n- Held up: not this\r\n' \
    > "$P/docs/tasks/review/422-crlf.md"
output=$(_collect)
check "Files the CRLF item" "yes" "$(grep -qF 'Filed 1 doc follow-up(s)' <<<"$output" && echo yes || echo "no: $output")"
check "Tracker line ends '(from #422)' with no \\r" '- [ ] `README.md` — crlf item (from #422)' "$(cat "$P"/docs/tasks/backlog/*.md | grep -F '(from #422')"
check "CRLF re-run files nothing" "" "$(_collect)"

echo "Test 4: a tracker line an earlier version filed with a carriage return still counts"
printf '# Task 423: crlf old\r\n\r\n### Doc follow-ups\r\n- `OLD.md` — filed before the fix\r\n' > "$P/docs/tasks/review/423-crlf-old.md"
printf '# Task 499: Bring project docs in step with finished work\n\n<!-- sb:doc-followups -->\n## Follow-ups\n\n- [ ] `OLD.md` — filed before the fix\r (from #423)\n' > "$P/docs/tasks/done/499-old-tracker.md"
check "Old CR-carrying line blocks a second filing" "" "$(_collect)"

# A fresh project for the per-document cases (task 848).
new_proj() {
    P="$TMPDIR/p$1"
    mkdir -p "$P/docs/sprintbias/scripts" "$P/docs/tasks/"{backlog,next,doing,review,done,blocked} "$P/docs/guides"
    cp "$SPRINTBIAS_SRC/lib.sh" "$P/docs/sprintbias/lib.sh"
    cp -R "$SPRINTBIAS_SRC/cli" "$P/docs/sprintbias/cli"
    cp "$SPRINTBIAS_SRC/scripts/create-task.sh" "$SPRINTBIAS_SRC/scripts/baseline-lib.sh" "$P/docs/sprintbias/scripts/"
    cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$P/docs/tasks/"
    printf 'TASK_ID=900\n' > "$P/docs/sprintbias.state"
    touch "$P/README.md" "$P/docs/guides/auth.md" "$P/docs/a.md" "$P/docs/b.md"
}
# tracker_for KEY -> the backlog trackers titled for KEY ("" = the general one), one per line.
tracker_for() {
    local f t
    for f in "$P"/docs/tasks/backlog/*.md; do
        [ -e "$f" ] && grep -qF '<!-- sb:doc-followups -->' "$f" || continue
        t=$(grep -m1 '^# ' "$f")
        if [ -z "$1" ]; then [[ "$t" == *"Bring project docs in step"* ]] && echo "$f"
        else [[ "$t" == *"Bring \`$1\` in step with finished work"* ]] && echo "$f"; fi
    done
    return 0
}
bullets() { awk '/^## Follow-ups/{f=1;next} /^## /{f=0} f && /^- /' "$@" | wc -l | tr -d ' '; }
snapshot() { (cd "$P/docs/tasks" && for f in backlog/*.md; do [ -e "$f" ] && { echo "$f"; cat "$f"; }; done) | cksum; }

echo "Test 5: follow-ups group by the document they name"
new_proj 5
printf '# Task 600: x\n\n### Doc follow-ups\n- `docs/guides/auth.md` — one\n- `README.md` — two\n- `docs/guides/auth.md#login` — three\n- The lexicon misses a term — no path\n' > "$P/docs/tasks/review/600-x.md"
output=$(_collect)
check "Files all four items" "yes" "$(grep -qF 'Filed 4 doc follow-up(s)' <<<"$output" && echo yes || echo "no: $output")"
_auth=$(tracker_for docs/guides/auth.md)
check "auth.md has one tracker" "1" "$(printf '%s\n' "$_auth" | grep -c . || true)"
check "auth.md tracker holds its two items (an #anchor is the same document)" "2" "$(bullets "$_auth")"
check "README.md has its own tracker with one item" "1" "$(bullets "$(tracker_for README.md)")"
check "A pathless item goes to the general tracker" "1" "$(grep -c 'The lexicon misses a term' "$(tracker_for '')")"
printf '# Task 601: y\n\n### Doc follow-ups\n- `docs/guides/auth.md` — four\n' > "$P/docs/tasks/review/601-y.md"
_collect >/dev/null
check "A new item joins the open tracker for its document" "3" "$(bullets "$_auth")"
check "No second auth.md tracker" "1" "$(tracker_for docs/guides/auth.md | grep -c .)"
_snap=$(snapshot)
check "Re-run prints nothing" "" "$(_collect)"
check "Re-run changes no tracker" "$_snap" "$(snapshot)"

echo "Test 6: a tracker takes at most 15 items"
new_proj 6
{ printf '# Task 602: big\n\n### Doc follow-ups\n'; for n in $(seq 1 16); do printf -- '- `docs/a.md` — item %s\n' "$n"; done; } > "$P/docs/tasks/review/602-big.md"
output=$(_collect)
check "Files sixteen items" "yes" "$(grep -qF 'Filed 16 doc follow-up(s)' <<<"$output" && echo yes || echo "no: $output")"
_a=$(tracker_for docs/a.md)
check "Two a.md trackers" "2" "$(printf '%s\n' "$_a" | grep -c .)"
check "The first holds 15, the second 1" "15 1" "$(for f in $_a; do bullets "$f"; done | sort -rn | tr '\n' ' ' | sed 's/ $//')"
printf '# Task 603: more\n\n### Doc follow-ups\n- `docs/a.md` — item 17\n' > "$P/docs/tasks/review/603-more.md"
_collect >/dev/null
check "A full tracker takes no more; the open one does" "15 2" "$(for f in $_a; do bullets "$f"; done | sort -rn | tr '\n' ' ' | sed 's/ $//')"
check "Re-run prints nothing" "" "$(_collect)"

echo "Test 7: an oversized, mixed backlog tracker splits by document"
new_proj 7
printf '# Task 701: live\n' > "$P/docs/tasks/next/701-live.md"
printf '# Task 702: closed\n' > "$P/docs/tasks/done/702-closed.md"
_old="$P/docs/tasks/backlog/141-bring-project-docs-in-step-with-finished-work.md"
{ printf '# Task 141: Bring project docs in step with finished work\n\n## Problem\n\nx\n\n<!-- sb:doc-followups -->\n## Follow-ups\n\n'
  for n in $(seq 1 17); do printf -- '- [ ] `docs/a.md` — a%s (from #%s)\n' "$n" "$((10 + n))"; done
  printf -- '- [x] `docs/b.md` — b1, checked (from #40)\n  an indented note under b1\n'
  printf -- '- [ ] ~~`docs/b.md` — b2~~ struck (from #41)\n'
  printf -- '- [ ] `docs/gone.md` — names a missing file (from #42)\n'
  printf -- '- [ ] `docs/tasks/backlog/702-closed.md` — a task now done (from #43)\n'
  printf -- '- [ ] `docs/tasks/backlog/701-live.md` — a task moved to next (from #44)\n'
} > "$_old"
# The same items, still recorded in their source tasks, must not file twice.
printf '# Task 40: s\n\n### Doc follow-ups\n- `docs/b.md` — b1, checked\n- `docs/gone.md` — names a missing file\n' > "$P/docs/tasks/done/40-s.md"
printf '# Task 45: t\n\n### Doc follow-ups\n- `docs/gone.md` — a new stale item\n- `docs/tasks/next/702-closed.md` — a new item on a done task\n' > "$P/docs/tasks/review/45-t.md"
output=$(_collect)
check "Two dropped lines, one per stale tracker item" "2" "$(grep -c '^▸ Dropped a stale doc follow-up from task #141' <<<"$output" || true)"
check "The dropped line names the item" "yes" "$(grep -qF 'docs/gone.md` — names a missing file' <<<"$output" && echo yes || echo "no: $output")"
check "New stale items are skipped quietly" "0" "$(grep -c 'new stale item\|new item on a done task' <<<"$output" || true)"
check "Nothing new is filed" "0" "$(grep -c 'Filed' <<<"$output" || true)"
check "The emptied tracker is removed" "no" "$([ -e "$_old" ] && echo yes || echo no)"
check "The removal is named" "yes" "$(grep -qF 'Removed emptied doc follow-up task #141' <<<"$output" && echo yes || echo "no: $output")"
_all=$(cat "$P"/docs/tasks/backlog/*.md)
for n in $(seq 1 17); do
    [ "$(grep -cF "— a$n (from #$((10 + n)))" <<<"$_all")" = 1 ] || check "a$n kept once" "1" "$(grep -cF "— a$n (from" <<<"$_all")"
done
check "Every a.md item kept once (17)" "17" "$(grep -cE '`docs/a.md` — a[0-9]+ \(from #' <<<"$_all")"
check "a.md splits 15 + 2" "15 2" "$(for f in $(tracker_for docs/a.md); do bullets "$f"; done | sort -rn | tr '\n' ' ' | sed 's/ $//')"
_b=$(tracker_for docs/b.md)
check "b.md items keep their checkbox and strike" "yes" "$(grep -qF -- '- [x] `docs/b.md` — b1, checked (from #40)' "$_b" && grep -qF -- '- [ ] ~~`docs/b.md` — b2~~ struck (from #41)' "$_b" && echo yes || echo no)"
check "An indented note moves with its item" "1" "$(grep -c '^  an indented note under b1' "$_b")"
check "A task target found in next/ is kept" "1" "$(grep -c '701-live.md` — a task moved to next' <<<"$_all")"
check "The done task's item is gone" "0" "$(grep -c '702-closed' <<<"$_all" || true)"
_snap=$(snapshot)
check "Re-run prints nothing" "" "$(_collect)"
check "Re-run files and splits nothing" "$_snap" "$(snapshot)"

echo "Test 8: a tracker being worked is left whole"
new_proj 8
_live="$P/docs/tasks/doing/141-bring-project-docs-in-step-with-finished-work.md"
printf '# Task 141: Bring project docs in step with finished work\n\n<!-- sb:doc-followups -->\n## Follow-ups\n\n- [ ] `docs/a.md` — x (from #1)\n- [ ] `docs/gone.md` — y (from #2)\n' > "$_live"
_before=$(cksum < "$_live")
check "A doing/ tracker: no output" "" "$(_collect)"
check "A doing/ tracker is unchanged" "$_before" "$(cksum < "$_live")"
printf '# Task 3: z\n\n### Doc follow-ups\n- `docs/a.md` — x\n' > "$P/docs/tasks/review/3-z.md"
output=$(_collect)
check "A new item opens a backlog tracker beside the live one" "1" "$(bullets "$(tracker_for docs/a.md)")"
check "The live tracker still takes nothing" "$_before" "$(cksum < "$_live")"

echo "Test 9: the item's document is its first backticked path"
_key() { bash -c "source '$SPRINTBIAS_SRC/lib.sh'; sprintbias_doc_followup_key \"\$1\"" _ "$1"; }
check "Path with a line number" "docs/x.md" "$(_key '`docs/x.md:12` — fix')"
check "Leading ./ dropped" "README.md" "$(_key '`./README.md` — fix')"
check "A command or word in backticks is not a path" "docs/y.md" "$(_key 'Run `./sprint.sh profile check` and `audit` then `docs/y.md` — fix')"
check "A folder path counts" "docs/history/" "$(_key '`docs/history/` — add a row')"
check "No backticks: no document" "" "$(_key 'The lexicon misses a term')"

# fail: a person merged a tracker into a broader task and deleted it; the next run
# re-filed every item into a new tracker (plan 71's doc sweep, #928).
echo "Test 10: a follow-up quoted by a task that absorbed its tracker stays filed"
new_proj 10
printf '# Task 421: x\n\n### Doc follow-ups\n- `docs/a.md` — say the new rule.\n' > "$P/docs/tasks/review/421-x.md"
_collect >/dev/null
_tracker=$(tracker_for docs/a.md | head -1)
check "The item is filed into a tracker first" "1" "$(grep -cF '(from #421)' "$_tracker")"
_item=$(grep -F '(from #421)' "$_tracker" | head -1)
printf '# Task 950: Docs sweep\n\n## Notes\n\n%s\n' "$_item" > "$P/docs/tasks/backlog/950-docs-sweep.md"
rm -f "$_tracker"
check "Deleting the absorbed tracker re-files nothing" "" "$(_collect)"
check "No new tracker opens for the document" "" "$(tracker_for docs/a.md)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
