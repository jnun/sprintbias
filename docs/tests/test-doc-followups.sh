#!/usr/bin/env bash
# Test: sprintbias_doc_followups reads only the ### Doc follow-ups list, and
# sprintbias_file_doc_followups files each item once.

set -euo pipefail

PASS=0
FAIL=0
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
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
cp "$SPRINTBIAS_SRC/scripts/create-task.sh" "$P/docs/sprintbias/scripts/"
cp "$SPRINTBIAS_SRC/../tasks/.TEMPLATE-task.md" "$P/docs/tasks/"
printf '# State\n**sprint_TASK_ID**: 500\n**Last Updated**: 2026-01-01\n' > "$P/docs/sprintbias/DOC_STATE.md"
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
check "Tracker line ends '(from #422)' with no \\r" '- [ ] `README.md` — crlf item (from #422)' "$(grep -F '(from #422' "$_tracker")"
check "CRLF re-run files nothing" "" "$(_collect)"

echo "Test 4: a tracker line an earlier version filed with a carriage return still counts"
printf '# Task 423: crlf old\r\n\r\n### Doc follow-ups\r\n- `OLD.md` — filed before the fix\r\n' > "$P/docs/tasks/review/423-crlf-old.md"
printf -- '- [ ] `OLD.md` — filed before the fix\r (from #423)\n' >> "$_tracker"
check "Old CR-carrying line blocks a second filing" "" "$(_collect)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
