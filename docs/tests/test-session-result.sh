#!/usr/bin/env bash
# test-session-result.sh — the one session-result reader (#684).
# Every deciding AI step ends its session with one fenced JSON result
# (build.md ## Session result); sprintbias_session_result reads it for every
# provider. Proves the reader's cases (no fence, a fence that is not JSON, no
# verdict, an unknown word, two fences) and one stub-output case per step:
# gate, breaker and the worker (#694; its landing cases are in
# test-work-landing.sh).
# Dev-only (does not ship).
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PASS=0; FAIL=0
eq()   { if [ "$2" = "$3" ]; then echo "  PASS: $1"; PASS=$((PASS + 1)); else echo "  FAIL: $1 (expected '$3', got '$2')"; FAIL=$((FAIL + 1)); fi; }
has()  { if grep -qF -- "$3" <<<"$2"; then echo "  PASS: $1"; PASS=$((PASS + 1)); else echo "  FAIL: $1 (expected '$3')"; FAIL=$((FAIL + 1)); fi; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# read PROFILE TOKENS TEXT -> "verdict|summary" as the reader sees TEXT, wrapped
# in that provider's result object (claude: "result"; grok: "text").
read_as() {
    local key=result; [ "$1" = grok ] && key=text
    python3 -c 'import json,sys; print(json.dumps({"type":"result","subtype":"success",sys.argv[1]:sys.argv[2]}))' "$key" "$3" > "$TMP/log"
    (cd "$ROOT" && SPRINTBIAS_CLI="$1" bash -c '
        source docs/sprintbias/lib.sh
        sprintbias_interpret_run "$1"; sprintbias_session_result "$2"
        printf "%s|%s" "$SPRINTBIAS_RESULT_VERDICT" "$SPRINTBIAS_RESULT_SUMMARY"' _ "$TMP/log" "$2")
}
J='```json
{"verdict": "pass", "summary": "All good."}
```'
echo "=== the reader, both providers ==="
for p in claude grok; do
    eq "$p: a JSON result reads" "$(read_as $p 'PASS|FAIL' "Notes.
$J")" "PASS|All good."
    eq "$p: no fence is no verdict" "$(read_as $p 'PASS|FAIL' 'VERDICT: PASS')" "|"
    eq "$p: a fence that is not JSON" "$(read_as $p 'PASS|FAIL' '```
VERDICT: PASS
```')" "|"
    eq "$p: JSON with no verdict" "$(read_as $p 'PASS|FAIL' '```json
{"summary": "x"}
```')" "|"
    eq "$p: an unknown verdict word" "$(read_as $p 'PASS|FAIL' '```json
{"verdict": "MAYBE"}
```')" "|"
    eq "$p: two fences, the last counts" "$(read_as $p 'PASS|FAIL' '```json
{"verdict": "PASS"}
```
then
```json
{"verdict": "FAIL", "summary": "later"}
```')" "FAIL|later"
    # fail: a final message with CRLF line ends read as no verdict, so a landed
    # task took the resume path (polish lane 1, round trips across platforms).
    eq "$p: a result with CRLF line ends reads" "$(read_as $p 'PASS|FAIL' "$(printf 'Notes.\r\n```json\r\n{"verdict": "PASS", "summary": "ok"}\r\n```\r\n')")" "PASS|ok"
    eq "$p: a JSON fence followed by a non-JSON one" "$(read_as $p 'PASS|FAIL' "$J
"'```sh
echo hi
```')" "|"
done
eq "tilde fence and any word when no list is given" "$(read_as claude '' '~~~
{"verdict": "Landed", "summary": "s"}
~~~')" "LANDED|s"
eq "a longer fence holds a shorter one" "$(read_as claude 'PASS' '````json
{"verdict": "PASS", "summary": "has ``` inside"}
````')" "PASS|has \`\`\` inside"

# fail: a value holding \u0000 shifted every later field (summary into cases),
# and a line break in the summary split the one-line **Breaker**:/**Summary**:
# it is written into (polish lane 1, malformed).
eq "a NUL in the summary stays in the summary" "$(read_as claude 'PASS' '```json
{"verdict": "PASS", "summary": "a\u0000b"}
```')" "PASS|a b"
eq "a summary with line breaks and tabs reads as one line" "$(read_as claude 'PASS' '```json
{"verdict": "PASS", "summary": "one\ntwo\r\n\tthree"}
```')" "PASS|one two three"
eq "a non-string field reads as JSON, a null as empty" "$(printf '```json\n{"verdict":"PASS","summary":null,"cases":true,"fixed":3}\n```' | python3 "$SB_SRC/docs/sprintbias/scripts/session-result.py" PASS cases fixed | tr '\0' '|')" "PASS||true|3|"

# A stub CLI whose result text is $STUB_RESULT (a JSON string body).
cat > "$TMP/cli" <<'STUB'
#!/usr/bin/env bash
prompt=""; while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
printf '%s' "$prompt" > "$STUB_PROMPT"
[ -n "${STUB_EDIT:-}" ] && eval "$STUB_EDIT"
python3 -c 'import json,os; print(json.dumps({"type":"result","subtype":"success","num_turns":1,"total_cost_usd":0,"result":os.environ.get("STUB_RESULT","")}))'
STUB
chmod +x "$TMP/cli"
B="$TMP/b"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp"
cp -R "$SB_SRC/docs/sprintbias" "$B/docs/sprintbias"; cp "$SB_SRC/sprint.sh" "$B/"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q)
export SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$TMP/cli" NO_COLOR=1 STUB_PROMPT="$TMP/prompt" SPRINTBIAS_RUN_JOURNAL="$B/docs/tmp/journal.jsonl"
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE
res() { printf '```json\n{"verdict": "%s", "summary": "%s"%s}\n```' "$1" "$2" "${3:-}"; }

echo "=== gate: routes by the JSON verdict ==="
gate() {
    printf '# Task 9: Thing\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Terms:** None.\n**Conflicts:** None found.\n%s' "${1:-}" > "$B/docs/tasks/backlog/9-thing.md"
    (cd "$B" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh
        sprintbias_gate_init gate >/dev/null 2>&1
        sprintbias_gate_review docs/tasks/backlog/9-thing.md >/dev/null 2>&1; echo "$SPRINTBIAS_GATE_VERDICT"')
}
eq "gate: the prompt asks for the JSON result" "$(STUB_RESULT='' gate >/dev/null; grep -c 'verdict is one of: READY, COMPLETE' "$TMP/prompt")" "1"
eq "gate: READY from JSON with no stamp in the file" "$(STUB_RESULT="$(res READY ok)" gate $'\n## Questions\n')" "READY"
eq "gate: the shell wrote the stamp from the JSON" "$(grep '^\*\*Status:' "$B/docs/tasks/backlog/9-thing.md")" "**Status: READY**"
eq "gate: a stamp that disagrees is rewritten" "$(STUB_RESULT="$(res COMPLETE done)" gate $'\n## Questions\n\n**Status: READY**\n')/$(grep '^\*\*Status:' "$B/docs/tasks/review/9-thing.md")" "COMPLETE/**Status: COMPLETE**"
rm -f "$B/docs/tasks/review/9-thing.md"
eq "gate: a stamp with no JSON result is no verdict" "$(STUB_RESULT='Status: READY' gate $'\n## Questions\n\n**Status: READY**\n')" "NOSTAMP"
has "journal: session_ended carries result and summary" "$(grep session_ended "$B/docs/tmp/journal.jsonl" | sed -n 2p)" '"result":"READY","summary":"ok"'

echo "=== breaker: the **Breaker**: line comes from the JSON ==="
brk() {
    printf '# Task 7: T\n\n## Completed\n\n**Summary**: x\n%s' "${1:-}" > "$B/docs/tasks/review/7-t.md"
    (cd "$B" && bash -c 'source docs/sprintbias/lib.sh
        sprintbias_break_run docs/tasks/review/7-t.md docs/tmp/brk.log >/dev/null 2>&1 || true')
    grep '^\*\*Breaker\*\*:' "$B/docs/tasks/review/7-t.md"
}
has "breaker: no line written, JSON counts → the line" "$(STUB_RESULT="$(res FIXED 'fixed one' ', "cases": 4, "fixed": 1, "filed": 0')" brk)" "**Breaker**: 4 cases tried · 1 fixed · 0 filed — fixed one"
has "breaker: the prompt asks for the JSON result" "$(cat "$TMP/prompt")" '"cases": <N>, "fixed": <N>, "filed": <N>'
has "breaker: a matching line keeps its notes" "$(STUB_RESULT="$(res CLEAN c ', "cases": 2, "fixed": 0, "filed": 0')" brk $'**Breaker**: 2 cases tried · 0 fixed · 0 filed — my note\n')" "**Breaker**: 2 cases tried · 0 fixed · 0 filed — my note"
eq "breaker: a line that disagrees is rewritten once" "$(STUB_RESULT="$(res FILED f ', "cases": 3, "fixed": 0, "filed": 1')" brk $'**Breaker**: 3 cases tried · 0 fixed · 0 filed\n' | wc -l | tr -d ' ')/$(grep -c '1 filed' "$B/docs/tasks/review/7-t.md")" "1/1"
eq "breaker: a multi-line summary stays on the one **Breaker**: line" "$(STUB_RESULT="$(res FIXED 'fixed one\nand another' ', "cases": 5, "fixed": 2, "filed": 0')" brk; tail -n 1 "$B/docs/tasks/review/7-t.md")" "**Breaker**: 5 cases tried · 2 fixed · 0 filed — fixed one and another
**Breaker**: 5 cases tried · 2 fixed · 0 filed — fixed one and another"
has "breaker: no JSON result reads not run" "$(STUB_RESULT='**Breaker**: 9 cases tried' brk $'**Breaker**: 9 cases tried · 0 fixed · 0 filed\n')" "**Breaker**: not run (no result,"

echo "=== worker: the landing routes by the JSON verdict (#694) ==="
wrk() {
    printf '# Task 5: W\n\nDo it.\n\n## Questions\n\n**Status: READY**\n' > "$B/docs/tasks/next/5-w.md"
    (cd "$B" && SPRINTBIAS_BREAK=off SPRINTBIAS_RUN_JOURNAL= bash docs/sprintbias/scripts/work.sh 5 </dev/null >/dev/null 2>&1 || true)
    find "$B/docs/tasks" -name 5-w.md | sed 's|.*/tasks/\([a-z]*\)/.*|\1|'
}
eq  "worker: REVIEW with no ## Completed lands in review/" "$(STUB_RESULT="$(res REVIEW 'Built it.')" wrk)" "review"
# The rules (the system prompt, folded ahead of the task by this path stub's profile) end with it.
has "worker: the rules end with the shared contract" "$(sed '/^Task file: /,$d' "$TMP/prompt" | tail -n 6)" "verdict is one of: REVIEW, DECISION."
has "worker: ## Completed is written from the summary" "$(cat "$B/docs/tasks/review/5-w.md")" "**Summary**: Built it."
rm -f "$B/docs/tasks/review/5-w.md"
eq  "worker: no JSON result stays in doing/" "$(STUB_RESULT='Done, all good.' wrk)" "doing"
has "worker: stamped incomplete after one resume" "$(cat "$B/docs/tasks/doing/5-w.md")" "run ended with no JSON result, after one resume"
has "worker: the resume prompt asks for the JSON result" "$(cat "$TMP/prompt")" "ended without ## Completed or its JSON result"
rm -f "$B/docs/tasks/doing/5-w.md"

echo "=== one python3 start reads a session result (#882) ==="
# Guards the read cost: the profile's read and the verdict pick share one python3
# start, and a second process reading the same log loads the saved read.
mkdir -p "$TMP/shim"
printf '#!/bin/sh\necho x >> "%s/py-count"\nexec "%s" "$@"\n' "$TMP" "$(command -v python3)" > "$TMP/shim/python3"
chmod +x "$TMP/shim/python3"
python3 -c 'import json,sys; print(json.dumps({"type":"result","subtype":"success","result":sys.argv[1]}))' "$J" > "$TMP/one.log"
pick() { (cd "$ROOT" && PATH="$TMP/shim:$PATH" SPRINTBIAS_CLI=claude bash -c '
    source docs/sprintbias/lib.sh
    sprintbias_interpret_run "$1"; sprintbias_session_result "$2" note
    printf "%s|%s|%s\n" "$SPRINTBIAS_RUN_OUTCOME" "$SPRINTBIAS_RESULT_VERDICT" "$SPRINTBIAS_RESULT_SUMMARY"' _ "$TMP/one.log" "$1"); }
: > "$TMP/py-count"
eq  "first read: outcome and verdict" "$(pick 'PASS|FAIL')" "finished|PASS|All good."
eq  "…in one python3 start" "$(grep -c . "$TMP/py-count")" "1"
eq  "another process reads the saved read, its own words" "$(pick 'FAIL')" "finished||"
eq  "…and starts no python3" "$(grep -c . "$TMP/py-count")" "1"
printf '%s\n' '{"type":"result","subtype":"error_max_turns","is_error":true,"result":"x"}' >> "$TMP/one.log"
eq  "a log that grew is read again" "$(pick 'PASS|FAIL')" "max_turns||"
eq  "…with one more start" "$(grep -c . "$TMP/py-count")" "2"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
