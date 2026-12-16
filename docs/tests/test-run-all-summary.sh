#!/usr/bin/env bash
# Test: docs/tests/run-all.sh — the heavy limit, the alone retry, the failure
# summary, CPU seconds and the load at start, --help and the release stamp.
# Covers: at most RUN_ALL_HEAVY_JOBS heavy scripts run at once, light ones
# fill the free slots even behind a waiting heavy one, -j still bounds them
# all, bad and huge values, and every heavy entry is real; a script that fails
# beside the others and passes alone is flaky, not failed; the summary leads
# with each failure's cause (FAIL line, last output, time-out) and rerun
# command, also under a path with brackets; each script's CPU seconds (read
# for real, then by stubbed readers) reach its result line, the totals and the
# times file, the load at start and the busy note show, an unreadable measure
# prints unknown and keeps the exit code, and an old or missing times file
# still orders the run and is rewritten; --help and running-tests.md name
# the default cap, the CPU budget, the load note, the cause summary and --fail-fast; a green run
# writes docs/tmp/run-all.pass holding the release fingerprint, and a red or
# --fail-fast run removes it while --list leaves it. Shares lib-run-all.sh with
# test-run-all.sh (caps, signals, --fail-fast) and test-run-all-pool.sh.
# Fixtures: docs/tests/fixtures/run-all/.

set -euo pipefail
# shellcheck source=lib-run-all.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-run-all.sh"

echo "▸ test-run-all-summary.sh"

# ── 17. The heavy limit ───────────────────────────────────────────────────
echo "Test 17: at most RUN_ALL_HEAVY_JOBS heavy scripts at once; light ones run beside"
# mark_heavy RUNALL NAME… — list the sandbox copies as heavy, as Test 12 does
# for RUN_ALONE, so the real list holds no test-only entries.
mark_heavy() {
    local ra="$1" n; shift
    for n in "$@"; do
        awk -v n="$n" '{ print } /^RUN_ALL_HEAVY=/ { print n "  fixture: counts heavy overlap" }' "$ra" > "$ra.t" && mv "$ra.t" "$ra"
    done
}
# heavy_max DIR — the most heavy stubs any one saw running at once.
heavy_max() { cat "$1"/max/* 2>/dev/null | sort -n | tail -1; }
ra="$(suite t17 heavy heavy heavy heavy heavy light light)"
mark_heavy "$ra" test-01-heavy.sh test-02-heavy.sh test-03-heavy.sh test-04-heavy.sh test-05-heavy.sh
rm -rf "$WORK/t17h"; mkdir -p "$WORK/t17h"
run_suite "$ra" RUN_ALL_HEAVY_JOBS=2 RA_HEAVY="$WORK/t17h" -- -j 7
max="$(heavy_max "$WORK/t17h")"
if [ "$RC" -eq 0 ] && [ "$max" = 2 ] && printf '%s\n' "$OUT" | grep -qF "heavy=2"; then
    pass "RUN_ALL_HEAVY_JOBS=2 at -j 7: five heavy stubs, never more than 2 at once, 2 side by side"
else fail "RUN_ALL_HEAVY_JOBS=2 at -j 7: heavy overlap $max, want 2 (rc=$RC)" "$OUT"; fi
lights="$(printf '%s\n' "$OUT" | grep -c '^LIGHT_START running=[0-2] done=0$' || true)"
if [ "$lights" -eq 2 ]; then
    pass "the light stubs queued after waiting heavy ones start beside the first heavy pair"
else fail "the light stubs queued after waiting heavy ones start beside the first heavy pair" "$(printf '%s\n' "$OUT" | grep LIGHT_START)"; fi
if [ "$(printf '%s\n' "$OUT" | grep '^── ' | sed 's/.*test-0\([0-9]\).*/\1/' | tr -d '\n')" = 1234567 ]; then
    pass "output keeps discovery order"
else fail "output keeps discovery order" "$OUT"; fi
ra="$(suite t17j heavy heavy heavy)"
mark_heavy "$ra" test-01-heavy.sh test-02-heavy.sh test-03-heavy.sh
rm -rf "$WORK/t17h"; mkdir -p "$WORK/t17h"
run_suite "$ra" RUN_ALL_HEAVY_JOBS=5 RA_HEAVY="$WORK/t17h" -- -j 1
max="$(heavy_max "$WORK/t17h")"
if [ "$RC" -eq 0 ] && [ "$max" = 1 ]; then pass "the heavy limit never raises the job count: -j 1 runs one at a time"
else fail "-j 1 with RUN_ALL_HEAVY_JOBS=5: heavy overlap $max, want 1 (rc=$RC)" "$OUT"; fi
ra="$(suite t17b pass)"
for bad in 0 x "" -1 03; do
    run_suite "$ra" RUN_ALL_HEAVY_JOBS="$bad" --
    if [ "$RC" -eq 2 ] && printf '%s\n' "$OUT" | grep -qF "Usage: run-all.sh"; then
        pass "RUN_ALL_HEAVY_JOBS='$bad' is refused with exit 2 and a usage line"
    else fail "RUN_ALL_HEAVY_JOBS='$bad' is refused with exit 2 and a usage line (rc=$RC)" "$OUT"; fi
done
# fail: a count past the shell's integer range broke [ -lt ] and the launch loop spun forever
ra="$(suite t17c pass pass)"
sed -i.bak 's/^test-work-cost.sh /test-01-pass.sh /' "$ra" && rm -f "$ra.bak"
huge=99999999999999999999
for form in "RUN_ALL_HEAVY_JOBS=$huge --" "-- -j $huge"; do
    # shellcheck disable=SC2086
    run_suite "$ra" $form
    if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "Suite: 2 passed, 0 failed"; then
        pass "a huge count ($form) runs the suite instead of hanging"
    else fail "a huge count ($form) runs the suite instead of hanging (rc=$RC)" "$OUT"; fi
done
entries="$(awk '/^RUN_ALL_HEAVY=/{g=1; next} g && /^'\''/{exit} g' "$ROOT/docs/tests/run-all.sh")"
bad=""; count=0
while read -r name reason; do
    [ -n "$name" ] || continue
    count=$((count + 1))
    [ -f "$ROOT/docs/tests/$name" ] || bad="$bad $name(no such script)"
    [ -n "$reason" ] || bad="$bad $name(no reason)"
done <<< "$entries"
if [ -z "$bad" ] && [ "$count" -gt 0 ]; then pass "every heavy entry ($count) names a script that exists and carries a reason"
else fail "every heavy entry names a script that exists and carries a reason ($count entries)" "$bad"; fi
help="$(bash "$ROOT/docs/tests/run-all.sh" --help)"
if printf '%s\n' "$help" | grep -qF "RUN_ALL_HEAVY_JOBS (default 3)" \
   && grep -qF "\`RUN_ALL_HEAVY_JOBS\`" "$ROOT/docs/guides/running-tests.md" \
   && grep -qF "RUN_ALL_HEAVY" "$ROOT/docs/guides/running-tests.md"; then
    pass "--help and running-tests.md describe the heavy limit and its setting"
else fail "--help and running-tests.md describe the heavy limit and its setting" "$help"; fi

# ── 18. CPU seconds, the load at start and the times file ─────────────────
echo "Test 18: CPU seconds per script and in total, the load at start, unknown measures, the times file"
# order_script DIR NAME — a sandbox script that logs its start to $RA_DIR/order.
order_script() { printf '#!/usr/bin/env bash\necho %s >> "$RA_DIR/order"\necho ok\n' "$2" > "$1/docs/tests/$2"; }
# Guards: the real reader counts a script's children's CPU (an awk loop the
# script starts), so the numbers #937 cuts by are measured, not zero.
ra="$(suite t18 pass)"
printf '#!/usr/bin/env bash\nawk '"'"'BEGIN { for (i = 0; i < 3e7; i++) x += i }'"'"'\necho burned\n' > "$WORK/t18/docs/tests/test-02-burn.sh"
run_suite "$ra" -- -j 2
cpu="$(printf '%s\n' "$OUT" | sed -nE 's/.*script OK \(test-02-burn\.sh\) · [0-9]+s · ([0-9]+)s CPU$/\1/p')"
tf="$(cat "$WORK/t18/docs/tmp/run-all-times" 2>/dev/null)"
if [ "$RC" -eq 0 ] && [ -n "$cpu" ] && [ "$cpu" -ge 1 ] \
   && printf '%s\n' "$OUT" | grep -qE '^▸ Suite: 2 passed, 0 failed \(of 2 scripts\) · [0-9]+s · [0-9]+s CPU · load [0-9.]+ on [0-9]+ cores$' \
   && printf '%s\n' "$tf" | grep -qE "^[0-9]+ test-02-burn\.sh $cpu$" && printf '%s\n' "$tf" | grep -qE '^[0-9]+ test-01-pass\.sh [0-9]+$'; then
    pass "a script's child CPU is read (${cpu}s), the totals line carries CPU and load, the times file is ELAPSED NAME CPU"
else fail "a script's child CPU is read, the totals line carries CPU and load (cpu=${cpu:-none} rc=$RC)" "$tf
$OUT"; fi
ra="$(suite t18b pass pass)"
stub_reader "$ra" slot_cpu 'case "$s" in *01*) echo 4 ;; *) echo 3 ;; esac'
stub_reader "$ra" load_avg 'echo 999.5'
run_suite "$ra" -- -j 1
if printf '%s\n' "$OUT" | grep -qE '^▸ Suite: 2 passed, 0 failed \(of 2 scripts\) · [0-9]+s · 7s CPU · load 999\.5 on [0-9]+ cores$' \
   && printf '%s\n' "$OUT" | grep -qE "^  Busy machine: load 999\.5 above [0-9]+ cores at start, so this run's elapsed time does not count against the budget\.$"; then
    pass "total CPU sums the scripts; load above the core count prints the busy-machine note"
else fail "total CPU sums the scripts; load above the core count prints the busy-machine note" "$OUT"; fi
stub_reader "$(suite t18c pass)" load_avg 'echo 0.01'
run_suite "$WORK/t18c/docs/tests/run-all.sh" -- -j 1
if printf '%s\n' "$OUT" | grep -qF "· load 0.01 on " && ! printf '%s\n' "$OUT" | grep -qF "Busy machine"; then
    pass "load below the core count: no busy-machine note"
else fail "load below the core count: no busy-machine note" "$OUT"; fi
# Guards: a machine where CPU time or the load cannot be read still runs the
# suite and keeps its exit code; only the warnings that need the measure go.
for want in 0 1; do
    if [ "$want" -eq 0 ]; then ra="$(suite "t18u$want" pass)"; else ra="$(suite "t18u$want" pass fail)"; fi
    stub_reader "$ra" slot_cpu ':'
    stub_reader "$ra" load_avg ':'
    run_suite "$ra" RUN_ALL_BUDGET=1 RUN_ALL_RETRY_MAX=0 -- -j 2
    if [ "$RC" -eq "$want" ] && printf '%s\n' "$OUT" | grep -qE '^  ▸ script OK \(test-01-pass\.sh\) · [0-9]+s · unknown CPU$' \
       && printf '%s\n' "$OUT" | grep -qE '^▸ Suite: .* · [0-9]+s · unknown CPU · load unknown on [0-9]+ cores$' \
       && ! printf '%s\n' "$OUT" | grep -qE '^  (slow:|Busy machine)'; then
        pass "unreadable CPU and load print unknown, skip the slow and busy lines, exit $want kept"
    else fail "unreadable CPU and load print unknown, skip the slow and busy lines, exit $want kept (rc=$RC)" "$OUT"; fi
done
# Guards (breaker): a comma locale (de_DE) read as unknown — bash 4+ times
# writes 0m1,25s and macOS sysctl writes { 4,75 … }; both decimal marks read.
eval "$(sed -n '/^slot_cpu() {$/,/^}$/p; /^load_avg() {$/,/^}$/p' "$ROOT/docs/tests/run-all.sh")"
printf '0m0,01s 0m0,02s\n1m2,60s 0m0,40s\n' > "$WORK/times-comma"
printf '0m0.01s 0m0.02s\n1m2.60s 0m0.40s\n' > "$WORK/times-dot"
mkdir -p "$WORK/lbin"
printf '#!/bin/sh\necho "{ 4,75 6,26 13,37 }"\n' > "$WORK/lbin/sysctl"; chmod +x "$WORK/lbin/sysctl"
if [ "$(slot_cpu "$WORK/times-comma")" = 63 ] && [ "$(slot_cpu "$WORK/times-dot")" = 63 ] \
   && [ "$(PATH="$WORK/lbin:$PATH" load_avg)" = 4.75 ]; then
    pass "a comma locale's times (1m2,60s) and load ({ 4,75 }) read as numbers, not unknown"
else fail "a comma locale's times and load read as numbers" "cpu=$(slot_cpu "$WORK/times-comma") load=$(PATH="$WORK/lbin:$PATH" load_avg)"; fi
# fail: an old two-column times file lost the slowest-first start order or stayed two-column
ra="$(suite t18o)"; d="$WORK/t18o"
order_script "$d" test-01-a.sh; order_script "$d" test-02-b.sh; order_script "$d" test-03-c.sh
mkdir -p "$d/docs/tmp" "$d/ra"
printf '1 test-01-a.sh\n9 test-02-b.sh\n5 test-03-c.sh\n' > "$d/docs/tmp/run-all-times"
stub_reader "$ra" slot_cpu 'echo 2'
run_suite "$ra" RA_DIR="$d/ra" -- -j 1
tf="$(cat "$d/docs/tmp/run-all-times")"
if [ "$RC" -eq 0 ] && [ "$(tr '\n' ' ' < "$d/ra/order")" = "test-02-b.sh test-03-c.sh test-01-a.sh " ] \
   && [ "$(printf '%s\n' "$tf" | awk 'NF == 3 && $3 == 2' | wc -l | tr -d ' ')" = 3 ]; then
    pass "an old ELAPSED NAME file orders the run slowest first and is rewritten as ELAPSED NAME CPU"
else fail "an old ELAPSED NAME file orders the run slowest first and is rewritten as ELAPSED NAME CPU (rc=$RC)" "$(cat "$d/ra/order")
$tf"; fi
rm -f "$d/docs/tmp/run-all-times" "$d/ra/order"
run_suite "$ra" RA_DIR="$d/ra" -- -j 1
if [ "$RC" -eq 0 ] && [ "$(awk 'NF == 3' "$d/docs/tmp/run-all-times" | wc -l | tr -d ' ')" = 3 ]; then
    pass "with no times file the run goes ahead and writes one in the new format"
else fail "with no times file the run goes ahead and writes one in the new format (rc=$RC)" "$OUT"; fi

# ── 14. A failed script gets one run alone ───────────────────────────────
echo "Test 14: a script that fails beside the others and passes alone is flaky, not failed"
ra="$(suite t14 flaky pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 2
if [ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qF "script OK alone (test-01-flaky.sh)" \
   && printf '%s\n' "$OUT" | grep -qF "Flaky (failed beside the others, passed alone):" \
   && printf '%s\n' "$OUT" | grep -qF "Suite: 2 passed, 0 failed"; then
    pass "flaky: re-run alone, passes, listed as flaky, exit 0"
else fail "flaky: re-run alone, passes, listed as flaky, exit 0 (rc $RC)" "$OUT"; fi
ra="$(suite t14b fail pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 2
if [ "$RC" -eq 1 ] && printf '%s\n' "$OUT" | grep -qF "script FAIL alone (test-01-fail.sh)" \
   && printf '%s\n' "$OUT" | grep -qE "^    - test-01-fail.sh$"; then
    pass "a real failure fails alone too: still failed, exit 1"
else fail "a real failure fails alone too (rc $RC)" "$OUT"; fi
run_suite "$ra" RUN_ALL_TIMEOUT=30 RUN_ALL_RETRY_MAX=0 -- -j 2
if [ "$RC" -eq 1 ] && ! printf '%s\n' "$OUT" | grep -qF "alone (test-01-fail.sh)"; then
    pass "RUN_ALL_RETRY_MAX=0: no re-run"
else fail "RUN_ALL_RETRY_MAX=0: no re-run (rc $RC)" "$OUT"; fi

# ── 15. The summary leads with each failure's cause ───────────────────────
echo "Test 15: each failure kind gets its cause and rerun command in the summary"
ra="$(suite t15 hang-tree fail fail-case silent pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=3 -- -j 4 --slowest
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
block() { printf '%s\n' "$sum" | awk -v n="    - $1" 'index($0, n) == 1 { on = 1; print; next } on && /^    - / { exit } on && /^  [^ ]/ { exit } on'; }
b="$(block test-03-fail-case.sh)"
if printf '%s\n' "$b" | grep -qxF "        FAIL: sum of 2 and 2" && printf '%s\n' "$b" | grep -qF "expected: 4" \
   && printf '%s\n' "$b" | grep -qF "got: 5" && ! printf '%s\n' "$b" | grep -qF "a second case" \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-03-fail-case.sh"; then
    pass "FAIL line: the first failing case with expected and actual, and its rerun command"
else fail "FAIL line: the first failing case with expected and actual, and its rerun command" "$sum"; fi
b="$(block test-02-fail.sh)"
if printf '%s\n' "$b" | grep -qF "exit 3 with no FAIL line; its last output:" && printf '%s\n' "$b" | grep -qF "fail fixture" \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-02-fail.sh"; then
    pass "non-zero exit with no FAIL line: its last output lines"
else fail "non-zero exit with no FAIL line: its last output lines" "$sum"; fi
b="$(block test-04-silent.sh)"
if printf '%s\n' "$b" | grep -qF "exit 4 with no output"; then pass "non-zero exit with no output says so"
else fail "non-zero exit with no output says so" "$sum"; fi
b="$(block "test-01-hang-tree.sh (timed out)")"
if printf '%s\n' "$b" | grep -qxF "        timed out after 3s" \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-01-hang-tree.sh"; then
    pass "time-out: timed out after Ns"
else fail "time-out: timed out after Ns" "$sum"; fi
if [ "$RC" -eq 1 ] && [ "$(printf '%s\n' "$sum" | grep -n '^  Failed:' | cut -d: -f1)" -lt "$(printf '%s\n' "$sum" | grep -n '^  Slowest:' | cut -d: -f1)" ] \
   && ! printf '%s\n' "$sum" | sed -n '/^  Failed:/,/^  Slowest:/p' | grep -qF "test-05-pass.sh"; then
    pass "the failures come first after the totals, the passing script is not listed, exit 1"
else fail "the failures come first after the totals (rc=$RC)" "$sum"; fi
printf '%s\n' "$OUT" > "$WORK/t15/suite.log"
names="$(cd "$WORK/t15" && bash -c 'source src/docs/sprintbias/lib.sh && source src/docs/sprintbias/scripts/signoff-lib.sh && sprintbias_failing_tests "" suite.log')"
if [ "$names" = "docs/tests/test-01-hang-tree.sh, docs/tests/test-02-fail.sh, docs/tests/test-03-fail-case.sh, docs/tests/test-04-silent.sh" ]; then
    pass "sprintbias_failing_tests reads the same script FAIL names"
else fail "sprintbias_failing_tests reads the same script FAIL names" "$names"; fi
ra="$(suite t15c fail-long pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 2
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
b="$(block test-01-fail-long.sh)"
# fail: a FAIL line over a long dump ended the suite (exit 141) before its summary
if [ "$RC" -eq 1 ] && printf '%s\n' "$b" | grep -qxF "        ✗ long dump" \
   && [ "$(printf '%s\n' "$b" | grep -c 'dump line')" -eq 5 ] \
   && printf '%s\n' "$b" | grep -qxF "        rerun: bash docs/tests/test-01-fail-long.sh"; then
    pass "a ✗ line over a long dump: summary printed, cause capped at 6 lines, exit 1"
else fail "a ✗ line over a long dump: summary printed, cause capped at 6 lines, exit 1 (rc=$RC)" "$(printf '%s\n' "$OUT" | tail -15)"; fi
run_suite "$(suite "t15d [a] b" fail)"
# fail: a repo path with brackets or spaces left the rerun command absolute and unpasteable
if printf '%s\n' "$OUT" | grep -qxF "        rerun: bash docs/tests/test-01-fail.sh"; then
    pass "a repo path with brackets and a space still gives a relative rerun command"
else fail "a repo path with brackets and a space still gives a relative rerun command" "$OUT"; fi
# fail: under a repo path with brackets the block header and --list printed absolute paths
if printf '%s\n' "$OUT" | grep -qxF "── docs/tests/test-01-fail.sh ──" \
   && bash "$WORK/t15d [a] b/docs/tests/run-all.sh" --list | grep -qxF "  docs/tests/test-01-fail.sh"; then
    pass "a repo path with brackets: block header and --list are relative too"
else fail "a repo path with brackets: block header and --list are relative too" "$OUT"; fi
ra="$(suite t15b twice flaky pass)"
run_suite "$ra" RUN_ALL_TIMEOUT=30 -- -j 3
sum="$(printf '%s\n' "$OUT" | sed -n '/^▸ Suite:/,$p')"
if printf '%s\n' "$sum" | grep -qF "FAIL: alone run" && ! printf '%s\n' "$sum" | grep -qF "FAIL: batch run" \
   && ! printf '%s\n' "$sum" | grep -qF "lost its race" && printf '%s\n' "$sum" | grep -qxF "    - test-02-flaky.sh"; then
    pass "a script failing again alone shows the alone run's cause; a flaky one has no cause block"
else fail "a script failing again alone shows the alone run's cause; a flaky one has no cause block" "$OUT"; fi

# ── 13. The cap default ───────────────────────────────────────────────────
echo "Test 13: --help and running-tests.md show the default cap, the budget, the cause summary and --fail-fast"
def="$(sed -n 's/^CAP_DEFAULT=\([0-9]*\)$/\1/p' "$ROOT/docs/tests/run-all.sh")"
if [ -n "$def" ] && bash "$ROOT/docs/tests/run-all.sh" --help | grep -qF "RUN_ALL_TIMEOUT seconds (default $def;"; then
    pass "--help names the default cap ($def s)"
else fail "--help names the default cap (${def:-none})"; fi
if grep -qF "\`RUN_ALL_TIMEOUT\` seconds (${def:-none};" "$ROOT/docs/guides/running-tests.md"; then
    pass "running-tests.md states the same cap ($def s)"
else fail "running-tests.md states the same cap (${def:-none})"; fi
bud="$(sed -n 's/^BUDGET_DEFAULT=\([0-9]*\)$/\1/p' "$ROOT/docs/tests/run-all.sh")"
if [ -n "$bud" ] && bash "$ROOT/docs/tests/run-all.sh" --help | grep -qF "RUN_ALL_BUDGET CPU seconds (default $bud;" \
   && grep -qF "budget of $bud CPU seconds" "$ROOT/docs/guides/running-tests.md" \
   && grep -qF "\`slow: <script> <N>s CPU (budget ${bud}s)\`" "$ROOT/docs/guides/running-tests.md" \
   && grep -qF "\`RUN_ALL_BUDGET\`" "$ROOT/docs/guides/running-tests.md"; then
    pass "--help and running-tests.md state the per-script CPU budget ($bud s) and the slow line"
else fail "--help and running-tests.md state the per-script CPU budget (${bud:-none}) and the slow line"; fi
help="$(bash "$ROOT/docs/tests/run-all.sh" --help)"
if printf '%s\n' "$help" | grep -qF "load average at start" && printf '%s\n' "$help" | grep -qF "above the core count" \
   && printf '%s\n' "$help" | grep -qF '"unknown"' && printf '%s\n' "$help" | tail -1 | grep -qF "Exit 0 only if" \
   && grep -qF "load average at start" "$ROOT/docs/guides/running-tests.md" \
   && grep -qF "above the core count" "$ROOT/docs/guides/running-tests.md" \
   && grep -qF "\`unknown\`" "$ROOT/docs/guides/running-tests.md"; then
    pass "--help (whole header) and running-tests.md describe the load note and unknown measures"
else fail "--help (whole header) and running-tests.md describe the load note and unknown measures" "$help"; fi
help="$(bash "$ROOT/docs/tests/run-all.sh" --help)"
if printf '%s\n' "$help" | grep -qF -- "--fail-fast" && printf '%s\n' "$help" | grep -qF "rerun command" \
   && grep -qF -- "--fail-fast" "$ROOT/docs/guides/running-tests.md" && grep -qF "rerun" "$ROOT/docs/guides/running-tests.md"; then
    pass "--help and running-tests.md describe the cause summary and --fail-fast"
else fail "--help and running-tests.md describe the cause summary and --fail-fast" "$help"; fi

# ── Release stamp ─────────────────────────────────────────────────────────
# Guards: ./release.sh trusts docs/tmp/run-all.pass as proof the suite passed
# on these exact files, so only a green full run may write it.
echo "Test: release stamp (docs/tmp/run-all.pass)"
ra="$(suite stamp pass)"; sdir="${ra%/docs/tests/run-all.sh}"
git -C "$sdir" init -q
stamp="$sdir/docs/tmp/run-all.pass"
run_suite "$ra" -- -j 1
want="$(bash -c 'source "$1/docs/tests/lib-release-src.sh"; sb_release_fingerprint "$1"' _ "$sdir")"
if [ "$RC" -eq 0 ] && [ -n "$want" ] && [ "$(cat "$stamp" 2>/dev/null)" = "$want" ]; then
    pass "a green run writes the stamp holding sb_release_fingerprint"
else fail "a green run writes the stamp holding sb_release_fingerprint (rc=$RC want=$want got=$(cat "$stamp" 2>/dev/null))" "$OUT"; fi
run_suite "$ra" -- --list
if [ -f "$stamp" ]; then pass "--list leaves the stamp alone"; else fail "--list leaves the stamp alone"; fi
fp() { bash -c 'source "$1/docs/tests/lib-release-src.sh"; sb_release_fingerprint "$1"' _ "$sdir"; }
# - fail: the suite tests src/, but an edit only to the installed copy voids a green stamp (or a src/ edit keeps it).
mkdir -p "$sdir/docs/sprintbias"; echo "# installed" > "$sdir/docs/sprintbias/lib.sh"; echo "# installed" > "$sdir/sprint.sh"
if [ "$(fp)" = "$want" ]; then pass "an edit only to the installed copy keeps the fingerprint"
else fail "an edit only to the installed copy keeps the fingerprint"; fi
echo "# edit" >> "$sdir/src/docs/sprintbias/lib.sh"
if [ "$(fp)" != "$want" ]; then pass "a framework edit under src/ changes the fingerprint"
else fail "a framework edit under src/ changes the fingerprint"; fi
want1="$(fp)"; echo "# edit" >> "$sdir/src/sprint.sh"
if [ "$(fp)" != "$want1" ]; then pass "an edit to src/sprint.sh changes the fingerprint"
else fail "an edit to src/sprint.sh changes the fingerprint"; fi
# - fail: a release build overlays the installed copy onto src/, so the gate's install tests the last release.
# The real installer: sb_release_src writes the manifest through its sb_manifest_write.
cp "$ROOT/setup.sh" "$sdir/setup.sh"
sb="$(bash -c 'source "$1/docs/tests/lib-release-src.sh"; sb_release_src "$2"' _ "$sdir" "$WORK/relsrc" 2>&1; echo "rc=$?")"
if [ "$sb" = "rc=0" ] && cmp -s "$WORK/relsrc/src/docs/sprintbias/lib.sh" "$sdir/src/docs/sprintbias/lib.sh" \
   && cmp -s "$WORK/relsrc/src/sprint.sh" "$sdir/src/sprint.sh" && [ -s "$WORK/relsrc/src/.release-manifest" ]; then
    pass "sb_release_src copies src/ as it stands, no overlay from the installed copy"
else fail "sb_release_src copies src/ as it stands, no overlay from the installed copy" "$sb"; fi
mkdir -p "$sdir/docs/tasks/backlog"; echo x > "$sdir/docs/tasks/backlog/1-x.md"
want2="$(bash -c 'source "$1/docs/tests/lib-release-src.sh"; sb_release_fingerprint "$1"' _ "$sdir")"
echo y >> "$sdir/docs/tasks/backlog/1-x.md"; echo "## Unreleased" > "$sdir/CHANGELOG.md"
if [ "$(bash -c 'source "$1/docs/tests/lib-release-src.sh"; sb_release_fingerprint "$1"' _ "$sdir")" = "$want2" ]; then
    pass "a task or CHANGELOG edit keeps the fingerprint"
else fail "a task or CHANGELOG edit keeps the fingerprint"; fi
cp "$FIX/fail.sh" "$sdir/docs/tests/test-02-fail.sh"
run_suite "$ra" -- -j 1
if [ "$RC" -eq 1 ] && [ ! -e "$stamp" ]; then pass "a red run removes the stamp"
else fail "a red run removes the stamp (rc=$RC)" "$OUT"; fi
rm -f "$sdir/docs/tests/test-02-fail.sh"; run_suite "$ra" -- -j 1
cp "$FIX/fail.sh" "$sdir/docs/tests/test-02-fail.sh"
run_suite "$ra" -- -j 1 --fail-fast
if [ "$RC" -eq 1 ] && [ ! -e "$stamp" ]; then pass "a --fail-fast stop removes the stamp"
else fail "a --fail-fast stop removes the stamp (rc=$RC)" "$OUT"; fi
nogit="$(suite stamp-nogit pass)"
run_suite "$nogit" -- -j 1
if [ "$RC" -eq 0 ] && [ ! -e "$WORK/stamp-nogit/docs/tmp/run-all.pass" ]; then
    pass "outside a git work tree a green run writes no stamp"
else fail "outside a git work tree a green run writes no stamp (rc=$RC)" "$OUT"; fi


echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
