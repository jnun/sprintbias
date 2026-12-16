#!/usr/bin/env bash
# Test: the breaker's caps and lanes (task 443, split from test-edge-cases.sh).
#
#   9. BREAK_MAX_TURNS, BREAK_TIMEOUT and the BUDGET_* caps read from config
#      and env (bad values fall back); a slow breaker at sign-off finishes
#      under timeout 0 and a hung one stops at BREAK_TIMEOUT; budgets reach
#      the CLI; the cost lands on the Breaker line; status --edges is retired.
#  10. Parallel breakers never share a code file (lanes).
#  #562. The breaker prompt builds under bash 3.2 for every kind, and no
#      shipped script holds a case statement inside $(...).
#
# Shares lib-edge-cases.sh with test-edge-cases.sh and
# test-edge-cases-signoff.sh. Sandboxed with a stub CLI; no live AI.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB
# shellcheck source=lib-edge-cases.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-edge-cases.sh"

echo "=== test-edge-cases-caps.sh ==="

echo "Test 9: breaker caps from config, cost on the Breaker line, status --edges retired"
setup
rm -f "$SANDBOX/docs/tasks/next/100-import.md"
printf 'BREAK_MAX_TURNS=40\nBREAK_TIMEOUT=1200\nBUDGET_BREAK=5.00\n' > "$SANDBOX/docs/sprintbias.local.conf"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT -u SPRINTBIAS_BUDGET_BREAK \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT $SPRINTBIAS_BUDGET_BREAK"')"
is  "config.local raises the breaker caps" "$caps" "40 1200 5.00"
rm -f "$SANDBOX/docs/sprintbias.local.conf"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
is  "defaults: 50 turns, 2400 seconds" "$caps" "50 2400"
is  "shipped config matches the lib.sh defaults" \
    "$(grep -E '^BREAK_(MAX_TURNS|TIMEOUT)=' "$SANDBOX/docs/sprintbias/default.conf" | tr '\n' ' ')" "BREAK_MAX_TURNS=50 BREAK_TIMEOUT=2400 "
caps="$(cd "$SANDBOX" && SPRINTBIAS_BREAK_MAX_TURNS=80 SPRINTBIAS_BREAK_TIMEOUT=0 \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
is  "env overrides the caps; timeout 0 = no limit" "$caps" "80 0"
for bad_cap in abc -5 ' ' 0x10 99999999999 '12 # note' '"12"' $'12\r'; do
    printf 'BREAK_MAX_TURNS=%s\nBREAK_TIMEOUT=%s\n' "$bad_cap" "$bad_cap" > "$SANDBOX/docs/sprintbias.local.conf"
    caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT \
        bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
    case "$bad_cap" in *12*) want="12 12" ;; *) want="50 2400" ;; esac
    is  "cap '$bad_cap' reads as $want" "$caps" "$want"
done
printf 'BREAK_MAX_TURNS=0\nBREAK_TIMEOUT=0900\n' > "$SANDBOX/docs/sprintbias.local.conf"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BREAK_MAX_TURNS -u SPRINTBIAS_BREAK_TIMEOUT \
    bash -c 'source docs/sprintbias/lib.sh; echo "$SPRINTBIAS_BREAK_MAX_TURNS $SPRINTBIAS_BREAK_TIMEOUT"')"
is  "0 turns falls back to the default; 0900 reads as 900" "$caps" "50 900"
rm -f "$SANDBOX/docs/sprintbias.local.conf"
# Sign-off: the breaker's own watchdog is the one timeout. BREAK_TIMEOUT=0
# (no limit) lets a slow breaker finish instead of killing it at once.
printf '# Task 310: Slow\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/310-slow.md"
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK_TIMEOUT=0 SPRINTBIAS_MODE=exec NO_COLOR=1 bash -c '
    source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh
    sprintbias_break_run() { sleep 2; printf "**Breaker**: 3 cases tried · 0 fixed · 0 filed\n" >> "$1"; }
    sprintbias_break_signoff 1 0 docs/tasks/review/310-slow.md' 2>&1)"
has "sign-off, timeout 0: the slow breaker finishes" "$out" "**Breaker**: 3 cases tried"
lacks "sign-off, timeout 0: not stopped at once" "$out" "did not finish"
# A hung breaker at sign-off is stopped at BREAK_TIMEOUT, stamped, and promote goes on.
printf '# Task 310: Slow\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/310-slow.md"
t0=$(date +%s)
out="$(cd "$SANDBOX" && SPRINTBIAS_BREAK_TIMEOUT=1 SPRINTBIAS_MODE=exec NO_COLOR=1 bash -c '
    source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh
    sprintbias_run() { sleep 30.31; }
    sprintbias_break_signoff 1 0 docs/tasks/review/310-slow.md; echo "rc=$?"' 2>&1)"
is "sign-off, hung breaker: its child stops with it" "$(pgrep -f "sleep 30.31" || true)" ""
has "sign-off, hung breaker: reported, not blocking" "$out" "not run (timed out after 1s"
has "sign-off, hung breaker: returns 0" "$out" "rc=0"
# guards: the stamp named the retired polish --break; ship <id> is the re-run now.
has "sign-off, hung breaker: task stamped with the re-run" "$(cat "$SANDBOX/docs/tasks/review/310-slow.md")" "re-run: ./sprint.sh ship 310"
if [ $(( $(date +%s) - t0 )) -lt 15 ]; then ok "sign-off, hung breaker: stopped near BREAK_TIMEOUT"; else bad "sign-off, hung breaker: ran past BREAK_TIMEOUT"; fi
rm -f "$SANDBOX/docs/tasks/review/310-slow.md"
caps="$(cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK -u SPRINTBIAS_BUDGET_AUDIT -u SPRINTBIAS_BUDGET_BREAK \
    bash -c 'source docs/sprintbias/lib.sh; echo "[$SPRINTBIAS_BUDGET_WORK|$SPRINTBIAS_BUDGET_AUDIT|$SPRINTBIAS_BUDGET_BREAK]"')"
is  "shipped config: no budget cap by default" "$caps" "[||]"
# A claude-code-tier run through a PATH-shimmed `claude` that logs its args,
# then lands the task like the stub. Budgets come from config.local only.
mkdir -p "$SANDBOX/bin"
printf '#!/usr/bin/env bash\necho "$*" >> docs/tmp/claude-args.log\nexec "%s" "$@"\n' "$STUB" > "$SANDBOX/bin/claude"
chmod +x "$SANDBOX/bin/claude"
run_capped() {
    rm -f "$SANDBOX/docs/tmp/claude-args.log"
    rm -f "$SANDBOX"/docs/tasks/{doing,review}/100-import.md
    printf '# Task 100: Import contacts\n\nDo the thing.\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Questions\n\n**Status: READY**\n' \
        > "$SANDBOX/docs/tasks/next/100-import.md"
    (cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK -u SPRINTBIAS_BUDGET_AUDIT -u SPRINTBIAS_BUDGET_BREAK PATH="$SANDBOX/bin:$PATH" \
        SPRINTBIAS_MODE=exec SPRINTBIAS_CLI=claude SPRINTBIAS_PROVIDER=claude-code \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_ATTEMPT_TIMEOUT=0 NO_COLOR=1 \
        bash docs/sprintbias/scripts/work.sh "$@" >/dev/null 2>&1) || true
    cat "$SANDBOX/docs/tmp/claude-args.log" 2>/dev/null || true
}
printf 'BUDGET_WORK=5.00\nBUDGET_BREAK=2.50\n' > "$SANDBOX/docs/sprintbias.local.conf"
args="$(run_capped 100)"
has "config.local BUDGET_WORK reaches the CLI" "$args" "--max-budget-usd 5.00"
has "the default turn cap reaches the breaker" "$args" "--max-turns 50"
has "config.local BUDGET_BREAK reaches the breaker" "$args" "--max-budget-usd 2.50"
args="$(run_capped 100 --max)"
has "work --max still runs the worker" "$args" "--output-format"
lacks "work --max: no budget sent to the CLI" "$args" "--max-budget-usd"
rm -f "$SANDBOX/docs/sprintbias.local.conf"
args="$(run_capped 100)"
lacks "no config: no budget sent to the CLI" "$args" "--max-budget-usd"
# The forms people write in config.local; 0 means no cap; a typo warns, uncapped.
budget_of() {
    printf 'BUDGET_WORK=%s\n' "$1" > "$SANDBOX/docs/sprintbias.local.conf"
    (cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK bash -c 'source docs/sprintbias/lib.sh; echo "[$SPRINTBIAS_BUDGET_WORK]"' 2>&1)
}
is  "budget 5 reads as 5" "$(budget_of 5)" "[5]"
is  "budget \$5 reads as 5" "$(budget_of '$5')" "[5]"
is  "budget \"5.00\" reads as 5.00" "$(budget_of '"5.00"')" "[5.00]"
is  "budget with a trailing comment" "$(budget_of '5.00 # per task')" "[5.00]"
is  "budget with CRLF" "$(budget_of $'5.00\r')" "[5.00]"
is  "budget 0 is no cap" "$(budget_of 0)" "[]"
is  "budget 0.00 is no cap" "$(budget_of 0.00)" "[]"
out="$(budget_of five)"
has "budget typo warns" "$out" "not a dollar amount"
has "budget typo runs uncapped" "$out" "[]"
is  "budget \$ 5 reads as 5" "$(budget_of '$ 5')" "[5]"
is  "budget '5.00' reads as 5.00" "$(budget_of "'5.00'")" "[5.00]"
has "budget -5 warns" "$(budget_of -5)" "not a dollar amount"
# Child scripts re-source lib.sh; the typo warning shows once per run.
printf 'BUDGET_WORK=five\n' > "$SANDBOX/docs/sprintbias.local.conf"
cp "$SB_SRC/sprint.sh" "$SANDBOX/"
out="$(cd "$SANDBOX" && env -u SPRINTBIAS_BUDGET_WORK -u _SPRINTBIAS_BUDGET_WARNED NO_COLOR=1 ./sprint.sh status 2>&1 || true)"
is  "budget typo warns once per run" "$(count_of "$out" "not a dollar amount")" "1"
is  "empty env beats config.local" "$(cd "$SANDBOX" && SPRINTBIAS_BUDGET_WORK= bash -c 'source docs/sprintbias/lib.sh; echo "[$SPRINTBIAS_BUDGET_WORK]"')" "[]"
rm -f "$SANDBOX/docs/sprintbias.local.conf"
rm -f "$SANDBOX"/docs/tasks/{next,doing,review,done,blocked}/100-import.md
printf '# Task 300: Parse input\n\n**Plan**: 9\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/300-parse.md"
(cd "$SANDBOX" && STUB_COST=1.234 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh
        sprintbias_break_signoff 1 0 docs/tasks/review/300-*.md' >/dev/null 2>&1) || true
is  "cost stamped on the Breaker line" "$(sprintbias_break_line "$SANDBOX/docs/tasks/review/300-parse.md")" '4 cases tried · 1 fixed · 0 filed · $1.23'
printf '# Task 307: Free run\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n' > "$SANDBOX/docs/tasks/review/307-free.md"
(cd "$SANDBOX" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" NO_COLOR=1 \
    bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/signoff-lib.sh
        sprintbias_break_signoff 1 0 docs/tasks/review/307-*.md' >/dev/null 2>&1) || true
is  "no cost reported: line left as written" "$(sprintbias_break_line "$SANDBOX/docs/tasks/review/307-free.md")" '4 cases tried · 1 fixed · 0 filed'
rm -f "$SANDBOX/docs/tasks/review/307-free.md"
rm -f "$SANDBOX/docs/tasks/review/300-parse.md"
printf '# Task 300: Parse input\n\n**Plan**: 9\n\n## Completed\n\n**Proof**: 2026-10-10 · bash t.sh · pass\n**Breaker**: 10 cases tried · 3 fixed · 1 filed — trims input · $2.00\n' > "$SANDBOX/docs/tasks/review/300-parse.md"
is  "the Breaker line stays readable" "$(sprintbias_break_line "$SANDBOX/docs/tasks/review/300-parse.md")" '10 cases tried · 3 fixed · 1 filed — trims input · $2.00'
for _args in "--edges" "--edges plan:9"; do
  rc=0; _o="$(cd "$SANDBOX" && cp "$SB_SRC/sprint.sh" . && NO_COLOR=1 bash sprint.sh status $_args 2>&1)" || rc=$?
  is  "status $_args: one retired line" "$_o" "status --edges is retired: use ./sprint.sh status"
  is  "status $_args: exits 1" "$rc" "1"
done
[ -e "$SB_SRC/docs/sprintbias/scripts/edges.sh" ] && bad "edges.sh is deleted" || ok "edges.sh is deleted"
has "status <id> shows one task beside --edges" "$(cd "$SANDBOX" && NO_COLOR=1 bash sprint.sh status 300 2>&1 || true)" "▸ Task 300"
for _bad in foo -5 "12 extra"; do
  rc=0; _o="$(cd "$SANDBOX" && NO_COLOR=1 bash sprint.sh status $_bad 2>&1)" || rc=$?
  is  "status $_bad: exits 1" "$rc" "1"
  has "status $_bad: prints usage" "$_o" "Usage: ./sprint.sh status <id>"
done

echo "Test 10: parallel breakers never share a code file (lanes)"
L="$(mktemp -d)"
printf '# Task 1\n\n## Completed\n\n### Files changed\n- api/import.py\n- docs/guide.md\n\nTests run: `pytest api/shared.py`\n' > "$L/1.md"
printf '# Task 2\n\n## Completed\n\n### Files changed\n- `api/import.py` (edited)\n- web/page.tsx\n' > "$L/2.md"
printf '# Task 3\n\n## Completed\n\n### Files changed\n- docs/guide.md\n- web/other.tsx\n' > "$L/3.md"
printf '# Task 4\n\n## Completed\n\n### Files changed\n- api/shared.py\n' > "$L/4.md"
printf '# Task 5\n\nNo list.\n' > "$L/5.md"
printf '# Task 6\n\nNo list either.\n' > "$L/6.md"
printf '# Task 7\n\n## Completed\n\n### Files changed\n- web/page.tsx\n' > "$L/7.md"
eval "$(sed -n '/^sprintbias_break_lanes() {/,/^}/p' "$SRC/scripts/signoff-lib.sh")"
lanes="$(sprintbias_break_lanes "$L"/{1,2,3,4,5,6,7}.md)"
is  "shared code file chains 1, 2 and 7 (longest lane first)" "$(sed -n 1p <<<"$lanes")" "0 1 6"
is  "tasks with no list share one lane" "$(grep -cx '4 5' <<<"$lanes")" "1"
is  "a shared .md file alone does not join a lane" "$(grep -cx '2' <<<"$lanes")" "1"
lacks "a path in prose after the list does not join a lane" "$lanes" "0 1 3"
is  "seven tasks make 4 lanes" "$(wc -l <<<"$lanes" | tr -d ' ')" "4"
# Bare path lines (the common form) count the same as list items.
printf '# Task 8\n\n## Completed\n\n### Files changed\ndocs/sprintbias/lib.sh\nsprint.sh\n' > "$L/8.md"
printf '# Task 9\n\n## Completed\n\n### Files changed\n- docs/sprintbias/help/_registry\n- `sprint.sh`\n' > "$L/9.md"
printf '# Task 10\n\n## Completed\n\n### Files changed\ndocs/sprintbias/help/_registry\n' > "$L/10.md"
is  "bare path lines join a lane, extensionless paths too" "$(sprintbias_break_lanes "$L"/{8,9,10}.md)" "0 1 2"
rm -rf "$L"

# ── #562: the breaker prompt builds under bash 3.2 for every KIND ───────
# A case pattern's ")" inside a heredoc's $(...) broke the prompt on macOS
# bash 3.2 and bash -n never sees it (heredoc substitutions parse at run
# time), so build the real prompt under /bin/bash with a stub sprintbias_run.
echo ""
echo "breaker prompt under bash 3.2 (#562)"
B32=/bin/bash
[ -x "$B32" ] || B32="$(command -v bash)"
BP="$(mktemp -d)"
printf '# Task 7: x\n\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' > "$BP/7-x.md"
for kind in "" test audit build bogus; do
    out="$(cd "$BP" && "$B32" -c '
        set -euo pipefail
        source "$1/lib.sh"
        sprintbias_run() { printf "%s\n" "$@"; }
        sprintbias_break_stamp_cost() { :; }
        SPRINTBIAS_BREAK_TIMEOUT=0 sprintbias_break_run "$2" /dev/stdout ${3:+"$3"}
    ' _ "$SRC" "$BP/7-x.md" "$kind" 2>&1)" && rc=0 || rc=$?
    label="kind '${kind:-none}'"
    is    "$label: break_run exits 0" "$rc" "0"
    lacks "$label: no syntax error" "$out" "syntax error"
    lacks "$label: no unbound variable" "$out" "unbound variable"
    has   "$label: breaker prompt sent" "$out" "You are the breaker"
    is    "$label: test policy line once" "$(count_of "$out" "$POLICY")" "1"
done
out="$(cd "$BP" && "$B32" -c 'source "$1/lib.sh"; sprintbias_run() { printf "%s\n" "$@"; }; sprintbias_break_stamp_cost() { :; }
    SPRINTBIAS_BREAK_TIMEOUT=0 sprintbias_break_run "$2" /dev/stdout build' _ "$SRC" "$BP/7-x.md" 2>&1)"
has "kind build: build policy line joins the prompt" "$out" "We build by"
rm -rf "$BP"
# Static guard: no case statement inside a $(...) in a shipped script.
scan="$(python3 - "$SRC" "$SB_SRC/sprint.sh" <<'PY2'
import os, re, sys
paths = []
for a in sys.argv[1:]:
    if os.path.isdir(a):
        for d, _, fs in os.walk(a):
            paths += [os.path.join(d, f) for f in fs if f.endswith(".sh")]
    else:
        paths.append(a)
for p in paths:
    src = open(p, errors="replace").read()
    for m in re.finditer(r"\$\(", src):
        i = j = m.end(); depth = 1
        while j < len(src) and depth:
            depth += {"(": 1, ")": -1}.get(src[j], 0); j += 1
        if re.search(r"(^|[\s;(])case\s.*\sin\s+[^(\s]", src[i:j]):
            print("%s:%d" % (p, src[:m.start()].count("\n") + 1))
PY2
)"
is "no case statement inside \$(...) in shipped scripts" "$scan" ""


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
